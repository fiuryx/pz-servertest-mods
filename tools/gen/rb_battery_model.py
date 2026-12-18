# World model of the Zombiecell AA battery: a cylinder lying on its side (5.0 cm x 1.45 cm), yellow body,
# silver + cap, white bolt and "R". Texture 256x128: side strip (u along the length, v around) and the
# end disc in the bottom-left corner.
import math
from PIL import Image, ImageDraw, ImageFont
M='/home/claude/pzrepo/mods/ZombiecellRechargeableBatteries/Contents/mods/ZombiecellRechargeableBatteries/common/media/'
F='/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
o=(16,16,18); Y=(240,170,30); YL=(255,205,90); YD=(200,135,20); SIL=(205,208,214); SILD=(150,154,160)
S=4; W,H=256,128
im=Image.new('RGB',(W*S,H*S),Y); d=ImageDraw.Draw(im)
for r in range(96):  # side strip, rows 0..96: a bit of shading around
    k=math.cos((r/96.0)*2*math.pi)
    c=tuple(int(Y[i]+(YL[i]-Y[i])*max(0,k)*0.6+(YD[i]-Y[i])*max(0,-k)*0.5) for i in range(3))
    d.line([(0,r*S),(int(W*0.84)*S,r*S)],fill=c)
d.rectangle([int(W*0.84)*S,0,W*S,96*S],fill=SIL)            # + cap
d.line([(int(W*0.84)*S,0),(int(W*0.84)*S,96*S)],fill=o,width=2*S)
d.rectangle([0,0,4*S,96*S],fill=SILD)                        # - end rim
# bolt and R upright along the battery (like the icon with the + cap up): drawn on their own tile and
# turned 90 degrees so their "up" runs along the length (u)
def rotated_tile(draw_fn, w, h):
    t=Image.new('RGBA',(w*S,h*S),(0,0,0,0)); draw_fn(ImageDraw.Draw(t), w, h)
    return t.rotate(-90, expand=True)
def bolt_fn(td,w,h):
    cx,cy=w//2,h//2
    pts=[(cx+2,cy-30),(cx+16,cy-30),(cx+6,cy-6),(cx+16,cy-6),(cx-10,cy+30),(cx-3,cy+4),(cx-13,cy+4)]
    td.polygon([(x*S,y*S) for x,y in pts],fill=(252,252,250),outline=o,width=2*S)
def r_fn(td,w,h):
    td.text((w//2*S,h//2*S),"R",font=ImageFont.truetype(F,24*S),fill=(25,25,25),anchor="mm")
bt=rotated_tile(bolt_fn,40,64); im.paste(bt,(int(W*0.38)*S,(48-20)*S),bt)
rt=rotated_tile(r_fn,32,32); im.paste(rt,(int(W*0.86)*S,(48-16)*S),rt)
# end disc: rows 96..128
d.rectangle([0,96*S,W*S,H*S],fill=SIL)
d.ellipse([8*S,98*S,36*S,126*S],fill=SIL,outline=SILD,width=2*S)
d.ellipse([16*S,106*S,28*S,118*S],fill=SILD)
im=im.resize((W,H),Image.LANCZOS); im.save(M+'textures/WorldItems/RechargeableBattery.png')

L,R=5.0,0.725; N=16
verts=[];norms=[];uvs=[];tris=[]
x0,x1=-L/2,L/2
for i in range(N+1):
    a=2*math.pi*i/N
    # v = 0.5 (middle of the strip, where the bolt and R are) is the top of the lying battery
    y=R-R*math.cos(a); z=R*math.sin(a)
    n=(0,-math.cos(a),math.sin(a))
    v=(i/N)*96/128.0
    # mirrored u (see rb_box_models.py): the + cap is at x0
    verts+= [(x0,y,z),(x1,y,z)]; norms+=[n,n]; uvs+=[(1.0,v),(0.0,v)]
for i in range(N):
    a=2*i; b=a+1; c=a+2; e=a+3
    tris.append((a,c,b)); tris.append((b,c,e))
def disc(x,nx,u0):
    base=len(verts); verts.append((x,R,0)); norms.append((nx,0,0)); uvs.append(((u0+14)/256.0,112/128.0))
    for i in range(N+1):
        a=2*math.pi*i/N
        verts.append((x,R+R*math.cos(a),R*math.sin(a))); norms.append((nx,0,0))
        uvs.append(((u0+14+13*math.cos(a))/256.0,(112+13*math.sin(a))/128.0))
    for i in range(N):
        if nx>0: tris.append((base,base+1+i,base+2+i))
        else: tris.append((base,base+2+i,base+1+i))
disc(x0,-1,8); disc(x1,1,8)
# both windings, so the battery shows whatever way the game culls faces
tris+=[(t[0],t[2],t[1]) for t in list(tris)]
fl=lambda v:";".join("%.6f"%c for c in v)+";"
flm=lambda v:";".join("%.6f"%(c/100.0) for c in v)+";"
name='RechargeableBattery'
out=[f"Frame {name} {{"," FrameTransformMatrix {","  1.000000,0.000000,0.000000,0.000000,0.000000,1.000000,0.000000,0.000000,0.000000,0.000000,1.000000,0.000000,0.000000,0.000000,0.000000,1.000000;;"," }",f"Mesh {name} {{",f" {len(verts)};"]
out.append(",\n".join(" "+flm(v) for v in verts)+";")
out.append(f" {len(tris)};"); out.append(",\n".join(" 3;%d,%d,%d;"%t for t in tris)+";")
out+=[" MeshNormals {",f"  {len(norms)};",",\n".join("  "+fl(n) for n in norms)+";",f"  {len(tris)};",",\n".join("  3;%d,%d,%d;"%t for t in tris)+";"," }"]
out+=[" MeshTextureCoords {",f"  {len(uvs)};",",\n".join("  %.6f;%.6f;"%u for u in uvs)+";"," }"]
out+=[" MeshMaterialList {","  1;",f"  {len(tris)};",",\n".join("  0" for _ in tris)+";","  Material {","   1.000000;1.000000;1.000000;1.000000;;","   0.000000;","   0.000000;0.000000;0.000000;;","   0.000000;0.000000;0.000000;;",f'   TextureFilename {{ "{name}.png"; }}',"  }"," }","}","}"]
hdr=open('/home/claude/pzrepo/tools/gen/x_templates.txt').read()
open(M+f'models_X/WorldItems/{name}.X','w').write(hdr+"\n".join(out)+"\n")
