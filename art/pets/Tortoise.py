# Tortoise: high stepped dome shell with grooved plates and a lighter rim, stubby clawed legs, head poking out front.
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from petkit import *
GLOW = set()
NAME = 'Tortoise'; PALETTE = palette(NAME)
BONES = bones((0, -0.52, 0.36)); HEAD = dict(scale=1.35, pivot=(0, -0.52, 0.36), bones=('head',))


def build(K):
    span, sym = K.span, K.sym
    span(-0.44, 0.44, -0.38, 0.38, 0.14, 0.20, 'A1', 'body')        # plastron
    span(-0.50, 0.50, -0.44, 0.44, 0.20, 0.28, 'A1', 'body')        # shell rim
    span(-0.46, 0.46, -0.40, 0.40, 0.28, 0.50, 'B1', 'body')        # dome, stepping in
    span(-0.40, 0.40, -0.34, 0.34, 0.50, 0.62, 'B1', 'body')
    span(-0.30, 0.30, -0.24, 0.24, 0.62, 0.70, 'B2', 'body')
    span(-0.18, 0.18, -0.12, 0.12, 0.70, 0.74, 'B2', 'body')
    for y in (-0.15, 0.15):                                         # plate grooves on the sides
        sym(y - 0.012, y + 0.012, 0.40, 0.405, 0.28, 0.50, 'A2', 'body')
        sym(y - 0.012, y + 0.012, 0.34, 0.345, 0.50, 0.62, 'A2', 'body')
    for x in (-0.15, 0.15):                                         # ... front and back
        span(-0.465, -0.46, x - 0.012, x + 0.012, 0.28, 0.50, 'A2', 'body')
        span(0.46, 0.465, x - 0.012, x + 0.012, 0.28, 0.50, 'A2', 'body')
    sym(-0.10, 0.10, 0.40, 0.41, 0.33, 0.45, 'B2', 'body')           # light plate centres
    span(-0.47, -0.46, -0.08, 0.08, 0.33, 0.45, 'B2', 'body')
    span(0.46, 0.47, -0.08, 0.08, 0.33, 0.45, 'B2', 'body')
    span(-0.10, 0.10, -0.08, 0.08, 0.74, 0.76, 'B3', 'body')        # top plate
    for sx in (1, -1):                                              # stubby legs + pale claws
        for y0, y1 in ((-0.38, -0.18), (0.20, 0.40)):
            span(y0, y1, 0.30 * sx, 0.46 * sx, 0.0, 0.24, 'L1', 'body')
            for dx in (0.33, 0.38, 0.43):
                span(y0 - 0.03, y0, (dx - 0.014) * sx, (dx + 0.014) * sx, 0.0, 0.04, 'K1', 'body')
    span(0.50, 0.60, -0.05, 0.05, 0.18, 0.26, 'L1', 'body')         # tail
    span(-0.66, -0.44, -0.12, 0.12, 0.24, 0.42, 'L1', 'head')       # neck
    span(-0.90, -0.62, -0.18, 0.18, 0.30, 0.58, 'L1', 'head')       # head
    span(-0.86, -0.66, -0.14, 0.14, 0.58, 0.62, 'L1', 'head')
    span(-0.905, -0.90, -0.12, 0.12, 0.36, 0.375, 'EY', 'head')     # smile line
    span(-0.92, -0.90, -0.06, 0.06, 0.33, 0.40, 'K1', 'head')       # beak tip
    eyes(K, -0.90, 0.10, 0.08, 0.44, 0.10)


PREVIEW = dict(target=(0, -0.1, 0.4), ortho=2.4, shots=[('Idle', 20), ('Idle', 60)], loop='Idle')
