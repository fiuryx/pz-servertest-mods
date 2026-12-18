from PIL import Image, ImageDraw, ImageFont
F='/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
def font(n): return ImageFont.truetype(F,n)
o=(16,16,18); BODY=(36,38,42); BODY_L=(58,61,68); YEL=(240,170,30); LCD=(178,196,186); SIL=(205,208,214)
def draw(d,S,x,y,w,h,fill=(0.62,1.0,None,0.35),text=True):
    def R(a): return [v*S for v in a]
    sx=w/600; sy=h/420
    def B(x0,y0,x1,y1): return R([x+x0*sx,y+y0*sy,x+x1*sx,y+y1*sy])
    d.rounded_rectangle(B(0,0,600,420),int(22*sx*S),fill=BODY_L,outline=o,width=max(1,int(5*sx*S)))
    d.rounded_rectangle(B(0,0,600,34),int(22*sx*S),fill=YEL,outline=o,width=max(1,int(5*sx*S)))
    d.rectangle(B(4,20,596,34),fill=YEL); d.line(B(0,34,600,34),fill=o,width=max(1,int(4*sx*S)))
    d.rectangle(B(588,250,600,330),fill=YEL)   # side tab
    for k in range(5): d.line(B(10,60+k*24,10,74+k*24),fill=(20,20,22),width=max(1,int(4*sx*S)))
    d.rectangle(B(40,50,560,170),fill=LCD,outline=o,width=max(1,int(4*sx*S)))
    if text: d.text(((x+214*sx)*S,(y+176*sy)*S),"ZOMBIECELL",font=font(max(6,int(22*sx*S))),fill=(225,225,220))
    for i in range(4):
        x0=62+i*130
        v=fill[i]
        if v is not None:
            d.rectangle(B(x0,70,x0+96*v,90),fill=(40,60,50))
            if text: d.text(((x+x0*sx)*S,(y+100*sy)*S),f"{int(v*100)}%",font=font(max(6,int(22*sx*S))),fill=(40,60,50))
        led=(70,70,70) if v is None else ((60,230,80) if v>=1 else (255,60,50))
        d.ellipse(B(x0+40,138,x0+58,156),fill=led,outline=o,width=max(1,int(2*sx*S)))
        d.rectangle(B(x0-8,206,x0+104,404),fill=(14,14,16),outline=o,width=max(1,int(4*sx*S)))
        if v is not None:
            d.rounded_rectangle(B(x0+14,214,x0+82,396),int(10*sx*S),fill=YEL,outline=o,width=max(1,int(3*sx*S)))
            d.rounded_rectangle(B(x0+14,214,x0+82,268),int(10*sx*S),fill=SIL,outline=o,width=max(1,int(3*sx*S)))
            d.rectangle(B(x0+17,250,x0+79,268),fill=SIL); d.line(B(x0+14,268,x0+82,268),fill=o,width=max(1,int(3*sx*S)))
            if text: d.text(((x+(x0+48)*sx)*S,(y+240*sy)*S),"R",font=font(max(6,int(26*sx*S))),fill=o,anchor="mm")
            d.rectangle(B(x0+24,278,x0+32,388),fill=(255,214,90))
            BOLT=[(0.90,0.00),(0.05,0.57),(0.47,0.57),(0.08,1.00),(0.97,0.41),(0.53,0.41)]
            t0,t1=282,384; hh=t1-t0; ww=hh*0.55; ox=x0+48-ww/2
            d.polygon([((x+(ox+px_*ww)*sx)*S,(y+(t0+py_*hh)*sy)*S) for px_,py_ in BOLT],fill=(255,255,255))
# big UI image
S=3; W,H=1000,640
im=Image.new('RGB',(W*S,H*S),(34,36,42)); d=ImageDraw.Draw(im)
d.text((40*S,25*S),"Cargador Zombiecell (icono / interfaz)",font=font(34*S),fill=(235,235,230))
draw(d,S,60,110,600,420)
# cable + plug
d.line([(660*S,300*S),(720*S,320*S),(760*S,420*S),(800*S,470*S)],fill=(14,14,16),width=10*S,joint="curve")
d.ellipse([(780*S),(450*S),(860*S),(530*S)],fill=(30,30,33),outline=(90,92,98),width=3*S)
d.ellipse([(795*S),(465*S),(845*S),(515*S)],fill=(48,49,54),outline=o,width=2*S)
for (ax,ay) in [(808,482),(830,500)]:
    d.ellipse([(ax-7)*S,(ay-7)*S,(ax+7)*S,(ay+7)*S],fill=(225,225,230),outline=o,width=2*S)
d.rectangle([778*S,483*S,786*S,497*S],fill=(200,200,205)); d.rectangle([854*S,483*S,862*S,497*S],fill=(200,200,205))
d.text((60*S,560*S),"LED rojo = cargando · verde = llena · gris = vacía",font=font(22*S),fill=(180,185,195))
im.resize((W,H),Image.LANCZOS).save('/mnt/user-data/outputs/pilas/interfaz_cargador.png')
# 32px icon
S=8; ic=Image.new('RGBA',(32*S,32*S),(0,0,0,0)); di=ImageDraw.Draw(ic)
draw(di,S,1,5,30,22,text=False)
ic.resize((32,32),Image.LANCZOS).save('/home/claude/pzrepo/mods/ZombiecellRechargeableBatteries/Contents/mods/ZombiecellRechargeableBatteries/common/media/textures/Item_RechargeableBatteryCharger.png')
ic.resize((128,128),Image.LANCZOS).resize((128,128)).save('/tmp/ic.png')
Image.open('/home/claude/pzrepo/mods/ZombiecellRechargeableBatteries/Contents/mods/ZombiecellRechargeableBatteries/common/media/textures/Item_RechargeableBatteryCharger.png').resize((128,128),Image.NEAREST).save('/tmp/ic32.png')
