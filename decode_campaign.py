"""Decode provided Farland Saga SZDD/FM2/STAGE/APD/EVENT data locally."""
from pathlib import Path
import struct,json,re,io,statistics,os
from PIL import Image,ImageChops
ROOT=Path(__file__).resolve().parent
SOURCE=Path(os.environ.get('FARLAND_ASSET_SOURCE',str(ROOT/'local_private/work/extracted/Farland Saga'))).expanduser()
from binary_reader import AssetSource, Reader, decode_szdd, fixed_records
from event_parser import parse_event
from apd_script import read_actions, compile_actions
from stage_records import decode_stage_records
assets=AssetSource(SOURCE)  # Reject unknown executable before using any fixed address.
def dec(d):return decode_szdd(d)
def read(name):return assets.read(name)
def text(b):return b.split(b'\0')[0].decode('cp949',errors='replace')
def write(name,obj):
 p=ROOT/name;p.parent.mkdir(exist_ok=True,parents=True);p.write_text(json.dumps(obj,ensure_ascii=False,separators=(',',':')))
exe=assets.executable.data;sections=assets.executable.sections
def at(va):return assets.executable.va_to_offset(va)
names={}
for i in range(1,31):
 try:names[i]=text(exe[at(struct.unpack_from('<I',exe,at(0x454250)+i*4)[0]):])
 except:pass
races=read('Data/RACE.DAT');items=read('Data/ITEM.DAT')
fixed_records(races,86,'RACE.DAT');fixed_records(items,56,'ITEM.DAT')
def units(number):
 b=read(f'Data/STAGE{number:03d}.DAT');out=[]
 for record_index,record in enumerate(decode_stage_records(b,f'STAGE{number:03d}.DAT')):
  i=record_index*28
  ident,cl,level,direction,x,y,state,team=[record[key] for key in ['characterId','classId','level','direction','x','y','state','originalTeam']];eq=record['equipmentIds'];race=races[cl*86:(cl+1)*86]
  base=[min(999,struct.unpack_from('<h',race,a)[0]+max(0,level-1)*struct.unpack_from('<h',race,a+2)[0]) for a in [22,26,30,34,38,42,46]]
  gear=[dict(id=j,name=text(items[j*56:j*56+20]),attack=struct.unpack_from('<h',items,j*56+26)[0],defense=struct.unpack_from('<h',items,j*56+28)[0],range=struct.unpack_from('<H',items,j*56+44)[0]) for j in eq]
  out.append(dict(id=i//28+1,characterId=ident,classId=cl,name=names.get(ident,text(race[:20])) if ident!=10 else text(race[:20]),className=text(race[:20]),level=level,direction=direction,x=x,y=y,originalTeam=team,team='blue' if team==0 else 'npc' if team in [1,7] else 'red',state=state,equipment=gear,dropItem=record['dropItem'],dropGold=record['dropGold'],raw=list(b[i:i+28]),baseStats=base,hp=base[0],max=base[0],atk=base[2]+sum(g['attack'] for g in gear),defense=base[3]+sum(g['defense'] for g in gear),rise=struct.unpack_from('<H',race,58)[0],drop=struct.unpack_from('<H',race,60)[0],costs=list(struct.unpack_from('<8H',race,62)),mov=struct.unpack_from('<H',race,56)[0],reach=max([g['range'] for g in gear]+[1]),reward=struct.unpack_from('<h',race,20)[0],growth=[struct.unpack_from('<h',race,a+2)[0] for a in [22,26,30,34,38,42,46]],agility=base[6]+sum(struct.unpack_from('<h',items,j*56+34)[0] for j in eq)))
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
 bbox=ImageChops.difference(canvas.convert('RGB'),Image.new('RGB',canvas.size,(19,29,35))).getbbox() or (origin_x-32,origin_y-16,origin_x+32,origin_y+16);left,top,right,bottom=bbox;  # an all-blank map (e.g. STAGE61) keeps a minimal canvas
 left=max(0,left-24);top=max(0,top-24);right+=24;bottom+=24
 canvas=canvas.crop((left,top,right,bottom));folder=ROOT/'stages';folder.mkdir(exist_ok=True);canvas.save(folder/f'map{number:02d}.png')
 return dict(source=f'STAGE{number:02d}.MAP',w=w,h=h,size=size,cells=cells,originX=origin_x-left,originY=origin_y-top,imageWidth=canvas.width,imageHeight=canvas.height)
# Campaign flow: every chapter's battle uses the map/placement pair set right before op 29.
CHAPTERS=[n for n in range(1,31) if (SOURCE/f'Data/EVENT{n:02d}.DAT').exists()]
def event_flow(number_id):
 b=read(f'Data/EVENT{number_id:02d}.DAT');parsed=parse_event(b,f'EVENT{number_id:02d}.DAT');steps=[]
 for command in parsed['commands']:
  op=command['opcode'];payload=b[command['offset']+2:command['end_offset']]
  if op in [10,11] and payload:steps.append((op,Reader(payload).number(),command['offset']))
  elif op in (29,53):steps.append((op,None,command['offset']))
 return steps
MAPS=set();PLACEMENTS=set();BATTLES={}
for chapter in CHAPTERS:
 last_map=last_place=None
 for op,value,offset in event_flow(chapter):
  if op==10:MAPS.add(value);last_map=value
  elif op==11:PLACEMENTS.add(value);last_place=value
  elif op in (29,53) and chapter not in BATTLES:BATTLES[chapter]=dict(map=last_map,placement=last_place,startOpcode=op,titleCard=op==29)
MAPS={m for m in MAPS if (SOURCE/f'MAP/STAGE{m:02d}.MAP').exists()}
PLACEMENTS={n for n in PLACEMENTS if (SOURCE/f'Data/STAGE{n:03d}.DAT').exists()}
_map_cache={}
def cached_map(number):
 if number not in _map_cache:_map_cache[number]=map_data(number)
 return _map_cache[number]
# Preserve the already verified first battlefield exactly.
if (ROOT/'data.json').exists():
 old=json.loads((ROOT/'data.json').read_text())
 old['units']=units(1)  # Keep map geometry; rebuild stats from the validated STAGE layout.
 write('data.json',old)
else:
 old=dict(version=2,map=map_data(1),units=units(1));write('data.json',old)
 (ROOT/'map.png').write_bytes((ROOT/'stages/map01.png').read_bytes())
write('stages/stage01.json',old)
# Battle stages: stageNN.json = chapter NN's battle map + placement NN (mapNumber names the art).
for n,battle in sorted(BATTLES.items()):
 if n==1:continue
 m=cached_map(battle['map']);u=units(battle['placement']);valid={(c['x'],c['y']) for c in m['cells']};assert all((v['x'],v['y']) in valid for v in u),(n,'invalid unit position')
 write(f'stages/stage{n:02d}.json',dict(version=2,map=m,units=u,mapNumber=battle['map'],chapter=n));print('battle',n,'map',battle['map'],len(m['cells']),len(u))
# Scene maps (and battle maps reused by later chapters) keep their own number.
for n in sorted(MAPS-{1}):
 if n in BATTLES and BATTLES[n]['map']==n:continue
 u=units(n) if (SOURCE/f'Data/STAGE{n:03d}.DAT').exists() else []
 write(f'stages/stage{n:02d}.json',dict(version=2,map=cached_map(n),units=u,mapNumber=n));print('map',n)
# Stage records used by in-engine cut scenes.
write('stages/placements.json',{str(n):units(n) for n in sorted(PLACEMENTS|{1,2})})
write('stages/campaign.json',dict(chapters=CHAPTERS,battles={str(k):v for k,v in BATTLES.items()},maps=sorted(MAPS),placements=sorted(PLACEMENTS)))
def number(b):
 r=Reader(b);value=r.number();return value,r.pos
def event(number_id):
 b=read(f'Data/EVENT{number_id:02d}.DAT');parsed=parse_event(b,f'EVENT{number_id:02d}.DAT');labels=parsed['labels'];p=parsed['table_end']
 end=len(b);out=[];speaker=0;portrait_key='a';page=[];page_offset=0;last_actor_asset=None;actor_classes={}
 for command in parsed['commands']:
  i=command['offset']
  if i<p or i>=end:continue
  op=command['opcode'];payload=b[i+2:command['end_offset']]
  if op==0 and command['args']==[6]:out.append(dict(type='retreat_generics',offset=i))
  elif op==0 and len(command['args'])>=2 and int(command['args'][0]) in [18,19]:
   out.append(dict(type='script_cast',actor=int(command['args'][1]),release=int(command['args'][0])==19,offset=i))
  elif op==0 and len(command['args'])>=2 and int(command['args'][0]) in [16,17]:
   out.append(dict(type='shadow_fade',actor=int(command['args'][1]),fadeIn=int(command['args'][0])==16,period=200,offset=i))
  elif op in [4,5] and payload:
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
   if op==11:actor_classes={int(u['characterId']):int(u['classId']) for u in units(val)}
  elif op==19 and payload:
   asset_end=payload.find(b'\0');asset=payload[:asset_end].decode('ascii',errors='ignore');pos=asset_end+1;who,k=number(payload[pos:]);pos+=k;x,k=number(payload[pos:]);pos+=k;y,k=number(payload[pos:])
   last_actor_asset=asset
   char_asset=re.match(r'char_(\d+)',asset,re.I)
   if char_asset:actor_classes[who]=int(char_asset.group(1))
   out.append(dict(type='spawn',asset=asset,actor=who,x=x,y=y,offset=i))
  elif op==20 and payload:
   who,k=number(payload);x,j=number(payload[k:]);y,_=number(payload[k+j:])
   if last_actor_asset is None:raise ValueError(f'EVENT{number_id:02d} @{i}: actor creation without preceding asset')
   char_asset=re.match(r'char_(\d+)',last_actor_asset,re.I)
   if char_asset:actor_classes[who]=int(char_asset.group(1))
   out.append(dict(type='spawn',asset=last_actor_asset,actor=who,x=x,y=y,offset=i,reusedAsset=True))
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
   who,k=number(payload);suffix=text(payload[k:]);out.append(dict(type='graphic',actor=who,suffix=suffix,offset=i))
   if who in actor_classes:last_actor_asset=f'char_{actor_classes[who]:02d}{suffix.lower()}'
  elif op==38 and payload:
   who,k=number(payload);x,j=number(payload[k:]);y,_=number(payload[k+j:]);out.append(dict(type='screen_position',actor=who,x=x,y=y,offset=i))
  elif op==28 and payload:
   who,k=number(payload);x,j=number(payload[k:]);y,_=number(payload[k+j:]);out.append(dict(type='position',actor=who,x=x,y=y,offset=i))
  elif op in [2,3] and payload:
   period,_=number(payload);out.append(dict(type='fade',fadeIn=op==2,period=period,offset=i))
  elif op==9:out.append(dict(type='fade_wait',offset=i))
  elif op==14 and payload:
   track,_=number(payload);out.append(dict(type='music',track=track,offset=i))
  elif op==15 and payload:
   duration,k=number(payload);direction,_=number(payload[k:]);out.append(dict(type='music_fade',duration=duration,direction=direction,offset=i))
  elif op==27:out.append(dict(type='music_wait',offset=i))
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
  elif op==35:out.append(dict(type='clear_props',offset=i))
  elif op==37 and payload:
   who,k=number(payload);target,_=number(payload[k:]);out.append(dict(type='face_actor',actor=who,target=target,offset=i))
  elif op==31 and payload:
   who,k=number(payload);direction,_=number(payload[k:]);out.append(dict(type='face',actor=who,direction=direction,offset=i))
  elif op in (29,53):out.append(dict(type='battle',offset=i,titleCard=op==29,startOpcode=op))
  elif op==30:out.append(dict(type='end',offset=i))
 def label_nodes(label):
  start=labels[label];stop=min([offset for offset in labels.values() if offset>start] or [len(b)])
  return [v for v in out if start<=v['offset']<stop]
 begin=label_nodes('begin')
 begin=begin[:next((i+1 for i,v in enumerate(begin) if v['type']=='battle'),len(begin))]
 complete=label_nodes('complete') if 'complete' in labels else []
 complete=complete[:next((i+1 for i,v in enumerate(complete) if v['type']=='end'),len(complete))]
 # In-battle sections (battleNN/beatNN/afterNN/start...): nodes from the label to the next label.
 ordered=sorted(labels.items(),key=lambda kv:kv[1]);sections={}
 for index,(name,offset) in enumerate(ordered):
  if name in ['begin','complete','restart']:continue
  stop=ordered[index+1][1] if index+1<len(ordered) else len(b)
  sections[name]=[v for v in out if offset<=v['offset']<stop]
 return dict(source=f'EVENT{number_id:02d}.DAT',labels=labels,begin=begin,complete=complete,sections=sections,raw_commands=parsed['commands'],label_entries=parsed['label_entries'],unparsed_ranges=parsed['unparsed_ranges'])
EVENTS={str(n):event(n) for n in CHAPTERS}
write('events.json',EVENTS)
# APD3: 16-byte header; names 256 each; parts 20; patterns 520; names/indexes 36; ASCII script pool.
anim_out=ROOT/'animations';anim_out.mkdir(exist_ok=True)
classes={u['classId'] for n in sorted(PLACEMENTS|{1,2}) for u in units(n)}
classes.update(range(0,20,2))
metadata={}
props={-1001:'ST51C',-1002:'NPC_00A',-1003:'NPC_01A',-1004:'CHAR_02V',-1005:'CHAR_16D',-1006:'CHAR_16F'}
for cl in classes:
 for suffix in 'ABCDEFGHI FVZ'.replace(' ',''):
  if (SOURCE/f'Sprite/CHAR_{cl:02d}{suffix}.APD').exists():props[-2000-cl*26-(ord(suffix)-65)]=f'CHAR_{cl:02d}{suffix}'
props[-1007]='HEALING';props[-1008]='EDGE';props[-5000]='ARROW';props[-5001]='MISSILE'
# Spawned scene assets from every chapter keep the fixed ids above and get stable new ids after them.
known={v.upper() for v in props.values()};extra=sorted({str(node['asset']).upper() for ev in EVENTS.values() for part in [ev['begin'],ev['complete'],*ev['sections'].values()] for node in part if node['type']=='spawn' and node['asset']}-known)
for index,asset in enumerate(extra):
 if (SOURCE/f'Sprite/{asset}.APD').exists():props[-1100-index]=asset
magic_records=read('Data/MAGIC.DAT')
fixed_records(magic_records,54,'MAGIC.DAT')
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
  rows,_=read_actions(b,apd.name);compiled=compile_actions(rows,source=apd.name)
  for row,groups in zip(rows,compiled):
   name=row['name'];script=row['script'];frames=[frame for group in groups for frame in group['frames']];indices=[frame['pattern'] for frame in frames]
   anims[name]=dict(indices=indices,ms=frames[0]['ms'] if frames else 200,script=script,source=apd.name,groups=groups,compiled_frames=frames)
   if name in ['F.STAND','B.STAND']:
    for index in indices:
     if not 0<=index<nf:continue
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
  # Render native script flips about the unshifted pattern origin, then apply foot anchor.
  variants={}
  for action in anims.values():
   for frame in action['compiled_frames']:
    key=(frame['pattern'],frame['flip'])
    if key in variants:continue
    index,flip=key;valid=0<=index<len(patterns)
    if valid:image,offset=rendered[index];image=image.copy();offset=offset[:];height=source_heights[index]
    else:image=Image.new('RGBA',(1,1));offset=[0,0];height=0
    if flip&1:image=image.transpose(Image.Transpose.FLIP_LEFT_RIGHT);offset[0]=-offset[0]-image.width
    if flip&2:image=image.transpose(Image.Transpose.FLIP_TOP_BOTTOM);offset[1]=-offset[1]-image.height-2*foot
    variants[key]=(len(rendered),valid)
    rendered.append((image,offset));source_heights.append(height)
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
   frames=[]
   for source_frame in a['compiled_frames']:
    pattern=source_frame['pattern'];flip=source_frame['flip'];index,valid=variants[(pattern,flip)]
    frames.append(dict(atlas=atlas_name,region=rects[index],offset=rendered[index][1],pattern=pattern,flip=flip,validPattern=valid,sourceHeight=source_heights[index]))
   meta[name]={'ms':a['ms'],'source':a['source'],'script':a['script'],'groups':a['groups'],'frames':frames}

 metadata[str(cl)]=meta
 print('animations',cl,len(meta),sum(len(v['frames']) for v in meta.values()))
write('animations/animations.json',metadata)
# Portrait IDs are the original event operands. Retain known names; generic names are not invented.
portrait_dir=ROOT/'portraits/characters';portrait_dir.mkdir(exist_ok=True,parents=True)
SPEAKERS=sorted({int(node['speaker']) for ev in EVENTS.values() for part in [ev['begin'],ev['complete'],*ev['sections'].values()] for node in part if node['type']=='dialogue' and int(node['speaker'])>0}|{1,2,3,4,5,6,9,11,12,13,19,20})
for ident in SPEAKERS:
 path=SOURCE/f'BMP/FACE{ident:02d}A.BMP'
 if path.exists():Image.open(io.BytesIO(dec(path.read_bytes()))).convert('RGBA').save(portrait_dir/f'{ident}.png')
print('decoded dialogue pages',[(n,len(EVENTS[str(n)]['begin']),len(EVENTS[str(n)]['complete'])) for n in CHAPTERS])

for chapter in CHAPTERS:
 for phase in ['begin','complete','sections']:
  for node in ([n for part in EVENTS[str(chapter)]['sections'].values() for n in part] if phase=='sections' else EVENTS[str(chapter)][phase]):
   if node['type']!='dialogue':continue
   ident=node['speaker'];expression=node['portrait'].upper()
   source=SOURCE/f'BMP/FACE{ident:02d}{expression}.BMP'
   if source.exists():Image.open(io.BytesIO(dec(source.read_bytes()))).convert('RGBA').save(portrait_dir/f'{ident}_{expression.lower()}.png')

magic=read('Data/MAGIC.DAT')
write('magic.json',[dict(id=i,name=text(magic[i*54:i*54+20]).replace('_',' '),level=struct.unpack_from('<h',magic,i*54+20)[0],cost=struct.unpack_from('<h',magic,i*54+22)[0],elements=list(struct.unpack_from('<3h',magic,i*54+24)),minimum=struct.unpack_from('<h',magic,i*54+30)[0],reach=struct.unpack_from('<h',magic,i*54+32)[0],effect=text(magic[i*54+34:i*54+46]),soundId=struct.unpack_from('<H',magic,i*54+46)[0],target=struct.unpack_from('<h',magic,i*54+48)[0],shape=struct.unpack_from('<h',magic,i*54+50)[0],mask=struct.unpack_from('<H',magic,i*54+52)[0]) for i in range(len(magic)//54)])
write('combat-stats.json',{str(cl):dict(enemyMagic=list(struct.unpack_from('<4H',races,cl*86+78)),itemElements={str(i):list(struct.unpack_from('<3h',items,i*56+36)) for i in range(len(items)//56)},elements=list(struct.unpack_from('<3h',races,cl*86+50)),gear={str(i):list(struct.unpack_from('<6h',items,i*56+26)) for i in range(len(items)//56)}) for cl in classes})

audio_dir=ROOT/'audio';audio_dir.mkdir(exist_ok=True)
for path in (SOURCE/'WAVE').glob('*.WAV'):(audio_dir/path.name.lower()).write_bytes(dec(path.read_bytes()))
# Title and game-over art for the remake's own menus.
(ROOT/'ui').mkdir(exist_ok=True)
for name in ['TITLE','GAMEOVER']:Image.open(io.BytesIO(read(f'BMP/{name}.BMP'))).convert('RGB').save(ROOT/'ui'/f'{name.lower()}.png')
