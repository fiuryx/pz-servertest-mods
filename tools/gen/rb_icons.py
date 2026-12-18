from PIL import Image, ImageDraw, ImageFont
T='/home/claude/pzrepo/mods/ZombiecellRechargeableBatteries/Contents/mods/ZombiecellRechargeableBatteries/common/media/textures/'
o=(18,18,20,255)
COL={"A":(240,170,30),"B":(240,170,30),"C":(240,170,30),"D":(240,170,30)}
def batt(d,x,y,w,h,c,S):
    d.rectangle([x+w*0.35,y,x+w*0.65,y+h*0.07],fill=(190,190,195,255),outline=o,width=S)
    d.rounded_rectangle([x,y+h*0.06,x+w,y+h],int(w*0.22),fill=c+(255,),outline=o,width=S)
    d.rounded_rectangle([x,y+h*0.06,x+w,y+h*0.24],int(w*0.22),fill=(235,235,238,255),outline=o,width=S)
    d.rectangle([x+S,y+h*0.18,x+w-S,y+h*0.24],fill=(235,235,238,255))
    d.line([x,y+h*0.24,x+w,y+h*0.24],fill=o,width=S)
    d.rectangle([x+w*0.18,y+h*0.30,x+w*0.32,y+h*0.92],fill=tuple(min(255,v+60) for v in c)+(255,))
    cx,cy,r=x+w/2,y+h*0.15,w*0.2
    d.arc([cx-r,cy-r,cx+r,cy+r],40,320,fill=o,width=S)
def save(im,name): im.resize((32,32),Image.LANCZOS).save(T+name)
S=8
for n,c in []:
    im=Image.new('RGBA',(32*S,32*S),(0,0,0,0)); d=ImageDraw.Draw(im)
    batt(d,11*S,2*S,10*S,28*S,c,S); save(im,f"Item_RechargeableBattery{n}.png")
# pack of 4 (blister)
im=Image.new('RGBA',(32*S,32*S),(0,0,0,0)); d=ImageDraw.Draw(im)
d.rounded_rectangle([2*S,3*S,30*S,30*S],3*S,fill=(230,232,236,255),outline=o,width=S)
d.rectangle([2*S,3*S,30*S,8*S],fill=(46,90,60,255),outline=o,width=S)
d.ellipse([14*S,4*S,18*S,7*S],fill=(30,30,30,255))
for i,c in enumerate(COL.values()):
    batt(d,(4+i*6.3)*S,10*S,5*S,18*S,c,max(1,S//2))
save(im,"Item_RechargeableBatteryPack.png")
# charger
im=Image.new('RGBA',(32*S,32*S),(0,0,0,0)); d=ImageDraw.Draw(im)
d.rounded_rectangle([1*S,8*S,31*S,27*S],3*S,fill=(46,50,58,255),outline=o,width=S)
d.rectangle([2*S,9*S,30*S,12*S],fill=(140,200,160,255))
for i,c in enumerate([(240,170,30),(240,170,30),None,(240,170,30)]):
    x=(3+i*7)*S
    d.rectangle([x,13*S,x+5*S,24*S],fill=(24,26,30,255),outline=o,width=max(1,S//2))
    if c: d.rectangle([x+1*S,14*S,x+4*S,23*S],fill=c+(255,))
    led=(70,70,70) if c is None else ((60,230,80) if i==1 else (255,60,50))
    d.rectangle([x+2*S,25*S,x+3*S,26*S],fill=led+(255,))
save(im,"Item_RechargeableBatteryCharger.png")
