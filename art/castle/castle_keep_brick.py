# IRONVALE default castle (brick pipeline, static, copied from lihfolk gate_brick.py).
# Footprint 16 x 16 units (40 studs; the skin is fitted to the map castle's own bounds in Studio), ~45 studs tall.
# Curtain wall with crenels, 4 corner towers with stepped roofs, gatehouse with arch + portcullis, central keep
# with glowing windows, banners. Team colour = glow kind 3 (exported as *_glow3, imported as _TeamCloth).
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.expanduser('~/.claude/skills/lihfolk-stud-voxel/scripts'))
from bld import Grid, hx
import numpy as np, brick_rig
# Roblox reads COLOR_0 as sRGB, so the exporter's linear colours rendered near-black in Studio. Pre-encode once
# more so the file holds the sRGB values (the Blender preview renders washed out; Studio shows the real colours).
_export = brick_rig.export
def _srgb_export(ID, OUT, lo, kind, col, *a, **k):
    col = np.where(col > .0031308, 1.055 * np.clip(col, 0, 1) ** (1 / 2.4) - .055, 12.92 * col)
    return _export(ID, OUT, lo, kind, col, *a, **k)
ICON = os.environ.get('CASTLE_ICON') == '1'   # store icon render: real preview colours, blue team, warm windows
if not ICON: brick_rig.export = _srgb_export
if ICON:
    import bpy
    @bpy.app.handlers.persistent
    def _icon_frame(scene, *_):
        scene.render.film_transparent = True; scene.render.resolution_x = scene.render.resolution_y = 1024
    bpy.app.handlers.render_pre.append(_icon_frame)

STONE, STONED, STONEL = '8a8f99', '565a63', 'b0b5be'
WOOD, WOODD, IRON, GOLD = '8a5a32', '5a341b', '3a3d45', 'f2b630'
TEAM = 'ffffff'                                      # white: Studio's _TeamCloth Color is the team colour
if ICON: TEAM = '2d6ed2'
GLOW = {2: hx('ffb347' if ICON else 'ffffff'), 3: hx(TEAM)}            # white: windows take the Neon Color set in Studio
F = 3

g = Grid(16, 22, 16, R=F)
g.box(-8, 8, 0, 1, -8, 8, STONED, pat='stone')                         # plinth
g.box(-6, 6, 1, 2, -6, 6, '6e6a62')                                    # courtyard floor
# curtain walls between the towers, crenels on top
for a, b, c, d in ((-5, 5, -7, -6), (-5, 5, 6, 7), (-7, -6, -5, 5), (6, 7, -5, 5)):
    g.box(a, b, 1, 6, c, d, STONE, pat='stone')
    g.box(a, b, 6, 7, c, d, STONEL, pat='stone')                       # walk band
for i in range(-5, 5):
    if i % 2 == 0:
        for z in (-7, 6): g.box(i, i + 1, 7, 8, z, z + 1, STONE, pat='stone')
        for x in (-7, 6): g.box(x, x + 1, 7, 8, i, i + 1, STONE, pat='stone')
# corner towers 4 x 4 units, battered foot, corbel band, stepped team roof
for sx in (-1, 1):
    for sz in (-1, 1):
        x0, x1 = (4, 8) if sx > 0 else (-8, -4)
        z0, z1 = (4, 8) if sz > 0 else (-8, -4)
        g.box(x0, x1, 1, 10, z0, z1, STONE, pat='stone')
        g.box(x0, x1, 1, 2, z0, z1, STONED, pat='stone')
        g.box(x0, x1, 10, 11, z0, z1, STONEL, pat='stone')
        cx, cz = (x0 + x1) * F // 2, (z0 + z1) * F // 2               # tower centre, fine
        for i in range(12):                                            # stepped pyramid roof
            r = 7 - i * 7 // 12
            g.fbox(cx - r, cx + r, 33 + i, 34 + i, cz - r, cz + r, TEAM, k=3)
        g.fbox(cx - 1, cx + 1, 45, 49, cz - 1, cz + 1, GOLD)           # finial
        for yy in (12, 21):                                            # arrow slits on the two outward faces
            zf = cz + sz * 6; lo, hi = (zf - 1, zf) if sz > 0 else (zf, zf + 1)
            g.fcut(cx - 1, cx + 1, yy, yy + 6, lo, hi)
            xf = cx + sx * 6; lo, hi = (xf - 1, xf) if sx > 0 else (xf, xf + 1)
            g.fcut(lo, hi, yy, yy + 6, cz - 1, cz + 1)
# central keep with a stepped team roof and gold ridge
g.box(-3, 3, 2, 16, -1, 5, STONE, pat='stone')
g.box(-3, 3, 16, 17, -1, 5, STONEL, pat='stone')
for i in range(10):
    w = 10 - i
    g.fbox(-w, w, 51 + i, 52 + i, -3 + i // 2, 15 - i // 2, TEAM, k=3)
g.fbox(-1, 1, 61, 63, 2, 10, GOLD)
kz = -1 * F                                                            # keep front face, fine z
for wx in (-6, 3):
    for wy in (30, 40):
        g.window(wx, wx + 3, wy, wy + 5, kz, STONEL)
g.fcut(-3, 3, 6, 15, kz, kz + 2)                                       # keep door
for x in range(-3, 3): g.fbox(x, x + 1, 6, 15, kz + 2, kz + 3, WOOD if x % 2 else WOODD)
# banners on the keep front: team cloth with a gold band, hanging from an iron rod
for bx in (-9, 6):
    g.fbox(bx - 1, bx + 4, 48, 49, kz - 2, kz - 1, IRON)
    g.fbox(bx, bx + 3, 34, 48, kz - 1, kz, TEAM, k=3)
    g.fbox(bx, bx + 3, 44, 45, kz - 2, kz - 1, GOLD)
# gatehouse on the front wall, arch, portcullis, crest
g.box(-3, 3, 1, 9, -8, -5, STONE, pat='stone')
g.box(-3, 3, 9, 10, -8, -5, STONEL, pat='stone')
for x in range(-3, 3, 2): g.box(x, x + 1, 10, 11, -8, -7, STONE, pat='stone')
zf = -8 * F
for y in range(3, 20):                                                 # arch through the gatehouse, round top
    hw = 5 if y < 14 else int(max(0, 25 - (y - 14) ** 2 * 1.3) ** .5)
    if hw: g.fcut(-hw, hw, y, y + 1, zf, -5 * F)
for y in range(3, 22):                                                 # voussoirs
    hw = 7 if y < 14 else int(max(0, 49 - (y - 14) ** 2 * 1.2) ** .5)
    hi = 5 if y < 14 else int(max(0, 25 - (y - 14) ** 2 * 1.3) ** .5)
    if hw > hi:
        c = hx(STONEL) * (.75 if y % 3 == 0 else 1)
        g.fbox(-hw, -hi, y, y + 1, zf - 1, zf, c); g.fbox(hi, hw, y, y + 1, zf - 1, zf, c)
for x in range(-5, 5, 2): g.fbox(x, x + 1, 10, 18, zf + 2, zf + 3, IRON)   # portcullis, half raised
for y in range(10, 18, 2): g.fbox(-5, 5, y, y + 1, zf + 2, zf + 3, IRON)
g.fbox(-2, 2, 22, 26, zf - 2, zf - 1, GOLD)                             # crest
g.fbox(-1, 1, 23, 25, zf - 3, zf - 2, TEAM, k=3)
g.export('CastleKeep', HERE, glow=GLOW)
