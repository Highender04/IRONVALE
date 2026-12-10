"""Make ground_variation.png and cliff_face.png (seamless in U; ground also in V). Pure Python.

ground_variation.png: soft large patches, sun-dried (warm light) and lush (dark), colour in RGB, strength in alpha.
cliff_face.png: rock strata for cliff sides; U tiles, V spans one face (top = lip, bottom = base, darker).
Run: python make_terrain_textures.py [outdir]
"""
import os, random, sys
from make_cloud_shadow import smooth, octave, png_bytes

SIZE = 512


def field(seed, octaves):
    rng = random.Random(seed)
    lats = [[[rng.random() for _ in range(n)] for _ in range(n)] for n, _ in octaves]
    total = sum(w for _, w in octaves)
    return lambda u, v: sum(octave(l, n, u, v) * w for l, (n, w) in zip(lats, octaves)) / total


def ramp(d, lo, hi):
    return smooth(min(1, max(0, (d - lo) / (hi - lo))))


def ground():
    dry = field(7, [(3, 1), (6, .5), (12, .25), (24, .12)])
    lush = field(19, [(4, 1), (8, .5), (16, .25), (32, .12)])
    px, dry_n, lush_n = [], 0, 0
    for y in range(SIZE):
        for x in range(SIZE):
            u, v = x / SIZE, y / SIZE
            a, b = ramp(dry(u, v), .40, .57), ramp(lush(u, v), .46, .62)
            # blend where both overlap, so a dry patch fades into a lush one instead of meeting at a hard outline
            w = a + b or 1
            px.append(tuple(int((d * a + l * b) / w) for d, l in zip((214, 196, 112), (34, 66, 30))) + (int(max(a * 200, b * 190)),))
            dry_n += a > .5 and a >= b; lush_n += b > .5 and b > a
    n = SIZE * SIZE
    assert .08 < dry_n / n < .4 and .08 < lush_n / n < .4, (dry_n / n, lush_n / n)
    return px, f"dry {dry_n / n:.0%}, lush {lush_n / n:.0%}"


def cliff():
    # strata: a few dark seams at fixed heights, wobbling along U (periodic), plus blocky tone bands
    wob = field(31, [(4, 1), (8, .5)])
    band = field(43, [(6, 1), (12, .5), (24, .25)])
    seams = [.18, .37, .55, .71, .86]
    px = []
    for y in range(SIZE):
        v = y / SIZE
        for x in range(SIZE):
            u = x / SIZE
            seam = 0
            for i, s in enumerate(seams):
                d = abs(v - s - (wob(u, i * .17) - .5) * .06)
                seam = max(seam, 1 - min(1, d / .012))
            # blocky tone: quantise into stud-ish blocks, so the face reads as stacked stone, not smooth noise
            tone = band(int(u * 16) / 16, int(v * 10) / 10)
            ao = ramp(v, .45, 1.0)  # base of the cliff is in shade
            dark = max(seam * .8, (tone - .5) * .9, 0) * .7 + ao * .45
            light = max(0, .5 - tone) * .5 * (1 - ao)
            if light > dark:
                px.append((236, 220, 196, int(min(1, light) * 255)))
            else:
                px.append((38, 30, 26, int(min(1, dark) * 255)))
    return px, "strata 5 seams"


def main(out):
    for name, make in (("ground_variation.png", ground), ("cliff_face.png", cliff)):
        px, note = make()
        data = png_bytes(SIZE, px)
        open(os.path.join(out, name), "wb").write(data)
        print(f"{name}: {len(data)} bytes, {note}")


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else ".")
