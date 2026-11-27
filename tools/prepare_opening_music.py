"""Render the supplied opening MIDI offline using macOS DLS. All output stays local."""
from pathlib import Path
import subprocess,sys,hashlib,json,wave,array,math,os
ROOT=Path(__file__).resolve().parents[1];sys.path.insert(0,str(ROOT))
from binary_reader import AssetSource
work=ROOT/'local_private/work/music-render';work.mkdir(parents=True,exist_ok=True)
asset_root = Path(os.environ.get('FARLAND_ASSET_SOURCE', str(ROOT/'local_private/work/extracted/Farland Saga'))).expanduser()
assets=AssetSource(asset_root)
source=ROOT/'tools/render_midi.swift';binary=work/'render-midi';manifest=work/'manifest.json'
previous=json.loads(manifest.read_text()) if manifest.exists() else {}
renderer=hashlib.sha256(source.read_bytes()).hexdigest()
if not binary.exists() or previous.get('renderer')!=renderer:subprocess.run(['swiftc',str(source),'-o',str(binary)],check=True)
result={'renderer':renderer,'backend':'macOS Apple DLS synth / AVAudioEngine offline','tracks':{}}
events=json.loads((ROOT/'events.json').read_text())
tracks=set()
for chapter,phase in [('1','begin'),('1','complete'),('2','begin'),('2','complete'),('3','begin'),('3','complete'),('3','sections'),('4','begin'),('4','complete'),('4','sections'),('5','begin'),('5','complete'),('5','sections'),('6','begin'),('6','complete'),('6','sections'),('7','begin'),('7','complete'),('7','sections'),('8','begin'),('8','complete'),('8','sections'),('9','begin')]:
 nodes=events[chapter][phase]
 if isinstance(nodes,dict):nodes=[n for section in nodes.values() for n in section]
 tracks.update(int(node['track']) for node in nodes if node['type']=='music' and int(node['track'])>=0)
for n in sorted(tracks):
 data=assets.read(f'MIDI/BGM{n:02d}.MID');sha=hashlib.sha256(data).hexdigest();out=ROOT/f'audio/bgm{n:02d}.ogg';old=previous.get('tracks',{}).get(str(n),{})
 if previous.get('renderer')==renderer and old.get('source_sha256')==sha and out.exists() and old.get('output_sha256')==hashlib.sha256(out.read_bytes()).hexdigest():result['tracks'][str(n)]=old;continue
 midi=work/f'bgm{n:02d}.mid';pcm=work/f'bgm{n:02d}.wav';midi.write_bytes(data)
 subprocess.run([str(binary),str(midi),str(pcm)],check=True)
 with wave.open(str(pcm)) as wav:
  samples=array.array('h',wav.readframes(wav.getnframes()));seconds=wav.getnframes()/wav.getframerate();peak=max(abs(v) for v in samples);rms=math.sqrt(sum(v*v for v in samples)/len(samples))
 gain=0.5
 while peak>=32760 and gain>0.0625:
  gain/=2
  subprocess.run([str(binary),str(midi),str(pcm),str(gain)],check=True)
  with wave.open(str(pcm)) as wav:
   samples=array.array('h',wav.readframes(wav.getnframes()));peak=max(abs(v) for v in samples);rms=math.sqrt(sum(v*v for v in samples)/len(samples))
 assert peak>100 and rms>10 and peak<32760,'silent or clipped MIDI render'
 subprocess.run(['ffmpeg','-v','error','-y','-i',str(pcm),'-c:a','vorbis','-strict','-2','-q:a','5',str(out)],check=True)
 result['tracks'][str(n)]={'source_sha256':sha,'output_sha256':hashlib.sha256(out.read_bytes()).hexdigest(),'seconds':seconds,'peak':peak,'rms':rms,'gain':gain}
manifest.write_text(json.dumps(result,indent=2));print('OPENING_MUSIC_READY',json.dumps(result))
