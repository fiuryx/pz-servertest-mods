import sys; sys.path.insert(0,'/home/claude/pzrepo/tools/gen')
from posterkit import *
from PIL import Image
I='/mnt/user-data/uploads/108600/3451167732/mods/MS/common/media/ui/ModernStatus/ColorIcon/'
p=Poster(); d=p.d; p.title("MODERN STATUS","Icon Size",c2=BLUE)
p.panel([60,230,964,800])
def row(y,icon,k,label,col,v):
    bh=44; s=int(bh*1.4*k)
    im=Image.open(I+icon).convert('RGBA').resize((s,s),Image.LANCZOS)
    x0=330
    p.im.paste(im,(x0-12-s,y+bh//2-s//2),im)
    p.bar(x0,y,560,bh,v,col)
    p.text(x0+14,y+bh//2,label,28,WHITE,'lm')
    p.text(180,y+bh//2,f"{int(k*100)}%",34,GREY,'rm')
row(300,'Status_Thirst.png',1.0,"Thirst",(80,150,230),0.62)
row(450,'Status_Thirst.png',1.5,"Thirst",(80,150,230),0.62)
row(630,'Status_Thirst.png',2.0,"Thirst",(80,150,230),0.62)
p.band("BIGGER OR SMALLER ICONS","Bars and circles, from the mod options",color=BLUE,tc=WHITE)
p.save('/home/claude/pzrepo/mods/ModernStatusIconSize/Contents/mods/ModernStatusIconSize/42/poster.png','/home/claude/pzrepo/mods/ModernStatusIconSize/preview.png')
