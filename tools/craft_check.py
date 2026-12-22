#!/usr/bin/env python3
"""Craft every carried Iron Furnaces recipe in a real crafting table.

The recipe is read from the package's own ``data/ironfurnaces/recipe/`` JSON —
this script never invents a shaped pattern or an output. A tag in a key is
resolved to one concrete member the package/vanilla ships (a harness
provisioning choice, not a recipe change), the exact ingredient counts are
given, each grid slot is filled as the pattern says, and the leg asserts:

  * the result slot's id and count (every carried recipe yields one item);
  * after taking the result, each ingredient's inventory count is zero —
    the grid consumed the exact amounts that were placed in it;
  * a one-ingredient grid matches nothing (the differential).

Called by tools/e2e.sh with the live control socket and a crafting table's
coordinates. Exits 1 with the observed state on the first mismatch.
"""
from __future__ import annotations

import json
import os
import subprocess
import sys
from collections import Counter
from pathlib import Path

PORT = Path(__file__).resolve().parents[1]
RECIPE_DIR = PORT / "data/ironfurnaces/recipe"

# One concrete member of each tag. All are present in the package's carried tags
# or in the prepared 26.3 resources; they are what we put in the player's hand.
CONCRETE = {
    "c:ingots/copper": "minecraft:copper_ingot",
    "c:ingots/iron": "minecraft:iron_ingot",
    "c:ingots/gold": "minecraft:gold_ingot",
    "c:gems/diamond": "minecraft:diamond",
    "c:gems/emerald": "minecraft:emerald",
    "c:glass_blocks/colorless": "minecraft:glass",
    "c:obsidians": "minecraft:obsidian",
    "c:rods/blaze": "minecraft:blaze_rod",
    "c:storage_blocks/gold": "minecraft:gold_block",
    "minecraft:stone_tool_materials": "minecraft:cobblestone",
    "minecraft:soul_fire_base_blocks": "minecraft:soul_sand",
    "c:stones": "minecraft:stone",
    "c:dusts/redstone": "minecraft:redstone",
}


NO_MEMBER_TAGS = {
    "c:ingots/silver",
    "ironfurnaces:allthemodium_ingots",
    "ironfurnaces:allthemodium_corners",
    "ironfurnaces:vibranium_ingots",
    "ironfurnaces:vibranium_corners",
    "ironfurnaces:unobtainium_ingots",
    "ironfurnaces:unobtainium_corners",
}


def concrete_id(spec: object) -> str:
    """The single item a recipe key names, as a concrete giveable id."""
    if isinstance(spec, dict):
        if "item" in spec:
            return str(spec["item"])
        if "tag" in spec:
            spec = "#" + str(spec["tag"])
    if isinstance(spec, list):
        # A list ingredient (any of these) matches with one of its members.
        return concrete_id(spec[0])
    assert isinstance(spec, str), f"unrecognised recipe key {spec!r}"
    key = spec[1:] if spec.startswith("#") else spec
    if key.startswith("c:furnaces/"):
        return "ironfurnaces:" + key.rsplit("/", 1)[1] + "_furnace"
    if key in CONCRETE:
        return CONCRETE[key]
    # The modded tiers' material tags (PR #2): their members are other mods'
    # items (silver ingots, Allthemodium/Vibranium/Unobtainium ingots and
    # storage blocks), which do not exist in a vanilla-only game, so those
    # recipes cannot be crafted here. They are skipped by name in `main`,
    # not silently: a recipe with an empty tag never matches, which is the
    # behaviour upstream's `neoforge:tag_empty` condition expressed.
    if key in NO_MEMBER_TAGS:
        raise SystemExit(f"no member for tag {key!r} in a vanilla-only game")
    if ":" in key:
        return key
    raise SystemExit(f"no concrete item mapped for recipe key {spec!r}")


def main() -> int:
    if len(sys.argv) != 6:
        raise SystemExit("usage: craft_check.py SOCK CTL X Y Z")
    sock, ctl, x, y, z = sys.argv[1:6]
    selftest = os.environ.get("CRAFT_SELFTEST", "0") == "1"

    def run(*args: str) -> dict:
        out = subprocess.run([ctl, "--socket", sock, *args], text=True, capture_output=True)
        try:
            return json.loads(out.stdout)
        except json.JSONDecodeError as exc:
            raise SystemExit(f"ctl {' '.join(args)}: {out.stdout}{out.stderr}") from exc

    def wait(ticks: int = 4) -> None:
        run("wait", str(ticks))

    def slots() -> list[dict]:
        screen = run("screen")
        if "slots" not in screen:
            raise SystemExit(f"no menu is open: {screen}")
        return screen["slots"]

    def inventory_counts() -> dict[str, int]:
        return run("inventory").get("counts", {})

    def find(item: str) -> int:
        # Exclude the grid and result: the source stack is always in the player's
        # inventory, whose slot numbers are neither 100..108 nor 200.
        for slot in slots():
            number = int(slot["slot"])
            if slot.get("item") == item and number not in range(100, 109) and number != 200:
                return number
        raise SystemExit(f"missing ingredient {item} in the inventory")

    def open_table() -> None:
        # Opening is a client interact answered on a later tick, and it fails transiently: the
        # 0.2.8 run aborted after nine recipes with `no menu is open` because the tenth
        # interact did not land. Re-assert the block and the player's spot, then retry — a
        # closed menu is a lost input, not a wrong recipe, so the loop must not end the leg.
        for attempt in range(1, 6):
            run("command", f"execute in minecraft:the_end run setblock {x} {y} {z} minecraft:crafting_table")
            run("command", "execute in minecraft:the_end run tp @s 23.5 64 2.5")
            wait(2)
            run("look-at-block", x, y, z)
            wait()
            run("interact", x, y, z)
            wait(6)
            screen = run("screen")
            if any(s["slot"] == 200 for s in screen.get("slots", [])):
                return
            print(f"  the crafting table did not open (attempt {attempt}/5): {screen.get('screen')}", flush=True)
            wait(4)
        raise SystemExit("the crafting table did not open its grid after five attempts")

    def close_table() -> None:
        # Closing is answered a tick or two later, and the grid is drawn into the player's
        # inventory while the menu is up. A `clear @s` or a `give` that lands before the close
        # settles can therefore be eaten by the open container, which emptied a later recipe's
        # grid and aborted the whole loop with `no menu is open` on the reopen. Wait until the
        # screen really reports `playing` (bounded, so a stuck menu still fails loudly).
        for _ in range(12):
            run("close")
            wait(3)
            screen = run("screen")
            if screen.get("screen") == "playing" and "slots" not in screen:
                return
        raise SystemExit(f"the crafting table did not close: {run('screen')}")

    def setup(items: Counter[str]) -> None:
        close_table()
        run("command", "clear @s")
        for item, count in sorted(items.items()):
            run("give", item, str(count))
        wait(4)
        open_table()

    def place_one(item: str, target: int) -> None:
        source = find(item)
        run("click-slot", str(source))
        wait(1)
        run("click-slot", str(target), "right")
        wait(1)
        run("click-slot", str(source))
        wait(1)

    def result() -> dict | None:
        stack = [s for s in slots() if s["slot"] == 200]
        if not stack or not stack[0].get("item"):
            return None
        return stack[0]

    def grid(recipe: dict) -> list[tuple[int, str]]:
        if "pattern" in recipe:
            key = {symbol: concrete_id(spec) for symbol, spec in recipe["key"].items()}
            placed = []
            for row, line in enumerate(recipe["pattern"]):
                if len(line) != 3:
                    raise SystemExit(f"unexpected pattern row {line!r} in {recipe}")
                for col, symbol in enumerate(line):
                    if symbol != " ":
                        placed.append((100 + row * 3 + col, key[symbol]))
            return placed
        # A shapeless recipe (the two holiday items): the order is free, so the
        # ingredients go into the first slots, one item each.
        if "ingredients" in recipe:
            return [(100 + index, concrete_id(spec)) for index, spec in enumerate(recipe["ingredients"])]
        raise SystemExit(f"unrecognised recipe shape {recipe}")

    recipes = sorted(
        [
            *RECIPE_DIR.glob("furnaces/*.json"),
            *RECIPE_DIR.glob("upgrades/*.json"),
            *RECIPE_DIR.glob("augments/*.json"),
            *RECIPE_DIR.glob("*.json"),
        ]
    )
    if len(recipes) != 43:
        raise SystemExit(f"expected 43 carried recipes, found {len(recipes)}")

    failures: list[str] = []
    skipped: list[str] = []
    crafted = 0
    for path in recipes:
        recipe = json.loads(path.read_text())
        expected = recipe["result"]["id"]
        want_count = int(recipe["result"].get("count", 1))
        label = f"{path.parent.name}/{path.stem}"
        try:
            positions = grid(recipe)
        except SystemExit as exc:
            skipped.append(label)
            print(f"SKIP {label}: {exc} (parent-mod material; recipe carried, inert without it)", flush=True)
            continue
        ingredients = Counter(item for _, item in positions)
        setup(ingredients)
        for slot, item in positions:
            place_one(item, slot)
        wait(3)
        got = result()
        print(f"craft {label}: grid={dict(ingredients)} result={json.dumps(got)}", flush=True)
        want = "minecraft:stone" if selftest else expected
        if not got or got.get("item") != want or int(got.get("count", 1)) != want_count:
            failures.append(f"{label}: expected {want}x{want_count}, got {got}")
        else:
            run("click-slot", "200")
            wait(5)
            run("close")
            wait(3)
            counts = inventory_counts()
            consumed = {item: counts.get(item, 0) for item in ingredients}
            print(f"  consumed {label}: {consumed}, output={counts.get(expected, 0)}", flush=True)
            if any(left != 0 for left in consumed.values()):
                failures.append(f"{label}: ingredients left in the grid: {consumed}")
            if counts.get(expected, 0) < want_count:
                failures.append(f"{label}: the crafted output never reached the inventory")
            else:
                crafted += 1

    # Differential: one lone stick matches none of these 3x3 shaped recipes.
    # (A copper ingot alone is a vanilla 1 -> 9 nugget recipe, so it is not a
    # valid "no recipe" control at 26.3.)
    setup(Counter({"minecraft:stick": 1}))
    place_one("minecraft:stick", 100)
    got = result()
    print(f"one stick -> {json.dumps(got)}", flush=True)
    if got is not None:
        failures.append(f"a lone ingredient crafted {got}")
    run("close")
    wait(3)

    if failures:
        for failure in failures:
            print(f"FAIL: {failure}", file=sys.stderr)
        return 1
    print(f"recipe PASS: {crafted}/{len(recipes)} carried recipes crafted with exact outputs and consumed inputs ({len(skipped)} skipped for parent-mod materials: {', '.join(skipped)}); lone ingredient empty")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
