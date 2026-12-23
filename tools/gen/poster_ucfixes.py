import sys; sys.path.insert(0,'/home/claude/pzrepo/tools/gen')
from posterkit import *
from PIL import Image
T='/mnt/user-data/uploads/108600/3841311674/mods/UnifiedCarts/42/media/textures/'
p=Poster(); d=p.d; p.title("UNIFIED CARTS","FIXES",c2=YEL)
DARK=(30,30,34)
def tex(nm,xy,sz):
    im=Image.open(T+nm).convert('RGBA').resize((sz,sz),Image.NEAREST); p.im.paste(im,xy,im)
# one panel: unequip protection
p.panel([50,230,974,800])
p.fit(512,285,"No duplicated items when letting go",34,860,WHITE,'mm')
tex('Item_UC_HandWagon.png',(250,340),200)
tex('Item_UC_HandWagon.png',(560,340),200)
ov=Image.new('RGBA',(200,200),(44,47,55,150)); p.im.paste(ov,(560,340),ov)
d.line([(575,355),(745,525)],fill=RED,width=14); d.line([(745,355),(575,525)],fill=RED,width=14)
p.check(512,630,r=56)
p.fit(512,720,"The game's unequip action is protected on the server",28,860,GREY,'mm',bold=False)
p.fit(512,760,"Take, drop and spawns: now built into Unified Carts",28,860,GREY,'mm',bold=False)
p.band("UNEQUIP FIX","Dedicated servers · Multiplayer",color=YEL)
p.save('/home/claude/pzrepo/mods/UnifiedCartsFixes/Contents/mods/UnifiedCartsEquipFix/42/poster.png','/home/claude/pzrepo/mods/UnifiedCartsFixes/preview.png')
