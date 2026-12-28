"""Original native-pixel cutaway, furniture, trading posts and crew for Tidewake."""
from pixels import sheet, strip, put, bevel, disk, stroke, star, mix, Random, sin, cos

INK = '#0c1022'
IRON = '#333c56'
RIM = '#70809b'
GOLD = '#ffb35e'
CREAM = '#ffefa9'
MINT = '#65f4da'
TEAL = '#238897'
WOOD = '#b65938'
RUBY = '#ea5446'
PALE = '#cbdfde'


def panel(d, box, face, edge=RIM, n=2):
    x,y,u,v = box
    bevel(d,box,INK,n)
    bevel(d,(x+1,y+1,u-1,v-2),edge,max(0,n-1))
    bevel(d,(x+2,y+3,u-2,v-3),face,max(0,n-1))


def tube(d,x,y,u,v,c):
    d.rectangle((x,y,u,v),INK)
    d.rectangle((x+1,y+1,u-1,v-1),c)
    d.line((x+2,y+1,u-2,y+1),mix(c,'white',.33))


def leaf(d,x,y,length,dx,color):
    u,v=x+dx,y-length
    mx,my=(2*x+3*u)//5,(2*y+3*v)//5
    d.polygon([(x,y),(mx-4,my+2),(u,v),(mx+4,my-2)],color)
    d.line((x,y,u,v),mix(color,'#fff9ae',.33))


def fronds(d,x,y,h,c='#50bd82'):
    for i,dx in enumerate([-16,15,-10,7,0,-5,9]):
        leaf(d,x,y,h-[10,8,2,1,0,7,13][i],dx,mix('#164152',c,.3+i*.11))


def hull(variant):
    # A rail above and below a panoramic observation window. Middle is transparent.
    im,d = sheet(72,300)
    rng = Random(1701+variant)
    d.rectangle((0,27,71,76),INK)
    for y,c in [(30,IRON),(35,'#935043'),(42,'#57607a'),(51,'#ba6945')]:
        tube(d,-2,y,74,y+5,c)
        x = rng.randrange(6,60)
        tube(d,x,y-1,x+6,y+6,'#39455d')
    panel(d,(-3,56,75,77),'#384362','#6e798e',1)
    for j in range(7):
        d.line((3+j*4,61,5+j*4,65),'#182136',2)
    for j in range(3):
        d.rectangle((36+j*7,62,38+j*7,63),[TEAL,MINT,'#c97947'][j])
    d.rectangle((0,71,71,77),INK)
    d.rectangle((0,72,71,73),'#765042')
    d.line((0,77,71,77),'#a56244')
    if variant%2==0:
        bevel(d,(6,65,66,80),INK,4)
        bevel(d,(9,68,63,78),'#834638',3)
        d.rectangle((13,74,59,78),GOLD)
        d.rectangle((15,76,57,78),CREAM)
    if variant in (1,3):
        for k in range(2):
            stroke(d,[(x,71+int((10+k*4)*sin(x*3.14159/72))) for x in range(0,73,2)],INK,2)
        for x in range(8,71,15):
            y=73+int(14*sin(x*3.14159/72))
            disk(d,x,y,2,3,'#cc6646')
            d.rectangle((x-1,y,x+1,y+2),CREAM)
    d.rectangle((0,195,71,254),INK)
    for y in range(198,250,9):
        d.rectangle((0,y,71,y+7),mix('#58344a','#352438',(y-198)/55))
        d.line((0,y,71,y),'#884740')
        for k in range(3):
            x=rng.randrange(0,62)
            d.line((x,y+4,x+6,y+4),'#482438')
    for y,c in [(190,'#364866'),(195,'#76404a'),(245,'#323453')]:
        tube(d,-3,y,76,y+5,c)
    if variant%2==0:
        for x,dx in [(0,0),(8,-4)]:
            stroke(d,[(x+12,75),(x,99),(x,172),(x+13,195)],INK,5)
        stroke(d,[(15,77),(4,97),(4,171),(15,192)],'#4d526c',4)
        stroke(d,[(18,77),(7,98),(7,170),(18,191)],'#98654c',1)
        panel(d,(-2,100,7,123),'#373f55')
        d.rectangle((0,105,2,117),GOLD)
        panel(d,(0,162,10,211),IRON)
        d.rectangle((3,169,5,180),TEAL)
        d.rectangle((3,170,5,176),MINT)
    if variant==2:
        for i in range(6):
            x = 66-i*5
            for y in range(79,80+rng.randrange(15,47),5):
                d.line((x,y,x+1,y+5),'#266451')
                disk(d,x+(-2 if y%2 else 2),y+2,3,2,rng.choice(['#3aaa79','#256861','#77d594']))
    d.rectangle((0,254,71,299),INK)
    for i in range(3):
        x=i*24
        d.rectangle((x,254,x+22,260),'#b06944')
        d.line((x,254,x+22,254),'#ffd68a')
        d.line((x,258,x+22,258),'#743d38')
    d.rectangle((0,262,71,266),'#65414a')
    tube(d,-1,267,73,272,IRON)
    for x in [0,36]:
        panel(d,(x,273,x+35,293),'#1f293e','#404962')
        if x==0:
            for k in range(6):
                d.line((x+7+k*4,279,x+5+k*4,286),INK,2)
        else:
            d.rectangle((x+6,279,x+27,282),INK)
            d.rectangle((x+8,280,x+16,281),TEAL)
            d.rectangle((x+20,280,x+21,281),MINT)
    return im


def furniture(i):
    im,d=sheet(72,96)
    if i==1:
        # Nav console, radar screen and angled keyboards.
        panel(d,(15,33,56,70),'#183d50',PALE,5)
        for r in (6,12):
            d.ellipse((35-r,51-r,35+r,51+r),outline='#2a817c')
        d.line((21,51,50,51),TEAL)
        d.line((35,38,35,63),TEAL)
        d.line((35,51,45,42),MINT)
        for x,y in [(28,47),(39,56),(44,43)]:
            disk(d,x,y,1,1,CREAM)
        panel(d,(12,72,59,95),IRON)
        panel(d,(6,67,65,81),'#25354f',PALE)
        for j in range(9):
            d.rectangle((12+j*5,72,14+j*5,75),[MINT,GOLD,RUBY,TEAL][j%4])
        d.rectangle((23,85,48,87),INK)
        d.rectangle((25,85,42,85),MINT)
    elif i==2:
        for j in range(3):
            y=43+j*17
            panel(d,(9,y,62,y+18),'#805049' if j<2 else IRON,'#ed9e59',3)
            d.rectangle((17,y+5,53,y+13),'#452c3c')
            d.rectangle((26,y+5,45,y+8),GOLD)
            d.rectangle((54,y+6,57,y+9),MINT)
        for x in [12,55]:
            d.rectangle((x,44,x+3,93),IRON)
            d.line((x,44,x,91),RIM)
        panel(d,(14,31,36,43),'#b35a43',GOLD)
        d.rectangle((21,34,27,37),CREAM)
    elif i==3:
        panel(d,(11,45,60,77),'#212141',GOLD,3)
        for x,y in [(20,57),(32,54),(41,61),(52,53)]:
            star(d,x,y,2,CREAM)
        d.polygon([(14,67),(23,63),(42,71),(58,65),(58,74),(14,74)],INK)
        for x in [14,49]:
            tube(d,x,78,x+6,95,WOOD)
        tube(d,5,74,66,81,WOOD)
        panel(d,(25,79,45,91),'#8e4941',GOLD)
        d.line((32,85,38,85),CREAM)
        disk(d,57,71,5,3,CREAM)
        d.rectangle((53,69,60,73),'#f1aa65')
    elif i in (4,5):
        panel(d,(6,9,65,95),'#29394e',PALE if i==4 else '#8d6270',9)
        panel(d,(12,15,59,93),'#496078' if i==4 else '#624355',INK,7)
        d.line((35,16,35,92),INK,2)
        for x in [17,44]:
            panel(d,(x,26,x+10,57),'#185069' if i==4 else IRON,INK)
            d.line((x+4,30,x+4,49),MINT if i==4 else GOLD,2)
        tube(d,22,8,48,14,MINT if i==4 else GOLD)
        if i==4:
            for dx in [-7,0,7]:
                stroke(d,[(30+dx,65),(36+dx,70),(30+dx,75)],CREAM,2)
        else:
            for x in range(15,53,9):
                d.line((x,72,x+6,65),GOLD,4)
            panel(d,(24,48,47,63),INK,RIM)
            d.line((36,51,36,59),MINT,2)
            d.line((32,55,40,55),MINT,2)
        tube(d,10,89,61,95,IRON)
    elif i==6:
        fronds(d,36,72,39)
        fronds(d,30,71,24,'#99d84f')
        for x,y in [(20,49),(35,41),(45,54)]:
            disk(d,x,y,3,3,RUBY)
            d.point((x-1,y-1),CREAM)
        panel(d,(22,73,50,95),'#af513b','#ed9856',4)
        tube(d,18,69,54,77,'#e67746')
        d.rectangle((26,83,46,85),GOLD)
    elif i==7:
        for x in (7,56):
            tube(d,x,85,x+6,95,WOOD)
        for x in (7,35):
            panel(d,(x,56,x+29,82),'#b04345','#ff9656',5)
            d.rectangle((x+5,62,x+24,72),'#dc5542')
        panel(d,(5,73,66,90),'#9c3c46','#e87542',4)
        for x in (2,57):
            panel(d,(x,65,x+12,89),'#e85b44','#ffab58',4)
        panel(d,(14,62,29,75),'#27a099',MINT,3)
        tube(d,34,71,51,88,'#266a7b')
        for x in [37,41,48]:
            d.line((x,74,x,88),MINT)
    elif i==8:
        panel(d,(8,39,64,79),'#25364e',RIM)
        for x in range(12,62,5):
            for y in range(44,67,5):
                d.point((x,y),RIM)
        for x,c in [(16,GOLD),(26,PALE),(36,RUBY)]:
            d.rectangle((x,48,x+3,62),c)
            d.line((x-2,48,x+6,48),RIM,3)
        panel(d,(45,53,61,68),TEAL,MINT)
        for x in (8,49):
            panel(d,(x,74,x+14,95),IRON)
        tube(d,2,67,69,76,WOOD)
        panel(d,(23,77,48,88),IRON)
        d.line((28,80,42,80),GOLD,2)
    elif i==9:
        panel(d,(14,16,57,95),'#23465d',PALE,9)
        panel(d,(20,26,51,81),'#21707b',MINT,7)
        d.rectangle((25,34,32,67),'#43a6a4')
        d.rectangle((31,38,40,60),CREAM)
        d.rectangle((25,45,46,53),CREAM)
        panel(d,(40,63,62,82),IRON,PALE)
        stroke(d,[(43,73),(47,73),(49,67),(52,76),(54,71),(59,71)],MINT)
        tube(d,9,88,63,95,RIM)
    elif i==10:
        panel(d,(6,26,65,92),'#1a4850',MINT,7)
        for x in [11,57]:
            d.line((x,34,x,76),TEAL,2)
        for x in range(16,56,13):
            d.line((x,34,x+6,34),CREAM,2)
        panel(d,(3,74,68,95),IRON,PALE)
        tube(d,9,78,61,84,TEAL)
    elif i==11:
        panel(d,(4,33,67,93),'#2d2440',GOLD,5)
        for y in [57,80]:
            tube(d,9,y,62,y+4,WOOD)
        for x in [18,36,54]:
            disk(d,x,39,2,1,CREAM)
        tube(d,3,89,68,95,WOOD)
    elif i==12:
        tube(d,32,46,39,95,WOOD)
        tube(d,23,90,48,95,GOLD)
        d.polygon([(26,33),(45,33),(55,56),(16,56)],'#d67745')
        d.polygon([(29,34),(42,34),(48,55),(23,55)],GOLD)
        d.line((17,56,54,56),CREAM,3)
        d.line((47,58,47,70),WOOD)
        disk(d,47,71,2,2,CREAM)
    elif i==13:
        panel(d,(12,26,59,95),'#462a37',WOOD)
        rng=Random(148)
        for y in [47,67,87]:
            for x in range(17,54,5):
                h=rng.randrange(7,17)
                d.rectangle((x,y-h,x+3,y),rng.choice([TEAL,WOOD,RUBY,GOLD,RIM]))
                d.line((x,y-3,x+3,y-3),CREAM)
            tube(d,11,y,60,y+4,WOOD)
    elif i==14:
        panel(d,(16,76,55,95),IRON,PALE,5)
        tube(d,24,74,47,80,MINT)
        d.line((29,88,42,88),GOLD,2)
    return im


if __name__=='__main__':
    put(strip([hull(i) for i in range(4)]),'cabin_hull')
    put(strip([furniture(i) for i in range(15)]),'furnishings')


PALETTES = [
    ('#d45548','#ffa847','#99da61'), ('#438ac0','#acebff','#dbc0fc'),
    ('#137e91','#69f3c8','#ff92b1'), ('#b15938','#ffbc55','#82edff'),
    ('#7852ae','#e88edb','#fff5ae')]


def resident(i,frame):
    im,d=sheet(40,48)
    a,b,c=PALETTES[i]
    bob=[0,1,0,0][frame]
    for x in [13,22]:
        panel(d,(x,36,x+6,47),INK,a,1)
        d.line((x+1,45,x+5,45),b)
    d.polygon([(13,19),(26,19),(31,41),(10,41)],INK)
    bevel(d,(12,23+bob,28,39),a,3)
    d.rectangle((19,26,21,37),b)
    for x in [10,26]:
        panel(d,(x,25+bob,x+5,36+bob),a,b,1)
    d.line((14,34,26,34),INK,2)
    d.rectangle((20,33,23,35),c)
    # Each species has its own silhouette, face and headdress.
    if i==0:
        for x,dx,h in [(15,-11,12),(15,-3,18),(21,6,20),(24,11,10)]:
            leaf(d,x,21+bob,h,dx,a)
        disk(d,18,17+bob,12,9,INK)
        disk(d,18,16+bob,11,8,a)
        leaf(d,20,10+bob,9,9,c)
    elif i==1:
        for x,dx in [(11,-5),(26,5)]:
            stroke(d,[(x,20+bob),(x+dx,9+bob),(x+dx,2+bob)],b,3)
            disk(d,x+dx,3+bob,2,2,c)
        d.polygon([(6,17+bob),(21,4+bob),(32,15+bob),(28,26+bob),(11,27+bob)],a)
        stroke(d,[(10,14+bob),(21,5+bob),(30,14+bob)],b,2)
    elif i==2:
        for dx in [-1,1]:
            for y in [9,14,19]:
                leaf(d,20+dx*8,19+bob,22-y,dx*10,c)
        disk(d,20,17+bob,11,11,INK)
        disk(d,20,17+bob,10,10,a)
        disk(d,20,13+bob,8,6,b)
        disk(d,23,11+bob,2,1,'#effff6')
    elif i==3:
        panel(d,(6,7+bob,32,26+bob),a,b,5)
        tube(d,5,12+bob,34,16+bob,b)
        panel(d,(9,4+bob,16,13+bob),IRON,RIM,1)
        d.rectangle((11,7+bob,14,10+bob),c)
        disk(d,8,20+bob,4,5,IRON)
        disk(d,8,20+bob,2,3,b)
    else:
        for x in [11,20,29]:
            d.polygon([(x-5,15+bob),(x,2+bob),(x+5,15+bob)],b)
        d.polygon([(3,25+bob),(20,7+bob),(35,23+bob),(27,27+bob),(11,27+bob)],a)
        star(d,20,4+bob,2,c)
    bevel(d,(13,15+bob,30,24+bob),INK,3)
    for x in [19,26]:
        d.rectangle((x,19+bob,x+1,(19 if frame==3 else 21)+bob),c)
    stroke(d,[(12,24+bob),(20,27+bob),(29,24+bob)],b,2)
    return im


def post(i):
    im,d=sheet(78,77)
    a,b,c=PALETTES[i]
    for x in [10,61]:
        tube(d,x,22,x+5,76,IRON)
        tube(d,x-2,70,x+7,76,a)
    if i==0:
        for x in [17,39,60]:
            leaf(d,x,28,26,11,a)
            leaf(d,x,28,18,-13,b)
    elif i==1:
        for x in (10,29,48,67):
            d.polygon([(x-8,25),(x,3+abs(x-35)//3),(x+9,25)],b)
            d.line((x,16,x,24),a,3)
    elif i==2:
        disk(d,38,28,31,24,a)
        disk(d,39,26,26,19,b)
        disk(d,39,27,22,17,TEAL)
        disk(d,51,14,6,2,c)
    elif i==3:
        for x in [8,55]:
            panel(d,(x,2,x+12,28),a,b)
            for y in [9,15]:
                d.line((x,y,x+12,y),IRON,3)
    else:
        d.polygon([(4,26),(36,4),(73,26)],a)
        stroke(d,[(8,23),(36,4),(68,23)],b,2)
        star(d,37,7,4,c)
    panel(d,(2,21,75,32),a,b,4)
    for x in range(6,72,9):
        d.rectangle((x,29,x+4,34),b if x%2 else a)
    for x in (14,60):
        d.line((x,34,x,41),INK)
        disk(d,x,42,3,4,c)
    panel(d,(1,56,22,76),IRON,a)
    tube(d,4,61,19,65,b)
    return im


if __name__=='__main__':
    put(strip([resident(i,f) for i in range(5) for f in range(4)]),'residents')
    put(strip([post(i) for i in range(5)]),'outposts')


def district(i):
    """Street at dusk, two buildings and a common landing gangway."""
    im,d=sheet(640,300)
    rng=Random(86+i)
    a,b,c=PALETTES[i]
    for y in range(300):
        d.line((0,y,639,y),mix('#0b1437',a,(y/260)**1.5))
    for j in range(148):
        x,y=rng.randrange(640),rng.randrange(170)
        if j%16:
            d.point((x,y),mix(a,'#e1e0ff',.8))
        else:
            star(d,x,y,1,CREAM)
    for r in range(48,27,-1):
        disk(d,254,83,r,r,mix(mix(a,INK,.45),b,(48-r)/23))
    disk(d,254,83,27,27,CREAM)
    for k in range(3):
        for x in range(-10,655,22):
            y=155+k*26+rng.randrange(-38,17)
            dark=mix(a,INK,.55+k*.18)
            d.rectangle((x,y,x+23,270),dark)
            if i==0:
                disk(d,x,y,22,16,dark)
            if i in (1,4):
                d.polygon([(x-3,y+3),(x+12,y-32),(x+27,y+3)],dark)
            if i==2:
                disk(d,x+11,y,12,12,dark)
            if i==3:
                d.rectangle((x+7,y-22,x+12,y),dark)
            for row in range(3):
                for col in range(3):
                    if rng.random()<.4:
                        d.rectangle((x+3+col*6,y+7+row*9,x+5+col*6,y+10+row*9),mix(dark,b,.65))
    for x in range(0,640,40):
        tube(d,x,211,x+6,254,IRON)
    tube(d,-3,209,642,215,RIM)
    for x in range(0,640,32):
        panel(d,(x,254,x+32,269),mix(a,IRON,.66),b)
        d.rectangle((x+3,270,x+30,299),INK)
        for j in range(3):
            d.line((x+7,274+j*6,x+25,274+j*6),IRON,2)
    for k,x in enumerate([343,513]):
        y=124-k*15
        fill=mix(a,INK,.48)
        if i==0:
            for ox in [-38,34]:
                tube(d,x+ox-8,y-22,x+ox+10,254,WOOD)
            for dx in range(-60,70,13):
                h=y-36+round(dx*dx*.008)
                disk(d,x+dx,h,22,26,fill)
                disk(d,x+dx,h-8,22,22,a)
                disk(d,x+dx,h-14,20,13,mix(a,b,.42))
            for _ in range(34):
                dx=rng.randint(-68,68)
                disk(d,x+dx,y-43+round(dx*dx*.008)+rng.randrange(-19,12),3,2,b)
        if i==1:
            for dx in [-42,-21,0,21,42]:
                h=y-68+abs(dx)
                d.polygon([(x+dx-18,y+26),(x+dx,h),(x+dx+18,y+26)],b)
                d.polygon([(x+dx-9,y+22),(x+dx,h+6),(x+dx+15,y+22)],a)
            for xx in [-44,44]:
                tube(d,x+xx-3,116,x+xx+3,184,c)
        if i==2:
            for radius,col in [(70,INK),(67,b),(62,a),(55,fill)]:
                disk(d,x,y+32,radius,radius,col)
            disk(d,x+24,y-7,14,6,'#7efdf7')
            for s in [-1,1]:
                stroke(d,[(x+s*47,y+20),(x+s*64,y-14),(x+s*61,y-31)],c,5)
                disk(d,x+s*61,y-32,5,7,b)
        if i==3:
            for dx in [-48,27]:
                tube(d,x+dx,y-54,x+dx+20,247,a)
                for z in [0,11,27]:
                    tube(d,x+dx-4,y-54+z,x+dx+24,y-48+z,IRON)
            panel(d,(x-62,y-19,x+62,205),IRON,RIM,6)
            for dx in [-36,32]:
                for radius,col in [(23,INK),(21,b),(16,a),(12,IRON),(5,c)]:
                    disk(d,x+dx,y+10,radius,radius,col)
        if i==4:
            for dy in [0,25,50]:
                dx=42+dy//2
                d.polygon([(x-dx-5,y-19+dy),(x,y-54+dy),(x+dx+5,y-19+dy)],a)
                stroke(d,[(x-dx-6,y-27+dy),(x-dx,y-18+dy),(x,y-30+dy),(x+dx,y-18+dy),(x+dx+6,y-27+dy)],b,4)
                d.line((x-dx+3,y-15+dy,x+dx-3,y-15+dy),INK,5)
            star(d,x,y-60,7,c)
        panel(d,(x-60,y+31,x+60,254),fill,a,7)
        tube(d,x-65,y+31,x+65,y+40,b)
        panel(d,(x-18,179,x+18,254),INK,b,6)
        d.rectangle((x-13,189,x+13,250),mix(a,INK,.33))
        for dx in [-39,39]:
            panel(d,(x+dx-12,178,x+dx+12,211),CREAM,b,4)
            d.line((x+dx,179,x+dx,210),fill,3)
            d.line((x+dx-10,193,x+dx+10,193),fill,3)
            tube(d,x+dx-16,211,x+dx+16,217,IRON)
            for j in range(3):
                d.line((x+dx-12,228+j*5,x+dx+12,228+j*5),a,2)
        for z in range(3):
            tube(d,x-19-z*5,239+z*5,x+19+z*5,244+z*5,IRON)
    for x in [91,262,427,603]:
        tube(d,x,134,x+4,254,IRON)
        for y in [133,198]:
            tube(d,x-4,y,x+8,y+6,b)
    for start,end in [(93,264),(264,429),(429,605)]:
        line=[(x,133+int(15*sin((x-start)*3.14159/(end-start)))) for x in range(start,end,2)]
        stroke(d,line,INK,2)
        for x,y in line[4::13]:
            disk(d,x,y+5,3,5,b)
            d.line((x,y+3,x,y+7),CREAM,3)
    panel(d,(25,158,87,254),IRON,PALE,9)
    panel(d,(34,167,78,254),INK,RIM,7)
    for dx in [0,9]:
        stroke(d,[(58+dx,195),(48+dx,206),(58+dx,217)],MINT,3)
    return im


if __name__=='__main__':
    put(strip([district(i) for i in range(5)]),'districts')
