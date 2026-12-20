import wave,random,math,struct
rand=random.Random(44)
with wave.open('art/shot.wav','wb') as audio:
    audio.setparams((1,2,22050,0,'NONE',''))
    frames=[]
    low=0
    for i in range(11025):
        t=i/22050
        n=rand.uniform(-1,1)
        low=.68*low+.32*n
        v=.46*n*math.exp(-100*t)+.85*low*math.exp(-12*t)+.4*math.sin(380*t+24*math.sin(t*7))*math.exp(-21*t)
        frames.append(struct.pack('<h',int(29500*min(1,max(-1,v)))))
    audio.writeframes(b''.join(frames))
