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
  home='/Us'+'ers/someone/game';mail='person'+'@'+'mail.example.net'  # split so this file passes its own audit
  self.assertTrue(audit([('main.gd','100644',('var p="%s"'%home).encode())]))
  self.assertTrue(audit([('main.gd','100644',('# contact: %s'%mail).encode())]))
  self.assertEqual(audit([('README.md','100644',b'Co-Authored-By: x <noreply@anthropic.com>')]),[])
  self.assertTrue(audit([('main.gd','100644',(','.join(['7']*300)).encode())]))
  self.assertTrue(audit([('export_presets.cfg','100644',b'application/app_store_team_id="ABCDE12345"\n')]))
  self.assertEqual(audit([('export_presets.cfg','100644',b'application/app_store_team_id=""\n')]),[])
  line='\uc6d0\uc791 \ub300\uc0ac \ud45c\ubcf8 \uc904'
  self.assertTrue(audit([('test.gd','100644',('assert(t=="%s")'%line).encode())],{line}))
if __name__=='__main__':unittest.main()
