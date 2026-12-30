-- Three Solo pilot profiles for pacing checks. A model for comparison, not player data.
local C = require("../src/shared/Config")
local R = require("../src/server/Reactor")(C)
local B = require("../src/server/Battle")(C, R, require("../src/server/Enemy"), require("../src/server/Boss"), require("../src/shared/Impact"), require("../src/shared/Blocks"))
local Bots = {}
Bots.C, Bots.B = C, B

-- every: ticks between attack presses. guard: chance to answer a telegraph.
-- notice, tug: held by a foe, seconds until the first press and between two presses of left and right. turn: chance to raise the guard at the right moment instead.
-- lead: how long before impact the guard is pressed. combo: uses pins, chains and the counter.
Bots.profiles = {
    moi = { every = 50, guard = 0.55, lead = 0.7, combo = false, notice = 0.75, tug = 0.34, turn = 0 },
    thuong = { every = 30, guard = 0.8, lead = 0.45, combo = false, notice = 0.5, tug = 0.26, turn = 0.15 },
    gioi = { every = 8, guard = 0.95, lead = 0.35, combo = true, notice = 0.35, tug = 0.18, turn = 0.6 },
}

function Bots.run(profile: string, frame: number, seed: number, role: number?, vote: string?, tier: number?)
    local P = Bots.profiles[profile]
    local spec = role or 4
    local s = B.new({ { frame = frame, kit = 0 } }, 1, seed, tier)
    B.register(s, 1)
    local m = s.mechs[1]
    local roll = seed * 7919 % 2147483646 + 1
    local function chance(p)
        roll = roll * 48271 % 2147483647
        return roll / 2147483647 < p
    end
    local function act(k)
        return B.act(s, 1, 1, "Solo", k, spec, m.attempt, 0)
    end
    local answered, answer, n = -1, false, 0
    local bossAt = 0
    while s.status == "Play" do
        n += 1
        assert(n < 45000, "match never ended")
        local e = s.enemy
        if e.kind == 3 and bossAt == 0 then
            bossAt = s.t
        end
        local dx, dz = e.x - m.x, e.z - m.z
        local d = math.sqrt(dx * dx + dz * dz)
        m.dx = if d > 26 then dx / d else 0
        m.dz = if d > 26 then dz / d else 0
        -- Every profile answers the objective markers, as the HUD tells players to.
        if s.crisis > s.t then
            local cx, cz = 80 - m.x, -85 - m.z
            local len = math.max(1, math.sqrt(cx * cx + cz * cz))
            m.dx, m.dz = cx / len, cz / len
        elseif s.add then
            local ax, az = s.add.x - m.x, s.add.z - m.z
            local len = math.max(1, math.sqrt(ax * ax + az * az))
            if len > 100 then
                m.dx, m.dz = ax / len, az / len
            elseif n % 30 == 0 then
                act("Gun")
            end
        end
        local h = s.grip
        if h and h.i == 1 then
            if h.plan == nil then h.plan, h.next = chance(P.turn), h.at + P.notice end
            if h.plan and s.t >= h.at + 0.55 then
                act("Guard")
                h.plan = false
            elseif s.t >= h.next then
                act(if h.pulls % 2 == 0 then "Left" else "Right")
                if s.grip then h.next = s.t + P.tug end
            end
        end
        if s.voting > s.t then
            act(vote or "Pump")
        end
        if s.wave == 5 then
            B.rail(s)
        end
        if m.hp < m.max - 100 then
            act("Skill")
        end
        if m.hp < m.max - 80 then
            act("Repair")
        end
        if m.window > s.t then
            if not m.stabilizer then
                act("Hold")
            elseif s.t >= m.stableAt then
                act("Release")
            end
        end
        if s.hazard and s.hazard.expire > s.t and (m.x - s.hazard.x) ^ 2 + (m.z - s.hazard.z) ^ 2 < 23 ^ 2 then
            m.dx, m.dz = if m.x > 0 then -1 else 1, 0
            act("Dash")
        end
        local threat = e.hp > 0 and (e.state == "Wind" or e.state == "Dive")
        if threat and e.untilAt ~= answered then
            answered = e.untilAt
            answer = chance(P.guard)
        end
        if threat and answer and e.untilAt - s.t < P.lead then
            if e.unblockable then
                local ax, az = m.x - e.tx, m.z - e.tz
                local len = math.max(1, math.sqrt(ax * ax + az * az))
                m.dx, m.dz = ax / len, az / len
                act("Dash")
            else
                act("Guard")
            end
        elseif e.hp > 0 and n % P.every == 0 then
            if P.combo and e.attack == "Crush" and e.exposed and e.state == "Wind" then
                act("Gun")
            elseif P.combo and act("Burst") == "OK" then
                -- Reactor Burst took the slot.
            elseif d > 33 then
                if m.energy >= 50 then
                    act("Gun")
                end
            elseif P.combo and e.immune <= s.t and m.pinned <= s.t and n % 3 == 0 then
                act("Pin")
            else
                act(if P.combo and m.chainKey == "Right" then "Left" else "Right")
            end
        end
        if P.combo and m.sync >= 100 then
            act("Drive")
        end
        B.step(s, 1 / 30)
    end
    return s, { time = s.t, win = s.status == "Win", boss = if bossAt > 0 then s.t - bossAt else 0, hp = m.hp }
end

-- Median time and win count over every frame.
function Bots.survey(profile: string, seeds: number)
    local times, bosses, wins, total = {}, {}, 0, 0
    for frame = 1, #C.frames do
        for seed = 1, seeds do
            local _, r = Bots.run(profile, frame, seed * 37 + frame, (seed % 4) + 1)
            total += 1
            if r.win then
                wins += 1
                table.insert(times, r.time)
                table.insert(bosses, r.boss)
            end
        end
    end
    table.sort(times)
    table.sort(bosses)
    local function at(list, q)
        return if #list == 0 then 0 else list[math.max(1, math.ceil(#list * q))]
    end
    return {
        wins = wins,
        total = total,
        low = at(times, 0.1),
        median = at(times, 0.5),
        high = at(times, 0.9),
        boss = at(bosses, 0.5),
    }
end

return Bots
