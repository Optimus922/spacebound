"""Original tuft, mineral, ledge and island silhouettes. Rows follow biomes.gd."""
from pixels import *

# Stone, sunlit edge, glints. Each tract gets its own strata and plant pigments.
PIGMENTS = [
    ('44273c','f15e3c','ffdf77'), ('143742','23c29b','b4ff9d'), ('452444','cb57a0','ffbfdd'),
    ('2c4168','69afff','f5feff'), ('103957','1db9c2','affff4'), ('2b2159','9473f1','f8deff'),
    ('482538','df7339','ffdc75'), ('122e3c','22bd88','bcff7a'), ('142246','337adc','80f6ff'),
    ('2e1a4c','9a51e9','ffb0fc'), ('122344','3889de','baffff'), ('0d3244','2bb4a8','d6fffa'),
    ('253342','77ba46','ffe779'), ('542039','ec7534','fff3a0'), ('20375b','4ec4ee','fdffff'),
    ('321949','ca64ed','9effee')]


def palette(row):
    a,b,c=['#'+v for v in PIGMENTS[row]]
    return [mix(INK,a,.3),a,mix(a,b,.24),mix(a,b,.5),b,mix(b,c,.55),c,'#fffbe6']


def outcrop(d,x,y,w,h,dx,p):
    tip=x+dx
    top=y-h
    k=max(2,w//2+1)
    d.polygon([(x-w,y),(tip-w,top+k),(tip,top),(tip+w,top+k+2),(x+w,y)],p[0])
    d.polygon([(x-w+1,y),(tip-w+1,top+k),(tip,top+1),(tip+w-1,top+k+2),(x+w-1,y)],p[2])
    d.polygon([(x-w+1,y-2),(tip-w+1,top+k),(tip+1,top+k*2),(x,y)],p[4])
    d.polygon([(tip-w+1,top+k),(tip,top+1),(tip+w-1,top+k+2),(tip,top+k*2+1)],p[5])
    stroke(d,[(tip-w+1,top+k),(tip,top+1),(tip+1,top+2)],p[7])
    stroke(d,[(tip,top+k*2),(x,y-2)],p[6])
    stroke(d,[(tip-w+1,top+k+1),(x-w+1,y-2)],p[3])
    if h>19:
        d.polygon([(x-w,y),(x-w,y-4),(x+w-1,y-h//2),(x+w-1,y-3)],p[3])
        star(d,tip-1,top+k,2,p[7])


def fungus(d,x,y,h,s,p):
    dx=s//3
    top=y-h
    stem=[(x,y),(x-2,y-h//3),(x+dx,top)]
    for i,w in [(0,6),(3,4),(6,1)]:
        stroke(d,stem,p[i],w)
    x+=dx
    for i in range(-s+2,s,4):
        stroke(d,[(x+i,top),(x+i-1,top+int(4+3*cos(i)))],p[3])
    disk(d,x,top,s+1,s//2+1,p[0])
    disk(d,x,top,s,s//2,p[3])
    disk(d,x,top+2,s,2,p[6])
    disk(d,x,top+2,s//2,1,p[7])
    d.pieslice((x-s,top-s//2,x+s,top+s//2),180,360,p[4])
    stroke(d,[(x-s+2,top-2),(x-s//3,top-s//2),(x+1,top-s//2)],p[6])
    for i in range(3,s,4):
        d.point((x+i,top-2),p[7])


def plant(row,variant):
    p=palette(row)
    r=Random(311*row+variant)
    im,d=sheet(64,64)
    if row in (2,7):
        for x,h in [(32,45),(16,28),(45,24),(24,17),(39,10)]:
            h=r.randint(h*2//3,h+4)
            fungus(d,x,63,h,4+h//5,p)
    elif row in (0,1,12,13):
        for i in range(10):
            x=r.randint(25,39)
            dx=r.randint(-22,22)
            h=r.randint(18,53)
            top=63-h
            u=x+dx
            stalk=[(x,63),(x+dx//4,63-h//2),(u,top)]
            stroke(d,stalk,p[1],3)
            stroke(d,stalk,p[3])
            for k in [-1,1]:
                v=top+h//3
                disk(d,u+k*3,v,5,2,p[2])
                stroke(d,[(u,v),(u+k*6,v-2)],p[4])
            if row==13:
                for j in range(3):
                    disk(d,u,top+j*5,7-j,3,p[1])
                    disk(d,u,top+j*5-1,6-j,2,p[5-j])
                    stroke(d,[(u-3,top+j*5-2),(u+1,top+j*5-2)],p[6])
            else:
                for rad,c in [(5,2),(4,4),(2,5)]:
                    disk(d,u,top,rad,rad+2,p[c])
                disk(d,u-1,top-2,1,2,p[6])
    else:
        for i in range(7):
            dx=r.randint(-17,17)
            h=r.randint(31,60)-abs(dx)
            if row in (4,11,14):
                h=h//2+2
            outcrop(d,32+dx,63,r.randint(4,8),h,dx//3 if row!=5 else 0,p)
    for _ in range(10):
        x=r.randint(18,46)
        disk(d,x,62,4,2,p[1])
        stroke(d,[(x-2,61),(x,60),(x+2,61)],r.choice(p[2:5]))
    return im


def ledge(row,variant):
    p=palette(row)
    r=Random(53*row+variant*17)
    im,d=sheet(16,16)
    for x in range(16):
        depth=r.randint(4,11)
        for i in range(depth):
            d.point((x,i),p[max(1,5-i*5//depth)])
        if r.random()<.3:
            d.point((x,depth+1),p[3])
    for _ in range(5):
        x=r.randrange(16)
        stroke(d,[(x,0),(x+r.randrange(5),0)],p[6])
    return im


if __name__=='__main__':
    for fn,size,count,name in [(plant,64,3,'biome_flora'),(ledge,16,8,'biome_lips')]:
        atlas,_=sheet(size*count,size*len(PIGMENTS))
        for j in range(len(PIGMENTS)):
            atlas.paste(strip([fn(j,i) for i in range(count)]),(0,j*size))
        put(atlas,name)
