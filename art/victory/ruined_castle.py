# Victory stage backdrop: the losing side's castle, broken and burning at dusk, rendered in Blender (stud-voxel brick
# pipeline, bld.Grid) as one wide image the victory screen shows behind the commanders' avatars.
# Run: blender -b --factory-startup --python art/victory/ruined_castle.py -- red|blue
# Out: art/victory/out/<team>.png (2048x1152) + camera.json (studs, Roblox axes: the screen's ViewportFrame uses the
# same camera so avatars stand on the painted podium).
import os, sys, json, math
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.expanduser('~/.claude/skills/lihfolk-stud-voxel/scripts'))
from bld import Grid, hx

argv = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
TEAMNAME = 'blue' if 'blue' in argv else 'red'
TEAM, TEAMD = {'red': ('c43a3a', '7e2222'), 'blue': ('3a6fd8', '23427e')}[TEAMNAME]
STONE, STONED, STONEL = '8a8f99', '565a63', 'b0b5be'
CHAR, CHARL, WOODD, IRON = '2a2624', '45403c', '5a341b', '3a3d45'
GLOW = {2: hx('ff5a14'), 3: hx('ffc04a')}
F = 3
rng = np.random.default_rng(7)
g = Grid(56, 70, 44, R=F)
fires = []


def fire(cx, cy, cz, h, w, seed=0.0):
    """stepped voxel flame: orange shell, yellow heart, licking tongues (fine bricks)."""
    for i in range(h):
        t = i / h
        r = max(1, round(w * (1 - t) ** .85 + math.sin(i * 1.3 + seed) * .9))
        dx = round(math.sin(i * .45 + seed) * 2.2 * t)
        g.fbox(cx + dx - r, cx + dx + r, cy + i, cy + i + 1, cz - r, cz + r, '000000', k=2)
        if t < .62 and r > 2:
            g.fbox(cx + dx - r + 2, cx + dx + r - 2, cy + i, cy + i + 1, cz - r - 1, cz + r - 1, '000000', k=3)
    for j in range(3):
        a = seed + j * 2.1; tx = cx + round(math.cos(a) * w * .6); tz = cz + round(math.sin(a) * w * .4)
        th = int(h * (.45 + .2 * j / 3))
        for i in range(th):
            g.fbox(tx, tx + 1 + (i < th // 2), cy + h // 3 + i, cy + h // 3 + i + 1, tz, tz + 1, '000000', k=2)
    fires.append((cx, cy + h * .35, cz, h, w))


def smoke(cx, cy, cz, n, seed):
    for j in range(n):
        t = j / max(n - 1, 1); r = 6 + j * 2.6
        shade = hx('3a383e') * (1 - t) + hx('7a7882') * t
        g.blob(cx + j * j * .55 + math.sin(j + seed) * 2, cy + j * 11, cz + math.cos(j * 1.7 + seed) * 3, r, r * .8, r * .9,
               shade, lumpy=.32, seed=seed + j)


# plinth
g.box(-22, 22, 0, 1, -19, 19, STONED, pat='stone')
g.box(-21, 21, 1, 2, -17, 17, STONE, pat='stone')
# front curtain wall + crenels + gate arch
g.box(-14, 14, 2, 13, -13, -10, STONE, pat='stone')
for x in range(-14, 14, 2): g.box(x, x + 1, 13, 15, -13, -12, STONE, pat='stone')
g.box(-14, 14, 12, 13, -14, -13, STONEL, pat='stone')
for y in range(6, 33):
    hw = 9 if y < 24 else int(max(0, 81 - (y - 24) ** 2 * 1.1) ** .5)
    if hw: g.fcut(-hw, hw, y, y + 1, -40, -29)
g.fbox(-9, 9, 6, 33, -30, -29, CHAR)
for y in range(6, 36):
    hw = 12 if y < 24 else int(max(0, 144 - (y - 24) ** 2 * 1.0) ** .5)
    hi = 9 if y < 24 else int(max(0, 81 - (y - 24) ** 2 * 1.1) ** .5)
    if hw > hi:
        c = hx(STONEL) * (.75 if y % 4 == 0 else 1)
        g.fbox(-hw, -hi, y, y + 1, -40, -39, c); g.fbox(hi, hw, y, y + 1, -40, -39, c)
for x in range(-9, 9, 3): g.fbox(x, x + 1, 26, 33, -36, -35, IRON)
for x in (-7, -1, 5): g.fbox(x, x + 2, 6, 8, -44, -40, WOODD)
fire(0, 6, -33, 20, 7, 1.0)
# side walls
for s in (-1, 1):
    g.box(min(s * 14, s * 20), max(s * 14, s * 20), 2, 12, -9, 9, STONE, pat='stone')
    for z in range(-9, 9, 2): g.box(min(s * 19, s * 20), max(s * 19, s * 20), 12, 14, z, z + 1, STONE, pat='stone')
# front towers: left stands, right is broken and burning
g.box(-21, -14, 2, 25, -16, -9, STONE, pat='stone')
g.box(-22, -13, 24, 25, -17, -8, STONEL, pat='stone')
for i, x in enumerate(range(-22, -13)):
    if i % 2 == 0:
        for z in (-17, -9): g.box(x, x + 1, 25, 27, z, z + 1, STONE, pat='stone')
g.box(14, 21, 2, 16, -16, -9, STONE, pat='stone')
for (x0, x1, z0, z1, top) in ((14, 16, -16, -13, 19), (16, 18, -16, -14, 18), (19, 21, -12, -9, 20), (14, 15, -11, -9, 17), (18, 21, -16, -15, 17)):
    g.box(x0, x1, 16, top, z0, z1, STONE, pat='stone')
g.box(14, 21, 15, 16, -16, -9, CHAR)
fire(52, 48, -38, 34, 9, 2.3)
for (bx, by, bz, r) in ((60, 6, -56, 9), (44, 5, -54, 7), (68, 4, -46, 6), (52, 7, -50, 5)):
    g.blob(bx, by, bz, r, r * .7, r * .8, STONED, lumpy=.35, seed=bx)
# keep
g.box(-9, 9, 2, 31, -4, 10, STONE, pat='stone')
g.box(-10, 10, 30, 31, -5, 11, STONEL, pat='stone')
for x in range(-10, 10, 2):
    for z in (-5, 10): g.box(x, x + 1, 31, 33, z, z + 1, STONE, pat='stone')
for z in range(-5, 11, 2):
    for x in (-10, 9): g.box(x, x + 1, 31, 33, z, z + 1, STONE, pat='stone')
for row, y in enumerate((48, 72)):
    for x in (-18, -3, 12):
        g.window(x, x + 6, y, y + 9, -12, STONEL, glow=2)
        if (x + row) % 2 == 0: g.fbox(x - 1, x + 7, y + 10, y + 16, -13, -12, CHAR)
g.box(-9, 9, 31, 32, -4, 10, CHAR)
fire(0, 96, 9, 46, 15, .4)
fire(-18, 96, -6, 22, 6, 3.1)
# back towers: left keeps its team cone roof, right roof burnt away
for s in (-1, 1):
    x0, x1 = (-21, -15) if s < 0 else (15, 21)
    g.box(x0, x1, 2, 28, 9, 15, STONE, pat='stone')
    g.box(x0 - 1, x1 + 1, 27, 28, 8, 16, STONEL, pat='stone')
cxr, czr = -54, 36
g.fshape(lambda x, y, z: ((y - 84) / 30 >= 0) & ((y - 84) / 30 < 1) & (np.hypot(x - cxr, z - czr) < 13 * (1 - (y - 84) / 30)),
         lambda x, y, z: np.clip(hx(TEAM)[None] * np.where(((y.astype(int) // 3) % 2) == 0, 1.0, .82)[:, None], 0, 1))
g.fbox(cxr - 1, cxr + 1, 114, 124, czr - 1, czr + 1, IRON)
g.fbox(cxr + 1, cxr + 10, 118, 123, czr, czr + 1, TEAM)
g.box(15, 21, 28, 29, 9, 15, CHAR)
for (x, z) in ((45, 27), (60, 30), (48, 42)): g.fbox(x, x + 2, 84, 90, z, z + 2, CHARL)
fire(54, 84, 36, 30, 8, 5.2)
# banners
for (x, top, ln, burnt) in ((-24, 84, 30, False), (18, 84, 16, True)):
    g.fbox(x, x + 7, top - ln, top, -14, -13, TEAM)
    g.fbox(x, x + 7, top - ln - 1, top - ln, -14, -13, CHAR if burnt else TEAMD)
    g.fbox(x - 1, x + 8, top, top + 1, -15, -13, IRON)
for x in (-30, 22):
    g.fbox(x, x + 8, 20, 34, -41, -40, TEAM); g.fbox(x, x + 8, 19, 20, -41, -40, TEAMD)
fire(-22, 37, -37, 12, 4, 4.4)
smoke(4, 142, 12, 5, .3)
smoke(56, 82, -38, 6, 1.9)
smoke(58, 117, 36, 4, 3.7)
for _ in range(70):
    f = fires[rng.integers(len(fires))]
    x = int(f[0] + rng.normal(0, 10)); y = int(f[1] + f[3] * .6 + rng.uniform(0, 40)); z = int(f[2] + rng.normal(0, 8))
    if y < 200: g.fbox(x, x + 1, y, y + 1, z, z + 1, '000000', k=3)

ID = 'RuinedCastle' + TEAMNAME.capitalize()
S = 2.5 / F
g.export(ID, HERE, glow=GLOW)            # builds the mesh, then re-imports it into a fresh session (no render)

# ---------------- scene: dusk field, fireworks, winners' podium, camera matched to the game ----------------
import bpy
from mathutils import Vector
sc = bpy.context.scene
def lin(c): c = np.asarray(c, float); return tuple(np.where(c > .04045, ((c + .055) / 1.055) ** 2.4, c / 12.92))
def emat(name, rgb, strength):
    m = bpy.data.materials.new(name); m.use_nodes = True; b = m.node_tree.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value = (*lin(rgb), 1); b.inputs['Emission Color'].default_value = (*lin(rgb), 1)
    b.inputs['Emission Strength'].default_value = strength; return m
def smat(name, rgb, rough=.85):
    m = bpy.data.materials.new(name); m.use_nodes = True; b = m.node_tree.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value = (*lin(rgb), 1); b.inputs['Roughness'].default_value = rough; return m
def cube(name, loc, size, mat):
    me = bpy.data.meshes.new(name); s = np.array(size) / 2
    v = [(-1, -1, -1), (1, -1, -1), (1, 1, -1), (-1, 1, -1), (-1, -1, 1), (1, -1, 1), (1, 1, 1), (-1, 1, 1)]
    me.from_pydata([tuple(np.array(p) * s) for p in v], [], [(0, 1, 2, 3), (4, 7, 6, 5), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)])
    me.materials.append(mat); o = bpy.data.objects.new(name, me); o.location = loc; sc.collection.objects.link(o); return o

# castle materials: vertex colour x stud texture; glow pieces burn bright
for o in [o for o in sc.objects if o.type == 'MESH']:
    for slot in o.material_slots:
        m = slot.material
        if not m: continue
        nt = m.node_tree; b = nt.nodes.get('Principled BSDF')
        if not b: continue
        if 'Glow' in m.name:
            c = (*lin(GLOW[3] if '3' in m.name else GLOW[2]), 1)              # importer can drop the colour: set it by kind
            b.inputs['Base Color'].default_value = c; b.inputs['Emission Color'].default_value = c
            b.inputs['Emission Strength'].default_value = 2.0
        else:
            ca = nt.nodes.new('ShaderNodeVertexColor'); ca.layer_name = o.data.color_attributes[0].name if o.data.color_attributes else ''
            tex = next((n for n in nt.nodes if n.type == 'TEX_IMAGE'), None)
            mix = nt.nodes.new('ShaderNodeMix'); mix.data_type = 'RGBA'; mix.blend_type = 'MULTIPLY'; mix.inputs['Factor'].default_value = 1
            nt.links.new(ca.outputs['Color'], mix.inputs['A'])
            if tex: nt.links.new(tex.outputs['Color'], mix.inputs['B'])
            nt.links.new(mix.outputs['Result'], b.inputs['Base Color']); b.inputs['Roughness'].default_value = .8

# ground: grass field broken into tinted voxel tiles (stud look from a distance), dirt path to the gate
grass = [smat('G%d' % i, hx(h)) for i, h in enumerate(('4f7a3a', '5a8a44', '4a7236', '557f3e'))]
dirt = smat('Dirt', hx('7a6450'))
for i in range(-14, 15):
    for j in range(-26, 6):
        x, y = i * 20, j * 20
        path = abs(x) < 14 and -260 < y < -40
        cube('T', (x, y, -.5 + rng.uniform(-.25, .25)), (20, 20, 1), dirt if path else grass[rng.integers(4)])
for (x, y, r, h) in ((-300, 260, 120, 40), (40, 330, 170, 55), (330, 240, 110, 35), (-160, 380, 160, 60)):   # far hills
    hill = bpy.data.objects.new('Hill', bpy.data.meshes.new('Hill')); sc.collection.objects.link(hill)
    import bmesh
    bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=24, v_segments=12, radius=1); bm.to_mesh(hill.data); bm.free()
    hill.scale = (r, r * .6, h); hill.location = (x, y, -h * .35); hill.data.materials.append(smat('HillM', hx('3e6a34')))
# pines and rocks from the voxel library around the field
LIB = os.path.expanduser('~/.claude/skills/lihfolk-stud-voxel/examples/brick')
for (f, spots) in (('out_Pine/Pine_rig.glb', ((-120, -60), (-150, 10), (130, -40), (165, 30), (-95, 60), (110, 80), (-185, -110), (190, -120))),
                   ('out_Rocks/Rocks_rig.glb', ((-60, -120), (75, -150), (-140, -170))),
                   ('out_Bush/Bush_rig.glb', ((-44, -190), (62, -165), (-80, -150), (90, -120)))):
    for (x, y) in spots:
        before = set(sc.objects)
        bpy.ops.import_scene.gltf(filepath=os.path.join(LIB, f))
        new = [o for o in sc.objects if o not in before]
        for o in new:
            if o.parent is None: o.location = (x, y, 0); o.rotation_euler[2] = rng.uniform(0, 6.28); o.scale = (1.4,) * 3
        for o in new:
            if o.type != 'MESH': continue
            for slot in o.material_slots:
                m = slot.material; b = m.node_tree.nodes.get('Principled BSDF') if m and m.node_tree else None
                if b and 'Glow' not in m.name and not any(n.type == 'VERTEX_COLOR' for n in m.node_tree.nodes):
                    ca = m.node_tree.nodes.new('ShaderNodeVertexColor'); ca.layer_name = o.data.color_attributes[0].name if o.data.color_attributes else ''
                    tex = next((n for n in m.node_tree.nodes if n.type == 'TEX_IMAGE'), None)
                    mix = m.node_tree.nodes.new('ShaderNodeMix'); mix.data_type = 'RGBA'; mix.blend_type = 'MULTIPLY'; mix.inputs['Factor'].default_value = 1
                    m.node_tree.links.new(ca.outputs['Color'], mix.inputs['A'])
                    if tex: m.node_tree.links.new(tex.outputs['Color'], mix.inputs['B'])
                    m.node_tree.links.new(mix.outputs['Result'], b.inputs['Base Color'])

# winners' podium (stone, gold trim) where the avatars stand; Roblox camera below matches this spot
PODIUM = (-7.0, -196.0)
PS, PT, GOLDM = smat('PodS', hx('8a8f99')), smat('PodT', hx('b0b5be')), smat('Gold', hx('f2b630'), .35)
cube('Pod', (PODIUM[0], PODIUM[1], .5), (8.4, 7.0, 1.0), PS)
cube('Pod2', (PODIUM[0], PODIUM[1] + .4, 1.25), (6.6, 5.4, .5), PT)
for z, w_ in ((1.0, 8.5), (1.5, 6.7)): cube('PodTrim', (PODIUM[0], PODIUM[1] - (3.5 if w_ > 8 else 2.3), z), (w_, .14, .18), GOLDM)
cube('Carpet', (PODIUM[0], PODIUM[1] - 9, .06), (3.2, 12, .12), smat('Carpet', hx('9c2a2a')))
for s_ in (-1, 1):                                   # torches on posts either side of the dais
    tx = PODIUM[0] + s_ * 5.2
    cube('Post', (tx, PODIUM[1] - 3.2, 1.8), (.5, .5, 3.6), smat('PostW', hx('5a341b')))
    cube('Cup', (tx, PODIUM[1] - 3.2, 3.75), (1.0, 1.0, .35), smat('Iron', hx('3a3d45')))
    for k, (sz, col) in enumerate(((.8, 'ff7a1a'), (.55, 'ffb347'), (.3, 'ffd98a'))):
        cube('Flame', (tx, PODIUM[1] - 3.2, 4.15 + k * .42), (sz, sz, .5), emat('TF' + col, hx(col), 3))
    T = bpy.data.objects.new('TorchL', bpy.data.lights.new('TorchL', 'POINT')); sc.collection.objects.link(T)
    T.data.energy = 900; T.data.color = lin(hx('ff9a40')); T.location = (tx, PODIUM[1] - 4, 4.6)
# fireworks: shells of small glowing cubes high in the dusk sky
for (x, z, y, r, col) in ((-95, 175, 120, 22, 'ffd36b'), (105, 195, 140, 26, 'ff6fd0'), (20, 230, 200, 18, '7ce8ff'), (-30, 150, 60, 14, 'fff2c4'), (150, 140, 90, 16, 'ffd36b')):
    mat = emat('FW' + col, hx(col), 3.2)
    for _ in range(140):
        d = rng.normal(size=3); d /= np.linalg.norm(d); rr = r * rng.uniform(.75, 1.0)
        p = Vector((x, y, z)) + Vector(d) * rr
        cube('Spark', tuple(p), (1.1, 1.1, 1.1), mat)
        for k in range(1, 4):                     # short tail toward the centre
            cube('Tail', tuple(Vector((x, y, z)) + Vector(d) * rr * (1 - k * .07)), (.7, .7, .7), mat)
# lights: low sun behind-left (warm rim), cool fill, fire point lights, the winner's spotlight
sun = bpy.data.objects.new('Sun', bpy.data.lights.new('Sun', 'SUN')); sc.collection.objects.link(sun)
sun.data.energy = 3.6; sun.data.color = lin(hx('ffb070')); sun.rotation_euler = (math.radians(76), 0, math.radians(-32))
fill = bpy.data.objects.new('Fill', bpy.data.lights.new('Fill', 'SUN')); sc.collection.objects.link(fill)
fill.data.energy = .7; fill.data.color = lin(hx('8fa6ff')); fill.rotation_euler = (math.radians(60), 0, math.radians(40))
for f in fires:
    L = bpy.data.objects.new('FireL', bpy.data.lights.new('FireL', 'POINT')); sc.collection.objects.link(L)
    L.data.energy = 22000 * f[3] / 30; L.data.color = lin(hx('ff7a2a')); L.data.shadow_soft_size = 3
    L.location = (f[0] * S, f[2] * S - 6, f[1] * S)
spot = bpy.data.objects.new('Spot', bpy.data.lights.new('Spot', 'SPOT')); sc.collection.objects.link(spot)
spot.data.energy = 26000; spot.data.color = lin(hx('fff1c8')); spot.data.spot_size = math.radians(16); spot.data.spot_blend = .35
spot.location = (PODIUM[0] - 4, PODIUM[1] - 14, 46); spot.rotation_euler = (Vector((PODIUM[0], PODIUM[1], 0)) - spot.location).to_track_quat('-Z', 'Y').to_euler()

# sky: dusk gradient (camera rays only), dim warm world light
w = bpy.data.worlds.new('Dusk'); sc.world = w; w.use_nodes = True; nt = w.node_tree
for n in list(nt.nodes): nt.nodes.remove(n)
out = nt.nodes.new('ShaderNodeOutputWorld'); tc = nt.nodes.new('ShaderNodeTexCoord'); sep = nt.nodes.new('ShaderNodeSeparateXYZ')
ramp = nt.nodes.new('ShaderNodeValToRGB'); cr = ramp.color_ramp
stops = ((0.0, 'ffb26b'), (.28, 'f08a5c'), (.5, 'a35a78'), (.75, '3c3a72'), (1.0, '161b3a'))
for i, (p, h) in enumerate(stops):
    e = cr.elements[i] if i < 2 else cr.elements.new(p); e.position = p; e.color = (*lin(hx(h)), 1)
mp = nt.nodes.new('ShaderNodeMapRange'); mp.inputs['From Min'].default_value = 0; mp.inputs['From Max'].default_value = .55
bg = nt.nodes.new('ShaderNodeBackground'); bg2 = nt.nodes.new('ShaderNodeBackground'); bg2.inputs['Color'].default_value = (*lin(hx('5a5470')), 1); bg2.inputs['Strength'].default_value = .6
lp = nt.nodes.new('ShaderNodeLightPath'); mix = nt.nodes.new('ShaderNodeMixShader')
nt.links.new(tc.outputs['Generated'], sep.inputs[0]); nt.links.new(sep.outputs['Z'], mp.inputs['Value'])
nt.links.new(mp.outputs['Result'], ramp.inputs['Fac']); nt.links.new(ramp.outputs['Color'], bg.inputs['Color'])
nt.links.new(lp.outputs['Is Camera Ray'], mix.inputs['Fac']); nt.links.new(bg2.outputs[0], mix.inputs[1]); nt.links.new(bg.outputs[0], mix.inputs[2])
nt.links.new(mix.outputs[0], out.inputs['Surface'])

# camera: same numbers as the game's ViewportFrame (Roblox axes: x = x, y = blender z, z = -blender y)
CAM, LOOK, FOV = (0.0, -228.0, 7.0), (0.0, 0.0, 30.0), 50.0
cam = bpy.data.objects.new('Cam', bpy.data.cameras.new('Cam')); sc.collection.objects.link(cam); sc.camera = cam
cam.location = CAM; cam.rotation_euler = (Vector(LOOK) - Vector(CAM)).to_track_quat('-Z', 'Y').to_euler()
cam.data.sensor_fit = 'VERTICAL'; cam.data.angle_y = math.radians(FOV); cam.data.clip_end = 3000
sc.render.engine = 'BLENDER_EEVEE' if 'BLENDER_EEVEE' in bpy.types.RenderSettings.bl_rna.properties['engine'].enum_items.keys() else 'BLENDER_EEVEE_NEXT'
sc.render.resolution_x, sc.render.resolution_y = 2048, 1152
sc.view_settings.view_transform = 'Standard'   # AgX turns fire and fireworks white
try: sc.eevee.use_shadows = True; sc.eevee.use_raytracing = True
except Exception: pass
os.makedirs(os.path.join(HERE, 'out'), exist_ok=True)
sc.render.filepath = os.path.join(HERE, 'out', TEAMNAME + '_raw.png'); bpy.ops.render.render(write_still=True)
json.dump(dict(pos=[CAM[0], CAM[2], -CAM[1]], look=[LOOK[0], LOOK[2], -LOOK[1]], fov=FOV, podium=[PODIUM[0], 1.5, -PODIUM[1]]),
          open(os.path.join(HERE, 'out', 'camera.json'), 'w'))
print('VICTORY_OK', TEAMNAME, sc.render.filepath)
