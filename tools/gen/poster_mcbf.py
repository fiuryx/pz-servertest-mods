import sys; sys.path.insert(0,'/home/claude/pzrepo/tools/gen')
from posterkit import *
p=Poster(); d=p.d; p.title("MANAGE CONTAINERS","BETTER FILTERS",c2=YEL)
p.panel([50,230,974,800])
# left: containers within reach
lx0,ly0,lx1,ly1=80,260,380,770
d.rounded_rectangle([lx0,ly0,lx1,ly1],radius=14,fill=(22,23,28),outline=(80,84,94),width=3)
p.fit(lx0+16,ly0+30,"Within reach (7)",26,lx1-lx0-30,WHITE,'lm')
crow=[("Pantry","6 categories",True,True),("Fridge","4 categories",False,True),("Shelf","Not configured",False,False),("Shelf","Not configured",False,False),("Crate","2 categories",False,True)]
y=ly0+64
for n,sm,sel,conf in crow:
    d.rectangle([lx0+14,y,lx1-14,y+78],fill=(120,62,28) if sel else (36,38,44),outline=(80,84,94),width=2)
    d.rounded_rectangle([lx0+24,y+12,lx0+78,y+66],radius=6,fill=(150,110,70),outline=(60,40,20),width=2)
    if conf: d.ellipse([lx0+64,y+52,lx0+84,y+72],fill=(90,200,110),outline=(20,60,30),width=2)
    p.fit(lx0+96,y+22,n,26,lx1-lx0-120,WHITE,'lm')
    p.fit(lx0+96,y+54,sm,20,lx1-lx0-120,GREY if not conf else (200,200,200),'lm',bold=False)
    y+=86
# right: presets column
x0,y0,x1,y1=410,260,944,770
d.rounded_rectangle([x0,y0,x1,y1],radius=14,fill=(22,23,28),outline=(80,84,94),width=3)
p.text(x0+20,y0+18,"Saved presets (12)",28)
d.rounded_rectangle([x0+20,y0+64,x1-20,y0+114],radius=8,fill=(50,52,60),outline=(110,114,124),width=2)
d.ellipse([x0+34,y0+74,x0+62,y0+102],outline=WHITE,width=4); d.line([(x0+58,y0+98),(x0+72,y0+112)],fill=WHITE,width=5)
p.text(x0+86,y0+89,"food",26,WHITE,'lm',bold=False)
rows=[("Pantry - canned food","6 categories, 2 incl., 0 excl.",True),("Fridge food","4 categories, 0 incl., 1 excl.",False),("Food crates","9 categories, 0 incl., 0 excl.",False)]
y=y0+134
for n,s,sel in rows:
    d.rectangle([x0+20,y,x1-20,y+76],fill=(120,62,28) if sel else (36,38,44),outline=(80,84,94),width=2)
    p.fit(x0+36,y+10,n,28,x1-x0-70,WHITE)
    p.fit(x0+36,y+46,s,20,x1-x0-70,GREY,bold=False)
    y+=84
bx=x0+20
for t in ["Load","Save","Delete"]:
    w=d.textlength(t,font=font(26))+36
    d.rounded_rectangle([bx,y1-66,bx+w,y1-20],radius=8,fill=(50,52,60),outline=(140,144,154),width=2)
    p.text(bx+w/2,y1-43,t,26,WHITE,'mm'); bx+=w+14
p.band("EVERY CONTAINER IN ONE WINDOW","Presets with search · Any category detail · Multiplayer",color=YEL)
p.save('/home/claude/pzrepo/mods/ManageContainersWidthFix/Contents/mods/ManageContainersWidthFix/42/poster.png','/home/claude/pzrepo/mods/ManageContainersWidthFix/preview.png')
