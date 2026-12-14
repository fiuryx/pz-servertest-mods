import sys; sys.path.insert(0,'/home/claude/pzrepo/tools/gen')
from posterkit import *
p=Poster(); d=p.d; p.title("NEAT ROCCO'S UI","ACCESSIBILITY COLOURS",c2=YEL)
p.panel([60,230,964,760])
def dialog(x,y,good,bad,label):
    d.rounded_rectangle([x,y,x+380,y+300],radius=18,fill=(30,30,34),outline=(110,110,115),width=3)
    d.rectangle([x+3,y+3,x+377,y+50],fill=(20,20,22))
    f=font(30); d.text((x+24,y+10),label,font=f,fill=(235,235,235))
    for i,c in enumerate([good,bad]):
        bx=x+70+i*140; by=y+150
        d.rounded_rectangle([bx,by,bx+100,by+100],radius=14,fill=c,outline=(110,110,115),width=3)
    # tick & cross
    d.line([(x+95,y+200),(x+115,y+225),(x+150,y+175)],fill=(240,240,240),width=10)
    d.line([(x+235,y+175),(x+285,y+225)],fill=(240,240,240),width=10); d.line([(x+285,y+175),(x+235,y+225)],fill=(240,240,240),width=10)
dialog(100,300,(51,191,51),(204,51,51),"Default")
dialog(544,300,(60,140,230),(235,150,40),"Your colours")
d.polygon([(495,440),(530,460),(495,480)],fill=YEL)
p.band("BUTTONS FOLLOW ACCESSIBILITY","Good / bad highlight colours · Multiplayer",color=YEL)
p.save('/home/claude/pzrepo/mods/NeatRoccoAccessibilityColours/Contents/mods/NeatRoccoAccessibilityColours/42/poster.png','/home/claude/pzrepo/mods/NeatRoccoAccessibilityColours/preview.png')
