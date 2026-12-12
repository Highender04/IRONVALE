# Hen: plump upright egg body, tall stepped tail fan, red comb + wattle, short beak, orange legs with 3 toes.
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from petkit import *
GLOW = set()
NAME = 'Hen'; PALETTE = palette(NAME)
BONES = bones((0, -0.26, 0.80)); HEAD = dict(scale=1.3, pivot=(0, -0.26, 0.80), bones=('head',))


def build(K):
    span, sym = K.span, K.sym
    span(-0.30, 0.26, -0.26, 0.26, 0.24, 0.30, 'B4', 'body')        # belly
    span(-0.36, 0.34, -0.34, 0.34, 0.30, 0.80, 'B1', 'body')        # core egg
    span(-0.44, -0.36, -0.26, 0.26, 0.36, 0.74, 'B2', 'body')       # puffed chest
    span(-0.48, -0.44, -0.16, 0.16, 0.42, 0.66, 'B2', 'body')
    sym(-0.28, 0.26, 0.34, 0.38, 0.36, 0.74, 'B3', 'body')          # side step
    span(-0.26, 0.30, -0.28, 0.28, 0.80, 0.86, 'B2', 'body')        # back top
    for sx in (1, -1):                                              # folded wings, darker tips sweeping back
        span(-0.22, 0.28, 0.38 * sx, 0.44 * sx, 0.44, 0.74, 'B3', 'body')
        span(-0.16, 0.24, 0.38 * sx, 0.44 * sx, 0.74, 0.78, 'B2', 'body')
        span(0.10, 0.38, 0.38 * sx, 0.43 * sx, 0.36, 0.48, 'B4', 'body')
        for z in (0.52, 0.62):
            span(-0.14, 0.26, 0.44 * sx, 0.45 * sx, z, z + 0.03, 'B2', 'body')
    span(0.34, 0.48, -0.26, 0.26, 0.50, 0.98, 'B1', 'body')         # big tail fan, stepping up and back
    span(0.42, 0.58, -0.24, 0.24, 0.92, 1.18, 'B2', 'body')
    span(0.50, 0.64, -0.20, 0.20, 1.14, 1.30, 'B1', 'body')
    span(0.56, 0.66, -0.14, 0.14, 1.28, 1.36, 'B2', 'body')
    sym(0.40, 0.62, 0.24, 0.27, 0.70, 1.20, 'B3', 'body')            # fan side feathers
    for x in (-0.12, 0.0, 0.12):
        span(0.585, 0.59, x - 0.02, x + 0.02, 0.96, 1.16, 'B3', 'body')   # feather lines on the back face
    span(-0.40, -0.16, -0.18, 0.18, 0.80, 0.92, 'B1', 'head')       # neck
    span(-0.50, -0.14, -0.22, 0.22, 0.92, 1.26, 'B1', 'head')       # skull
    span(-0.44, -0.20, -0.18, 0.18, 1.26, 1.30, 'B2', 'head')       # crown
    sym(-0.46, -0.18, 0.22, 0.25, 0.96, 1.20, 'B3', 'head')          # cheek step
    span(-0.46, -0.16, -0.05, 0.05, 1.28, 1.33, 'A1', 'head')       # comb: base + 3 bumps
    span(-0.44, -0.36, -0.05, 0.05, 1.33, 1.42, 'A1', 'head')
    span(-0.34, -0.26, -0.05, 0.05, 1.33, 1.47, 'A1', 'head')
    span(-0.24, -0.18, -0.05, 0.05, 1.33, 1.40, 'A1', 'head')
    span(-0.60, -0.50, -0.08, 0.08, 1.02, 1.12, 'K1', 'head')       # beak
    span(-0.66, -0.60, -0.05, 0.05, 1.03, 1.09, 'K2', 'head')
    span(-0.56, -0.50, -0.05, 0.05, 0.88, 1.02, 'A1', 'head')       # wattle
    eyes(K, -0.50, 0.15, 0.09, 1.11, 0.10)
    for sx in (1, -1):                                              # legs + 3 forward toes
        span(-0.08, 0.04, 0.10 * sx, 0.18 * sx, 0.06, 0.26, 'L1', 'body')
        span(-0.10, 0.06, 0.08 * sx, 0.20 * sx, 0.0, 0.06, 'L1', 'body')
        for dx in (0.08, 0.14, 0.20):
            span(-0.22, -0.10, (dx - 0.022) * sx, (dx + 0.022) * sx, 0.0, 0.045, 'L1', 'body')


PREVIEW = dict(target=(0, 0, 0.75), ortho=2.4, shots=[('Idle', 20), ('Idle', 60)], loop='Idle')
