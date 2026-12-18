# World models for the pack of 4 (blister lying flat) and the carton of 15 packs: one textured box each.
# Atlas 256x256: top face (0..256, 0..128), front/back (0..256, 128..192), left/right (0..256, 192..256).
from PIL import Image, ImageDraw, ImageFont
M='/home/claude/pzrepo/mods/ZombiecellRechargeableBatteries/Contents/mods/ZombiecellRechargeableBatteries/common/media/'
F='/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
o=(16,16,18); G=(46,90,60); GL=(66,118,82); Y=(240,170,30); YL=(255,205,90); SIL=(205,208,214); CLR=(222,232,226)
S=4
def font(n): return ImageFont.truetype(F,int(n*S))
def R(a): return [v*S for v in a]

def battery(d,x,y,w,h):
    d.rounded_rectangle(R([x,y,x+w,y+h]),int(w*0.25*S),fill=Y,outline=o,width=S)
    d.rounded_rectangle(R([x,y,x+w,y+h*0.3]),int(w*0.25*S),fill=SIL,outline=o,width=S)
    d.rectangle(R([x+w*0.25,y+h*0.32,x+w*0.38,y+h*0.92]),fill=YL)

def pack_atlas():
    t=Image.new('RGB',(256*S,256*S),CLR); d=ImageDraw.Draw(t)
    # top: card seen from above, header on the left (pack lies with its long side along x)
    d.rectangle(R([0,0,256,128]),fill=CLR,outline=o,width=2*S)
    d.rectangle(R([0,0,72,128]),fill=G)
    tx=Image.new('RGBA',(128*S,40*S),(0,0,0,0)); td=ImageDraw.Draw(tx)
    td.text((64*S,12*S),"ZOMBIECELL",font=font(15),fill=(240,245,235),anchor="mm")
    td.text((64*S,30*S),"AA x4  R",font=font(12),fill=(250,230,120),anchor="mm")
    tx=tx.rotate(90,expand=True); t.paste(tx,(16*S,0),tx)
    for i in range(4):  # batteries lying along x
        y=10+i*29; x=82
        d.rounded_rectangle(R([x,y,x+166,y+22]),5*S,fill=Y,outline=o,width=S)
        d.rounded_rectangle(R([x+116,y,x+166,y+22]),5*S,fill=SIL,outline=o,width=S)
        d.rectangle(R([x+8,y+4,x+108,y+8]),fill=YL)
    # sides: green strip
    d.rectangle(R([0,128,256,256]),fill=G)
    t=t.resize((256,256),Image.LANCZOS); t.save(M+'textures/WorldItems/RechargeableBatteryPack.png')

def carton_atlas():
    t=Image.new('RGB',(256*S,256*S),G); d=ImageDraw.Draw(t)
    d.rectangle(R([0,0,256,128]),fill=GL); d.line(R([0,64,256,64]),fill=(34,66,44),width=3*S)
    d.text((128*S,96*S),"ZOMBIECELL",font=font(22),fill=(240,245,235),anchor="mm")
    for y0 in (128,192):
        d.rectangle(R([0,y0,256,y0+38]),fill=G)
        d.text((128*S,(y0+19)*S),"ZOMBIECELL",font=font(20),fill=(240,245,235),anchor="mm")
        d.rectangle(R([0,y0+38,256,y0+64]),fill=Y)
        d.text((128*S,(y0+51)*S),"15 x 4 AA  RECHARGEABLE",font=font(12),fill=(30,30,25),anchor="mm")
        d.line(R([0,y0+38,256,y0+38]),fill=o,width=S)
    t=t.resize((256,256),Image.LANCZOS); t.save(M+'textures/WorldItems/RechargeableBatteryCarton.png')

def uv(px,py): return (px/256.0, py/256.0)
def mesh(name,L,W,H,texname):
    x0,x1,z0,z1,y0,y1=-L/2,L/2,-W/2,W/2,0.0,H
    T=[uv(0,0),uv(256,0),uv(256,128),uv(0,128)]
    FR=[uv(0,128),uv(256,128),uv(256,192),uv(0,192)]
    SD=[uv(0,192),uv(256,192),uv(256,256),uv(0,256)]
    faces=[([(x0,y1,z1),(x1,y1,z1),(x1,y1,z0),(x0,y1,z0)],(0,1,0),T),
           ([(x0,y1,z0),(x1,y1,z0),(x1,y0,z0),(x0,y0,z0)],(0,0,-1),FR),
           ([(x1,y1,z1),(x0,y1,z1),(x0,y0,z1),(x1,y0,z1)],(0,0,1),FR),
           ([(x0,y1,z1),(x0,y1,z0),(x0,y0,z0),(x0,y0,z1)],(-1,0,0),SD),
           ([(x1,y1,z0),(x1,y1,z1),(x1,y0,z1),(x1,y0,z0)],(1,0,0),SD),
           ([(x0,y0,z0),(x1,y0,z0),(x1,y0,z1),(x0,y0,z1)],(0,-1,0),SD)]
    verts=[];norms=[];uvs=[];tris=[]
    for vs,n,us in faces:
        # the game shows our textures mirrored left/right on these boxes: mirror the UVs back
        us=[us[1],us[0],us[3],us[2]]
        b=len(verts); verts+=vs; norms+=[n]*4; uvs+=us
        tris.append((b,b+1,b+2)); tris.append((b,b+2,b+3))
    fl=lambda v:";".join("%.6f"%c for c in v)+";"
    flm=lambda v:";".join("%.6f"%(c/100.0) for c in v)+";"
    out=["xof 0303txt 0032","",f"Frame {name} {{"," FrameTransformMatrix {","  1.000000,0.000000,0.000000,0.000000,0.000000,1.000000,0.000000,0.000000,0.000000,0.000000,1.000000,0.000000,0.000000,0.000000,0.000000,1.000000;;"," }",f"Mesh {name} {{",f" {len(verts)};"]
    out.append(",\n".join(" "+flm(v) for v in verts)+";")
    out.append(f" {len(tris)};"); out.append(",\n".join(" 3;%d,%d,%d;"%t for t in tris)+";")
    out+=[" MeshNormals {",f"  {len(norms)};",",\n".join("  "+fl(n) for n in norms)+";",f"  {len(tris)};",",\n".join("  3;%d,%d,%d;"%t for t in tris)+";"," }"]
    out+=[" MeshTextureCoords {",f"  {len(uvs)};",",\n".join("  %.6f;%.6f;"%u for u in uvs)+";"," }"]
    out+=[" MeshMaterialList {","  1;",f"  {len(tris)};",",\n".join("  0" for _ in tris)+";","  Material {","   1.000000;1.000000;1.000000;1.000000;;","   0.000000;","   0.000000;0.000000;0.000000;;","   0.000000;0.000000;0.000000;;",f'   TextureFilename {{ "{texname}.png"; }}',"  }"," }","}","}"]
    txt="\n".join(out)+"\n"
    hdr=open('/home/claude/pzrepo/tools/gen/x_templates.txt').read()
    txt=txt.replace("xof 0303txt 0032\n\n",hdr,1)
    open(M+f'models_X/WorldItems/{name}.X','w').write(txt)

pack_atlas(); carton_atlas()
# blister of 4 AA lying flat: 9 x 6 x 1.6 cm; carton of 15 packs: 20 x 10 x 12 cm
mesh('RechargeableBatteryPack',9.0,6.0,1.6,'RechargeableBatteryPack')
mesh('RechargeableBatteryCarton',20.0,10.0,12.0,'RechargeableBatteryCarton')
