# The court at Bangkok, 1784: Nguyễn Ánh before Rama I, after Phra Chiang In's painting of 1887, in the print look.
# Writes court.png (a still) and court.mp4 (the lamp glows, Ánh bows his head). Run from the repo root.
import math, random, subprocess, numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
K=1.823
def P(*pts): return [(x*K,(y-278)*K) for x,y in pts]     # coordinates read off the painting
S=2
im=Image.new('RGB',(1920*S,1080*S),(236,228,210)); d=ImageDraw.Draw(im); ink=(40,32,28)
def Q(pts): return [(x*S,y*S) for x,y in P(*pts)]
def poly(pts,fill,w=5):
    q=Q(pts)
    if fill: d.polygon(q,fill=fill)
    d.line(q+[q[0]],fill=ink,width=int(w*S),joint='curve')
def line(pts,w=5,c=ink): d.line(Q(pts),fill=c,width=int(w*S),joint='curve')
def rect(a,b,c,e,fill,w=5): poly([(a,b),(c,b),(c,e),(a,e)],fill,w)
def blob(x,y,rx,ry,fill,w=5):
    (a,b),(c,e)=Q([(x-rx,y-ry),(x+rx,y+ry)]); d.ellipse([a,b,c,e],fill=fill,outline=ink,width=int(w*S))
RED=(178,78,54); SIDE=(122,52,40); WALL=(200,112,82); DARK=(70,60,58); BAND=(150,160,130); FLOOR=(168,120,82); SKIN=(240,220,196); PALE=(245,238,224)
GOLD=(214,166,82); TEAL=(78,128,128); BLUE=(62,88,142); CREAM=(232,214,170)
def layer(): return Image.new('RGBA',(1920*S,1080*S),(0,0,0,0))
def clipped(a,b,c,e,paint):                                 # draw a pattern, keep only what falls inside the box
    global d
    keep,lay=d,layer(); d=ImageDraw.Draw(lay); paint(); d=keep
    m=Image.new('L',im.size,0); ImageDraw.Draw(m).polygon(Q([(a,b),(c,b),(c,e),(a,e)]),fill=255)
    im.paste(lay,(0,0),Image.composite(lay.split()[3],Image.new('L',im.size,0),m))
def dot(x,y,r,fill): (a,b),(c,e)=Q([(x-r,y-r),(x+r,y+r)]); d.ellipse([a,b,c,e],fill=fill)
def diamond(x,y,rx,ry,fill): d.polygon(Q([(x-rx,y),(x,y-ry),(x+rx,y),(x,y+ry)]),fill=fill)
def lattice(a,b,c,e,step,line_c,flower,w=1.6):              # crossing diagonals with a small flower in each opening
    def paint():
        h=e-b
        for i in range(-int(h/step)-2,int((c-a)/step)+3):
            x=a+i*step
            line([(x,b),(x+h,e)],w,line_c); line([(x,e),(x+h,b)],w,line_c)
        n=0; y=b
        while y<=e+step:
            x=a+(step/2 if n%2 else 0)
            while x<=c+step:
                diamond(x,y,step*.17,step*.22,flower); dot(x,y,step*.06,CREAM); x+=step
            y+=step/2; n+=1
    clipped(a,b,c,e,paint)
def petals(a,b,c,e,fill,tip,w=13):                          # a row of pointed lotus petals
    def paint():
        x=a
        while x<c+w:
            poly([(x-w/2,e),(x-w*.42,(b+e)/2),(x,b+3),(x+w*.42,(b+e)/2),(x+w/2,e)],fill,2); diamond(x,(b+e)/2+3,w*.16,(e-b)*.2,tip); x+=w
    clipped(a,b,c,e,paint)
def rosettes(a,b,c,e,fill,petal,w=24):
    def paint():
        x=a+w/2; y=(b+e)/2
        while x<c+w:
            for k in range(8): dot(x+6*math.cos(k*math.pi/4),y+6*math.sin(k*math.pi/4),2.6,petal)
            dot(x,y,4,fill); diamond(x+w/2,y,3,9,fill); x+=w
    clipped(a,b,c,e,paint)
def stones(a,b,c,e):
    def paint():
        y=b; n=0
        while y<e:
            line([(a,y),(c,y)],1.5,(108,96,88)); x=a+(18 if n%2 else 0)
            while x<c: line([(x,y),(x,y+22)],1.5,(108,96,88)); x+=36
            y+=22; n+=1
    clipped(a,b,c,e,paint)
rect(0,200,1053,680,WALL,0); lattice(0,300,1053,590,30,(170,88,62),(146,78,70),1.2)
# ceiling beam
rect(0,278,1053,300,SIDE,3); rect(0,300,1053,310,GOLD,2); petals(0,310,1053,324,TEAL,GOLD,11)
rect(0,615,1053,680,DARK); stones(0,615,1053,680); rect(0,590,1053,615,BAND,3); petals(0,590,1053,615,TEAL,CREAM,15)
rect(0,680,1053,860,FLOOR)
rnd=random.Random(5)
for _ in range(900): dot(rnd.uniform(0,1053),rnd.uniform(682,860),rnd.uniform(.5,1.4),(150,104,72))
# windows, each under a gilded gable
for a_,b_,c_,e_ in ((484,338,525,590),(1000,362,1053,600)):
    m_=(a_+c_)/2
    rect(a_-6,b_-4,c_+6,e_+4,GOLD,3); rect(a_,b_,c_,e_,(190,205,210),3); line([(m_,b_),(m_,e_)],3)
    for x in range(int(a_)+6,int(c_),9): line([(x,e_-46),(x,e_-4)],2.5,(236,228,210))
    line([(a_,e_-50),(c_,e_-50)],3)
    poly([(a_-12,b_-2),(a_-4,b_-16),(m_-9,b_-18),(m_,b_-40),(m_+9,b_-18),(c_+4,b_-16),(c_+12,b_-2)],GOLD,3); diamond(m_,b_-14,6,9,(170,70,50))
# doorway with depth: outer frame, inner jambs, threshold, corner lines
rect(152,345,330,672,SIDE)
poly([(167,360),(322,360),(322,672),(167,672)],(214,150,96))
for y in range(372,668,15):
    diamond(179,y,4.5,6,GOLD); diamond(306,y,4.5,6,GOLD)
for x in range(180,316,15): diamond(x,369,5.5,4,GOLD)
poly([(191,378),(290,378),(290,651),(191,651)],(214,214,208))
for x in (225,262):                                         # two white columns beyond the door
    rect(x-9,392,x+9,648,PALE,3)
    for dx in (-3,3): line([(x+dx,408),(x+dx,636)],1.6,(160,160,156))
    rect(x-14,385,x+14,400,CREAM,3); rect(x-13,636,x+13,648,CREAM,3)
line([(191,651),(167,672)]); line([(290,651),(322,678)]); line([(191,378),(167,360)]); line([(290,378),(322,360)])
poly([(150,345),(158,333),(228,331),(241,306),(254,331),(324,333),(332,345)],GOLD,3); diamond(241,334,9,8,(170,70,50))
poly([(166,680),(320,680),(338,708),(152,708)],PALE,0)
def pillar(a,m,b,top,bot,side_left=True,band=558):
    rect(a,top,m,bot,SIDE); rect(m,top,b,bot,RED)
    lattice(a,top,m,band,24,(160,104,56),(88,80,110),1.2); lattice(m,top,b,band,26,GOLD,BLUE)
    for y0,y1,c in ((band,band+58,BAND),(bot-92,bot,DARK)):
        rect(a,y0,m,y1,tuple(int(v*.72) for v in c)); rect(m,y0,b,y1,c)
    rosettes(m,band+14,b,band+44,GOLD,(196,176,128)); petals(m,band,b,band+14,TEAL,GOLD); petals(m,band+44,b,band+58,(170,70,50),GOLD)
    rosettes(a,band+14,m,band+44,(150,116,60),(166,154,126))
    lattice(a,band+58,m,bot-92,18,(150,100,56),(70,90,92),1.2); lattice(m,band+58,b,bot-92,20,GOLD,TEAL)
    stones(a,bot-92,b,bot)
    for x0,x1 in ((a,m),(m,b)): rect(x0,top,x1,bot,None)
    for y in (band,band+58,bot-92): line([(a,y),(b,y)],4)
pillar(375,398,487,200,702,band=556)     # stands on the floor, which starts at 680
pillar(754,784,858,200,725,band=560)
# the hanging lamp: one piece, tiers widening down to a bowl, lit from inside; the near pillar hides its left part
trace=[(135,120),(158,122),(145,238),(195,240),(180,312),(197,325),(186,412),(228,420),(196,498),(246,505),(232,625),(292,628),
       (262,735),(355,740),(318,840),(412,860),(400,1012),(20,1015),(20,120)]   # An's outline; the left runs on behind the pillar
lamp=[((137+(u-128)*.47)/K,(46+(v-120)*.43)/K+278) for u,v in trace]
halo=np.zeros((1080,1920),np.float32)
for grow,blur,strength in ((34,30,.55),(10,9,.75)):                      # wide soft halo, then a brighter rim
    m=Image.new('L',im.size,0); md=ImageDraw.Draw(m); md.polygon(Q(lamp),fill=255); md.line(Q(lamp+lamp[:1]),fill=255,width=grow*S)
    m=m.filter(ImageFilter.GaussianBlur(blur*S)).resize((1920,1080))
    halo=1-(1-halo)*(1-np.asarray(m,np.float32)/255*strength)
shade=Image.new('L',im.size,0); ImageDraw.Draw(shade).polygon(Q(lamp),fill=255)
halo*=1-np.asarray(shade.resize((1920,1080)),np.float32)/255
poly(lamp,(255,248,220),4)
def row(v,u0,u1): line([((137+(u-128)*.47)/K,(46+(v-120)*.43)/K+278) for u in (u0,u1)],2,(196,150,84))
for v,u0,u1 in ((240,143,188),(325,157,193),(420,156,222),(505,159,240),(628,166,286),(740,177,348),(905,174,400),(955,170,398)):
    row(v,u0,u1)
    for u in range(u0+6,u1,17) if v<900 else ():      # none under the flat base
        x,y=(137+(u-128)*.47)/K,(46+(v-120)*.43)/K+278
        line([(x,y),(x,y+9)],1,(196,150,84)); diamond(x,y+12,2.6,4,(240,196,110))
# throne and king
for i,(w,y) in enumerate([(66,792),(57,760),(48,728),(40,696),(33,664),(28,636)]):
    rect(100-w,y,100+w,y+32,(226,192,110),4)
    petals(100-w,y+17,100+w,y+32,(184,88,56),CREAM,12)
    for x in range(int(100-w)+7,int(100+w),12): diamond(x,y+9,3.6,5,TEAL)
    rect(100-w,y,100+w,y+32,None,4)
poly([(48,636),(52,578),(66,566),(86,570),(96,600),(122,612),(122,636)],(196,140,66))
for x,y in ((70,588),(84,586),(66,606),(82,610),(94,620),(74,626),(108,624)): diamond(x,y,4,6,(120,62,40)); dot(x,y,1.6,CREAM)
poly([(66,566),(86,570),(84,582),(74,578)],CREAM,2.5)
line([(76,580),(88,608),(106,614)],3); blob(108,616,8,6,SKIN,3); line([(104,613),(113,617)],2)
poly([(68,560),(80,560),(82,570),(68,572)],SKIN,3)
blob(74,547,19,21,SKIN)
poly([(91,540),(98,551),(91,553)],SKIN,3)                                 # nose, in profile to the hall
line([(80,537),(87,535),(92,538)],2.5); line([(82,543),(88,542)],3); dot(86,544,1.8,ink); line([(83,559),(87,557.6),(91,558.2)],2.5,(150,62,48))
blob(68,549,4,6,SKIN,2.5)
poly([(55,546),(56,528),(73,521),(90,528),(93,537),(78,535),(64,542)],(150,142,134),3)
# mats and courtiers, faces to the floor
def bow(x,y,s=1,face=1,coat=(150,104,60),cloth=(62,82,130),mat=(186,86,54),spot=(226,180,96)):
    f=lambda a,b:(x+a*s*face,y+b*s); F_=lambda *p:[f(*q) for q in p]
    poly(F_((-72,14),(70,14),(84,32),(-56,32)),mat,3.5); line(F_((-60,29),(78,29)),2,CREAM)
    poly(F_((62,8),(82,12),(86,19),(70,22),(58,18)),SKIN,3)                                    # soles behind the hips
    for i in range(3): line(F_((76+i*3,12+i*2),(73+i*3,17+i*2)),1.5)
    poly(F_((14,-20),(44,-40),(70,-20),(74,12),(30,20),(2,16)),cloth,3.5)
    line(F_((30,18),(40,0),(66,2)),2.5); line(F_((46,-32),(58,-14),(56,4)),2)
    poly(F_((-44,-9),(-25,-11),(-25,1),(-44,6)),SKIN,3)                                    # neck: head and collar cover its ends
    body=F_((-32,-17),(2,-34),(30,-38),(34,-10),(24,14),(-6,16),(-29,11))
    poly(body,coat,3.5)
    line(F_((-28,-14),(-26,9)),2,spot)                                                          # collar trim
    for u,v in ((-12,-8),(2,-20),(16,-28),(-2,0),(14,-10),(26,-20),(16,6),(-16,4)): diamond(*f(u,v),3*s,4*s,spot); dot(*f(u,v),1*s,(90,44,30))
    poly(F_((24,-37),(34,-39),(30,16),(20,17)),(196,150,70),2.5)                                # sash
    poly(F_((-22,-6),(-10,-4),(-10,12),(-26,25),(-52,24),(-52,15),(-30,13)),coat,3)      # near arm, elbow on the mat
    line(F_((-44,15),(-43,24)),3,spot)
    poly(F_((-52,16),(-66,14),(-84,21),(-82,26),(-64,26),(-52,24)),SKIN,3); line(F_((-80,22),(-60,19)),1.8)   # palms together
    blob(*f(-52,-8),17*s,16*s,SKIN,3.5)
    d.polygon(Q(F_((-42,-7.4),(-33,-8.4),(-33,2),(-42,3.8))),fill=SKIN)
    poly(F_((-67,-14),(-63,-23),(-50,-27),(-37,-20),(-35,-4),(-41,3),(-44,-8),(-52,-15),(-62,-16)),(56,50,52),2.5)
    blob(*f(-42,-4),3.5*s,5*s,SKIN,2)
    line(F_((-66,-9),(-61,-12),(-56,-10)),2.2); line(F_((-64,-5),(-58,-5)),2.2)                  # brow and lowered eye
    poly(F_((-68,-5),(-72,4),(-66,4)),SKIN,2); line(F_((-60,3.5),(-55,4.8)),2,(150,62,48))
O_=(150,104,60); B_=(70,96,134); G_=(92,112,70); P_=(128,74,70)
# far to near, so a nearer man always covers the one behind
bow(378,697,.5,coat=G_,mat=(70,92,150))
bow(285,738,coat=O_); bow(550,747,.65,coat=P_); bow(780,752,.9,coat=B_,mat=(70,92,150),cloth=(120,70,66)); bow(985,755,.9,coat=G_)
bow(315,832,1.15,coat=(172,118,56),mat=(190,90,52)); bow(835,842,1.15,coat=B_,cloth=(150,104,60),mat=(70,92,150)); bow(1000,850,1.1,coat=P_)
bg=im; im=layer(); d=ImageDraw.Draw(im)                     # Ánh gets his own sheet, so his head can move
# Nguyễn Ánh: cross-legged, three-quarter view facing the king, hands clasped and hidden inside two wide sleeves that meet above the lap.
# Points are screen pixels. Order, far to near: mat, far foot, far leg, near foot, trunk, near leg, sleeves, neck, head
OX,OY=-38,-6
F,AX,AY=.7,790,965                                        # size about the foot of the mat, so both kings are in proportion
DX,DY=42,-48                                               # then up and to the right
def px(pts): return [((AX+(x+OX-AX)*F+DX)/K,(AY+(y+OY-AY)*F+DY)/K+278) for x,y in pts]
def curve(*segs):                                        # smooth through each list of points; a corner only where two lists meet
    out=[]
    for s in segs:
        e=[s[0]]+list(s)+[s[-1]]
        for a,b,c,g in zip(e,e[1:],e[2:],e[3:]):
            for i in range(12):
                t=i/12; out.append(tuple(.5*(2*b[k]+(c[k]-a[k])*t+(2*a[k]-5*b[k]+4*c[k]-g[k])*t*t+(3*b[k]-a[k]-3*c[k]+g[k])*t**3) for k in (0,1)))
        out.append(s[-1])
    return out
def shape(fill,*segs,hidden=(),w=4.5):                   # hidden: closing points under another part, filled but not inked
    c=curve(*segs); d.polygon(Q(px(c+list(hidden))),fill=fill)
    line(px(c if hidden else c+c[:2]),w)
def stroke(*pts,w=3): line(px(curve(pts)),w)
def hand(palm,fingers,thumb=None,w=4):                   # one outline round palm, fingers and thumb, then cut lines between fingers; feet use it too
    def dabs(path,r0,r1,grow,col):
        c=curve(path)
        for i,(x,y) in enumerate(c):
            r=(r0+(r1-r0)*i/(len(c)-1))*F+grow; X,Y=(AX+(x+OX-AX)*F+DX)*S,(AY+(y+OY-AY)*F+DY)*S; d.ellipse([X-r*S,Y-r*S,X+r*S,Y+r*S],fill=col)
    pc=curve(palm)
    for grow,col in ((w/2,ink),(-w/2,SKIN)):
        d.polygon(Q(px(pc)),fill=col)
        if grow>0: line(px(pc+pc[:2]),w)
        for path,r0,r1 in fingers+([thumb] if thumb else []): dabs(path,r0,r1,grow,col)
    for (a,_,_),(b,_,_) in zip(fingers,fingers[1:]):
        m=curve([((p[0]+q[0])/2,(p[1]+q[1])/2) for p,q in zip(a,b)]); line(px(m[int(len(m)*.3):]),2.5)
ROBE=(52,108,156); LEGS=(214,122,48)                 # blue dragon robe, orange trousers (after An's pictures)
poly(px([(688,911),(905,898),(955,964),(780,982)]),(186,86,54),4); line(px([(772,972),(940,956)]),2,CREAM)
hand([(800,924),(776,934),(768,950),(778,964),(802,968),(828,969),(848,975),(858,966),(856,946),(840,930)],
     [([(850,954),(856,953),(863,953)],4,3.5),([(851,960),(858,960),(866,960)],4,3.5),([(851,966),(858,966),(866,967)],4,3.5),([(848,972),(855,973),(862,974)],5,4.5)])   # far foot, sole up
shape(LEGS,[(826,866),(772,848),(721,836),(689,836),(671,850),(671,874),(690,902),(717,926),(748,938),(790,944),(826,936),(846,926)],hidden=[(850,900)])    # far leg, its shin going under the near one to the sole
stroke((773,884),(745,880),(716,870))
hand([(740,900),(712,896),(690,898),(676,906),(675,920),(690,927),(712,934),(735,942),(750,930)],
     [([(680,904),(673,904),(664,906)],4.5,3.5),([(679,910),(671,911),(662,913)],4.5,3.5),([(680,916),(672,918),(663,920)],4.5,3.5),([(683,922),(675,924),(668,926)],4.5,3.5)])   # near foot
d.polygon(Q(px([(838,749),(816,770),(808,790),(804,820),(805,850),(810,885),(820,925),(930,925),(934,890),(925,800),(912,768),(890,756),(864,746)])),fill=ROBE)   # trunk
stroke((864,746),(880,753),(896,757),w=4.5); stroke((926,860),(931,882),(934,908),w=4.5)
def old(x,y): return ((x+11.5)*K,(y-278)*K)                # head, in the painting's coordinates
shape(LEGS,[(722,904),(746,886),(766,863),(786,848),(815,850),(860,874),(905,890),(938,902),(951,926),(943,952),(910,964),(868,957),(836,928)],[(836,928),(804,927),(770,934),(736,945)],[(736,945),(725,926),(722,904)])   # near leg
stroke((836,928),(828,911),(808,902))
shape(ROBE,[(838,746),(818,754),(797,774),(778,804),(762,836),(765,860),(780,875),(798,879),(814,874)],[(814,874),(840,876),(868,889),(898,902),(926,900),(943,880),(945,850),(940,816),(931,786),(916,764),(894,756)],hidden=[(864,750)])   # both sleeves as one loop, shoulder to shoulder
stroke((824,778),(812,798),(806,812),(812,822),(824,832),w=4.5)                         # far arm: armpit, elbow crook, forearm to the join
stroke((889,776),(899,800),(904,817),(898,825),(870,830),(824,833),(808,843),w=4.5)     # near arm the same, its cuff closing over the far one
stroke((808,843),(802,858),(814,874),w=4.5)                                             # mouth of the near sleeve
stroke((903,822),(918,842),(922,870)); stroke((888,830),(880,848),(884,870)); stroke((803,815),(788,832),(783,854))   # folds hanging from the elbows
shape(SKIN,[(829,711),(838,747),(850,761),(861,748),(849,709)],w=4)   # neck in the collar, over the robe
trunk=im; im=layer(); d=ImageDraw.Draw(im)
(bx,by),=px([old(447,662)]); blob(bx,by,18*F,21*F,SKIN,3.5)
def h_(*p): return [(bx+u*F,by+v*F) for u,v in p]           # face turned toward the king, on the left
line(h_((-14,-7),(-9,-10),(-3,-8)),2.4); line(h_((-3,-6),(-6,0),(-9,5),(-7,7),(-3,6.5)),2.2)
line(h_((-13,-3),(-6,-3)),2.4); dot(*h_((-10,-2.5))[0],1.3,ink)
line(h_((2,-8),(7,-9),(11,-7)),2.2); line(h_((2,-3),(9,-3)),2.2); dot(*h_((5,-2.5))[0],1.2,ink)
line(h_((-12,12.6),(-7,12.8),(-3,14)),2.6,(150,62,48))
poly(h_((-20,-8),(-19,-19),(-6,-26),(11,-24),(20,-13),(19,4),(14,-5),(6,-11),(-8,-12)),(40,42,62),3)   # wrapped headcloth
line(h_((-19,-14),(-4,-18),(16,-12)),2,(86,92,128)); line(h_((-14,-21),(2,-23),(15,-18)),2,(86,92,128))
NECK=((bx+2)*K,(by+17*F-278)*K)
head=im; fg=layer(); im=fg; d=ImageDraw.Draw(im)
# the big near pillar, in front of everything
pillar(529,557,710,200,861,band=562)
# the near pillar at the left edge, over throne and king; its side face is on the right, towards the middle of the hall
rect(-10,200,57,860,RED); rect(57,200,74,860,SIDE); lattice(-10,200,57,562,26,GOLD,BLUE); lattice(57,200,74,562,24,(160,104,56),(88,80,110),1.2)
for y0,y1,c in ((562,620,BAND),(768,860,DARK)):
    rect(-10,y0,57,y1,c); rect(57,y0,74,y1,tuple(int(v*.72) for v in c))
rosettes(-10,576,57,606,GOLD,CREAM); petals(-10,562,57,576,TEAL,GOLD); petals(-10,606,57,620,(170,70,50),GOLD)
lattice(-10,620,57,768,20,GOLD,TEAL); lattice(57,620,74,768,18,(150,100,56),(70,90,92),1.2); stones(-10,768,74,860)
for x0,x1 in ((-10,57),(57,74)): rect(x0,200,x1,860,None)
for y in (562,620,768): line([(-10,y),(74,y)],4)
from PIL import ImageChops
im=trunk
m=[ch.point(lambda v,c=c:255 if v==c else 0) for ch,c in zip(im.split()[:3],ROBE)]
robe=ImageChops.multiply(ImageChops.multiply(m[0],m[1]),m[2]); gold=im.copy(); g=ImageDraw.Draw(gold); GOLD=(236,194,82)
def dragon(x,y,a,L=58):                                     # a small coiling dragon: body, head with horns, claws
    ca,sa=math.cos(a),math.sin(a); R=lambda u,v:(x+u*ca-v*sa,y+u*sa+v*ca)
    body=[R(-L/2+L*i/24,11*math.sin(i/24*2.4*math.pi)) for i in range(25)]
    for i in range(24): g.line([body[i],body[i+1]],fill=GOLD,width=int(4+6*i/24))
    hx_,hy_=body[-1]; g.ellipse([hx_-8,hy_-8,hx_+8,hy_+8],fill=GOLD)
    for u,v in ((12,-12),(18,-3),(14,9)): g.line([R(L/2,11*math.sin(2.4*math.pi)),R(L/2+u,11*math.sin(2.4*math.pi)+v)],fill=GOLD,width=3)
    for i in (6,15): g.line([body[i],R(-L/2+L*i/24+6,11*math.sin(i/24*2.4*math.pi)+13)],fill=GOLD,width=3)
bb=robe.getbbox()
w,h=bb[2]-bb[0],bb[3]-bb[1]                                # dragons on chest, shoulders, sleeves and cuffs
for fx,fy,a_ in ((.54,.17,-.2),(.31,.22,-1.0),(.76,.2,.9),(.46,.4,.25),(.66,.37,-.45),(.19,.47,-1.2),(.85,.47,1.2),
                 (.15,.72,-.5),(.34,.74,.6),(.53,.72,-.15),(.72,.76,-.6),(.86,.69,.5),(.62,.9,.2)):
    dragon(bb[0]+w*fx,bb[1]+h*fy,a_,34)
im.paste(gold,(0,0),robe)

# ---- print pass: each sheet gets hand-cut wobble and gaps in the ink of its own, so they travel with it ----
rg=np.random.default_rng(7)
def field(cell,amp):
    n=rg.random((1080//cell+2,1920//cell+2)).astype(np.float32)*2-1
    return np.asarray(Image.fromarray(n,'F').resize((1920,1080),Image.BICUBIC))*amp
yy,xx=np.mgrid[0:1080,0:1920]
sx=np.clip(np.rint(xx+field(46,1.6)),0,1919).astype(int); sy=np.clip(np.rint(yy+field(46,1.6)),0,1079).astype(int)
def worn(lay):
    a=np.asarray(lay.convert('RGBA').resize((1920,1080),Image.LANCZOS),np.float32)[sy,sx]
    gaps=(field(3,1)>.8)*(.3)+(field(9,1)>.75)*.07; tone=field(130,.04)+field(2,.022)
    rgb=a[...,:3]*(1+tone[...,None]); rgb+=(np.array((236,228,210))-rgb)*np.clip(gaps,0,.7)[...,None]
    return Image.fromarray(np.dstack([np.clip(rgb,0,255),a[...,3]]).astype(np.uint8),'RGBA')
BG,TR,HD,FG=(worn(x) for x in (bg,trunk,head,fg))
streak=np.repeat(rg.random((1080,1)).astype(np.float32),1920,1)*10-5+field(3,4)
paper=np.clip(np.array((236,228,210),np.float32)+streak[...,None],0,255)
# title box, as in the Hà Tiên shot: the old Vietnamese name of Bangkok
box=Image.new('RGBA',(1920,1080),(0,0,0,0)); b_=ImageDraw.Draw(box)
b_.rectangle([1640,88,1800,478],fill=(236,228,210),outline=ink,width=6); b_.rectangle([1650,98,1790,468],outline=ink,width=2)
han=ImageFont.truetype('/System/Library/Fonts/Supplemental/Songti.ttc',88,index=7); itim=lambda n:ImageFont.truetype('Resources/Fonts/Itim/Itim-Regular.ttf',n)
for t,y,f_ in (('望',168,han),('閣',268,han),('Vọng Các',372,itim(30)),('1784',422,itim(30))): b_.text((1720,y),t,font=f_,fill=ink,anchor='mm')
def ease(x): x=min(1,max(0,x)); return x*x*(3-2*x)
def frame(t):
    base=np.asarray(BG,np.float32)[...,:3]
    g=halo*(1+.22*math.sin(t*math.tau/2.4))
    base=base+(np.array((255,224,150),np.float32)-base)*np.clip(g,0,1)[...,None]*.85
    im_=Image.fromarray(np.clip(base,0,255).astype(np.uint8)).convert('RGBA')
    im_.alpha_composite(TR)
    k=ease((t-1.2)/1.3)-ease((t-4.4)/1.3)                   # bows, holds, lifts again
    im_.alpha_composite(HD.rotate(14*k,Image.BICUBIC,center=NECK,translate=(-5*k,6*k)))
    im_.alpha_composite(FG); im_.alpha_composite(box)
    a=np.asarray(im_,np.float32)[...,:3].copy()
    edge=np.ones((1080,1920),bool); edge[40:1041,40:1881]=False; a[edge]=paper[edge]
    fr=Image.fromarray(a.astype(np.uint8)); ImageDraw.Draw(fr).rectangle([40,40,1880,1040],outline=ink,width=6)
    q=ease(t/.35)                                           # one quick fade in
    return fr if q>=1 else Image.blend(Image.fromarray(paper.astype(np.uint8)),fr,q)
out_dir='Tools/Drafts/hatien_dialog/'
frame(3.4).save(out_dir+'court.png')
p=subprocess.Popen(['ffmpeg','-y','-v','error','-f','rawvideo','-pix_fmt','rgb24','-s','1920x1080','-r','30','-i','-',
                    '-c:v','libx264','-pix_fmt','yuv420p','-crf','24',out_dir+'court.mp4'],stdin=subprocess.PIPE)
for i in range(240): p.stdin.write(frame(i/30).tobytes())
p.stdin.close(); assert p.wait()==0
