# Pack an exported mesh (JSON from realkit.bake_export) into a lossless RGB PNG so Studio can rebuild it
# from an uploaded image (EditableImage -> EditableMesh) instead of a megabyte of script text.
# Layout (bytes, read in order from pixel 0, RGB only, alpha always 255):
#   "IVM1", nV u32, nI u32, pos 3*nV u16 ((p+128)/256), uv 2*nV u16, idx nI u32 (u16 if nV<65536)
# Normals are dropped: every vertex already belongs to one flat face, so Studio's computed normals match.
import json, struct, sys, math
from PIL import Image
src, dst = sys.argv[1], sys.argv[2]
d = json.load(open(src)); V, U, I = d['v'], d['u'], d['i']
nV, nI = len(V) // 3, len(I)
q = lambda x, lo, span: max(0, min(65535, round((x - lo) / span * 65535)))
b = bytearray(b'IVM1') + struct.pack('<II', nV, nI)
assert max(abs(x) for x in V) < 128, 'model must fit within +-128 studs'
assert max(I) < nV, 'index out of range'
b += struct.pack('<%dH' % (3 * nV), *[q(x, -128, 256) for x in V])
b += struct.pack('<%dH' % (2 * nV), *[q(x, 0, 1) for x in U])
b += struct.pack(('<%dH' if nV < 65536 else '<%dI') % nI, *I)
px = math.ceil(len(b) / 3); w = math.ceil(math.sqrt(px)); h = math.ceil(px / w)
assert w <= 1024 and h <= 1024, 'too big for one image'
b += bytes(w * h * 3 - len(b))
rgb = Image.frombytes('RGB', (w, h), bytes(b)); rgba = rgb.convert('RGBA'); rgba.save(dst)
# self-check: read it back
r = Image.open(dst).convert('RGB').tobytes(); assert r[:len(b)] == bytes(b)
print('packed', nV, 'verts', nI // 3, 'tris ->', w, 'x', h)
