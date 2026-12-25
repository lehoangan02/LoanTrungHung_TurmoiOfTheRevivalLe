#!/usr/bin/env python3
"""Turns text grids into sprites in the game's own colors, and checks them.

    python3 Tools/Art/art.py build            every sprites/*.txt -> .png beside it, checked
    python3 Tools/Art/art.py check a.png ...  check any image
    python3 Tools/Art/art.py preview out.png a.png ...
                                              color, gray and black-and-white, on dark and light

One letter is one pixel, "." is see-through, and "---" on its own line starts the next frame.
Needs Pillow. See Documents/Research/generating-art.md for the style rules.
"""
import sys
from pathlib import Path

from PIL import Image

# Letter: (color, where it comes from). All of them are already in the game's art.
PALETTE = {
    "K": ("000000", "every outline"),
    "E": ("3b302e", "soldier hat, dark"),
    "P": ("483b4f", "soldier sash"),
    "T": ("314840", "soldier trousers, dark"),
    "G": ("3d5c4a", "soldier trousers"),
    "L": ("4b7a5f", "soldier trousers, light"),
    "B": ("5a6e89", "soldier collar"),
    "R": ("9d4e3d", "soldier shirt"),
    "N": ("655545", "soldier hat"),
    "O": ("b57c5e", "lever, axle"),
    "S": ("d3b988", "skin"),
    "C": ("cdc6b9", "lever slot"),
    "D": ("8a6f30", "straw, dark"),
    "A": ("d98c46", "straw, orange"),
    "Y": ("f0c656", "straw"),
    "V": ("fdf197", "straw, light"),
    "H": ("595652", "spikes"),
    "M": ("858187", "spike block"),
    "W": ("ffffff", "highlights"),
}
RGB = {k: tuple(bytes.fromhex(v[0])) for k, v in PALETTE.items()}
ROOM = (0x4C, 0x34, 0x2E)  # wall of the cannon rooms
LIGHT = (0xB0, 0xAE, 0xA7)  # Ball Drop background


def brightness(color):
    """0 is black, 1 is white, as WCAG measures it."""
    r, g, b = (c / 255 / 12.92 if c / 255 <= 0.03928 else ((c / 255 + 0.055) / 1.055) ** 2.4 for c in color[:3])
    return 0.2126 * r + 0.7152 * g + 0.0722 * b


def contrast(a, b):
    hi, lo = sorted((brightness(a), brightness(b)), reverse=True)
    return (hi + 0.05) / (lo + 0.05)


def load(path):
    """Text grid -> list of frames, all the same size."""
    frames, rows = [], []
    for line in Path(path).read_text().splitlines() + ["---"]:
        line = line.rstrip()
        if line == "---":
            if rows:
                frames.append(rows)
            rows = []
        elif line and not line.startswith("#"):
            rows.append(line)
    w, h = max(len(r) for f in frames for r in f), max(map(len, frames))
    out = []
    for n, rows in enumerate(frames, 1):
        im = Image.new("RGBA", (w, h))
        for y, row in enumerate(rows):
            if len(row) != w:
                raise SystemExit(f"{path}: frame {n} row {y + 1} is {len(row)} wide, not {w}")
            for x, ch in enumerate(row):
                if ch != ".":
                    im.putpixel((x, y), RGB[ch] + (255,))
        out.append(im)
    return out


def edge_pixels(im):
    px, (w, h) = im.load(), im.size
    for y in range(h):
        for x in range(w):
            if px[x, y][3] and any(
                not (0 <= a < w and 0 <= b < h) or not px[a, b][3]
                for a, b in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1))
            ):
                yield px[x, y]


def check(im):
    """Problems that would make the sprite look out of place."""
    problems = []
    pixels = [p for p in im.getdata() if p[3]]
    colors = {p[:3] for p in pixels}
    if any(p[3] != 255 for p in pixels):
        problems.append("has half see-through pixels (blurry edges)")
    strangers = colors - set(RGB.values())
    if strangers:
        problems.append(f"{len(strangers)} colors are not in the palette")
    if len(colors) > 10:
        problems.append(f"{len(colors)} colors (the game's small sprites use 2 to 9, plus black)")
    edge = list(edge_pixels(im))
    dark = sum(brightness(p) < 0.02 for p in edge) / len(edge)
    if dark < 0.9:
        problems.append(f"only {dark:.0%} of the edge is a dark outline")
    inside = [p for p in pixels if brightness(p) >= 0.02]
    if inside and max(brightness(p) for p in inside) < 0.3:
        problems.append("nothing bright inside, so it disappears on dark rooms")
    return problems


def one_bit(im, offset=(0, 0)):
    """Dark -> black, bright -> white. Only shirt-like tones in between get a checkerboard, fixed to the screen."""
    out = Image.new("RGBA", im.size)
    for y in range(im.height):
        for x in range(im.width):
            p = im.getpixel((x, y))
            if p[3]:
                b = brightness(p)
                on = b >= 0.2 or (b >= 0.12 and (x + offset[0] + y + offset[1]) % 2)
                out.putpixel((x, y), (255, 255, 255, 255) if on else (0, 0, 0, 255))
    return out


def rim(im, color=(255, 255, 255, 255)):
    """Adds a 1 pixel line around the sprite. For dark rooms, where a black outline is lost."""
    out = Image.new("RGBA", (im.width + 2, im.height + 2))
    solid = Image.new("RGBA", im.size, color)
    for dx, dy in ((0, 1), (2, 1), (1, 0), (1, 2)):
        out.paste(solid, (dx, dy), im)
    out.paste(im, (1, 1), im)
    return out


def gray(im):
    out = im.copy()
    out.putdata([(lambda v: (v, v, v, p[3]))(round(brightness(p) ** (1 / 2.2) * 255)) for p in im.getdata()])
    return out


def preview(images, scale=4, gap=6):
    w = sum(i.width + 2 + gap for i in images) + gap
    h = max(i.height for i in images) + 2 + 2 * gap
    sheet = Image.new("RGBA", (w * 2, h * 3))
    for col, (back, outlined) in enumerate(((ROOM, True), (LIGHT, False))):
        for row in range(3):
            if row == 1:
                back_now = gray(Image.new("RGBA", (1, 1), back + (255,))).getpixel((0, 0))
            else:
                back_now = back + (255,) if row == 0 else ((0, 0, 0, 255) if outlined else (255, 255, 255, 255))
            panel, x = Image.new("RGBA", (w, h), back_now), gap
            for im in images:
                y = h - gap - im.height - 1
                shown = one_bit(im, (x, y)) if row == 2 else im
                shown = rim(shown) if outlined else shown
                if row == 1:
                    shown = gray(shown)
                panel.paste(shown, (x, y - (1 if outlined else 0)), shown)
                x += im.width + 2 + gap
            sheet.paste(panel, (col * w, row * h))
    return sheet.resize((sheet.width * scale, sheet.height * scale), Image.NEAREST)


def main(args):
    if args[:1] == ["build"]:
        bad = 0
        for path in sorted((Path(__file__).parent / "sprites").glob("*.txt")):
            frames = load(path)
            w, h = frames[0].size
            strip = Image.new("RGBA", (w * len(frames), h))
            for i, frame in enumerate(frames):
                strip.paste(frame, (i * w, 0))
            strip.save(path.with_suffix(".png"))
            problems = sorted({p for f in frames for p in check(f)})
            bad += bool(problems)
            print(f"{path.stem}: {len(frames)} x {w}x{h}  {'; '.join(problems) or 'ok'}")
        return bad
    if args[:1] == ["check"] and len(args) > 1:
        for a in args[1:]:
            print(f"{a}: {'; '.join(check(Image.open(a).convert('RGBA'))) or 'ok'}")
        return 0
    if args[:1] == ["preview"] and len(args) > 2:
        preview([Image.open(a).convert("RGBA") for a in args[2:]]).convert("RGB").save(args[1])
        return 0
    print(__doc__)
    return 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
