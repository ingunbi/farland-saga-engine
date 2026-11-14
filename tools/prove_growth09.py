from pathlib import Path
exec((Path(__file__).with_name("x86_reference.py")).read_text(),globals())
rows=[]
for base in [[34,10,28,12,12,10,10],[998,999,998,999,998,999,998],[999]*7]:
 u=Uc(UC_ARCH_X86,UC_MODE_32);u.mem_map(0x400000,0x80000)
 for vs,r,sz,off in sections:u.mem_write(0x400000+r,exe[off:off+sz])
 u.mem_map(0x1000000,0x10000);u.mem_map(0x2000000,0x20000)
 u.mem_write(0x2000000,races);u.mem_write(0x453ad0,struct.pack('<I',0x2000000))
 unit=bytearray(124);struct.pack_into('<H',unit,0,1);struct.pack_into('<H',unit,0x12,2)
 offsets=[0x24,0x28,0x2e,0x30,0x32,0x34,0x36]
 for off,val in zip(offsets,base):struct.pack_into('<h',unit,off,val)
 u.mem_write(0x2010000,bytes(unit));u.reg_write(UC_X86_REG_ESP,0x1008000);u.mem_write(0x1008000,struct.pack('<4I',0x1000100,0x2010000,1,0))
 u.emu_start(0x42b853,0x1000100,count=10000)
 out=bytes(u.mem_read(0x2010000,124));rows.append({'before':base,'after':[struct.unpack_from('<h',out,off)[0] for off in offsets],'rng_words':list(struct.unpack('<3I',u.mem_read(0x452988,12))),'hp':struct.unpack_from('<h',out,0x26)[0],'mp':struct.unpack_from('<h',out,0x2a)[0]})
(ROOT/'growth-reference.json').write_text(json.dumps({'source':'FS.exe 0x42b853; isolated x86 unit-growth routine; class 0','growth':list(struct.unpack_from('<h',races,a+2)[0] for a in [22,26,30,34,38,42,46]),'vectors':rows},separators=(',',':')))
print('Machine-code growth reference:',rows)
