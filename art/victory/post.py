# Glow + vignette on the raw Blender render, then cut it into 2x2 tiles of 1024x576 (Roblox shrinks images past 1024).
# Usage: py art/victory/post.py red|blue   -> art/victory/out/<team>.png + <team>_<row><col>.png
import os, sys
from PIL import Image, ImageFilter, ImageChops
import numpy as np
D = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'out'); t = sys.argv[1]
im = Image.open(os.path.join(D, t + '_raw.png')).convert('RGB')
a = np.asarray(im).astype(float) / 255
lum = a.max(2)
hot = np.where((lum > .86)[..., None], a, 0)                      # flames, sparks, torch fire
glow = np.asarray(Image.fromarray((hot * 255).astype('uint8')).filter(ImageFilter.GaussianBlur(22))).astype(float) / 255
glow2 = np.asarray(Image.fromarray((hot * 255).astype('uint8')).filter(ImageFilter.GaussianBlur(6))).astype(float) / 255
out = 1 - (1 - a) * (1 - glow * .9) * (1 - glow2 * .5)            # screen blend
h, w = lum.shape; yy, xx = np.mgrid[0:h, 0:w]
v = 1 - .32 * (((xx - w / 2) / (w / 2)) ** 2 + ((yy - h * .45) / (h * .6)) ** 2).clip(0, 1.6) / 1.6
out = (out * v[..., None]).clip(0, 1)
full = Image.fromarray((out * 255).astype('uint8')); full.save(os.path.join(D, t + '.png'))
for r in range(2):
    for c in range(2):
        full.crop((c * 1024, r * 576, c * 1024 + 1024, r * 576 + 576)).save(os.path.join(D, '%s_%d%d.png' % (t, r, c)))
print('POST_OK', t)
