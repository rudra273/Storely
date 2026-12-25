"""Renders the SVG scenes to assets/pictures/art and the line icons to
assets/pictures/line, each with a dark/ copy.

Run: python3 UI/image-style/build_art.py  (needs Google Chrome and Pillow)
"""
import subprocess
import tempfile
from pathlib import Path

from PIL import Image

from build_review import SCENES, scene
from build_svg import THEMES as ICON_THEMES, icons, svg

OUT = Path(__file__).parents[2] / "assets/pictures/art"
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
THEMES = {
    "": {"card": "#fff", "ink": "#16171B", "soft": "#B9BBC1", "ground": "#ECEEF2", "ys": "#FFF1C9"},
    "dark": {"card": "#22252C", "ink": "#F3F4F6", "soft": "#6B7280", "ground": "#1C1E23", "ys": "#3A3220"},
}


def render(items, css, w, h, out):
    """Shoots all [items] (name -> svg) in one page and cuts them apart."""
    with tempfile.TemporaryDirectory() as tmp:
        page, shot = Path(tmp) / "a.html", Path(tmp) / "a.png"
        page.write_text(f"<style>{css}body{{margin:0}}svg{{display:block;width:{w}px;height:{h}px}}</style>" + "".join(items.values()))
        subprocess.run([CHROME, "--headless", "--disable-gpu", "--hide-scrollbars", f"--user-data-dir={tmp}/p",
                        "--default-background-color=00000000", f"--window-size={max(w, 500)},{h * len(items)}",
                        f"--screenshot={shot}", page.as_uri()], check=True, capture_output=True, timeout=60)
        sheet = Image.open(shot).convert("RGBA")
        out.mkdir(parents=True, exist_ok=True)
        for i, n in enumerate(items):
            sheet.crop((0, i * h, w, (i + 1) * h)).save(out / f"{n}.webp", quality=88, method=6)


for folder, colors in THEMES.items():
    css = ":root{" + "".join(f"--{k}:{v};" for k, v in colors.items()) + "}"
    render({n: scene(b) for n, b in SCENES.items()}, css, 640, 480, OUT / folder)
    # Home and More use the 3D pictures for these.
    skip = {"add-item", "labels", "whatsapp", "website", "staff", "web", "referral", "calculator"}
    t = ICON_THEMES["dark" if folder else "light"]
    render({n: svg(b, t) for n, b in icons(t).items() if n not in skip}, "", 208, 208, OUT.parent / "line" / folder)
