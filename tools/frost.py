"""Pixel scenery, celestial bodies and instrument housing for Glass Orbit."""
from pixels import (sheet, stroke, disk, star, put, bevel, mix, ramp, noise,
                    sin, cos, hypot, sqrt, Random, INK)

rng = Random(4153)
sky, d = sheet(640, 360)
for y in range(360):
    colour = ramp(["#090f33","#203772","#45659e","#65c1cd","#ffd6bb","#b6c5eb"],
                  min(5,y/43))
    stroke(d,[(0,y),(639,y)],colour)
for x in range(640):
    edge = int(82+24*sin(x*.018)+8*cos(x*.044)+22*sin(x*.009))
    strength = .49+.18*sin(x*.19)+.11*rng.random()
    for y in range(max(0,edge-76),edge+10):
        k = (edge-y)/76
        sky.putpixel((x,y),mix(sky.getpixel((x,y)),"#68ffe0",
                               strength*max(0,1-abs(k))*min(1,(k+.14)*8))+(255,))
for i in range(340):
    x,y = rng.randrange(640),rng.randrange(145)
    col = mix(sky.getpixel((x,y)), "#fffce4",rng.uniform(.28,.96))
    star(d,x,y,rng.choice([1,2,3]) if i%16==1 else 0,col)
put(sky,"polar_sky")


def globe(ice):
    im, d = sheet(324,196)
    field = noise(330,205,412,7)
    for fore in (False,True):
        if ice:
            for j in range(196):
                for i in range(324):
                    x,y = i-162,j-98
                    v = y*.946+x*.324
                    rad = hypot(x*.946-y*.324, v*4.9)
                    if (v>0) != fore or not 99<rad<161 or 128<rad<134 or 149<rad<154:
                        continue
                    c = ramp(["#aa668b","#fa9977","#ffd591","#fffbd3"],
                             1.45+1.05*sin(int(rad)*2)+.43*cos(rad*.28))
                    if x>50 and v<0:
                        c = mix(c,"#442c64",.68)
                    im.putpixel((i,j),c+(255 if rad<149 else 155,))
        if fore:
            break
        for j in range(196):
            for i in range(324):
                x,y = (i-162)/78,(j-98)/78
                rr = x*x+y*y
                if rr>1.07:
                    continue
                z = sqrt(max(0,1-rr))
                grain = field[i,j]/255
                v = int((y*.946+x*.324+.28*z)*58 + 6*grain)
                if ice:
                    a = 1.5+sin(v*.32)*.77+sin(v*.86)*.24+cos(v*.125)*.48
                    c = ramp(["#b74468","#ee665a","#ff9869","#ffcb89"],a)
                    if (x+.38)**2*8+(y-.04)**2*130<.31:
                        c = "#ffedbb"
                    shadow,rim = "#352352","#fff0af"
                else:
                    c = ramp(["#156c9b","#32baca","#69dda8","#efd276","#fc8456"],grain*4)
                    if grain+sin(v*.28)*.18>.79:
                        c="#e2fff9"
                    shadow,rim = "#26316a","#baefff"
                light = max(0,-.7*x-.64*y+.23*z)
                c = mix(shadow,c,round(min(1,.21+light*1.66)*13)/13)
                if rr>.87:
                    c = mix(c,rim,(rr-.87)*5.5*(.32+light*.77))
                im.putpixel((i,j),c+(255 if rr<=1 else int(160*(1.07-rr)/.07),))
    put(im,"saturn" if ice else "estuary")


globe(True)
globe(False)
for layer in range(3):
    im,d = sheet(768,360)
    dark,face,lit,snow = [
        ("#657db4","#87a9cf","#a8dbea","#ffe3d6"),
        ("#45538c","#577bad","#7cc9d4","#cbffff"),
        ("#212a5b","#313f78","#407ca2","#83e6f3")][layer]
    base = 197+layer*18
    for x in range(0,768,2):
        h = int(15*sin(x*.038)+9*sin(x*.071))
        d.rectangle((x,base-h,x+1,360),dark)
    for n in range(35+15*layer):
        seed = rng.randint(0,767)
        height = rng.randint(17,105-layer*14)
        w = rng.randint(12,46-layer*7)
        lean = rng.randint(-12,20)
        for off in [-768,0,768]:
            x,y = seed+off,base+16
            peak = (x+lean,y-height)
            a,b = (x-w,y),(x+w,y)
            d.polygon([a,peak,(peak[0]+w//3,peak[1]+9),b],dark)
            d.polygon([a,peak,(x-w//4,y)],face)
            d.polygon([a,peak,(x-w//2,y-9)],lit)
            d.polygon([peak,(peak[0]+w//3,peak[1]+9),(x+1,y-14)],face)
            stroke(d,[a,peak,(peak[0]+w//3,peak[1]+9)],snow)
    put(im,"ice_range%d"%layer)


def prism(d,x,y,w,h,tilt):
    cap = (x+tilt,y-h)
    l,r = (x+tilt-w,y-h+2*w),(x+tilt+w,y-h+w)
    b = (x,y-h+3*w)
    d.polygon([(x-w,y),l,cap,r,(x+w,y)],"#22377b",INK)
    d.polygon([(x-w+1,y-1),l,b,(x,y-1)],"#3696c3")
    d.polygon([l,cap,r,b],"#83ffed")
    stroke(d,[(x-w+1,y-3),l,cap],"#effffe")
    stroke(d,[b,(x,y-2)],"#62e9ff")
    stroke(d,[r,(x+w,y-2)],"#9378dd")


im,d = sheet(96,112)
for i in range(19):
    x=rng.randrange(-30,30)
    prism(d,48+x,111,rng.randint(3,9),rng.randint(38,105)-abs(x),x//3)
put(im,"geode")
im,d = sheet(82,96)
for sign in (-1,1):
    x = 41+sign*19
    bevel(d,(x-7,13,x+7,78),INK,5)
    bevel(d,(x-5,15,x+5,73),"#456298",4)
    d.rectangle((x-2,23,x+2,61),"#16203b")
    for y in range(26,54,5):
        stroke(d,[(x-1,y),(x+1,y)],"#ffcb68")
    stroke(d,[(x+5*sign,22),(x+5*sign,52)],"#ffe2ac")
    stroke(d,[(x,58),(41,76)],INK,9)
    stroke(d,[(x,58),(41,76)],"#69bbcf",3)
for y,w in [(75,18),(82,25),(89,33)]:
    bevel(d,(41-w,y,41+w,y+7),INK)
    stroke(d,[(43-w,y+1),(39+w,y+1)],"#a8f3f5",2)
    stroke(d,[(47-w,y+4),(35+w,y+4)],"#566a96")
for r,c in [(15,INK),(13,"#ed8556"),(11,"#513350"),(9,"#121431")]:
    disk(d,41,44,r,r,c)
star(d,41,44,5,"#ffefa1")
put(im,"fork")

im,d = sheet(192,16)
for k in range(12):
    x=k*16
    d.rectangle((x,0,x+15,15),"#384279")
    for _ in range(12):
        u,v = x+rng.randrange(13),rng.randrange(3,13)
        d.rectangle((u,v,u+2,v+2),rng.choice(["#27315d","#405b91","#4976a9"]))
    for dx in range(16):
        h=rng.randint(2,5)
        stroke(d,[(x+dx,0),(x+dx,h+1)],"#519cce")
        stroke(d,[(x+dx,0),(x+dx,h-1)],"#91edff")
        stroke(d,[(x+dx,0),(x+dx,1)],"#efffff")
put(im,"rime")
