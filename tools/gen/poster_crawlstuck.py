import sys; sys.path.insert(0,'/home/claude/pzrepo/tools/gen')
from posterkit import *
p=Poster(); d=p.d; p.title("CRAWL","STUCK FIX",c2=YEL)
p.panel([60,230,964,830])
DARK=(30,30,34); CAR=(70,120,190); GLASS=(170,205,230); WHEEL=(45,45,50); SKIN=(225,185,150); SHIRT=(200,90,60)
# car, raised view
d.rounded_rectangle([140,400,640,540],radius=30,fill=CAR,outline=DARK,width=7)
d.polygon([(220,405),(290,310),(500,310),(570,405)],fill=CAR,outline=DARK)
d.line([(220,405),(290,310),(500,310),(570,405)],fill=DARK,width=7)
d.polygon([(255,397),(310,330),(390,330),(390,397)],fill=GLASS,outline=DARK)
d.polygon([(405,397),(405,330),(490,330),(540,397)],fill=GLASS,outline=DARK)
for cx in (240,540):
    d.ellipse([cx-55,500,cx+55,610],fill=WHEEL,outline=DARK,width=6)
    d.ellipse([cx-22,533,cx+22,577],fill=(150,150,155))
d.line([(90,612),(940,612)],fill=(120,120,120),width=5)
# crawling figure leaving the car
d.rounded_rectangle([560,575,700,603],radius=12,fill=SHIRT,outline=DARK,width=4)
d.ellipse([695,565,735,605],fill=SKIN,outline=DARK,width=4)
# arrow out, then standing figure
p.arrow(745,590,805,590)
d.ellipse([835,470,875,510],fill=SKIN,outline=DARK,width=4)
d.rounded_rectangle([830,512,880,580],radius=10,fill=SHIRT,outline=DARK,width=4)
d.line([(845,580),(840,610)],fill=DARK,width=10); d.line([(865,580),(870,610)],fill=DARK,width=10)
p.check(855,410,r=42)
p.fit(512,680,"Always gets up after crawling",36,860,WHITE,'mm')
p.fit(512,730,"out from under the car, when blocked, or after a safe time",28,860,GREY,'mm',bold=False)
p.band("NO ENDLESS CRAWLING","Patch for Crawl · Multiplayer",color=YEL)
p.save('/home/claude/pzrepo/mods/CrawlStuckFix/Contents/mods/CrawlStuckFix/42/poster.png','/home/claude/pzrepo/mods/CrawlStuckFix/preview.png')
