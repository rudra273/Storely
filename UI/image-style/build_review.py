"""Now / New demo of the app-wide UI ideas -> app-review.html, scenes/*.svg.

Run: python3 UI/image-style/build_review.py
"""
from pathlib import Path

HERE = Path(__file__).parent
Y, YS = "#FFC21A", "var(--ys)"


def scene(body):
    """160x120 scene: soft ground, ink outline, one yellow accent."""
    return ('<svg class="scene" viewBox="0 0 160 120" role="img" aria-hidden="true">'
            '<ellipse cx="80" cy="104" rx="62" ry="7" fill="var(--ground)"/>'
            '<g fill="none" stroke="var(--ink)" stroke-width="2.6" stroke-linecap="round" '
            f'stroke-linejoin="round">{body}</g></svg>')


def r(x, y, w, h, rad, fill="var(--card)", extra=""):
    return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{rad}" fill="{fill}" {extra}/>'


def p(d, fill="none", extra=""):
    return f'<path d="{d}" fill="{fill}" {extra}/>'


def c(x, y, rad, fill="var(--card)", extra=""):
    return f'<circle cx="{x}" cy="{y}" r="{rad}" fill="{fill}" {extra}/>'


SOFT = 'stroke="var(--soft)"'
SPARK = p("M145 10v10M140 15h10", extra=f'stroke="{Y}"') + c(14, 24, 2.5, Y, 'stroke="none"')
RUPEE = "M{x} {y}h10M{x} {y2}h10M{x} {y3}h3c6 0 6-9 0-9M{x} {y3}l7 7"


def rupee(x, y):
    return p(f"M{x} {y}h10M{x} {y+4.5}h10M{x} {y+9}h3c6 0 6-9 0-9M{x} {y+9}l7 7", extra='stroke="#16171B"')


SCENES = {
    # shelf with a box, a jar and an open space for the first item
    "items": SPARK + p("M24 100V30M136 100V30M24 62h112M24 100h112")
    + r(34, 38, 26, 24, 3, Y) + p("M43 38v8h8v-8")
    + r(70, 42, 18, 20, 4) + p("M72 37h14v5H72z", Y)
    + r(100, 40, 24, 22, 4, "none", 'stroke-dasharray="4 5"') + p("M112 46v10M107 51h10")
    + r(36, 76, 20, 24, 3) + p("M36 84h20", extra=SOFT) + r(64, 80, 28, 20, 3, Y) + p("M64 88h28")
    + c(112, 90, 10) + p("M112 80v-4"),
    # two people and the khata between them
    "parties": SPARK + c(48, 46, 13) + p("M26 100V84a16 16 0 0 1 16-16h12a16 16 0 0 1 16 16v16z", Y)
    + c(112, 46, 13, Y) + p("M90 100V84a16 16 0 0 1 16-16h12a16 16 0 0 1 16 16v16z", "var(--card)")
    + r(64, 58, 32, 40, 4) + p("M71 58v40") + p("M78 70h11M78 78h11M78 86h7", extra=SOFT),
    # bill coming out of a printer
    "bills": SPARK + p("M50 14h60v52H50z", "var(--card)") + p("M60 26h26M60 36h38M60 46h20", extra=SOFT)
    + r(30, 60, 100, 40, 8, Y) + r(42, 60, 76, 8, 4, "var(--ink)") + c(114, 82, 3.5, "var(--card)")
    + p("M46 82h34"),
    # tempo unloading a carton
    "purchases": SPARK + r(22, 40, 68, 46, 5) + p("M22 54h68", extra=SOFT)
    + p("M90 54h20l18 18v14H90z", Y) + p("M100 62h8l9 10h-17z", "var(--card)")
    + c(44, 90, 10) + c(44, 90, 3, Y) + c(110, 90, 10) + c(110, 90, 3, Y) + r(40, 58, 26, 20, 3, Y) + p("M49 58v7h8v-7"),
    # cutting chai and a coin
    "expenses": SPARK + p("M42 48h50l-6 48a5 5 0 0 1-5 4H53a5 5 0 0 1-5-4z", "var(--card)")
    + p("M45 66h44l-4 30a5 5 0 0 1-5 4H54a5 5 0 0 1-5-4z", Y)
    + p("M56 38c-5-7 5-9 0-17M70 38c-5-7 5-9 0-17", extra=SOFT) + c(116, 82, 18, Y) + rupee(111, 74),
    # bell at rest
    "done": SPARK + p("M50 86c8-8 6-20 7-30a23 23 0 0 1 46 0c1 10-1 22 7 30z", Y) + p("M80 33v-7")
    + p("M71 86a9 9 0 0 0 18 0", "var(--card)") + c(110, 88, 13) + p("M104 88l4 4 8-8"),
    # magnifier over rows
    "search": SPARK + r(30, 28, 70, 18, 5) + r(30, 52, 70, 18, 5) + r(30, 76, 70, 18, 5)
    + p("M40 37h26M40 61h18M40 85h26", extra=SOFT) + c(102, 58, 21, YS) + p("M117 74l16 17", extra='stroke-width="6"'),
    # open shop
    "shop": SPARK + r(34, 50, 92, 50, 4) + p("M30 28h100l8 22a11 11 0 0 1-22 0 11 11 0 0 1-22 0 11 11 0 0 1-22 0 11 11 0 0 1-22 0 11 11 0 0 1-22 0z".replace("a11 11 0 0 1-22 0 11 11 0 0 1-22 0 11 11 0 0 1-22 0 11 11 0 0 1-22 0 11 11 0 0 1-22 0z", "a11.600 11.600 0 0 1-23.200 0 11.600 11.600 0 0 1-23.200 0 11.600 11.600 0 0 1-23.200 0 11.600 11.600 0 0 1-23.200 0 11.600 11.600 0 0 1-23.200 0z"), Y)
    + r(44, 70, 24, 30, 3, Y) + r(78, 70, 38, 18, 3) + p("M84 79h12", extra=SOFT),
}

MI = "M"
ICONS = {
    "day-book": "Day book", "reports": "Profit & loss", "record-payment": "Dues ageing",
    "add-item": "Stock value", "bills": "GST summary", "purchases": "Purchases",
}


def svg_icon(name):
    s = (HERE / "svg/light" / f"{name}.svg").read_text()
    return (s.replace("#16171B", "var(--ink)").replace("#FFFFFF", "var(--card)")
            .replace("#B9BBC1", "var(--soft)").replace("<svg ", '<svg class="ic" ', 1))


def phone(title, body, fab="", tag="New"):
    head = f'<header>{title}</header>' if title else ""
    f = f'<div class="fab">{fab}</div>' if fab else ""
    return f'<figure><figcaption class="{tag.lower()}">{tag}</figcaption><div class="ph">{head}<main>{body}</main>{f}</div></figure>'


def old_empty(glyph, title, msg):
    return f'<div class="empty"><div class="box">{glyph}</div><b>{title}</b><p>{msg}</p></div>' if title else f'<div class="empty"><p>{msg}</p></div>'


def new_empty(k, title, msg, a="", b=""):
    btn = (f'<div class="btn">{a}</div>' if a else "") + (f'<div class="link">{b}</div>' if b else "")
    return f'<div class="empty">{scene(SCENES[k])}<b>{title}</b><p>{msg}</p>{btn}</div>'


def sec(n, title, why, phones, note=""):
    return f'<section><h2><i>{n}</i>{title}</h2><p class="why">{why}</p><div class="row">{phones}</div>{f"<p class=why>{note}</p>" if note else ""}</section>'


line = '<svg viewBox="0 0 24 24" width="24" height="24" fill="none" stroke="var(--mut)" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="{}"/></svg>'
g_people = line.format("M9 11a3 3 0 1 0 0-6 3 3 0 0 0 0 6zM3 19c0-3 3-5 6-5s6 2 6 5M16 5.500a3 3 0 0 1 0 5.500M18 14c2 .7 3 2.500 3 5")

s1 = (phone("Parties", old_empty(g_people, "No parties yet", "Add the customers you sell to and the suppliers you buy from."), "＋ Add customer", "Now")
      + phone("Parties", new_empty("parties", "No parties yet", "Add the customers you sell to and the suppliers you buy from.", "Add customer"))
      + phone("Items", new_empty("items", "Add your first items", "Tap to add, or scan the barcode.", "Add item", "Import from Excel"))
      + phone("Bills", new_empty("bills", "No bills yet", "Your first bill takes less than a minute.", "New bill")))
s1b = (phone("Expenses", old_empty("", "", "No expenses this month. Add rent, salary, tea or transport to see your real profit."), "＋ Add expense", "Now")
       + phone("Expenses", new_empty("expenses", "No expenses this month", "Add rent, salary, tea or transport to see your real profit.", "Add expense"))
       + phone("Purchases", new_empty("purchases", "No purchases yet", "Enter a supplier bill to add its stock and track what you owe.", "New purchase"))
       + phone("Needs action", new_empty("done", "All caught up", "Nothing needs you right now.")))


def kpi(l, v, cl=""):
    return f'<div class="kpi"><small>{l}</small><strong class="{cl}">{v}</strong></div>'


old_tiles = "".join(f'<div class="ot">{line.format(d)}<span>{n}</span></div>' for n, d in (
    ("Day book", "M5 4h12a2 2 0 0 1 2 2v14H7a2 2 0 0 1-2-2zM9 4v16"), ("Profit & loss", "M4 16l5-5 4 4 7-8M15 7h5v5"),
    ("Dues ageing", "M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18zM12 7v5l3 2"), ("Stock", "M4 7h16v13H4z")))
rep_old = (f'<div class="scroll">{old_tiles}</div><div class="chips"><span class="on">Today</span><span>Yesterday</span><span>7 days</span></div>'
           '<div class="grid2">' + kpi("Booked", "₹2.1K") + kpi("Collected", "₹635.00") + kpi("AVG ORDER VALUE", "₹531.25") + kpi("DISCOUNT RATE", "0.0%", "gr") + "</div>")
bars = "".join(f'<i style="height:{h}%" class="{"hi" if i == 6 else ""}"></i>' for i, h in enumerate((38, 55, 30, 72, 48, 64, 92)))
rep_new = ('<div class="chips"><span class="on">Today</span><span>Week</span><span>Month</span></div>'
           '<div class="hero"><small>Sales</small><strong>₹2,125</strong><div class="split"><span>Received <b>₹635</b></span><span>Still to come <b>₹1,490</b></span></div>'
           f'<div class="bars">{bars}</div></div><h3>All reports</h3><div class="grid3">'
           + "".join(f'<div class="rt">{svg_icon(k)}<span>{v}</span></div>' for k, v in ICONS.items()) + "</div>")
s2 = phone("Reports", rep_old, tag="Now") + phone("Reports", rep_new)


def dl(a, b, bold=""):
    return f'<div class="dl {bold}"><span>{a}</span><span>{b}</span></div>'


day_old = ('<div class="card">' + dl("Sales (bills)", "₹2,125.00") + dl("Received · Cash", "+₹635.00") + dl("Expenses", "-₹120.00") + dl("Net cash for the day", "+₹515.00", "bold") + "</div>"
           + "".join(f'<div class="lr"><time>{t}</time><span>{a}<small>{b}</small></span><b>{m}</b></div>' for t, a, b, m in (
               ("09:10 AM", "Bill INV/0001", "Asha Verma", "+₹540.00"), ("11:42 AM", "Bill INV/0002", "Ramesh Jena", "+₹1,280.00"), ("01:05 PM", "Expense · Tea & snacks", "Cash", "-₹120.00"))))


def tl(k, a, b, m, chip="", cl=""):
    ch = f'<em class="{cl}">{chip}</em>' if chip else ""
    return f'<div class="tl">{svg_icon(k)}<span>{a}<small>{b}</small></span><div><b>{m}</b>{ch}</div></div>'


day_new = ('<div class="inout"><div class="in"><small>Came in</small><strong>₹635</strong></div><div class="out"><small>Went out</small><strong>₹120</strong></div></div>'
           '<div class="card net"><span>Cash for the day</span><strong>₹515</strong></div>'
           + tl("bills", "Asha Verma", "Bill 0001 · 9:10 AM", "₹540", "Paid", "ok") + tl("bills", "Ramesh Jena", "Bill 0002 · 11:42 AM", "₹1,280", "Unpaid", "bad")
           + tl("expenses", "Tea & snacks", "Expense · 1:05 PM", "−₹120") + tl("bills", "Walk-in", "Bill 0003 · 4:20 PM", "₹95", "Paid", "ok"))
s3 = phone("Day book", day_old, tag="Now") + phone("Day book", day_new)

tabs = '<div class="tabs"><span class="on">Customers 2</span><span>Suppliers 1</span></div>'
prow = '<div class="pr"><i>AV</i><span>Asha Verma</span><b>₹0<small>Settled</small></b></div><div class="pr"><i>RJ</i><span>Ramesh Jena</span><b>₹0<small>Settled</small></b></div>'
s4 = (phone("Parties", tabs + '<div class="due"><u>↙</u><span><small>You will collect</small><strong>₹0</strong><small>Nobody owes you</small></span></div>' + prow, tag="Now")
      + phone("Parties", tabs + '<div class="due calm"><u>✓</u><span><strong>All settled</strong><small>Nobody owes you money</small></span></div>' + prow))

opt = '<div class="opt on">English<i></i></div><div class="opt">हिन्दी (Hindi)<i></i></div>'
s5 = (phone("", f'<div class="lang">{line.format("M4 6h9M8.500 4v2M11 6c0 4-3 7-7 8M6 9c1 3 4 5 7 5M13 20l4-9 4 9M14.500 17h5")}<h4>Choose your language</h4><p>You can change it later in Store settings.</p>{opt}</div><div class="cta">Continue</div>', tag="Now")
      + phone("", f'<div class="lang">{scene(SCENES["shop"])}<h4>Welcome to Storely</h4><p>Bills, stock and dues for your shop. Choose your language.</p>{opt}</div><div class="cta">Continue</div>'))

CSS = """
:root{--bg:#EEF0F3;--card:#fff;--page:#F8F9FB;--ink:#16171B;--mut:#5B5E66;--soft:#B9BBC1;--line:#E6E8EC;--ground:#ECEEF2;--ys:#FFF1C9;--red:#B3261E;--reds:#FBEAE7;--gr:#0B7A45;--grs:#E3F4EA}
[data-dark]{--bg:#0B0C0E;--card:#22252C;--page:#131417;--ink:#F3F4F6;--mut:#A6A9B0;--soft:#6B7280;--line:#2E3138;--ground:#1C1E23;--ys:#3A3220;--red:#FF9C92;--reds:#3A2220;--gr:#6FD49C;--grs:#1B3326}
*{box-sizing:border-box;margin:0}body{font:15px/1.45 Roboto,system-ui,sans-serif;background:var(--bg);color:var(--ink);padding:28px 24px 60px}
h1{font-size:26px}.lead,.why{color:var(--mut);max-width:70ch;margin-top:6px}section{margin-top:40px}h2{font-size:20px;display:flex;gap:10px;align-items:center}h2 i{font-style:normal;background:#FFC21A;color:#16171B;border-radius:9px;width:28px;height:28px;display:grid;place-items:center;font-size:15px}
.row{display:flex;flex-wrap:wrap;gap:20px;margin-top:16px}figure{width:300px}figcaption{font-weight:700;font-size:13px;margin-bottom:6px;color:var(--mut)}figcaption.new{color:var(--gr)}
.ph{height:560px;background:var(--page);border-radius:26px;border:1px solid var(--line);overflow:hidden;position:relative;display:flex;flex-direction:column}
.ph header{background:var(--card);padding:16px;font-size:19px;font-weight:700;border-bottom:1px solid var(--line)}main{flex:1;padding:14px;display:flex;flex-direction:column;gap:10px;min-height:0}
.empty{margin:auto;text-align:center;display:flex;flex-direction:column;align-items:center;gap:6px;padding:0 10px}.empty b{font-size:18px}.empty p{color:var(--mut);font-size:14px}.box{width:56px;height:56px;border:1px solid var(--line);background:var(--card);border-radius:14px;display:grid;place-items:center;margin-bottom:8px}
.scene{width:184px;height:138px;margin-bottom:6px}.btn,.cta{background:#FFC21A;color:#16171B;font-weight:700;border-radius:14px;padding:13px 22px;margin-top:10px}.cta{text-align:center;margin-top:auto}.link{font-weight:600;padding:12px;font-size:14px}
.fab{position:absolute;right:14px;bottom:14px;background:#FFC21A;color:#16171B;border-radius:18px;padding:15px 18px;font-weight:700}
.scroll{display:flex;gap:8px;overflow:hidden;flex:none}.ot{flex:0 0 84px;background:var(--card);border:1px solid var(--line);border-radius:14px;padding:12px 4px;text-align:center;font-size:12px}.ot span{display:block}
.chips{display:flex;gap:8px}.chips span{background:var(--card);border:1px solid var(--line);border-radius:11px;padding:8px 14px;font-weight:600;font-size:13px}.chips .on,.tabs .on{background:var(--ink);color:var(--page)}
.grid2{display:grid;grid-template-columns:1fr 1fr;gap:10px}.kpi{background:var(--card);border:1px solid var(--line);border-radius:14px;padding:14px}.kpi small{color:var(--mut);display:block;font-size:12px}.kpi strong{font-size:21px}.gr{color:var(--gr)}
.hero{background:#FFC21A;color:#16171B;border-radius:20px;padding:14px 16px}.hero small{font-weight:600}.hero>strong{font-size:29px;display:block;line-height:1.2}.split{display:flex;gap:16px;font-size:12.5px;margin-top:2px}.split b{display:block;font-size:15px}
.bars{display:flex;gap:7px;align-items:flex-end;height:62px;margin-top:10px}.bars i{flex:1;background:#16171b2e;border-radius:5px}.bars .hi{background:#16171B}h3{font-size:15px;margin-top:4px}
.grid3{display:grid;grid-template-columns:repeat(3,1fr);gap:10px}.rt{background:var(--card);border-radius:14px;padding:10px 2px;text-align:center;font-size:12px;font-weight:600}.rt span{display:block;margin-top:4px}.ic{width:36px;height:36px;flex:none}
.card{background:var(--card);border:1px solid var(--line);border-radius:16px;padding:13px 14px}.dl{display:flex;justify-content:space-between;font-size:14px;padding:3px 0}.bold{font-weight:700;border-top:1px solid var(--line);margin-top:4px;padding-top:7px}
.lr{display:flex;gap:10px;font-size:14px;padding:8px 0;align-items:center}.lr time{font-size:12px;color:var(--mut);width:56px}.lr span,.tl span{flex:1}.lr small,.tl small{display:block;color:var(--mut);font-size:12.5px;font-weight:400}
.inout{display:grid;grid-template-columns:1fr 1fr;gap:10px}.inout div{border-radius:16px;padding:12px 14px}.inout strong{display:block;font-size:22px}.in{background:var(--grs);color:var(--gr)}.out{background:var(--reds);color:var(--red)}.net{display:flex;justify-content:space-between;align-items:center;font-weight:600}.net strong{font-size:19px}
.tl{display:flex;gap:11px;align-items:center;background:var(--card);border-radius:14px;padding:9px 12px;font-weight:600;font-size:14px}.tl div{text-align:right}.tl em{display:block;font-style:normal;font-size:12px}.ok{color:var(--gr)}.bad{color:var(--red)}
.tabs{display:flex;background:var(--card);border:1px solid var(--line);border-radius:14px;padding:4px}.tabs span{flex:1;text-align:center;padding:9px;border-radius:10px;font-weight:600;font-size:13px}
.due{display:flex;gap:13px;align-items:center;background:var(--reds);border-radius:16px;padding:14px}.due u{text-decoration:none;width:44px;height:44px;border-radius:14px;background:var(--card);display:grid;place-items:center;color:var(--red);font-weight:700;font-size:20px}.due small{display:block;color:var(--mut)}.due strong{font-size:20px;color:var(--red)}
.calm{background:var(--grs)}.calm u{color:var(--gr)}.calm strong{color:var(--ink);font-size:17px}.pr{display:flex;gap:11px;align-items:center;padding:8px 0;border-bottom:1px solid var(--line);font-weight:600}.pr i{font-style:normal;width:38px;height:38px;border-radius:50%;background:var(--ys);display:grid;place-items:center;font-size:13px}.pr span{flex:1}.pr small{display:block;color:var(--gr);font-size:12px}.pr b{text-align:right}
.lang{padding-top:20px}.lang .scene{display:block;margin:0 auto 8px}.lang h4{font-size:23px}.lang p{color:var(--mut);margin:4px 0 14px;font-size:14px}.opt{display:flex;justify-content:space-between;align-items:center;background:var(--card);border:1px solid var(--line);border-radius:15px;padding:16px;font-weight:600;margin-bottom:10px}.opt i{width:20px;height:20px;border-radius:50%;border:2px solid var(--soft)}.opt.on{border-color:var(--ink)}.opt.on i{border:6px solid var(--ink)}
.set{display:flex;flex-wrap:wrap;gap:14px;margin-top:16px}.set div{background:var(--card);border-radius:18px;padding:12px;text-align:center;font-size:13px;color:var(--mut)}.set .scene{width:150px;height:112px;display:block}
button{font:inherit;font-weight:600;margin-top:14px;padding:12px 18px;border-radius:12px;border:1px solid var(--line);background:var(--card);color:var(--ink);cursor:pointer}
"""
if __name__ == "__main__":
    html = f"""<!DOCTYPE html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width"><title>Storely UI review</title><style>{CSS}</style>
<h1>Storely UI: what to improve next</h1><p class="lead">3D pictures stay for the places you go to. New SVG drawings are for empty screens, and small SVG icons are for lists. All figures are made up.</p>
<button onclick="document.documentElement.toggleAttribute('data-dark')">Light / dark</button>
{sec(1, "Empty screens", "A new shop sees these first. Today each has the same small grey icon, and Expenses has only a line of text.", s1)}
<div class="row">{s1b}</div>
{sec(2, "Reports", "Today: shortcuts run off the side, labels mix styles, and money still to come is far down. New: one sales card, then every report in a grid.", s2)}
{sec(3, "Day book", "Today an unpaid bill shows as +₹1,280, as if the money came in. New: came in, went out, and Paid or Unpaid on each bill.", s3)}
{sec(4, "Parties when nobody owes", "The card stays red even at ₹0. New: calm green when all is settled; red only when money is due.", s4)}
{sec(5, "First screen", "The first thing a new user sees is a small icon. New: the shop drawing and a welcome.", s5)}
<section><h2>All eight drawings</h2><div class="set">{"".join(f"<div>{scene(v)}{k}</div>" for k, v in SCENES.items())}</div></section></html>"""
    (HERE / "app-review.html").write_text(html)
