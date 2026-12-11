import sys; sys.path.insert(0,'/home/claude/pzrepo/tools/gen')
from posterkit import *
from PIL import Image
T='/mnt/user-data/uploads/108600/3841311674/mods/UnifiedCarts/42/media/textures/'
p=Poster(); d=p.d; p.title("UNIFIED CARTS","FIXES",c2=YEL)
DARK=(30,30,34)
def tex(nm,xy,sz):
    im=Image.open(T+nm).convert('RGBA').resize((sz,sz),Image.NEAREST); p.im.paste(im,xy,im)
# left panel: no duplicates
p.panel([50,230,500,800])
p.fit(275,280,"No duplicated carts",34,420,WHITE,'mm')
tex('Item_UC_HandWagon.png',(80,330),180)
tex('Item_UC_HandWagon.png',(270,330),180)
ov=Image.new('RGBA',(180,180),(44,47,55,150)); p.im.paste(ov,(270,330),ov)
d.line([(285,345),(435,495)],fill=RED,width=14); d.line([(435,345),(285,495)],fill=RED,width=14)
p.check(275,600,r=56)
p.fit(275,700,"Take and put down carts",28,420,GREY,'mm',bold=False)
p.fit(275,740,"safely on the server",28,420,GREY,'mm',bold=False)
# right panel: spawn fix
p.panel([524,230,974,800])
p.fit(749,280,"Better spawns",34,420,WHITE,'mm')
d.polygon([(570,450),(670,370),(770,450)],fill=(120,70,50),outline=DARK)
d.rectangle([588,450,752,600],fill=(70,72,82),outline=DARK,width=5)
tex('Item_UC_HandWagon.png',(610,460),120)
d.line([(605,465),(735,590)],fill=RED,width=10); d.line([(735,465),(605,590)],fill=RED,width=10)
d.polygon([(780,505),(820,505),(820,485),(850,525),(820,565),(820,545),(780,545)],fill=YEL)
tex('Item_UC_RollingSuitcase.png',(850,450),110)
p.fit(749,670,"Suitcases in trailer homes,",28,420,GREY,'mm',bold=False)
p.fit(749,710,"wagons in sheds, storage",28,420,GREY,'mm',bold=False)
p.fit(749,750,"and junkyards",28,420,GREY,'mm',bold=False)
p.band("CART FIXES","Equip fix + spawn fix · Multiplayer",color=YEL)
p.save('/home/claude/pzrepo/mods/UnifiedCartsEquipFix/Contents/mods/UnifiedCartsEquipFix/42/poster.png','/home/claude/pzrepo/mods/UnifiedCartsEquipFix/preview.png')
