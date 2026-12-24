"""Cuts sheets/more-icons.png into the six More icons, with dark copies.

Run: python3 UI/image-style/build_more_icons.py
"""
from pathlib import Path

from PIL import Image

from build_dark import lift

HERE = Path(__file__).parent
OUT = HERE.parents[1] / "assets/pictures/icons"
NAMES = ["whatsapp", "website", "staff", "web", "referral", "calculator"]  # row by row
SIZE, PAD = 256, 5

sheet = Image.open(HERE / "sheets/more-icons.png").convert("RGBA")
# The sheet tops out at 254 and has faint specks between the icons.
sheet.putalpha(sheet.getchannel("A").point(lambda a: 0 if a < 12 else 255 if a > 250 else a))
w, h = sheet.width // 3, sheet.height // 2
for i, name in enumerate(NAMES):
    x, y = i % 3 * w, i // 3 * h
    cell = sheet.crop((x, y, x + w, y + h))
    box = cell.getchannel("A").point(lambda a: 255 * (a > 60)).getbbox()
    assert box[0] > 0 and box[1] > 0 and box[2] < w and box[3] < h, f"{name} touches its cell edge {box}"
    icon = cell.crop(box)
    icon.thumbnail((SIZE - 2 * PAD, SIZE - 2 * PAD), Image.LANCZOS)
    out = Image.new("RGBA", (SIZE, SIZE))
    out.paste(icon, ((SIZE - icon.width) // 2, (SIZE - icon.height) // 2))
    out.save(OUT / f"{name}.webp", quality=88, method=6)
    out.putdata([lift(p) for p in out.getdata()])
    out.save(OUT / "dark" / f"{name}.webp", quality=88, method=6)
    print(name, icon.size)
