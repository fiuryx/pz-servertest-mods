import sys; sys.path.insert(0,'/home/claude/pzrepo/tools/gen')
from posterkit import *
import math
p=Poster(); d=p.d; p.title("HAIR DRYER & IRON","CLOTHES DRYING",c2=YEL)
p.panel([60,230,964,760])
# hair dryer
PINK=(214,90,140); DARK=(40,40,46)
d.rounded_rectangle([150,330,430,440],radius=50,fill=PINK,outline=DARK,width=6)       # body
d.rectangle([410,345,470,425],fill=(120,120,128),outline=DARK,width=6)                 # nozzle
d.ellipse([130,320,210,450],fill=(180,70,115),outline=DARK,width=6)                   # back
for k in range(4): d.line([(150+k*14,345),(150+k*14,425)],fill=DARK,width=4)          # grille
d.polygon([(250,430),(320,430),(300,590),(230,590)],fill=PINK,outline=DARK)            # handle
d.line([(250,430),(230,590)],fill=DARK,width=6); d.line([(320,430),(300,590)],fill=DARK,width=6)
d.rectangle([262,470,292,500],fill=(240,240,240),outline=DARK,width=3)                 # switch
d.line([(265,590),(250,650),(300,690),(360,680)],fill=DARK,width=8,joint='curve')     # cord
d.rectangle([355,662,395,700],fill=(230,230,230),outline=DARK,width=4)                 # plug
d.line([(395,672),(415,672)],fill=DARK,width=5); d.line([(395,690),(415,690)],fill=DARK,width=5)
# hot air
for k,y in enumerate((355,385,415)):
    pts=[(490+i*12, y+8*math.sin(i/1.6+k)) for i in range(14)]
    d.line(pts,fill=(255,150,60),width=7)
# shirt
SH=(70,130,200)
d.polygon([(690,330),(740,300),(800,300),(850,330),(900,390),(860,420),(840,400),(840,600),(700,600),(700,400),(680,420),(640,390)],fill=SH,outline=DARK)
d.line([(740,300),(770,335),(800,300)],fill=DARK,width=5)
# drops evaporating
for (x,y,s) in [(650,470,1),(900,480,0.8),(660,560,0.7),(880,580,0.9)]:
    r=int(16*s); d.ellipse([x-r,y-r,x+r,y+r],fill=(140,200,255),outline=DARK,width=3)
    d.polygon([(x-r+3,y-4),(x+r-3,y-4),(x,y-r-18*s)],fill=(140,200,255))
p.fit(770,690,"100% → 0%",40,260,WHITE,'mm')
# hair straightener (two plates)
GR=(60,60,68)
d.polygon([(470,520),(640,560),(636,578),(466,540)],fill=GR,outline=DARK)
d.polygon([(470,548),(640,600),(634,618),(464,568)],fill=GR,outline=DARK)
d.rectangle([560,560,640,600],fill=(200,200,205))
d.ellipse([452,518,486,572],fill=(90,90,100),outline=DARK,width=4)
d.line([(452,548),(420,600),(410,650)],fill=DARK,width=6)
for k in range(3):
    x=580+k*22; d.arc([x-8,505,x+8,535],90,270,fill=(230,230,230),width=4); d.arc([x-8,480,x+8,510],270,90,fill=(230,230,230),width=4)
p.band("DRIES CLOTHES FAST","Needs electricity · Multiplayer",color=YEL)
p.save('/home/claude/pzrepo/mods/HairDryerStraightenerClothesDrying/Contents/mods/HairDryerStraightenerClothesDrying/42/poster.png','/home/claude/pzrepo/mods/HairDryerStraightenerClothesDrying/preview.png')
