# Tileable ground textures for the realistic style: Grass, Dirt, Rock. Blender bakes colour and height from
# procedural nodes on a plane (4D noise on a torus so the bake wraps), numpy builds the normal map.
#   blender -b --factory-startup --python ground.py      -> <Name>_color.png, <Name>_normal.png (1024)
import bpy, math, os, numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); RES = 1024
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene; sc.render.engine = 'CYCLES'; sc.cycles.samples = 1; sc.cycles.device = 'CPU'
bpy.ops.mesh.primitive_plane_add(size=2); plane = bpy.context.object
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.uv.reset(); bpy.ops.object.mode_set(mode='OBJECT')

def torus(nt, period):
    """UV (0..1) -> 4D point on a torus, so any 4D noise tiles seamlessly. period = noise scale."""
    tc = nt.nodes.new('ShaderNodeTexCoord'); sep = nt.nodes.new('ShaderNodeSeparateXYZ'); nt.links.new(tc.outputs['UV'], sep.inputs[0])
    out = []
    for ax in (0, 1):
        for fn in ('COSINE', 'SINE'):
            m1 = nt.nodes.new('ShaderNodeMath'); m1.operation = 'MULTIPLY'; m1.inputs[1].default_value = 2 * math.pi
            nt.links.new(sep.outputs[ax], m1.inputs[0])
            m2 = nt.nodes.new('ShaderNodeMath'); m2.operation = fn; nt.links.new(m1.outputs[0], m2.inputs[0])
            m3 = nt.nodes.new('ShaderNodeMath'); m3.operation = 'MULTIPLY'; m3.inputs[1].default_value = period / (2 * math.pi)
            nt.links.new(m2.outputs[0], m3.inputs[0]); out.append(m3.outputs[0])
    comb = nt.nodes.new('ShaderNodeCombineXYZ')
    for i in range(3): nt.links.new(out[i], comb.inputs[i])
    return comb.outputs[0], out[3]

def tex4(nt, kind, period, **kw):
    v, w = torus(nt, period)
    n = nt.nodes.new('ShaderNodeTexNoise' if kind == 'noise' else 'ShaderNodeTexVoronoi')
    if kind == 'noise': n.noise_dimensions = '4D'
    if kind != 'noise': n.voronoi_dimensions = '4D'; n.feature = kw.get('feature', 'F1')
    nt.links.new(v, n.inputs['Vector']); nt.links.new(w, n.inputs['W'])
    for k, val in kw.items():
        if k in n.inputs: n.inputs[k].default_value = val
    return n.outputs['Fac'] if kind == 'noise' else n.outputs['Distance']

def bake(build, name):
    m = bpy.data.materials.new(name); m.use_nodes = True; nt = m.node_tree; nt.nodes.clear()
    out = nt.nodes.new('ShaderNodeOutputMaterial'); em = nt.nodes.new('ShaderNodeEmission'); nt.links.new(em.outputs[0], out.inputs[0])
    color, height = build(nt)
    plane.data.materials.clear(); plane.data.materials.append(m)
    res = {}
    for key, sock in (('color', color), ('height', height)):
        img = bpy.data.images.new(name + key, RES, RES, float_buffer=True)
        t = nt.nodes.new('ShaderNodeTexImage'); t.image = img; nt.nodes.active = t
        nt.links.new(sock, em.inputs['Color']); bpy.ops.object.select_all(action='DESELECT'); plane.select_set(True)
        bpy.context.view_layer.objects.active = plane; bpy.ops.object.bake(type='EMIT', margin=0)
        res[key] = np.array(img.pixels[:]).reshape(RES, RES, 4)[::-1, :, :3]
    col = np.clip(res['color'], 0, 1); col = np.where(col <= .0031308, col * 12.92, 1.055 * col ** (1 / 2.4) - .055)  # float bake is linear
    h = res['height'][..., 0]
    gy, gx = np.gradient(np.pad(h, 1, mode='wrap'))[0][1:-1, 1:-1], np.gradient(np.pad(h, 1, mode='wrap'))[1][1:-1, 1:-1]
    k = 6.0; nx, ny, nz = -gx * k * RES / 256, gy * k * RES / 256, np.ones_like(h)
    l = np.sqrt(nx * nx + ny * ny + nz * nz); nrm = np.stack([nx / l, ny / l, nz / l], -1) * .5 + .5
    np.save(os.path.join(HERE, name + '_color.npy'), (col * 255 + .5).astype(np.uint8))   # PNGs written by npy2png (Blender has no PIL)
    np.save(os.path.join(HERE, name + '_normal.npy'), (nrm * 255 + .5).astype(np.uint8))
    print('TEX', name)

def ramp(nt, src, stops):
    r = nt.nodes.new('ShaderNodeValToRGB'); e = r.color_ramp.elements
    for i, (p, c) in enumerate(stops):
        el = e[i] if i < 2 else e.new(p); el.position = p; el.color = (*c, 1)
    nt.links.new(src, r.inputs[0]); return r.outputs[0]
def mul(nt, a, b, op='MULTIPLY', f=1):
    m = nt.nodes.new('ShaderNodeMix'); m.data_type = 'RGBA'; m.blend_type = op; m.inputs['Factor'].default_value = f
    nt.links.new(a, m.inputs[6]); nt.links.new(b, m.inputs[7]); return m.outputs[2]
def add(nt, a, b, wa=1, wb=1):
    m1 = nt.nodes.new('ShaderNodeMath'); m1.operation = 'MULTIPLY_ADD'; nt.links.new(a, m1.inputs[0]); m1.inputs[1].default_value = wa
    m2 = nt.nodes.new('ShaderNodeMath'); m2.operation = 'MULTIPLY'; nt.links.new(b, m2.inputs[0]); m2.inputs[1].default_value = wb
    nt.links.new(m2.outputs[0], m1.inputs[2]); return m1.outputs[0]

def grass(nt):  # warm green meadow: big patches, small clumps, fine blade speckle, dry tips
    big = tex4(nt, 'noise', 3, Scale=1, Detail=3); mid = tex4(nt, 'noise', 14, Scale=1, Detail=6); fine = tex4(nt, 'noise', 90, Scale=1, Detail=2)
    base = ramp(nt, big, [(.3, (.085, .16, .035)), (.7, (.15, .24, .06))])
    clump = ramp(nt, mid, [(.35, (.75, .78, .7)), (.65, (1.15, 1.1, .95))])
    blade = ramp(nt, fine, [(.4, (.7, .72, .65)), (.62, (1.25, 1.2, 1.0))])
    dry = ramp(nt, tex4(nt, 'noise', 6, Scale=1, Detail=4), [(.55, (1, 1, 1)), (.75, (1.35, 1.15, .8))])
    return mul(nt, mul(nt, mul(nt, base, clump), blade), dry), add(nt, mid, fine, .5, .5)

def dirt(nt):  # packed earth with pebbles and darker damp patches
    big = tex4(nt, 'noise', 4, Scale=1, Detail=5); fine = tex4(nt, 'noise', 70, Scale=1, Detail=3)
    peb = tex4(nt, 'voronoi', 40, Scale=1)
    base = ramp(nt, big, [(.3, (.12, .075, .04)), (.7, (.24, .16, .09))])
    grit = ramp(nt, fine, [(.35, (.8, .8, .8)), (.65, (1.15, 1.12, 1.08))])
    stones = ramp(nt, peb, [(.06, (1.9, 1.85, 1.75)), (.12, (1, 1, 1))])
    hgt = add(nt, ramp(nt, peb, [(.06, (1, 1, 1)), (.12, (0, 0, 0))]), fine, .6, .4)
    return mul(nt, mul(nt, base, grit), stones), hgt

def rock(nt):  # grey cliff stone: horizontal strata, cracks, lichen tint
    big = tex4(nt, 'noise', 3, Scale=1, Detail=8, Roughness=.6); fine = tex4(nt, 'noise', 40, Scale=1, Detail=4)
    crack = tex4(nt, 'voronoi', 3.5, Scale=1, feature='DISTANCE_TO_EDGE')
    base = ramp(nt, big, [(.3, (.16, .15, .14)), (.7, (.30, .29, .27))])
    grain = ramp(nt, fine, [(.3, (.8, .8, .8)), (.7, (1.15, 1.15, 1.12))])
    cracks = ramp(nt, crack, [(.0, (.45, .45, .45)), (.025, (1, 1, 1))])
    lichen = ramp(nt, tex4(nt, 'noise', 7, Scale=1, Detail=5), [(.6, (1, 1, 1)), (.72, (1.05, 1.15, .8))])
    hgt = add(nt, big, ramp(nt, crack, [(.0, (0, 0, 0)), (.05, (1, 1, 1))]), .6, .4)
    return mul(nt, mul(nt, mul(nt, base, grain), cracks), lichen), hgt

for fn, nm in ((grass, 'Grass'), (dirt, 'Dirt'), (rock, 'Rock')): bake(fn, nm)
