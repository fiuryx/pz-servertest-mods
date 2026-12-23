import sys; sys.path.insert(0,'/home/claude/pzrepo/tools/gen')
from posterkit import *
M='/home/claude/pzrepo/mods/InventoryDesyncFix/'
p=Poster(); d=p.d; p.title("INVENTORY","DESYNC FIX",c2=GREEN)
# two panels: your game vs server
p.panel([70,250,470,760]); p.panel([554,250,954,760])
p.fit(270,290,"YOUR GAME",40,360,WHITE,'mm')
p.fit(754,290,"SERVER",40,360,WHITE,'mm')
def egg(x,y,ghost=False):
    col=(240,235,215) if not ghost else (120,120,130)
    d.ellipse([x-38,y-50,x+38,y+50],fill=col,outline=O,width=4)
for i,(x,y) in enumerate([(170,420),(270,420),(370,420)]):
    egg(x,y,ghost=(i==2))
for x,y in [(654,420),(754,420)]: egg(x,y)
d.line([(330,350),(410,490)],fill=RED,width=10); d.line([(410,350),(330,490)],fill=RED,width=10)
p.arrow(470,600,554,600,GREEN,10); p.arrow(554,640,470,640,GREEN,10)
p.fit(270,620,"3 eggs?",40,360,(230,190,100),'mm')
p.fit(754,620,"2 eggs",40,360,(230,190,100),'mm')
p.check(512,520,34)
p.band("YOUR COPY MATCHES THE SERVER AGAIN","After cancelled actions · Safe unequip · Multiplayer",color=GREEN,tc=(25,25,22))
p.save(M+'Contents/mods/InventoryDesyncFix/42/poster.png',M+'preview.png')
