"""Draws the app mark and writes every icon size the web build wants.

The mark is the app itself in miniature: the moonlit night the whole
interface is set in, and a taka sign, because at 32 pixels a village
scene is mush and a currency mark is still legible. Run it after
changing the colours below; the outputs are committed, so a build does
not need Pillow.
"""

import os
from PIL import Image, ImageDraw, ImageFilter, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
FONT = os.path.join(ROOT, 'app', 'fonts', 'NotoSansBengali.ttf')
OUT = os.path.join(ROOT, 'app', 'web', 'icons')

SKY_TOP = (16, 34, 28)       # the night field, lit end
SKY_BOTTOM = (7, 11, 10)     # and its dark end
JADE = (79, 216, 166)        # the taka mark
SAND = (217, 190, 126)       # the moon

S = 4  # supersample; everything below is in final pixels times this


def draw(size, bleed=False):
    """One icon. bleed fills the square edge to edge, for maskable."""
    w = size * S
    img = Image.new('RGBA', (w, w), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    # The sky, as a vertical ramp.
    sky = Image.new('RGB', (1, w))
    for y in range(w):
        t = y / (w - 1)
        sky.putpixel((0, y), tuple(
            round(a + (b - a) * t) for a, b in zip(SKY_TOP, SKY_BOTTOM)))
    sky = sky.resize((w, w))

    mask = Image.new('L', (w, w), 0)
    md = ImageDraw.Draw(mask)
    if bleed:
        md.rectangle((0, 0, w, w), fill=255)
    else:
        md.rounded_rectangle((0, 0, w - 1, w - 1), radius=w * 0.22, fill=255)
    img.paste(sky, (0, 0), mask)

    # Inside a maskable icon everything lives in the middle 80%, so the
    # launcher can crop it to a circle without biting the mark.
    pad = w * 0.12 if bleed else 0
    inner = w - pad * 2

    # The moon, with the glow it has on the home screen.
    mr = inner * 0.093
    mx, my = pad + inner * 0.735, pad + inner * 0.265
    glow = Image.new('RGBA', (w, w), (0, 0, 0, 0))
    ImageDraw.Draw(glow).ellipse(
        (mx - mr * 2.6, my - mr * 2.6, mx + mr * 2.6, my + mr * 2.6),
        fill=SAND + (70,))
    img.alpha_composite(glow.filter(ImageFilter.GaussianBlur(mr * 1.1)))
    d.ellipse((mx - mr, my - mr, mx + mr, my + mr), fill=SAND + (255,))

    # The taka sign, sitting slightly low so the moon has its corner.
    font = ImageFont.truetype(FONT, int(inner * 0.62))
    box = d.textbbox((0, 0), '৳', font=font)
    tw, th = box[2] - box[0], box[3] - box[1]
    d.text(
        (pad + (inner - tw) / 2 - box[0],
         pad + (inner - th) / 2 - box[1] + inner * 0.03),
        '৳', font=font, fill=JADE + (255,))

    return img.resize((size, size), Image.LANCZOS)


os.makedirs(OUT, exist_ok=True)
for size in (192, 512):
    draw(size).save(os.path.join(OUT, f'Icon-{size}.png'))
    draw(size, bleed=True).save(os.path.join(OUT, f'Icon-maskable-{size}.png'))
draw(180).save(os.path.join(OUT, 'apple-touch-icon.png'))
draw(32).save(os.path.join(ROOT, 'app', 'web', 'favicon.png'))
print('icons written to', OUT)
