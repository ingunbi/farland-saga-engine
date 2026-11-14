"""Run isolated effect initializers; rendering/audio calls are successful no-op adapters.
This is not a game process or combat replay. Records are initializer RNG/state only.
"""
from pathlib import Path
exec((Path(__file__).with_name("x86_reference.py")).read_text(),globals())
from unicorn import UC_HOOK_CODE
results=[]
starts={12:0x40e79f,19:0x40e877,35:0x40ea2f,47:0x40ed9f,58:0x40efcb,64:0x40f210}
for spell,start in starts.items():
 u=Uc(UC_ARCH_X86,UC_MODE_32);u.mem_map(0x400000,0x80000)
 for vs,r,sz,off in sections:u.mem_write(0x400000+r,exe[off:off+sz])
 u.mem_map(0x1000000,0x10000);u.mem_map(0x2000000,0x20000)
 actor=bytearray(124);struct.pack_into('<ii',actor,8,12,12);u.mem_write(0x2010000,bytes(actor))
 for idx in range(2):
  target=bytearray(124);struct.pack_into('<ii',target,8,12+idx,14+idx);u.mem_write(0x2011000+idx*128,bytes(target));u.mem_write(0x467b60+idx*28,struct.pack('<I',0x2011000+idx*128))
 u.mem_write(0x4683d8,struct.pack('<I',2));u.mem_write(0x457110,struct.pack('<2i',12,14));u.mem_write(0x45711c,struct.pack('<I',101))
 bp=0x1008000;u.reg_write(UC_X86_REG_EBP,bp);u.reg_write(UC_X86_REG_ESP,bp-0x200);u.mem_write(bp+8,struct.pack('<4I',0x2010000,0x467b60,2,spell));trace=[];spawn=[0]
 def hook(vm,address,size,_):
  if address==0x40ff04:vm.emu_stop();return
  ins=next(md.disasm(bytes(vm.mem_read(address,size)),address))
  if ins.mnemonic!='call':return
  sp=vm.reg_read(UC_X86_REG_ESP);args=struct.unpack('<8I',vm.mem_read(sp,32))
  if ins.op_str=='0x41478d':trace.append(args[0]);return
  if ins.op_str=='0x44bb98':return
  # All other calls in these initializer blocks create/configure graphics or format labels.
  if ins.op_str=='0x40953c':spawn[0]+=1;ret=spawn[0]
  elif ins.op_str=='0x41fa2f':
   vm.mem_write(args[2],struct.pack('<i',(args[0]-args[1])*32));vm.mem_write(args[3],struct.pack('<i',(args[0]+args[1])*16));ret=1
  else:ret=1
  vm.reg_write(UC_X86_REG_EAX,ret);vm.reg_write(UC_X86_REG_EIP,address+size)
 u.hook_add(UC_HOOK_CODE,hook)
 try:u.emu_start(start,0x40ff04,count=200000)
 except Exception as e:print('FAIL',spell,e);raise
 count=struct.unpack('<I',u.mem_read(0x457108,4))[0]
 particles=[list(struct.unpack('<6i',u.mem_read(0x4575c8+idx*24,24))) for idx in range(count)]
 results.append({'spell':spell,'targets':2,'spawn_count':spawn[0],'moduli':trace,'rng_words':list(struct.unpack('<3I',u.mem_read(0x452988,12))),'particles':particles})
 print(spell,'particles',count,'calls',len(trace),'first',trace[:8],particles[:2])
(ROOT/'effect-init-reference.json').write_text(json.dumps({'source':'FS.exe effect initializer kernels; successful graphics allocation adapters; original RNG executed','initial':[167,19960,5150],'vectors':results},separators=(',',':')))
