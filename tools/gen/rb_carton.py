# Zombiecell carton (15 packs of 4): item icon + big preview. Same colours as the pack (green + battery yellow).
from PIL import Image, ImageDraw, ImageFont
import sys
F='/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
T='/home/claude/pzrepo/mods/ZombiecellRechargeableBatteries/Contents/mods/ZombiecellRechargeableBatteries/common/media/textures/'
o=(18,18,20,255); G=(46,90,60,255); GT=(66,118,82,255); GS=(34,66,44,255); Y=(240,170,30,255); YS=(196,132,18,255)
def carton(size, text=True):
    S=size/32.0
    im=Image.new('RGBA',(size,size),(0,0,0,0)); d=ImageDraw.Draw(im)
    P=lambda pts:[(x*S,y*S) for x,y in pts]
    w=max(1,int(S*0.9)) if size<=256 else max(1,int(S*0.35))
    # top, front, side (3/4 view)
    d.polygon(P([(2,10),(9,5),(30,5),(23,10)]),fill=GT,outline=o,width=w)
    d.polygon(P([(2,10),(23,10),(23,29),(2,29)]),fill=G,outline=o,width=w)
    d.polygon(P([(23,10),(30,5),(30,24),(23,29)]),fill=GS,outline=o,width=w)
    # yellow band (lower part)
    d.polygon(P([(2,21),(23,21),(23,29),(2,29)]),fill=Y,outline=o,width=w)
    d.polygon(P([(23,21),(30,16),(30,24),(23,29)]),fill=YS,outline=o,width=w)
    # flap line on top
    d.line(P([(5.5,7.5),(26.5,7.5)]),fill=GS,width=w)
    if text:
        f=ImageFont.truetype(F,int(2.6*S)); f2=ImageFont.truetype(F,int(2.8*S))
        d.text((12.5*S,14*S),"ZOMBIECELL",font=f,fill=(240,245,235,255),anchor="mm")
        d.text((12.5*S,25*S),"15 x 4 AA",font=f2,fill=(30,30,25,255),anchor="mm")
        d.text((12.5*S,17.5*S),"RECHARGEABLE",font=ImageFont.truetype(F,int(1.5*S)),fill=(250,230,120,255),anchor="mm")
    else:
        d.line(P([(5,14),(20,14)]),fill=(235,240,230,255),width=max(1,int(S*1.6)))
        d.line(P([(6,25),(19,25)]),fill=(40,40,30,255),width=max(1,int(S*1.2)))
    return im
carton(256,text=False).resize((32,32),Image.LANCZOS).save(T+'Item_RechargeableBatteryCarton.png')
big=carton(640); bg=Image.new('RGBA',(700,700),(34,36,42,255)); bg.paste(big,(30,40),big)
ic=Image.open(T+'Item_RechargeableBatteryCarton.png').resize((128,128),Image.NEAREST); bg.paste(ic,(560,560),ic)
bg.save('/tmp/carton_preview.png')
