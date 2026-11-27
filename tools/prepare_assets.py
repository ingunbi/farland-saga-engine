"""Generate ignored local runtime data from a separately supplied original installation."""
from pathlib import Path
import json,os,struct,subprocess,sys
ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT))
source=Path(os.environ.get('FARLAND_ASSET_SOURCE',str(ROOT/'local_private/work/extracted/Farland Saga'))).expanduser()
for name in ['FS.exe','Data','MAP','Sprite','WAVE']:
 if not (source/name).exists():raise SystemExit(f'Missing original input: {source/name}. See ASSETS.md.')
for name in ['decode_campaign.py','extract_terrain.py','compile_animation_timeline.py']:
 subprocess.run([sys.executable,str(ROOT/name)],cwd=ROOT,check=True)
namespace={'__file__':str(ROOT/'decode_campaign.py')}
exec(compile((ROOT/'decode_campaign.py').read_text().split('# Preserve')[0],str(ROOT/'decode_campaign.py'),'exec'),namespace)
values=struct.unpack_from('<91H',namespace['exe'],namespace['at'](0x452aa8))
(ROOT/'effect-trig.json').write_text(json.dumps(list(values)))
for script in sorted((ROOT/'tools').glob('prove_*.py')):
 subprocess.run([sys.executable,str(script)],cwd=ROOT,check=True)
subprocess.run([sys.executable,str(ROOT/'tools/extract_quake_mask.py')],cwd=ROOT,check=True)
print('Local assets generated. Original/derived files remain excluded from Git.')
