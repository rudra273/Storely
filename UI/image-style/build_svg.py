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
        # Reports
        "stock":
            main(rect(6, 30, 23, 23, 3)) + main(rect(31, 30, 23, 23, 3)) + gold(rect(18, 7, 23, 23, 3))
            + stroke("M26 7v8h7V7M14 30v7h7v-7M39 30v7h7v-7"),
        "item-sales":
            main("M9 20h40l4 30a4 4 0 0 1-4 4H9a4 4 0 0 1-4-4z") + stroke("M19 26v-8a10 10 0 0 1 20 0v8")
            + stroke("M17 45l8-7 6 4 10-9M34 33h7v7", w=3),
        "customer-sales":
            main("M5 54V44a10 10 0 0 1 10-10h7a10 10 0 0 1 10 10v10z")
            + f'<circle cx="18.500" cy="18" r="10" fill="{body}"/>'
            + gold("M42 54V38h7v16zM52 54V24h7v30z"),
        "bill-profit":
            main("M10 7h32a4 4 0 0 1 4 4v42l-6-4-5 4-5-4-5 4-5-4-5 4-5-4-4 4V11a4 4 0 0 1 4-4z")
            + stroke("M16 19h18M16 28h12", soft) + disc(44, 42, 12) + stroke("M44 48V36M39 41l5-5 5 5", INK),
        "supplier-dues":
            main("M4 16h30v28H4z") + main("M34 25h11l10 10v9H34z") + stroke("M11 25h14M11 33h9", soft)
            + f'<circle cx="16" cy="46" r="6" fill="{body}"/>' + disc(46, 44, 11)
            + RUPEE.format(x=39, y=37),
        "expiring":
            main(rect(6, 11, 42, 41, 5)) + stroke("M6 23h42M17 6v9M37 6v9") + stroke("M15 32h12M15 41h8", soft)
            + disc(45, 44, 12) + stroke("M45 37v7l5 3", INK),
        "tax":
            main("M10 7h34a4 4 0 0 1 4 4v42l-6-4-5 4-5-4-5 4-5-4-5 4-5-4-6 4V11a4 4 0 0 1 4-4z")
            + stroke("M19 36l17-17") + disc(20, 21, 4) + disc(35, 34, 4),
        "gstr":
            main("M12 6h24l13 13v31a4 4 0 0 1-4 4H12a4 4 0 0 1-4-4V10a4 4 0 0 1 4-4z")
            + gold("M36 6v13h13z") + stroke("M17 29h22M17 37h22M17 45h12", soft),
        # More
        "whatsapp":
            main("M28 6a23 23 0 0 1 0 46 23 23 0 0 1-11-2.800L6 52l3.200-10.500A23 23 0 0 1 28 6z")
            + gold("M20 25h7l11-6v21l-11-6h-7a3 3 0 0 1-3-3v-3a3 3 0 0 1 3-3z") + stroke("M43 25v9"),
        "website":
            main(rect(5, 9, 50, 40, 5)) + stroke("M5 19h50") + stroke("M12 14h.1M18 14h.1")
            + gold("M17 27h26l3 7a5 5 0 0 1-9.600 0 5 5 0 0 1-9.600 0 5 5 0 0 1-9.600 0z") + stroke("M20 39v10M40 39v10"),
        "staff":
            main("M6 53V44a10 10 0 0 1 10-10h12a10 10 0 0 1 10 10v9z")
            + f'<circle cx="22" cy="19" r="10" fill="{body}"/>'
            + gold("M43 53V44a14 14 0 0 0-4-9.500h7a10 10 0 0 1 10 10V53z") + disc(43, 21, 8),
        "web":
            main(rect(9, 10, 44, 31, 4)) + gold("M3 46h56l-3 6a4 4 0 0 1-3.500 2h-43A4 4 0 0 1 6 52z")
            + stroke("M18 32v-6M27 32V19M36 32v-9", soft) + stroke("M44 19v13"),
        "referral":
            main(rect(8, 27, 44, 27, 4)) + gold(rect(4, 17, 52, 12, 3)) + stroke("M30 17v37")
            + stroke("M30 17c-5-14-20-10-14-2 2 2 8 2 14 2zM30 17c5-14 20-10 14-2-2 2-8 2-14 2z"),
        "calculator":
            main(rect(10, 5, 40, 50, 6)) + gold(rect(17, 12, 26, 11, 3))
            + stroke("M19 32h.1M30 32h.1M41 32h.1M19 40h.1M30 40h.1M19 48h.1M30 48h.1", w=5)
            + stroke("M41 40v8", Y, 6),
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
