import sys; sys.path.insert(0,'/home/claude/gen')
from PIL import Image, ImageDraw
import importlib.util
spec=importlib.util.spec_from_file_location("ui","/home/claude/gen/rb_charger_ui.py")
src=open('/home/claude/gen/rb_charger_ui.py').read().split("# big UI image")[0]
ns={}; exec(src,ns)
U='/home/claude/pzrepo/mods/ZombiecellRechargeableBatteries/Contents/mods/ZombiecellRechargeableBatteries/common/media/ui/RechargeableBatteries/'
S=2
# panel background: 600x420 at scale 0.75 -> 450x315, empty LCD (no bars/LEDs drawn: fill None) and empty slots
W,H=450,315
im=Image.new('RGBA',(W*S,H*S),(0,0,0,0)); d=ImageDraw.Draw(im)
ns['draw'](d,S,0,0,W,H,fill=(None,None,None,None),text=True)
im.resize((W,H),Image.LANCZOS).save(U+'charger_panel.png')
# battery in slot: same proportions as in draw(): width 68*0.75, height 182*0.75
bw,bh=int(68*0.75),int(182*0.75)
b=Image.new('RGBA',(bw*4,bh*4),(0,0,0,0)); bd=ImageDraw.Draw(b)
o=(16,16,18); YEL=(240,170,30); SIL=(205,208,214)
s=4
bd.rounded_rectangle([0,0,bw*s-1,bh*s-1],10*s,fill=YEL,outline=o,width=3*s)
band=int(bh*s*54/182)
bd.rounded_rectangle([0,0,bw*s-1,band],10*s,fill=SIL,outline=o,width=3*s)
bd.rectangle([3*s,band-12*s,bw*s-3*s,band],fill=SIL); bd.line([0,band,bw*s,band],fill=o,width=3*s)
cx,cy,r=bw*s/2,band/2,band*0.32
from PIL import ImageFont
bd.text((cx,cy),"R",font=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',int(r*1.9)),fill=o,anchor="mm")
bd.rectangle([8*s,band+8*s,14*s,bh*s-10*s],fill=(255,214,90))
BOLT=[(0.90,0.00),(0.05,0.57),(0.47,0.57),(0.08,1.00),(0.97,0.41),(0.53,0.41)]
top,bot=band+10*s,bh*s-10*s; hh=bot-top; ww=hh*0.55; ox=bw*s/2-ww/2
bd.polygon([(ox+px*ww,top+py*hh) for px,py in BOLT],fill=(255,255,255),outline=o,width=2*s)
b.resize((bw,bh),Image.LANCZOS).save(U+'battery_slot.png')
print(W,H,bw,bh)
