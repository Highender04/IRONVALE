# Hawk: tall upright raptor, pale head with a dark brow ridge (fierce look), hooked beak, streaked chest, long folded wings.
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from petkit import *
GLOW = set()
NAME = 'Hawk'; PALETTE = palette(NAME)
BONES = bones((0, -0.08, 0.92)); HEAD = dict(scale=1.25, pivot=(0, -0.08, 0.92), bones=('head',))


def build(K):
    span, sym = K.span, K.sym
    span(-0.26, 0.26, -0.28, 0.28, 0.24, 0.30, 'B4', 'body')        # belly
    span(-0.34, 0.32, -0.36, 0.36, 0.30, 0.86, 'B1', 'body')        # core
    span(-0.40, -0.34, -0.26, 0.26, 0.34, 0.80, 'A1', 'body')       # pale chest
    span(-0.43, -0.40, -0.18, 0.18, 0.40, 0.72, 'A1', 'body')
    for z in (0.46, 0.56, 0.66):                                    # chest streaks
        for x in (-0.09, 0.09):
            span(-0.435, -0.43, x - 0.02, x + 0.02, z, z + 0.045, 'B3', 'body')
    span(-0.28, 0.28, -0.32, 0.32, 0.86, 0.92, 'B2', 'body')        # shoulders
    for sx in (1, -1):                                              # long folded wings, crossing over the tail
        span(-0.26, 0.40, 0.36 * sx, 0.44 * sx, 0.34, 0.86, 'B3', 'body')
        span(-0.20, 0.34, 0.36 * sx, 0.44 * sx, 0.86, 0.90, 'B2', 'body')
        span(0.40, 0.66, 0.30 * sx, 0.38 * sx, 0.20, 0.50, 'B4', 'body')
        for z in (0.48, 0.62, 0.76):
            span(-0.16, 0.36, 0.44 * sx, 0.45 * sx, z, z + 0.03, 'B2', 'body')
    span(0.30, 0.46, -0.18, 0.18, 0.20, 0.40, 'B3', 'body')         # tail
    span(0.46, 0.62, -0.20, 0.20, 0.10, 0.26, 'B1', 'body')
    span(0.58, 0.63, -0.20, 0.20, 0.10, 0.26, 'A1', 'body')
    span(-0.28, 0.20, -0.26, 0.26, 0.88, 0.98, 'B1', 'head')        # neck
    span(-0.38, 0.22, -0.30, 0.30, 0.98, 1.32, 'A1', 'head')        # pale head
    span(-0.32, 0.16, -0.24, 0.24, 1.32, 1.38, 'A1', 'head')
    span(0.22, 0.26, -0.26, 0.26, 1.00, 1.28, 'A2', 'head')         # back of head
    span(-0.42, -0.38, -0.30, 0.30, 1.20, 1.26, 'B3', 'head')       # brow ridge
    sym(-0.42, -0.38, 0.06, 0.30, 1.26, 1.28, 'B3', 'head')
    span(-0.50, -0.38, -0.07, 0.07, 1.02, 1.16, 'K1', 'head')       # hooked beak
    span(-0.56, -0.50, -0.05, 0.05, 0.98, 1.14, 'K1', 'head')
    span(-0.58, -0.54, -0.035, 0.035, 0.92, 1.02, 'K2', 'head')
    span(-0.44, -0.38, -0.08, 0.08, 1.16, 1.19, 'K1', 'head')
    eyes(K, -0.38, 0.17, 0.11, 1.06, 0.12, blush=False)
    for sx in (1, -1):                                              # feathered legs, yellow feet, dark talons
        span(-0.12, 0.02, 0.10 * sx, 0.24 * sx, 0.10, 0.24, 'B2', 'body')
        span(-0.14, 0.0, 0.10 * sx, 0.24 * sx, 0.04, 0.10, 'L1', 'body')
        for dx in (0.11, 0.17, 0.23):
            span(-0.26, -0.14, (dx - 0.024) * sx, (dx + 0.024) * sx, 0.0, 0.05, 'L1', 'body')
            span(-0.29, -0.26, (dx - 0.015) * sx, (dx + 0.015) * sx, 0.0, 0.04, 'EY', 'body')


PREVIEW = dict(target=(0, 0, 0.8), ortho=2.6, shots=[('Idle', 20), ('Idle', 60)], loop='Idle')
