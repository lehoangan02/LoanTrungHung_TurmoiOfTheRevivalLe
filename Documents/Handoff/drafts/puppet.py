"""Draft poses for the cast: limbs as thick lines with a 1 pixel outline, parts as letter grids.
The result is a letter grid per frame, which is then the real source and gets fixed by hand."""
import math
import sys

import os, tempfile
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..", "Tools", "Art"))
import art  # noqa: E402
from PIL import Image, ImageDraw  # noqa: E402

OUT = os.path.join(tempfile.gettempdir(), "cast", "")


class Canvas:
    def __init__(self, w, h):
        self.w, self.h, self.px = w, h, {}

    def put(self, x, y, c):
        if 0 <= x < self.w and 0 <= y < self.h:
            self.px[(x, y)] = c

    def stamp(self, grid, ox, oy):
        for y, row in enumerate(grid):
            for x, c in enumerate(row):
                if c not in ". ":
                    self.put(ox + x, oy + y, c)

    def part(self, fill, outline="K", skip=()):
        """fill: {(x, y): letter}. Outline goes round it, except at the pixels in skip."""
        for x, y in fill:
            for a, b in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                if (a, b) not in fill and (a, b) not in skip:
                    self.put(a, b, outline)
        for (x, y), c in fill.items():
            self.put(x, y, c)

    def rows(self):
        return ["".join(self.px.get((x, y), ".") for x in range(self.w)) for y in range(self.h)]


def r(v):
    return int(math.floor(v + 0.5))


def limb(points, widths, main, shade=None, light=None):
    """Thick line through the points. widths: one per segment. Steep parts use rows, flat ones columns."""
    fill = {}
    for (x0, y0), (x1, y1), w in zip(points, points[1:], widths):
        dx, dy = x1 - x0, y1 - y0
        n = max(abs(r(y1) - r(y0)), abs(r(x1) - r(x0)), 1)
        for i in range(n + 1):
            x, y = x0 + dx * i / n, y0 + dy * i / n
            if abs(dy) >= abs(dx):
                a = r(x - (w - 1) / 2)
                for k in range(w):
                    fill[(a + k, r(y))] = main
            else:
                a = r(y - (w - 1) / 2)
                for k in range(w):
                    fill[(r(x), a + k)] = main
    if shade:
        for x, y in list(fill):
            if (x + 1, y) not in fill:
                fill[(x, y)] = shade
    if light:
        for x, y in list(fill):
            if (x - 1, y) not in fill and fill[(x, y)] == main:
                fill[(x, y)] = light
    return fill


def ik(hip, foot, a, b, bend=1):
    """Knee position for a thigh of length a and a shin of length b. bend=1 bends towards the right."""
    dx, dy = foot[0] - hip[0], foot[1] - hip[1]
    d = max(min(math.hypot(dx, dy), a + b - 1e-6), abs(a - b) + 1e-6)
    s = d / (math.hypot(dx, dy) or 1)
    dx, dy = dx * s, dy * s
    k = (a * a - b * b + d * d) / (2 * d)
    h = math.sqrt(max(a * a - k * k, 0))
    return hip[0] + dx * k / d + bend * h * dy / d, hip[1] + dy * k / d - bend * h * dx / d


def image(rows):
    im = Image.new("RGBA", (len(rows[0]), len(rows)))
    for y, row in enumerate(rows):
        for x, c in enumerate(row):
            if c != ".":
                im.putpixel((x, y), art.RGB[c] + (255,))
    return im


def save_txt(path, comment, frames):
    text = "".join("# " + line + "\n" for line in comment) + "\n---\n".join("\n".join(f) for f in frames) + "\n"
    open(path, "w").write(text)


def sheet(frames, path, scale=8, ground=None, cols=None, back=(176, 174, 167, 255)):
    ims = [image(f) for f in frames]
    w, h = ims[0].size
    cols = cols or len(ims)
    n = (len(ims) + cols - 1) // cols
    out = Image.new("RGBA", ((w + 1) * cols + 1, (h + 1) * n + 1), (120, 118, 112, 255))
    for i, im in enumerate(ims):
        x, y = 1 + (i % cols) * (w + 1), 1 + (i // cols) * (h + 1)
        cell = Image.new("RGBA", (w, h), back)
        if ground is not None:
            for a in range(w):
                for b in range(ground + 1, h):
                    cell.putpixel((a, b), (150, 140, 120, 255))
        cell.alpha_composite(im)
        out.paste(cell, (x, y))
    out = out.resize((out.width * scale, out.height * scale), Image.NEAREST).convert("RGB")
    out.save(path)
    return out.size


def world(frames, path, step, scale=4, ground=None, loops=1, back=(176, 174, 167, 255)):
    """Every frame drawn where it would be in the level, one per line. A planted foot must stay in its column."""
    ims = [image(f) for f in frames] * loops
    w, h = ims[0].size
    out = Image.new("RGBA", (w + step * (len(ims) - 1) + 2, (h + 1) * len(ims)), back)
    d = ImageDraw.Draw(out)
    for x in range(0, out.width, 10):
        d.line((x, 0, x, out.height), fill=(160, 158, 150, 255))
    for i, im in enumerate(ims):
        out.alpha_composite(im, (i * step, i * (h + 1)))
    out.resize((out.width * scale, out.height * scale), Image.NEAREST).convert("RGB").save(path)
