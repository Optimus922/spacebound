"""Native pixel art for Kilnaxis and Vellora. Render with Pillow; no external textures."""
from math import sin, cos, tau, sqrt
from random import Random
from pixels import sheet, put, strip, INK, mix, bevel, stroke, disk, star, ramp

WHITE = '#fff6d4'
GOLD = '#ffba52'
TEAL = '#59f9eb'
STEEL = '#637396'
DARK = '#272743'


def gem(d, x, y, w, h, c):
    for j, color in [(2, INK), (0, c)]:
        d.polygon([(x-w-j, y), (x, y-h-j), (x+w+j, y), (x, y+h+j)], color)
    d.polygon([(x-w, y), (x, y+h), (x, y), (x+w, y)], mix(c, INK, .49))
    stroke(d, [(x-w+2, y-1), (x, y-h+2)], WHITE)


def mill(opened):
    im, d = sheet(176, 128)
    body, rim, c = ('#35508b', '#adcdec', TEAL) if opened else ('#ae4136', '#ff9f32', '#ffdc65')
    for sign in (-1, 1):
        # Exposed chassis unfolds two rails; the first form carries paired hydraulic fists.
        x = 88+sign*(64 if opened else 58)
        for y in (36, 77):
            bar = [(88+sign*21, 61), (x, y)]
            stroke(d, bar, INK, 18)
            stroke(d, bar, STEEL, 12)
            stroke(d, bar, DARK, 6)
            stroke(d, bar, c, 2)
        top, base = (6, 115) if opened else (22, 95)
        for i, color in [(0, INK), (3, body), (6, DARK)]:
            bevel(d, (x-15+i, top+i, x+15-i, base-i), color, 6)
        if opened:
            for h in (13, 95):
                for j in (-1, 1):
                    bevel(d, (x+j*9-4, h-6, x+j*9+4, h+17), rim, 2)
            stroke(d, [(x, 12), (x, 108)], c, 4)
            for y in range(26, 91, 13):
                bevel(d, (x-13, y, x+13, y+6), INK)
                stroke(d, [(x-8, y+2), (x+8, y+2)], rim, 2)
                disk(d, x, y+3, 2, 2, WHITE)
        else:
            for y in range(28, 64, 8):
                bevel(d, (x-12, y, x+12, y+5), STEEL)
                d.rectangle((x-10, y, x+2, y+1), rim)
            for j, color in [(0, INK), (3, rim), (6, body)]:
                bevel(d, (x-23+j, 62+j, x+23-j, 103-j), color, 7)
            for n in (-12, 0, 12):
                bevel(d, (x+n-5, 88, x+n+5, 109), INK)
                d.rectangle((x+n-3, 90, x+n+3, 105), STEEL)
                d.rectangle((x+n-3, 100, x+n+3, 103), c)
            for j in range(4):
                stroke(d, [(x-19+j*9, 83), (x-13+j*9, 71)], INK, 5)
        for y in (44, 77) if opened else (42,):
            for rad, col in [(11, INK), (9, STEEL), (6, DARK), (3, c)]:
                disk(d, x, y, rad, rad, col)
        for n in range(3):
            x1 = 88+sign*(22+n*9)
            y1 = 8+n*5 if opened else 14+n*6
            bevel(d, (x1-5, y1, x1+5, 52), INK)
            d.rectangle((x1-3, y1+4, x1+2, 49), STEEL)
            d.rectangle((x1-3, y1+2, x1+2, y1+4), c)
    for a, col in [(0, INK), (3, rim), (6, body), (10, DARK)]:
        bevel(d, (39+a, 30+a, 137-a, 94-a), col, 14)
    for x in (48, 113):
        for y in (49, 58, 67, 76):
            bevel(d, (x, y, x+15, y+5), INK, 1)
            d.rectangle((x+3, y+1, x+12, y+2), c)
    for rad, col in [(31, INK), (28, STEEL), (24, DARK), (20, c), (16, INK), (11, body), (8, WHITE)]:
        disk(d, 88, 63, rad, rad, col)
    if opened:
        for i in range(12):
            a = tau*i/12
            disk(d, round(88+25*cos(a)), round(63+25*sin(a)), 2, 2, c)
        gem(d, 88, 63, 9, 16, TEAL)
    else:
        bevel(d, (61, 39, 115, 59), INK, 5)
        bevel(d, (64, 41, 112, 54), body, 4)
        d.rectangle((70, 55, 106, 58), c)
        for i in range(5):
            d.rectangle((68+i*9, 44, 71+i*9, 50), rim)
    return im


def oracle(opened):
    im, d = sheet(176, 128)
    c, edge, shade = (TEAL, '#fef2a2', '#14788e') if opened else ('#f595ff', '#d8b4ff', '#7343b8')
    for r in (50, 44, 38):
        d.ellipse((88-r, 57-r, 88+r, 57+r), outline=mix(c, INK, .45), width=2)
    for s in (-1, 1):
        def wing(path, color):
            d.polygon([(88+s*x, y) for x, y in path], color)
        if opened:
            for j in range(4):
                x, y = 85-9*j, 7+j*27
                wing([(8, 65), (x, y), (x-4, y+18), (34, 84)], INK)
                wing([(16, 65), (x-2, y+4), (x-6, y+15), (31, 81)], shade)
                wing([(18, 64), (x-2, y+4), (x-22, y+20)], edge)
                gem(d, 88+s*(x-12), y+14, 5, 7, c)
        else:
            for i in range(4):
                x = 45+i*9
                y = 16+abs(2-i)*9
                gem(d, 88+s*x, y+17, 4, 16-i, shade)
                stroke(d, [(88+s*x, y+35), (88+s*x, y+52)], edge)
                star(d, 88+s*x, y+49, 2, c)
        wing([(0, 30), (24, 51), (36, 78), (51, 100), (24, 94), (18, 116), (0, 126)], INK)
        wing([(0, 36), (22, 54), (32, 80), (44, 96), (21, 89), (15, 115), (0, 122)], shade)
        wing([(0, 46), (18, 57), (13, 94), (0, 116)], DARK)
        wing([(11, 49), (34, 74), (54, 68), (36, 87), (17, 80)], edge)
        wing([(16, 59), (32, 77), (47, 72), (34, 82), (20, 77)], shade)
        wing([(1, 56), (32, 13), (25, 48), (12, 63)], INK)
        wing([(4, 55), (29, 20), (22, 47), (14, 56)], edge)
        gem(d, 88+s*38, 85, 5, 7, c)
        for x in (7, 13, 19):
            stroke(d, [(88+s*x, 87), (88+s*(x-5), 113-x)], c)
    gem(d, 88, 43, 18, 34, edge)
    gem(d, 88, 48, 13, 20, DARK)
    if opened:
        star(d, 88, 46, 10, c)
        gem(d, 88, 85, 14, 20, c)
    else:
        for x in (83, 93):
            disk(d, x, 46, 2, 5, c)
        gem(d, 88, 84, 7, 12, c)
    star(d, 88, 82, 4, WHITE)
    return im


put(strip([mill(False), mill(True), oracle(False), oracle(True)]), 'apex')


def sky(metal):
    im, d = sheet(640, 360)
    rng = Random(8359+metal)
    colors = ['#172840','#905067','#ed7a53','#ffcb6e'] if metal else ['#1a123e','#513785','#b676bb','#ffc698']
    for y in range(0, 360, 3):
        d.rectangle((0, y, 639, y+2), ramp(colors, min(3, y/78)))
    for i in range(190):
        x, y = rng.randrange(640), rng.randrange(180)
        star(d, x, y, int(i%11==0), mix(colors[1], WHITE, rng.random()))
    x = 398 if metal else 238
    for r in range(83, 36, -10):
        d.ellipse((x-r, 90-r, x+r, 90+r), outline=mix(colors[1], colors[3], (90-r)/110), width=2)
    disk(d, x, 90, 40, 40, '#ffdb82' if metal else '#ffe4c9')
    if metal:
        for i in range(3):
            stroke(d, [(0, 21+i*7), (330, 120+i*7), (639, 34+i*7)], colors[0], 2)
        for n in range(8):
            u = n*41+15
            bevel(d, (u, 39+n*12, u+18, 55+n*12), colors[0])
    else:
        disk(d, x-13, 80, 39, 39, colors[1])
        for i in range(7):
            y = 24+i*11
            stroke(d, [(j, y+20*sin(i*.3+j*.019)) for j in range(0, 641, 2)], mix(colors[1], TEAL, .18), 2)
    for j in range(2):
        col = mix(colors[0], colors[1], .72-j*.22)
        for u in range(0, 640, 14):
            y = rng.randrange(139, 194)+j*31
            d.rectangle((u, y, u+15, 359), col)
            if metal:
                d.rectangle((u+4, y-26, u+9, y), col)
                d.point((u+6, y-26), GOLD)
            else:
                d.polygon([(u, y), (u+6, y-21), (u+15, y)], col)
    return im


def horizon(metal):
    im, d = sheet(768, 360)
    rng = Random(7761+metal)
    col = '#35304b' if metal else '#443365'
    for i in range(12):
        x, y = 32+64*i, rng.randrange(97, 196)
        if not metal and (i%3==1 or abs(x-238)<65):
            continue
        if metal:
            d.rectangle((x-27, y+32, x+27, 359), col)
            for j in (-16, 9):
                d.rectangle((x+j, y, x+j+9, y+34), col)
                d.rectangle((x+j-2, y, x+j+11, y+4), DARK)
                d.rectangle((x+j, y+7, x+j+9, y+8), '#d46651')
            for j in range(y+39, 256, 7):
                for a in range(x-22, x+24, 8):
                    d.rectangle((a, j, a+4, j+2), '#f79a59' if rng.random()<.15 else DARK)
            stroke(d, [(x-30, y+25), (x+27, y+25), (x+27, 330)], DARK, 4)
        else:
            d.polygon([(x-30, y), (x+30, y), (x+14, y+18), (x-3, y+35), (x-11, y+16)], col)
            for j in (-18, -5, 15):
                h = rng.randrange(15, 59)
                d.rectangle((x+j, y-h, x+j+7, y), col)
                d.rectangle((x+j-2, y-h, x+j+9, y-h+3), '#ddaaba')
                stroke(d, [(x+j+2, y+14), (x+j+2, y+39)], '#9369b6')
            d.arc((x-21, y-55, x+22, y-15), 180, 360, col, width=5)
            star(d, x+3, y-33, 3, GOLD)
    return im


def planet(metal):
    im, d = sheet(216, 132)
    rng = Random(618)
    c = GOLD if metal else '#f2aeff'
    for x in range(-57, 58):
        for y in range(-57, 58):
            z2 = 57**2-x*x-y*y
            if z2<0:
                continue
            z = sqrt(z2)
            light = (z*.68-y*.4-x*.6)/61
            if metal:
                v = (x+int(z*.46))//12*13+(y//9)*5
                base = c if (y+int(z*.4))%19<2 else mix(STEEL, '#d9693e', (v%8)/8)
            else:
                base = ramp(['#734598','#da7cc2','#77cfe5'], 1+sin(y*.23+cos(x*.11)+z*.2)*.93)
            d.point((108+x, 66+y), mix(INK, base, light+.14) if z>11 else c)
    if metal:
        for i in (-1, 1):
            for x in (29, 37, 45):
                d.rectangle((108+i*x-2, 54+i*16, 108+i*x+2, 62+i*16), GOLD)
        for y in (57, 63):
            stroke(d, [(11, y+25), (205, y-11)], STEEL, 4)
            stroke(d, [(11, y+24), (205, y-12)], WHITE)
    else:
        for j in range(8):
            a = tau*j/8+.27
            gem(d, int(108+88*cos(a)), int(66+50*sin(a)), 4, 10, c)
    return im


def creature(i, frame):
    im, d = sheet(44, 40)
    rise = [0, 2, 0, -2][frame]
    if i==0:
        bevel(d, (3, 24, 37, 38), INK, 6)
        for x in range(9, 38, 9):
            disk(d, x, 31, 5, 5, STEEL)
            disk(d, x, 31, 3, 3, DARK)
            d.point((x+rise, 31), GOLD)
        bevel(d, (4, 12, 33, 28), INK, 4)
        bevel(d, (6, 14, 31, 25), '#b84d35', 3)
        d.rectangle((10, 16, 26, 18), GOLD)
        for y in (17, 23):
            d.polygon([(28, y-7), (43, y+2), (28, y+5)], INK)
            d.polygon([(29, y-5), (39, y+1), (29, y+2)], '#ffd182')
    elif i==1:
        for x in (9, 33):
            bevel(d, (x-6, 15, x+6, 26), INK)
            d.rectangle((x-4, 17, x+4, 23), STEEL)
            stroke(d, [(x, 26), (x, 34+rise)], TEAL, 3)
        for r, color in [(12, INK), (10, '#d87549'), (8, DARK), (5, GOLD), (2, WHITE)]:
            disk(d, 22, 23, r, r, color)
        stroke(d, [(22, 15), (30, 6)], STEEL, 2)
        star(d, 31, 6, 2, GOLD)
    elif i==2:
        for side in (-1, 1):
            x = 22+side*19
            d.polygon([(22, 26), (x, 6+rise*3), (x-side*4, 26), (x-3*side, 35)], INK)
            d.polygon([(22, 26), (x-side*2, 11+rise*3), (x-side*6, 26), (x-5*side, 32)], '#d978ee')
            disk(d, x-7*side, 23, 3, 3, TEAL)
        gem(d, 22, 24, 5, 9, TEAL)
    else:
        bevel(d, (9, 33, 36, 39), INK)
        gem(d, 23, 21+rise, 11, 14, '#9b8ad7')
        disk(d, 23, 19+rise, 6, 6, DARK)
        star(d, 23, 19+rise, 4, GOLD)
        for x in (6, 38):
            gem(d, x, 25-rise, 3, 5, '#ea88c2')
    return im


for metal, name in [(True, 'kilnaxis'), (False, 'vellora')]:
    put(sky(metal), name+'_sky')
    put(horizon(metal), name+'_range')
    put(planet(metal), name)
put(strip([creature(i, f) for i in range(4) for f in range(4)]), 'frontier_life')
