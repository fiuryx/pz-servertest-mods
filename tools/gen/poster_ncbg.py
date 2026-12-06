import sys; sys.path.insert(0,'/home/claude/pzrepo/tools/gen')
from posterkit import *
M='/home/claude/pzrepo/mods/'
p=Poster(); d=p.d; p.title("NESTED CONTAINERS","BAG GROUPS",c2=BLUE)
bagcols=[(70,110,160),(150,80,60),(80,130,80),(170,140,60),(120,80,150),(60,140,140),(160,70,110),(110,110,110)]
def bag(x,y,s,c):
    d.rounded_rectangle([x+8,y+14,x+s-8,y+s-6],10,fill=c,outline=O,width=4)
    d.arc([x+s*0.3,y+2,x+s*0.7,y+s*0.4],180,360,fill=O,width=5)
def shelf(x,y,s):
    d.rounded_rectangle([x+6,y+6,x+s-6,y+s-6],6,fill=(110,76,46),outline=O,width=4)
    d.line([(x+10,y+s/2),(x+s-10,y+s/2)],fill=O,width=4)
s=72
# left: long column
x=180; y=240
d.rounded_rectangle([x-12,y-12,x+s+12,y+s*8+12],12,fill=(40,42,48),outline=O,width=3)
shelf(x,y,s)
for i in range(7): bag(x,y+s*(i+1),s,bagcols[i])
p.text(x+s/2+120,y+20,"BEFORE",40,(230,120,110),'lm')
# right: grouped
x2=700; y2=240
d.rounded_rectangle([x2-12,y2-12,x2+s+12,y2+s*2+14],12,fill=(40,42,48),outline=O,width=3)
shelf(x2,y2,s)
bag(x2,y2+s,s,bagcols[0])
d.rounded_rectangle([x2+s-46,y2+2*s-34,x2+s+4,y2+2*s-2],6,fill=(30,56,108),outline=(140,180,255),width=3)
p.text(x2+s-21,y2+2*s-18,"+6",24,WHITE,'mm')
p.arrow(330,520,640,400,GREEN,12)
p.text(x2+s+40,y2+20,"AFTER",40,(150,230,150),'lm')
p.band("FEWER ICONS IN THE COLUMN","From 4 bags (Mod Options) · click +N to open · CleanUI ok",color=BLUE,tc=WHITE)
p.save(M+'NestedContainersBagGroups/Contents/mods/NestedContainersBagGroups/42/poster.png',M+'NestedContainersBagGroups/preview.png')
