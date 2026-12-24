"""Writes the two-tone Storely icons (light + dark) and preview.html.

Run: python3 UI/image-style/build_svg.py
"""
from pathlib import Path

HERE = Path(__file__).parent
OUT = HERE / "svg"
Y, INK = "#FFC21A", "#16171B"
THEMES = {
    "light": {"line": "#16171B", "body": "#FFFFFF", "soft": "#B9BBC1"},
    "dark": {"line": "#F3F4F6", "body": "#22252C", "soft": "#6B7280"},
}
RUPEE = ('<path transform="translate({x} {y}) scale(.58)" fill="none" stroke="' + INK +
         '" stroke-width="4" d="M6 3h12M6 8h12M6 13l8.5 8M6 13h3c6.667 0 6.667-10 0-10"/>')


def icons(t):
    line, body, soft = t["line"], t["body"], t["soft"]

    def main(d):  # yellow copy printed slightly off, outlined body on top
        return (f'<path fill="{Y}" stroke="none" transform="translate(4 4)" d="{d}"/>'
                f'<path fill="{body}" d="{d}"/>')

    def stroke(d, color=line, w=3):
        return f'<path fill="none" stroke="{color}" stroke-width="{w}" d="{d}"/>'

    def gold(d):
        return f'<path fill="{Y}" d="{d}"/>'

    def disc(x, y, r):
        return f'<circle fill="{Y}" cx="{x}" cy="{y}" r="{r}"/>'

    def rect(x, y, w, h, r):
        return (f"M{x+r} {y}h{w-2*r}a{r} {r} 0 0 1 {r} {r}v{h-2*r}a{r} {r} 0 0 1-{r} {r}"
                f"h-{w-2*r}a{r} {r} 0 0 1-{r}-{r}v-{h-2*r}a{r} {r} 0 0 1 {r}-{r}z")

    return {
        "record-payment":
            main("M10 11a4 4 0 0 1 4-4h22a4 4 0 0 1 4 4v42l-5-4-5 4-5-4-5 4-5-4-5 4z")
            + stroke("M18 18h14M18 26h9", soft)
            + disc(45, 41, 12) + RUPEE.format(x=38, y=34),
        "add-item":
            main("M13.5 9h29a4 4 0 0 1 3.5 2.200L51 22v26a5 5 0 0 1-5 5H10a5 5 0 0 1-5-5V22l5-10.800A4 4 0 0 1 13.500 9z")
            + stroke("M5 22h46M28 9v13") + disc(47, 46, 11)
            + stroke("M47 41v10M42 46h10", INK),
        "purchases":
            main(rect(4, 14, 33, 31, 4))
            + f'<path fill="{body}" d="M37 25h9a4 4 0 0 1 3 1.400l7 8a4 4 0 0 1 1 2.600v5a3 3 0 0 1-3 3H37z"/>'
            + stroke("M15 14v9h11v-9")
            + disc(16, 47, 6) + disc(46, 47, 6),
        "expenses":
            gold("M13 20V12a4 4 0 0 1 4-4h22a4 4 0 0 1 4 4v8z")
            + main(rect(5, 18, 46, 35, 6))
            + gold("M39 29h15v13H39a6.500 6.500 0 0 1 0-13z")
            + f'<circle cx="41" cy="35.500" r="1.800" fill="{INK}" stroke="none"/>',
        "day-book":
            main(rect(9, 6, 42, 48, 6)) + stroke("M19 6v48")
            + gold("M32 6h10v18l-5-4.500-5 4.500z")
            + stroke("M27 34h16M27 42h10", soft),
        "reports":
            main(rect(7, 38, 11, 16, 2.5)) + main(rect(23, 31, 11, 23, 2.5))
            + gold(rect(39, 23, 11, 31, 2.5))
            + stroke("M8 26l13-10 7 5L46 8M37 7h10v9"),
        "labels":
            main("M24.500 7.200a6 6 0 0 1 7 0L46 17.500a5 5 0 0 1 2 4V48a5 5 0 0 1-5 5H13a5 5 0 0 1-5-5V21.500a5 5 0 0 1 2-4z")
            + disc(28, 18, 3.5)
            + stroke("M17 31v13M28 31v13M39 31v13") + stroke("M22.500 31v13M33.500 31v13", w=2),
        "bills":
            gold(rect(19, 5, 37, 43, 5))
            + f'<path fill="{body}" d="{rect(8, 14, 37, 43, 5)}"/>'
            + f'<path fill="{Y}" stroke="none" d="{rect(15, 21, 23, 8, 2)}"/>'
            + stroke("M16 37h21M16 46h12", soft),
    }


def svg(content, t):
    return ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64">'
            f'<g fill="none" stroke="{t["line"]}" stroke-width="3" stroke-linecap="round" '
            f'stroke-linejoin="round">{content}</g></svg>\n')


HOME = [("bills", "Invoices"), ("add-item", "Add item"), ("purchases", "New purchase"),
        ("expenses", "Add expense"), ("day-book", "Day book"), ("reports", "Reports"),
        ("labels", "Labels")]
MORE = [("bills", "Bills"), ("reports", "Reports"), ("day-book", "Day book"),
        ("expenses", "Expenses"), ("purchases", "Purchases"), ("labels", "Labels")]


def preview():
    img = lambda n, th: f'<img src="svg/{th}/{n}.svg" alt="">'
    cols = ""
    for th in THEMES:
        home = "".join(f'<div class="q"><i>{img(n, th)}</i>{l}</div>' for n, l in HOME)
        more = "".join(f'<div class="m">{img(n, th)}<span>{l}</span></div>' for n, l in MORE)
        big = "".join(img(n, th) for n in icons(THEMES[th]))
        cols += (f'<section class="{th}"><h2>Home · Quick Actions</h2><div class="home">{home}</div>'
                 f'<h2>More · My business</h2><div class="more">{more}</div>'
                 f'<h2>All 8, large</h2><div class="big">{big}</div></section>')
    return f"""<!doctype html><html lang="en"><meta charset="utf-8"><title>Storely SVG icons</title>
<meta name="viewport" content="width=device-width"><style>
*{{box-sizing:border-box}}body{{margin:0;display:flex;flex-wrap:wrap;font:500 13px/1.25 Roboto,system-ui,sans-serif}}
section{{flex:1 1 380px;padding:20px 16px;min-height:100vh}}h2{{font-size:17px;margin:20px 0 12px}}
.light{{background:#F8F9FA;color:#16171B;--c:#fff;--b:#E8EAED}}.dark{{background:#0F1115;color:#F9FAFB;--c:#16181D;--b:#2A2E36}}
.home{{display:flex;flex-wrap:wrap;gap:12px 8px}}.q{{width:80px;text-align:center}}
.q i{{display:grid;place-items:center;width:56px;height:56px;margin:0 auto 8px;background:var(--c);border:1px solid var(--b);border-radius:18px}}
.q img{{width:36px;height:36px}}.more{{display:grid;grid-template-columns:repeat(3,1fr);gap:10px}}
.m{{background:var(--c);border:1px solid var(--b);border-radius:18px;padding:16px 8px;text-align:center;font-size:14px}}
.m img{{display:block;width:40px;height:40px;margin:0 auto 10px}}.big{{display:grid;grid-template-columns:repeat(4,1fr);gap:16px}}.big img{{width:100%}}
</style>{cols}</html>"""


for name, theme in THEMES.items():
    (OUT / name).mkdir(parents=True, exist_ok=True)
    for icon, content in icons(theme).items():
        (OUT / name / f"{icon}.svg").write_text(svg(content, theme))
(HERE / "preview.html").write_text(preview())
