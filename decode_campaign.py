"""Decode provided Farland Saga SZDD/FM2/STAGE/APD/EVENT data locally."""
from pathlib import Path
import struct,json,re,io,statistics,os
from PIL import Image,ImageChops
ROOT=Path(__file__).resolve().parent
SOURCE=Path(os.environ.get('FARLAND_ASSET_SOURCE',str(ROOT/'local_private/work/extracted/Farland Saga'))).expanduser()
def dec(d):
 if d[:4]!=b'SZDD':return d
 n=struct.unpack_from('<I',d,10)[0];ring=bytearray(b' '*4096);pos=4080;i=14;out=bytearray()
 while len(out)<n:
  flags=d[i];i+=1
  for bit in range(8):
   if len(out)>=n:break
   if flags&(1<<bit):v=d[i];i+=1;out.append(v);ring[pos]=v;pos=(pos+1)&4095
   else:
    a,c=d[i:i+2];i+=2;p=a|((c&240)<<4)
    for k in range((c&15)+3):v=ring[(p+k)&4095];out.append(v);ring[pos]=v;pos=(pos+1)&4095
 return bytes(out[:n])
def read(name):return dec((SOURCE/name).read_bytes())
def text(b):return b.split(b'\0')[0].decode('cp949',errors='replace')
def write(name,obj):
 p=ROOT/name;p.parent.mkdir(exist_ok=True,parents=True);p.write_text(json.dumps(obj,ensure_ascii=False,separators=(',',':')))
exe=(SOURCE/'FS.exe').read_bytes();pe=struct.unpack_from('<I',exe,60)[0];so=pe+24+struct.unpack_from('<H',exe,pe+20)[0];sections=[struct.unpack_from('<IIII',exe,so+40*i+8) for i in range(struct.unpack_from('<H',exe,pe+6)[0])]
def at(va):
 for vs,r,sz,off in sections:
  if r<=va-0x400000<r+sz:return off+va-0x400000-r
names={}
for i in range(1,31):
 try:names[i]=text(exe[at(struct.unpack_from('<I',exe,at(0x454250)+i*4)[0]):])
 except:pass
races=read('Data/RACE.DAT');items=read('Data/ITEM.DAT')
def units(number):
 b=read(f'Data/STAGE{number:03d}.DAT');out=[]
 for i in range(0,len(b),28):
  ident,cl,level,direction,x,y,state,team,*eq=struct.unpack('<HHHHiiHHHHHH',b[i:i+28]);race=races[cl*86:(cl+1)*86]
  base=[min(999,struct.unpack_from('<h',race,a)[0]+max(0,level-1)*struct.unpack_from('<h',race,a+2)[0]) for a in [22,26,30,34,38,42,46]]
  gear=[dict(id=j,name=text(items[j*56:j*56+20]),attack=struct.unpack_from('<h',items,j*56+26)[0],defense=struct.unpack_from('<h',items,j*56+28)[0],range=struct.unpack_from('<H',items,j*56+44)[0]) for j in eq[:3]]
  out.append(dict(id=i//28+1,characterId=ident,classId=cl,name=names.get(ident,text(race[:20])) if ident!=10 else text(race[:20]),className=text(race[:20]),level=level,direction=direction,x=x,y=y,originalTeam=team,team='blue' if team in [0,1] else 'npc' if team==7 else 'red',state=state,equipment=gear,raw=list(b[i:i+28]),baseStats=base,hp=base[0],max=base[0],atk=base[2]+sum(g['attack'] for g in gear),defense=base[3]+sum(g['defense'] for g in gear),rise=struct.unpack_from('<H',race,58)[0],drop=struct.unpack_from('<H',race,60)[0],costs=list(struct.unpack_from('<8H',race,62)),mov=struct.unpack_from('<H',race,56)[0],reach=max([g['range'] for g in gear]+[1]),reward=struct.unpack_from('<h',race,20)[0],growth=[struct.unpack_from('<h',race,a+2)[0] for a in [22,26,30,34,38,42,46]],agility=base[6]+sum(struct.unpack_from('<h',items,j*56+34)[0] for j in eq[:3])))
 return out
def map_data(number):
 b=read(f'MAP/STAGE{number:02d}.MAP');w,h=struct.unpack_from('<II',b,4);size=w+h-1;count=struct.unpack_from('<I',b,12)[0];table=64+count*16;n=struct.unpack_from('<I',b,table)[0];offs=list(struct.unpack_from('<'+'I'*((n-table)//4),b,table))
 # Image-name slots precede the table; read actual names rather than assuming one sheet.
 count=struct.unpack_from('<I',b,12)[0]
 # Existing FM2 header has fixed first table at 0x60 for two sheets; derive from first offset sanity.
 sheet_names=[re.search(rb'[A-Za-z0-9_]+\.bmp',b[a:a+16],re.I)[0].decode().upper() for a in range(64,table,16) if re.search(rb'[A-Za-z0-9_]+\.bmp',b[a:a+16],re.I)]
 imgs=[]
 for name in sheet_names:
  original=Image.open(io.BytesIO(read('MAP/'+name))).convert('RGBA');bg=original.getpixel((0,0))[:3];original.putdata([(r,g,bb,0 if (r,g,bb)==bg else a) for r,g,bb,a in original.getdata()]);imgs.append(original)
 def index(x,y):
  if x+y<w-1 or x+y>w+2*h-3 or abs(x-y)>w-1:return -1
  return sum(min(2*min(i,size-i-1)+1,2*min(w,h)-1) for i in range(x))+(w-1-x+y if x>=w else y+x-(w-1))
 cells=[]
 for y in range(size):
  for x in range(size):
   i=index(x,y)
   if i<0:continue
   p=offs[i];height,flags,terrain,layers=struct.unpack_from('<hHBB',b,p);parts=[list(struct.unpack_from('<BBhhhhhh',b,p+6+j*14)) for j in range(layers)]
   assert (offs[i+1] if i+1<len(offs) else len(b))-p==6+14*layers
   cells.append(dict(x=x,y=y,index=i,height=height,flags=flags,terrain=terrain,layers=parts))
 origin_x=32*(size-1)+192;origin_y=256
 canvas=Image.new('RGBA',(64*(size-1)+512,32*(size-1)+768),(19,29,35,255))
 for c in sorted(cells,key=lambda c:(c['x']+c['y'],c['x'])):
  for sheet,pa,l,t,r,bot,dx,dy in c['layers']:
   assert sheet<len(imgs),(number,sheet,sheet_names)
   canvas.alpha_composite(imgs[sheet].crop((l,t,r,bot)),((c['x']-c['y'])*32+dx+origin_x,(c['x']+c['y'])*16+dy+origin_y))
 bbox=ImageChops.difference(canvas.convert('RGB'),Image.new('RGB',canvas.size,(19,29,35))).getbbox();left,top,right,bottom=bbox;left=max(0,left-24);top=max(0,top-24);right+=24;bottom+=24
 canvas=canvas.crop((left,top,right,bottom));folder=ROOT/'stages';folder.mkdir(exist_ok=True);canvas.save(folder/f'map{number:02d}.png')
 return dict(source=f'STAGE{number:02d}.MAP',w=w,h=h,size=size,cells=cells,originX=origin_x-left,originY=origin_y-top,imageWidth=canvas.width,imageHeight=canvas.height)
# Preserve the already verified first battlefield exactly.
if (ROOT/'data.json').exists():
 old=json.loads((ROOT/'data.json').read_text())
else:
 old=dict(version=2,map=map_data(1),units=units(1));write('data.json',old)
 (ROOT/'map.png').write_bytes((ROOT/'stages/map01.png').read_bytes())
write('stages/stage01.json',old)
for n in [2,51,52,53,54]:
 m=map_data(n);u=units(n);valid={(c['x'],c['y']) for c in m['cells']};assert all((v['x'],v['y']) in valid for v in u),(n,'invalid unit position')
 write(f'stages/stage{n:02d}.json',dict(version=2,map=m,units=u));print('map',n,len(m['cells']),len(u))
# Stage records used by in-engine cut scenes.
write('stages/placements.json',{str(n):units(n) for n in [1,2,51,52,53,54,102,151,152,153] if (SOURCE/f'Data/STAGE{n:03d}.DAT').exists()})
def number(b):return (struct.unpack_from('<i',b,1)[0],5) if b and b[0]==128 else (struct.unpack('<b',b[:1])[0] if b else 0,1)
def event(number_id):
 b=read(f'Data/EVENT{number_id:02d}.DAT');labels={};p=0
 while b[p]!=255:e=b.index(0,p);labels[b[p:e].decode()]=struct.unpack_from('<I',b,e+1)[0];p=e+5
 end=labels.get('restart',len(b));out=[];speaker=0;portrait_key='a';page=[];page_offset=0
 for match in re.finditer(b'\xff(.)',b,re.S):
  i=match.start()
  if i<p or i>=end:continue
  op=b[i+1];j=b.find(b'\xff',i+2);payload=b[i+2:j if j>=0 else len(b)]
  if op in [4,5] and payload:
   who,k=number(payload)
   if who:speaker=who;portrait_key=text(payload[k:]) or 'a'
  elif op==6:
   line=text(payload);line=re.sub(r'\[S\d+\]','',line).replace(']','');line=line.replace('\u3000',' ')
   if not page:page_offset=i
   page.append(line)
  elif op==24 and page:
   out.append(dict(type='dialogue',offset=page_offset,speaker=speaker,name=names.get(speaker,'마을 주민'),portrait=portrait_key,text='\n'.join(page)))
   page=[]
  elif op in [10,11]:
   val,_=number(payload);out.append(dict(type='map' if op==10 else 'placement',value=val,offset=i))
  elif op==19 and payload:
   asset_end=payload.find(b'\0');asset=payload[:asset_end].decode('ascii',errors='ignore');pos=asset_end+1;who,k=number(payload[pos:]);pos+=k;x,k=number(payload[pos:]);pos+=k;y,k=number(payload[pos:])
   out.append(dict(type='spawn',asset=asset,actor=who,x=x,y=y,offset=i))
  elif op==8 and payload:
   who,k=number(payload);motion=text(payload[k:]);out.append(dict(type='pose',actor=who,animation=motion,offset=i))
  elif op==17 and payload:
   who,_=number(payload);out.append(dict(type='show',actor=who,offset=i))
  elif op==21 and payload:
   who,_=number(payload);out.append(dict(type='hide',actor=who,offset=i))
  elif op==25 and payload:
   who,k=number(payload);rest=payload[k:].split(b'\0');motion=rest[0].decode('ascii',errors='ignore');route=rest[1].decode('ascii',errors='ignore') if len(rest)>1 else ''
   if route and set(route)<=set('nesw'):out.append(dict(type='walk',actor=who,motion=motion,route=route,offset=i))
  elif op==7 and payload:
   who,k=number(payload);out.append(dict(type='graphic',actor=who,suffix=text(payload[k:]),offset=i))
  elif op==38 and payload:
   who,k=number(payload);x,j=number(payload[k:]);y,_=number(payload[k+j:]);out.append(dict(type='screen_position',actor=who,x=x,y=y,offset=i))
  elif op==28 and payload:
   who,k=number(payload);x,j=number(payload[k:]);y,_=number(payload[k+j:]);out.append(dict(type='position',actor=who,x=x,y=y,offset=i))
  elif op==1 and payload:
   delay,_=number(payload);out.append(dict(type='delay',ms=delay,offset=i))
  elif op==12 and payload:
   x,k=number(payload);y,_=number(payload[k:]);out.append(dict(type='camera_cell',x=x,y=y,offset=i))
  elif op==13 and payload:
   who,_=number(payload);out.append(dict(type='camera_actor',actor=who,offset=i))
  elif op==18 and payload:
   values=[];cursor=0
   for _ in range(5):v,k=number(payload[cursor:]);values.append(v);cursor+=k
   out.append(dict(type='camera_pan',dx=values[0],dy=values[1],x=values[2],y=values[3],interval=values[4],offset=i))
  elif op==34:out.append(dict(type='camera_wait',offset=i))
  elif op==16:out.append(dict(type='sound',name=text(payload),offset=i))
  elif op==31 and payload:
   who,k=number(payload);direction,_=number(payload[k:]);out.append(dict(type='face',actor=who,direction=direction,offset=i))
  elif op==29:out.append(dict(type='battle',offset=i))
  elif op==30:out.append(dict(type='end',offset=i))
 begin=[v for v in out if labels['begin']<=v['offset']<labels.get('battle09',labels['complete'])]
 begin=begin[:next((i+1 for i,v in enumerate(begin) if v['type']=='battle'),len(begin))]
 complete=[v for v in out if labels['complete']<=v['offset']<end]
 return dict(source=f'EVENT{number_id:02d}.DAT',labels=labels,begin=begin,complete=complete,raw_commands=[dict(offset=m.start(),opcode=b[m.start()+1]) for m in re.finditer(b'\xff(.)',b,re.S)])
write('events.json',{'1':event(1),'2':event(2)})
# APD3: 16-byte header; names 256 each; parts 20; patterns 520; names/indexes 36; ASCII script pool.
anim_out=ROOT/'animations';anim_out.mkdir(exist_ok=True)
classes={u['classId'] for n in [1,2,51,52,53,54,102,151,152,153] for u in units(n)}
classes.update(range(0,20,2))
metadata={}
props={-1001:'ST51C',-1002:'NPC_00A',-1003:'NPC_01A',-1004:'CHAR_02V',-1005:'CHAR_16D',-1006:'CHAR_16F'}
for cl in classes:
 for suffix in 'ABCDEFGHI FVZ'.replace(' ',''):
  if (SOURCE/f'Sprite/CHAR_{cl:02d}{suffix}.APD').exists():props[-2000-cl*26-(ord(suffix)-65)]=f'CHAR_{cl:02d}{suffix}'
props[-1007]='HEALING';props[-1008]='EDGE';props[-5000]='ARROW';props[-5001]='MISSILE'
magic_records=read('Data/MAGIC.DAT')
for i in range(len(magic_records)//54):
 effect=text(magic_records[i*54+34:i*54+46]).upper()
 if effect!='0' and (SOURCE/f'Sprite/{effect}.APD').exists():props[-4000-i]=effect
write('animations/props.json',{asset.lower():ident for ident,asset in props.items()})
for cl in sorted(classes|set(props)):
 meta={};raw_packs={};standing_bottom=[]
 packs=[(suffix,SOURCE/f'Sprite/CHAR_{cl:02d}{suffix}.APD') for suffix in ['A','B','C','D','E','F','V','Z']] if cl>=0 else [('PROP',SOURCE/f'Sprite/{props[cl]}.APD')]
 for suffix,apd in packs:
  if not apd.exists():continue
  b=dec(apd.read_bytes());
  if b[:4] not in [b'3DPA',b'2DPA']:print('unsupported',apd.name,b[:4]);continue
  stride=520 if b[:4]==b'3DPA' else 72;ni,np,nf,na=struct.unpack_from('<4H',b,8)
  sheets=[Image.open(io.BytesIO(read('Sprite/'+text(b[16+i*256:16+(i+1)*256]).upper().rstrip('.')))) for i in range(ni)]
  po=16+ni*256;parts=[struct.unpack_from('<BBHHHHhh6s',b,po+i*20) for i in range(np)]
  fo=po+np*20;patterns=[]
  for i in range(nf):
   a=fo+i*stride;px,py,flags,count=struct.unpack_from('<hhhh',b,a);ids=list(struct.unpack_from('<'+'H'*count,b,a+8));assert all(k<np for k in ids);patterns.append((px,py,ids))
  ao=fo+nf*stride;pool=ao+na*36;anims={}
  for i in range(na):
   a=ao+i*36;name=text(b[a:a+32]);start,length=struct.unpack_from('<HH',b,a+32);script=b[pool+start:pool+start+length].decode('ascii');indices=[]
   for line in re.split(r"(?=[PSNM][0-9,(ABCD-])",script):
    line=line.strip()
    if line.startswith('P'):
     expr=re.sub(r'\([^)]*\)|[A-Z]','',line[1:])
     for token in expr.split(','):
      if re.fullmatch(r'\d+(?:-\d+)+',token):
       endpoints=list(map(int,token.split('-')));indices.append(endpoints[0])
       for v,z in zip(endpoints,endpoints[1:]):
        step=1 if z>=v else -1;indices.extend(range(v+step,z+step,step))
      elif token.isdecimal():indices.append(int(token))
   indices=[i for i in indices if i<nf]
   speed=re.search(r'S(\d+)',script);anims[name]=dict(indices=indices,ms=int(speed[1]) if speed else 100,script=script,source=apd.name)
   if name in ['F.STAND','B.STAND']:
    for index in indices:
     px,py,ids=patterns[index];standing_bottom.append(max([parts[k][7]+parts[k][5]+py for k in ids] or [44]))
  raw_packs[suffix]=(sheets,parts,patterns,anims)
 foot=round(statistics.median(standing_bottom)) if standing_bottom else 44
 for suffix,(sheets,parts,patterns,anims) in raw_packs.items():
  rendered=[];source_heights=[]
  for px,py,ids in patterns:
   if not ids:rendered.append((Image.new('RGBA',(1,1)),[0,0]));source_heights.append(0);continue
   bounds=[(parts[k][6]+px,parts[k][7]+py,parts[k][4],parts[k][5]) for k in ids]
   left=min(x for x,y,w,h in bounds);top=min(y for x,y,w,h in bounds);right=max(x+w for x,y,w,h in bounds);bottom=max(y+h for x,y,w,h in bounds)
   source_heights.append(bottom-top)
   frame=Image.new('RGBA',(max(1,right-left),max(1,bottom-top)))
   for k in ids:
    sheet,key,x,y,w,h,dx,dy,_=parts[k];original=sheets[sheet].crop((x,y,x+w,y+h));rgba=original.convert('RGBA');mask=original.point(lambda i:0 if i==key else 255).convert('L') if original.mode=='P' else None
    if mask is not None:rgba.putalpha(mask)
    frame.alpha_composite(rgba,(dx+px-left,dy+py-top))
   box=frame.getbbox()
   if box:frame=frame.crop(box);offset=[left+box[0],top+box[1]-foot]
   else:frame=Image.new('RGBA',(1,1));offset=[0,0]
   rendered.append((frame,offset))
  rects=[];x=y=rowh=0
  for frame,offset in rendered:
   w,h=frame.size
   if x+w>1024:x=0;y+=rowh+2;rowh=0
   rects.append([x,y,w,h]);x+=w+2;rowh=max(rowh,h)
  atlas=Image.new('RGBA',(1024,y+rowh+2))
  for (frame,_),rect in zip(rendered,rects):atlas.alpha_composite(frame,(rect[0],rect[1]))
  atlas_name=f'{cl}_{suffix}.png';atlas.save(anim_out/atlas_name)
  for name,a in anims.items():
   if not a['indices'] or name in meta:continue
   meta[name]={'ms':a['ms'],'source':a['source'],'script':a['script'],'frames':[dict(atlas=atlas_name,region=rects[i],offset=rendered[i][1],pattern=i,sourceHeight=source_heights[i]) for i in a['indices']]}
 metadata[str(cl)]=meta
 print('animations',cl,len(meta),sum(len(v['frames']) for v in meta.values()))
write('animations/animations.json',metadata)
# Portrait IDs are the original event operands. Retain known names; generic names are not invented.
portrait_dir=ROOT/'portraits/characters';portrait_dir.mkdir(exist_ok=True,parents=True)
for ident in [1,2,3,4,5,6,9,11,12,13,19,20]:
 path=SOURCE/f'BMP/FACE{ident:02d}A.BMP'
 if path.exists():Image.open(io.BytesIO(dec(path.read_bytes()))).convert('RGBA').save(portrait_dir/f'{ident}.png')
print('decoded dialogue pages',[(n,len(event(n)['begin']),len(event(n)['complete'])) for n in [1,2]])

for chapter in [1,2]:
 for phase in ['begin','complete']:
  for node in event(chapter)[phase]:
   if node['type']!='dialogue':continue
   ident=node['speaker'];expression=node['portrait'].upper()
   source=SOURCE/f'BMP/FACE{ident:02d}{expression}.BMP'
   if source.exists():Image.open(io.BytesIO(dec(source.read_bytes()))).convert('RGBA').save(portrait_dir/f'{ident}_{expression.lower()}.png')

magic=read('Data/MAGIC.DAT')
write('magic.json',[dict(id=i,name=text(magic[i*54:i*54+20]).replace('_',' '),level=struct.unpack_from('<h',magic,i*54+20)[0],cost=struct.unpack_from('<h',magic,i*54+22)[0],elements=list(struct.unpack_from('<3h',magic,i*54+24)),minimum=struct.unpack_from('<h',magic,i*54+30)[0],reach=struct.unpack_from('<h',magic,i*54+32)[0],effect=text(magic[i*54+34:i*54+46]),target=struct.unpack_from('<h',magic,i*54+48)[0],shape=struct.unpack_from('<h',magic,i*54+50)[0],mask=struct.unpack_from('<H',magic,i*54+52)[0]) for i in range(len(magic)//54)])
write('combat-stats.json',{str(cl):dict(enemyMagic=list(struct.unpack_from('<4H',races,cl*86+78)),itemElements={str(i):list(struct.unpack_from('<3h',items,i*56+36)) for i in range(len(items)//56)},elements=list(struct.unpack_from('<3h',races,cl*86+50)),gear={str(i):list(struct.unpack_from('<6h',items,i*56+26)) for i in range(len(items)//56)}) for cl in classes})

audio_dir=ROOT/'audio';audio_dir.mkdir(exist_ok=True)
for path in (SOURCE/'WAVE').glob('*.WAV'):(audio_dir/path.name.lower()).write_bytes(dec(path.read_bytes()))
