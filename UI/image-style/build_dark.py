"""Dark-mode copies of 3D icons: lifts charcoal parts, leaves colours alone.

Run after build_compare.py: python3 UI/image-style/build_dark.py
"""
from pathlib import Path
from PIL import Image

HERE = Path(__file__).parent
NAMES = ["reports", "expenses"]  # the only two that get lost on dark tiles
FLOOR, TOP = 100, 175  # black becomes FLOOR; TOP and brighter stay as they are


def lift(px):
    r, g, b, a = px
    hi, lo = max(r, g, b), min(r, g, b)
    if not a or hi >= TOP:
        return px
    grey = max(0.0, min(1.0, (60 - (hi - lo)) / 30))  # 1 = neutral, 0 = coloured
    add = (FLOOR - hi * FLOOR / TOP) * grey
    return round(r + add), round(g + add), round(min(255, b + add * 1.06)), a


if __name__ == "__main__":
    out = HERE / "3d-dark"
    out.mkdir(exist_ok=True)
    for n in NAMES:
        im = Image.open(HERE / "3d" / f"{n}.webp").convert("RGBA")
        im.putdata([lift(p) for p in im.getdata()])
        im.save(out / f"{n}.webp", quality=88, method=4)
