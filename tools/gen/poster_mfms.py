import sys; sys.path.insert(0,'/home/claude/pzrepo/tools/gen')
from posterkit import *
from PIL import Image
I='/mnt/user-data/uploads/108600/3451167732/mods/MS/common/media/ui/ModernStatus/ColorIcon/'
p=Poster(); d=p.d; p.title("MOODLE FRAMEWORK","for Modern Status",c2=YEL)
p.panel([50,230,974,800])
# left: classic moodle column
def moodle(x,y,col,icon):
    d.rounded_rectangle([x,y,x+96,y+96],radius=10,fill=col,outline=(30,30,34),width=4)
    im=Image.open(I+icon).convert('RGBA').resize((76,76),Image.LANCZOS); p.im.paste(im,(x+10,y+10),im)
p.fit(230,280,"Any moodle mod",32,360,WHITE,'mm')
moodle(180,330,(170,90,60),'Mood_Drunk.png')
moodle(180,450,(90,150,80),'Mood_Sleepy.png')
p.fit(230,600,"same API as",26,360,GREY,'mm',bold=False)
p.fit(230,636,"Moodle Framework",26,360,GREY,'mm',bold=False)
d.polygon([(420,470),(500,470),(500,440),(560,500),(500,560),(500,530),(420,530)],fill=YEL)
# right: modern status rings
def ring(cx,cy,frac,col,icon,label):
    R=80
    d.ellipse([cx-R,cy-R,cx+R,cy+R],outline=(70,74,84),width=20)
    d.arc([cx-R,cy-R,cx+R,cy+R],-90,-90+360*frac,fill=col,width=20)
    im=Image.open(I+icon).convert('RGBA').resize((84,84),Image.LANCZOS); p.im.paste(im,(cx-42,cy-42),im)
    p.fit(cx,cy+R+30,label,26,230,WHITE,'mm')
p.fit(780,280,"In Modern Status",32,360,WHITE,'mm')
ring(700,400,0.5,(230,140,50),'Mood_Drunk.png',"Withdrawal")
ring(860,560,0.75,(90,200,90),'Mood_Sleepy.png',"Sleep")
p.fit(512,760,"Without Modern Status: normal moodles",26,860,GREY,'mm',bold=False)
p.band("ETW, LIFESTYLE, BATH AND MORE","Moodles as Modern Status indicators",color=YEL)
p.save('/home/claude/pzrepo/mods/MoodleFrameworkModernStatus/Contents/mods/MoodleFramework/42/poster.png','/home/claude/pzrepo/mods/MoodleFrameworkModernStatus/preview.png')
