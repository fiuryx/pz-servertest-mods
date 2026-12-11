import sys; sys.path.insert(0,'/home/claude/pzrepo/tools/gen')
from posterkit import *
from PIL import Image
T='/mnt/user-data/uploads/108600/3841311674/mods/UnifiedCarts/42/media/textures/'
p=Poster(); d=p.d; p.title("UNIFIED CARTS","SPAWN FIX",c2=YEL)
p.panel([60,230,964,760])
DARK=(30,30,34)
# house outline
d.polygon([(110,420),(300,290),(490,420)],fill=(120,70,50),outline=DARK)
d.rectangle([140,420,460,700],fill=(70,72,82),outline=DARK,width=6)
for nm,xy in (('Item_UC_HandWagon.png',(190,470)),):
    try:
        im=Image.open(T+nm).convert('RGBA').resize((200,200),Image.NEAREST); p.im.paste(im,xy,im)
    except Exception as e: print(e)
d.line([(180,470),(410,680)],fill=RED,width=16); d.line([(410,470),(180,680)],fill=RED,width=16)
# arrow
d.polygon([(490,530),(560,530),(560,500),(615,560),(560,620),(560,590),(490,590)],fill=YEL)
# suitcase + shed
try:
    im=Image.open(T+'Item_UC_RollingSuitcase.png').convert('RGBA').resize((170,170),Image.NEAREST); p.im.paste(im,(690,300),im)
except Exception as e: print(e)
p.fit(790,500,"Suitcases",40,260,WHITE,'mm')
p.fit(790,560,"in trailer homes",30,260,GREY,'mm',bold=False)
p.fit(790,630,"Wagon: sheds,",34,300,WHITE,'mm')
p.fit(790,675,"storage, junkyards",30,260,GREY,'mm',bold=False)
p.band("NO MORE WAGONS IN BEDROOMS","Spawn table fix · Multiplayer",color=YEL)
p.save('/home/claude/pzrepo/mods/UnifiedCartsSpawnFix/Contents/mods/UnifiedCartsSpawnFix/42/poster.png','/home/claude/pzrepo/mods/UnifiedCartsSpawnFix/preview.png')
