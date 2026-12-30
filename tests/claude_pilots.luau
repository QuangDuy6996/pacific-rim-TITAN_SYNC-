-- Bot pilots for every mission, squad size and seat layout. A model for comparison, not player data.
local C = require("../src/shared/Config")
local R = require("../src/server/Reactor")(C)
local B = require("../src/server/Battle")(C, R, require("../src/server/Enemy"), require("../src/server/Boss"), require("../src/shared/Impact"), require("../src/shared/Blocks"))
local P = { C = C, B = B }
local DT = 1 / 30
-- every: ticks between presses. guard: chance to answer a telegraph. lead: seconds before impact.
-- miss: share of presses thrown out of range or lost. delay: simulated one-way delay in seconds.
P.kinds = {
    { id = "moi", every = 50, guard = 0.55, lead = 0.7 },
    { id = "thuong", every = 30, guard = 0.8, lead = 0.45 },
    { id = "gioi", every = 8, guard = 0.95, lead = 0.35, combo = true },
    { id = "toi uu", every = 3, guard = 1, lead = 0.3, combo = true },
    { id = "tre 200ms", every = 30, guard = 0.8, lead = 0.6, delay = 0.2 },
    { id = "hay hut", every = 30, guard = 0.8, lead = 0.45, miss = 0.4 },
    { id = "thien thu", every = 60, guard = 0.98, lead = 0.45, patch = 40 },
    { id = "thien cong", every = 8, guard = 0.35, lead = 0.45, combo = true },
}
function P.kind(id)
    for _, k in P.kinds do
        if k.id == id then
            return k
        end
    end
    error(id)
end
-- o: kind, mode, tier, seed, frames = {1, ...}, dual = bool, vote, role
function P.play(o)
    local K, specs = P.kind(o.kind), {}
    for i, f in o.frames do
        specs[i] = { frame = f, kit = 0 }
    end
    local s = B.new(specs, o.mode or 1, o.seed, o.tier)
    local roll = o.seed * 7919 % 2147483646 + 1
    local function rnd()
        roll = roll * 48271 % 2147483647
        return roll / 2147483647
    end
    local r = { hot = 0, low = 0, dealt = 0, taken = 0, combo = 0, block = 0, parry = 0, dodge = 0, right = 0, left = 0, od = 0, crit = 0, boss = 0 }
    local bots, queue = {}, {}
    for i, m in s.mechs do
        local a, b = i * 2 - 1, if o.dual then i * 2 else i * 2 - 1
        B.register(s, a)
        B.register(s, b)
        bots[i] = { m = m, i = i, a = a, b = b, n = i * 7, answered = -1, hp = m.hp, od = 0 }
        if K.delay then
            B.lag(s, i, "Solo", K.delay + C.tune.lag.net)
        end
    end
    -- Each key is pressed by the seat that owns it. Shared keys alternate.
    local function press(p, k, both)
        local function send(id, seat)
            if K.delay then
                table.insert(queue, { at = s.t + K.delay, p = p, id = id, seat = seat, k = k })
                return ""
            end
            return B.act(s, p.i, id, seat, k, o.role or 4, p.m.attempt, if rnd() < 0.5 then -1 else 1)
        end
        if not o.dual then
            return send(p.a, "Solo")
        elseif both then
            send(p.a, "Left")
            return send(p.b, "Right")
        elseif C.left[k] then
            return send(p.a, "Left")
        end
        return send(p.b, "Right")
    end
    local function toward(m, x, z)
        local dx, dz = x - m.x, z - m.z
        local len = math.max(1, math.sqrt(dx * dx + dz * dz))
        m.dx, m.dz = dx / len, dz / len
        return len
    end
    while s.status == "Play" do
        assert(s.t < 1230, "match never ended")
        while queue[1] and queue[1].at <= s.t do
            local q = table.remove(queue, 1)
            B.act(s, q.p.i, q.id, q.seat, q.k, o.role or 4, q.p.m.attempt, 1)
        end
        local e = s.enemy
        if e.kind == 3 and r.boss == 0 then
            r.boss = s.t
        end
        if s.wave == 5 then
            B.rail(s)
        end
        for _, p in bots do
            local m = p.m
            if m.hp <= 0 then
                p.hp = 0
                continue
            end
            p.n += 1
            local dx, dz = e.x - m.x, e.z - m.z
            local d = math.max(0.01, math.sqrt(dx * dx + dz * dz))
            m.dx = if d > 26 then dx / d else 0
            m.dz = if d > 26 then dz / d else 0
            -- Markers on the HUD come first. One chassis per errand.
            local errand = p.i == 1 or #bots == 1
            if s.crisis > s.t and errand then
                toward(m, 80, -85)
            elseif s.mode == 4 and s.saved < 3 and errand and (s.wave == 5 or e.hp <= 0) then
                toward(m, s.rescue.x, s.rescue.z)
            elseif s.mode == 5 and s.cart < 90 and errand then
                if toward(m, s.cart, 62) < 12 then
                    m.dx, m.dz = 0, 0
                end
            elseif s.add then
                if toward(m, s.add.x, s.add.z) <= 100 then
                    m.dx, m.dz = 0, 0
                    if p.n % 30 == 0 then
                        press(p, "Gun")
                    end
                end
            elseif e.hp > 0 and (e.x ^ 2 + (e.z - 144) ^ 2) < 60 ^ 2 and d < 40 then
                -- "Dẫn quái ra xa": stand between the foe and the core, then shove north.
                toward(m, e.x, math.min(140, e.z + 24))
            end
            for _, w in s.mechs do
                if w.hp <= 0 and w.revive > s.t and s.t >= m.aid and w ~= m and (#bots < 3 or p.i % 2 == 0) then
                    if toward(m, w.x, w.z) < 40 then
                        press(p, "Repair")
                    end
                end
            end
            if s.voting > s.t and p.n % 30 == 0 then
                press(p, o.vote or "Pump", true)
            end
            local patch = K.patch or 80
            if m.hp < m.max - patch - 20 then
                press(p, "Skill")
            end
            if m.hp < m.max - patch then
                press(p, "Repair")
            end
            if m.window > s.t then
                if not m.stabilizer or (o.dual and not m.releasePilot) then
                    press(p, "Hold", true)
                elseif s.t >= m.stableAt then
                    press(p, "Release")
                end
            end
            if s.hazard and s.hazard.expire > s.t and (m.x - s.hazard.x) ^ 2 + (m.z - s.hazard.z) ^ 2 < 23 ^ 2 then
                m.dx, m.dz = if m.x > 0 then -1 else 1, 0
                press(p, "Dash")
            end
            local threat = e.hp > 0 and (e.state == "Wind" or e.state == "Dive")
            if threat and e.untilAt ~= p.answered then
                p.answered = e.untilAt
                p.answer = rnd() < K.guard
            end
            local inside = (m.x - (e.tx or 0)) ^ 2 + (m.z - (e.tz or 0)) ^ 2 < ((e.radius or 0) + 3) ^ 2
            if threat and p.answer and inside and e.untilAt - s.t < K.lead then
                if e.unblockable then
                    toward(m, m.x * 2 - e.tx, m.z * 2 - e.tz)
                    press(p, "Dash")
                else
                    press(p, "Guard")
                end
            elseif e.hp > 0 and p.n % K.every == 0 and not (K.miss and rnd() < K.miss) then
                if s.mode == 7 and e.plates[m.target] <= 0 and e.plates[m.target % 3 + 1] > 0 then
                    press(p, "Target")
                end
                if K.combo and e.attack == "Crush" and e.exposed and e.state == "Wind" then
                    press(p, "Gun")
                elseif K.combo and e.opened > s.t and m.energy >= 40 and m.heat < 65 and m.mode == "Normal" and not m.pending and s.t >= m.ready then
                    press(p, "Burst", true)
                elseif d > 33 then
                    if m.energy >= 50 then
                        press(p, "Gun")
                    end
                elseif K.combo and m.counter > s.t then
                    press(p, "Pull")
                elseif K.combo and e.immune <= s.t and m.pinned <= s.t and p.n % 3 == 0 then
                    press(p, "Pin")
                else
                    press(p, if m.chainKey == "Right" and (K.combo or o.dual) then "Left" else "Right")
                end
            end
            if K.combo and m.sync >= 100 and m.mode == "Normal" then
                press(p, "Drive", true)
            end
        end
        B.step(s, DT)
        for _, p in bots do
            local m = p.m
            r.taken += math.max(0, p.hp - m.hp)
            p.hp = m.hp
            r.hot += if m.mode == "Hot" or m.mode == "Lock" then DT else 0
            if m.od > s.t and p.od <= s.t then
                r.od += 1
            end
            p.od = m.od
        end
    end
    for _, p in bots do
        r.crit += if p.m.used then 1 else 0
        for _, id in if o.dual then { p.a, p.b } else { p.a } do
            local st = s.stats[id]
            r.dealt += st.damage
            r.combo += st.combo
            r.block += st.block
            r.parry += st.parry
            r.dodge += st.dodge
        end
        r.left += s.stats[p.a].damage
        r.right += if o.dual then s.stats[p.b].damage else 0
    end
    r.win, r.t, r.tip = s.status == "Win", s.t, s.tip
    r.downs, r.breaks, r.side, r.bonus, r.leak, r.core = s.downs, s.breaks, s.side.ok, s.bonus, s.leak, s.core
    r.convoy = s.convoy and s.convoy.state
    r.boss = if r.boss > 0 then s.t - r.boss else 0
    r.cr = if r.win then 120 + math.min(B.cap(s), 10 * s.bonus) else 20
    return r, s
end
-- Averages over a list of option tables.
function P.survey(list)
    local sum, times, tips, n = {}, {}, {}, 0
    for _, o in list do
        local r = P.play(o)
        n += 1
        for k, v in r do
            if type(v) == "number" then
                sum[k] = (sum[k] or 0) + v
            elseif v == true then
                sum[k] = (sum[k] or 0) + 1
            end
        end
        table.insert(times, r.t)
        if not r.win then
            tips[r.tip] = (tips[r.tip] or 0) + 1
        end
    end
    table.sort(times)
    local out = { n = n, median = times[math.ceil(n / 2)], tips = tips, wins = sum.win or 0 }
    for k, v in sum do
        out[k] = v / n
    end
    return out
end
return P
