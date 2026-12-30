--!strict
-- What a pilot grows: experience, achievements, weekly tasks, materials, crafting, research, and what a repair would cost.
-- Pure and NOT wired to the live server: nothing requires it yet. Every number here is a proposal, none gives power in combat.
-- It lives in p.progress of the stored record. Call G.apply(p, event) inside one Profiles.change, after match.status is settled.
-- An event is either refused, with p untouched, or applied whole; its receipt makes a second try harmless.
return function(I: any)
    local G: any = { version = 1, top = 50, stock = 9999 }
    G.materials = { "Alloy", "Coolant", "Plasma" }
    G.tier = { 1, 1.25, 1.5 }
    -- key, counter, how many, experience
    G.feats = {
        { "FirstWin", "wins", 1, 100 }, { "Veteran", "wins", 25, 400 }, { "Breaker", "breaks", 50, 300 },
        { "Shield", "parries", 50, 300 }, { "Rescuer", "aid", 25, 300 }, { "Marathon", "minutes", 600, 500 },
    }
    -- Three of these are open each week, the same for everybody.
    G.tasks = {
        { "Win3", "wins", 3, 150, { Alloy = 6 } }, { "Play5", "matches", 5, 120, { Coolant = 3 } }, { "Break12", "breaks", 12, 150, { Alloy = 8 } },
        { "Parry10", "parries", 10, 150, { Plasma = 1 } }, { "Aid5", "aid", 5, 120, { Coolant = 4 } }, { "Minutes60", "minutes", 60, 180, { Plasma = 2 } },
    }
    G.recipes = {
        Coolant = { cost = { scrap = 6, Alloy = 4 }, give = { Coolant = 1 } },
        Plasma = { cost = { scrap = 10, Coolant = 3 }, give = { Plasma = 1 } },
        EpicCore = { cost = { credits = 240, scrap = 30, Alloy = 12, Plasma = 4 }, item = { tier = 3, grade = 2 } }, -- a colour, as every core
    }
    -- Paid at the start, finished by playing. matches: how many confirmed results it takes.
    G.research = {
        MarkingsA = { cost = { credits = 150, Alloy = 8 }, matches = 3 },
        MarkingsB = { cost = { credits = 300, Alloy = 12, Plasma = 2 }, matches = 6, after = "MarkingsA" },
        KaijuFiles = { cost = { credits = 200, Coolant = 4 }, matches = 4 },
    }
    local function whole(n: any, high: number): boolean
        return type(n) == "number" and n >= 0 and n <= high and n % 1 == 0
    end
    local COUNTS = { "wins", "matches", "breaks", "parries", "aid", "minutes" }
    local function zero(): any
        local out: any = {}
        for _, k in COUNTS do out[k] = 0 end
        return out
    end
    function G.new(): any
        return {
            version = G.version, xp = 0, total = zero(), week = -1, weekly = zero(), claimed = {}, feats = {},
            materials = { Alloy = 0, Coolant = 0, Plasma = 0 }, research = {}, receipts = {}, floor = -1,
        }
    end
    -- Monday 00:00 UTC. The first of January 1970 was a Thursday. (Season scrap in Inventory still turns on Thursday.)
    function G.weekOf(at: number): number
        return math.floor((at - 4 * 86400) / 604800)
    end
    function G.open(week: number): { any }
        local out = {}
        for i = 0, 2 do table.insert(out, G.tasks[(week + i * 2) % #G.tasks + 1]) end
        return out
    end
    -- Level n+1 takes 200 + 40 (n-1) more. Never stored: it follows from the experience.
    function G.level(xp: number): (number, number, number)
        local level = 1
        while level < G.top do
            local need = 200 + 40 * (level - 1)
            if xp < need then return level, xp, need end
            xp -= need
            level += 1
        end
        return level, 0, 0
    end
    function G.xp(e: any): number
        local base = (if e.win then 60 else 0) + math.min(e.seconds, 1200) / 60 * 10 + (if e.side then 20 else 0)
        return math.floor(base * G.tier[e.tier])
    end
    -- A record from before this module has no branch and gets an empty one. A broken or newer one is left alone.
    function G.read(p: any): (any, string)
        local g = p.progress
        if g == nil then return G.new(), "" end
        if type(g) ~= "table" or not whole(g.version, 1e6) then return nil, "Tiến trình không đọc được" end
        if g.version > G.version then return nil, "Tiến trình mới hơn máy chủ" end
        if not whole(g.xp, 1e12) or type(g.receipts) ~= "table" or type(g.floor) ~= "number" or type(g.week) ~= "number"
            or type(g.claimed) ~= "table" or type(g.feats) ~= "table" or type(g.research) ~= "table"
            or type(g.materials) ~= "table" or type(g.total) ~= "table" or type(g.weekly) ~= "table" then
            return nil, "Tiến trình không đọc được"
        end
        for _, k in COUNTS do
            if not whole(g.total[k], 1e12) or not whole(g.weekly[k], 1e12) then return nil, "Tiến trình không đọc được" end
        end
        for _, k in G.materials do
            if not whole(g.materials[k], G.stock) then return nil, "Tiến trình không đọc được" end
        end
        return g, ""
    end
    local function short(p: any, g: any, cost: any): string?
        for k, n in cost do
            local have = if k == "credits" or k == "scrap" then p[k] else g.materials[k]
            if have < n then return "Thiếu " .. k end
        end
        return nil
    end
    local function move(p: any, g: any, what: any, sign: number)
        for k, n in what do
            if k == "credits" or k == "scrap" then
                p[k] += n * sign
            else
                g.materials[k] = math.min(G.stock, g.materials[k] + n * sign)
            end
        end
    end
    local function result(p: any, g: any, e: any): string
        if type(e.win) ~= "boolean" or type(e.side) ~= "boolean" or not whole(e.seconds, 7200) or not whole(e.tier, #G.tier) or e.tier < 1
            or not whole(e.breaks, 1000) or not whole(e.parries, 10000) or not whole(e.aid, 10000) then
            return "Kết quả không hợp lệ"
        end
        local week = G.weekOf(e.at)
        if week > g.week then
            g.week, g.weekly, g.claimed = week, zero(), {}
        end
        local gain: { [string]: number } = { wins = if e.win then 1 else 0, matches = 1, breaks = e.breaks, parries = e.parries, aid = e.aid, minutes = math.min(e.seconds, 1200) // 60 }
        for k, n in gain do
            g.total[k] += n
            if week == g.week then g.weekly[k] += n end -- a result that arrives late never counts for the new week
        end
        local xp = G.xp(e)
        move(p, g, { Alloy = 1 + math.min(e.breaks, 8) // 2, Coolant = if e.win then 1 else 0 }, 1)
        for _, f in G.feats do
            if not g.feats[f[1]] and g.total[f[2]] >= f[3] then
                g.feats[f[1]] = e.at
                xp += f[4]
            end
        end
        if week == g.week then
            for _, t in G.open(week) do
                if not g.claimed[t[1]] and g.weekly[t[2]] >= t[3] then
                    g.claimed[t[1]] = true
                    xp += t[4]
                    move(p, g, t[5], 1)
                end
            end
        end
        for _, r in g.research do
            if r.left > 0 then r.left -= 1 end
        end
        g.xp += xp
        return "+" .. xp .. " XP"
    end
    local function craft(p: any, g: any, e: any): string
        local r = if type(e.key) == "string" then G.recipes[e.key] else nil
        if not r then return "Không có công thức" end
        local lack = short(p, g, r.cost)
        if lack then return lack end
        if r.item and #p.items >= 80 then return "Kho đầy" end
        for k, n in r.give or {} do
            if g.materials[k] + n > G.stock then return "Kho đầy" end
        end
        move(p, g, r.cost, -1)
        move(p, g, r.give or {}, 1)
        if r.item then
            table.insert(p.items, { uid = e.id, tier = r.item.tier, grade = r.item.grade, trait = false, origin = "Bound", rerolls = 0, version = 1 })
        end
        return "Đã chế tạo"
    end
    local function study(p: any, g: any, e: any): string
        local r = if type(e.key) == "string" then G.research[e.key] else nil
        if not r then return "Không có nghiên cứu" end
        if g.research[e.key] then return "Đã nghiên cứu" end
        if r.after and not (g.research[r.after] and g.research[r.after].left == 0) then return "Cần nghiên cứu trước đó" end
        for _, v in g.research do
            if v.left > 0 then return "Đang nghiên cứu mục khác" end
        end
        local lack = short(p, g, r.cost)
        if lack then return lack end
        move(p, g, r.cost, -1)
        g.research[e.key] = { left = r.matches, paid = table.clone(r.cost) }
        return "Đã bắt đầu"
    end
    -- Gives back what was paid then, not today's price, and only before the first match counted.
    local function cancel(p: any, g: any, e: any): string
        local r, v = G.research[e.key or ""], g.research[e.key or ""]
        if not r or not v then return "Không có nghiên cứu" end
        if v.left < r.matches then return "Đã quá hạn hủy" end
        for k, n in v.paid do
            if g.materials[k] and g.materials[k] + n > G.stock then return "Kho đầy" end
        end
        move(p, g, v.paid, 1)
        g.research[e.key] = nil
        return "Đã hoàn trả"
    end
    local kinds: any = { Progress = { result, "+" }, Make = { craft, "Đã chế tạo" }, Study = { study, "Đã bắt đầu" }, Cancel = { cancel, "Đã hoàn trả" } }
    -- Returns true only when the event was applied now.
    function G.apply(p: any, e: any): (boolean, string)
        if type(p) ~= "table" or p.schemaVersion ~= I.schema then return false, "Sai phiên bản hồ sơ" end
        if type(e) ~= "table" or type(e.id) ~= "string" or #e.id == 0 or #e.id > 128 or not whole(e.at, 9007199254740991) then
            return false, "Mã giao dịch không hợp lệ"
        end
        local kind = if type(e.kind) == "string" then kinds[e.kind] else nil
        if not kind then return false, "Không rõ yêu cầu" end
        local g, bad = G.read(p)
        if not g then return false, bad end
        if g.receipts[e.id] then return false, "Đã xử lý" end
        if e.at <= g.floor then return false, "Yêu cầu quá cũ" end
        local why = kind[1](p, g, e) -- each checks everything before it touches anything
        if string.sub(why, 1, #kind[2]) ~= kind[2] then return false, why end
        I.receipt(g, e.id, e.at)
        p.progress = g
        return true, why
    end

    -- What the repairs of one BattleDamage snapshot would cost. A quote only: repairs are free in Alpha and nothing here charges.
    G.work = { Light = 2, MissingPart = 8, Limb = 30, Reactor = 14, Cooling = 10, Weapon = 10 } :: { [string]: number }
    function G.quote(snap: any): any
        local lines, credits, alloy = {}, 0, 0
        for _, job in snap.RepairRequirements.Jobs do
            local along = job.Work == "Limb" and job.Aside == true -- what hung on a lost arm is new together with it
            local cr = if along then 0 else (G.work[job.Work] or 6) + 2 * job.Severity
            local metal = if along then 0 elseif job.Work == "Limb" then 6 elseif job.Work == "MissingPart" then 2 elseif job.Severity >= 3 then 1 else 0
            table.insert(lines, { Part = job.Part, Work = job.Work, credits = cr, Alloy = metal })
            credits += cr
            alloy += metal
        end
        return { MatchId = snap.MatchId, lines = lines, credits = credits, Alloy = alloy, seconds = snap.RepairRequirements.Seconds, due = 0 }
    end
    return G
end
