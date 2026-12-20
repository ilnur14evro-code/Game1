"""Generate seamless material maps for the village. Run from repository root."""
import numpy as np
from PIL import Image

rng = np.random.default_rng(42)
size = 1024
y, x = np.indices((size,size)) / size

def noise(cols, rows=None):
    rows = rows or cols
    a = rng.normal(size=(rows,cols))
    u,v = x*cols,y*rows
    i,j = u.astype(int), v.astype(int)
    f,g = u-i,v-j
    f,g = f*f*(3-2*f),g*g*(3-2*g)
    return sum(a[(j+b)%rows,(i+c)%cols]*(f if c else 1-f)*(g if b else 1-g)
               for b in range(2) for c in range(2))

def save(name, value):
    Image.fromarray(np.uint8(np.clip(value,0,255))).save('art/'+name+'.png')

grain = rng.normal(size=x.shape)
fine = noise(210)
mottle = noise(9)*10+noise(24)*8+noise(74)*6
save('plaster',211+mottle+grain*12+fine*5)
save('soil',178+mottle*1.6+noise(5)*12+fine*15+grain*24)
tire = np.minimum(abs(x-.34),abs(x-.66))+.009*noise(6)
edge = np.clip((tire-.05)*18,0,1)
road = 190+edge*19+noise(48,5)*9+grain*16+fine*9+mottle
road += (fine>1.55)*32 - (fine<-1.6)*38
save('road',road)
joint = (y*13+noise(14,32)*.009)%1
save('boards',214+mottle*.55+grain*6+noise(7,300)*10-85*(joint<.035)+22*(joint>.94))
save('zinc',187+mottle*.5+grain*5+noise(96,5)*6+np.sin(x*32*np.pi)*24)
row = np.floor(y*20).astype(int)
brick = (x*8+row*.5)%1
save('brick',np.where((brick<.04)|((y*20)%1<.1),213,155+rng.normal(size=(20,8))[row,((x*8+row*.5)%8).astype(int)]*20)+grain*9+mottle*.6)
