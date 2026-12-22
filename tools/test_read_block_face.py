#!/usr/bin/env python3
"""The family rule of the pixel legs, as a unit test of the reader.

`read-block-face.py` is what turns an ironfurnaces screenshot into a verdict, so the rules
"the plain front is not warm, the smoke front is warmer, the blast front neutral and
brighter, the spooky front warmer still, the xmas front redder with g at or below b" are
pinned here on synthetic frames drawn from the carried textures - the
same 204 px face the in-game frames carry, on a flat background. It is the unit half of
the hosted in-game assertions (tools/e2e.sh), runnable without a game:

    python3 tools/test_read_block_face.py

The RGB directions come from the textures themselves (middle 50 %, the region the reader
samples), never from a captured frame: a test derived from the picture would pass on any
picture.
"""

from __future__ import annotations

import os
import re
import subprocess
import sys
import tempfile

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
PORT = os.path.dirname(HERE)
READER = os.path.join(HERE, "read-block-face.py")
TEXTURES = os.path.join(PORT, "assets", "ironfurnaces", "textures", "block")
FACE = 204
FRAME = (1280, 720)
BG = (70, 110, 200)


def frame(texture: str, path: str) -> None:
    """Draw the 16x16 texture as a 204 px face at the frame centre, on a flat background."""
    tex = Image.open(os.path.join(TEXTURES, texture + ".png")).convert("RGB")
    image = Image.new("RGB", FRAME, BG)
    image.paste(tex.resize((FACE, FACE), Image.NEAREST), ((FRAME[0] - FACE) // 2, (FRAME[1] - FACE) // 2))
    image.save(path)


def read(path: str) -> tuple[int, list[float], int]:
    """Run the reader and return (exit code, share triple, median sum)."""
    out = subprocess.run([sys.executable, READER, path], capture_output=True, text=True)
    code = out.returncode
    if code != 0:
        return code, [], 0
    line = out.stdout.strip()
    share = [float(v) for v in re.search(r"share=([0-9.]+),([0-9.]+),([0-9.]+)", line).groups()]
    median = [int(v) for v in re.search(r"median=([0-9]+),([0-9]+),([0-9]+)", line).groups()]
    return code, share, sum(median)


def main() -> int:
    failures = []
    with tempfile.TemporaryDirectory() as tmp:
        shots = {}
        for name in (
            "iron_furnace_front",
            "iron_furnace_front_smoke",
            "iron_furnace_front_blast",
            "spooky_furnace_front",
            "xmas_furnace_front",
        ):
            path = os.path.join(tmp, name + ".png")
            frame(name, path)
            shots[name] = read(path)
            print(f"{name}: exit={shots[name][0]} share={[round(s, 3) for s in shots[name][1]]} median_sum={shots[name][2]}")

        plain_code, plain, plain_sum = shots["iron_furnace_front"]
        smoke_code, smoke, _ = shots["iron_furnace_front_smoke"]
        blast_code, blast, blast_sum = shots["iron_furnace_front_blast"]
        spooky_code, spooky, _ = shots["spooky_furnace_front"]
        xmas_code, xmas, _ = shots["xmas_furnace_front"]

        def warm_delta(face: list[float]) -> float:
            """(r-b) of the face minus the plain baseline's - the e2e's light-cancelling rule."""
            return (face[0] - face[2]) - (plain[0] - plain[2])

        if plain_code != 0:
            failures.append(f"the plain front was not read (exit {plain_code})")
        elif not plain[0] - plain[2] <= 0.05:
            failures.append(f"the plain front reads warm: {plain}")
        if smoke_code != 0:
            failures.append(f"the smoke front was not read (exit {smoke_code})")
        elif not smoke[0] - smoke[2] >= 0.05:
            failures.append(f"the smoke front is not warm: {smoke}")
        if blast_code != 0:
            failures.append(f"the blast front was not read (exit {blast_code})")
        else:
            if max(blast) - min(blast) > 0.10:
                failures.append(f"the blast front is not neutral: {blast}")
            if not blast_sum >= plain_sum * 1.10:
                failures.append(f"the blast front is not brighter than plain: {blast_sum} vs {plain_sum}")
        if spooky_code != 0:
            failures.append(f"the spooky front was not read (exit {spooky_code})")
        elif not warm_delta(spooky) >= 0.15:
            failures.append(f"the spooky front is not warmer than plain by 0.15: delta {warm_delta(spooky):.3f}")
        if xmas_code != 0:
            failures.append(f"the xmas front was not read (exit {xmas_code})")
        else:
            if not warm_delta(xmas) >= 0.20:
                failures.append(f"the xmas front is not redder than plain by 0.20: delta {warm_delta(xmas):.3f}")
            if not xmas[1] - xmas[2] <= 0.08:
                failures.append(f"the xmas front keeps g above b (the spooky face's shape): {xmas}")

        sky = os.path.join(tmp, "sky.png")
        Image.new("RGB", FRAME, BG).save(sky)
        sky_code, _, _ = read(sky)
        if sky_code != 3:
            failures.append(f"a world-only frame returned {sky_code}, want 3 (no face under the centre)")

    if failures:
        for failure in failures:
            print("FAIL:", failure, file=sys.stderr)
        return 1
    print("PASS: the reader's type-face rule holds on synthetic frames from the carried textures")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
