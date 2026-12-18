from PIL import Image, ImageDraw, ImageFont
F='/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
def font(n): return ImageFont.truetype(F,n)
o=(18,18,20); S=3; W,H=900,760
im=Image.new('RGB',(W*S,H*S),(34,36,42)); d=ImageDraw.Draw(im)
def T(x,y,t,n,fill,anchor="la"): d.text((x*S,y*S),t,font=font(n*S),fill=fill,anchor=anchor)
T(40,25,"ZOMBIECELL - pila recargable",36,(235,235,230))
cols=[(240,170,30)]
def rsym(cx,cy,r):
    # R inside a circular recharge arrow
    d.arc([(cx-r)*S,(cy-r)*S,(cx+r)*S,(cy+r)*S],35,325,fill=o,width=6*S)
    d.polygon([((cx+r*0.62)*S,(cy-r*0.95)*S),((cx+r*1.15)*S,(cy-r*0.55)*S),((cx+r*0.55)*S,(cy-r*0.25)*S)],fill=o)
    T(cx,cy+2,"R",int(r*1.05),o,"mm")
for i,c in enumerate(cols):
    x=375+i*330; y=100; w=150; h=560
    # contacts
    d.rounded_rectangle([(x+50)*S,(y-14)*S,(x+100)*S,(y+6)*S],5*S,fill=(200,200,205),outline=o,width=3*S)
    d.rounded_rectangle([(x+50)*S,(y+h-6)*S,(x+100)*S,(y+h+10)*S],4*S,fill=(200,200,205),outline=o,width=3*S)
    # body
    d.rounded_rectangle([x*S,y*S,(x+w)*S,(y+h)*S],22*S,fill=c,outline=o,width=5*S)
    # silver top band (~33%)
    band=y+h*0.33
    d.rounded_rectangle([x*S,y*S,(x+w)*S,band*S],22*S,fill=(205,208,214),outline=o,width=5*S)
    d.rectangle([(x+5)*S,(band-30)*S,(x+w-5)*S,band*S],fill=(205,208,214))
    d.line([x*S,band*S,(x+w)*S,band*S],fill=o,width=5*S)
    d.rectangle([(x+18)*S,(y+16)*S,(x+30)*S,(band-10)*S],fill=(235,237,242))
    rsym(x+w/2,y+h*0.17,38)
    # body shine
    d.rectangle([(x+18)*S,(band+12)*S,(x+30)*S,(y+h-16)*S],fill=tuple(min(255,v+60) for v in c))
    # vertical brand
    t=Image.new('RGBA',(330*S,90*S),(0,0,0,0)); td=ImageDraw.Draw(t)
    td.text((0,0),"ZOMBIECELL",font=font(42*S),fill=(255,255,255))
    td.text((4*S,54*S),"Ni-MH  AA  2000 mAh",font=font(20*S),fill=(255,255,255))
    t=t.rotate(90,expand=True); im.paste(t,(int((x+45)*S),int((band+22)*S)),t)
im.resize((W,H),Image.LANCZOS).save('/mnt/user-data/outputs/pilas/concepto_pila_zombiecell.png')
# 32px icons
T2='/home/claude/pzrepo/mods/ZombiecellRechargeableBatteries/Contents/mods/ZombiecellRechargeableBatteries/common/media/textures/'
names=[""]
for n,c in zip(names,cols):
    s=8; ic=Image.new('RGBA',(32*s,32*s),(0,0,0,0)); dd=ImageDraw.Draw(ic); oo=o+(255,)
    x,y,w,h=11*s,2*s,10*s,29*s
    dd.rectangle([x+3*s,y,x+7*s,y+2*s],fill=(200,200,205,255),outline=oo,width=s)
    dd.rounded_rectangle([x,y+2*s,x+w,y+h],2*s,fill=c+(255,),outline=oo,width=s)
    b=y+2*s+(h-2*s)*0.36
    dd.rounded_rectangle([x,y+2*s,x+w,b],2*s,fill=(205,208,214,255),outline=oo,width=s)
    dd.rectangle([x+s,b-2*s,x+w-s,b],fill=(205,208,214,255)); dd.line([x,b,x+w,b],fill=oo,width=s)
    # "R" in the silver band (pixel letter so it stays sharp at 32 px)
    R5=["1110","1001","1110","1010","1001"]
    rx,ry=int(x+3*s),int(y+3*s+1*s)
    for j,row in enumerate(R5):
        for i2,ch in enumerate(row):
            if ch=="1": dd.rectangle([rx+i2*s,ry+j*s,rx+i2*s+s-1,ry+j*s+s-1],fill=oo)
    # lightning bolt (classic zig-zag), centred in the yellow body
    BOLT=[(0.90,0.00),(0.05,0.57),(0.47,0.57),(0.08,1.00),(0.97,0.41),(0.53,0.41)]
    top,bot=b+2*s,y+h-2*s; bh_=(bot-top); bw_=min(bh_*0.55,w-3*s)
    ox=x+w/2-bw_/2; oy=top
    dd.polygon([(ox+px*bw_,oy+py*bh_) for px,py in BOLT],fill=(255,255,255,255))
    ic.resize((32,32),Image.LANCZOS).save(T2+f"Item_RechargeableBattery{n}.png")
