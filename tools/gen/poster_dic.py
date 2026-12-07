import sys; sys.path.insert(0,'/home/claude/pzrepo/tools/gen')
from posterkit import *
M='/home/claude/pzrepo/mods/'
p=Poster(); d=p.d; p.title("DROP INTO","CONTAINERS",c2=GREEN)
# item list panel
p.panel([90,230,934,800])
rows=[("Carpentry binder",(150,90,50),True),("Fishing binder",(60,110,170),True),
      ("Glassmaking binder",(235,235,235),True),("Cooking binder",(200,70,70),True),
      ("Glassmaking I",(220,190,90),False),("Glassmaking III",(220,190,90),False)]
y0=260; h=82
for i,(name,c,binder) in enumerate(rows):
    y=y0+i*h
    if i==2:
        d.rectangle([100,y,924,y+h-6],fill=(48,96,52),outline=GREEN,width=4)
    if i>=4:
        d.rectangle([100,y,924,y+h-6],fill=(70,72,80))
    if binder:
        d.rounded_rectangle([120,y+12,170,y+66],6,fill=c,outline=O,width=3)
        d.rectangle([130,y+28,160,y+34],fill=(30,30,30))
    else:
        d.rounded_rectangle([120,y+14,175,y+64],6,fill=c,outline=O,width=3)
        d.line([(130,y+24),(165,y+54)],fill=(60,60,60),width=4)
    p.fit(200,y+39,name,36,520,WHITE,'lm',bold=False)
    p.fit(900,y+39,"Container" if binder else "Skill book",30,260,(230,190,100),'rm',bold=False)
p.arrow(560,y0+4*h+20,560,y0+2*h+60,GREEN,12)
p.check(650,y0+2*h+38,30)
p.band("DRAG ITEMS ONTO A BAG IN THE LIST","Bags · binders · key rings · Multiplayer",color=GREEN,tc=(25,25,22))
p.save(M+'DropIntoContainers/Contents/mods/DropIntoContainers/42/poster.png',M+'DropIntoContainers/preview.png')
