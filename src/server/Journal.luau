--!strict
-- Isolated transactional core. Requires linearizable single-key mutations and durable pending scan.
-- No network binding until persistence, policy and inventory integration pass verification.
local J: any = { enabled = false }
function J.resume(db: any, id: string, abort: boolean): string
    local j = db.read(id)
    if not j then
        return "Missing"
    end
    if j.done then
        return j.decision
    end
    if j.decision == "Preparing" then
        local valid = not abort
        for i = 1, 2 do
            if not valid then
                break
            end
            local a = db.update(j.keys[i], function(v: any)
                if
                    not v
                    or v.owner ~= j.from[i]
                    or v.version ~= j.versions[i]
                    or v.origin ~= "Earned"
                    or v.equipped
                    or (v.lock and v.lock ~= id)
                    -- strict: the owner's own copy must already be frozen for this trade
                    or (j.strict and v.held ~= id)
                then
                    return v
                end
                -- fencing token must advance when either outcome releases a lock
                v.lock = id
                return v
            end)
            valid = a ~= nil and a.lock == id
        end
        j = db.update(id, function(v: any)
            if v.decision == "Preparing" then
                v.decision = if valid then "Commit" else "Abort"
            end
            return v
        end)
    end
    if j.done then
        -- Somebody else finished while this call was still locking. Give back any late lock.
        for i = 1, 2 do
            db.update(j.keys[i], function(v: any)
                if not v or v.lock ~= id then
                    return nil
                end
                v.lock = nil
                return v
            end)
        end
        return j.decision
    end
    for i = 1, 2 do
        local a = db.update(j.keys[i], function(v: any)
            if v and v.lock == id then
                if j.decision == "Commit" then
                    if v.history and v.last ~= id then
                        table.insert(v.history, 1, { id = id, from = v.owner })
                        v.history[11] = nil
                    end
                    v.owner = j.from[3 - i]
                end
                v.last = id
                v.version = j.versions[i] + 1
            end
            return v
        end)
        if j.decision == "Commit" and (not a or a.last ~= id) then
            if db.read(id).done then
                return "Commit"
            end
            return "Quarantine"
        end
    end
    db.update(id, function(v: any)
        v.applied = true
        return v
    end)
    for i = 1, 2 do
        db.update(j.keys[i], function(v: any)
            if v and v.lock == id then
                v.lock = nil
            end
            return v
        end)
    end
    db.update(id, function(v: any)
        v.done = true
        return v
    end)
    return j.decision
end
-- Written before anything is held, so a crash can always be judged later.
function J.prepare(db: any, id: string, a: any, b: any, strict: boolean?)
    assert(a.uid ~= b.uid and a.owner ~= b.owner)
    if a.uid > b.uid then
        a, b = b, a
    end
    db.update(id, function(v: any)
        return v
            or {
                decision = "Preparing",
                keys = { a.uid, b.uid },
                from = { a.owner, b.owner },
                versions = { a.version, b.version },
                strict = strict,
            }
    end)
end
-- A trade nobody ever wrote down can no longer start.
function J.deny(db: any, id: string)
    db.update(id, function(v: any)
        return v or { decision = "Abort", done = true, keys = {}, from = {}, versions = {} }
    end)
end
function J.begin(db: any, id: string, a: any, b: any): string
    J.prepare(db, id, a, b)
    return J.resume(db, id, false)
end
return J
