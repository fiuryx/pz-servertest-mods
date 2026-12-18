import sys; sys.path.insert(0,'/home/claude/pzrepo/tools/gen')
from posterkit import *
from PIL import Image
p=Poster(); d=p.d
p.title("ITEM STATUS","FOR CLEANUI",c2=ORANGE,y=30)
TILE=190; GAP=30; X0=(1024-(4*TILE+3*GAP))//2; Y0=262
def tile(i,j,label):
    x=X0+j*(TILE+GAP); y=Y0+i*(TILE+80)
    d.rounded_rectangle([x,y,x+TILE,y+TILE],14,fill=(52,55,64),outline=(90,94,104),width=4)
    p.fit(x+TILE/2,y+TILE+10,label,28,TILE+20,GREY,'ma')
    return x,y
def bars(x,y,vals):
    h=18
    for k,(v,c) in enumerate(vals):
        by=y+TILE-10-(len(vals)-k)*(h+4)
        p.bar(x+12,by,TILE-24,h,v,c)
# 1 axe: condition + head
x,y=tile(0,0,"Condition")
d.line([(x+50,y+120),(x+120,y+30)],fill=(150,100,50),width=14)
d.polygon([(x+100,y+30),(x+140,y+40),(x+132,y+80),(x+104,y+62)],fill=(170,175,185),outline=O)
bars(x,y,[(0.85,GREEN),(0.4,ORANGE)])
# 2 lighter: contents
x,y=tile(0,1,"Contents")
d.rounded_rectangle([x+60,y+40,x+110,y+120],8,fill=(220,60,50),outline=O,width=4); d.rectangle([x+66,y+26,x+104,y+42],fill=(180,180,190),outline=O,width=3)
bars(x,y,[(0.6,BLUE)])
# 3 bread: freshness
x,y=tile(0,2,"Freshness")
d.ellipse([x+30,y+45,x+140,y+115],fill=(205,150,80),outline=O,width=4)
for k in range(3): d.line([(x+60+k*25,y+55),(x+50+k*25,y+100)],fill=(150,100,50),width=4)
bars(x,y,[(0.45,ORANGE)])
# 4 tire: vehicle parts
x,y=tile(0,3,"Car parts")
d.ellipse([x+40,y+25,x+130,y+115],fill=(30,30,32),outline=O,width=4); d.ellipse([x+66,y+51,x+104,y+89],fill=(160,165,175),outline=O,width=3)
bars(x,y,[(0.55,YEL)])
# 5 shirt: blood/dirt/wet icons + condition
x,y=tile(1,0,"Blood · dirt · wet")
d.polygon([(x+50,y+30),(x+120,y+30),(x+150,y+60),(x+132,y+76),(x+122,y+66),(x+122,y+125),(x+48,y+125),(x+48,y+66),(x+38,y+76),(x+20,y+60)],fill=(90,140,200),outline=O)
for k,(c) in enumerate([(200,30,30),(120,85,40),(80,160,240)]):
    cx=x+TILE-20-k*30; cy=y+20
    d.polygon([(cx,cy-12),(cx-9,cy+4),(cx+9,cy+4)],fill=c); d.ellipse([cx-9,cy-4,cx+9,cy+12],fill=c,outline=O,width=2)
bars(x,y,[(0.7,GREEN)])
# 6 book: read status + "I have it"
x,y=tile(1,1,"Read · I have it")
d.rectangle([x+45,y+25,x+125,y+120],fill=(150,60,50),outline=O,width=4); d.rectangle([x+55,y+40,x+115,y+60],fill=(230,210,160))
p.check(x+TILE-30,y+30,20)
bars(x,y,[(0.65,(150,115,240))])
# 7 battery: shrinking bar
x,y=tile(1,2,"Battery wear")
try:
    b=Image.open('/home/claude/pzrepo/mods/ZombiecellRechargeableBatteries/Contents/mods/ZombiecellRechargeableBatteries/common/media/textures/Item_RechargeableBattery.png').resize((128,128),Image.NEAREST)
    p.im.paste(b,(int(x+21),int(y+6)),b)
except Exception: pass
d.rectangle([x+12+(TILE-24)*0.55,y+TILE-32,x+TILE-12,y+TILE-14],fill=(40,42,48))
p.bar(x+12,y+TILE-32,(TILE-24)*0.55,18,0.6,BLUE)
# 8 container button: capacity
x,y=tile(1,3,"Capacity")
d.rounded_rectangle([x+45,y+40,x+125,y+125],14,fill=(110,120,70),outline=O,width=4); d.arc([x+60,y+18,x+110,y+60],180,360,fill=O,width=6)
p.bar(x+TILE-28,y+20,16,TILE-40,0,RED)
d.rectangle([x+TILE-25,y+20+(TILE-40)*0.1,x+TILE-15,y+TILE-23],fill=ORANGE)
p.band("SEE EVERYTHING AT A GLANCE","Bars and icons on items and container buttons · Build 42",color=ORANGE)
p.save('/home/claude/pzrepo/mods/ItemStatusCleanUI/Contents/mods/EstadoObjetosCleanUI/42/poster.png','/home/claude/pzrepo/mods/ItemStatusCleanUI/preview.png')
