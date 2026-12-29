from pathlib import Path
# Reuse exact CC0 GLTF read helpers without repeating canopy asset extraction.
q=Path(__file__).with_name('natural_foliage.py').read_text();pre=q.split("sample_cluster('smalltree'")[0];exec(compile(pre,'natural_foliage.py','exec'))
s=q[q.index('from detail import *'):q.index('# Replace old hand-painted branch')]
# Keep 5 detailed low-poly weed meshes plus one medium bent grass at most;
# near grass LOD is both more natural and lower cost than the previous release.
s=s.replace('for j in range(7):','for j in range(6):').replace('mi=[3,4,5,11,12,13,16][j]','mi=([12,11,13,14,15,16] if nm=="meadow" else [4,11,12,13,14,16])[j]').replace('if j<3 else','if j==0 else')
s=s.replace("IMG['ph_grass']=png(im);mat('ph_grass','ffffff',.9,0,'ph_grass')", "arr=np.array(im);alpha=np.uint8(np.clip((arr.max(2)/255.-.035)/.10,0.,1.)*255);IMG['ph_grass']=png(Image.fromarray(np.dstack([arr,alpha]),'RGBA'));mat('ph_grass','ffffff',.9,0,'ph_grass',alpha=-1)")
s=s.replace("[(u,1-v) for u,v in uv[i]]","uv[i].tolist()")
exec(compile(s,'grass_lod.py','exec'))

