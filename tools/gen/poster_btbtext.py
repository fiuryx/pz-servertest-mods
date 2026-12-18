import sys; sys.path.insert(0,'/home/claude/pzrepo/tools/gen')
from posterkit import *
p=Poster(); d=p.d; p.title("BREAK THAT BOULDER","TRANSLATABLE TEXTS",c2=YEL)
p.panel([60,230,964,760])
DARK=(30,30,34); WOOD=(150,105,60); MET=(170,175,180); ROCK=(128,124,118)
d.rectangle([90,620,934,700],fill=(96,120,60))
# boulder
d.polygon([(170,630),(200,500),(290,440),(400,450),(470,520),(490,630)],fill=ROCK,outline=DARK)
d.line([(300,470),(330,560),(310,620)],fill=DARK,width=5); d.line([(400,480),(380,560)],fill=DARK,width=4)
# pickaxe
d.line([(560,300),(420,560)],fill=WOOD,width=16)
d.polygon([(470,300),(560,280),(660,330),(570,312)],fill=MET,outline=DARK)
# stones
for (x,y) in [(520,650),(570,640),(610,655)]: d.ellipse([x-20,y-14,x+20,y+12],fill=ROCK,outline=DARK,width=3)
# menu card
f=font(34); f2=font(30,False)
d.rounded_rectangle([640,400,930,560],radius=16,fill=(28,28,32),outline=(200,200,200),width=3)
d.text((660,420),"Romper roca",font=f,fill=(240,240,240))
d.text((660,470),"(mediana)",font=f2,fill=YEL)
d.text((660,510),"EN / ES / ...",font=f2,fill=(180,180,180))
p.band("RIGHT-CLICK OPTION IN YOUR LANGUAGE","Name, size and pickaxe notice · Multiplayer",color=YEL)
p.save('/home/claude/pzrepo/mods/BreakThatBoulderTranslatableTexts/Contents/mods/BreakThatBoulderTranslatableTexts/42/poster.png','/home/claude/pzrepo/mods/BreakThatBoulderTranslatableTexts/preview.png')
