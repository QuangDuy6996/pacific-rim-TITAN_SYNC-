--!strict
-- LEVIATHAN: health phases and the two-arm counter. Numbers live in Config.boss.
return function(C: any)
    local X: any = {}
    local K = C.boss
    -- The cannon arm and the right fist belong to the Right seat; Solo has both.
    local STRIKER: { [string]: boolean } = { Gun = true, Right = true, Burst = true }

    function X.init(e: any)
        e.since = 0
        e.struck = false
        e.exposed = false
        e.tender, e.tenderUntil = 0, 0
    end

    -- A blow of the boss is over. In the last phase its core stands open instead (Battle).
    function X.spent(s: any, e: any, note: (any, string) -> ())
        local part = K.tender.after[e.attack]
        if e.kind ~= 3 or e.phase == 3 or not part or (part == 3 and string.find(e.lost, "Tail", 1, true)) then return end
        e.tender, e.tenderUntil = part, s.t + K.tender.time
        note(s, K.tender.text[part])
    end
    function X.soft(e: any, part: number, t: number): boolean
        return e.tender == part and e.tenderUntil > t
    end

    -- Crush cannot be interrupted by pins, parries or stagger: only the two-arm counter.
    function X.locked(e: any): boolean
        return e.kind == 3 and e.state == "Wind" and e.attack == "Crush"
    end

    function X.due(s: any, e: any): boolean
        if e.kind ~= 3 or s.crisis > s.t then
            return false
        end
        -- Never demand the counter while a squad mate is down and waiting for rescue.
        for _, m in ipairs(s.mechs :: { any }) do
            if m.hp <= 0 and m.revive > s.t then
                return false
            end
        end
        local every = K.crush.every[e.phase]
        return every > 0 and e.since >= every - 1
    end

    function X.wound(s: any, e: any, note: (any, string) -> ())
        if e.kind ~= 3 then
            return
        end
        e.struck, e.exposed = false, false
        if e.attack == "Crush" then
            e.since = 0
            note(s, "KHE NỨT NGHIỀN  /  Một tay giữ khiên Q • Một tay bắn lõi E")
        else
            e.since += 1
        end
    end

    function X.tick(s: any, e: any, note: (any, string) -> ())
        if X.locked(e) and not e.exposed and s.t >= e.untilAt - K.crush.expose then
            e.exposed = true
            e.opened = math.max(e.opened, e.untilAt)
            note(s, "LÕI NỨT  /  Bắn E và giữ khiên Q")
        end
    end

    function X.hit(s: any, e: any, key: string, note: (any, string) -> ())
        if X.locked(e) and e.exposed and not e.struck and STRIKER[key] then
            e.struck = true
            note(s, "TRÚNG LÕI  /  Giữ khiên trong vòng đỏ")
        end
    end

    -- At impact: the core was hit and at least one chassis inside the blast is braced.
    function X.resolve(s: any, e: any, note: (any, string) -> ()): boolean
        if not (X.locked(e) and e.struck) then
            return false
        end
        local t = s.t
        local braced = false
        for _, m in ipairs(s.mechs :: { any }) do
            if m.hp > 0 and m.guard > t and (m.x - e.tx) ^ 2 + (m.z - e.tz) ^ 2 <= e.radius ^ 2 then
                braced = true
                m.sync = math.min(100, m.sync + 12)
                local stat = s.stats[m.defender]
                if stat then
                    stat.block += 1
                end
            end
        end
        if not braced then
            return false
        end
        e.struck, e.exposed = false, false
        e.state = "Stun"
        e.stun = t + K.crush.stagger
        e.immune = e.stun + C.tune.fight.bossImmune
        e.ready = e.stun + 0.8
        e.opened = t + K.crush.open
        e.hp = math.max(1, e.hp - math.floor(e.max * K.crush.bonus))
        s.fx += 1
        note(s, "ĐỒNG BỘ PHÁ NGHIỀN  /  Lõi mở, dồn đòn")
        return true
    end

    function X.phase(s: any, e: any, note: (any, string) -> ())
        if e.kind ~= 3 or e.hp <= 0 then
            return
        end
        local t = s.t
        local old = e.plates
        while e.phase < #K.phases and e.hp <= e.max * K.phases[e.phase + 1] do
            e.phase += 1
            local plates = {}
            for i, v in ipairs(K.plates[e.phase] :: { number }) do
                -- Parts broken earlier grow back weaker, so armour work is never wasted.
                plates[i] = if old[i] <= 0 then math.floor(v * K.scar) else v
            end
            e.plates = plates
            e.poise, e.poiseMax = 0, K.poise[e.phase]
            e.since = 0
            e.struck, e.exposed = false, false
            e.tender = 0
            e.unblockable = false
            e.hopUntil = 0
            e.air = 0
            -- The roar cancels the current wind-up and gives both sides a breath.
            e.state = "Recover"
            e.stun = 0
            e.immune = t + K.roar
            e.untilAt = t + K.roar
            e.ready = t + K.roar + 0.5
            s.hazard = nil
            note(s, "LEVIATHAN   //   PHA 0" .. e.phase .. " • " .. K.names[e.phase])
        end
    end

    return X
end
