# Low-poly world model of the charger: one box (14 x 10 x 3.5 cm) with a texture atlas.
# Top face: 256x180 area; front/back: 256x40; left/right: 180x40 (atlas 256x256).
from PIL import Image, ImageDraw
M='/home/claude/pzrepo/mods/ZombiecellRechargeableBatteries/Contents/mods/ZombiecellRechargeableBatteries/common/media/'
o=(16,16,18); BODY=(36,38,42); BODY_L=(58,61,68); BODY_D=(24,25,28); YEL=(240,170,30); LCD=(178,196,186)
S=4; A=256
tex=Image.new('RGB',(A*S,A*S),BODY); d=ImageDraw.Draw(tex)
def R(a): return [v*S for v in a]
# --- top (x 0..256, y 0..180): back edge at y=0, front at y=180
d.rectangle(R([0,0,256,180]),fill=BODY_L)
d.rectangle(R([0,0,256,14]),fill=YEL)
d.rectangle(R([16,22,240,78]),fill=LCD,outline=o,width=2*S)
for i in range(4):
    x0=24+i*56
    d.rectangle(R([x0,30,x0+40,36]),fill=(40,60,50))
    d.ellipse(R([x0+16,62,x0+24,70]),fill=[(255,60,50),(60,230,80),(70,70,70),(255,60,50)][i],outline=o,width=S)
    d.rectangle(R([x0-4,88,x0+44,176]),fill=(14,14,16),outline=o,width=2*S)
d.text((92*S,79*S),"ZOMBIECELL",fill=(225,225,220))
# --- front (y 180..220) and back (220..256)
d.rectangle(R([0,180,256,220]),fill=BODY_D); d.rectangle(R([200,188,236,212]),fill=YEL)
d.rectangle(R([0,220,256,256]),fill=BODY_D)
for k in range(8): d.line(R([20+k*28,226,20+k*28,250]),fill=(14,14,16),width=2*S)
d.rectangle(R([240,248,256,256]),fill=(200,200,205))  # metal (plug pins)
d.rectangle(R([224,248,238,256]),fill=(14,14,16))     # black (cable/plug)
tex=tex.resize((A,A),Image.LANCZOS); tex.save(M+'textures/WorldItems/RechargeableBatteryCharger.png')

# --- mesh (.X, centimetres; origin at bottom centre)
L,W,H=14.0,10.0,3.5   # x length, z depth, y height
x0,x1,z0,z1,y0,y1=-L/2,L/2,-W/2,W/2,0.0,H
def uv(px,py): return (px/256.0, py/256.0)
faces=[]  # (4 verts, normal, 4 uvs)
# top: back z1 -> v=0, front z0 -> v=180
faces.append(([(x0,y1,z1),(x1,y1,z1),(x1,y1,z0),(x0,y1,z0)],(0,1,0),[uv(0,0),uv(256,0),uv(256,180),uv(0,180)]))
# front (z0)
faces.append(([(x0,y1,z0),(x1,y1,z0),(x1,y0,z0),(x0,y0,z0)],(0,0,-1),[uv(0,180),uv(256,180),uv(256,220),uv(0,220)]))
# back (z1)
faces.append(([(x1,y1,z1),(x0,y1,z1),(x0,y0,z1),(x1,y0,z1)],(0,0,1),[uv(0,220),uv(256,220),uv(256,256),uv(0,256)]))
# left (x0) and right (x1): use back strip (vents)
faces.append(([(x0,y1,z1),(x0,y1,z0),(x0,y0,z0),(x0,y0,z1)],(-1,0,0),[uv(0,220),uv(180,220),uv(180,256),uv(0,256)]))
faces.append(([(x1,y1,z0),(x1,y1,z1),(x1,y0,z1),(x1,y0,z0)],(1,0,0),[uv(0,220),uv(180,220),uv(180,256),uv(0,256)]))
# bottom
faces.append(([(x0,y0,z0),(x1,y0,z0),(x1,y0,z1),(x0,y0,z1)],(0,-1,0),[uv(0,220),uv(256,220),uv(256,256),uv(0,256)]))
def box(xa,xb,ya,yb,za,zb,u0,v0,u1,v1):
    U=[uv(u0,v0),uv(u1,v0),uv(u1,v1),uv(u0,v1)]
    faces.append(([(xa,yb,zb),(xb,yb,zb),(xb,yb,za),(xa,yb,za)],(0,1,0),U))
    faces.append(([(xa,ya,za),(xb,ya,za),(xb,ya,zb),(xa,ya,zb)],(0,-1,0),U))
    faces.append(([(xa,yb,za),(xb,yb,za),(xb,ya,za),(xa,ya,za)],(0,0,-1),U))
    faces.append(([(xb,yb,zb),(xa,yb,zb),(xa,ya,zb),(xb,ya,zb)],(0,0,1),U))
    faces.append(([(xa,yb,zb),(xa,yb,za),(xa,ya,za),(xa,ya,zb)],(-1,0,0),U))
    faces.append(([(xb,yb,za),(xb,yb,zb),(xb,ya,zb),(xb,ya,za)],(1,0,0),U))
BLK=(226,249,236,255); MET=(242,249,254,255)
# cable: leaves the right side and runs along the floor (0.6 cm thick)
box(x1, x1+3.0, 0.0, 0.6, 1.0, 1.6, *BLK)
box(x1+2.4, x1+3.0, 0.0, 0.6, -6.0, 1.6, *BLK)
box(x1-2.0, x1+3.0, 0.0, 0.6, -6.6, -6.0, *BLK)
# plug body (round-ish block 3.6 x 3.6 x 2 cm) lying on the floor, pins pointing forward (-z)
box(x1-5.6, x1-2.0, 0.0, 2.0, -8.4, -5.0, *BLK)
box(x1-4.9, x1-4.5, 0.8, 1.2, -10.2, -8.4, *MET)
box(x1-3.1, x1-2.7, 0.8, 1.2, -10.2, -8.4, *MET)
verts=[];norms=[];uvs=[];tris=[]
for vs,n,us in faces:
    b=len(verts); verts+=vs; norms+=[n]*4; uvs+=us
    tris.append((b,b+1,b+2)); tris.append((b,b+2,b+3))
def fl(v): return ";".join("%.6f"%c for c in v)+";"
def flm(v): return ";".join("%.6f"%(c/100.0) for c in v)+";"  # cm -> metres (vanilla .X items are in metres, scale 1.0)
out=["xof 0303txt 0032","","Frame RechargeableBatteryCharger {"," FrameTransformMatrix {","  1.000000,0.000000,0.000000,0.000000,0.000000,1.000000,0.000000,0.000000,0.000000,0.000000,1.000000,0.000000,0.000000,0.000000,0.000000,1.000000;;"," }","Mesh RechargeableBatteryCharger {", f" {len(verts)};"]
out.append(",\n".join(" "+flm(v) for v in verts)+";")
out.append(f" {len(tris)};"); out.append(",\n".join(" 3;%d,%d,%d;"%t for t in tris)+";")
out+=[" MeshNormals {", f"  {len(norms)};", ",\n".join("  "+fl(n) for n in norms)+";", f"  {len(tris)};", ",\n".join("  3;%d,%d,%d;"%t for t in tris)+";"," }"]
out+=[" MeshTextureCoords {", f"  {len(uvs)};", ",\n".join("  %.6f;%.6f;"%u for u in uvs)+";"," }"]
out+=[" MeshMaterialList {","  1;",f"  {len(tris)};",",\n".join("  0" for _ in tris)+";",
      "  Material {","   1.000000;1.000000;1.000000;1.000000;;","   0.000000;","   0.000000;0.000000;0.000000;;","   0.000000;0.000000;0.000000;;",
      '   TextureFilename { "RechargeableBatteryCharger.png"; }',"  }"," }","}","}"]
# same header (templates) as the vanilla .X items
try:
    hdr=open('/home/claude/pzrepo/tools/gen/x_templates.txt').read()
except Exception:
    hdr=None
txt="\n".join(out)+"\n"
if hdr: txt=txt.replace("xof 0303txt 0032\n\n",hdr,1)
open(M+'models_X/WorldItems/RechargeableBatteryCharger.X','w').write(txt)
