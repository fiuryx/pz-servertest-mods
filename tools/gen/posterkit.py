# Common helpers for the Steam posters of our mods (drawn at 1024 px, saved at 512 + 256 preview).
from PIL import Image, ImageDraw, ImageFont
FB = '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
FR = '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'
O = (16, 16, 18)
BG = (30, 32, 38)
WHITE = (240, 240, 232)
GREY = (170, 175, 185)
GREEN = (80, 200, 90)
RED = (220, 60, 50)
YEL = (240, 170, 30)
BLUE = (60, 140, 230)
ORANGE = (225, 130, 40)


def font(n, bold=True):
    return ImageFont.truetype(FB if bold else FR, n)


class Poster:
    def __init__(self, bg=BG):
        self.S = 1024
        self.im = Image.new('RGB', (self.S, self.S), bg)
        self.d = ImageDraw.Draw(self.im)

    def text(self, x, y, t, n, fill=WHITE, anchor='la', bold=True):
        self.d.text((x, y), t, font=font(n, bold), fill=fill, anchor=anchor)

    def fit(self, x, y, t, n, maxw, fill=WHITE, anchor='la', bold=True):
        while n > 10 and self.d.textlength(t, font=font(n, bold)) > maxw:
            n -= 2
        self.text(x, y, t, n, fill, anchor, bold)
        return n

    def title(self, t1, t2=None, c2=YEL, y=40):
        self.fit(512, y, t1, 92, 960, WHITE, 'ma')
        if t2:
            self.fit(512, y + 108, t2, 70, 960, c2, 'ma')

    def band(self, t1, t2=None, color=YEL, tc=(25, 25, 22), y=860):
        self.d.rectangle([0, y, 1024, 1024], fill=color)
        if t2:
            self.fit(512, y + 18, t1, 64, 980, tc, 'ma')
            self.fit(512, y + 100, t2, 38, 980, tc, 'ma')
        else:
            self.fit(512, y + 82, t1, 66, 980, tc, 'mm')

    def panel(self, box, fill=(44, 47, 55), outline=(80, 84, 94), r=18, w=4):
        self.d.rounded_rectangle(box, r, fill=fill, outline=outline, width=w)

    def check(self, cx, cy, r=40, color=GREEN):
        d = self.d
        d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=color, outline=O, width=5)
        d.line([(cx - r * 0.45, cy), (cx - r * 0.1, cy + r * 0.38), (cx + r * 0.5, cy - r * 0.35)], fill=O, width=int(r * 0.22), joint='curve')

    def cross(self, cx, cy, r=36, color=RED):
        self.d.line([(cx - r, cy - r), (cx + r, cy + r)], fill=color, width=int(r * 0.35))
        self.d.line([(cx - r, cy + r), (cx + r, cy - r)], fill=color, width=int(r * 0.35))

    def arrow(self, x0, y0, x1, y1, color=GREEN, w=14):
        import math
        d = self.d
        d.line([(x0, y0), (x1, y1)], fill=color, width=w)
        a = math.atan2(y1 - y0, x1 - x0)
        L = w * 2.6
        p1 = (x1 + math.cos(a) * L * 0.6, y1 + math.sin(a) * L * 0.6)
        p2 = (x1 + math.cos(a + 2.4) * L, y1 + math.sin(a + 2.4) * L)
        p3 = (x1 + math.cos(a - 2.4) * L, y1 + math.sin(a - 2.4) * L)
        d.polygon([p1, p2, p3], fill=color)

    def bar(self, x, y, w, h, v, color=GREEN, back=(14, 14, 16)):
        self.d.rectangle([x, y, x + w, y + h], fill=back)
        if v > 0:
            self.d.rectangle([x + 3, y + 3, x + 3 + (w - 6) * v, y + h - 3], fill=color)

    def save(self, poster_path, preview_path=None):
        self.im.resize((512, 512), Image.LANCZOS).save(poster_path)
        if preview_path:
            self.im.resize((256, 256), Image.LANCZOS).save(preview_path)
