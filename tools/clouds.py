"""Generate an original equirectangular late autumn sky."""
import numpy as np
from PIL import Image
rng=np.random.default_rng(358)
h,w=1024,2048
y,x=np.indices((h,w),dtype=np.float32)
height=np.cos(y*np.pi/h)
azimuth=2*np.pi*x/w
radius=np.sqrt(1-height**2)/(.06+np.maximum(height,0))
u,v=radius*np.sin(azimuth),radius*np.cos(azimuth)
def field(step):
    a=rng.standard_normal((256,256)).astype('float32')
    xx,yy=u*step,v*step
    i,j=np.floor(xx).astype(int),np.floor(yy).astype(int)
    f,g=xx-i,yy-j
    f=f*f*(3-2*f)
    g=g*g*(3-2*g)
    return sum(a[(j+b)%256,(i+c)%256]*(f if c else 1-f)*(g if b else 1-g) for b in range(2) for c in range(2))
cloud=sum(.61**i*field(2**i*.9) for i in range(7))
mix=np.clip((cloud+.4)*.69,0,1)*np.clip(height*7,0,1)
vertical=np.maximum(height,0)**.46
sky=np.stack([base+(top-base)*vertical for base,top in zip([230,222,203],[52,94,135])],axis=-1)
tint=np.array([225,225,222])-np.maximum(0,cloud-.55)[:,:,None]*21
rgb=sky+(tint-sky)*mix[:,:,None]
Image.fromarray(np.uint8(np.clip(rgb,0,255))).save('art/horizon.jpg',quality=94)
