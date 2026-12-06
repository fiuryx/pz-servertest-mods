import sys; sys.path.insert(0,'/home/claude/pzrepo/tools/gen')
from posterkit import *
M='/home/claude/pzrepo/mods/'
p=Poster(); d=p.d; p.title("NESTED CONTAINERS","MULTI-MOVE FIX",c2=BLUE)
# shelf with a bag inside, several books flying in
d.rounded_rectangle([560,260,940,720],16,fill=(110,76,46),outline=O,width=5)
for y in (400,560):
    d.rectangle([575,y,925,y+14],fill=(80,54,32),outline=O,width=3)
d.rounded_rectangle([660,430,840,555],14,fill=(60,90,150),outline=O,width=5)   # bag/binder in shelf
d.rectangle([690,455,810,470],fill=(230,230,230))
cols=[(200,70,70),(70,150,90),(210,170,60),(120,90,170)]
for i,c in enumerate(cols):
    x,y=120+i*40,300+i*90
    d.rounded_rectangle([x,y,x+110,y+70],8,fill=c,outline=O,width=4)
    p.arrow(x+125,y+35,640,490,GREEN,10)
p.check(860,330,40)
d.rounded_rectangle([90,750,934,820],12,fill=(60,40,44),outline=O,width=3)
p.fit(512,785,'"Take it out of the bag first"',36,800,(230,120,110),'mm',bold=False)
d.line([(170,787),(854,787)],fill=RED,width=4)
p.band("ALL SELECTED ITEMS ARE MOVED","Bags inside shelves, crates, trunks · Multiplayer",color=BLUE,tc=WHITE)
p.save(M+'NestedContainersMultiMoveFix/Contents/mods/NestedContainersMultiMoveFix/42/poster.png',M+'NestedContainersMultiMoveFix/preview.png')
