from fetch_cc0 import texture
import json
from pathlib import Path
k,v=texture(('green','leafy_grass'));p=Path(__file__).resolve().parents[1]/'sys'/'asset_downloads.json'
q=json.loads(p.read_text());q[k]=v;p.write_text(json.dumps(q,ensure_ascii=False,indent=2))

