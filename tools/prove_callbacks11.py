from pathlib import Path
exec((Path(__file__).with_name("x86_reference.py")).read_text(),globals())
from unicorn import UC_HOOK_CODE
u.mem_map(0x2000000,0x10000)
respawns=[]
for kind in ['fall','ring','fall','ring']:
 bp=0x1008000;u.reg_write(UC_X86_REG_EBP,bp);u.reg_write(UC_X86_REG_ESP,bp-0x300)
 u.mem_write(0x457118,struct.pack('<I',0x2000000));u.mem_write(0x2000000,struct.pack('<6i',1,0,0,0,0,0));u.mem_write(bp-12,struct.pack('<i',0))
 trace=[];positions=[]
 def hook(vm,address,size,_):
  ins=next(md.disasm(bytes(vm.mem_read(address,size)),address))
  if ins.mnemonic!='call':return
  sp=vm.reg_read(UC_X86_REG_ESP);args=struct.unpack('<4I',vm.mem_read(sp,16))
  if ins.op_str=='0x41478d':trace.append(args[0]);return
  if ins.op_str in ['0x415bbc','0x415af8']:return
  if ins.op_str=='0x409d43':positions.append(list(struct.unpack('<2i',vm.mem_read(sp+4,8))))
  vm.reg_write(UC_X86_REG_EAX,1);vm.reg_write(UC_X86_REG_EIP,address+size)
 h=u.hook_add(UC_HOOK_CODE,hook)
 u.emu_start(0x41230d if kind=='fall' else 0x41246b,0x412372 if kind=='fall' else 0x4124d9,count=10000);u.hook_del(h)
 pos=positions[0] if kind=='fall' else list(struct.unpack('<2i',u.mem_read(0x2000008,8)))
 respawns.append(dict(kind=kind,moduli=trace,position=pos,words=list(struct.unpack('<3I',u.mem_read(0x452988,12)))))
ballistics=[]
for dx,dy,arc,count in [(128,64,0,9),(128,64,103,11),(-96,48,81,13),(32,-16,-8,7),(224,112,181,16)]:
 sp=0x1008000;u.reg_write(UC_X86_REG_ESP,sp);u.reg_write(UC_X86_REG_FPCW,0x37f)
 u.mem_write(sp,struct.pack('<4I4i',0x1000100,0x2001000,0x2002000,0x2003000,dx,dy,arc,count))
 u.emu_start(0x4355c9,0x1000100,count=20000)
 samples=[list(struct.unpack('<3h',u.mem_read(0x2003000+i*6,6))) for i in range(count+1)]
 ballistics.append(dict(dx=dx,dy=dy,arc=arc,count=count,samples=samples))
(ROOT/'callback-reference.json').write_text(json.dumps(dict(source='Isolated FS.exe respawn kernels and 4355c9 trajectory sampler. Graphics calls adapted; not game playback.',respawns=respawns,ballistics=ballistics),separators=(',',':')))
print('Original x86 references:',len(respawns),'respawns;',len(ballistics),'full trajectories')
