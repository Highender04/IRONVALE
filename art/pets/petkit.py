# Shared bits for IRONVALE's pet box-rig files (run with lihfolk-stud-voxel scripts/run.ps1).
# Palette keys map onto the in-game coats in RTSPetArt (4 coats per species, picked by rarity):
#   B1 Body, B2 Body+ (lighter tops), B3 Body- (sides), B4 Body-- (underside), A1 Accent, A2 Accent-,
#   K1 Beak, K2 Beak-, L1 Legs, EY Pupil, WH Eye; IR (iris) and PK (blush) are fixed colours.
# The renders use the Common coat; tools/pets_to_luau.py turns the exports into RTSPetShapes.luau.
import math
S, TAU = math.sin, math.tau
EASE = lambda u: u * u * (3 - 2 * u)
STUDS = 5.0
LIGHT, DARK, DARKER = .22, .15, .28   # same values as RTSPetArt's TONE table

# Common coats (Body, Accent, Beak, Legs), copied from RTSPetArt COATS[species][1]
COMMON = {
    'Hen': ('ece8de', 'd64034', 'f0b43c', 'e8923c'),
    'Beaver': ('845838', '4a3628', 'f4f0e2', '5a3e2a'),
    'Owl': ('8c6848', 'ceb692', 'ec9632', 'ec9632'),
    'Piglet': ('f0aab0', 'de828c', 'd66e7c', 'de828c'),
    'Fox': ('de7430', 'f6f0e6', '282220', '342824'),
    'Ram': ('eeeade', '463c38', 'c4a470', '463c38'),
    'Tortoise': ('608c48', '8c683e', 'c8be78', '78a05a'),
    'Hawk': ('785436', 'ece2ce', 'f0be3c', 'f0be3c'),
    'Cat': ('e29646', 'f6ecdc', 'ec8c96', 'f6ecdc'),
    'Dragonling': ('46965a', 'e6d278', 'faf0dc', '326e46'),
}
IRIS = {'Hen': 'e8902c', 'Beaver': '6a3e1e', 'Owl': 'ffd23a', 'Piglet': '5aa0e6', 'Fox': 'f2a51e', 'Ram': 'c8a040',
        'Tortoise': '8a5a20', 'Hawk': 'ffc21e', 'Cat': '6ccb4a', 'Dragonling': 'ff7a1e'}


def mix(h, to, t):
    a = [int(h[i:i + 2], 16) for i in (0, 2, 4)]; b = [int(to[i:i + 2], 16) for i in (0, 2, 4)]
    return ''.join('%02x' % round(x + (y - x) * t) for x, y in zip(a, b))


def palette(sp):
    b, a, k, l = COMMON[sp]
    return dict(B1=b, B2=mix(b, 'ffffff', LIGHT), B3=mix(b, '000000', DARK), B4=mix(b, '000000', DARKER),
                A1=a, A2=mix(a, '000000', DARK), K1=k, K2=mix(k, '000000', DARK), L1=l,
                EY='1c1a22', WH='ffffff', PK='ff9e9e', IR=IRIS[sp])


def eyes(K, y, cx, w, z0, h, bone='head', blush=True, sclera=False):
    """Chibi eyes on a front face at y (<0): dark block, iris, 2 shines, blush below-outside. sclera: white ring first."""
    span = K.span
    for sx in (1, -1):
        X = lambda a, b: (a * sx, b * sx)
        f = y
        if sclera:
            span(f - 0.01, f, *X(cx - w * .62, cx + w * .62), z0 - h * .12, z0 + h * 1.12, 'WH', bone)
            f -= 0.01
        span(f - 0.02, f, *X(cx - w / 2, cx + w / 2), z0, z0 + h, 'EY', bone)
        span(f - 0.026, f - 0.02, *X(cx - w * .3, cx + w * .3), z0 + h * .08, z0 + h * .55, 'IR', bone)
        span(f - 0.032, f - 0.026, *X(cx + w * .04, cx + w * .4), z0 + h * .6, z0 + h * .92, 'WH', bone)
        span(f - 0.032, f - 0.026, *X(cx - w * .4, cx - w * .2), z0 + h * .14, z0 + h * .32, 'WH', bone)
        if blush:
            span(y - 0.012, y, *X(cx + w * .5, cx + w * .95), z0 - h * .42, z0 - h * .1, 'PK', bone)


def bones(head_pivot, extra=()):
    hx, hy, hz = head_pivot
    return [('root', (0, 0, 0), (0, 0, 0.3), None),
            ('body', (0, 0, 0.4), (0, 0, 0.7), 'root'),
            ('head', (hx, hy, hz), (hx, hy, hz + 0.4), 'body')] + list(extra)


def idle(f):   # gentle breathing + a slow head tilt (the game shows pets static; this is for the preview loop)
    ph = TAU * f / 90
    return {'body': (1.5 * S(ph), 0, 0), 'head': (-2 * S(ph + 0.6), 6 * S(ph), 8 * S(TAU * f / 180))}


CLIPS = {'Idle': (90, idle)}
