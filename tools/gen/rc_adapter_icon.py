# Icon of the 12 V cooler car adapter: car lighter plug, coiled cable and a small blue box.
from PIL import Image, ImageDraw
S=8; N=32
o=(18,18,20,255)
im=Image.new('RGBA',(N*S,N*S),(0,0,0,0)); d=ImageDraw.Draw(im)
P=lambda pts:[(x*S,y*S) for x,y in pts]
w=int(S*1.1)
# plug body (diagonal, top-left)
d.polygon(P([(3,9),(9,3),(14,8),(8,14)]),fill=(45,45,50,255),outline=o,width=w)
d.polygon(P([(1,7),(4,4),(6,6),(3,9)]),fill=(200,200,205,255),outline=o,width=w)   # tip
d.ellipse(P([(0.5,6.5),(2.5,8.5)]),fill=(230,190,60,255))
d.line(P([(6,11),(11,6)]),fill=(220,60,50,255),width=int(S*1.2))                  # red ring
# coiled cable
pts=[]
import math
for i in range(60):
    t=i/59
    x=11+t*12+math.sin(t*math.pi*7)*1.4*t; y=11+t*12+math.cos(t*math.pi*7)*1.4*t
    pts.append((x*S,y*S))
d.line(pts,fill=(25,25,28,255),width=int(S*1.3),joint='curve')
# box
d.rounded_rectangle(P([(19,21),(31,30)]),int(S*1.5),fill=(60,130,210,255),outline=o,width=w)
d.text((25*S,25.5*S),"12V",fill=(250,250,245,255),anchor="mm",font=__import__('PIL.ImageFont',fromlist=['x']).truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',int(4.2*S)))
im=im.resize((N,N),Image.LANCZOS)
im.save('/home/claude/pzrepo/mods/RealCoolers/Contents/mods/RealCoolers/common/media/textures/Item_CoolerCarAdapter.png')
im.resize((256,256),Image.NEAREST).save('/tmp/rcicon.png')
