"""Original pixel sheets for Tidewake's salvage routes and weapons bench."""
from pixels import INK, sheet, mix, bevel, disk, stroke, put, strip, star

STEEL, LIGHT, DARK, WHITE = '#657d9b', '#b5cada', '#283554', '#fff8df'
PALETTE = ['#61eafb', '#ffac55', '#ff6d8d', '#77ff9e', '#bf95ff', '#ffe67b', '#5bffdf', '#f592ff', '#73bcff',
           '#ffb63c', '#e092ff', '#69f4fb', '#ff7db1', '#ffe983']


def gun(i):
    im, d = sheet(36, 20)
    c = PALETTE[i]
    low = mix(c, INK, .55)
    # Separate stocks, capacitors, and barrel assemblies at hand scale.
    d.polygon([(6, 10), (14, 10), (12, 17), (7, 17), (9, 13), (3, 14)], INK)
    stroke(d, [(10, 12), (9, 16)], STEEL, 2)
    if i in (0, 2, 4, 6):
        bevel(d, (1, 6, 12, 13), INK)
        bevel(d, (2, 7, 10, 11), STEEL, 1)
        d.rectangle((3, 7, 7, 8), LIGHT)
        stroke(d, [(2, 10), (5, 10)], c)
    if i in (1, 5):
        for j in range(3):
            x, y = 28 + (j % 2) * 3, 3+j*5
            d.rectangle((16, y, x, y+3), INK)
            d.rectangle((19, y+1, x-1, y+1), LIGHT)
            d.rectangle((x-4, y, x-2, y+2), low)
            d.point((x, y+1), c)
        if i == 5:
            for j in range(3):
                stroke(d, [(7+j*4, 8), (3+j*4, 2)], INK, 4)
                stroke(d, [(7+j*4, 7), (3+j*4, 2)], c, 2)
    elif i in (2, 6):
        for y in (5, 11):
            bevel(d, (13, y, 34, y+3), INK, 1)
            d.rectangle((20, y+1, 32, y+1), LIGHT)
            d.point((31, y+2), c)
        stroke(d, [(20, 9), (30, 9)], c)
        if i == 6:
            for x in (23, 28):
                disk(d, x, 9, 2, 7, INK)
                disk(d, x, 9, 1, 6, low)
                d.rectangle((x, 4, x, 10), c)
        else:
            bevel(d, (9, 1, 21, 5), INK, 1)
            d.rectangle((12, 2, 20, 3), STEEL)
            d.rectangle((19, 2, 20, 3), c)
    elif i >= 9:
        if i in (9, 11, 13):
            for y in (6, 11):
                bevel(d, (14, y, 34, y+3), INK, 1)
                d.rectangle((19, y+1, 32, y+1), LIGHT)
            for x in (22, 26, 30):
                bevel(d, (x-1, 4, x+1, 14), low, 1)
                stroke(d, [(x, 5), (x, 11)], c)
            if i == 11:
                d.polygon([(3, 1), (20, 7), (13, 8), (5, 7)], c, INK)
                disk(d, 31, 9, 3, 3, c)
        if i in (10, 12, 13):
            for sign in (-1, 1):
                arc = [(11, 9), (21, 9+sign*7), (28, 9+sign*6), (34, 9+sign*8)]
                stroke(d, arc, INK, 3)
                stroke(d, arc, c)
            for x in ([25, 32] if i == 12 else [28]):
                d.polygon([(x-4, 9), (x, 3), (x+4, 9), (x, 15)], c, INK)
                star(d, x, 9, 2, WHITE)
    elif i == 7:
        for sign in (-1, 1):
            line = [(15, 9), (21, 9+sign*6), (29, 9+sign*4), (33, 9+sign*2)]
            stroke(d, line, INK, 4)
            stroke(d, line, c, 1)
        d.polygon([(18, 9), (24, 7), (35, 9), (24, 11)], WHITE)
        disk(d, 24, 9, 2, 2, low)
    elif i == 8:
        bevel(d, (12, 6, 34, 12), INK, 1)
        d.rectangle((20, 8, 34, 10), c)
        for x, radius in [(21, 8), (27, 6), (32, 4)]:
            disk(d, x, 9, 3, radius, INK)
            disk(d, x, 9, 2, radius-1, STEEL)
            disk(d, x, 9, 1, radius-2, c)
        stroke(d, [(19, 9), (35, 9)], WHITE)
    elif i == 3:
        d.polygon([(15, 9), (31, 1), (29, 7), (24, 9), (32, 16), (19, 14)], INK)
        for y in (3, 15):
            stroke(d, [(17, 9), (29, y)], c, 2)
        disk(d, 26, 9, 3, 3, INK)
        disk(d, 26, 9, 1, 1, WHITE)
    else:
        bevel(d, (14, 6, 33, 12), INK, 1)
        d.rectangle((19, 7, 31, 8), LIGHT)
        d.rectangle((18, 9, 31, 9), c)
        if i == 4:
            for x in range(19, 32, 4):
                d.polygon([(x, 2), (x+2, 5), (x+2, 12), (x, 15), (x-1, 7)], low)
                d.rectangle((x, 4, x, 10), c)
    bevel(d, (6, 5, 21, 13), INK)
    bevel(d, (7, 6, 20, 12), low, 1)
    d.rectangle((8, 6, 18, 7), c)
    d.rectangle((10, 8, 17, 10), INK)
    for x in range(11, 17, 2):
        d.point((x, 9), WHITE)
    if i in (3, 4, 6, 10, 11, 12, 13):
        disk(d, 13, 8, 5, 5, INK)
        disk(d, 13, 8, 4, 4, c)
        disk(d, 13, 8, 3, 3, low)
        star(d, 13, 8, 2, WHITE)
    return im


def material(i):
    im, d = sheet(24, 24)
    if i == 3:
        bevel(d, (2, 5, 21, 19), INK)
        for x in (5, 10, 15):
            bevel(d, (x, 3, x+4, 20), '#ab5738', 1)
            d.rectangle((x, 5, x+2, 15), '#ffa643')
            d.rectangle((x, 7, x+2, 9), WHITE)
    elif i == 4:
        d.polygon([(3, 12), (12, 1), (21, 12), (12, 22)], '#ba82fa', INK)
        d.polygon([(7, 12), (12, 5), (17, 12), (12, 18)], DARK)
        star(d, 12, 12, 3, '#80ffed')
    elif i == 0:
        for x, y in [(13, 7), (11, 10), (9, 13)]:
            d.polygon([(x-7, y), (x, y-5), (x+7, y-3), (x+7, y+3), (x, y+7), (x-7, y+5)], INK)
            d.polygon([(x-6, y), (x, y-4), (x+6, y-2), (x, y+3)], '#fa9361')
            d.polygon([(x+1, y+3), (x+6, y-1), (x+6, y+2), (x+1, y+5)], '#ac5050')
            stroke(d, [(x-4, y), (x, y-3)], '#ffe6a0')
    elif i == 1:
        for j in range(3):
            x, y = 6+j*6, 5+abs(j-1)*3
            points = [(10, 19), (9+j, 14), (x, y)]
            stroke(d, points, INK, 4)
            stroke(d, points, '#b3a2ff', 2)
            disk(d, x, y, 3, 3, INK)
            disk(d, x, y, 2, 2, '#a690ff')
            d.point((x-1, y-1), WHITE)
    else:
        for x, y in [(16, 7), (9, 9), (12, 15)]:
            disk(d, x, y, 5, 5, INK)
            disk(d, x, y, 4, 4, '#178798')
            disk(d, x-1, y-1, 3, 3, '#75ffd8')
            stroke(d, [(x, y-3), (x-1, y), (x+1, y), (x, y+3)], WHITE)
    return im


def case(tier, opened):
    im, d = sheet(40, 34)
    c = ['#ffb75a', '#54eafb', '#f491ff'][tier]
    dark = mix(c, INK, .55)
    bevel(d, (2, 17, 37, 33), INK, 3)
    bevel(d, (4, 19, 35, 31), STEEL, 2)
    d.rectangle((6, 21, 33, 30), DARK)
    for x in (6, 28):
        d.rectangle((x, 22, x+5, 31), dark)
        d.rectangle((x, 23, x+3, 28), c)
    y = 2 if opened else 10
    bevel(d, (2, y, 37, y+11), INK, 3)
    bevel(d, (4, y+1, 35, y+9), dark)
    bevel(d, (5, y+1, 34, y+6), STEEL if opened else c)
    d.rectangle((8, y+1, 30, y+1), LIGHT if opened else WHITE)
    for x in (8, 27):
        d.rectangle((x, y+2, x+4, y+9), DARK)
        d.rectangle((x, y+2, x+3, y+4), LIGHT)
    if opened:
        bevel(d, (5, 13, 34, 23), INK)
        d.rectangle((8, 15, 31, 16), dark)
        stroke(d, [(8, 24), (31, 24)], STEEL)
    else:
        bevel(d, (13, 16, 26, 28), INK)
        for j in range(tier+1):
            x = 19-tier*3+j*6
            d.rectangle((x, 20, x+1, 24), c)
            d.point((x, 20), WHITE)
    return im


def shelter(i):
    im, d = sheet(144, 96)
    c = ['#66f8f4', '#ffc278'][i]
    body = ['#1f415c', '#463650'][i]
    bevel(d, (4, 9, 139, 95), INK, 9)
    bevel(d, (7, 12, 136, 95), body, 8)
    for x in range(13, 135, 12):
        d.rectangle((x, 19, x+1, 93), INK)
        d.point((x+6, 90), STEEL)
    for x in (10, 95):
        bevel(d, (x, 21, x+39, 62), INK, 7)
        bevel(d, (x+2, 23, x+37, 60), STEEL, 6)
        bevel(d, (x+4, 25, x+35, 58), DARK, 6)
        if i:
            for y in range(29, 58, 5):
                stroke(d, [(x+7, y), (x+32, y)], mix(c, INK, .55), 2)
        else:
            for r in (15, 11, 6):
                disk(d, x+19, 42, r, r, mix(c, INK, .5 if r != 11 else .85))
            star(d, x+19, 42, 4, c)
        for y in (64, 74):
            bevel(d, (x+5, y, x+34, y+8), INK, 1)
            d.rectangle((x+7, y+1, x+32, y+6), body)
            d.rectangle((x+9, y+3, x+14, y+4), c)
    for x in (4, 46, 90, 132):
        bevel(d, (x, 10, x+7, 95), INK)
        d.rectangle((x+1, 14, x+5, 93), STEEL)
        d.rectangle((x+1, 24, x+2, 83), LIGHT)
        d.rectangle((x+1, 30, x+5, 42), INK)
        d.rectangle((x+2, 31, x+4, 40), c)
    for x in (0, 96):
        bevel(d, (x, 6, x+47, 18), INK)
        d.rectangle((x+2, 8, x+45, 14), STEEL)
        d.rectangle((x+6, 16, x+41, 17), c)
    for radius in (18, 14, 12, 9):
        disk(d, 72, 30, radius, radius, {18:INK, 14:STEEL, 12:c, 9:body}[radius])
    star(d, 72, 30, 6, c)
    for x in (53, 86):
        stroke(d, [(x, 95), (x, 54), (72, 46)], INK, 4)
    return im


put(strip([gun(i) for i in range(len(PALETTE))]), 'sidearms')
put(strip([material(i) for i in range(5)]), 'bio_parts')
put(strip([case(i, opened) for i in range(3) for opened in (False, True)]), 'caches')
put(strip([shelter(i) for i in range(2)]), 'salvage_bays')
