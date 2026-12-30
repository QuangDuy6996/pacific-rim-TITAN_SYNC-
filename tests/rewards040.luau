local C = require("../src/shared/Config")
local I = require("../src/server/Inventory")
local B = require("../src/server/Battle")(C, require("../src/server/Reactor")(C), require("../src/server/Enemy"), require("../src/server/Boss"), require("../src/shared/Impact"), require("../src/shared/Blocks"))
local function payout(mode, tier, bonus, route, win)
    local cap = B.cap({mode=mode,tier=tier})
    local p = I.new()
    local event = {id="qa", kind="Result", win=win, week=1, frame=2, bonus=bonus, cap=cap,
        foe=3, route=route, wave=5, item=I.roll("qa-item", function() return 1 end)}
    I.apply(p,event)
    local expected = if win then 120 + math.min(cap, 10*bonus) else 20
    assert(p.credits == expected)
    I.apply(p,event)
    assert(p.credits == expected, "duplicate credit")
    return p.credits
end
for mode, mission in ipairs(C.missions) do
    if mission.cap == 0 then continue end
    for tier in ipairs(C.tiers) do
        for bonus=0,10 do
            local win=payout(mode,tier,bonus,"Pump",true)
            assert(win==payout(mode,tier,bonus,"Rail",true))
            assert(payout(mode,tier,bonus,"Rail",false)==20)
        end
    end
end
print("PASS mission caps, both routes, defeat and duplicate receipts")
