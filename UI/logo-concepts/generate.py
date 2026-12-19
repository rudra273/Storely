"""Storely storefront icon, recoloured to the Counter palette.

The approved logo (19 Dec 2026), same geometry as assets/icon/apple/storefront.svg.
The app's icons are built by assets/icon/generate_icons.py. Drawn in Default / Dark / Tinted (Apple HIG appearances), 1024x1024 full bleed.

Run: python3 UI/logo-concepts/generate.py
"""
from pathlib import Path

OUT = Path(__file__).parent / "svg"
OUT.mkdir(exist_ok=True)

# Counter palette (lib/theme/app_colors.dart)
PALETTES = {
    #          bg top     bg bottom  awning     stripes    body       scan mark
    "light": ("#FFD54A", "#FFC21A", "#16171B", "#FFFFFF", "#FFF1C2", "#16171B"),
    "dark": ("#2A2C33", "#121317", "#FFC21A", "#FFFFFF", "#3E4149", "#FFC21A"),
    "tinted": ("#2B2B2B", "#0A0A0A", "#FFFFFF", "#8C8C8C", "#4D4D4D", "#D9D9D9"),
}

AWNING = ("M299 222h426q27 0 39 24l77 143v19a66 66 0 0 1-132 0 66 66 0 0 1-132 0 "
          "65 65 0 0 1-130 0 66 66 0 0 1-132 0 66 66 0 0 1-132 0v-19l77-143q12-24 39-24z")
STRIPES = ("M363 222h94l-10 167v19a66 66 0 0 1-132 0v-19z "
           "M567 222h94l48 167v19a66 66 0 0 1-132 0v-19z")
QR = ("M397 515h104v104h-104z M431 549v36h36v-36z M523 515h104v104h-104z M557 549v36h36v-36z "
      "M397 641h104v104h-104z M431 675v36h36v-36z M523 641h52v52h-52z M575 693h52v52h-52z")


def icon(mode):
    top, bot, awning, stripes, body, mark = PALETTES[mode]
    return f"""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024" width="1024" height="1024">
  <!-- Storely storefront (qr, {mode}). Counter palette. -->
  <defs>
    <linearGradient id="bg" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0" stop-color="{top}"/>
      <stop offset="1" stop-color="{bot}"/>
    </linearGradient>
  </defs>
  <g id="background"><path fill="url(#bg)" d="M0 0h1024v1024H0z"/></g>
  <g id="shop">
    <rect x="214" y="376" width="596" height="423" rx="67" fill="{body}"/>
    <path fill="{mark}" fill-rule="evenodd" d="{QR}"/>
  </g>
  <g id="awning">
    <path fill="{awning}" d="{AWNING}"/>
    <path fill="{stripes}" d="{STRIPES}"/>
  </g>
</svg>
"""


if __name__ == "__main__":
    for old in OUT.glob("*.svg"):
        old.unlink()
    for mode in PALETTES:
        (OUT / f"storefront-qr-{mode}.svg").write_text(icon(mode))
    print("wrote", sorted(p.name for p in OUT.glob("*.svg")))
