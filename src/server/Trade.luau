--!strict
-- One-for-one exchange of free, earned cores between two pilots of the same server.
-- Off by default. Switching it off stops new trades only, unfinished ones still recover.
--
-- Where the truth lives, for every UUID:
--   not in a trade: the owner's record. In a trade: "item:<uid>", locked by Journal.
--   The owner's copy carries lock = trade id from before the journal can touch the item until the
--   decision is settled, and every other inventory action refuses a locked item.
-- p.trades is the durable index: the same atomic write that locks a core also stores its trade id.
return function(I: any, J: any)
    local T: any = { enabled = false, countdown = 3, expire = 60, daily = 10 }
    local function key(uid: string): string
        return "item:" .. uid
    end

    -- ---------------------------------------------------------------- session
    -- Memory only. Any change raises rev and clears both confirmations.
    function T.session(now: number): any
        return { rev = 1, offer = {}, ok = {}, phase = "Offer", readyAt = 0, untilAt = now + T.expire }
    end
    function T.offer(s: any, side: number, item: any, now: number): string
        if s.phase == "Working" then
            return "Đang xử lý"
        end
        s.offer[side] = if item
            then { uid = item.uid, tier = item.tier, grade = item.grade, trait = item.trait, version = item.version }
            else nil
        s.rev += 1
        s.ok = {}
        s.phase = "Offer"
        s.untilAt = now + T.expire
        return ""
    end
    -- Both agree, a short pause, then both agree again on the same revision. Returns "Go" once.
    function T.confirm(s: any, side: number, rev: any, now: number): string
        if s.phase == "Working" then
            return "Đang xử lý"
        elseif rev ~= s.rev then
            return "Đề nghị đã thay đổi"
        elseif not (s.offer[1] and s.offer[2]) then
            return "Cần đủ hai món"
        elseif s.phase == "Count" and now < s.readyAt then
            return "Xem lại hai món"
        end
        s.ok[side] = true
        if not (s.ok[1] and s.ok[2]) then
            return "Chờ người kia"
        end
        s.ok = {}
        if s.phase == "Offer" then
            s.phase = "Count"
            s.readyAt = now + T.countdown
            return "Kiểm tra lần cuối"
        end
        s.phase = "Working"
        return "Go"
    end

    -- -------------------------------------------------------------- eligibility
    local function find(p: any, uid: string): (any, number)
        for i, v in ipairs(p.items :: { any }) do
            if v.uid == uid then
                return v, i
            end
        end
        return nil, 0
    end
    -- Reason a core may not be offered, or nil.
    function T.blocked(p: any, uid: any, version: any, now: number): string?
        local v = find(p, uid)
        if not v then
            return "Không có món này"
        elseif v.origin ~= "Earned" then
            return "Món đã khóa theo tài khoản"
        elseif v.lock then
            return "Món đang bị giữ"
        elseif v.equipped then
            return "Tháo món trước khi đổi"
        elseif version and v.version ~= version then
            return "Món đã thay đổi"
        end
        local day = math.floor(now / 86400)
        if p.traded and p.traded.day == day and p.traded.n >= T.daily then
            return "Đủ lượt đổi hôm nay"
        end
        return nil
    end

    -- --------------------------------------------------------------- execution
    -- side = { id, change(fn) -> boolean }. change applies fn to that pilot's record under its lease.
    local function hold(db: any, side: any, id: string, out: any, inn: string, now: number): boolean
        local copy: any = nil
        local ok = side.change(function(p: any)
            copy = nil
            if p.trades[id] then
                copy = table.clone(find(p, out.uid) or {})
                return ""
            end
            if T.blocked(p, out.uid, out.version, now) then
                return ""
            end
            local v = find(p, out.uid)
            v.lock = id
            p.trades[id] = { out = out.uid, inn = inn, at = now }
            copy = table.clone(v)
            return ""
        end)
        if not ok or not copy or copy.lock ~= id then
            return false
        end
        -- A hold or lock left by a finished trade is dead and may be replaced.
        local seen = db.read(key(out.uid)) or {}
        local dead: { [string]: boolean } = { [id] = true }
        for _, k in ipairs({ "held", "lock" }) do
            local by = seen[k]
            if by and not dead[by] then
                local other = db.read(by)
                if not other or not other.done then
                    return false
                end
                dead[by] = true
            end
        end
        local why = ""
        db.update(key(out.uid), function(v: any)
            why = ""
            if v == nil then
                v = { history = {} }
            elseif v.owner ~= side.id then
                why = "Owner"
                return nil
            elseif v.version > copy.version or (v.lock and not dead[v.lock]) or (v.held and not dead[v.held]) then
                why = "Busy"
                return nil
            end
            v.owner, v.held, v.lock = side.id, id, nil
            for _, k in ipairs({ "uid", "tier", "grade", "trait", "origin", "rerolls", "version" }) do
                v[k] = copy[k]
            end
            return v
        end)
        if why == "Owner" then
            -- The same UUID already belongs to somebody else. Freeze this copy for a manual check.
            side.change(function(p: any)
                local v = find(p, out.uid)
                if v and v.lock == id then
                    v.lock = "quarantine"
                end
                return ""
            end)
        end
        return why == ""
    end
    -- Brings one pilot's record in line with a finished decision. Safe to repeat.
    local function settle(db: any, side: any, id: string): boolean
        local j = db.read(id)
        if not j or not j.done then
            return false
        end
        local commit = j.decision == "Commit"
        local entry: any = nil
        if not side.change(function(p: any)
            entry = p.trades[id]
            return ""
        end) then
            return false
        end
        if not entry then
            return true
        end
        local back = if commit then entry.inn else entry.out
        local v = db.read(key(back))
        if commit and (not v or v.owner ~= side.id or v.held ~= id or v.lock) then
            return false
        end
        local ok = side.change(function(p: any)
            if not p.trades[id] then
                return ""
            end
            local own, at = find(p, entry.out)
            if commit then
                if own and own.lock == id then
                    table.remove(p.items, at)
                end
                if not find(p, entry.inn) then
                    table.insert(p.items, math.max(1, at), {
                        uid = v.uid, tier = v.tier, grade = v.grade, trait = v.trait,
                        origin = v.origin, rerolls = v.rerolls, version = v.version,
                    })
                end
                local day = math.floor(entry.at / 86400)
                if not p.traded or p.traded.day ~= day then
                    p.traded = { day = day, n = 0 }
                end
                p.traded.n += 1
            elseif own and own.lock == id then
                own.lock = nil
                if v and v.owner == side.id then
                    own.version = math.max(own.version, v.version)
                end
            end
            p.trades[id] = nil
            return ""
        end)
        if ok then
            db.update(key(back), function(x: any)
                if not x or x.held ~= id or x.owner ~= side.id then
                    return nil
                end
                x.held = nil
                return x
            end)
        end
        return ok
    end
    -- Runs a confirmed trade. Throws if storage fails: both records keep their pointer for recover().
    function T.run(db: any, id: string, a: any, b: any, one: any, two: any, now: number): string
        J.prepare(
            db,
            id,
            { uid = key(one.uid), owner = a.id, version = one.version },
            { uid = key(two.uid), owner = b.id, version = two.version },
            true
        )
        local first, second = { a, one, two.uid }, { b, two, one.uid }
        if one.uid > two.uid then
            first, second = second, first
        end
        local held = hold(db, first[1], id, first[2], first[3], now) and hold(db, second[1], id, second[2], second[3], now)
        local result = J.resume(db, id, not held)
        if result == "Quarantine" then
            return result
        end
        local x, y = settle(db, a, id), settle(db, b, id)
        return if x and y then result else "Pending"
    end
    -- Finishes everything this pilot was part of. An undecided trade becomes an abort.
    -- Returns how many are still open.
    function T.recover(db: any, side: any, trades: any): number
        local open = 0
        for id in pairs(table.clone(trades)) do
            J.deny(db, id)
            local result = J.resume(db, id, true)
            if result == "Quarantine" or not settle(db, side, id) then
                open += 1
            end
        end
        return open
    end
    return T
end
