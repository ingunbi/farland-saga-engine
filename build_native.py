"""Rebuild the local macOS game using the installed official Godot engine."""
from pathlib import Path
import plistlib, shutil, subprocess, tempfile, os
project=Path(__file__).resolve().parent
subprocess.run(['python3',str(project/'compile_animation_timeline.py')],check=True)
engine=Path(os.environ.get('GODOT_BIN','/Applications/Godot.app/Contents/MacOS/Godot'))
app=project/'builds/FarlandTacticsRemake.app'
subprocess.run([str(engine),'--headless','--path',str(project),'--editor','--import','--quit'],check=True)
with tempfile.TemporaryDirectory(prefix='farland-build-') as tmp:
    pack=Path(tmp)/'Farland.pck'
    subprocess.run([str(engine),'--headless','--path',str(project),'--export-pack','macOS',str(pack)],check=True)
    (app/'Contents/MacOS').mkdir(parents=True,exist_ok=True)
    (app/'Contents/Resources').mkdir(exist_ok=True)
    if not (app/'Contents/MacOS/Farland').exists():shutil.copy2(engine,app/'Contents/MacOS/Farland')
    shutil.copy2(pack,app/'Contents/Resources/Farland.pck.new')
    (app/'Contents/Resources/Farland.pck.new').replace(app/'Contents/Resources/Farland.pck')
info={'CFBundleName':'파랜드 택틱스 리메이크','CFBundleDisplayName':'파랜드 택틱스 리메이크','CFBundleIdentifier':'local.farland.remake','CFBundleExecutable':'Farland','CFBundlePackageType':'APPL','CFBundleShortVersionString':'0.12.0','CFBundleVersion':'12','NSHighResolutionCapable':True,'LSMinimumSystemVersion':'12.0'}
(app/'Contents/Info.plist').write_bytes(plistlib.dumps(info))
subprocess.run(['codesign','--force','--sign','-',str(app)],check=True)
print(app)
