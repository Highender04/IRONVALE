# Beaver: low chunky loaf, big flat crosshatched paddle tail, two white buck teeth, light muzzle, tiny round ears.
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from petkit import *
GLOW = set()
NAME = 'Beaver'; PALETTE = palette(NAME)
BONES = bones((0, -0.40, 0.50)); HEAD = dict(scale=1.3, pivot=(0, -0.40, 0.50), bones=('head',))


def build(K):
    span, sym = K.span, K.sym
    span(-0.36, 0.40, -0.26, 0.26, 0.16, 0.22, 'B4', 'body')        # belly
    span(-0.42, 0.46, -0.36, 0.36, 0.22, 0.62, 'B1', 'body')        # core loaf
    sym(-0.34, 0.38, 0.36, 0.40, 0.28, 0.56, 'B3', 'body')          # side step
    span(-0.36, 0.40, -0.30, 0.30, 0.62, 0.68, 'B2', 'body')        # back
    span(-0.24, 0.30, -0.20, 0.20, 0.68, 0.71, 'B2', 'body')
    span(0.46, 0.52, -0.28, 0.28, 0.28, 0.58, 'B1', 'body')         # round rump
    span(-0.48, -0.42, -0.24, 0.24, 0.28, 0.56, 'B2', 'body')       # chest
    span(0.50, 1.00, -0.22, 0.22, 0.08, 0.16, 'A1', 'body')         # paddle tail
    span(0.56, 0.94, -0.26, 0.26, 0.09, 0.15, 'A1', 'body')
    span(1.00, 1.04, -0.16, 0.16, 0.09, 0.15, 'A1', 'body')
    for y in (0.62, 0.74, 0.86):
        span(y - 0.014, y + 0.014, -0.20, 0.20, 0.16, 0.165, 'A2', 'body')
    for x in (-0.1, 0.1):
        span(0.54, 0.96, x - 0.014, x + 0.014, 0.16, 0.165, 'A2', 'body')
    for sx in (1, -1):                                              # 4 short legs, wide paws, pale claws
        for y0, y1 in ((-0.34, -0.18), (0.26, 0.42)):
            span(y0, y1, 0.16 * sx, 0.32 * sx, 0.06, 0.24, 'L1', 'body')
            span(y0 - 0.03, y1 + 0.01, 0.15 * sx, 0.33 * sx, 0.0, 0.06, 'L1', 'body')
            for dx in (0.18, 0.24, 0.30):
                span(y0 - 0.05, y0 - 0.03, (dx - 0.012) * sx, (dx + 0.012) * sx, 0.0, 0.04, 'K1', 'body')
    span(-0.52, -0.36, -0.22, 0.22, 0.44, 0.62, 'B1', 'head')       # neck
    span(-0.80, -0.38, -0.30, 0.30, 0.48, 0.86, 'B1', 'head')       # skull
    span(-0.74, -0.44, -0.24, 0.24, 0.86, 0.90, 'B2', 'head')       # crown
    sym(-0.78, -0.46, 0.30, 0.35, 0.50, 0.74, 'B3', 'head')          # cheeks
    span(-0.92, -0.80, -0.18, 0.18, 0.48, 0.66, 'B2', 'head')       # light muzzle
    span(-0.95, -0.92, -0.07, 0.07, 0.60, 0.66, 'L1', 'head')       # nose
    span(-0.93, -0.90, -0.065, 0.065, 0.36, 0.48, 'K1', 'head')     # buck teeth
    span(-0.935, -0.93, -0.006, 0.006, 0.36, 0.48, 'K2', 'head')
    for sx in (1, -1):                                              # small round ears
        span(-0.58, -0.48, 0.20 * sx, 0.32 * sx, 0.86, 0.96, 'A1', 'head')
        span(-0.585, -0.58, 0.23 * sx, 0.29 * sx, 0.88, 0.94, 'B4', 'head')
    eyes(K, -0.80, 0.17, 0.11, 0.70, 0.11)


PREVIEW = dict(target=(0, 0.1, 0.5), ortho=2.6, shots=[('Idle', 20), ('Idle', 60)], loop='Idle')
