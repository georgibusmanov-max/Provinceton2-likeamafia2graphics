"""Original generic QA-only model, not any private town or production asset."""
import json, struct
from pathlib import Path
out=Path(__file__).parent/'generated';out.mkdir(exist_ok=True)
buf=bytearray();views=[];access=[];meshes=[];nodes=[]
def put(raw,target,component,count,typ,minimum=None,maximum=None):
    while len(buf)%4:buf.append(0)
    off=len(buf);buf.extend(raw);i=len(views);views.append(dict(buffer=0,byteOffset=off,byteLength=len(raw),target=target))
    a=dict(bufferView=i,componentType=component,count=count,type=typ)
    if minimum is not None:a.update(min=minimum,max=maximum)
    access.append(a);return len(access)-1
def add(name,v,f,mat):
    pos=put(struct.pack('<'+'f'*(len(v)*3),*(x for p in v for x in p)),34962,5126,len(v),'VEC3',[min(p[i] for p in v) for i in range(3)],[max(p[i] for p in v) for i in range(3)])
    ix=put(struct.pack('<'+'H'*(len(f)*3),*(x for p in f for x in p)),34963,5123,len(f)*3,'SCALAR')
    meshes.append(dict(name=name,primitives=[dict(attributes={'POSITION':pos},indices=ix,material=mat)]));nodes.append(dict(name=name,mesh=len(meshes)-1))
def plane(name,x0,x1,y,z0,z1,mat):
    add(name,[(x0,y,z0),(x1,y,z0),(x1,y,z1),(x0,y,z1)],[(0,2,1),(0,3,2)],mat)
plane('Terrain_fixture',-20,20,0,-12,12,0)
plane('Road_fixture',-16,16,.12,-2,2,1)
plane('River_fixture',-16,16,.35,6,9,2)
v=[(x,y,z) for x in (7.5,9.5) for y in (.12,3.12) for z in (-2,2)]
f=[(0,1,3),(0,3,2),(4,6,7),(4,7,5),(0,4,5),(0,5,1),(2,3,7),(2,7,6),(0,2,6),(0,6,4),(1,5,7),(1,7,3)]
add('Building_fixture',v,f,3)
while len(buf)%4:buf.append(0)
mats=[dict(pbrMetallicRoughness=dict(baseColorFactor=c,roughnessFactor=.9,metallicFactor=0),doubleSided=True) for c in ([.3,.4,.24,1],[.3,.3,.3,1],[.12,.3,.5,1],[.62,.55,.44,1])]
doc=dict(asset=dict(version='2.0'),scene=0,scenes=[dict(nodes=list(range(len(nodes))))],nodes=nodes,meshes=meshes,materials=mats,buffers=[dict(byteLength=len(buf))],bufferViews=views,accessors=access)
raw=json.dumps(doc,separators=(',',':')).encode();raw+=b' '*(-len(raw)%4)
data=struct.pack('<4sII',b'glTF',2,12+8+len(raw)+8+len(buf))+struct.pack('<I4s',len(raw),b'JSON')+raw+struct.pack('<I4s',len(buf),b'BIN\0')+buf
(out/'world.glb').write_bytes(data)
(out/'runtime_config.json').write_text(json.dumps(dict(expected_meshes=4,spawn=[-6,.4,0],yaw=-1.570796,probes=[[-6,.12,0],[0,.12,0],[6,.12,0],[0,0,7]],walk_direction=[1,0,0],walk_frames=240,min_travel=12.7,max_travel=13.4)))
