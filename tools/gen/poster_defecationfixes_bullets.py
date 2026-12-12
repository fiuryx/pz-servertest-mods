# Defecation Fixes poster: redraw the bullet list (the top part of the poster is kept as it is).
import sys
from PIL import Image, ImageDraw, ImageFont
FR = '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'
src, poster, preview = sys.argv[1:4]
ITEMS = ["Moodles instead of status windows", "Toilet paper or rag on toilets too", "Trousers off and back on",
         "Defecate option on toilets", "Clean soiled clothes at water", "No endless fatigue without sleep",
         "Translated toilet option"]
im = Image.open(src).convert('RGB').resize((1024, 1024), Image.LANCZOS)
d = ImageDraw.Draw(im)
d.rectangle([0, 520, 1024, 1024], fill=(24, 30, 34))
f = ImageFont.truetype(FR, 37)
y0, step = 548, 64
for i, t in enumerate(ITEMS):
    cy = y0 + i * step
    d.ellipse([132 - 12, cy - 12, 132 + 12, cy + 12], fill=(110, 190, 230))
    d.text((176, cy), t, font=f, fill=(225, 228, 230), anchor='lm')
im.resize((512, 512), Image.LANCZOS).save(poster)
im.resize((256, 256), Image.LANCZOS).save(preview)
