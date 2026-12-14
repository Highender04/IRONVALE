# IRONVALE home-screen mode icons (brick pipeline, static). One model per run:
#   blender -b --factory-startup --python mode_icons_brick.py -- render <Name>
# Names: Clash (Multiplayer), Crown (Singleplayer), Siege (Beat This Siege), Sandbox (Army Sandbox), Brazier (Survival).
# Renders out_<Name>/render/<Name>_tex.png as a 512 px picture with a transparent background (render_pre hook).
import os, sys, math
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.expanduser('~/.claude/skills/lihfolk-stud-voxel/scripts'))
import bpy
from bld import Grid, hx

@bpy.app.handlers.persistent
def _icon_frame(scene, *_):
    scene.render.film_transparent = True
    scene.render.resolution_x = scene.render.resolution_y = 512
bpy.app.handlers.render_pre.append(_icon_frame)

STEEL, STEELD, GOLD, GOLDD = 'd7dce3', '8f97a3', 'f2b630', 'b07a1a'
BLUE, RED, WOOD, WOODD = '2d6ed2', 'c8322d', '8a5a32', '5a341b'
STONE, STONED, STONEL = '8a8f99', '565a63', 'b0b5be'

def sword(g, ang, hilt, z0):
    """a sword in the x/y plane, tilted ang radians, blade up; fine units, centred at x=0, y=20."""
    ca, sa = math.cos(ang), math.sin(ang)
    def local(x, y):                               # rotate the world point into the sword frame
        dx, dy = x, y - 20
        return dx * ca + dy * sa, -dx * sa + dy * ca
    def blade(x, y, z):
        u, v = local(x, y); return (abs(u) <= 1.6 - np.maximum(0, v - 14) * .25) & (v > -4) & (v < 20) & (z >= z0) & (z < z0 + 2)
    def guard(x, y, z):
        u, v = local(x, y); return (abs(u) <= 6) & (v > -6) & (v <= -4) & (z >= z0 - 1) & (z < z0 + 3)
    def grip(x, y, z):
        u, v = local(x, y); return (abs(u) <= 1) & (v > -13) & (v <= -6) & (z >= z0) & (z < z0 + 2)
    def pommel(x, y, z):
        u, v = local(x, y); return (abs(u) <= 2) & (v > -16) & (v <= -13) & (z >= z0 - 1) & (z < z0 + 3)
    g.fshape(blade, lambda x, y, z: np.where((np.abs(local(x, y)[0]) < .6)[:, None], hx(STEELD), hx(STEEL)))
    g.fshape(guard, GOLD); g.fshape(grip, hilt); g.fshape(pommel, GOLD)

def build(name):
    if name == 'Clash':                            # two swords crossed: blue hilt and red hilt
        g = Grid(14, 14, 4, R=3)
        sword(g, .62, BLUE, -2); sword(g, -.62, RED, 1)
    elif name == 'Crown':
        g = Grid(10, 7, 10, R=3)
        def band(x, y, z): r = np.hypot(x, z); return (r <= 13) & (r > 10) & (y < 7)
        g.fshape(band, lambda x, y, z: np.where((y < 2)[:, None], hx(GOLDD), hx(GOLD)))
        for i in range(6):                         # six points with a ball on each
            a = i * math.pi / 3 + math.pi / 6; cx, cz = round(11.5 * math.sin(a)), round(-11.5 * math.cos(a))
            for k in range(7):
                w = max(0, 2 - k // 3)
                g.fbox(cx - w - 1, cx + w + 1, 7 + k, 8 + k, cz - w - 1, cz + w + 1, GOLD)
            g.fbox(cx - 1, cx + 1, 14, 17, cz - 1, cz + 1, 'ffe08a')
        for gx, col in ((-7, BLUE), (0, RED), (7, BLUE)):   # gems on the front of the band
            gz = -round((13 ** 2 - gx ** 2) ** .5)
            g.fbox(gx - 2, gx + 2, 2, 6, gz - 1, gz + 1, col)
    elif name == 'Siege':                          # stone tower with crenels, red roof, a crack and a lit window
        g = Grid(8, 14, 8, R=3)
        g.box(-3, 3, 0, 9, -3, 3, STONE, pat='stone')
        g.box(-3, 3, 0, 1, -3, 3, STONED, pat='stone')
        g.box(-4, 4, 9, 10, -4, 4, STONEL, pat='stone')
        for i in range(-4, 4):
            if i % 2 == 0:
                for z in (-4, 3): g.box(i, i + 1, 10, 11, z, z + 1, STONE, pat='stone')
                for x in (-4, 3): g.box(x, x + 1, 10, 11, i, i + 1, STONE, pat='stone')
        for i in range(9):
            r = 8 - i
            g.fbox(-r, r, 33 + i, 34 + i, -r, r, RED)
        g.fbox(-1, 1, 42, 46, -1, 1, GOLD)
        for k in range(8):                         # zigzag crack down the front
            x = (k % 3) - 1; g.fcut(x, x + 1, 22 - k * 2, 24 - k * 2, -9, -8)
        g.window(-2, 2, 14, 19, -9, STONEL)
    elif name == 'Sandbox':                        # heater shield split blue/red, gold rim, sword behind
        g = Grid(10, 14, 4, R=3)
        sword(g, 0, WOODD, 3)
        def width(y): return np.where(y > 10, 11, 11 * np.clip(y / 10, 0, 1) ** .7)
        def shield(x, y, z): return (np.abs(x) <= width(y)) & (y > 1) & (y < 32) & (z >= -1) & (z < 2)
        def paint(x, y, z):
            rim = (np.abs(x) > width(y) - 1.5) | (y > 30.5) | (y < 3)
            side = np.where((x < 0)[:, None], hx(BLUE), hx(RED))
            return np.where(rim[:, None], hx(GOLD), side)
        g.fshape(shield, paint)
        g.fbox(-3, 3, 15, 21, -2, -1, GOLD)                # boss
    elif name == 'Brazier':                        # stone bowl on a stepped foot, stepped flame with hot core
        g = Grid(9, 12, 9, R=3)
        for y, r in ((0, 8), (1, 7), (2, 4), (3, 4), (4, 4), (5, 6), (6, 9), (7, 10), (8, 11), (9, 11)):
            g.fbox(-r, r, y, y + 1, -r, r, STONED if y < 5 else STONE)
        g.fcut(-9, 9, 8, 10, -9, 9)
        g.fbox(-9, 9, 8, 9, -9, 9, '3a2a20')               # coals
        for i in range(14):
            r = max(1, round(8 * (1 - i / 14) ** .7))
            g.fbox(-r, r, 9 + i, 10 + i, -r, r, 'ff7a1a' if i < 7 else 'ffb347')
        g.fbox(-3, 3, 9, 15, -3, 3, 'fff1b0')
    else:
        raise SystemExit('unknown icon ' + name)
    g.export(name, HERE)

argv = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
build(next(a for a in argv if a != 'render'))
