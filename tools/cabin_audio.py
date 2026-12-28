"""Windowlight. A quiet original 72 s interior loop, no samples."""
from soundtrack import RATE, TAU, clock, env, export, hz, np, place


def windowlight():
    # Six-second phrases. Two soft reeds move under a felt keyboard.
    voicings = [(41,48,57,64),(40,48,55,62),(38,45,53,60),(34,46,53,60),
                (36,43,52,62),(33,45,55,60),(34,41,50,57),(43,50,58,65),
                (41,48,57,60),(38,45,52,60),(31,43,53,58),(36,43,50,64)]
    tune = [[(0,69),(3,72),(4,67),(7,64)],[(2,62),(5,67)],[(1,65),(4,69),(6,72)],
            [(0,74),(1,72),(5,65)],[(2,64),(4,67),(7,62)],[(1,60),(6,64)],
            [(0,65),(4,62),(5,69),(7,70)],[(2,67),(6,62)],[(1,60),(3,64),(6,69)],
            [(0,67),(5,60)],[(2,58),(5,62),(6,65)],[(0,64),(3,62)]]
    bed=np.zeros((RATE*72,2))
    for j,chord in enumerate(voicings):
        for k,key in enumerate(chord):
            t=clock(9.5)
            p=TAU*hz(key)*t
            reeds=np.sin(p+.14*np.sin(1.7*t+k))+.38*np.sin(p*1.0022)+.12*np.sin(p*2)
            place(bed,6*j-2+k*.091,reeds*(.14-.018*k)*np.sin(t*np.pi/9.5)**2,(k-1.5)*.24)
        for pulse,key in tune[j]:
            t=clock(5.6)
            p=TAU*hz(key)*t
            felt=(np.sin(p)+.37*np.sin(2.002*p)*np.exp(-1.8*t)+.12*np.sin(3.011*p)*np.exp(-5*t))
            place(bed,j*6+.75*pulse,felt*env(t,.016,.86)*.31,np.sin(.4*j+pulse)*.26)
    out=bed.copy()
    for i,delay in enumerate([.097,.231,.456,.94]):
        out+=np.roll(bed[:,::-1],round(RATE*delay),axis=0)*(.14-i*.026)
    export("windowlight",np.tanh(out),.59,True)


if __name__=="__main__":
    windowlight()
