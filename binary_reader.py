"""Bounded readers and the explicit executable profile used by the local decoder."""
from dataclasses import dataclass
from pathlib import Path, PureWindowsPath
import hashlib
import struct

REFERENCE_SHA256 = 'f3344e7c72edbb6fc88d9a44a819c662b5111f70021df46461ee649f8797e522'
SUPPORTED_EXECUTABLES = {REFERENCE_SHA256: 'fs-korean-reference'}

class FormatError(ValueError):
    def __init__(self, message, source='<bytes>', offset=0):
        self.source, self.offset = str(source), offset
        super().__init__(f'{self.source}@0x{offset:x}: {message}')

class UnsupportedVersion(FormatError):
    pass

class Reader:
    def __init__(self, data, source='<bytes>', offset=0):
        self.data, self.source, self.pos = bytes(data), str(source), 0
        self.seek(offset)
    def seek(self, offset):
        if not 0 <= offset <= len(self.data):
            raise FormatError('offset outside input', self.source, offset)
        self.pos = offset
    def take(self, size):
        if size < 0 or self.pos + size > len(self.data):
            raise FormatError(f'need {size} bytes, have {len(self.data)-self.pos}', self.source, self.pos)
        start = self.pos; self.pos += size
        return self.data[start:self.pos]
    def unpack(self, fmt):
        if not fmt.startswith(('<', '>')):
            raise ValueError('explicit byte order required')
        return struct.unpack(fmt, self.take(struct.calcsize(fmt)))
    def u8(self): return self.unpack('<B')[0]
    def s8(self): return self.unpack('<b')[0]
    def u16(self): return self.unpack('<H')[0]
    def s16(self): return self.unpack('<h')[0]
    def u32(self): return self.unpack('<I')[0]
    def s32(self): return self.unpack('<i')[0]
    def number(self):
        # FS.exe 41a70c; 0x80 is an escape, not a short -128 value.
        value = self.u8()
        return self.s32() if value == 0x80 else value if value < 128 else value-256
    def cstring(self, encoding='cp949'):
        start = self.pos
        end = self.data.find(b'\0', start)
        if end < 0: raise FormatError('unterminated string', self.source, start)
        raw = self.take(end-start+1)[:-1]
        try: return raw.decode(encoding)
        except UnicodeDecodeError as e: raise FormatError(f'invalid {encoding} string', self.source, start+e.start) from e
    def remaining(self): return len(self.data)-self.pos

def decode_szdd(data, source='<bytes>', max_output=256*1024*1024):
    if not data.startswith(b'SZDD'): return bytes(data)
    r = Reader(data, source)
    if r.take(8) != b'SZDD\x88\xf0\x27\x33': raise FormatError('invalid SZDD signature', source)
    if r.u8() != ord('A'): raise FormatError('unsupported SZDD compression mode', source, 8)
    r.u8()  # Original final filename character; not a dictionary parameter.
    length = r.u32()
    if length > max_output: raise FormatError('SZDD output exceeds configured limit', source, 10)
    ring = bytearray(b' '*4096); pos = 4080; out = bytearray()
    while len(out) < length:
        flags = r.u8()
        for bit in range(8):
            if len(out) == length: break
            if flags & (1 << bit): values = [r.u8()]
            else:
                a, b = r.unpack('<BB'); index = a | ((b & 240) << 4)
                # Dictionary reads are interleaved with writes (overlapping runs).
                for i in range((b & 15)+3):
                    v = ring[(index+i)&4095]; out.append(v); ring[pos] = v; pos = (pos+1)&4095
                    if len(out) == length: break
                continue
            for v in values: out.append(v); ring[pos] = v; pos = (pos+1)&4095
    return bytes(out)

@dataclass(frozen=True)
class PEImage:
    data: bytes
    image_base: int
    sections: tuple
    profile: str
    sha256: str
    def va_to_offset(self, va):
        rva = va-self.image_base
        for virtual_size, address, raw_size, offset in self.sections:
            if address <= rva < address+max(virtual_size, raw_size):
                delta = rva-address
                if delta >= raw_size: raise FormatError('VA is zero-filled, not file-backed', 'FS.exe', va)
                return offset+delta
        raise FormatError('VA outside PE sections', 'FS.exe', va)

def read_executable(data, source='FS.exe', supported=None):
    digest = hashlib.sha256(data).hexdigest()
    profiles = SUPPORTED_EXECUTABLES if supported is None else supported
    if digest not in profiles:
        raise UnsupportedVersion(f'unsupported executable SHA-256 {digest}; no fixed addresses were used', source)
    r = Reader(data, source)
    if r.take(2) != b'MZ': raise FormatError('missing DOS signature', source)
    r.seek(60); pe = r.u32(); r.seek(pe)
    if r.take(4) != b'PE\0\0': raise FormatError('missing PE signature', source, pe)
    machine, count = r.unpack('<HH'); r.take(12); optional_size = r.u16(); r.u16()
    optional = r.pos
    if machine != 0x14c or optional_size < 96: raise FormatError('expected i386 PE32', source, pe)
    if r.u16() != 0x10b: raise FormatError('expected PE32 optional header', source, optional)
    r.seek(optional+28); image_base = r.u32(); r.seek(optional+optional_size)
    sections=[]
    for _ in range(count):
        r.take(8); virtual_size, address, raw_size, offset = r.unpack('<IIII'); r.take(16)
        if offset+raw_size > len(data): raise FormatError('section outside file', source, offset)
        sections.append((virtual_size,address,raw_size,offset))
    return PEImage(bytes(data),image_base,tuple(sections),profiles[digest],digest)

class AssetSource:
    def __init__(self, root):
        self.root = Path(root).resolve(); self._directories={}
        self.executable = read_executable(self.path('FS.exe').read_bytes(), self.root/'FS.exe')
    def path(self, logical):
        logical = str(logical).replace('\\','/')
        if PureWindowsPath(logical).drive or logical.startswith('/') or any(x in ('','..','.') for x in logical.split('/')):
            raise FormatError('expected relative resource path', logical)
        current = self.root
        for part in logical.split('/'):
            if current not in self._directories:
                names={}
                for child in current.iterdir():
                    key=child.name.casefold()
                    if key in names: raise FormatError('ambiguous case-insensitive path', current)
                    names[key]=child
                self._directories[current]=names
            child=self._directories[current].get(part.casefold())
            if child is None: raise FormatError('resource not found', logical)
            current=child
        if not current.resolve().is_relative_to(self.root): raise FormatError('resource escapes source root', logical)
        return current
    def read(self, logical):
        path=self.path(logical)
        return decode_szdd(path.read_bytes(), path)

def fixed_records(data, stride, source='<bytes>'):
    if stride <= 0: raise ValueError('positive record stride required')
    if len(data)%stride: raise FormatError(f'partial {stride}-byte record', source, len(data)-len(data)%stride)
    return [data[i:i+stride] for i in range(0,len(data),stride)]
