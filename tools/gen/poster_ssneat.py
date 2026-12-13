import sys; sys.path.insert(0,'/home/claude/pzrepo/tools/gen')
from posterkit import *
from PIL import Image, ImageDraw
I='/mnt/user-data/uploads/108600/2867431511/mods/SimpleStatus/42.20/media/ui/'
p=Poster(); d=p.d; p.title("SIMPLE STATUS","Neat Look",c2=BLUE)
# rounded panel
x0,y0,x1,y1=150,210,874,820
ov=Image.new('RGBA',p.im.size,(0,0,0,0)); od=ImageDraw.Draw(ov)
od.rounded_rectangle([x0,y0,x1,y1],radius=28,fill=(0,0,0,130))
rows=[('ss-health.png','Health',1.0,(70,200,80),'100 / 100'),('ss-endurance.png','Endurance',0.9,(90,200,80),'90 / 100'),
      ('ss-hunger.png','Hunger',0.62,(220,200,60),'62 / 100'),('ss-thirst.png','Thirst',0.4,(230,150,50),'40 / 100'),
      ('ss-stress.png','Stress',0.25,(150,110,220),'25 / 100'),('ss-fatigue.png','Fatigue',0.12,(230,80,60),'12 / 100')]
H=64; gap=34; bx=x0+40+H+18; bl=x1-40-bx
for i,(ic,name,v,col,val) in enumerate(rows):
    y=y0+40+i*(H+gap)
    od.rounded_rectangle([bx,y,bx+bl,y+H],radius=H//2,fill=(0,0,0,150),outline=(255,255,255,140),width=4)
    od.rounded_rectangle([bx+4,y+4,bx+4+max(H,int((bl-8)*v)),y+H-4],radius=(H-8)//2,fill=col+(215,))
p.im.paste(ov,(0,0),ov); d=ImageDraw.Draw(p.im)
for i,(ic,name,v,col,val) in enumerate(rows):
    y=y0+40+i*(H+gap)
    im=Image.open(I+ic).convert('RGBA').resize((H,H),Image.LANCZOS); p.im.paste(im,(x0+40,y),im)
    for dx,dy in ((-2,0),(2,0),(0,-2),(0,2)):
        p.text(bx+20+dx,y+H//2+dy,name,34,(0,0,0),'lm'); p.text(bx+bl-20+dx,y+H//2+dy,val,30,(0,0,0),'rm')
    p.text(bx+20,y+H//2,name,34,WHITE,'lm'); p.text(bx+bl-20,y+H//2,val,30,WHITE,'rm')
p.band("NEATUI LOOK","Rounded bars with their icons",color=BLUE,tc=WHITE)
p.save('/home/claude/pzrepo/mods/SimpleStatusNeatLook/Contents/mods/SimpleStatusNeatLook/42/poster.png','/home/claude/pzrepo/mods/SimpleStatusNeatLook/preview.png')
