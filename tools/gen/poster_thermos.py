import sys; sys.path.insert(0,'/home/claude/pzrepo/tools/gen')
from posterkit import *
from PIL import Image
T='/home/claude/pzrepo/mods/InsulatedThermos/Contents/mods/InsulatedThermos/common/media/textures/Item_InsulatedThermos.png'
p=Poster(); d=p.d; p.title("INSULATED","THERMOS",c2=YEL)
p.panel([60,230,964,760])
ic=Image.open(T).convert('RGBA').resize((288,288),Image.NEAREST); p.im.paste(ic,(250,300),ic)
ic2=Image.open(T.replace('InsulatedThermos.png','ImprovisedThermos.png')).convert('RGBA').resize((224,224),Image.NEAREST); p.im.paste(ic2,(520,364),ic2)
# steam (hot) on the left, snowflake (cold) on the right
for k in range(3):
    x=120+k*40
    d.arc([x-20,330,x+20,410],90,270,fill=RED,width=10); d.arc([x-20,410,x+20,490],270,90,fill=RED,width=10)
cx,cy=880,420
for a in range(0,180,30):
    import math
    dx,dy=math.cos(math.radians(a))*70,math.sin(math.radians(a))*70
    d.line([(cx-dx,cy-dy),(cx+dx,cy+dy)],fill=(120,190,255),width=12)
p.fit(160,600,"HOT",56,240,RED,'mm'); p.fit(880,600,"COLD",56,240,(120,190,255),'mm')
p.fit(394,640,"1 L",44,200,WHITE,'mm'); p.fit(632,640,"0.5 L",44,200,WHITE,'mm')
p.band("KEEPS DRINKS HOT OR COLD","Welded thermos + improvised one · Multiplayer",color=YEL)
p.save('/home/claude/pzrepo/mods/InsulatedThermos/Contents/mods/InsulatedThermos/42/poster.png','/home/claude/pzrepo/mods/InsulatedThermos/preview.png')
