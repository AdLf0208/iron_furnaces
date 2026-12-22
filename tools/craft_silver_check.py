#!/usr/bin/env python3
"""Craft the two silver parent-material recipes in a real crafting table.

These are recipes the main ``craft_check.py`` leg skips by name in the
ironfurnaces-only game: ``c:ingots/silver`` has no member there. This leg
runs in a game built with BOTH native packages (ironfurnaces plus Modern
Industrialization 0.2.29 at pin 7ec3f5b, read-only input), whose
``c:ingots/silver`` tag names ``modern_industrialization:silver_ingot``.
No silver item is provisioned by this harness beyond giving MI's own.

The pattern and expected output are read from the recipe JSONs in
``data/ironfurnaces/recipe/`` — never invented here. Differentials: giving
MI's silver ingot must succeed here (it is refused in the ironfurnaces-only
game — the red state), and one lone gold ingot in the grid must produce no
silver output.

``PARENT_SELFTEST=1`` inverts the first expected output, so the leg must
exit 1 (fail-capable). Called by ``tools/e2e-silver-materials.sh``.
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
    "c:ingots/silver": "modern_industrialization:silver_ingot",
    "c:furnaces/iron": "ironfurnaces:iron_furnace",
    "c:furnaces/copper": "ironfurnaces:copper_furnace",
    "c:ingots/iron": "minecraft:iron_ingot",
    "c:ingots/copper": "minecraft:copper_ingot",
    "c:ingots/gold": "minecraft:gold_ingot",
    "c:storage_blocks/gold": "minecraft:gold_block",
    "c:glass_blocks/colorless": "minecraft:glass",
    "minecraft:stone_tool_materials": "minecraft:cobblestone",
}

RECIPES = [
    RECIPE_DIR / "furnaces/silver_furnace.json",
    RECIPE_DIR / "upgrades/upgrade_silver2.json",
    RECIPE_DIR / "furnaces/silver_furnace2.json",
    RECIPE_DIR / "upgrades/upgrade_silver.json",
    RECIPE_DIR / "upgrades/upgrade_gold2.json",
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

    # Parent-surface differential: MI's silver ingot must be giveable here.
    # In the ironfurnaces-only game this give is refused as unknown (the red
    # state this leg exists to distinguish).
    given = run_raw("give", "modern_industrialization:silver_ingot", "1")
    wait(3)
    silver_count = inventory_counts().get("modern_industrialization:silver_ingot", 0)
    print(f"silver parent-surface: give modern_industrialization:silver_ingot -> {given.stdout.strip()}{given.stderr.strip()} count={silver_count}", flush=True)
    if silver_count < 1:
        print("FAIL: MI silver ingot not giveable; c:ingots/silver has no member in this game", file=sys.stderr)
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

    # Differential: one lone gold ingot in the silver slots must produce no
    # silver output. (A lone gold ingot may match vanilla's own nugget
    # recipe at 26.3, so the assertion is "no silver result", and the
    # observed result is printed; a null result is the clean form.)
    setup(Counter({"minecraft:gold_ingot": 1}))
    place_one("minecraft:gold_ingot", 100)
    got = result()
    print(f"one gold ingot -> {json.dumps(got)}", flush=True)
    if got is not None and got.get("item") in (
        "ironfurnaces:silver_furnace",
        "ironfurnaces:upgrade_silver2",
        "ironfurnaces:upgrade_silver",
        "ironfurnaces:upgrade_gold2",
    ):
        failures.append(f"a lone gold ingot crafted {got}")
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
    print(
        f"recipe PASS: {crafted}/{len(RECIPES)} silver parent-surface recipes crafted with exact outputs and consumed inputs "
        f"(silver_furnace, upgrade_silver2, silver_furnace2, upgrade_silver, upgrade_gold2); lone gold ingot gives no silver output, lone stick empty; "
        f"MI silver ingot giveable (c:ingots/silver member present)"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
