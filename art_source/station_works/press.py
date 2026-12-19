"""Bake contact, edge and runoff masks for the four walls. No text or fonts."""
from PIL import Image, ImageDraw, ImageFilter
import numpy as np
from fabric import PRINT, parts


def relief(name, normal, right):
    # Orthographic relief of the fittings looking out from the operator's chair.
    depth = Image.new('L',(1024,768))
    pen = ImageDraw.Draw(depth)
    panels = []
    for group, (verts,_,_,_,triangles) in parts.items():
        if group not in (name,'Trunking'):
            continue
        p = np.asarray(verts)
        distance = p @ normal
        q = np.stack([512 + p @ right * 300, 760 - p[:,1]*300],axis=-1)
        for tri in np.reshape(triangles,(-1,3)):
            d = distance[tri].mean()
            if 1.18 < d < 1.69:
                panels.append((round((1.69-d)*490),tuple(map(tuple,q[tri].round().astype(int)))))
    # The three original cabinets also block sky light behind their mountings.
    for (x,y,w,h) in {'Console':[(0,1.72,2.39,1.31)],
                      'Archive':[(0,1.33,2.34,1.57)],
                      'Routing':[(0,2.02,1.64,.57),(0,.88,1.5,1.53)]}.get(name,[]):
        a,b=512+x*300,760-y*300
        pen.rectangle((a-w*150,b-h*150,a+w*150,b+h*150),fill=82)
    for d,t in sorted(panels,key=lambda p:p[0]):
        pen.polygon(t,d)
    return depth


def noise(rng,w,h):
    im=Image.fromarray(rng.integers(0,256,(h,w),dtype=np.uint8))
    return np.asarray(im.resize((1024,768),Image.Resampling.BICUBIC),dtype=np.float32)/255-.5


def print_run():
    # Contact darkening uses local height differences. Long vertical streaks collect
    # downstream of ledges and couplings, with a much narrower highlight on the lip.
    rng=np.random.default_rng(3107)
    out=Image.new('RGB',(2048,1536))
    for n,(name,d,u) in enumerate([('Console',(0,0,-1),(1,0,0)),('Landing',(0,0,1),(-1,0,0)),
                                   ('Archive',(-1,0,0),(0,0,-1)),('Routing',(1,0,0),(0,0,1))]):
        depth=relief(name,d,u)
        z=np.asarray(depth,dtype=np.float32)
        occlusion=np.zeros_like(z)
        worn=np.zeros_like(z)
        for width,weight in [(1,.38),(4,.34),(13,.28),(32,.22)]:
            surroundings=np.asarray(depth.filter(ImageFilter.GaussianBlur(width)),dtype=np.float32)
            occlusion+=weight*np.clip((surroundings-z)/(width*1.21+1.5),0,1)
            if width<=4:
                worn+=weight*np.clip((z-surroundings)/(width+2.5),0,1)
        fine=noise(rng,1024,768)
        patch=noise(rng,19,18)
        grit=noise(rng,288,160)
        stain=noise(rng,356,8)+.49*noise(rng,91,5)
        wash=np.zeros_like(z)
        for i in range(1,len(z)):
            wash[i]=np.maximum(wash[i-1]*.962,occlusion[i])
        dirt=patch*.34+grit*.14+fine*.19+stain*(.062+wash*.22)+.11*noise(rng,74,39)
        scuff=worn*np.clip(grit+fine*.93+patch+.29,0,1)
        channels=[.5+dirt,scuff*.76,1-np.clip(occlusion*.86+wash*.054,0,.79)]
        out.paste(Image.fromarray(np.uint8(np.clip(np.stack(channels,axis=2)*255,0,255))),(1024*(n%2),768*(n//2)))
    out.save(PRINT/'station_prints.png')
