# IRONVALE store art: the 512 px experience icon from the Blender castle render (art/castle, CASTLE_ICON=1).
#   py compose_store.py <castle_png> <out_dir>
import sys
from PIL import Image, ImageDraw, ImageFilter

def sky(w, h, top=(34, 58, 120), mid=(120, 150, 200), low=(255, 196, 120)):
    im = Image.new('RGB', (w, h)); px = im.load()
    for y in range(h):
        t = y / (h - 1)
        a, b, u = (top, mid, t / .55) if t < .55 else (mid, low, (t - .55) / .45)
        c = tuple(round(a[i] + (b[i] - a[i]) * u) for i in range(3))
        for x in range(w): px[x, y] = c
    return im.convert('RGBA')

def outlined(sprite, r=6, colour=(20, 18, 24, 255)):
    a = sprite.getchannel('A').point(lambda v: 255 if v > 40 else 0).filter(ImageFilter.MaxFilter(2 * r + 1))
    out = Image.new('RGBA', sprite.size, (0, 0, 0, 0)); out.paste(colour, mask=a); out.alpha_composite(sprite)
    return out

def icon(castle, out):
    S = 1024
    im = sky(S, S)
    d = ImageDraw.Draw(im)
    d.ellipse((-260, 700, S + 260, 1500), fill=(70, 120, 52))       # hill
    d.ellipse((-200, 740, S + 200, 1500), fill=(88, 140, 64))
    c = castle.crop(castle.getbbox())
    k = 860 / max(c.size); c = c.resize((round(c.width * k), round(c.height * k)), Image.LANCZOS)
    c = outlined(c, r=8)
    shadow = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    ImageDraw.Draw(shadow).ellipse((150, 860, 874, 990), fill=(0, 0, 0, 110))
    im.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(18)))
    im.alpha_composite(c, ((S - c.width) // 2, S - c.height - 60))
    im.convert('RGB').resize((512, 512), Image.LANCZOS).save(out + '/IronvaleIcon_512.png')

if __name__ == '__main__':
    castle = Image.open(sys.argv[1]).convert('RGBA')
    assert castle.getbbox(), 'empty castle render'
    icon(castle, sys.argv[2])
