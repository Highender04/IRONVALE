# Draws the IRONVALE UI icon sheet (cartoon game icons: thick outline, bevel shading).
# Run: py tools/icons/make_icons.py  ->  tools/icons/out/ironvale_icons.png (8x3 cells of 128 px) + preview.
import math, os
from PIL import Image, ImageDraw, ImageFilter, ImageChops

S = 512                      # draw size per cell; downsampled to CELL
CELL = 128
OUT = os.path.join(os.path.dirname(__file__), "out")
INK = (28, 18, 12)

P = {  # base, light, dark
    "gold": ((238, 180, 48), (255, 232, 140), (170, 104, 18)),
    "gold2": ((214, 146, 34), (246, 200, 96), (150, 88, 14)),
    "steel": ((178, 188, 200), (240, 246, 252), (104, 112, 128)),
    "wood": ((150, 96, 52), (204, 146, 88), (96, 58, 28)),
    "wood2": ((110, 68, 36), (156, 104, 60), (70, 40, 20)),
    "red": ((206, 58, 48), (246, 122, 100), (128, 28, 24)),
    "blue": ((60, 118, 214), (132, 182, 250), (32, 66, 140)),
    "green": ((96, 178, 72), (166, 224, 114), (50, 108, 38)),
    "purple": ((150, 92, 222), (204, 156, 255), (88, 48, 150)),
    "paper": ((238, 222, 184), (255, 248, 226), (188, 160, 116)),
    "stone": ((150, 146, 140), (202, 198, 188), (96, 92, 88)),
    "flame": ((255, 148, 38), (255, 214, 92), (206, 66, 20)),
    "yellow": ((255, 220, 90), (255, 248, 200), (240, 160, 40)),
    "cyan": ((70, 206, 230), (196, 250, 255), (28, 126, 160)),
    "ruby": ((222, 46, 78), (255, 140, 160), (130, 16, 44)),
    "dark": ((60, 46, 36), (96, 78, 62), (36, 26, 20)),
}

def blank(): return Image.new("L", (S, S), 0)

def shifted(m, dx, dy):
    out = blank(); out.paste(m, (dx, dy)); return out

def dilate(m, r):
    return m.filter(ImageFilter.MaxFilter(r * 2 + 1)) if r > 0 else m

class Icon:
    def __init__(self):
        self.layers = []
    def add(self, mask, pal, bevel=14, ink=True):
        self.layers.append((mask, pal, bevel, ink)); return mask
    # shape helpers, each returns a mask
    def ell(self, box, pal, **k):
        m = blank(); ImageDraw.Draw(m).ellipse(box, fill=255); return self.add(m, pal, **k)
    def poly(self, pts, pal, **k):
        m = blank(); ImageDraw.Draw(m).polygon([tuple(map(round, p)) for p in pts], fill=255); return self.add(m, pal, **k)
    def rect(self, box, pal, r=0, **k):
        m = blank(); ImageDraw.Draw(m).rounded_rectangle(box, radius=r, fill=255); return self.add(m, pal, **k)
    def line(self, pts, w, pal, **k):
        m = blank(); d = ImageDraw.Draw(m); d.line(pts, fill=255, width=w, joint="curve")
        for p in (pts[0], pts[-1]): d.ellipse((p[0] - w / 2, p[1] - w / 2, p[0] + w / 2, p[1] + w / 2), fill=255)
        return self.add(m, pal, **k)
    def arc(self, box, a0, a1, w, pal, **k):
        m = blank(); ImageDraw.Draw(m).arc(box, a0, a1, fill=255, width=w); return self.add(m, pal, **k)

    def render(self):
        img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
        union = blank()
        for m, *_ in self.layers: union = ImageChops.lighter(union, m)
        # soft drop shadow, then the thick outer outline
        sh = shifted(dilate(union, 18), 0, 16).filter(ImageFilter.GaussianBlur(10))
        img.paste((0, 0, 0, 255), (0, 0), sh.point(lambda v: v * .45))
        img.paste(INK + (255,), (0, 0), dilate(union, 16))
        for m, (base, light, dark), k, ink in self.layers:
            if ink: img.paste(INK + (255,), (0, 0), dilate(m, 5))   # inner separation line
            img.paste(base + (255,), (0, 0), m)
            if k:
                hi = ImageChops.subtract(m, shifted(m, k, k))
                lo = ImageChops.subtract(m, shifted(m, -k, -k))
                img.paste(light + (255,), (0, 0), hi)
                img.paste(dark + (255,), (0, 0), lo)
        return img.resize((CELL, CELL), Image.LANCZOS)

def rot(pts, deg, c=(256, 256)):
    a = math.radians(deg); ca, sa = math.cos(a), math.sin(a)
    return [(c[0] + (x - c[0]) * ca - (y - c[1]) * sa, c[1] + (x - c[0]) * sa + (y - c[1]) * ca) for x, y in pts]

def shine(i, x, y, r):  # small white gloss spot
    i.ell((x - r, y - r * .7, x + r, y + r * .7), ((255, 255, 240), (255, 255, 255), (255, 250, 220)), bevel=0, ink=False)

def crown_pts(x0, x1, y0, y1):
    w = x1 - x0
    return [(x0, y1), (x0, y0 + (y1 - y0) * .1), (x0 + w * .25, y0 + (y1 - y0) * .55), (x0 + w * .5, y0),
            (x0 + w * .75, y0 + (y1 - y0) * .55), (x1, y0 + (y1 - y0) * .1), (x1, y1)]

def coin(i, x0, y0, x1, y1, emblem=True):
    t = (y1 - y0) * .1
    i.ell((x0, y0 + t, x1, y1 + t), P["gold2"])
    i.ell((x0, y0, x1, y1), P["gold"])
    if emblem:
        cx, cy, w, h = (x0 + x1) / 2, (y0 + y1) / 2, (x1 - x0), (y1 - y0)
        i.ell((cx - w * .32, cy - h * .32, cx + w * .32, cy + h * .32), P["gold2"], bevel=8)
        i.poly(crown_pts(cx - w * .2, cx + w * .2, cy - h * .18, cy + h * .16), P["yellow"], bevel=6)
    shine(i, x0 + (x1 - x0) * .3, y0 + (y1 - y0) * .22, (x1 - x0) * .07)

def sword(i, deg, pal_blade="steel"):
    blade = [(234, 340), (234, 120), (256, 64), (278, 120), (278, 340)]
    i.poly(rot(blade, deg), P[pal_blade])
    i.poly(rot([(186, 330), (326, 330), (326, 362), (186, 362)], deg), P["gold"], bevel=8)
    i.poly(rot([(242, 362), (270, 362), (270, 432), (242, 432)], deg), P["wood"], bevel=6)
    c = rot([(256, 448)], deg)[0]; i.ell((c[0] - 22, c[1] - 22, c[0] + 22, c[1] + 22), P["gold"], bevel=6)

def star_pts(cx, cy, ro, ri, n=5, a0=-90):
    return [(cx + (ro if k % 2 == 0 else ri) * math.cos(math.radians(a0 + k * 180 / n)),
             cy + (ro if k % 2 == 0 else ri) * math.sin(math.radians(a0 + k * 180 / n))) for k in range(2 * n)]

ICONS = {}
def icon(name):
    def reg(f): ICONS[name] = f; return f
    return reg

@icon("Gold")
def _(i): coin(i, 86, 80, 426, 404)

@icon("Economy")
def _(i):
    for k, y in enumerate((340, 290, 240)):
        i.ell((70, y + 26, 300, y + 106), P["gold2"]); i.ell((70, y, 300, y + 80), P["gold"])
    coin(i, 230, 150, 446, 420)

@icon("Gem")
def _(i):
    i.poly([(150, 110), (362, 110), (440, 210), (256, 430), (72, 210)], P["ruby"])
    i.poly([(180, 128), (332, 128), (382, 206), (130, 206)], (P["ruby"][1], (255, 200, 210), P["ruby"][0]), bevel=0)
    i.poly([(130, 216), (382, 216), (256, 400)], (P["ruby"][2], P["ruby"][0], (90, 10, 30)), bevel=0)
    shine(i, 210, 160, 22)

@icon("Crown")
def _(i):
    for x, y in ((92, 140), (256, 92), (420, 140)): i.ell((x - 28, y - 28, x + 28, y + 28), P["gold"], bevel=8)
    i.poly(crown_pts(92, 420, 104, 330), P["gold"])
    i.rect((84, 310, 428, 400), P["gold2"], r=14)
    i.ell((228, 326, 284, 382), P["ruby"], bevel=8)
    i.ell((128, 334, 168, 374), P["blue"], bevel=6); i.ell((344, 334, 384, 374), P["blue"], bevel=6)

@icon("House")
def _(i):
    i.rect((318, 120, 366, 230), P["stone"], bevel=8)
    i.rect((126, 240, 386, 430), P["paper"])
    i.poly([(80, 270), (256, 96), (432, 270)], P["red"])
    i.rect((214, 320, 298, 430), P["wood"], r=30, bevel=8)
    i.rect((150, 284, 196, 330), P["blue"], bevel=6); i.rect((318, 284, 364, 330), P["blue"], bevel=6)

@icon("Army")
def _(i): sword(i, -42); sword(i, 42)

@icon("Sword")
def _(i): sword(i, 40)

@icon("Bow")
def _(i):
    i.line([(178, 84), (178, 436)], 8, P["paper"], bevel=0)
    i.arc((96, 80, 296, 440), 100, 260, 40, P["wood"], bevel=10)
    i.line([(150, 260), (400, 260)], 18, P["wood"], bevel=4)
    i.poly([(390, 226), (460, 260), (390, 294)], P["steel"], bevel=8)
    i.poly([(110, 228), (170, 248), (170, 272), (110, 292), (130, 260)], P["red"], bevel=6)

@icon("Castle")
def _(i):
    i.rect((196, 96, 316, 220), P["stone"])
    for x in (196, 240, 284): i.rect((x, 66, x + 32, 106), P["stone"], bevel=6)
    i.rect((100, 210, 412, 432), P["stone"])
    for x in (100, 166, 232, 298, 364): i.rect((x, 172, x + 48, 220), P["stone"], bevel=6)
    i.rect((214, 300, 298, 432), P["dark"], r=40, bevel=6)
    i.rect((138, 262, 168, 312), P["dark"], bevel=0); i.rect((344, 262, 374, 312), P["dark"], bevel=0)

@icon("Tower")
def _(i):
    i.rect((170, 160, 342, 440), P["stone"])
    i.poly([(140, 178), (256, 40), (372, 178)], P["blue"])
    i.rect((236, 220, 276, 300), P["dark"], r=18, bevel=0)
    i.rect((214, 360, 298, 440), P["wood"], r=36, bevel=6)

@icon("Flag")
def _(i):
    i.rect((122, 92, 150, 456), P["wood"], bevel=6)
    i.ell((112, 56, 160, 104), P["gold"], bevel=6)
    i.poly([(150, 104), (420, 104), (372, 186), (420, 268), (150, 268)], P["red"])
    i.ell((226, 144, 298, 216), P["gold"], bevel=8)

@icon("Book")
def _(i):
    i.rect((128, 360, 404, 430), P["paper"], r=10, bevel=6)
    i.rect((102, 90, 392, 392), P["red"], r=20)
    i.rect((102, 90, 150, 392), P["ruby"], r=12, bevel=6)
    i.poly([(270, 170), (320, 240), (270, 310), (220, 240)], P["gold"], bevel=8)

@icon("Siege")
def _(i):
    i.line([(186, 350), (360, 138)], 32, P["wood"], bevel=8)
    i.ell((314, 60, 420, 166), P["stone"])
    i.rect((96, 322, 416, 368), P["wood"], bevel=8)
    for x in (100, 310):
        i.ell((x, 340, x + 100, 440), P["wood2"]); i.ell((x + 34, 374, x + 66, 406), P["steel"], bevel=6)

@icon("Horse")
def _(i):
    i.arc((106, 80, 406, 430), 135, 405, 76, P["steel"])
    for a in (160, 200, 240, 300, 340, 380):
        r = math.radians(a); x, y = 256 + 112 * math.cos(r), 255 + 137 * math.sin(r)
        i.ell((x - 11, y - 11, x + 11, y + 11), P["dark"], bevel=0)

@icon("Flame")
def _(i):
    i.poly([(256, 54), (330, 160), (392, 250), (388, 356), (322, 432), (190, 432), (124, 356), (120, 254), (168, 192), (198, 246), (214, 150)], P["flame"])
    i.poly([(262, 210), (310, 292), (318, 368), (276, 418), (220, 412), (194, 360), (214, 284)], P["yellow"], bevel=8)

@icon("Leaf")
def _(i):
    n = 24
    right = [(256 + 130 * math.sin(math.pi * k / n) ** 0.8, 60 + 380 * k / n) for k in range(n + 1)]
    left = [(512 - x, y) for x, y in reversed(right)]
    i.poly(rot(right + left, 35), P["green"])
    i.line(rot([(256, 110), (256, 470)], 35), 12, (P["green"][2],) * 3, bevel=0)

@icon("Wheat")
def _(i):
    i.line([(256, 140), (256, 460)], 16, P["gold2"], bevel=4)
    for k in range(5):
        y = 120 + k * 58
        for s in (-1, 1):
            i.poly(rot([(256, y), (256 + s * 36, y - 40), (256 + s * 64, y + 6), (256 + s * 30, y + 46)], 0), P["gold"], bevel=8)
    i.ell((228, 50, 284, 136), P["gold"], bevel=8)

@icon("Magic")
def _(i):
    i.poly(star_pts(240, 270, 200, 70, 4, -90), P["purple"])
    i.poly(star_pts(390, 120, 70, 24, 4, -90), P["cyan"], bevel=6)
    i.poly(star_pts(400, 380, 46, 16, 4, -90), P["cyan"], bevel=4)

@icon("Anchor")
def _(i):
    i.arc((96, 170, 416, 450), 10, 170, 40, P["steel"])
    i.rect((236, 120, 276, 430), P["steel"])
    i.rect((160, 168, 352, 204), P["steel"], r=12, bevel=8)
    i.arc((206, 50, 306, 150), 0, 360, 30, P["steel"], bevel=8)
    for s in (-1, 1): i.poly([(256 + s * 160, 270), (256 + s * 196, 340), (256 + s * 124, 330)], P["steel"], bevel=6)

@icon("Wing")
def _(i):
    pivot = (380, 130)
    for k, (ang, ln) in enumerate(((200, 300), (218, 280), (236, 250), (254, 210))):
        r = math.radians(ang); end = (pivot[0] + ln * math.cos(-r) * -1 * -1, pivot[1] - ln * math.sin(r))
        end = (pivot[0] + ln * math.cos(r), pivot[1] - ln * math.sin(r))
        i.line([pivot, end], 64, P["paper"] if k % 2 == 0 else P["steel"], bevel=10)
    i.ell((320, 80, 440, 200), P["paper"])

@icon("Ward")
def _(i):
    i.poly([(96, 84), (416, 84), (416, 250), (256, 448), (96, 250)], P["gold"])
    i.poly([(136, 120), (376, 120), (376, 244), (256, 400), (136, 244)], P["blue"])
    i.rect((238, 140, 274, 370), P["gold"], bevel=6); i.rect((170, 200, 342, 236), P["gold"], bevel=6)

@icon("Star")
def _(i):
    i.poly(star_pts(256, 268, 210, 92), P["gold"])
    shine(i, 220, 200, 22)

@icon("Hourglass")
def _(i):
    i.poly([(150, 110), (362, 110), (266, 256), (246, 256)], P["cyan"]); i.poly([(246, 256), (266, 256), (362, 402), (150, 402)], P["cyan"])
    i.poly([(196, 330), (316, 330), (340, 392), (172, 392)], P["yellow"], bevel=6)
    i.rect((110, 70, 402, 120), P["wood"], r=12); i.rect((110, 392, 402, 442), P["wood"], r=12)

@icon("Trophy")
def _(i):
    i.arc((80, 120, 220, 280), 90, 270, 30, P["gold"], bevel=6); i.arc((292, 120, 432, 280), 270, 450, 30, P["gold"], bevel=6)
    i.poly([(140, 90), (372, 90), (352, 240), (296, 300), (216, 300), (160, 240)], P["gold"])
    i.rect((230, 290, 282, 370), P["gold2"], bevel=6)
    i.rect((160, 360, 352, 430), P["wood"], r=10)
    i.poly(star_pts(256, 180, 52, 22), P["yellow"], bevel=6)

ORDER = ["Gold", "Economy", "Gem", "Crown", "House", "Army", "Sword", "Bow",
         "Castle", "Tower", "Flag", "Book", "Siege", "Horse", "Flame", "Leaf",
         "Wheat", "Magic", "Anchor", "Wing", "Ward", "Star", "Hourglass", "Trophy"]

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    sheet = Image.new("RGBA", (CELL * 8, CELL * 3), (0, 0, 0, 0))
    for n, name in enumerate(ORDER):
        ic = Icon(); ICONS[name](ic)
        sheet.paste(ic.render(), ((n % 8) * CELL, (n // 8) * CELL))
    sheet.save(os.path.join(OUT, "ironvale_icons.png"))
    prev = Image.new("RGBA", sheet.size, (34, 30, 26, 255)); prev.alpha_composite(sheet)
    prev.save(os.path.join(OUT, "preview.png"))
    print("ok", len(ORDER))
