"""Original final guardians: a crystal crown and a deep-sea splitjaw predator."""
from PIL import Image, ImageDraw
from pathlib import Path
from math import sin, cos, pi

sheet = Image.new("RGBA", (640, 112))
ink = "#100e2c"

for frame in range(4):
    im = Image.new("RGBA", (160, 112))
    d = ImageDraw.Draw(im)
    if frame < 2:
        shadow, edge, light, fire = (
            ("#263a79", "#468bd7", "#9efbff", "#ffffff"),
            ("#55216d", "#db4283", "#ffac4d", "#fff4ad"),
        )[frame]
        def crystal(x, y, angle, radius, width):
            def pos(u, v):
                return (round(x + u*cos(angle) - v*sin(angle)),
                        round(y + u*sin(angle) + v*cos(angle)))
            d.polygon([pos(-radius, 0), pos(0, width), pos(radius, 0), pos(0, -width)], shadow, ink, 2)
            d.polygon([pos(2-radius, 0), pos(0, 1-width), pos(radius-2, 0)], edge)
            d.line([pos(3-radius, 0), pos(0, 2-width), pos(radius-3, 0)], light, 2)
            d.line([pos(0, width-3), pos(radius-4, 1)], edge, 2)
            d.line([pos(0, 0), pos(radius-5, 0)], fire, 1)
        if frame == 0:
            for side in (-1, 1):
                for j in range(4):
                    x = 80 + side*(21+j*13)
                    crystal(x, 43+j*4, pi/2-side*.24, 40-j*5, 10)
                    d.line([(x-4,45+j*4),(x+4,45+j*4)], ink, 3)
                    crystal(x, 87-j*4, pi/2, 9-j, 4)
                crystal(80+side*31, 67, -side*.42, 37, 10)
            crystal(80, 55, pi/2, 53, 24)
        else:
            for j in range(12):
                a = j*pi/6
                crystal(80+38*cos(a), 55+29*sin(a), a+.37, 29 if j%3 else 23, 10)
            d.ellipse((49,23,111,87), ink, edge, 4)
            for j in range(8):
                a = j*pi/4
                crystal(80+26*cos(a), 55+26*sin(a), a+pi/2, 11, 5)
        for r, c in [(21,ink),(18,edge),(15,shadow),(11,light),(7,ink),(4,fire)]:
            d.ellipse((80-r,51-r,80+r,51+r), c)
    else:
        shadow, edge, light, fire = (
            ("#103855", "#178a98", "#56ffcb", "#ffec9f"),
            ("#591d59", "#df377d", "#ff9161", "#fff9de"),
        )[frame-2]
        # A side-on abyssal predator: broad armored head, fins and a luminous maw.
        body = [(22,54),(35,30),(65,21),(100,23),(137,42),(145,57),(134,76),(99,89),(60,86),(32,73)]
        d.polygon(body, shadow, ink, 4)
        d.line(body+[body[0]], edge, 3)
        d.polygon([(36,39),(63,23),(84,29),(61,48)], edge, ink, 2)
        d.polygon([(36,70),(61,61),(83,84),(55,88)], edge, ink, 2)
        d.polygon([(99,29),(135,42),(145,56),(103,51)], edge, ink, 2)
        d.polygon([(103,61),(145,57),(132,76),(99,84)], edge, ink, 2)
        for x in range(46, 122, 13):
            d.line([(x,35),(x+7,52)], light, 2)
            d.line([(x,73),(x+8,59)], light, 2)
        if frame == 2:
            d.ellipse((67,39,118,72), ink, edge, 3)
            d.ellipse((75,46,110,65), light, ink, 2)
            d.ellipse((83,51,102,61), fire, ink, 2)
            for x in range(76, 112, 9):
                d.line([(x,66),(x+2,78)], light, 2)
        else:
            # The second phase opens the head into two jaws with a visible gap.
            d.polygon([(61,45),(112,32),(126,48),(77,54)], edge, ink, 3)
            d.polygon([(61,67),(77,58),(126,64),(112,80)], edge, ink, 3)
            d.line([(77,55),(119,55)], fire, 3)
            for x in range(77, 120, 10):
                d.polygon([(x,49),(x+4,42),(x+7,51)], fire, ink, 1)
                d.polygon([(x,61),(x+4,70),(x+7,62)], fire, ink, 1)
            d.ellipse((44,48,61,65), fire, ink, 2)
        d.ellipse((42,47,57,62), light, ink, 2)
        d.ellipse((47,51,53,58), fire, ink)
    sheet.paste(im, (frame*160, 0))

sheet.save(Path(__file__).resolve().parents[1] / "game/art/sentinels.png")
