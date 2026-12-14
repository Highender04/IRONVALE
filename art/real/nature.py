# Realistic-style scatter: an oak-like tree and a bush. Z up, studs.
#   PROP=Tree|Bush blender -b --factory-startup --python nature.py
import sys, os, random; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from realkit import *
HERE = os.path.dirname(os.path.abspath(__file__)); PROP = os.environ.get('PROP', 'Tree'); random.seed(4)
reset()
bark = plain_mat('bark', 'wall', (.05, .035, .022), (.11, .08, .05), 5, grain=(4, 1, 1))
leaf = plain_mat('leaf', 'wall', (.035, .085, .02), (.10, .19, .04), 9)
leaf2 = plain_mat('leaf2', 'wall', (.05, .11, .025), (.14, .23, .05), 11)

def clump(loc, r, mat, squash=.8):
    """Lumpy foliage blob: subdivided icosphere pushed by noise, flat-shaded facets."""
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=3, radius=r, location=loc)
    o = bpy.context.object; o.scale = (1, 1, squash)
    tx = bpy.data.textures.new('n', 'CLOUDS'); tx.noise_scale = r * .28; tx.noise_depth = 2
    md = o.modifiers.new('d', 'DISPLACE'); md.texture = tx; md.strength = r * .55; md.mid_level = .5
    o.data.materials.append(mat); return o

def branch(p0, p1, r0, r1):
    p0, p1 = Vector(p0), Vector(p1); d = p1 - p0
    bpy.ops.mesh.primitive_cone_add(vertices=7, radius1=r0, radius2=r1, depth=d.length, location=(p0 + p1) / 2)
    o = bpy.context.object; o.rotation_euler = d.to_track_quat('Z', 'Y').to_euler(); o.data.materials.append(bark); return o

if PROP == 'Tree':
    branch((0, 0, -.5), (0, 0, 14), 1.9, 1.1)
    for a in range(5):  # root flare
        ang = a * 2 * math.pi / 5 + .3; branch((0, 0, .3), (math.cos(ang) * 2.6, math.sin(ang) * 2.6, -.4), .9, .3)
    tips = []
    for a in range(4):
        ang = a * math.pi / 2 + .5; tip = (math.cos(ang) * 6, math.sin(ang) * 6, 19 + random.uniform(-1, 2))
        branch((0, 0, 12), tip, .9, .35); tips.append(tip)
    branch((0, 0, 13), (0, .5, 22), 1.0, .4)
    for t in tips: clump(t, random.uniform(5.5, 6.5), random.choice((leaf, leaf2)))
    clump((0, .5, 24), 7.5, leaf2); clump((1, -1, 19), 6.5, leaf)
    cam = ((30, 38, 26), (0, 0, 14), 40)
else:
    for i in range(4):
        ang = i * 2.2; clump((math.cos(ang) * 1.6, math.sin(ang) * 1.6, 1.6 + random.uniform(0, .6)), random.uniform(1.8, 2.4), random.choice((leaf, leaf2)), .75)
    clump((0, 0, 2.6), 2.4, leaf2, .8)
    cam = ((8, 10, 7), (0, 0, 1.8), 9)
ob, tex = bake_export(HERE, PROP, 1024, ao=.6)
preview(HERE, PROP, ob, tex, *cam)
