# Realistic-style IRONVALE buildings (batch 1). One baked texture per building plus a separate white
# TeamCloth mesh the game tints per team. Footprints follow Constants.Buildings (x2 studs); the game
# rescales each model to its footprint. Units = studs, Z up, front (door) = +Y.
#   blender -b --factory-startup --python buildings.py -- [Name ...]     (no names = all)
# Out: Buildings.glb (one Real_<Source> group per building), tex/Real_<Source>.png, buildings_sheet.png
import sys, os, math; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from realkit import *
import bpy
HERE = os.path.dirname(os.path.abspath(__file__))
ONLY = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
os.makedirs(os.path.join(HERE, 'tex'), exist_ok=True)
reset()

# materials ------------------------------------------------------------------------------------------------
stone = brick_mat('stone', 'wall', (.25, .24, .21), (.34, .32, .28), (.12, .11, .10), 2.2, .5, .05)
ashlar = brick_mat('ashlar', 'wall', (.36, .34, .30), (.44, .42, .37), (.18, .17, .15), 3.2, .7, .035, grime=.4)
plaster = plain_mat('plaster', 'wall', (.76, .70, .58), (.87, .82, .71), .9)
wood = plain_mat('wood', 'wall', (.07, .04, .022), (.14, .08, .045), 3, grain=(1, 8, 1))
plank = plain_mat('plank', 'wall', (.16, .10, .055), (.26, .17, .10), 3, grain=(1, 6, 1))
tiles = brick_mat('tiles', 'top', (.30, .15, .10), (.40, .21, .14), (.12, .07, .05), 1.3, .45, .03, grime=.45)
slate = brick_mat('slate', 'top', (.17, .19, .22), (.24, .26, .29), (.08, .09, .10), 1.4, .5, .03, grime=.3)
thatch = brick_mat('thatch', 'top', (.33, .25, .12), (.45, .35, .18), (.20, .15, .08), 1.1, .9, .06, grime=.5)  # layered straw courses
iron = flat_mat('iron', (.10, .10, .11))
glass = flat_mat('glass', (.05, .06, .07))
straw = plain_mat('straw', 'wall', (.55, .44, .22), (.75, .63, .36), 6)
soil = plain_mat('soil', 'top', (.16, .11, .07), (.25, .18, .11), 4)
crop = plain_mat('crop', 'top', (.20, .32, .10), (.36, .48, .16), 7)
red = flat_mat('red', (.55, .06, .05))
ember = flat_mat('ember', (.9, .3, .05))
cloth = flat_mat('cloth', (.92, .92, .92))  # TeamCloth: white so the team colour shows true

CLOTH = []  # objects that become the TeamCloth mesh of the current building
def banner(x, y, z, w=2.2, h=4.5):
    """Team banner on a short iron bar, hanging on a wall that faces +Y."""
    box('bar', (x, y + .5, z + h / 2 + .2), (w + .8, .25, .25), iron, 0)
    CLOTH.append(box('TeamCloth', (x, y + .45, z), (w, .12, h), cloth, 0))
    CLOTH.append(prism('tail', x - w / 2, x + w / 2, y + .39, y + .51, z - h / 2, z - h / 2 - 1.2, cloth))
def flag(x, y, z, pole=6):
    box('pole', (x, y, z + pole / 2), (.3, .3, pole), wood, 0)
    CLOTH.append(box('TeamCloth', (x + 1.6, y, z + pole - 1.1), (3, .12, 1.9), cloth, 0))

# shape helpers --------------------------------------------------------------------------------------------
def gable(cx, cy, length, depth, z0, rise, mat, over=1.4, thick=.7, ridge=True):
    """Gable roof with the ridge along X over a length x depth footprint from eave height z0."""
    run = depth / 2 + over; L = math.hypot(run, rise + .6); ang = math.atan2(rise + .6, run)
    for s in (-1, 1):
        box('roof', (cx, cy + s * (run / 2 - .3), z0 + rise / 2 - .3), (length + 2 * over, L, thick), mat, .08, rot=(-s * ang, 0, 0))
    if ridge: box('ridge', (cx, cy, z0 + rise + .35), (length + 2 * over + .2, .9, .8), wood, .12)
    for e in (-1, 1): prism('gable', cx + e * length / 2 - .2, cx + e * length / 2 + .2, cy - depth / 2, cy + depth / 2, z0, z0 + rise, stone if mat is slate else plaster)

def window(x, y, z, face, w=2.6, h=3.4, frame=None):
    frame = frame or wood
    ny = face in ('front', 'back'); s = 1 if face in ('front', 'right') else -1
    def at(d): return (x, y + s * d, z) if ny else (x + s * d, y, z)
    box('glass', at(.05), (w, .3, h) if ny else (.3, w, h), glass, 0)
    fw = (w + .8, .5, .45) if ny else (.5, w + .8, .45)
    p = at(.2); box('wtop', (p[0], p[1], z + h / 2 + .2), fw, frame, .05); box('wsill', (p[0], p[1], z - h / 2 - .2), fw, frame, .05)
    for e in (-1, 1):
        d = (e * (w / 2 + .15), 0) if ny else (0, e * (w / 2 + .15))
        box('wside', (p[0] + d[0], p[1] + d[1], z), (.4, .5, h) if ny else (.5, .4, h), frame, .05)
    box('mull', p, (.25, .4, h) if ny else (.4, .25, h), frame, 0)

def door(x, y, z0, w=4.4, h=8):
    box('doorframe', (x, y + .15, z0 + h / 2 + .3), (w + 1.4, .5, h + .6), wood, .1)
    box('door', (x, y + .3, z0 + h / 2), (w, .3, h), plank, .04)
    for dz in (h * .28, h * .78): box('strap', (x, y + .5, z0 + dz), (w - .4, .12, .35), iron, 0)

def timber_upper(cx, cy, W, D, z0, h):
    """Plaster storey with an oak frame."""
    box('upper', (cx, cy, z0 + h / 2), (W, D, h), plaster, .05)
    box('floorbeam', (cx, cy, z0 + .2), (W + .4, D + .4, .8), wood, .1)
    box('topbeam', (cx, cy, z0 + h - .2), (W + .4, D + .4, .7), wood, .1)
    nx = max(2, round(W / 6))
    for i in range(nx + 1):
        x = cx - W / 2 + W * i / nx
        for y in (cy - D / 2, cy + D / 2): box('post', (x, y, z0 + h / 2), (.8, .8, h - .4), wood, .08)
    ny_ = max(2, round(D / 6))
    for i in range(1, ny_):
        y = cy - D / 2 + D * i / ny_
        for x in (cx - W / 2, cx + W / 2): box('post', (x, y, z0 + h / 2), (.8, .8, h - .4), wood, .08)
    bay = W / nx; a = math.atan2(bay, h - .6)
    for x0, sg in ((cx - W / 2, 1), (cx + W / 2 - bay, -1)):
        for y in (cy - D / 2, cy + D / 2): box('brace', (x0 + bay / 2, y, z0 + h / 2), (.55, .7, math.hypot(bay, h) - .8), wood, .06, rot=(0, sg * a, 0))

def crenels(cx, cy, W, D, z, mat, m=1.6, gap=1.4, h=1.6):
    """Merlons round a W x D square top at height z."""
    for side in range(4):
        ln = W if side < 2 else D; n = max(2, int(ln // (m + gap)))
        for i in range(n):
            t = -ln / 2 + (i + .5) * ln / n
            if side < 2: box('merlon', (cx + t, cy + (D / 2 - .5) * (1 if side else -1), z + h / 2), (m, 1, h), mat, .08)
            else: box('merlon', (cx + (W / 2 - .5) * (1 if side == 3 else -1), cy + t, z + h / 2), (1, m, h), mat, .08)

def cyl(name, loc, r, h, mat, n=16, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cylinder_add(vertices=n, radius=r, depth=h, location=loc, rotation=rot)
    o = bpy.context.object; o.name = name; o.data.materials.append(mat); return o
def cone(name, loc, r, h, mat, n=12, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cone_add(vertices=n, radius1=r, radius2=0, depth=h, location=loc, rotation=rot)
    o = bpy.context.object; o.name = name; o.data.materials.append(mat); return o
def round_crenels(cx, cy, r, z, mat, n=10):
    for i in range(n):
        a = 2 * math.pi * i / n
        box('merlon', (cx + math.cos(a) * (r - .5), cy + math.sin(a) * (r - .5), z + .8), (1.4, 1, 1.6), mat, .08, rot=(0, 0, a + math.pi / 2))
def barrel(x, y, z=0):
    cyl('barrel', (x, y, z + 1.1), .9, 2.2, plank, 10)
    for dz in (.4, 1.8): cyl('hoop', (x, y, z + dz), .95, .18, iron, 10)
def crate(x, y, z=0, s=1.8): box('crate', (x, y, z + s / 2), (s, s, s), plank, .08)
def fence(x0, y0, x1, y1, posts):
    for k in range(posts): box('fpost', (x0 + (x1 - x0) * k / (posts - 1), y0 + (y1 - y0) * k / (posts - 1), 1.3), (.5, .5, 2.6), wood, .05)
    box('rail', ((x0 + x1) / 2, (y0 + y1) / 2, 1.9), (max(.3, abs(x1 - x0)), max(.3, abs(y1 - y0)), .35), wood, 0)

# buildings (footprint W x D = Constants size x 2) ----------------------------------------------------------
def House():
    W, D = 22, 18
    box('plinth', (0, 0, .6), (W + 1.4, D + 1.4, 1.2), stone, .2)
    box('ground', (0, 0, 5), (W, D, 8), stone, .1)
    timber_upper(0, 0, W + 1.2, D + 1.2, 9, 7.6)
    gable(0, 0, W + 1.2, D + 1.2, 16.6, 7.5, tiles)
    box('chimney', (W / 4 + 1, -2, 21), (2.6, 2.6, 9), stone, .1); box('chimcap', (W / 4 + 1, -2, 25.6), (3.2, 3.2, .6), stone, .1)
    door(-3, D / 2, 1.2); window(4.5, D / 2, 5.2, 'front'); window(-W / 2, 0, 5.2, 'left'); window(W / 2, 0, 5.2, 'right')
    for x in (-6, 6): window(x, (D + 1.2) / 2, 12.8, 'front'); window(x, -(D + 1.2) / 2, 12.8, 'back')
    flag(W / 2 + 1, D / 2 + 1, 0, 9)

def BuildHut():
    W, D = 16, 14
    box('floor', (0, 0, .4), (W, D, .8), plank, .1)
    for x in (-W / 2 + .5, W / 2 - .5):
        for y in (-D / 2 + .5, D / 2 - .5): box('post', (x, y, 4.4), (.9, .9, 7.2), wood, .08)
    box('back', (0, -D / 2 + .5, 4.4), (W - 1, .6, 7.2), plank, .05)
    for x in (-W / 2 + .5, W / 2 - .5): box('side', (x, -1.5, 4.4), (.6, D - 4, 7.2), plank, .05)
    box('beam', (0, D / 2 - .5, 8), (W + .6, .9, .9), wood, .08)
    gable(0, 0, W, D, 8.2, 5.5, thatch, over=1.6, thick=1.1, ridge=False)
    for x, z in ((-3.6, 1.5), (-2.2, 1.5), (-2.9, 2.7)): cyl('log', (x, 4.2, z), .7, 7, wood, 10, rot=(math.pi / 2, 0, 0))
    box('sawhorse', (4, 4, 1.6), (4, .5, .5), wood, .05)
    for x in (2.4, 5.6): box('leg', (x, 4, .9), (.4, 1.6, 1.6), wood, .03)
    flag(W / 2, D / 2, 0, 9)

def Farm():
    W, D = 24, 24
    box('field', (0, 0, .25), (W, D, .5), soil, 0)
    for i in range(6): box('row', (-W / 2 + 3 + i * 2.6, 3, .9), (1.2, D - 8, .8), crop, .3)
    box('barn', (W / 2 - 5, -D / 2 + 5, 4), (9, 9, 7.2), plank, .08)
    gable(W / 2 - 5, -D / 2 + 5, 9, 9, 7.6, 4.5, thatch, over=1.2, thick=1, ridge=False)
    door(W / 2 - 5, -D / 2 + 9.5, .5, 3.6, 5.5)
    fence(-W / 2 + .3, -D / 2, -W / 2 + .3, D / 2, 6); fence(W / 2 - .3, 0, W / 2 - .3, D / 2, 3); fence(-W / 2, D / 2 - .3, W / 2, D / 2 - .3, 6)
    for x, y in ((-8, -9), (-5.2, -9.5)): cyl('hay', (x, y, 1.3), 1.3, 2.4, straw, 12, rot=(math.pi / 2, 0, 0))
    flag(W / 2 - .3, D / 2 - .3, 0, 7)

def Barracks():
    W, D = 30, 26
    box('plinth', (0, 0, .7), (W + 1.4, D + 1.4, 1.4), stone, .2)
    box('ground', (0, 0, 5.4), (W, D, 8.6), stone, .1)
    timber_upper(0, 0, W + 1, D + 1, 9.7, 7.4)
    gable(0, 0, W + 1, D + 1, 17.1, 8.5, slate)
    door(0, D / 2, 1.4, 6, 8.6)
    for x in (-10, 10): window(x, D / 2, 5.6, 'front')
    for x in (-10, -3.4, 3.4, 10): window(x, (D + 1) / 2, 13.4, 'front'); window(x, -(D + 1) / 2, 13.4, 'back')
    banner(-5.2, D / 2 + .1, 5.6, 2.4, 5); banner(5.2, D / 2 + .1, 5.6, 2.4, 5)
    box('rack', (W / 2 + 1.2, 3, 2.6), (.5, 6, .4), wood, 0)
    for k in range(5): box('spear', (W / 2 + 1.2, .8 + k * 1.1, 3.6), (.2, .2, 7), wood, 0)
    flag(-W / 2 - .5, D / 2 + .5, 0, 12)

def ArcheryRange():
    W, D = 30, 26
    box('yard', (0, 2, .15), (W, D - 4, .3), soil, 0)
    box('shed', (0, -D / 2 + 4, 4), (W - 6, 7, 7.4), plank, .08)
    gable(0, -D / 2 + 4, W - 6, 7, 7.7, 3.6, tiles, over=1.4)
    for x in (-8, 0, 8): window(x, -D / 2 + 7.5, 4.6, 'front')
    for x in (-9, 0, 9):
        y = D / 2 - 3
        cyl('target', (x, y, 4), 2.4, .8, straw, 20, rot=(math.pi / 2, 0, 0))
        for r, m in ((1.6, red), (.8, plaster), (.35, red)): cyl('ring', (x, y + .45, 4), r, .12, m, 20, rot=(math.pi / 2, 0, 0))
        for e in (-1, 1): box('tleg', (x + e * 1.4, y - .8, 2.6), (.4, .4, 5.4), wood, 0, rot=(math.radians(12), 0, 0))
    fence(-W / 2, D / 2 - .3, W / 2, D / 2 - .3, 7)
    for x in (-W / 2 + .3, W / 2 - .3): fence(x, -D / 2 + 8, x, D / 2, 4)
    box('bowrack', (-W / 2 + 4, -D / 2 + 8.5, 2.2), (5, .4, .4), wood, 0)
    flag(W / 2 - 1, -D / 2 + 8, 0, 11)

def Watchtower():
    W = 14
    box('base', (0, 0, 7), (W, W, 14), stone, .15)
    box('band', (0, 0, 14.2), (W + .8, W + .8, .8), ashlar, .1)
    box('room', (0, 0, 19), (W + 1.4, W + 1.4, 9), plank, .08)
    for x in (-W / 2 - .7, W / 2 + .7):
        for y in (-W / 2 - .7, W / 2 + .7): box('post', (x, y, 19), (1, 1, 9.4), wood, .08)
    for f, p in (('front', (0, W / 2 + .7)), ('back', (0, -W / 2 - .7)), ('left', (-W / 2 - .7, 0)), ('right', (W / 2 + .7, 0))):
        window(p[0], p[1], 20, f, 4, 2.6)
    cone('roof', (0, 0, 27.5), (W + 5) / 1.414, 8, tiles, 4, rot=(0, 0, math.pi / 4))
    door(0, W / 2, 0, 3.6, 7)
    window(0, W / 2, 10, 'front', 1.2, 2.6)
    banner(0, W / 2 + .7, 12.0, 2.4, 3.2)
    box('pole', (0, 0, 33.5), (.3, .3, 4), wood, 0); CLOTH.append(box('TeamCloth', (1.4, 0, 34.6), (2.6, .12, 1.6), cloth, 0))

def WallTower():
    R = 6.4
    cyl('tower', (0, 0, 9), R, 18, stone, 20)
    cyl('band', (0, 0, 18.3), R + .7, .8, ashlar, 20)
    cyl('top', (0, 0, 19.4), R + .7, 1.6, stone, 20)
    round_crenels(0, 0, R + .7, 20.2, stone, 10)
    window(0, R - .2, 12, 'front', .8, 2.6, ashlar)
    door(0, R - .4, 0, 3.4, 6.5)
    banner(0, R + .1, 15.5, 2.2, 3.6)
    box('pole', (0, 0, 23), (.3, .3, 6), wood, 0); CLOTH.append(box('TeamCloth', (1.5, 0, 24.6), (2.8, .12, 1.8), cloth, 0))

def Stable():
    W, D = 34, 28
    box('floor', (0, 0, .3), (W, D, .6), plank, .1)
    box('back', (0, -D / 2 + .6, 4.6), (W, 1.2, 8), plank, .06)
    for x in (-W / 2 + .6, W / 2 - .6): box('side', (x, 0, 4.6), (1.2, D, 8), plank, .06)
    for k in range(6):
        x = -W / 2 + .6 + k * (W - 1.2) / 5
        box('post', (x, D / 2 - .6, 4.6), (1, 1, 8), wood, .08)
        if 0 < k < 5: box('stall', (x, 0, 2.4), (.5, D - 2, 4.2), plank, .05)
    box('beam', (0, D / 2 - .6, 8.8), (W + .4, 1, 1), wood, .08)
    gable(0, 0, W, D, 8.8, 6.5, thatch, over=1.6, thick=1.1)
    for k in range(5): box('gate', (-W / 2 + (k + .5) * W / 5, D / 2 - .6, 2), (W / 5 - 2, .3, 1.2), wood, .03)
    box('trough', (0, D / 2 + 2, .8), (8, 1.8, 1.4), plank, .1)
    for y in (4, 6.8): box('hay', (W / 2 + 2, y, 1), (2.4, 2.6, 1.8), straw, .3)
    box('hay', (W / 2 + 2, 5.4, 2.8), (2.4, 2.6, 1.8), straw, .3)
    flag(-W / 2 - 1, D / 2, 0, 12)

def Blacksmith():
    W, D = 28, 24
    box('plinth', (-4, -2, .6), (W - 7.6, D - 2.6, 1.2), stone, .2)
    box('shop', (-4, -2, 5), (W - 9, D - 4, 8), stone, .1)
    gable(-4, -2, W - 9, D - 4, 9, 6.5, slate)
    cx = -4 - (W - 9) / 2 + 2.4
    box('chimney', (cx, -6, 13), (4, 4, 17), stone, .1); box('chimcap', (cx, -6, 21.6), (4.8, 4.8, .8), stone, .1)
    door(-7, D / 2 - 4, 1.2, 4.4, 7.4); window(0, D / 2 - 4, 5.2, 'front')
    for y in (-6, 6): box('post', (W / 2 - 1, y, 4.2), (.9, .9, 8.4), wood, .08)
    box('lean', (W / 2 - 3.2, 0, 8.6), (6.6, 15, .7), slate, .08, rot=(0, math.radians(-14), 0))
    box('hearth', (W / 2 - 5, -4.5, 1.8), (4.4, 4, 3.6), stone, .15)
    box('coals', (W / 2 - 5, -4.5, 3.7), (3.2, 2.8, .3), ember, 0)
    box('anvbase', (W / 2 - 4, 3, .9), (1.4, 1.4, 1.8), wood, .05)
    box('anvil', (W / 2 - 4, 3, 2.1), (3, 1.2, .9), iron, .1)
    barrel(W / 2 - 1.8, 9)
    flag(-W / 2 + 1, D / 2 - 1, 0, 11)

def Market():
    W, D = 30, 26
    box('paving', (0, 0, .2), (W, D, .4), ashlar, .05)
    for i, (x, y) in enumerate(((-8, -6), (8, -6), (-8, 6), (8, 6))):
        box('counter', (x, y, 1.6), (9, 3.4, 2.4), plank, .08)
        for ex in (-4.2, 4.2):
            for ey in (-1.6, 1.6): box('post', (x + ex, y + ey, 3.6), (.5, .5, 7.2), wood, 0)
        CLOTH.append(box('TeamCloth', (x, y, 7.5), (9.8, 4.6, .3), cloth, 0, rot=(math.radians(-10 if y > 0 else 10), 0, 0)))
        for k in range(3): box('goods', (x - 2.8 + k * 2.8, y, 3.2), (1.8, 1.8, .8), (straw, crop, red)[(i + k) % 3], .25)
    for p in ((-1, 0), (1.2, 1.5), (-13, 10), (13, -10)): barrel(*p)
    for p in ((0, 3.2), (1, -2.4), (-13.5, -10)): crate(*p)
    flag(W / 2 - 1, D / 2 - 1, 0, 11)

def Chapel():
    W, D = 26, 24
    box('plinth', (0, -2, .6), (W - 6.6, D - 2.6, 1.2), stone, .2)
    box('nave', (0, -2, 6), (W - 8, D - 4, 10), ashlar, .1)
    gable(0, -2, W - 8, D - 4, 11, 9, slate)
    for x in (-5.5, 0, 5.5): window(x, -D / 2 + 2, 6.5, 'back', 1.6, 4.5, ashlar)
    for y in (-8, -2): window(-(W - 8) / 2, y, 6.5, 'left', 1.6, 4.5, ashlar); window((W - 8) / 2, y, 6.5, 'right', 1.6, 4.5, ashlar)
    ty = D / 2 - 3.2
    box('tower', (0, ty, 9.5), (7, 7, 19), ashlar, .1)
    box('belfry', (0, ty, 20), (7.8, 7.8, 2), stone, .1)
    for f, p in (('front', (0, ty + 3.5)), ('left', (-3.5, ty)), ('right', (3.5, ty))): window(p[0], p[1], 16.5, f, 1.8, 3, ashlar)
    cone('spire', (0, ty, 26.5), 5.8, 11, slate, 4, rot=(0, 0, math.pi / 4))
    box('cross', (0, ty, 33), (.4, .4, 3), iron, 0); box('crossbar', (0, ty, 33.6), (1.8, .4, .4), iron, 0)
    door(0, ty + 3.5, 1.2, 3.8, 7)
    cyl('rose', (0, ty + 3.6, 11.5), 1.3, .3, glass, 16, rot=(math.pi / 2, 0, 0))
    flag(W / 2 - 1, D / 2 - 1, 0, 10)

def Keep():
    W = 40
    box('plinth', (0, 0, 1), (W - 4, W - 4, 2), stone, .2)
    box('keep', (0, 0, 13), (W - 8, W - 8, 24), ashlar, .1)
    box('band', (0, 0, 25.4), (W - 6.6, W - 6.6, 1), stone, .1)
    crenels(0, 0, W - 6.6, W - 6.6, 25.9, ashlar)
    for x in (-1, 1):
        for y in (-1, 1):
            cx, cy = x * (W / 2 - 5), y * (W / 2 - 5)
            cyl('turret', (cx, cy, 14.5), 4.6, 29, ashlar, 16)
            cyl('tband', (cx, cy, 29.2), 5.2, .8, stone, 16)
            cone('tcone', (cx, cy, 33.6), 5.6, 8, slate, 12)
    F = (W - 8) / 2
    door(0, F, 2, 6, 9)
    box('arch', (0, F + .4, 11.6), (8, .8, 1.2), stone, .1)
    for x in (-8, 8): window(x, F, 16, 'front', 1.4, 4, stone)
    for f, p in (('back', (0, -F)), ('left', (-F, 0)), ('right', (F, 0))): window(p[0], p[1], 16, f, 1.4, 4, stone)
    banner(-5, F + .1, 16, 3, 6.5); banner(5, F + .1, 16, 3, 6.5)
    box('pole', (0, 0, 30), (.4, .4, 8), wood, 0); CLOTH.append(box('TeamCloth', (2.2, 0, 32.4), (4, .12, 2.6), cloth, 0))

def Armory():
    W, D = 30, 28
    F = (D - 6) / 2 - 1
    box('plinth', (0, -1, .7), (W - 2.6, D - 4.6, 1.4), stone, .2)
    box('hall', (0, -1, 6), (W - 4, D - 6, 10), ashlar, .1)
    crenels(0, -1, W - 4, D - 6, 11, ashlar, 1.4, 1.2, 1.4)
    gable(0, -1, W - 7, D - 9, 11, 5, slate, over=.2)
    door(0, F, 1.4, 6, 8)
    box('portcullis', (0, F + .5, 5.4), (5.4, .2, 7.6), iron, 0)
    for x in (-10, 10): window(x, F, 6.5, 'front', 1.2, 3.4, stone)
    banner(-5.4, F + .1, 6.4, 2, 5); banner(5.4, F + .1, 6.4, 2, 5)
    box('rack', (-W / 2 + 4, D / 2 - 2.5, 2.4), (6, .5, .4), wood, 0)
    for k in range(5): box('spear', (-W / 2 + 1.6 + k * 1.2, D / 2 - 2.5, 3.6), (.2, .2, 7), wood, 0)
    for k in range(3): box('shield', (W / 2 - 6 + k * 2.4, D / 2 - 2.4, 2), (1.9, .3, 2.4), plank, .3)
    flag(W / 2 - 1, -D / 2 + 3, 0, 14)

def Hospital():
    W, D = 30, 26
    box('plinth', (0, 0, .6), (W + 1.4, D + 1.4, 1.2), stone, .2)
    box('ground', (0, 0, 5), (W, D, 8), plaster, .1)
    for i in range(6):
        x = -W / 2 + i * W / 5
        for y in (-D / 2, D / 2): box('post', (x, y, 5), (.8, .8, 7.6), wood, .08)
    box('beam', (0, 0, 8.9), (W + .4, D + .4, .8), wood, .1)
    gable(0, 0, W, D, 9.2, 8, tiles)
    door(0, D / 2, 1.2, 5, 7.6)
    for x in (-9, -4.5, 4.5, 9): window(x, D / 2, 5, 'front'); window(x, -D / 2, 5, 'back')
    box('plaque', (0, D / 2 + .25, 12.5), (4, .3, 4), plaster, .1)
    box('crossv', (0, D / 2 + .45, 12.5), (1, .3, 3.2), red, 0); box('crossh', (0, D / 2 + .45, 12.5), (3.2, .3, 1), red, 0)
    box('bench', (-W / 2 - 1.5, 4, 1), (1.4, 5, .4), plank, .05)
    flag(W / 2 + 1, D / 2 + 1, 0, 10)

BUILD = [('Cottage', House), ('BuildHut', BuildHut), ('Farm', Farm), ('Barracks', Barracks), ('ArcheryRange', ArcheryRange),
         ('Watchtower', Watchtower), ('WallTower', WallTower), ('Stable', Stable), ('Blacksmith', Blacksmith), ('Market', Market),
         ('Chapel', Chapel), ('Keep', Keep), ('Armory', Armory), ('Hospital', Hospital)]

# build, bake, park -----------------------------------------------------------------------------------------
def join(objs, name):
    for o in objs:
        bpy.context.view_layer.objects.active = o
        for md in list(o.modifiers): bpy.ops.object.modifier_apply(modifier=md.name)
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]; bpy.ops.object.join(); ob = bpy.context.object; ob.name = name
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    return ob

def textured(name, img):
    m = bpy.data.materials.new(name); m.use_nodes = True; nt = m.node_tree
    t = nt.nodes.new('ShaderNodeTexImage'); t.image = img
    b = nt.nodes['Principled BSDF']; nt.links.new(t.outputs[0], b.inputs['Base Color']); b.inputs['Roughness'].default_value = .9
    return m

done = []
for i, (name, fn) in enumerate(BUILD):
    if ONLY and name not in ONLY: continue
    before = set(bpy.data.objects); CLOTH.clear()
    fn()
    new = [o for o in bpy.data.objects if o not in before and o.type == 'MESH']
    cl = [o for o in new if o in CLOTH]; body = [o for o in new if o not in CLOTH]
    ob = join(body, 'Real_%s_Body' % name)
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=.006); bpy.ops.object.mode_set(mode='OBJECT')
    for p in ob.data.polygons: p.use_smooth = False
    img = bake_tex(ob, os.path.join(HERE, 'tex', 'Real_%s.png' % name), 1024, .6)
    img.name = 'Real_%s' % name
    ob.data.materials.clear(); ob.data.materials.append(textured('M_%s' % name, img))
    parts = [ob]
    if cl:
        c = join(cl, 'TeamCloth_%s' % name); c.data.materials.clear(); c.data.materials.append(cloth); parts.append(c)
    root = bpy.data.objects.new('Real_%s' % name, None); bpy.context.scene.collection.objects.link(root)
    for p in parts: p.parent = root
    root.location = (1000 + (i % 5) * 70, (i // 5) * 70, 0)  # parked far away so the next AO bake can't see it
    tris = sum(sum(len(f.vertices) - 2 for f in p.data.polygons) for p in parts)
    assert tris < 20000, (name, tris)  # Roblox mesh limit
    print('BUILT', name, tris, 'tris')
    done.append(root)

# one GLB with every Real_ group ----------------------------------------------------------------------------
bpy.ops.object.select_all(action='DESELECT')
for r in done:
    r.location.x -= 1000; r.select_set(True)
    for c in r.children: c.select_set(True)
bpy.ops.export_scene.gltf(filepath=os.path.join(HERE, 'Buildings.glb'), export_format='GLB', use_selection=True, export_yup=True)

# review sheet ----------------------------------------------------------------------------------------------
sc = bpy.context.scene; sc.render.engine = 'BLENDER_EEVEE'
sc.render.resolution_x, sc.render.resolution_y = 1800, 1100; sc.view_settings.view_transform = 'Standard'
sc.world = bpy.data.worlds.new('W'); sc.world.color = (.55, .58, .62)
cloth.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = (.12, .3, .75, 1)  # preview only: a team colour
L = bpy.data.objects.new('Sun', bpy.data.lights.new('Sun', 'SUN')); sc.collection.objects.link(L)
L.data.energy = 3.5; L.rotation_euler = (math.radians(-50), 0, math.radians(25))  # light the +Y fronts
cam = bpy.data.objects.new('Cam', bpy.data.cameras.new('Cam')); sc.collection.objects.link(cam); sc.camera = cam
cam.data.type = 'ORTHO'; cam.data.ortho_scale = 310; tgt = Vector((140, 60, 0)); frm = tgt + Vector((0, 300, 230))
cam.location = frm; cam.rotation_euler = (tgt - frm).to_track_quat('-Z', 'Y').to_euler()
sc.render.filepath = os.path.join(HERE, 'buildings_sheet.png'); bpy.ops.render.render(write_still=True)
print('DONE', len(done))

# Studio import notes (14 Dec 2026): 3D Import with defaults (upload on) lands a "Scene" model. Then, in
# ServerStorage.RTSArtistLibrary98: rename meshes Body / TeamCloth (the importer drops names), set MeshPart
# Color white (it imports grey), and turn each Real_ model 180 degrees about Y so doors face like StudVoxel_.
