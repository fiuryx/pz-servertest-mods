from PIL import Image, ImageDraw
o=(22,22,24)
SKIN=(168,184,160); SKIN_D=(130,146,124); SHIRT=(96,128,104); SHIRT_D=(70,98,78); PANTS=(84,92,104); HAIR=(70,76,72)
def zombie(size=420, S=4):
    W=H=size*S; im=Image.new('RGBA',(W,H),(0,0,0,0)); d=ImageDraw.Draw(im)
    def P(pts): return [(x*S,y*S) for x,y in pts]
    def B(a): return [v*S for v in a]
    lw=5*S
    # shadow
    d.ellipse(B([90,385,320,410]),fill=(0,0,0,60))
    # back leg
    d.polygon(P([(190,280),(222,280),(232,385),(200,388)]),fill=PANTS,outline=o,width=lw)
    d.polygon(P([(196,382),(236,380),(248,396),(192,398)]),fill=SKIN_D,outline=o,width=lw)
    # front leg (bent)
    d.polygon(P([(150,280),(190,282),(172,340),(150,385),(120,384),(146,335)]),fill=PANTS,outline=o,width=lw)
    d.polygon(P([(118,380),(156,378),(160,396),(104,398)]),fill=SKIN,outline=o,width=lw)
    # torso (hunched, ragged hem)
    d.polygon(P([(140,160),(240,150),(258,210),(250,292),(232,284),(220,296),(204,286),(186,298),(170,286),(152,294),(138,280),(130,210)]),fill=SHIRT,outline=o,width=lw)
    d.line(P([(160,200),(176,236)]),fill=SHIRT_D,width=4*S); d.line(P([(226,196),(214,240)]),fill=SHIRT_D,width=4*S)
    d.polygon(P([(236,250),(248,262),(240,270)]),fill=SKIN,outline=o,width=3*S)   # tear showing skin
    # back arm hanging
    d.polygon(P([(236,166),(262,176),(266,262),(248,264)]),fill=SHIRT_D,outline=o,width=lw)
    d.polygon(P([(248,260),(268,258),(272,300),(258,310),(246,296)]),fill=SKIN_D,outline=o,width=lw)
    # head (tilted forward)
    d.ellipse(B([122,52,232,166]),fill=SKIN,outline=o,width=lw)
    d.chord(B([118,46,236,128]),190,350,fill=HAIR,outline=o,width=lw)
    for x in (134,152,170,188,206,222):
        d.polygon(P([(x,74),(x+10,100),(x-6,96)]),fill=HAIR)
    # eyes: hollow sockets + pinpoint pupils
    d.ellipse(B([140,104,172,134]),fill=(40,44,42),outline=o,width=3*S)
    d.ellipse(B([184,102,218,134]),fill=(40,44,42),outline=o,width=3*S)
    d.ellipse(B([152,114,160,122]),fill=(230,240,200)); d.ellipse(B([197,112,205,120]),fill=(230,240,200))
    # nose holes + stitched mouth with teeth
    d.ellipse(B([174,134,180,140]),fill=o); d.ellipse(B([184,134,190,140]),fill=o)
    d.rounded_rectangle(B([154,144,212,158]),4*S,fill=(240,236,220),outline=o,width=3*S)
    for x in range(162,212,9): d.line(P([(x,144),(x,158)]),fill=o,width=2*S)
    # scar
    d.line(P([(212,70),(224,98)]),fill=(110,50,50),width=3*S)
    for t in range(3): d.line(P([(208+t*5,78+t*8),(222+t*5,76+t*8)]),fill=(110,50,50),width=2*S)
    # front arm reaching forward holding battery
    d.polygon(P([(146,172),(118,186),(80,228),(96,244),(136,206)]),fill=SHIRT,outline=o,width=lw)
    d.polygon(P([(80,226),(52,236),(46,250),(56,258),(96,246)]),fill=SKIN,outline=o,width=lw)
    # battery (yellow Zombiecell, full, with charge bars)
    bx,by=6,190
    d.rounded_rectangle(B([bx+14,by-10,bx+30,by]),3*S,fill=(200,200,205),outline=o,width=3*S)
    d.rounded_rectangle(B([bx,by,bx+44,by+86]),8*S,fill=(240,170,30),outline=o,width=lw)
    d.rounded_rectangle(B([bx,by,bx+44,by+28]),8*S,fill=(205,208,214),outline=o,width=lw)
    d.rectangle(B([bx+3,by+18,bx+41,by+28]),fill=(205,208,214)); d.line(P([(bx,by+28),(bx+44,by+28)]),fill=o,width=4*S)
    d.polygon(P([(bx+24,by+36),(bx+12,by+60),(bx+22,by+60),(bx+18,by+80),(bx+34,by+52),(bx+24,by+52),(bx+28,by+36)]),fill=(255,255,255),outline=o,width=2*S)
    # fingers over battery
    for k in range(3): d.ellipse(B([bx+36+k*2,by+38+k*13,bx+54+k*2,by+52+k*13]),fill=SKIN,outline=o,width=3*S)
    return im.resize((size,size),Image.LANCZOS)
if __name__=="__main__":
    z=zombie(); bg=Image.new('RGBA',z.size,(236,230,214,255)); bg.alpha_composite(z); bg.save('/tmp/zombie.png')
