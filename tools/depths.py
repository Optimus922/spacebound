"""Original deep strata, mineral icons and two planetary hearts."""
from pixels import *
from tiles import tile, crystal
from items import icon

PALS = [
    ['#180f23','#563448','#81463b','#b87451','#edb998','#fff1c7'],
    ['#181c39','#4e5076','#878eaf','#b8c8dc','#e4f1ff','#ffffff'],
    ['#0d1034','#151a7a','#2747be','#398aef','#88caff','#ccffff'],
    ['#251239','#52287d','#9044b4','#cf7df2','#f5bdff','#fff3ff'],
    ['#340f23','#771531','#cc252e','#ff6227','#ffb53c','#fff39c'],
    ['#102339','#215674','#1684a0','#3bdbc3','#86ffec','#f2fffb']]


def chunk(d,i,x,y,size):
    pal=PALS[i]
    if i in (0,1):
        x0,y0=x-size,y-size
        bevel(d,(x0-1,y0-1,x+size+1,y+size),pal[0])
        bevel(d,(x0,y0,x+size,y+size-1),pal[1],1)
        d.polygon([(x0,y),(x-1,y0),(x+size,y0+1),(x+1,y+2),(x0+1,y+size-1)],pal[3])
        stroke(d,[(x0,y),(x-1,y0),(x+size,y0+1)],pal[4])
        stroke(d,[(x-1,y0),(x,y0)],pal[5])
    elif i in (2,3):
        crystal(d,x,y+size,size-1,2*size+1,pal,2 if i==2 else -2)
    else:
        for n in range(size+1):
            rad=size-n
            shade=pal[min(5,n*2)]
            d.polygon([(x,y-rad),(x+rad,y),(x,y+rad),(x-rad,y)],shade)
        d.point((x,y),pal[-1])


def stone(i,k):
    rng=Random(i*738+k)
    im=tile(2,k)
    d=ImageDraw.Draw(im)
    if i in (0,1):
        for x,y in [(3,4),(11,5),(6,11),(13,13)]:
            chunk(d,i,x+rng.randrange(-1,2),y,3 if x<12 else 2)
    elif i in (2,3):
        for x,y in [(4,6),(10,8),(6,12)]:
            chunk(d,i,x,y+rng.randrange(-1,2),4)
    else:
        x,y=rng.randint(5,10),rng.randint(5,10)
        chunk(d,i,x,y,rng.randint(5,7))
        chunk(d,i,13 if x<8 else 3,13 if y<8 else 3,rng.randint(3,4))
    return im


def cargo(i):
    if i<16:
        return icon(i)
    if i>=22:
        im=icon(0)
        d=ImageDraw.Draw(im)
        pal=PALS[2 if i==22 else 3]
        for k in range(3):
            stroke(d,[(4,4+k),(11,4+k),(18,9+k),(20,15+k)],pal[5-k])
        bevel(d,(6,8,14,15),pal[2])
        star(d,10,11,3,pal[5])
    else:
        im,d=sheet(24,24)
        for x,y,r in [(9,8,6),(15,14,7),(6,17,4)]:
            chunk(d,i-16,x,y,r)
    return im


def heart(cold):
    im,d=sheet(112,112)
    p=PALS[5 if cold else 4]
    rays=6 if cold else 9
    for i in range(rays):
        a=i*2*pi/rays-pi/2
        def at(t,r):
            return (round(56+cos(a+t)*r),round(56+sin(a+t)*r))
        tip=at(.0,53 if cold else 47+i%2*7)
        d.polygon([tip,at(-.28,31),at(.06,20),at(.28,32)],p[0])
        d.polygon([tip,at(-.22,31),at(.06,22)],p[2])
        stroke(d,[at(-.22,31),tip,at(.08,34)],p[4],2)
        stroke(d,[at(-.18,33),at(.01,41)],p[5])
        star(d,*at(.28,40),1,p[5])
    for r,c in [(33,0),(31,3),(29,1),(27,0),(24,2),(22,3)]:
        disk(d,56,56,r,r,p[c])
    for i in range(6):
        angle=pi*i/3
        a=round(56+cos(angle)*28)
        b=round(56+sin(angle)*28)
        disk(d,a,b,4,4,p[0]);disk(d,a,b,2,2,p[4])
    for i in range(12):
        pts=[]
        for j in range(9):
            t=i*pi/6+j*(.008 if cold else .105)
            r=21-j*1.6
            pts.append((56+r*cos(t),56+r*sin(t)))
        stroke(d,pts,p[2 if i%2 else 4],3)
    for i in range(4):
        r=16-i*4
        d.polygon([(56,56-r),(56+r,56),(56,56+r),(56-r,56)],p[2+i])
    star(d,56,56,6,'#ffffff')
    return im


if __name__=='__main__':
    atlas,_=sheet(16*12,16*6)
    for i in range(6):
        atlas.paste(strip([stone(i,k) for k in range(12)]),(0,i*16))
    put(atlas,'minerals')
    put(strip([cargo(i) for i in range(24)]),'items')
    put(strip([heart(False),heart(True)]),'hearts')
