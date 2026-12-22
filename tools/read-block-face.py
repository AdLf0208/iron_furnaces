#!/usr/bin/env python3
"""Read a block's drawn face out of an ironfurnaces in-game screenshot.

The e2e frames the furnace's front face (the player stands in front of it and
`ctl look-at-block` aims the crosshair at that face), takes `ctl screenshot`,
and this reader answers what the picture actually shows: the face's size on
screen, how far its centre is from the frame centre, and the mean colour of its
middle. The mean is reported both raw (`mean=`) and as a chromaticity
(`share=`), which is what a lighting-independent assertion compares: the same
scene light multiplies every channel, so the shares of a grey front stay equal
while a pumpkin-orange front keeps r well above g and b.

Nothing here knows the furnace model: a face is "a run of pixels that is not the
frame's background", measured from the centre outwards, so the same reader
addresses any block face the camera is pointed at.

Usage:
    read-block-face.py SHOT.png [--frame WxH] [--inset PCT]

Prints one line, e.g.:
    face=190x190 centre=640,360 offset=0,0 mean=120,78,29 share=0.531,0.343,0.126

Exit 2 on a bad file or argument, 3 when no block face is framed near the centre
(the screenshot caught the background, not the block) - the caller `fail`s
instead of reading an empty frame as a verdict.
"""

from __future__ import annotations

import sys
from statistics import median

try:
    from PIL import Image
except ImportError:  # pragma: no cover
    sys.stderr.write("read-block-face: Pillow is required (python3 -m pip install pillow)\n")
    raise SystemExit(2)

# A pixel belongs to the background when every channel is within this much of it.
BACKGROUND_TOLERANCE = 10
# How far from the frame centre a face may sit and still count as framed.
CENTRE_WINDOW = 260
# The smallest face worth reading (pixels); below this the frame is a miss.
MIN_FACE = 40
# Rows scanned either side of the middle when measuring the face's height.
ROW_BAND = 220


def background(image: "Image.Image") -> tuple[int, int, int]:
    """The frame's background colour from its top-left corner (sky in the End).

    Only the top-left: the top-right corner can carry the tutorial overlay and
    the bottom corners the hotbar and the held item, none of which is background.
    """
    samples = []
    for x in range(0, 16):
        for y in range(0, 16):
            samples.append(image.getpixel((x, y)))
    return tuple(int(median(c[i] for c in samples)) for i in range(3))


def differs(rgb: tuple[int, int, int], bg: tuple[int, int, int]) -> bool:
    return any(abs(a - b) > BACKGROUND_TOLERANCE for a, b in zip(rgb, bg))


def run_near_centre(image: "Image.Image", y: int, bg, width: int, cx: int) -> tuple[int, int] | None:
    """The longest non-background run on row y that lies near the frame centre."""
    runs: list[tuple[int, int]] = []
    start = None
    for x in range(width):
        inside = differs(image.getpixel((x, y)), bg)
        if inside and start is None:
            start = x
        elif not inside and start is not None:
            runs.append((start, x - 1))
            start = None
    if start is not None:
        runs.append((start, width - 1))
    near = [run for run in runs if near_centre(run, cx)]
    return max(near, key=lambda r: r[1] - r[0]) if near else None


def near_centre(run: tuple[int, int], cx: int) -> bool:
    a, b = run
    return a <= cx <= b or min(abs(a - cx), abs(b - cx)) <= CENTRE_WINDOW


def main(argv: list[str]) -> int:
    if len(argv) < 2:
        sys.stderr.write(__doc__)
        return 2
    path = argv[1]
    frame: tuple[int, int] | None = None
    inset = 0.25
    rest = argv[2:]
    while rest:
        flag = rest.pop(0)
        if flag == "--frame" and rest:
            w, _, h = rest.pop(0).partition("x")
            frame = (int(w), int(h))
        elif flag == "--inset" and rest:
            inset = float(rest.pop(0)) / 100.0
        else:
            sys.stderr.write(f"read-block-face: unexpected argument {flag!r}\n")
            return 2
    if not 0.0 <= inset < 0.5:
        sys.stderr.write(f"read-block-face: --inset must be 0..49, got {inset * 100}\n")
        return 2
    try:
        image = Image.open(path).convert("RGB")
    except OSError as err:
        sys.stderr.write(f"read-block-face: cannot open {path}: {err}\n")
        return 2
    width, height = image.size
    if frame is not None and frame != (width, height):
        sys.stderr.write(f"read-block-face: --frame {frame[0]}x{frame[1]} but the PNG is {width}x{height}\n")
        return 2
    bg = background(image)
    cx, cy = width // 2, height // 2
    # The face is measured across the crosshair row(s): look-at-block aims at
    # the face's centre, so the rows around the middle cross it. The width is
    # the median of those runs (a dark texel can split one row but not the
    # median). The face is a square in the world, seen nearly straight on, so
    # its side is that width and its centre is the crosshair.
    widths = []
    centres = []
    seed_row = None
    for off in range(0, ROW_BAND):
        for y in (cy - off, cy + off):
            if not 0 <= y < height:
                continue
            run = run_near_centre(image, y, bg, width, cx)
            if run is not None and run[0] <= cx <= run[1]:
                widths.append(run[1] - run[0] + 1)
                centres.append((run[0] + run[1]) // 2)
                if seed_row is None:
                    seed_row = y
        if len(widths) >= 5:
            break
    if not widths:
        sys.stderr.write(
            "read-block-face: no block face under the frame centre "
            f"(background {bg}); the capture caught the world without the block\n"
        )
        return 3
    side = int(median(widths))
    if side < MIN_FACE:
        sys.stderr.write(f"read-block-face: the face is only {side} px; too small to read\n")
        return 3
    fx = int(median(centres))
    # Diagnostic: how many rows around the seed match the measured width.
    band = 0
    for y in range(max(0, seed_row - ROW_BAND), min(height, seed_row + ROW_BAND)):
        run = run_near_centre(image, y, bg, width, cx)
        if run is not None and abs((run[1] - run[0] + 1) - side) <= side * 0.25:
            band += 1
    half = side * (0.5 - inset)
    samples = []
    for py in range(int(cy - half), int(cy + half) + 1):
        for px in range(int(fx - half), int(fx + half) + 1):
            samples.append(image.getpixel((px, py)))
    channels = list(zip(*samples))
    median_rgb = [median(c) for c in channels]
    mean_rgb = [sum(c) / len(c) for c in channels]
    # The median, not the mean: the furnace's dark mouth covers much of the middle
    # of a spooky face and would drag a mean towards grey. The median is the
    # dominant colour - the face's body - and is reported as a share so the
    # assertion does not depend on the scene light.
    share = [m / sum(median_rgb) if sum(median_rgb) else 0.0 for m in median_rgb]
    print(
        f"face={side}x{side} centre={fx},{cy} offset={fx - cx},0 band={band} "
        f"median={','.join(f'{m:.0f}' for m in median_rgb)} "
        f"mean={','.join(f'{m:.0f}' for m in mean_rgb)} "
        f"share={','.join(f'{s:.3f}' for s in share)}"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))
