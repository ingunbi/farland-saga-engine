"""Rebuild the local macOS game using the installed official Godot engine."""
from pathlib import Path
import argparse
import plistlib, shutil, subprocess, tempfile, os

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument(
    "--reuse-prepared-assets", action="store_true",
    help="Package the resources already present in the project without regenerating them.",
)
args = parser.parse_args()
project=Path(__file__).resolve().parent
if not args.reuse_prepared_assets:
    subprocess.run(['python3',str(project/'tools/prepare_opening_music.py')],check=True)
    subprocess.run(['python3',str(project/'compile_animation_timeline.py')],check=True)
engine=Path(os.environ.get('GODOT_BIN','/Applications/Godot.app/Contents/MacOS/Godot'))
app=project/'builds/FarlandTacticsRemake.app'

def run_godot_build(*arguments):
    result = subprocess.run(
        [str(engine), '--headless', '--path', str(project), *arguments],
        stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True,
    )
    print(result.stdout, end='', flush=True)
    result.check_returncode()
    if any(message in result.stdout for message in ('SCRIPT ERROR:', 'Parse Error:')):
        raise SystemExit('Godot reported a script error. The app pack was not replaced.')

run_godot_build('--editor', '--import', '--quit')
with tempfile.TemporaryDirectory(prefix='farland-build-') as tmp:
    pack=Path(tmp)/'Farland.pck'
    run_godot_build('--export-pack', 'macOS', str(pack))
    (app/'Contents/MacOS').mkdir(parents=True,exist_ok=True)
    (app/'Contents/Resources').mkdir(exist_ok=True)
    if not (app/'Contents/MacOS/Farland').exists():shutil.copy2(engine,app/'Contents/MacOS/Farland')
    shutil.copy2(pack,app/'Contents/Resources/Farland.pck.new')
    (app/'Contents/Resources/Farland.pck.new').replace(app/'Contents/Resources/Farland.pck')
info={'CFBundleName':'파랜드 택틱스 리메이크','CFBundleDisplayName':'파랜드 택틱스 리메이크','CFBundleIdentifier':'local.farland.remake','CFBundleExecutable':'Farland','CFBundlePackageType':'APPL','CFBundleShortVersionString':'0.13.0','CFBundleVersion':'13','NSHighResolutionCapable':True,'LSMinimumSystemVersion':'12.0'}
(app/'Contents/Info.plist').write_bytes(plistlib.dumps(info))
subprocess.run(['codesign','--force','--sign','-',str(app)],check=True)
print(app)
