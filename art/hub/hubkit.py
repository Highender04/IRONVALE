# Shared bits for the Compact Hub centrepieces (lihfolk-stud-voxel box rig, run with scripts/run.ps1 <file> all).
# Models are written in Roblox studs (x right, y up, z depth, front = -Z, origin = floor centre) and converted to the
# rig's metres here; tools/hub_to_luau.py turns the exports into src/ServerStorage/RTSHubShapes213.luau.
# Keys: glow keys -> Neon in game, WA/W4 -> water glass; AW / AW2 = the stall colour (set per stall in the builder).
STUDS = 5.0
BONES = [('root', (0, 0, 0), (0, 0, 0.3), None)]
HEAD = None
CLIPS = {'Idle': (30, lambda f: {})}
STONE = dict(ST='a8a294', S2='c4bca8', S3='847e72', S4='5e5a52', GD='f0c450', G2='c8962e', RD='c43a34',
             WD='7c5434', W2='9c6e44', W3='6e4a30', CR='f4ecd6', BN='3454a0', B2='26407a', SK='d8c69a')


def kit(K):
    def box(x0, x1, y0, y1, z0, z1, key):
        K.span(z0 / STUDS, z1 / STUDS, x0 / STUDS, x1 / STUDS, y0 / STUDS, y1 / STUDS, key, 'root')

    def c(cx, y0, cz, sx, sy, sz, key):   # centre x/z, bottom y, size
        box(cx - sx / 2, cx + sx / 2, y0, y0 + sy, cz - sz / 2, cz + sz / 2, key)
    return c
