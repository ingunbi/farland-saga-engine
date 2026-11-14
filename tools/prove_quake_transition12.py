from pathlib import Path
exec((Path(__file__).with_name("x86_reference.py")).read_text(),globals())
u.mem_write(0x457520,struct.pack('<i',2));u.mem_write(0x4575ac,struct.pack('<I',0))
from unicorn import UC_HOOK_CODE
u.hook_add(UC_HOOK_CODE,lambda vm,addr,size,user:vm.emu_stop() if addr==0x414125 else None)
rows=[]
for now in range(0,4501,10):
 bp=0x1008000;u.reg_write(UC_X86_REG_EBP,bp);u.reg_write(UC_X86_REG_ESP,bp-0x300);u.mem_write(bp+8,struct.pack('<I',now))
 u.emu_start(0x41379c,0x413897,count=10000)
 phase=struct.unpack('<i',u.mem_read(0x457520,4))[0]
 if now in [0,20,40,100,500,1800,2500,4000,4320,4340] or phase==-1:
  raw=bytes(u.mem_read(0x457120,112*4));palette=[[raw[i*4+2],raw[i*4+1],raw[i*4]] for i in range(112)];rows.append(dict(now=now,phase=phase,palette=palette))
 if phase==-1:break
(ROOT/'quake-transition-reference.json').write_text(json.dumps(dict(source='Isolated original palette-wave kernel 41379c..413897',vectors=rows),separators=(',',':')))
print('Palette references',len(rows),'final_ms',now,'phase',phase)
