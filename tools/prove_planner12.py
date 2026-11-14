from pathlib import Path
exec((Path(__file__).with_name("x86_reference.py")).read_text(),globals())
from unicorn import UC_HOOK_CODE
cases=[dict(name='flat',start=[2,2],end=[7,2],cells=[],actors=[[7,2,2,28,0]]),dict(name='wall',start=[2,2],end=[7,2],cells=[[4,2,16]],actors=[[7,2,2,28,0]]),dict(name='middle_actor',start=[2,2],end=[7,2],cells=[],actors=[[4,2,3,180,0],[7,2,2,28,0]]),dict(name='step',start=[2,2],end=[7,2],cells=[[7,2,4]],actors=[[7,2,2,28,0]]),dict(name='diagonal',start=[7,7],end=[2,3],cells=[[4,5,10]],actors=[[2,3,2,28,0]]),dict(name='disabled',start=[2,2],end=[7,2],cells=[],actors=[[7,2,2,28,4]]),dict(name='short',start=[2,2],end=[3,2],cells=[],actors=[[3,2,2,28,0]])]
cases.extend([dict(name='blocked_ground',start=[2,2],end=[7,2],cells=[[4,2,100]],actors=[[7,2,2,28,0]]),dict(name='descending',start=[2,2],end=[7,2],cells=[[2,2,8]],actors=[[7,2,2,28,0]])])
rows=[]
for case in cases:
 u=Uc(UC_ARCH_X86,UC_MODE_32);u.mem_map(0x400000,0x80000)
 for vs,r,sz,off in sections:u.mem_write(0x400000+r,exe[off:off+sz])
 # Math adapter for CRT sqrt: preserves x87 calling convention.
 u.mem_write(0x44c020,bytes.fromhex('dd442404d9fac3'))
 u.mem_map(0x1000000,0x20000);u.mem_map(0x2000000,0x20000)
 heights={(x,y):h for x,y,h in case['cells']};actors={(x,y):(ident,h,state) for x,y,ident,h,state in case['actors']}
 for x,y,ident,h,state in case['actors']:u.mem_write(0x2010000+ident*128+0x10,struct.pack('<H',state))
 sp=0x1010000;u.reg_write(UC_X86_REG_ESP,sp);u.reg_write(UC_X86_REG_FPCW,0x37f)
 out=[0x2000000+i*0x1000 for i in range(7)]
 u.mem_write(sp,struct.pack('<I13I',0x1000100,*out,*case['start'],*case['end'],0,0x2008000))
 def hook(vm,address,size,_):
  ins=next(md.disasm(bytes(vm.mem_read(address,size)),address))
  if ins.mnemonic!='call':return
  target=ins.op_str;esp=vm.reg_read(UC_X86_REG_ESP);args=struct.unpack('<4i',vm.mem_read(esp,16));ret=None
  if target=='0x41e7e3':
   vm.mem_write(0x2009000,struct.pack('<h',heights.get(tuple(args[:2]),0)));ret=0x2009000
  elif target=='0x444463':ret=0x2010000+actors[tuple(args[:2])][0]*128 if tuple(args[:2]) in actors else 0
  elif target=='0x44415f':ret=actors.get(tuple(args[:2]),(0,0,0))[1]
  elif target=='0x41fa96':
   x,y,px,py=args;vm.mem_write(px,struct.pack('<i',(x-y)*32));vm.mem_write(py,struct.pack('<i',(x+y)*16-heights.get((x,y),0)*8));ret=1
  if ret is not None:vm.reg_write(UC_X86_REG_EAX,ret);vm.reg_write(UC_X86_REG_EIP,address+size)
 u.hook_add(UC_HOOK_CODE,hook);u.emu_start(0x4436b1,0x1000100,count=1000000)
 index=struct.unpack('<I',u.mem_read(out[5],4))[0];curve=struct.unpack('<I',u.mem_read(out[6],4))[0]
 # Sample count is retained in the planner stack local even after return.
 count=struct.unpack('<i',u.mem_read(sp-4-0x424,4))[0]
 cells=[list(struct.unpack('<i',u.mem_read(out[0]+i*4,4))+struct.unpack('<i',u.mem_read(out[1]+i*4,4))) for i in range(count+1)]
 samples=[list(struct.unpack('<3h',u.mem_read(out[4]+i*6,6))) for i in range(count+1)]
 handle=u.reg_read(UC_X86_REG_EAX);ident=(handle-0x2010000)//128 if handle else 0
 rows.append(dict(**case,count=count,curved=curve,hit_index=index,hit_actor=ident,disabled=struct.unpack('<I',u.mem_read(0x2008000,4))[0],path=cells,samples=samples))
 print(case['name'],count,curve,index,ident)
(ROOT/'planner-reference.json').write_text(json.dumps(dict(source='FS.exe 4436b1 full planner; synthetic map/actor/sprite-height and x87 sqrt adapters; not gameplay',vectors=rows),separators=(',',':')))
