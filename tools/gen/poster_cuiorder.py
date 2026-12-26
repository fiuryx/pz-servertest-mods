import sys; sys.path.insert(0,'/home/claude/pzrepo/tools/gen')
from posterkit import *
p=Poster(); d=p.d; p.title("CLEANUI + OCD INVENTORY","CONTAINER ORDER SYNC",c2=YEL)
p.panel([60,230,964,800])
DARK=(30,30,34)
def icon(kind,x,y):
    d.rounded_rectangle([x,y,x+110,y+110],radius=14,fill=(58,62,72),outline=(95,100,112),width=4)
    cx,cy=x+55,y+55
    if kind=="inv":
        d.rectangle([cx-30,cy-22,cx+30,cy+30],fill=(150,120,80),outline=DARK,width=4); d.line([cx-30,cy-6,cx+30,cy-6],fill=DARK,width=4)
    elif kind=="pack":
        d.rounded_rectangle([cx-28,cy-34,cx+28,cy+36],radius=12,fill=(80,110,60),outline=DARK,width=4); d.rectangle([cx-18,cy+2,cx+18,cy+26],fill=(65,92,48),outline=DARK,width=3)
    elif kind=="belt":
        d.rectangle([cx-40,cy-8,cx+40,cy+8],fill=(110,80,50),outline=DARK,width=3); d.rectangle([cx-12,cy-14,cx+12,cy+14],outline=(210,190,90),width=5)
    elif kind=="fanny":
        d.ellipse([cx-34,cy-18,cx+34,cy+22],fill=(60,90,160),outline=DARK,width=4); d.line([cx-48,cy-4,cx-34,cy-4],fill=DARK,width=5); d.line([cx+34,cy-4,cx+48,cy-4],fill=DARK,width=5)
order=["pack","inv","fanny","belt"]
bad=["inv","belt","pack","fanny"]
for i,k in enumerate(bad): icon(k,200,298+i*112)
for i,k in enumerate(order): icon(k,710,298+i*112)
p.fit(255,285,"Before",36,260,GREY,'ms')
p.fit(765,285,"With the fix",36,300,WHITE,'ms')
p.cross(390,540); p.check(640,540)
p.fit(512,778,"after leaving and joining the server",30,860,GREY,'mm',bold=False)
p.band("YOUR BAG ORDER IS KEPT","Sent to the server · Multiplayer",color=YEL)
p.save('/home/claude/pzrepo/mods/CleanUIOCDInventoryContainerOrderSync/Contents/mods/CleanUIContainerOrderFix/42/poster.png','/home/claude/pzrepo/mods/CleanUIOCDInventoryContainerOrderSync/preview.png')
