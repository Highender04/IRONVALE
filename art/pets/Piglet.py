# Piglet: round pink barrel, big flat snout disc with nostrils, floppy folded ears, curly tail, little split hooves.
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from petkit import *
GLOW = set()
NAME = 'Piglet'; PALETTE = palette(NAME)
BONES = bones((0, -0.42, 0.52)); HEAD = dict(scale=1.3, pivot=(0, -0.42, 0.52), bones=('head',))


def build(K):
    span, sym = K.span, K.sym
    span(-0.34, 0.36, -0.28, 0.28, 0.16, 0.22, 'B4', 'body')        # belly
    span(-0.42, 0.44, -0.36, 0.36, 0.22, 0.70, 'B1', 'body')        # barrel
    sym(-0.34, 0.36, 0.36, 0.40, 0.28, 0.64, 'B3', 'body')          # side step
    span(-0.34, 0.38, -0.30, 0.30, 0.70, 0.76, 'B2', 'body')        # back
    span(-0.22, 0.26, -0.20, 0.20, 0.76, 0.79, 'B2', 'body')
    span(0.44, 0.50, -0.30, 0.30, 0.30, 0.64, 'B1', 'body')         # rump
    span(-0.48, -0.42, -0.28, 0.28, 0.30, 0.64, 'B1', 'body')       # chest
    span(0.50, 0.56, -0.04, 0.04, 0.56, 0.64, 'A1', 'body')         # curly tail
    span(0.54, 0.60, -0.04, 0.04, 0.62, 0.72, 'A1', 'body')
    span(0.50, 0.56, -0.02, 0.08, 0.70, 0.76, 'A1', 'body')
    span(0.46, 0.52, 0.04, 0.09, 0.62, 0.72, 'A1', 'body')
    for sx in (1, -1):                                              # short legs + split hooves
        for y0, y1 in ((-0.32, -0.18), (0.24, 0.38)):
            span(y0, y1, 0.14 * sx, 0.28 * sx, 0.06, 0.22, 'B1', 'body')
            span(y0, y1, 0.14 * sx, 0.28 * sx, 0.0, 0.06, 'L1', 'body')
            span(y0 - 0.005, y0, 0.20 * sx, 0.22 * sx, 0.0, 0.06, 'K2', 'body')
    span(-0.50, -0.36, -0.24, 0.24, 0.44, 0.66, 'B1', 'head')       # neck
    span(-0.80, -0.38, -0.32, 0.32, 0.46, 0.88, 'B1', 'head')       # skull
    span(-0.74, -0.44, -0.26, 0.26, 0.88, 0.92, 'B2', 'head')       # crown
    sym(-0.76, -0.44, 0.32, 0.36, 0.50, 0.78, 'B3', 'head')          # cheeks
    span(-0.92, -0.80, -0.16, 0.16, 0.52, 0.70, 'K1', 'head')       # snout disc
    span(-0.90, -0.80, -0.12, 0.12, 0.70, 0.72, 'K1', 'head')
    for sx in (1, -1):
        span(-0.925, -0.92, 0.04 * sx, 0.09 * sx, 0.57, 0.65, 'K2', 'head')     # nostrils
        span(-0.62, -0.46, 0.14 * sx, 0.32 * sx, 0.88, 0.96, 'A1', 'head')      # ears flop forward
        span(-0.70, -0.60, 0.18 * sx, 0.32 * sx, 0.82, 0.92, 'A1', 'head')
        span(-0.76, -0.70, 0.22 * sx, 0.30 * sx, 0.78, 0.86, 'A2', 'head')
    eyes(K, -0.80, 0.22, 0.09, 0.73, 0.10)


PREVIEW = dict(target=(0, 0, 0.5), ortho=2.4, shots=[('Idle', 20), ('Idle', 60)], loop='Idle')
