# Multiplayer screen battle-size cards: stud-voxel knights in team colours facing off on a turf plate.
# Run: blender -b --factory-startup --python art/modecards/modecards.py -- 1v1|2v2|3v3|FFA
# Out: art/modecards/out/<card>.png (640x400, transparent background), uploaded and used by RTSHomeScreen83.
import os, sys, math
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.expanduser('~/.claude/skills/lihfolk-stud-voxel/scripts'))
from bld import Grid

argv = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
CARD = next((a for a in argv if a in ('1v1', '2v2', '3v3', 'FFA')), '1v1')
TEAMS = [('3a6fd8', '23427e'), ('c43a3a', '7e2222'), ('4f9a3e', '2f6226'), ('e0b43a', '9a7420'), ('8a52c4', '553080'), ('e07a2a', '9a4c14')]
SKIN, STEEL, STEELD, LEATHER, GOLD, BOOT = 'f2c49a', 'b6bcc6', '6e737c', '5a341b', 'f2b630', '2e2a28'
GRASS, GRASSL, DIRT, DIRTD = '5a8a44', '6c9c4e', '7a5a3c', '5a4028'

PLATE = {'1v1': (20, 8), '2v2': (28, 12), '3v3': (31, 14), 'FFA': (27, 15)}[CARD]   # half sizes in fine bricks
PW, PD = PLATE
g = Grid((2 * PW + 6) // 3 + 2, 10, (2 * PD + 6) // 3 + 2, R=3)
H0 = 3                                                              # knights stand on the plate top

# turf plate: grass top, lighter patches, dirt sides
g.fbox(-PW, PW, 0, H0 - 1, -PD, PD, DIRT)
g.fbox(-PW, PW, 0, 1, -PD, PD, DIRTD)
g.fbox(-PW, PW, H0 - 1, H0, -PD, PD, GRASS)
rng = np.random.default_rng(3)
for _ in range(PW * PD // 40):
    x, z = int(rng.integers(-PW, PW - 3)), int(rng.integers(-PD, PD - 3))
    g.fbox(x, x + int(rng.integers(2, 5)), H0 - 1, H0, z, z + int(rng.integers(2, 4)), GRASSL)


def knight(cx, cz, team, face):
    """face: '+x', '-x' or '-z' (towards camera). Local coords: l = right, f = forward."""
    col, dark = TEAMS[team]
    pale = GOLD if team == 3 else 'f4ecd8'

    def box(l0, l1, y0, y1, f0, f1, c):
        if face == '+x': g.fbox(cx + f0, cx + f1, H0 + y0, H0 + y1, cz - l1, cz - l0, c)
        elif face == '-x': g.fbox(cx - f1, cx - f0, H0 + y0, H0 + y1, cz + l0, cz + l1, c)
        else: g.fbox(cx + l0, cx + l1, H0 + y0, H0 + y1, cz - f1, cz - f0, c)
    box(-3, -1, 0, 2, -1, 2, BOOT); box(1, 3, 0, 2, -1, 2, BOOT)               # boots
    box(-3, -1, 2, 5, -1, 1, STEELD); box(1, 3, 2, 5, -1, 1, STEELD)           # legs
    box(-3, 3, 5, 11, -2, 2, col)                                              # surcoat
    box(-3, 3, 5, 6, -2, 2, LEATHER); box(-1, 1, 5, 6, 1, 2, GOLD)             # belt + buckle
    box(-1, 1, 7, 10, 1, 2, pale); box(-2, 2, 8, 9, 1, 2, pale)                # chest cross
    box(-5, -3, 6, 11, -1, 1, dark); box(3, 5, 6, 11, -1, 1, dark)             # arms
    box(-4, 4, 10, 11, -2, 2, STEEL)                                           # pauldrons
    box(-2, 2, 11, 15, -2, 2, SKIN)                                            # head
    box(-3, 3, 15, 17, -3, 3, STEEL); box(-3, 3, 11, 15, -3, -1, STEEL)        # helm crown (brim) + back
    box(-3, -2, 11, 15, -1, 2, STEEL); box(2, 3, 11, 15, -1, 2, STEEL)         # cheek guards
    box(-2, -1, 13, 14, 2, 3, '1c1a1a'); box(1, 2, 13, 14, 2, 3, '1c1a1a')     # eyes
    box(-1, 1, 17, 19, -1, 1, col)                                             # plume
    box(3, 6, 8, 9, 0, 3, GOLD)                                                # sword cross-guard
    box(4, 5, 6, 8, 1, 2, LEATHER)                                             # grip
    box(4, 5, 9, 21, 1, 2, STEEL); box(4, 5, 20, 21, 1, 2, 'e4e8ee')           # blade
    box(-9, -3, 3, 11, 1, 2, col); box(-9, -3, 3, 4, 1, 2, dark)               # shield on the left arm
    box(-7, -5, 4, 11, 2, 3, pale); box(-9, -3, 7, 8, 2, 3, pale)              # shield cross


if CARD == 'FFA':
    for i, (x, z) in enumerate(((-16, 8), (0, 8), (16, 8), (-17, -6), (0, -6), (17, -6))):
        knight(x, z, i, '-z')
else:
    n = int(CARD[0])
    rows = {1: [(10, 0)], 2: [(10, -5), (17, 5)], 3: [(10, -7), (12, 7), (21, 0)]}[n]
    for side, sign in ((0, -1), (1, 1)):
        for (d, z) in rows: knight(sign * d, z, side, '-z')

ID = 'ModeCard' + CARD
g.export(ID, HERE)                      # builds the mesh, re-imports it into a fresh session

import bpy
from mathutils import Vector
sc = bpy.context.scene
def lin(c): c = np.asarray(c, float); return tuple(np.where(c > .04045, ((c + .055) / 1.055) ** 2.4, c / 12.92))
def hx(h): return np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)])
for o in [o for o in sc.objects if o.type == 'MESH']:
    for slot in o.material_slots:
        m = slot.material
        if not m or not m.node_tree: continue
        nt = m.node_tree; b = nt.nodes.get('Principled BSDF')
        if not b: continue
        ca = nt.nodes.new('ShaderNodeVertexColor'); ca.layer_name = o.data.color_attributes[0].name if o.data.color_attributes else ''
        tex = next((n for n in nt.nodes if n.type == 'TEX_IMAGE'), None)
        mix = nt.nodes.new('ShaderNodeMix'); mix.data_type = 'RGBA'; mix.blend_type = 'MULTIPLY'; mix.inputs['Factor'].default_value = 1
        nt.links.new(ca.outputs['Color'], mix.inputs['A'])
        if tex: nt.links.new(tex.outputs['Color'], mix.inputs['B'])
        nt.links.new(mix.outputs['Result'], b.inputs['Base Color']); b.inputs['Roughness'].default_value = .8
pts = [o.matrix_world @ Vector(c) for o in sc.objects if o.type == 'MESH' for c in o.bound_box]
mid = sum(pts, Vector()) / len(pts)
# lights: warm key from front-left above, cool fill right, rim from behind
for (nm, e, c, rot) in (('Key', 3.4, 'fff1d6', (52, 0, -35)), ('Fill', 1.1, 'a8b8ff', (60, 0, 50)), ('Rim', 1.6, 'ffe0b0', (120, 0, 170))):
    L = bpy.data.objects.new(nm, bpy.data.lights.new(nm, 'SUN')); sc.collection.objects.link(L)
    L.data.energy = e; L.data.color = lin(hx(c)); L.rotation_euler = tuple(math.radians(v) for v in rot)
w = bpy.data.worlds.new('W'); sc.world = w; w.use_nodes = True
bgn = next(n for n in w.node_tree.nodes if n.type == 'BACKGROUND')
bgn.inputs['Color'].default_value = (*lin(hx('8090a8')), 1); bgn.inputs['Strength'].default_value = .55
# camera: orthographic 3/4 from the front, raised 34 degrees, fitted to the model
cam = bpy.data.objects.new('Cam', bpy.data.cameras.new('Cam')); sc.collection.objects.link(cam); sc.camera = cam
pitch, yaw = math.radians(28), math.radians(-12)
d = Vector((math.sin(yaw) * math.cos(pitch), -math.cos(yaw) * math.cos(pitch), math.sin(pitch)))
cam.location = mid + d * 400; cam.rotation_euler = (-d).to_track_quat('-Z', 'Y').to_euler()
cam.data.type = 'ORTHO'; cam.data.clip_end = 2000
RX, RY = 640, 400
sc.render.resolution_x, sc.render.resolution_y = RX, RY
bpy.context.view_layer.update()
inv = cam.matrix_world.inverted(); cps = [inv @ p for p in pts]
xs, ys = [p.x for p in cps], [p.y for p in cps]
cam.location = cam.matrix_world @ Vector(((max(xs) + min(xs)) / 2, (max(ys) + min(ys)) / 2, 0))
cam.data.ortho_scale = max(max(xs) - min(xs), (max(ys) - min(ys)) * RX / RY) * 1.06
sc.render.engine = 'BLENDER_EEVEE' if 'BLENDER_EEVEE' in bpy.types.RenderSettings.bl_rna.properties['engine'].enum_items.keys() else 'BLENDER_EEVEE_NEXT'
sc.render.film_transparent = True
sc.view_settings.view_transform = 'Standard'
os.makedirs(os.path.join(HERE, 'out'), exist_ok=True)
sc.render.filepath = os.path.join(HERE, 'out', CARD + '.png'); bpy.ops.render.render(write_still=True)
print('CARD_OK', CARD, sc.render.filepath)
