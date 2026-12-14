# Shared helpers for IRONVALE's realistic-style test assets: boxes, procedural materials,
# one-texture bake (colour x ambient occlusion) and export to a JSON mesh Studio builds with EditableMesh.
import bpy, bmesh, json, math, os
from mathutils import Vector

def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene; sc.unit_settings.scale_length = 1
    return sc

def node_mat(name, build):
    m = bpy.data.materials.new(name); m.use_nodes = True
    nt = m.node_tree; nt.nodes.clear()
    out = nt.nodes.new('ShaderNodeOutputMaterial'); bsdf = nt.nodes.new('ShaderNodeBsdfPrincipled')
    nt.links.new(bsdf.outputs[0], out.inputs[0]); bsdf.inputs['Roughness'].default_value = .85
    build(nt, bsdf); return m

def coords(nt, mode):
    """Planar coords in studs. 'wall': u = x+y, v = z (any vertical wall); 'top': u = x, v = y."""
    tc = nt.nodes.new('ShaderNodeTexCoord'); sep = nt.nodes.new('ShaderNodeSeparateXYZ')
    nt.links.new(tc.outputs['Object'], sep.inputs[0]); comb = nt.nodes.new('ShaderNodeCombineXYZ')
    if mode == 'wall':
        add = nt.nodes.new('ShaderNodeMath'); add.operation = 'ADD'
        nt.links.new(sep.outputs[0], add.inputs[0]); nt.links.new(sep.outputs[1], add.inputs[1])
        nt.links.new(add.outputs[0], comb.inputs[0]); nt.links.new(sep.outputs[2], comb.inputs[1])
    else:
        nt.links.new(sep.outputs[0], comb.inputs[0]); nt.links.new(sep.outputs[1], comb.inputs[1])
    return comb.outputs[0]

def ramp(nt, src, stops):
    r = nt.nodes.new('ShaderNodeValToRGB'); e = r.color_ramp.elements
    for i, (p, c) in enumerate(stops):
        el = e[i] if i < 2 else e.new(p); el.position = p; el.color = (*c, 1)
    nt.links.new(src, r.inputs[0]); return r.outputs[0]

def noise(nt, vec, scale, detail=6):
    n = nt.nodes.new('ShaderNodeTexNoise'); n.inputs['Scale'].default_value = scale; n.inputs['Detail'].default_value = detail
    if vec is not None: nt.links.new(vec, n.inputs['Vector'])
    return n.outputs['Fac']

def mix(nt, a, b, fac, mode='MULTIPLY', f=1.0):
    m = nt.nodes.new('ShaderNodeMix'); m.data_type = 'RGBA'; m.blend_type = mode
    m.inputs['Factor'].default_value = f
    for s, k in ((a, 6), (b, 7)):
        if isinstance(s, tuple): m.inputs[k].default_value = (*s, 1)
        else: nt.links.new(s, m.inputs[k])
    if fac is not None: nt.links.new(fac, m.inputs['Factor'])
    return m.outputs[2]

def brick_mat(name, mode, c1, c2, mortar, size, row, mortar_w=.04, grime=.35):
    def b(nt, bsdf):
        v = coords(nt, mode); br = nt.nodes.new('ShaderNodeTexBrick')
        nt.links.new(v, br.inputs['Vector']); br.inputs['Scale'].default_value = 1 / size
        br.inputs['Color1'].default_value = (*c1, 1); br.inputs['Color2'].default_value = (*c2, 1)
        br.inputs['Mortar'].default_value = (*mortar, 1); br.inputs['Mortar Size'].default_value = mortar_w
        br.inputs['Brick Width'].default_value = .5; br.inputs['Row Height'].default_value = row
        br.inputs['Bias'].default_value = 0; br.offset_frequency = 2; br.squash = 1
        dirt = ramp(nt, noise(nt, v, .35), [(.3, (1, 1, 1)), (.75, (1 - grime, 1 - grime * .95, 1 - grime * .9))])
        speck = ramp(nt, noise(nt, v, 6, 8), [(.4, (.86, .86, .86)), (.65, (1.08, 1.08, 1.08))])
        nt.links.new(mix(nt, mix(nt, br.outputs['Color'], dirt, None), speck, None), bsdf.inputs['Base Color'])
    return node_mat(name, b)

def plain_mat(name, mode, c_lo, c_hi, scale, grain=None):
    def b(nt, bsdf):
        v = coords(nt, mode)
        if grain:  # wood: stretched noise along u for grain lines
            mp = nt.nodes.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value = grain
            nt.links.new(v, mp.inputs['Vector']); v2 = mp.outputs[0]
            wv = nt.nodes.new('ShaderNodeTexWave'); wv.inputs['Scale'].default_value = scale
            wv.inputs['Distortion'].default_value = 6; wv.inputs['Detail'].default_value = 4
            nt.links.new(v2, wv.inputs['Vector']); f = wv.outputs['Fac']
        else: f = noise(nt, v, scale)
        col = ramp(nt, f, [(.25, c_lo), (.8, c_hi)])
        dirt = ramp(nt, noise(nt, v, .3), [(.35, (1, 1, 1)), (.8, (.82, .8, .76))])
        nt.links.new(mix(nt, col, dirt, None), bsdf.inputs['Base Color'])
    return node_mat(name, b)

def flat_mat(name, c):
    return node_mat(name, lambda nt, bsdf: setattr(bsdf.inputs['Base Color'], 'default_value', (*c, 1)))

def box(name, loc, size, mat, bevel=.12, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc, rotation=rot)
    o = bpy.context.object; o.name = name; o.scale = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if bevel:
        md = o.modifiers.new('b', 'BEVEL'); md.width = bevel; md.segments = 2; md.limit_method = 'ANGLE'
    o.data.materials.append(mat); return o

def prism(name, x0, x1, y0, y1, z0, z1, mat):
    """Gable triangle: base along x at z0 between y0..y1, apex at z1 (centre y)."""
    me = bpy.data.meshes.new(name); bm = bmesh.new(); yc = (y0 + y1) / 2
    vs = [bm.verts.new(p) for p in ((x0, y0, z0), (x0, y1, z0), (x0, yc, z1), (x1, y0, z0), (x1, y1, z0), (x1, yc, z1))]
    for f in ((0, 2, 1), (3, 4, 5), (0, 1, 4, 3), (1, 2, 5, 4), (2, 0, 3, 5)): bm.faces.new([vs[i] for i in f])
    bm.to_mesh(me); o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o)
    me.materials.append(mat); return o

def bake_tex(ob, path, res=1024, ao=.55):
    """Bake the object's current materials (colour x AO) onto its UVs and save an sRGB PNG."""
    sc = bpy.context.scene
    sc.render.engine = 'CYCLES'; sc.cycles.samples = 32; sc.cycles.device = 'CPU'
    imgs = {}
    for kind in ('DIFFUSE', 'AO'):
        img = bpy.data.images.new(kind, res, res); imgs[kind] = img
        for m in ob.data.materials:
            n = m.node_tree.nodes.new('ShaderNodeTexImage'); n.image = img; m.node_tree.nodes.active = n
        if kind == 'DIFFUSE':
            sc.render.bake.use_pass_direct = False; sc.render.bake.use_pass_indirect = False; sc.render.bake.use_pass_color = True
        sc.render.bake.margin = 6
        bpy.ops.object.bake(type=kind)
    import numpy as np
    d = np.array(imgs['DIFFUSE'].pixels[:]).reshape(res, res, 4); a = np.array(imgs['AO'].pixels[:]).reshape(res, res, 4)
    d[..., :3] *= (a[..., :3] ** ao)
    # the byte bake image already holds sRGB values: no extra encode (an extra one washed every texture out)
    d[..., 3] = 1
    out = bpy.data.images.new('OUT', res, res); out.pixels = d.ravel().tolist()
    out.filepath_raw = path; out.file_format = 'PNG'; out.save()
    return out

def bake_export(out_dir, name, res=1024, ao=.55):
    """Join everything, UV unwrap, bake diffuse colour and AO, multiply, save PNG + JSON mesh (Roblox Y-up studs)."""
    sc = bpy.context.scene
    objs = [o for o in sc.objects if o.type == 'MESH']
    for o in objs:
        bpy.context.view_layer.objects.active = o
        for md in list(o.modifiers): bpy.ops.object.modifier_apply(modifier=md.name)
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]; bpy.ops.object.join(); ob = bpy.context.object; ob.name = name
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=.006)
    bpy.ops.object.mode_set(mode='OBJECT')
    for p in ob.data.polygons: p.use_smooth = False
    out = bake_tex(ob, os.path.join(out_dir, name + '_tex.png'), res, ao)
    # export: triangulate, one vertex per (pos, normal, uv)
    me = ob.data; me.calc_loop_triangles(); uvl = me.uv_layers.active.data
    key, V, N, U, I = {}, [], [], [], []
    for t in me.loop_triangles:
        tri = []
        for li, vi in zip(t.loops, t.vertices):
            p = me.vertices[vi].co; n = t.normal; uv = uvl[li].uv
            k = (round(p.x, 3), round(p.y, 3), round(p.z, 3), round(n.x, 2), round(n.y, 2), round(n.z, 2), round(uv.x, 4), round(uv.y, 4))
            if k not in key:
                key[k] = len(V) // 3; V += [k[0], k[2], -k[1]]; N += [k[3], k[5], -k[4]]; U += [k[6], 1 - k[7]]
            tri.append(key[k])
        I += tri
    json.dump({'v': V, 'n': N, 'u': U, 'i': I}, open(os.path.join(out_dir, name + '.json'), 'w'), separators=(',', ':'))
    print('EXPORT', name, len(V) // 3, 'verts', len(I) // 3, 'tris')
    return ob, out

def preview(out_dir, name, ob, tex, cam_from, target, ortho):
    """EEVEE preview of the exported mesh with its baked texture only (what Studio will show, before Roblox lighting)."""
    for m in list(ob.data.materials): pass
    m = bpy.data.materials.new('PRE'); m.use_nodes = True; nt = m.node_tree
    t = nt.nodes.new('ShaderNodeTexImage'); t.image = tex; t.image.colorspace_settings.name = 'sRGB'
    nt.links.new(t.outputs[0], nt.nodes['Principled BSDF'].inputs['Base Color']); nt.nodes['Principled BSDF'].inputs['Roughness'].default_value = .9
    ob.data.materials.clear(); ob.data.materials.append(m)
    sc = bpy.context.scene; sc.render.engine = 'BLENDER_EEVEE'
    sc.render.resolution_x, sc.render.resolution_y = 900, 900; sc.view_settings.view_transform = 'Standard'
    sc.world = bpy.data.worlds.new('W'); sc.world.color = (.5, .55, .6)
    L = bpy.data.objects.new('Sun', bpy.data.lights.new('Sun', 'SUN')); sc.collection.objects.link(L)
    L.data.energy = 3.5; L.rotation_euler = (math.radians(50), 0, math.radians(35))
    cam = bpy.data.objects.new('Cam', bpy.data.cameras.new('Cam')); sc.collection.objects.link(cam); sc.camera = cam
    cam.data.type = 'ORTHO'; cam.data.ortho_scale = ortho; cam.location = cam_from
    cam.rotation_euler = (Vector(target) - Vector(cam_from)).to_track_quat('-Z', 'Y').to_euler()
    sc.render.filepath = os.path.join(out_dir, name + '_preview.png'); bpy.ops.render.render(write_still=True)
