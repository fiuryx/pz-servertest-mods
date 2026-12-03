from PIL import Image, ImageDraw, ImageFont
F='/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
def font(n): return ImageFont.truetype(F,n)
o=(18,18,20)
S=3; W,H=1400,900
im=Image.new('RGB',(W*S,H*S),(34,36,42)); d=ImageDraw.Draw(im)
def R(a): return [ (p[0]*S,p[1]*S) if isinstance(p,tuple) else p*S for p in a]
def T(x,y,t,n,fill,anchor="la"): d.text((x*S,y*S),t,font=font(n*S),fill=fill,anchor=anchor)
T(40,25,"Marca propia: REANIMATE - pilas recargables",40,(235,235,230))
# ---- blister ----
bx,by,bw,bh=60,100,560,760
d.rounded_rectangle(R([bx,by,bx+bw,by+bh]),30*S,fill=(46,90,60),outline=o,width=5*S)
d.ellipse(R([bx+bw/2-40,by+22,bx+bw/2+40,by+52]),fill=(34,36,42),outline=o,width=3*S)
T(bx+30,by+70,"AA x4",44,(250,230,120))
T(bx+30,by+122,"Ni-MH 2000 mAh",22,(200,230,200))
T(bx+30,by+165,"REANIMATE",58,(240,245,235))
T(bx+34,by+250,"RECHARGEABLE",26,(250,230,120))
T(bx+30,by+310,"Brings dead",22,(220,235,220))
T(bx+30,by+338,"batteries back",22,(220,235,220))
T(bx+30,by+366,"to life.",22,(220,235,220))
# zombie mascot (original cartoon)
zx,zy=bx+440,by+330
d.ellipse(R([zx-80,zy-95,zx+80,zy+75]),fill=(130,180,110),outline=o,width=5*S)   # head
d.chord(R([zx-82,zy-100,zx+82,zy-10]),180,360,fill=(70,60,50),outline=o,width=4*S)  # messy hair
for k in range(-60,70,30): d.polygon(R([(zx+k,zy-60),(zx+k+15,zy-40),(zx+k-12,zy-38)]),fill=(70,60,50))
d.ellipse(R([zx-50,zy-30,zx-10,zy+10]),fill=(250,250,240),outline=o,width=3*S)
d.ellipse(R([zx+15,zy-34,zx+60,zy+12]),fill=(250,250,240),outline=o,width=3*S)
d.ellipse(R([zx-36,zy-16,zx-22,zy-2]),fill=o); d.ellipse(R([zx+32,zy-18,zx+46,zy-4]),fill=o)
d.arc(R([zx-40,zy+5,zx+40,zy+55]),10,170,fill=o,width=5*S)
d.rectangle(R([zx-12,zy+30,zx-2,zy+42]),fill=(250,250,240)); d.rectangle(R([zx+6,zy+30,zx+16,zy+42]),fill=(250,250,240))
d.line(R([zx+45,zy-70,zx+60,zy-40]),fill=(90,40,40),width=4*S)  # stitch
for t in range(3): d.line(R([zx+44+t*6,zy-62+t*9,zx+58+t*6,zy-64+t*9]),fill=(90,40,40),width=3*S)
# arm holding battery with lightning
d.rounded_rectangle(R([zx-150,zy+40,zx-70,zy+70]),14*S,fill=(130,180,110),outline=o,width=4*S)
d.rounded_rectangle(R([zx-175,zy-10,zx-140,zy+80]),8*S,fill=(40,110,210),outline=o,width=4*S)
d.polygon(R([(zx-150,zy+5),(zx-165,zy+35),(zx-155,zy+35),(zx-165,zy+65),(zx-140,zy+25),(zx-150,zy+25)]),fill=(250,230,120))
# plastic bubble with 4 batteries
d.rounded_rectangle(R([bx+40,by+410,bx+bw-40,by+bh-40]),24*S,fill=(210,225,215),outline=o,width=4*S)
cols=[(40,110,210),(220,60,60),(240,170,30),(140,70,200)]
for i,c in enumerate(cols):
    x=bx+70+i*115
    d.rectangle(R([x+32,by+430,x+58,by+448]),fill=(190,190,195),outline=o,width=3*S)
    d.rounded_rectangle(R([x,by+445,x+90,by+bh-70]),18*S,fill=c,outline=o,width=4*S)
    d.rounded_rectangle(R([x,by+445,x+90,by+505]),18*S,fill=(235,235,238),outline=o,width=4*S)
    d.rectangle(R([x+4,by+485,x+86,by+505]),fill=(235,235,238)); d.line(R([x,by+505,x+90,by+505]),fill=o,width=3*S)
    T(x+45,by+475,"R",30,o,"mm")
    d.rectangle(R([x+14,by+515,x+26,by+bh-80]),fill=tuple(min(255,v+60) for v in c))
    t=Image.new('RGBA',(200*S,60*S),(0,0,0,0)); td=ImageDraw.Draw(t)
    td.text((0,0),"REANIMATE",font=font(16*S),fill=(255,255,255))
    t=t.rotate(90,expand=True); im.paste(t,(int((x+38)*S),int((by+470)*S)),t)
# ---- single battery big ----
T(720,100,"Pila suelta (cuatro colores)",26,(220,220,220))
for i,c in enumerate(cols):
    x=720+i*160; y=150
    d.rectangle(R([x+40,y,x+80,y+22]),fill=(190,190,195),outline=o,width=3*S)
    d.rounded_rectangle(R([x,y+20,x+120,y+420]),26*S,fill=c,outline=o,width=5*S)
    d.rounded_rectangle(R([x,y+20,x+120,y+95]),26*S,fill=(235,235,238),outline=o,width=5*S)
    d.rectangle(R([x+5,y+70,x+115,y+95]),fill=(235,235,238)); d.line(R([x,y+95,x+120,y+95]),fill=o,width=4*S)
    T(x+60,y+58,"R",42,o,"mm")
    d.rectangle(R([x+16,y+110,x+32,y+400]),fill=tuple(min(255,v+60) for v in c))
    t=Image.new('RGBA',(300*S,80*S),(0,0,0,0)); td=ImageDraw.Draw(t)
    td.text((0,0),"REANIMATE",font=font(34*S),fill=(255,255,255))
    td.text((0,42*S),"Ni-MH AA 2000",font=font(24*S),fill=(255,255,255))
    t=t.rotate(90,expand=True); im.paste(t,(int((x+45)*S),int((y+110)*S)),t)
T(720,620,"Logo: la R de REANIMATE en la tapa blanca",22,(200,200,200))
T(720,655,"Mascota: zombi propio con una pila en la mano",22,(200,200,200))
T(720,690,"Estilo: contornos negros y colores planos",22,(200,200,200))
im.resize((W,H),Image.LANCZOS).save('/mnt/user-data/outputs/pilas/concepto_marca_reanimate.png')
