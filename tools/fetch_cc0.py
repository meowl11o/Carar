"""Fetch only selected CC0 Poly Haven scene resources via its documented public API.
Official license: https://polyhaven.com/en/license ; API: https://polyhaven.com/our-api.
Run from project root. Retention and author attribution in asset_sources.json.
No network is needed for delivered game or source archives."""
from pathlib import Path
import urllib.request,json,time,concurrent.futures,shutil,hashlib,sys
ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'project'/'art'/'scans'; RAW=ROOT/'sys'/'model_cc0'
OUT.mkdir(parents=True,exist_ok=True);RAW.mkdir(parents=True,exist_ok=True)
HEAD={'User-Agent':'My Spring Carar game development - selected CC0 visual assets'}
def request(url,n=3):
 for i in range(n):
  try:return urllib.request.urlopen(urllib.request.Request(url,headers=HEAD),timeout=40).read()
  except Exception as e:
   if i==n-1:raise
   time.sleep(.8+i*1.6)
def metadata(k):return json.loads(request('https://api.polyhaven.com/files/'+k))
def choice(q,name,size,formats):
 d=q.get(name,{})
 for sz in [size,'1k','2k','4k']:
  dd=d.get(sz,{})
  for fmt in formats:
   if fmt in dd and 'url' in dd[fmt]:return dd[fmt]
 return None
def download(info,path):
 path.parent.mkdir(parents=True,exist_ok=True)
 if path.exists() and path.stat().st_size==info.get('size',-1):return
 data=request(info['url']);assert len(data)==info.get('size',len(data))
 path.write_bytes(data)
 return
TEX={'grass':'grass_ground','drygrass':'withered_grass','earth':'grass_path_3','forest':'forest_ground_04','gravel':'gravel_ground_01','asphalt':'asphalt_02','sand':'damp_beach_sand','wood':'wooden_rough_planks','planks':'wood_plank_wall','paintwood':'wood_peeling_paint_weathered','concrete':'concrete_floor_worn_02','roof':'corrugated_iron_02','brick':'brick_wall_08','bark':'bark_brown_01','leather':'brown_leather','dashwood':'dark_wood','plaster':'blue_plaster_wall'}
MODELS={'pine':'pine_tree_01','fir':'fir_tree_01','smalltree':'tree_small_02','grassmodel':'grass_medium_01','bush':'shrub_01'}
sky='kloofendal_38d_partly_cloudy_puresky'
# API query paths vary; the downloaded file's real extension is retained.
records={}
def texture(task):
 name,k=task;q=metadata(k);photos={}
 for label,field,fmt in [('albedo','Diffuse',['jpg','png']),('normal','nor_gl',['jpg','png']),('rough','Rough',['jpg','png'])]:
  selected=choice(q,field,'1k' if name not in ['grass','wood','planks','asphalt','concrete'] else '2k',fmt)
  if selected is None:print('MISSING MAP',k,label,list(q),flush=True);continue
  url=selected['url'];ext=Path(url.split('?')[0]).suffix;path=OUT/(name+'_'+label+ext)
  download(selected,path);photos[label]={'file':path.name,'source':url,'bytes':path.stat().st_size}
 print('TEXTURE',name,k,list(photos),flush=True)
 return name,{'id':k,'type':'texture','maps':photos,'license':'CC0','asset_page':'https://polyhaven.com/a/'+k}
def model(task):
 name,k=task;q=metadata(k);info=choice(q,'gltf','1k',['gltf'])
 if not info:
  print('MODEL NO GLTF',k,[(a,list(b)[:6]) for a,b in q.items()],flush=True);return name,{'id':k,'error':'no gltf'}
 base=RAW/name;base.mkdir(exist_ok=True)
 main=base/Path(info['url'].split('?')[0]).name
 download(info,main)
 includes=info.get('include',{})
 for rel,item in includes.items():
  p=base/rel
  if isinstance(item,dict) and 'url' in item:download(item,p)
  elif isinstance(item,str):p.parent.mkdir(parents=True,exist_ok=True);p.write_bytes(request(item))
 print('MODEL',name,k,main.name,list(includes)[:6],flush=True)
 return name,{'id':k,'type':'model','local':str(main.relative_to(ROOT)),'license':'CC0','asset_page':'https://polyhaven.com/a/'+k}
def getsky():
 q=metadata(sky);info=choice(q,'hdri','2k',['hdr','exr'])
 if not info:raise RuntimeError('No sky format: '+str(list(q)))
 path=OUT/('sky'+Path(info['url']).suffix);download(info,path);print('SKY',sky,path.name,path.stat().st_size,flush=True)
 return 'sky',{'id':sky,'type':'hdri','file':path.name,'source':info['url'],'license':'CC0','asset_page':'https://polyhaven.com/a/'+sky}
def run():
 with concurrent.futures.ThreadPoolExecutor(max_workers=5) as pool:
  jobs={pool.submit(texture,x):x[0] for x in TEX.items()}
  jobs.update({pool.submit(model,x):x[0] for x in MODELS.items()});jobs[pool.submit(getsky)]='sky'
  for f in concurrent.futures.as_completed(jobs):
   try:k,v=f.result();records[k]=v
   except Exception as e:print('FAILED',jobs[f],str(e),flush=True);records[jobs[f]]={'error':str(e)}
   (ROOT/'sys'/'asset_downloads.json').write_text(json.dumps(records,ensure_ascii=False,indent=2))
 print('FINISHED',len(records),flush=True)
if __name__=='__main__':run()

