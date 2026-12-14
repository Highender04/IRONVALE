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

if __name__ == '__main__' and sys.argv[1] != 'thumbs':
    castle = Image.open(sys.argv[1]).convert('RGBA')
    assert castle.getbbox(), 'empty castle render'
    icon(castle, sys.argv[2])

# 1920x1080 experience thumbnails from clean in-game shots (HUD hidden):
#   py compose_store.py thumbs <out_dir>   (reads shot_battle.jpg / shot_lobby.jpg next to this file)
from PIL import ImageFont, ImageEnhance
import os
HERE = os.path.dirname(os.path.abspath(__file__))
FONTS = 'C:/Windows/Fonts/'

def fill16x9(im):
    w, h = im.size; tw = min(w, round(h * 16 / 9)); th = round(tw * 9 / 16)
    x, y = (w - tw) // 2, (h - th) // 2
    im = im.crop((x, y, x + tw, y + th)).resize((1920, 1080), Image.LANCZOS)
    im = im.filter(ImageFilter.UnsharpMask(2, 80, 2))
    return ImageEnhance.Color(im).enhance(1.08)

def title(im, big, small, left=True):
    im = im.convert('RGBA')
    shade = Image.new('RGBA', im.size, (0, 0, 0, 0)); d = ImageDraw.Draw(shade)
    for i in range(420):                                   # soft dark band behind the words
        a = round(150 * (1 - i / 420) ** 1.6)
        x = i if left else 1919 - i
        d.line((x, 0, x, 1079), fill=(10, 12, 20, a))
    im.alpha_composite(shade)
    d = ImageDraw.Draw(im)
    fb, fs = ImageFont.truetype(FONTS + 'georgiab.ttf', 150), ImageFont.truetype(FONTS + 'segoeuib.ttf', 56)
    x = 80 if left else 1920 - 80 - d.textlength(big, font=fb)
    d.text((x, 70), big, font=fb, fill=(255, 214, 120), stroke_width=9, stroke_fill=(24, 18, 12))
    xs = 86 if left else 1920 - 86 - d.textlength(small, font=fs)
    d.text((xs, 245), small, font=fs, fill=(255, 255, 255), stroke_width=6, stroke_fill=(24, 18, 12))
    return im.convert('RGB')

def thumbs(out):
    for shot, name, big, small, left in (('shot_battle.jpg', 'Thumb1_Battle', 'IRONVALE', 'Lead your army. Take their castle.', False),
                                   ('shot_lobby.jpg', 'Thumb2_Kingdom', 'IRONVALE', 'Medieval RTS', True)):
        im = fill16x9(Image.open(os.path.join(HERE, shot)).convert('RGB'))
        title(im, big, small, left).save(os.path.join(out, name + '_1920x1080.png'))

if __name__ == '__main__' and sys.argv[1] == 'thumbs':
    thumbs(sys.argv[2])
