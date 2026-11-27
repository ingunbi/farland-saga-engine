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
# Content rules: the public tree is source only. Original game text, personal paths/emails, signing
# identities and decoded tables must never be committed.
HOME_PATH=re.compile(r'/Users/[A-Za-z0-9_.-]+|/home/[a-z0-9_-]+/')
EMAIL=re.compile(r'[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}')
NUMBER_TABLE=re.compile(r'(?:-?\d+\s*,\s*){255,}-?\d+')
TEAM_ID=re.compile(r'^application/app_store_team_id="([^"]+)"',re.M)
def local_dialogue(root=ROOT) -> set:
 """Original dialogue lines from the local (ignored) decode, when present. CI has none and skips this."""
 import json
 lines=set()
 def walk(node):
  if isinstance(node,dict):
   if node.get('type')=='dialogue':
    for line in str(node.get('text','')).split('\n'):
     line=line.strip()
     if len(line)>=6:lines.add(line)
   for value in node.values():walk(value)
  elif isinstance(node,list):
   for value in node:walk(value)
 for source in [root/'events.json',*sorted(root.glob('campaign*additions*.json'))]:
  if source.exists():
   try:walk(json.loads(source.read_text(encoding='utf-8')))
   except (OSError,ValueError):pass
 return lines
def audit(entries,dialogue=frozenset()):
 errors=[]
 for path,mode,data in entries:
  if not allowed(path):errors.append(f'Non-source path: {path}');continue
  if mode=='120000':errors.append(f'Symlink: {path}');continue
  try:text=data.decode('utf-8')
  except UnicodeDecodeError:errors.append(f'Binary content: {path}');continue
  if '\0' in text:errors.append(f'NUL content: {path}')
  if re.search(r'(?:gh[pousr]_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}|-----BEGIN (?:OPENSSH|RSA|EC) PRIVATE KEY-----)',text):errors.append(f'Credential content: {path}')
  if HOME_PATH.search(text):errors.append(f'Personal absolute path: {path}')
  for email in EMAIL.findall(text):
   if not re.search(r'noreply|example\.(?:com|org)',email):errors.append(f'Email address: {path}');break
  if NUMBER_TABLE.search(text):errors.append(f'Large numeric table (decoded data?): {path}')
  if path=='export_presets.cfg' and TEAM_ID.search(text):errors.append(f'Apple Team ID committed: {path}')
  for line in dialogue:
   if line in text:errors.append(f'Original dialogue text: {path}');break
 return errors
def index_entries():
 raw=subprocess.check_output(['git','ls-files','--stage','-z'],cwd=ROOT)
 for entry in raw.split(b'\0'):
  if not entry:continue
  meta,path=entry.split(b'\t',1);mode,oid,stage=meta.decode().split()
  yield path.decode(),mode,subprocess.check_output(['git','cat-file','blob',oid.decode() if isinstance(oid,bytes) else oid],cwd=ROOT)
if __name__=='__main__':
 entries=list(index_entries());errors=audit(entries,local_dialogue())
 if errors:raise SystemExit('\n'.join(errors))
 print(f'PUBLIC_TREE_PASS {len(entries)} source/text files; no assets, symlinks, binaries or detected credentials.')
