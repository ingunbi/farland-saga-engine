from pathlib import Path
exec((Path(__file__).with_name("x86_reference.py")).read_text(),globals())
u.mem_map(0x2000000,0x10000)
rows=[]
for source,target in [(1,11),(11,14),(11,4),(11,11),(11,19)]:
 sp=0x1008000;u.reg_write(UC_X86_REG_ESP,sp);u.mem_write(sp,struct.pack('<4I',0x1000100,0x2000000,source,target));u.emu_start(0x4368ad,0x1000100,count=20000)
 values=list(struct.unpack('<'+'i'*target,u.mem_read(0x2000000,target*4)))
 rows.append(dict(source=source,target=target,indices=values))
(ROOT/'projectile-frame-reference.json').write_text(json.dumps(rows,separators=(',',':')))
print('Original projectile frame maps',len(rows))
