# Book binder icon (32x32) and its colour mask: the cover (mask) is tinted with the binder's colour.
from PIL import Image, ImageDraw
S=8; N=32
T='/home/claude/pzrepo/mods/BookBinders/Contents/mods/BookBinders/common/media/textures/'
o=(18,18,20,255)
P=lambda pts:[(x*S,y*S) for x,y in pts]
w=int(S*1.0)
base=Image.new('RGBA',(N*S,N*S),(0,0,0,0)); d=ImageDraw.Draw(base)
mask=Image.new('RGBA',(N*S,N*S),(0,0,0,0)); m=ImageDraw.Draw(mask)
# binder standing, seen 3/4: spine on the left, front cover to the right
spine=[(4,5),(10,3),(10,29),(4,30)]
cover=[(10,3),(28,6),(28,30),(10,29)]
pages=[(28,7),(29.5,7.6),(29.5,29.4),(28,30)]
d.polygon(P(pages),fill=(240,236,222,255),outline=o)
d.polygon(P(spine),fill=(150,150,150,255),outline=o,width=w)
d.polygon(P(cover),fill=(170,170,170,255),outline=o,width=w)
# mask: cover and spine, light from the left
m.polygon(P(cover),fill=(235,235,235,255))
m.polygon(P(spine),fill=(175,175,175,255))
for i in range(6):   # soft shading on the cover
    m.line(P([(10+i*3,3.5+i*0.5),(10+i*3,29)]),fill=(235-i*8,235-i*8,235-i*8,255),width=int(S*3))
# outlines over the mask too, so the tint keeps the edges
for img in (d,):
    pass
m.polygon(P(cover),outline=o,width=w); m.polygon(P(spine),outline=o,width=w)
# spine label and finger hole (not tinted)
d.polygon(P([(5.2,9),(8.8,8),(8.8,18),(5.2,19)]),fill=(246,244,236,255),outline=o,width=int(S*0.6))
for k in range(3): d.line(P([(5.8,11+k*2.2),(8.2,10.4+k*2.2)]),fill=(120,120,120,255),width=int(S*0.5))
d.ellipse(P([(5.6,22.5),(8.4,25.5)]),fill=(30,30,32,255))
d.rectangle(P([(15,9.5),(24,14)]),fill=(246,244,236,255),outline=o,width=int(S*0.6))
# labels and finger hole are cut out of the mask so they keep their own colour
CLEAR=(0,0,0,0)
m.polygon(P([(5.2,9),(8.8,8),(8.8,18),(5.2,19)]),fill=CLEAR)
m.ellipse(P([(5.6,22.5),(8.4,25.5)]),fill=CLEAR)
m.rectangle(P([(15,9.5),(24,14)]),fill=CLEAR)
base=base.resize((N,N),Image.LANCZOS); mask=mask.resize((N,N),Image.LANCZOS)
base.save(T+'Item_BookBinder.png'); mask.save(T+'Item_BookBinder_Mask.png')
# preview: tinted like the game (mask multiplied by colour over the base)
prev=Image.new('RGBA',(N*4*6,N*4),(50,52,58,255))
for i,c in enumerate([(52,86,150),(178,44,44),(62,140,70),(118,78,44),(206,98,150),(222,186,46)]):
    tint=Image.new('RGBA',(N,N),c+(255,))
    from PIL import ImageChops
    mm=ImageChops.multiply(mask.convert('RGBA'),tint); mm.putalpha(mask.split()[3])
    im=base.copy(); im.alpha_composite(mm)
    prev.alpha_composite(im.resize((N*4,N*4),Image.NEAREST),(i*N*4,0))
prev.save('/tmp/bb.png')
