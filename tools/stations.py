from cast import *


def strut(d,x,y,dx,bottom):
    for c,w in [(INK,8),(SHADE,5),(STEEL,2)]:
        stroke(d,[(x,y),(x+dx,bottom-4)],c,w)
    for c,r in [(INK,4),(STEEL,2),(DARK,1)]:
        disk(d,x+dx//2,(y+bottom)//2-2,r,r,c)
    bevel(d,(x+dx-10,bottom-5,x+dx+9,bottom),INK,2)
    stroke(d,[(x+dx-8,bottom-4),(x+dx+7,bottom-4)],STEEL)
    d.rectangle((x+dx-6,bottom-3,x+dx+5,bottom-2),SHADE)


def ship():
    im,d=sheet(136,88)
    def panel(points,c,border=INK,n=2):
        d.polygon(points,c)
        stroke(d,points+[points[0]],border,n)
    # Aerobrake, telemetry mast, hydraulic feet.
    panel([(16,43),(6,8),(23,8),(54,40)],STEEL)
    d.polygon([(8,9),(22,9),(44,32),(14,32)],ORANGE)
    stroke(d,[(8,10),(22,10),(30,19)],SUN)
    d.polygon([(11,19),(30,19),(35,25),(13,25)],WHITE)
    stroke(d,[(16,26),(19,34)],RED,2)
    stroke(d,[(57,25),(51,10),(51,2)],INK,3)
    stroke(d,[(51,10),(54,19)],STEEL)
    d.rectangle((49,2,53,5),INK)
    d.rectangle((50,2,52,4),'#ff5940')
    d.point((51,2),WHITE)
    bevel(d,(39,17,77,29),INK,4)
    bevel(d,(41,18,76,27),SHADE,3)
    stroke(d,[(44,19),(68,19)],STEEL)
    for i in range(4):
        d.rectangle((46+i*5,20,48+i*5,24),DARK)
    strut(d,43,62,-15,87)
    strut(d,95,60,13,87)
    bevel(d,(28,42,105,71),INK,9)
    bevel(d,(30,43,103,69),DARK,8)
    for i in range(12):
        stroke(d,[(39+i*5,62),(42+i*5,68)],SHADE,2)
    # Main hull and cockpit.
    panel([(16,40),(39,23),(86,23),(106,33),(114,43),(131,52),(127,61),
           (99,67),(43,64),(15,56)],SHADE)
    panel([(25,36),(42,24),(85,24),(104,34),(112,44),(129,52),(125,57),
           (96,61),(39,58),(20,51)],STEEL,STEEL,1)
    d.polygon([(27,35),(43,24),(85,24),(103,35),(112,45),(128,52),(95,56),(50,51)],WHITE)
    d.polygon([(34,29),(43,24),(54,24),(46,53),(31,52)],ORANGE)
    d.polygon([(44,24),(51,24),(42,52),(37,49)],SUN)
    panel([(74,27),(86,27),(102,35),(111,46),(81,46),(76,42)],'#113357')
    d.polygon([(77,28),(86,28),(100,35),(106,42),(84,42),(79,39)],'#12688c')
    d.polygon([(78,29),(85,29),(99,35),(103,39),(81,36)],'#32bbcb')
    stroke(d,[(78,28),(86,28),(100,35)],ICE,2)
    stroke(d,[(81,30),(83,35)],WHITE,2)
    stroke(d,[(90,29),(96,44)],DARK,3)
    stroke(d,[(91,30),(96,41)],STEEL)
    d.polygon([(112,46),(128,53),(125,57),(110,59),(98,55)],ORANGE)
    stroke(d,[(111,46),(127,53)],SUN,2)
    stroke(d,[(110,54),(123,54)],RED)
    stroke(d,[(115,51),(121,51)],WHITE)
    stroke(d,[(80,49),(99,49)],STEEL)
    stroke(d,[(83,53),(98,53)],DARK,2)
    stroke(d,[(84,53),(93,53)],ICE)
    # Recessed hatch and access ramp.
    bevel(d,(50,32,77,63),INK,5)
    bevel(d,(52,34,75,62),SHADE,4)
    bevel(d,(54,35,73,61),DARK,4)
    bevel(d,(56,39,71,60),INK,2)
    d.rectangle((57,39,70,40),SUN)
    stroke(d,[(59,41),(67,41)],WHITE)
    d.rectangle((58,47,60,54),SHADE)
    d.rectangle((59,49,60,51),ICE)
    d.rectangle((69,44,70,56),DARK)
    d.rectangle((79,57,83,60),DARK)
    d.rectangle((80,58,82,59),SUN)
    panel([(54,60),(73,60),(86,85),(60,85)],SHADE)
    for y in range(61,85,4):
        x=55+(y-61)//4
        stroke(d,[(x,y),(72+(y-61)//2,y)],STEEL,2)
        stroke(d,[(x,y),(x+2,y)],SUN)
    # Twin ion throats under a lockable shroud.
    bevel(d,(3,33,38,60),INK,4)
    for y in (36,49):
        d.rectangle((3,y,22,y+8),SHADE)
        d.rectangle((5,y,7,y+8),DARK)
        d.rectangle((3,y+1,4,y+7),ICE)
        for x in (10,15):
            d.rectangle((x,y,x+2,y+8),DARK)
            stroke(d,[(x,y),(x+2,y)],STEEL)
    bevel(d,(17,32,50,60),INK,5)
    bevel(d,(19,34,48,58),RED,4)
    bevel(d,(19,34,48,54),ORANGE,4)
    bevel(d,(20,34,47,42),SUN,3)
    stroke(d,[(23,34),(44,34)],WHITE)
    for x in (23,27,31):
        stroke(d,[(x,41),(x-2,50)],RED,3)
        stroke(d,[(x,41),(x-1,47)],DARK)
    for i,row in enumerate(['1110111','1010001','1010010','1010010','1110010']):
        for j,ch in enumerate(row):
            if ch=='1': d.point((36+j,43+i),WHITE)
    for x in [25,41]:
        d.point((x,55),STEEL)
    put(im,'lander')


def beacon(active):
    im,d=sheet(68,96)
    light=ICE if active else SUN
    deep='#2193b6' if active else ORANGE
    for s in (-1,1):
        strut(d,34+s*7,62,s*13,95)
        for color,w in [(INK,3),(SHADE,1)]:
            stroke(d,[(34+s*15,39),(34+s*18,50),(34+s*15,63),(34,70)],color,w)
    bevel(d,(25,35,42,87),INK)
    bevel(d,(27,36,40,84),SHADE)
    d.rectangle((30,36,37,85),DARK)
    d.rectangle((32,36,35,75),INK)
    d.rectangle((33,39,34,64),light)
    bevel(d,(16,67,51,93),INK,4)
    bevel(d,(18,68,49,91),SHADE,3)
    bevel(d,(18,68,49,82),STEEL,3)
    stroke(d,[(21,68),(46,68)],WHITE)
    for x in (21,42):
        d.rectangle((x,73,x+3,86),DARK)
        d.rectangle((x+1,73,x+2,79),deep)
    bevel(d,(24,65,43,83),INK,3)
    bevel(d,(26,67,41,81),DARK)
    for i in range(3):
        d.rectangle((29+i*4,77-i*3,30+i*4,78),light)
    for i in range(6):
        stroke(d,[(21+4*i,87),(19+4*i,90)],INK,2)
    bevel(d,(20,44,47,53),INK)
    bevel(d,(22,45,45,51),STEEL)
    d.rectangle((24,47,43,49),DARK)
    stroke(d,[(27,48),(40,48)],light)
    for s in (-1,1):
        pts=[(34+s*7,45),(34+s*17,33),(34+s*14,20)]
        for c,w in [(INK,10),(SHADE,7),(STEEL,5),(WHITE,2)]: stroke(d,pts,c,w)
        x=34+s*14
        bevel(d,(x-4,16,x+4,25),INK)
        bevel(d,(x-3,17,x+3,23),deep,1)
        stroke(d,[(x-2,17),(x+2,17)],light)
        disk(d,34+s*17,33,3,3,DARK)
        disk(d,34+s*17,33,1,1,light)
    if active:
        d.polygon([(34,6),(41,19),(34,34),(27,19)],'#10659b')
        d.polygon([(34,6),(41,19),(34,28),(28,19)],'#36e9e6')
        d.polygon([(34,8),(34,30),(29,19)],'#edffff')
    put(im,'relay_on' if active else 'relay')


def vault():
    im,d=sheet(176,96)
    for x in range(12,161,16):
        bevel(d,(x,10,x+15,92),'#161730')
        bevel(d,(x+1,13,x+14,91),'#222541')
        stroke(d,[(x+2,19),(x+2,71)],'#2c3153')
        stroke(d,[(x+5,60),(x+5,78)],'#1b1a36')
    for x in (16,48,126,158):
        for col,w in [(INK,6),('#304163',4),('#287488',1)]:
            stroke(d,[(x,93),(x,38),(88,10)],col,w)
    for k,c in [(44,INK),(41,'#3c4261'),(40,'#252540'),(38,'#345971'),(37,'#142035'),
                (34,'#305571'),(33,'#20304c'),(28,'#141b36'),(25,'#20334c'),
                (24,'#2f727d'),(23,'#19334a'),(15,'#10203a'),(13,'#235669'),(12,'#10304a')]:
        disk(d,88,48,k,k,c)
    for i in range(28):
        t=i*pi/14
        x,y=cos(t),sin(t)
        stroke(d,[(88+30*x,48+30*y),(88+33*x,48+33*y)],'#449fa2' if i%3==0 else '#336277',2)
    for x in (15,145):
        bevel(d,(x-2,4,x+17,95),INK)
        bevel(d,(x,5,x+15,95),'#404969')
        bevel(d,(x+1,11,x+12,92),'#293450')
        d.rectangle((x+4,16,x+10,79),INK)
        stroke(d,[(x+7,20),(x+7,69)],'#21aebe',2)
        for y in (5,31,65,82):
            bevel(d,(x-4,y,x+19,y+9),INK)
            bevel(d,(x-3,y+1,x+18,y+7),SHADE)
            stroke(d,[(x,y+1),(x+16,y+1)],STEEL)
            d.rectangle((x+3,y+4,x+12,y+5),DARK)
        d.rectangle((x+5,42,x+9,58),ICE)
    for x in range(7,167,18):
        bevel(d,(x,1,x+17,11),INK,2)
        bevel(d,(x+1,2,x+16,9),'#344260',2)
        stroke(d,[(x+4,8),(x+14,8)],'#62768a')
    for x in (42,115):
        d.rectangle((x,8,x+17,10),ICE)
    d.polygon([(88,24),(98,41),(88,56),(78,41)],'#23556b')
    d.polygon([(88,30),(94,41),(88,50),(82,41)],'#37a6b2')
    d.polygon([(88,33),(88,47),(84,41)],ICE)
    put(im,'vault')
    for opened in [0,1]:
        im,d=sheet(48,32)
        bevel(d,(1,7,46,31),INK,4)
        bevel(d,(3,7,44,29),SHADE,3)
        bevel(d,(5,10,42,27),DARK,2)
        for x in (7,34):
            d.rectangle((x,13,x+5,27),ORANGE if not opened else SHADE)
            stroke(d,[(x,15),(x,26)],SUN if not opened else STEEL)
        for i in range(3):
            stroke(d,[(17,18+3*i),(30,18+3*i)],INK)
        if opened:
            bevel(d,(1,0,46,12),INK,3)
            bevel(d,(3,1,44,10),SHADE,3)
            d.rectangle((6,3,41,8),DARK)
            stroke(d,[(9,5),(38,5)],'#3093a8')
        else:
            bevel(d,(0,3,47,16),INK,3)
            bevel(d,(2,4,45,14),STEEL,2)
            stroke(d,[(5,4),(42,4)],WHITE)
            for x in (6,34):
                d.rectangle((x,4,x+6,14),SUN)
                d.rectangle((x,10,x+6,14),ORANGE)
            bevel(d,(17,8,30,20),INK,2)
            bevel(d,(19,10,28,18),ORANGE,2)
            disk(d,24,14,3,3,SUN)
            d.rectangle((23,12,25,16),WHITE)
        put(im,'chest_open' if opened else 'chest')


if __name__=='__main__':
    ship()
    beacon(False)
    beacon(True)
    vault()
