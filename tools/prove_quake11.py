from pathlib import Path
exec((Path(__file__).with_name("x86_reference.py")).read_text(),globals())
from unicorn import UC_HOOK_CODE
particles=[[1,0,100,500,0,1],[2,0,200,480,0,2],[3,0,300,1,0,1]]
u.mem_write(0x457108,struct.pack('<I',3))
u.mem_write(0x4575c8,b''.join(struct.pack('<6i',*p) for p in particles))
rows=[]
for now in [0,1000,3500,3900]:
 bp=0x1008000;u.reg_write(UC_X86_REG_EBP,bp);u.reg_write(UC_X86_REG_ESP,bp-0x300);u.mem_write(bp+8,struct.pack('<I',now));u.mem_write(0x4575ac,struct.pack('<I',4000))
 positions=[];trace=[];shake=[]
 def hook(vm,address,size,_):
  ins=next(md.disasm(bytes(vm.mem_read(address,size)),address))
  if ins.mnemonic!='call':return
  sp=vm.reg_read(UC_X86_REG_ESP);args=struct.unpack('<6I',vm.mem_read(sp,24))
  if ins.op_str=='0x41478d':trace.append(args[0]);return
  if ins.op_str=='0x409d43':positions.append(list(struct.unpack('<2i',vm.mem_read(sp+4,8))))
  if ins.op_str=='0x442afd':shake.extend(struct.unpack('<2i',vm.mem_read(sp+4,8)))
  vm.reg_write(UC_X86_REG_EAX,1);vm.reg_write(UC_X86_REG_EIP,address+size)
 h=u.hook_add(UC_HOOK_CODE,hook);u.emu_start(0x413456,0x413595,count=20000);u.hook_del(h)
 rows.append(dict(now=now,positions=positions,moduli=trace,shake=shake,particles=[list(struct.unpack('<6i',u.mem_read(0x4575c8+i*24,24))) for i in range(3)],words=list(struct.unpack('<3I',u.mem_read(0x452988,12)))))
(ROOT/'quake-reference.json').write_text(json.dumps(dict(initial=particles,vectors=rows),separators=(',',':')))
print('Original quake callback references',len(rows))
