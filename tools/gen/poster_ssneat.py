import sys; sys.path.insert(0,'/home/claude/pzrepo/tools/gen')
from posterkit import *
from PIL import Image, ImageDraw
I='/home/claude/pzrepo/mods/SimpleStatusNeatLook/Contents/mods/SimpleStatusNeatLook/common/media/ui/SSNeatLook/icons/'
p=Poster(); d=p.d; p.title("SIMPLE STATUS","Neat Look",c2=BLUE)
# rounded panel
x0,y0,x1,y1=150,210,874,820
ov=Image.new('RGBA',p.im.size,(0,0,0,0)); od=ImageDraw.Draw(ov)
od.rounded_rectangle([x0,y0,x1,y1],radius=28,fill=(0,0,0,130))
rows=[('health.png','Health',0.95,(96,190,90),'95 / 100'),('calories.png','Calories',0.7,(242,140,38),'1840'),
      ('proteins.png','Proteins',0.55,(204,128,77),'55 / 100'),('nicotine_withdrawal.png','Nicotine',0.4,(204,166,115),'40 / 100'),
      ('zombie_fever.png','Zombie fever',0.2,(230,90,51),'20 / 100'),('weight.png','Weight',0.8,(140,153,179),'81.9 kg')]
H=64; gap=34; bx=x0+40+H+18; bl=x1-40-bx
for i,(ic,name,v,col,val) in enumerate(rows):
    y=y0+40+i*(H+gap)
    od.rounded_rectangle([bx,y,bx+bl,y+H],radius=H//2,fill=(0,0,0,150),outline=(255,255,255,140),width=4)
    od.rounded_rectangle([bx+4,y+4,bx+4+max(H,int((bl-8)*v)),y+H-4],radius=(H-8)//2,fill=col+(215,))
p.im.paste(ov,(0,0),ov); d=ImageDraw.Draw(p.im)
for i,(ic,name,v,col,val) in enumerate(rows):
    y=y0+40+i*(H+gap)
    im=Image.open(I+'ssnl_'+ic).convert('RGBA').resize((H,H),Image.LANCZOS); p.im.paste(im,(x0+40,y),im)
    for dx,dy in ((-2,0),(2,0),(0,-2),(0,2)):
        p.text(bx+20+dx,y+H//2+dy,name,34,(0,0,0),'lm'); p.text(bx+bl-20+dx,y+H//2+dy,val,30,(0,0,0),'rm')
    p.text(bx+20,y+H//2,name,34,WHITE,'lm'); p.text(bx+bl-20,y+H//2,val,30,WHITE,'rm')
p.band("NEATUI LOOK","Colour icons, moodle colours, neat menu",color=BLUE,tc=WHITE)
p.save('/home/claude/pzrepo/mods/SimpleStatusNeatLook/Contents/mods/SimpleStatusNeatLook/42/poster.png','/home/claude/pzrepo/mods/SimpleStatusNeatLook/preview.png')
