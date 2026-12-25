from pixels import *


LEAVES = [
    ['#352044','#632650','#972d59','#c83c59','#e95252','#fb764e','#ff995d','#ffd37c'],
    ['#182449','#1e385d','#1d5063','#187275','#219588','#44b992','#91dc85','#e6f79a'],
    ['#291b47','#462061','#762f78','#a64388','#cd5081','#ed7195','#ffa099','#ffdfad'],
]


def crown(d, r, x, y, width, height, colors):
    # Broad trailing fronds in shadow; short broken clusters on the sunlit edge.
    for _ in range(width):
        u=r.randint(-width,width)
        v=int(height*sqrt(max(0,1-(u/width)**2)))
        end=y+v+r.randint(-3,5)
        c=colors[r.choice([0,0,1,2])]
        stroke(d,[(x+u,y),(x+u-2,end)],c,r.randint(1,3))
        if r.random()<.23:
            d.point((x+u-3,end+2),c)
    disk(d,x,y,width,height,colors[1])
    tops=[]
    for _ in range(width*2):
        u=r.randint(-width+2,width-2)
        v=int(height*sqrt(max(0,1-(u/width)**2)))
        cy=r.randint(-v,v)
        s=r.randint(2,6)
        light=.5+(.5*cy/height)-.14*u/width
        i=max(1,min(6,int(6.7-light*5+r.uniform(-.95,.95))))
        tops.append((cy,u,s,i))
    for cy,u,s,i in sorted(tops,reverse=True):
        ax=x+u
        ay=y+cy
        disk(d,ax,ay,s,s//2+1,colors[i])
        disk(d,ax-2,ay+1,s//2+1,2,colors[i])
        if r.random()<.65:
            for _ in range(4):
                m=ax+r.randint(-s,s)
                n=ay+r.randint(-3,1)
                stroke(d,[(m,n),(m-r.randint(0,2),n+1)],colors[i+1])
    for _ in range(width*2):
        u=r.randint(-width-4,width+4)
        v=int(height*sqrt(max(0,1-min(1,(u/width)**2))))
        v=r.choice([-1,1])*(v+r.randint(1,6))
        k = r.choice([4,5,6,7]) if v<0 else r.choice([1,2,3,4])
        stroke(d,[(x+u,y+v),(x+u-r.randrange(3),y+v+r.randrange(2))],colors[k])


def tree(seed, kind):
    r=Random(seed)
    im,d=sheet(192,192)
    palette=LEAVES[kind]
    trunk=['#17142b','#30203c','#573049','#8b454d','#c9714f','#f7945a']
    def limb(pts, thickness):
        for i in range(len(pts)-1):
            x,y=pts[i]
            u,v=pts[i+1]
            a,b=thickness[i:i+2]
            for j,(lo,hi) in enumerate([(-1,1),(-.77,.82),(-.16,.7),(.23,.68),(.51,.74)]):
                d.polygon([(x+int(a*lo),y),(x+int(a*hi),y),
                           (u+int(b*hi),v),(u+int(b*lo),v)],trunk[j])
                if j==0: stroke(d,[(x,y),(u,v)],trunk[0],b+2)
            for _ in range(a):
                t=r.random()
                p=int(x+(u-x)*t+r.uniform(-.6,.6)*a)
                q=int(y+(v-y)*t)
                stroke(d,[(p,q),(p+int((u-x)*.15),q+int((v-y)*.15))],r.choice(trunk[:3]))
    for dx in [-34,-21,-9,11,26,32]:
        limb([(96+dx,191),(96+dx//2,186),(95,166)],[2,4,6])
    lean=r.choice([-8,6,13])
    limb([(96,191),(91,170),(96+lean//2,147),(96+lean,126),(92,104),
          (101,83),(104,70),(89,55),(88,24)],[15,10,10,9,8,7,5,4,2])
    limbs=[
        [(96+lean,131),(124,125),(140,102),(157,94)],
        [(98,115),(74,104),(61,82),(29,74)],
        [(101,86),(133,70),(142,49)],
        [(96+lean//2,152),(73,146),(51,128),(42,111)],
        [(95,65),(72,55),(62,48)],
    ]
    for path in limbs:
        limb(path,[6,5,3,2][:len(path)])
    for x,y,sz in [(36,113,24),(131,99,23),(153,89,27),(92,78,19),
                   (29,70,22),(54,64,29),(142,53,27),(122,43,33),
                   (66,40,34),(92,27,34)]:
        x+=r.randint(-5,5)
        y+=r.randint(-5,5)
        for _ in range(r.randint(3,7)):
            u=x+r.randint(-sz,sz)
            v=y+r.randint(18,56)
            stroke(d,[(u,y),(u,y+14),(u-2,v-6),(u-2,v)],palette[0])
            for k in range(y+10,v-3,3):
                if r.random()<.6: disk(d,u+r.randint(-3,0),k,1,2,palette[1])
            if r.random()<.24:
                disk(d,u-2,v,2,3,palette[3])
                disk(d,u-2,v,1,2,'#ffb43e')
                d.point((u-2,v+1),'#fff7b4')
        crown(d,r,x,y,sz,sz//2,palette)
    for i in range(21):
        x=r.randint(77,111)
        y=r.randint(174,190)
        disk(d,x,y,3,1,trunk[r.choice([0,1,2])])
    for x,y,sz in [(81,174,9),(105,154,6),(84,136,5)]:
        disk(d,x,y,sz,2,'#542646')
        disk(d,x,y-2,sz,2,'#e36452')
        stroke(d,[(x-sz+2,y-3),(x+sz-2,y-3)],'#ffbb65')
    return im


def tuft(seed, kind):
    im,d=sheet(32,32)
    r=Random(seed)
    colors=['#102439','#12404a','#116050','#229452','#67b83f','#a5d63f','#e0f86b']
    for i in range(25):
        x=r.randint(6,26)
        dx=r.randint(-9,9)
        h=r.randint(3,16) if kind else r.randint(2,9)
        idx=r.randint(0,3)
        d.polygon([(x-2,31),(x,31-h//2),(x+dx,31-h),(x+3,31)],colors[idx])
        stroke(d,[(x,31-h//2),(x+dx,31-h)],colors[idx+2])
        if r.random()<.18:
            d.point((x+dx,31-h-1),colors[6])
    if kind in (1,2):
        for _ in range(7):
            x=r.randint(6,26)
            y=r.randint(9,24)
            stroke(d,[(16,31),(x,y)],colors[2])
            disk(d,x,y,2,2,['#ff6a40','#2fded8'][kind-1])
            disk(d,x,y-1,1,1,['#ffd929','#aafff7'][kind-1])
            d.point((x,y-2),'#fffcdb')
    if kind==3:
        for x,y in [(12,10),(20,5),(25,17)]:
            stroke(d,[(x-3,29),(x,y)],'#1d6062',2)
            disk(d,x,y,4,6,'#222152')
            disk(d,x,y,3,4,'#c13359')
            disk(d,x,y+1,2,3,'#ff7050')
            disk(d,x,y+2,1,1,'#ffee82')
            stroke(d,[(x-1,y-6),(x+1,y-8)],'#76dc73')
    return im


if __name__=='__main__':
    for k in range(3):
        for j in range(2): put(tree(72+j*45+k,k),'tree%d'%(k*2+j))
    put(strip([tuft(i*31,i//4) for i in range(16)]),'tufts')
