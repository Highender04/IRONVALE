# Realistic-style test unit: a low-poly knight (~5.7 studs) with a team tabard and shield. Z up, front = +Y.
#   TEAM=red|blue blender -b --factory-startup --python knight.py
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from realkit import *
HERE = os.path.dirname(os.path.abspath(__file__)); TEAM = os.environ.get('TEAM', 'red')
reset()
TC = {'red': ((.42, .03, .03), (.55, .06, .05)), 'blue': ((.03, .10, .42), (.06, .16, .55))}[TEAM]
steel = plain_mat('steel', 'wall', (.30, .31, .33), (.52, .53, .56), 4)
mail = brick_mat('mail', 'wall', (.22, .22, .23), (.30, .30, .31), (.08, .08, .08), .18, .5, .12, grime=.2)
cloth = plain_mat('cloth', 'wall', TC[0], TC[1], 2.5, grain=(1, 6, 1))
trim = flat_mat('trim', (.78, .62, .22))
leather = plain_mat('leather', 'wall', (.07, .04, .025), (.12, .07, .04), 5)
white = plain_mat('white', 'wall', (.70, .68, .62), (.80, .78, .72), 3)
dark = flat_mat('dark', (.015, .015, .02))

def cyl(name, p0, p1, r0, r1, mat, seg=8):
    p0, p1 = Vector(p0), Vector(p1); d = p1 - p0
    bpy.ops.mesh.primitive_cone_add(vertices=seg, radius1=r0, radius2=r1, depth=d.length, location=(p0 + p1) / 2)
    o = bpy.context.object; o.name = name; o.rotation_euler = d.to_track_quat('Z', 'Y').to_euler()
    o.data.materials.append(mat); return o
def ball(name, loc, sc, mat, seg=10, rings=7):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg, ring_count=rings, location=loc)
    o = bpy.context.object; o.name = name; o.scale = sc; o.data.materials.append(mat); return o

# legs: steel greaves over mail, leather boots
for s in (-1, 1):
    x = .3 * s
    box('boot', (x, .08, .2), (.38, .62, .4), leather, .08)
    cyl('shin', (x, 0, .4), (x, 0, 1.6), .17, .21, steel)
    ball('knee', (x, .04, 1.62), (.2, .2, .18), steel)
    cyl('thigh', (x, 0, 1.65), (x * .9, 0, 2.95), .22, .27, mail)
# hips, torso (mail), breastplate, belt
cyl('hips', (0, 0, 2.75), (0, 0, 3.25), .5, .52, mail, 10)
cyl('torso', (0, 0, 3.2), (0, 0, 4.55), .5, .62, mail, 10)
box('breast', (0, .18, 4.05), (1.02, .55, .95), steel, .18)
# tabard front and back panels with gold trim, belt
for s in (-1, 1):
    box('tabard', (0, s * .5, 3.05), (.92, .07, 2.3), cloth, .02)
    box('hem', (0, s * .52, 1.92), (.94, .07, .1), trim, 0)
box('crossV', (0, .55, 3.35), (.14, .04, 1.0), white, 0); box('crossH', (0, .565, 3.55), (.6, .04, .14), white, 0)
box('belt', (0, 0, 2.95), (1.12, 1.08, .18), leather, .04); box('buckle', (0, .55, 2.95), (.18, .06, .16), trim, 0)
# shoulders and arms
for s in (-1, 1): ball('pauldron', (.66 * s, 0, 4.5), (.34, .36, .26), steel, 10, 6)
cyl('uarmR', (.72, 0, 4.4), (.86, .12, 3.55), .17, .15, mail); cyl('farmR', (.86, .12, 3.55), (.88, .42, 3.05), .15, .14, steel)
ball('handR', (.88, .46, 3.0), (.14, .14, .14), leather, 8, 5)
cyl('uarmL', (-.72, 0, 4.4), (-.9, .25, 3.7), .17, .15, mail); cyl('farmL', (-.9, .25, 3.7), (-.62, .72, 3.6), .15, .14, steel)
# head: great helm with eye slit and breaths, gold crest band
cyl('neck', (0, 0, 4.5), (0, 0, 4.8), .2, .2, mail)
cyl('helm', (0, 0, 4.75), (0, 0, 5.55), .36, .34, steel, 12)
ball('helmtop', (0, 0, 5.55), (.34, .34, .14), steel, 12, 5)
box('slit', (0, .33, 5.22), (.46, .1, .06), dark, 0); box('nose', (0, .35, 5.0), (.06, .06, .45), steel, 0)
for dz in (4.88, 4.96): box('breath', (.12, .33, dz), (.1, .06, .03), dark, 0)
box('band', (0, 0, 5.36), (.06, .72, .08), trim, 0)
# team plume: a fan of tapered feathers rising from the helm crest and falling back
for i in range(7):
    t = i / 6; ang = math.radians(-35 + t * 140)
    base = Vector((0, .05 - t * .25, 5.62)); tipv = base + Vector((0, -math.sin(ang) * .75 - .25, math.cos(ang) * .55 + .15))
    cyl('plume', base, tipv, .17, .07, cloth, 6)
# team cloak: hangs from the shoulders behind, flaring towards the knees
me = bpy.data.meshes.new('cloak'); bm = bmesh.new()
top = [(-.62, -.45, 4.55), (.62, -.45, 4.55)]; bot = [(-.85, -.78, 1.35), (.85, -.78, 1.35)]
vs = [bm.verts.new(p) for p in top + bot]; vb = [bm.verts.new((x, y - .06, z)) for x, y, z in top + bot]
bm.faces.new([vs[0], vs[1], vs[3], vs[2]]); bm.faces.new([vb[2], vb[3], vb[1], vb[0]])
for a2, b2 in ((0, 1), (1, 3), (3, 2), (2, 0)): bm.faces.new([vs[a2], vb[a2], vb[b2], vs[b2]])
bm.to_mesh(me); ck = bpy.data.objects.new('cloak', me); bpy.context.scene.collection.objects.link(ck); me.materials.append(cloth)
box('clasp', (0, -.3, 4.5), (1.3, .12, .14), trim, .03)
# sword in the right hand, tip down and forward (guard stance)
hand = Vector((.88, .46, 3.0)); tip = Vector((.9, 1.75, .9)); dirv = (tip - hand).normalized()
cyl('grip', hand - dirv * .25, hand + dirv * .18, .05, .05, leather, 6); ball('pommel', hand - dirv * .3, (.08, .08, .08), trim, 6, 4)
g = cyl('guard', hand + dirv * .2 + Vector((-.32, 0, 0)), hand + dirv * .2 + Vector((.32, 0, 0)), .05, .05, trim, 6)
blade = cyl('blade', hand + dirv * .22, tip, .09, .015, white, 4); blade.scale = (1, .35, 1)
# heater shield on the left forearm, facing forward-left
me = bpy.data.meshes.new('shield'); bm = bmesh.new()
outline = [(-.62, .75), (.62, .75)] + [(.62 * math.cos(a), -.05 - .8 * math.sin(a)) for a in [i * math.pi / 2 / 6 for i in range(7)]]
outline += [(-x, y) for x, y in reversed(outline[2:-1])]
outline = [(-.62, .75), (.62, .75)] + [(.62 - .62 * (1 - math.cos(t * math.pi / 2)), .75 - 1.6 * math.sin(t * math.pi / 2) ** 1.3) for t in [i / 8 for i in range(1, 9)]]
outline += [(-x, y) for x, y in reversed(outline[2:-1])]
front = [bm.verts.new((x, .07, y)) for x, y in outline]; back = [bm.verts.new((x, -.07, y)) for x, y in outline]
bm.faces.new(front); bm.faces.new(list(reversed(back)))
for i in range(len(outline)): j = (i + 1) % len(outline); bm.faces.new([front[i], back[i], back[j], front[j]])
bm.to_mesh(me); sh = bpy.data.objects.new('shield', me); bpy.context.scene.collection.objects.link(sh); me.materials.append(cloth)
sh.location = (-.78, .95, 3.45); sh.rotation_euler = (0, 0, math.radians(18)); sh.scale = (1.3, 1, 1.3)
bpy.context.view_layer.objects.active = sh; sh.select_set(True); bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
for nm, loc, sz in (('scrossV', (0, .09, .1), (.16, .04, 1.4)), ('scrossH', (0, .09, .35), (1.1, .04, .16))):
    o = box(nm, (0, 0, 0), sz, white, 0); o.location = Vector((-.78, .95, 3.45)) + Vector(loc); o.rotation_euler = (0, 0, math.radians(18))
    bpy.context.view_layer.objects.active = o; bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    o.location = o.location  # applied
for o in bpy.context.scene.objects:  # shield cross sits on the rotated face
    if o.name.startswith('scross'):
        pass
ball('boss', (-.78 + .3, .95 + .17, 3.65), (.13, .08, .13), steel, 8, 5).rotation_euler = (0, 0, math.radians(18))
for o in bpy.context.scene.objects:
    if o.type == 'MESH':
        bpy.context.view_layer.objects.active = o; bpy.ops.object.select_all(action='DESELECT'); o.select_set(True)
        bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
ob, tex = bake_export(HERE, 'Knight', 1024, ao=.45)
os.replace(os.path.join(HERE, 'Knight_tex.png'), os.path.join(HERE, 'Knight_red_tex.png'))
# blue team: same mesh and UVs, only the cloth colour ramp changes
r = [n for n in cloth.node_tree.nodes if n.type == 'VALTORGB'][0].color_ramp.elements
r[0].color = (.03, .10, .42, 1); r[1].color = (.06, .16, .55, 1)
blue = bake_tex(ob, os.path.join(HERE, 'Knight_blue_tex.png'), 1024, .45)
preview(HERE, 'Knight_blue', ob, blue, (7, 9, 6), (0, 0, 2.9), 7.5)
