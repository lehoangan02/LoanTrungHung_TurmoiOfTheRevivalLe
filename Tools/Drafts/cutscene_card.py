# Draft: the Ha Tien cutscene card in Dong Ho print style. Run from the repo root.
import math, sys
from PIL import Image, ImageDraw, ImageFont
K=(28,22,20); PAPER=(236,220,184); FIBRE=(222,203,164); RED=(188,62,48); PINK=(226,128,112)
GREEN=(70,122,92); LGREEN=(132,164,110); YEL=(222,170,62); BROWN=(122,82,54); INDIGO=(58,66,86)
SKIN=(232,188,142); WHITE=(246,240,222)
im=Image.new("RGB",(240,240),PAPER); d=ImageDraw.Draw(im)
import random; random.seed(3)
for _ in range(500):
    x,y=random.randrange(240),random.randrange(240); d.line([x,y,x+random.randrange(1,4),y],fill=FIBRE)

def smooth(p,n=8,closed=True):
    out=[]; m=len(p)
    for i in range(m if closed else m-1):
        a,b,c,e=[p[j%m] if closed else p[max(0,min(m-1,j))] for j in (i-1,i,i+1,i+2)]
        for s in range(n):
            t=s/n
            out.append(tuple(0.5*(2*b[k]+(-a[k]+c[k])*t+(2*a[k]-5*b[k]+4*c[k]-e[k])*t*t+(-a[k]+3*b[k]-3*c[k]+e[k])*t**3) for k in (0,1)))
    if not closed: out.append(p[-1])
    return out
def shape(p,fill,w=2,s=True):
    q=smooth(p) if s else p
    d.polygon(q,fill=fill); d.line(q+q[:2],fill=K,width=w,joint="curve")
def stroke(p,color,w,o=2):
    q=smooth(p,closed=False)
    for col,wd in ((K,w+2*o),(color,w)):
        d.line(q,fill=col,width=wd,joint="curve")
        for x,y in q: d.ellipse([x-wd/2,y-wd/2,x+wd/2,y+wd/2],fill=col)
def oval(x,y,rx,ry,fill,w=2): d.ellipse([x-rx,y-ry,x+rx,y+ry],fill=fill,outline=K,width=w)

# red sun
oval(38,42,17,17,RED)
# nipa palms
def frond(x,y,tx,ty,bend,col):
    mx,my=(x+tx)/2+bend,(y+ty)/2-10
    shape([(x-4,y),(mx-7,my),(tx,ty),(mx+7,my+3),(x+4,y)],col,2)
    d.line(smooth([(x,y),(mx,my+1),(tx,ty)],closed=False),fill=K,width=1)
for a in [(14,186,4,92,-10,GREEN),(20,186,42,100,6,LGREEN),(18,186,58,132,10,GREEN),
          (224,184,236,72,12,GREEN),(220,184,192,82,-10,LGREEN),(222,184,176,124,-12,GREEN)]:
    frond(*a)
# water: rows of curled waves
d.rectangle([0,178,240,240],fill=GREEN)
d.line([0,178,240,178],fill=K,width=2)
for row,y in enumerate((188,202,216,230)):
    for x in range(-10+(row%2)*14,250,28):
        d.arc([x-12,y-6,x+12,y+16],200,340,fill=K,width=2)
        d.arc([x-7,y-1,x+7,y+13],200,330,fill=WHITE,width=1)

# --- the carrier (Trị): big stride to the right ---
base=im; layer=Image.new("RGBA",(280,240),(0,0,0,0)); d=ImageDraw.Draw(layer)
# back leg then front leg
stroke([(108,158),(88,176),(70,192)],INDIGO,15)
stroke([(70,192),(66,206)],SKIN,9)
shape([(58,203),(72,201),(78,209),(60,212)],SKIN)
stroke([(122,158),(148,170),(150,192)],INDIGO,16)
stroke([(150,190),(152,206)],SKIN,10)
shape([(145,203),(158,201),(170,209),(147,213)],SKIN)
# torso leaning forward
shape([(100,112),(124,96),(146,102),(146,126),(130,164),(98,162),(96,134)],BROWN)
shape([(96,146),(134,144),(132,156),(96,158)],RED)          # sash
shape([(102,156),(92,178),(102,176),(108,160)],RED)         # sash tail

# --- the lord (Nguyễn Ánh) on his back ---
stroke([(92,116),(118,148),(142,162)],INDIGO,13)            # his leg round the waist
stroke([(142,162),(148,172)],SKIN,7)
shape([(70,86),(92,70),(116,80),(122,108),(104,136),(74,134),(64,110)],INDIGO)   # body
for x,y in ((76,112),(96,122),(84,94)):                     # patches and mud
    shape([(x,y),(x+10,y-2),(x+11,y+8),(x+1,y+9)],BROWN,1,False)
# carrier's arm reaching back under the lord
stroke([(132,114),(118,142),(84,136)],BROWN,13)
oval(80,135,6,6,SKIN)
# lord's arm over the shoulder
stroke([(104,90),(130,104),(146,120)],INDIGO,11)
oval(148,123,5,6,SKIN)

def head(cx,cy,band,worried=False):
    oval(cx,cy,17,18,SKIN)
    shape([(cx-18,cy-4),(cx-14,cy-19),(cx+2,cy-23),(cx+16,cy-15),(cx+18,cy-6),(cx,cy-10)],band)
    for dx in (1,11):
        d.line(smooth([(cx+dx-4,cy-3),(cx+dx,cy-5 if not worried else cy-3),(cx+dx+4,cy-3 if not worried else cy-6)],closed=False),fill=K,width=2)
        d.ellipse([cx+dx-2,cy,cx+dx+2,cy+3],fill=K)
    d.line([cx+8,cy+3,cx+10,cy+8,cx+6,cy+9],fill=K,width=1)
    d.line(smooth([(cx+2,cy+13),(cx+7,cy+12),(cx+12,cy+14)],closed=False),fill=K,width=2)
    d.ellipse([cx-3,cy+6,cx+1,cy+10],fill=PINK)
    oval(cx-15,cy+2,3,5,SKIN,1)
# lord's head (top knot wrapped in cloth), then carrier's head with a tail of cloth
oval(94,44,6,6,K)
head(100,62,INDIGO,True)
shape([(128,70),(114,66),(104,78),(116,76),(130,78)],RED)
head(144,84,RED)

base.paste(layer,(-22,0),layer)
# --- crocodile in the water ---
layer=Image.new("RGBA",(280,240),(0,0,0,0)); d=ImageDraw.Draw(layer)
shape([(150,230),(166,216),(186,214),(196,206),(208,212),(238,212),(244,222),(214,222),(240,230),(208,233),(176,236)],YEL)
for x in range(160,194,9): shape([(x,219),(x+4,210),(x+9,217)],YEL,1,False)
for i,x in enumerate(range(212,240,6)): d.polygon([(x,222),(x+3,227),(x+6,222)],fill=WHITE,outline=K)
oval(201,212,4,4,WHITE,1); d.ellipse([201,211,204,214],fill=K)
for x in (162,172,182,192):
    for y in (224,230): d.arc([x-4,y-4,x+4,y+4],0,180,fill=K,width=1)
base.paste(layer,(-16,0),layer); d=ImageDraw.Draw(base)
# splashes at the feet
for x in (38,54,124,144):
    d.arc([x-9,204,x+9,222],200,340,fill=WHITE,width=2)

# print border
d.rectangle([2,2,237,237],outline=K,width=2); d.rectangle([6,6,233,233],outline=RED,width=1)
font="Resources/Fonts/Itim/Itim-Regular.ttf"
S=3; big=im.resize((720,720),Image.NEAREST); b=ImageDraw.Draw(big)
# title cartouche, top right
def box(x0,y0,x1,y1):
    b.rectangle([x0*S,y0*S,x1*S,y1*S],fill=WHITE,outline=K,width=2*S)
    b.rectangle([(x0+3)*S,(y0+3)*S,(x1-3)*S,(y1-3)*S],outline=RED,width=S)
def text(t,cx,y,size,col=K):
    f=ImageFont.truetype(font,size*S); w=b.textlength(t,font=f)
    b.text((cx*S-w/2,y*S),t,font=f,fill=col)
box(148,11,229,49)
text("Hà Tiên",188,15,14,RED); text("1785",188,31,11)
box(152,54,229,110)
for i,t in enumerate(("His arms","are full.","Only his legs","are yours.")):
    text(t,190,58+i*12,11)
big.save("Documents/Design/images/cutscene-dong-ho-mockup.png")
