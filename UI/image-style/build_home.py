"""Writes home-layouts.html: three ways to lay out Home's quick actions."""
from pathlib import Path

ICONS = [("bills", "Invoices"), ("purchases", "New purchase"), ("expenses", "Add expense"),
         ("day-book", "Day book"), ("reports", "Reports"), ("labels", "Labels")]
A = "../../assets/pictures/"


def pic(name, dark, size):
    folder = "icons/dark/" if dark and name in ("reports", "expenses") else "icons/"
    return f'<img src="{A}{folder}{name}.webp" width="{size}" height="{size}" alt="">'


def add(dark):
    return (f'<div class="add">{pic("add-item", dark, 52)}<div><b>Add item</b>'
            '<small>Name, price and stock</small></div><i>+</i></div>')


def grid(dark, size):
    return '<div class="grid">' + "".join(
        f'<div class="q">{pic(n, dark, size)}<span>{t}</span></div>' for n, t in ICONS) + "</div>"


def phone(kind, dark):
    size = 60 if kind == "a" else 52
    body = add(dark) + grid(dark, size) if kind == "b" else grid(dark, size) + add(dark)
    if kind == "b":
        body = f'<div class="card">{body}</div>'
    return (f'<div class="phone {kind} {"dark" if dark else ""}"><div class="hero"><small>Sales</small><b>₹0</b></div>'
            f'<div class="bar">✦&nbsp; Quick bill · <b>“Add 1 kg rice”</b><i></i></div>{body}'
            f'<div class="ban"><div><small>Storely AI</small><b>Start voice billing</b></div>'
            f'<img src="{A}banners/voice.webp" width="96" height="96" alt=""></div></div>')


NAMES = {"a": "A · Clean", "b": "B · One card", "c": "C · Tiles"}
CSS = """
*{box-sizing:border-box}body{margin:0;padding:20px;background:#d9dce1;font-family:Roboto,system-ui,sans-serif;color:#16171b}
main{display:grid;grid-template-columns:repeat(3,360px);gap:16px 24px;justify-content:center}h2{margin:0;font-size:18px}
.phone{--s:#fff;--t:#16171b;--m:#6b7078;--l:#e7e9ed;--y:#fff1c2;background:#f7f9fb;color:var(--t);padding:16px;border-radius:24px;display:grid;gap:14px;align-content:start}
.dark{--s:#16181d;--t:#fff;--m:#a0a5ae;--l:#2a2d34;--y:#2d2614;background:#0f1115}
.hero{background:#ffc21a;color:#16171b;border-radius:24px;padding:14px 18px;height:84px}.hero b{display:block;font-size:30px}
.bar{background:#16171b;color:#ccc;border-radius:40px;height:56px;padding:0 6px 0 18px;display:flex;align-items:center;gap:4px;font-size:14px}.dark .bar{background:#1b1e24}.bar b{color:#fff}.bar i{margin-left:auto;width:44px;height:44px;border-radius:50%;background:#ffc21a}
.grid{display:grid;grid-template-columns:repeat(3,1fr);gap:14px 8px}.q{display:grid;justify-items:center;gap:6px;font-size:13px;font-weight:600;text-align:center}
.add{display:flex;align-items:center;gap:12px;background:var(--y);border-radius:18px;padding:8px 12px;min-height:72px}.add b{display:block;font-size:16px}.add small{color:var(--m);font-size:13px}.add i{margin-left:auto;width:40px;height:40px;border-radius:50%;background:#ffc21a;color:#16171b;font:500 26px/38px Roboto,system-ui;text-align:center}
.card{background:var(--s);border-radius:22px;padding:12px 12px 16px;display:grid;gap:16px}
.c .grid{gap:8px}.c .q{background:var(--s);border-radius:18px;padding:12px 4px}
.ban{display:flex;justify-content:space-between;align-items:center;background:linear-gradient(135deg,#f3f0ff,#e9e6ff);color:#16171b;border-radius:20px;padding:10px 18px}.ban small{color:#5b3fd0;font-weight:600}.ban b{display:block;font-size:18px}
"""
html = ('<!doctype html><meta charset="utf-8"><title>Home layouts</title><style>' + CSS + "</style><main>"
        + "".join(f"<h2>{n}</h2>" for n in NAMES.values())
        + "".join(phone(k, d) for d in (False, True) for k in NAMES) + "</main>")
Path(__file__).with_name("home-layouts.html").write_text(html)
