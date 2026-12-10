# Insulated Thermos: icons (32x32), world textures (128x128) and cylinder models (.X, ground + hand)
from PIL import Image, ImageDraw
import math, random
R='/home/claude/pzrepo/mods/InsulatedThermos/Contents/mods/InsulatedThermos/common/media/'
S=8; N=32; o=(18,18,20,255)
P=lambda pts:[(x*S,y*S) for x,y in pts]

def icon_factory():
    im=Image.new('RGBA',(N*S,N*S),(0,0,0,0)); d=ImageDraw.Draw(im)
    x0,x1,y0,y1=10.5,21.5,8,31
    for i in range(int((x1-x0)*S)):
        t=i/((x1-x0)*S); g=int(120+100*math.exp(-((t-0.3)/0.12)**2)+30*(1-t))
        d.line([(x0*S+i,y0*S),(x0*S+i,y1*S)],fill=(g,g,min(255,g+8),255))
    d.rounded_rectangle(P([(x0,y0),(x1,y1)]),radius=int(1.5*S),outline=o,width=S)
    d.rectangle(P([(x0+0.5,18),(x1-0.5,23)]),fill=(45,45,50,255))
    d.line(P([(x0,18),(x1,18)]),fill=o,width=int(S*0.6)); d.line(P([(x0,23),(x1,23)]),fill=o,width=int(S*0.6))
    d.rounded_rectangle(P([(9.5,1),(22.5,8.5)]),radius=int(1.2*S),fill=(30,30,34,255),outline=o,width=S)
    d.line(P([(11,3.2),(21,3.2)]),fill=(80,80,88,255),width=int(S*0.8))
    return im

def icon_improvised():
    # a plastic bottle wrapped in grey duct tape, yellow cap (like the reference photo)
    im=Image.new('RGBA',(N*S,N*S),(0,0,0,0)); d=ImageDraw.Draw(im)
    x0,x1,y0,y1=10,22,9,31
    d.rounded_rectangle(P([(x0,y0),(x1,y1)]),radius=int(1.2*S),fill=(150,152,150,255))
    random.seed(4)
    for k in range(9):  # tape strips, slightly slanted, alternating shade
        y=y0+0.3+k*2.4; sh=130+(k%2)*28+random.randint(-6,6)
        d.polygon(P([(x0,y),(x1,y-0.5),(x1,y+2.0),(x0,y+2.5)]),fill=(sh,sh+2,sh,255))
        d.line(P([(x0,y+2.5),(x1,y+2.0)]),fill=(95,97,95,255),width=int(S*0.35))
    d.line(P([(x0+2.2,y0+1),(x0+2.2,y1-1)]),fill=(205,207,205,255),width=int(S*0.9))  # sheen
    d.rounded_rectangle(P([(x0,y0),(x1,y1)]),radius=int(1.2*S),outline=o,width=S)
    d.polygon(P([(12,9),(20,9),(18.5,6.5),(13.5,6.5)]),fill=(210,215,215,180),outline=o)  # bottle neck
    d.rounded_rectangle(P([(12.5,1.5),(19.5,6.8)]),radius=int(0.8*S),fill=(240,196,30,255),outline=o,width=S)  # yellow cap
    for k in range(4): d.line(P([(13.5+k*1.6,2.4),(13.5+k*1.6,6)]),fill=(190,150,20,255),width=int(S*0.4))
    return im

for name,im in (('InsulatedThermos',icon_factory()),('ImprovisedThermos',icon_improvised())):
    im=im.resize((N,N),Image.LANCZOS); im.save(R+'textures/Item_%s.png'%name)
    im.resize((128,128),Image.NEAREST).save('/tmp/%s_icon.png'%name)

# world textures: top half (v 0..0.5) = side, bottom half = lid top
T=Image.new('RGBA',(128,128),(0,0,0,255)); t=ImageDraw.Draw(T)
for x in range(128):
    a=x/128*2*math.pi; g=int(150+70*max(0,math.cos(a-0.6))**3+20*math.cos(a))
    t.line([(x,0),(x,63)],fill=(g,g,min(255,g+8),255))
t.rectangle([0,30,127,44],fill=(45,45,50,255)); t.rectangle([0,0,127,10],fill=(30,30,34,255))
t.rectangle([0,64,127,127],fill=(30,30,34,255)); t.ellipse([20,76,108,116],outline=(70,70,78,255),width=3)
T.save(R+'textures/WorldItems/InsulatedThermos.png')
T=Image.new('RGBA',(128,128),(0,0,0,255)); t=ImageDraw.Draw(T)
random.seed(5)
for y in range(8,64,6):
    sh=130+random.randint(0,30); t.polygon([(0,y),(128,y-3),(128,y+3),(0,y+6)],fill=(sh,sh+2,sh,255)); t.line([(0,y+6),(128,y+3)],fill=(95,97,95,255),width=1)
t.rectangle([0,0,127,8],fill=(240,196,30,255))
t.rectangle([0,64,127,127],fill=(240,196,30,255)); t.ellipse([20,76,108,116],outline=(190,150,20,255),width=3)
T.save(R+'textures/WorldItems/ImprovisedThermos.png')

src=open('/home/claude/pzrepo/mods/BookBinders/Contents/mods/BookBinders/common/media/models_X/WorldItems/BookBinder.X').read()
head=src[:src.index('Frame BookBinder {')]
fm=lambda v:';'.join('%.6f'%x for x in v)
def cylinder(r,h,n=16):
    V=[];UV=[];NR=[];F=[]
    def add(p,uv,nr): V.append(p);UV.append(uv);NR.append(nr); return len(V)-1
    for i in range(n):
        a0=2*math.pi*i/n; a1=2*math.pi*(i+1)/n
        c0,s0,c1,s1=math.cos(a0),math.sin(a0),math.cos(a1),math.sin(a1)
        A=add((r*c0,0,r*s0),(i/n,0.5),(c0,0,s0)); B=add((r*c1,0,r*s1),((i+1)/n,0.5),(c1,0,s1))
        C=add((r*c1,h,r*s1),((i+1)/n,0.0),(c1,0,s1)); D=add((r*c0,h,r*s0),(i/n,0.0),(c0,0,s0))
        F+=[(A,C,B),(A,D,C)]
    ct=add((0,h,0),(0.5,0.75),(0,1,0)); cb=add((0,0,0),(0.5,0.75),(0,-1,0))
    for i in range(n):
        a0=2*math.pi*i/n; a1=2*math.pi*(i+1)/n
        p0=add((r*math.cos(a0),h,r*math.sin(a0)),(0.5+0.4*math.cos(a0),0.75+0.2*math.sin(a0)),(0,1,0))
        p1=add((r*math.cos(a1),h,r*math.sin(a1)),(0.5+0.4*math.cos(a1),0.75+0.2*math.sin(a1)),(0,1,0))
        F.append((ct,p1,p0))
        q0=add((r*math.cos(a0),0,r*math.sin(a0)),(0.5,0.75),(0,-1,0)); q1=add((r*math.cos(a1),0,r*math.sin(a1)),(0.5,0.75),(0,-1,0))
        F.append((cb,q0,q1))
    sub=lambda a,b:(a[0]-b[0],a[1]-b[1],a[2]-b[2])
    cross=lambda a,b:(a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0])
    for k,f in enumerate(F):
        cn=cross(sub(V[f[1]],V[f[0]]),sub(V[f[2]],V[f[0]])); nn=NR[f[0]]
        if sum(cn[j]*nn[j] for j in range(3))<0: F[k]=(f[0],f[2],f[1])
    return V,UV,NR,F
def mesh_x(name,V,UV,NR,F,tex):
    out=head+'Frame %s {\n FrameTransformMatrix {\n  1.000000,0.000000,0.000000,0.000000,0.000000,1.000000,0.000000,0.000000,0.000000,0.000000,1.000000,0.000000,0.000000,0.000000,0.000000,1.000000;;\n }\nMesh %s {\n'%(name,name)
    out+=' %d;\n'%len(V)+',\n'.join(' '+fm(v)+';' for v in V)+';\n'
    out+=' %d;\n'%len(F)+',\n'.join(' 3;%d,%d,%d;'%f for f in F)+';\n'
    out+=' MeshNormals {\n  %d;\n'%len(NR)+',\n'.join('  '+fm(v)+';' for v in NR)+';\n'
    out+='  %d;\n'%len(F)+',\n'.join('  3;%d,%d,%d;'%f for f in F)+';\n }\n'
    out+=' MeshTextureCoords {\n  %d;\n'%len(UV)+',\n'.join('  '+fm(v)+';' for v in UV)+';\n }\n'
    out+=' MeshMaterialList {\n  1;\n  %d;\n'%len(F)+',\n'.join('  0' for _ in F)+';\n  Material {\n   1.000000;1.000000;1.000000;1.000000;;\n   0.000000;\n   0.000000;0.000000;0.000000;;\n   0.000000;0.000000;0.000000;;\n   TextureFilename { "%s"; }\n  }\n }\n}\n}\n'%tex
    return out
for name,r,h in (('InsulatedThermos',0.035,0.26),('ImprovisedThermos',0.033,0.22)):
    V,UV,NR,F=cylinder(r,h)
    open(R+'models_X/WorldItems/%s.X'%name,'w').write(mesh_x(name,V,UV,NR,F,name+'.png'))
    # hand: upright like the game's WaterBottle.x (held by its lower part)
    Vh=[(x+0.011,y-0.045,z-0.003) for (x,y,z) in V]
    open(R+'models_X/%s_Hand.X'%name,'w').write(mesh_x(name+'_Hand',Vh,UV,NR,F,name+'.png'))
print('ok')
