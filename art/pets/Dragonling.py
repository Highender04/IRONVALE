# Dragonling: chunky baby dragon, banded belly plates, bat wings raised on the back, horns, back spikes, spade tail.
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from petkit import *
GLOW = set()
NAME = 'Dragonling'; PALETTE = palette(NAME)
BONES = bones((0, -0.40, 0.70)); HEAD = dict(scale=1.3, pivot=(0, -0.40, 0.70), bones=('head',))


def build(K):
    span, sym = K.span, K.sym
    span(-0.30, 0.36, -0.22, 0.22, 0.20, 0.26, 'A1', 'body')        # belly
    span(-0.36, 0.42, -0.30, 0.30, 0.26, 0.70, 'B1', 'body')        # core
    span(-0.42, -0.36, -0.22, 0.22, 0.30, 0.68, 'A1', 'body')       # chest plates
    for z in (0.40, 0.52, 0.64):
        span(-0.425, -0.42, -0.22, 0.22, z, z + 0.015, 'A2', 'body')
    sym(-0.28, 0.34, 0.30, 0.34, 0.32, 0.62, 'B3', 'body')          # side step
    span(-0.30, 0.36, -0.24, 0.24, 0.70, 0.76, 'B2', 'body')        # back
    for y in (-0.22, 0.0, 0.22):                                    # back spikes
        span(y - 0.05, y + 0.05, -0.04, 0.04, 0.76, 0.84, 'A1', 'body')
        span(y - 0.03, y + 0.03, -0.03, 0.03, 0.84, 0.88, 'A1', 'body')
    for sx in (1, -1):
        span(-0.10, 0.06, 0.28 * sx, 0.36 * sx, 0.68, 0.80, 'B3', 'body')      # wing: shoulder, spar, membrane, scallops
        span(-0.08, 0.0, 0.36 * sx, 0.44 * sx, 0.76, 1.12, 'B3', 'body')
        span(0.0, 0.30, 0.38 * sx, 0.42 * sx, 0.82, 1.08, 'L1', 'body')
        span(0.30, 0.46, 0.38 * sx, 0.42 * sx, 0.88, 1.02, 'L1', 'body')
        span(0.0, 0.10, 0.38 * sx, 0.42 * sx, 0.76, 0.82, 'L1', 'body')
        span(0.16, 0.26, 0.38 * sx, 0.42 * sx, 0.78, 0.82, 'L1', 'body')
        span(0.0, 0.03, 0.375 * sx, 0.425 * sx, 0.80, 1.10, 'B3', 'body')
        span(0.28, 0.31, 0.375 * sx, 0.425 * sx, 0.84, 1.08, 'B3', 'body')
        span(-0.10, -0.04, 0.38 * sx, 0.44 * sx, 1.12, 1.17, 'K1', 'body')
        for y0, y1 in ((-0.32, -0.16), (0.24, 0.40)):                          # legs, darker feet, claws
            span(y0, y1, 0.14 * sx, 0.30 * sx, 0.06, 0.30, 'B1', 'body')
            span(y0 - 0.03, y1 + 0.01, 0.13 * sx, 0.31 * sx, 0.0, 0.06, 'B3', 'body')
            for dx in (0.16, 0.22, 0.28):
                span(y0 - 0.06, y0 - 0.03, (dx - 0.015) * sx, (dx + 0.015) * sx, 0.0, 0.04, 'K1', 'body')
    span(0.42, 0.62, -0.12, 0.12, 0.30, 0.50, 'B1', 'body')         # tail, tapering down to the spade
    span(0.62, 0.82, -0.09, 0.09, 0.20, 0.36, 'B1', 'body')
    span(0.82, 0.96, -0.07, 0.07, 0.16, 0.28, 'B3', 'body')
    span(0.96, 1.08, -0.14, 0.14, 0.18, 0.26, 'A1', 'body')
    span(1.08, 1.14, -0.07, 0.07, 0.19, 0.25, 'A1', 'body')
    span(0.50, 0.56, -0.03, 0.03, 0.50, 0.56, 'A1', 'body')
    span(0.70, 0.76, -0.03, 0.03, 0.36, 0.42, 'A1', 'body')
    span(-0.52, -0.34, -0.18, 0.18, 0.64, 0.84, 'B1', 'head')       # neck
    span(-0.76, -0.36, -0.26, 0.26, 0.76, 1.06, 'B1', 'head')       # skull
    span(-0.70, -0.42, -0.20, 0.20, 1.06, 1.10, 'B2', 'head')       # crown
    span(-0.92, -0.76, -0.16, 0.16, 0.76, 0.92, 'B1', 'head')       # snout
    span(-0.90, -0.76, -0.12, 0.12, 0.92, 0.95, 'B2', 'head')
    span(-0.90, -0.74, -0.14, 0.14, 0.72, 0.76, 'A1', 'head')       # jaw
    for sx in (1, -1):
        span(-0.925, -0.92, 0.05 * sx, 0.09 * sx, 0.86, 0.90, 'B4', 'head')     # nostrils
        span(-0.905, -0.90, 0.08 * sx, 0.11 * sx, 0.70, 0.74, 'K1', 'head')     # little fangs
        span(-0.54, -0.44, 0.14 * sx, 0.22 * sx, 1.06, 1.18, 'K1', 'head')      # horns sweeping back
        span(-0.48, -0.38, 0.16 * sx, 0.22 * sx, 1.18, 1.26, 'K1', 'head')
        span(-0.42, -0.34, 0.17 * sx, 0.21 * sx, 1.26, 1.32, 'K2', 'head')
        span(-0.50, -0.40, 0.26 * sx, 0.34 * sx, 0.94, 1.04, 'A1', 'head')      # ear frills
    eyes(K, -0.76, 0.15, 0.11, 0.96, 0.10)


PREVIEW = dict(target=(0, 0.1, 0.65), ortho=2.6, shots=[('Idle', 20), ('Idle', 60)], loop='Idle')
