from pathlib import Path
exec((Path(__file__).with_name("x86_reference.py")).read_text(),globals())
from unicorn import UC_HOOK_CODE
from PIL import Image
u.mem_map(0x2000000,0x100000)
surface=0x2000000;vtable=0x2001000;pixels=0x2010000
u.mem_write(surface,struct.pack('<I',vtable));u.mem_write(vtable+0x64,struct.pack('<I',0x1000200));u.mem_write(vtable+0x80,struct.pack('<I',0x1000300))
def hook(vm,address,size,_):
 if address not in [0x1000200,0x1000300]:return
 sp=vm.reg_read(UC_X86_REG_ESP);args=struct.unpack('<6I',vm.mem_read(sp,24));ret=args[0]
 if address==0x1000200:
  desc=args[3];vm.mem_write(desc+16,struct.pack('<I',640));vm.mem_write(desc+36,struct.pack('<I',pixels));pop=24
 else:pop=12
 vm.reg_write(UC_X86_REG_EAX,0);vm.reg_write(UC_X86_REG_ESP,sp+pop);vm.reg_write(UC_X86_REG_EIP,ret)
u.hook_add(UC_HOOK_CODE,hook)
table=list(struct.unpack_from('<91H',exe,at(0x452aa8)))
for degree in range(90,0,-1):
 radius=600 if degree==90 else (600*table[degree])>>16
 sp=0x1008000;u.reg_write(UC_X86_REG_ESP,sp);u.mem_write(sp,struct.pack('<6I',0x1000100,surface,320,240,radius,32+degree))
 u.emu_start(0x41412a,0x1000100,count=100000)
Image.frombytes('L',(640,480),bytes(u.mem_read(pixels,640*480))).save(str(ROOT/'terrain/quake-mask.png'))
print('Original 41412a indexed circle mask extracted; distinct indices',len(set(u.mem_read(pixels,640*480))))
