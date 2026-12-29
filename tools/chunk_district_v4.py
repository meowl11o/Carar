"""Spatial split of district GLB, preserving every triangle and material.
Usage: python3 tools/chunk_district_v4.py district.glb output.glb
Each chunk shares original materials and image bufferViews. Godot can frustum
and shadow-cull an entire remote neighborhood with one mesh instance.
"""
from pathlib import Path
import sys,struct,json,collections
import numpy as np
CELL=48.0
if len(sys.argv)!=3:raise SystemExit('usage: script source.glb target.glb')
source,target=map(Path,sys.argv[1:]);raw=source.read_bytes()
magic,version,length=struct.unpack_from('<4sII',raw)
assert magic==b'glTF' and version==2 and length==len(raw)
jslen=struct.unpack_from('<I',raw,12)[0];doc=json.loads(raw[20:20+jslen]);blob=raw[28+jslen:]
assert len(doc['meshes'])==1 and len(doc['buffers'])==1
types={5126:'<f4',5125:'<u4',5123:'<u2',5121:'<u1'}
sizes={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}
def read(aid):
 a=doc['accessors'][aid];v=doc['bufferViews'][a['bufferView']];off=v.get('byteOffset',0)+a.get('byteOffset',0)
 dt=types[a['componentType']];n=sizes[a['type']];assert 'byteStride' not in v
 return np.frombuffer(blob,dtype=dt,offset=off,count=a['count']*n).reshape(-1,n)
out=bytearray();views=[];accessors=[]
def buf(data,target=None):
 while len(out)%4:out.append(0)
 d={'buffer':0,'byteOffset':len(out),'byteLength':len(data)}
 if target is not None:d['target']=target
 views.append(d);out.extend(data);return len(views)-1
def acc(a,ct,ty,target=34962,bounds=False):
 d={'bufferView':buf(a.tobytes(),target),'count':len(a),'componentType':ct,'type':ty}
 if bounds:d.update(min=a.min(axis=0).tolist(),max=a.max(axis=0).tolist())
 accessors.append(d);return len(accessors)-1
# Materials refer to images by index; preserve exact image sequence / bytes.
for im in doc['images']:
 v=doc['bufferViews'][im['bufferView']];off=v.get('byteOffset',0)
 im['bufferView']=buf(blob[off:off+v['byteLength']])
groups=collections.defaultdict(list);old_count=new_count=0;oldverts=newverts=0
attrs=['POSITION','NORMAL','TEXCOORD_0','COLOR_0']
assert all(a in doc['meshes'][0]['primitives'][0]['attributes'] for a in attrs)
for p in doc['meshes'][0]['primitives']:
 assert p.get('mode',4)==4
 vtx={k:read(a) for k,a in p['attributes'].items()}
 tri=read(p['indices']).reshape(-1,3);v=vtx['POSITION'];old_count+=len(tri);oldverts+=len(v)
 centroid=v[tri].mean(axis=1)
 cells=np.floor((centroid[:,[0,2]]+CELL*.5)/CELL).astype(np.int32)
 uniq,inv=np.unique(cells,axis=0,return_inverse=True)
 for i,c in enumerate(uniq):
  tt=tri[inv==i];ids,idx=np.unique(tt.reshape(-1),return_inverse=True)
  dtype='<u2' if len(ids)<65536 else '<u4'
  idx=idx.astype(dtype); newverts+=len(ids);new_count+=len(tt)
  q={'attributes':{},'material':p['material'],'mode':4}
  for k,arr in vtx.items():
   a=doc['accessors'][p['attributes'][k]]
   sub=np.ascontiguousarray(arr[ids]);assert np.array_equal(sub[idx.reshape(-1,3)],arr[tt])
   q['attributes'][k]=acc(sub,a['componentType'],a['type'],bounds=k=='POSITION')
  q['indices']=acc(idx,5123 if dtype=='<u2' else 5125,'SCALAR',34963)
  groups[tuple(c.tolist())].append(q)
assert old_count==new_count
meshes=[];nodes=[{'name':'district','children':list(range(1,len(groups)+1))}]
for (x,z),p in sorted(groups.items()):
 name=f'District_Cell_{x:+d}_{z:+d}'.replace('+','p').replace('-','m')
 meshes.append({'name':name,'primitives':p});nodes.append({'name':name,'mesh':len(meshes)-1})
while len(out)%4:out.append(0)
doc.update(scenes=[{'nodes':[0]}],nodes=nodes,meshes=meshes,accessors=accessors,bufferViews=views,buffers=[{'byteLength':len(out)}])
j=json.dumps(doc,separators=(',',':')).encode();j+=b' ' *(-len(j)%4)
result=struct.pack('<4sII',b'glTF',2,28+len(j)+len(out))+struct.pack('<I4s',len(j),b'JSON')+j+struct.pack('<I4s',len(out),b'BIN\0')+out
target.write_bytes(result)
print('Validated',old_count,'exact triangles;',oldverts,'->',newverts,'vertices;',len(groups),'spatial cells;',len(doc['materials']),'shared materials;',len(result),'GLB bytes')

