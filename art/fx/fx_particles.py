# IRONVALE combat particle textures, stud-voxel style. White/grey on transparent so ParticleEmitter.Color tints them.
#   blender -b --factory-startup --python fx_particles.py
# Writes Puff.png, Spark.png, Core.png, Ring.png, Brick.png (256 px) next to this file.
import bpy, math, os, random
from mathutils import Vector
HERE = os.path.dirname(os.path.abspath(__file__))
random.seed(7)

def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.render.engine = 'BLENDER_EEVEE' if 'BLENDER_EEVEE' in bpy.types.RenderSettings.bl_rna.properties['engine'].enum_items.keys() else 'BLENDER_EEVEE_NEXT'
    sc.render.film_transparent = True
    sc.render.resolution_x = sc.render.resolution_y = 256
    sc.view_settings.view_transform = 'Standard'
    sc.world = bpy.data.worlds.new('W'); sc.world.color = (.35, .35, .35)
    cam = bpy.data.objects.new('Cam', bpy.data.cameras.new('Cam')); sc.collection.objects.link(cam); sc.camera = cam
    cam.data.type = 'ORTHO'
    return sc, cam

def mat(name, emit=0.0, grey=1.0):
    m = bpy.data.materials.new(name); m.use_nodes = True
    b = m.node_tree.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value = (grey, grey, grey, 1); b.inputs['Roughness'].default_value = .9
    if emit:
        b.inputs['Emission Color'].default_value = (grey, grey, grey, 1); b.inputs['Emission Strength'].default_value = emit
    return m

def cube(loc, size, m, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc, rotation=rot)
    o = bpy.context.object; o.scale = size if isinstance(size, tuple) else (size, size, size); o.data.materials.append(m)
    return o

def sun(rot=(50, 10, -30), e=3.0):
    L = bpy.data.objects.new('Sun', bpy.data.lights.new('Sun', 'SUN')); bpy.context.scene.collection.objects.link(L)
    L.data.energy = e; L.rotation_euler = tuple(math.radians(v) for v in rot)

def look(cam, frm, to=(0, 0, 0), scale=4.0):
    cam.location = frm; cam.data.ortho_scale = scale
    cam.rotation_euler = (Vector(to) - Vector(frm)).to_track_quat('-Z', 'Y').to_euler()

def render(name):
    bpy.context.scene.render.filepath = os.path.join(HERE, name + '.png'); bpy.ops.render.render(write_still=True)

def cluster(m, n, spread, smin, smax):
    objs = []
    for i in range(n):
        d = Vector((random.gauss(0, 1), random.gauss(0, 1), random.gauss(0, 1))).normalized() * random.uniform(.2, 1) * spread
        s = random.uniform(smin, smax) * (1 - .35 * d.length / spread)
        objs.append(cube(d, s, m))
    return objs

def centre(objs):                                  # move the clump so its middle sits on the camera target
    c = sum((o.location for o in objs), Vector()) / len(objs)
    for o in objs: o.location -= c

# Puff: a clump of cubes, lit from the top so it reads as a 3D cloud of blocks after tinting
sc, cam = reset(); sun(); sun((120, 0, 150), .8)
centre(cluster(mat('puff', grey=.92), 16, .9, .6, 1.0)); look(cam, (4, -6, 4), scale=3.1); render('Puff')

# Core: same idea, emissive, brighter in the middle (inner cubes white, outer grey)
sc, cam = reset()
sun(); hot, warm = mat('hot', emit=2.5, grey=1), mat('warm', emit=.25, grey=.6)   # white-hot middle, shaded grey rim
centre(cluster(warm, 14, .95, .5, .85) + cluster(hot, 6, .3, .55, .8)); look(cam, (4, -6, 4), scale=3.1); render('Core')

# Spark: four-point star from stacked bars, plus small diagonal chips; emissive white
sc, cam = reset(); w = mat('spark', emit=5, grey=1)
for L, t in ((3.5, .32), (2.4, .56), (1.4, .82)):   # stepped taper: thin tips, fat middle
    cube((0, 0, 0), (L, t, t), w); cube((0, 0, 0), (t, t, L), w)
for a in (45, 135, 225, 315):
    r = math.radians(a); cube((math.cos(r) * .75, 0, math.sin(r) * .75), .18, w)
look(cam, (0, -6, 0), scale=4.0); render('Spark')

# Ring: 32 blocks on a circle, seen from above, emissive so it stays bright when tinted
sc, cam = reset(); w = mat('ring', emit=3, grey=1)
for i in range(32):
    a = 2 * math.pi * i / 32; r = 1.55 + (.08 if i % 2 else 0)
    cube((math.cos(a) * r, math.sin(a) * r, 0), (.34, .34, .2), w, rot=(0, 0, a))
look(cam, (0, 0, 6), scale=4.0); render('Ring')

# Brick: one chunky cube chip with a square stud plate on top, three-tone shading
sc, cam = reset(); sun((40, 15, -35), 3.2); sun((110, 0, 160), .6)
m = mat('brick', grey=.95)
cube((0, 0, 0), (1.6, 1.6, 1.0), m)
for x in (-.4, .4):
    for y in (-.4, .4): cube((x, y, .58), (.5, .5, .16), m)
look(cam, (4, -5, 4.2), scale=3.0); render('Brick')
print('FX_OK')
