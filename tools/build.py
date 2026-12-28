"""Verify an offline, standalone place. No account or publishing operations."""
from pathlib import Path
import os, subprocess,xml.etree.ElementTree as xml
root=Path(__file__).resolve().parents[1]
os.chdir(root)
results=[]
def call(*args,export=False):
    env=os.environ.copy()
    if export: env['EXPORT_SCENE']='1'
    p=subprocess.run(args,capture_output=True,env=env,encoding='utf8')
    out=p.stdout+p.stderr
    print(out,end='',flush=True)
    results.append('$ '+' '.join(args)+'\n'+out)
    p.check_returncode()
paths=[p.as_posix() for p in sorted(Path("src").rglob("*.luau"))]
call('luau-compile','--null',*paths)
call('luau-analyze',*[p for p in paths if Path(p).stem in ['Config','Battle','Enemy','Boss','HudLocale','HudTutorial','Reactor','Inventory','Season','Journal','Highlights']])
call('luau','tests/sim.luau','tests/squad.luau','tests/ledger.luau','tests/highlights.luau','tests/combat.luau','tests/enemy.luau','tests/boss.luau','tests/hud_ui.luau','tests/pacing.luau')
place='build/TitanSync.rbxlx'
Path('build').mkdir(exist_ok=True)
Path('reports').mkdir(exist_ok=True)
call('rojo','build','-o',place)
call('lune','run','tests/check',export=True)
call('lune','run','tools/stage')
files={Path(path).name.split('.')[0]:Path(path).read_text(encoding='utf-8') for path in paths}
seen=set()
for item in xml.parse(place).iter('Item'):
    if item.get('class') in ('Script','LocalScript','ModuleScript'):
        k=item.find("Properties/*[@name='Name']").text
        content=item.find("Properties/*[@name='Source']").text
        assert content==files[k],k
        seen.add(k)
assert seen==set(files)
results.append('PASS exact source equality '+str(len(seen))+' scripts')
call('lune','run','tests/check')
Path('reports/tests.txt').write_text('\n'.join(results),encoding='utf8')
