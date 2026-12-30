--!strict
-- Versioned pilot records with a session lease. Pure logic over one atomic call:
-- db.update(key, fn) runs fn on the current value and writes its result, nil means leave alone.
-- db.update may throw after the write landed, so every change here is safe to repeat.
return function(C: any, I: any)
    local Rec: any = { ttl = 150, renew = 60 }
    local function key(id: any): string
        return "pilot:" .. id
    end
    Rec.key = key
    local function deep(v: any): any
        if type(v) ~= "table" then
            return v
        end
        local out = {}
        for k, x in pairs(v) do
            out[k] = deep(x)
        end
        return out
    end
    Rec.deep = deep
    local function count(n: any): boolean
        return type(n) == "number" and n == n and n >= 0 and n < 1e12 and n % 1 == 0
    end

    -- ---------------------------------------------------------------- options
    -- Order matches Keybinds.list() on the client. Values are KeyCode numbers.
    Rec.binds = { 113, 304, 101, 102, 114, 120, 104, 107, 98, 122, 118, 106, 121, 116, 108 }
    -- WASD, G, C, Tab, Enter, Esc, 1, 2 belong to movement, Sync, Emergency and menus.
    local RESERVED = { [119] = true, [97] = true, [115] = true, [100] = true, [103] = true, [99] = true, [9] = true, [13] = true, [27] = true, [49] = true, [50] = true }
    -- name, fallback, highest value. Zero or one unless a range is given.
    Rec.options = {
        { "reduceFx", 0, 1, 0 },
        { "subtitles", 1, 1, 0 },
        { "hold", 0, 1, 0 },
        { "hand", 0, 1, 0 },
        { "lite", 1, 1, 0 },
        { "scale", 2, 3, 1 },
        { "lang", 1, 2, 1 },
        { "sense", 2, 3, 1 }, -- 070: how quickly a stick or a drag turns the lens
        { "rumble", 1, 1, 0 }, -- 070: the pad shakes
        { "side", 0, 1, 0 }, -- 070: the readout of the machine on the right
    }
    local PREFS = { Solo = true, Left = true, Right = true }
    local function bindable(n: any): boolean
        return count(n) and n > 0 and n < 1000 and not RESERVED[n]
    end
    -- Anything unknown or out of range falls back to its default, one field at a time.
    function Rec.prefs(raw: any): any
        local src = if type(raw) == "table" then raw else {}
        local out: any = { binds = table.clone(Rec.binds) }
        for _, o in ipairs(Rec.options) do
            local v = src[o[1]]
            out[o[1]] = if count(v) and v >= o[4] and v <= o[3] then v else o[2]
        end
        if type(src.binds) == "table" then
            local seen, ok = {}, true
            for i = 1, #Rec.binds do
                local v = src.binds[i]
                ok = ok and bindable(v) and not seen[v]
                if not ok then
                    break
                end
                seen[v] = true
            end
            if ok then
                for i = 1, #Rec.binds do
                    out.binds[i] = src.binds[i]
                end
            end
        end
        out.frame = if count(src.frame) and C.frames[src.frame] then src.frame else 1
        local function kit(v: any): number
            return if count(v) and v < 64 and C.costOf(v) <= C.frames[out.frame].mass then v else 0
        end
        out.kit = kit(src.kit)
        out.saveKit = if count(src.saveKit) and src.saveKit < 64 then src.saveKit else 0
        out.role = if count(src.role) and C.roles[src.role] then src.role else 1
        out.pref = if PREFS[src.pref] then src.pref else "Solo"
        return out
    end
    function Rec.setOption(prefs: any, i: any, value: any): boolean
        local o = Rec.options[i]
        if not o or not count(value) or value < o[4] or value > o[3] then
            return false
        end
        prefs[o[1]] = value
        return true
    end
    -- Action 0 restores every default. A key already in use trades places with the old one.
    function Rec.setBind(prefs: any, action: any, code: any): boolean
        if action == 0 then
            prefs.binds = table.clone(Rec.binds)
            return true
        end
        if not Rec.binds[action] or not bindable(code) then
            return false
        end
        local other = table.find(prefs.binds, code)
        if other then
            prefs.binds[other] = prefs.binds[action]
        end
        prefs.binds[action] = code
        return true
    end

    -- -------------------------------------------------------------- migration
    local function goodItem(v: any): boolean
        return type(v) == "table"
            and type(v.uid) == "string"
            and count(v.tier) and I.tiers[v.tier] ~= nil
            and count(v.grade) and I.grades[v.grade] ~= nil
            and (v.origin == "Earned" or v.origin == "Bound")
            and count(v.version) and count(v.rerolls)
    end
    -- First problem found in a current record, or nil.
    function Rec.check(p: any): string?
        for _, k in ipairs({ "credits", "scrap", "wins", "solo", "weekly", "week" }) do
            if not count(p[k]) then
                return "Sai số liệu " .. k
            end
        end
        for _, k in ipairs({ "items", "bonds", "mastery", "codex", "receipts", "legacy", "trades", "aside" }) do
            if type(p[k]) ~= "table" then
                return "Thiếu mục " .. k
            end
        end
        local seen = {}
        for _, v in ipairs(p.items) do
            if not goodItem(v) or seen[v.uid] then
                return "Vật phẩm không hợp lệ"
            end
            seen[v.uid] = true
        end
        return nil
    end
    -- Steps are applied one version at a time. A step never deletes: bad items are set aside.
    Rec.steps = {
        [1] = function(p: any)
            local kept, seen = {}, {}
            p.aside = {}
            for _, v in ipairs((p.items or {}) :: { any }) do
                if goodItem(v) and not seen[v.uid] then
                    seen[v.uid] = true
                    table.insert(kept, v)
                else
                    table.insert(p.aside, v)
                end
            end
            p.items = kept
            -- Old receipts carried no time. They become the oldest entries.
            local stamped = {}
            for id in pairs(p.receipts or {}) do
                stamped[id] = 0
            end
            p.receipts = stamped
            p.floor = -1
            I.trim(p)
            p.trades = {}
            p.fence = 0
        end,
    } :: { [number]: any }
    -- Returns a new table, or nil and the reason. The input is never edited.
    function Rec.migrate(raw: any): (any, string)
        if raw == nil then
            return I.new(), ""
        end
        if type(raw) ~= "table" or not count(raw.schemaVersion) then
            return nil, "Hồ sơ không đọc được"
        end
        if raw.schemaVersion > I.schema then
            return nil, "Hồ sơ mới hơn máy chủ"
        end
        local p = deep(raw)
        while p.schemaVersion < I.schema do
            if not Rec.steps[p.schemaVersion] then
                return nil, "Không có đường chuyển phiên bản"
            end
            Rec.steps[p.schemaVersion](p)
            p.schemaVersion += 1
        end
        local why = Rec.check(p)
        if why then
            return nil, why
        end
        return p, ""
    end

    -- ------------------------------------------------------------------ lease
    -- One server owns a pilot at a time. The token changes on every claim, so a server that
    -- lost the lease can never write again, even if its clock is wrong.
    function Rec.open(db: any, id: any, server: string, token: string, now: number): (any, string)
        local old = db.read(key(id))
        if type(old) == "table" and count(old.schemaVersion) and old.schemaVersion < I.schema then
            -- Untouched copy of the old shape, written once, before anything is converted.
            db.update("backup:" .. old.schemaVersion .. ":" .. id, function(v: any)
                if v ~= nil then
                    return nil
                end
                local copy = deep(old)
                copy.session = nil
                return copy
            end)
        end
        local why = "Không đọc được hồ sơ"
        local got = db.update(key(id), function(raw: any)
            local p, bad = Rec.migrate(raw)
            if not p then
                why = bad
                return nil
            end
            local s = p.session
            if s and s.server ~= server and s.untilAt > now then
                why = "Hồ sơ đang mở ở máy chủ khác"
                return nil
            end
            p.fence += 1
            p.session = { server = server, token = token, untilAt = now + Rec.ttl }
            p.prefs = Rec.prefs(p.prefs)
            why = ""
            return p
        end)
        return (if why == "" then got else nil), why
    end
    -- Runs fn on the record only while this token still owns it. fn returns a message.
    function Rec.change(db: any, id: any, token: string, now: number, fn: (any) -> string?): (any, string)
        local why, owned = "Mất quyền ghi hồ sơ", false
        local got = db.update(key(id), function(p: any)
            owned = false
            if type(p) ~= "table" or p.schemaVersion ~= I.schema or not p.session or p.session.token ~= token then
                return nil
            end
            owned = true
            why = fn(p) or ""
            p.session.untilAt = now + Rec.ttl
            return p
        end)
        if not owned then
            return nil, "Mất quyền ghi hồ sơ"
        end
        return got, why
    end
    function Rec.close(db: any, id: any, token: string, prefs: any)
        db.update(key(id), function(p: any)
            if type(p) ~= "table" or not p.session or p.session.token ~= token then
                return nil
            end
            p.prefs = Rec.prefs(prefs)
            p.session = nil
            return p
        end)
    end
    -- Same contract as a data store: atomic, copies in and out, keeps nothing after shutdown.
    function Rec.memory(): any
        local mem: { [string]: any } = {}
        local db: any = { mem = mem }
        function db.read(k: string): any
            return deep(mem[k])
        end
        function db.update(k: string, fn: any): any
            local v = fn(deep(mem[k]))
            if v == nil then
                return nil
            end
            mem[k] = deep(v)
            return deep(v)
        end
        return db
    end
    return Rec
end
