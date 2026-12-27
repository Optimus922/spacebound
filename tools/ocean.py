"""Thalune. Native resolution, deterministic pixel art. No external sources."""
from pixels import *
from cast import hero

FOAM='#bdfcf1'
MINT='#56f5d3'
STEEL='#53799a'
BLUE='#162846'
DEEP='#101932'
PEACH='#ff9566'
SUN='#ffde84'


def globe():
    im,d=sheet(300,180)
    for y in range(-80,81):
        for x in range(-80,81):
            r=hypot(x,y)/80
            if r>1:
                continue
            z=sqrt(1-r*r)
            w=sin(x*.1+z*3+sin(y*.29))+cos(y*.25+x*.09+sin(x*.18)*1.6)
            t=.5*z-.004*(x+y)+w*.09
            color=ramp([DEEP,'#183577','#127dc1','#0ec9c3','#86f9de'],round(t*12)/3)
            if w>1.63:
                color=mix('#15658c',SUN,t*.84)
            if sin(y*.39+x*.065+3*sin(x*.05+z*5))+w*.21>1.09:
                color=mix(color,FOAM,.65)
            if r>.96:
                color=mix(color,FOAM,.8 if x+y<0 else .36)
            d.point((150+x,90+y),color)
    for x,y,r in [(57,126,11),(251,58,7)]:
        disk(d,x,y,r,r,'#3475a2')
        disk(d,x-2,y-2,r-2,r-2,'#b4f8e4')
    return im


def swimmer(f):
    im,d=sheet(52,36)
    for s in [-1,1]:
        y=23+round(s*6*sin(pi*f/4))
        for col,w in [(DEEP,8),(STEEL if s==1 else BLUE,5)]:
            stroke(d,[(25,19),(17,20+s*2),(11,y)],col,w)
        d.polygon([(14,y-3),(2,y-4),(5,y+1),(1,y+5),(15,y+2)],INK)
        stroke(d,[(12,y),(5,y-1)],PEACH,3)
        d.point((5,y),SUN)
    body=hero(0)
    im.alpha_composite(body.crop((8,16,29,31)).rotate(-64,expand=True,resample=Image.Resampling.NEAREST),(15,7))
    im.alpha_composite(body.crop((10,0,33,18)),(26,3))
    end=(32+round(7*cos(f*pi/4)),24+round(4*sin(f*pi/4)))
    for col,w in [(INK,8),('#b9dddf',5)]:
        stroke(d,[(26,18),end],col,w)
    disk(d,*end,3,3,BLUE)
    stroke(d,[(end[0]-2,end[1]-1),(end[0]+1,end[1]-1)],FOAM)
    return im


def animal(i,f):
    im,d=sheet(60,48)
    t=f*pi/4
    if i==0:
        # Whip-tail, amber charged spines and a split lower jaw.
        pts=[(x,24+round(8*sin(x*.16+t)*(48-x)/45)) for x in range(2,49)]
        for j in range(15,44,6):
            x,y=pts[j]
            d.polygon([(x,y),(x-7,y-10),(x+5,y-4)],'#c64267')
            stroke(d,[(x-7,y-10),(x-3,y-7)],SUN)
        for j,(x,y) in enumerate(pts):
            r=1+j//7
            disk(d,x,y,r,r,DEEP)
            disk(d,x,y,r-1,r-1,'#533d91')
            if j%4<2:
                stroke(d,[(x,y-r+1),(x,y-r+3)],PEACH,2)
        bevel(d,(36,16,56,32),DEEP,5)
        bevel(d,(37,17,55,27),'#ab4980',3)
        stroke(d,[(38,19),(47,17),(52,19)],PEACH,2)
        disk(d,48,22,4,3,INK)
        disk(d,49,22,2,1,SUN)
        stroke(d,[(44,27),(51,29),(57,28)],INK,2)
        for x in [49,53]:
            d.polygon([(x,27),(x+2,27),(x,30)],FOAM)
        stroke(d,[(40,30),(47,31),(55,31)],PEACH)
    elif i==1:
        for j in range(6):
            p=[(19+4*j+round(sin(k*.25+t+j)*3),20+k) for k in range(15+(j%3)*4)]
            stroke(d,p,'#b059b8',3)
            stroke(d,p,'#ff9ee5')
            disk(d,*p[-1],1,1,FOAM)
        h=round(2*sin(t))
        for k,c in enumerate(['#562e88','#ce4596','#f86db2','#ffa5c5']):
            disk(d,30,17+h,17-k*2-h,12-k,c)
        for x in range(17,45,7):
            disk(d,x,23+h,4,3,'#d350a4')
            disk(d,x,24+h,3,1,'#ffbadb')
        for x in [24,36]:
            disk(d,x,16+h,2,3,'#742768')
            d.point((x,15+h),FOAM)
        stroke(d,[(20,12+h),(24,9+h),(32,8+h)],'#fffade',2)
        star(d,34,9+h,2,FOAM)
    else:
        fold=round(3*sin(t))
        d.polygon([(26,24),(16+fold,17),(18+fold,24),(16+fold,30)],INK)
        d.polygon([(27,24),(18+fold,19),(20+fold,24),(18+fold,28)],PEACH)
        d.polygon([(25,22),(27,15),(37,21),(32,32),(25,26)],'#134667')
        disk(d,32,23,10,6,BLUE)
        disk(d,32,23,9,5,'#ff6c52')
        disk(d,33,22,8,3,SUN)
        stroke(d,[(29,19),(28,23),(30,27)],FOAM,2)
        disk(d,37,22,2,2,INK)
        d.point((38,21),FOAM)
        stroke(d,[(27,26),(33,28),(39,26)],MINT)
    return im


def frond(k,seed):
    rng=Random(281*seed+k)
    im,d=sheet(80,112)
    if k==1:
        for n in range(6):
            x=rng.randint(14,66)
            h=rng.randint(50,108)
            pts=[(x+round(6*sin(y*.065+n)),111-y) for y in range(h)]
            stroke(d,pts,'#103454',4)
            stroke(d,pts,'#30af94',2)
            for j in range(9,h,7):
                a,b=pts[j]
                dx=12 if j%2 else -12
                d.polygon([(a,b),(a+dx,b-5),(a+dx,b-14),(a+dx//2,b-12)],'#117d77')
                stroke(d,[(a,b),(a+dx//2,b-6),(a+dx,b-14)],'#79ebaf')
    else:
        palette=['#592858','#d2446c','#ff7654','#ffcb89'] if k==0 else ['#212768','#505bc5','#9279fd','#98faf9']
        def branch(x,y,slope,n):
            xx=min(77,max(2,x+rng.randint(-5,5)+slope*n))
            yy=y-rng.randint(8,17)
            for j in range(3):
                stroke(d,[(x+j-1,y),(xx+j-1,yy)],palette[j],max(1,n*2-2*j))
            if n<=1:
                disk(d,xx,yy,2,2,palette[3])
            else:
                branch(xx,yy,slope,n-1)
                if rng.random()>.13:
                    branch(xx,yy,rng.choice([-3,3]),n-1)
        for s in [-2,0,2]:
            branch(40,111,s,rng.randint(4,6))
    return im


def backdrop():
    im,d=sheet(768,360)
    rng=Random(611)
    for layer in range(3):
        col=['#0d728b','#095572','#123353'][layer]
        for x in range(768):
            a=x*2*pi/768
            y=round(201+layer*60+35*sin(6*a+layer)+28*cos(a*3)+4*sin(51*a))
            stroke(d,[(x,y),(x,360)],col)
            if rng.random()<.032:
                h=rng.randrange(36,135)
                w=rng.randrange(7,19)
                d.polygon([(x-w,y+18),(x-w//2,y-h),(x+w//2,y-h+5),(x+w,y+22)],col)
                disk(d,x,y-h,w,6,col)
                for j in range(6):
                    dx=rng.randint(-w,w)
                    stroke(d,[(x+dx,y-h),(x+dx*2,y-h-rng.randint(4,28))],col,3)
    return im


def dome(i):
    im,d=sheet(336,208)
    accent=[MINT,SUN,'#c89bff'][i]
    # The crown has a five-tile opening and the side arches clear a diver.
    for j in [-1,1]:
        def pt(x,y):
            return (168+j*x,208-y)
        def line(points,col,w=1):
            stroke(d,[pt(*p) for p in points],col,w)
        def panel(x,y,w,h,col,cut=2):
            cx,cy=pt(x,y)
            bevel(d,(cx-w//2,cy-h,cx+w//2,cy),col,cut)
        top=[(0,141),(41,141),(78,131),(107,116),(144,77),(144,0),(0,0)]
        d.polygon([pt(*p) for p in top],BLUE)
        for y in range(4,126,6):
            line([(0,y),(min(129,232-y),y)],mix('#112140','#265c70',y/130))
        for dx in [45,84,124]:
            line([(dx,0),(dx,105 if dx<100 else 84)],DEEP,8)
            line([(dx-3,0),(dx-3,105 if dx<100 else 84)],STEEL,2)
        for x in [49,88]:
            panel(x,22,34,76,INK,8)
            panel(x,26,28,68,'#156e89',6)
            panel(x,30,24,61,'#10385f',5)
            line([(x-10,48),(x+8,74)],'#2381a0',3)
            for y in [34,84]:
                line([(x-10,y),(x+10,y)],accent,2)
        curve=[(38,151),(70,143),(100,126),(125,106),(145,75)]
        for off,color,width in [(0,DEEP,16),(-4,STEEL,7),(-8,FOAM,2)]:
            line([(x,y-off) for x,y in curve],color,width)
        line([(0,120),(68,120),(115,93),(115,0)],DEEP,9)
        line([(0,119),(68,119),(115,92),(115,0)],STEEL,3)
        line([(0,106),(83,106),(114,88)],accent,2)
        panel(132,0,14,87,DEEP)
        panel(132,0,9,84,STEEL)
        panel(132,8,5,56,accent)
        for x in [145,40]:
            y=84 if x==145 else 153
            panel(x,y,15,18,INK)
            panel(x,y+3,9,14,accent)
            line([(x-2,y+12),(x+2,y+12)],FOAM,2)
        line([(0,7),(160,7)],INK,12)
        line([(1,9),(160,9)],STEEL,5)
        line([(2,12),(160,12)],FOAM,1)
        for x in range(28,157,18):
            line([(x,5),(x+7,5)],accent,2)
        if i==0:
            for x in [48,89]:
                im.alpha_composite(frond(1,x).resize((29,54),Image.Resampling.NEAREST),(pt(x,0)[0]-14,129))
                panel(x,14,30,11,INK)
                panel(x,19,25,4,PEACH)
        elif i==1:
            line([(62,142),(62,198)],INK,6)
            line([(62,142),(62,198)],STEEL,3)
            for y in [174,184,194]:
                line([(48,y+3),(62,y),(76,y+3)],SUN,2)
            star(d,*pt(62,201),4,FOAM)
            for x in [48,88]:
                for r,c in [(19,INK),(16,STEEL),(13,BLUE),(8,accent),(6,DEEP),(2,SUN)]:
                    disk(d,*pt(x,61),r,r,c)
        else:
            for x in [46,88]:
                for y in range(22,84,12):
                    panel(x,y,28,11,DEEP)
                    panel(x-7,y+3,6,4,accent,1)
                    line([(x,y+6),(x+10,y+6)],STEEL)
            line([(80,142),(92,177),(104,130)],INK,9)
            line([(80,142),(92,177),(104,130)],accent,2)
        panel(0,0,50,24,INK)
        panel(0,8,44,13,STEEL)
        panel(0,18,28,24,DEEP)
        panel(0,26,19,10,accent)
    return im


if __name__=='__main__':
    put(globe(),'thalune')
    put(strip([swimmer(f) for f in range(8)]),'swimmer')
    put(strip([animal(i,f) for i in range(3) for f in range(8)]),'sea_life')
    put(strip([frond(k,i) for k in range(3) for i in range(4)]),'reef_garden')
    put(strip([dome(i) for i in range(3)]),'sea_domes')
    put(backdrop(),'sea_shelf')
