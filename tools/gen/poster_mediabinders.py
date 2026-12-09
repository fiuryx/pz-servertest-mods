import sys; sys.path.insert(0,'/home/claude/pzrepo/tools/gen')
from posterkit import *
from PIL import Image, ImageChops
T='/home/claude/pzrepo/mods/MediaBinders/Contents/mods/MediaBinders/common/media/textures/'
def tinted(name,c,size):
    b=Image.open(T+'Item_%s.png'%name).convert('RGBA'); m=Image.open(T+'Item_%s_Mask.png'%name).convert('RGBA')
    t=Image.new('RGBA',b.size,c+(255,)); mm=ImageChops.multiply(m,t); mm.putalpha(m.split()[3]); b=b.copy(); b.alpha_composite(mm)
    return b.resize((size,size),Image.NEAREST)
p=Poster(); d=p.d
def _paste(im,xy): p.im.paste(im,xy,im)
p.title("MEDIA","BINDERS",c2=YEL)
p.panel([60,230,964,760])
_paste(tinted('CDBinder',(40,40,44),288),(120,270))
_paste(tinted('VHSBinder',(196,152,98),288),(600,300))
p.fit(264,600,"10 CDs",64,380,WHITE,'mm')
p.fit(744,600,"10 VHS",64,380,WHITE,'mm')
cols=[(147,30,43),(79,105,153),(53,104,53),(224,166,75),(206,162,253),(225,225,220),(113,86,58)]
for i,c in enumerate(cols):
    _t=tinted('CDBinder',c,64); p.im.paste(_t,(150+i*48,660),_t)
    _t=tinted('VHSBinder',c,64); p.im.paste(_t,(560+i*48,670),_t)
p.band("1/5 OF THE WEIGHT ON YOUR SHELVES","26 colours · rename · Book Binders required",color=YEL)
p.save('/home/claude/pzrepo/mods/MediaBinders/Contents/mods/MediaBinders/42/poster.png','/home/claude/pzrepo/mods/MediaBinders/preview.png')
