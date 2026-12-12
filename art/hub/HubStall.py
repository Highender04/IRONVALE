# Market stall: plank counter with a coloured front panel, posts, back wall with a shelf of goods, a stepped
# striped awning with a scalloped valance and a hanging sign. AW/AW2 are recoloured per stall in game.
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from hubkit import *
NAME = 'HubStall'
PALETTE = dict(STONE, AW='d0a030', AW2='a07818', P1='b06a3c', P2='4a8a5a', P3='6a5aa8')
GLOW = set()


def build(K):
    c = kit(K)
    c(0, 0, 0, 12, .4, 8, 'W3')                                                  # floor
    c(0, .4, -3, 11, 3.2, 2, 'WD')                                               # counter
    for y in (1.2, 2.4):
        c(0, y, -3, 11.1, .25, 2.05, 'W2')
    c(0, 1, -4.05, 8, 1.8, .2, 'AW'); c(0, 1, -4.1, 8.4, .3, .25, 'AW2')
    c(0, 3.6, -3, 11.8, .5, 2.6, 'W2')
    for x in (-5.6, 5.6):                                                        # posts, stopping under the awning
        c(x, .4, -3.6, .8, 8.4, .8, 'W3'); c(x, .4, 3.6, .8, 10.2, .8, 'W3')
    c(0, .4, 3.6, 11.2, 7.2, .6, 'WD')                                           # back wall + planks
    for x in (-4, -1.3, 1.3, 4):
        c(x, .6, 3.25, .25, 6.8, .14, 'W2')
    c(0, 4.4, 2.9, 10, .4, 1.2, 'W2')                                            # shelf with pots
    for i, x in enumerate((-3.6, -1.2, 1.2, 3.6)):
        k = ('P1', 'P2', 'P3', 'P1')[i]
        c(x, 4.8, 2.9, 1, 1, 1, k); c(x, 5.8, 2.9, .6, .3, .6, k)
    c(-3.4, 4.1, -3, 1.8, 1.4, 1.4, 'W2'); c(-3.4, 5.5, -3, 1.9, .2, 1.5, 'W3')  # goods on the counter
    c(3.4, 4.1, -3, 1.6, 1.4, 1.4, 'SK'); c(3.4, 5.5, -3, .8, .4, .8, 'SK'); c(3.4, 5.9, -3, .3, .3, .3, 'W3')
    rows = ((-5.2, -3.0, 8.6), (-3.0, -0.8, 9.2), (-0.8, 1.4, 9.8), (1.4, 4.0, 10.4))
    for z0, z1, y in rows:                                                       # stepped striped awning
        for i in range(6):
            x = -5.5 + i * 2.2
            c(x, y, (z0 + z1) / 2, 2.2, .6, z1 - z0, 'AW' if i % 2 == 0 else 'CR')
    for i in range(6):                                                           # scalloped valance
        x = -5.5 + i * 2.2
        c(x, 7.9, -5.05, 1.8, .7, .3, 'AW' if i % 2 == 0 else 'CR')
        c(x, 7.6, -5.05, 1, .3, .3, 'AW' if i % 2 == 0 else 'CR')
    c(0, 11, 4, 13.4, .5, 1, 'AW2')                                              # ridge
    c(0, 6, -4.7, 4, 1.4, .3, 'W3'); c(0, 6.25, -4.9, 3.4, .9, .1, 'AW')        # hanging sign
    for x in (-1.6, 1.6):
        c(x, 7.4, -4.7, .15, .6, .15, 'S4')


PREVIEW = dict(target=(0, 0, 1.1), ortho=3.2, shots=[('Idle', 0), ('Idle', 15)], loop='Idle')
