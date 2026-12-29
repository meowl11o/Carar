"""Hotfix v0.5.1: texture mipmaps + conservative specular anti-aliasing.
Usage: python3 fix_materials.py /path/to/NEW/project --apply
No changes without --apply. Verified original v0.5 project is protected.
"""
from pathlib import Path
import re,sys
def main():
    if len(sys.argv)<2: raise SystemExit(__doc__)
    root=Path(sys.argv[1]).resolve();apply='--apply' in sys.argv
    if apply and 'carar_v05_release' in root.parts:
        raise SystemExit('Refusing to edit verified v0.5 release; use fresh v0.5.1 copy.')
    if not (root/'project.godot').exists():raise SystemExit('Pass Godot project directory')
    modified={};count=0;paired=0
    art=root/'art';scans=art/'scans'
    def replace_opt(s,key,v):
        return re.sub(r'^'+re.escape(key)+r'=.*$',key+'='+v,s,flags=re.M)
    for f in sorted(art.rglob('*.import')):
        s=f.read_text()
        if 'importer="texture"' not in s:continue
        if f.name=='road_height_v5.png.import':continue # RG packed height data, exact texelFetch
        mod=replace_opt(s,'mipmaps/generate','true')
        if mod!=s:count+=1
        if f.parent==scans:
            # Explicitly keep RGB scan maps. The terrain shader reconstructs/mixes
            # their three-channel normals, so do not strip blue via auto RGTC.
            mod=replace_opt(mod,'detect_3d/compress_to','0')
            stem=f.name.rsplit('.',2)[0]
            if stem.endswith('_normal'):mod=replace_opt(mod,'compress/normal_map','2')
            if stem.endswith('_rough'):
                base=stem[:-6]
                normal=next((x for ext in ('.png','.jpg') if (x:=scans/(base+'_normal'+ext)).exists()),None)
                if normal:
                    # Godot ResourceImporterTexture: Detect=0, Disabled=1, Red=2.
                    mod=replace_opt(mod,'roughness/mode','2')
                    mod=replace_opt(mod,'roughness/src_normal','"res://art/scans/'+normal.name+'"')
                    paired+=1
        if mod!=s:modified[f]=mod
    # Analytic sub-pixel noise is not prefiltered by mipmaps.
    patches={
      'car_enamel.gdshader':[
        ('float fine=n(p*35.);','float footprint=length(fwidth(p));\n float fine=mix(n(p*35.),.5,smoothstep(.010,.033,footprint));'),
        ('float streak=pow(n(vec2(p.x*77.,p.y*4.4)),3.)*.25;','float streak=pow(n(vec2(p.x*77.,p.y*4.4)),3.)*.25*(1.-smoothstep(.004,.016,footprint));'),
        ('float flakes=smoothstep(.86,.99,n(p*320.))*lower*(.14+.24*splash);','float flakes=smoothstep(.86,.99,n(p*320.))*lower*(.14+.24*splash)*(1.-smoothstep(.0008,.0032,footprint));'),
        ('scratches*=1.-smoothstep(.003,.017,length(fwidth(p)));','scratches*=1.-smoothstep(.0006,.0026,footprint);'),
        ('ROUGHNESS=clamp(.27+.095*cloud+.055*scratches+soil*.46,.23,.87);','ROUGHNESS=clamp(.30+.095*cloud+.055*scratches+soil*.46+.07*smoothstep(.001,.020,footprint),.27,.87);'),
        ('NORMAL_MAP_DEPTH=.065+soil*.16;','NORMAL_MAP_DEPTH=(.065+soil*.16)*(1.-.85*smoothstep(.003,.024,footprint));'),
      ],
      'glass_real.gdshader':[
        ('float dry_trail=pow(n(vec2(p.x*91.,p.y*5.)),3.);','float footprint=length(fwidth(p));\n float dry_trail=pow(n(vec2(p.x*91.,p.y*5.)),3.)*(1.-smoothstep(.004,.014,footprint));'),
        ('ROUGHNESS=.105+grime*.32;','ROUGHNESS=.13+grime*.32+.05*smoothstep(.002,.016,footprint);'),
        ('NORMAL_MAP_DEPTH=.018;','NORMAL_MAP_DEPTH=.018*(1.-.75*smoothstep(.003,.024,footprint));'),
      ],
      'car_tyre_v4.gdshader':[
        ('float q=n(local_p.yz*44.)*.7+n(local_p.yz*141.+vec2(local_p.x*12.,0.))*.3;','float footprint=length(fwidth(local_p.yz));\n float q=mix(n(local_p.yz*44.),.5,smoothstep(.008,.025,footprint))*.7+mix(n(local_p.yz*141.+vec2(local_p.x*12.,0.)),.5,smoothstep(.002,.008,footprint))*.3;'),
        ('NORMAL_MAP_DEPTH=.13;','NORMAL_MAP_DEPTH=.13*(1.-.80*smoothstep(.002,.02,footprint));'),
      ],
      'terrain_real.gdshader':[
        ('vec2 p=wp.xz;','vec2 p=wp.xz;\n float footprint=max(length(dFdx(p)),length(dFdy(p)));'),
        ('NORMAL_MAP=nr;NORMAL_MAP_DEPTH=mix(mix(.81,.44,road),.37,wet*.68);','NORMAL_MAP=nr;NORMAL_MAP_DEPTH=mix(mix(.65,.39,road),.32,wet*.68)*(1.-.72*smoothstep(.015,.14,footprint));'),
      ],
    }
    for name,pairs in patches.items():
        f=art/name;s=f.read_text();mod=s
        for a,b in pairs:
            if a not in mod:
                if b in mod:continue # idempotent
                print('WARN missing shader target',name,a);continue
            mod=mod.replace(a,b)
        if mod!=s:modified[f]=mod
    p=root/'scripts'/'realism.gd';s=p.read_text();mod=s.replace('m.normal_scale=.72 if key not in ["leather","seat","headliner","seatdark","carpet","wooddash"] else .4','m.normal_scale=.56 if key not in ["leather","seat","headliner","seatdark","carpet","wooddash"] else .32')
    mod=mod.replace('pm.normal_scale=.30 if k in ["leather","seat","seatdark","wooddash"] else .48','pm.normal_scale=.23 if k in ["leather","seat","seatdark","wooddash"] else .36')
    mod=mod.replace('(.24 if k=="chrome" else .36)','(.29 if k=="chrome" else .38)')
    if mod!=s:modified[p]=mod
    for f,s in modified.items():
        if apply:f.write_text(s)
    print(('APPLIED' if apply else 'DRY RUN'),len(modified),'files; newly enabled mipmaps',count,'roughness+normal pairs',paired)
if __name__=='__main__':main()
