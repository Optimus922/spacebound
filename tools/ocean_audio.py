"""Original Thalune audio, rendered with Tidewake's synthesis primitives."""
from soundtrack import TAU, RATE, chirp, clock, env, export, hz, noise, np, place, rng


def coast():
    t = clock(18.125)
    waves = np.zeros((len(t), 2))
    for channel in range(2):
        swash = (.53 + .32*np.sin(t*TAU/6 + .14*channel) + .13*np.sin(t*TAU/3.6))
        waves[:, channel] = noise(t, 240)*.65 + swash*(noise(t, 1460)+noise(t, 6800)*swash*.48)
    k = RATE//8
    waves[:k] = waves[-k:] + (waves[:k]-waves[-k:])*np.linspace(0, 1, k)[:, None]
    export('surf', waves[:-k], .52, True)
    t = clock(.68)
    export('splash', (noise(t, 1600)*.65+noise(t, 5300)*.4+chirp(t, 180, 52, .07))*env(t,.014,.11), .66)
    t = clock(.72)
    out = np.zeros(len(t))
    for i in range(11):
        u = np.maximum(t-rng.uniform(.01,.45), 0)
        f = rng.uniform(300, 1100)
        out += chirp(u, f, f*1.8, .052)*env(u,.002,.032)
    export('bubbles', out, .52)


def current():
    # Twelve long swells, with open voicings, uneven pulses and reflected pings.
    bed = np.zeros((RATE*96, 2))
    chords = [(38,45,53,64),(34,41,50,60),(41,48,57,64),(36,43,52,62),
              (31,43,53,58),(33,45,52,59),(38,45,53,60),(41,48,55,62),
              (34,46,53,60),(36,43,52,57),(31,43,50,58),(33,40,55,62)]
    for i, chord in enumerate(chords):
        for j,key in enumerate(chord):
            t = clock(11)
            phase = TAU*hz(key)*t + .21*np.sin(1.4*t+j)
            pad = np.sin(phase)+.54*np.sin(phase*1.002)+.13*np.sin(phase*3)
            place(bed, i*8+j*.12, pad*np.sin(t*np.pi/11)**2*(.31-.047*j), (j-1.5)*.25)
        for j,beat in enumerate([0,1.75,3.25,5,5.75,7.25]):
            if (i+3*j)%5==0:
                continue
            t = clock(3.4)
            freq = hz(chord[(j+2*i)%3+1]+(12 if j%3 else 0))
            phase = TAU*t*freq
            pluck = (np.sin(phase)+.22*np.sin(2.013*phase)*np.exp(-4*t))*env(t,.012,.49)
            place(bed, i*8+beat, .42*pluck, .55*np.sin(j*4+i))
    delay = np.roll(bed[:,::-1], int(.73*RATE), axis=0)
    export('blue_current', np.tanh(bed+delay*.28), .62, True)


if __name__=='__main__':
    coast()
    current()
