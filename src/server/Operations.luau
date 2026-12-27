--!strict
local S = require(script.Parent.Season)
local DS = game:GetService("DataStoreService")
local active: any = S.new(math.floor(os.time() / 604800))
local O: any = { cloud = false }
local pending = 0
local metrics: any = {}
local function week()
    return math.floor(os.time() / 604800)
end
function O.log(event: string)
    metrics[event] = (metrics[event] or 0) + 1
end
function O.complete(s: any)
    if s.mode == 9 then
        return
    end
    O.log(s.status)
    if s.status ~= "Win" then
        return
    end
    local w = week()
    if active.week ~= w then
        active = S.new(w)
    end
    local damage = math.min(1000, 500 + s.bonus * 100)
    local function update(v: any)
        return S.reduce(v, w, s.uid, damage)
    end
    if not O.cloud or game.GameId == 0 then
        active = update(active)
        return
    end
    if pending > 4 then
        O.log("QueueFull")
        return
    end
    pending += 1
    task.spawn(function()
        for i = 1, 4 do
            local ok, res = pcall(function()
                return DS:GetDataStore("TS_Sandbox_Challenge"):UpdateAsync("week/" .. w, update)
            end)
            if ok and res then
                if active.week == w and res.damage > active.damage then
                    active = res
                end
                pending -= 1
                return
            end
            task.wait(i * 1.6)
        end
        O.log("Unverified")
        pending -= 1
    end)
end
function O.summary()
    return { amount = active.damage, goal = active.goal, cloud = O.cloud and game.GameId ~= 0 }
end
function O.report()
    return table.clone(metrics)
end
return O
