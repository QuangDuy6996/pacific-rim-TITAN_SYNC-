--!strict
local Store = game:GetService("DataStoreService")
local Http = game:GetService("HttpService")
local I = require(script.Parent.Inventory)
local P: any = { persist = false }
-- Explicit test-universe gate. No API calls or writes in a downloaded place.
local data: any = nil
if P.persist and game.GameId ~= 0 then
    data = Store:GetDataStore("TS_Sandbox_1")
end
local function retry(fn: any)
    for i = 1, 4 do
        local ok, res = pcall(fn)
        if ok then
            return true, res
        end
        task.wait(0.4 * 2 ^ (i - 1))
    end
    return false, nil
end
function P.open(u: any)
    if data then
        local ok, value = retry(function()
            return data:GetAsync("pilot:" .. u.id)
        end)
        if not ok or (value and value.schemaVersion ~= 1) then
            u.readonly = true
        else
            u.p = value or I.new()
        end
    end
    u.loaded = true
end
function P.write(u: any, event: any)
    if u.readonly or not u.loaded then
        return "Chế độ tập"
    end
    if not data then
        return I.apply(u.p, event)
    end
    while u.writing do
        task.wait()
    end
    if u.readonly then
        return "Chưa xác minh lưu"
    end
    u.writing = true
    local result = ""
    local ok, value = retry(function()
        return data:UpdateAsync("pilot:" .. u.id, function(p: any)
            p = p or I.new()
            if p.schemaVersion ~= 1 then
                return nil
            end
            result = I.apply(p, event)
            return p
        end)
    end)
    if ok and value then
        u.p = value
    else
        u.readonly = true
        result = "Tạm dừng ghi"
    end
    u.writing = false
    return result
end
function P.guid(): string
    return Http:GenerateGUID(false)
end
return P
