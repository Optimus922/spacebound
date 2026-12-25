from pixels import *


def crystal(d,x,y,w,h,palette,dx):
    a,b,c,e,f,g=palette
    u=x+dx
    v=y-h
    d.polygon([(x-w,y),(u-w,v+3),(u,v),(u+w,v+2),(x+w,y)],a)
    d.polygon([(x-w+1,y-1),(u-w+1,v+3),(u,v+1),(u+w-1,v+3),(x+w-1,y-1)],c)
    d.polygon([(x+1,y-1),(u,v+4),(u+w-1,v+3),(x+w-1,y-1)],b)
    d.polygon([(u-w+1,v+3),(u,v+1),(u+w-1,v+3),(u,v+5)],e)
    stroke(d,[(u,v+4),(x,y-2)],f)
    stroke(d,[(u-w+1,v+3),(u,v+1)],g)


GEM=['#0e1730','#125097','#1996bd','#43eee1','#9bfffd','#fbffef']
ORE=['#271426','#914230','#d66c3c','#ff9e50','#ffcb6e','#fff4b6']


def ore(d,x,y,pal,sz):
    a,b,c,e,f,g=pal
    bevel(d,(x-sz-1,y-sz,x+sz+1,y+sz+1),a)
    bevel(d,(x-sz,y-sz+1,x+sz,y+sz),b,1)
    bevel(d,(x-sz,y-sz,x+sz-1,y+sz-2),c,1)
    d.polygon([(x-sz,y),(x-1,y-sz),(x+sz-1,y-1),(x,y+1)],e)
    stroke(d,[(x-sz,y),(x-1,y-sz+1)],f)
    d.point((x-1,y-sz),g)


def tile(idx, n):
    r=Random(190+idx*124+n)
    pal=[
        ['#21182e','#2c1c31','#3c253b','#513142','#6e3c45','#8b4d49'],
        ['#151529','#1e1c34','#28253d','#35304b','#494062','#635379'],
        ['#0c1021','#101327','#181732','#221d3a','#342948','#493257'],
    ][0 if idx==1 else 2 if idx in (6,7) else 1]
    im,d=sheet(16,16,pal[2])
    for i in range(16):
        x=r.randint(-2,17)
        y=r.randint(-2,17)
        w=r.randint(2,6)
        h=r.randint(2,4)
        c=r.choice([1,1,2,2,3])
        bevel(d,(x-w,y-h,x+w,y+h),pal[0],2)
        bevel(d,(x-w,y-h,x+w,y+h-1),pal[c],2)
        if r.random()<.8:
            stroke(d,[(x-w+2,y-h),(x+w-2,y-h)],pal[c+1])
    for _ in range(24):
        x,y=r.randrange(16),r.randrange(16)
        d.point((x,y),r.choice(pal[0:5]))
    if idx==3:
        for x,y in [(3,4),(11,5),(6,11),(13,13)]:
            ore(d,x+r.randrange(-1,2),y+r.randrange(-1,2),ORE,2 if x==13 else 3)
    if idx==4:
        crystal(d,6,14,4,11,GEM,-3)
        crystal(d,9,13,4,13,GEM,3)
        crystal(d,12,15,3,8,GEM,2)
    if idx==5:
        d.rectangle((0,0,15,15),'#42263a')
        for i in [0,8]:
            d.rectangle((0,i,15,i+6),'#ac5a3c')
            stroke(d,[(0,i),(15,i)],'#f2a35a')
            stroke(d,[(0,i+6),(15,i+6)],'#793947')
            for _ in range(5):
                x=r.randint(0,15)
                y=i+r.randint(1,5)
                stroke(d,[(x,y),(x+r.randrange(6),y)],r.choice(['#d9864a','#8e4340']))
            x=1 if i else 13
            d.rectangle((x,i+2,x+1,i+3),'#593040')
    if idx==8:
        d.rectangle((0,0,15,15),INK)
        bevel(d,(0,0,14,14),'#395775')
        bevel(d,(0,0,14,12),'#8ca7b6')
        bevel(d,(0,0,14,10),'#dce8dc')
        stroke(d,[(2,0),(12,0)],'#fffdf1')
        for x in [2,12]: d.point((x,3),'#54728c')
        stroke(d,[(3,7),(11,7)],'#95b3c2')
        stroke(d,[(4,13),(10,13)],'#56fff0')
    if idx==9:
        d.rectangle((0,0,15,15),'#17233a')
        d.rectangle((1,1,14,14),'#486880')
        d.rectangle((2,2,13,13),'#28638c')
        d.polygon([(2,11),(10,2),(13,2),(3,13),(2,13)],'#62dce5')
        stroke(d,[(8,13),(13,7)],'#489dbe')
        stroke(d,[(2,2),(13,2)],'#c0ffff')
    return im


def grass(n):
    im,d=sheet(16,24)
    r=Random(44+n)
    pal=['#1e1b2a','#21373a','#225447','#377744','#6f9c35','#a5ce39','#d5e968','#f4ff97']
    for x in range(16):
        t=r.randint(0,2)+int(1.5*sin(x*.44+n))
        if r.random()<.25: t+=r.randrange(6)
        for i,h in enumerate([10,9,7,6,5,3,2,1]):
            y=8+h+int(t*(1-i/8))
            stroke(d,[(x,8),(x,y)],pal[i])
        if r.random()<.6:
            dx=r.randint(-3,3)
            top=r.randint(3,7)
            stroke(d,[(x,9),(x+dx,top)],pal[r.randint(4,7)])
            d.point((x+dx,top),pal[7])
        for j in range(2): d.point((x,r.randint(10,16)),pal[r.randint(2,5)])
    return im


if __name__=='__main__':
    atlas,_=sheet(16*12,16*9)
    for i in range(1,10):
        atlas.paste(strip([tile(i,j) for j in range(12)]),(0,(i-1)*16))
    put(atlas,'tiles')
    put(strip([grass(i) for i in range(16)]),'grass')
