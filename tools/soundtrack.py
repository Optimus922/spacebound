"""Tidewake original scores and foley. Python + NumPy + FFmpeg/libvorbis.

No input audio, instrument banks, MIDI, or network requests. Render from any cwd.
"""
import os
import subprocess
import wave
from pathlib import Path

import numpy as np

OUT = Path(__file__).resolve().parents[1] / "game" / "audio"
OUT.mkdir(exist_ok=True)
RATE = 32000
TAU = 2 * np.pi
rng = np.random.default_rng(73109)


def clock(seconds):
    return np.arange(round(seconds * RATE), dtype=np.float64) / RATE


def hz(key):
    return 440 * 2 ** ((key - 69) / 12)


def noise(t, rate):
    # Aperiodic, band-limited by linear interpolation between control points.
    n = int(t[-1] * rate) + 2
    return np.interp(t * rate, np.arange(n), rng.standard_normal(n))


def env(t, attack, decay):
    return (1 - np.exp(-t / attack)) * np.exp(-t / decay)


def chirp(t, start, end, tau):
    phase = end*t + (start-end)*tau * (1-np.exp(-t/tau))
    return np.sin(TAU * phase)


def place(buf, seconds, sig, pan=0):
    i = round(seconds * RATE) % len(buf)
    stereo = sig[:, None] * np.sqrt([1-pan, 1+pan])
    n = min(len(buf)-i, len(sig))
    buf[i:i+n] += stereo[:n]
    if n < len(sig):
        buf[:len(sig)-n] += stereo[n:]


def export(name, samples, peak, loop=False):
    samples -= samples.mean(axis=0)
    if not loop:
        fade = min(480, len(samples)//4)
        samples[-fade:] *= np.linspace(1, 0, fade)
        samples[:32] *= np.linspace(0, 1, 32)
    samples *= peak / np.max(np.abs(samples))
    assert np.isfinite(samples).all() and np.std(samples) > .003
    if loop:
        subprocess.run([os.getenv("FFMPEG", "ffmpeg"), "-v", "error", "-y", "-f", "f32le", "-ar", str(RATE),
                        "-ac", "2", "-i", "-", "-c:a", "libvorbis", "-q:a", "5",
                        "-map_metadata", "-1", str(OUT / (name+".ogg"))],
                       input=samples.astype("<f4").tobytes(), check=True)
    else:
        with wave.open(str(OUT / (name+".wav")), "wb") as fh:
            fh.setparams((1, 2, RATE, 0, "NONE", ""))
            fh.writeframes((samples*32767).astype("<i2").tobytes())


def chime(t, f, glass):
    partials = [(1, 1, .94), (2.003, .31, .43), (3.98, .14, .19),
                (5.41, .07, .12)] if glass else [
                    (1, 1, .49), (2.001, .35, .24), (3, .13, .11), (4, .08, .047)]
    return sum(a * env(t, .006, d) * np.sin(TAU * t * f * k)
               for k, a, d in partials)


# Original lead phrases in eighth-note subdivisions (onset, pitch, emphasis).
# Six pulses along the shore, five pairs in the orbit of the ice moon.
SHORE = [
    [(0, 69, 1), (2, 76, .65), (3, 74, .92), (5, 71, .55)],
    [(1, 66, .85), (3, 69, .72)],
    [(0, 64, .76), (2, 71, .6), (3, 73, .9), (4, 76, .64)],
    [(1, 69, .89), (4, 66, .5)],
    [(0, 71, .9), (1, 74, .64), (3, 78, .86), (5, 76, .7)],
    [(1, 73, .73), (2, 69, .48), (4, 71, .86)],
    [(0, 64, .75), (3, 66, .78), (4, 69, .58)],
    [(0, 62, .96), (5, 64, .41)],
]
FROST = [
    [(0, 78, .78), (3, 73, .7), (6, 68, .93), (8, 71, .52)],
    [(2, 76, .82), (7, 73, .63)],
    [(0, 66, .9), (3, 69, .49), (4, 71, .64), (8, 80, .67)],
    [(1, 76, .76), (6, 68, .55)],
    [(0, 73, .97), (2, 80, .56), (5, 78, .77), (8, 76, .5)],
    [(3, 71, .91), (4, 69, .64), (7, 64, .82)],
    [(1, 68, .69), (4, 73, .64), (7, 75, .74)],
    [(0, 66, .96), (6, 78, .41)],
]


def score(ice):
    chords = ([(30, 49, 57, 64, 68), (35, 51, 57, 61, 66),
               (33, 52, 59, 61, 68), (28, 52, 56, 59, 66),
               (37, 52, 59, 63, 68), (26, 49, 57, 61, 64),
               (35, 54, 57, 63, 68), (30, 49, 56, 61, 64)] if ice else
              [(38, 54, 57, 64, 71), (35, 50, 57, 61, 66),
               (33, 52, 59, 61, 64), (30, 52, 57, 61, 69),
               (31, 50, 59, 62, 69), (38, 54, 57, 61, 64),
               (28, 50, 55, 59, 66), (33, 52, 57, 59, 62)])
    bar, steps = (3.75, 10) if ice else (2.5, 6)
    unit = bar / steps
    mix = np.zeros((round(bar*32*RATE), 2))
    pluck = clock(4.7 if ice else 2.4)
    for i in range(32):
        start = i * bar
        section, phrase = divmod(i, 8)
        chord = chords[phrase]
        t = clock(bar * 1.65)
        for j, pitch in enumerate(chord):
            f = hz(pitch)
            phase = TAU*t*f + .19*np.sin(TAU*t*(.47+j*.025))
            pad = (np.sin(phase) + .46*np.sin(phase*1.002) + .16*np.sin(2*phase))
            pad *= np.sin(np.pi*t / (bar*1.65))**2
            place(mix, start-bar*.24 + j*.032, pad*(.32 if j else .62), (j-2)*.29)
        line = (FROST if ice else SHORE)[phrase]
        for n, (step, key, gain) in enumerate(line):
            if section == 1 and n % 2 == 1:
                continue
            if section == 3 and phrase in (1, 3, 6, 7) and n > 0:
                continue
            if section == 2 and n == 1:
                key = chord[-1] + 12
            accent = chime(pluck, hz(key), ice) * gain * (.87 if ice else 1.08)
            place(mix, start+unit*step, accent, .22*np.sin(i*3+n))
            if section in (1, 2) and n == 0:
                place(mix, start+unit*(step+1.5), chime(pluck,hz(chord[2]+12),not ice)*.36, .52)
        for j in ([1, 5, 8] if ice else [0, 1, 2, 4, 5]):
            note = chord[1+(i+j*3)%4]
            place(mix, start+unit*j+.02, chime(pluck, hz(note), False)*.32, -.47)
        if section in (1, 2) or (not ice and section == 0):
            t = clock(.55)
            for j in ([0, 6] if ice else [0, 3]):
                place(mix, start+j*unit, chirp(t,110,52,.037)*env(t,.008,.125)*.64)
                place(mix, start+(j+1.5)*unit, noise(t,5200)*env(t,.005,.047)*.083, .43)
    # Circular delay taps and overlapping note tails avoid a restart gap.
    dry = mix.copy()
    for delay, amplitude in [(1.5,.22), (2.25,.13), (4.5,.075), (.127,.105), (.212,.082)]:
        mix += np.roll(dry[:, ::-1], round(RATE*delay*unit), axis=0)*amplitude
    export("glass_orbit" if ice else "red_canopy", np.tanh(mix*.52), .67, True)


def atmosphere():
    for name, low, high, width in [
        ("leaves", 135, 1800, .21), ("rain", 700, 11000, .72),
        ("polar", 95, 495, .34), ("sleet", 270, 6400, .27),
        ("depth", 48, 145, .19), ("jet", 150, 2400, .36), ("drill", 240, 3300, .19)
    ]:
        length = 3 if name in ("jet","drill") else 18
        t = clock(length)
        buf = np.zeros((len(t),2))
        for channel in range(2):
            wind = noise(t,low)+noise(t,high)*width
            if name in ("polar","sleet","depth"):
                wind += np.sin(TAU*t*(218 if name!="depth" else 83)+np.sin(t*2)*4)*.26
            if name in ("drill","jet"):
                wind += np.sin(TAU*t*(184 if name=="drill" else 79)+.75*np.sin(t*67))*.94
            else:
                wind *= .8+.15*np.sin(t*TAU/6)+.19*np.sin(t*TAU/9+channel)
            # Crossfade an independent short extension across the endpoint.
            k = RATE//8
            blend = np.linspace(0,1,k)
            wind[:k] = wind[:k]*blend + wind[-k:]*(1-blend)
            # Keep the blended head. The last retained sample precedes wind[-k].
            buf[:,channel] = wind
        buf = buf[:-RATE//8]
        for _ in range({"rain":520,"sleet":86,"depth":7,"leaves":14}.get(name,0)):
            dt = clock(.65)
            freq = rng.uniform(600,2600)
            if name == "leaves":
                signal = chirp(dt,freq,freq*1.37,.054)*env(dt,.022,.069)
            elif name == "depth":
                signal = chirp(dt,freq*.29,freq*.6,.014)*env(dt,.003,.115)
            else:
                signal = np.sin(TAU*freq*dt)*env(dt,.0009,.014 if name=="rain" else .067)
            place(buf, rng.uniform(0,length), signal*rng.uniform(.15,.92), rng.uniform(-.93,.93))
        export(name, buf, .49, True)


def effects():
    def write(name, sig, peak=.72):
        export(name, sig, peak)

    # Separate transients for shoes, fracture, placement and bullet ricochet.
    for material, f, grain, ring in [
        ("soil", 86, 1350, .019), ("rock", 184, 3300, .052),
        ("wood", 279, 920, .073), ("metal", 617, 6100, .158),
        ("glass", 1140, 8700, .221), ("snow", 125, 6300, .023)
    ]:
        t = clock(.66)
        dust = noise(t,grain)
        body = chirp(t,153,65,.024)*env(t,.002,.045)
        tone = sum(np.sin(TAU*f*t*k)*a for k,a in [(1,1),(1.59,.47),(2.32,.25)])
        crunch = dust*env(t,.003,.079)*(.61+.39*np.cos(t*151))
        write("step_"+material, body + crunch*(1.32 if material=="snow" else .65)
              + tone*env(t,.002,ring)*.49, .48)
        write("hit_"+material, tone*env(t,.001,ring)*.92+crunch+body*.63)
        write("lay_"+material, body*1.4 + tone*env(t,.005,ring*.59)*.64 +
              np.roll(crunch,round(RATE*.05))*.55)
        fragments = crunch.copy()
        for n in range(8):
            bit = (dust*.42 + np.sin(TAU*t*f*rng.uniform(1.1,3.1)))*env(t,.001,ring*.51)
            fragments += np.roll(bit, round(RATE*rng.uniform(0,.19))) * (1-n*.089)
        write("break_"+material, fragments+body)
    t = clock(.65)
    write("ion", chirp(t,1520,102,.049)*env(t,.001,.084) +
          chirp(t,185,51,.036)*env(t,.003,.125)*1.1+noise(t,8900)*np.exp(-t*87)*.58,.86)
    write("hurt", (np.sin(TAU*t*97+np.sin(t*122)*4)+noise(t,680)*.8)*env(t,.001,.1))
    write("jump", chirp(t,74,311,.09)*env(t,.008,.064)+noise(t,900)*env(t,.014,.093))
    write("bounce", chirp(t,155,730,.073)*env(t,.002,.12))
    write("switch", chirp(t,650,430,.013)*env(t,.001,.022),.46)
    write("deny", chirp(t,194,95,.053)*env(t,.002,.086))
    for flying in [False,True]:
        for event, base, end, decay in [
                ("call",147,261,.24), ("wound",325,173,.078), ("fall",256,54,.175)]:
            if flying:
                sig = chirp(t,base*3,end*2,.105)*(1+.64*np.sin(t*66))
                sig += .4*chirp(t,base*5,end*3,.11)+.36*noise(t,3200)
            else:
                sig = np.tanh(chirp(t,base,end,.088)*2 + .53*noise(t,420))
                sig *= .7+.3*np.sin(t*155+np.sin(t*14)*5)
            write(("ray_" if flying else "shell_")+event, sig*env(t,.011,decay))
    t = clock(1.7)
    for i,key in enumerate([66,69,73,80]):
        write("key%d" % i, chime(t,hz(key),True))
    for name,keys in {"heal":[62,69,74], "craft":[67,71,79], "signal":[66,73,68,80],
                      "recall":[81,73,69,66], "reward":[54,61,69,76,80,85]}.items():
        write(name, sum(np.roll(chime(t,hz(k),True)*np.exp(-t*2.5),i*3800)
                        for i,k in enumerate(keys)))
    t = clock(3.6)
    write("launch", (noise(t,215)*.6+chirp(t,47,348,1.54)+noise(t,2400)*t*.21)
          *np.sin(np.pi*np.minimum(1,t/2.35))**2)
    write("thunder", (noise(t,82)+noise(t,270)*.34+noise(t,1390)*np.exp(-t*6))
          * (env(t,.012,.7)+np.roll(env(t,.19,.85),18400)*.72))
    write("shard", sum(chime(t,hz(68+j*3),True)*np.roll(env(t,.01,.48),j*1700)
                      for j in range(6)) + noise(t,430)*env(t,.32,.52)*.32)


if __name__ == "__main__":
    score(False)
    score(True)
    atmosphere()
    effects()
    print("Rendered",len(list(OUT.glob("*.ogg"))),"loops and",len(list(OUT.glob("*.wav"))),"cues")
