import sys; sys.path.insert(0,'/home/claude/pzrepo/tools/gen')
from posterkit import *
p=Poster(); d=p.d; p.title("MANAGE CONTAINERS","BETTER FILTERS",c2=YEL)
p.panel([50,230,974,800])
# left: category list, same container seen at two category details
def catlist(x0,y0,w,head,rows,hc):
    d.rounded_rectangle([x0,y0,x0+w,y0+60],radius=10,fill=hc,outline=O,width=3)
    p.fit(x0+w/2,y0+30,head,28,w-20,(25,25,22),'mm')
    y=y0+74
    for t,on in rows:
        d.rectangle([x0,y,x0+w,y+50],fill=(120,62,28) if on else (36,38,44),outline=(80,84,94),width=2)
        p.fit(x0+16,y+25,t,24,w-30,WHITE if on else GREY,'lm',bold=on)
        y+=56
catlist(80,260,250,"HOARDER",[("Beer",True),("Wine",True),("Liquor",True),("Soda",False)],YEL)
catlist(80,610,250,"LITE",[("Alcohol",True),("Drinks",False)],BLUE)
p.text(205,577,"same container",22,GREY,'mm',bold=False)
# right: presets column
x0,y0,x1,y1=400,260,940,770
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
for t in ["Apply","Save","Delete"]:
    w=d.textlength(t,font=font(26))+36
    d.rounded_rectangle([bx,y1-66,bx+w,y1-20],radius=8,fill=(50,52,60),outline=(140,144,154),width=2)
    p.text(bx+w/2,y1-43,t,26,WHITE,'mm'); bx+=w+14
p.band("PRESETS IN A LIST, WITH SEARCH","Extended Categories at any detail · Multiplayer",color=YEL)
p.save('/home/claude/pzrepo/mods/ManageContainersBetterFilters/Contents/mods/ManageContainersBetterFilters/42/poster.png','/home/claude/pzrepo/mods/ManageContainersBetterFilters/preview.png')
