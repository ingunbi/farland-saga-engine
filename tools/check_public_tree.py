"""Reject non-source paths, symlinks, binary files and obvious credentials in Git's index."""
from pathlib import Path,PurePosixPath
import re,subprocess,sys
ROOT=Path(__file__).resolve().parents[1]
ROOT_FILES={'README.md','LICENSE','ASSETS.md','requirements.txt','.gitignore','project.godot','export_presets.cfg'}
SOURCE_SUFFIXES={'.gd','.uid','.gdshader','.tscn','.py'}
SUBDIRS={'tools','docs','.github','.githooks'}
def allowed(path:str) -> bool:
 p=PurePosixPath(path)
 if p.is_absolute() or '..' in p.parts:return False
 if len(p.parts)==1:return path in ROOT_FILES or p.suffix in SOURCE_SUFFIXES
 if p.parts[0] not in SUBDIRS:return False
 return p.suffix in {'.py','.md','.yml','.yaml'} or path in {'.githooks/pre-commit','tools/render_midi.swift'}
def audit(entries):
 errors=[]
 for path,mode,data in entries:
  if not allowed(path):errors.append(f'Non-source path: {path}');continue
  if mode=='120000':errors.append(f'Symlink: {path}');continue
  try:text=data.decode('utf-8')
  except UnicodeDecodeError:errors.append(f'Binary content: {path}');continue
  if '\0' in text:errors.append(f'NUL content: {path}')
  if re.search(r'(?:gh[pousr]_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}|-----BEGIN (?:OPENSSH|RSA|EC) PRIVATE KEY-----)',text):errors.append(f'Credential content: {path}')
 return errors
def index_entries():
 raw=subprocess.check_output(['git','ls-files','--stage','-z'],cwd=ROOT)
 for entry in raw.split(b'\0'):
  if not entry:continue
  meta,path=entry.split(b'\t',1);mode,oid,stage=meta.decode().split()
  yield path.decode(),mode,subprocess.check_output(['git','cat-file','blob',oid.decode() if isinstance(oid,bytes) else oid],cwd=ROOT)
if __name__=='__main__':
 entries=list(index_entries());errors=audit(entries)
 if errors:raise SystemExit('\n'.join(errors))
 print(f'PUBLIC_TREE_PASS {len(entries)} source/text files; no assets, symlinks, binaries or detected credentials.')
