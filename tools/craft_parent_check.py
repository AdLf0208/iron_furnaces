#!/usr/bin/env python3
"""Craft the two allthemodium parent-material recipes in a real crafting table.

These are the recipes the main ``craft_check.py`` leg skips by name in the
ironfurnaces-only game: their tags have no member there. This leg runs in a
game that additionally loads the allthemodium port's content package
(``ports/allthemodium/allthemodium.hmod``, read-only), which provides
``c:ingots/allthemodium`` -> ``allthemodium:allthemodium_ingot`` and
``c:storage_blocks/allthemodium`` -> ``allthemodium:allthemodium_block``.
Iron Furnaces' own tag files include those ``c:`` tags as optional values, so
``#ironfurnaces:allthemodium_ingots`` / ``#ironfurnaces:allthemodium_corners``
resolve only when the parent package is loaded beside this one.

The pattern and expected output are read from the recipe JSONs in
``data/ironfurnaces/recipe/`` — never invented here. A lone allthemodium
ingot in the grid must match nothing (the differential), and giving a silver
ingot must be refused (no ``c:ingots/silver`` member exists in any port, so
the five silver recipes stay ``blocked(no-parent-surface)``).

``PARENT_SELFTEST=1`` inverts the first expected output, so the leg must
exit 1 (fail-capable). Called by ``tools/e2e-parent-materials.sh``.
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

# Concrete members the parent package provides for this leg's tags. Mirrors
# craft_check.py's CONCRETE table plus the two allthemodium members.
CONCRETE = {
    "ironfurnaces:allthemodium_ingots": "allthemodium:allthemodium_ingot",
    "ironfurnaces:allthemodium_corners": "allthemodium:allthemodium_block",
    "ironfurnaces:netherite_upgrade_crafting": "minecraft:netherite_ingot",
    "c:furnaces/netherite": "ironfurnaces:netherite_furnace",
}

RECIPES = [
    RECIPE_DIR / "furnaces/allthemodium_furnace.json",
    RECIPE_DIR / "upgrades/upgrade_allthemodium.json",
]


def concrete_id(spec: object) -> str:
    if isinstance(spec, dict):
        if "item" in spec:
            return str(spec["item"])
        if "tag" in spec:
            spec = "#" + str(spec["tag"])
    assert isinstance(spec, str), f"unrecognised recipe key {spec!r}"
    key = spec[1:] if spec.startswith("#") else spec
    if key in CONCRETE:
        return CONCRETE[key]
    if ":" in key:
        return key
    raise SystemExit(f"no concrete item mapped for recipe key {spec!r}")


def main() -> int:
    if len(sys.argv) != 6:
        raise SystemExit("usage: craft_parent_check.py SOCK CTL X Y Z")
    sock, ctl, x, y, z = sys.argv[1:6]
    selftest = os.environ.get("PARENT_SELFTEST", "0") == "1"

    def run_raw(*args: str) -> subprocess.CompletedProcess:
        return subprocess.run([ctl, "--socket", sock, *args], text=True, capture_output=True)

    def run(*args: str) -> dict:
        out = run_raw(*args)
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
        for slot in slots():
            number = int(slot["slot"])
            if slot.get("item") == item and number not in range(100, 109) and number != 200:
                return number
        raise SystemExit(f"missing ingredient {item} in the inventory")

    def open_table() -> None:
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
        key = {symbol: concrete_id(spec) for symbol, spec in recipe["key"].items()}
        placed = []
        for row, line in enumerate(recipe["pattern"]):
            if len(line) != 3:
                raise SystemExit(f"unexpected pattern row {line!r} in {recipe}")
            for col, symbol in enumerate(line):
                if symbol != " ":
                    placed.append((100 + row * 3 + col, key[symbol]))
        return placed

    # Silver differential at the item level. Two forms:
    #  - EXPECT_SILVER_PRESENT=1 (three-package game with MI built in): MI's
    #    silver ingot must be giveable.
    #  - default (ironfurnaces+allthemodium only): no silver ingot item
    #    exists, so the vanilla give is refused and the count stays zero.
    if os.environ.get("EXPECT_SILVER_PRESENT", "0") == "1":
        given = run_raw("give", "modern_industrialization:silver_ingot", "1")
        wait(3)
        silver_count = inventory_counts().get("modern_industrialization:silver_ingot", 0)
        print(f"silver present-surface: give modern_industrialization:silver_ingot -> {given.stdout.strip()}{given.stderr.strip()} count={silver_count}", flush=True)
        if silver_count < 1:
            print("FAIL: MI silver ingot not giveable in the three-package game", file=sys.stderr)
            return 1
    else:
        refused = run_raw("give", "minecraft:silver_ingot", "1")
        wait(3)
        silver_count = inventory_counts().get("minecraft:silver_ingot", 0)
        print(f"silver differential: give minecraft:silver_ingot -> {refused.stdout.strip()}{refused.stderr.strip()} count={silver_count}", flush=True)
        if silver_count != 0 or "unknown item" not in (refused.stdout + refused.stderr):
            print("FAIL: a silver ingot item exists after all; the blocked verdict for silver is wrong", file=sys.stderr)
            return 1

    failures: list[str] = []
    crafted = 0
    for index, path in enumerate(RECIPES):
        recipe = json.loads(path.read_text())
        expected = recipe["result"]["id"]
        want_count = int(recipe["result"].get("count", 1))
        label = f"{path.parent.name}/{path.stem}"
        positions = grid(recipe)
        ingredients = Counter(item for _, item in positions)
        setup(ingredients)
        for slot, item in positions:
            place_one(item, slot)
        wait(3)
        got = result()
        print(f"craft {label}: grid={dict(ingredients)} result={json.dumps(got)}", flush=True)
        want = "minecraft:stone" if (selftest and index == 0) else expected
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

    # Differential: one lone allthemodium ingot must not produce either
    # recipe's output. (It does match the parent package's own 1 -> 9 nugget
    # recipe, so "no result at all" would be the wrong assertion here — the
    # same trap craft_check.py documents for copper ingots.)
    setup(Counter({"allthemodium:allthemodium_ingot": 1}))
    place_one("allthemodium:allthemodium_ingot", 100)
    got = result()
    print(f"one allthemodium ingot -> {json.dumps(got)}", flush=True)
    if got is not None and got.get("item") in (
        "ironfurnaces:upgrade_allthemodium",
        "ironfurnaces:allthemodium_furnace",
    ):
        failures.append(f"a lone allthemodium ingot crafted {got}")
    run("close")
    wait(3)
    # And a lone stick matches nothing at all in this grid.
    setup(Counter({"minecraft:stick": 1}))
    place_one("minecraft:stick", 100)
    got = result()
    print(f"one stick -> {json.dumps(got)}", flush=True)
    if got is not None:
        failures.append(f"a lone stick crafted {got}")
    run("close")
    wait(3)

    if failures:
        for failure in failures:
            print(f"FAIL: {failure}", file=sys.stderr)
        return 1
    silver_note = (
        "MI silver ingot giveable (c:ingots/silver member present)"
        if os.environ.get("EXPECT_SILVER_PRESENT", "0") == "1"
        else "silver ingot refused (no c:ingots/silver member)"
    )
    print(
        f"recipe PASS: {crafted}/2 parent-surface recipes crafted with exact outputs and consumed inputs "
        f"(allthemodium_furnace, upgrade_allthemodium); lone allthemodium ingot gives no upgrade/furnace output, lone stick empty; "
        f"{silver_note}"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
