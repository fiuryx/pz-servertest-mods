import sys; sys.path.insert(0,'/home/claude/pzrepo/tools/gen')
from posterkit import *
p=Poster(); d=p.d; p.title("BASE COMPUTER","INVENTORY",c2=YEL)
# monitor
d.rounded_rectangle([90,250,934,790],radius=30,fill=(198,194,178),outline=O,width=8)
d.rounded_rectangle([130,290,894,750],radius=16,fill=(22,24,28))
# window header + tabs
d.rectangle([150,305,874,355],fill=(14,14,16))
p.text(170,316,"Inventory   Base   Sorting   Access",30,WHITE)
d.rounded_rectangle([168,312,330,350],radius=19,outline=ORANGE,width=4)
# list rows
rows=[("Canned Beans",34,ORANGE),("Nails",212,GREEN),("Bandage",18,BLUE),("Water Bottle",9,YEL),("Shells",56,RED)]
for i,(n,c,col) in enumerate(rows):
    y=380+i*70
    d.rounded_rectangle([170,y,540,y+56],radius=10,fill=(40,42,48) if i else (70,60,40))
    d.rectangle([182,y+12,214,y+44],fill=col)
    p.text(228,y+12,n,30,WHITE)
    p.text(528,y+12,str(c),30,YEL,anchor='ra')
# places panel
d.rounded_rectangle([565,380,874,720],radius=12,fill=(40,42,48))
p.text(585,395,"Where:",30,GREY)
for i,t in enumerate(["Kitchen shelf x20","Pantry x10","Fridge x4"]):
    p.text(585,445+i*50,t,28,WHITE)
d.rounded_rectangle([585,620,720,700],radius=30,fill=(60,62,70),outline=ORANGE,width=3)
p.text(652,660,"Find",30,WHITE,anchor='mm')
d.rounded_rectangle([735,620,860,700],radius=30,fill=(60,62,70),outline=ORANGE,width=3)
p.text(797,660,"Sort",30,WHITE,anchor='mm')
# bolt (power)
d.polygon([(975,640),(930,730),(965,730),(940,800),(1015,700),(975,700),(1000,640)],fill=YEL,outline=O)
p.band("STOCK · FIND · AUTO SORT","Needs power · Manage Containers ready · Multiplayer",color=YEL)
p.save('/home/claude/pzrepo/mods/BaseComputerInventory/Contents/mods/BaseComputerInventory/42/poster.png','/home/claude/pzrepo/mods/BaseComputerInventory/preview.png')
