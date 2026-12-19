"""Generate every Storely icon SVG and PNG from one source.

Storefront with scan mark, Counter palette (19 Dec 2026). See docs/android-logo.md.

  python3 assets/icon/generate_icons.py          # SVGs + PNGs
  dart run flutter_launcher_icons
  dart run flutter_native_splash:create

PNGs are rendered with Playwright's chrome-headless-shell (or Google Chrome)
at 1024 x 1024 with a transparent background. Pass --svg-only to skip them.
"""
import glob
import os
import subprocess
import sys
import tempfile
from pathlib import Path

ICON = Path(__file__).resolve().parent

# Counter palette (lib/theme/app_colors.dart)
YELLOW_TOP, YELLOW_500 = "#FFD54A", "#FFC21A"
YELLOW_100, INK_900, INK_700 = "#FFF1C2", "#16171B", "#3E4149"
DARK_TOP, DARK_BOTTOM = "#2A2C33", "#121317"
TINTED_TOP, TINTED_BOTTOM = "#2B2B2B", "#0A0A0A"

#                 awning     stripes    shop       scan mark
SHOP = {
    "default": (INK_900, "#FFFFFF", YELLOW_100, INK_900),
    "dark": (YELLOW_500, "#FFFFFF", INK_700, YELLOW_500),
    "tinted": ("#FFFFFF", "#8C8C8C", "#4D4D4D", "#D9D9D9"),
}

AWNING = ("M299 222h426q27 0 39 24l77 143v19a66 66 0 0 1-132 0 66 66 0 0 1-132 0 "
          "65 65 0 0 1-130 0 66 66 0 0 1-132 0 66 66 0 0 1-132 0v-19l77-143q12-24 39-24z")
STRIPES = ("M363 222h94l-10 167v19a66 66 0 0 1-132 0v-19z "
           "M567 222h94l48 167v19a66 66 0 0 1-132 0v-19z")
SCAN = ("M397 515h104v104h-104z M431 549v36h36v-36z M523 515h104v104h-104z M557 549v36h36v-36z "
        "M397 641h104v104h-104z M431 675v36h36v-36z M523 641h52v52h-52z M575 693h52v52h-52z")


def shop(look, indent="  "):
    awning, stripes, front, mark = SHOP[look]
    return "\n".join(indent + line for line in (
        "<!-- Storefront and a simplified scan mark. -->",
        f'<rect x="214" y="376" width="596" height="423" rx="67" fill="{front}"/>',
        f'<path fill="{mark}" fill-rule="evenodd" d="{SCAN}"/>',
        "<!-- Awning: panels 1, 3 and 5, then panels 2 and 4 on top. -->",
        f'<path fill="{awning}" d="{AWNING}"/>',
        f'<path fill="{stripes}" d="{STRIPES}"/>',
    ))


def gradient(top, bottom):
    return (f'  <defs>\n    <linearGradient id="bg" x1="0" y1="0" x2="0" y2="1">\n'
            f'      <stop offset="0" stop-color="{top}"/>\n      <stop offset="1" stop-color="{bottom}"/>\n'
            f'    </linearGradient>\n  </defs>\n')


def svg(comment, body):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024" width="1024" height="1024">\n'
            f"  <!-- {comment} -->\n{body}</svg>\n")


FULL = '  <path fill="url(#bg)" d="M0 0h1024v1024H0z"/>\n'
TILE = '  <rect width="1024" height="1024" rx="230" fill="url(#bg)"/>\n'
YELLOW = gradient(YELLOW_TOP, YELLOW_500)
DARK = gradient(DARK_TOP, DARK_BOTTOM)
TINTED = gradient(TINTED_TOP, TINTED_BOTTOM)

FILES = {
    "android/storely.svg": svg(
        "Storely app icon, default: Storely yellow tile, full bleed; the OS masks the corners.",
        YELLOW + FULL + shop("default") + "\n"),
    "apple/storefront.svg": svg(
        "iOS/macOS default appearance. Same art as android/storely.svg.",
        YELLOW + FULL + shop("default") + "\n"),
    "android/background.svg": svg(
        "Android adaptive icon background layer: the yellow gradient only.", YELLOW + FULL),
    "android/foreground.svg": svg(
        "Android adaptive icon foreground: the storefront on a transparent canvas.", shop("default") + "\n"),
    "android/splash-android12.svg": svg(
        "Android 12+ splash icon, shown on a Storely yellow icon circle in light and dark mode. "
        "Only the centre circle (2/3 of the canvas) shows, so the art is scaled to 80%.",
        '  <g transform="translate(102.4 102.4) scale(0.8)">\n' + shop("default", "    ") + "\n  </g>\n"),
    "android/splash-legacy.svg": svg(
        "Splash before Android 12, iOS and web, light: the default icon as a rounded tile.",
        YELLOW + TILE + shop("default") + "\n"),
    "android/splash-legacy-dark.svg": svg(
        "Splash before Android 12, iOS and web, dark: the dark icon as a rounded tile.",
        DARK + TILE + shop("dark") + "\n"),
    "apple/storefront-dark.svg": svg(
        "iOS dark appearance. Transparent: iOS draws the dark tile.", shop("dark") + "\n"),
    "apple/storefront-tinted.svg": svg(
        "iOS tinted appearance: greyscale; iOS tints the light parts.",
        TINTED + FULL + shop("tinted") + "\n"),
    "app/storely-clear-dark.svg": svg(
        "In-app logo for dark theme: the dark icon, full bleed; the app rounds the corners.",
        DARK + FULL + shop("dark") + "\n"),
}

# PNG mode per file: RGB = opaque, RGBA = transparent. Keep the grey tinted icon RGB:
# flutter_launcher_icons darkens single-channel PNGs when it desaturates them.
PNG_MODE = {
    "android/storely.svg": "RGB", "apple/storefront.svg": "RGB", "android/background.svg": "RGB",
    "app/storely-clear-dark.svg": "RGB", "apple/storefront-tinted.svg": "RGB",
}


def browser():
    shells = sorted(glob.glob(os.path.expanduser(
        "~/Library/Caches/ms-playwright/chromium_headless_shell-*/*/chrome-headless-shell")))
    if shells:
        return shells[-1]
    return "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"


def render(svg_path, png_path, mode, size=1024):
    from PIL import Image

    with tempfile.TemporaryDirectory() as tmp:
        html = Path(tmp, "page.html")
        html.write_text("<html><body style='margin:0;background:transparent'>"
                        f"<img src='{svg_path.as_uri()}' width='{size}' height='{size}' style='display:block'></body></html>")
        shot = Path(tmp, "shot.png")
        subprocess.run([browser(), f"--user-data-dir={tmp}/profile", "--no-sandbox", "--disable-gpu",
                        "--disable-gpu-compositing", "--disable-software-rasterizer", "--hide-scrollbars",
                        "--force-device-scale-factor=1", "--default-background-color=00000000",
                        f"--window-size={size},{size}", f"--screenshot={shot}", html.as_uri()],
                       check=True, capture_output=True)
        img = Image.open(shot).convert("RGBA")
        if mode != "RGBA":
            img = img.convert(mode)
        img.save(png_path, optimize=True)


if __name__ == "__main__":
    for rel, content in FILES.items():
        (ICON / rel).write_text(content)
        print("svg", rel)
    if "--svg-only" not in sys.argv:
        for rel in FILES:
            src = ICON / rel
            render(src, src.with_suffix(".png"), PNG_MODE.get(rel, "RGBA"))
            print("png", src.with_suffix(".png").relative_to(ICON))
        # 1254 px master kept at the top level for store listings.
        render(ICON / "android/storely.svg", ICON / "storely.png", "RGB", 1254)
        print("png storely.png")
        # The web app logo (sibling repo), light and dark.
        web = ICON.parents[2] / "storelyweb/public"
        if web.is_dir():
            render(ICON / "android/storely.svg", web / "storely-icon.png", "RGB", 192)
            render(ICON / "app/storely-clear-dark.svg", web / "storely-icon-dark.png", "RGB", 192)
            print("png storelyweb/public/storely-icon.png, storely-icon-dark.png")
