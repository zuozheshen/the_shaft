"""Low-poly fabrication in metres. Local +Z faces the operator, +Y points up."""
from math import pi, sin, cos, sqrt, atan2
import json
import struct
from pathlib import Path
import numpy as np

ROOT = Path(__file__).resolve().parents[2]
MODELS = ROOT / 'assets/art/models'
PRINT = ROOT / 'assets/art/textures'
parts = {}
offset = np.zeros(3)
basis = np.eye(3)
# Finish index lives in UV.y, independent of paint colour and lighting.
METAL, RUBBER, PRESSED, PAPER = 1, 2, 3, 4
black, rubber, graphite = '141419', ('262323', RUBBER), '484443'
steel, zinc, old = ('797776', METAL), ('b0ae9f', METAL), 'aba18e'
primer, slate, ivory = '655043', '464951', 'afa588'


def matrix(yaw=0, pitch=0, roll=0):
    y,x,z = np.radians([yaw,pitch,roll])
    return (np.array([[cos(y),0,sin(y)],[0,1,0],[-sin(y),0,cos(y)]]) @
            np.array([[1,0,0],[0,cos(x),-sin(x)],[0,sin(x),cos(x)]]) @
            np.array([[cos(z),-sin(z),0],[sin(z),cos(z),0],[0,0,1]]))


def work(name, yaw=0, pitch=0, pos=(0,0,0)):
    global offset,basis,mesh
    offset,basis = np.array(pos),matrix(yaw,pitch)
    mesh = parts.setdefault(name, [[],[],[],[],[]])


def emit(points, color, light=False):
    p = np.array(points)
    a,b = p[1]-p[0],p[-1]-p[0]
    n = np.cross(a,b)
    length = np.linalg.norm(n)
    assert length > 1e-11
    normal = basis @ (n/length)
    first = len(mesh[0])
    tint, finish = color if isinstance(color,tuple) else (color,0)
    col = list(bytes.fromhex(tint))
    # UV.x isolates the lamp tubes.
    u,v,s,t = 2.0,0.0,min(.98,np.linalg.norm(a)/4),min(.98,np.linalg.norm(b)/4)
    if light:
        u += 4
    v += 2 * finish
    mesh[0].extend(p @ basis.T + offset)
    mesh[1].extend([normal]*len(p))
    mesh[2].extend([(u,v+t),(u+s,v+t),(u+s,v),(u,v)][:len(p)])
    mesh[3].extend([col+[255]]*len(p))
    mesh[4].extend([first,first+1,first+2])
    if len(p)==4:
        mesh[4].extend([first,first+2,first+3])


def box(x,y,z,w,h,d,c,angle=0,tilt=0,light=False):
    p = np.array([[-1,-1,-1],[1,-1,-1],[1,1,-1],[-1,1,-1],
                  [-1,-1,1],[1,-1,1],[1,1,1],[-1,1,1]]) * [w/2,h/2,d/2]
    if angle or tilt:
        p = p @ matrix(0,tilt,angle).T
    p += [x,y,z]
    for face in ([4,5,6,7],[1,0,3,2],[0,4,7,3],[5,1,2,6],[7,6,2,3],[0,1,5,4]):
        emit(p[face],c,light=light)


def pressing(x,y,z,w,h,d,c,bevel=.005,corner=.012):
    """Bent sheet-metal fascia. The bevel is a distinct strip of actual geometry."""
    def rim(inset,depth):
        a,b = w/2-inset,h/2-inset
        r = min(a*.85,b*.85,max(corner-inset,.001))
        ring = []
        for cx,cy,angle in [(a-r,b-r,0),(-a+r,b-r,90),(-a+r,-b+r,180),(a-r,-b+r,270)]:
            for step in (0,45,90):
                t = (angle+step)*pi/180
                ring.append((x+cx+r*cos(t),y+cy+r*sin(t),z+depth))
        return ring
    b=min(bevel,w*.12,h*.12,d*.65)
    rear,lip,front = rim(0,0),rim(0,d-b),rim(b,d)
    for i in range(len(front)):
        for lo,hi in [(rear,lip),(lip,front)]:
            emit([lo[i-1],lo[i],hi[i],hi[i-1]],c)
        emit([(x,y,z+d),front[i-1],front[i]],c)
        emit([(x,y,z),rear[i],rear[i-1]],c)


def rod(a,b,r,c,sides=10,light=False):
    axis = np.subtract(b,a,dtype=float)
    axis /= np.linalg.norm(axis)
    v = np.cross(axis,[0,0,1] if abs(axis[2])<.85 else [0,1,0])
    v *= r/np.linalg.norm(v)
    w = np.cross(axis,v)
    ring = [v*cos(i*2*pi/sides)+w*sin(i*2*pi/sides) for i in range(sides)]
    for i,p in enumerate(ring):
        q = ring[i-1]
        emit([a+q,a+p,b+p,b+q],c,light=light)
        emit([a,a+p,a+q],c,light=light)
        emit([b,b+q,b+p],c,light=light)


def bolt(x,y,z,r=.009,c=zinc):
    rod((x,y,z),(x,y,z+.003),r*1.33,graphite,8)
    rod((x,y,z+.003),(x,y,z+.008),r,c,6)
    box(x,y,z+.0086,r*1.47,r*.22,.001,black,angle=(x*997+y*193)%180)


def frame(x,y,z,w,h,b,d,c):
    for s in (-1,1):
        box(x+s*(w-b)/2,y,z,b,h-2*b,d,c)
        box(x,y+s*(h-b)/2,z,w,b,d,c)


def cable(points,r,c):
    for a,b in zip(points,points[1:]):
        rod(a,b,r,c,8)


def export(filename):
    blob = bytearray()
    doc = dict(asset=dict(version='2.0',generator='The Shaft / Station Works'),
               scene=0,scenes=[dict(nodes=list(range(len(parts))))],nodes=[],
               meshes=[],accessors=[],bufferViews=[])

    def data(values, dtype, kind, code):
        arr = np.asarray(values,dtype=dtype)
        a = dict(bufferView=len(doc['bufferViews']),componentType=code,count=len(arr),type=kind)
        if code==5121:
            a['normalized']=True
        if values is geom[0]:
            a.update(min=arr.min(axis=0).tolist(),max=arr.max(axis=0).tolist())
        doc['bufferViews'].append(dict(buffer=0,byteLength=arr.nbytes,byteOffset=len(blob)))
        doc['accessors'].append(a)
        blob.extend(arr.tobytes())
        blob.extend(b'\0'*(-len(blob)%4))
        return len(doc['accessors'])-1

    for i,(name,geom) in enumerate(parts.items()):
        att=dict(POSITION=data(geom[0],'<f4','VEC3',5126),NORMAL=data(geom[1],'<f4','VEC3',5126),
                 TEXCOORD_0=data(geom[2],'<f4','VEC2',5126),COLOR_0=data(geom[3],'u1','VEC4',5121))
        prim=dict(attributes=att,indices=data(geom[4],'<u4','SCALAR',5125))
        doc['meshes'].append(dict(name=name,primitives=[prim]))
        doc['nodes'].append(dict(name=name,mesh=i))
        print(name,len(geom[4])//3,'triangles')
    doc['buffers']=[dict(byteLength=len(blob))]
    desc=json.dumps(doc,separators=(',',':')).encode()
    desc+=b' '*(-len(desc)%4)
    head=struct.pack('<4sIII4s',b'glTF',2,28+len(desc)+len(blob),len(desc),b'JSON')
    (MODELS / filename).write_bytes(head+desc+struct.pack('<I4s',len(blob),b'BIN\0')+blob)
    parts.clear()
