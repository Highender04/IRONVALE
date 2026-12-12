# Cat: slim body with tabby stripes, white chest and socks, short muzzle, tall triangle ears, long tail curling up.
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from petkit import *
GLOW = set()
NAME = 'Cat'; PALETTE = palette(NAME)
BONES = bones((0, -0.36, 0.66)); HEAD = dict(scale=1.35, pivot=(0, -0.36, 0.66), bones=('head',))


def build(K):
    span, sym = K.span, K.sym
    span(-0.28, 0.40, -0.22, 0.22, 0.22, 0.28, 'B4', 'body')        # belly
    span(-0.34, 0.44, -0.28, 0.28, 0.28, 0.64, 'B1', 'body')        # core
    sym(-0.26, 0.36, 0.28, 0.32, 0.34, 0.58, 'B3', 'body')          # side step
    span(-0.28, 0.40, -0.22, 0.22, 0.64, 0.70, 'B2', 'body')        # back
    span(-0.40, -0.34, -0.22, 0.22, 0.32, 0.66, 'A1', 'body')       # white chest
    for y in (-0.10, 0.10, 0.30):                                   # tabby stripes
        span(y - 0.03, y + 0.03, -0.22, 0.22, 0.70, 0.71, 'B4', 'body')
        sym(y - 0.03, y + 0.03, 0.32, 0.33, 0.42, 0.58, 'B4', 'body')
    for sx in (1, -1):                                              # legs + white socks
        for y0, y1 in ((-0.30, -0.16), (0.28, 0.42)):
            span(y0, y1, 0.10 * sx, 0.24 * sx, 0.08, 0.30, 'B1', 'body')
            span(y0 - 0.02, y1 + 0.01, 0.09 * sx, 0.25 * sx, 0.0, 0.08, 'L1', 'body')
    span(0.44, 0.62, -0.06, 0.06, 0.50, 0.60, 'B1', 'body')         # tail curling up and forward
    span(0.58, 0.68, -0.06, 0.06, 0.58, 0.84, 'B1', 'body')
    span(0.54, 0.66, -0.06, 0.06, 0.84, 0.96, 'B1', 'body')
    span(0.48, 0.56, -0.055, 0.055, 0.90, 0.99, 'B3', 'body')
    span(0.58, 0.68, -0.065, 0.065, 0.68, 0.71, 'B4', 'body')
    span(0.54, 0.66, -0.065, 0.065, 0.88, 0.91, 'B4', 'body')
    span(-0.48, -0.32, -0.18, 0.18, 0.62, 0.76, 'B1', 'head')       # neck
    span(-0.72, -0.32, -0.28, 0.28, 0.70, 1.04, 'B1', 'head')       # skull
    span(-0.66, -0.38, -0.22, 0.22, 1.04, 1.08, 'B2', 'head')       # crown
    sym(-0.68, -0.40, 0.28, 0.33, 0.72, 0.92, 'B2', 'head')          # cheek fluff
    span(-0.80, -0.72, -0.13, 0.13, 0.72, 0.84, 'A1', 'head')       # white muzzle
    span(-0.815, -0.80, -0.04, 0.04, 0.81, 0.85, 'K1', 'head')      # pink nose
    span(-0.805, -0.80, -0.006, 0.006, 0.74, 0.81, 'B4', 'head')
    for x in (-0.06, 0.0, 0.06):                                    # forehead stripes
        span(-0.725, -0.72, x - 0.014, x + 0.014, 0.97, 1.04, 'B4', 'head')
    for sx in (1, -1):
        for x0, x1, z0, z1 in ((0.08, 0.28, 1.04, 1.10), (0.11, 0.26, 1.10, 1.16), (0.14, 0.24, 1.16, 1.21), (0.17, 0.22, 1.21, 1.25)):
            span(-0.60, -0.48, x0 * sx, x1 * sx, z0, z1, 'B1', 'head')
        for x0, x1, z0, z1 in ((0.12, 0.24, 1.06, 1.12), (0.15, 0.22, 1.12, 1.18)):
            span(-0.605, -0.60, x0 * sx, x1 * sx, z0, z1, 'PK', 'head')
        for z in (0.77, 0.80):                                      # whiskers
            span(-0.805, -0.80, 0.14 * sx, 0.27 * sx, z, z + 0.008, 'WH', 'head')
    eyes(K, -0.72, 0.15, 0.11, 0.88, 0.12)


PREVIEW = dict(target=(0, 0, 0.65), ortho=2.4, shots=[('Idle', 20), ('Idle', 60)], loop='Idle')
