"""Generate an Edit-mode benchmark using the current squad bot. No place writes."""
from pathlib import Path
s=Path("tests/squad.luau").read_text(encoding="utf8")
s=s[s.index("local function run"):s.index("    return s.status")]
s=s.replace("num, seed","num, seed, branch").replace('left("Pump")','left(branch)').replace('== "Pump", "tie-break failed"','== branch, "wrong route"').replace("local tick = 0","local tick, costs = 0, {}").replace("B.step(s, 1 / 30)", """local start = os.clock()
        B.step(s, 1 / 30)
        costs[tick]=(os.clock()-start)*1e6
        if tick%1500==0 then task.wait() end""")
print("""local a=game.ServerScriptService.Authority
local C=require(game.ReplicatedStorage.Titan.Config)
local B=require(a.Battle)(C,require(a.Reactor)(C),require(a.Enemy),require(a.Boss),require(game.ReplicatedStorage.Titan.Impact))
"""+s+"""
    table.sort(costs)
    return string.format("%d %s %s %.1fs p95=%.2fus",num,branch,s.status,s.t,costs[math.ceil(tick*.95)])
end
local results={}
for _,n in {1,2,4} do
    for _,route in {"Pump","Rail"} do
        table.insert(results,run(n,1,route))
    end
end
return table.concat(results," / ")
""")
