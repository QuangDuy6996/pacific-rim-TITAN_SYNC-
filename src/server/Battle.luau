--!strict
-- Deterministic simulation. Coordinates are X,Z in studs, angles use forward = -Z.
return function(C: any, R: any, Enemy: any, Boss: any, Impact: any, Blocks: any)
    local B: any = {}
    local I: any = Impact(C) -- shared/Impact: contacts and balance
    B.impact = I
    local AI = Enemy(C)
    local X = Boss(C)
    local T = C.tune
    local FT = T.fight
    local BODY = T.body
    local PUNCH: { [string]: boolean } = { Left = true, Right = true }
    local BUFFERED: { [string]: boolean } =
        { Left = true, Right = true, Pin = true, Pull = true, Gun = true, Finish = true, Dash = true }
    -- Park-Miller generator stored in the match so a seed replays the same fight.
    local function rng(s: any): number
        s.rng = s.rng * 48271 % 2147483647
        return s.rng / 2147483647
    end
    B.rng = rng
    local function dist(a: any, b: any): number
        return math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2)
    end
    -- Fixed places, kept as tables once instead of one per chassis per tick.
    local PUMP, STATION, CORE = { x = -87, z = 95 }, { x = 80, z = -85 }, { x = 0, z = 144 }
    local function toCart(s: any, a: any): number
        return math.sqrt((a.x - s.cart) ^ 2 + (a.z - 90) ^ 2)
    end
    local function unit(x: number, z: number)
        local d = math.max(0.001, math.sqrt(x * x + z * z))
        return x / d, z / d
    end
    local function move(a: any, x: number, z: number)
        a.x = math.clamp(a.x + x, -138, 138)
        a.z = math.clamp(a.z + z, -147, 147)
    end
    -- Strikes move a foe through here. One about to charge has its feet planted: it gives less
    -- ground, but the charge starts from where it was shoved to instead of snapping back. Never into a wall, even while it slides.
    local function shift(s: any, e: any, x: number, z: number)
        local rush = e.state == "Wind" and e.attack == "Rush"
        if rush then x, z = x * FT.planted, z * FT.planted end
        local free = Blocks.sweep(s.town, e.x, e.z, x, z, BODY.foeWide[e.kind])
        local ox, oz = e.x, e.z
        move(e, x * free, z * free)
        if rush then
            e.ax += e.x - ox
            e.az += e.z - oz
        end
    end
    local function note(s: any, msg: string)
        s.notice = msg
        s.expiry = s.t + 2.6
    end
    local function spawn(s: any)
        local k = if s.drill then s.drill.kind elseif s.wave == 5 then 3 elseif s.wave == 2 or (s.wave == 4 and s.remaining == 1) then 2 else 1
        local f = C.foes[k]
        local hp = math.floor(
            f.hp
                * (1 + 0.66 * (#s.mechs - 1))
                * (
                    if s.mode == 9
                        then 0.65
                        elseif s.mode == 2 then 1.32
                        elseif s.serial == 0 then 1
                        else T.hpScale
                )
                * C.tiers[s.tier].hp
        )
        s.serial += 1
        s.enemy = {
            x = 0,
            z = if s.serial == 1 then -48 else -111,
            yaw = math.pi,
            hp = hp,
            max = hp,
            kind = k,
            phase = 1,
            state = "Chase",
            ready = s.t + 2,
            untilAt = 0,
            stun = 0,
            immune = 0,
            attack = "",
            ax = 0,
            az = 0,
            tx = 0,
            tz = 0,
            plates = { 130, 110, 105 },
            opened = 0,
            limp = 0,
            tail = 0,
            hit = 0,
            turn = 0,
            blocks = 0,
            air = 0,
            step = 0,
            slow = 0,
            poise = 0,
            poiseMax = f.poise,
            poiseAt = 0,
            unblockable = false,
            blow = "",
            grip = "", -- one line about whom it holds: Impact.holdText
            grabs = 0,
            fell = -9,
            lost = "", -- "Tail", "ArmL", "ArmR", several with a space between
            lostAt = -9,
            worn = {},
        }
        AI.init(s, s.enemy)
        X.init(s.enemy)
        s.hazard = nil
        s.respawn = 0
        s.add = nil
    end
    -- Night Harbour, about 45 s in: a foe leaves the pilots and blocks the evacuation road once.
    -- Pilots may shove it clear of the convoy (repair and energy) or into a pylon (damage and stun).
    -- s.convoy.state: Wait, Come, Threat, then exactly one of Saved, Pin, Hit, Idle. Never ends a match.
    local CONVOY = { from = 4, to = 60, come = 9, hold = 12, radius = 34, ahead = 18, lane = 86, hp = 45, energy = 25, stall = 6 }
    local function raiding(s: any): boolean
        local c = s.convoy
        return c ~= nil and (c.state == "Come" or c.state == "Threat")
    end
    local function convoyEnd(s: any, state: string, msg: string)
        s.convoy.state = state
        s.convoy.untilAt = s.t
        if state == "Saved" then
            for _, m in ipairs(s.mechs :: { any }) do
                if m.hp > 0 then
                    m.hp = math.min(m.max, m.hp + CONVOY.hp)
                    m.energy = math.min(100, m.energy + CONVOY.energy)
                end
            end
        elseif state == "Hit" then
            s.convoy.stall = s.t + CONVOY.stall
        end
        if msg ~= "" then
            note(s, msg)
        end
    end
    -- Time ran out with the road clear. Counts as a rescue only if a pilot shoved the foe.
    local function convoyPass(s: any)
        if s.convoy.shoved then
            convoyEnd(s, "Saved", "ĐOÀN XE AN TOÀN  /  +45 HP • +25 pin")
        else
            convoyEnd(s, "Idle", "Đoàn xe đã qua")
        end
    end
    local function convoyStep(s: any)
        local c, e, t = s.convoy, s.enemy, s.t
        if not c then
            return
        end
        if c.state == "Wait" then
            if s.cart > CONVOY.to or s.wave > 2 then
                c.state = "Idle"
            elseif s.cart >= CONVOY.from and e.hp > 0 and e.state == "Chase" and s.crisis <= t then
                c.state = "Come"
                c.untilAt = t + CONVOY.come
                c.serial = s.serial
                note(s, "QUÁI NHẮM ĐOÀN XE  /  Đuổi theo tới đường xe")
            end
        elseif raiding(s) then
            -- The road point moves with the convoy, so the foe always stands just ahead of it.
            c.x, c.z = math.min(110, s.cart + CONVOY.ahead), CONVOY.lane
            if e.hp <= 0 or c.serial ~= s.serial then
                convoyEnd(s, "Saved", "ĐOÀN XE AN TOÀN  /  +45 HP • +25 pin")
            elseif c.state == "Come" then
                if dist(e, c) <= 8 then
                    c.state = "Threat"
                    c.untilAt = t + CONVOY.hold
                    note(s, "ĐOÀN XE BỊ CHẶN  /  Đấm đẩy ra xa hoặc dồn vào trụ neo")
                elseif t >= c.untilAt then
                    convoyPass(s)
                end
            elseif t >= c.untilAt then
                if toCart(s, e) <= CONVOY.radius then
                    convoyEnd(s, "Hit", "ĐOÀN XE TRÚNG ĐÒN  /  Trận vẫn tiếp tục")
                else
                    convoyPass(s)
                end
            end
        end
    end
    function B.new(specs: any, mode: number, seed: number, tier: number?, place: string?): any
        local mission = C.missions[mode]
        local map = if place and table.find(C.maps, place) then place else C.map[mode] or "Shanghai"
        local level = if mode == 9 then 1 else math.clamp(tier or 1, 1, #C.tiers)
        local s: any = {
            t = 0,
            mode = mode,
            map = map, -- where it is fought: one of C.maps
            tier = level,
            side = { now = 0, ok = false },
            failed = 0,
            leaks = 0,
            downs = 0,
            flood = mission.flood == true,
            shots = {},
            convoy = if mode == 1 then { state = "Wait", untilAt = 0, stall = 0 } else nil,
            seed = seed,
            mechs = {},
            wave = 1,
            remaining = T.stages[1],
            serial = 0,
            score = 0,
            core = 100,
            votes = {},
            branch = "",
            voting = 0,
            respawn = 0,
            loss = 0,
            status = "Play",
            notice = "",
            expiry = 0,
            fx = 0,
            rail = false,
            cart = -86,
            saved = 0,
            breaks = 0,
            leak = 0,
            blackout = mission.dark or 0,
            rescue = { x = -85, z = 12 },
            slow = false,
            course = if mode == 9 then 1 else 0, -- the practice room: 1 parry, 2 counter, 3 grapple, 4 weapons, 5 a free fight
            level = 1, -- how quick the foe is there, 1 to 3
            done = 0, -- how often what is trained went well
            last = 0, -- harm of the last blow
            stats = {},
            blows = 0,
            cuts = 0,
            town = Blocks.new(map), -- what stands solid, the bodies in flight; stays on the server
            city = "", -- the houses that are no longer whole: Blocks.read
            clash = "", -- throws, walls and falls of the last seconds, each with its own number: Blocks.heard
            holds = 0, -- grabs so far
            freed = 0, -- and how many of them the pilots ended
            nextCrisis = 70,
            crisis = 0,
            bonus = 0,
            tip = "",
            pins = table.clone(mission.pins),
            rng = seed % 2147483646 + 1,
        }
        for i, p in ipairs(specs) do
            local f = C.frames[p.frame]
            local m: any = {
                frame = p.frame,
                tint = p.tint or 0,
                kit = p.kit,
                hp = f.hp,
                max = f.hp,
                energy = 100,
                heat = 0,
                sync = 0,
                mode = "Normal",
                x = (i - (#specs + 1) / 2) * 32,
                z = 47,
                vx = 0,
                vz = 0,
                dx = 0,
                dz = 0,
                yaw = 0,
                step = 0,
                walk = 0,
                od = 0,
                aim = 0,
                used = false,
                untilAt = 0,
                ask = "",
                deadline = 0,
                window = 0,
                retry = 0,
                driveWait = 0,
                nextCool = 0,
                nextEnergy = 0,
                arm = 100,
                leg = 100,
                chest = 100,
                guard = 0,
                parry = 0,
                ready = 0,
                shieldReady = 0,
                dash = 0,
                target = 1,
                action = "",
                hit = 0,
                when = 0,
                pending = false,
                cd = 0,
                counter = 0,
                pinned = 0,
                shove = 0,
                impact = 0,
                revive = 0,
                aid = 0,
                skill = 0,
                pulse = 0,
                boost = 0,
                mark = 0,
                commit = 0,
                chain = 0,
                countered = false,
                chainKey = "",
                chainAt = 0,
                bufKey = "",
                bufBy = 0,
                bufUntil = 0,
                bufGuard = 0,
                bufGuardBy = 0,
                reel = 0,
                threat = 0,
                brace = 0,
                dodgeAt = 0,
                feints = 0,
                toss = "", -- how it will throw what it holds: Throw, Over, Ram, Shove, Topple
                tossX = 0,
                tossZ = 0,
                form = "", -- the motion this punch became by where the two stand (Impact.form); "" = the machine's own chain
                wrench = 0, -- when what it holds tears itself loose
                load = 0,
                lagLeft = 0,
                lagRight = 0,
                comp = 0,
            }
            table.insert(s.mechs, m)
        end
        spawn(s)
        for _, m in ipairs(s.mechs :: { any }) do
            I.new(m)
        end
        note(s, "Q  /  Đỡ cú húc khi vòng đỏ khép lại")
        return s
    end
    -- Turns a practice match into a slowed rehearsal of one blow that got through before.
    function B.drill(s: any, missed: any)
        if s.mode ~= 9 or not missed or not C.attacks[missed.attack] or not C.foes[missed.kind] then
            return
        end
        s.drill = { attack = missed.attack, kind = missed.kind }
        s.clean = 0
        s.slow = true
        spawn(s)
        note(s, "TẬP LẠI  /  " .. missed.attack .. " • Đỡ sạch 2 lần để về tốc độ chuẩn")
    end
    local COURSE = {
        "PHẢN ĐÒN  /  Đỡ khi vòng đỏ khép", "ĐÁNH TRẢ  /  Đỡ sạch rồi đánh ngay", "VẬT LỘN  /  Q ôm, giữ hướng rồi F quật",
        "THỬ VŨ KHÍ  /  Đối thủ đứng yên, pin và nhiệt không hao", "ĐẤU TỰ DO  /  Đối thủ dùng mọi đòn",
    }
    local function idle(s: any): boolean -- a foe to be thrown or shot at does not strike
        return s.mode == 9 and (s.course == 3 or s.course == 4)
    end
    -- What was trained went well once more. Practice pays nothing (Host).
    local function learned(s: any, course: number)
        if s.mode == 9 and s.course == course then
            s.done += 1
            note(s, "ĐÚNG RỒI  /  Lần thứ " .. s.done)
        end
    end
    -- Bonus ceiling in Credits for this mission and difficulty.
    function B.cap(s: any): number
        return math.floor(C.missions[s.mode].cap * C.tiers[s.tier].cap)
    end
    function B.register(s: any, id: number)
        if not s.stats[id] then
            s.stats[id] = { damage = 0, block = 0, aid = 0, combo = 0, breaks = 0, active = 0, dodge = 0, parry = 0 }
        end
    end
    -- Host reports the measured delay of whoever holds each half of the controls.
    function B.lag(s: any, i: number, seat: string, seconds: number)
        local m = s.mechs[i]
        local n = if seconds == seconds then math.clamp(seconds, 0, T.lag.max) else 0
        if seat ~= "Right" then
            m.lagLeft = n
        end
        if seat ~= "Left" then
            m.lagRight = n
        end
    end
    -- Progress of the mission's optional goal. Failing it never ends the match.
    function B.side(s: any)
        local goal = C.missions[s.mode]
        if not goal.side then
            return
        end
        local now = if goal.side == "time" then s.t else s[goal.side]
        s.side.now = now
        s.side.ok = if goal.atMost then now <= goal.need else now >= goal.need
    end
    local function finish(s: any, result: string, reason: string)
        s.status = result
        s.tip = reason
        B.side(s)
        if result == "Win" and s.side.ok then
            s.bonus += 2
        end
        for _, m in ipairs(s.mechs :: { any }) do
            R.stop(m)
            m.pending = false
        end
    end
    -- Returns true when the control effect applied. Bosses resist longer after each one.
    local function stun(e: any, t: number, d: number, force: boolean?): boolean
        if X.locked(e) or (e.immune > t and not force) then
            return false
        end
        e.stun = math.max(e.stun, t + d)
        e.immune = e.stun + (if e.kind == 3 then FT.bossImmune else 3)
        e.state = "Stun"
        e.plan = "Approach"
        e.unblockable = false
        e.ready = e.stun + 0.8
        return true
    end
    B.stun = stun
    -- Stagger meter. A full bar interrupts any wind-up, so aggression is a defence too.
    local function poise(s: any, e: any, amount: number)
        local t = s.t
        if amount <= 0 or e.hp <= 0 or not e.poiseMax or e.stun > t or X.locked(e) then
            return
        end
        if e.immune > t then
            amount *= 0.5
        end
        e.poise += amount
        e.poiseAt = t
        if e.poise < e.poiseMax then
            return
        end
        e.poise = 0
        local sac = e.kind == 2 and e.state == "Wind" and e.attack == "Acid"
        stun(e, t, if e.kind == 3 then FT.bossStagger else FT.stagger, true)
        e.fell = t -- its feet are gone: the clients show a fall, not a flinch
        if e.kind == 3 then
            e.opened = math.max(e.opened, t + 3)
            note(s, "LEVIATHAN LOẠNG CHOẠNG  /  Lõi lộ")
        elseif sac then
            e.hp = math.max(1, e.hp - FT.sac)
            note(s, "VỠ TÚI ĐỘC  /  +" .. FT.sac)
        else
            note(s, "MẤT THĂNG BẰNG  /  Dồn đòn")
        end
    end
    B.poise = poise
    local PYLONS = { { -62, -55 }, { 62, -55 }, { -62, 55 }, { 62, 55 } }
    -- A pylon that still stands is something to walk round, not through. Whoever was thrown into it is pressed out, not moved in one step.
    local function around(s: any, a: any, dt: number)
        for j, p in ipairs(PYLONS) do
            if s.pins[j] then
                local x, z = a.x - p[1], a.z - p[2]
                local far = math.sqrt(x * x + z * z)
                if far < T.ai.pylon then
                    local out = math.min(T.ai.pylon - far, 60 * dt)
                    if far < 0.05 then x, z, far = 1, 0, 1 end
                    move(a, x / far * out, z / far * out)
                end
            end
        end
    end
    -- ---- bodies against walls ---------------------------------------------------------------------------------------------------------------
    local function wide(a: any): number
        return if a.frame then BODY.wide else BODY.foeWide[a.kind]
    end
    local function name(s: any, a: any): string
        return if a.frame then "M" .. (table.find(s.mechs, a) or 1) else "E"
    end
    local function tell(s: any, kind: string, a: any, by: any?, v: any?)
        local e = v or {}
        e.type, e.who, e.by = kind, name(s, a), if by then name(s, by) else name(s, a)
        e.x, e.z = e.x or a.x, e.z or a.z
        s.clash = Blocks.tell(s.town, e, s.t)
    end
    -- One body meets one wall. vn: its speed square to it. Returns the share of the speed that goes on through, and the work done.
    local function crash(s: any, a: any, by: any?, hit: any, vx: number, vz: number, more: number): (number, number)
        local vn = math.max(0, -(vx * hit.nx + vz * hit.nz))
        local work = (if a.frame then (C.frames[a.frame].mass or 10) / 10 else I.load(a.kind)) * (vn / BODY.throwUnit) ^ 2 * more
        local result, left, bay = Blocks.strike(hit, work, wide(a))
        tell(s, if result == "LIGHT" then "BodyCollision" elseif result == "CRACK" then "WallImpact" elseif result == "BREACH" then "FacadeBreach" else "StructuralImpact", a, by, {
            x = a.x - hit.nx * wide(a), z = a.z - hit.nz * wide(a), nx = hit.nx, nz = hit.nz, vx = vx, vz = vz, work = work, house = hit.block.id, bay = bay, state = tostring(hit.block.state),
        })
        s.city = Blocks.text(s.town)
        if result == "COLLAPSE" then AI.quake(s, s.enemy, hit.block.x, hit.block.z) end
        return left, if result == "LIGHT" then 0 else work
    end
    local function flight(s: any, a: any): any?
        for _, f in ipairs(s.town.flights) do
            if f.body == a then return f end
        end
        return nil
    end
    B.flight = flight
    -- Whoever walks stays outside of walls.
    local function solid(s: any, a: any)
        local x, z = Blocks.clear(s.town, a.x, a.z, wide(a))
        if x ~= a.x or z ~= a.z then move(a, x - a.x, z - a.z) end
    end
    local PAST = setmetatable({}, { __mode = "k" }) :: any -- the side of a pylon a foe has chosen: without it two ways of the same length take turns and it stands
    function AI.way(s: any, e: any, a: any): (number, number)
        local x, z = unit(Blocks.way(s.town, e.x, e.z, a.x, a.z, wide(e)))
        local r = T.ai.pylon
        for j, p in ipairs(PYLONS) do
            local px, pz = p[1] - e.x, p[2] - e.z
            local ahead = px * x + pz * z
            if s.pins[j] and ahead > 0 and ahead < r + 6 and math.abs(pz * x - px * z) < r then -- a mooring pylon in the way: past it on the side with room
                local best, bx, bz, side = math.huge, x, z, 0
                for k = -1, 1, 2 do
                    local gx, gz = px - z * k * (r + 1), pz + x * k * (r + 1)
                    local _, wall = Blocks.sweep(s.town, e.x, e.z, gx, gz, wide(e))
                    local long = math.sqrt(gx * gx + gz * gz) + (if wall then 400 else 0) - (if PAST[e] == j * k then 12 else 0)
                    if long < best then best, bx, bz, side = long, gx, gz, j * k end
                end
                PAST[e] = side
                return unit(bx, bz)
            end
        end
        return x, z
    end
    -- A blow drives a machine back, up to the first wall: in the tick it is thrown the walls are not looked at again.
    local function push(s: any, m: any, e: any, n: number)
        local x, z = unit(m.x - e.x, m.z - e.z)
        local free = Blocks.sweep(s.town, m.x, m.z, x * n, z * n, wide(m))
        move(m, x * n * free, z * n * free)
    end
    -- Practice drill: two clean answers in a row bring the replayed blow up to full speed.
    local function answered(s: any, clean: boolean)
        if not s.drill then
            return
        end
        s.clean = if clean then s.clean + 1 else 0
        if s.clean >= 2 and s.slow then
            s.slow = false
            note(s, "TỐC ĐỘ CHUẨN  /  Đỡ lại đòn " .. s.drill.attack)
        end
    end
    -- Bastion: every heavy blow taken on the shield readies one more missile.
    local function loadMissile(s: any, m: any, tell: boolean)
        local arms = C.arms[m.frame]
        if arms and arms.missiles and m.load < arms.load then
            m.load += 1
            if tell then
                note(s, "NẠP TÊN LỬA  /  " .. m.load .. " • " .. arms.load)
            end
        end
    end
    -- Where a foe's blow met a mech. Told to every client as one line of text, m.blow.
    -- how: the end of a hold, which is no attack of its own.
    local ENDS = { Clamp = "Shoulder", BiteArm = "Forearm", TailWrap = "Pelvis" } :: { [string]: string }
    local function met(s: any, m: any, e: any, group: string, result: string, how: string?, arm: string?): any
        s.blows += 1
        local kind = how or if I.attacks[e.attack] then e.attack else "Rush"
        local spec = I.attacks[kind]
        local right, ahead = I.turn(e.x - m.x, e.z - m.z, m.yaw)
        local left = if math.abs(right) > 0.35 * math.abs(ahead) then right < 0 else s.blows % 2 == 0
        local where: ((...any) -> any)? = (B :: any).where
        local book: string? = if how then (if ENDS[how] == "Pelvis" then "Pelvis" else (if arm == "R" or (arm ~= "L" and not left) then "Right" else "Left") .. ENDS[how]) elseif where and result ~= "parry" and result ~= "cover" then where(m, group, e, result == "block") else nil
        local part = if book then I.seen(book) elseif result == "block" or result == "parry" then (if left then "LeftForearm" else "RightForearm") else I.partOf(group, s.blows, left, ahead < 0 and math.abs(ahead) > math.abs(right))
        local b = I.contact(s.blows, 0, table.find(s.mechs, m) or 1, e, m, kind, spec, part, spec.force * (if e.kind == 3 then 1.12 else 1), 0)
        b.armor = if m.hp < m.max * 0.3 then "BARE" elseif m.hp < m.max * 0.65 then "CRACKED" else "WHOLE"
        b.result, b.book = result, book
        return b
    end
    -- Result: "none", "dodge", "parry", "block", "cover" or "hit". Damage is decided here only.
    local function hurt(s: any, m: any, dmg: number, blockable: boolean, src: any?, how: string?, arm: string?): string
        local t = s.t
        local e = src or s.enemy
        if m.hp <= 0 then
            return "none"
        end
        if m.dash > t then
            return "dodge"
        end
        local heavy = dmg >= 10 or how ~= nil
        if blockable and m.guard > t then
            local stat = s.stats[m.defender]
            if stat then
                stat.block += 1
            end
            if m.parry > t then
                -- Poise first: poise() ignores an already stunned foe.
                answered(s, true)
                poise(s, e, FT.parryPoise)
                stun(e, t, 1.1)
                m.counter = t + 1
                m.shove = t + 1.2
                e.parried = (e.parried or 0) + 1
                R.sync(m, 8)
                m.energy = math.min(100, m.energy + FT.parryEnergy)
                m.heat = math.max(0, m.heat - FT.parryCool)
                if stat then
                    stat.parry += 1
                end
                loadMissile(s, m, false)
                m.blow = I.text(met(s, m, e, "arm", "parry"))
                note(s, "PARRY  •  F kéo ngược hoặc E phá giáp")
                return "parry"
            end
            e.parried = 0
            dmg *= (if C.alt(m.kit, 3) then 0.4 else 0.18) * (if m.lost ~= "" then T.body.oneGuard else 1)
            e.blocks += 1
            if heavy then
                answered(s, true)
                push(s, m, e, FT.blockPush)
                loadMissile(s, m, true)
            end
        elseif s.serial == 1 and not m.cover and blockable then
            m.cover = true
            m.blow = I.text(met(s, m, e, "chest", "cover"))
            note(s, "Đã che đòn đầu • Giữ Q khi quái chuẩn bị húc")
            return "cover"
        elseif heavy then
            -- Unguarded heavy hits shove the chassis and briefly stop new strikes.
            push(s, m, e, if I.down(m) then FT.knock * 0.5 else FT.knock)
            if m.boost <= t then
                m.reel = t + FT.hitstun
            end
        end
        if heavy and not (blockable and m.guard > t) then
            -- Remembered per chassis so the practice room can replay it next time.
            if e.attack ~= "" then
                m.missed = { attack = e.attack, kind = e.kind }
            end
            answered(s, false)
        end
        local n = dmg
            * (if I.down(m) then T.body.taken else 1)
            * C.frames[m.frame].armor
            * (if m.boost > t then C.skills[2].taken else 1)
            * (if m.pulse > t then C.skills[1].taken else 1)
        m.hp = if s.mode == 9 then math.max(1, m.hp - n) else math.max(0, m.hp - n)
        m.hit = t
        local turn = e.turn % 3
        local part = if how == "TailWrap" then "chest" elseif how then "arm" elseif turn == 0 then "arm" elseif turn == 1 then "leg" else "chest"
        m[part] = math.max(0, m[part] - n * 0.58)
        local met_on: string? = nil
        if heavy then
            local blocked = blockable and m.guard > t
            local b = met(s, m, e, part, if blocked then "block" else "hit", how, arm)
            if I.hit(m, b, t, blocked) == "FALL" then
                push(s, m, e, T.body.slide)
                m.pending = false
                m.action = ""
                m.chain = 0
                m.chainKey = ""
                note(s, "MẤT THĂNG BẰNG  /  Lướt để lăn dậy • Vẫn đấm và đỡ được")
            elseif m.stand == "KNEEL" and m.pending and m.action ~= "Gun" then
                m.pending = false
                m.action = ""
            end
            m.blow, met_on = I.text(b), b.book
            local gone = I.maim(m, b, t, n / m.max, blocked)
            if gone then
                m.lostAt = t
                m.pending = false
                m.action = ""
                note(s, if I.lostName[gone] then "MẤT " .. I.lostName[gone] .. "  /  Vai húc thay cú đấm, tay còn lại vẫn đỡ" else "GỐI GÃY  /  Quỳ đánh trả • H để nẹp khớp")
            end
        end
        local books: ((...any) -> ...any)? = (B :: any).struck
        if books then
            books(s, m, n, part, e, blockable and m.guard > t, not heavy and dmg < 2, met_on) -- the books of BattleDamage; nothing comes back
        end
        if m.hp == 0 then
            m.pending = false
            m.bufKey = ""
            m.bufGuard = 0
            m.echo = nil
            m.pinned = 0
            m.chain = 0
            m.chainKey = ""
            m.revive = t + T.rescue
            s.downs += 1
        end
        R.check(m, t)
        return if blockable and m.guard > t then "block" else "hit"
    end
    -- ---- throws -----------------------------------------------------------------------------------------------------------------------------
    -- Something hard near a body: a pylon that stands or a house. least: how far from the way x, z it may lie, as a cosine.
    local function aim(s: any, a: any, x: number, z: number, least: number): (number?, number?)
        local far, wx, wz = Blocks.near(s.town, a.x, a.z, 42)
        if far and wx * x + wz * z < least then far = nil end
        local best = far or 38
        local ux: number?, uz: number? = if far then wx else nil, if far then wz else nil
        for j, p in ipairs(PYLONS) do
            local px, pz = p[1] - a.x, p[2] - a.z
            local d = math.sqrt(px * px + pz * pz)
            if s.pins[j] and d > 1 and d < best and (px * x + pz * z) / d >= least then best, ux, uz = d, px / d, pz / d end
        end
        return ux, uz
    end
    -- A body leaves the hands of another. It lands on the line u from the thrower's hip, the further the stronger the thrower; from there the walls decide.
    local function hurl(s: any, a: any, by: any, from: any, ux: number, uz: number, lift: number, id: number, long: number?)
        local far = BODY.throwNear + BODY.throwMore * math.min(lift, 1.7)
        local air = BODY.throwAir * (if lift < BODY.full then 0.85 else 1) * (long or 1) -- over the head takes longer than over the hip
        local vx, vz = (from.x + ux * far - a.x) / air, (from.z + uz * far - a.z) / air
        table.insert(s.town.flights, { body = a, by = by, id = id, serial = s.serial, vx = vx, vz = vz, air = s.t + air, till = s.t + 2.5 })
        if a.frame then
            a.vx, a.vz = 0, 0
            if not I.down(a) then I.topple(a, s.t) end
            a.ready = math.max(a.ready, s.t + air)
        end
        tell(s, "GrappleThrow", a, by, { vx = vx, vz = vz, air = air, work = lift })
        if by.frame then learned(s, 3) end
    end
    -- What a wall or a pylon takes from a body that was thrown at it. Never the last point: that one belongs to a pilot.
    local function bruise(s: any, f: any, n: number)
        local a = f.body
        n = math.floor(math.min(n, math.max(0, a.hp - 1)))
        if n <= 0 then return end
        a.hp -= n
        a.hit = s.t
        if a.frame then a.chest = math.max(0, a.chest - n * 0.58) end
        local st = s.stats[f.id]
        if st then st.damage += n end
    end
    local function flights(s: any, dt: number)
        local list, t = s.town.flights, s.t
        for j = #list, 1, -1 do
            local f = list[j]
            local a = f.body
            if not a.frame and (f.serial ~= s.serial or a.state == "Dive") then -- another foe came, or it went under
                table.remove(list, j)
                continue
            end
            local r, left = wide(a), dt
            for _ = 1, 3 do
                local dx, dz = f.vx * left, f.vz * left
                local free, hit = Blocks.sweep(s.town, a.x, a.z, dx, dz, r)
                local ox, oz = a.x, a.z
                move(a, dx * free, dz * free)
                if not hit then
                    if math.abs(a.x - ox - dx) > 0.01 then f.vx = 0 end -- the edge of the quay
                    if math.abs(a.z - oz - dz) > 0.01 then f.vz = 0 end
                    break
                end
                local on, work = crash(s, a, f.by, hit, f.vx, f.vz, if f.ram then 1.4 else 1)
                if work > 0 and not f.hurt then
                    f.hurt = true -- once a throw, however many walls it meets
                    bruise(s, f, BODY.wallHurt * math.min(1.25, work ^ 0.5))
                    if not a.frame then
                        a.stun = math.max(a.stun, t + 1.3)
                        a.immune = math.max(a.immune, a.stun + 1)
                        note(s, if on > 0 then "XUYÊN MẶT NHÀ  /  Dồn đòn khi nó còn kẹt" else "ĐẬP VÀO TƯỜNG  /  Dồn đòn")
                    end
                end
                left *= 1 - free
                if on > 0 then
                    f.vx *= on
                    f.vz *= on
                else -- a solid wall: it drops at its foot and keeps a part of what ran along it
                    local vn = f.vx * hit.nx + f.vz * hit.nz
                    f.vx, f.vz = (f.vx - vn * hit.nx) * 0.45 - vn * hit.nx * 0.06, (f.vz - vn * hit.nz) * 0.45 - vn * hit.nz * 0.06
                end
                if left < 1e-4 then break end
            end
            for i, p in ipairs(PYLONS) do
                local d = math.sqrt((a.x - p[1]) ^ 2 + (a.z - p[2]) ^ 2)
                if s.pins[i] and d < (if a.frame then T.ai.pylon else 18) then
                    if a.frame then -- the pilots' own pylon holds: the machine stops at it
                        if not f.hurt then
                            f.hurt = true
                            bruise(s, f, BODY.wallHurt * 0.6)
                            tell(s, "WallImpact", a, f.by, { vx = f.vx, vz = f.vz, work = 0.5, house = "Pylon" .. i })
                        end
                    else
                        s.pins[i] = false
                        bruise(s, f, if f.hurt then 30 else 75)
                        f.hurt = true
                        if raiding(s) then convoyEnd(s, "Pin", "") end
                        stun(a, t, 1.6)
                        a.stun = math.max(a.stun, t + 1.6)
                        tell(s, "StructuralImpact", a, f.by, { vx = f.vx, vz = f.vz, work = 1, house = "Pylon" .. i, state = "4" })
                        note(s, "TRỤ NEO  /  +75")
                    end
                    f.vx *= 0.2
                    f.vz *= 0.2
                end
            end
            local speed = math.sqrt(f.vx * f.vx + f.vz * f.vz)
            if f.ram then -- shoulder in its belly, feet on the ground, all the way
                local m = f.ram
                if t >= f.air or speed < 6 or m.hp <= 0 or I.down(m) then
                    f.ram, f.air = nil, 0
                    m.vx, m.vz = 0, 0
                else
                    m.vx, m.vz = f.vx, f.vz
                end
            elseif t >= f.air then
                if not f.down then
                    f.down = true
                    if not f.low then
                        f.vx *= BODY.throwKeep
                        f.vz *= BODY.throwKeep
                        speed *= BODY.throwKeep
                        local wet = s.town.map == "HaLong" or ((s.flood or s.branch == "Rail") and math.abs(a.x) > 70)
                        tell(s, if wet then "WaterEntry" elseif a.frame then "MechFall" else "KaijuFall", a, f.by, { vx = f.vx, vz = f.vz, work = speed / 24 })
                        if speed > 14 then tell(s, "GroundSlide", a, f.by, { vx = f.vx, vz = f.vz, work = speed / 24 }) end
                    end
                end
                local slow = math.max(0, speed - BODY.throwRub * dt)
                f.vx, f.vz = if speed > 0 then f.vx * slow / speed else 0, if speed > 0 then f.vz * slow / speed else 0
                if slow < 2 or t > f.till then
                    table.remove(list, j)
                    if f.saves and raiding(s) and toCart(s, a) > CONVOY.radius then convoyEnd(s, "Saved", "ĐOÀN XE AN TOÀN  /  +45 HP • +25 pin") end
                end
            end
        end
        if #s.town.lines > 0 then s.clash = Blocks.lines(s.town, t) end
    end

    -- ---- holds: the foe keeps what it caught until somebody ends it ------------------------------------------------------------------------
    local function letGo(s: any, state: string)
        local h, e, t = s.grip, s.enemy, s.t
        s.grip = nil
        local m = s.mechs[h.i]
        e.grip = I.holdText(h.n, h, state)
        if not m then return end
        m.freeTill = t + T.body.holdRest
        m.reel = math.min(m.reel, t)
        if e.state == "Hold" then
            e.state = "Recover"
            e.untilAt = t + 0.9
        end
        e.ready = math.max(e.ready, t + 1.4)
        if state == "BROKEN" or state == "SHOT" then
            local x, z = unit(e.x - m.x, e.z - m.z)
            local away = math.clamp(T.body.holdBack - dist(m, e), -8, 7)
            if away > 0 and dist({ x = e.x + x * away, z = e.z + z * away }, CORE) < dist(e, CORE) then away = 0 end -- a pilot who breaks free does not drive it at the harbour's core
            shift(s, e, x * away, z * away)
            e.opened = math.max(e.opened, t + T.body.holdOpen)
            R.sync(m, 5)
            s.freed += 1
            note(s, if state == "SHOT" then "BẮN ÁP SÁT  /  Nó phải nhả ra" else "GIẰNG RA  /  Phản công ngay")
        elseif state == "REVERSED" then
            stun(e, t, 1.1)
            local x, z = unit(e.x - m.x, e.z - m.z) -- pulled past the pilot's hip, face down at its feet
            local near = math.max(0, dist(m, e) - 17)
            shift(s, e, -x * near, -z * near)
            m.counter = t + 1.2
            m.shove = t + 1.2
            R.sync(m, 8)
            s.freed += 1
            note(s, "LẬT THẾ  •  F quật ngược hoặc E phá giáp")
        elseif state == "THROWN" then
            hurt(s, m, h.loss, false, nil, h.kind, h.side)
            if m.hp > 0 then -- away from it, or at what stands near and is not behind its own back
                local x, z = unit(m.x - e.x, m.z - e.z)
                local ux, uz = aim(s, m, x, z, -0.25)
                hurl(s, m, e, m, ux or x, uz or z, I.heave(e, m), 0)
            end
        end
        if state ~= "THROWN" then tell(s, "GrappleRelease", m, e, { state = state }) end
    end
    local function seize(s: any, m: any, h: any, loss: number)
        local e = s.enemy
        s.holds += 1
        h.n, h.serial, h.loss = s.holds, s.serial, loss
        s.grip = h
        m.pending, m.action, m.echo = false, "", nil
        m.chain, m.chainKey, m.bufKey, m.bufGuard, m.pinned = 0, "", "", 0, 0
        m.reel = math.max(m.reel, h.by)
        e.state, e.untilAt, e.hopUntil, e.unblockable, e.slip = "Hold", h.by, 0, false, false
        e.grip = I.holdText(h.n, h, "HOLD")
        tell(s, "GrappleLock", m, e)
        note(s, I.holdName[h.kind] .. "  /  Đấm trái, phải liên tục để giằng ra • Đỡ đúng lúc để lật thế")
    end
    -- The foe's blow arrives on one machine. Some blows close into a hold; only a part of the damage is paid then.
    local function land(s: any, m: any, i: number, dmg: number, blockable: boolean): string
        local e, t = s.enemy, s.t
        local h = if not s.grip and not s.drill and s.mode ~= 9 and s.serial > 1 and not raiding(s) and not (blockable and m.guard > t) and m.dash <= t then I.grab(e, m, i, t) else nil
        local result = hurt(s, m, if h then dmg * T.body.holdNow else dmg, blockable)
        if result ~= "hit" or not (I.grabs[e.kind] and I.grabs[e.kind][e.attack]) then
            return result
        end
        e.grabs += 1
        if h and m.hp > 0 and not I.down(m) and m.stand ~= "KNEEL" and e.stun <= t and e.hp > 0 then
            seize(s, m, h, dmg * (1 - T.body.holdNow))
        end
        return result
    end
    -- The machine that is held drives its arms, its guard and its cannon against the hold.
    local function struggle(s: any, m: any, id: number, k: string): string
        local h, e, t = s.grip, s.enemy, s.t
        if PUNCH[k] then
            local open = I.tug(h, k, t)
            if open then
                letGo(s, "BROKEN")
            else
                e.grip = I.holdText(h.n, h, "HOLD")
            end
            return ""
        elseif k == "Guard" then
            if I.reverse(h, t, m.lagLeft) then letGo(s, "REVERSED") end
            return ""
        elseif k == "Gun" or k == "Burst" then
            if m.pending then return "" end
            if k == "Gun" and not I.gunFree(h) then return "Tay pháo đang bị giữ" end
            return B.begin(s, m, id, k)
        end
        return "Đang bị giữ • Đấm trái, phải liên tục"
    end
    local function held(s: any, m: any): boolean
        return s.grip ~= nil and s.mechs[s.grip.i] == m
    end
    local function gripStep(s: any, dt: number)
        local h, e, t = s.grip, s.enemy, s.t
        local m = s.mechs[h.i]
        if not m or h.serial ~= s.serial then
            s.grip = nil
            if e then e.grip = "" end
            return
        end
        if m.hp <= 0 or e.hp <= 0 or e.stun > t or e.state ~= "Hold" then
            letGo(s, "CUT")
            return
        end
        if t >= h.by and not (m.pending and m.when - t < 0.25) then
            letGo(s, "THROWN")
            return
        end
        -- body against body: whoever was caught at a distance is dragged in
        local x, z = unit(m.x - e.x, m.z - e.z)
        e.yaw = math.atan2(x, -z)
        local gap = T.body.holdGap[h.kind][e.kind]
        local before = dist(m, e)
        local more = math.clamp(gap - before, -44 * dt, 44 * dt)
        -- too close: the foe steps back with its catch, unless the harbour's core lies there; too far: the pilot is dragged in
        if more > 0 and (e.x - m.x) * (CORE.x - e.x) + (e.z - m.z) * (CORE.z - e.z) <= 0 then move(e, -x * more, -z * more) else move(m, x * more, z * more) end
        local short = before + more - dist(m, e)
        if short > 0.05 then move(m, x * short, z * short) end -- the foe's back is at the edge of the bay
        m.vx, m.vz = 0, 0
    end
    -- Dash i-frames covering an impact: refund half the dash and open a counter window.
    local function dodged(s: any, m: any)
        local t = s.t
        if m.dodgeAt == t then
            return
        end
        m.dodgeAt = t
        answered(s, true)
        -- The read was correct, so the rest of the dash recovery is forgiven.
        if not m.pending then
            m.ready = math.min(m.ready, t)
        end
        m.counter = t + FT.dodgeCounter
        m.energy = math.min(100, m.energy + FT.dodgeEnergy)
        R.sync(m, FT.dodgeSync)
        local st = s.stats[m.dasher]
        if st then
            st.dodge += 1
        end
        note(s, "NÉ HOÀN HẢO  •  F phản công")
    end
    B.dodged = dodged
    -- Missiles keep the aim point from launch, so a dive or a fast sidestep beats them.
    local function launch(s: any, m: any, arms: any)
        local a = if s.add and dist(m, s.add) < 110 and not (X.locked(s.enemy) and s.enemy.exposed) then s.add else s.enemy
        local d = dist(m, a)
        table.insert(s.shots, {
            x = m.x,
            z = m.z,
            tx = a.x,
            tz = a.z,
            start = s.t,
            at = s.t + math.clamp(d / arms.speed, arms.least, arms.most),
            n = 1 + m.load,
            by = m.by,
            i = table.find(s.mechs, m),
            range = d,
            add = a == s.add,
            shove = m.shove > s.t - m.comp,
            serial = s.serial,
        })
        m.load = 0
        m.shove = 0
    end
    -- Where a pilot's blow met the foe, told as e.blow. target 1 chest, 2 legs, 3 tail, as the plates.
    local FRONT, SPINE = { "Head", "Chest", "Jaw", "Chest", "Shoulder" }, { "Back", "Tail" }
    local function dealtTo(s: any, m: any, k: string, dealt: number, bare: boolean, broke: boolean): any
        local e = s.enemy
        s.blows += 1
        local n, hand = s.blows, if k == "Left" then -1 elseif k == "Right" then 1 else 0
        local right, ahead = I.turn(m.x - e.x, m.z - e.z, e.yaw)
        local left = if hand ~= 0 and ahead > 0 then hand > 0 elseif math.abs(right) > 0.4 * math.abs(ahead) then right < 0 else n % 2 == 0
        local side = if left then "Left" else "Right"
        local part = if m.target == 2 then side .. (if n % 2 == 0 then "Leg" else "Knee") elseif m.target == 3 or ahead < -math.abs(right) then (if C.foes[e.kind].tail then SPINE[n % 2 + 1] else "Back") else FRONT[n % #FRONT + 1]
        if part == "Shoulder" then part = side .. "Shoulder" end
        if (PUNCH[k] or k == "Echo") and I.legs[m.form] and m.target == 1 and part ~= "Back" then part = "Chest" end -- a knee or a sole does not reach the head
        local spec = I.blows[k] or I.blows.Left
        local b = I.contact(n, table.find(s.mechs, m) or 1, 0, m, e, k, spec, part, spec.force * (if m.chain >= 3 then 1.6 else 1), hand)
        b.armor = if broke then "BROKEN" elseif bare then "BARE" else "WHOLE"
        b.class = if e.stun > s.t and (e.fell or 0) == s.t then "FALL" elseif broke or k == "Burst" or k == "Finish" or m.chain >= 3 or e.air > s.t then "HEAVY" elseif dealt >= 45 then "MEDIUM" else "LIGHT"
        b.stand = if e.stun > s.t then (if b.class == "FALL" then "FALLING" else "STAGGER") else "STABLE"
        e.blow = I.text(b)
        if bare and not s.drill then
            local gone = I.sever(e, m.target, left, dealt, C.foes[e.kind].tail == true, e.kind == 3)
            if gone then
                e.lostAt = s.t
                s.cuts += 1
                stun(e, s.t, T.body.cutStun, true) -- whatever it was about to do with that limb is over
                if e.stun > s.t then e.fell = s.t end
                R.sync(m, 12)
                note(s, if gone == "Tail" then "ĐỨT ĐUÔI  /  Nó không còn quật đuôi được" else "ĐỨT CHI TRƯỚC  /  Nó chậm lại, đập yếu hơn")
            end
        end
        return b
    end
    -- Second cut of the twin blades. Raising the guard or leaving reach gives it up.
    local function echo(s: any, m: any)
        local cut, e, t = m.echo, s.enemy, s.t
        m.echo = nil
        local arms, st = C.arms[m.frame], s.stats[cut.by]
        if e.hp <= 0 or cut.serial ~= s.serial or not st or m.guard > t or e.state == "Dive" or dist(m, e) > 38 then
            return
        end
        local bare = e.plates[cut.part] <= 0
        local dealt = math.min(e.hp, math.floor(cut.damage * (if bare then 1 else arms.glance)))
        st.damage += dealt
        e.hp -= dealt
        e.hit = t
        m.impact = t
        s.fx += 1
        dealtTo(s, m, "Echo", dealt, bare, false)
        X.phase(s, e, note)
    end
    -- F again while it is held: where to is the pilot's walk key. Forward drives it on, back goes over the shoulder, aside over the hip; no key: at what stands near.
    -- Fixed with the key, so that every client sees the body prepare what will really come: m.toss = Throw, Over, Ram, Shove or Topple.
    local function plan(s: any, m: any)
        local e, t = s.enemy, s.t
        local lift = I.lift(m, e, t)
        local x, z = unit(e.x - m.x, e.z - m.z)
        local side = if s.blows % 2 == 0 then 1 else -1
        local ux, uz = -z * side, x * side
        local asked = m.dx * m.dx + m.dz * m.dz > 0.1
        if asked then
            ux, uz = unit(m.dx, m.dz)
        else
            local ax, az = aim(s, m, x, z, -2)
            if ax and az then ux, uz = ax, az end
        end
        local ahead = ux * x + uz * z
        m.toss = if lift < BODY.shove then "Topple" elseif lift < BODY.low then "Shove" elseif ahead > 0.6 then "Ram" elseif ahead < -0.6 then "Over" else "Throw"
        m.tossX, m.tossZ = ux, uz
    end
    local function throw(s: any, m: any, id: number, saves: boolean): string
        local e, t = s.enemy, s.t
        local lift, word = I.lift(m, e, t), m.toss
        local ux, uz = m.tossX, m.tossZ
        local x, z = unit(e.x - m.x, e.z - m.z)
        local function down(long: number)
            e.stun = math.max(e.stun, t + long)
            e.immune = math.max(e.immune, e.stun + 1)
            e.fell = t
        end
        if word == "Topple" then -- it was too heavy, and took the machine down with it
            down(1.1)
            I.topple(m, t)
            tell(s, "MechFall", m, e, { work = 0.5 })
            tell(s, "KaijuFall", e, m, { work = 0.4 })
            note(s, "QUÁ NẶNG  /  Cả hai cùng ngã")
        elseif word == "Shove" or word == "Ram" then
            local speed = BODY.ramSpeed * math.clamp(lift, 0.45, 1.25)
            local weak = word == "Shove"
            if weak then ux, uz, speed = x, z, 34 * lift + 8 end
            table.insert(s.town.flights, {
                body = e, by = m, id = id, serial = s.serial, vx = ux * speed, vz = uz * speed, low = true, saves = saves,
                ram = if weak then nil else m, air = t + (if weak then 0 else BODY.ramTime), till = t + 2.5,
            })
            e.stun = math.max(e.stun, t + (if weak then 0.8 else 1.2))
            tell(s, "GrappleRelease", e, m, { vx = ux * speed, vz = uz * speed, work = lift, state = if weak then "SHOVE" else "RAM" })
            if not weak then learned(s, 3) end
            note(s, if weak then "KHÔNG ĐỦ SỨC NHẤC  /  Đẩy lùi" else "HÚC ÉP  /  Dồn nó vào tường")
        else
            down(BODY.throwDown)
            hurl(s, e, m, m, ux, uz, math.max(lift, BODY.low), id, if word == "Over" then 1.45 else 1)
            s.town.flights[#s.town.flights].saves = saves
        end
        return word
    end
    local function strike(s: any, m: any, shot: any?)
        local e, t, k = s.enemy, s.t, if shot then "Gun" else m.action
        local st = s.stats[if shot then shot.by else m.by]
        if e.hp <= 0 or not st then
            return
        end
        local arms = C.arms[m.frame]
        if arms and arms.missiles and k == "Gun" and not shot then
            if s.add or dist(m, e) <= 230 then
                launch(s, m, arms)
            end
            return
        end
        if shot and not shot.add and (e.state == "Dive" or dist(e, { x = shot.tx, z = shot.tz }) > arms.radius) then
            note(s, "TÊN LỬA TRƯỢT  /  Bắn khi quái lấy đà")
            return
        end
        local ranged = k == "Gun" or k == "Burst"
        local d = dist(m, e)
        -- An exposed core takes priority over reinforcements.
        if shot and shot.add and not s.add then
            return
        end
        if k == "Gun" and s.add and (if shot then shot.add else dist(m, s.add) < 110 and not (X.locked(e) and e.exposed)) then
            s.add.hp -= 52
            s.add.hit = t
            m.impact = t
            st.damage += 52
            R.sync(m, 4)
            return
        end
        local reach = if ranged then 230 elseif k == "Pull" then 78 else 38
        if d > reach or e.state == "Dive" then
            if PUNCH[k] and not s.convoy then AI.missed(s, e, m) end
            m.chain = 0
            m.chainKey = ""
            note(s, "Ngoài tầm • Áp sát mục tiêu")
            return
        end
        local damage = (
            { Left = 38, Right = 44, Gun = 58, Pull = 24, Pin = 18, Finish = 9999, Burst = 115 } :: {
                [string]: number,
            }
        )[k] or 0
        if k == "Finish" and e.hp > e.max * 0.12 then
            return
        end
        local combo = 0
        local finisher = PUNCH[k] and m.chain >= 3
        local arm = if k == "Left" or k == "Pin" then "ArmL" elseif k == "Right" or k == "Pull" or (k == "Gun" and not shot) then "ArmR" else ""
        local maimed = arm ~= "" and m.lost == arm -- the other arm or the shoulder does it
        local thrown = k == "Pull" and not m.countered and m.pinned > t - m.comp and e.stun > t - m.comp
        if k == "Pin" then
            local catch = I.catch(e)
            local lift = I.lift(m, e, t)
            local length = (if m.frame == 6 then 2.25 else 1.5) * (if e.kind == 3 then FT.bossPin else 1)
                * math.min(if maimed then BODY.oneArm else 1, if e.kind == 3 then 1 else math.clamp(lift / BODY.low, BODY.oneArm, 1)) -- weak hands do not hold it for long
            -- Pin & Execute needs a grapple that actually held, not one shrugged off by immunity.
            if stun(e, t, length) then
                m.pinned = t + length
                m.catch = `{s.blows + 1};{catch};{math.floor((t + length) * 100) / 100}`
                m.haul = t + 0.5
                m.wrench = if e.kind ~= 3 and lift < BODY.low then t + length else 0
                tell(s, "GrappleLock", e, m)
                note(s, if m.wrench > 0 then "TAY YẾU  /  Quật ngay, nó sắp giằng ra" else "ĐÃ GHÌ  /  F quật • tới: húc, lùi: qua vai, ngang: quật hông")
            end
        elseif k == "Pull" and m.countered then
            combo = 3
            m.counter = 0
            if stun(e, t, 1.35) then
                e.air = t + 1.3
            end
        elseif e.air > t - m.comp and not ranged then
            combo = 4
            e.air = 0
        elseif k == "Burst" then
            combo = 5
        elseif k == "Gun" and (if shot then shot.shove else m.shove > t - m.comp) then
            combo = 2
            m.shove = 0
        elseif m.pinned > t - m.comp and e.stun > t - m.comp then
            m.pinned = 0
            combo = 1
        end
        if combo > 0 then
            note(s, C.combos[combo])
            R.sync(m, 12)
            st.combo += 1
            damage *= if m.sync >= 70 then 1.85 else 1.45
        end
        local blocking = s.convoy and s.convoy.state == "Threat" and toCart(s, e) <= CONVOY.radius
        if k == "Pull" then
            local x, z = unit(m.x - e.x, m.z - e.z)
            local haul = math.clamp(d - 19, 0, 23) * (if maimed then T.body.oneArm else 1)
            shift(s, e, x * haul, z * haul)
            if thrown then
                m.catch = `{s.blows + 1};{throw(s, m, m.by, blocking == true)};{math.floor(t * 100) / 100}`
            end
        end
        local f = C.frames[m.frame]
        local i = m.target
        local power: number = f.power * (if m.mode == "Critical" then 1.25 elseif m.od > t then 1.15 else 1)
        if m.arm < 30 then
            power *= 0.76
        end
        if m.mode == "Lock" or m.mode == "Hot" or m.mode == "Vent" then
            power *= 0.55
        end
        if k == "Gun" then
            damage *= ({ 1, 1.08, 1.18, if d > 46 then 1.35 else 0.86, 1, 1 })[m.frame] * (if C.alt(m.kit, 1)
                then (if d < 60 then 1.34 else 0.66)
                else 1)
            if held(s, m) then damage *= T.body.shotClose end
        elseif k == "Pull" and C.alt(m.kit, 2) then
            damage += 15
        end
        if maimed and k ~= "Pin" then
            damage *= if PUNCH[k] then T.body.ram elseif k == "Gun" then 0.8 else T.body.oneArm
        end
        local blades = arms and arms.blades and PUNCH[k] and not maimed
        if blades then
            damage *= arms.punch
        elseif shot then
            damage *= arms.base + arms.extra * (shot.n - 1)
        end
        if m.pulse > t then
            damage *= C.skills[1].damage
        end
        if m.boost > t then
            damage *= C.skills[2].damage
        end
        if m.mark > t or C.alt(m.kit, 6) then
            damage *= 1.08
        end
        if finisher then
            damage *= FT.finisher
        end
        if m.stand == "GROUNDED" and PUNCH[k] then
            damage *= T.body.kick
        end
        local bare, broke = e.plates[i] <= 0, false
        if e.plates[i] > 0 then
            e.plates[i] -= if combo == 1 then 1000 else damage * power * (if blades then arms.plate else 1)
            if e.plates[i] <= 0 then
                broke = true
                R.sync(m, 12)
                s.breaks += 1
                st.breaks += 1
                if i == 1 then
                    e.opened = math.max(e.opened, t + 7)
                elseif i == 2 then
                    e.limp = t + 12
                else
                    e.tail = t + 15
                end
                if combo == 0 then
                    note(s, "GIÁP VỠ  /  " .. C.parts[i])
                end
                stun(e, t, 1)
            elseif not X.soft(e, i, t) then
                damage *= 0.75
            end
        else
            if e.opened > t then damage *= 1.22 elseif X.soft(e, i, t) then damage *= C.boss.tender.more end
            if AI.covers(s, e, i) then
                damage *= T.ai.cover
                note(s, "NÓ CHE CHỖ HỞ  /  B đổi điểm ngắm")
            else
                AI.stung(s, e, i)
            end
        end
        if combo == 2 then
            e.opened = math.max(e.opened, t + 5)
        end
        -- Flat, outside chassis power and the second cut, so every frame gets the same pylon.
        local pylon = 0
        if k == "Left" or k == "Right" or k == "Finish" then
            local x, z = unit(e.x - m.x, e.z - m.z)
            local push = 7 / (C.foes[e.kind].mass or 1) * (if finisher then 2 else 1)
            shift(s, e, x * push, z * push)
            for j, p in ipairs(PYLONS) do
                if s.pins[j] and (e.x - p[1]) ^ 2 + (e.z - p[2]) ^ 2 < 18 ^ 2 then
                    s.pins[j] = false
                    pylon = 75
                    if raiding(s) then
                        convoyEnd(s, "Pin", "")
                    end
                    stun(e, t, 1.6)
                    note(s, "TRỤ NEO  /  +75")
                end
            end
        end
        if raiding(s) and (PUNCH[k] or k == "Pull") then
            s.convoy.shoved = true
        end
        if blocking and raiding(s) and toCart(s, e) > CONVOY.radius then
            convoyEnd(s, "Saved", "ĐOÀN XE AN TOÀN  /  +45 HP • +25 pin")
        end
        if combo == 4 then
            local add = s.add
            if add and dist(add, e) <= FT.shockRadius then
                add.hp -= FT.shockDamage
                add.hit = t
                st.damage += math.min(FT.shockDamage, add.hp + FT.shockDamage)
            end
            poise(s, e, FT.shockPoise)
        end
        local dealt = math.min(e.hp, math.floor(damage * power) + pylon)
        st.damage += dealt
        e.hp -= dealt
        s.last = dealt
        if m.riposte then
            m.riposte = false
            learned(s, 2)
        end
        if idle(s) and e.hp < e.max * 0.3 then e.hp = e.max end -- the dummy lasts
        e.hit = t
        m.impact = t
        m.threat = math.min(T.ai.threatCap, m.threat + dealt)
        s.fx += 1
        if k ~= "Burst" then
            R.sync(m, 3 + (if finisher then FT.finisherSync else 0))
        end
        local hit = (FT.poise[k] or 0) * (if finisher then 2.1 else 1) * (if combo > 0 then 1.5 else 1)
        poise(s, e, hit * math.min(power, 1.25))
        dealtTo(s, m, k, dealt, bare, broke)
        if blades then
            m.echo = { at = t + arms.delay, damage = damage * power * arms.echo, part = i, by = m.by, serial = s.serial }
        end
        X.hit(s, e, k, note)
        X.phase(s, e, note)
        local h = s.grip
        if h and k ~= "Pin" then
            if s.mechs[h.i] == m then
                if k == "Gun" or k == "Burst" then letGo(s, "SHOT") end
            else -- another machine beats it off its prey
                h.pulls += 1
                if h.pulls >= h.need then letGo(s, "BROKEN") else e.grip = I.holdText(h.n, h, "HOLD") end
            end
        end
    end
    function B.act(s: any, i: number, id: number, seat: string, k: string, spec: number, token: number?, dir: number?): string
        if s.status ~= "Play" then
            return ""
        end
        local m, e, t = s.mechs[i], s.enemy, s.t
        local st = s.stats[id]
        if not st or not m or (seat == "Left" and C.right[k]) or (seat == "Right" and C.left[k]) then
            return "Sai ghế"
        end
        m.duo = seat ~= "Solo"
        if k == "Slow" and s.mode == 9 then
            s.slow = not s.slow
            return ""
        end
        if (k == "Course" or k == "Level") and s.mode == 9 then
            if k == "Course" then s.course = s.course % #COURSE + 1 else s.level = s.level % 3 + 1 end
            s.done, s.last, s.drill, s.clean, s.grip = 0, 0, nil, 0, nil
            table.clear(s.town.flights)
            for _, a in ipairs(s.mechs :: { any }) do
                a.hp, a.pinned = math.max(a.hp, a.max * 0.6), 0
            end
            spawn(s)
            note(s, COURSE[s.course] .. (if k == "Level" then "  •  Cấp " .. s.level else ""))
            return ""
        end
        if (k == "Pump" or k == "Rail") and s.voting > t then
            s.votes[tostring(id)] = k
            return "Đã chọn"
        end
        if m.hp <= 0 then
            return "Cần cứu hộ"
        end
        if m.mode == "Lock" and k ~= "Guard" and k ~= "Left" and k ~= "Right" then
            return "Khóa làm mát"
        end
        if k == "Target" then
            m.target = m.target % 3 + 1
            return C.parts[m.target]
        end
        if k == "Repair" and t >= m.aid then
            local b: any = m
            for _, a in ipairs(s.mechs :: { any }) do
                local lost = a.hp <= 0 and t > a.revive
                if a ~= m and not lost and a.hp < a.max and dist(a, m) < 46 and a.hp / a.max < b.hp / b.max then
                    b = a
                end
            end
            if b.hp == b.max and math.min(b.arm, b.leg, b.chest) >= 100 then
                return "Máy nguyên vẹn"
            end
            if m.frame == 5 then
                for _, ally in ipairs(s.mechs :: { any }) do
                    if ally ~= b and ally.hp > 0 and dist(m, ally) < 68 then
                        ally.hp = math.min(ally.max, ally.hp + 42)
                    end
                end
            end
            m.aid = t + (if m.frame == 5 then 21 else 30)
            b.hp = math.min(b.max, b.hp + (if C.alt(m.kit, 6) then 40 else 90))
            b.leg = 100
            b.chest = 100
            b.arm = 100
            I.mended(b)
            st.aid += 1
            return "Đã sửa"
        end
        if k == "Skill" and t >= m.skill then
            local skill = C.skills[spec]
            if not skill then
                return ""
            end
            if skill.energy and not R.spend(m, t, skill.energy, 0) then
                return "Thiếu pin"
            end
            m.skill = t + skill.cooldown
            if spec == 1 then
                m.pulse = t + skill.time
            elseif spec == 2 then
                m.boost = t + skill.time
            elseif spec == 3 then
                m.mark = t + skill.mark
                e.opened = math.max(e.opened, t + skill.time)
            else
                m.heat = math.max(0, m.heat - skill.heat)
                m.hp = math.min(m.max, m.hp + skill.repair)
            end
            st.aid += 1
            return C.roles[spec]
        end
        if k == "Hold" or k == "Release" or k == "Drop" then
            return R.emergency(m, t, id, seat, k, token, dir)
        end
        if k == "Drive" or k == "Burst" then
            if k == "Burst" and (t < m.ready or (t < m.reel and not held(s, m)) or m.pending or e.hp <= 0) then
                return ""
            end
            local ans = R.request(m, t, id, k, seat == "Solo", e.opened > t)
            if ans ~= "OK" or k ~= "Burst" then
                return ans
            end
            return B.begin(s, m, id, k)
        end
        if k == "Guard" then
            return B.guard(s, m, id)
        end
        if k == "Vent" and m.mode == "Normal" and not m.pending then
            m.mode = "Vent"
            m.untilAt = t + 1.5
            return ""
        end
        if not BUFFERED[k] then
            return ""
        end
        return B.try(s, m, id, k)
    end
    -- Defence wins the tick: a guard before the commit point cancels the wind-up (feint).
    -- After commit it is queued and raised the moment the strike lands. The cannon arm never
    -- lowers the shield, so Left can hold Q while Right fires in the same beat.
    function B.guard(s: any, m: any, id: number): string
        local t = s.t
        if held(s, m) then
            return struggle(s, m, id, "Guard")
        end
        if m.pending and m.action ~= "Gun" then
            if t < m.commit then
                m.pending = false
                m.action = ""
                m.ready = t
                m.chain = 0
                m.chainKey = ""
                m.feints += 1
            else
                m.bufGuard = t + FT.buffer
                m.bufGuardBy = id
                B.braced(s, m)
                return ""
            end
        end
        if t < m.shieldReady then
            if m.shieldReady - t <= FT.buffer then
                m.bufGuard = m.shieldReady + FT.buffer
                m.bufGuardBy = id
            end
            return ""
        end
        m.bufGuard = 0
        m.guard = t + 1.3
        -- Same 0.45 s as seen on the pilot's own screen, whatever the delay.
        m.parry = t + 0.45 - m.lagLeft
        m.defender = id
        m.shieldReady = t + 1.7
        if C.alt(m.kit, 3) then
            m.shove = t + 1.2
        end
        B.braced(s, m)
        return ""
    end
    -- Hook for the boss duo counter. Replaced by the Boss module when it is attached.
    function B.braced(_s: any, _m: any) end
    -- A seat changed hands: whatever its pilot had queued goes with them.
    function B.detach(s: any, i: number, id: number)
        local m = s.mechs[i]
        R.detach(m, id)
        if m.bufBy == id then
            m.bufKey = ""
        end
        if m.bufGuardBy == id then
            m.bufGuard = 0
        end
    end
    local function canDash(m: any, t: number): boolean
        return (m.mode == "Normal" or m.mode == "Critical") and m.leg >= 25 and t >= m.cd and m.energy >= T.dash
    end
    -- Busy chassis keep the newest input for FT.buffer seconds instead of dropping it.
    function B.try(s: any, m: any, id: number, k: string): string
        local t = s.t
        if m.hp <= 0 or s.status ~= "Play" then
            return ""
        end
        if held(s, m) then
            return struggle(s, m, id, k)
        end
        if m.mode == "Lock" and not PUNCH[k] then
            return "Khóa làm mát"
        end
        local dash = k == "Dash" and canDash(m, t)
        if dash and not m.pending and t < m.ready then
            -- Dash may cut the recovery of a landed strike, never a committed wind-up. A dash that
            -- would be refused cuts nothing, or it would skip recoveries for free.
            m.ready = t
        elseif dash and m.pending and m.action ~= "Gun" and t < m.commit then
            m.pending = false
            m.action = ""
            m.ready = t
            m.feints += 1
        end
        local free = math.max(m.ready, if k == "Dash" then 0 else m.reel, if m.pending then m.when else 0)
        if t < free then
            -- Presses made during hitstun are kept for the whole of it.
            if free - t <= (if free == m.reel then FT.hitstun else FT.buffer) + 1e-6 then
                m.bufKey = k
                m.bufBy = id
                m.bufUntil = free + 0.05
            end
            return ""
        end
        return B.begin(s, m, id, k)
    end
    function B.begin(s: any, m: any, id: number, k: string): string
        local t, e = s.t, s.enemy
        local weak = m.mode ~= "Normal" and m.mode ~= "Critical"
        if k == "Dash" then
            if weak or m.leg < 25 or t < m.cd then
                return ""
            end
            if not R.spend(m, t, T.dash, 0) then
                return "Thiếu pin"
            end
            m.cd = t + 1.6
            m.dash = t + (if C.alt(m.kit, 4) then 0.17 else 0.26)
            m.dasher = id
            m.ready = math.max(m.ready, m.dash + FT.dashRecover)
            m.chain = 0
            m.chainKey = ""
            local x, z = m.dx, m.dz
            if x * x + z * z < 0.1 then
                x = math.cos(m.yaw)
                z = math.sin(m.yaw)
            end
            m.vx = x * 108
            m.vz = z * 108
            if m.stand == "GROUNDED" then
                I.roll(m, t)
            end
            return ""
        end
        if e.hp <= 0 or not (C.left[k] or C.right[k] or k == "Burst") or k == "Guard" then
            return ""
        end
        if m.stand == "GROUNDED" and not PUNCH[k] and k ~= "Gun" then
            return "Đang nằm • Đấm, bắn, đỡ hoặc lướt"
        end
        if weak and k ~= "Left" and k ~= "Right" and k ~= "Burst" then
            return "Đang hạ nhiệt"
        end
        if k == "Finish" and (e.hp > e.max * 0.12 or dist(m, e) > 38) then
            return "Áp sát khi HP quái ≤ 12%"
        end
        -- Alternating Left/Right inside the chain window builds a three-hit string.
        local lag = if C.right[k] then m.lagRight else m.lagLeft
        local step = 0
        if PUNCH[k] then
            step = if m.chain > 0 and m.chain < 3 and m.chainKey ~= k and t - lag <= m.chainAt then m.chain + 1 else 1
        end
        if k == "Gun" then
            if not R.spend(m, t, T.gun, T.gunHeat) then
                return "Cần 30 pin"
            end
        elseif not weak and k ~= "Burst" then
            R.spend(m, t, 0, T.punchHeat + (if step == 3 then FT.finisherHeat else 0))
        end
        m.chain = step
        m.chainKey = if step > 0 then k else ""
        -- The counter window is judged when the arm is thrown, not when it lands.
        m.countered = k == "Pull" and m.counter > t - lag
        m.riposte = m.counter > t - lag
        m.comp = lag
        m.action = k
        m.by = id
        m.pending = true
        if k == "Finish" then -- how it ends is what is really there: a wall, water, a foe on its back, one arm
            local wall = math.abs(e.x) > 126 or math.abs(e.z) > 134 or Blocks.near(s.town, e.x, e.z, wide(e) + 8, true) ~= nil
            for j, p in ipairs(PYLONS) do
                wall = wall or (s.pins[j] and dist(e, { x = p[1], z = p[2] }) < 18)
            end
            m.finish = I.finisher(m, {
                air = e.air > t, wall = wall, ground = e.stun > t and (e.fell or -9) > t - 3, two = m.duo == true,
                wet = (s.flood or s.branch == "Rail") and math.abs(m.x) > 70,
            })
        end
        if k ~= "Gun" then
            m.guard = 0
        end
        m.start = t
        m.form = if PUNCH[k] then I.form(m, e, k, step, m.counter > t - lag, t) else ""
        local tosses = k == "Pull" and not m.countered and m.pinned > t - lag and e.stun > t - lag
        if tosses then plan(s, m) else m.toss = "" end
        local wind = (if k == "Gun" then 0.23 elseif k == "Pin" then 0.22 elseif tosses then BODY.throwWind else 0.45)
            * (if step > 0 then FT.chainWind[step] else 1)
        m.when = t + wind
        m.commit = t + wind * FT.commit
        m.ready = m.when
            + (if k == "Pin" then 0.24 elseif m.frame == 2 then 0.5 else 0.61)
            + (if step == 3 then FT.finisherRecover else 0)
        m.chainAt = m.ready + FT.chain
        if tosses then -- it is off its feet from here on: the hold lasts until the release
            m.wrench = 0
            m.pinned, e.stun = math.max(m.pinned, m.when + 0.1), math.max(e.stun, m.when + 0.1)
            tell(s, "GrappleStart", e, m, { vx = m.tossX, vz = m.tossZ, state = m.toss })
        end
        return ""
    end
    B.hurt = hurt
    -- A Razorback that charges into empty ground slides and is open to punishment.
    local function skid(s: any, e: any)
        e.slip = false
        e.skidUntil = s.t + T.ai.skid
        e.untilAt = e.skidUntil
        note(s, "RAZORBACK TRƯỢT ĐÀ  /  Phản công")
        -- Baited into a mooring pylon: it breaks on the foe. Leaves one point for a pilot to finish.
        for j, p in ipairs(PYLONS) do
            if s.pins[j] and dist(e, { x = p[1], z = p[2] }) < T.ai.crash then
                s.pins[j] = false
                e.hp = math.max(1, e.hp - 75)
                e.hit = s.t
                stun(e, s.t, 1.6)
                if raiding(s) then
                    convoyEnd(s, "Pin", "")
                end
                note(s, "HÚC VÀO TRỤ NEO  /  +75")
                break
            end
        end
    end
    local function enemyStep(s: any, dt: number)
        local e, t = s.enemy, s.t
        local f = C.foes[e.kind]
        if e.stun > t then
            e.hopUntil = 0
            return
        end
        if e.state == "Stun" then
            e.state = "Chase"
        end
        if e.state == "Hold" then
            return
        end
        if idle(s) and (e.state == "Chase" or e.state == "Recover") then
            local a = AI.target(s, e)
            if a then e.yaw = math.atan2(a.x - e.x, -(a.z - e.z)) end
            for _, m in ipairs(s.mechs :: { any }) do
                m.energy = 100
                if s.course == 4 then m.heat = 0 end
            end
            return
        end
        if e.state == "Chase" or e.state == "Recover" then
            local name, a = AI.drive(s, e, dt, rng)
            if name then
                AI.wind(s, e, if not s.drill and X.due(s, e) then "Crush" else name, a)
                X.wound(s, e, note)
            end
            return
        end
        if AI.feints(s, e) then
            return
        end
        if e.attack == "Rush" then
            local fwd = math.clamp(1 - (e.untilAt - t) / 0.38, 0, 1)
            local dx, dz = e.ax + (e.tx - e.ax) * fwd * 0.78 - e.x, e.az + (e.tz - e.az) * fwd * 0.78 - e.z
            local free, hit = Blocks.sweep(s.town, e.x, e.z, dx, dz, wide(e))
            e.x += dx * free
            e.z += dz * free
            if hit and fwd > 0.05 then -- baited into a house: the charge ends there, whoever stands behind the wall is safe
                crash(s, e, nil, hit, dx / dt, dz / dt, 0.7)
                e.tx, e.tz, e.untilAt = e.x, e.z, math.min(e.untilAt, t)
            end
        end
        X.tick(s, e, note)
        if t < e.untilAt then
            return
        end
        if X.resolve(s, e, note) then
            answered(s, true)
            X.phase(s, e, note)
            return
        end
        if e.attack == "Dive" then
            e.x = e.tx
            e.z = e.tz
        end
        if e.attack == "Acid" then
            s.hazard = { x = e.tx, z = e.tz, expire = t + 5 }
        end
        local spec = C.attacks[e.attack]
        local weight = if (e.attack == "Slam" or e.attack == "Crush" or e.attack == "Gore") and AI.gone(e, "Arm") then T.body.stump else 1
        local landed, held = false, false
        for i, m in ipairs(s.mechs :: { any }) do
            if (m.x - e.tx) ^ 2 + (m.z - e.tz) ^ 2 <= e.radius ^ 2 then
                local dmg, blockable = f.damage * spec.power * weight * T.foeDamage * C.tiers[s.tier].damage, not spec.unblockable
                if m.hp > 0 and m.lagLeft > 0 and m.dash <= t and not (blockable and m.guard > t) then
                    -- The answer may still be on the wire. Hold this one blow for the pilot's own delay.
                    m.late = { by = t + m.lagLeft, damage = dmg, blockable = blockable, serial = s.serial }
                    held = true
                    continue
                end
                local result = land(s, m, i, dmg, blockable)
                if result == "dodge" then
                    dodged(s, m)
                elseif result ~= "none" then
                    landed = true
                end
            end
        end
        e.unblockable = false
        if e.state ~= "Stun" and e.state ~= "Hold" then
            e.state = "Recover"
            e.untilAt = t + 1.35
        end
        e.slip = false
        if e.kind == 1 and e.attack == "Rush" and not landed and e.state == "Recover" then
            if held then
                -- Decided when the held blow resolves, so a slow link earns the same opening.
                e.slip = true
            else
                skid(s, e)
            end
        end
        e.ready = t + (if e.kind == 3 then C.boss.ready[e.phase] else 3.7 - e.phase * 0.33)
        if e.phase == 3 then
            e.opened = math.max(e.opened, t + 2.8)
        end
        if e.state == "Recover" then X.spent(s, e, note) end
    end
    local function wave(s: any)
        local t = s.t
        if s.mode == 9 then
            spawn(s)
            return
        end
        if s.respawn == 0 then
            s.score += 1
            s.remaining -= 1
            s.respawn = t + 3.5
            s.hazard = nil
            if s.remaining == 0 and s.wave == 3 then
                s.crisis = 0
                s.voting = t + T.vote
                s.respawn = s.voting
            end
            if s.remaining == 0 and s.wave == 5 and s.mode == 6 and t < C.tune.survive then
                s.remaining = 1
            end
            if s.remaining == 0 and s.wave == 5 then
                if s.mode == 4 and s.saved < 3 then
                    finish(s, "Loss", "Cứu đủ 3 điểm xanh trước khi hạ boss")
                elseif s.mode == 5 and s.cart < 90 then
                    finish(s, "Loss", "Đi cùng xe màu vàng đến cửa thoát")
                elseif s.mode == 7 and s.breaks < 3 then
                    finish(s, "Loss", "Chuyển điểm ngắm để phá thêm giáp")
                else
                    finish(s, "Win", "Đã khóa khe nứt và bảo vệ cảng")
                end
            end
        elseif t >= s.respawn then
            if s.remaining == 0 then
                s.wave += 1
                s.remaining = T.stages[s.wave]
                if s.wave == 4 then
                    local vote = 0
                    for _, v in pairs(s.votes) do
                        vote += if v == "Rail" then 1 else -1
                    end
                    s.branch = if vote > 0 then "Rail" else "Pump"
                    s.rail = vote > 0
                    s.blackout = t + 12
                    note(
                        s,
                        if s.rail
                            then "Ngập hai bên • Đi giữa • Y bắn pháo ở đợt 5"
                            else "Trạm bơm online • Sửa tại vòng xanh"
                    )
                end
                for _, m in ipairs(s.mechs :: { any }) do
                    if m.hp > 0 then
                        m.hp = math.min(m.max, m.hp + math.max(56, m.max * T.waveRepair))
                    end
                end
            end
            spawn(s)
        end
    end
    -- Weak hands: when the time is over it tears itself loose, and if it can, it takes hold of the machine that held it.
    local function wrench(s: any)
        local e, t = s.enemy, s.t
        for i, m in ipairs(s.mechs :: { any }) do
            if m.wrench > 0 and t >= m.wrench then
                m.wrench = 0
                if e.hp > 0 and m.hp > 0 and m.pinned > 0 and e.state ~= "Dive" and not flight(s, e) and dist(m, e) < 44 and not (m.pending and m.when - t < 0.2) then
                    m.pinned = 0
                    tell(s, "GrappleRelease", e, m, { state = "BROKEN" })
                    local h = nil
                    if not s.grip and not s.drill and s.mode ~= 9 and s.serial > 1 and not raiding(s) and e.stun <= t + 0.05 and I.lift(m, e, t) < BODY.shove * 1.35 then
                        e.attack = if I.grabs[e.kind].Gore then "Gore" else e.attack
                        h = I.grab(e, m, i, t)
                    end
                    if h then
                        e.stun = t
                        seize(s, m, h, C.foes[e.kind].damage * T.foeDamage * C.tiers[s.tier].damage * 0.4)
                    else
                        push(s, m, e, 7)
                        m.reel = math.max(m.reel, t + 0.35)
                        note(s, "NÓ GIẰNG RA  /  Lùi lại và đỡ")
                    end
                end
            end
        end
    end
    function B.step(s: any, dt: number)
        if s.status ~= "Play" then
            return
        end
        if s.slow then
            dt *= 0.5
        end
        s.t += dt
        local t, e = s.t, s.enemy
        local nearest: any = nil
        local escort = false
        if s.grip then gripStep(s, dt) end
        flights(s, dt)
        wrench(s)
        for _, m in ipairs(s.mechs :: { any }) do -- the last blow goes in close: the machine steps up to the foe while it winds up
            if m.pending and m.action == "Finish" and e.hp > 0 and e.state ~= "Dive" then
                local x, z = unit(e.x - m.x, e.z - m.z)
                local by = math.clamp(dist(m, e) - T.body.catchGap[e.kind] + 2, 0, 40 * dt)
                move(m, x * by, z * by)
            end
        end
        for _, m in ipairs(s.mechs :: { any }) do -- a pilot's own hold: for half a second the foe is hauled to where the hands really have it
            if (m.haul or 0) > t and m.pinned > t and e.stun > t and e.hp > 0 and e.air <= t then
                local x, z = unit(e.x - m.x, e.z - m.z)
                local by = math.clamp(T.body.catchGap[e.kind] - dist(m, e), -40 * dt, 40 * dt)
                if by < 0 or (e.x - m.x) * (CORE.x - e.x) + (e.z - m.z) * (CORE.z - e.z) <= 0 then move(e, x * by, z * by) end
            end
        end
        for i, m in ipairs(s.mechs :: { any }) do
            R.tick(m, t, dt)
            I.step(m, t, dt)
            local late = m.late
            if late and (t >= late.by or m.dash > t or (late.blockable and m.guard > t) or late.serial ~= s.serial) then
                m.late = nil
                if late.serial == s.serial then
                    local result = land(s, m, i, late.damage, late.blockable)
                    if result == "dodge" then
                        dodged(s, m)
                    elseif result ~= "none" then
                        e.slip = false
                    end
                end
            end
            if m.hp <= 0 then
                continue
            end
            if m.pending and t >= m.when then
                m.pending = false
                strike(s, m)
            end
            if m.echo and t >= m.echo.at then
                echo(s, m)
            end
            if m.bufGuard > 0 and not m.pending then
                if m.bufGuard >= t and t >= m.shieldReady then
                    B.guard(s, m, m.bufGuardBy)
                elseif m.bufGuard < t then
                    m.bufGuard = 0
                end
            end
            if m.bufKey ~= "" and t > (m.bufUntil or 0) then
                m.bufKey = ""
            elseif m.bufKey ~= "" and not m.pending and t >= m.ready and t >= m.reel then
                local k = m.bufKey
                m.bufKey = ""
                B.try(s, m, m.bufBy, k)
            end
            if t >= m.ready then
                m.action = ""
            end
            m.threat -= m.threat * T.ai.threatDecay * dt
            local speed = C.frames[m.frame].speed
            if m.mode == "Vent" or m.leg < 25 or m.guard > t then
                speed *= 0.6
            end
            if (s.flood or s.branch == "Rail") and math.abs(m.x) > 70 then
                speed *= 0.56
            end
            if m.pending then
                speed *= FT.footing
            end
            local gone = flight(s, m)
            if m.stand == "KNEEL" or I.down(m) or held(s, m) or gone then
                speed = 0
            end
            local prey = flight(s, e)
            local ram = prey and prey.ram == m -- it drives its foe on with the shoulder
            if t > m.dash and not ram then
                -- how fast it goes changes slowly, where it goes quickly; turning back, it first has to stop
                local tx, tz = m.dx * speed, m.dz * speed
                local want, now = math.sqrt(tx * tx + tz * tz), math.sqrt(m.vx * m.vx + m.vz * m.vz)
                local ux, uz = if now > 0.01 then m.vx / now else 0, if now > 0.01 then m.vz / now else 0
                if want > 0.01 then
                    local wx, wz = tx / want, tz / want
                    -- it walks first; a run needs room and a way that is kept
                    m.going = if now > 0.5 and ux * wx + uz * wz > 0.5 then (m.going or 0) + dt else 0
                    local far = dist(m, e)
                    if m.going < FT.runAfter or far < FT.runFree and wx * (e.x - m.x) + wz * (e.z - m.z) > -0.2 * far then
                        want = math.min(want, (FT.walk[1] + FT.walk[2] * C.frames[m.frame].speed) * speed / C.frames[m.frame].speed) -- slower still in a flood or behind a guard
                    end
                    if now < 0.5 then
                        ux, uz = wx, wz
                    else
                        want *= math.max(0, ux * wx + uz * wz)
                        local k = math.min(1, dt * 8)
                        ux, uz = unit(ux + (wx - ux) * k, uz + (wz - uz) * k)
                    end
                end
                now += (want - now) * math.min(1, dt * (if want > now then FT.gather else FT.settle))
                m.vx, m.vz = ux * now, uz * now
            end
            if not gone then move(m, m.vx * dt, m.vz * dt) end -- in the air only its flight moves it: a dash on top of it went through walls
            m.walk = math.sqrt(m.vx ^ 2 + m.vz ^ 2)
            m.step += m.walk * dt / 6
            local d = dist(m, e)
            if d < 16 and e.state ~= "Dive" and not gone and not (prey and t < prey.air and not ram) then
                local x, z = unit(m.x - e.x, m.z - e.z)
                move(m, x * (16 - d), z * (16 - d))
            end
            if not held(s, m) then around(s, m, dt) end
            if not gone then solid(s, m) end
            local aim = math.atan2(e.x - m.x, m.z - e.z) - m.yaw
            m.yaw += math.clamp(math.atan2(math.sin(aim), math.cos(aim)) * math.min(1, dt * 4), -dt * FT.swing, dt * FT.swing) -- eases in, so a turn that keeps up with a circling foe does not jerk
            if s.hazard and s.hazard.expire > t and dist(m, s.hazard) < 23 then
                hurt(s, m, 9 * dt, false)
            end
            if s.branch == "Pump" and dist(m, PUMP) < 18 then
                m.hp = math.min(m.max, m.hp + 20 * dt)
            end
            if s.saved < 3 and dist(m, s.rescue) < 19 then
                s.saved += 1
                s.bonus += 1
                s.rescue = { x = if s.saved == 1 then 87 else 0, z = if s.saved == 1 then 55 else -96 }
                note(s, "SƠ TÁN  /  " .. s.saved .. " • 3")
            end
            if toCart(s, m) < 45 then
                escort = true
            end
            if m.hp > 0 and (not nearest or dist(nearest, e) > d) then
                nearest = m
            end
        end
        if e.slip then
            local waiting = false
            for _, m in ipairs(s.mechs :: { any }) do
                waiting = waiting or m.late ~= nil
            end
            if not waiting then
                if e.state == "Recover" then
                    skid(s, e)
                end
                e.slip = false
            end
        end
        for j = #s.shots, 1, -1 do
            local shot = s.shots[j]
            if t >= shot.at then
                table.remove(s.shots, j)
                if shot.serial == s.serial then
                    strike(s, s.mechs[shot.i], shot)
                end
            end
        end
        if escort or (s.mode ~= 5 and (not s.convoy or t >= s.convoy.stall)) then
            s.cart = math.min(90, s.cart + dt * (if s.mode == 5 then 8 else 2))
        end
        if not nearest then
            -- The last blow may land as its pilot falls. A finished job is still finished.
            if e.hp <= 0 and s.wave == 5 and s.respawn == 0 then
                wave(s)
                if s.status ~= "Play" then
                    return
                end
            end
            if s.loss == 0 then
                s.loss = t + T.rescue
            end
            if t >= s.loss then
                finish(s, "Loss", "Đội mất tín hiệu • Đỡ sớm và sửa bằng H")
            end
            return
        end
        s.loss = 0
        if s.mode ~= 9 then
            if s.mode == 6 and t >= C.tune.survive then
                finish(s, "Win", "Tiếp viện đã đến")
                return
            end
            if t > (C.missions[s.mode].limit or T.limit) then
                finish(s, "Loss", "Hết thời gian")
                return
            end
            if e.hp > 0 and e.state ~= "Hold" and e.opened <= t and dist(e, CORE) < 52 then -- with its jaws full, or torn off its catch, it leaves the core alone
                s.core -= dt * 1.2
                s.leak += dt
            end
            if s.crisis > 0 then
                local secured = false
                for _, a in ipairs(s.mechs :: { any }) do
                    if a.hp > 0 and dist(a, STATION) < 23 then
                        secured = true
                    end
                end
                if secured then
                    s.crisis = 0
                    s.bonus += 1
                    note(s, "Đã khôi phục điện")
                elseif t >= s.crisis then
                    s.crisis = 0
                    s.failed += 1
                    s.core -= 13
                    note(s, "Trạm điện hỏng  /  -13%")
                end
            elseif t > s.nextCrisis and not raiding(s) and e.state == "Chase" and t > s.blackout and e.hp > 0 then
                s.nextCrisis = t + T.crisisEvery * C.tiers[s.tier].crisis
                if e.kind == 3 and e.turn % 2 == 0 and not s.add then
                    s.add = {
                        x = if nearest.x > 0 then -95 else 95,
                        z = -128,
                        expires = t + 30,
                        hp = 90,
                        step = 0,
                        yaw = math.pi,
                        hit = 0,
                        state = "Chase",
                        air = 0,
                        stun = 0,
                        kind = 1,
                    }
                    note(s, "Viện binh • Dùng E gần quái nhỏ để bảo vệ lõi")
                elseif not s.add and s.voting < t then
                    s.crisis = t + 23
                end
            end
            if s.add then
                local a = s.add
                local dx, dz = unit(-a.x, 144 - a.z)
                a.yaw = math.atan2(dx, -dz)
                move(a, dx * 11 * dt, dz * 11 * dt)
                a.step += dt * 2.4
                if a.hp <= 0 then
                    s.add = nil
                    s.bonus += 1
                    note(s, "Đã chặn viện binh")
                elseif a.z > 123 or t > a.expires then
                    s.leaks += 1
                    s.core -= 10
                    s.add = nil
                end
            end
            s.core = math.max(0, s.core)
            if s.core <= (if s.mode == 3 then 35 else 0) or (s.mode == 8 and s.leak >= 22) then
                finish(s, "Loss", "Lõi cảng thất thủ • Dẫn quái ra xa")
                return
            end
        end
        B.side(s)
        if e.poise > 0 and t - e.poiseAt > FT.poiseDelay then
            e.poise = math.max(0, e.poise - FT.poiseRegen * dt)
        end
        -- The rail cannon can cross a phase line without an arm strike.
        X.phase(s, e, note)
        convoyStep(s)
        if e.hp <= 0 then
            wave(s)
        else
            enemyStep(s, dt)
            if e.state == "Chase" and e.hp > 0 then around(s, e, dt) end
            if e.state ~= "Dive" and not flight(s, e) then solid(s, e) end
            for _, m in ipairs(s.mechs :: { any }) do -- a blow of this tick may have pushed one into a wall
                if not flight(s, m) then solid(s, m) end
            end
        end
    end
    function B.rail(s: any)
        if s.rail and s.wave == 5 and s.enemy.hp > 0 and s.status == "Play" then
            s.rail = false
            -- Plates still standing are broken by the team. No pilot gets the personal credit.
            for _, v in ipairs(s.enemy.plates :: { number }) do
                if v > 0 then
                    s.breaks += 1
                end
            end
            s.enemy.plates = { 0, 0, 0 }
            s.enemy.opened = s.t + 12
            s.enemy.hp = math.max(1, s.enemy.hp - s.enemy.max * 0.16)
            note(s, "PHÁO RAY  /  Lõi mở 12 giây")
        end
    end
    return B
end
