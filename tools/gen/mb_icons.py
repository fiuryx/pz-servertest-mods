# Media Binders icons (32x32) + colour masks, world textures (256x256) and box models (.X)
from PIL import Image, ImageDraw, ImageChops, ImageFilter
import random, re
R='/home/claude/pzrepo/mods/MediaBinders/Contents/mods/MediaBinders/common/media/'
T=R+'textures/'
S=8; N=32
o=(18,18,20,255); CLEAR=(0,0,0,0)
P=lambda pts:[(x*S,y*S) for x,y in pts]
w=int(S*1.0)
def new(): 
    a=Image.new('RGBA',(N*S,N*S),(0,0,0,0)); b=Image.new('RGBA',(N*S,N*S),(0,0,0,0))
    return a,ImageDraw.Draw(a),b,ImageDraw.Draw(b)
def save(base,mask,name):
    base=base.resize((N,N),Image.LANCZOS); mask=mask.resize((N,N),Image.LANCZOS)
    base.save(T+'Item_%s.png'%name); mask.save(T+'Item_%s_Mask.png'%name); return base,mask

# ---- CD wallet: square zip case seen 3/4, front face to the left, thickness on the right ----
base,d,mask,m=new()
front=[(3,6),(23,4),(24,27),(4,29)]
side=[(23,4),(28,6.5),(29,27),(24,27)]
topedge=[(3,6),(23,4),(28,6.5),(8,8.2)]
d.polygon(P(side),fill=(150,150,150,255),outline=o,width=w)
d.polygon(P(front),fill=(200,200,200,255),outline=o,width=w)
m.polygon(P(side),fill=(150,150,150,255)); m.polygon(P(front),fill=(225,225,225,255))
for i in range(5): m.line(P([(4+i*4,5.6-i*0.4),(4.6+i*4,28.6-i*0.3)]),fill=(225-i*7,)*3+(255,),width=int(S*4))
m.polygon(P(side),fill=(150,150,150,255))
m.polygon(P(front),outline=o,width=w); m.polygon(P(side),outline=o,width=w)
# zipper running along the side, pull at the top
zip_=[(23.6,5),(28.4,7),(28.9,26.6),(24.2,26.6)]
d.line(P([(26,5.8),(26.6,26.8)]),fill=(110,110,115,255),width=int(S*0.9))
for k in range(20):
    y=6.5+k*1.0; d.line(P([(25.6,y),(26.9,y+0.2)]),fill=(70,70,74,255),width=int(S*0.35))
d.rounded_rectangle(P([(24.9,3.6),(27.8,6.4)]),radius=S,fill=(175,175,180,255),outline=o,width=int(S*0.5))
m.line(P([(26,5.8),(26.6,26.8)]),fill=CLEAR,width=int(S*1.6)); m.rounded_rectangle(P([(24.9,3.6),(27.8,6.4)]),radius=S,fill=CLEAR)
# strap at the bottom and a small red label (not tinted)
d.rectangle(P([(9,28.2),(15,31)]),fill=(30,30,32,255),outline=o,width=int(S*0.5))
d.rectangle(P([(15,22.5),(21,24.5)]),fill=(200,40,40,255))
m.rectangle(P([(15,22.5),(21,24.5)]),fill=CLEAR)
cdb,cdm=save(base,mask,'CDBinder')

# ---- VHS box: long kraft box with lid, seen 3/4, handle hole on the end ----
base,d,mask,m=new()
lid=[(1,13.5),(10,9),(31,14.5),(22,19)]
lidfront=[(1,13.5),(22,19),(22,21),(1,15.5)]
lidside=[(22,19),(31,14.5),(31,16.5),(22,21)]
front=[(1.6,15.5),(22,21),(22,29),(1.6,23.5)]
end=[(22,21),(30.4,16.5),(30.4,24.5),(22,29)]
for poly,f in ((front,(205,205,205,255)),(end,(160,160,160,255)),(lid,(235,235,235,255)),(lidfront,(215,215,215,255)),(lidside,(185,185,185,255))):
    d.polygon(P(poly),fill=f,outline=o,width=w); m.polygon(P(poly),fill=f)
for poly in (front,end,lid,lidfront,lidside): m.polygon(P(poly),outline=o,width=w)
hole=[(24.2,23.2),(28.4,21),(28.4,22.6),(24.2,24.8)]
d.polygon(P(hole),fill=(25,22,20,255),outline=o,width=int(S*0.5)); m.polygon(P(hole),fill=CLEAR)
lab=[(8,19.6),(15,21.4),(15,25.2),(8,23.4)]
d.polygon(P(lab),fill=(245,243,235,255),outline=o,width=int(S*0.5)); m.polygon(P(lab),fill=CLEAR)
for k in range(2): d.line(P([(9,21+k*1.5),(14,22.3+k*1.5)]),fill=(120,120,120,255),width=int(S*0.4))
vhb,vhm=save(base,mask,'VHSBinder')

# preview
prev=Image.new('RGBA',(N*4*6,N*8),(50,52,58,255))
for row,(b,mk,cols) in enumerate(((cdb,cdm,[(40,40,44),(147,30,43),(79,105,153),(53,104,53),(225,225,220),(224,166,75)]),(vhb,vhm,[(196,152,98),(147,30,43),(79,105,153),(53,104,53),(225,225,220),(40,40,44)]))):
    for i,c in enumerate(cols):
        tint=Image.new('RGBA',(N,N),c+(255,)); mm=ImageChops.multiply(mk,tint); mm.putalpha(mk.split()[3])
        im=b.copy(); im.alpha_composite(mm); prev.alpha_composite(im.resize((N*4,N*4),Image.NEAREST),(i*N*4,row*N*4))
prev.save('/tmp/mb_icons.png')

# ---- world textures: rows 0-127 top, 128-191 long sides, 192-255 ends and bottom ----
random.seed(3)
def noise(img,amp):
    px=img.load()
    for y in range(img.size[1]):
        for x in range(img.size[0]):
            r,g,b,a=px[x,y]; n=random.randint(-amp,amp); px[x,y]=(max(0,min(255,r+n)),max(0,min(255,g+n)),max(0,min(255,b+n)),a)
def world(top,side,end,name):
    im=Image.new('RGBA',(256,256)); im.paste(top,(0,0)); im.paste(side,(0,128)); im.paste(end,(0,192)); im.save(T+'WorldItems/%s.png'%name)
# CD wallet: black fabric, zip running round the edge, small red label
fab=(34,34,37,255)
top=Image.new('RGBA',(256,128),fab); noise(top,7); t=ImageDraw.Draw(top)
t.rounded_rectangle([10,6,246,122],radius=22,outline=(70,70,74,255),width=3)
t.rectangle([150,90,200,102],fill=(190,40,40,255))
side=Image.new('RGBA',(256,64),fab); noise(side,7); s_=ImageDraw.Draw(side)
s_.line([(0,32),(256,32)],fill=(110,110,115,255),width=6)
for x in range(0,256,6): s_.line([(x,28),(x+2,36)],fill=(65,65,70,255),width=2)
end=side.copy()
world(top,side,end,'CDBinder')
# VHS box: kraft cardboard, lid edge on the sides, handle hole at the ends
kr=(196,152,98,255)
top=Image.new('RGBA',(256,128),kr); noise(top,9); t=ImageDraw.Draw(top)
t.rectangle([3,3,252,124],outline=(150,112,70,255),width=3)
t.rectangle([90,40,166,88],fill=(242,240,232,255),outline=(120,100,80,255),width=2)
for k in range(3): t.line([(98,52+k*12),(158,52+k*12)],fill=(130,130,130,255),width=3)
side=Image.new('RGBA',(256,64),kr); noise(side,9); s_=ImageDraw.Draw(side)
s_.line([(0,18),(256,18)],fill=(140,104,64,255),width=3)
end=side.copy(); e=ImageDraw.Draw(end); e.rounded_rectangle([96,26,160,42],radius=8,fill=(40,32,26,255))
world(top,side,end,'VHSBinder')

# ---- box models (.X), same layout as Book Binders' BookBinder.X ----
src=open('/home/claude/pzrepo/mods/BookBinders/Contents/mods/BookBinders/common/media/models_X/WorldItems/BookBinder.X').read()
def model(name,hx,hz,h):
    s=src.replace('BookBinder',name)
    def v(m):
        x,y,z=float(m.group(1)),float(m.group(2)),float(m.group(3))
        x=hx if x>0 else -hx; z=hz if z>0 else -hz; y=h if y>0 else 0.0
        return ' %.6f;%.6f;%.6f;%s'%(x,y,z,m.group(4))
    a=s.index('Mesh %s {'%name); b=s.index('MeshNormals',a)
    body=re.sub(r' (-?0\.150000);(0\.0[05]0000);(-?0\.135000);([,;]+)',v,s[a:b])
    s=s[:a]+body+s[b:]
    open(R+'models_X/WorldItems/%s.X'%name,'w').write(s)
model('CDBinder',0.075,0.075,0.04)
model('VHSBinder',0.135,0.1,0.115)
print('ok')
