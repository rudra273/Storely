"""Writes quick-bill.html: designs for Home's Quick bill row (needs Pillow)."""
import base64
import io
from pathlib import Path
from PIL import Image

HERE = Path(__file__).parent
PICS = HERE.parent.parent / "assets/pictures"


def uri(data):
    return "data:image/webp;base64," + base64.b64encode(data).decode()


def mic():
    """Only the microphone of the voice banner, without the receipt."""
    im = Image.open(HERE / "banners-3d/voice.webp").convert("RGBA")
    im = im.crop((0, 0, int(im.width * .47), im.height))
    im = im.crop(im.getchannel("A").point(lambda v: 255 if v > 40 else 0).getbbox())
    im.thumbnail((200, 200))
    out = io.BytesIO()
    im.save(out, "WEBP", quality=88)
    return uri(out.getvalue())


def icon(name, dark):
    sub = "dark/" if dark and name in ("reports", "expenses") else ""
    return uri((PICS / f"icons/{sub}{name}.webp").read_bytes())


TILES = [("bills", "Invoices", .95), ("purchases", "New purchase", 1.07), ("expenses", "Add expense", .94),
         ("day-book", "Day book", .91), ("reports", "Reports", 1.05), ("labels", "Labels", 1.13)]
MIC = mic()
GLYPH = ('<svg viewBox="0 0 24 24" width="22" height="22" fill="currentColor"><path d="M12 14a3 3 0 0 0 3-3V5a3 3 0 0 0-6 0v6'
         'a3 3 0 0 0 3 3zm5-3a5 5 0 0 1-10 0H5a7 7 0 0 0 6 6.900V21h2v-3.100A7 7 0 0 0 19 11z"/></svg>')
ZIG = "".join("l4.500-4 4.500 4" for _ in range(6))
ZAG = "".join("l-4.500 4-4.500-4" for _ in range(6))
BOT = (f'<svg class="bot" viewBox="0 0 72 72" width="52" height="52"><defs><linearGradient id="bg" x2="1" y2="1"><stop stop-color="#7d60f5"/>'
       f'<stop offset="1" stop-color="#4e33c0"/></linearGradient></defs><path d="M9 10{ZIG}v52{ZAG}z" fill="url(#bg)" stroke="url(#bg)" stroke-width="2.500" stroke-linejoin="round"/>'
       '<path d="M17 55h20" stroke="#c9beff" stroke-width="3" stroke-linecap="round"/><path d="M47 55h8" stroke="#ffc21a" stroke-width="3.500" stroke-linecap="round"/>'
       '<g class="eyes" fill="#fff"><rect x="22.600" y="18.500" width="6.800" height="15" rx="3.400"/><rect x="42.600" y="18.500" width="6.800" height="15" rx="3.400"/></g>'
       '<path d="M29.500 39h13q0 8-6.500 8t-6.500-8z" fill="#fff"/></svg>')
WAVE = '<span class="wave">' + "".join("<i></i>" for _ in range(5)) + "</span>"
EX = '<span class="ex">“Ramesh ke liye 2 aloo”</span>'
BOT3 = ('<span class="b3">' + "".join(f'<img class="{n}" src="{uri((HERE / f"biller-3d/{n}.webp").read_bytes())}" alt="">'
                                      for n in ("open", "blink", "happy", "listen")) + "</span>")
ROWS = {
    "Now": f'<div class="r now"><span class="sp">✦</span><span class="one">Quick bill · <b>{EX}</b></span><i class="mic">{GLYPH}</i></div>',
    "1 · 3D mic (locked)": f'<div class="r card"><img src="{MIC}" height="46" alt=""><div><b>Speak a bill</b><small>{EX}</small></div><i class="pill">{WAVE}Speak</i></div>',
    "2 · Biller (locked)": f'<div class="r bil">{BOT}<div class="bub"><b>Tell me the bill</b><small>{EX}</small></div><i class="mic v">{GLYPH}</i></div>',
    "3 · 3D Biller (new)": f'<div class="r bil b3d">{BOT3}<div class="bub"><b>Tell me the bill</b><small>{EX}</small></div><i class="mic v">{GLYPH}</i></div>',
}


def phone(row, dark):
    tiles = "".join(f'<div class="q"><span><img src="{icon(n, dark)}" style="width:{44 * k:.0f}px;height:{44 * k:.0f}px" alt=""></span>{t}</div>' for n, t, k in TILES)
    return (f'<div class="ph {"dark" if dark else ""}"><div class="hero">Money received<b>₹0</b></div>{row}<div class="g">{tiles}</div>'
            f'<div class="add"><img src="{icon("add-item", dark)}" width="44" height="44" alt=""><div><b>Add item</b><small>Name, price and stock</small></div><i>+</i></div></div>')


CSS = """
*{box-sizing:border-box}body{margin:0;padding:20px;background:#d9dce1;font-family:Roboto,system-ui,sans-serif;color:#16171b}
main{display:grid;grid-template-columns:repeat(auto-fit,360px);gap:18px 22px;justify-content:center}h2{margin:0 0 8px;font-size:17px}
.ph{--b:#f7f9fb;--s:#fff;--t:#16171b;--m:#5b6068;--y:#fff1c2;--v:#f3f0ff;--vt:#5b3fd0;--k:#16171b;width:360px;background:var(--b);color:var(--t);border-radius:26px;padding:16px;overflow:hidden}
.dark{--b:#0f1115;--s:#16181d;--t:#fff;--m:#a0a5ae;--y:#3a3220;--v:#2a2447;--vt:#a99bff;--k:#1b1e24}
.hero{height:76px;border-radius:24px;background:#ffc21a;color:#16171b;padding:12px 18px;font-size:13px}.hero b{display:block;font-size:26px}
.r{height:56px;margin:12px 0 16px;display:flex;align-items:center;gap:12px;white-space:nowrap}.r b{font-size:15px;display:block;line-height:20px}.r small{font-size:13px;color:var(--m);line-height:17px}
.mic{width:44px;height:44px;flex:none;border-radius:50%;background:#ffc21a;color:#16171b;display:grid;place-items:center;margin-left:auto}
.now,.ink{background:var(--k);color:#fff;border-radius:40px;padding:0 6px 0 18px}.now .sp{color:#ffc21a;font-size:20px}.now{gap:10px}.now .one{white-space:normal;min-width:0;line-height:18px;font-size:14px;color:#c4c6cb}.now b{display:inline;color:#fff;font-size:14px}
.card{background:var(--s);border-radius:18px;padding:0 10px 0 14px}.pill{margin-left:auto;background:#ffc21a;color:#16171b;border-radius:30px;height:40px;padding:0 14px;display:flex;align-items:center;gap:8px;font:600 14px Roboto,system-ui}
.bil{background:var(--v);border-radius:18px;padding:0 6px 0 10px}.bil .bub{background:var(--s);border-radius:14px 14px 14px 4px;padding:4px 12px;flex:1}.bil small{color:var(--vt)}.mic.v{background:linear-gradient(135deg,#7d60f5,#4e33c0);color:#fff}
.ink{padding:0 20px 0 6px}.ink .mic{margin:0}.ink small{color:#c4c6cb}.ink .wave{margin-left:auto;height:28px;color:#ffc21a}.ink .wave i{width:4px}
.b3d{padding-left:6px;gap:8px}.b3{position:relative;width:60px;height:60px;flex:none;margin:-6px 0 -2px}.b3 img{position:absolute;inset:0;width:100%;height:100%;opacity:0}.b3 .open,.b3.f-blink .blink,.b3.f-happy .happy,.b3.f-listen .listen{opacity:1}.b3:not([class*=f-]) .open{opacity:1}.b3[class*=f-] .open{opacity:0}
.show{grid-column:1/-1;background:#fff;border-radius:24px;padding:16px;display:flex;flex-wrap:wrap;gap:8px 36px;justify-content:center;font-weight:600;text-align:center}.show img{width:150px;height:150px;display:block}
.wave{display:flex;align-items:center;gap:3px;height:16px}.wave i{width:3px;height:100%;border-radius:3px;background:currentColor;transform:scaleY(.4);animation:w 1.200s ease-in-out infinite alternate}
.wave i:nth-child(2){animation-delay:-.4s;transform:scaleY(.8)}.wave i:nth-child(3){animation-delay:-.9s;transform:scaleY(1)}.wave i:nth-child(4){animation-delay:-.6s;transform:scaleY(.65)}.wave i:nth-child(5){animation-delay:-.2s;transform:scaleY(.35)}
@keyframes w{from{transform:scaleY(.25)}to{transform:scaleY(1)}}.eyes{transform-origin:36px 26px;animation:bl 4s infinite}@keyframes bl{0%,94%,100%{transform:scaleY(1)}97%{transform:scaleY(.1)}}
@media(prefers-reduced-motion:reduce){*{animation:none!important}}
.g{display:grid;grid-template-columns:repeat(3,1fr);gap:12px}.q{background:var(--s);border-radius:18px;padding:10px 4px;display:grid;justify-items:center;gap:6px;font-size:12.500px;line-height:15.600px;font-weight:600}.q span{width:44px;height:44px;display:grid;place-items:center}
.add{margin-top:12px;background:var(--y);border-radius:18px;padding:8px 12px;display:flex;align-items:center;gap:12px}.add b{display:block;font-size:16px}.add small{font-size:13px;color:var(--m)}.add i{margin-left:auto;width:40px;height:40px;border-radius:50%;background:#ffc21a;color:#16171b;font:500 26px/38px Roboto;text-align:center}
"""
JS = """const E=['“Ramesh ke liye 2 aloo”','“Add 1 kg rice”','“दो पैकेट दूध”'];let n=0;setInterval(()=>{n=(n+1)%3;document.querySelectorAll('.ex').forEach(e=>e.textContent=E[n])},3800);const F=['','','blink','','listen','','listen','','','blink','','happy','happy','happy'];let k=0;if(!matchMedia('(prefers-reduced-motion:reduce)').matches)setInterval(()=>{const f=F[k=(k+1)%F.length];document.querySelectorAll('.b3').forEach(b=>b.className='b3'+(f?' f-'+f:''))},260)"""
html = ('<!doctype html><meta charset="utf-8"><meta name="viewport" content="width=device-width"><title>Quick bill row</title><style>' + CSS + "</style><main>"
        + "".join(f"<div><h2>{n}{' (dark)' if d else ''}</h2>{phone(r, d)}</div>" for d in (False, True) for n, r in ROWS.items())
        + "<div class=show>" + "".join(f'<div><img src="{uri((HERE / f"biller-3d/{n}.webp").read_bytes())}" alt="">{t}</div>' for n, t in
                                (("open", "Ready"), ("blink", "Blink"), ("listen", "Talking"), ("happy", "Happy"))) + "</div>"
        + f"</main><script>{JS}</script>")
(HERE / "quick-bill.html").write_text(html)
