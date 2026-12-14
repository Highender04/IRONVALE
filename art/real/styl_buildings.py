# Stylized IRONVALE buildings (approved look: stylized_cottage.png). Chunky soft blocks, hand-painted
# gradients, glowing windows, props. Each building exports as Real_<Source> = baked Body + white TeamCloth
# (tinted per team in game) + Glow (set to Neon in Studio). Footprints follow Constants.Buildings x2 studs;
# the game rescales to the footprint. Units = studs, Z up, front (door) = +Y.
#   blender -b --factory-startup --python styl_buildings.py -- [Name ...]     (no names = all)
# Out: StylBuildings.glb, tex/Styl_<Source>.png, styl_sheet.png
import sys, os, math, random; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from realkit import reset, node_mat, ramp, noise, mix, flat_mat, bake_tex
import bpy, bmesh
from mathutils import Vector
HERE = os.path.dirname(os.path.abspath(__file__))
ONLY = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
os.makedirs(os.path.join(HERE, 'tex'), exist_ok=True)
R = random.Random(11)
reset()

# materials: one hue per material, dark at the bottom of each piece (per-piece 'gz' attribute), mottled ------
def rgb(r, g, b): return (r / 255) ** 2.2, (g / 255) ** 2.2, (b / 255) ** 2.2
def paint(name, lo, hi):
    def b(nt, bsdf):
        at = nt.nodes.new('ShaderNodeAttribute'); at.attribute_type = 'GEOMETRY'; at.attribute_name = 'gz'
        col = ramp(nt, at.outputs['Fac'], [(.0, lo), (1.0, hi)])
        tc = nt.nodes.new('ShaderNodeTexCoord')
        mott = ramp(nt, noise(nt, tc.outputs['Object'], .25, 2), [(.35, (.92, .92, .92)), (.7, (1.06, 1.06, 1.06))])
        nt.links.new(mix(nt, col, mott, None), bsdf.inputs['Base Color']); bsdf.inputs['Roughness'].default_value = .8
    return node_mat(name, b)
P = lambda n, a, b: paint(n, rgb(*a), rgb(*b))
PLASTER = P('plaster', (222, 196, 150), (250, 236, 200)); WHITE = P('white', (205, 200, 190), (250, 248, 240))
TIMBER = P('timber', (70, 40, 22), (122, 74, 40)); WOOD = P('wood', (120, 74, 40), (176, 118, 64))
PLANK = P('plank', (150, 100, 58), (205, 150, 92)); DARK = P('dark', (28, 20, 18), (50, 38, 32))
STONE = P('stone', (104, 100, 112), (168, 162, 160)); STONE2 = P('stone2', (88, 84, 96), (140, 134, 136))
RED = P('roof', (150, 38, 30), (222, 82, 48)); RED2 = P('roof2', (110, 28, 24), (160, 52, 34))
SLATE = P('slate', (70, 76, 92), (124, 132, 150)); SLATE2 = P('slate2', (54, 58, 72), (94, 100, 116))
THATCH = P('thatch', (150, 108, 48), (214, 172, 92)); THATCH2 = P('thatch2', (118, 84, 38), (176, 136, 70))
SHINGLE = P('shingle', (110, 66, 36), (170, 112, 62)); SHINGLE2 = P('shingle2', (86, 50, 28), (130, 84, 46))
GOLD = P('gold', (170, 120, 30), (255, 210, 90)); IRON = P('iron', (48, 50, 58), (96, 100, 112))
LEAF = P('leaf', (40, 110, 40), (110, 180, 60)); LEAF2 = P('leaf2', (30, 90, 50), (80, 150, 70))
SOIL = P('soil', (70, 44, 26), (110, 74, 44)); WHEAT = P('wheat', (190, 140, 40), (250, 214, 100))
HAY = P('hay', (196, 150, 60), (240, 206, 110)); WATER = P('water', (40, 100, 160), (80, 160, 210))
BURLAP = P('burlap', (150, 120, 80), (200, 170, 120)); HORSE = P('horse', (100, 56, 30), (150, 90, 50))
HORSE2 = P('horse2', (150, 150, 155), (220, 220, 225)); TRED = P('tred', (170, 30, 30), (230, 60, 50))
FRUIT = [P('f%d' % i, a, b) for i, (a, b) in enumerate((((200, 30, 30), (250, 80, 60)), ((230, 120, 20), (255, 170, 60)),
         ((200, 160, 40), (250, 220, 90)), ((120, 60, 160), (170, 110, 220))))]
FLOWERS = [P('fl%d' % i, c, c) for i, c in enumerate(((240, 80, 120), (255, 210, 60), (250, 250, 250), (150, 90, 230)))]
CLOTHM = flat_mat('cloth', (.92, .92, .92))      # TeamCloth: white so the team colour shows true
GLOWM = flat_mat('glow', rgb(255, 196, 96))      # Glow: Neon in Studio
ALL, CLOTH, GLOW = [], [], []

# kit ------------------------------------------------------------------------------------------------------
def _fin(o, mat, bev, seg):
    if bev > .02:
        m = o.modifiers.new('b', 'BEVEL'); m.width = bev; m.segments = seg; m.limit_method = 'ANGLE'
    o.data.materials.append(mat); ALL.append(o)
    if mat is CLOTHM: CLOTH.append(o)
    elif mat is GLOWM: GLOW.append(o)
    return o
def blk(loc, size, mat, bev=.3, rot=(0, 0, 0), wob=0.0):
    rot = tuple(r + R.uniform(-wob, wob) for r in rot)
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc, rotation=rot)
    o = bpy.context.object; o.scale = size; bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return _fin(o, mat, min(bev, min(size) * .45), 2 if min(size) >= 2.5 else 1)
def cyl(loc, r, h, mat, n=16, rot=(0, 0, 0), bev=.15, r2=None):
    if r2 is None: bpy.ops.mesh.primitive_cylinder_add(vertices=n, radius=r, depth=h, location=loc, rotation=rot, end_fill_type='TRIFAN')
    else: bpy.ops.mesh.primitive_cone_add(vertices=n, radius1=r, radius2=r2, depth=h, location=loc, rotation=rot, end_fill_type='TRIFAN')
    return _fin(bpy.context.object, mat, min(bev, h * .4), 1)
def ball(loc, r, mat, sub=1, sc=(1, 1, 1)):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=sub, radius=r, location=loc)
    o = bpy.context.object; o.scale = sc; bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return _fin(o, mat, 0, 1)
def gable(x, cy, S, zb, za, mat, t=.6):
    me = bpy.data.meshes.new('g'); bm = bmesh.new()
    vs = [bm.verts.new(v) for v in ((x - t / 2, cy - S / 2, zb), (x - t / 2, cy + S / 2, zb), (x - t / 2, cy, za),
                                     (x + t / 2, cy - S / 2, zb), (x + t / 2, cy + S / 2, zb), (x + t / 2, cy, za))]
    for fc in ((0, 2, 1), (3, 4, 5), (0, 1, 4, 3), (1, 2, 5, 4), (2, 0, 3, 5)): bm.faces.new([vs[i] for i in fc])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new('gable', me); bpy.context.scene.collection.objects.link(o)
    return _fin(o, mat, 0, 1)
def rot_group(objs, cx, cy, a):
    c, s = math.cos(a), math.sin(a)
    for o in objs:
        x, y = o.location.x - cx, o.location.y - cy
        o.location.x, o.location.y = cx + c * x - s * y, cy + s * x + c * y; o.rotation_euler.z += a

# wall-face helpers: p = a point on the wall surface; du along the wall, dn out of it, dz up
F = {'+y': ((1, 0), (0, 1)), '-y': ((-1, 0), (0, -1)), '+x': ((0, -1), (1, 0)), '-x': ((0, 1), (-1, 0))}
def fpos(face, p, du, dn, dz):
    (tx, ty), (nx, ny) = F[face]; return (p[0] + tx * du + nx * dn, p[1] + ty * du + ny * dn, p[2] + dz)
def fb(face, p, du, dn, dz, su, sn, sz, mat, bev=.2, wob=0.0, rot=0.0):
    nx = F[face][1][0]
    return blk(fpos(face, p, du, dn, dz), (su, sn, sz) if nx == 0 else (sn, su, sz), mat, bev,
               (0, rot, 0) if nx == 0 else (rot, 0, 0), wob)
def fcyl(face, p, du, dn, dz, r, depth, mat, n=20):
    return cyl(fpos(face, p, du, dn, dz), r, depth, mat, n, (math.pi / 2, 0, 0) if F[face][1][0] == 0 else (0, math.pi / 2, 0), .1)

def stones(cx, cy, W, D, z0, h, rows=1):
    hh = h / rows
    for k in range(rows):
        z = z0 + hh * (k + .5); off = (k % 2) * 1.3
        for side in range(4):
            ln = W if side < 2 else D; n = max(2, int(ln // 2.9))
            for i in range(n + 1):
                t = -ln / 2 + i * ln / n + (off if 0 < i < n else 0); s = R.uniform(2.3, 3.1)
                m = STONE if R.random() > .3 else STONE2
                if side < 2: blk((cx + t, cy + D / 2 * (1 if side else -1), z), (s, 1.5, hh * .96), m, .45, wob=.05)
                else: blk((cx + W / 2 * (1 if side == 3 else -1), cy + t, z), (1.5, s, hh * .96), m, .45, wob=.05)
def timbers(cx, cy, W, D, z0, z1, nx=3, ny=3, braces=()):
    h = z1 - z0; zc = (z0 + z1) / 2
    for i in range(nx + 1):
        for y in (-D / 2, D / 2): blk((cx - W / 2 + i * W / nx, cy + y, zc), (1.1, 1.1, h + .2), TIMBER, .3, wob=.03)
    for j in range(1, ny):
        for x in (-W / 2, W / 2): blk((cx + x, cy - D / 2 + j * D / ny, zc), (1.1, 1.1, h + .2), TIMBER, .3, wob=.03)
    for z in (z0 + .45, z1 - .3): blk((cx, cy, z), (W + 1, D + 1, 1), TIMBER, .3, wob=.008)
    for face, u in braces:  # diagonal brace across the bay centred at u (x for y-faces, y for x-faces)
        bw = W / nx if face[1] == 'y' else D / ny
        p = (cx + u, cy + (D / 2 if face == '+y' else -D / 2), zc) if face[1] == 'y' else (cx + (W / 2 if face == '+x' else -W / 2), cy + u, zc)
        fb(face, p, 0, .1, 0, .9, .9, math.hypot(bw, h) * .9, TIMBER, .25, rot=math.atan2(bw, h) * (1 if R.random() > .5 else -1))
def roof(cx, cy, L, S, top, rise, over=2.0, mats=None, ends=None, rows=6, axis='x'):
    m = len(ALL); mats = mats or (RED, RED2)
    run = S / 2 + over; ang = math.atan2(rise, run); sl = math.hypot(run, rise); z0 = top - rise * over / run; oL = L + over * 1.2
    for s in (-1, 1):
        for k in range(rows):
            f = (k + .5) / rows
            blk((cx, cy + s * (run - f * run), z0 + f * rise), (oL + R.uniform(-.3, .3), sl / rows + .8, .9), mats[k % 2], .35,
                rot=(-s * ang, 0, 0), wob=.02)
    blk((cx, cy, z0 + rise + .35), (oL + .8, 1.6, 1.4), mats[1], .5)
    if ends:
        for e in (-1, 1): gable(cx + e * (L / 2 - .2), cy, S, top, top + rise * (S / 2) / run - .3, ends)
    if axis == 'y': rot_group(ALL[m:], cx, cy, math.pi / 2)
    return z0 + rise
def spire(cx, cy, z0, r, h, mats=None, tiers=4, n=4):
    mats = mats or (RED, RED2)
    for k in range(tiers):
        a, b = k / tiers, (k + 1) / tiers; zb = z0 + h * a; zt = z0 + h * b + (.4 if k < tiers - 1 else 0)
        r2 = max(r * (1 - b) * .9, .06)
        cyl((cx, cy, (zb + zt) / 2), r * (1 - a) + .45, zt - zb, mats[k % 2], n, (0, 0, math.pi / 4 if n == 4 else 0), .15 if r2 > .3 else 0, r2)
    ball((cx, cy, z0 + h + .3), .55, GOLD, 2); cyl((cx, cy, z0 + h + 1.4), .25, 1.6, GOLD, 8, bev=0, r2=.03)
def round_tower(cx, cy, r, h, z0=0, n=16):
    cyl((cx, cy, z0 + h / 2), r, h, STONE, n, bev=.2); cyl((cx, cy, z0 + 1), r + .5, 2, STONE2, n, bev=.3)
    for _ in range(int(h * r / 14)):
        a = R.uniform(0, 2 * math.pi); z = R.uniform(z0 + 2.6, z0 + h - 1)
        blk((cx + r * math.cos(a), cy + r * math.sin(a), z), (.6, R.uniform(1.3, 2.1), R.uniform(.8, 1.2)), STONE2, .2, rot=(0, 0, a))
def ring_crenels(cx, cy, r, z, n=10, h=1.8):
    cyl((cx, cy, z + .35), r + .35, .7, STONE2, 20, bev=.2)
    for i in range(n):
        a = 2 * math.pi * (i + .5) / n
        blk((cx + r * math.cos(a), cy + r * math.sin(a), z + .7 + h / 2), (1.2, 2 * math.pi * r / n * .55, h), STONE, .3, rot=(0, 0, a), wob=.03)
def crenels(cx, cy, W, D, z, h=1.8, m=1.8, gap=1.5):
    blk((cx, cy, z + .35), (W + .8, D + .8, .7), STONE2, .25)
    for side in range(4):
        ln = W if side < 2 else D; n = max(2, int((ln + gap) / (m + gap))); st = (ln - m) / (n - 1)
        for i in range(n):
            t = -ln / 2 + m / 2 + i * st
            if side < 2: blk((cx + t, cy + D / 2 * (1 if side else -1), z + .7 + h / 2), (m, 1.2, h), STONE, .3, wob=.03)
            else: blk((cx + W / 2 * (1 if side == 3 else -1), cy + t, z + .7 + h / 2), (1.2, m, h), STONE, .3, wob=.03)
def window(face, p, w=2.6, h=3.0, shut=True, box=False, frame=None, bars=False):
    frame = frame or TIMBER
    fb(face, p, 0, .1, 0, w, .3, h, GLOWM, 0)
    for e in (-1, 1):
        fb(face, p, e * (w / 2 + .25), .35, 0, .6, .5, h + 1.1, frame, .2); fb(face, p, 0, .35, e * (h / 2 + .25), w + 1.1, .5, .6, frame, .2)
    if bars:
        for i in (-1, 1): fb(face, p, i * w / 5, .35, 0, .25, .25, h, IRON, 0)
    else: fb(face, p, 0, .35, 0, .3, .3, h, frame, .08); fb(face, p, 0, .35, 0, w, .3, .3, frame, .08)
    if shut:
        for e in (-1, 1): fb(face, p, e * (w / 2 + 1.2), .3, 0, 1.1, .3, h + .3, CLOTHM, .15)
    if box:
        fb(face, p, 0, .9, -h / 2 - .75, w + .9, 1.2, .8, WOOD, .25)
        for i in range(4): ball(fpos(face, p, -w / 2 + .2 + i * (w - .4) / 3, .95, -h / 2 - .15), .5, R.choice(FLOWERS) if i % 2 else LEAF)
def arch_window(face, p, w=2.0, h=4.0):
    fb(face, p, 0, .1, 0, w, .3, h, GLOWM, 0); fcyl(face, p, 0, .1, h / 2, w / 2, .3, GLOWM)
    fcyl(face, p, 0, .0, h / 2, w / 2 + .5, .3, STONE2)
    for e in (-1, 1): fb(face, p, e * (w / 2 + .25), .1, 0, .5, .5, h, STONE2, .15)
    fb(face, p, 0, .4, -h / 2 - .2, w + 1, .8, .45, STONE2, .15)
def door(face, p, w=4.0, h=5.5, mat=None, frame=None):
    mat = mat or WOOD; frame = frame or TIMBER; hr = h - w / 2
    fb(face, p, 0, .25, hr / 2, w, .5, hr, mat, .2); fcyl(face, p, 0, .2, hr, w / 2, .5, mat)  # recessed: coplanar faces bake black
    fcyl(face, p, 0, .1, hr, w / 2 + .6, .3, frame)
    for e in (-1, 1):
        fb(face, p, e * (w / 2 + .3), .3, hr / 2, .6, .6, hr, frame, .15); fb(face, p, e * w / 5, .55, hr / 2, .22, .15, hr - .4, TIMBER, .05)
    ball(fpos(face, p, w * .3, .7, hr * .5), .3, GOLD)
    fb(face, p, 0, 1.0, .25, w + 1.6, 2.0, .5, STONE2, .2)
def banner(face, p, w=2.4, h=5.0):
    fb(face, p, 0, .6, .2, w + 1.2, .45, .45, TIMBER, .12); fb(face, p, 0, .45, -h / 2, w, .22, h, CLOTHM, .06)
    for e in (-1, 1):
        fb(face, p, e * w / 4, .45, -h - .45, w / 2 - .2, .22, 1.0, CLOTHM, .05); ball(fpos(face, p, e * (w / 2 + .6), .6, .2), .32, GOLD)
    fcyl(face, p, 0, .6, -h * .42, w * .26, .15, GOLD, 12)
def flag(x, y, z, pole=6.0):
    cyl((x, y, z + pole / 2), .22, pole, TIMBER, 8, bev=0)
    blk((x + 1.7, y, z + pole - 1.1), (3.2, .22, 2.0), CLOTHM, .08, wob=.05); ball((x, y, z + pole + .3), .4, GOLD)
def barrel(x, y, z=0, r=1.1, h=2.6, top=None):
    cyl((x, y, z + h / 2), r, h, WOOD, 14, bev=.2)
    for zz in (.22, .78): cyl((x, y, z + h * zz), r + .06, .25, IRON, 14, bev=0)
    if top: cyl((x, y, z + h - .05), r * .82, .2, top, 14, bev=0)
def crate(x, y, s=2.0, z=0): blk((x, y, z + s / 2), (s, s, s), PLANK, .25, wob=.12)
def bush(x, y, s=1.0):
    for _ in range(3): ball((x + R.uniform(-.8, .8) * s, y + R.uniform(-.6, .6) * s, (1 + R.uniform(0, .6)) * s), R.uniform(1, 1.4) * s, R.choice((LEAF, LEAF2)), 2)
def hay(x, y, z=0, rz=0): blk((x, y, z + .9), (3, 1.9, 1.8), HAY, .5, rot=(0, 0, rz), wob=.05)
def lantern(x, y, z):
    blk((x, y, z), (.9, .9, 1.3), GLOWM, .15); blk((x, y, z + .8), (1.3, 1.3, .35), IRON, .1); blk((x, y, z - .75), (1.1, 1.1, .25), IRON, .08)
def fence(x0, y0, x1, y1, n, h=2.2):
    for i in range(n + 1): t = i / n; blk((x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, h / 2), (.6, .6, h), WOOD, .15, wob=.06)
    L = math.hypot(x1 - x0, y1 - y0); a = math.atan2(y1 - y0, x1 - x0)
    for z in (h * .45, h * .85): blk(((x0 + x1) / 2, (y0 + y1) / 2, z), (L, .35, .35), PLANK, .1, rot=(0, 0, a))
def sack(x, y, z=0): ball((x, y, z + .9), 1.0, BURLAP, 2, (1, 1, 1.1))
def logs(x, y, L=5.0):
    for dy, dz in ((-1, 0), (0, 0), (1, 0), (-.5, .85), (.5, .85), (0, 1.7)): cyl((x, y + dy, .5 + dz), .5, L, WOOD, 10, (0, math.pi / 2, 0), .08)
def rack(x, y, n=4, axis='y'):  # weapon rack with spears
    for e in (-1, 1): blk((x, y + e * n * .55, 1.6) if axis == 'y' else (x + e * n * .55, y, 1.6), (.5, .5, 3.2), TIMBER, .12)
    blk((x, y, 2.8), (.4, n * 1.1 + .8, .4) if axis == 'y' else (n * 1.1 + .8, .4, .4), TIMBER, .1)
    for i in range(n):
        o = -n * .55 + .55 + i * 1.1; px, py = (x, y + o) if axis == 'y' else (x + o, y)
        cyl((px, py, 2.3), .12, 4.6, WOOD, 6, bev=0); cyl((px, py, 4.9), .3, .9, IRON, 6, bev=0, r2=.02)

# buildings (front = +Y) -------------------------------------------------------------------------------------
def Cottage():
    W, D = 18, 14
    stones(0, 0, W, D, 0, 3.4, 2); blk((0, 0, 1.7), (W - .6, D - .6, 3.4), STONE, .3)
    blk((0, 0, 7.2), (W, D, 7.6), PLASTER, .3); timbers(0, 0, W, D, 3.4, 11, braces=(('+y', -6),))
    roof(0, 0, W, D, 11, 10, 2.2, ends=PLASTER)
    blk((W / 4, -2.5, 17), (2.8, 2.8, 12), STONE, .5, rot=(0, .05, 0)); blk((W / 4 + .3, -2.5, 23.2), (3.6, 3.6, .9), GOLD, .35)
    door('+y', (0, D / 2, 0), 4.2, 6.2); window('+y', (6, D / 2, 7.4), box=True)
    window('-y', (-3, -D / 2, 7.4)); window('+x', (W / 2, 0, 7.4), shut=False); window('-x', (-W / 2, 0, 7.4), shut=False)
    blk((3, 3.4, 15.6), (3.6, 3, 3.6), PLASTER, .3); window('+y', (3, 4.9, 15.6), 2.2, 2.4, shut=False)
    blk((3, 3.6, 18.1), (4.6, 4, 1), RED, .35, rot=(.2, 0, 0))
    lantern(-3, D / 2 + 1.5, 7); blk((-3, D / 2 + .8, 7.9), (.3, 1.6, .3), TIMBER, 0)
    barrel(W / 2 + 1.4, D / 2 - 1.2); barrel(W / 2 + 1.2, D / 2 - 3.6); crate(-W / 2 - 1.3, D / 2 - 1.2); crate(-W / 2 - 1.1, D / 2 - 1.5, 1.5, 2)
    bush(-5.5, D / 2 + 1.6); bush(-W / 2 - 1.2, -D / 2 + 1)
    banner('+x', (W / 2, -3.5, 10.4), 2, 3.6)
def BuildHut():
    W, D = 12, 9
    blk((0, 0, .5), (W + 1.5, D + 1.5, 1), PLANK, .3)
    for x in (-W / 2, W / 2):
        for y in (-D / 2, D / 2): blk((x, y, 5.2), (1.2, 1.2, 8.8), TIMBER, .3, wob=.03)
    for i in range(8): blk((-W / 2 + .75 + i * (W - 1.5) / 7, -D / 2, 4), (1.55, .6, 6), PLANK if i % 2 else WOOD, .2, wob=.02)
    for x in (-W / 2, W / 2):
        for i in range(5): blk((x, -D / 2 + .9 + i * (D - 1.8) / 4, 3.2), (.6, 1.8, 4.4), PLANK if i % 2 else WOOD, .2, wob=.02)
    blk((0, 0, 9.2), (W + 1, D + 1, 1), TIMBER, .3)
    roof(0, 0, W, D, 9.6, 6.5, 2, (SHINGLE, SHINGLE2), PLANK, rows=5)
    for y in (-3, 3): blk((-W / 2 - 3, y, 5), (.6, .6, 10), WOOD, .15, wob=.03)  # scaffold on the left side
    for z in (3.5, 7.5): blk((-W / 2 - 3, 0, z), (1.8, 7.4, .4), PLANK, .1)
    for z in range(1, 9, 2): blk((-W / 2 - 3.9, -3, z), (.25, 1.4, .25), WOOD, 0)
    logs(3.5, D / 2 + 2.6, 6); crate(-3, D / 2 + 2, 1.8); crate(-1, D / 2 + 2.2, 1.4)
    blk((-2, 1, 2.6), (5, .5, .5), WOOD, .1); blk((-2, 1, 1.8), (.4, 2.4, 1.6), WOOD, .1)
    blk((-4, -1.6, 1.8), (2, 1.2, 1.2), IRON, .2); lantern(W / 2 + .6, D / 2, 7)
    banner('+y', (W / 2 - 1.8, D / 2 + .3, 8.4), 1.8, 3.4)
def Farm():
    for (px, py, kind) in ((-6.2, -6.2, 0), (6.2, -6.2, 1), (-6.2, 6.2, 1), (6.2, 6.2, 2)):
        blk((px, py, .4), (10.4, 10.4, .8), SOIL, .4)
        for i in range(4):
            y = py - 3.6 + i * 2.4
            if kind == 0: blk((px, y, 1.4), (9, 1.3, 1.6), WHEAT, .55, wob=.04)
            else:
                for j in range(4):
                    x = px - 3.6 + j * 2.4
                    if kind == 1: ball((x, y, 1.4), .85, R.choice((LEAF, LEAF2)), 2)
                    else: ball((x, y, 1.3), .8, FRUIT[1], 2, (1, 1, .8)); ball((x, y, 2.1), .3, LEAF)
    fence(-12, -12, 12, -12, 6, 2.0); fence(-12, -12, -12, 12, 6, 2.0); fence(12, -12, 12, 12, 6, 2.0)
    fence(-12, 12, -2, 12, 3, 2.0); fence(2, 12, 12, 12, 3, 2.0)
    for x in (-2, 2): blk((x, 12.4, 2.3), (.8, .24, .9), CLOTHM, .05)
    hay(0, 0, 0, .3); sack(-1.5, 1.8); sack(1.6, -1.5)
def Barracks():
    W, D = 24, 16
    stones(0, 0, W, D, 0, 3, 1); blk((0, 0, 3.6), (W - .4, D - .4, 7.2), STONE, .3)
    blk((0, 0, 10.6), (W, D, 7), PLASTER, .3); timbers(0, 0, W, D, 7.2, 14, 4, 3, braces=(('+y', -9), ('+y', 9)))
    roof(0, 0, W, D, 14, 9, 2.2, ends=PLASTER)
    blk((-W / 4, -3, 18), (3, 3, 12), STONE, .5); blk((-W / 4, -3, 24.2), (3.8, 3.8, .9), STONE2, .35)
    door('+y', (0, D / 2, 0), 5, 7.2)
    for x in (-5, 5): banner('+y', (x, D / 2, 13.2), 2.4, 4.4)
    for x in (-9, 9): window('+y', (x, D / 2, 3.8), .9, 2.4, shut=False, frame=STONE2)
    for x in (-6, 0, 6): window('-y', (x, -D / 2, 10.6))
    for f in ('+x', '-x'): window(f, (W / 2 if f == '+x' else -W / 2, 0, 10.6), shut=False)
    rack(-W / 2 - 2.5, 3, 4); barrel(W / 2 + 2, -2); barrel(W / 2 + 1.8, -4.6); crate(W / 2 + 2, 3)
    blk((W / 2 + 2.6, 6.5, 2.2), (.5, .5, 4.4), TIMBER, .1); sack(W / 2 + 2.6, 6.5, 2.4); ball((W / 2 + 2.6, 6.5, 5.2), .8, BURLAP)
    blk((W / 2 + 2.6, 6.5, 3.8), (3.4, .4, .4), TIMBER, .1)
def ArcheryRange():
    W, D, cy = 24, 9, -6
    blk((0, cy, .4), (W + 1, D + 1, .8), PLANK, .3)
    for x in (-12, -4, 4, 12):
        for y in (cy - D / 2, cy + D / 2): blk((x, y, 4.4), (1.1, 1.1, 7.6), TIMBER, .3, wob=.03)
    for i in range(12): blk((-W / 2 + 1 + i * (W - 2) / 11, cy - D / 2, 3.6), (2.1, .6, 6), PLANK if i % 2 else WOOD, .2, wob=.02)
    blk((0, cy, 8.2), (W + 1, D + 1, .9), TIMBER, .3); roof(0, cy, W, D, 8.6, 6, 2, (SHINGLE, SHINGLE2), PLANK, 5)
    for x in (-8, 8): hay(x, cy - 1, 0, .2)
    for x in (-1.5, 1.5): barrel(x, cy - 2, 0, 1, 2.2)
    for i in range(5): cyl((i * .25 - .5 - 1.5, cy - 2 + (i % 2) * .3, 3.2), .07, 2.4, WOOD, 5, bev=0)
    for x in (-9, 0, 9):  # targets
        for e in (-1, 1): blk((x + e * 1.2, 7.4, 2), (.4, .4, 4.2), TIMBER, .1, rot=(.25, 0, e * .1))
        for i, (r, m) in enumerate(((2.3, WHITE), (1.75, TRED), (1.15, WHITE), (.6, GOLD))):
            cyl((x, 7.6 + i * .12, 3.4), r, .3 + i * .1, m, 20, (math.pi / 2, 0, 0), .08)
    for x in (-12, 12): blk((x, cy + D / 2 + .6, 6.6), (1.8, .22, 2.6), CLOTHM, .06)
    fence(-13, 1, -13, 10, 3); fence(13, 1, 13, 10, 3)
def Watchtower():
    stones(0, 0, 10, 10, 0, 2.6, 1); blk((0, 0, 4.2), (9.6, 9.6, 8.4), STONE, .4)
    blk((0, 0, 15.2), (8, 8, 13.6), PLASTER, .3); timbers(0, 0, 8, 8, 8.4, 22, 2, 2)
    blk((0, 0, 22.6), (13, 13, 1.1), PLANK, .3)
    for x, y in ((-4.6, -4.6), (-4.6, 4.6), (4.6, -4.6), (4.6, 4.6)): blk((x, y, 21.2), (1, 1, 2.6), TIMBER, .2)
    for side in range(4):
        for i in range(5):
            t = -6 + i * 3
            p = (t, 6.2 * (1 if side else -1)) if side < 2 else (6.2 * (1 if side == 3 else -1), t)
            blk((p[0], p[1], 24.2), (1, 1, 2.2), TIMBER, .2, wob=.04)
    for e in (-1, 1): blk((0, e * 6.2, 25.2), (13, .6, .6), WOOD, .15); blk((e * 6.2, 0, 25.2), (.6, 13, .6), WOOD, .15)
    for x in (-5.6, 5.6):
        for y in (-5.6, 5.6): blk((x, y, 27.6), (.9, .9, 9), TIMBER, .2)
    spire(0, 0, 31.4, 9.6, 10, tiers=4, n=4); flag(0, 0, 43.2, 4.5)
    door('+y', (0, 4.8, 0), 3.4, 5.4)
    window('+y', (0, 4, 15.2), 2.2, 2.6, box=True); window('-y', (0, -4, 15.2), 2.2, 2.6, shut=False)
    for f in ('+x', '-x'): window(f, (4 if f == '+x' else -4, 0, 15.2), 2.2, 2.6, shut=False)
    for x, y in ((-5.6, 5.6), (5.6, 5.6)): lantern(x, y + .9, 26.4)
    banner('+y', (2.6, 4.9, 7.8), 1.6, 3)
def WallTower():
    round_tower(0, 0, 5.5, 16); cyl((0, 0, 16.7), 6.2, 1.4, STONE2, 20, bev=.2); ring_crenels(0, 0, 5.8, 17.4, 10)
    cyl((0, 0, 19.2), 4.4, 3.6, STONE, 16, bev=.2); spire(0, 0, 20.8, 5.4, 8, tiers=3, n=16); flag(0, 0, 30.4, 3.6)
    door('+y', (0, 5.3, 0), 3, 4.8)
    for z, f in ((9, '+y'), (11, '+x'), (11, '-x')):
        p = (0, 5.4, z) if f == '+y' else ((5.4 if f == '+x' else -5.4), 0, z)
        window(f, p, .9, 2.2, shut=False, frame=STONE2)
    banner('+y', (0, 5.6, 15.4), 2.4, 4.2)
def Stable():
    W, D = 28, 13
    stones(0, 0, W, D, 0, 2.4, 1); blk((0, 0, 5.2), (W - .2, D - .2, 9), WOOD, .3)
    for i in range(14): blk((-W / 2 + 1 + i * (W - 2) / 13, D / 2 + .1, 5.2), (1.6, .4, 7), PLANK if i % 2 else WOOD, .15, wob=.02)
    timbers(0, 0, W, D, .6, 9.6, 4, 2)
    roof(0, 0, W, D, 9.6, 7, 2.2, (THATCH, THATCH2), PLANK, 9)
    for k, x in enumerate((-9.6, 0, 9.6)):
        fb('+y', (x, D / 2, 0), 0, .25, 4, 4.8, .5, 6.4, DARK, .1)
        fb('+y', (x, D / 2, 0), 0, .6, 1.9, 4.6, .35, 3.6, CLOTHM, .15)
        for e in (-1, 1): fb('+y', (x, D / 2, 0), 0, .85, 1.9, .3, .15, 4.6, WHITE, 0, rot=e * .78)
        if k < 2:  # horse heads looking out
            hm = HORSE if k == 0 else HORSE2; hx = x
            blk((hx, D / 2 + 1.3, 5.6), (1.6, 2.8, 1.8), hm, .55, rot=(-.35, 0, 0)); blk((hx, D / 2 + 2.6, 5.1), (1.4, 1.6, 1.4), hm, .5)
            for e in (-1, 1): blk((hx + e * .5, D / 2 + .7, 6.8), (.35, .35, .8), hm, .1)
            blk((hx, D / 2 + .5, 6.4), (.5, 1.8, .5), TIMBER, .15)
            for e in (-1, 1): ball((hx + e * .72, D / 2 + 1.8, 5.9), .2, DARK)
    fb('+x', (W / 2, 0, 11.4), 0, .2, 0, 3, .4, 3, DARK, .1); hay(W / 2 + .4, 0, 10.4)
    for x, y, z in ((W / 2 - 1, D / 2 + 3, 0), (W / 2 - 3.6, D / 2 + 3.2, 0), (W / 2 - 2.2, D / 2 + 3, 1.8)): hay(x, y, z, R.uniform(-.15, .15))
    blk((-W / 2 + 3, D / 2 + 3, .8), (5, 1.8, 1.6), WOOD, .3); blk((-W / 2 + 3, D / 2 + 3, 1.55), (4.4, 1.2, .2), WATER, 0)
    fence(-W / 2, D / 2 + 1.5, -W / 2, D / 2 + 6, 2); fence(-W / 2, D / 2 + 6, -W / 2 + 8, D / 2 + 6, 3)
    for x in (-4.8, 4.8): banner('+y', (x, D / 2 + .2, 8.4), 1.8, 2.8)
def Blacksmith():
    cx = -5
    stones(cx, 0, 14, 14, 0, 2.8, 1); blk((cx, 0, 5.4), (13.6, 13.6, 10.8), STONE, .4)
    roof(cx, 0, 14, 14, 10.8, 8, 2, (SLATE, SLATE2), STONE)
    blk((cx - 4.5, -4, 16), (4.4, 4.4, 14), STONE2, .6); blk((cx - 4.5, -4, 23.4), (5, 5, 1), STONE, .4); blk((cx - 4.5, -4, 24), (2.6, 2.6, .4), GLOWM, .1)
    door('+y', (cx + 1.5, 7, 0), 4, 6.4); window('+y', (cx - 3.6, 7, 6), 2.4, 2.8, box=True); window('-x', (cx - 7, 2, 6), 2.4, 2.8, shut=False)
    for y in (-7, 0, 7): blk((13.4, y, 3.2), (1, 1, 6.4), TIMBER, .25, wob=.03)
    blk((13.4, 0, 6.3), (1, 15, .9), TIMBER, .3)
    ang = math.atan2(3, 12.4)
    for k in range(4):
        f = (k + .5) / 4; blk((2 + 12.6 * f, 0, 10.4 - 3.4 * f), (12.4 / 4 + .9, 16, .8), (SLATE, SLATE2)[k % 2], .3, rot=(0, ang, 0), wob=.02)
    blk((5, -3, 1.4), (3.4, 3.4, 2.8), STONE2, .5); blk((5, -3, 2.9), (2.6, 2.6, .4), GLOWM, .1)
    blk((8.4, 1.5, .9), (1.4, 1.2, 1.8), IRON, .2); blk((8.4, 1.5, 2.0), (2.8, 1.1, .6), IRON, .2); cyl((10, 1.5, 2.1), .5, .9, IRON, 8, (0, math.pi / 2, 0), 0, .05)
    barrel(11.4, -4.5, 0, 1.1, 2.3, WATER); cyl((11, 4.2, 2.2), 1.4, .6, STONE2, 16, (0, math.pi / 2, 0), .15)
    for e in (-1, 1): blk((11 + e * .6, 4.2, 1.2), (.3, .3, 2.4), WOOD, 0)
    rack(3, 6.8, 3, 'x')
    blk((cx + 6.4, 7.8, 8.4), (.3, 2.2, .3), IRON, 0); blk((cx + 6.4, 8.6, 7), (2.4, .3, 1.8), PLANK, .1); blk((cx + 6.4, 8.8, 7), (1.2, .2, .5), IRON, .05)
    banner('+y', (8, 7.6, 7.2), 2.6, 3.4)
def Market():
    blk((0, 0, .25), (27, 23, .5), STONE2, .2)
    for i in range(10): blk((R.uniform(-12, 12), R.uniform(-10, 10), .55), (R.uniform(1.5, 2.6), R.uniform(1.5, 2.6), .3), STONE, .12)
    for k, (sx, sy) in enumerate(((-6.6, -5), (6.6, -5), (-6.6, 5.6), (6.6, 5.6))):
        blk((sx, sy + 1, 1.6), (7.4, 2.4, 3.2), WOOD, .3); blk((sx, sy + 1, 3.3), (7.8, 2.8, .3), PLANK, .1)
        for e in (-1, 1): blk((sx + e * 3.6, sy + 2.3, 3.5), (.5, .5, 7), TIMBER, .12); blk((sx + e * 3.6, sy - 1.8, 4.3), (.5, .5, 8.6), TIMBER, .12)
        for i in range(6): blk((sx - 3.3 + i * 1.32, sy + .25, 7.5), (1.3, 5.6, .35), CLOTHM if i % 2 else WHITE, .1, rot=(-.32, 0, 0))
        for i in range(6): ball((sx - 2.8 + i * 1.12, sy + 1.2 + (i % 2) * .5, 4.0), .55, FRUIT[(i + k) % 4] if k != 2 else LEAF, 2)
        crate(sx + 4.6, sy + 1.6, 1.5); barrel(sx - 4.6, sy + 1.6, 0, .8, 1.8)
        if k % 2: sack(sx + 4.4, sy - 1)
    blk((0, 0, 3.4), (.5, .5, 6.8), IRON, .1); blk((.6, 0, 6.6), (1.4, .3, .3), IRON, 0); lantern(1.2, 0, 5.8)
    bush(-12, 10.4, .8); bush(12, 10.4, .8)
def Chapel():
    cy = -3
    stones(0, cy, 14, 14, 0, 2.6, 1); blk((0, cy, 6), (13.6, 13.6, 12), STONE, .4)
    roof(0, cy, 14, 14, 12, 10, 1.8, (SLATE, SLATE2), STONE, 6, 'y')
    for y in (cy - 4.6, cy + 1.6):
        for e in (-1, 1): blk((e * 7.6, y, 3), (1.8, 1.8, 6), STONE2, .4); blk((e * 7.4, y, 7), (1.3, 1.4, 2.4), STONE2, .4, rot=(0, e * .25, 0))
    for y in (cy - 1.5, cy + 4.6, cy - 6.4):
        for f in ('+x', '-x'): arch_window(f, ((7 if f == '+x' else -7), y, 6.4), 1.8, 4)
    stones(0, 7.5, 7, 7, 0, 2.6, 1); blk((0, 7.5, 11), (6.8, 6.8, 22), STONE, .4)
    door('+y', (0, 11, 0), 3.6, 6.4, frame=STONE2)
    fcyl('+y', (0, 11, 12), 0, .05, 0, 2.2, .3, STONE2); fcyl('+y', (0, 11, 12), 0, .15, 0, 1.6, .3, GLOWM, 16)
    for f in ('+y', '-y', '+x', '-x'):
        p = {'+y': (0, 11, 18), '-y': (0, 4, 18), '+x': (3.5, 7.5, 18), '-x': (-3.5, 7.5, 18)}[f]
        fb(f, p, 0, .1, 0, 2.4, .3, 3, DARK, .05); fcyl(f, p, 0, .1, 1.5, 1.2, .3, DARK, 12)
    cyl((0, 7.5, 18.4), 1.2, 1.8, GOLD, 12, bev=.1, r2=.6)
    crenels(0, 7.5, 6.8, 6.8, 22, 1.2, 1.2, 1.2)
    spire(0, 7.5, 22.6, 4.6, 11, (SLATE, SLATE2), 4, 4)
    for e in (-1, 1): banner('+y', (e * 5.3, 4, 10.2), 1.8, 3.6)
    for x, y in ((-10.5, 0), (-10.5, -6), (10.5, -3)):  # graves
        blk((x, y, 1.3), (1.6, .6, 2.6), STONE2, .45); blk((x, y + 1.6, .2), (1.6, 2.6, .4), LEAF2, .15)
    bush(-6.5, 10.5); bush(6.5, 10.5); lantern(2.6, 12.6, 4.2); blk((2.6, 12, 5), (.3, 1.4, .3), IRON, 0)
def Keep():
    stones(0, 0, 18, 18, 0, 3.2, 1); blk((0, 0, 10), (17.6, 17.6, 20), STONE, .5); crenels(0, 0, 17.6, 17.6, 20)
    blk((0, 0, 22), (6, 6, 4), STONE2, .4); flag(0, 0, 24, 8)
    for sx in (-1, 1):
        for sy in (-1, 1):
            x, y = sx * 10, sy * 10
            round_tower(x, y, 4.4, 24); cyl((x, y, 24.7), 5.1, 1.4, STONE2, 20, bev=.2); ring_crenels(x, y, 4.7, 25.4, 9, 1.6)
            cyl((x, y, 27.2), 3.6, 3.4, STONE, 16, bev=.2); spire(x, y, 28.6, 4.6, 9, tiers=3, n=16); flag(x, y, 38.4, 3.4)
            window('+y' if sy > 0 else '-y', (x, y + 4.3 * sy, 14), .9, 2.2, shut=False, frame=STONE2)
            window('+x' if sx > 0 else '-x', (x + 4.3 * sx, y, 14), .9, 2.2, shut=False, frame=STONE2)
    blk((0, 10.6, 7.4), (10, 3.6, 14.8), STONE, .4); crenels(0, 10.6, 10, 3.6, 14.8, 1.5, 1.5, 1.2)
    fb('+y', (0, 12.4, 0), 0, .1, 3.4, 5.6, .4, 6.8, DARK, .1); fcyl('+y', (0, 12.4, 0), 0, .1, 6.8, 2.8, .4, DARK, 16)
    fcyl('+y', (0, 12.4, 0), 0, .0, 6.8, 3.6, .4, STONE2, 20)
    for i in range(5): fb('+y', (0, 12.4, 0), -2.2 + i * 1.1, .4, 4.2, .25, .25, 8.4, IRON, 0)
    for z in (2.2, 4.6, 7): fb('+y', (0, 12.4, 0), 0, .45, z, 5.4, .25, .25, IRON, 0)
    for e in (-1, 1): banner('+y', (e * 6.5, 8.8, 18.6), 3, 7)
    for f in ('-y', '+x', '-x'):
        for u in (-3.5, 3.5):
            p = {'-y': (u, -8.8, 13), '+x': (8.8, u, 13), '-x': (-8.8, u, 13)}[f]; window(f, p, 1.8, 2.8, shut=False, frame=STONE2)
    for u in (-4, 4): window('+y', (u, 12.4, 11), 1, 2, shut=False, frame=STONE2)
    for x in (-3.8, 3.8): lantern(x, 13.4, 6.4)
def Armory():
    W, D = 20, 13
    stones(-1, 0, W, D, 0, 2.8, 1); blk((-1, 0, 5.2), (W - .4, D - .4, 10.4), STONE, .4)
    roof(-1, 0, W, D, 10.4, 8, 2, (SLATE, SLATE2), STONE)
    round_tower(9.5, 6, 3, 15); ring_crenels(9.5, 6, 3.2, 15, 7, 1.4); cyl((9.5, 6, 17.4), 2.4, 2.4, STONE, 12, bev=.15)
    spire(9.5, 6, 18.4, 3, 6, tiers=3, n=12); flag(9.5, 6, 25, 3)
    door('+y', (-2, D / 2, 0), 5, 6.6, mat=PLANK)
    for z in (1.6, 3.6): fb('+y', (-2, D / 2, 0), 0, .6, z, 5, .2, .35, IRON, 0)
    for x in (-8.2, 3.8):
        p = (x, D / 2, 7.6)
        fcyl('+y', p, 0, .2, 0, 1.9, .3, GOLD); fcyl('+y', p, 0, .35, 0, 1.6, .3, CLOTHM, 16); ball(fpos('+y', p, 0, .6, 0), .45, IRON)
        for e in (-1, 1): fb('+y', p, 0, .05, 0, .3, .2, 5.4, WOOD, 0, rot=e * .7)
        window('+y', (x, D / 2, 3.4), 1.8, 1.6, shut=False, bars=True, frame=STONE2)
    window('-y', (-1, -D / 2, 6), 2, 2.4, shut=False, bars=True, frame=STONE2)
    rack(-W / 2 - 3, 2, 4); barrel(5, D / 2 + 2.2, 0, 1, 2.4)
    for i in range(6): cyl((4.6 + (i % 3) * .35, D / 2 + 2 + (i // 3) * .3, 3), .07, 2.2, WOOD, 5, bev=0)
    for dx, dy, dz in ((0, 0, 0), (1, 0, 0), (0, 1, 0), (1, 1, 0), (.5, .5, .8)): ball((-12 + dx, 8 + dy, .5 + dz), .5, IRON)
    crate(-12, -3, 1.8); crate(-12.2, -5, 1.5)
def Hospital():
    W, D = 22, 14
    stones(0, 0, W, D, 0, 2.4, 1); blk((0, 0, 7.6), (W, D, 10.8), WHITE, .3)
    timbers(0, 0, W, D, 2.4, 13, 4, 3); blk((0, 0, 7.8), (W + 1, D + 1, .9), TIMBER, .3)
    roof(0, 0, W, D, 13, 9, 2.2, ends=WHITE)
    door('+y', (0, D / 2, 0), 3.8, 5.8)
    for e in (-1, 1): blk((e * 3, D / 2 + 3.2, 3.2), (.6, .6, 6.4), TIMBER, .15)
    for i in range(6): blk((-3.2 + i * 1.28, D / 2 + 1.8, 6.6), (1.26, 3.6, .3), CLOTHM if i % 2 else WHITE, .08, rot=(-.3, 0, 0))
    for x in (-7.3, 7.3): window('+y', (x, D / 2, 5), 2.4, 2.6)
    for x in (-7.3, 0, 7.3): window('+y', (x, D / 2, 10.4), 2.4, 2.6, shut=False, box=True)
    for f in ('+x', '-x'): window(f, ((W / 2 if f == '+x' else -W / 2), 0, 10.4), 2.4, 2.6, shut=False)
    window('-y', (-5.5, -D / 2, 5)); window('-y', (5.5, -D / 2, 10.4))
    blk((5.6, D / 2 + .8, 8.6), (.3, 1.8, .3), TIMBER, 0); blk((5.6, D / 2 + 1.6, 7.4), (2.4, .3, 2), PLANK, .1)
    ball((5.6, D / 2 + 1.8, 7.4), .6, LEAF, 1, (1, .4, 1))
    for x in (-8.5, 8.5):
        blk((x, D / 2 + 3.6, .6), (5, 2.6, 1.2), WOOD, .3); blk((x, D / 2 + 3.6, 1.2), (4.4, 2, .2), SOIL, 0)
        for i in range(4): ball((x - 1.6 + i * 1.07, D / 2 + 3.6, 1.7), .5, R.choice(FLOWERS) if i % 2 else LEAF2)
    blk((W / 2 + 2.2, -1, 1.4), (1.6, 5, .4), PLANK, .1)
    for e in (-1, 1): blk((W / 2 + 2.2, -1 + e * 2, .7), (1.2, .4, 1.4), WOOD, .1)
    for i, m in enumerate((WATER, LEAF, FRUIT[3], WATER)):
        y = -2.8 + i * 1.2; cyl((W / 2 + 2.2, y, 2.1), .35, 1, m, 8, bev=.08); cyl((W / 2 + 2.2, y, 2.8), .14, .5, m, 6, bev=0)
    for y in (-5, 3): blk((-W / 2 - 2.5, y, 3), (.4, .4, 6), TIMBER, .1)
    blk((-W / 2 - 2.5, -1, 5.8), (.12, 8, .12), WOOD, 0)
    for y, m in ((-3.2, WHITE), (-1, CLOTHM), (1.2, WHITE)): blk((-W / 2 - 2.5, y, 4.6), (.12, 1.8, 2.4), m, 0, wob=.04)

BUILD = [('Cottage', Cottage), ('BuildHut', BuildHut), ('Farm', Farm), ('Barracks', Barracks), ('ArcheryRange', ArcheryRange),
         ('Watchtower', Watchtower), ('WallTower', WallTower), ('Stable', Stable), ('Blacksmith', Blacksmith), ('Market', Market),
         ('Chapel', Chapel), ('Keep', Keep), ('Armory', Armory), ('Hospital', Hospital)]

# ---- batch 2 --------------------------------------------------------------------------------------------------
GLOWPM = flat_mat('glowp', rgb(176, 110, 255)); GLOWP = []    # purple magic glow: own mesh (GlowP)
VIO = P('vio', (70, 40, 120), (140, 90, 210)); VIO2 = P('vio2', (52, 30, 92), (100, 64, 160))
ROPE = P('rope', (150, 120, 70), (205, 175, 115)); NET = P('net', (40, 70, 60), (70, 110, 90)); FISH = P('fish', (140, 150, 165), (215, 225, 235))
_fin0 = _fin
def _fin(o, mat, bev, seg):
    o = _fin0(o, mat, bev, seg)
    if mat is GLOWPM: GLOWP.append(o)
    return o
def torus(loc, R1, r, mat, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_torus_add(major_radius=R1, minor_radius=r, major_segments=16, minor_segments=6, location=loc, rotation=rot)
    return _fin(bpy.context.object, mat, 0, 1)
def crystal(x, y, z, h, mat=None): ball((x, y, z + h / 2), h / 2, mat or GLOWPM, 0, (.45, .45, 1))
def wheel(x, y, z, r=1.2, axis='y'):
    rot = (math.pi / 2, 0, 0) if axis == 'y' else (0, math.pi / 2, 0)
    cyl((x, y, z), r, .5, TIMBER, 12, rot, .1); cyl((x, y, z), r * .35, .8, IRON, 8, rot, 0)
def horse(x, y, rz, m):
    k = len(ALL)
    blk((x, y, 3.4), (5, 1.8, 2.1), m, .7); blk((x + 2.6, y, 4.7), (1.1, 1.1, 2.6), m, .4, rot=(0, -.5, 0))
    blk((x + 3.4, y, 5.7), (2.1, .95, 1), m, .4, rot=(0, .35, 0)); blk((x + 2.2, y, 5.3), (1.6, .4, .5), TIMBER, .15, rot=(0, -.5, 0))
    for dx in (-1.9, 1.9):
        for dy in (-.55, .55): blk((x + dx, y + dy, 1.3), (.55, .55, 2.6), m, .15); blk((x + dx, y + dy, .2), (.65, .65, .4), DARK, .1)
    blk((x - 2.7, y, 3.3), (.45, .45, 2), TIMBER, .15, rot=(0, .4, 0))
    for e in (-1, 1): blk((x + 2.9, y + e * .3, 6.4), (.3, .25, .6), m, .05)
    rot_group(ALL[k:], x, y, rz)
def dummy(x, y):
    blk((x, y, 2.4), (.4, .4, 4.8), TIMBER, .1); sack(x, y, 2.4); ball((x, y, 5.3), .7, BURLAP); blk((x, y, 4.2), (3.4, .4, .4), TIMBER, .1)
def deck(cx, cy, W, D, z, posts=True):
    n = max(3, int(W // 2))
    for i in range(n): blk((cx - W / 2 + (i + .5) * W / n, cy, z), (W / n - .1, D, .6), PLANK if i % 2 else WOOD, .12, wob=.006)
    if posts:
        for x in (-W / 2 + .6, 0, W / 2 - .6):
            for y in (-D / 2 + .6, D / 2 - .6): cyl((cx + x, cy + y, z / 2 - .3), .5, z + .6, TIMBER, 10, bev=.08)
def bollard(x, y, z): cyl((x, y, z + .6), .45, 1.2, IRON, 10, bev=.1); cyl((x, y, z + 1.25), .6, .25, IRON, 10, bev=0)
def coil(x, y, z): torus((x, y, z + .25), .7, .25, ROPE)
def cannon(x, y, z, rz=0):
    k = len(ALL)
    blk((x, y, z + .7), (3, 1.8, .9), WOOD, .2)
    for e in (-1, 1): wheel(x + 1, y + e * 1.1, z + .7, .7); wheel(x - 1, y + e * 1.1, z + .7, .7)
    cyl((x + .6, y, z + 1.6), .55, 4.2, IRON, 12, (0, math.pi / 2 - .12, 0), .1, .42); ball((x - 1.5, y, z + 1.6), .5, IRON)
    rot_group(ALL[k:], x, y, rz)
def balls(x, y, z=0):
    for dx, dy, dz in ((0, 0, 0), (1, 0, 0), (0, 1, 0), (1, 1, 0), (.5, .5, .8)): ball((x + dx, y + dy, z + .5 + dz), .5, IRON)

def SiegeWorkshop():
    W, D, cy = 26, 12, -8
    stones(0, cy, W, D, 0, 2.4, 1); blk((0, cy, 5), (W - .2, D - .2, 9), WOOD, .3); timbers(0, cy, W, D, .6, 9.8, 4, 2)
    roof(0, cy, W, D, 9.8, 7, 2.2, (SHINGLE, SHINGLE2), PLANK, 6)
    fb('+y', (0, cy + D / 2, 0), 0, .2, 3.8, 7, .4, 7.4, DARK, .1)
    for e in (-1, 1): fb('+y', (e * 5.2, cy + D / 2, 0), 0, .9, 3.8, 3.2, .5, 7.4, PLANK, .2, rot=e * .03)
    banner('+y', (-9.6, cy + D / 2, 9), 2, 3.4); banner('+y', (9.6, cy + D / 2, 9), 2, 3.4)
    x, y = -4, 6  # battering ram on wheels
    cyl((x, y, 2.6), .9, 9, WOOD, 12, (0, math.pi / 2, 0), .12); cyl((x + 5, y, 2.6), 1.15, 1.6, IRON, 12, (0, math.pi / 2, 0), .12, .5)
    for dx in (-3.4, 3.4):
        for e in (-1, 1): blk((x + dx, y + e * 1.6, 3.4), (.6, .6, 4), TIMBER, .12, rot=(e * .3, 0, 0))
        wheel(x + dx, y + 2.3, 1.2); wheel(x + dx, y - 2.3, 1.2)
    for e in (-1, 1): blk((x, y + e * 1.2, 5.4), (8.6, 2.6, .4), PLANK, .1, rot=(-e * .75, 0, 0))
    blk((9, 6, 7), (.9, .9, 14), TIMBER, .2); blk((6.4, 6, 13.4), (6.4, .7, .7), TIMBER, .15, rot=(0, -.25, 0))
    cyl((3.6, 6, 10.3), .08, 5.4, ROPE, 5, bev=0); blk((3.6, 6, 7.2), (1.6, 1.6, 1.4), STONE2, .4)
    logs(10, -1.5, 5); crate(13, 9, 1.8); wheel(14.2, 3, 1.3, 1.4, 'x')
def TrebuchetWorkshop():
    W, D, cx, cy = 14, 10, -11, -10
    stones(cx, cy, W, D, 0, 2.2, 1); blk((cx, cy, 4.4), (W - .2, D - .2, 8), WOOD, .3); timbers(cx, cy, W, D, .6, 8.6, 2, 2)
    roof(cx, cy, W, D, 8.6, 6, 2, (SHINGLE, SHINGLE2), PLANK, 5); door('+y', (cx, cy + D / 2, 0), 3.6, 5.6); banner('+y', (cx + 4.6, cy + D / 2, 7.6), 1.8, 3)
    x, y = 5, 3  # trebuchet
    for e in (-1, 1): blk((x, y + e * 2.4, .7), (13, .9, .9), TIMBER, .2); blk((x + e * 5.4, y, .7), (.9, 5.6, .9), TIMBER, .2)
    for e in (-1, 1):
        for s in (-1, 1): blk((x + s * 1.8, y + e * 2.2, 5), (.8, .8, 9.4), TIMBER, .15, rot=(0, -s * .2, 0))
        wheel(x - 4.6, y + e * 3, 1.2); wheel(x + 4.6, y + e * 3, 1.2)
    cyl((x, y, 9.3), .45, 5.6, IRON, 10, (math.pi / 2, 0, 0), .08)
    a = .55; L = 17
    blk((x + .5, y, 9.3 + .9), (L, .8, .8), WOOD, .2, rot=(0, -a, 0))
    ex, ez = x + .5 - math.cos(a) * L * .3, 9.3 + math.sin(a) * L * .3 - 1.6
    blk((ex, y, ez - 1.6), (2.6, 2.6, 2.6), IRON, .4); blk((ex, y, ez - .1), (2.9, 2.9, .5), WOOD, .2)
    tx, tz = x + .5 + math.cos(a) * L / 2, 9.3 + .9 - math.sin(a) * L / 2
    cyl((tx, y, tz - 1.6), .07, 3.2, ROPE, 5, bev=0); ball((tx, y, tz - 3.4), .7, STONE2)
    for i in range(3): ball((12 + i * 1.6, 11, .8), .8, STONE2)
    logs(-4, 10, 6); crate(-12, 4, 2); barrel(-14.5, 1)
def WizardTower():
    round_tower(0, 0, 4.6, 22); cyl((0, 0, 16.4), 5.6, .8, STONE2, 20, bev=.2)
    for i in range(12):
        a = 2 * math.pi * i / 12; blk((5.4 * math.cos(a), 5.4 * math.sin(a), 17.6), (.3, .3, 1.6), GOLD, 0)
    torus((0, 0, 18.4), 5.4, .14, GOLD)
    cyl((0, 0, 22.6), 5.4, 1.2, STONE2, 20, bev=.2); spire(0, 0, 23.2, 5.6, 14, (VIO, VIO2), 4, 12)
    crystal(0, 0, 38.8, 3.2)
    for k in range(3): torus((0, 0, 37.6 + k * .05), 1.6 + k * .5, .08, GOLD, (.3 * (k - 1), .25 * k, 0))
    door('+y', (0, 4.5, 0), 2.8, 4.8, mat=VIO2, frame=STONE2)
    for z, f in ((9, '+y'), (12.5, '+x'), (12.5, '-x'), (20, '+y')):
        p = (0, 4.6, z) if f == '+y' else ((4.6 if f == '+x' else -4.6), 0, z)
        fb(f, p, 0, .1, 0, 1.4, .3, 2.6, GLOWPM, 0); fcyl(f, p, 0, .1, 1.3, .7, .3, GLOWPM, 12)
        for e in (-1, 1): fb(f, p, e * .95, .2, 0, .5, .5, 2.8, STONE2, .12)
    blk((2.2, 3, 18.4), (1, 1, 2.4), STONE2, .3); ball((2.2, 3, 20.1), .8, GLOWPM, 2)
    for x, y in ((-5.5, 4), (5.2, 5.4), (-4, -5.6)): crystal(x, y, 0, 2.4); crystal(x + .8, y + .3, 0, 1.4)
    banner('+y', (0, 4.8, 15), 2.2, 3.6)
def SpellFactory():
    W, D = 18, 13
    stones(-2, 0, W, D, 0, 2.6, 1); blk((-2, 0, 5.4), (W - .4, D - .4, 10.8), STONE, .4)
    roof(-2, 0, W, D, 10.8, 8, 2, (VIO, VIO2), STONE)
    round_tower(8.4, 3, 3.6, 16); cyl((8.4, 3, 16.4), 4.2, .8, STONE2, 20, bev=.2)
    ball((8.4, 3, 16.8), 3.8, VIO, 2, (1, 1, .9)); crystal(8.4, 3, 20, 2.6)
    blk((-7, -3, 15), (2.6, 2.6, 10), STONE2, .5); blk((-7, -3, 20.3), (3.2, 3.2, .7), STONE, .3); blk((-7, -3, 20.8), (2, 2, .4), GLOWPM, .1)
    door('+y', (-3, D / 2, 0), 4, 6.2, mat=VIO2, frame=STONE2)
    for x in (-9, 3): arch_window('+y', (x, D / 2, 6.4), 1.8, 3.4)
    window('+y', (8.4, 6.6, 9), 1.2, 2.2, shut=False, frame=STONE2)
    for e in (-1, 1): banner('+y', (-3 + e * 3.4, D / 2, 10), 1.6, 3)
    cyl((3, 10, 1.4), 2, 2.8, IRON, 16, bev=.3, r2=1.6); cyl((3, 10, 2.85), 1.6, .25, GLOWPM, 16, bev=0)
    for e in (-1, 1): blk((3 + e * 2.4, 10, 1.6), (.4, .4, 3.2), TIMBER, .1)
    blk((3, 10, .3), (2.6, 2.6, .6), GLOWM, .1)
    for x, y in ((-12.5, 8), (-11.5, 10), (12.5, 9), (11, -5.5)): crystal(x, y, 0, R.uniform(1.6, 3))
    blk((-8, 9.4, 1.6), (4, 1, .3), PLANK, .1)
    for i, m in enumerate((GLOWPM, WATER, FRUIT[0], GLOWPM)): cyl((-9.4 + i * .9, 9.4, 2.15), .3, .8, m, 8, bev=.08)
    blk((-8, 9.4, .8), (.3, .8, 1.6), WOOD, 0)
def SkywardTower():
    stones(0, 0, 8, 8, 0, 2.4, 1); blk((0, 0, 10), (7.6, 7.6, 20), STONE, .4)
    for z in (6, 12, 18): blk((0, 0, z), (8.2, 8.2, .6), STONE2, .2)
    blk((0, 0, 20.6), (10.4, 10.4, 1.2), STONE2, .3); crenels(0, 0, 10, 10, 21.2, 1.4, 1.4, 1.2)
    for e in (-1, 1): blk((e * 4.4, 0, 19.4), (1.4, 1.4, 1.6), STONE2, .3); blk((0, e * 4.4, 19.4), (1.4, 1.4, 1.6), STONE2, .3)
    x, y, z = 0, 0, 22  # ballista
    blk((x, y, z + .6), (1.2, 1.2, 1.2), TIMBER, .2); blk((x, y + .4, z + 2), (.8, 4.6, .7), WOOD, .2, rot=(.35, 0, 0))
    for e in (-1, 1): blk((x + e * 1.9, y + 1.6, z + 2.6), (3.8, .4, .4), TIMBER, .1, rot=(.35, 0, e * .35))
    cyl((x, y + 1, z + 2.5), .12, 5, WOOD, 6, (math.pi / 2 - .35, 0, 0), 0); cyl((x, y + 3.6, z + 3.4), .3, .8, IRON, 6, (math.pi / 2 - .35, 0, 0), 0, .02)
    flag(3.6, -3.6, 22, 5)
    door('+y', (0, 3.8, 0), 3, 4.8, frame=STONE2)
    for z in (9, 15):
        for f in ('+y', '+x', '-x'): window(f, (0, 3.8, z) if f == '+y' else ((3.8 if f == '+x' else -3.8), 0, z), .8, 2, shut=False, frame=STONE2)
    banner('+y', (0, 3.9, 12.2), 2.2, 3)
def Dock():
    deck(0, 0, 18, 10, 3.2)
    for x in (-8.4, 8.4): bollard(x, 4.6, 3.5)
    coil(-6, -3, 3.5); crate(4, -2.5, 1.8, 3.5); crate(6, -3, 1.4, 3.5); barrel(-2, -3, 3.5, 1, 2.2)
    blk((7.6, 3.6, 7.6), (.5, .5, 8.2), TIMBER, .1); lantern(7.6, 4.4, 10.6); blk((7.6, 4.0, 11.4), (.3, 1, .3), IRON, 0)
    flag(-8.4, -4.4, 3.5, 6)
    k = len(ALL)  # rowboat
    blk((0, 7.6, 1.4), (7, 2.8, 1.4), WOOD, .6); blk((0, 7.6, 1.9), (6, 2, .6), DARK, .2); blk((0, 7.6, 2.0), (.4, 2.6, .3), PLANK, .05)
    cyl((-2, 8.8, 2.3), .08, 4, WOOD, 5, (0, math.pi / 2 - .3, 0), 0)
def OceanDock():
    deck(0, 2, 30, 14, 3.4)
    W, D, cy = 14, 8, -8
    stones(-6, cy, W, D, 0, 3.6, 1); blk((-6, cy, 6), (W - .2, D - .2, 9), PLANK, .3); timbers(-6, cy, W, D, 3.4, 10.4, 2, 2)
    roof(-6, cy, W, D, 10.4, 5.5, 1.8, (RED, RED2), PLANK, 5); door('+y', (-6, cy + D / 2, 3.4), 3.6, 5)
    blk((10, 0, 10), (1, 1, 13.2), TIMBER, .2); blk((10, 3, 16), (.8, 7.4, .8), TIMBER, .15, rot=(-.3, 0, 0))
    cyl((10, 6.4, 12.4), .08, 6.4, ROPE, 5, bev=0); blk((10, 6.4, 8.6), (2, 2, 1.6), PLANK, .3, wob=.1)
    for x in (-13.4, -4, 5, 13.4): bollard(x, 8.4, 3.7)
    barrel(2, -2, 3.7); barrel(4.2, -1.6, 3.7); crate(13, -3, 2, 3.7); crate(12.6, -3.4, 1.5, 5.7); coil(-12, 4, 3.7)
    for x in (-13, 13): lantern(x, 8.6, 9)
    for x in (-13, 13): blk((x, 8.6, 6.4), (.4, .4, 5.4), TIMBER, .1)
    banner('+y', (-1, cy + D / 2 + .3, 9.4), 1.8, 3); flag(1, -4.6, 3.7, 7)
def MarineBarracks():
    W, D = 24, 16
    stones(0, 0, W, D, 0, 3, 1); blk((0, 0, 3.6), (W - .4, D - .4, 7.2), STONE, .3)
    blk((0, 0, 10.6), (W, D, 7), WHITE, .3); timbers(0, 0, W, D, 7.2, 14, 4, 3)
    roof(0, 0, W, D, 14, 8, 2.2, (SLATE, SLATE2), WHITE)
    door('+y', (0, D / 2, 0), 5, 7.2)
    p = (0, D / 2, 11.4); cyl(fpos('+y', p, 0, .3, 1.2), .5, .4, IRON, 10, (math.pi / 2, 0, 0), 0)
    fb('+y', p, 0, .4, -.6, .5, .4, 3.6, IRON, .1); fb('+y', p, 0, .4, .8, 2.2, .4, .4, IRON, .05)
    torus(fpos('+y', p, 0, .4, -2.2), 1.3, .25, IRON, (math.pi / 2, 0, 0)); blk(fpos('+y', p, 0, .4, -1.2), (2.8, .3, 2.2), WHITE, 0)
    for x in (-6.5, 6.5): banner('+y', (x, D / 2, 13.2), 2.2, 4)
    for x in (-9.5, 9.5): window('+y', (x, D / 2, 10.6), 2.2, 2.6)
    for x in (-9.5, 9.5): window('+y', (x, D / 2, 3.8), .9, 2.4, shut=False, frame=STONE2)
    for f in ('+x', '-x'): window(f, (W / 2 if f == '+x' else -W / 2, 0, 10.6), shut=False)
    for i in range(5): blk((-W / 2 - 1.6, -2 + i * 1, 3), (.25, .6, 6), PLANK, .05, rot=(.15, 0, 0))
    blk((-W / 2 - 1.6, 0, 4.6), (.4, 6, .4), TIMBER, .1)
    barrel(W / 2 + 2, -3); barrel(W / 2 + 1.8, -5.5); coil(W / 2 + 2, 2, 0); crate(W / 2 + 2, 5.5)
def CoastalBattery():
    round_tower(0, 0, 8, 6.4); cyl((0, 0, 6.8), 8.6, .8, STONE2, 24, bev=.2); ring_crenels(0, 0, 8.3, 7.2, 14, 1.6)
    cyl((0, 0, 7.5), 7.6, .4, PLANK, 20, bev=0)
    cannon(1, 3, 7.7, math.pi / 2); balls(-4, -2, 7.7)
    flag(-5, 4, 7.7, 7); door('+y', (0, 7.9, 0), 3, 4.6, frame=STONE2)
    banner('+y', (4, 7.4, 6), 1.8, 3); barrel(-3.6, 3.8, 7.7, .9, 2)
    blk((10, -3, .8), (2, 3, 1.6), STONE2, .4, wob=.1)
def FishingHarbor():
    deck(0, 3, 22, 8, 3); deck(-7, -6, 8, 10, 3)
    cx, cy = 5, -7; W, D = 10, 8
    blk((cx, cy, 4), (W, D, 8), PLANK, .3); timbers(cx, cy, W, D, 0, 8, 2, 2); roof(cx, cy, W, D, 8, 5, 1.6, (THATCH, THATCH2), PLANK, 5)
    door('+y', (cx, cy + D / 2, 0), 3, 5); window('+x', (cx + W / 2, cy, 5), 2, 2, shut=False)
    for x in (-8, -3):  # fish drying rack
        for e in (-1, 1): blk((x + e * 2, 4.5, 5.2), (.3, .3, 4.4), TIMBER, .05)
        blk((x, 4.5, 7.2), (4.4, .3, .3), WOOD, 0)
        for i in range(4): ball((x - 1.5 + i, 4.5, 6.3), .5, FISH, 1, (.5, .4, 1.6))
    blk((7, 5, 3.6), (5, 3, .25), NET, .05, wob=.1); barrel(9.5, 2, 3.3, .9, 2, FISH)
    k = len(ALL); blk((-2, 9.4, 1.4), (7, 2.8, 1.4), WOOD, .6); blk((-2, 9.4, 1.9), (6, 2, .6), DARK, .2); blk((-2, 9.4, 2.4), (5, .3, .3), PLANK, 0)
    blk((3, 9.4, 1.3), (.25, .25, 5), TIMBER, 0); blk((3.9, 9.4, 3), (1.8, .1, 2.6), CLOTHM, .02)
    flag(-10, -10.5, 3.3, 5); coil(-8, -2, 3.3)
def HarborChainPost():
    round_tower(0, 0, 4, 10); cyl((0, 0, 10.4), 4.6, .8, STONE2, 20, bev=.2); ring_crenels(0, 0, 4.3, 10.8, 8, 1.4)
    cyl((0, 1, 13.6), 1.2, 4.4, WOOD, 12, (0, math.pi / 2, 0), .1)
    for e in (-1, 1): blk((e * 2.6, 1, 12.6), (.6, .9, 3), TIMBER, .1); blk((e * 2.9, 1, 13.6), (.3, 2.4, .3), IRON, 0)
    for i in range(9): torus((0, 2 + i * .7, 13.2 - i * 1.4), .45, .14, IRON, (0, math.pi / 2 * (i % 2), math.pi / 2))
    blk((0, 0, 11.6), (1.6, 1.6, .8), IRON, .2); blk((0, -2.4, 12), (1.4, 1.4, 1), IRON, .2); blk((0, -2.4, 12.6), (1, 1, .3), GLOWM, .1)
    door('+y', (0, 3.9, 0), 2.6, 4.2, frame=STONE2); banner('+y', (0, 4.1, 9.6), 1.8, 3)
    flag(-2.6, -2.6, 11.2, 5)
def NavalResearch():
    W, D = 24, 15
    stones(-3, -1, W, D, 0, 3, 1); blk((-3, -1, 6), (W - .4, D - .4, 12), STONE, .4)
    roof(-3, -1, W, D, 12, 8, 2, (SLATE, SLATE2), STONE)
    round_tower(11, 3, 4, 18); cyl((11, 3, 18.4), 4.6, .8, STONE2, 20, bev=.2); ball((11, 3, 18.8), 3.9, GOLD, 2, (1, 1, .85))
    blk((11, 3, 21.2), (2, 1, 1.2), IRON, .2); cyl((11, 5.2, 22.4), .5, 5, IRON, 10, (-.9, 0, 0), .1, .7)
    door('+y', (-3, D / 2 - 1, 0), 4.2, 6.6, frame=STONE2)
    p = (-3, D / 2 - 1, 9.4); fcyl('+y', p, 0, .05, 0, 2.2, .3, STONE2); fcyl('+y', p, 0, .15, 0, 1.6, .3, GLOWM, 16)
    for i in range(4): fb('+y', p, 0, .4, 0, 3.2, .2, .2, TIMBER, 0, rot=i * math.pi / 4)
    for x in (-11.5, 4.5): window('+y', (x, D / 2 - 1, 6.4), 2.2, 2.8, frame=STONE2)
    window('+y', (11, 7, 11), 1.2, 2.2, shut=False, frame=STONE2)
    for e in (-1, 1): banner('+y', (-3 + e * 4.4, D / 2 - .9, 11), 1.8, 3.4)
    blk((-12, 11, 1.4), (.6, .6, 2.8), TIMBER, .1); ball((-12, 11, 4.4), 1.6, WATER, 2); torus((-12, 11, 4.4), 1.9, .12, GOLD, (.4, 0, 0))
    for i in range(3): ball((-14 + i * 1.6, 12.6, .6), .6, LEAF)
    k = len(ALL); blk((6, 11, 1.4), (5, 1.6, 1.2), WOOD, .5); blk((6, 11, 3.6), (.2, .2, 3.6), TIMBER, 0); blk((6.8, 11, 3.8), (1.4, .1, 2), WHITE, .02)
    crate(1, 11, 1.6); barrel(-6, 11.6, 0, .9, 2)
def Outpost():
    S = 26
    for side in range(4):
        for i in range(19):
            t = -S / 2 + (i + .5) * S / 19
            if side == 2 and abs(t) < 3: continue
            x, y = ((t, -S / 2), (S / 2, t), (t, S / 2), (-S / 2, t))[side]
            h = R.uniform(7.4, 8.4); cyl((x, y, h / 2), .7, h, WOOD, 8, bev=.08); cyl((x, y, h + .7), .72, 1.4, WOOD, 8, bev=0, r2=.05)
    for e in (-1, 1): blk((e * 3.4, S / 2, 5), (1.2, 1.2, 10), TIMBER, .2)
    blk((0, S / 2, 9.6), (8, 1.2, 1.2), TIMBER, .2); banner('+y', (0, S / 2 + .3, 9.4), 2.4, 3.6)
    for x in (-3, 3):
        for y in (-5, 1): blk((x - 3, y, 8), (.9, .9, 16), TIMBER, .2)
    blk((-3, -2, 15.6), (8.4, 8.4, 1), PLANK, .3)
    for e in (-1, 1): blk((-3, -2 + e * 4, 16.8), (8.4, .4, .4), WOOD, .1); blk((-3 + e * 4, -2, 16.8), (.4, 8.4, .4), WOOD, .1)
    for x in (-6.6, .6):
        for y in (-5.6, 1.6): blk((x, y, 18.8), (.6, .6, 5.6), TIMBER, .1)
    spire(-3, -2, 21.4, 6.4, 5, (SHINGLE, SHINGLE2), 3, 4); flag(-3, -2, 27.6, 4)
    for x, y in ((6, -7), (7, 4)):
        for e in (-1, 1): blk((x, y + e * 1.2, 2.1), (5, 2.8, .3), CLOTHM, .05, rot=(-e * .95, 0, 0))
        blk((x, y, 4.2), (5.2, .3, .3), TIMBER, 0)
    blk((3, 7.5, .4), (2.4, 2.4, .5), STONE2, .3); blk((3, 7.5, 1.1), (1, 1, 1.4), GLOWM, .2)
    logs(-8, 8, 5); barrel(9.5, 9.5); crate(-10, -9, 2)
def Bank():
    W, D = 20, 12
    stones(0, -1, W, D, 0, 2.6, 1); blk((0, -1, 6), (W - .4, D - .4, 12), WHITE, .3)
    roof(0, -1, W, D, 12, 6, 2, (SLATE, SLATE2), WHITE)
    blk((0, 6.6, .5), (W - 2, 3.4, 1), STONE2, .3); blk((0, 6.6, 1.15), (W - 3, 3, .3), STONE, .15)
    for x in (-7.2, -2.4, 2.4, 7.2): cyl((x, 7.2, 6.2), .8, 9.6, WHITE, 12, bev=.1); blk((x, 7.2, 1.6), (2, 2, .6), STONE, .2); blk((x, 7.2, 11.1), (2, 2, .6), STONE, .2)
    blk((0, 6.4, 11.8), (W - 1, 3.6, 1), WHITE, .3); gable(0, 6.4, 3.6, 12.3, 15.4, WHITE, W - 1)
    fcyl('+y', (0, 8.2, 13.4), 0, .1, 0, 1.2, .3, GOLD, 16)
    door('+y', (0, 5, 1.3), 4, 6.4, mat=IRON, frame=GOLD)
    for x in (-6.5, 6.5): window('+y', (x, 5, 6.4), 1.8, 3, shut=False, bars=True, frame=STONE2)
    for x, y in ((-11.5, 8), (11, 8.5), (11.8, 6)):
        for k in range(4): cyl((x + (k % 2) * .9, y, .2 + (k // 2) * .5 + .25 * (k % 2)), .45, .4, GOLD, 10, bev=.05)
    for x in (-12, 12):
        blk((x, 2, .9), (2.4, 1.6, 1.8), WOOD, .25); blk((x, 2, 2), (2.5, 1.7, .5), GOLD, .15); ball((x, 2.9, 1.2), .25, IRON)
    for x in (-3.6, 3.6): lantern(x, 9.6, 3.2); blk((x, 9.6, 1.6), (.3, .3, 2.6), IRON, 0)
    for e in (-1, 1): banner('+x' if e > 0 else '-x', (e * W / 2, -1, 10.4), 2.2, 4)
def Aviary():
    round_tower(0, -2, 4.6, 14); cyl((0, -2, 14.4), 5.4, .8, STONE2, 20, bev=.2)
    for i in range(16):
        a = 2 * math.pi * i / 16; blk((5 * math.cos(a), -2 + 5 * math.sin(a), 18.6), (.25, .25, 7.6), GOLD, 0, rot=(0, 0, a))
    for z in (16.6, 20.6): torus((0, -2, z), 5, .14, GOLD)
    ball((0, -2, 22.8), 5.2, GOLD, 2, (1, 1, .3)); blk((0, -2, 15.2), (.3, .3, 6), TIMBER, 0); blk((0, -2, 17.4), (6, .3, .3), TIMBER, 0)
    def bird(x, y, z, m):
        ball((x, y, z), .55, m, 1, (1.3, .8, .8)); ball((x + .6, y, z + .3), .35, m); blk((x + 1, y, z + .3), (.4, .15, .15), GOLD, 0)
        for e in (-1, 1): blk((x - .1, y + e * .55, z + .1), (.9, .5, .12), m, .05, rot=(e * .4, 0, 0))
    for x, y, z, m in ((-2.4, -2, 17.6, WHITE), (2.6, -2, 17.6, BURLAP), (0, -2, 15.6, TRED), (3.2, -6.8, 22, WHITE), (-5, 5, 9.4, BURLAP)): bird(x, y, z, m)
    door('+y', (0, 2.5, 0), 2.8, 4.6, frame=STONE2); window('+y', (0, 2.6, 9), 1.4, 2.2, shut=False, frame=STONE2)
    for x in (-6, 6):
        blk((x, 3, 4), (.4, .4, 8), TIMBER, .1); blk((x, 3, 8), (3, .4, .4), TIMBER, .05); blk((x, 3, 8.4), (1.8, 1.8, .8), HAY, .4)
    blk((-6, 8, .8), (3.4, 1.4, 1.2), WOOD, .3); blk((-6, 8, 1.4), (3, 1, .2), WHEAT, 0)
    banner('+y', (2.8, 3.2, 12.8), 1.6, 3); crate(7, 8, 1.6); sack(9, 6)
def Wall():
    L = 24
    blk((0, 0, 4.8), (L, 3, 9.6), STONE, .4)
    for e in (-1, 1):
        for i in range(9): blk((-L / 2 + 1.3 + i * (L - 2.6) / 8, e * 1.5, 1.2), (R.uniform(2.4, 3.1), 1.2, 2.4), STONE if i % 3 else STONE2, .45, wob=.05)
        for i in range(7):
            blk((-L / 2 + 1 + i * (L - 2) / 6, e * 1.3, 11), (1.9, 1.1, 2), STONE, .3, wob=.03)
    blk((0, 0, 9.9), (L + .4, 3.6, .7), STONE2, .25)
    for i in range(4): blk((R.uniform(-10, 10), 1.55, R.uniform(4, 8)), (R.uniform(1.4, 2.2), .4, R.uniform(.8, 1.2)), STONE2, .2)
    fb('+y', (0, 1.5, 9), 0, .1, 0, 1.6, .2, 3, CLOTHM, .05); blk((0, 1.8, 9.2), (2.4, .3, .3), TIMBER, .05)
def Gatehouse():
    for e in (-1, 1):
        x = e * 12.4
        stones(x, 0, 8.6, 11, 0, 2.6, 1); blk((x, 0, 9), (8.4, 10.8, 18), STONE, .4); crenels(x, 0, 8.4, 10.8, 18, 1.6, 1.6, 1.3)
        spire(x, 0, 20.4, 4.6, 7, tiers=3, n=4); flag(x, 0, 28.4, 3)
        banner('+y', (x, 5.4, 15.4), 2.6, 5); window('+y', (x, 5.4, 6), .9, 2.4, shut=False, frame=STONE2)
    blk((0, 0, 15.4), (16.4, 9, 6.8), STONE, .4); crenels(0, 0, 16.4, 9, 18.8, 1.5, 1.6, 1.3)
    fcyl('+y', (0, 4.5, 11.6), 0, .05, 0, 6.6, .3, STONE2, 24)
    for x in (-4, 0, 4): window('+y', (x, 4.5, 15.6), .9, 1.8, shut=False, frame=STONE2)
    for e in (-1, 1): blk((e * 7.9, 4.6, 6.4), (1.4, 1.2, 12.8), STONE2, .3)
    for x in (-5, 5): lantern(x, 5.4, 9)
def Well():
    cyl((0, 0, 1.4), 3.6, 2.8, STONE, 16, bev=.3); cyl((0, 0, 2.7), 2.8, .3, WATER, 16, bev=0)
    for i in range(10): a = 2 * math.pi * i / 10; blk((3.6 * math.cos(a), 3.6 * math.sin(a), 2.9), (1.2, 1.9, .7), STONE2, .25, rot=(0, 0, a), wob=.05)
    for e in (-1, 1): blk((e * 3.4, 0, 5.4), (.7, .7, 6), TIMBER, .15)
    cyl((0, 0, 6.6), .4, 7.4, WOOD, 10, (0, math.pi / 2, 0), .05); torus((0, 0, 6.6), .55, .2, ROPE, (0, math.pi / 2, 0))
    blk((4.2, 0, 6.6), (.3, .3, 1.4), TIMBER, 0)
    roof(0, 0, 7.4, 3.6, 8.2, 3, 1.2, (SHINGLE, SHINGLE2), None, 3)
    cyl((0, 0, 4.8), .06, 3.4, ROPE, 5, bev=0); cyl((0, 0, 3.4), .6, 1, WOOD, 10, bev=.08, r2=.5)
    bush(-4.6, 3.6, .7); bush(4.4, -3.8, .6)
def StableYard():
    blk((0, 0, .15), (30, 26, .3), SOIL, .1)
    fence(-15, -13, 15, -13, 7); fence(-15, -13, -15, 13, 6); fence(15, -13, 15, 13, 6); fence(-15, 13, -3, 13, 3); fence(3, 13, 15, 13, 3)
    for x in (-3, 3): blk((x, 13.4, 2.3), (.8, .24, .9), CLOTHM, .05)
    horse(-4, -3, .3, HORSE); horse(6, 4, 2.6, HORSE2)
    blk((-10, 9, .8), (5, 1.8, 1.6), WOOD, .3); blk((-10, 9, 1.55), (4.4, 1.2, .2), WATER, 0)
    hay(10, -9, 0, .2); hay(12, -6.6, 0, -.1); hay(11, -8, 1.8, .4); sack(-12, -10)
def TrainingYard():
    blk((0, 0, .15), (26, 26, .3), SOIL, .1)
    fence(-13, -13, 13, -13, 6); fence(-13, -13, -13, 13, 6); fence(13, -13, 13, 13, 6); fence(-13, 13, -3, 13, 3); fence(3, 13, 13, 13, 3)
    for x, y in ((-6, -4), (0, -6), (6, -4)): dummy(x, y)
    rack(-10, 4, 4); barrel(10, 8); barrel(11, 5.6)
    for e in (-1, 1): blk((8 + e * 1.2, -9, 2), (.4, .4, 4.2), TIMBER, .1, rot=(.25, 0, e * .1))
    for i, (r, m) in enumerate(((2, WHITE), (1.5, TRED), (1, WHITE), (.5, GOLD))): cyl((8, -8.8 - i * .12, 3.4), r, .3 + i * .1, m, 20, (math.pi / 2, 0, 0), .08)
    blk((3, 6, 1.6), (.3, .3, 3.2), IRON, 0, rot=(.2, .1, 0)); blk((3, 6, 2.6), (1.4, .3, .3), GOLD, 0)
    for x in (-3, 3): blk((x, 13.4, 2.3), (.8, .24, .9), CLOTHM, .05)
def SnareTrap():
    blk((0, 0, .2), (11, 11, .4), SOIL, .2)
    torus((0, 0, .6), 3, .3, ROPE)
    for i in range(6): a = 2 * math.pi * i / 6; blk((3.6 * math.cos(a), 3.6 * math.sin(a), .9), (.4, .4, 1.6), WOOD, .1, rot=(.3 * math.sin(a), -.3 * math.cos(a), 0))
    for _ in range(14): ball((R.uniform(-4.4, 4.4), R.uniform(-4.4, 4.4), .5), R.uniform(.5, .9), R.choice((LEAF, LEAF2, HAY)), 1, (1, 1, .35))
    blk((4, 3, .6), (.3, 3.4, .3), ROPE, 0, rot=(0, 0, .5))
def CaltropTrap():
    blk((0, 0, .2), (15, 15, .4), SOIL, .2)
    for _ in range(26):
        x, y = R.uniform(-6.6, 6.6), R.uniform(-6.6, 6.6)
        cyl((x, y, .9), .55, 1.1, IRON, 3, (R.uniform(-.4, .4), R.uniform(-.4, .4), R.uniform(0, 6)), 0, .04)
    for _ in range(6): ball((R.uniform(-6, 6), R.uniform(-6, 6), .5), R.uniform(.4, .8), STONE2, 1, (1, 1, .5))

BUILD += [('SiegeWorkshop', SiegeWorkshop), ('TrebuchetWorkshop', TrebuchetWorkshop), ('WizardTower', WizardTower), ('SpellFactory', SpellFactory),
          ('SkywardTower', SkywardTower), ('Dock', Dock), ('OceanDock', OceanDock), ('MarineBarracks', MarineBarracks), ('CoastalBattery', CoastalBattery),
          ('FishingHarbor', FishingHarbor), ('HarborChainPost', HarborChainPost), ('NavalResearch', NavalResearch), ('Outpost', Outpost), ('Bank', Bank),
          ('Aviary', Aviary), ('Wall', Wall), ('Gatehouse', Gatehouse), ('Well', Well), ('StableYard', StableYard), ('TrainingYard', TrainingYard),
          ('SnareTrap', SnareTrap), ('CaltropTrap', CaltropTrap)]

# build, bake, park ------------------------------------------------------------------------------------------
def join(objs, name, gz=False):
    for o in objs:
        bpy.context.view_layer.objects.active = o
        for md in list(o.modifiers): bpy.ops.object.modifier_apply(modifier=md.name)
        if gz:  # per-piece 0..1 height, so the painted gradient survives the join
            zs = [v.co.z for v in o.data.vertices]; lo, d = min(zs), max(max(zs) - min(zs), 1e-4)
            o.data.attributes.new('gz', 'FLOAT', 'POINT').data.foreach_set('value', [(z - lo) / d for z in zs])
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]; bpy.ops.object.join(); ob = bpy.context.object; ob.name = name
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    try: bpy.ops.object.shade_smooth_by_angle(angle=math.radians(35))
    except Exception: bpy.ops.object.shade_flat()
    return ob
def textured(name, img):
    m = bpy.data.materials.new(name); m.use_nodes = True; nt = m.node_tree
    t = nt.nodes.new('ShaderNodeTexImage'); t.image = img
    b = nt.nodes['Principled BSDF']; nt.links.new(t.outputs[0], b.inputs['Base Color']); b.inputs['Roughness'].default_value = .85
    return m

done = []
for i, (name, fn) in enumerate(BUILD):
    if ONLY and name not in ONLY: continue
    before = set(bpy.data.objects); CLOTH.clear(); GLOW.clear(); GLOWP.clear()
    fn()
    new = [o for o in bpy.data.objects if o not in before and o.type == 'MESH']
    body = [o for o in new if o not in CLOTH and o not in GLOW and o not in GLOWP]
    ob = join(body, 'Real_%s_Body' % name, True)
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=.006); bpy.ops.object.mode_set(mode='OBJECT')
    img = bake_tex(ob, os.path.join(HERE, 'tex', 'Styl_%s.png' % name), 1024, .5); img.name = 'Styl_%s' % name
    ob.data.materials.clear(); ob.data.materials.append(textured('M_%s' % name, img))
    parts = [ob]
    for lst, tag, mat in ((CLOTH, 'TeamCloth', CLOTHM), (GLOW, 'Glow', GLOWM), (GLOWP, 'GlowP', GLOWPM)):
        if lst: c = join(list(lst), '%s_%s' % (tag, name)); c.data.materials.clear(); c.data.materials.append(mat); parts.append(c)
    root = bpy.data.objects.new('Real_%s' % name, None); bpy.context.scene.collection.objects.link(root)
    for p in parts: p.parent = root
    j = len(done); root.location = (1000 + (j % 7) * 60, (j // 7) * 70, 0)  # parked far away so the next AO bake can't see it
    tris = [sum(len(f.vertices) - 2 for f in p.data.polygons) for p in parts]
    assert max(tris) < 20000, (name, tris)  # Roblox mesh limit
    print('BUILT', name, tris, 'tris')
    done.append(root)

bpy.ops.object.select_all(action='DESELECT')
for r in done:
    r.location.x -= 1000; r.select_set(True)
    for c in r.children: c.select_set(True)
bpy.ops.export_scene.gltf(filepath=os.path.join(HERE, 'StylBuildings.glb'), export_format='GLB', use_selection=True, export_yup=True)

# review sheet: team blue cloth, glowing windows, golden-hour sun from the front-left ----------------------------
sc = bpy.context.scene; sc.render.engine = 'BLENDER_EEVEE'
sc.render.resolution_x, sc.render.resolution_y = 2400, 1100 + 300 * max(0, (len(done) + 6) // 7 - 2); sc.view_settings.view_transform = 'Standard'
sc.world = bpy.data.worlds.new('W'); sc.world.use_nodes = True
sc.world.node_tree.nodes['Background'].inputs[0].default_value = (.55, .65, .8, 1); sc.world.node_tree.nodes['Background'].inputs[1].default_value = .9
CLOTHM.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = (.06, .2, .75, 1)
for gm, gc in ((GLOWM, rgb(255, 196, 96)), (GLOWPM, rgb(176, 110, 255))):
    g = gm.node_tree.nodes['Principled BSDF']; g.inputs['Emission Color'].default_value = (*gc, 1); g.inputs['Emission Strength'].default_value = 3
bpy.ops.mesh.primitive_plane_add(size=1000, location=(180, 30, -.05)); bpy.context.object.data.materials.append(flat_mat('grass', rgb(80, 150, 56)))
L = bpy.data.objects.new('Sun', bpy.data.lights.new('Sun', 'SUN')); sc.collection.objects.link(L)
L.data.energy = 4; L.data.color = (1, .9, .75); L.rotation_euler = (math.radians(-55), 0, math.radians(-35))
cam = bpy.data.objects.new('Cam', bpy.data.cameras.new('Cam')); sc.collection.objects.link(cam); sc.camera = cam
rows = (len(done) + 6) // 7
cam.data.type = 'ORTHO'; cam.data.ortho_scale = max(400, rows * 140); tgt = Vector((180, 35 * rows - 35, 8)); frm = tgt + Vector((0, 300, 230))
if len(done) == 1:  # close-up of a single building, from the front-right like the game camera
    cam.data.ortho_scale = 55; tgt = done[0].location + Vector((0, 0, 8)); frm = tgt + Vector((-140, 260, 230))
cam.location = frm; cam.rotation_euler = (tgt - frm).to_track_quat('-Z', 'Y').to_euler()
sc.render.filepath = os.path.join(HERE, 'styl_sheet.png'); bpy.ops.render.render(write_still=True)
print('DONE', len(done))

# Studio import (14 Dec 2026): Import Queue folder button -> StylBuildings.glb, defaults (upload on). Then move each
# Real_ model from workspace.Scene into ServerStorage.RTSArtistLibrary98: mesh under "Real_X_Body" -> Body, under
# "TeamCloth_X" -> TeamCloth, under "Glow_X" -> Glow (Material Neon, Color 255,196,110, no shadow); MeshPart Color
# white; turn each model 180 degrees about Y so doors face like StudVoxel_. RTSArchitecture98 picks Real_<X> first.
# Batch 2 (14 Dec 2026): same import; meshes under "GlowP_X" -> GlowP (Neon, Color 176,110,255, no shadow).
# Overlay/native kinds (Wall, Gatehouse, Well, yards, traps, Aviary, Bank, NavalResearch, Outpost) reach Real_<X> via studOverlay189.
