import sys, math; sys.path.insert(0,'/home/claude/pzrepo/tools/gen')
from posterkit import *
OUT='/home/claude/pzrepo/tools/posters_pending/'
def radius(p,cx,cy,r):
    d=p.d
    d.ellipse([cx-r,cy-r,cx+r,cy+r],outline=(90,200,110),width=5)
    for a in range(0,360,12):
        x=cx+math.cos(math.radians(a))*r; y=cy+math.sin(math.radians(a))*r
    d.ellipse([cx-r,cy-r,cx+r,cy+r],fill=None)
def person(p,x,y,c=(70,130,200)):
    d=p.d; d.ellipse([x-18,y-62,x+18,y-26],fill=(230,190,150),outline=O,width=4)
    d.rounded_rectangle([x-24,y-26,x+24,y+30],10,fill=c,outline=O,width=4)
def fridge(p,x,y):
    d=p.d; d.rounded_rectangle([x,y,x+70,y+120],10,fill=(235,235,238),outline=O,width=5); d.line([(x,y+45),(x+70,y+45)],fill=O,width=4); d.rectangle([x+52,y+15,x+58,y+35],fill=O)
def cupboard(p,x,y):
    d=p.d; d.rectangle([x,y,x+110,y+80],fill=(150,105,60),outline=O,width=5); d.line([(x+55,y),(x+55,y+80)],fill=O,width=4)
    d.ellipse([x+44,y+34,x+50,y+42],fill=O); d.ellipse([x+60,y+34,x+66,y+42],fill=O)
def oven(p,x,y):
    d=p.d; d.rounded_rectangle([x,y,x+110,y+100],8,fill=(90,94,104),outline=O,width=5); d.rectangle([x+14,y+36,x+96,y+86],fill=(255,150,40),outline=O,width=4)
    for k in range(3): d.ellipse([x+14+k*30,y+10,x+30+k*30,y+26],fill=(40,40,44))
def sink(p,x,y):
    d=p.d; d.rectangle([x,y+40,x+110,y+70],fill=(190,195,205),outline=O,width=5); d.line([(x+55,y+40),(x+55,y),(x+80,y)],fill=(160,165,175),width=10)
    d.polygon([(x+80,y+10),(x+72,y+28),(x+88,y+28)],fill=BLUE); d.ellipse([x+71,y+20,x+89,y+38],fill=BLUE)
def pot(p,x,y):
    d=p.d; d.rounded_rectangle([x,y,x+90,y+60],10,fill=(150,155,165),outline=O,width=5); d.rectangle([x-14,y+8,x,y+16],fill=O); d.rectangle([x+90,y+8,x+104,y+16],fill=O)
    d.rectangle([x+6,y+6,x+84,y+18],fill=(120,180,240))
def crate(p,x,y,c=(170,120,70)):
    d=p.d; d.rectangle([x,y,x+90,y+70],fill=c,outline=O,width=5); d.line([(x,y+24),(x+90,y+24)],fill=O,width=3)

# ---------------- AutoCook
p=Poster(); d=p.d
p.title("AUTOCOOK","RANGE & EXTRAS",c2=ORANGE)
cx,cy,r=512,520,260
d.ellipse([cx-r,cy-r,cx+r,cy+r],outline=(90,200,110),width=6)
fridge(p,300,310); cupboard(p,640,300); sink(p,270,600); oven(p,660,590)
pot(p,470,450)
for (x,y) in [(360,380),(690,340),(320,640),(700,640)]:
    for k in range(0,1,1): pass
def dash(x0,y0,x1,y1):
    n=int(math.hypot(x1-x0,y1-y0)/22)
    for i in range(0,n,2):
        a=i/n; b=(i+1)/n
        d.line([(x0+(x1-x0)*a,y0+(y1-y0)*a),(x0+(x1-x0)*b,y0+(y1-y0)*b)],fill=YEL,width=6)
for (x,y) in [(370,420),(690,390),(380,640),(660,640)]: dash(512,600,x,y)
person(p,512,640)
# pasta box near pot
d.rectangle([575,470,615,520],fill=(240,210,90),outline=O,width=4); d.line([(582,480),(608,480)],fill=O,width=3)
# kitchen timer by the oven
tx,ty=810,560
d.rectangle([tx-10,ty-48,tx+10,ty-36],fill=(200,60,50),outline=O,width=3)
d.ellipse([tx-38,ty-40,tx+38,ty+36],fill=(225,70,60),outline=O,width=5)
d.ellipse([tx-27,ty-29,tx+27,ty+25],fill=(250,248,240),outline=O,width=3)
for a in range(0,360,30):
    x0=tx+math.cos(math.radians(a))*22; y0=ty-2+math.sin(math.radians(a))*22
    x1=tx+math.cos(math.radians(a))*26; y1=ty-2+math.sin(math.radians(a))*26
    d.line([(x0,y0),(x1,y1)],fill=O,width=2)
d.line([(tx,ty-2),(tx+14,ty-16)],fill=O,width=4)
p.band("WATER · PASTA & RICE · OVEN · TIMER","Ingredients from every container in range",color=ORANGE)
p.save(OUT+'AutoCookRange_poster.png',OUT+'AutoCookRange_preview.png')

# ---------------- Manage Containers
p=Poster(); d=p.d
p.title("MANAGE CONTAINERS","RANGE",c2=GREEN)
d.ellipse([cx-r,cy-r,cx+r,cy+r],outline=(90,200,110),width=6)
person(p,512,560)
labels=[("Food",(200,90,70),300,330),("Tools",(90,140,200),640,320),("Ammo",(200,170,60),280,620),("Medical",(220,220,225),650,620)]
for t,c,x,y in labels:
    crate(p,x,y,(150,110,70))
    d.rounded_rectangle([x+8,y+32,x+82,y+62],6,fill=c,outline=O,width=3)
    p.fit(x+45,y+47,t,24,70,O,'mm')
    p.arrow(512,520,x+45+(512-(x+45))*0.35,y+35+(520-(y+35))*0.35,YEL,10)
p.band("SORT INTO CONTAINERS IN RANGE","Walks to each assigned container, nearest first",color=GREEN)
p.save(OUT+'ManageContainersRange_poster.png',OUT+'ManageContainersRange_preview.png')
