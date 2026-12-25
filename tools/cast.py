from pixels import *

WHITE='#fff9da'
STEEL='#9cbaca'
SHADE='#4b617d'
DARK='#27304b'
SUN='#ffaf35'
ORANGE='#ed5a27'
RED='#a12933'
ICE='#72fff3'


def hero(f):
    im,d=sheet(40,40)
    feet=[(-3,0,4,0),(-6,-1,6,0),(-4,-4,4,0),(2,-4,0,0),
          (6,0,-6,-1),(4,0,-4,-4),(0,0,2,-4),(-5,-2,4,-5),
          (-4,-4,5,-1),(-4,0,5,0)]
    lx,ly,rx,ry=feet[f]
    b=-1 if f in (1,4,7) else 1 if f==9 else 0
    for dx,dy,front in [(rx,ry,False),(lx,ly,True)]:
        x=20+dx
        y=39+dy
        stroke(d,[(20,28),(x, y-5)],INK,8)
        stroke(d,[(20,28),(x, y-5)],SHADE if front else DARK,5)
        bevel(d,(x-3,y-6,x+3,y-1),INK,1)
        d.rectangle((x-2,y-6,x+2,y-3),STEEL if front else SHADE)
        bevel(d,(x-3,y-4,x+5,y),INK,1)
        d.rectangle((x-2,y-3,x+2,y-1),DARK)
        d.rectangle((x+2,y-3,x+4,y-2),STEEL)
        stroke(d,[(x-2,y-5),(x+2,y-5)],ORANGE if front else RED)
    body,p=sheet(40,40)
    # Oxygen pack, tiled pressure suit and belt.
    bevel(p,(8,16,16,29),INK)
    bevel(p,(9,17,15,26),ORANGE,1)
    p.rectangle((10,18,12,23),SUN)
    p.rectangle((9,20,12,22),DARK)
    p.rectangle((10,20,11,21),ICE)
    p.rectangle((10,27,13,28),SHADE)
    bevel(p,(13,17,27,31),INK)
    bevel(p,(15,18,26,29),SHADE)
    bevel(p,(16,19,26,27),STEEL)
    bevel(p,(21,20,26,26),WHITE,1)
    p.rectangle((22,22,26,24),DARK)
    stroke(p,[(23,23),(25,23)],ICE)
    p.rectangle((15,27,26,29),DARK)
    p.rectangle((21,27,24,29),SUN)
    p.rectangle((16,27,19,29),SHADE)
    # Long trailing scarf.
    extra = 2 if f%3 else 0
    p.polygon([(20,17),(12,19),(6,17-extra),(0,18-extra),(4,20-extra),
               (1,23-extra),(8,22-extra),(14,24),(21,22)],INK)
    p.polygon([(19,18),(12,20),(6,18-extra),(3,18-extra),(6,20-extra),
               (4,22-extra),(8,21-extra),(14,23),(21,21)],ORANGE)
    stroke(p,[(5,18-extra),(12,20),(18,19)],SUN)
    bevel(p,(13,16,28,21),RED)
    stroke(p,[(15,20),(24,20),(27,19)],ORANGE,2)
    stroke(p,[(19,20),(25,19)],SUN)
    # Asymmetric helmet, panoramic glass and lamp assembly.
    bevel(p,(10,1,30,18),INK,5)
    bevel(p,(11,2,29,17),SHADE,5)
    bevel(p,(12,2,29,15),STEEL,4)
    bevel(p,(14,2,29,11),WHITE,4)
    p.rectangle((18,2,20,5),ORANGE)
    stroke(p,[(12,7),(11,4),(11,1)],INK,1)
    p.rectangle((10,0,12,2),RED)
    p.point((11,0),SUN)
    bevel(p,(15,5,32,16),INK,3)
    bevel(p,(16,6,31,15),'#124968',3)
    bevel(p,(17,7,31,13),'#0b213e',2)
    p.polygon([(17,12),(20,8),(26,7),(30,8),(29,9),(26,9),(21,12)],'#1c6481')
    stroke(p,[(18,9),(20,7),(28,7),(30,9)],'#18bace')
    stroke(p,[(19,8),(21,7),(26,7)],ICE)
    stroke(p,[(23,14),(28,14),(30,12)],'#2085a1')
    p.rectangle((24,10,25,12),ICE)
    p.rectangle((29,10,29,12),ICE)
    bevel(p,(10,9,16,15),INK,1)
    bevel(p,(11,10,15,14),ORANGE,1)
    p.rectangle((12,10,14,13),SUN)
    p.rectangle((13,11,14,12),WHITE)
    bevel(p,(12,20,20,28),INK)
    bevel(p,(13,21,19,26),STEEL,1)
    p.rectangle((14,21,18,23),WHITE)
    p.rectangle((14,24,18,25),ORANGE)
    bevel(p,(15,26,21,30),INK,1)
    p.rectangle((16,27,19,29),SHADE)
    p.rectangle((18,27,20,28),WHITE)
    im.alpha_composite(body,(0,b))
    return im


def drone(f):
    im,d=sheet(22,18)
    for x in (1,16):
        bevel(d,(x,4+f,x+4,12),INK,1)
        d.rectangle((x+1,5+f,x+3,10),SUN)
        d.rectangle((x+1,8,x+3,10),ORANGE)
        d.rectangle((x+1,13,x+3,13+f),ICE)
    bevel(d,(3,2,18,14),INK,4)
    bevel(d,(4,3,17,13),STEEL,3)
    bevel(d,(5,3,17,10),WHITE,2)
    d.rectangle((8,3,10,5),ORANGE)
    bevel(d,(6,5,17,12),INK,2)
    bevel(d,(8,6,15,11),'#166080',2)
    d.rectangle((10,7,13,10),ICE)
    d.rectangle((11,7,12,8),WHITE)
    return im


def critter(f):
    im,d=sheet(36,28)
    b=[0,1,-2,2][f]
    for x in (7,14,22,29):
        u=x+(-1 if x%2 else 1)*(f%2*3-1)
        stroke(d,[(x,18),(u,26)],INK,4)
        stroke(d,[(x,22),(u,25)],'#e95658',2)
    bevel(d,(4,11+b,31,24+b),INK,4)
    bevel(d,(5,12+b,30,22+b),'#722757',4)
    for i in range(4):
        x=10+i*6
        y=[9,3,5,11][i]+b
        d.polygon([(x-7,15+b),(x-4,y),(x+1,y-2),(x+9,15+b),(x,20+b)],INK)
        d.polygon([(x-5,14+b),(x-3,y),(x+1,y-1),(x+7,15+b),(x,18+b)],'#683682')
        d.polygon([(x-4,11+b),(x-3,y),(x+1,y-1),(x+4,10+b)],'#a44b99')
        stroke(d,[(x-4,y+3),(x-2,y),(x+1,y)],'#ff8d77',2)
    bevel(d,(19,14+b,34,23+b),INK,3)
    stroke(d,[(22,16+b),(26,18+b),(26,20+b)],'#ff6e38',2)
    d.rectangle((30,17+b,32,19+b),SUN)
    stroke(d,[(25,18+b),(26,18+b)],'#ffee85')
    return im


def glider(f):
    im,d=sheet(42,34)
    t=[2,7,18,23,17,6][f]
    for x,dx in [(14,-1),(25,1)]:
        d.polygon([(x,17),(x+dx*8,t),(x+dx*14,t-1),(x+dx*9,t+9),(x,22)],INK)
        d.polygon([(x,17),(x+dx*9,t+1),(x+dx*12,t),(x+dx*8,t+8),(x,22)],'#25798e')
        stroke(d,[(x,17),(x+dx*9,t+1),(x+dx*12,t)],ICE)
    bevel(d,(10,12,31,24),INK,5)
    bevel(d,(12,13,30,22),'#425182',4)
    bevel(d,(17,13,33,21),INK,4)
    disk(d,26,17,4,3,'#ff6152')
    disk(d,27,17,2,2,'#fffabe')
    for i in range(3):
        x=18+i*4
        stroke(d,[(x,23),(x-2,26),(x+f-3,29)],'#222449')
        d.point((x+f-3,29),ICE)
    return im


if __name__=='__main__':
    for name,fn,count in [('pilot',hero,10),('drone',drone,2),('shell',critter,4),('ray',glider,6)]:
        put(strip([fn(i) for i in range(count)]),name)
    logo=hero(0).crop((6,0,36,30)).resize((240,240),Image.Resampling.NEAREST)
    put(logo,'icon')
    logo.save(OUT/'icon.ico',sizes=[(16,16),(32,32),(48,48),(64,64),(128,128)])
