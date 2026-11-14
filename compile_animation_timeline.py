"""Port APD P/S/N/M groups from FS.exe 0x43332a, 0x4339f0, 0x4342c7.
N is the group frame count, not a 16ms wait. Short P sequences repeat to N.
M finalizes the group; repeated P lines belong to that group.
"""
from pathlib import Path
import json,re
p=Path(__file__).parent/'animations/animations.json'
def compile_sequence(seq):
 speed=.2;cursor=0;pending=[];groups=[];requested=0
 def finish(delta):
  nonlocal pending,requested
  if pending:
   count=requested or len(pending)
   groups.append(([pending[i%len(pending)] for i in range(count)],delta))
  pending=[];requested=0
 for line in re.split(r'(?=[PSNM][0-9,(ABCD-])',seq['script']):
  line=line.strip()
  if line.startswith('M,'):line='M'+line[2:]
  if re.fullmatch(r'S\d+',line):speed=int(line[1:])/1000
  elif line.startswith('P'):
   expr=line[1:];numbers=[];last=None;range_pending=False;event=0
   for token in re.findall(r'\([^)]*\)|[ABCD]|-?\d+|[-,]',expr):
    if token.startswith('('):continue
    if token in 'ABCD':event=ord(token)-ord('A')+1;continue
    if token=='-':range_pending=True;continue
    if token==',':range_pending=False;continue
    if token.startswith('-'):
     range_pending=True;token=token[1:]
    if not token.isdecimal():continue
    value=int(token)
    if range_pending and last is not None:
     step=1 if value>=last else -1
     expanded=list(range(last+step,value+step,step))
    else:expanded=[value]
    for index,pattern in enumerate(expanded):numbers.append((pattern,event if index==len(expanded)-1 else 0))
    last=value;range_pending=False;event=0
   for pattern,event in numbers:
    if cursor<len(seq['frames']):pending.append((cursor,speed,event))
    cursor+=1
  elif re.fullmatch(r'N\d+',line):requested=int(line[1:])
  elif re.fullmatch(r'M-?\d+,-?\d+',line):finish(list(map(int,line[1:].split(','))))
 finish([0,0]);t=0;offset=[0,0];timeline=[]
 for frames,delta in groups:
  duration=sum(speed for _,speed,_ in frames)
  local=0
  for step,(index,speed,event) in enumerate(frames):
   timeline.append(dict(time=t+local,frame=index,event=event,offset=[offset[j]+delta[j]*step/len(frames) for j in range(2)]));local+=speed
  t+=duration;offset=[offset[j]+delta[j] for j in range(2)]
 seq['events']=[dict(time=f['time'],code=f['event']) for f in timeline if f['event']]
 seq['timeline']=timeline;seq['duration']=max(t,.001);seq['motionEnd']=offset
 return seq
if __name__=='__main__':
 data=json.loads(p.read_text())
 for pack in data.values():
  for seq in pack.values():compile_sequence(seq)
 p.write_text(json.dumps(data,ensure_ascii=False,separators=(',',':')))
 print('Compiled APD timelines:',sum(len(pack) for pack in data.values()))
