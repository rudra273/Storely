"""Cuts the AI image sheets into pictures.

Run: python3 UI/image-style/build_sheets.py   (needs Pillow)
"""
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path
from PIL import Image

HERE = Path(__file__).parent
ASSETS = HERE.parent.parent / "assets"
ICONS = ["record-payment", "add-item", "purchases", "expenses", "day-book", "reports", "labels", "bills"]
BANNERS = ["voice", "photo", "premium", "staff", "web", "ask"]
SHEETS = [
    (HERE / "sheets/billing-sheet.png", "3d", ICONS, 4, 256),
    (HERE / "sheets/billing-sheet-flat.png", "flat", ICONS, 4, 256),
    (HERE / "sheets/shop-banners.png", "banners-3d", BANNERS, 3, 512),
    (HERE / "sheets/shop-banners-v2.png", "banners-flat", BANNERS, 3, 512),
]


def gap(lines, lo, hi):
    """Emptiest position near a cell border: (index, alpha there)."""
    i = min(range(lo, hi), key=lambda k: (lines[k], abs(k - (lo + hi) // 2)))
    return i, lines[i]


def cut(path, out, names, cols, size):
    im = Image.open(path).convert("RGBA")
    # Drop faint haze and the colour hidden under clear pixels.
    a = im.getchannel("A").point(lambda v: 0 if v < 10 else v)
    im.putalpha(a)
    im = Image.composite(im, Image.new("RGBA", im.size), a.point(lambda v: 255 if v else 0))
    W, H = im.size
    rowmax = [a.crop((0, y, W, y + 1)).getextrema()[1] for y in range(H)]
    mid, leak = gap(rowmax, H // 2 - 70, H // 2 + 70)
    leaks = [leak]
    (HERE / out).mkdir(exist_ok=True)
    for r, (y0, y1) in enumerate([(0, mid), (mid, H)]):
        colmax = [a.crop((x, y0, x + 1, y1)).getextrema()[1] for x in range(W)]
        xs = [0]
        for c in range(1, cols):
            x, leak = gap(colmax, W * c // cols - 50, W * c // cols + 50)
            xs.append(x)
            leaks.append(leak)
        xs.append(W)
        for c in range(cols):
            cell = im.crop((xs[c], y0, xs[c + 1], y1))
            cell = cell.crop(cell.getchannel("A").getbbox())
            side = round(max(cell.size) * 1.04)
            sq = Image.new("RGBA", (side, side))
            sq.paste(cell, ((side - cell.width) // 2, (side - cell.height) // 2))
            sq = sq.convert("RGBa").resize((size, size), Image.LANCZOS).convert("RGBA")
            f = HERE / out / f"{names[r * cols + c]}.webp"
            sq.save(f, quality=88, method=4)
            print(out, f.name, cell.size, f.stat().st_size)
    print(out, "alpha", im.getchannel("A").getextrema(), "alpha on cut lines", leaks)


if __name__ == "__main__":
    with ProcessPoolExecutor(4) as pool:  # one process per sheet
        for job in [pool.submit(cut, *sheet) for sheet in SHEETS]:
            job.result()
