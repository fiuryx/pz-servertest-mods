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
ring(205,470,0.9,GREEN,'health_icon.png',"Health")
ring(512,470,0.68,(150,100,50),'Defecation.png',"Defecate")
ring(819,470,0.45,(190,150,110),'Mood_Stressed.png',"Nicotine",True)
p.band("DEFECATION AND NICOTINE","Plus icon size for every indicator",color=GREEN)
p.save('/home/claude/pzrepo/mods/ModernStatusExtraNeeds/Contents/mods/ModernStatusExtraNeeds/42/poster.png','/home/claude/pzrepo/mods/ModernStatusExtraNeeds/preview.png')
