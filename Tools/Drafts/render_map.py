"""Draws the Ball Drop Tiled map (tmx) to a PNG, with collider outlines, for looking at the layout."""
import sys, math
import xml.etree.ElementTree as ET
from pathlib import Path
from PIL import Image, ImageDraw

def render(tmx, out, outlines=True, y0=0, y1=None, scale=2):
    tmx = Path(tmx)
    root = ET.parse(tmx).getroot()
    W, H = int(root.get("width")), int(root.get("height"))
    sets = []
    for ts in root.findall("tileset"):
        img = Image.open((tmx.parent / ts.find("image").get("source")).resolve()).convert("RGBA")
        sets.append((int(ts.get("firstgid")), int(ts.get("tilewidth")), int(ts.get("tileheight")),
                     int(ts.get("spacing") or 0), int(ts.get("columns")), img, ts.get("name")))
    def tile(gid):
        flags = gid >> 29
        g = gid & 0x1FFFFFFF
        best = max((s for s in sets if s[0] <= g), key=lambda s: s[0])
        i = g - best[0]
        tw, th, sp, cols = best[1:5]
        x, y = (i % cols) * (tw + sp), (i // cols) * (th + sp)
        t = best[5].crop((x, y, x + tw, y + th))
        if flags & 1: t = t.transpose(Image.TRANSPOSE)
        if flags & 4: t = t.transpose(Image.FLIP_LEFT_RIGHT)
        if flags & 2: t = t.transpose(Image.FLIP_TOP_BOTTOM)
        return t
    canvas = Image.new("RGBA", (W * 16, H * 16), (176, 174, 167, 255))
    for layer in root.findall("layer"):
        data = [int(v) for v in layer.find("data").text.replace("\n", "").split(",") if v]
        for i, g in enumerate(data):
            if g:
                t = tile(g)
                canvas.paste(t, ((i % W) * 16, (i // W) * 16 + 16 - t.height), t)
    d = ImageDraw.Draw(canvas)
    for grp in root.findall("objectgroup"):
        for o in grp.findall("object"):
            x, y = float(o.get("x")), float(o.get("y"))
            w, h = float(o.get("width") or 0), float(o.get("height") or 0)
            name = grp.get("name")
            if o.get("gid"):
                gid = int(o.get("gid"))
                t = tile(gid)
                rot = float(o.get("rotation") or 0)
                if name == "Stars":
                    canvas.paste(t, (int(x), int(y)), t)
                else:
                    # bottom-left aligned, rotated about (x, y)
                    big = Image.new("RGBA", (64, 64)); big.paste(t, (32, 32 - t.height), t)
                    big = big.rotate(-rot, center=(32, 32), resample=Image.NEAREST)
                    canvas.paste(big, (int(x) - 32, int(y) - 32), big)
            elif outlines:
                col = {"StaticCollidable": (255, 255, 255, 255), "EnemiesCollidable": (255, 0, 0, 255), "BlockerCollidable": (0, 0, 255, 255)}.get(name, (0, 160, 0, 255))
                d.rectangle([x, y, x + w - 1, y + h - 1], outline=col)
    crop = canvas.crop((0, y0, 240, y1 or H * 16))
    dd = ImageDraw.Draw(crop)
    for yy in range((y0 // 80 + 1) * 80, y1 or H * 16, 80):
        dd.text((18, yy - y0), str(yy), fill=(0, 0, 160, 255))
    crop = crop.resize((crop.width * scale, crop.height * scale), Image.NEAREST)
    crop.save(out)
    return crop

if __name__ == "__main__":
    tmx, out = sys.argv[1], sys.argv[2]
    # split tall map into side-by-side columns
    cols = [(140, 740), (740, 1340), (1340, 1940)]
    ims = [render(tmx, out, True, a, b, 2) for a, b in cols]
    sheet = Image.new("RGB", (sum(i.width for i in ims) + 20 * (len(ims) - 1), max(i.height for i in ims)), (30, 30, 30))
    x = 0
    for i in ims:
        sheet.paste(i.convert("RGB"), (x, 0)); x += i.width + 20
    sheet.save(out)
