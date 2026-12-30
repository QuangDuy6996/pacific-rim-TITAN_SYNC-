--!strict
-- Foe decisions only: who to face, where to walk, when to hop away and which blow to
-- telegraph. Damage stays in Battle. Numbers live in Config.tune.ai, C.foes and C.attacks.
return function(C: any)
    local E: any = {}
    local A = C.tune.ai
    -- Only swings slow enough to be seen can be hopped; Pin lands before a foe reacts.
    local SEEN: { [string]: boolean } = { Left = true, Right = true, Finish = true }

    local function dist(a: any, b: any): number
        return math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2)
    end
    local function unit(x: number, z: number): (number, number)
        local d = math.max(0.001, math.sqrt(x * x + z * z))
        return x / d, z / d
    end
    local function move(e: any, x: number, z: number)
        e.x = math.clamp(e.x + x, -138, 138)
        e.z = math.clamp(e.z + z, -147, 147)
    end

    -- The first foe teaches guarding and the practice room drills it, so both stay predictable.
    local function drill(s: any): boolean
        return s.mode == 9 and s.course ~= 5 or s.serial == 1
    end

    -- What a move is done with. A limb that is gone cannot strike.
    local NEEDS = { Tail = "Tail", Lash = "Tail" } :: { [string]: string }
    local function gone(e: any, limb: string): boolean
        return e.lost ~= nil and e.lost ~= "" and string.find(e.lost, limb, 1, true) ~= nil
    end
    E.gone = gone
    -- The moves of its kind; a foe that lost its tail learns to use its jaws instead.
    local function repertoire(e: any, f: any): { string }
        if not f.spare or not gone(e, "Tail") then
            return f.moves
        end
        local out = {}
        for _, name in ipairs(f.moves :: { string }) do
            if NEEDS[name] ~= "Tail" then table.insert(out, name) end
        end
        table.insert(out, f.spare)
        return out
    end
    function E.way(_s: any, e: any, a: any): (number, number) -- Battle knows the houses and puts its own here
        return unit(a.x - e.x, a.z - e.z)
    end
    function E.init(s: any, e: any)
        e.target = 0
        e.tired = table.create(#s.mechs, 0)
        e.think = 0
        e.plan = "Approach"
        e.planUntil = 0
        e.side = if s.serial % 2 == 0 then 1 else -1
        e.repeats = 0
        e.habit = 0
        e.evadeAt = 0
        e.hopUntil = 0
        e.hx, e.hz = 0, 0
        e.far = 0
        e.retreated = false
        e.shockAt = 0
        e.punishAt = 0
        e.lastAttack = s.t
        e.skidUntil = 0
        e.fled = false
        e.cover, e.coverAt, e.coverUntil, e.bareHits, e.barePart = 0, 0, 0, 0, 0
        e.parried, e.feintAt = 0, 0
        e.flankAt = 0
    end
    -- The flooded edges of the bay: Battle slows the pilots there.
    function E.wet(s: any, a: any): boolean
        return (s.flood or s.branch == "Rail") and math.abs(a.x) > 70
    end
    -- How well a move suits what stands before it, 1 being neither well nor badly.
    local function suits(s: any, e: any, a: any, name: string, d: number): number
        local spec, w = C.attacks[name], 1
        if name == "Rush" then
            w = (if d > A.room then A.likes else A.dislikes) * (if E.wet(s, e) then A.dislikes else 1)
        elseif d <= A.room and name ~= "Tail" then
            w = A.likes
        end
        if (a.knee ~= "" or a.leg < 25) and not spec.self then w *= A.likes end -- it hardly walks: a blow aimed at a place finds it there
        if name == "Tail" then -- somebody else stands behind it
            local x, z = unit(a.x - e.x, a.z - e.z)
            for _, m in ipairs(s.mechs :: { any }) do
                if m ~= a and m.hp > 0 and dist(m, e) < spec.radius and (m.x - e.x) * x + (m.z - e.z) * z < 0 then return w * A.likes end
            end
        end
        return w
    end
    -- The side on which a machine is hurt: 1 its right, -1 its left, 0 none.
    local function sore(a: any): number
        local side = if a.lost ~= "" then string.sub(a.lost, -1) else a.knee
        return if side == "R" then 1 elseif side == "L" then -1 else 0
    end
    -- A house comes down beside it: it leaps clear and needs a moment. A blow on its way is not broken off.
    function E.quake(s: any, e: any, x: number, z: number)
        if drill(s) or (e.state ~= "Chase" and e.state ~= "Recover") or e.stun > s.t or dist(e, { x = x, z = z }) > A.quake then return end
        local ux, uz = unit(e.x - x, e.z - z)
        local speed = A.hop / A.hopTime * (if e.limp > s.t then 0.52 else 1)
        e.hx, e.hz, e.hopUntil = ux * speed, uz * speed, s.t + A.hopTime
        e.ready = math.max(e.ready, e.hopUntil + A.quakeRest)
    end
    -- A blow has gone into part i where no armour is left. After a few of them the foe turns that side away for a moment.
    function E.stung(s: any, e: any, i: number)
        if drill(s) or e.kind == 3 and e.phase == 3 then return end
        e.bareHits = if e.barePart == i then e.bareHits + 1 else 1
        e.barePart = i
        if e.bareHits >= A.coverHits and s.t >= e.coverAt and e.stun <= s.t then
            e.cover, e.coverUntil, e.coverAt, e.bareHits = i, s.t + A.coverTime, s.t + A.coverRest, 0
        end
    end
    -- A punch went into the air within its reach: it makes up its mind sooner. The wind-up keeps its full length, so a guard is still in time.
    function E.missed(s: any, e: any, m: any)
        local t = s.t
        if s.drill or drill(s) or s.tier < 2 or e.state ~= "Chase" or e.stun > t or t < e.punishAt or s.mechs[e.target] ~= m or dist(e, m) > C.foes[e.kind].reach then return end
        e.punishAt = t + A.punishRest
        e.ready = math.min(e.ready, t + A.react)
    end
    function E.covers(s: any, e: any, i: number): boolean
        return e.cover == i and e.coverUntil > s.t and e.stun <= s.t
    end
    -- It was parried again and again: now and then it breaks a blow off halfway. The next one has its whole wind-up, so nothing ever lands unseen.
    function E.feints(s: any, e: any): boolean
        if e.feintAt > 0 and s.t >= e.feintAt and e.state == "Wind" then
            e.feintAt, e.parried = 0, 0
            e.state = "Chase"
            e.ready = s.t + 0.3
            e.repeats = 0
            e.unblockable = false
            return true
        end
        return false
    end

    -- Re-scored a few times a second: threat drawn by damage, distance and wounded chassis.
    function E.target(s: any, e: any): any
        local t = s.t
        local current = s.mechs[e.target]
        if current and current.hp > 0 and t < e.think then
            return current
        end
        e.think = t + A.retarget
        local best: any, at, score = nil, 0, -math.huge
        for i, m in ipairs(s.mechs :: { any }) do
            if m.hp > 0 then
                local v = m.threat * A.threat
                    - dist(e, m)
                    + (if m.hp < m.max * 0.35 then A.weak else 0)
                    + (if i == e.target then A.sticky else 0)
                    - (e.tired[i] or 0) * A.tire
                if v > score then
                    best, at, score = m, i, v
                end
            end
        end
        e.target = at
        return best
    end

    -- A foe reads a wind-up only after it has been visible for A.react seconds.
    local function evade(s: any, e: any, rng: (any) -> number)
        local t = s.t
        if drill(s) or t < e.evadeAt or e.state ~= "Chase" then
            return
        end
        for _, m in ipairs(s.mechs :: { any }) do
            if m.pending and SEEN[m.action] and m.read ~= m.start and t - m.start >= A.react and dist(e, m) < 40 then
                m.read = m.start
                local sore = gone(e, "Arm") or gone(e, "Tail") or e.hp < e.max * A.hurtHp
                local chance = C.foes[e.kind].evade + math.min(e.habit, A.habitCap) * A.adapt + (if sore and s.tier > 1 then A.hurtEvade else 0)
                e.habit += 1
                if rng(s) < chance then
                    local ax, az = unit(e.x - m.x, e.z - m.z)
                    -- Turn the hop inward when the preferred side runs into the arena wall.
                    if math.abs(e.x - az * e.side * A.hop) > 138 or math.abs(e.z + ax * e.side * A.hop) > 147 then
                        e.side = -e.side
                    end
                    local hx, hz = unit(ax * 0.8 - az * e.side * 0.6, az * 0.8 + ax * e.side * 0.6)
                    local speed = A.hop / A.hopTime * (if e.limp > t then 0.52 else 1)
                    e.hx, e.hz = hx * speed, hz * speed
                    e.hopUntil = t + A.hopTime
                    e.evadeAt = t + A.evadeCd
                    if sore and s.tier > 1 then e.ready = math.min(e.ready, e.hopUntil + A.riposte) end -- hurt, it answers from the hop instead of circling
                    return
                end
            end
        end
    end

    -- Picks a blow that can plausibly connect, avoiding the same one over and over.
    function E.choose(s: any, e: any, d: number, rng: (any) -> number, a: any?): string?
        local t = s.t
        local f = C.foes[e.kind]
        local near = d <= f.reach or (e.kind == 3 and e.phase >= 2)
        if not near then
            -- Kited for too long: commit to the gap closer from any range.
            return if t - e.lastAttack > A.stuckReset then f.moves[1] else nil
        end
        if s.drill then
            return s.drill.attack
        end
        if e.blocks >= 2 and t >= e.shockAt and d <= C.attacks.Shock.radius + 24 then
            return "Shock"
        end
        if e.kind == 3 and e.phase >= 2 and e.turn % 2 == 1 then
            return "Dive"
        end
        if drill(s) then
            return f.moves[1]
        end
        local names: { string }, weights: { number }, total = {}, {}, 0
        for _, name in ipairs(repertoire(e, f)) do
            local spec = C.attacks[name]
            local usable = (not spec.self or d <= spec.radius + 4) and (name ~= "Tail" or e.tail <= t) and not (NEEDS[name] and gone(e, NEEDS[name]))
            if usable then
                local w = if a then suits(s, e, a, name, d) else 1
                if gone(e, "Arm") and (name == "Rush" or name == "Slam") then w = A.stumpRush end
                if name == e.attack then
                    w = if e.repeats >= A.repeatCap then 0 else w * A.repeatPenalty
                end
                table.insert(names, name)
                table.insert(weights, w)
                total += w
            end
        end
        if total <= 0 then
            return names[1] or repertoire(e, f)[1]
        end
        local pick = rng(s) * total
        for i, name in ipairs(names) do
            pick -= weights[i]
            if pick <= 0 and weights[i] > 0 then
                return name
            end
        end
        return names[#names]
    end

    -- Commits to a wind-up. The telegraph the client draws comes from these fields.
    function E.wind(s: any, e: any, name: string, a: any)
        local t = s.t
        local spec = C.attacks[name]
        e.repeats = if name == e.attack then e.repeats + 1 else 1
        e.attack = name
        for i, v in ipairs(e.tired :: { number }) do
            e.tired[i] = v * A.tireKeep + (if i == e.target then 1 else 0)
        end
        e.turn += 1
        e.lastAttack = t
        e.far = 0
        if name == "Shock" then
            e.blocks = 0
            e.shockAt = t + A.shockCd
        end
        e.unblockable = spec.unblockable == true
        e.ax, e.az = e.x, e.z
        e.tx = if spec.self then e.x else a.x
        e.tz = if spec.self then e.z else a.z
        e.radius = spec.radius
        local quick = if s.mode == 9 then s.level else s.tier -- in the practice room the pilot chooses, and the first level is slower than any fight
        e.duration = if s.mode == 9 and quick == 1 then 2 else math.max(math.min(spec.wind, C.windFloor), spec.wind * C.tiers[quick].wind)
        e.untilAt = t + e.duration
        e.state = if name == "Dive" then "Dive" else "Wind"
        e.feintAt = if e.parried >= A.feintAfter and s.tier > 1 and e.state == "Wind" and not s.drill and name ~= "Crush" and name ~= "Shock" and e.turn % 5 < 5 * A.feintChance then t + e.duration * A.feintAt else 0
    end

    -- Movement for the Chase and Recover states. Returns a move name once one should start.
    function E.drive(s: any, e: any, dt: number, rng: (any) -> number): (string?, any)
        local t = s.t
        local f = C.foes[e.kind]
        local a = E.target(s, e)
        if not a then
            return nil, nil
        end
        e.habit = math.max(0, e.habit - A.habitDecay * dt)
        if t < e.skidUntil then
            -- Sliding past a missed charge: no steering, no new attack.
            if t >= e.untilAt then
                e.state = "Chase"
            end
            return nil, a
        end
        if t < e.hopUntil then
            move(e, e.hx * dt, e.hz * dt)
            return nil, a
        end
        evade(s, e, rng)
        local d = dist(e, a)
        local orbit = f.orbit + (if gone(e, "Arm") then A.stumpOrbit else 0)
        local x, z = unit(a.x - e.x, a.z - e.z)
        e.yaw = math.atan2(x, -z)
        local speed = f.speed * (if e.limp > t then 0.52 else 1) * (if gone(e, "Arm") then C.tune.body.stump else 1) * (if not E.wet(s, e) then 1 elseif e.kind == 1 then A.wade else A.swim)
        local hurt = if drill(s) or t < e.flankAt then 0 else sore(a)
        if hurt ~= 0 then -- it circles to the side that cannot hit back
            e.flankAt = t + A.flank
            e.side = if (-z * math.cos(a.yaw) + x * math.sin(a.yaw)) * hurt < 0 then -1 else 1
        end
        local function walk(dx: number, dz: number, mult: number)
            -- A wall turns the blocked part of the step into a slide; only a corner flips sides.
            local bx = math.abs(e.x) >= 137 and e.x * dx > 0
            local bz = math.abs(e.z) >= 146 and e.z * dz > 0
            if bx and bz then
                e.side = -e.side
                dx, dz = -dx, -dz
            elseif bx then
                dx, dz = 0, if dz < 0 then -1 else 1
            elseif bz then
                dx, dz = if dx < 0 then -1 else 1, 0
            end
            local step = speed * mult * dt
            move(e, dx * step, dz * step)
            e.step += math.sqrt(dx * dx + dz * dz) * step / 6
        end
        if e.state == "Recover" then
            -- Circle at its preferred range: open to punishment, but not standing still.
            local radial = math.clamp((d - orbit) / 10, -1, 1)
            walk(x * radial - z * e.side * A.strafe, z * radial + x * e.side * A.strafe, 0.8)
            if t >= e.untilAt then
                e.state = "Chase"
            end
            return nil, a
        end
        -- Night Harbour convoy: Battle owns the states, this only steers.
        local c = s.convoy
        if c and c.x and (c.state == "Come" or c.state == "Threat") then
            if c.state == "Threat" and t >= e.ready and d <= f.reach then
                local name = E.choose(s, e, d, rng)
                if name then
                    return name, a
                end
            end
            -- Runs to the road and ignores pilots, then stands its ground so shoves add up.
            local gap = dist(e, c)
            if gap > 6 and (c.state == "Come" or gap > 45) then
                local gx, gz = unit(c.x - e.x, c.z - e.z)
                walk(gx, gz, 1.25)
            end
            return nil, a
        end
        local again = e.retreated and not e.fled and e.lost ~= "" and e.hp <= e.max * A.fleeHp
        if (not e.retreated or again) and e.kind ~= 3 and not drill(s) and e.hp <= e.max * A.retreatHp then
            e.fled = again or e.fled
            e.retreated = true
            e.plan = "Retreat"
            e.planUntil = t + A.retreatTime
        end
        if e.plan == "Retreat" then
            if t >= e.planUntil or d >= A.retreatRange then
                e.plan = "Approach"
                e.ready = math.max(e.ready, t + 0.4)
            else
                -- Back off sideways; never drift toward the harbour core at the south end.
                local bx, bz = -x - z * e.side * A.strafe, -z + x * e.side * A.strafe
                walk(bx, if e.z > 70 then math.min(0, bz) else bz, 1)
                return nil, a
            end
        end
        if t >= e.ready then
            local name = E.choose(s, e, d, rng, a)
            if name then
                return name, a
            end
        end
        if d > f.reach then
            e.far += dt
        else
            e.far = 0
        end
        if d > 24 and (d > orbit or t < e.ready) then
            x, z = E.way(s, e, a) -- round a house, not into it
            walk(x, z, if e.far > A.patience then A.slip else 1)
        elseif d > 24 then
            walk(-z * e.side, x * e.side, A.strafe)
        end
        return nil, a
    end

    return E
end
