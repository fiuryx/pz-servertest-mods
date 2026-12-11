import sys; sys.path.insert(0,'/home/claude/pzrepo/tools/gen')
from posterkit import *
p=Poster(); d=p.d; p.title("THIMBLE","SEWING",c2=YEL)
DARK=(30,30,34); SILV=(190,195,205); SILV2=(150,155,168)
def thimble(cx,cy,s=1.0):
    w=int(62*s); top=cy-int(40*s); bot=cy+int(70*s)
    d.polygon([(cx-w,top),(cx+w,top),(cx+w+8,bot),(cx-w-8,bot)],fill=SILV,outline=DARK)
    d.pieslice([cx-w,top-w,cx+w,top+w],180,360,fill=SILV,outline=DARK,width=5)
    d.line([(cx-w,top),(cx-w-8,bot)],fill=DARK,width=5); d.line([(cx+w,top),(cx+w+8,bot)],fill=DARK,width=5)
    d.rectangle([cx-w-10,bot-14,cx+w+10,bot+4],fill=SILV2,outline=DARK,width=5)
    for r in range(5):
        for c in range(-4,5):
            x=cx+c*int(14*s)+(r%2)*int(7*s); y=top-int(34*s)+r*int(20*s)
            if abs(x-cx)<w-12 and (y>top-int(40*s)+abs(x-cx)*0.4): d.ellipse([x-4,y-4,x+4,y+4],fill=SILV2)
# left panel: scratches
p.panel([50,230,500,800])
p.fit(275,280,"Without a thimble",34,420,WHITE,'mm')
# finger + needle + scratch
d.rounded_rectangle([170,360,270,600],radius=48,fill=(230,190,160),outline=DARK,width=5)
d.line([(120,470),(400,400)],fill=(200,200,210),width=8); d.ellipse([392,392,410,410],outline=DARK,width=4)
for (x,y) in ((185,500),(205,535),(190,565)): d.line([(x,y),(x+50,y+14)],fill=RED,width=6)
p.fit(275,660,"Lvl 0-2: 50%%  ·  3-5: 10%%".replace('%%','%'),28,420,GREY,'mm',bold=False)
p.fit(275,700,"6-10: 5% chance of",28,420,GREY,'mm',bold=False)
p.fit(275,740,"a scratched hand",28,420,GREY,'mm',bold=False)
# right panel: thimble + speed
p.panel([524,230,974,800])
p.fit(749,280,"With a thimble",34,420,WHITE,'mm')
thimble(640,420,0.9)
p.check(640,560,r=40)
# exponential bars
base=620
for i,l in enumerate(range(2,11)):
    v=1.75**((l-1)/9)-1
    hgt=int(30+v/0.75*230)
    x=740+i*24
    d.rectangle([x,base-hgt,x+16,base],fill=YEL if l==10 else GREEN)
p.fit(845,650,"Faster each level",28,260,GREY,'mm',bold=False)
p.fit(749,700,"Safe from Tailoring 3",28,420,GREY,'mm',bold=False)
p.fit(749,740,"Up to 75% faster at 10",28,420,GREY,'mm',bold=False)
p.band("GIVE THE THIMBLE A USE","Patches & tailoring · Multiplayer",color=YEL)
p.save('/home/claude/pzrepo/mods/ThimbleSewing/Contents/mods/ThimbleSewing/42/poster.png','/home/claude/pzrepo/mods/ThimbleSewing/preview.png')
