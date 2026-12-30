"""Economy of a match: 108 cells (mode x tier x bot skill), many seeds, real battle code and real pay.
python -X utf8 tools/economy090.py [seeds per cell] [processes] -> reports/economy090.csv (one row a cell), tables on the screen."""
import subprocess, sys, statistics as st, hashlib, time
from pathlib import Path
seeds, jobs = int(sys.argv[1]) if len(sys.argv) > 1 else 100, int(sys.argv[2]) if len(sys.argv) > 2 else 6
BREAK = 60  # ASSUMPTION: seconds between two matches (short launch, bay, lobby); shown for 0 and 120 as well
MODES = ['Cảng Đêm', 'Elimination', 'Defense', 'Rescue', 'Escort', 'Survival 330 s', 'Hunt', 'Containment', 'Survival 600 s (so sánh)']
SKILL = ['moi', 'thuong', 'gioi', 'toi uu']
t0 = time.time()
ps = [subprocess.Popen(['luau', '-O2', '--codegen', 'tests/economy/market.luau', '-a', str(i), str(jobs), str(seeds)], stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True, encoding='utf8') for i in range(jobs)]
rows = []
for p in ps:
    out, err = p.communicate()
    assert p.returncode == 0, err + out[-500:]
    rows += [l.split(',') for l in out.splitlines()]
assert len(rows) == 9 * 3 * 4 * seeds, len(rows)
rows = sorted((int(m), int(t), SKILL.index(k), int(s), int(w), float(d), int(c), int(sc), int(x), int(q), int(rs)) for m, t, k, s, w, d, c, sc, x, q, rs in rows)
def p95(v): return sorted(v)[max(0, -(-len(v) * 95 // 100) - 1)]
def look(r, gap=BREAK):
    """hour: what an hour of such matches pays (all pay over all time). single: the rate of each match alone."""
    single = [a[6] / (a[5] + gap) * 3600 for a in r]
    total = sum(a[5] + gap for a in r) / 3600
    return dict(n=len(r), win=sum(a[4] for a in r) / len(r), t=st.median(a[5] for a in r), t95=p95([a[5] for a in r]), hour=sum(a[6] for a in r) / total, cr=st.median(single), cr95=p95(single),
        scrap=sum(a[7] for a in r) / total, xp=sum(a[8] for a in r) / total, fix=st.median(a[9] for a in r), fix95=p95([a[9] for a in r]), fixhour=sum(a[9] for a in r) / total)
HEAD = 'trận,thắng %,giây trung vị,giây p95,CR/giờ,CR/giờ từng trận trung vị,CR/giờ từng trận p95,phế liệu/giờ,XP/giờ (đề xuất),báo giá sửa trung vị,báo giá sửa p95,báo giá sửa/giờ'
def cells(x): return [x['n'], round(x['win'] * 100), round(x['t']), round(x['t95']), round(x['hour']), round(x['cr']), round(x['cr95']), round(x['scrap']), round(x['xp']), round(x['fix']), round(x['fix95']), round(x['fixhour'])]
with open('reports/economy090.csv', 'w', encoding='utf8', newline='\n') as f:
    f.write('chế độ,bậc,bot,' + HEAD + '\n')
    for m in range(1, 10):
        for t in range(1, 4):
            for k in range(4):
                f.write(','.join(map(str, [MODES[m - 1], t, SKILL[k]] + cells(look([a for a in rows if a[:3] == (m, t, k)])))) + '\n')
def table(title, groups):
    print(f'\n### {title}\n\n| | ' + ' | '.join(HEAD.split(',')) + ' |\n|' + '---|' * 13)
    for name, r in groups: print(f'| {name} | ' + ' | '.join(map(str, cells(look(r)))) + ' |')
table('Theo chế độ (mọi bậc, mọi bot)', [(MODES[m - 1], [a for a in rows if a[0] == m]) for m in range(1, 10)])
table('Theo tay chơi (8 chế độ thật)', [(SKILL[k], [a for a in rows if a[2] == k and a[0] < 9]) for k in range(4)])
table('Theo bậc khó (8 chế độ thật)', [(f'bậc {t}', [a for a in rows if a[1] == t and a[0] < 9]) for t in range(1, 4)])
table('Survival với Cảng Đêm, bậc 1', [(f'{MODES[m - 1]} • {SKILL[k]}', [a for a in rows if a[:3] == (m, 1, k)]) for k in range(4) for m in (1, 6, 9)])
print('\n### Đổi giả định thời gian nghỉ (CR/giờ, mọi bậc, mọi bot)\n\n| chế độ | 0 s | 60 s | 120 s |\n|---|---|---|---|')
for m in (1, 2, 6, 9): print(f'| {MODES[m - 1]} | ' + ' | '.join(str(round(look([a for a in rows if a[0] == m], g)["hour"])) for g in (0, 60, 120)) + ' |')
print(f'\n{len(rows)} trận, {seeds} hạt giống mỗi ô, dấu vết {hashlib.sha256(repr(rows).encode()).hexdigest()[:16]}, {time.time() - t0:.0f} s')
