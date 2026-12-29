"""Partition existing original wagon GLB into exact rigid breakaway assemblies.
No triangle is created/deleted. Preserve authored normals, tangents, UV, color,
materials and embedded images. Connectivity partition prevents slicing grille
bars or bumper components. Python/numpy/scipy, original vehicle only.
Usage: python split_wagon.py SOURCE.glb TARGET.glb
"""
import sys,struct,json,collections
from pathlib import Path
import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
src,dst=map(Path,sys.argv[1:]);raw=src.read_bytes()
n=struct.unpack_from('<I',raw,12)[0];doc=json.loads(raw[20:20+n]);blob=memoryview(raw)[28+n:]
assert len(doc['meshes'])==1 and len(doc['buffers'])==1
types={5126:'<f4',5125:'<u4',5123:'<u2',5121:'<u1',5122:'<i2',5120:'<i1'}
dims={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}
def read(aid):
 a=doc['accessors'][aid];v=doc['bufferViews'][a['bufferView']];off=v.get('byteOffset',0)+a.get('byteOffset',0)
 dt=types[a['componentType']];ds=dims[a['type']];assert 'byteStride' not in v
 return np.frombuffer(blob,dtype=dt,offset=off,count=a['count']*ds).reshape(-1,ds)
# The part pivot is original metre-frame position. Mesh vertex coordinates
# recentered about the pivot, so detached Rigidbody collision boxes are local.
pivots={
 'wagon_body':np.array([0.,0.,0.],dtype=np.float32),
 'front_bumper':np.array([0.,.50,-2.20],dtype=np.float32),
 'rear_bumper':np.array([0.,.50,2.16],dtype=np.float32),
 'headlight_left':np.array([-.62,.81,-2.20],dtype=np.float32),
 'headlight_right':np.array([.62,.81,-2.20],dtype=np.float32),
 'taillight_left':np.array([-.644,.82,2.18],dtype=np.float32),
 'taillight_right':np.array([.644,.82,2.18],dtype=np.float32),
}
names=list(pivots)
def classify(mat,lo,hi):
 c=(lo+hi)*.5;sz=hi-lo;x,y,z=c
 # Bumper/guard rubber and chrome, never painted body closure or exhaust.
 if mat in ('chrome','seal','black','plate','bolthead') and .375<y<.625:
  if z<-2.105 and hi[2]<-2.04 and lo[1]>.32 and hi[1]<.691:
   return 'front_bumper'
  if z>2.065 and lo[2]>2.015 and lo[1]>.32 and hi[1]<.665:
   return 'rear_bumper'
 # All headlamp ring/prism/glass and turn assembly components. Horizontal
 # grille chrome bars span >.9m, and remain on the main body.
 if mat in ('chrome','lamp','reflector','turn','bronze') and z<-2.10 and lo[2]<-2.12 and .625<y<.956 and abs(x)>.435 and sz[0]<.35 and sz[1]<.31:
  return 'headlight_left' if x<0 else 'headlight_right'
 if mat in ('chrome','tail','turn','red') and z>2.105 and hi[2]>2.135 and .68<y<.98 and abs(x)>.43 and sz[0]<.36 and sz[1]<.30:
  return 'taillight_left' if x<0 else 'taillight_right'
 return 'wagon_body'
out=bytearray();views=[];accessors=[]
def buf(data,target=None):
 while len(out)%4:out.append(0)
 d={'buffer':0,'byteOffset':len(out),'byteLength':len(data)}
 if target is not None:d['target']=target
 views.append(d);out.extend(data);return len(views)-1
def acc(a,ct,ty,target=34962,bounds=False,normalized=False):
 d={'bufferView':buf(a.tobytes(),target),'count':len(a),'componentType':ct,'type':ty}
 if bounds:d.update(min=a.min(axis=0).tolist(),max=a.max(axis=0).tolist())
 if normalized:d['normalized']=True
 accessors.append(d);return len(accessors)-1
for im in doc['images']:
 v=doc['bufferViews'][im['bufferView']];off=v.get('byteOffset',0)
 im['bufferView']=buf(blob[off:off+v['byteLength']])
groups=collections.defaultdict(list);counts=collections.Counter();old_count=0;part_mats=collections.defaultdict(collections.Counter)
for p in doc['meshes'][0]['primitives']:
 assert p.get('mode',4)==4
 vtx={k:read(a) for k,a in p['attributes'].items()};tri=read(p['indices']).reshape(-1,3)
 v=vtx['POSITION'];old_count+=len(tri)
 mat=doc['materials'][p['material']]['name']
 if mat in {'chrome','seal','black','plate','bolthead','lamp','reflector','turn','bronze','tail','red'}:
  # Merge equal positions for connectivity only, retain original authored UV/
  # normals and vertex IDs when producing each subset.
  q=np.rint(v*100000.).astype(np.int32)
  uniq,inv=np.unique(q,axis=0,return_inverse=True)
  mapped=inv[tri];edge_a=np.concatenate([mapped[:,0],mapped[:,1],mapped[:,2]])
  edge_b=np.concatenate([mapped[:,1],mapped[:,2],mapped[:,0]])
  graph=coo_matrix((np.ones(len(edge_a),np.uint8),(edge_a,edge_b)),shape=(len(uniq),len(uniq))).tocsr()
  nc,labels=connected_components(graph,directed=False)
  lo=np.full((nc,3),np.inf);hi=np.full((nc,3),-np.inf)
  np.minimum.at(lo,labels[inv],v);np.maximum.at(hi,labels[inv],v)
  label_parts=np.array([names.index(classify(mat,l,h)) for l,h in zip(lo,hi)],np.int32)
  part_idx=label_parts[labels[mapped[:,0]]]
 else:part_idx=np.zeros(len(tri),np.int32)
 for idx in np.unique(part_idx):
  name=names[int(idx)];tt=tri[part_idx==idx]
  ids,local_indices=np.unique(tt.reshape(-1),return_inverse=True)
  dtype='<u2' if len(ids)<65536 else '<u4'
  li=local_indices.astype(dtype)
  qp={'attributes':{},'material':p['material'],'mode':4}
  for k,arr in vtx.items():
   a=doc['accessors'][p['attributes'][k]]
   sub=np.ascontiguousarray(arr[ids])
   if k=='POSITION':
    sub=np.ascontiguousarray(sub-pivots[name],dtype=np.float32)
    assert np.allclose(sub[li.reshape(-1,3)]+pivots[name],arr[tt],atol=3e-7)
   else:assert np.array_equal(sub[li.reshape(-1,3)],arr[tt])
   qp['attributes'][k]=acc(sub,a['componentType'],a['type'],bounds=k=='POSITION',normalized=a.get('normalized',False))
  qp['indices']=acc(li,5123 if dtype=='<u2' else 5125,'SCALAR',34963)
  groups[name].append(qp);counts[name]+=len(tt);part_mats[name][mat]+=len(tt)
assert old_count==sum(counts.values())
assert all(counts[n]>50 for n in names)
meshes=[];nodes=[{'name':'wagon','children':list(range(1,len(names)+1))}]
for name in names:
 meshes.append({'name':name,'primitives':groups[name]})
 node={'name':name,'mesh':len(meshes)-1}
 if name!='wagon_body':node['translation']=pivots[name].tolist()
 nodes.append(node)
while len(out)%4:out.append(0)
doc.update(scenes=[{'nodes':[0]}],nodes=nodes,meshes=meshes,accessors=accessors,bufferViews=views,buffers=[{'byteLength':len(out)}])
j=json.dumps(doc,separators=(',',':')).encode();j+=b' ' *(-len(j)%4)
data=struct.pack('<4sII',b'glTF',2,28+len(j)+len(out))+struct.pack('<I4s',len(j),b'JSON')+j+struct.pack('<I4s',len(out),b'BIN\0')+out
dst.write_bytes(data)
print('Verified all',old_count,'authored triangles preserved; exact materials/UV/normals; pivot translation tolerance 3e-7m')
for name in names:print(name,counts[name],dict(part_mats[name]))
print('GLB bytes',len(data))
