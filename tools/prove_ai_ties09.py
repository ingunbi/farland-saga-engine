from pathlib import Path
exec((Path(__file__).with_name("x86_reference.py")).read_text(),globals())
rows=[]
cases=[[[9,12,100],[13,12,100]],[[12,11,100],[11,12,100]],[[11,12,100],[13,12,100]],[[12,12,100],[12,11,100]],[[9,12,101],[13,12,100]]]
for candidates in cases:
 u=Uc(UC_ARCH_X86,UC_MODE_32);u.mem_map(0x400000,0x80000)
 for vs,r,sz,off in sections:u.mem_write(0x400000+r,exe[off:off+sz])
 u.mem_map(0x1000000,0x10000);u.mem_map(0x2000000,0x20000)
 for dx in range(-10,11):
  for dy in range(-10,11):u.mem_write(0x4655b0+(dx+10)*420+(dy+10)*20,struct.pack('<h',-9999))
 for x,y,score in candidates:u.mem_write(0x4655b0+(x-12+10)*420+(y-12+10)*20,struct.pack('<h',score))
 unit=bytearray(124);struct.pack_into('<ii',unit,8,12,12);u.mem_write(0x2010000,bytes(unit))
 bp=0x1008000;u.reg_write(UC_X86_REG_EBP,bp);u.reg_write(UC_X86_REG_ESP,bp-0x100);u.mem_write(bp,struct.pack('<5I',0,0x1000100,0x2010000,0x2011000,0x2011004))
 u.emu_start(0x43875c,0x1000100,count=60000)
 rows.append({'origin':[12,12],'candidates':candidates,'selected':list(struct.unpack('<2i',u.mem_read(0x2011000,8)))})
(ROOT/'ai-tie-reference.json').write_text(json.dumps({'source':'FS.exe 0x43875c..0x43889b isolated final candidate selection; no game playback','vectors':rows},separators=(',',':')))
print('Machine-code AI tie reference:',rows)
