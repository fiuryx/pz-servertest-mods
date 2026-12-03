from PIL import Image, ImageDraw, ImageFont
F='/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
def font(n): return ImageFont.truetype(F,n)
o=(18,18,20)
S=3; W,H=1024,1024
im=Image.new('RGB',(W*S,H*S),(34,36,42)); d=ImageDraw.Draw(im)
def R(a): return [ (p[0]*S,p[1]*S) if isinstance(p,tuple) else p*S for p in a]
def T(x,y,t,n,fill,anchor="la"): d.text((x*S,y*S),t,font=font(n*S),fill=fill,anchor=anchor)

# ---- blister ----
bx,by,bw,bh=40,40,560,800
d.rounded_rectangle(R([bx,by,bx+bw,by+bh]),30*S,fill=(46,90,60),outline=o,width=5*S)
d.ellipse(R([bx+bw/2-40,by+22,bx+bw/2+40,by+52]),fill=(34,36,42),outline=o,width=3*S)
T(bx+30,by+70,"AA x4",44,(250,230,120))
T(bx+30,by+122,"Ni-MH 2000 mAh",22,(200,230,200))
T(bx+30,by+165,"ZOMBIECELL",46,(240,245,235))
T(bx+34,by+250,"RECHARGEABLE",26,(250,230,120))
T(bx+30,by+310,"Brings dead",22,(220,235,220))
T(bx+30,by+338,"batteries back",22,(220,235,220))
T(bx+30,by+366,"to life.",22,(220,235,220))
# zombie mascot (rb_zombie.py)
import sys; sys.path.insert(0,'/home/claude/gen')
from rb_zombie import zombie
zm=zombie(300,4).resize((300*S,300*S),Image.LANCZOS)
im.paste(zm,(int((bx+262)*S),int((by+118)*S)),zm)
# plastic bubble with 4 batteries
d.rounded_rectangle(R([bx+40,by+410,bx+bw-40,by+bh-40]),24*S,fill=(210,225,215),outline=o,width=4*S)
cols=[(240,170,30)]*4
for i,c in enumerate(cols):
    x=bx+70+i*115
    d.rectangle(R([x+32,by+430,x+58,by+448]),fill=(190,190,195),outline=o,width=3*S)
    d.rounded_rectangle(R([x,by+445,x+90,by+bh-70]),18*S,fill=c,outline=o,width=4*S)
    d.rounded_rectangle(R([x,by+445,x+90,by+520]),18*S,fill=(205,208,214),outline=o,width=4*S)
    d.rectangle(R([x+4,by+495,x+86,by+520]),fill=(205,208,214))
    d.arc(R([x+27,by+462,x+63,by+498]),35,325,fill=o,width=4*S)
    T(x+45,by+481,"R",20,o,"mm"); d.line(R([x,by+520,x+90,by+520]),fill=o,width=3*S)
    
    d.rectangle(R([x+14,by+515,x+26,by+bh-80]),fill=tuple(min(255,v+60) for v in c))
    t=Image.new('RGBA',(200*S,60*S),(0,0,0,0)); td=ImageDraw.Draw(t)
    td.text((0,0),"ZOMBIECELL",font=font(16*S),fill=(255,255,255))
    t=t.rotate(90,expand=True); im.paste(t,(int((x+38)*S),int((by+470)*S)),t)
# ---- right side: charger + features ----
cx0,cy0=640,120
d.rounded_rectangle(R([cx0,cy0,cx0+340,cy0+230]),20*S,fill=(46,50,58),outline=o,width=5*S)
d.rounded_rectangle(R([cx0+14,cy0+12,cx0+200,cy0+44]),6*S,fill=(140,200,160),outline=o,width=3*S)
T(cx0+24,cy0+16,"4 x AA Ni-MH",20,(30,60,40))
for i in range(4):
    x=cx0+20+i*80
    d.rounded_rectangle(R([x,cy0+58,x+62,cy0+190]),10*S,fill=(24,26,30),outline=o,width=3*S)
    if i!=2:
        d.rounded_rectangle(R([x+10,cy0+66,x+52,cy0+182]),8*S,fill=(240,170,30),outline=o,width=3*S)
        d.rounded_rectangle(R([x+10,cy0+66,x+52,cy0+106]),8*S,fill=(205,208,214),outline=o,width=3*S)
    led=(70,70,70) if i==2 else ((60,230,80) if i==1 else (255,60,50))
    d.ellipse(R([x+24,cy0+200,x+38,cy0+214]),fill=led,outline=o,width=2*S)
for j,t in enumerate(["Rechargeable AA","4-slot charger","Real charge times","Wear with cycles","Packs of 4"]):
    T(645,440+j*62,"+ "+t,32,(240,240,232))
d.rectangle(R([0,900,1024,1024]),fill=(240,170,30))
T(512,962,"RECHARGEABLE BATTERIES",54,(30,30,25),"mm")
im.resize((W,H),Image.LANCZOS).save('/home/claude/pzrepo/mods/RechargeableBatteries/poster_full.png')
