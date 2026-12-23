import sys; sys.path.insert(0,'/home/claude/pzrepo/tools/gen')
from posterkit import *
p=Poster(); d=p.d
p.title("SECURITY DOOR","CARDS",c2=BLUE)
# left: security door with card reader
p.panel([40,250,500,820])
d.rectangle([120,300,420,760],fill=(110,118,128),outline=O,width=6)        # frame
d.rectangle([150,330,390,760],fill=(150,158,168),outline=O,width=5)        # door
d.rectangle([180,360,360,470],fill=(120,128,138),outline=O,width=4)        # window plate
for i in range(4): d.line([(190,380+i*24),(350,380+i*24)],fill=(95,102,112),width=4)
d.rounded_rectangle([330,520,385,640],8,fill=(40,42,48),outline=O,width=4) # reader
d.rectangle([342,540,373,548],fill=RED)
d.line([(345,590),(370,590)],fill=(20,20,20),width=6)
# card being swiped
d.rounded_rectangle([250,560,350,620],8,fill=(60,120,210),outline=O,width=4)
d.rectangle([258,572,342,582],fill=(25,25,30))
d.rectangle([262,596,290,610],fill=YEL)
p.fit(270,780,"military · prison · hospital",30,440,GREY,'ma')
# right: what works
p.panel([524,250,984,820])
p.text(754,270,"PICK WITH",42,GREY,'ma')
items=[("ID card",(230,225,210)),("Camera film",(120,75,40)),("Credit card",(60,120,210)),("Badge",(200,170,60))]
for i,(t,c) in enumerate(items):
    y=330+i*78
    d.rounded_rectangle([560,y,650,y+56],8,fill=c,outline=O,width=4)
    d.rectangle([566,y+10,644,y+18],fill=(25,25,30))
    p.fit(670,y+28,t,36,215,WHITE,"lm")
    p.check(948,y+28,22)
y=660
d.line([(565,y+10),(650,y+46)],fill=(180,185,195),width=7)
d.arc([548,y-6,600,y+40],90,300,fill=(180,185,195),width=7)
p.fit(670,y+28,"Paperclip",36,215,GREY,"lm"); p.cross(948,y+28,20)
p.fit(754,745,"card or film breaks on a fail",32,420,GREY,'ma')
p.band("SANDBOX OPTIONS","Each card, film, fail chance, time · Survival Key Ring",color=BLUE,tc=(250,250,245))
p.save('/home/claude/pzrepo/mods/SimpleLockpickingSecurityDoorCards/Contents/mods/SecurityDoorCards/42/poster.png','/home/claude/pzrepo/mods/SimpleLockpickingSecurityDoorCards/preview.png')
