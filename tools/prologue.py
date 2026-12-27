"""Layered pixel artwork for the Long Summer radio sequence. No external images."""
from pixels import *


def orbital_sky():
    # Three tilted clouds with gaps of deep space, drawn on a second pixel grid.
    sky, d = sheet(384, 180)
    a, b, c = [noise(384, 180, 200 + s, s) for s in (35, 12, 4)]
    palette = ['#080d24', '#101534', '#1e2050', '#393060', '#693860', '#994563', '#ce6064']
    for y in range(180):
        for x in range(384):
            k = y + x * .37 + sin(x * .023) * 10 + (a[x,y] - 128) * .11
            t = max(0, 1 - abs(k - 134) / 65)
            val = t * (a[x,y] * .016 + b[x,y] * .009 + c[x,y] * .004) + .25
            col = ramp(palette, round(val * 2) / 2)
            d.point((x,y), mix(col, '#163e62', .65 * max(0, 1 - hypot(x-303,y-45) / 92)))
    rng = Random(73109)
    for _ in range(1390):
        x, y = rng.randrange(384), rng.randrange(180)
        d.point((x, y), mix(sky.getpixel((x,y)),rng.choice(['#adeeff','#ffd1a2']),rng.uniform(.12,.72)))
    for x,y,r in [(19,42,2),(71,97,1),(111,66,1),(195,36,2),(231,73,1),(291,40,2),(321,94,2),(361,27,1)]:
        star(d,x,y,r,'#8daace'); d.point((x,y),'#fff6da')
    put(sky,'drift')


def horizon():
    # Limb of the red forest world: dark oceans, warmer continents, thin atmosphere.
    w, h = 480, 296
    globe, d = sheet(w,h)
    broad, coast, fleck = [noise(w,h,714+s,s) for s in (26,9,3)]
    rng = Random(40)
    for x in range(w):
        for y in range(h):
            r = hypot(x-300, y-335)
            depth = 311-r
            if depth < -21:
                continue
            light = max(0,1-abs(x-156)/224)
            if depth < 0:
                glow = (1+depth/21)**2
                d.point((x,y),(255,132,91,round(glow*light*197)))
                continue
            v = int((y * 1.45 + x*.17 + 22*sin(x*.017) + 8*sin(y*.04))) % h
            f = broad[x,v]*.6 + coast[x,v]*.32 + fleck[x,v]*.14
            land = f > 143
            color = ramp(['#913555','#d34f49','#ff914f','#ffbd65'] if land else ['#1d3564','#236383','#39b3ac','#78dcc5'],
                         (int((f-143)/10) if land else int((f-75)/21)))
            if f > 137 and not land: color = '#66c8ba'
            # Wind bands curve along the surface, thinning towards the sunset.
            yy = int(depth*3.4 + sin(x*.051)*8 + sin(x*.03)*10 + x*.31) % h
            cloud = coast[x,yy]*.7 + fleck[x,yy]*.28
            if cloud > 157:
                color = mix(color, '#ffe1b6', .46 if cloud<180 else .87)
            shadow = min(.95,max(0,(depth + (x-220)*.56-20)/137))
            color = mix(color,'#101736',round(shadow*12)/12)
            color = mix(color,'#ff9576',light * max(0,1-depth/41)**2)
            if depth < 6: color = mix(color,'#ffab77' if x<260 else '#60dace',1-depth/7)
            if depth < 1.6: color = '#fff8c1' if x<284 else '#a5fff2'
            if 143<f<150 and shadow>.53 and rng.random()<.113:
                color = rng.choice(['#ab6548','#ffc778','#ff9555'])
            d.point((x,y),color)
    put(globe,'dawn_limb')


def debris():
    # A broken communications arc, suspended cable and cracked antenna vanes.
    im, d = sheet(162,152)
    dark, deep, edge, rim = '#0a1026','#1c2141','#414366','#e68068'
    for r in (57,65):
        for angle in [(2,57),(118,274),(290,325)]:
            for width,col in [(7,dark),(4,deep),(1,edge)]:
                d.arc((80-r,72-r,80+r,72+r),*angle,fill=col,width=width)
    for j in range(36):
        if j in [6,7,8,9,10,11,28,33,34,35]:continue
        x,y=cos(j*pi/18),sin(j*pi/18)
        def p(n):return round(80+x*n),round(72+y*n)
        stroke(d,[p(53),p(65)],dark,2)
        if j%3==0:
            xx,yy=p(59)
            bevel(d,(xx-6,yy-4,xx+5,yy+4),dark)
            stroke(d,[(xx+1,yy-3),(xx+4,yy-3),(xx+4,yy)],rim)
        if j%4==0: d.point(p(56),'#ffab66')
    for end in [(46,23),(23,81),(126,35)]:
        stroke(d,[(80,72),end],dark,4);stroke(d,[(80,71),end],edge)
    for i in range(5):
        x,y=68+i*14,80-i*7
        stroke(d,[(x+4,y),(x+29,y+47)],dark,3)
        if i in (1,2,4):continue
        pts=[(x+3,y+5),(x+26,y+48),(x+40,y+41),(x+17,y-2)]
        d.polygon(pts,'#252853',outline=dark)
        for j in range(4):stroke(d,[(x+6+5*j,y+10+9*j),(x+19+5*j,y+3+9*j)],edge)
    for r,col in [(13,dark),(10,edge),(8,deep),(5,dark),(2,'#ea6758')]:disk(d,80,72,r,r,col)
    stroke(d,[(81,74),(74,114),(73,138),(62,146),(60,150)],dark,2)
    stroke(d,[(89,79),(90,114),(85,128),(88,139)],dark)
    put(im,'broken_array')


def flight_hull():
    # The same hull as the playable lander, with the ramp and legs stowed.
    hull = Image.open(OUT/'lander.png').convert('RGBA')
    d = ImageDraw.Draw(hull)
    d.rectangle((0,72,135,87),(0,0,0,0))
    d.polygon([(31,61),(42,71),(95,71),(107,61),(96,62),(48,60)],INK)
    d.polygon([(36,62),(43,67),(91,68),(99,62)],'#424266')
    for x in range(48,90,6):stroke(d,[(x,63),(x+2,66)],'#747893',2)
    put(hull,'flight_hull')


def cockpit():
    """The comms console seen from behind the navigator's chair."""
    im,d=sheet(320,180)
    dark, edge, trim, glow = '#090e20','#283453','#526183','#71f4de'
    for mirror in [False, True]:
        side, p=sheet(320,180)
        p.polygon([(0,0),(65,0),(43,19),(29,79),(45,117),(108,142),(103,179),(0,179)],dark)
        for col,w in [(edge,11),(trim,6),(dark,4)]:
            stroke(p,[(53,0),(35,18),(21,80),(43,124)],col,w)
        stroke(p,[(63,1),(42,20),(30,79),(47,116)],'#986374')
        for j in range(3):
            bevel(p,(3,24+j*15,18,36+j*15),edge)
            p.rectangle((6,27+j*15,14,31+j*15),['#a74554','#6c4157','#eba059'][j])
        p.polygon([(0,112),(19,92),(71,102),(104,127),(131,139),(131,179),(0,179)],dark)
        stroke(p,[(0,112),(19,92),(71,102),(104,127)],trim,2)
        for j in range(10):
            x=21+j*5
            p.rectangle((x,96+j,x+2,97+j),glow if j<6 else edge)
        for j in range(3):
            bevel(p,(15+j*21,111+j*3,32+j*21,134+j*3),edge)
            bevel(p,(16+j*21,112+j*3,31+j*21,133+j*3),dark)
            for k in range(6):
                x=18+j*21
                y=114+j*3+k*3
                p.rectangle((x,y,x+3+k,y),glow if k==j else trim)
        im.alpha_composite(side.transpose(Image.Transpose.FLIP_LEFT_RIGHT) if mirror else side)
    d.polygon([(0,0),(319,0),(319,7),(235,9),(223,16),(112,16),(98,9),(0,7)],dark)
    stroke(d,[(102,8),(112,14),(221,14),(233,8)],edge,2)
    d.polygon([(0,138),(113,111),(206,111),(319,141),(319,179),(0,179)],dark)
    for box,col in [((99,117,220,167),edge),((101,119,218,165),dark)]:
        bevel(d,box,col,4)
    # The receiver's top left in the 640 px viewport is (250, 48).
    for box,col in [((117,20,198,119),dark),((119,21,196,117),trim),
                    ((120,22,195,116),edge),((123,23,192,114),dark),((125,24,190,111),'#103048')]:
        bevel(d,box,col,3)
    for i in range(6):
        d.rectangle((121,32+i*5,122,34+i*5),glow if i<3 else trim)
    for x in [121,193]:
        for y in [25,112]:
            disk(d,x,y,1,1,dark)
    # Pilot's silhouette, earpiece, neck seal, sunlit visor.
    d.polygon([(20,163),(27,127),(49,114),(56,108),(100,105),(115,112),(131,137),(133,165)],dark)
    for x,y,rx,ry,c in [(81,81,38,36,dark),(82,80,36,34,trim),(82,81,35,34,edge),
                       (79,83,34,33,'#10152e'),(103,81,19,27,dark),(105,81,16,24,'#15536b'),
                       (102,85,17,24,'#192846'),(80,83,28,31,'#181c3a')]:
        disk(d,x,y,rx,ry,c)
    stroke(d,[(60,53),(69,48),(90,48),(99,51),(107,58)],'#ffc78a',2)
    stroke(d,[(110,57),(117,66),(119,75)],glow)
    stroke(d,[(115,90),(108,99),(106,109),(85,116)],'#3ea3aa',2)
    for box,col in [((47,70,85,94),dark),((49,71,84,92),edge),((52,74,80,89),dark)]:
        bevel(d,box,col,4)
    for i in range(4):
        d.rectangle((55+i*5,78,56+i*5,84),trim)
    for r,col in [(14,dark),(12,trim),(11,edge),(8,dark),(5,'#8c494b'),(3,'#ffab60')]:
        disk(d,89,83,r,r,col)
    stroke(d,[(94,90),(111,98),(122,98)],dark,3)
    d.rectangle((119,97,122,98),glow)
    stroke(d,[(47,108),(68,117),(96,117),(108,110)],trim,3)
    stroke(d,[(64,119),(96,119),(109,113)],edge,2)
    stroke(d,[(86,135),(106,122),(115,122),(130,137)],'#db714d',4)
    bevel(d,(17,121,80,166),dark,6)
    stroke(d,[(19,125),(25,121),(74,121),(80,128),(80,149)],edge,3)
    put(im,'receiver')


def portrait():
    """Lin's signal. Open/closed mouth, blink, and a smile on the last line."""
    frames=[]
    for pose in range(4):
        im,d=sheet(66,88,'#1b425b')
        hair, deep, strand = '#1e1d3a','#0f1630','#643351'
        skin, half, lit = '#ea956f','#be6061','#ffca8e'
        shine, suit = '#a4ffec','#78849e'
        for j in range(6):
            x=j*13-5
            d.rectangle((x,0,x+8,65),'#21566a')
            d.rectangle((x,35,x+6,51),'#3e9291')
        d.rectangle((0,55,65,76),'#112545')
        for x,y in [(26,24),(40,22),(20,32),(42,35),(50,26),(56,32),(53,43),(50,53)]:
            disk(d,x,y,11,13,deep)
            disk(d,x,y-1,10,11,hair)
        disk(d,48,15,12,12,deep)
        disk(d,48,14,10,10,hair)
        stroke(d,[(43,7),(47,5),(53,6),(56,10)],strand,2)
        stroke(d,[(40,7),(49,12),(52,18)],'#ca584c',3)
        stroke(d,[(44,8),(49,11)],lit)
        d.polygon([(6,87),(7,71),(22,62),(25,54),(42,50),(44,60),(59,68),(65,80),(65,87)],deep)
        d.polygon([(23,61),(24,50),(40,44),(42,61),(30,72)],'#813c51')
        d.polygon([(28,60),(39,51),(39,60),(32,67),(28,66)],half)
        d.polygon([(14,26),(22,15),(40,15),(48,30),(44,46),(36,55),(27,59),(21,58),(14,50),(12,40)],half)
        d.polygon([(15,27),(22,19),(34,15),(42,32),(38,48),(31,55),(24,57),(19,54),(14,47),(13,40)],skin)
        d.polygon([(16,26),(22,22),(19,31),(15,34),(14,41),(12,36)],lit)
        d.polygon([(22,37),(19,44),(23,44)],lit)
        stroke(d,[(20,45),(23,45),(24,44)],'#913d49')
        disk(d,45,39,4,6,skin);disk(d,46,39,2,4,half)
        for x in (17,32):
            stroke(d,[(x-4,31),(x-1,29),(x+3,30)],hair,2)
            if pose==2:
                stroke(d,[(x-3,36),(x,37),(x+3,36)],deep)
            else:
                d.rectangle((x-3,35,x+3,37),'#ffe9c1')
                d.rectangle((x-2,34,x,38),deep)
                d.point((x-1,35),shine)
                stroke(d,[(x-3,35),(x-1,34),(x+2,34),(x+4,35)],deep)
            stroke(d,[(x+1,41),(x+4,40)],'#dc7365')
        for p in [(30,41),(34,42),(17,41),(15,42),(32,40)]:
            d.point(p,'#b45756')
        stroke(d,[(21,49),(26,49),(29,48 if pose==3 else 49)],'#8c3549')
        if pose==1:
            d.rectangle((22,49,27,51),'#712842');d.line((23,49,26,49),'#fff2d5')
        if pose==3:
            stroke(d,[(21,49),(23,50),(27,50),(30,47)],'#9d3d54')
            d.line((23,49,27,49),'#fff4cf')
        # Asymmetrical fringe, stray curls and radio headset.
        d.polygon([(8,32),(10,19),(16,11),(28,6),(38,7),(47,14),(52,31),(45,36),(41,42),
                   (41,30),(34,23),(31,15),(26,23),(20,27),(23,21),(13,29),(12,36)],hair)
        stroke(d,[(8,28),(11,18),(17,10),(27,6),(34,6)],'#eb8269',2)
        stroke(d,[(14,20),(18,15),(25,12),(20,18)],strand,2)
        stroke(d,[(35,16),(40,24),(46,28)],strand,2)
        stroke(d,[(39,13),(47,19),(50,28),(50,34)],suit,2)
        stroke(d,[(44,21),(38,22)],shine)
        stroke(d,[(45,23),(40,24)],shine)
        for radius,col in [(8,deep),(7,suit),(6,hair),(4,'#236579'),(2,shine)]:
            disk(d,50,38,radius,radius,col)
        stroke(d,[(49,44),(45,50),(35,52)],deep,2);d.line((34,51,36,51),shine)
        d.polygon([(0,88),(4,72),(17,65),(23,61),(28,73),(31,74),(42,60),(61,70),(65,76),(65,88)],suit)
        d.polygon([(0,88),(4,73),(17,65),(21,61),(26,73),(27,88)],'#e5ebe0')
        d.polygon([(31,76),(44,62),(59,70),(46,71),(41,88),(33,88)],'#c0d3d5')
        stroke(d,[(20,62),(26,75),(31,76),(47,61)],'#283456',3)
        d.rectangle((43,74,56,83),deep);d.rectangle((45,76,54,81),'#47b4b7')
        d.polygon([(49,76),(53,78),(49,81),(46,78)],shine)
        d.line((10,70,6,87),'#f68147',3)
        frames.append(im)
    put(strip(frames),'medic')


if __name__=='__main__':
    orbital_sky(); horizon(); debris(); flight_hull(); cockpit(); portrait()
