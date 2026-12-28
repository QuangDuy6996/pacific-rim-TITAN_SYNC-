"""Verify an offline, standalone place. No account or publishing operations."""
from pathlib import Path
from concurrent.futures import ThreadPoolExecutor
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
def group(jobs):
    """Independent checks side by side, six at a time. Every job is reported before failing."""
    def one(job):
        env=os.environ.copy()
        if job[1]: env['EXPORT_SCENE']='1'
        return subprocess.run(job[0],capture_output=True,env=env,encoding='utf8')
    with ThreadPoolExecutor(6) as pool: done=list(pool.map(one,jobs))
    for (args,_),p in zip(jobs,done):
        out=p.stdout+p.stderr
        print(out,end='',flush=True)
        results.append('$ '+' '.join(args)+'\n'+out)
    for p in done: p.check_returncode()
paths=[p.as_posix() for p in sorted(Path("src").rglob("*.luau"))]
call('luau-compile','--null',*paths)
call('luau-analyze',*[p for p in paths if Path(p).stem in ['Config','Battle','Enemy','Boss','HudLocale','HudTutorial','AnimMath','Keybinds','CodexData','Cinematic','Reactor','Inventory','Record','Season','Journal','Trade','Deals','Highlights']])
place='build/TitanSync.rbxlx'
Path('build').mkdir(exist_ok=True)
Path('reports').mkdir(exist_ok=True)
call('rojo','build','-o',place)
suites=['claude_ai040','claude_combat040','claude_regression040','claude_balance040','harbor040','rewards040','pacing','stories','tiers','missions','weapons','latency','record','trade','squad','sim','boss','enemy','combat','ledger','highlights','hud_ui','anim_fx','client_systems']
group([(['lune','run','tests/check'],True), (['lune','run','tests/claude_dual040'],False)]+[(['luau',f'tests/{n}.luau'],False) for n in suites])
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
group([(['lune','run','tests/check'],False),(['lune','run','tests/perf_leak'],False)])
Path('reports/tests.txt').write_text('\n'.join(results),encoding='utf8')
