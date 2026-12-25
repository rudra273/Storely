"""Cuts sheets/more-icons.png into the six My business icons, gives each its
own colour, and makes the dark copies.

Run: python3 UI/image-style/build_more_icons.py
"""
import colorsys
from pathlib import Path

from PIL import Image

from build_dark import lift

HERE = Path(__file__).parent
OUT = HERE.parents[1] / "assets/pictures/icons"
NAMES = ["whatsapp", "website", "staff", "web", "referral", "calculator"]  # row by row
SIZE, PAD = 256, 5
# New hue (0 to 1) for the yellow parts. WhatsApp keeps its yellow megaphone
# and gets a green bubble instead of the charcoal one.
HUES = {"website": 0.60, "staff": 0.71, "web": 0.485, "referral": 0.95, "calculator": 0.07}
BUBBLE = (34, 178, 92)


def on_coin(x, y):
    """The gold coin on the gift picture keeps its colour."""
    return ((x - 192.5) / 59) ** 2 + ((y - 182) / 65) ** 2 <= 1


def recolour(name, x, y, px):
    r, g, b, a = px
    if not a:
        return px
    h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
    if name == "whatsapp":
        if max(r, g, b) - min(r, g, b) > 30 or v > 0.8:
            return px
        part = min(1, (0.8 - v) / 0.4)  # light edge pixels change less
        light = min(1.25, 0.55 + 0.45 * v / 0.243)
        return *(round(min(255, c * light) * part + o * (1 - part)) for c, o in zip(BUBBLE, (r, g, b))), a
    if not 0.06 < h < 0.2 or s < 0.27 or (name == "referral" and on_coin(x, y)):
        return px
    return *(round(c * 255) for c in colorsys.hsv_to_rgb(HUES[name], s * 0.78, v * 0.95)), a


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
    out.putdata([recolour(name, i % SIZE, i // SIZE, p) for i, p in enumerate(out.getdata())])
    out.save(OUT / f"{name}.webp", quality=88, method=6)
    out.putdata([lift(p) for p in out.getdata()])
    out.save(OUT / "dark" / f"{name}.webp", quality=88, method=6)
    print(name, icon.size)
