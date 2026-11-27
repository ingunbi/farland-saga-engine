"""Preserve original FM2 tile layers for depth interleaving with actors."""
from pathlib import Path
import json,re,io
from PIL import Image
p=Path(__file__).parent/'decode_campaign.py';ns={'__file__':str(p)}
exec(compile(p.read_text().split('# Preserve')[0],str(p),'exec'),ns)
root=ns['ROOT'];out=root/'terrain';out.mkdir(exist_ok=True)
maps=json.loads((root/'stages/campaign.json').read_text())['maps'] if (root/'stages/campaign.json').exists() else [1,2,51,52,53,54]
for number in sorted(set(maps)|{1,2}):
 b=ns['read'](f'MAP/STAGE{number:02d}.MAP');import struct
 count=struct.unpack_from('<I',b,12)[0]
 names=[re.search(rb'[A-Za-z0-9_]+\.bmp',b[a:a+16],re.I)[0].decode().upper() for a in range(64,64+count*16,16)]
 files=[]
 for name in names:
  target=out/(Path(name).stem.lower()+'.png')
  original=Image.open(io.BytesIO(ns['read']('MAP/'+name))).convert('RGBA');bg=original.getpixel((0,0))[:3]
  original.putdata([(r,g,bb,0 if (r,g,bb)==bg else a) for r,g,bb,a in original.getdata()]);original.save(target)
  files.append(target.name)
 (out/f'{number}.json').write_text(json.dumps({'sheets':files,'source':f'STAGE{number:02d}.MAP'}))
 print('FM2 layers',number,files)
