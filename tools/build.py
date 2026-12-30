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
pool=ThreadPoolExecutor(6)
def start(jobs,pool=pool):
    """Independent checks side by side, six at a time."""
    return [(args,pool.submit(subprocess.run,args,capture_output=True,encoding='utf8')) for args in jobs]
def finish(started):
    """Reports every job in the order given, then fails if one of them did."""
    for args,job in started:
        p=job.result()
        out=p.stdout+p.stderr
        print(out,end='',flush=True)
        results.append('$ '+' '.join(args)+'\n'+out)
    for _,job in started: job.result().check_returncode()
paths=[p.as_posix() for p in sorted(Path("src").rglob("*.luau"))]
call('luau-compile','--null',*paths)
call('luau-analyze',*[p for p in paths if Path(p).stem in ['Config','Impact','Blocks','Battle','Enemy','Boss','HudLocale','HudTutorial','AnimMath','Keybinds','CodexData','Cinematic','Gait','Reactor','Inventory','Record','Progress','Season','Journal','Trade','Deals','Highlights']])
place='build/TitanSync.rbxlx'
Path('build').mkdir(exist_ok=True)
Path('reports').mkdir(exist_ok=True)
call('rojo','build','-o',place)
# These read src alone, so they run beside the checks of the place itself. Longest first.
suites=['clash070','inertia070','pylon060','tiers','pacing','claude_balance040','squad','rc_gait040','claude_ai040','claude_combat040','claude_regression040','harbor040','rewards040','stories','missions','weapons','latency','record','trade','sim','boss','enemy','combat','ledger','highlights','hud_ui','anim_fx','client_systems','mech050_damage','world050','impact060','clinch060','ai060','ai070','train070','camera070','economy/reward_once','economy/edge_validation_repro','economy/progress']
# The other modes of rc_soak040 run by hand: lune run tests/rc_soak040
side=start([['lune','run',*f'tests/{n}'.split()] for n in ['rc_hero040','rc_soak040 dual','rc_soak040 1','rc_soak040 4','rc_legs040','rc_strike050','rc_launch040','rc_net040 clean','rc_net040 bad','rc_client040','rc_play040','rc_motion040','claude_dual040','mech050_drop','mech050_weapons','mech050_impact','mech050_feel','mech050_bay','hangar050','hangar_v3','citylife050','finale050','pilot060','footrig060','cockpit060','face070','next070','blow070 Gipsy','blow070 Striker','blow070 Atlas','blow070 Hunter','blow070 server','heavy070','wound070','viewer070','client070','rematch070','move090','telegraph090','skin090','arc090','rise090','world090','economy/profiles_retry','actor070 Gipsy','actor070 Striker','actor070 Atlas','actor070 Hunter']+[f'mech050_motion {k}' for k in ('proof','mechs','foes','ratesGipsy','ratesLeatherback','blows','bay','skip')]]+[['lune','run','tests/mech060_react',m] for m in ('Gipsy','Striker','Atlas','Hunter')]+[['lune','run','tests/mech060_clinch',m] for m in ('Gipsy','Striker','Atlas','Hunter')]+[['lune','run','tests/kaiju060_react',m] for m in ('Leatherback','Otachi')]+[['lune','run','tests/crew060'],['lune','run','tests/water060'],['lune','run','tests/world060'],['lune','run','tests/clashcity070'],['lune','run','tests/camera060'],['lune','run','tests/arena060'],['lune','run','tests/water080'],['lune','run','tests/weight080'],['lune','run','tests/deepseek/profiles_retry'],['luau','tests/deepseek/edge_validation_repro.luau'],['luau','tests/deepseek/reward_once.luau'],['lune','run','tests/rc_soak040','1@HaLong']]+[['lune','run',f'tests/{n}'] for n in ('city_street070','halong_ocean_overhaul','allmaps070_integration','livingworld080_master_suite','world070_master_suite','world080_overhaul_stress')]+[['lune','run',f'tests/{t}',m] for t in ('hangar060','repair060','throw070') for m in ('Gipsy','Striker','Atlas','Hunter')]+[['lune','run','tests/mech060_limbs',m] for m in ('Gipsy','Striker','Atlas','Hunter','Leatherback','Otachi')]+[['luau',f'tests/{n}.luau'] for n in suites])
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
finish(start([['lune','run','tests/check'],['lune','run','tests/perf_leak'],['lune','run','tests/perf_stress30']],ThreadPoolExecutor(3)))
finish(side)
# These load the built place and lay the whole city out, so they come last and alone.
for name in ('world050_destruction_stress','world_matrix050'): call('lune','run',f'tests/{name}')
Path('reports/tests.txt').write_text('\n'.join(results),encoding='utf8')
