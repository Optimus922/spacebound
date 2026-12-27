"""Tide Warden: split basalt mantle, vent fins and synthesized impact sounds."""
from pathlib import Path
from math import sin, exp, pi
import random, wave, struct
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1] / 'game'
ink, dark, mid, rim, brass, flare = '#100f24','#302344','#65435b','#b47667','#ffac47','#fff5b7'
art = Image.new('RGBA',(288,96))
for phase in range(2):
    half = Image.new('RGBA',(72,96))
    d = ImageDraw.Draw(half)
    heat = '#ff3861' if phase else '#fe6628'
    def plate(coords, fill, edge=ink):
        d.polygon(coords,fill,outline=edge,width=2)
    # Split fins surround a floating furnace. Each vent has a lit leading edge.
    for i in range(3):
        y = 24+i*17
        x = 4+i*4 if phase else 15+i*3
        ty = y+(-20+i*16 if phase else -7+i*6)
        plate([(x,ty),(x+20,y-6),(51,y+1),(52,y+16),(x+9,y+10)],dark)
        d.polygon([(x+4,ty+4),(x+18,y-3),(42,y+3),(x+11,y+5)],mid)
        d.line([(x+5,ty+5),(x+13,y+5),(39,y+9)],heat,3)
        d.line([(x+9,ty+9),(x+14,y+5),(x+23,y+6)],brass,1)
    off = 11 if phase else 0
    plate([(33-off,9),(49-off,22),(65-off,29),(59-off,44),(38-off,55),(26-off,40)],mid)
    d.polygon([(35-off,15),(45-off,26),(59-off,31),(34-off,33)],rim)
    d.line([(33-off,12),(47-off,25),(60-off,30)],brass,2)
    d.line([(31-off,38),(42-off,45),(57-off,36)],ink,5)
    d.line([(31-off,38),(42-off,45),(57-off,36)],heat,2)
    plate([(28-off,52),(55-off,40),(62-off,60),(48-off,83),(44-off,70),(32-off,65)],dark)
    d.polygon([(32-off,54),(53-off,46),(48-off,59),(36-off,62)],mid)
    d.line([(31-off,54),(49-off,47)],rim,2)
    d.line([(39-off,64),(51-off,59),(49-off,74)],heat,2)
    for x,y in [(37-off,35),(39-off,55)]:
        d.ellipse((x-3,y-3,x+3,y+3),ink)
        d.rectangle((x-1,y-1,x+1,y+1),brass)
    if phase:
        plate([(49,28),(57,4),(65,18),(60,32)],heat)
        d.line([(53,23),(57,11),(61,19)],flare,2)
    else:
        plate([(48,27),(53,13),(71,20),(71,41),(58,38)],dark)
        d.line([(53,23),(69,29)],brass,2)
    frame = Image.new('RGBA',(144,96))
    frame.paste(half,(0,0)); frame.paste(half.transpose(Image.Transpose.FLIP_LEFT_RIGHT),(72,0))
    d = ImageDraw.Draw(frame)
    for r,c in [(24,ink),(21,mid),(18,dark),(15,heat),(12,ink),(9,brass),(5,flare)]:
        h = r+5 if phase else int(r*.83)
        d.polygon([(72-r,46),(72-r//2,46-h+3),(72,46-h),(72+r//2,46-h+3),(72+r,46),(72+r//2,46+h-3),(72,46+h),(72-r//2,46+h-3)],c)
    if not phase:
        for sign in [-1,1]:
            d.polygon([(72+sign*24,38),(72+sign*6,42),(72+sign*4,56),(72+sign*17,65),(72+sign*27,52)],dark,outline=ink,width=2)
            d.line([(72+sign*22,43),(72+sign*10,46),(72+sign*9,51)],brass,2)
    art.paste(frame,(phase*144,0))
art.save(ROOT/'art/warden.png')
for name, length, base in [('warden_hit',.23,176),('warden_split',.84,84),('warden_fire',.35,260)]:
    rng = random.Random(base)
    samples = []
    for i in range(int(44100*length)):
        t = i/44100
        u = t/length
        angle = 2*pi*base*(t+.024*(1-exp(-55*t)))
        v = (.44*sin(angle)+.19*sin(2.71*angle)+.14*sin(5.17*angle))*exp(-5*u)
        v += rng.uniform(-.31,.31)*exp(-24*u)
        if name=='warden_split':
            v += .22*sin(2*pi*(90*t+190*t*t))*sin(pi*u)**2
        samples.append(int(31000*v*min(1,i/28,(1-u)*60)))
    with wave.open(str(ROOT/'audio'/(name+'.wav')),'wb') as w:
        w.setparams((1,2,44100,0,'NONE','NONE'))
        w.writeframes(struct.pack('<%dh'%len(samples),*samples))
