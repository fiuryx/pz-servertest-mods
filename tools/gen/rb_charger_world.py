from PIL import Image, ImageDraw, ImageFont
F='/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
def font(n): return ImageFont.truetype(F,n)
o=(16,16,18); S=3
BODY=(36,38,42); BODY_L=(58,61,68); BODY_D=(24,25,28); YEL=(240,170,30); LCD=(178,196,186)
W,H=1200,800
im=Image.new('RGB',(W*S,H*S),(34,36,42)); d=ImageDraw.Draw(im)
def P(pts): return [(x*S,y*S) for x,y in pts]
def T(x,y,t,n,fill,anchor="la"): d.text((x*S,y*S),t,font=font(n*S),fill=fill,anchor=anchor)
T(40,25,"Cargador Zombiecell en el suelo (concepto)",36,(235,235,230))
# isometric box helper: top face parallelogram etc.
def iso(x,y,z): # x right, y depth, z up
    return (560+(x-y)*0.866, 250+(x+y)*0.5-z)
def poly(pts,fill): d.polygon(P([iso(*p) for p in pts]),fill=fill,outline=o,width=4*S)
L,Wd,Hh=360,500,70   # length (x), depth (y), height
# shadow
sh=[iso(-20,-20,0),iso(L+20,-20,0),iso(L+20,Wd+20,0),iso(-20,Wd+20,0)]
d.polygon(P(sh),fill=(22,23,26))
# side faces
poly([(0,Wd,0),(L,Wd,0),(L,Wd,Hh),(0,Wd,Hh)],BODY_D)      # front
poly([(0,0,0),(0,Wd,0),(0,Wd,Hh),(0,0,Hh)],BODY)
poly([(L,0,0),(L,Wd,0),(L,Wd,Hh),(L,0,Hh)],BODY)          # right
# side grooves on right face
for k in range(6):
    yy=40+k*22
    d.line(P([iso(L,yy,15),iso(L,yy,Hh-15)]),fill=(18,18,20),width=4*S)
# top
poly([(0,0,Hh),(L,0,Hh),(L,Wd,Hh),(0,Wd,Hh)],BODY_L)
# yellow strip at back top + yellow side tab
poly([(0,0,Hh),(L,0,Hh),(L,40,Hh),(0,40,Hh)],YEL)
poly([(L,330,10),(L,400,10),(L,400,Hh-10),(L,330,Hh-10)],YEL)
# LCD window
poly([(30,55,Hh),(L-30,55,Hh),(L-30,205,Hh),(30,205,Hh)],LCD)
# brand on top below LCD

# 4 bays with batteries
for i in range(4):
    x0=24+i*82
    poly([(x0,250,Hh),(x0+64,250,Hh),(x0+64,480,Hh),(x0,480,Hh)],(14,14,16))
    if i!=2:
        # battery lying in bay (yellow + silver end)
        poly([(x0+12,262,Hh),(x0+52,262,Hh),(x0+52,330,Hh),(x0+12,330,Hh)],(205,208,214))
        poly([(x0+12,330,Hh),(x0+52,330,Hh),(x0+52,468,Hh),(x0+12,468,Hh)],YEL)
    # LED in LCD area per slot
    led=(70,70,70) if i==2 else ((60,230,80) if i==1 else (255,60,50))
    cx,cy=iso(x0+32,180,Hh); d.ellipse([(cx-7)*S,(cy-5)*S,(cx+7)*S,(cy+5)*S],fill=led,outline=o,width=2*S)
# LCD text bars (per slot %)
for i in range(4):
    x0=24+i*82
    if i==2: continue
    v=[0.62,1.0,0,0.35][i]
    p0=iso(x0+14,80,Hh); p1=iso(x0+14+36*v,80,Hh)
    d.line(P([p0,p1]),fill=(40,60,50),width=8*S)
# cable from back
c0=iso(L,Wd*0.2,Hh*0.5)
pts=[c0,(c0[0]+70,c0[1]+20),(c0[0]+120,c0[1]+100),(c0[0]+100,c0[1]+170),(c0[0]+40,c0[1]+215)]
d.line(P(pts),fill=(70,72,78),width=13*S,joint="curve")
d.line(P(pts),fill=(14,14,16),width=8*S,joint="curve")
k=2.0; px,py=c0[0]+20,c0[1]+222
def Q(x,y): return (px+x*k,py+y*k)
# ribbed strain relief
d.polygon(P([Q(10,-14),Q(26,-2),Q(12,16),Q(-4,4)]),fill=(30,30,33),outline=(90,92,98),width=2*S)
for j in range(3): d.line(P([Q(2+j*5,-6+j*5),Q(16+j*5,4+j*5)]),fill=(80,82,88),width=2*S)
# round body
d.ellipse(P([Q(-46,-6),Q(6,46)]),fill=(30,30,33),outline=(90,92,98),width=3*S)
d.ellipse(P([Q(-38,2),Q(-2,38)]),fill=(48,49,54),outline=(14,14,16),width=2*S)
# side earth clips
d.rectangle(P([Q(-44,16),Q(-37,27)]),fill=(200,200,205),outline=o,width=2*S)
d.rectangle(P([Q(-3,12),Q(4,23)]),fill=(200,200,205),outline=o,width=2*S)
# pins
for (ax,ay) in [(-28,12),(-12,26)]:
    d.line(P([Q(ax,ay),Q(ax-24,ay+11)]),fill=(205,205,210),width=int(4*k*S))
    d.ellipse(P([Q(ax-28,ay+7),Q(ax-19,ay+16)]),fill=(235,235,240),outline=o,width=2*S)
T(880,150,"Negro con banda amarilla,",22,(210,210,210))
T(880,182,"pantalla, 4 ranuras y",22,(210,210,210))
T(880,214,"aletas de ventilación.",22,(210,210,210))
T(880,246,"Sin marca real: ZOMBIECELL.",22,(210,210,210))
im.resize((W,H),Image.LANCZOS).save('/mnt/user-data/outputs/pilas/cargador_suelo_concepto.png')
