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
    T(x+45,by+483,"R",30,o,"mm"); d.line(R([x,by+520,x+90,by+520]),fill=o,width=3*S)
    
    d.rectangle(R([x+14,by+515,x+26,by+bh-80]),fill=tuple(min(255,v+60) for v in c))
    BOLT=[(0.90,0.00),(0.05,0.57),(0.47,0.57),(0.08,1.00),(0.97,0.41),(0.53,0.41)]
    top,bot=by+545,by+bh-85; hh=bot-top; ww=hh*0.55; ox=x+45-ww/2
    d.polygon(R([(ox+px_*ww,top+py_*hh) for px_,py_ in BOLT]),fill=(255,255,255),outline=o,width=2*S)
# ---- right side: charger + features ----
# charger as drawn in rb_charger_ui.py (same look as the 3D model and the window)
src=open('/home/claude/pzrepo/tools/gen/rb_charger_ui.py').read().split("# big UI image")[0]
ns={}; exec(src,ns)
cimg=Image.new('RGBA',(360*S,252*S),(0,0,0,0)); ns['draw'](ImageDraw.Draw(cimg),S,0,0,360,252,fill=(0.62,1.0,None,0.35),text=True)
im.paste(cimg,(int(630*S),int(110*S)),cimg)
for j,t in enumerate(["Rechargeable AA","4-slot charger","Real charge times","Wear with cycles","Packs of 4","Cartons of 60"]):
    T(645,440+j*62,"+ "+t,32,(240,240,232))
d.rectangle(R([0,900,1024,1024]),fill=(240,170,30))
T(512,962,"RECHARGEABLE BATTERIES",54,(30,30,25),"mm")
im.resize((W,H),Image.LANCZOS).save('/home/claude/pzrepo/mods/ZombiecellRechargeableBatteries/poster_full.png')
