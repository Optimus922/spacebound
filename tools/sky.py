"""Tidal sky, tilted rings, suspended stone needles and distant woodland."""
from pixels import *


def sky():
    im,d = sheet(640,360)
    bands = ['#141942','#233572','#4156a4','#707dd1','#b093d4','#fbacad',
             '#ffcf99','#ffe7ba','#f6baae','#bc93ae']
    a,b,c = (noise(640,360,i,i) for i in (24,7,2))
    for y in range(360):
        for x in range(640):
            n = .54*a[x,y]+.33*b[x,y]+.13*c[x,y]
            dust = max(0,1-abs((x+2.6*y-482)/180))
            t = (y-8)/23 + .55*max(0,1-abs(x-420)/310)
            col = ramp(bands,round(15*(t+(n-128)/850))/15)
            if y < 138 and n > 116:
                col = mix(col,'#bd92dd',round((n-116)*dust*(1-y/138)/6)*.017)
            im.putpixel((x,y),col)
    r = Random(109)
    for _ in range(610):
        x,y = r.randrange(640),r.randrange(132)
        if y > r.randrange(50,146): continue
        c = mix(im.getpixel((x,y)),r.choice(['#9affff','#fffad7','#fccaff']), r.uniform(.12,.85))
        d.point((x,y),c)
    for x,y,s in [(42,72,1),(151,35,1),(193,60,2),(282,25,1),(404,39,2),
                  (370,72,1),(472,59,1),(574,79,2),(352,17,1),(90,48,1)]:
        star(d,x,y,s,'#b5ecff')
        d.point((x,y),'#fffcef')
    put(im,'sky')


def planet():
    w,h = 320,186
    im,d = sheet(w,h)
    cx,cy=160,93
    radius=66
    angle=-.34
    co,si=cos(angle),sin(angle)
    r = Random(352)
    field = noise(w,h,264,4)
    tones = ['#283073','#373e89','#4359ad','#5079c6','#65a5d3',
             '#74d3d7','#adeada','#f4f9cf','#fffedb']
    gas = [r.choice([0,0,-1,0,1,.5,-.5]) for _ in range(200)]
    for y in range(h):
        for x in range(w):
            dx,dy=x-cx,y-cy
            dist=hypot(dx,dy)
            u,v=dx*co+dy*si,-dx*si+dy*co
            if dist>radius:
                if dist < radius+12:
                    im.putpixel((x,y),(133,225,255,round(84*(1-(dist-radius)/12)**2)))
                continue
            z=sqrt(max(0,radius**2-dist**2))
            light=(.65*dx-.68*dy+.28*z)/radius
            lat = v+.135*z+1.4*sin(u*.055+v*.16)+field[x,y]*.01
            curl=sin(lat*.23+sin(u*.05))*.31+sin(lat*.52)*.23
            idx=90+int(lat)
            stripes=gas[idx//3]*.47+gas[idx]*.19+curl
            if -22<lat<-16 or 28<lat<32: stripes+=.62
            if 5<lat<12: stripes-=.38
            lvl=2.3+light*3.52+stripes*min(1,max(.18,light+.58))
            if light<-.13: lvl=1.38+light*.85+.25*stripes
            if -9 < v+.20*z < 2 and u < -25: lvl-=.83
            lvl+=max(0,(dist-radius+6)/6)**2*1.5
            col=ramp(tones,round(lvl*2)/2)
            if dist>radius-1.4: col=mix('#779bda','#ffffda',.56+light*.62)
            col=mix(col,'#ffaec3',max(0,dy+4)**2*.000078)
            im.putpixel((x,y),col)
    for y in range(h):
        for x in range(w):
            dx,dy=x-cx,y-cy
            u,v=dx*co+dy*si,-dx*si+dy*co
            rr=hypot(u,v/.174)
            if rr<77 or rr>153 or (v<0 and hypot(dx,dy)<radius): continue
            intensity = 0
            for low,hi,t in [(78,80,.36),(83,89,.35),(90,115,.79),(116,120,.50),
                             (124,130,.92),(132,134,.63),(141,142,.69),(150,151,.36)]:
                if low<=rr<=hi:
                    intensity = t
                    if hi-rr<1 or rr-low<1: intensity+=.12
            if intensity==0: continue
            color=ramp(['#7da0dd','#fabed0','#fff1cd','#fffcdb'],(rr-82)/16+.85*sin(rr*1.5))
            if u<-56 and v<6: color=mix(color,'#464aa2',.55)
            if v<0: intensity*=.79
            if u>0 and v>0: color=mix(color,'#ddfff5',.27)
            if hypot(dx,dy)<=radius:
                im.putpixel((x,y),mix(im.getpixel((x,y)),color,intensity*.86))
            else:
                im.putpixel((x,y),color+(min(255,int(255*intensity)),))
    put(im,'planet')
    im,d=sheet(28,28)
    for y in range(28):
        for x in range(28):
            dx,dy=x-13,y-13
            if hypot(dx,dy)>12: continue
            l=hypot(dx+6,dy-3)
            c=ramp(['#9382c8','#db91bd','#ffbdac','#fff5ca'],(l-8)/3+.25*sin(.9*y))
            im.putpixel((x,y),c+(228,))
    put(im,'moon')


def cloudbank(seed):
    im,d=sheet(640,175)
    r=Random(seed)
    for x,y,w,h in [(26,87,109,19),(157,116,90,9),(293,122,63,5),(563,72,140,22),
                    (423,103,83,10),(58,117,110,31),(519,124,154,30),(223,136,96,9),
                    (309,72,34,3),(179,91,45,4),(480,41,50,5),(86,42,43,5)]:
        colors=['#fff4c2','#ffd4ac','#ffb6a7','#ed99b3','#c585b6','#a279bc']
        mass,_ =sheet(2*w+50,2*h+14)
        brush=ImageDraw.Draw(mass)
        puffs=[]
        for i in range(40):
            u=r.randint(-w,w)
            power=max(0,(1-abs(u/w)**1.1))
            v=int(h*power*r.uniform(.25,.96))
            rad=int(r.uniform(.2,.65)*h*power)+1
            puffs.append((u+w+25,h*2-v,rad))
        for i,col in enumerate(colors):
            for u,v,rad in puffs:
                off=i*(1+rad//6)
                disk(brush,u-i*2,v+off,rad*2,rad,col)
                brush.rectangle((u-2*rad-i*2,v+off,u+2*rad-i*2,2*h+off),col)
        cropped=mass.crop((0,0,2*w+50,2*h+1))
        for i in range(60):
            u=r.randint(-w,w)
            v=r.randint(-2,h//3+1)
            length=r.randint(2,24)
            stroke(d,[(x+u,y+v),(x+u+length,y+v)],r.choice(colors[1:5]))
        im.alpha_composite(cropped,(x-w-25,y-2*h))
    for y in range(175):
        for x in range(640):
            rr,g,b,a=im.getpixel((x,y))
            if a:
                c=mix((rr,g,b),'#6872cb',min(.75,max(.06,(137-y)/109)))
                im.putpixel((x,y),c+(210 if y>70 else 146,))
    put(im,'clouds')


def ridge(layer):
    r=Random(671+layer)
    w,h=960,320
    im,d=sheet(w,h)
    top,bot=[('#9e78ae','#ffb199'),('#786ba6','#d39fb4'),('#425588','#8da2be'),('#1e345d','#45728a')][layer]
    heights=[]
    for x in range(w):
        val=sin(x*.023+layer*2)+.44*sin(x*.079+layer)+.28*sin(x*.162+layer)
        heights.append(int([148,170,188,220][layer]+val*[11,10,9,11][layer]))
    if layer<=1:
        for i in range(24):
            x = r.randrange(w)
            y = r.randint(101,148)+layer*22
            spread = r.randint(5,27)
            for j in range(-spread*2,spread*2):
                if not 0<=j+x<w: continue
                roof=y+int(abs(j)*.45)+max(0,abs(j)-spread)*3+r.randrange(3)
                heights[x+j]=min(heights[x+j],roof)
    for x in range(w):
        y=heights[x]
        c = mix(top,bot,.085*int(1+sin(x*.16)+sin(.6*x)))
        stroke(d,[(x,y),(x,h)],c)
        if layer<2 and r.random()<.055:
            stroke(d,[(x,y),(x,y+r.randint(8,39))],mix(top,bot,.21))
        if layer>=2 or r.random()<.42:
            ht=r.randrange(4,10)+(5 if layer>=2 else 0)
            wd=max(1,ht//5)
            stroke(d,[(x,y-ht),(x,y+3)],top)
            for j in range(3):
                disk(d,x+r.randint(-wd,wd),y-ht+j*3,wd+1+j,wd+1,top)
    for y in range(80,h):
        for x in range(w):
            *c,a=im.getpixel((x,y))
            if not a: continue
            t=round(15*max(0,(y-[111,140,161,187][layer])/66))/15
            im.putpixel((x,y),mix(tuple(c),bot,t))
    put(im,'ridge%d'%layer)


def skerry():
    im,d=sheet(94,80)
    r=Random(21)
    d.polygon([(5,26),(81,24),(66,38),(61,41),(58,47),(40,49),(31,58),(18,38)],'#755b91')
    for i in range(31):
        x=r.randint(10,77)
        y=27+int((1-abs(x-42)/36)*r.uniform(11,29))
        c=r.choice(['#765e98','#84649e','#655589','#8c699e'])
        d.polygon([(x-4,27),(x+4,26),(x,y)],c)
        if i%6==1: disk(d,x,y+r.randint(4,11),1,1,c)
    for x in range(6,82):
        y=26-int(2*sin(x*.15))-r.randrange(4)
        stroke(d,[(x,y),(x,28)],'#745890')
        stroke(d,[(x,y),(x,y+1)],'#d989a1')
    for x,h in [(13,6),(25,9),(34,16),(39,10),(48,8),(68,6)]:
        stroke(d,[(x,25),(x,25-h)],'#73548c',2)
        disk(d,x,25-h,4+h//4,2+h//6,'#a76398')
        disk(d,x+1,24-h,3+h//4,1+h//6,'#e98d9c')
    for x in (54,55,57,58,59):
        for y in range(26,r.randint(54,78)):
            if r.random()>.1:
                d.point((x,y),(204,250,255,int(210*(1-(y-26)/54))))
    put(im,'skerry')


if __name__=='__main__':
    sky()
    planet()
    cloudbank(33)
    for i in range(4): ridge(i)
    skerry()
