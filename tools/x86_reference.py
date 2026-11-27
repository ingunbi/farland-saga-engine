"""Shared harness for isolated original routines. Requires privately supplied assets."""
from pathlib import Path
import struct,json,sys
from capstone import Cs,CS_ARCH_X86,CS_MODE_32
from unicorn import Uc,UC_ARCH_X86,UC_MODE_32
from unicorn.x86_const import *
ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT))
source=ROOT/'decode_campaign.py'
ns={'__file__':str(source)}
exec(compile(source.read_text().split('# Preserve')[0],str(source),'exec'),ns)
exe=ns['exe'];sections=ns['sections'];at=ns['at'];races=ns['races'];items=ns['items']
md=Cs(CS_ARCH_X86,CS_MODE_32)
u=Uc(UC_ARCH_X86,UC_MODE_32);u.mem_map(0x400000,0x80000)
for vs,r,sz,off in sections:u.mem_write(0x400000+r,exe[off:off+sz])
u.mem_map(0x1000000,0x10000)
