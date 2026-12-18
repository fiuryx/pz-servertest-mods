import sys; sys.path.insert(0,'/home/claude/pzrepo/tools/gen')
from posterkit import *
p=Poster(); d=p.d; p.title("CONTEXT MENU","CATEGORIES",c2=YEL)
p.panel([60,230,964,830])
# left: messy menu
MENU=(235,235,228); DARK=(30,30,34); GREY=(130,130,130)
def menu(x,y,w,rows,hl=None):
    h=len(rows)*38+16
    p.panel([x,y,x+w,y+h],fill=MENU,outline=DARK,r=8,w=4)
    for i,(t,kind) in enumerate(rows):
        yy=y+8+i*38
        if kind=='t':
            d.rectangle([x+6,yy+4,x+w-6,yy+34],fill=(205,205,198))
            p.fit(x+w//2,yy+19,t,24,w-30,(90,90,90),'mm')
        else:
            col={'d':(170,60,60),'m':(60,90,170)}.get(kind,DARK)
            p.fit(x+20,yy+19,t,24,w-40,col,'lm',bold=False)
    return h
menu(95,290,330,[("Grab",''),("[DEBUG] Tile report",'d'),("Eat",''),("Open",''),("Admin: edit item",'d'),("Walk to",''),("Mod: sort base",'m'),("Craft",''),("Mod: dry clothes",'m'),("Disassemble",'')])
p.arrow(445,500,575,500)
menu(600,250,340,[("Frequent",'t'),("Eat",''),("Quick actions",'t'),("Walk to",''),("Take and move",'t'),("Grab",''),("Use and equip",'t'),("Open",''),("Mod: dry clothes",''),("Craft",'t'),("Craft",''),("Other mods",'t'),("Mod: sort base",'m'),("Admin and debug",'t'),("Tile report",'d')])
p.band("SORTED BY CATEGORY","Most used first, debug last · Multiplayer",color=YEL)
p.save('/home/claude/pzrepo/mods/ContextMenuCategories/Contents/mods/ContextMenuCategories/42/poster.png','/home/claude/pzrepo/mods/ContextMenuCategories/preview.png')
