"""Instruction-boundary EVENT reader, based on 4182a4 dispatch and 41a70c."""
from binary_reader import Reader, FormatError

# n: escaped signed integer; s: NUL-terminated CP949 text. Actor lookup consumes n.
SCHEMAS = {
 0:'n',1:'n',2:'n',3:'n',6:'s',7:'ns',8:'nsn',9:'',10:'n',11:'n',12:'nn',13:'n',
 14:'n',15:'nn',16:'s',17:'n',18:'nnnnn',19:'snnn',20:'nnn',21:'n',22:'nn',23:'nn',
 24:'n',25:'nss',26:'n',27:'',28:'nnn',29:'',30:'',31:'nn',32:'s',33:'n',34:'',35:'',
 36:'',37:'nn',38:'nnn',39:'ns',40:'ns',42:'sn',43:'sn',44:'sn',45:'',46:'s',47:'',
 48:'',50:'sn',51:'',52:'n',53:''}

# 41bbcf: FF00 subcommand operands. Unknown subcommands are native no-ops.
SUBCOMMANDS = {i:'' for i in range(56)}
for i in (2,9,13,15,16,17,18,19,24,28,31,32,33,34,39,40,41,42,45,46,48,49,52,54):
    SUBCOMMANDS[i]='n'
for i in (3,5,26):SUBCOMMANDS[i]='nn'
SUBCOMMANDS[51]='s'

def parse_event(data, source='<event>'):
    header=Reader(data,source);labels={};label_entries=[]
    while header.remaining() and header.data[header.pos]!=255:
        name=header.cstring('ascii');value=header.u32()
        label_entries.append({'name':name,'offset':value})
        if value>=len(data): raise FormatError('label outside file',source,value)
        if name.casefold() not in {key.casefold() for key in labels}:labels[name]=value
    if not header.remaining():raise FormatError('missing event instruction stream',source,header.pos)
    table_end=header.pos;commands={}
    def block(offset):
        if offset<table_end:raise FormatError('label points into header',source,offset)
        r=Reader(data,source,offset)
        while r.remaining() and r.pos not in commands:
            start=r.pos
            if r.u8()!=255:raise FormatError('expected instruction marker; refusing delimiter search',source,start)
            opcode=r.u8();args=[];terminal=opcode==36 or opcode>53
            if opcode==0:
                subtype=r.number();args.append(subtype)
                for field in SUBCOMMANDS.get(subtype,''):
                    args.append(r.number() if field=='n' else r.cstring())
            elif opcode in (4,5):
                who=r.number();args.append(who)
                if who!=0:args.append(r.cstring('ascii'))
            elif opcode==41:
                args.append(r.cstring('ascii'))
                if r.remaining() and 97<=r.data[r.pos]<=122:args.append(r.cstring('ascii'))
                else:args.append(r.number())
            elif opcode==49:
                while True:
                    value=r.number();args.append(value)
                    if value<=0:break
            elif opcode in SCHEMAS:
                for field in SCHEMAS[opcode]:args.append(r.number() if field=='n' else r.cstring())
            elif not terminal:raise FormatError(f'unknown operand schema {opcode}',source,start)
            commands[start]={'offset':start,'end_offset':r.pos,'opcode':opcode,'args':args,
                             'terminal':terminal,'known_schema':opcode<=53,
                             'payload_hex':data[start+2:r.pos].hex()}
            if terminal:return
    for offset in sorted(set([table_end,*[entry['offset'] for entry in label_entries]])):block(offset)
    ordered=[commands[k] for k in sorted(commands)]
    for a,b in zip(ordered,ordered[1:]):
        if a['end_offset']>b['offset']:raise FormatError('overlapping instructions / label inside operand',source,b['offset'])
    starts=set(commands)
    for name,offset in labels.items():
        if offset not in starts:raise FormatError(f'label {name} not on instruction boundary',source,offset)
    gaps=[];cursor=table_end
    for node in ordered:
        if cursor<node['offset']:gaps.append([cursor,node['offset']])
        cursor=node['end_offset']
    if cursor<len(data):gaps.append([cursor,len(data)])
    return {'labels':labels,'label_entries':label_entries,'commands':ordered,'table_end':table_end,'unparsed_ranges':gaps}
