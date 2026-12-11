import sys; sys.path.insert(0,'/home/claude/pzrepo/tools/gen')
from posterkit import *
p=Poster(); d=p.d; p.title("WHISTLE","NECKLACE",c2=YEL)
p.panel([60,230,964,760])
DARK=(30,30,34); SKIN=(222,180,140); SH=(70,110,80)
# torso + head silhouette
d.ellipse([200,250,400,450],fill=SKIN,outline=DARK,width=6)
d.rectangle([265,430,335,490],fill=SKIN,outline=DARK,width=6)
d.rounded_rectangle([120,480,480,760],radius=70,fill=SH,outline=DARK,width=6)
d.polygon([(250,480),(300,560),(350,480)],fill=SKIN,outline=DARK)
# cord
d.line([(262,470),(300,610),(338,470)],fill=DARK,width=7,joint='curve')
# whistle (silver)
SIL=(205,210,215)
d.rounded_rectangle([272,606,352,650],radius=20,fill=SIL,outline=DARK,width=5)
d.rectangle([340,612,380,630],fill=SIL,outline=DARK,width=4)
d.ellipse([290,614,318,642],fill=(150,155,160),outline=DARK,width=3)
d.rectangle([294,598,306,610],fill=SIL,outline=DARK,width=3)
# sound lines
for k,r in enumerate((40,75,110)):
    d.arc([380-r,621-r,380+r,621+r],-40,40,fill=YEL,width=8)
# key
d.rounded_rectangle([640,380,800,540],radius=22,fill=(235,235,235),outline=DARK,width=8)
p.fit(720,460,"Q",110,120,DARK,'mm')
p.fit(720,610,"Shout key",44,300,WHITE,'mm')
p.fit(720,670,"blows it while worn",34,330,GREY,'mm',bold=False)
p.band("HANDS-FREE WHISTLE","Metal and bone whistles · Multiplayer",color=YEL)
p.save('/home/claude/pzrepo/mods/WhistleNecklace/Contents/mods/WhistleNecklace/42/poster.png','/home/claude/pzrepo/mods/WhistleNecklace/preview.png')
