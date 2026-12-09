import sys; sys.path.insert(0,'/home/claude/pzrepo/tools/gen')
from posterkit import *
p=Poster(); d=p.d; p.title("FLIERS","ON THE MAP",c2=YEL)
p.panel([60,230,964,760])
# the map: dark (unknown) with a revealed patch
mx0,my0,mx1,my1=480,270,930,720
d.rectangle([mx0,my0,mx1,my1],fill=(40,42,48),outline=O,width=4)
rx0,ry0,rx1,ry1=600,380,820,580
d.rectangle([rx0,ry0,rx1,ry1],fill=(222,214,186))
for x in range(rx0,rx1,44): d.line([(x,ry0),(x,ry1)],fill=(255,255,255),width=8)
for y in range(ry0,ry1,50): d.line([(rx0,y),(rx1,y)],fill=(255,255,255),width=8)
for bx,by in [(612,392),(660,442),(704,392),(752,492),(612,492),(704,530)]:
    d.rectangle([bx,by,bx+30,by+28],fill=(170,150,120),outline=(120,100,80),width=2)
d.rectangle([rx0,ry0,rx1,ry1],outline=YEL,width=5)
# pin
cx,cy=716,446
d.ellipse([cx-26,cy-70,cx+26,cy-18],fill=RED,outline=O,width=4); d.polygon([(cx-18,cy-34),(cx+18,cy-34),(cx,cy)],fill=RED,outline=O)
d.ellipse([cx-9,cy-53,cx+9,cy-35],fill=WHITE)
# the flier
fx0,fy0=110,300
d.polygon([(fx0,fy0+20),(fx0+260,fy0),(fx0+290,fy0+340),(fx0+30,fy0+360)],fill=(245,240,225),outline=O,width=4)
d.rectangle([fx0+50,fy0+50,fx0+240,fy0+110],fill=RED)
p.fit(fx0+145,fy0+80,"GAS & MOTEL",30,180,WHITE,'mm')
for k in range(5): d.line([(fx0+55,fy0+150+k*32),(fx0+245,fy0+146+k*32)],fill=(150,150,150),width=8)
p.arrow(420,480,560,480,GREEN,12)
p.band("READ A FLIER, FIND THE PLACE","133 fliers and brochures · Multiplayer",color=YEL)
p.save('/home/claude/pzrepo/mods/PrintMediaMapReveal/Contents/mods/PrintMediaMapReveal/42/poster.png','/home/claude/pzrepo/mods/PrintMediaMapReveal/preview.png')
