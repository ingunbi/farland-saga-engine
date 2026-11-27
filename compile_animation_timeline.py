"""Build playback timelines from the shared APD group representation."""
from pathlib import Path
import json
from apd_script import compile_script, collect_annotations, resolve_sound_annotation
p=Path(__file__).parent/'animations/animations.json'
def compile_sequence(seq):
 groups=seq.get('groups')
 if groups is None:groups=compile_script(seq['script'])
 timeline=[];t=0;offset=[0,0];cursor=0
 for group in groups:
  frames=group['frames'];delta=group['delta'];duration=sum(frame['ms'] for frame in frames)/1000
  local=0
  for frame in frames:
   if cursor>=len(seq['frames']):raise ValueError('APD extraction/timeline frame mismatch; regenerate assets')
   fraction=local/duration if duration else 0
   timeline.append(dict(time=t+local,frame=cursor,event=frame['event'],annotation=frame['annotation'],annotationKind=frame['annotation_kind'],offset=[offset[j]+delta[j]*fraction for j in range(2)]))
   cursor+=1;local+=frame['ms']/1000
  t+=duration;offset=[offset[j]+delta[j] for j in range(2)]
 if cursor!=len(seq['frames']):raise ValueError('Unconsumed APD extracted frames; regenerate assets')
 seq['events']=[dict(time=f['time'],code=f['event']) for f in timeline if f['event']]
 # Decoded cues only. Playback must account for the battle sequence's mutable
 # sound map and scheduler; adding this metadata does not start audio playback.
 seq['soundCues']=[dict(cue,time=timeline[cue['frame']]['time'],
                        **resolve_sound_annotation(cue['annotation'],cue['annotationKind']))
                   for cue in collect_annotations(groups)]
 seq['timeline']=timeline;seq['duration']=max(t,.001);seq['motionEnd']=offset
 return seq
if __name__=='__main__':
 data=json.loads(p.read_text())
 for pack in data.values():
  for seq in pack.values():compile_sequence(seq)
 p.write_text(json.dumps(data,ensure_ascii=False,separators=(',',':')))
 print('Compiled APD timelines:',sum(len(pack) for pack in data.values()))
