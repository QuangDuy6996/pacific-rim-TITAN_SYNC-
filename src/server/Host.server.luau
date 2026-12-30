--!strict
local Players = game:GetService("Players")
Players.CharacterAutoLoads = false
local preview = workspace:FindFirstChild("TS_EditOnly")
if preview then
    preview:Destroy()
end
local RS = game:GetService("ReplicatedStorage")
local C = require(RS.Titan.Config)
local R = require(script.Parent.Reactor)(C)
local B = require(script.Parent.Battle)(C, R, require(script.Parent.Enemy), require(script.Parent.Boss), require(RS.Titan.Impact), require(RS.Titan.Blocks))
local I = require(script.Parent.Inventory)
local P = require(script.Parent.Profiles)
local O = require(script.Parent.Operations)
local BD = require(script.Parent.BattleDamage)(require(RS.Titan.MechParts))
local Prep = require(RS.Titan.PrepPlan)
local books: { [any]: any } = {} -- the damage of each chassis of the running match, part by part
B.where = function(m: any, group: string, from: any, blocked: boolean): string?
    local book = books[m]
    return if book then BD.where(book, { group = group, blocked = blocked, x = from.x, z = from.z, mx = m.x, mz = m.z, yaw = m.yaw }) else nil
end
B.struck = function(s: any, m: any, n: number, group: string, from: any, blocked: boolean, steady: boolean, part: string?)
    local book = books[m]
    if book then
        BD.hit(book, { amount = n, max = m.max, group = group, attack = from.attack, blocked = blocked, steady = steady, part = part, last = m.hp <= 0, x = from.x, z = from.z, mx = m.x, mz = m.z, yaw = m.yaw })
    end
end
local input = RS.Command
local output = RS.Frame
local users: { [number]: any } = {}
local match: any = nil
local launch = 0
local contract = 1
local field = C.map[1] -- the battlefield of the room: that of the mission until somebody picks another
local tier = 1
local epoch = 0
local elapsed = 0
local function tell(u: any, msg: string)
    if msg ~= "" then
        u.msg = msg
        u.ttl = elapsed + 2.3
    end
end
local D = require(script.Parent.Deals)(require(script.Parent.Trade)(I, require(script.Parent.Journal)), P, users, tell, task.spawn)
-- Opens the record and takes over its chassis, kit and seat. sync tells the client to re-read options.
local function adopt(u: any)
    if u.opening then
        return
    end
    P.open(u)
    for _, k in ipairs({ "frame", "kit", "saveKit", "role", "pref" }) do
        u[k] = u.prefs[k]
    end
    u.sync = (u.sync or 0) + 1
    u.told = elapsed
    D.recover(u)
end
local function join(p: Player)
    local id = p.UserId
    local u = users[id]
    if not u then
        u = {
            id = id,
            p = I.new(),
            frame = 1,
            kit = 0,
            role = 1,
            pref = "Solo",
            seat = "",
            index = 0,
            ready = false,
            idx = 1,
            ttl = 0,
            inventoryCd = 0,
            lastPing = 0,
            swap = false,
            saveKit = 0,
        }
        users[id] = u
    end
    if u.player and u.player ~= p and match and u.index ~= 0 then
        -- The old session is gone although nobody said so yet. What it still held or had queued goes with it.
        B.detach(match, u.index, id)
    end
    u.player = p
    u.seq = 0
    u.rate = 32
    u.last = elapsed
    u.away = nil
    if not u.loaded then
        adopt(u)
    end
    u.told = elapsed
end
-- Chassis, kit and seat are remembered together with the control options.
local function keep(u: any)
    for _, k in ipairs({ "frame", "kit", "saveKit", "role", "pref" }) do
        if u.prefs[k] ~= u[k] then
            u.prefs[k] = u[k]
            u.dirty = u.dirty or elapsed + 4
        end
    end
    if u.readonly then
        -- Another server may still be closing this record. Ask again between matches.
        u.renew = u.renew or elapsed + 20
        if u.index == 0 and not u.ready and elapsed >= u.renew then
            u.renew = elapsed + 20
            task.spawn(adopt, u)
        end
    elseif not u.writing and elapsed >= math.min(u.dirty or math.huge, u.renew or 0) then
        u.dirty = nil
        u.renew = elapsed + P.Rec.renew
        task.spawn(function()
            P.touch(u)
            D.recover(u)
        end)
    end
end
Players.PlayerAdded:Connect(join)
for _, p in ipairs(Players:GetPlayers()) do
    task.spawn(join, p)
end
-- Transfer control before another RemoteEvent can arrive, even within this frame.
local function detachPilot(u: any)
    if not match or u.index == 0 then return end
    local m = match.mechs[u.index]
    B.detach(match, u.index, u.id)
    if u.seat == "Left" then m.dx, m.dz = 0, 0 end
    local other = u.partner and users[u.partner]
    if other and other.player and other.index == u.index then
        other.controls = "Solo"
        m.aim = 0
    end
end
local function soloHolding(u: any, m: any): boolean
    return u ~= nil and u.player ~= nil and u.controls == "Solo"
        and (m.stabilizer == u.id or m.releasePilot == u.id)
end
Players.PlayerRemoving:Connect(function(p)
    local u = users[p.UserId]
    if u and u.player == p then
        detachPilot(u)
        u.away = elapsed + C.tune.seat
        u.player = nil
        u.ready = false
        if u.index == 0 and u.loaded then
            keep(u)
            task.spawn(P.close, u)
        end
    end
end)
if P.persist then
    game:BindToClose(function()
        for _, u in pairs(users) do
            task.spawn(P.close, u)
        end
        task.wait(4)
    end)
end
-- What the pilots watch between "found" and the first second. Opt in with the value of Join (1 glance, 2 short, 3 full; 0 or none starts at once, as ever).
-- The match begins for everybody at the same moment: when the last one has seen it or skipped it, 32 seconds at the most.
local prep: any = nil
local function mate(a: any): any
    if a.pref == "Solo" then return nil end
    for _, b in pairs(users) do
        if b ~= a and b.ready and b.loaded and b.frame == a.frame and b.kit == a.kit and b.pref ~= "Solo" and b.pref ~= a.pref then
            return b
        end
    end
    return nil
end
local function watching(u: any): boolean
    return prep ~= nil and u.ready and u.player ~= nil and u.show ~= nil and elapsed - u.show.from < Prep.long(u.show.kind, u.frame)
end
local function waitFor(): boolean -- true while somebody still watches
    if not prep then
        for _, u in pairs(users) do
            if u.ready and u.player and u.loaded and Prep.kind(u.cinema) then
                prep = prep or { id = epoch + 1, from = elapsed }
                u.show = { kind = Prep.kind(u.cinema), from = elapsed }
            end
        end
        return prep ~= nil
    end
    if elapsed - prep.from < 46 then
        for _, u in pairs(users) do
            if watching(u) then return true end
        end
    end
    return false
end
-- Where start() will put this pilot's machine: the film before the match ends there.
local function place(who: any): number
    local list: { any } = {}
    for _, u in pairs(users) do
        if u.ready and u.player and u.loaded then table.insert(list, u) end
    end
    table.sort(list, function(a: any, b: any) return a.id < b.id end)
    local n, slot = 0, {} :: { [any]: number }
    for _, a in ipairs(list) do
        if slot[a] or n >= 4 then continue end
        n += 1
        slot[a] = n
        if a.pref ~= "Solo" then
            for _, b in ipairs(list) do
                if not slot[b] and b.frame == a.frame and b.kit == a.kit and b.pref ~= "Solo" and b.pref ~= a.pref then
                    slot[b] = n
                    break
                end
            end
        end
    end
    return ((slot[who] or 1) - (math.max(1, n) + 1) / 2) * 32
end
local function start()
    local roster: { any } = {}
    for _, u in pairs(users) do
        if u.ready and u.player and u.loaded then
            table.insert(roster, u)
        end
    end
    table.sort(roster, function(a: any, b: any)
        return a.id < b.id
    end)
    launch, prep = 0, nil
    if #roster == 0 then
        return
    end
    local specs: { any } = {}
    epoch += 1
    for _, a in ipairs(roster) do
        if a.index ~= 0 then
            continue
        end
        if #specs >= 4 then
            tell(a, "Đã đủ 4 máy")
            a.ready = false
            continue
        end
        table.insert(specs, { frame = a.frame, kit = a.kit, tint = a.p.tint or 0 })
        a.index = #specs
        a.seat = "Solo"
        a.partner = nil
        if a.pref ~= "Solo" then
            for _, b in ipairs(roster) do
                if
                    b.index == 0
                    and b.frame == a.frame
                    and b.kit == a.kit
                    and b.pref ~= "Solo"
                    and b.pref ~= a.pref
                then
                    a.seat = a.pref
                    b.seat = b.pref
                    b.index = a.index
                    if b.pref == "Right" then
                        specs[a.index].tint = b.p.tint or 0
                    end
                    b.partner = a.id
                    a.partner = b.id
                    break
                end
            end
        end
    end
    match = B.new(specs, contract, math.random(1, 99999), tier, field)
    match.uid = P.guid()
    table.clear(books)
    for i, m in ipairs(match.mechs :: { any }) do
        books[m] = BD.new(epoch * 97 + i)
    end
    for _, u in ipairs(roster) do
        if u.index > 0 and u.missed then
            B.drill(match, u.missed)
            break
        end
    end
    O.log("Start")
    for _, u in ipairs(roster) do
        if u.index > 0 then
            B.register(match, u.id)
            u.ready, u.show = false, nil
            u.reward = ""
            u.swap = false
            u.controls = u.seat
            u.last = elapsed
            u.engaged = 0
            u.bay = nil -- the crew finishes beside the launch; an open job never holds a pilot back
        end
    end
end
-- Once per pilot and match, before the match is cleared: what the chassis looks like now. Practice leaves no marks.
local function record(u: any, result: string)
    local m = match and u.index ~= 0 and match.mechs[u.index]
    local book = m and books[m]
    if not book or match.mode == 9 or (u.bay and u.bay.snap.MatchId == match.uid) then
        return
    end
    local pilots = {}
    for _, a in pairs(users) do
        if a.index == u.index then
            table.insert(pilots, a.id)
        end
    end
    table.sort(pilots)
    local snap = BD.snapshot(book, { MatchId = match.uid, MechId = m.frame, PilotIds = pilots, MissionId = match.mode, MapId = match.map, MatchResult = result })
    u.bays = (u.bays or 0) + 1
    u.bay = { rev = u.bays, snap = snap, sends = 2 }
    u.repairs = u.repairs or {} -- kept for this visit only, never written to the record
    table.insert(u.repairs, 1, { MatchId = snap.MatchId, MechId = snap.MechId, Overall = snap.Overall, Jobs = #snap.RepairRequirements.Jobs })
    u.repairs[9] = nil
end
local function leave(u: any)
    record(u, if match and match.status ~= "Play" then match.status else "Left")
    if u.bay and not u.bay.from then
        u.bay.from, u.bay.sends = elapsed, 2 -- back in the bay: the repair clock starts
    end
    if match and u.index ~= 0 then
        u.missed = match.mechs[u.index].missed or u.missed
    end
    detachPilot(u)
    u.index = 0
    u.ready = false
    u.partner = nil
    u.seat = ""
    u.controls = ""
    u.swap = false
end
local function settle()
    match.closed = elapsed
    for _, u in pairs(users) do
        record(u, match.status)
    end
    O.complete(match)
    for _, u in pairs(users) do
        if u.index == 0 then
            continue
        end
        local st = match.stats[u.id]
        if match.mode == 9 or u.engaged < 4 or st.damage + st.block + st.aid + st.combo < 1 then
            u.reward = "Tập / chưa đủ đóng góp"
            continue
        end
        local event = {
            kind = "Result",
            id = match.uid .. "/" .. u.id,
            win = match.status == "Win",
            bonus = match.bonus,
            cap = B.cap(match),
            partner = if u.partner then tostring(u.partner) else nil,
            week = math.floor(os.time() / 604800),
            foe = match.enemy.kind,
            frame = u.frame,
            item = I.roll(P.guid(), math.random),
            route = match.branch,
            wave = match.wave,
        }
        task.spawn(function()
            u.reward = P.write(u, event)
        end)
    end
end
local function lobby(u: any, k: string, v: number)
    if k == "Unready" then
        u.ready, u.show = false, nil
        return
    end
    if k == "Prep" then -- 1: this pilot has seen enough
        if v == 1 and u.show then
            u.show.from = -1e6
        end
        return
    end
    if k == "Bay" then -- 1: finish the repair now. 0: the client asks to see the report again
        if u.bay and v == 1 and u.bay.from then
            u.bay.from = -1e6
        elseif u.bay then
            u.bay.sends = 1
        end
        return
    end
    if u.ready or u.writing then
        return
    end
    if D.command(u, k, v, elapsed) then
        return
    end
    if k == "Join" then
        if match then
            tell(u, "Đang có trận • Chờ tại sảnh")
            return
        end
        if launch <= elapsed then
            if not prep then launch = elapsed + (if #Players:GetPlayers() > 1 then 6 else 0.45) end
        end
        u.ready, u.cinema = true, v
        if prep and Prep.kind(v) then -- came while the others already watch: a glance is enough
            u.show = { kind = "Rematch", from = elapsed }
        end
    elseif k == "Frame" then
        u.frame = u.frame % #C.frames + 1
        u.kit = 0
    elseif k == "Seat" then
        u.pref = if u.pref == "Solo" then "Left" elseif u.pref == "Left" then "Right" else "Solo"
    elseif k == "Role" then
        u.role = u.role % 4 + 1
    elseif k == "Contract" and launch == 0 and not match then
        contract = contract % #C.modes + 1
        field = C.map[contract]
    elseif k == "Map" and launch == 0 and not match then
        field = C.maps[(table.find(C.maps, field) or 0) % #C.maps + 1]
    elseif k == "Tier" and launch == 0 and not match then
        tier = tier % #C.tiers + 1
    elseif k == "Kit" and v >= 1 and v <= 6 and v % 1 == 0 then
        local kit = bit32.bxor(u.kit, 2 ^ (v - 1))
        if C.costOf(kit) <= C.frames[u.frame].mass then
            u.kit = kit
        else
            tell(u, "Vượt tải trọng")
        end
    elseif k == "Preset" then
        u.saveKit, u.kit = u.kit, if C.costOf(u.saveKit) <= C.frames[u.frame].mass then u.saveKit else 0
        tell(u, "Đổi với bộ dự phòng")
    elseif k == "NextItem" then
        u.idx = u.idx % math.max(1, #u.p.items) + 1
    elseif
        (k == "Equip" or k == "Fuse" or k == "Recycle" or k == "Craft" or k == "Evolve" or k == "Tune")
        and elapsed >= u.inventoryCd
    then
        u.inventoryCd = elapsed + 0.7
        local a = u.p.items[u.idx]
        tell(u, P.write(u, { kind = k, id = P.guid(), idx = u.idx, uid = a and a.uid }))
        u.idx = math.clamp(u.idx, 1, math.max(1, #u.p.items))
    end
end
local function finite(n: any): boolean
    return typeof(n) == "number" and n == n and math.abs(n) < 1e10
end
input.OnServerEvent:Connect(function(p: Player, version: any, seq: any, k: any, v: any, w: any)
    local u = users[p.UserId]
    if not u or not u.loaded or u.player ~= p or u.rate < 1 then
        return
    end
    u.rate -= 1
    if
        version ~= epoch
        or not finite(seq)
        or seq <= u.seq
        or seq % 1 ~= 0
        or typeof(k) ~= "string"
        or #k > 18
        or not finite(v)
        or not finite(w)
    then
        return
    end
    u.seq = seq
    if k == "Option" or k == "Bind" then
        if (if k == "Option" then P.Rec.setOption else P.Rec.setBind)(u.prefs, v, w) then
            u.dirty = u.dirty or elapsed + 4
        end
        return
    end
    if u.index == 0 or not match then
        lobby(u, k, v)
        return
    end
    if k == "Home" then
        leave(u)
        return
    end
    if match.status ~= "Play" then
        if k == "Again" then
            u.ready = true
        end
        if k == "Swap" and u.partner then
            u.swap = true
            local partner = users[u.partner]
            if partner and partner.swap then
                u.pref, partner.pref = partner.pref, u.pref
                u.swap = false
                partner.swap = false
                tell(u, "Đã đổi ghế")
                tell(partner, "Đã đổi ghế")
            end
        end
        return
    end
    local m = match.mechs[u.index]
    local other = u.partner and users[u.partner]
    -- Reconnecting pilots wait until the survivor releases or the window expires.
    if other and other.index == u.index and soloHolding(other, m) then return end
    if u.controls == "Solo" and not soloHolding(u, m) and other and other.player
        and other.index == u.index and elapsed - other.last < 18 and not m.pending and m.ask == "" then
        u.controls = u.seat
    end
    if k == "Move" then
        if u.controls == "Right" then
            return
        end
        local q = math.max(1, math.sqrt(v * v + w * w))
        m.dx = v / q
        m.dz = w / q
        m.control = elapsed
        if q == 1 and v == 0 and w == 0 then
            return
        end
    elseif k == "Aim" then
        if u.controls == "Left" then
            return
        end
        m.aim = math.clamp(v, -1, 1)
        if math.abs(m.aim) > 0.36 then
            m.target = if m.aim < 0 then 2 else 3
        end
        return
    elseif k == "Signal" and elapsed >= u.lastPing and C.pings[v] then
        u.lastPing = elapsed + 2
        match.notice = u.seat .. "  /  " .. C.pings[v]
        match.expiry = match.t + 2
    elseif k == "Cannon" then
        B.rail(match)
    else
        tell(u, B.act(match, u.index, u.id, u.controls, k, u.role, v, w))
    end
    u.last = elapsed
end)
-- A test place on this computer (Studio, and a value named WorldQA in the workspace) may ask for damage, to look at it. Nowhere else.
local function trial()
    local gate = workspace:FindFirstChild("WorldQA")
    local order = gate and match and game:GetService("RunService"):IsStudio() and gate:GetAttribute("Order")
    if type(order) ~= "string" or order == "" then return end
    gate:SetAttribute("Order", "")
    local named = string.match(order, "^(%a*) ?.*Grab$") or string.match(order, "^(%a+) .*Strike$")
    if named and not C.attacks[named] then -- an order without the name of a blow would stop the match in the middle of a step
        warn(`WorldQA: "{order}" refused, "{named}" is no attack. Say for example "Gore Grab" or "Slam 90 2 Strike".`)
        return
    end
    if string.find(order, "Foe$") then -- "2 Foe": the foe becomes that kind
        match.enemy.kind = math.clamp(tonumber(string.match(order, "%d+")) or 1, 1, #C.foes)
        return
    elseif string.find(order, "Low$") then -- "1 Low": the foe is ready for the finisher
        match.enemy.hp = match.enemy.max * 0.1
        return
    elseif string.find(order, "Place$") then -- "0 Place": both stand in the open, whole and ready, the city behind them
        local m, e = match.mechs[1], match.enemy
        m.x, m.z, m.yaw, m.hp, m.vx, m.vz = -8, -12, math.pi / 2, m.max, 0, 0
        m.stand, m.sway, m.reel, m.steady, m.lost, m.knee = "STABLE", 0, 0, 0, "", ""
        e.x, e.z, e.state, e.stun, e.ready = 12, -12, "Chase", 0, match.t + 5
        return
    elseif string.find(order, "Alone$") then -- "30 Alone": the foe stands far off for that many seconds
        local e = match.enemy
        e.x, e.z, e.state, e.stun = 95, -95, "Chase", match.t + (tonumber(string.match(order, "^%d+")) or 20)
        return
    elseif string.find(order, "End$") then -- "Air End", "Ground End", "Ocean End", "Two End": the foe is finished off that way
        local m, e, how = match.mechs[1], match.enemy, string.match(order, "^%a+")
        if how == "Ocean" then match.flood, m.x, m.z = true, 96, 0 end
        e.x, e.z = m.x + math.sin(m.yaw) * 20, m.z - math.cos(m.yaw) * 20
        e.hp, e.state, e.ready, e.stun, m.ready, m.reel, m.lost = e.max * 0.1, "Chase", match.t + 6, match.t + 2, 0, 0, ""
        e.air, e.fell = if how == "Air" then match.t + 2 else 0, if how == "Ground" then match.t else -9
        if how == "Two" then m.sync = 100 end
        for _, u in pairs(users) do
            if u.index == 1 then B.act(match, 1, u.id, if how ~= "Two" then "Solo" elseif C.left.Finish then "Left" else "Right", "Finish", 1) break end
        end
        return
    elseif order == "Turn Act" and match.grip then -- a guard at the one right moment of a hold
        match.grip.at = match.t - (C.tune.body.turnFrom + C.tune.body.turnTo) / 2
        for _, u in pairs(users) do
            if u.index == 1 then B.act(match, 1, u.id, "Solo", "Guard", 1) break end
        end
        return
    elseif string.find(order, "Act$") then -- "Left Act": the first pilot presses that key
        for _, u in pairs(users) do
            if u.index == 1 then B.act(match, 1, u.id, "Solo", (string.match(order, "^%a+")), 1) break end
        end
        return
    elseif string.find(order, "Toss$") then -- "Throw Toss", "Over Toss", "Ram Toss": in New York, out of the hold and into the glass house; "Foe Toss": the foe takes hold there
        local m, e, how = match.mechs[1], match.enemy, string.match(order, "^%a+")
        local at = ({ Throw = { 48, 36, 48, 16 }, Over = { 56, 16, 38, 16 }, Ram = { 42, 16, 60, 16 }, Foe = { 58, 16, 40, 16 } })[how]
        if not at then return end
        m.x, m.z, e.x, e.z = at[1], at[2], at[3], at[4]
        m.yaw, m.vx, m.vz, m.hp, m.energy, m.stand, m.sway, m.reel, m.ready, m.freeTill = math.atan2(e.x - m.x, m.z - e.z), 0, 0, m.max, 100, "STABLE", 0, 0, 0, 0
        e.state, e.stun, e.immune, e.ready, e.fell, e.hp = "Chase", 0, 0, match.t + 6, -9, e.max
        match.serial = math.max(2, match.serial)
        local who = nil
        for _, u in pairs(users) do if u.index == 1 then who = u.id end end
        local now = match
        if how == "Foe" then
            e.attack, e.state, e.grabs, e.unblockable, e.feintAt = "Gore", "Wind", 0, false, 0
            e.duration, e.untilAt, e.tx, e.tz, e.radius = 1, match.t + 1, m.x, m.z, C.attacks.Gore.radius
        elseif who then
            B.act(match, 1, who, "Solo", "Pin", 1)
            task.delay(0.7, function()
                if match ~= now then return end
                m.dx, m.dz = 1, 0
                B.act(match, 1, who, "Solo", "Pull", 1)
            end)
        end
        return
    elseif string.find(order, "Grab$") then -- "Gore Grab": the foe closes in and that blow takes hold of the first machine
        local m, e = match.mechs[1], match.enemy
        match.serial, m.freeTill, m.hp, m.guard, m.dash = math.max(2, match.serial), 0, m.max, 0, 0
        m.stand, m.sway, m.reel = "STABLE", 0, 0
        e.x, e.z = m.x + math.sin(m.yaw) * 20, m.z - math.cos(m.yaw) * 20
        e.attack, e.state, e.stun, e.grabs, e.unblockable, e.feintAt = string.match(order, "^%a+"), "Wind", 0, 0, false, 0
        e.duration, e.untilAt, e.tx, e.tz, e.radius = 1, match.t + 1, m.x, m.z, C.attacks[e.attack].radius
        return
    elseif string.find(order, "Lost$") then -- "ArmL Lost", "KneeR Lost": one more blow and it is gone; "Tail Cut" the same for the foe
        local m, limb = match.mechs[1], string.match(order, "^%a+")
        m.lost, m.knee, m.hp, m.cover = "", "", m.max * 0.4, true
        m.worn[string.gsub(limb, "Knee", "Leg")] = 1
        local where = B.where
        B.where = function() return (if string.sub(limb, -1) == "L" then "Left" else "Right") .. (if string.sub(limb, 1, 3) == "Arm" then "Forearm" else "Knee") end
        match.enemy.attack, match.enemy.ready = "Rush", match.t + 6
        B.hurt(match, m, 20, true)
        B.where = where
        return
    elseif string.find(order, "Hurt$") then -- "Reactor Hurt": that part comes home critical, for the repair in the bay
        local m, part = match.mechs[1], string.match(order, "^%a+")
        for _ = 1, 3 do if books[m] and books[m].parts[part] then BD.hit(books[m], { amount = m.max * 0.4, max = m.max, group = "chest", attack = "Rush", part = part, x = m.x, z = m.z - 20, mx = m.x, mz = m.z, yaw = m.yaw }) end end
        return
    elseif string.find(order, "Cut$") then
        local limb = string.match(order, "^%a+")
        local m, e = match.mechs[1], match.enemy
        m.target = if limb == "Tail" then 3 else 2
        e.plates[m.target], e.worn = 0, if limb == "Tail" then { Tail = 1 } else { ArmL = 1, ArmR = 1 }
        e.x, e.z = m.x + math.sin(m.yaw) * 20, m.z - math.cos(m.yaw) * 20
        e.state, e.stun, e.ready = "Chase", 0, match.t + 6
        return
    elseif string.find(order, "Strike$") or string.find(order, "Ripe$") then
        -- "Slam 90 2 Strike": the foe stands 90 degrees to the right of the first machine and lands that blow twice. "0 Ripe": it stands there and the next blow topples it.
        local m, e = match.mechs[1], match.enemy
        local kind, angle = string.match(order, "^(%a+) "), math.rad(tonumber(string.match(order, "%-?%d+")) or 0)
        e.x, e.z = m.x + math.sin(m.yaw + angle) * 22, m.z - math.cos(m.yaw + angle) * 22
        e.yaw = math.atan2(m.x - e.x, e.z - m.z)
        e.state, e.stun, e.ready = "Chase", 0, match.t + 6
        if not kind then
            e.immune, e.poise = 0, e.poiseMax - 1
            return
        end
        m.cover, m.hp, e.attack = true, math.max(m.hp, m.max * 0.7), kind
        for _ = 1, tonumber(string.match(order, "(%d+) Strike$")) or 1 do
            B.hurt(match, m, 20, true)
        end
        return
    elseif string.find(order, "Lose$") then -- "1 Lose": the pilot's machine is lost; "2 Lose": the mission is lost while the machine still stands
        if string.sub(order, 1, 1) == "1" then
            for _, m in match.mechs do m.hp = 0 end
            match.loss = match.t
        else
            match.core = -1
        end
        return
    elseif string.find(order, "Win$") then -- the last foe of the last wave is all but dead; asked again until it holds, a new foe may be on its way
        if match.status == "Play" then gate:SetAttribute("Order", order) end
        match.wave, match.remaining, match.enemy.hp = 5, 1, 0
        if match.mode == 6 then match.t = math.max(match.t, 331) end
        match.cart, match.saved, match.breaks = 100, 3, 3
        return
    end
    for _, m in ipairs(match.mechs :: { any }) do
        local blows, group = tonumber(string.match(order, "%d+")) or 0, string.match(order, "%a+$") or "Arms"
        for _ = 1, blows do
            B.struck(match, m, m.max * 0.06, group, match.enemy, false, false)
        end
        m.hp = if group == "Fall" then 1 else math.max(1, m.hp - blows * 6)
    end
end
local function advance(dt: number)
    elapsed += dt
    for id, u in pairs(users) do
        u.rate = math.min(36, u.rate + dt * 26)
        if u.away and elapsed >= u.away then
            users[id] = nil
            task.spawn(P.close, u)
        elseif u.player and u.loaded then
            keep(u)
        end
        D.tick(u, elapsed)
    end
    if not match then
        if launch > 0 and elapsed >= launch and not waitFor() then
            start()
        end
        return
    end
    trial()
    local present, waiting = 0, 0
    for _, u in pairs(users) do
        if u.index == 0 or not u.player then
            continue
        end
        present += 1
        if not u.ready then
            waiting += 1
        end
        local partner = u.partner and users[u.partner]
        local m = match.mechs[u.index]
        local assist = not partner
            or not partner.player
            or partner.index ~= u.index
            or (elapsed - partner.last > 18 and elapsed - u.last < 18)
        if assist then
            u.controls = "Solo"
            m.aim = 0
        elseif not m.pending and m.ask == "" then
            u.controls = u.seat
        end
        if elapsed - u.last < 3 then
            u.engaged += dt
        end
        if elapsed >= (u.pingAt or 0) then
            u.pingAt = elapsed + 0.5
            local ok, ping = pcall(u.player.GetNetworkPing, u.player)
            local seen = if ok and finite(ping) then math.clamp(ping, 0, 1) else 0
            u.ping = (u.ping or seen) + (seen - (u.ping or seen)) * C.tune.lag.smooth
        end
        B.lag(match, u.index, u.controls, u.ping + C.tune.lag.net)
    end
    for _, m in ipairs(match.mechs :: { any }) do
        -- A walk order counts until the next one. One lost packet at 250 ms holds the next back for half a second.
        if elapsed - (m.control or 0) > 0.6 then
            m.dx = 0
            m.dz = 0
        end
    end
    if present > 0 then
        match.empty = nil
    else
        match.empty = match.empty or elapsed
    end
    if match.status == "Play" then
        B.step(match, dt)
        local wet = if match.map == "HaLong" then 1 elseif match.flood or match.branch == "Rail" then 0.6 else 0
        for m, book in pairs(books) do
            BD.tick(book, m, dt, { wet = if wet == 1 or math.abs(m.x) > 70 then wet else 0, city = match.map == "NewYork" })
        end
        if match.status ~= "Play" then
            settle()
        end
    end
    if
        (match.empty and elapsed - match.empty > (if #Players:GetPlayers() > 0 then 1 else 90))
        or (match.closed and (waiting == 0 or elapsed - match.closed > 45))
    then
        local again = false
        for _, u in pairs(users) do
            if u.index > 0 then
                local ready = u.ready and u.player ~= nil
                leave(u)
                u.ready = ready
                if ready then
                    again = true
                end
            end
        end
        match = nil
        table.clear(books)
        epoch += 1
        if again then
            launch = elapsed + 2
            for _, u in pairs(users) do
                if u.cinema and Prep.kind(u.cinema) then u.cinema = 1 end
            end
        end
    end
end
local function broadcast()
    local scene: any = nil
    if match then
        for m, book in pairs(books) do
            m.dmg = BD.pack(book)
        end
        scene = table.clone(match)
        scene.stats = nil
        scene.votes = nil
        scene.uid = nil
        scene.town = nil
    end
    local team = {}
    for _, u in pairs(users) do
        if u.player then
            table.insert(team, { u.player.DisplayName, u.pref, u.frame, u.kit, u.ready, u.p.wins })
        end
    end
    for _, u in pairs(users) do
        if not u.player or not u.loaded then
            continue
        end
        local data: any = {
            epoch = epoch,
            seat = u.controls,
            index = u.index,
            msg = if u.ttl > elapsed then u.msg else "",
            ready = u.ready,
            frame = u.frame,
            pref = u.pref,
            kit = u.kit,
            role = u.role,
            contract = contract,
            map = field,
            tier = tier,
            transient = not P.persist or u.readonly ~= nil,
            options = if elapsed - u.told < 4 then u.prefs else nil,
            sync = u.sync,
            countdown = math.max(0, math.ceil(launch - elapsed)),
            busy = match ~= nil,
            bay = if u.bay
                then {
                    rev = u.bay.rev,
                    at = if u.bay.from then math.max(0, elapsed - u.bay.from) else -1,
                    back = 5, -- seconds of coming home before the crew begins
                    long = u.bay.snap.RepairRequirements.Seconds,
                    snap = if u.bay.sends > 0 then u.bay.snap else nil, -- a few thousand letters: twice, and again when the client asks
                }
                else nil,
            team = team,
        }
        if prep and not match and u.ready then
            local other = mate(u)
            local name = if other and other.player then other.player.DisplayName else nil
            if u.show then
                u.show.partner = name or u.show.partner
            end
            local of, done = 0, 0
            for _, a in pairs(users) do
                if a.ready and a.player then
                    of += 1
                    if not watching(a) then done += 1 end
                end
            end
            local kind = if u.show then u.show.kind else "Rematch"
            local long = Prep.long(kind, u.frame)
            local at = if u.show then math.min(long, elapsed - u.show.from) else long
            data.prep = {
                id = prep.id, kind = kind, at = at, long = long, wait = not watching(u), map = field, mission = contract, robot = u.frame, x = place(u),
                partner = name or (u.show and u.show.partner) or nil,
                mate = if not name then (if u.show and u.show.partner then "Lost" else nil) elseif watching(other) then "Sync" else "Done",
                of = of, done = done,
            }
        end
        if match and u.index > 0 then
            data.s = scene
            data.stat = match.stats[u.id]
            data.reward = u.reward
            local partner = u.partner and users[u.partner]
            data.dual = partner ~= nil and partner.player ~= nil and partner.index == u.index
                and u.controls ~= "Solo" and partner.controls ~= "Solo"
            data.vote = match.votes[tostring(u.id)]
            data.swap = u.swap
            if u.partner then
                data.other = match.stats[u.partner]
            end
        else
            local p = u.p
            data.world = O.summary()
            data.tint = p.tint or 0
            data.credits = p.credits
            data.scrap = p.scrap
            data.wins = p.wins
            data.weekly = p.weekly
            data.solo = p.solo
            data.rank = p.mastery[u.frame] or 0
            data.owned = #p.items
            data.idx = u.idx
            data.item = I.label(p.items[u.idx])
                .. (if p.items[u.idx] and p.items[u.idx].equipped then " ✓" else "")
            data.codex = #p.codex
            data.legacy = p.legacy[1]
            data.deal = D.view(u, elapsed)
            local bond = 0
            for _, num in pairs(p.bonds :: { [string]: number }) do
                bond = math.max(bond, num)
            end
            data.bond = bond
        end
        output:FireClient(u.player, data)
        if u.bay and u.bay.sends > 0 then
            u.bay.sends -= 1
        end
    end
end
local bank, net = 0, 0
game:GetService("RunService").Heartbeat:Connect(function(dt)
    bank += math.min(dt, 0.25)
    net += dt
    while bank >= C.tune.step do
        bank -= C.tune.step
        advance(C.tune.step)
    end
    if net >= (if match then 0.08 else 0.2) then
        net = 0
        broadcast()
    end
end)
