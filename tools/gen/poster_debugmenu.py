import sys; sys.path.insert(0,'/home/claude/pzrepo/tools/gen')
from posterkit import *
p=Poster(); d=p.d
p.title("DEBUG MENU","B42 MP FIXES",c2=(150,120,240))
# left: role fix
p.panel([40,250,500,820])
p.text(270,270,"ROLE",46,GREY,'ma')
d.rounded_rectangle([90,350,450,420],14,fill=(90,70,140),outline=O,width=4)
p.fit(270,385,"SP_DebugMenu",40,330,(230,220,255),'mm')
d.line([(95,388),(445,382)],fill=RED,width=8)
p.arrow(270,440,270,540,GREEN,18)
d.rounded_rectangle([140,575,400,650],14,fill=(50,120,70),outline=O,width=4)
p.text(270,612,"Admin",48,WHITE,'mm')
p.fit(270,700,"real role back",34,420,GREY,'ma')
p.fit(270,745,"in multiplayer",34,420,GREY,'ma')
# right: remove brush
p.panel([524,250,984,820])
p.text(754,270,"REMOVE BRUSH",42,GREY,'ma')
for i in range(6):
    d.line([(560,350+i*60),(950,350+i*60)],fill=(60,64,72),width=2)
for i in range(7):
    d.line([(560+i*65,350),(560+i*65,650)],fill=(60,64,72),width=2)
# fence being removed (faded) inside dashed box
for k in range(0,380,24): d.line([(570+k,380),(582+k,380)],fill=YEL,width=5); d.line([(570+k,640),(582+k,640)],fill=YEL,width=5)
for k in range(0,260,24): d.line([(570,380+k),(570,392+k)],fill=YEL,width=5); d.line([(950,380+k),(950,392+k)],fill=YEL,width=5)
for x in (620,720,820,900):
    d.rectangle([x,430,x+16,600],fill=(120,110,100))
d.rectangle([600,460,930,476],fill=(120,110,100)); d.rectangle([600,550,930,566],fill=(120,110,100))
d.line([(880,330),(780,480)],fill=(150,100,50),width=16); d.polygon([(760,470),(800,500),(770,540),(735,505)],fill=RED,outline=O)
p.fit(754,700,"removes everything",34,420,GREY,'ma')
p.fit(754,745,"again in 42.22",34,420,GREY,'ma')
p.band("3 FIXES IN 1","Role tag · Remove brush · Tile brush synced in MP",color=(150,120,240))
p.save('/home/claude/pzrepo/tools/posters_pending/DebugMenuMPFixes_poster.png','/home/claude/pzrepo/tools/posters_pending/DebugMenuMPFixes_preview.png')
