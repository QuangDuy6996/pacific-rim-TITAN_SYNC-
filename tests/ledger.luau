local I = require("../src/server/Inventory")
local J = require("../src/server/Journal")
assert(not J.enabled)
for _, weights in { I.chances, I.quality } do
    local cursor = 0
    for i, n in weights do
        assert(I.pick(cursor + 1, weights) == i and I.pick(cursor + n, weights) == i)
        cursor += n
    end
    assert(not pcall(I.pick, cursor + 1, weights))
end
local p = I.new()
for i = 1, 4 do
    local event = {
        id = "match" .. i,
        kind = "Result",
        win = true,
        week = 1,
        frame = 2,
        bonus = 2,
        foe = 3,
        route = "Pump",
        wave = 5,
        item = I.roll("item" .. i, function()
            return 1
        end),
    }
    for j = 1, 50 do
        I.apply(p, event)
    end
end
assert(p.credits == 560 and p.wins == 4 and #p.items == 4 and p.scrap == 73)
I.apply(p, { kind = "Fuse", id = "f", idx = 1, uid = "item1" })
assert(#p.items == 2 and p.items[1].tier == 2 and p.items[1].origin == "Bound")
I.apply(p, { kind = "Recycle", id = "r", idx = 1, uid = "item1" })
I.apply(p, { kind = "Recycle", id = "r2", idx = 1, uid = "item1" })
assert(p.scrap == 79 and #p.items == 1)
print("PASS frequency boundaries, 200 calls = 4 payments, inventory UID guards")
local function run(crash, abort)
    local mem = {
        a = { uid = "a", owner = 1, origin = "Earned", version = 1 },
        b = { uid = "b", owner = 2, origin = "Earned", version = 1, equipped = abort },
    }
    local db = {}
    local count = 0
    function db.read(k)
        return mem[k]
    end
    function db.update(k, fn)
        local v = fn(mem[k] and table.clone(mem[k]))
        mem[k] = v
        count += 1
        if count == crash then
            error("injected write timeout")
        end
        return v
    end
    local one, two = table.clone(mem.a), table.clone(mem.b)
    local ok, msg = pcall(J.begin, db, "trade", one, two)
    if not ok then
        assert(string.find(msg, "injected"), msg)
    end
    for i = 1, 3 do
        J.resume(db, "trade", false)
    end
    assert(mem.trade.done and not mem.a.lock and not mem.b.lock)
    assert(mem.a.owner == (if abort then 1 else 2) and mem.b.owner == (if abort then 2 else 1))
    assert(J.begin(db, "second", one, two) == "Abort")
    assert(mem.a.owner ~= mem.b.owner)
end
for i = 1, 10 do
    run(i, false)
    run(i, true)
end
print("PASS 20 journal fault cases, repeat recovery and stale trade rejection")
local S = require("../src/server/Season")
local world = nil
for i = 1, 9 do
    world = S.reduce(world, 12, "same-match", 800)
end
assert(world.damage == 800 and world.count == 1)
for i = 1, 100 do
    world = S.reduce(world, 12, "m" .. i, 1400)
end
assert(world.damage == world.goal and world.count == 26)
print("PASS challenge idempotence + cap")
I.apply(p, { kind = "Equip", id = "equip", idx = 1, uid = "item4" })
assert(p.items[1].equipped and p.tint == 1)
I.apply(p, { kind = "Recycle", id = "locked", idx = 1, uid = "item4" })
assert(#p.items == 1)
I.apply(p, { kind = "Equip", id = "remove", idx = 1, uid = "item4" })
assert(p.tint == 0)
print("PASS cosmetic equip, locked salvage and unequip")
