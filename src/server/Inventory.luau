--!strict
local I: any = {}
I.tiers = { "Common", "Rare", "Epic", "Legendary", "Mythic", "Riftborn" }
I.grades = { "C", "B", "A", "S", "S+" }
I.chances = { 6800, 2400, 650, 120, 25, 5 }
I.quality = { 45, 30, 17, 6, 2 }
I.schema = 2
-- Receipts kept per pilot. Dropping one raises the floor, and events at or below it are refused,
-- so a forgotten receipt can lose a payment but can never pay twice.
I.receipts = 200
function I.pick(n: number, tableOfWeights: { number }): number
    assert(n >= 1 and n % 1 == 0)
    for i, v in ipairs(tableOfWeights) do
        n -= v
        if n <= 0 then
            return i
        end
    end
    error("roll outside table")
end
function I.new(): any
    return {
        schemaVersion = I.schema,
        credits = 0,
        scrap = 0,
        items = {},
        wins = 0,
        solo = 0,
        bonds = {},
        mastery = { 0, 0, 0, 0, 0, 0 },
        codex = {},
        receipts = {},
        legacy = {},
        weekly = 0,
        week = 0,
        floor = -1,
        fence = 0,
        trades = {},
        aside = {},
    }
end
function I.roll(id: string, rng: any): any
    return {
        uid = id,
        tier = I.pick(rng(1, 10000), I.chances),
        grade = I.pick(rng(1, 100), I.quality),
        trait = rng(1, 100) <= 5,
        origin = "Earned",
        rerolls = 0,
        version = 1,
    }
end
function I.label(a: any): string
    if not a then
        return "—"
    end
    return I.tiers[a.tier] .. "  " .. I.grades[a.grade] .. (if a.trait then "  ★" else "")
end
function I.receipt(p: any, id: string, at: number)
    p.receipts[id] = at
    I.trim(p)
end
function I.trim(p: any)
    local list: { any } = {}
    for k, v in pairs(p.receipts :: { [string]: number }) do
        table.insert(list, { k, v })
    end
    if #list <= I.receipts then
        return
    end
    table.sort(list, function(a: any, b: any)
        return if a[2] == b[2] then a[1] < b[1] else a[2] < b[2]
    end)
    for i = 1, #list - I.receipts do
        p.receipts[list[i][1]] = nil
        p.floor = math.max(p.floor, list[i][2])
    end
end
function I.apply(p: any, event: any): string
    if p.schemaVersion ~= I.schema then
        return "Sai phiên bản hồ sơ"
    end
    if p.receipts[event.id] then
        return "Đã xử lý"
    end
    local at = event.at or os.time()
    if at <= p.floor then
        return "Yêu cầu quá cũ"
    end
    local k = event.kind
    local msg = ""
    if k == "Result" then
        if event.week > p.week then
            p.week = event.week
            p.weekly = 0
        end
        local n = if event.win then 120 + math.min(event.cap or 30, 10 * event.bonus) else 20
        p.credits += n
        p.scrap += if event.win then 12 else 3
        msg = "+" .. n .. " CR"
        if event.win then
            p.wins += 1
            p.weekly += 1
            p.mastery[event.frame] = (p.mastery[event.frame] or 0) + 1
            if p.weekly == 3 then
                p.scrap += 25
            end
            if event.partner then
                p.bonds[event.partner] = (p.bonds[event.partner] or 0) + 1
            else
                p.solo += 1
            end
            if #p.items < 80 then
                table.insert(p.items, event.item)
                msg = msg .. "  /  " .. I.label(event.item)
            else
                p.scrap += 30
                msg = msg .. "  /  Kho đầy +30 phế liệu"
            end
        end
        for i = 1, event.foe do
            p.codex[i] = true
        end
        table.insert(p.legacy, 1, { win = event.win, route = event.route, wave = event.wave })
        if #p.legacy > 12 then
            table.remove(p.legacy)
        end
    elseif k == "Equip" then
        local item = p.items[event.idx]
        if not item or item.uid ~= event.uid or item.lock then
            return "Chọn màu trong kho"
        end
        local wear = not item.equipped
        for _, v in ipairs(p.items :: { any }) do
            if v.equipped then
                v.equipped = false
                v.version += 1
            end
        end
        if wear then
            item.equipped = true
            item.version += 1
        end
        p.tint = if wear then item.tier else 0
        msg = if wear then "Đã lắp lõi màu" else "Đã tháo lõi màu"
    elseif k == "Craft" then
        if p.scrap < 45 or p.credits < 120 or #p.items >= 80 then
            return "Cần 45 phế liệu, 120 CR và chỗ trống"
        end
        p.scrap -= 45
        p.credits -= 120
        table.insert(
            p.items,
            { uid = event.id, tier = 2, grade = 3, trait = false, origin = "Bound", rerolls = 0, version = 1 }
        )
        msg = "Rare A"
    else
        local idx = event.idx
        local item = p.items[idx]
        if not item or item.uid ~= event.uid or item.lock or item.equipped then
            return "Vật phẩm đã thay đổi"
        end
        if k == "Recycle" then
            p.scrap += item.tier * 3
            table.remove(p.items, idx)
            msg = "Đã tháo rã"
        elseif k == "Tune" or k == "Evolve" then
            local cost = if k == "Tune" then math.min(180, 50 + 20 * item.rerolls) else 300
            if p.credits < cost or p.scrap < 18 then
                return "Cần " .. cost .. " CR + 18 phế liệu"
            end
            if (k == "Tune" and item.grade >= 5) or (k == "Evolve" and item.tier >= 4) then
                return "Đạt giới hạn"
            end
            p.credits -= cost
            p.scrap -= 18
            if k == "Tune" then
                item.grade += 1
                item.rerolls += 1
            else
                item.tier += 1
            end
            item.origin = "Bound"
            item.version += 1
            msg = I.label(item)
        elseif k == "Fuse" then
            if item.tier >= 4 or p.credits < 90 then
                return "Tối đa Legendary • Cần 90 CR"
            end
            local take: { number } = {}
            for j, v in ipairs(p.items :: { any }) do
                if j ~= idx and not v.equipped and not v.lock and v.tier == item.tier then
                    table.insert(take, j)
                end
            end
            if #take < 2 then
                return "Cần ba món cùng cấp"
            end
            p.credits -= 90
            table.remove(p.items, take[2])
            table.remove(p.items, take[1])
            item.tier += 1
            item.origin = "Bound"
            item.version += 1
            msg = I.label(item)
        else
            return "Không hợp lệ"
        end
    end
    I.receipt(p, event.id, at)
    return msg
end
return I
