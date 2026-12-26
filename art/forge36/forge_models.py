# Blacksmith and tutorial props: blocky models built on a grid, merged to few boxes, previewed in Blender, exported to Luau.
# Run: blender -b --factory-startup --python art/forge36/forge_models.py -- <out dir>
# Writes <out>/sheet.png and src/ReplicatedStorage/RTS/RTSForgeModels36.luau (nothing is uploaded to Roblox).
import sys, os, math
import numpy as np
OUT = sys.argv[sys.argv.index('--') + 1] if '--' in sys.argv else '.'
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, '..', '..'))
PAL = dict(iron=(112, 118, 128), ironL=(152, 160, 170), ironD=(74, 78, 88), steel=(166, 188, 208), steelL=(220, 234, 244), steelD=(110, 130, 154),
           gold=(232, 178, 62), goldL=(255, 220, 122), goldD=(176, 122, 38), wood=(128, 86, 52), woodL=(162, 114, 70), woodD=(88, 58, 38),
           leather=(110, 62, 44), red=(190, 58, 50), redD=(134, 38, 38), blue=(58, 108, 190), blueD=(38, 72, 136), stone=(142, 140, 136), stoneL=(176, 174, 168),
           stoneD=(100, 98, 98), white=(238, 232, 216), green=(96, 150, 64), greenD=(62, 106, 48), straw=(226, 182, 78), strawL=(248, 214, 122), black=(44, 44, 52),
           horse=(126, 82, 54), horseD=(84, 54, 38), Gfire=(255, 142, 40), GfireL=(255, 214, 92), Gice=(126, 214, 250), Gven=(128, 226, 84), Gbolt=(176, 190, 255), Grune=(255, 226, 140))
KEYS = list(PAL)
CI = {k: i + 1 for i, k in enumerate(KEYS)}  # 0 = empty
METAL = {1: ('iron', 'ironL', 'ironD'), 2: ('steel', 'steelL', 'steelD'), 3: ('steel', 'steelL', 'steelD')}
S = 48


class G:
    """x -24..24, y 0..48 up, z -24..24 (front is -z). Later shapes win."""
    def __init__(s):
        s.a = np.zeros((S, S, S), np.int16)
        i = np.arange(S) + .5
        s.X, s.Y, s.Z = np.meshgrid(i - 24, i, i - 24, indexing='ij')

    def put(s, m, c):
        s.a[m] = CI[c] if c else 0
        return s

    def box(s, x0, x1, y0, y1, z0, z1, c):
        return s.put((s.X > x0) & (s.X < x1) & (s.Y > y0) & (s.Y < y1) & (s.Z > z0) & (s.Z < z1), c)

    def sym(s, x0, x1, *r):
        s.box(x0, x1, *r)
        return s.box(-x1, -x0, *r)

    def ell(s, x, y, z, rx, ry, rz, c):
        return s.put(((s.X - x) / rx) ** 2 + ((s.Y - y) / ry) ** 2 + ((s.Z - z) / rz) ** 2 < 1, c)

    def prof(s, y0, y1, w, z0, z1, c, cx=0):
        """width profile: w(t) = half width at height t 0..1, stepped to whole cells"""
        t = (s.Y - y0) / (y1 - y0)
        hw = np.array([round(w(min(max(v, 0), 1))) for v in t[0, :, 0]])[None, :, None]
        return s.put((t > 0) & (t < 1) & (abs(s.X - cx) < hw) & (s.Z > z0) & (s.Z < z1), c)

    def ring(s, cx, cy, r0, r1, z0, z1, c, a0=-180, a1=180):
        d = np.hypot(s.X - cx, s.Y - cy)
        a = np.degrees(np.arctan2(s.Y - cy, s.X - cx))
        return s.put((d > r0) & (d < r1) & (a >= a0) & (a <= a1) & (s.Z > z0) & (s.Z < z1), c)

    def flame(s, x, y, z, h, w):
        for k, (sc, c) in enumerate(((1, 'Gfire'), (.55, 'GfireL'))):
            s.prof(y, y + h * sc, lambda t: w * sc * (1 - t) ** .7 + .4, z - w * .5 * sc - k, z + w * .5 * sc + k, c, x)
        return s


M = {}


def tiers(name, fn):
    for t in (1, 2, 3):
        g = G()
        fn(g, t, *METAL[t])
        M[name + str(t)] = g


def blade(g, t, m, l, d):
    g.box(-2, 2, 1, 11, -2, 2, 'leather' if t < 3 else 'blueD')
    for y in (3, 6, 9): g.box(-2, 2, y, y + 1, -3, 3, 'woodD' if t < 3 else 'gold')
    g.box(-3, 3, 0, 3, -3, 3, 'gold' if t == 3 else d)
    w = {1: 7, 2: 9, 3: 11}[t]
    g.box(-w, w, 11, 14, -3, 3, 'gold' if t == 3 else d)
    if t > 1: g.sym(w - 2, w, 13, 16 + (t == 3), -3, 3, 'goldL' if t == 3 else m)
    hw = {1: 4, 2: 5, 3: 6}[t]
    top = {1: 38, 2: 43, 3: 47}[t]
    g.prof(14, top, lambda v: hw if v < .72 else hw * (1 - v) / .28 + .4, -1, 1, l)
    g.prof(14, top - 3, lambda v: hw - 2 if v < .72 else (hw - 2) * (1 - v) / .28, -2, 2, m)
    g.box(-1, 1, 14, top - 11, -3, 3, d if t < 3 else 'gold')
    if t == 3: g.box(-2, 2, 11, 14, -4, 4, 'red')


def bow(g, t, m, l, d):
    c, e = {1: ('wood', 'woodD'), 2: ('woodL', 'steelD'), 3: ('blue', 'gold')}[t]
    g.ring(-14, 24, 21, 25, -2, 2, c, -62, 62)
    g.ring(-14, 24, 24, 26, -1, 1, e, -40, 40)
    g.box(6, 12, 20, 28, -3, 3, 'leather')
    for y in (4, 41): g.box(-6, 0, y, y + 3, -2, 2, e if t > 1 else 'woodD')
    g.box(-4, -3, 5, 43, -1, 1, 'white')
    g.box(-16, 20, 23, 25, -1, 1, 'woodL')
    g.box(18, 21, 22, 26, -1, 1, m if t < 3 else 'gold')
    g.box(21, 23, 23, 25, -1, 1, l)
    for x in (-16, -13): g.box(x, x + 2, 21, 27, -1, 1, 'red' if t < 3 else 'goldL')
    if t > 1: g.box(7, 11, 28, 30, -3, 3, e).box(7, 11, 18, 20, -3, 3, e)
    if t == 3: g.box(12, 14, 22, 26, -2, 2, 'Grune')


def armor(g, t, m, l, d):
    g.prof(6, 34, lambda v: 9 if v < .3 else 9 + (v - .3) * 6, -6, 6, m)
    g.box(-8, 8, 32, 35, -5, 5, d)
    g.box(-4, 4, 31, 36, -7, 7, None)
    g.box(-1, 1, 8, 31, -7, -5, l)
    g.sym(3, 9, 22, 30, -7, -5, l)
    for y in (9, 13, 17): g.box(-9, 9, y, y + 1, -7, 7, d)
    g.sym(10, 18, 27, 35, -6, 6, l)
    g.sym(11, 17, 24, 27, -5, 5, d)
    g.box(-9, 9, 4, 7, -7, 7, 'leather')
    g.box(-2, 2, 4, 7, -8, -6, 'gold')
    if t > 1: g.sym(10, 18, 34, 37, -4, 4, m).sym(12, 19, 29, 31, -7, 7, 'gold' if t == 3 else d)
    if t == 3:
        g.box(-3, 3, 20, 28, -8, -6, 'gold').box(-1, 1, 18, 30, -8, -6, 'goldL')
        g.box(-11, 11, 6, 34, 6, 8, 'red').box(-12, 12, 1, 12, 6, 8, 'redD')
        g.sym(16, 19, 35, 40, -2, 2, 'gold')


def horse(g, t, m, l, d):
    # horse head in profile, looking left, wearing more plate each level
    g.prof(2, 30, lambda v: 9 - v * 3, -4, 4, 'horse', 8)
    g.box(-2, 12, 24, 38, -5, 5, 'horse')
    g.box(-14, 0, 22, 33, -4, 4, 'horse')
    g.box(-17, -12, 21, 29, -4, 4, 'horseD')
    g.box(-16, -14, 26, 28, -5, 5, 'black')
    for z in (-4, 2): g.box(5, 9, 38, 43, z, z + 2, 'horseD')
    for i in range(7): g.box(11 + i * .6, 16 + i * .6, 34 - i * 5, 40 - i * 5, -2, 2, 'black' if i % 2 else 'horseD')
    g.box(-8, -6, 21, 34, -5, 5, 'leather')
    g.box(-8, 10, 27, 28, -6, 6, 'leather')
    if t == 1: g.box(-14, 0, 32, 34, -3, 3, m)
    if t >= 2:
        g.box(-13, 2, 33, 36, -4, 4, l).box(1, 9, 36, 39, -4, 4, m)
        g.box(-10, 2, 30, 33, -5, 5, m)
        for y in (4, 9, 14, 19): g.box(-1, 17, y, y + 4, -5, 5, m).box(-1, 17, y, y + 1, -6, 6, d)
    g.box(0, 3, 31, 34, -6, 6, 'black')
    if t == 3:
        g.box(-6, -3, 36, 45, -1, 1, 'gold').box(-7, -2, 35, 38, -2, 2, 'goldL')
        g.box(-1, 17, 2, 5, -6, 6, 'gold').box(3, 6, 39, 46, -2, 2, 'red').box(4, 9, 44, 48, -2, 2, 'red')
        g.box(5, 11, 11, 17, -6, 6, 'gold')


def siege(g, t, m, l, d):
    q = lambda v: np.floor(v / 2) * 2 + 1  # two-cell steps keep the ball to a few dozen boxes
    g.put(q(g.X) ** 2 + (q(g.Y) - 21) ** 2 + q(g.Z) ** 2 < 256, 'stone')
    g.put((g.a == CI['stone']) & (g.Y > 29), 'stoneL')
    g.put((g.a == CI['stone']) & (g.Y < 12), 'stoneD')
    for x, y, z in ((-9, 26, -11), (8, 18, -14), (2, 31, -10), (-6, 13, -13)): g.box(x - 2, x + 2, y - 2, y + 2, z - 4, z + 1, None)
    if t > 1:
        r = np.sqrt(q(g.X) ** 2 + (q(g.Y) - 21) ** 2 + q(g.Z) ** 2)
        g.put((r < 17.2) & (r > 12) & ((abs(g.X) < 2.6) | (abs(g.Y - 21) < 2.6)), 'ironD' if t == 2 else 'gold')
    if t == 2:
        for a in range(0, 360, 60):
            x, y = 16 * math.cos(math.radians(a)), 21 + 16 * math.sin(math.radians(a))
            g.box(x - 1, x + 1, y - 1, y + 1, -4, 4, 'ironL')
    if t == 3:
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1), (.7, .7), (-.7, .7), (.7, -.7), (-.7, -.7)):
            for k, w in ((16, 3), (19, 2), (21, 1)): g.box(dx * k - w, dx * k + w, 21 + dy * k - w, 21 + dy * k + w, -w, w, 'steelL' if w == 1 else 'steel')
        g.box(-3, 3, 18, 24, -20, -14, 'steel').box(-1, 1, 20, 22, -23, -18, 'steelL')


def wall(g, t, m, l, d):
    if t == 1:
        for i, x in enumerate(range(-15, 15, 6)):
            h = 28 + (i % 2) * 3
            g.box(x, x + 5, 2, h, -3, 3, 'wood' if i % 2 else 'woodL').box(x + 1, x + 4, h, h + 3, -2, 2, 'woodL').box(x + 2, x + 3, h + 3, h + 5, -1, 1, 'woodL')
        for y in (9, 21): g.box(-17, 17, y, y + 3, -5, -3, 'woodD')
        return
    a, b, c = ('stone', 'stoneL', 'stoneD')
    g.box(-11, 11, 2, 32, -11, 11, a).box(-13, 13, 1, 5, -13, 13, c)
    for i, y in enumerate(range(7, 31, 5)):
        for j, x in enumerate(range(-11 + (i % 2) * 4, 9, 8)): g.box(x, x + 3, y, y + 2, -12, 12, b if (i + j) % 2 else c)
    g.box(-13, 13, 31, 35, -13, 13, b if t == 2 else 'gold')
    for x in (-13, -4, 6):
        for z in (-13, -4, 6): g.box(x, x + 7, 35, 40, z, z + 7, b)
    g.box(-8, 8, 35, 41, -8, 8, None)
    g.box(-2, 2, 15, 24, -12, -9, 'black')
    if t == 3:
        g.sym(4, 9, 9, 29, -13, -11, 'blue').sym(5, 8, 7, 9, -13, -11, 'blueD').sym(5, 8, 19, 24, -14, -12, 'gold')
        g.box(-1, 1, 35, 48, -1, 1, 'woodD').box(1, 11, 41, 47, -1, 1, 'red').box(11, 13, 42, 46, -1, 1, 'redD')


for n, f in dict(blade=blade, bow=bow, armor=armor, horse=horse, siege=siege, wall=wall).items(): tiers(n, f)


def shield(g, face, rim):
    g.prof(3, 42, lambda v: 15 if v > .42 else 15 * (v / .42) ** .6 + .6, -2, 2, rim)
    g.prof(7, 39, lambda v: 12 if v > .42 else 12 * (v / .42) ** .6 + .3, -4, 1, face)


def arrows(g, glow):
    for x, y in ((-9, 4), (0, 8), (9, 4)):
        g.box(x - 1, x + 1, y, y + 28, -1, 1, 'woodL')
        g.box(x - 3, x + 3, y, y + 6, -1, 1, 'white').box(x - 1, x + 1, y - 1, y + 8, -2, 2, 'red')
        g.prof(y + 27, y + 38, lambda v: 5 * (1 - v) + .6, -2, 2, glow, x).box(x - 2, x + 2, y + 25, y + 28, -2, 2, 'ironD')


def bolt(g, x, y, z=0):
    for x0, x1, y0, y1 in ((-1, 5, 14, 20), (-4, 2, 9, 15), (-3, 5, 7, 10), (0, 4, 3, 8), (-1, 2, 0, 4)): g.box(x + x0, x + x1, y + y0, y + y1, z - 1, z + 1, 'Gbolt')


def special(name):
    def deco(f):
        g = G()
        f(g)
        M[name] = g
    return deco


@special('fireblade')
def _(g):
    blade(g, 2, 'ironD', 'Gfire', 'GfireL')
    for x, y, h in ((-7, 18, 9), (7, 22, 10), (-6, 28, 9), (6, 33, 9)): g.flame(x, y, 0, h, 3)


@special('cleaver')
def _(g):
    g.box(-2, 2, 0, 44, -2, 2, 'wood').box(-3, 3, 0, 3, -3, 3, 'gold').box(-3, 3, 10, 18, -3, 3, 'leather')
    for s in (1, -1):
        for i in range(8):
            y = 25 + i * 2
            w = 11 + round(6 * abs((i - 3.5) / 3.5) ** 1.5)
            g.box(*sorted((2 * s, w * s)), y, y + 2, -2, 2, 'steel').box(*sorted(((w - 3) * s, w * s)), y, y + 2, -1, 1, 'steelL')
        g.box(*sorted((2 * s, 5 * s)), 28, 38, -3, 3, 'steelD')
    g.box(-3, 3, 43, 47, -3, 3, 'gold')


@special('frostarrows')
def _(g): arrows(g, 'Gice')


@special('venomarrows')
def _(g): arrows(g, 'Gven')


@special('wardshield')
def _(g):
    shield(g, 'blue', 'gold')
    g.box(-2, 2, 13, 36, -6, -3, 'Grune').box(-8, 8, 24, 28, -6, -3, 'Grune')


@special('thornshield')
def _(g):
    shield(g, 'ironD', 'iron')
    for x, y in ((-7, 32), (7, 32), (0, 25), (-7, 18), (7, 18), (0, 12)):
        for k, w in ((-4, 3), (-7, 2), (-10, 1)): g.box(x - w, x + w, y - w, y + w, k - 3, k + 1, 'steel' if w > 1 else 'steelL')


@special('frostcharge')
def _(g):
    for a0, a1 in ((-52, 180), (-180, -128)): g.ring(0, 24, 10, 17, -3, 3, 'steel', a0, a1).ring(0, 24, 15, 17, -4, 4, 'steelL', a0, a1)
    for a in (-30, 10, 50, 130, 170, -150):
        x, y = 13 * math.cos(math.radians(a)), 24 + 13 * math.sin(math.radians(a))
        g.box(x - 1, x + 1, y - 1, y + 1, -4, 4, 'black')
    for x, h, w in ((-13, 14, 3), (13, 17, 3), (-6, 9, 2), (6, 11, 2), (0, 15, 3)): g.prof(2, 2 + h, lambda v: w * (1 - v) + .6, -w, w, 'Gice', x)


@special('stormlance')
def _(g):
    g.box(-1, 1, 0, 34, -1, 1, 'blueD').box(-2, 2, 4, 11, -2, 2, 'leather').prof(11, 17, lambda v: 8 - v * 5, -4, 4, 'gold')
    g.prof(32, 47, lambda v: 5 * (1 - v) + .6, -2, 2, 'steelL')
    bolt(g, -11, 20)
    bolt(g, 9, 16)


@special('pitch')
def _(g):
    g.prof(3, 26, lambda v: 10 + 3 * math.sin(v * math.pi), -13, 13, 'wood')
    g.put((g.a > 0) & (np.hypot(g.X, g.Z) > 12.6), None)
    for y in (6, 20): g.put((g.a > 0) & (g.Y > y) & (g.Y < y + 2), 'ironD')
    g.box(-8, 8, 25, 27, -8, 8, 'black')
    for x, z, h in ((0, 0, 20), (-6, 2, 13), (6, -2, 14)): g.flame(x, 26, z, h, 5)


@special('quake')
def _(g):
    g.box(-2, 2, 0, 30, -2, 2, 'wood').box(-3, 3, 4, 10, -3, 3, 'leather')
    g.box(-15, 15, 28, 42, -8, 8, 'stone').box(-15, 15, 40, 42, -8, 8, 'stoneL').sym(12, 16, 27, 43, -9, 9, 'ironD')
    for x0, x1, y0, y1 in ((-8, -5, 32, 38), (-5, 0, 34, 36), (0, 3, 30, 36), (3, 8, 36, 38)): g.box(x0, x1, y0, y1, -9, 9, 'Gfire')


@special('stormtower')
def _(g):
    wall(g, 2, *METAL[2])
    g.box(-2, 2, 35, 38, -2, 2, 'gold').prof(37, 48, lambda v: 4 * math.sin(v * math.pi) + .8, -3, 3, 'Gbolt')


@special('venomtower')
def _(g):
    wall(g, 2, *METAL[2])
    g.box(-8, 8, 35, 38, -8, 8, 'Gven').ell(-3, 40, -2, 3, 3, 3, 'Gven').ell(4, 39, 3, 2.4, 2.4, 2.4, 'Gven')
    for x, h in ((-8, 9), (-1, 14), (6, 7)): g.box(x, x + 2, 32 - h, 35, -14, -12, 'Gven')


@special('anvil')
def _(g):
    g.box(-11, 11, 0, 13, -9, 9, 'wood').box(-11, 11, 3, 5, -10, 10, 'ironD').box(-11, 11, 9, 11, -10, 10, 'ironD')
    g.box(-9, 9, 13, 16, -7, 7, 'ironD').box(-5, 5, 16, 22, -5, 5, 'iron')
    g.box(-12, 14, 22, 29, -7, 7, 'iron').box(-12, 14, 28, 30, -7, 7, 'ironL')
    g.box(-17, -12, 23, 29, -5, 5, 'iron').box(-21, -17, 25, 29, -3, 3, 'iron').box(-24, -21, 27, 29, -1, 1, 'ironL')


@special('hammer')
def _(g):
    g.box(-2, 2, 0, 34, -2, 2, 'woodL').box(-3, 3, 2, 10, -3, 3, 'leather')
    g.box(-12, 12, 32, 44, -6, 6, 'ironL').sym(9, 13, 31, 45, -7, 7, 'iron').box(-3, 3, 30, 46, -3, 3, 'gold')


@special('wheat')
def _(g):
    for x, h, z in ((-10, 24, 0), (-5, 30, 3), (0, 35, -1), (5, 30, 3), (10, 24, 0)):
        g.box(x - 1, x + 1, 0, h, z - 1, z + 1, 'green')
        for k in range(5): g.box(x - 3, x + 3, h - 1 + k * 2, h + 1 + k * 2, z - 2, z + 2, 'straw' if k % 2 else 'strawL')
        g.box(x - 1, x + 1, h + 9, h + 12, z - 1, z + 1, 'strawL')
    g.box(-12, 12, 11, 15, -4, 6, 'red')


@special('helmet')
def _(g):
    q = lambda v: np.floor(v / 2) * 2 + 1
    g.put((q(g.X) / 14) ** 2 + ((q(g.Y) - 20) / 15) ** 2 + (q(g.Z) / 14) ** 2 < 1, 'steel')
    g.box(-24, 24, 0, 6, -24, 24, None)
    g.box(-15, 15, 6, 9, -14, 14, 'gold')
    g.box(-10, 10, 9, 22, -16, -9, 'black').box(-2, 2, 8, 34, -16, -12, 'gold').box(-12, 12, 22, 25, -15, -9, 'gold')
    for i in range(6): g.box(-2, 2, 33 + 3 * math.sin(i * .6), 41 + 4 * math.sin(i * .6), -10 + i * 4, -6 + i * 4, 'red' if i % 2 else 'redD')


@special('castle')
def _(g):
    g.box(-14, 14, 1, 20, -8, 8, 'stone').box(-15, 15, 0, 3, -9, 9, 'stoneD')
    for x in range(-13, 13, 6): g.box(x, x + 3, 20, 23, -8, 8, 'stoneL')
    g.sym(11, 19, 0, 28, -10, 0, 'stoneL').sym(10, 20, 26, 30, -11, 1, 'stoneD').sym(12, 18, 30, 33, -9, -1, 'red').sym(14, 16, 33, 38, -6, -4, 'redD')
    g.box(-7, 7, 18, 32, 0, 8, 'stone').box(-8, 8, 31, 34, -1, 9, 'stoneD')
    g.box(-4, 4, 1, 13, -10, -7, 'woodD').box(-1, 1, 1, 13, -11, -7, 'gold')
    g.flame(0, 33, 4, 14, 6)
    g.flame(-15, 33, -5, 9, 4)


@special('arrow')
def _(g):
    g.prof(4, 26, lambda v: 17 * v + .6, -4, 4, 'gold').prof(8, 24, lambda v: 12 * v, -5, 5, 'goldL')
    g.box(-7, 7, 26, 44, -4, 4, 'gold').box(-4, 4, 24, 42, -5, 5, 'goldL')


@special('coin')
def _(g):
    g.ring(0, 24, -1, 17, -3, 3, 'gold').ring(0, 24, 13, 15, -4, 4, 'goldL')
    g.box(-3, 3, 15, 33, -4, 4, 'goldL').box(-7, 7, 30, 33, -4, 4, 'goldL').box(-6, 6, 15, 18, -4, 4, 'goldL')


def boxes(a):
    """greedy merge of same-coloured cells; fully hidden cells may take any colour, so boxes can grow through them"""
    solid = np.pad(a > 0, 1)
    hidden = solid[1:-1, 1:-1, 1:-1].copy()
    for ax in range(3):
        for sh in (1, -1): hidden &= np.roll(solid, sh, ax)[1:-1, 1:-1, 1:-1]
    todo = a.copy()
    todo[hidden] = -1  # wildcard
    out = []
    for z, y, x in sorted(zip(*np.nonzero(np.transpose(todo > 0, (2, 1, 0))))):
        c = todo[x, y, z]
        if c <= 0: continue
        best = None
        for order in ((0, 1, 2), (1, 0, 2), (2, 1, 0), (0, 2, 1), (1, 2, 0), (2, 0, 1)):
            e = [1, 1, 1]
            for ax in order:
                while True:
                    n = e.copy()
                    n[ax] += 1
                    r = todo[x:x + n[0], y:y + n[1], z:z + n[2]]
                    if r.shape != tuple(n) or not np.all((r == c) | (r == -1)): break
                    e = n
            v = int((todo[x:x + e[0], y:y + e[1], z:z + e[2]] > 0).sum())
            if not best or v > best[0]: best = (v, e)
        e = best[1]
        r = todo[x:x + e[0], y:y + e[1], z:z + e[2]]
        r[r > 0] = 0  # placed: never covered by another colour
        out.append((x - 24, y, z - 24, *e, int(c)))
    return out


DIGITS = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz'
B = {n: boxes(g.a) for n, g in M.items()}
print('BOXES', {n: len(b) for n, b in B.items()}, sum(map(len, B.values())))
lines = ['-- Generated by art/forge36/forge_models.py (Blender). Blacksmith gear and tutorial props as merged boxes; nothing is uploaded.',
         '-- Seven characters per box: x y z width height depth colour, each a place in M.Digits, on a 48-cell grid (y up, front = -Z).', 'local M={}',
         'M.Colors={' + ','.join('Color3.fromRGB(%d,%d,%d)' % PAL[k] for k in KEYS) + '}',
         'M.Digits="%s"' % DIGITS,] == 'G')], 'M.Data={']
for n in sorted(B): lines.append(' %s="%s",' % (n, ''.join(''.join(DIGITS[v] for v in (x + 24, y, z + 24, w, h, d, c)) for x, y, z, w, h, d, c in B[n])))
lines.append('}')
lines.append(open(os.path.join(HERE, 'loader.luau'), encoding='utf8').read())
open(os.path.join(ROOT, 'src/ReplicatedStorage/RTS/RTSForgeModels36.luau'), 'w', encoding='utf8', newline='\n').write('\n'.join(lines))

import bpy
bpy.ops.wm.read_factory_settings(use_empty=True)
mats = {}
for k in KEYS:
    m = bpy.data.materials.new(k)
    m.use_nodes = True
    p = m.node_tree.nodes['Principled BSDF']
    col = [((v / 255) ** 2.2) for v in PAL[k]] + [1]
    p.inputs['Base Color'].default_value = col
    p.inputs['Roughness'].default_value = .55
    if k[0] == 'G':
        p.inputs['Emission Color'].default_value = col
        p.inputs['Emission Strength'].default_value = 1.6
    mats[k] = m
order = [n + str(t) for n in ('blade', 'bow', 'armor', 'horse', 'siege', 'wall') for t in (1, 2, 3)] + [n for n in B if n[-1] not in '123']
COLS = 9
for i, n in enumerate(order):
    v, f, mi = [], [], []
    for x, y, z, w, h, d, c in B[n]:
        b = len(v)
        v += [(X, Z, Y) for X in (x, x + w) for Y in (y, y + h) for Z in (z, z + d)]
        f += [tuple(b + q for q in s) for s in ((0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3))]
        mi += [c - 1] * 6
    me = bpy.data.meshes.new(n)
    me.from_pydata(v, [], f)
    for k in KEYS: me.materials.append(mats[k])
    me.polygons.foreach_set('material_index', mi)
    o = bpy.data.objects.new(n, me)
    o.location = ((i % COLS) * 60, 0, -(i // COLS) * 62)
    o.rotation_euler = (0, 0, math.radians(-28))
    bpy.context.collection.objects.link(o)
rows = (len(order) - 1) // COLS + 1
cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam'))
bpy.context.collection.objects.link(cam)
cam.data.type = 'ORTHO'
cam.data.ortho_scale = COLS * 60 + 10
cam.data.clip_end = 5000
cx, cz = (COLS - 1) * 30, 24 - (rows - 1) * 31
cam.location = (cx, -900, cz + 240)
cam.rotation_euler = (math.radians(75), 0, 0)
for r, e in (((50, 0, 30), 3.2), ((60, 0, -50), 1.2)):
    l = bpy.data.objects.new('sun', bpy.data.lights.new('sun', 'SUN'))
    l.data.energy = e
    l.rotation_euler = [math.radians(q) for q in r]
    bpy.context.collection.objects.link(l)
w = bpy.data.worlds.new('w')
bpy.context.scene.world = w
w.use_nodes = True
w.node_tree.nodes['Background'].inputs[0].default_value = (.05, .06, .085, 1)
w.node_tree.nodes['Background'].inputs[1].default_value = 3
s = bpy.context.scene
s.camera = cam
engines = [e.identifier for e in s.render.bl_rna.properties['engine'].enum_items]
s.render.engine = next(e for e in ('BLENDER_EEVEE_NEXT', 'BLENDER_EEVEE', 'CYCLES') if e in engines)
s.view_settings.view_transform = 'Standard'
s.render.resolution_x, s.render.resolution_y = 1800, int(1800 * (rows * 62 + 10) / (COLS * 60 + 10))
s.render.filepath = os.path.join(OUT, 'sheet.png')
bpy.ops.render.render(write_still=True)
print('SHEET_OK')
