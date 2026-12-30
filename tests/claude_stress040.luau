-- Random pilots in every mission, tier and squad size, with the rules checked on every tick.
-- luau tests/claude_stress040.luau -a [matches] [first seed]     default 24 matches.
-- A failure prints its seed: run it again with "-a 1 seed".
local C = require("../src/shared/Config")
local R = require("../src/server/Reactor")(C)
local B = require("../src/server/Battle")(C, R, require("../src/server/Enemy"), require("../src/server/Boss"), require("../src/shared/Impact"), require("../src/shared/Blocks"))
local args = { ... }
local COUNT, FIRST = tonumber(args[1]) or 24, tonumber(args[2]) or 1
local DT = 1 / 30
local KEYS = { "Left", "Right", "Pin", "Pull", "Gun", "Finish", "Dash", "Burst", "Guard", "Vent", "Repair", "Skill", "Drive", "Target", "Hold", "Release", "Drop", "Pump", "Rail", "Slow", "Nope" }
local MODES = { Normal = true, Critical = true, Lock = true, Hot = true, Vent = true }
local NEXT = {
    Wait = { Come = true, Idle = true }, Come = { Threat = true, Saved = true, Pin = true, Idle = true },
    Threat = { Saved = true, Pin = true, Hit = true, Idle = true }, Saved = {}, Pin = {}, Hit = {}, Idle = {},
}
local function finite(x, path)
    for k, v in x do
        if type(v) == "number" then
            assert(v == v and math.abs(v) < 1e10, path .. "." .. tostring(k) .. " = " .. v)
        end
    end
end
local function within(v, low, high, name)
    assert(v >= low - 1e-6 and v <= high + 1e-6, name .. " = " .. v)
end
local worst = { idle = 0, jump = 0, shots = 0 }
local tally, idleSeed = {}, 0
local function play(seed)
    local roll = seed * 7919 % 2147483646 + 1
    local function rnd()
        roll = roll * 48271 % 2147483647
        return roll / 2147483647
    end
    local function pick(n)
        return math.min(n, math.floor(rnd() * n) + 1)
    end
    local mode, tier, size = (seed - 1) % 8 + 1, pick(3), pick(4)
    local specs = {}
    for i = 1, size do
        specs[i] = { frame = pick(#C.frames), kit = 0 }
        local kit = pick(64) - 1
        if C.costOf(kit) <= C.frames[specs[i].frame].mass then
            specs[i].kit = kit
        end
    end
    local s = B.new(specs, mode, seed, tier)
    local pilots = {}
    for i, m in s.mechs do
        local dual = rnd() < 0.5
        for _, seat in if dual then { "Left", "Right" } else { "Solo" } do
            table.insert(pilots, { id = #pilots + 1, i = i, m = m, seat = seat, spec = pick(4), calm = rnd() })
            B.register(s, #pilots)
        end
        B.lag(s, i, "Solo", rnd() * 0.3)
    end
    -- Half of the squads are kept alive so late waves and all boss phases are reached.
    local tough = rnd() < 0.6
    local crit, last, serial, phase, breaks, branch, convoy = {}, {}, s.serial, 1, 0, "", s.convoy and s.convoy.state
    local ticks = 0
    local acted, plates, ex, ez, est = s.t, 3, s.enemy.x, s.enemy.z, s.enemy.state
    while s.status == "Play" do
        assert(s.t < 1230, "match never ends")
        for _, p in pilots do
            local e, m = s.enemy, p.m
            if tough and m.hp > 0 and m.hp < m.max * 0.35 then
                m.hp = m.max
            end
            if p.seat ~= "Right" then
                local dx, dz = e.x - m.x, e.z - m.z
                local d = math.max(1, math.sqrt(dx * dx + dz * dz))
                if rnd() < 0.05 then
                    local a = rnd() * 6.28
                    p.wx, p.wz = math.cos(a), math.sin(a)
                end
                if rnd() < 0.5 + p.calm * 0.5 then
                    m.dx, m.dz = if d > 28 then dx / d else 0, if d > 28 then dz / d else 0
                else
                    m.dx, m.dz = p.wx or 0, p.wz or 0
                end
            end
            if rnd() < 0.12 then
                local k = if rnd() < 0.5 then (if p.seat == "Left" then "Left" else "Right") else KEYS[pick(#KEYS)]
                B.act(s, p.i, p.id, p.seat, k, p.spec, m.attempt, if rnd() < 0.5 then -1 else 1)
            end
            if rnd() < 0.004 and p.seat ~= "Solo" then
                B.detach(s, p.i, p.id)
            end
        end
        if rnd() < 0.002 then
            B.rail(s)
        end
        local before = s.t
        B.step(s, DT)
        local e, t = s.enemy, s.t
        assert(t > before)
        ticks += 1
        -- A bad number never heals by itself, so every tenth tick is enough to catch it.
        local scan = ticks % 10 == 0
        if scan then
            finite(s, "s")
            finite(e, "enemy")
        end
        within(s.core, 0, 100, "core")
        within(e.hp, 0, e.max, "enemy hp")
        assert(s.breaks >= breaks and #s.shots <= size * 6)
        worst.shots = math.max(worst.shots, #s.shots)
        if s.serial ~= serial then
            serial, phase, acted, plates = s.serial, 1, t, plates + 3
        else
            assert(e.phase >= phase and e.phase <= 3, "phase went back")
            plates += 3 * (e.phase - phase)
            phase = e.phase
            local jump = math.sqrt((e.x - ex) ^ 2 + (e.z - ez) ^ 2)
            if est ~= "Dive" then
                worst.jump = math.max(worst.jump, jump)
                -- By itself a foe covers at most 18 in a tick (a charge across the arena). Each blow
                -- landing on that tick adds its own shove: 23 for a hook, up to 14 for a fist.
                local reach = 18
                for _, m in s.mechs do
                    reach += if m.impact ~= t then 0 elseif m.action == "Pull" then 23 else 14
                end
                assert(jump < reach, "foe teleported " .. jump .. " in " .. est)
            end
        end
        ex, ez, est = e.x, e.z, e.state
        assert(s.breaks <= plates, "more plates broken than grown")
        breaks = s.breaks
        assert(branch == "" or s.branch == branch, "branch changed")
        branch = s.branch
        if s.convoy and s.convoy.state ~= convoy then
            assert(NEXT[convoy][s.convoy.state], convoy .. " -> " .. s.convoy.state)
            convoy = s.convoy.state
        end
        local alive = false
        for i, m in s.mechs do
            if scan then
                finite(m, "mech")
            end
            within(m.hp, 0, m.max, "hp")
            for _, k in { "energy", "heat", "sync", "arm", "leg", "chest" } do
                within(m[k], 0, 100, k)
            end
            within(m.x, -138, 138, "x")
            within(m.z, -147, 147, "z")
            assert(MODES[m.mode], "mode " .. tostring(m.mode))
            assert(m.od <= t + C.tune.overdrive + 1e-6 and m.stun == nil)
            if m.hp <= 0 then
                assert(not m.pending and m.mode == "Normal" and m.window == 0 and m.bufKey == "" and not m.echo, "wreck still acts")
            else
                alive = true
            end
            if m.mode ~= last[i] then
                if m.mode == "Critical" then
                    crit[i] = (crit[i] or 0) + 1
                    assert(crit[i] == 1, "second emergency")
                end
                assert(last[i] ~= "Critical" or m.mode == "Lock" or m.hp <= 0 or s.status ~= "Play" or m.revive > 0, "Critical skipped its Lock")
                last[i] = m.mode
            end
        end
        if not alive or e.hp <= 0 or e.stun > t or e.state == "Wind" or e.state == "Dive" then
            acted = t
        elseif t - acted > worst.idle then
            worst.idle, idleSeed = t - acted, seed
        end
        assert(t - acted < 16, "foe idle for 16 s in " .. e.state .. " / " .. e.plan)
    end
    tally[s.status] = (tally[s.status] or 0) + 1
    assert(s.side.now ~= nil and #s.tip > 0 and s.bonus <= 3 + 2 + 14 + 10)
    for _, m in s.mechs do
        assert(not m.pending and m.ask == "" and m.window == 0 and m.od == 0, "state left after the match")
    end
    return s
end
local failed, start = 0, os.clock()
for seed = FIRST, FIRST + COUNT - 1 do
    local ok, err = pcall(play, seed)
    if not ok then
        failed += 1
        if failed <= 5 then
            print("FAIL seed " .. seed .. " mode " .. (seed - 1) % 8 + 1 .. "  " .. tostring(err))
        end
    end
end
print(string.format("     %d tran, thang %d, thua %d, hong %d  •  quai cho lau nhat %.1f giay (seed %d), nhay xa nhat %.1f, ten lua bay %d  •  %.0f giay may",
    COUNT, tally.Win or 0, tally.Loss or 0, failed, worst.idle, idleSeed, worst.jump, worst.shots, os.clock() - start))
assert(failed == 0, failed .. " matches broke a rule")
print("PASS " .. COUNT .. " random matches keep every rule")
