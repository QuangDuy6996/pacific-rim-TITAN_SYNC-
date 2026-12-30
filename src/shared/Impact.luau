--!strict
-- What a blow does beyond hit points: where it met the body, which way it pushed, and whether the body keeps its feet.
-- The server runs these rules on plain tables; every client reads the same line of text and plays the same reaction. No engine types, no clock, no random numbers of the match.
return function(C: any): any
    local I: any = {}
    local T = C.tune.body
    I.stands = { "STABLE", "UNSTABLE", "STAGGER", "KNEEL", "FALLING", "GROUNDED", "RECOVERING" }
    I.classes = { "LIGHT", "MEDIUM", "HEAVY", "FALL" }

    -- way: how the force runs. through = away from the attacker, side = swept across, down = from above, up = from below, burst = from the middle outward.
    -- high: where it comes in, as a share of the body. speed: studs a second of what strikes.
    I.attacks = {
        Rush = { force = 46, way = "through", high = 0.55, speed = 62, weapon = "Horn" },
        Gore = { force = 36, way = "up", high = 0.5, speed = 48, weapon = "Claw" },
        Acid = { force = 22, way = "through", high = 0.75, speed = 80, weapon = "Acid" },
        Lash = { force = 38, way = "side", high = 0.3, speed = 90, weapon = "Tail" },
        Tail = { force = 52, way = "side", high = 0.25, speed = 95, weapon = "Tail" },
        Slam = { force = 46, way = "down", high = 0.85, speed = 70, weapon = "Claw" },
        Dive = { force = 58, way = "up", high = 0.4, speed = 85, weapon = "Horn" },
        Shock = { force = 40, way = "burst", high = 0.6, speed = 120, weapon = "Wave" },
        Crush = { force = 82, way = "down", high = 0.9, speed = 100, weapon = "Claw" },
        -- how a hold ends when nobody breaks it
        Clamp = { force = 58, way = "down", high = 0.8, speed = 60, weapon = "Claw" },
        BiteArm = { force = 44, way = "side", high = 0.6, speed = 70, weapon = "Jaw" },
        TailWrap = { force = 62, way = "side", high = 0.45, speed = 80, weapon = "Tail" },
    } :: { [string]: any }
    I.blows = {
        Left = { force = 30, way = "through", high = 0.78, speed = 46, weapon = "Fist" },
        Right = { force = 34, way = "through", high = 0.74, speed = 48, weapon = "Fist" },
        Echo = { force = 14, way = "side", high = 0.6, speed = 90, weapon = "Blade" },
        Gun = { force = 38, way = "through", high = 0.66, speed = 180, weapon = "Gun" },
        Pull = { force = 26, way = "up", high = 0.6, speed = 36, weapon = "Grip" },
        Pin = { force = 20, way = "through", high = 0.7, speed = 30, weapon = "Grip" },
        Finish = { force = 90, way = "through", high = 0.75, speed = 80, weapon = "Fist" },
        Burst = { force = 78, way = "burst", high = 0.65, speed = 160, weapon = "Gun" },
        Rail = { force = 95, way = "through", high = 0.6, speed = 900, weapon = "Rail" },
        Pylon = { force = 60, way = "side", high = 0.5, speed = 60, weapon = "Wall" },
    } :: { [string]: any }
    -- Height of a part over the ground and how far it stands from the middle line, in shares of the body's height.
    I.at = {
        Head = { 0.93, 0 }, Eyes = { 0.94, 0.03 }, Jaw = { 0.86, 0 }, Neck = { 0.84, 0 }, Chest = { 0.72, 0 }, Reactor = { 0.7, 0 }, Back = { 0.72, 0 }, Pelvis = { 0.5, 0 }, Tail = { 0.35, 0 },
        Shoulder = { 0.8, 0.2 }, Arm = { 0.68, 0.24 }, Forearm = { 0.52, 0.24 }, Hand = { 0.4, 0.24 }, Claw = { 0.35, 0.26 }, Leg = { 0.38, 0.09 }, Knee = { 0.26, 0.1 }, Foot = { 0.05, 0.11 }, Wing = { 0.75, 0.3 },
    } :: { [string]: { number } }
    I.tall = 27
    local GROUP = {
        arm = { "Shoulder", "Arm", "Forearm", "Shoulder", "Forearm" }, leg = { "Knee", "Leg", "Pelvis", "Knee", "Leg" }, chest = { "Chest", "Head", "Chest", "Head", "Reactor" },
    } :: { [string]: { string } }
    local ONE = { Head = true, Eyes = true, Jaw = true, Neck = true, Chest = true, Reactor = true, Back = true, Pelvis = true, Tail = true } :: { [string]: boolean }

    local function unit(x: number, z: number): (number, number)
        local d = math.sqrt(x * x + z * z)
        if d < 1e-3 then return 0, -1 end
        return x / d, z / d
    end
    -- forward is (sin yaw, -cos yaw), right is (cos yaw, sin yaw)
    function I.turn(x: number, z: number, yaw: number): (number, number)
        local c, s = math.cos(yaw), math.sin(yaw)
        return x * c + z * s, x * s - z * c -- to the right, forward
    end
    -- "arm" and a side tell which part of a mech was met. n turns through the parts of a group.
    function I.partOf(group: string, n: number, left: boolean, behind: boolean): string
        local list = GROUP[group] or GROUP.chest
        local name = list[n % #list + 1]
        if behind and (name == "Chest" or name == "Reactor") then return "Back" end
        return if ONE[name] then name else (if left then "Left" else "Right") .. name
    end
    -- The books know parts that nobody sees from outside.
    local SEEN = { Visor = "Eyes", CoolingSystem = "Back", HydraulicSystem = "Pelvis", WeaponLeft = "LeftForearm", WeaponRight = "RightForearm" } :: { [string]: string }
    function I.seen(part: string): string
        return SEEN[part] or part
    end
    function I.plain(part: string): (string, string) -- "LeftKnee" -> "Knee", "L"
        if string.sub(part, 1, 4) == "Left" then return string.sub(part, 5), "L" end
        if string.sub(part, 1, 5) == "Right" then return string.sub(part, 6), "R" end
        return part, ""
    end

    -- One contact. spec is a row of I.attacks or I.blows; hand: 1 when the blow comes from the attacker's right arm, -1 from its left, 0 from the middle.
    function I.contact(id: number, by: number, to: number, from: any, target: any, kind: string, spec: any, part: string, force: number, hand: number): any
        local dx, dz = unit(target.x - from.x, target.z - from.z)
        local right, ahead = I.turn(-dx, -dz, target.yaw) -- where the attacker stands, seen from the target
        local px, pz, py = dx, dz, 0 -- which way the target is pushed
        if spec.way == "side" then
            local k = if hand ~= 0 then hand elseif id % 2 == 0 then 1 else -1
            px, pz = unit(dx * 0.35 - dz * k, dz * 0.35 + dx * k)
        elseif spec.way == "down" then
            px, pz, py = dx * 0.5, dz * 0.5, -0.85
        elseif spec.way == "up" then
            px, pz, py = dx * 0.8, dz * 0.8, 0.6
        elseif hand ~= 0 then -- a fist from the right arm drives to the left as well
            px, pz = unit(dx + dz * 0.35 * hand, dz - dx * 0.35 * hand)
        end
        local name, side = I.plain(part)
        local at = I.at[name] or I.at.Chest
        local tall = target.tall or I.tall
        local out = at[2] * tall * (if side == "L" then -1 elseif side == "R" then 1 else 0)
        local lx, lz = out + right * 0.12 * tall, ahead * 0.14 * tall
        local c, s = math.cos(target.yaw), math.sin(target.yaw)
        local fx, fz = I.turn(px, pz, target.yaw)
        local rush = math.sqrt((from.vx or 0) ^ 2 + (from.vz or 0) ^ 2)
        return {
            id = id, by = by, to = to, kind = kind, weapon = spec.weapon, part = part,
            x = target.x + lx * c + lz * s, y = at[1] * tall, z = target.z + lx * s - lz * c, -- in the arena
            lx = lx, ly = at[1] * tall, lz = lz, -- seen from the target: right, up, forward
            px = fx, py = py, pz = fz, -- the push, seen from the target
            speed = spec.speed + rush, force = force, armor = "WHOLE", stand = "STABLE", class = "LIGHT", result = "hit",
        }
    end

    -- ---- balance of a mech -------------------------------------------------------------------------------------------------------------
    function I.new(m: any)
        m.stand, m.standAt, m.standBy, m.steady = "STABLE", 0, 0, 0
        m.sway, m.swayAt, m.falls = 0, 0, 0
        m.blow = ""
        m.catch, m.finish, m.freeTill = "", "", 0 -- what it holds, how it ends a foe, when it may be held again
        m.lost, m.knee, m.lostAt = "", "", -9 -- "ArmL": torn off for this match; "L": that knee is broken until somebody repairs it
        m.worn = { ArmL = 0, ArmR = 0, LegL = 0, LegR = 0 }
    end
    local function set(m: any, stand: string, t: number, long: number)
        if m.stand ~= stand then m.stand, m.standAt = stand, t end
        m.standBy = t + long
    end
    function I.down(m: any): boolean
        return m.stand == "FALLING" or m.stand == "GROUNDED" or m.stand == "RECOVERING"
    end
    -- How hard this body takes a push right now.
    function I.give(m: any, b: any, t: number, blocked: boolean): number
        local n = 10 / (C.frames[m.frame].mass or 10)
        if blocked then n *= T.guard end
        if m.pending then n *= T.open end -- one foot and one arm are already on their way
        if m.dash > t or m.walk > 26 then n *= T.moving end
        local behind = b.pz -- pushed forward: it came from behind
        n *= if behind > 0.45 then T.behind elseif math.abs(b.px) > 0.7 then T.aside else 1
        if m.leg < 30 then n *= T.lame end
        if (m.lost or "") ~= "" then n *= T.maimed end
        if m.boost > t then n *= T.boost end
        return n
    end
    -- Returns the class of the reaction. Nothing is taken from hit points here.
    function I.hit(m: any, b: any, t: number, blocked: boolean): string
        if I.down(m) then
            b.stand, b.class = m.stand, "LIGHT"
            return "LIGHT"
        end
        local steady = m.steady > t
        local add = b.force * I.give(m, b, t, blocked) * (if steady then T.held else 1)
        m.sway, m.swayAt = m.sway + add, t
        if steady or m.hp <= 0 then m.sway = math.min(m.sway, T.kneel - 1) end
        local class = "LIGHT"
        if m.sway >= T.fall then
            class = "FALL"
            m.sway, m.falls = 0, m.falls + 1
            set(m, "FALLING", t, T.falling)
            m.reel = math.max(m.reel, m.standBy)
        elseif m.sway >= T.kneel then
            class = "HEAVY"
            set(m, "KNEEL", t, T.kneeling)
            m.reel = math.max(m.reel, m.standBy)
        elseif add >= T.stagger or (m.sway >= T.kneel * 0.7 and add >= T.stagger * 0.5) then
            class = if add >= T.heavy then "HEAVY" else "MEDIUM"
            set(m, "STAGGER", t, C.tune.fight.hitstun)
        elseif m.sway >= T.unstable then
            set(m, "UNSTABLE", t, 0.6)
        end
        b.stand, b.class = m.stand, class
        return class
    end
    -- ---- limbs ------------------------------------------------------------------------------------------------------------------------
    local LIMB = { Shoulder = "Arm", Arm = "Arm", Forearm = "Arm", Hand = "Arm", Leg = "Leg", Knee = "Leg", Foot = "Leg" } :: { [string]: string }
    function I.limb(part: string): string? -- "LeftForearm" -> "ArmL"
        local name, side = I.plain(part)
        return if LIMB[name] and side ~= "" then LIMB[name] .. side else nil
    end
    I.lostName = { ArmL = "TAY TRÁI", ArmR = "TAY PHẢI", Tail = "ĐUÔI" } :: { [string]: string }
    -- After I.hit. share: what the blow took, as a share of the whole hull. Returns what is lost now: "ArmL", "ArmR", "KneeL", "KneeR" or nil.
    -- One arm a match at most, and never from behind a guard: a pilot always keeps a way to fight and to defend.
    function I.maim(m: any, b: any, t: number, share: number, blocked: boolean): string?
        local limb = I.limb(b.part)
        if not limb then return nil end
        m.worn[limb] += share * (if blocked then 0.5 else 1)
        if blocked or m.hp <= 0 or m.boost > t then return nil end
        local side = string.sub(limb, 4)
        if limb == "ArmL" or limb == "ArmR" then
            if m.lost == "" and m.worn[limb] >= T.armWorn and m.hp < m.max * T.armHull then
                m.lost = limb
                return limb
            end
        elseif m.knee == "" and m.worn[limb] >= T.kneeWorn and m.hp < m.max * T.kneeHull then
            m.knee = side
            m.leg = math.min(m.leg, 20) -- limps and cannot dash until it is repaired
            if not I.down(m) then
                set(m, "KNEEL", t, T.kneeTime)
                m.reel = math.max(m.reel, t + T.kneeling)
            end
            return "Knee" .. side
        end
        return nil
    end
    function I.mended(m: any) -- the crew in the field: a knee can be set, an arm is gone
        m.knee = ""
        m.worn.LegL, m.worn.LegR = 0, 0
        if m.lost ~= "ArmL" then m.worn.ArmL = 0 end
        if m.lost ~= "ArmR" then m.worn.ArmR = 0 end
    end
    function I.has(lost: string?, limb: string): boolean
        return lost ~= nil and lost ~= "" and string.find(lost, limb, 1, true) ~= nil
    end
    -- The foe. target: 1 chest, 2 legs, 3 tail. Only what goes into a limb without armour counts. tail: it has one. boss: it carries more.
    function I.sever(e: any, target: number, left: boolean, dealt: number, tail: boolean, boss: boolean): string?
        if e.hp <= 0 then return nil end
        local limb = if target == 3 and tail then "Tail" elseif target == 2 then (if left then "ArmL" else "ArmR") else nil
        if not limb or I.has(e.lost, limb) or (limb ~= "Tail" and I.has(e.lost, "Arm")) then return nil end
        e.worn[limb] = (e.worn[limb] or 0) + dealt / e.max
        if e.worn[limb] < (if limb == "Tail" then T.tailCut else T.limbCut) * (if boss then T.bossCut else 1) then return nil end
        e.lost = if e.lost == "" then limb else e.lost .. " " .. limb
        return limb
    end

    -- ---- holds ------------------------------------------------------------------------------------------------------------------------
    -- A foe that lands one of these does not let go. One text tells every client: number;kind;mech;side;from;until;pulls needed;pulls made;state
    -- state: HOLD, then exactly one of BROKEN (both arms tore it open), REVERSED (guard at the right moment), SHOT (cannon against the body), THROWN (nobody broke it), CUT (the foe was stopped).
    I.grabs = { { Gore = "Clamp" }, { Gore = "BiteArm", Lash = "TailWrap" }, { Gore = "BiteArm", Slam = "BiteArm", Tail = "TailWrap" } } :: { { [string]: string } }
    I.holdName = { Clamp = "BỊ KẸP VAI", BiteArm = "BỊ CẮN GIỮ TAY", TailWrap = "BỊ ĐUÔI QUẤN" } :: { [string]: string }
    function I.grab(e: any, m: any, i: number, t: number): any?
        local kind = I.grabs[e.kind] and I.grabs[e.kind][e.attack]
        if not kind or m.hp <= 0 or t < (m.freeTill or 0) or I.down(m) or m.stand == "KNEEL" or (e.grabs or 0) % 2 == 1 then return nil end
        if kind == "TailWrap" and I.has(e.lost, "Tail") then return nil end
        local maimed = (m.lost or "") ~= ""
        if kind == "BiteArm" and maimed then kind = "Clamp" end -- it never takes the only arm a pilot has left
        local right = I.turn(e.x - m.x, e.z - m.z, m.yaw)
        local side = if kind ~= "BiteArm" then "" elseif math.abs(right) > 4 then (if right < 0 then "L" else "R") else (if e.turn % 4 < 2 then "L" else "R")
        return {
            kind = kind, i = i, side = side, at = t, by = t + T.holdTime, pulls = 0, last = "", lastAt = t, tried = false,
            need = T.holdPulls + (if e.kind == 3 then 1 else 0) + (if maimed or m.arm < 30 then 1 else 0),
        }
    end
    -- One press of Left or Right by whoever sits there. True: the hold is torn open.
    function I.tug(h: any, key: string, t: number): boolean
        if t < h.at + T.holdFirst or (h.last == key and t - h.lastAt < T.holdSame) or t - h.lastAt < 0.07 then return false end
        h.last, h.lastAt = key, t
        h.pulls += 1
        return h.pulls >= h.need
    end
    -- A guard raised while held; lag: what the pilot's own link adds. True: the hold is turned round.
    function I.reverse(h: any, t: number, lag: number): boolean
        if h.tried or t < h.at + T.holdFirst then return false end
        h.tried = true
        return t - lag >= h.at + T.turnFrom and t - lag <= h.at + T.turnTo
    end
    function I.gunFree(h: any): boolean -- the cannon sits in the right arm
        return h.side ~= "R" and h.kind ~= "Clamp"
    end
    local function short(n: number): string
        return tostring(math.floor(n * 100 + 0.5) / 100)
    end
    function I.holdText(n: number, h: any, state: string): string
        return table.concat({ tostring(n), h.kind, tostring(h.i), if h.side == "" then "-" else h.side, short(h.at), short(h.by), tostring(h.need), tostring(math.min(h.pulls, h.need)), state }, ";")
    end
    function I.readHold(text: string?): any?
        if type(text) ~= "string" then return nil end
        local n, kind, i, side, at, by, need, pulls, state = string.match(text, "^(%d+);(%a+);(%d+);([LR%-]);([%d%.]+);([%d%.]+);(%d+);(%d+);(%u+)$")
        if not n then return nil end
        return { n = tonumber(n), kind = kind, i = tonumber(i), side = if side == "-" then "" else side, at = tonumber(at), by = tonumber(by), need = tonumber(need), pulls = tonumber(pulls), state = state }
    end
    -- ---- who lifts whom -------------------------------------------------------------------------------------------------------------------
    -- 1: just enough to carry the other body off its feet. Both sides are judged by the same things: mass, footing, arms, legs, strength, heat, the way they stand.
    function I.load(k: number): number -- a foe of many tons is not many times as hard to turn over: it is taken off its feet, not carried
        return (C.foes[k].mass or 1) ^ T.massPower
    end
    function I.lift(m: any, e: any, t: number): number
        local might = (C.frames[m.frame].mass or 10) / 10
        local weak = m.arm < 30
        if (m.lost or "") ~= "" then might *= if weak then 0.35 else T.liftOneArm elseif weak then might *= 0.75 end
        if (m.knee or "") ~= "" then might *= 0.65 elseif m.leg < 25 then might *= 0.78 end
        might *= 0.8 + 0.2 * math.min(1, m.energy / 40)
        if m.mode == "Hot" or m.mode == "Vent" or m.mode == "Lock" then might *= 0.75 end
        if m.boost > t or m.od > t then might *= 1.15 end
        if m.stand == "STAGGER" or m.stand == "UNSTABLE" then might *= 0.88 elseif m.stand == "KNEEL" or I.down(m) then might *= 0.4 end
        local right, ahead = I.turn(m.x - e.x, m.z - e.z, e.yaw)
        if ahead < -math.abs(right) then might *= 1.15 end -- from behind
        might *= 1 + 0.2 * math.clamp((m.walk - 12) / 40, 0, 1) -- the run-up goes into it
        local load = I.load(e.kind)
        if e.limp > t or I.has(e.lost, "Arm") then load *= 0.88 end
        if e.poise > 0 and e.poiseMax and e.poise > e.poiseMax * 0.6 then load *= 0.92 end
        if e.hp < e.max * 0.35 then load *= 0.9 end
        return might / load
    end
    function I.heave(e: any, m: any): number -- the foe's side of it
        local might = I.load(e.kind) * (if I.has(e.lost, "Arm") then 0.75 else 1) * (if e.phase >= 3 then 1.1 else 1)
        return might / ((C.frames[m.frame].mass or 10) / 10) * (if I.down(m) or (m.knee or "") ~= "" then 1.15 else 1)
    end
    function I.topple(m: any, t: number) -- it goes down with what it could not hold
        m.sway, m.falls = 0, m.falls + 1
        set(m, "FALLING", t, T.falling)
        m.reel = math.max(m.reel, m.standBy)
    end
    -- Which motion a punch becomes, by what is really there. Only the picture: harm, reach and time stay those of the key.
    -- Named by the server, so that every client and the place where the blow lands agree. "" = the machine's own chain (client MechActs).
    -- one row for each frame that has a model; { left hand's key, right hand's key }
    I.forms = {
        { Down = { "Stomp", "GroundPunch" }, Counter = { "Counter", "Counter" }, Dash = { "Shoulder", "Shoulder" }, Run = { "RunningPunch", "RunningPunch" }, Side = { "Backhand", "SideKick" }, Close = { "Elbow", "Knee" } },
        { Down = { "Stomp", "SlashHeavy" }, Counter = { "Thrust", "Thrust" }, Dash = { "Shoulder", "Shoulder" }, Run = { "Thrust", "RunningPunch" }, Side = { "SlashFlat", "SideKick" }, Close = { "Knee", "Elbow" } },
        { Down = { "Stomp", "GroundPunch" }, Counter = { "Push", "Push" }, Dash = { "BodyCheck", "BodyCheck" }, Run = { "Shoulder", "Shoulder" }, Side = { "Backhand", "Backhand" }, Close = { "Push", "Knee" } },
        { Down = { "Stomp", "Stomp" }, Counter = { "Counter", "Counter" }, Dash = { "Shoulder", "Shoulder" }, Run = { "FrontKick", "FrontKick" }, Side = { "SideKick", "SideKick" }, Close = { "Knee", "Elbow" } },
    } :: { [number]: { [string]: { string } } }
    I.legs = { Knee = true, FrontKick = true, SideKick = true, Stomp = true } :: { [string]: boolean }
    local BODIES = { Shoulder = true, BodyCheck = true } :: { [string]: boolean }
    -- key: "Left" or "Right". step: place in the chain. counter: the window after a parry or a dodge is open.
    function I.form(m: any, e: any, key: string, step: number, counter: boolean, t: number): string
        local rows = I.forms[m.frame]
        if not rows or m.stand == "GROUNDED" or m.stand == "KNEEL" or m.stand == "RECOVERING" then return "" end
        local ex, ez = e.x - m.x, e.z - m.z
        local far = math.sqrt(ex * ex + ez * ez)
        local dx, dz = unit(ex, ez)
        local down = e.stun > t and (e.fell or -9) > t - 6 and t - (e.fell or -9) > 0.25 and (e.air or 0) <= t -- it lies; not: it is still on its way down
        if step >= 3 and not down then return "" end -- the last of a chain is the machine's own
        local right, ahead = I.turn(dx, dz, m.yaw)
        local closing = (m.vx or 0) * dx + (m.vz or 0) * dz
        local why = if down then "Down" elseif counter and step <= 1 then "Counter" elseif t - m.dash < 0.4 and m.dash > 0 and closing > 0 then "Dash"
            elseif math.abs(right) > math.max(0, ahead) * 1.2 and far < 30 then "Side" elseif far < 19 then "Close" elseif closing > 13 then "Run" else ""
        local row = rows[why]
        if not row then return "" end
        local name = row[if key == "Left" then 1 else 2]
        if I.legs[name] then
            -- not at the boss: its head hangs before its breast, a sole does not come under it. Not from afar: a leg is no spear.
            return if e.kind ~= 3 and far < 31 and m.leg >= 40 and (m.knee or "") == "" and m.stand ~= "STAGGER" then name else "" -- a leg that hardly carries does not kick, nor stand alone
        end
        local lost = m.lost or ""
        return if lost == "" or BODIES[name] or (name ~= "Push" and lost ~= (if key == "Left" then "ArmL" else "ArmR")) then name else ""
    end
    -- What a pilot holds with F, and what the finisher becomes, by what is really there.
    function I.catch(e: any): string
        if e.kind == 1 and e.state == "Wind" and (e.attack == "Gore" or e.attack == "Slam" or e.attack == "Crush") then return "CatchClaw" end
        return if e.kind ~= 1 then "JawLock" else "ShoulderHold"
    end
    -- open: { ground, air, wall, wet, two, sync }
    function I.finisher(m: any, open: any): string
        if (m.lost or "") ~= "" then return "OneArm" end
        if open.air then return "Aerial" end
        if open.wall then return "Wall" end
        if open.ground then return "Ground" end
        if open.wet then return "Ocean" end
        if open.two and m.sync >= 70 then return "DualPilot" end
        return ({ "Plasma", "Blade", "Heavy", "Rocket" })[m.frame] or "Heavy"
    end

    -- The dash of somebody on the ground: rolls out and is up before the slow way would be half done.
    function I.roll(m: any, t: number)
        set(m, "RECOVERING", t, T.rolling)
        m.quick = true
        m.reel = m.standBy
        m.steady = m.standBy + T.immune
    end
    function I.step(m: any, t: number, dt: number)
        if m.hp <= 0 then
            if m.stand ~= "GROUNDED" and not (m.stand == "FALLING" and t < m.standBy) then
                if m.stand == "FALLING" then set(m, "GROUNDED", t, 0) else set(m, "FALLING", t, T.falling) end
            end
            m.sway, m.wreck = 0, true
            return
        end
        if m.wreck then -- brought back by another crew: it has to stand up first
            m.wreck, m.quick = nil, false
            set(m, "RECOVERING", t, T.recovering)
            m.reel = m.standBy
            m.steady = m.standBy + T.immune
        end
        if t - m.swayAt > T.delay then m.sway = math.max(0, m.sway - T.regain * dt) end
        if m.stand == "STABLE" or t < m.standBy then return end
        if m.stand == "FALLING" then
            set(m, "GROUNDED", t, T.grounded)
        elseif m.stand == "GROUNDED" then
            if m.pending or m.guard > t then return end -- fights on where it lies
            m.quick = false
            set(m, "RECOVERING", t, T.recovering)
            m.reel = m.standBy
            m.steady = m.standBy + T.immune
        elseif m.stand == "RECOVERING" then
            set(m, "STABLE", t, 0)
        else
            set(m, if m.sway >= T.unstable then "UNSTABLE" else "STABLE", t, 0)
        end
    end

    -- ---- one line of text a blow ---------------------------------------------------------------------------------------------------------
    local FIELDS = { "id", "by", "to", "kind", "weapon", "part", "class", "stand", "armor", "result", "force", "speed", "x", "y", "z", "lx", "ly", "lz", "px", "py", "pz" }
    I.fields = FIELDS
    local WORDS = { kind = true, weapon = true, part = true, class = true, stand = true, armor = true, result = true } :: { [string]: boolean }
    function I.text(b: any): string
        local out = {}
        for i, f in ipairs(FIELDS) do
            local v = b[f]
            out[i] = if WORDS[f] then v elseif f == "px" or f == "py" or f == "pz" then tostring(math.floor(v * 100 + 0.5) / 100) elseif i <= 3 then tostring(v) else tostring(math.floor(v * 10 + 0.5) / 10)
        end
        return table.concat(out, ";")
    end
    function I.read(text: string?): any?
        if type(text) ~= "string" or text == "" then return nil end
        local b, i = {} :: any, 0
        for v in string.gmatch(text, "[^;]+") do
            i += 1
            local f = FIELDS[i]
            if not f then return nil end
            if WORDS[f] then
                b[f] = v
            else
                local n = tonumber(v)
                if not n or n ~= n then return nil end
                b[f] = n
            end
        end
        return if i == #FIELDS then b else nil
    end
    return I
end
