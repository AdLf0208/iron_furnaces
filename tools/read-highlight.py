#!/usr/bin/env python3
"""Read the ironfurnaces settings panel's drawn highlight out of a screenshot.

The panel paints five 14x14 redstone-mode buttons; each has a 1 px dark edge and a 12x12
inner fill. The inner fill is `screen::button_fill(id, mode)`: the active button is
`BUTTON_ACTIVE` (0xFFD25A, a warm yellow) and every other one `BUTTON_FACE` (0xFF6E6E6E,
grey). So the picture itself says which mode the panel was drawn in — that is what an
`--offscreen` screenshot can prove and a redstone wire cannot.

**Panel units are not screen pixels.** `horizon-ctl ui` reports `gui_size` in GUI-scaled
units (427x240 on this machine) while `ctl screenshot` writes physical pixels (1280x720),
so the panel is drawn at `scale = frame_width / gui_size_width` (2.998 here) from the
origin `((frame - 176*scale)/2, (frame - 166*scale)/2)`. Sampling the GUI coordinates
directly reads a completely different part of the screen — which is exactly the mistake
the first attempt made.

Usage:
    read-highlight.py SHOT.png --gui WxH [--frame WxH] [--require-panel]

Prints one line:
    scale=2.998 origin=376,111 active=ffd25a lit=4 samples=0:6e6e6e,1:6e6e6e,2:6e6e6e,3:6e6e6e,4:ffd25a

`lit` is the comma-joined ids whose sampled pixel is the active fill (empty when none is),
and a sample that is neither the highlight nor the plain face is marked `?` — the caller's
assertion on `lit` decides. Exit 2 on a bad file, bad argument or an unreadable frame, so
the caller `fail`s instead of silently reading nothing.

Each button is sampled at three points on its bottom strip (panel +3/+6/+9 x, +10/+11 y):
below the digit `draw` paints at (+4,+2) and inside the 12x12 fill, so the reading is the
fill's colour rather than a glyph pixel.
"""

from __future__ import annotations

import sys

try:
    from PIL import Image
except ImportError:  # pragma: no cover
    sys.stderr.write("read-highlight: Pillow is required (python3 -m pip install pillow)\n")
    raise SystemExit(2)

# Panel geometry, mirroring src/screen.rs.
PANEL_W = 176.0
PANEL_H = 166.0
MODE_RECTS = [(100.0, 20.0), (118.0, 20.0), (136.0, 20.0), (154.0, 20.0), (100.0, 52.0)]
# Sample offsets inside a button, away from the numeral drawn at (+4, +2).
SAMPLE_OFFSETS = [(dx, dy) for dx in (3.0, 6.0, 9.0) for dy in (10.0, 11.0)]


def is_active(rgb: tuple[int, int, int]) -> bool:
    r, g, b = rgb
    return r > 0xC0 and g > 0x9C and b < 0x90 and r - b > 0x40


def is_face(rgb: tuple[int, int, int]) -> bool:
    r, g, b = rgb
    return max(r, g, b) - min(r, g, b) <= 0x0C and 0x40 < r < 0xA0


def panel_present(
    image: "Image.Image", ox: float, oy: float, scale: float
) -> bool:
    """Whether the frame actually carries the drawn container.

    `ctl screenshot` writes *the next rendered frame*; under `--offscreen` an opened container
    is not always repainted before the capture, and the PNG then holds the plain world. A run
    that sampled such a frame would report "no highlight" about a picture that has no panel at
    all, so the caller checks first. The test is the panel's own backdrop: a large share of
    light, low-chroma pixels inside the rectangle the panel occupies.
    """
    x0 = int(ox + 8 * scale)
    x1 = int(ox + (PANEL_W - 8) * scale)
    y0 = int(oy + 8 * scale)
    y1 = int(oy + (PANEL_H - 8) * scale)
    step = max(1, int(scale))
    total = 0
    light = 0
    for y in range(y0, y1, step):
        for x in range(x0, x1, step):
            r, g, b = image.getpixel((x, y))
            total += 1
            if r > 0x96 and g > 0x96 and b > 0x8C and max(r, g, b) - min(r, g, b) < 0x40:
                light += 1
    # Vanilla's container backdrop covers most of the panel; the End sky does not.
    return total > 0 and light * 100 // total >= 35


def parse_size(text: str) -> tuple[int, int]:
    w, _, h = text.partition("x")
    return int(w), int(h)


def main(argv: list[str]) -> int:
    if len(argv) < 2:
        sys.stderr.write(__doc__)
        return 2
    path = argv[1]
    gui: tuple[int, int] | None = None
    frame: tuple[int, int] | None = None
    require_panel = False
    rest = argv[2:]
    while rest:
        flag = rest.pop(0)
        if flag == "--gui" and rest:
            try:
                gui = parse_size(rest.pop(0))
            except ValueError:
                sys.stderr.write("read-highlight: --gui takes WxH\n")
                return 2
        elif flag == "--frame" and rest:
            try:
                frame = parse_size(rest.pop(0))
            except ValueError:
                sys.stderr.write("read-highlight: --frame takes WxH\n")
                return 2
        elif flag == "--require-panel":
            require_panel = True
        else:
            sys.stderr.write(f"read-highlight: unexpected argument {flag!r}\n")
            return 2
    if gui is None:
        sys.stderr.write("read-highlight: --gui WxH (the ctl ui gui_size) is required\n")
        return 2
    try:
        image = Image.open(path).convert("RGB")
    except OSError as err:
        sys.stderr.write(f"read-highlight: cannot open {path}: {err}\n")
        return 2
    width, height = image.size
    if frame is not None and frame != (width, height):
        sys.stderr.write(
            f"read-highlight: --frame {frame[0]}x{frame[1]} but the PNG is {width}x{height}\n"
        )
        return 2
    if gui[0] <= 0 or gui[1] <= 0:
        sys.stderr.write(f"read-highlight: bad gui size {gui}\n")
        return 2
    scale = width / gui[0]
    ox = (width - PANEL_W * scale) / 2.0
    oy = (height - PANEL_H * scale) / 2.0
    if require_panel and not panel_present(image, ox, oy, scale):
        sys.stderr.write(
            "read-highlight: no container panel in this frame "
            "(the capture caught a frame without the open screen)\n"
        )
        return 3
    lit: list[int] = []
    seen: list[str] = []
    for ident, (bx, by) in enumerate(MODE_RECTS):
        votes = {"active": 0, "face": 0, "other": 0}
        first: tuple[int, int, int] | None = None
        for dx, dy in SAMPLE_OFFSETS:
            px = int(ox + (bx + dx) * scale)
            py = int(oy + (by + dy) * scale)
            if not (0 <= px < width and 0 <= py < height):
                sys.stderr.write(f"read-highlight: sample {ident} at {px},{py} is off frame\n")
                return 2
            rgb = image.getpixel((px, py))
            if first is None:
                first = rgb
            if is_active(rgb):
                votes["active"] += 1
            elif is_face(rgb):
                votes["face"] += 1
            else:
                votes["other"] += 1
        # A button counts as lit only when the highlight wins a majority of its samples, so
        # one antialiased edge pixel cannot flip the verdict.
        if votes["active"] > len(SAMPLE_OFFSETS) / 2:
            lit.append(ident)
            seen.append(f"{ident}:{first[0]:02x}{first[1]:02x}{first[2]:02x}")
        elif votes["face"] > 0:
            seen.append(f"{ident}:{first[0]:02x}{first[1]:02x}{first[2]:02x}")
        else:
            seen.append(f"{ident}:{first[0]:02x}{first[1]:02x}{first[2]:02x}?")
    print(
        f"scale={scale:.3f} origin={ox:.0f},{oy:.0f} active=ffd25a "
        f"lit={','.join(str(i) for i in lit)} samples={','.join(seen)}"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))
