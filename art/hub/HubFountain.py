# Crown fountain: stepped round basin with water, banded column, upper bowl with four falling streams,
# a gold crown on top. ~19 studs across, ~14 tall.
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from hubkit import *
NAME = 'HubFountain'
PALETTE = dict(STONE, WA='5aa4dc', W4='a8dcf4')
GLOW = set()
ROUND = ((18, 12), (12, 18), (16, 16))   # three overlapping boxes read as a stepped circle


def build(K):
    c = kit(K)
    for a, b in ROUND:
        c(0, 0, 0, a + 1, .6, b + 1, 'S4')
        c(0, .6, 0, a, 1.6, b, 'ST')
        c(0, 2.2, 0, a + .4, .5, b + .4, 'S2')
        c(0, 2.7, 0, a - 2.4, .15, b - 2.4, 'WA')                  # the pool sits on the rim plateau
    c(0, 2.2, 0, 3.6, 1, 3.6, 'S3'); c(0, 3.2, 0, 2.6, 4.6, 2.6, 'ST')          # column with bands
    c(0, 4.6, 0, 2.8, .4, 2.8, 'S3'); c(0, 6.2, 0, 2.8, .4, 2.8, 'S3')
    c(0, 7.2, 0, 4, .6, 4, 'S3')
    for a, b in ((8, 5), (5, 8), (7, 7)):                                       # upper bowl
        c(0, 7.8, 0, a, 1, b, 'S2'); c(0, 8.6, 0, a - 1.4, .3, b - 1.4, 'WA')
    for dx, dz in ((4.1, 0), (-4.1, 0), (0, 4.1), (0, -4.1)):                   # falling streams + splash
        c(dx, 2.3, dz, .6, 5.6, .6, 'W4')
        c(dx * 1.12, 2.85, dz * 1.12, 1.6, .1, 1.6, 'W4')
    c(0, 8.8, 0, 1.6, 2, 1.6, 'ST')                                             # crown
    c(0, 10.8, 0, 3.8, 1.2, 3.8, 'GD'); c(0, 10.8, 0, 4, .3, 4, 'G2')
    for dx in (-1.4, 1.4):
        for dz in (-1.4, 1.4):
            c(dx, 12, dz, .8, 1.3, .8, 'GD')
    for dx, dz in ((0, -1.95), (0, 1.95), (-1.95, 0), (1.95, 0)):
        c(dx, 11.1, dz, .7 if dx == 0 else .2, .7, .2 if dx == 0 else .7, 'RD')
    c(0, 12, 0, 1, 1.6, 1, 'GD')


PREVIEW = dict(target=(0, 0, 1.3), ortho=4.4, shots=[('Idle', 0), ('Idle', 15)], loop='Idle')
