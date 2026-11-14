from pathlib import Path
exec((Path(__file__).with_name("x86_reference.py")).read_text(),globals())
rows=[]
for n in [100]*32+[3,0,1,1000,17,100]*10:
 sp=0x1008000;u.reg_write(UC_X86_REG_ESP,sp);u.mem_write(sp,struct.pack('<Ii',0x1000100,n))
 u.emu_start(0x41478d,0x1000100,count=1000)
 rows.append({'modulus':n,'value':u.reg_read(UC_X86_REG_EAX),'words':list(struct.unpack('<3I',u.mem_read(0x452988,12)))})
(ROOT/'rng-reference.json').write_text(json.dumps({'source':'FS.exe 0x41478d..0x4148ad; isolated x86 execution; not game playback','initial':[167,19960,5150],'vectors':rows},separators=(',',':')))
print('Machine-code reference:',len(rows),'vectors; first 8:',[r['value'] for r in rows[:8]])
