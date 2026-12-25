"""Cuts the AI image sheets into pictures and writes compare.html.

Run: python3 UI/image-style/build_compare.py   (needs Pillow)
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


HOME = [("bills", "Invoices"), ("add-item", "Add item"), ("purchases", "New purchase"), ("expenses", "Add expense"),
        ("day-book", "Day book"), ("reports", "Reports"), ("labels", "Labels")]
MORE = [("bills", "Bills"), ("reports", "Reports"), ("day-book", "Day book"),
        ("expenses", "Expenses"), ("purchases", "Purchases"), ("labels", "Labels")]
COPY = {
    "voice": ("Bill by voice", "Speak the items. Storely Biller fills the bill.", "Try it"),
    "photo": ("Bill from a photo", "Snap a supplier bill and check the items.", "Scan a bill"),
    "premium": ("Keep every bill safe", "Unlimited cloud backup with Premium.", "See Premium"),
    "staff": ("Let your staff make bills too", "Give each person their own login.", "Add staff"),
    "web": ("Storely on your computer", "Add and edit items on a bigger screen.", "Open web app"),
    "ask": ("Ask about your shop", "“What sold the most this week?”", "Ask now"),
}
DARK = ("reports", "expenses")  # have a lighter copy from build_dark.py
STYLES = [("3d", "1 · 3D"), ("flat", "2 · Normal"), ("svg", "3 · SVG")]


def pic(style, name):
    if style == "svg":
        return (f'<img class="l" src="svg/light/{name}.svg" alt=""><img class="d" src="svg/dark/{name}.svg" alt="">')
    if style == "3d" and name in DARK:
        return (f'<img class="l" src="3d/{name}.webp" alt=""><img class="d" src="3d-dark/{name}.webp" alt="">')
    return f'<img src="{style}/{name}.webp" alt="">'


def page():
    phones = ""
    for s, label in STYLES:
        q = "".join(f'<div class="q"><i>{pic(s, n)}</i>{t}</div>' for n, t in HOME)
        m = "".join(f'<div class="m">{pic(s, n)}<span>{t}</span></div>' for n, t in MORE)
        phones += (f'<article><h2>{label}</h2><div class="phone"><h3>Quick Actions</h3><div class="home">{q}</div>'
                   f'<h3>My business</h3><div class="more">{m}</div></div></article>')
    large = '<div class="lh"></div>' + "".join(f'<div class="lh">{l}</div>' for _, l in STYLES)
    for n, t in [("bills", "Invoices / Bills")] + [x for x in HOME if x[0] != "bills"] + [("record-payment", "Receipt (spare)")]:
        large += f'<div class="ln">{t}</div>' + "".join(f'<div class="lc">{pic(s, n)}</div>' for s, _ in STYLES)
    ban = ""
    for s, label in STYLES[:2]:
        rows = "".join(f'<div class="b {k}"><div><strong>{a}</strong><p>{b}</p><span class="btn">{c}</span></div>'
                       f'<img src="banners-{s}/{k}.webp" alt=""></div>' for k, (a, b, c) in COPY.items())
        ban += f'<article><h2>{label}</h2><div class="phone bs">{rows}</div></article>'
    return f"""<!doctype html><html lang="en"><head><meta charset="utf-8"><title>Storely image styles</title>
<meta name="viewport" content="width=device-width,initial-scale=1"><style>
*{{box-sizing:border-box}}
:root{{--bg:#F8F9FA;--fg:#16171B;--mut:#6C707A;--c:#fff;--b:#E8EAED;--page:#ECEEF1}}
:root[data-t=dark]{{--bg:#0F1115;--fg:#F9FAFB;--mut:#9CA3AF;--c:#16181D;--b:#2A2E36;--page:#050608}}
body{{margin:0;background:var(--page);color:var(--fg);font:500 13px/1.3 Roboto,system-ui,sans-serif}}
.d,[data-t=dark] .l{{display:none!important}}[data-t=dark] .d{{display:block!important}}
header{{position:sticky;top:0;z-index:2;background:var(--c);border-bottom:1px solid var(--b);padding:8px 20px;display:flex;flex-wrap:wrap;gap:4px 20px;align-items:center}}
header b{{font-size:16px;margin-right:auto}}header a{{color:var(--fg);padding:12px 0}}
button{{font:600 14px inherit;font-family:inherit;min-height:44px;padding:0 18px;border:0;border-radius:22px;background:#FFC21A;color:#16171B;cursor:pointer}}
section{{padding:24px 20px;scroll-margin-top:60px}}h1{{font-size:22px;margin:0 0 16px}}h2{{font-size:16px;margin:0 0 10px}}
h3{{font-size:17px;margin:0 0 12px}}.home+h3{{margin-top:24px}}
.cols{{display:flex;flex-wrap:wrap;gap:20px}}article{{width:360px;max-width:100%}}
.phone{{background:var(--bg);border:1px solid var(--b);border-radius:28px;padding:20px 16px}}
.home{{display:grid;grid-template-columns:repeat(4,1fr);gap:14px 4px}}.q{{text-align:center;font-size:12.5px}}
.q i{{display:grid;place-items:center;width:56px;height:56px;margin:0 auto 8px;background:var(--c);border:1px solid var(--b);border-radius:18px}}
.q img{{width:42px;height:42px}}.more{{display:grid;grid-template-columns:repeat(3,1fr);gap:8px}}
.m{{background:var(--c);border:1px solid var(--b);border-radius:16px;padding:12px 6px;text-align:center;font-size:14px;font-weight:600}}
.m img{{display:block;width:52px;height:52px;margin:0 auto 8px}}
.large{{display:grid;grid-template-columns:110px repeat(3,minmax(0,200px));gap:10px;align-items:center}}.lh{{font-size:15px;font-weight:700}}
.ln{{font-size:14px}}.lc{{background:var(--c);border:1px solid var(--b);border-radius:20px;padding:14px;display:grid;place-items:center}}.lc img{{width:min(128px,100%)}}
.bs{{display:grid;gap:12px}}.b{{display:flex;align-items:center;gap:8px;border-radius:20px;padding:16px 12px 16px 16px;min-height:140px;color:#16171B}}
.b div{{flex:1;min-width:0}}.b img{{width:132px;height:132px;flex:none}}.b strong{{font-size:18px;line-height:1.2}}.b p{{margin:6px 0 12px;opacity:.8}}
.btn{{display:inline-block;background:#16171B;color:#fff;font-weight:600;border-radius:18px;padding:9px 14px}}
.voice,.ask{{background:linear-gradient(120deg,#F3F0FF,#DED7FF)}}.voice .btn,.ask .btn{{background:#5B3FD0}}
.photo{{background:linear-gradient(120deg,#FFF9E8,#FFE7A3)}}.staff{{background:linear-gradient(120deg,#F1F9F4,#CDEBD9)}}.web{{background:linear-gradient(120deg,#F2F6FD,#D6E6FA)}}
.premium{{background:linear-gradient(120deg,#16171B,#3E4149);color:#fff}}.premium .btn{{background:#FFC21A;color:#16171B}}
[data-t=dark] .b{{color:#F9FAFB}}[data-t=dark] .voice,[data-t=dark] .ask{{background:linear-gradient(120deg,#2A2447,#3D3470)}}
[data-t=dark] .photo{{background:linear-gradient(120deg,#2C2515,#594817)}}[data-t=dark] .staff{{background:linear-gradient(120deg,#16291F,#245039)}}
[data-t=dark] .web{{background:linear-gradient(120deg,#1B2537,#2C456F)}}[data-t=dark] .premium{{background:linear-gradient(120deg,#1B1E24,#3E4149)}}
[data-t=dark] .btn{{background:#F9FAFB;color:#16171B}}[data-t=dark] .premium .btn{{background:#FFC21A}}
@media(max-width:560px){{.large{{grid-template-columns:70px repeat(3,1fr);gap:6px}}.lc{{padding:6px}}section{{padding:20px 12px}}}}
</style></head><body>
<header><b>Storely image styles</b><a href="#pages">Pages</a><a href="#banners">Banners</a><a href="#large">Large icons</a>
<button id="t" type="button">Dark mode</button></header>
<section id="pages"><h1>Home and More</h1><div class="cols">{phones}</div></section>
<section id="banners"><h1>Banners</h1><div class="cols">{ban}</div></section>
<section id="large"><h1>Large icons</h1><div class="large">{large}</div></section>
<script>const r=document.documentElement,b=document.getElementById('t');
function set(d){{r.dataset.t=d?'dark':'light';b.textContent=d?'Light mode':'Dark mode'}}
b.onclick=()=>set(r.dataset.t!=='dark');set(location.search==='?dark')</script></body></html>"""


if __name__ == "__main__":
    with ProcessPoolExecutor(4) as pool:  # one process per sheet
        for job in [pool.submit(cut, *sheet) for sheet in SHEETS]:
            job.result()
    (HERE / "compare.html").write_text(page())
