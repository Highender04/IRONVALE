# Ram: puffy cream wool body with bumps, dark face and legs, big curled horns with ridges, wool tuft on the forehead.
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from petkit import *
GLOW = set()
NAME = 'Ram'; PALETTE = palette(NAME)
BONES = bones((0, -0.46, 0.70)); HEAD = dict(scale=1.25, pivot=(0, -0.46, 0.70), bones=('head',))


def build(K):
    span, sym = K.span, K.sym
    span(-0.36, 0.38, -0.32, 0.32, 0.24, 0.30, 'B3', 'body')        # wool underside
    span(-0.44, 0.46, -0.40, 0.40, 0.30, 0.80, 'B1', 'body')        # wool core
    sym(-0.36, 0.38, 0.40, 0.45, 0.36, 0.74, 'B2', 'body')          # puffed sides
    span(-0.36, 0.40, -0.34, 0.34, 0.80, 0.88, 'B2', 'body')        # top
    span(-0.24, 0.28, -0.22, 0.22, 0.88, 0.92, 'B1', 'body')
    for y in (-0.22, 0.04, 0.30):                                   # wool bumps
        for x in (-0.19, 0.19):
            span(y - 0.08, y + 0.08, x - 0.08, x + 0.08, 0.88, 0.95, 'B2', 'body')
        sym(y - 0.07, y + 0.07, 0.45, 0.49, 0.44, 0.64, 'B2', 'body')
    span(0.46, 0.52, -0.34, 0.34, 0.36, 0.74, 'B1', 'body')         # rump
    span(-0.50, -0.44, -0.32, 0.32, 0.36, 0.76, 'B2', 'body')       # chest wool
    span(0.52, 0.60, -0.08, 0.08, 0.62, 0.74, 'B2', 'body')         # tail stub
    for sx in (1, -1):                                              # thin dark legs + hooves
        for y0, y1 in ((-0.34, -0.20), (0.24, 0.38)):
            span(y0, y1, 0.16 * sx, 0.28 * sx, 0.06, 0.30, 'L1', 'body')
            span(y0 - 0.01, y1 + 0.01, 0.15 * sx, 0.29 * sx, 0.0, 0.06, 'K2', 'body')
    span(-0.56, -0.40, -0.28, 0.28, 0.56, 0.86, 'B2', 'head')       # woolly neck
    span(-0.84, -0.46, -0.24, 0.24, 0.62, 0.98, 'A1', 'head')       # dark face
    span(-0.94, -0.84, -0.16, 0.16, 0.62, 0.78, 'A1', 'head')       # muzzle
    span(-0.92, -0.84, -0.12, 0.12, 0.78, 0.81, 'A2', 'head')
    sym(-0.945, -0.94, 0.04, 0.08, 0.70, 0.75, 'EY', 'head')         # nostrils
    span(-0.80, -0.50, -0.20, 0.20, 0.98, 1.06, 'B2', 'head')       # wool tuft
    span(-0.86, -0.80, -0.14, 0.14, 0.92, 1.04, 'B2', 'head')
    for sx in (1, -1):
        span(-0.66, -0.56, 0.24 * sx, 0.38 * sx, 0.84, 0.90, 'A1', 'head')      # ears out to the side
        span(-0.66, -0.52, 0.20 * sx, 0.32 * sx, 0.96, 1.08, 'K1', 'head')      # horn: up, out, back, down, forward
        span(-0.62, -0.40, 0.32 * sx, 0.44 * sx, 0.92, 1.06, 'K1', 'head')
        span(-0.44, -0.32, 0.36 * sx, 0.47 * sx, 0.72, 0.94, 'K1', 'head')
        span(-0.60, -0.44, 0.38 * sx, 0.47 * sx, 0.68, 0.80, 'K1', 'head')
        span(-0.68, -0.60, 0.37 * sx, 0.44 * sx, 0.72, 0.82, 'K2', 'head')
        for y in (-0.58, -0.50, -0.42):
            span(y - 0.012, y + 0.012, 0.44 * sx, 0.445 * sx, 0.94, 1.05, 'K2', 'head')
    eyes(K, -0.84, 0.13, 0.08, 0.84, 0.09, blush=False, sclera=True)


PREVIEW = dict(target=(0, 0, 0.65), ortho=2.6, shots=[('Idle', 20), ('Idle', 60)], loop='Idle')
