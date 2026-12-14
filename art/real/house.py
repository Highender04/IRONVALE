# Realistic-style test building: a timber-framed cottage on a stone base. Units = studs, Z up, front = +Y.
#   blender -b --factory-startup --python house.py
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from realkit import *
HERE = os.path.dirname(os.path.abspath(__file__))
reset()
stone = brick_mat('stone', 'wall', (.20, .19, .17), (.30, .28, .25), (.09, .085, .08), 2.2, .5, .05)
plaster = plain_mat('plaster', 'wall', (.78, .72, .60), (.88, .83, .72), .9)
wood = plain_mat('wood', 'wall', (.07, .04, .022), (.14, .08, .045), 3, grain=(1, 8, 1))
roof = brick_mat('roof', 'top', (.30, .17, .11), (.40, .23, .15), (.12, .08, .06), 1.3, .45, .03, grime=.45)
glass = flat_mat('glass', (.05, .06, .07))
W, D = 22, 16  # wall footprint
# stone plinth and stone ground floor
box('plinth', (0, 0, .75), (W + 1.6, D + 1.6, 1.5), stone, .2)
box('ground', (0, 0, 5.5), (W, D, 8), stone, .1)
# jettied upper floor in plaster with oak frame
U = (W + 1.2, D + 1.2); box('upper', (0, 0, 13.5), (*U, 8), plaster, .05)
box('floorbeam', (0, 0, 9.7), (U[0] + .4, U[1] + .4, .8), wood, .1)
box('topbeam', (0, 0, 17.6), (U[0] + .4, U[1] + .4, .7), wood, .1)
for x in (-U[0] / 2, -U[0] / 4, 0, U[0] / 4, U[0] / 2):           # posts on the long faces
    for y in (-U[1] / 2, U[1] / 2): box('post', (x, y, 13.6), (.8, .8, 7.6), wood, .08)
for y in (-U[1] / 6, U[1] / 6):                                   # posts on the short faces (corners already have one)
    for x in (-U[0] / 2, U[0] / 2): box('post', (x, y, 13.6), (.8, .8, 7.6), wood, .08)
for x0 in (-U[0] / 2, U[0] / 4):                                   # diagonal braces in the outer bays
    for y in (-U[1] / 2, U[1] / 2):
        cx = x0 + U[0] / 8; box('brace', (cx, y, 13.6), (.6, .7, 8.6), wood, .06, rot=(0, math.atan2(U[0] / 4, 7.6) * (1 if x0 < 0 else -1), 0))
# gables (plaster) and roof slabs along X
prism('gableL', -U[0] / 2, -U[0] / 2 + .4, -U[1] / 2, U[1] / 2, 17.9, 25.5, plaster)
prism('gableR', U[0] / 2 - .4, U[0] / 2, -U[1] / 2, U[1] / 2, 17.9, 25.5, plaster)
run, rise = U[1] / 2 + 1.8, 25.5 - 17.9 + 1.1; L = math.hypot(run, rise); ang = math.atan2(rise, run)
for s in (-1, 1):
    box('roof', (0, s * (run / 2 - .3), 17.9 + rise / 2 - .4), (U[0] + 3, L, .7), roof, .08, rot=(-s * ang, 0, 0))
box('ridge', (0, 0, 25.8), (U[0] + 3.2, 1, .9), wood, .15)
box('chimney', (U[0] / 4 + 1, -2, 23), (2.6, 2.6, 9), stone, .1)
box('chimcap', (U[0] / 4 + 1, -2, 27.6), (3.2, 3.2, .6), stone, .1)
# front door (+Y): recessed planks in a frame, ~9 studs tall
box('doorframe', (-3, D / 2 + .15, 5.4), (6.2, .5, 9.6), wood, .1)
box('door', (-3, D / 2 + .3, 5.1), (4.8, .3, 8.6), wood, .04)
for dz in (2.5, 7.0): box('strap', (-3, D / 2 + .5, dz), (4.4, .12, .35), flat_mat('iron', (.10, .10, .11)), 0)
# windows: dark glass, frame, mullion, sill; ground floor front + upper floor all sides
def window(x, y, z, face, w=3.2, h=3.6):
    nx, ny = (0, 1) if face in ('front', 'back') else (1, 0); s = 1 if face in ('front', 'right') else -1
    off = lambda d: (x + nx * 0 + (s * d if nx else 0), y + (s * d if ny else 0), z)
    wid = (w, .3, h) if ny else (.3, w, h)
    box('glass', off(.05), wid, glass, 0)
    fw = (w + .8, .5, .5) if ny else (.5, w + .8, .5)
    box('wtop', (off(.2)[0], off(.2)[1], z + h / 2 + .2), fw, wood, .05); box('wsill', (off(.3)[0], off(.3)[1], z - h / 2 - .2), fw, wood, .05)
    sv = (.45, .5, h) if ny else (.5, .45, h)
    for e in (-1, 1):
        dx, dy = (e * (w / 2 + .1), 0) if ny else (0, e * (w / 2 + .1))
        box('wside', (off(.2)[0] + dx, off(.2)[1] + dy, z), sv, wood, .05)
    box('mull', off(.2), (.3, .4, h) if ny else (.4, .3, h), wood, 0)
window(4.5, D / 2, 5.5, 'front')
window(-W / 2 + 0, 0, 5.5, 'left'); window(W / 2, 0, 5.5, 'right')
for x in (-U[0] / 3 + .8, U[0] / 3 - .8):
    window(x, U[1] / 2, 13.6, 'front'); window(x, -U[1] / 2, 13.6, 'back')
ob, tex = bake_export(HERE, 'Cottage', 1024)
preview(HERE, 'Cottage', ob, tex, (34, 40, 30), (0, 0, 11), 46)
