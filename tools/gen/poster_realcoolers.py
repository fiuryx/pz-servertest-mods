import sys; sys.path.insert(0,'/home/claude/pzrepo/tools/gen')
from posterkit import *
p=Poster(); d=p.d
ICE=(120,200,250)
p.title("REAL COOLERS","COLD PACKS · CAR ADAPTER",c2=ICE)
# left: freezer -> cooler -> thaw
p.panel([40,250,500,820])
p.text(270,270,"COLD PACKS",42,GREY,'ma')
steps=[("Freezer",(90,170,235),100),("Cooler",(120,200,250),60),("Warm",(220,120,60),5)]
for i,(t,c,v) in enumerate(steps):
    y=350+i*140
    d.rounded_rectangle([80,y,200,y+90],14,fill=(150,210,245),outline=O,width=4)
    d.rectangle([92,y+60,188,y+78],fill=(40,44,50))
    d.rectangle([92,y+60,92+int(96*v/100),y+78],fill=c)
    p.fit(225,y+20,t,40,250,WHITE,'la')
    p.fit(225,y+62,"%d %%"%v if v>5 else "thawed",30,250,GREY,'la')
    if i<2: p.arrow(140,y+100,140,y+130,ICE,10)
p.fit(270,770,"more food & heat = faster",30,430,GREY,'ma')
# right: car + cooler
p.panel([524,250,984,820])
p.text(754,270,"IN THE CAR",42,GREY,'ma')
d.rounded_rectangle([570,470,940,600],30,fill=(70,90,120),outline=O,width=5)       # car body
d.polygon([(640,470),(700,390),(830,390),(890,470)],fill=(90,115,150),outline=O)  # cabin
d.polygon([(660,465),(708,400),(760,400),(760,465)],fill=(170,210,235),outline=O)
d.polygon([(772,465),(772,400),(822,400),(868,465)],fill=(170,210,235),outline=O)
for cx in (650,860): d.ellipse([cx-42,560,cx+42,644],fill=(30,30,32),outline=O,width=4); d.ellipse([cx-16,586,cx+16,618],fill=(150,150,155))
d.rounded_rectangle([700,660,860,760],12,fill=(225,230,235),outline=O,width=5)    # cooler
d.rectangle([700,660,860,690],fill=(60,130,210),outline=O,width=5)
d.line([(860,700),(905,660),(905,600)],fill=(25,25,28),width=8)
p.fit(754,780,"12 V adapter",34,420,GREY,'ma')
p.band("REALISTIC COOLERS","Freeze packs · they thaw · enough of them keep food cold",color=ICE)
p.save('/home/claude/pzrepo/mods/RealCoolers/Contents/mods/RealCoolers/42/poster.png','/home/claude/pzrepo/mods/RealCoolers/preview.png')
