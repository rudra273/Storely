"""The line drawings for empty and first screens. build_art.py renders them."""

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
