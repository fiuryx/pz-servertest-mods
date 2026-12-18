import sys; sys.path.insert(0,'/home/claude/pzrepo/tools/gen')
from posterkit import *
M='/home/claude/pzrepo/mods/'
def before_after(p,y,bad,good,n=40):
    d=p.d
    d.rounded_rectangle([90,y,934,y+70],12,fill=(60,40,44),outline=O,width=3)
    w=p.fit(512,y+35,bad,n,800,(230,120,110),'mm',bold=False)
    tw=d.textlength(bad,font=font(w,False)); d.line([(512-tw/2,y+37),(512+tw/2,y+37)],fill=RED,width=4)
    p.arrow(512,y+78,512,y+118,GREEN,12)
    d.rounded_rectangle([90,y+128,934,y+198],12,fill=(40,60,46),outline=O,width=3)
    p.fit(512,y+163,good,n,800,(150,230,150),'mm')

# ---- Server Item Name Fix
p=Poster(); p.title("SERVER","ITEM NAME FIX",c2=BLUE)
before_after(p,250,"Bowl of Base.RicePot","Bowl of Rice")
before_after(p,520,"IGUI_perks_Dancing level up","Dancing level up")
p.fit(512,770,"Server language: ES · EN · FR · DE ...",38,900,GREY,'ma')
p.band("NAMES & TRANSLATIONS","Multiplayer · items, dishes and skills · Build 42",color=BLUE,tc=WHITE)
p.save(M+'ServerItemNameFix/Contents/mods/ServerItemNameFix/42/poster.png',M+'ServerItemNameFix/preview.png')

# ---- Simple Status Extra Needs
p=Poster(); d=p.d; p.title("SIMPLE STATUS","Extra Needs",c2=GREEN)
p.panel([90,250,934,840])
rows=[("Health",0.95,False),("Thirst",0.8,False),("Defecate",0.68,True),("Bladder",0.42,True),("Hygiene",0.7,True),("Alcohol W.",0.2,True),("Sleep",0.55,True)]
for i,(t,v,new) in enumerate(rows):
    y=282+i*78
    if new: d.rounded_rectangle([110,y-8,914,y+60],10,outline=YEL,width=4)
    p.text(135,y+26,t,36,WHITE,'lm')
    col=GREEN if v<0.5 else (YEL if v<0.75 else (ORANGE if new else GREEN))
    if not new: col=GREEN
    else: col=[GREEN,YEL,ORANGE,RED][min(3,int(v*4))]
    p.bar(430,y+10,380,32,v,col)
    for m in (0.25,0.5,0.75): d.line([(430+380*m,y+8),(430+380*m,y+44)],fill=(90,94,104),width=3)
    p.text(880,y+26,str(int(v*100)),30,GREY,'mm')
    if new:
        d.rounded_rectangle([780,y-22,860,y],6,fill=YEL); p.text(820,y-11,"NEW",20,O,'mm')
p.band("DEFECATION · LIFESTYLE · ETW","Toilet, bladder, hygiene, alcohol withdrawal, sleep schedule",color=GREEN)
p.save(M+'SimpleStatusExtraNeeds/Contents/mods/SimpleStatusExtraNeeds/42/poster.png',M+'SimpleStatusExtraNeeds/preview.png')

# ---- Extra Gun Slot MP Fix
p=Poster(); d=p.d; p.title("EXTRA GUN SLOT","MULTIPLAYER FIX",c2=ORANGE)
# back view of a player with a rifle on the back
d.ellipse([430,250,594,400],fill=(220,180,140),outline=O,width=5)
d.rounded_rectangle([380,390,644,700],40,fill=(80,110,80),outline=O,width=5)
import math
def rot(cx,cy,pts,a):
    ca,sa=math.cos(a),math.sin(a); return [(cx+x*ca-y*sa,cy+x*sa+y*ca) for x,y in pts]
a=math.radians(52)
d.polygon(rot(512,540,[(-230,-14),(130,-14),(130,14),(-230,14)],a),fill=(70,70,76),outline=O)      # barrel+body
d.polygon(rot(512,540,[(100,-22),(230,-30),(230,30),(100,22)],a),fill=(120,90,60),outline=O)        # stock
d.polygon(rot(512,540,[(-20,14),(10,14),(0,60),(-26,60)],a),fill=(60,60,66),outline=O)              # magazine
d.line(rot(512,540,[(-150,0)],a)+rot(512,540,[(80,0)],a),fill=(60,50,40),width=0)
d.line([(420,400),(640,690)],fill=(60,50,40),width=12)
p.check(800,330,46)
d.rounded_rectangle([90,730,934,800],12,fill=(60,40,44),outline=O,width=3)
p.fit(512,765,'no such location "holsterbackb"',36,800,(230,120,110),'mm',bold=False)
d.line([(150,767),(874,767)],fill=RED,width=4)
p.band("BACK SLOT WORKS IN MULTIPLAYER","Build 42 · Multiplayer",color=ORANGE)
p.save(M+'ExtraGunSlotMPFix/Contents/mods/ExtraGunSlotMultiplayerFix/42/poster.png',M+'ExtraGunSlotMPFix/preview.png')

# ---- Dynamic Tarps Fix
p=Poster(); d=p.d; p.title("DYNAMIC TARPS","SERVER FIX",c2=ORANGE)
d.rectangle([0,640,1024,700],fill=(50,54,48))
d.rounded_rectangle([170,420,700,600],20,fill=(160,40,40),outline=O,width=5)
d.rounded_rectangle([170,350,690,470],60,fill=(70,110,60),outline=O,width=5)
for k in range(5): d.line([(230+k*100,360),(230+k*100,460)],fill=(50,85,45),width=6)
d.polygon([(700,450),(820,450),(860,520),(860,600),(700,600)],fill=(160,40,40),outline=O)
d.polygon([(720,465),(810,465),(840,520),(720,520)],fill=(150,190,220),outline=O)
for cx in (290,560,790): d.ellipse([cx-60,550,cx+60,670],fill=(30,30,32),outline=O,width=5); d.ellipse([cx-22,588,cx+22,632],fill=(150,150,155))
d.rounded_rectangle([90,730,934,800],12,fill=(60,40,44),outline=O,width=3)
p.fit(512,765,"attempted index: Add of non-table: null",34,800,(230,120,110),'mm',bold=False)
d.line([(130,767),(894,767)],fill=RED,width=4)
p.band("NO MORE SERVER ERROR","Build 42 · Multiplayer",color=ORANGE)
p.save(M+'DynamicTarpsFix/Contents/mods/DynamicTarpCoverServerFix/42/poster.png',M+'DynamicTarpsFix/preview.png')

# ---- Take Any Amount Fix
p=Poster(); d=p.d; p.title("TAKE ANY AMOUNT","FIX",c2=ORANGE)
p.panel([170,260,620,560],fill=(30,30,34))
for i,t in enumerate(["Grab","Grab amount...","Examine"]):
    y=280+i*80
    if i==1: d.rectangle([178,y-6,612,y+60],fill=(70,90,120))
    p.text(200,y+27,t,40,WHITE,'lm',bold=False)
d.rounded_rectangle([640,330,880,470],14,fill=(52,55,64),outline=(90,94,104),width=4)
p.text(760,360,"Amount",30,GREY,'ma'); d.rectangle([680,405,840,455],fill=(20,20,22),outline=GREY,width=3); p.text(760,430,"12",34,WHITE,'mm')
d.rounded_rectangle([90,620,934,690],12,fill=(60,40,44),outline=O,width=3)
p.fit(512,655,"isInCharacterInventory of non-table",34,800,(230,120,110),'mm',bold=False)
d.line([(140,657),(884,657)],fill=RED,width=4)
p.fit(512,740,"ContextMenu_GrabAmount  ->  Grab amount (EN / ES)",34,900,GREY,'ma')
p.band("ERROR FIXED · TRANSLATED","Works with CleanUI and Proximity Inventory · Build 42",color=ORANGE)
p.save(M+'TakeAnyAmountFix/Contents/mods/TakeAnyAmountFix/42/poster.png',M+'TakeAnyAmountFix/preview.png')

# ---- Proximity Inventory Remember Force
p=Poster(); d=p.d; p.title("PROXIMITY INVENTORY","REMEMBER FORCE SELECTED",c2=ORANGE)
p.panel([170,270,500,700],fill=(36,38,44))
for i in range(5):
    y=290+i*80
    c=(80,140,90) if i==0 else (60,63,72)
    d.rounded_rectangle([190,y,480,y+64],10,fill=c,outline=O,width=3)
p.text(335,322,"Proximity",32,WHITE,'mm')
d.polygon([(450,300),(470,300),(466,320),(474,328),(446,328),(454,320)],fill=RED)
d.line([(460,328),(460,345)],fill=O,width=4)
# restart arrow + save icon
d.arc([560,330,820,590],200,500,fill=GREEN,width=16); d.polygon([(800,400),(840,450),(770,455)],fill=GREEN)
d.rectangle([640,410,740,510],fill=BLUE,outline=O,width=5); d.rectangle([660,410,720,445],fill=(220,225,235)); d.rectangle([655,470,725,510],fill=(220,225,235))
p.fit(760,640,"kept after restarting",40,440,GREY,'ma')
p.band("REMEMBERED","Saved per player · option in Options > Mods · Build 42",color=ORANGE)
p.save(M+'ProxInvRememberForce/Contents/mods/ProximityInventoryRememberForce/42/poster.png',M+'ProxInvRememberForce/preview.png')
