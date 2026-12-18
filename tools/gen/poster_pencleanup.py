import sys; sys.path.insert(0,'/home/claude/pzrepo/tools/gen')
from posterkit import *
p=Poster(); d=p.d; p.title("RAKE FEATHERS","SHOVEL DUNG",c2=YEL)
p.panel([60,230,964,760])
DARK=(30,30,34); WOOD=(150,105,60); MET=(170,175,180)
# ground strip
d.rectangle([90,620,934,700],fill=(96,120,60))
# rake (left)
d.line([(180,300),(330,600)],fill=WOOD,width=14)
d.polygon([(285,590),(385,590),(375,612),(295,612)],fill=MET,outline=DARK)
for k in range(6): d.line([(296+k*16,612),(292+k*16,642)],fill=MET,width=5)
# feathers
for (x,y,a) in [(200,650,0),(250,668,1),(130,640,2)]:
    d.ellipse([x-28,y-9,x+28,y+9],fill=(245,245,240),outline=DARK,width=3); d.line([(x-34,y+4),(x+30,y-4)],fill=DARK,width=3)
# shovel (right)
d.line([(760,290),(640,560)],fill=WOOD,width=14)
d.rectangle([742,270,790,292],fill=WOOD,outline=DARK,width=3)
d.polygon([(610,550),(680,580),(650,650),(590,625)],fill=MET,outline=DARK)
for (x,y) in [(700,655),(745,665),(790,650)]:
    d.ellipse([x-22,y-14,x+22,y+12],fill=(110,80,40),outline=DARK,width=3)
# sack in the middle
d.polygon([(445,420),(575,420),(600,640),(420,640)],fill=(200,175,120),outline=DARK)
d.line([(455,440),(565,440)],fill=DARK,width=6)
d.ellipse([480,560,540,600],fill=(245,245,240),outline=DARK,width=2); d.ellipse([500,590,550,620],fill=(110,80,40),outline=DARK,width=2)
p.band("CLEAN THE ANIMAL PENS","Into a bag or sack · Multiplayer",color=YEL)
p.save('/home/claude/pzrepo/mods/RakeFeathersShovelDung/Contents/mods/RakeFeathersShovelDung/42/poster.png','/home/claude/pzrepo/mods/RakeFeathersShovelDung/preview.png')
