"""Original core guardians: a crystal pipe organ and a deep-sea siphon colony."""
from PIL import Image, ImageDraw
from pathlib import Path
from math import sin, cos, pi

sheet = Image.new('RGBA',(640,112))
ink='#100e2c'
for i in range(4):
    im=Image.new('RGBA',(160,112))
    d=ImageDraw.Draw(im)
    shadow,edge,light,fire=[('#263a79','#468bd7','#9efbff','#ffffff'),('#55216d','#db4283','#ffac4d','#fff4ad'),('#103855','#178a98','#56ffcb','#ffec9f'),('#591d59','#df377d','#ff9161','#fff9de')][i]
    def crystal(x,y,a,r,w):
        def pos(u,v):return (round(x+u*cos(a)-v*sin(a)),round(y+u*sin(a)+v*cos(a)))
        d.polygon([pos(-r,0),pos(0,w),pos(r,0),pos(0,-w)],shadow,ink,2)
        d.polygon([pos(2-r,0),pos(0,1-w),pos(r-2,0)],edge)
        d.line([pos(3-r,0),pos(0,2-w),pos(r-3,0)],light,2)
        d.line([pos(0,w-3),pos(r-4,1)],edge,2)
        d.line([pos(0,0),pos(r-5,0)],fire,1)
    if i==0:
        for side in (-1,1):
            for j in range(4):
                x=80+side*(21+j*13)
                crystal(x,43+j*4,pi/2-side*.24,40-j*5,10)
                d.line([(x-4,45+j*4),(x+4,45+j*4)],ink,3)
                crystal(x,87-j*4,pi/2,9-j,4)
            crystal(80+side*31,67,-side*.42,37,10)
        crystal(80,55,pi/2,53,24)
    elif i==1:
        for j in range(12):
            a=j*pi/6
            crystal(80+38*cos(a),55+29*sin(a),a+.37,29 if j%3 else 23,10)
        d.ellipse((49,23,111,87),ink,edge,4)
        for j in range(8):
            a=j*pi/4
            crystal(80+26*cos(a),55+26*sin(a),a+pi/2,11,5)
    else:
        for j in range(-4,5):
            x=80+j*10
            path=[(x+int(6*sin(t*.13+j))+int(j*t*.15),52+t) for t in range(55-abs(j)*4)]
            d.line(path,ink,7);d.line(path,edge,4);d.line(path,light,1)
            u,v=path[-1];d.ellipse((u-3,v-3,u+3,v+3),fire,ink)
        if i==2:
            for j in range(4):
                w=65-j*11
                d.pieslice((80-w,9+j*3,80+w,109-j*7),180,360,shadow if j%2==0 else edge,ink,3)
                d.arc((80-w,12+j*3,80+w,108-j*7),188,352,light,2)
            for x in range(20,148,12):d.ellipse((x-4,52,x+4,61),light,ink,2)
        else:
            for side in (-1,1):
                for j in range(3):
                    x=80+side*(74-j*17)
                    d.polygon([(80,61),(x,8+j*5),(x-side*6,45),(x+side*2,67),(80,77)],shadow,ink,3)
                    d.line([(x-side*5,21+j*5),(x-side*11,45),(80,62)],light,3)
                    d.ellipse((x-4,9+j*5,x+4,17+j*5),fire,ink,2)
            d.ellipse((53,19,107,77),shadow,ink,3)
            for j in range(9):
                a=j*pi*2/9
                crystal(80+26*cos(a),49+26*sin(a),a,12,6)
    for r,c in [(21,ink),(18,edge),(15,shadow),(11,light),(7,ink),(4,fire)]:
        d.ellipse((80-r,51-r,80+r,51+r),c)
    sheet.paste(im,(160*i,0))
sheet.save(Path(__file__).resolve().parents[1]/'game/art/sentinels.png')
