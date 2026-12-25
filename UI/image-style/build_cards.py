"""Makes the Premium business card backgrounds from the generated pictures.

Run: python3 UI/image-style/build_cards.py
"""
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).parents[2]
SRC, OUT = ROOT / "UI/image-style/sheets/cards", ROOT / "assets/pictures/cards"
# Source, app name, and the faint vertical line to hide: the plain area from
# x0 to x1 is shaded little by little to the colour on the line's other side.
CARDS = [
    ("01-jaipur-arches", "jaipur", (300, 1114, (-1, -2, -3))),
    ("02-emerald-jaali", "emerald", (0, 109, (-1, -4, -3))),
    ("03-indigo-paisley", "indigo", None),
    ("04-charcoal-lotus", "lotus", None),
    ("05-yellow-rangoli", "rangoli", (300, 1076, (-1, -2, -13))),
]

OUT.mkdir(parents=True, exist_ok=True)
for src, name, line in CARDS:
    im = Image.open(SRC / f"{src}.png").convert("RGB")
    if line:
        x0, x1, change = line
        px = im.load()
        for x in range(x0, x1):
            t = (x - x0) / (x1 - x0)
            for y in range(im.height):
                # A fixed scatter, so the shading has no steps.
                d = ((x * 7 + y * 13) % 16) / 16
                px[x, y] = tuple(max(0, int(c + k * t + d)) for c, k in zip(px[x, y], change))
    im = im.resize((1400, 800), Image.LANCZOS)
    im.save(OUT / f"{name}.webp", quality=88, method=6)
    print(name, (OUT / f"{name}.webp").stat().st_size // 1024, "KB")
