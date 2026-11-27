"""APD character-stream compiler (FS 43332a/4339f0/434046/434337).

No resource contents are embedded. Groups retain annotation/event/flip data so
extraction and playback consume the same interpretation of a script.
"""
from copy import deepcopy
import re
from binary_reader import Reader, FormatError

def read_actions(data, source='<apd>'):
    r=Reader(data,source)
    signature=r.take(4)
    if signature not in (b'3DPA',b'2DPA'):raise FormatError('unsupported APD signature',source)
    r.take(4);ni,np,nf,na=r.unpack('<4H')
    action_start=16+ni*256+np*20+nf*(520 if signature==b'3DPA' else 72)
    pool=action_start+na*36;r.seek(pool);rows=[]
    for i in range(na):
        r.seek(action_start+i*36);name=r.take(32).split(b'\0')[0].decode('ascii')
        offset,length=r.unpack('<HH');r.seek(pool+offset)
        try:script=r.take(length).decode('ascii').rstrip('\0')
        except UnicodeDecodeError as e:raise FormatError('invalid APD script',source,r.pos-length+e.start) from e
        rows.append({'name':name,'script':script})
    return rows,nf

def compile_script(script, resolve=None, source='<apd>'):
    groups=[];pending=[];requested=0;speed=200;mode=None;axis=0;delta=[0,0]
    flags=0;flip=0;annotation=-1;annotation_kind=255;pos=0
    def fail(message):raise FormatError(message,source,pos)
    def preceding(at):
        text=script[max(0,at-2):at]
        if not text or text[-1] not in 'HV':return 0
        return (1 if 'H' in text else 0)|(2 if 'V' in text else 0)
    def finish(eof=False):
        nonlocal pending,requested,delta
        if not pending:
            if eof:return
            if not groups:fail('movement group has no preceding patterns')
            previous=groups[-1]['frames']
            pending=deepcopy(previous)
        count=requested or len(pending)
        if count<0 or count>256:fail('APD group frame count out of range')
        frames=[deepcopy(pending[i%len(pending)]) for i in range(count)]
        groups.append({'frames':frames,'delta':delta[:]})
        pending=[];requested=0;delta=[0,0]
    while pos<len(script):
        char=script[pos]
        if char=='\0':break
        if char in '\r\n':pos+=1;continue
        if char in ' ,':flip &= 12;pos+=1;continue
        if char in 'HV':pos+=1;continue
        if char in 'PSNM':
            mode=char
            if char in 'PM':
                value=preceding(pos);flip=(flip|(value<<2)) if value else flip&~12
            if char=='M':axis=0
            pos+=1;continue
        if char=='-':flags|=1;pos+=1;continue
        if char in 'ABCD':flags=(flags&~30)|(1<<(ord(char)-64));pos+=1;continue
        if char=='(':
            end=script.find(')',pos+1)
            if end<0:fail('unterminated APD annotation')
            value=script[pos+1:end];match=re.fullmatch(r'(#?)(\d+)',value)
            if not match:fail('unsupported APD annotation')
            annotation=int(match[2]);annotation_kind=int(bool(match[1]));pos=end+1;continue
        if char=='@':
            value=preceding(pos);flip=(flip|(value<<4)) if value else flip&~48
            match=re.match(r'[^ ,\x00]+',script[pos+1:])
            if not match:fail('empty APD reference')
            if len(match[0])>32:fail('APD reference exceeds native name capacity')
            name=match[0]
            if resolve is None:fail('APD reference requires ordered action context')
            copied=deepcopy(resolve(name));reference_flip=(flip>>4)&3
            # 434337 copies completed groups; the pending group is not finalized.
            if pending or requested:fail('reference inside unfinished APD group')
            for group in copied:
                for frame in group['frames']:frame['flip']^=reference_flip
                for j in range(2):
                    if reference_flip&(1<<j):group['delta'][j]*=-1
            groups.extend(copied);pos+=1+len(name);continue
        match=re.match(r'\d+',script[pos:])
        if not match:fail(f'unrecognized APD character {char!r}')
        value=int(match[0]);prefix=preceding(pos);flip=(flip|prefix) if prefix else flip&~3;effective=(flip&3)^((flip>>2)&3)^((flip>>4)&3)
        event=next((i for i in range(1,5) if flags&(1<<i)),0)
        if mode=='S':speed=value
        elif mode=='N':requested=value
        elif mode=='M':
            delta[axis]=(-value if flags&1 else value)*(-1 if effective&(1<<axis) else 1)
            axis^=1;flags=0
            if axis==0:finish()
        elif mode=='P':
            if flags&1:
                if pending and pending[-1]['pattern']!=value:
                    start=pending[-1]['pattern'];step=1 if start<value else -1
                    for pattern in range(start+step,value+step,step):
                        pending.append(dict(pattern=pattern,ms=speed,event=0,flip=effective,annotation=-1,annotation_kind=255))
                    pending[-1].update(event=event,annotation=annotation,annotation_kind=annotation_kind)
            else:pending.append(dict(pattern=value,ms=speed,event=event,flip=effective,annotation=annotation,annotation_kind=annotation_kind))
            flags=0
            if len(pending)>256:fail('APD group exceeds native 256-frame capacity')
        else:fail('number without APD command')
        annotation=-1;annotation_kind=255;pos+=len(match[0])
    if mode=='M' and axis:fail('incomplete movement pair')
    finish(eof=True)
    return groups

def compile_actions(rows, pattern_count=None, source='<apd>'):
    compiled={}
    # Native references search strictly forward, and files compile in reverse.
    for index in range(len(rows)-1,-1,-1):
        def resolve(name):
            target=next((j for j in range(index+1,len(rows)) if rows[j]['name'].casefold()==name.casefold()),None)
            if target is None:raise FormatError(f'missing forward APD reference {name}',source)
            return compiled[target]
        groups=compile_script(rows[index]['script'],resolve,f"{source}:{rows[index]['name']}")
        if pattern_count is not None:
            for group in groups:
                for frame in group['frames']:
                    if not 0<=frame['pattern']<pattern_count:raise FormatError(f"pattern {frame['pattern']} outside {pattern_count}",source)
        compiled[index]=groups
    return [compiled[i] for i in range(len(rows))]

def collect_annotations(groups):
    """Return the frame ordinals retained by native collector 409243.

    Ordinals span movement groups and include frames without annotations.
    They are not milliseconds or game update ticks.
    """
    result=[];ordinal=0
    for group in groups:
        for frame in group['frames']:
            if frame['annotation'] != -1:
                result.append(dict(frame=ordinal,annotation=frame['annotation'],
                                   annotationKind=frame['annotation_kind']))
            ordinal+=1
    return result

def resolve_sound_annotation(value, kind, sound_map=None):
    """Describe the battle sequence consumer, without playing or guessing audio.

    4464fc passes kind 0 directly to 44678b (battle%02d.wav). Kind 1
    indexes the mutable 256-entry table at 469148. Standalone APD data does
    not provide that table; keep the reference unresolved unless supplied.
    """
    if kind == 0:
        sound_id=value
    elif kind == 1:
        if not 0 <= value < 256:
            return dict(resolution='invalid_sound_map_index',soundId=None,wave=None)
        if sound_map is None or value not in sound_map:
            return dict(resolution='requires_sound_map',soundId=None,wave=None)
        sound_id=sound_map[value]
    else:
        return dict(resolution='unsupported_annotation_kind',soundId=None,wave=None)
    if sound_id < 0:
        return dict(resolution='unassigned_sound',soundId=sound_id,wave=None)
    return dict(resolution='resolved',soundId=sound_id,wave=f'battle{sound_id:02d}.wav')
