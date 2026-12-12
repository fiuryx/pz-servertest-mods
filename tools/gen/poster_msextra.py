import sys; sys.path.insert(0,'/home/claude/pzrepo/tools/gen')
from posterkit import *
from PIL import Image
I='/mnt/user-data/uploads/108600/3451167732/mods/MS/common/media/ui/ModernStatus/ColorIcon/'
p=Poster(); d=p.d; p.title("MODERN STATUS","Extra Needs",c2=GREEN)
p.panel([60,230,964,800])
def ring(cx,cy,frac,col,icon,label,new=False):
    R=85
    d.ellipse([cx-R,cy-R,cx+R,cy+R],outline=(70,74,84),width=22)
    d.arc([cx-R,cy-R,cx+R,cy+R],-90,-90+360*frac,fill=col,width=22)
    im=Image.open(I+icon).convert('RGBA').resize((90,90),Image.LANCZOS); p.im.paste(im,(cx-45,cy-45),im)
    p.fit(cx,cy+R+34,label,30,260,WHITE,'mm')
    if new:
        d.rounded_rectangle([cx+45,cy-R-14,cx+120,cy-R+18],radius=8,fill=YEL); p.fit(cx+82,cy-R+2,"NEW",22,76,DARK if 'DARK' in globals() else (30,30,34),'mm')
ring(205,345,0.9,GREEN,'health_icon.png',"Health")
ring(512,345,0.68,(150,100,50),'Defecation.png',"Defecate",True)
ring(819,345,0.25,ORANGE if 'ORANGE' in globals() else (230,150,40),'Mood_Drunk.png',"Alcohol W.",True)
ring(358,610,0.8,(80,150,230),'Status_Thirst.png',"Thirst")
ring(666,610,0.55,(130,130,230),'Mood_Sleepy.png',"Sleep sched.",True)
p.band("DEFECATION · ETW","Defecate, alcohol withdrawal, sleep schedule",color=GREEN)
p.save('/home/claude/pzrepo/mods/SimpleStatusExtraNeeds/Contents/mods/SimpleStatusExtraNeeds/42/poster.png','/home/claude/pzrepo/mods/SimpleStatusExtraNeeds/preview.png')
