import sys; sys.path.insert(0,'/home/claude/pzrepo/tools/gen')
from posterkit import *
from PIL import Image, ImageChops
p=Poster(); d=p.d
p.title("BOOK BINDERS","4x BOOKS PER SHELF",c2=YEL)
T='/home/claude/pzrepo/mods/BookBinders/Contents/mods/BookBinders/common/media/textures/'
base=Image.open(T+'Item_BookBinder.png').convert('RGBA'); mask=Image.open(T+'Item_BookBinder_Mask.png').convert('RGBA')
def binder(c,size):
    tint=Image.new('RGBA',base.size,c+(255,)); mm=ImageChops.multiply(mask,tint); mm.putalpha(mask.split()[3])
    im=base.copy(); im.alpha_composite(mm); return im.resize((size,size),Image.NEAREST)
# left: shelf without vs with binders
p.panel([40,250,500,820])
p.text(270,270,"ONE SHELF",42,GREY,'ma')
def shelf(y,label,count,color):
    d.rectangle([80,y,460,y+110],fill=(90,62,40),outline=O,width=5)
    d.rectangle([92,y+10,448,y+98],fill=(58,40,26))
    p.fit(270,y+125,label,34,380,color,'ma')
shelf(340,"40 books",40,GREY)
for i in range(14): d.rectangle([100+i*24,355,118+i*24,436],fill=[(170,60,50),(60,120,70),(60,90,150),(150,120,60)][i%4],outline=O,width=2)
shelf(560,"160 books",160,YEL)
cols=[(52,86,150),(178,44,44),(62,140,70),(118,78,44),(206,98,150),(222,186,46),(42,128,128)]
for i in range(7):
    im=binder(cols[i],56); p.im.paste(im,(96+i*50,570),im)
# right: features
p.panel([524,250,984,820])
p.text(754,270,"EACH BINDER",42,GREY,'ma')
_b=binder((52,86,150),150); p.im.paste(_b,(680,320),_b)
p.fit(754,490,"5 books or 10 magazines",36,420,WHITE,'ma')
p.fit(754,540,"1/5 of their weight",36,420,YEL,'ma')
p.fit(754,600,"rename it · 26 colours",32,420,GREY,'ma')
pal=[(147,30,43),(92,51,47),(78,0,0),(153,79,95),(244,194,194),(203,104,67),(224,166,75),(153,129,79),(113,86,58),(38,23,9),(171,195,100),(79,153,118),(53,104,53),
     (65,76,39),(108,123,116),(55,95,107),(135,206,250),(79,105,153),(58,69,72),(101,79,153),(206,162,253),(82,42,77),(23,9,38),(225,225,220),(120,124,130),(40,40,44)]
for i,c in enumerate(pal):
    col,row=i%13,i//13
    x,y=588+col*26,645+row*26
    p.d.rectangle([x,y,x+22,y+22],fill=c,outline=(0,0,0),width=2)
p.fit(754,712,"same colours as the book covers",28,420,GREY,'ma')
p.fit(754,755,"paper + stapler + hole punch",30,420,GREY,'ma')
p.band("ORGANISE YOUR LIBRARY","See the books inside from the list · Craftable · Multiplayer",color=YEL)
p.save('/home/claude/pzrepo/mods/BookBinders/Contents/mods/BookBinders/42/poster.png','/home/claude/pzrepo/mods/BookBinders/preview.png')
