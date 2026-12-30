--!strict
-- Thin adapter between live pilots and Record. No API calls or writes in a downloaded place:
-- unless persist is set in an explicit test universe, records live in server memory only.
local Store = game:GetService("DataStoreService")
local Http = game:GetService("HttpService")
local C = require(game:GetService("ReplicatedStorage").Titan.Config)
local I = require(script.Parent.Inventory)
local Rec = require(script.Parent.Record)(C, I)
local P: any = { persist = false, Rec = Rec }
local data: any = nil
if P.persist and game.GameId ~= 0 then
    data = Store:GetDataStore("TS_Sandbox_1")
end
local db: any = Rec.memory()
if data then
    db = {
        read = function(k: string): any
            -- The cache may hold a decision from before another server changed it.
            local fresh = Instance.new("DataStoreGetOptions") :: any
            fresh.UseCache = false
            return (data:GetAsync(k, fresh))
        end,
        update = function(k: string, fn: any): any
            return (data:UpdateAsync(k, fn))
        end,
    }
end
P.db = db
local function retry(fn: any): (boolean, any, any)
    for i = 1, 4 do
        local ok, a, b = pcall(fn)
        if ok then
            return true, a, b
        end
        if data then
            task.wait(0.4 * 2 ^ (i - 1))
        end
    end
    return false, nil, nil
end
function P.guid(): string
    return Http:GenerateGUID(false)
end
local server = P.guid()
local function hold(u: any)
    while u.writing do
        task.wait()
    end
    u.writing = true
end
-- Results that could not be written because the store was silent. Their receipts make a second try safe, even if the first one landed after all.
local SILENT = "Tạm dừng ghi"
local function settle(u: any)
    while u.owed and u.owed[1] and not u.readonly do
        local event = u.owed[1]
        P.change(u, function(p: any)
            return I.apply(p, event)
        end)
        if u.readonly then return end -- still silent, or the record belongs to another server now
        table.remove(u.owed, 1)
    end
end
-- A record that cannot be verified is never replaced by a blank one: the pilot plays without saving.
function P.open(u: any)
    if u.opening then
        return
    end
    u.opening = true
    local token = P.guid()
    local ok, p, why = retry(function()
        return Rec.open(db, u.id, server, token, os.time())
    end)
    if ok and p then
        u.p = p
        u.token = token
        u.readonly = nil
        u.renew = nil
    else
        u.readonly = why or "Không đọc được hồ sơ"
    end
    u.prefs = Rec.prefs(if ok and p then p.prefs else u.prefs)
    u.opening = false
    u.loaded = true
    settle(u)
end
-- Applies fn to the stored record under this server's lease.
function P.change(u: any, fn: (any) -> string?): string
    if u.readonly or not u.loaded then
        return "Chế độ tập"
    end
    hold(u)
    if u.readonly then
        u.writing = false
        return "Chưa xác minh lưu"
    end
    local ok, p, why = retry(function()
        return Rec.change(db, u.id, u.token, os.time(), fn)
    end)
    if ok and p then
        u.p = p
    else
        u.readonly = if ok then why else SILENT
        why = u.readonly
    end
    u.writing = false
    return why
end
-- Trade storage: retried reads and writes that throw when the service stays silent.
P.vault = {
    read = function(k: string): any
        local ok, v = retry(function()
            return db.read(k)
        end)
        assert(ok, "vault read")
        return v
    end,
    update = function(k: string, fn: any): any
        local ok, v = retry(function()
            return db.update(k, fn)
        end)
        assert(ok, "vault write")
        return v
    end,
}
function P.side(u: any): any
    return {
        id = u.id,
        change = function(fn: any): boolean
            local ran = false
            P.change(u, function(p: any)
                ran = true
                return fn(p)
            end)
            return ran and not u.readonly
        end,
    }
end
function P.write(u: any, event: any): string
    event.at = event.at or os.time()
    local why = P.change(u, function(p: any)
        return I.apply(p, event)
    end)
    if u.readonly == SILENT and event.kind == "Result" then
        u.owed = u.owed or {}
        if #u.owed < 20 then table.insert(u.owed, event) end
        return "Kho lưu tạm lỗi • Thưởng sẽ được trả sau"
    end
    return why
end
-- Renews the lease and stores options that changed since the last call.
function P.touch(u: any): string
    local prefs = table.clone(u.prefs)
    return P.change(u, function(p: any)
        p.prefs = Rec.prefs(prefs)
        return ""
    end)
end
-- Saves options and lets another server open the record at once.
function P.close(u: any)
    if u.loaded and u.readonly == SILENT and u.owed and u.owed[1] then -- one last try before the pilot is gone
        u.readonly = nil
        settle(u)
    end
    if not u.loaded or u.readonly then
        return
    end
    local token, prefs = u.token, u.prefs
    u.loaded = false
    hold(u)
    retry(function()
        Rec.close(db, u.id, token, prefs)
        return true
    end)
    u.writing = false
end
return P
