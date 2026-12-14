# Stylized (hand-painted, no studs) test building for IRONVALE's new look: saturated colours, chunky
# exaggerated shapes, soft bevels, glowing windows, props. Units = studs, Z up, front = +Y.
#   blender -b --factory-startup --python stylized.py      -> stylized_cottage.png (preview render)
import sys, os, math, random; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from realkit import reset, node_mat, ramp, noise, mix
import bpy, bmesh
from mathutils import Vector
HERE = os.path.dirname(os.path.abspath(__file__))
R = random.Random(7)
reset()

def paint(name, lo, hi, emit=0):
    """Hand-painted look: one hue, darker at the bottom of each piece, light large-scale mottling."""
    def b(nt, bsdf):
        tc = nt.nodes.new('ShaderNodeTexCoord'); sep = nt.nodes.new('ShaderNodeSeparateXYZ')
        nt.links.new(tc.outputs['Generated'], sep.inputs[0])
        col = ramp(nt, sep.outputs[2], [(.0, lo), (1.0, hi)])            # vertical gradient per piece
        mott = ramp(nt, noise(nt, tc.outputs['Object'], .25, 2), [(.35, (.92, .92, .92)), (.7, (1.06, 1.06, 1.06))])
        c = mix(nt, col, mott, None)
        nt.links.new(c, bsdf.inputs['Base Color']); bsdf.inputs['Roughness'].default_value = .8
        if emit:
            nt.links.new(c, bsdf.inputs['Emission Color']); bsdf.inputs['Emission Strength'].default_value = emit
    return node_mat(name, b)

def rgb(r, g, b): return (r / 255) ** 2.2, (g / 255) ** 2.2, (b / 255) ** 2.2
plaster = paint('plaster', rgb(222, 196, 150), rgb(250, 236, 200))
timber = paint('timber', rgb(70, 40, 22), rgb(122, 74, 40))
stone = paint('stone', rgb(104, 100, 112), rgb(168, 162, 160))
roof = paint('roof', rgb(150, 38, 30), rgb(222, 82, 48))
roofdark = paint('roofdark', rgb(110, 28, 24), rgb(160, 52, 34))
gold = paint('gold', rgb(170, 120, 30), rgb(255, 210, 90))
glow = paint('glow', rgb(255, 170, 60), rgb(255, 220, 120), emit=3)
leaf = paint('leaf', rgb(40, 110, 40), rgb(110, 180, 60))
cloth = paint('cloth', rgb(30, 70, 170), rgb(70, 130, 230))
flowers = [paint('f%d' % i, c, c) for i, c in enumerate((rgb(240, 80, 120), rgb(255, 210, 60), rgb(250, 250, 250), rgb(150, 90, 230)))]
wood = paint('wood', rgb(120, 74, 40), rgb(176, 118, 64))

def blk(loc, size, mat, bev=.35, rot=(0, 0, 0), wob=0.0):
    """Soft chunky block; wob adds a small hand-made tilt."""
    rot = tuple(r + R.uniform(-wob, wob) for r in rot)
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc, rotation=rot)
    o = bpy.context.object; o.scale = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if bev:
        m = o.modifiers.new('b', 'BEVEL'); m.width = min(bev, min(size) * .45); m.segments = 3; m.limit_method = 'ANGLE'
    o.data.materials.append(mat); return o
def cyl(loc, r, h, mat, n=16, rot=(0, 0, 0), bev=.2):
    bpy.ops.mesh.primitive_cylinder_add(vertices=n, radius=r, depth=h, location=loc, rotation=rot)
    o = bpy.context.object
    if bev: m = o.modifiers.new('b', 'BEVEL'); m.width = bev; m.segments = 2; m.limit_method = 'ANGLE'
    o.data.materials.append(mat); return o
def ball(loc, r, mat, sub=2):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=sub, radius=r, location=loc)
    o = bpy.context.object; o.data.materials.append(mat); return o

W, D = 18, 14
# chunky stone base: rows of individual rounded stones (hand-built feel)
for z in (.9, 2.6):
    for side in range(4):
        ln = W if side < 2 else D; n = int(ln // 2.6)
        for i in range(n + 1):
            t = -ln / 2 + i * ln / n; s = R.uniform(2.2, 3.0)
            p = (t, (D / 2) * (1 if side else -1), z) if side < 2 else ((W / 2) * (1 if side == 3 else -1), t, z)
            blk(p, (s, 1.6, 1.7) if side < 2 else (1.6, s, 1.7), stone, .5, wob=.06)
blk((0, 0, 1.8), (W - .6, D - .6, 3.4), stone, .3)
# plaster walls with chunky crooked timber
blk((0, 0, 7.2), (W, D, 7.4), plaster, .3)
for x in (-W / 2, -W / 6, W / 6, W / 2):
    for y in (-D / 2, D / 2): blk((x, y, 7.2), (1.1, 1.1, 7.6), timber, .3, wob=.03)
for y in (-D / 6, D / 6):
    for x in (-W / 2, W / 2): blk((x, y, 7.2), (1.1, 1.1, 7.6), timber, .3, wob=.03)
for z in (3.8, 10.8): blk((0, 0, z), (W + 1, D + 1, 1.1), timber, .3, wob=.01)
for x0 in (-W / 2, W / 6):
    blk((x0 + W / 6, D / 2 + .1, 7.2), (.9, .9, 8), timber, .3, rot=(0, .75 if x0 < 0 else -.75, 0))
# steep, overhanging roof made of tile rows that overlap (each row slightly crooked)
rise, over = 11, 2.2; run = D / 2 + over; ang = math.atan2(rise, run); L = math.hypot(run, rise)
rows = 7
for s in (-1, 1):
    for k in range(rows):
        f = (k + .5) / rows
        y = s * (run - f * run); z = 11.2 + f * rise
        blk((0, y, z), (W + 2 * over + R.uniform(-.3, .3), L / rows + .9, .9), roof if k % 2 else roofdark, .35,
            rot=(-s * ang, 0, 0), wob=.025)
blk((0, 0, 11.2 + rise + .3), (W + 2 * over + .6, 1.6, 1.4), roofdark, .5)
for e in (-1, 1):  # gable ends in plaster with a timber post
    me = bpy.data.meshes.new('g'); bm = bmesh.new()
    x = e * (W / 2 - .2)
    vs = [bm.verts.new(v) for v in ((x - .3, -D / 2, 11.2), (x - .3, D / 2, 11.2), (x - .3, 0, 11.2 + rise - .6),
                                     (x + .3, -D / 2, 11.2), (x + .3, D / 2, 11.2), (x + .3, 0, 11.2 + rise - .6))]
    for fc in ((0, 2, 1), (3, 4, 5), (0, 1, 4, 3), (1, 2, 5, 4), (2, 0, 3, 5)): bm.faces.new([vs[i] for i in fc])
    bm.to_mesh(me); o = bpy.data.objects.new('gable', me); bpy.context.scene.collection.objects.link(o); o.data.materials.append(plaster)
    blk((x + e * .3, 0, 15), (.8, .8, 6), timber, .3)
# leaning chimney with a gold cap
blk((W / 4, -2.5, 22), (2.8, 2.8, 10), stone, .5, rot=(0, .06, 0))
blk((W / 4 + .3, -2.5, 27.2), (3.6, 3.6, .9), gold, .35)
# arched door
blk((-3, D / 2 + .25, 4.4), (4.2, .5, 5.6), wood, .3)
cyl((-3, D / 2 + .25, 7.2), 2.1, .5, wood, 20, rot=(math.pi / 2, 0, 0))
blk((-3, D / 2 + .3, 4.6), (5.2, .4, 6.4), timber, .25)
ball((-1.7, D / 2 + .7, 4.4), .3, gold)
# glowing windows with chunky frames, shutters and flower boxes
def window(x, y, z, face='y'):
    s = 1 if (face == 'y' and y > 0) or (face == 'x' and x > 0) else -1
    if face == 'y':
        blk((x, y + s * .3, z), (2.8, .3, 3.0), glow, .1)
        for e in (-1, 1):  # frame as four bars so the glowing pane shows
            blk((x + e * 1.6, y + s * .5, z), (.6, .5, 3.8), timber, .2); blk((x, y + s * .5, z + e * 1.7), (3.8, .5, .6), timber, .2)
        blk((x, y + s * .55, z), (.35, .3, 3.0), timber, .1); blk((x, y + s * .55, z), (2.8, .3, .35), timber, .1)
        for e in (-1, 1): blk((x + e * 2.4, y + s * .5, z), (1.2, .3, 3.4), cloth, .2)
        blk((x, y + s * 1.1, z - 2.3), (3.6, 1.2, .9), wood, .25)
        for i in range(4): ball((x - 1.3 + i * .85, y + s * 1.1, z - 1.6), .5, flowers[(i + int(x)) % 4] if i % 2 else leaf, 1)
    else:
        blk((x + s * .3, y, z), (.3, 2.8, 3.0), glow, .1)
        for e in (-1, 1): blk((x + s * .5, y + e * 1.6, z), (.5, .6, 3.8), timber, .2); blk((x + s * .5, y, z + e * 1.7), (.5, 3.8, .6), timber, .2)
window(4, D / 2, 7.4); window(-3, -D / 2, 7.4); window(W / 2, 0, 7.4, 'x'); window(-W / 2, 0, 7.4, 'x')
# dormer window in the roof
blk((3, 3.4, 16.4), (3.6, 3, 3.6), plaster, .3); blk((3, 5, 16.4), (2.2, .3, 2.4), glow, .1)
for e in (-1, 1): blk((3 + e * 1.3, 5.1, 16.4), (.5, .4, 3), timber, .15); blk((3, 5.1, 16.4 + e * 1.3), (3, .4, .5), timber, .15)
blk((3, 3.6, 18.9), (4.6, 4, 1), roof, .35, rot=(.2, 0, 0))
# props: barrels, crates, lantern, bushes, team banner
for p in ((W / 2 + 1.5, D / 2 - 1), (W / 2 + 1.2, D / 2 - 3.2)):
    cyl((p[0], p[1], 1.3), 1.1, 2.6, wood, 14); cyl((p[0], p[1], .5), 1.15, .25, timber, 14, bev=0); cyl((p[0], p[1], 2.1), 1.15, .25, timber, 14, bev=0)
blk((-W / 2 - 1.4, D / 2 - 1, 1), (2, 2, 2), wood, .3, wob=.15)
blk((-W / 2 - 1.2, D / 2 - 1.4, 2.8), (1.5, 1.5, 1.5), wood, .25, wob=.2)
blk((-.4, D / 2 + .9, 8.6), (.3, 1.6, .3), timber, 0); blk((-.4, D / 2 + 1.6, 7.6), (.9, .9, 1.4), glow, .2); blk((-.4, D / 2 + 1.6, 8.4), (1.2, 1.2, .3), timber, .1)
for p in ((6.5, D / 2 + 1.6), (-W / 2 - 1.2, -D / 2 + 1)):
    for _ in range(4): ball((p[0] + R.uniform(-1, 1), p[1] + R.uniform(-.6, .6), 1.2 + R.uniform(0, .8)), R.uniform(1.1, 1.6), leaf, 2)
blk((W / 2 + .4, -D / 2 + 3, 13.5), (.3, .3, 6), timber, 0)
blk((W / 2 + 1.8, -D / 2 + 3, 15.4), (2.6, .2, 3.6), cloth, .1)
ball((W / 2 + .4, -D / 2 + 3, 16.6), .35, gold)

# preview: warm sun from the front-left like the game's golden hour, RTS-ish camera
sc = bpy.context.scene; sc.render.engine = 'BLENDER_EEVEE'
sc.render.resolution_x, sc.render.resolution_y = 1100, 900; sc.view_settings.view_transform = 'Standard'
sc.world = bpy.data.worlds.new('W'); sc.world.use_nodes = True
sc.world.node_tree.nodes['Background'].inputs[0].default_value = (.55, .65, .8, 1)
sc.world.node_tree.nodes['Background'].inputs[1].default_value = .9
bpy.ops.mesh.primitive_plane_add(size=80, location=(0, 0, 0)); bpy.context.object.data.materials.append(paint('grass', rgb(70, 140, 50), rgb(90, 160, 60)))
L = bpy.data.objects.new('Sun', bpy.data.lights.new('Sun', 'SUN')); sc.collection.objects.link(L)
L.data.energy = 4; L.data.color = (1, .9, .75); L.rotation_euler = (math.radians(-55), 0, math.radians(-35))
cam = bpy.data.objects.new('Cam', bpy.data.cameras.new('Cam')); sc.collection.objects.link(cam); sc.camera = cam
cam.data.lens = 50; tgt = Vector((0, 0, 9)); frm = Vector((34, 62, 44)); cam.location = frm
cam.rotation_euler = (tgt - frm).to_track_quat('-Z', 'Y').to_euler()
sc.render.filepath = os.path.join(HERE, 'stylized_cottage.png'); bpy.ops.render.render(write_still=True)
print('DONE')
