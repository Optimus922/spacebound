from cast import *
from tiles import tile, ore, crystal, GEM, ORE


def icon(i):
    im,d=sheet(24,24)
    if i in (0,1):
        col=SUN if i==0 else ICE
        sub=ORANGE if i==0 else '#1b96ad'
        stroke(d,[(3,19),(11,11)],INK,7)
        stroke(d,[(3,19),(11,11)],SHADE,4)
        stroke(d,[(3,19),(11,11)],STEEL,2)
        if i==0:
            d.polygon([(4,4),(11,3),(17,7),(21,13),(19,20),(16,14),(10,8)],INK)
            stroke(d,[(5,5),(10,5),(16,9),(19,15)],STEEL,3)
            stroke(d,[(4,4),(11,4),(17,8),(20,14)],WHITE)
        else:
            stroke(d,[(7,13),(18,3)],INK,9)
            stroke(d,[(7,13),(18,3)],STEEL,6)
            stroke(d,[(10,8),(18,1)],WHITE,2)
            stroke(d,[(9,11),(14,17)],INK,5)
            stroke(d,[(9,11),(14,17)],SHADE,3)
            stroke(d,[(15,10),(20,5)],sub,2)
        bevel(d,(6,7,15,15),INK,2)
        bevel(d,(7,8,14,14),sub,2)
        bevel(d,(7,8,13,12),col,2)
        d.rectangle((9,9,11,11),WHITE)
        d.point((3,20),col)
        d.point((4,20),col)
    if i in (2,3,4,8,9):
        idx={2:1,3:2,4:5,8:8,9:9}[i]
        bevel(d,(3,3,20,20),INK,1)
        im.alpha_composite(tile(idx,6),(4,4))
        if idx==1:
            d.rectangle((4,4,19,8),'#589a3a')
            d.rectangle((4,4,19,5),'#c1ea57')
            for k in (5,9,11,17): d.rectangle((k,7,k,9),'#8fbd3c')
        elif idx==2:
            d.polygon([(4,10),(4,4),(19,4),(19,7),(8,7)],'#87809a')
            stroke(d,[(4,4),(19,4)],'#ccc3c1')
            stroke(d,[(5,11),(5,17)],'#5e567a')
    if i==5:
        bevel(d,(5,6,18,21),INK)
        bevel(d,(7,3,16,22),DARK)
        d.rectangle((8,4,15,6),STEEL)
        d.rectangle((7,8,16,17),'#1597bc')
        d.rectangle((8,9,15,15),ICE)
        d.rectangle((10,8,13,14),WHITE)
        d.rectangle((7,18,16,19),ORANGE)
        stroke(d,[(8,20),(15,20)],STEEL)
    if i==6:
        bevel(d,(2,5,21,20),INK)
        bevel(d,(7,2,16,8),INK)
        stroke(d,[(9,4),(14,4)],STEEL,2)
        bevel(d,(3,6,20,19),RED,2)
        bevel(d,(3,6,20,16),'#f34249',2)
        stroke(d,[(5,6),(18,6)],'#ff9a77')
        d.rectangle((10,8,13,16),WHITE)
        d.rectangle((7,11,16,13),WHITE)
    if i==7:
        bevel(d,(1,11,22,21),INK)
        bevel(d,(2,13,21,19),SHADE)
        d.rectangle((3,12,20,14),SUN)
        d.rectangle((5,16,18,18),DARK)
        stroke(d,[(8,17),(15,17)],ICE)
        for y in (2,7): stroke(d,[(7,y+3),(12,y),(17,y+3)],ICE,2)
    if i==10:
        ore(d,9,9,ORE,5)
        ore(d,15,14,ORE,6)
        ore(d,6,16,ORE,4)
    if i==11:
        crystal(d,8,20,5,15,GEM,-3)
        crystal(d,13,21,5,19,GEM,3)
        crystal(d,18,21,3,11,GEM,2)
    if i==12:
        for j,c in enumerate([INK,ORANGE,DARK,SHADE,INK,ICE,WHITE]):
            rad=[11,9,8,7,5,4,2][j]
            disk(d,12,12,rad,rad,c)
        for x,y in [(2,12),(12,2),(21,12),(12,21)]:
            d.rectangle((x-1,y-1,x+1,y+1),STEEL)
    if i==13:
        bevel(d,(2,10,21,15),INK)
        for x in (7,16):
            bevel(d,(x-4,2,x+4,19),INK)
            bevel(d,(x-3,3,x+3,16),STEEL)
            d.rectangle((x-2,5,x+2,8),ORANGE)
            d.rectangle((x-1,10,x+1,14),DARK)
            stroke(d,[(x,18),(x,22)],ICE,2)
    if i==14:
        for x,y in [(8,8),(15,8),(7,15),(16,14)]:
            disk(d,x,y,4,5,INK)
            disk(d,x,y,3,4,'#eb584e')
            disk(d,x+1,y-1,1,2,SUN)
        stroke(d,[(5,2),(11,5),(18,1)],'#81cf45',2)
    if i==15:
        bevel(d,(3,3,20,20),INK)
        bevel(d,(4,4,19,18),SHADE)
        d.polygon([(6,13),(10,6),(17,6),(13,13)],ICE)
        stroke(d,[(11,14),(16,9)],WHITE)
    return im


if __name__=='__main__':
    put(strip([icon(i) for i in range(16)]),'items')
    im,d=sheet(128,128)
    for x in range(128):
        for y in range(128):
            falloff=max(0,1-hypot(x-63.5,y-63.5)/64)
            im.putpixel((x,y),(255,255,255,int(255*falloff**2)))
    put(im,'light')
