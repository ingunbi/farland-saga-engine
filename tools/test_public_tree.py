import unittest
from check_public_tree import allowed,audit
class PublicTreeTests(unittest.TestCase):
 def test_source_allowlist(self):
  for path in ['main.gd','main.gd.uid','project.godot','README.md','tools/prove_rng09.py','.github/workflows/source-check.yml']:
   self.assertTrue(allowed(path),path)
 def test_assets_rejected(self):
  for path in ['data.json','terrain/quake-mask.png','builds/Game.app/Contents/MacOS/Game','local_private/source.py','work/FS.exe','docs/events.json','tools/map.png','dump.txt','sprite.BMP']:
   self.assertFalse(allowed(path),path)
 def test_content_and_symlinks(self):
  self.assertTrue(audit([('main.gd','120000',b'/private/assets')]))
  self.assertTrue(audit([('main.gd','100644',b'\x00binary')]))
  fake_token=('gh'+'p_'+'x'*30).encode()
  self.assertTrue(audit([('main.gd','100644',fake_token)]))
  self.assertEqual(audit([('main.gd','100644',b'extends RefCounted\n')]),[])
if __name__=='__main__':unittest.main()
