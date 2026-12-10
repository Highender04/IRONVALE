"""Make cloud_shadow.png: a seamlessly tiling soft cloud-shadow mask (dark colour, cloud shape in alpha).

Pure Python (no numpy/Pillow). Periodic value noise, so the image tiles in both directions.
Run: python make_cloud_shadow.py [out.png]
"""
import math, random, struct, sys, zlib

SIZE = 512
OCTAVES = [(4, 1.0), (8, .5), (16, .25), (32, .12)]  # lattice cells across the tile, weight
LOW, HIGH = .44, .64  # noise range turned into the soft cloud edge
RGB = (18, 26, 44)    # cool dark: reads as shade, not dirt

rng = random.Random(1402)
lattices = [[[rng.random() for _ in range(n)] for _ in range(n)] for n, _ in OCTAVES]


def smooth(t):
    return t * t * (3 - 2 * t)


def octave(lat, n, u, v):
    x, y = u * n, v * n
    x0, y0 = int(x) % n, int(y) % n
    x1, y1 = (x0 + 1) % n, (y0 + 1) % n  # wrap: this is what makes the tile seamless
    fx, fy = smooth(x - int(x)), smooth(y - int(y))
    a = lat[y0][x0] + (lat[y0][x1] - lat[y0][x0]) * fx
    b = lat[y1][x0] + (lat[y1][x1] - lat[y1][x0]) * fx
    return a + (b - a) * fy


def density(u, v):
    total = sum(w for _, w in OCTAVES)
    return sum(octave(lat, n, u, v) * w for lat, (n, w) in zip(lattices, OCTAVES)) / total


def png_bytes(size, pixels):
    """RGBA pixels (row-major list of 4-tuples) -> PNG file bytes."""
    raw = b"".join(b"\x00" + b"".join(bytes(p) for p in pixels[y * size:(y + 1) * size]) for y in range(size))

    def chunk(kind, data):
        return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data) & 0xFFFFFFFF)

    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", size, size, 8, 6, 0, 0, 0))
    return png + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b"")


def main(out):
    px, covered = [], 0
    for y in range(SIZE):
        for x in range(SIZE):
            d = density(x / SIZE, y / SIZE)
            c = smooth(min(1, max(0, (d - LOW) / (HIGH - LOW))))
            covered += c > .5
            px.append((*RGB, int(c * 255)))
    png = png_bytes(SIZE, px)
    open(out, "wb").write(png)
    cover = covered / SIZE / SIZE
    # self-check: clouds, not a solid sheet or nothing; edges wrap (left/right columns match in shape)
    assert .2 < cover < .6, cover
    edge = max(abs(density(0, y / SIZE) - density(1 - 1e-9, y / SIZE)) for y in range(0, SIZE, 7))
    assert edge < .02, edge
    print(f"{out}: {len(png)} bytes, cloud cover {cover:.0%}, seam error {edge:.4f}")


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "cloud_shadow.png")
