# Play gate: two banded stone pillars, stepped arch and crenellated lintel, gold crown crests front and back,
# blue banners, torches in shaped bowls, and the glowing portal. 30 studs wide, ~31 tall.
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from hubkit import *
NAME = 'HubGate'
PALETTE = dict(STONE, FL='ffb040', F2='fff0b0', PT='ffce60', P2='fff2c4')
GLOW = {'FL', 'F2', 'PT', 'P2'}


def build(K):
    c = kit(K)
    for sx in (1, -1):
        x = 10 * sx
        c(x, 0, 0, 8, 2, 8, 'S4'); c(x, 2, 0, 7.2, 1, 7.2, 'S3')                 # plinth
        for i in range(6):                                                        # shaft in alternating courses
            c(x, 3 + i * 3, 0, 6, 3, 6, 'ST' if i % 2 == 0 else 'S2')
            c(x, 3 + i * 3, 0, 6.2, .3, 6.2, 'S3')
        for qx in (-2.8, 2.8):                                                    # dark corner quoins
            for qz in (-2.8, 2.8):
                c(x + qx, 3, qz, .6, 18, .6, 'S3')
        c(x, 21, 0, 7.4, 1.2, 7.4, 'S3'); c(x, 22.2, 0, 8, 1, 8, 'S2')            # capital
        for fz in (-1, 1):                                                        # banner front and back
            z = 3.25 * fz
            c(x, 9, z, 3.6, 8.6, .4, 'BN'); c(x, 8, z, 2.4, 1, .4, 'BN'); c(x, 7.2, z, 1.2, .8, .4, 'BN')
            c(x, 9.4, z, .4, 8, .45, 'B2')
            c(x, 17.4, z, 4, .6, .5, 'GD'); c(x, 12.4, z + .1 * fz, 1.6, 1.6, .3, 'GD')
        tx = 14.4 * sx                                                            # torch: bracket, bowl, stepped flame
        c(13.4 * sx, 14.6, 0, 1.6, .6, 1.2, 'W3'); c(tx, 15.2, 0, 2, .5, 2, 'S4'); c(tx, 15.7, 0, 2.4, .6, 2.4, 'S3')
        c(tx, 16.3, 0, 1.6, .9, 1.6, 'FL'); c(tx, 17.2, 0, 1, .8, 1, 'FL'); c(tx, 18, 0, .5, .7, .5, 'F2')
    c(0, 23.2, 0, 27, 4.8, 7, 'ST'); c(0, 25.6, 0, 27.2, .3, 7.2, 'S3')         # lintel with a course line
    c(0, 28, 0, 27.6, .8, 7.6, 'S2')
    for x in (-12, -7.2, -2.4, 2.4, 7.2, 12):                                     # crenels
        c(x, 28.8, 0, 3, 2.2, 7, 'ST')
    for sx in (1, -1):                                                            # stepped arch corners
        c(6 * sx, 19.2, 0, 2, 4, 6.4, 'S2'); c(4.4 * sx, 21.2, 0, 2, 2, 6.4, 'S2')
    c(0, 22, 0, 6.8, 1.2, 6.4, 'S2')
    for fz in (-1, 1):                                                            # crown crest + keystone, both faces
        z = 3.6 * fz
        c(0, 24.2, z, 7, 1.4, .6, 'GD'); c(0, 24.2, z + .05 * fz, 7.4, .4, .6, 'G2')
        for x in (-2.8, 0, 2.8):
            c(x, 25.6, z, 1.2, 1.8 if x == 0 else 1.4, .6, 'GD')
        c(0, 24.5, z + .4 * fz, 1, 1, .3, 'RD')
        c(0, 20.4, z, 2.4, 2.8, .8, 'S2')
    c(0, 3, 0, 14, 18.4, .6, 'PT')                                                # the portal
    c(0, 6, 0, 9, 12, .8, 'P2')


PREVIEW = dict(target=(0, 0, 3.0), ortho=7.5, shots=[('Idle', 0), ('Idle', 15)], loop='Idle')
