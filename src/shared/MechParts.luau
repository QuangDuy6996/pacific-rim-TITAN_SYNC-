--!strict
-- The 24 parts of a mech whose damage is told one by one: names, neighbours, levels, and how they travel in a frame.
-- Shared, because the server writes these numbers and every client reads them. No engine types.
local P = {}
P.version = 1
P.list = {
    "Head", "Visor", "Chest", "Reactor", "Back", "LeftShoulder", "RightShoulder", "LeftArm", "RightArm", "LeftForearm", "RightForearm", "LeftHand", "RightHand",
    "Pelvis", "LeftLeg", "RightLeg", "LeftKnee", "RightKnee", "LeftFoot", "RightFoot", "WeaponLeft", "WeaponRight", "CoolingSystem", "HydraulicSystem",
}
P.index = {} :: { [string]: number }
for i, n in ipairs(P.list) do
    P.index[n] = i
end
P.name = {
    Head = "Đầu", Visor = "Kính che", Chest = "Ngực", Reactor = "Lò phản ứng", Back = "Lưng", LeftShoulder = "Vai trái", RightShoulder = "Vai phải", LeftArm = "Bắp tay trái", RightArm = "Bắp tay phải",
    LeftForearm = "Cẳng tay trái", RightForearm = "Cẳng tay phải", LeftHand = "Bàn tay trái", RightHand = "Bàn tay phải", Pelvis = "Hông", LeftLeg = "Chân trái", RightLeg = "Chân phải", LeftKnee = "Gối trái", RightKnee = "Gối phải",
    LeftFoot = "Bàn chân trái", RightFoot = "Bàn chân phải", WeaponLeft = "Vũ khí trái", WeaponRight = "Vũ khí phải", CoolingSystem = "Làm mát", HydraulicSystem = "Thủy lực",
} :: { [string]: string }
-- 100-91 as new, 90-71 light scratches, 70-46 medium, 45-21 heavy, 20-1 critical, 0 out of service
P.levels = { "NORMAL", "LIGHT", "MEDIUM", "HEAVY", "CRITICAL", "DISABLED" }
function P.level(integrity: number): number
    return if integrity > 90 then 1 elseif integrity > 70 then 2 elseif integrity > 45 then 3 elseif integrity > 20 then 4 elseif integrity > 0 then 5 else 6
end
P.states = { "OK", "OK", "LIMITED", "LIMITED", "FAILING", "OFFLINE" } -- FunctionalState by level: shown, never a rule of the fight

-- What stands beside a part takes a share of the blow.
P.near = {
    Head = { "Visor", "Chest" }, Visor = { "Head" }, Chest = { "Reactor", "LeftShoulder", "RightShoulder" }, Reactor = { "Chest", "CoolingSystem" }, Back = { "CoolingSystem", "Chest" },
    LeftShoulder = { "LeftArm", "Chest" }, RightShoulder = { "RightArm", "Chest" }, LeftArm = { "LeftShoulder", "LeftForearm" }, RightArm = { "RightShoulder", "RightForearm" },
    LeftForearm = { "WeaponLeft", "LeftHand" }, RightForearm = { "WeaponRight", "RightHand" }, LeftHand = { "LeftForearm" }, RightHand = { "RightForearm" }, Pelvis = { "HydraulicSystem", "LeftLeg", "RightLeg" },
    LeftLeg = { "LeftKnee", "HydraulicSystem" }, RightLeg = { "RightKnee", "HydraulicSystem" }, LeftKnee = { "LeftLeg", "LeftFoot" }, RightKnee = { "RightLeg", "RightFoot" }, LeftFoot = { "LeftKnee" }, RightFoot = { "RightKnee" },
    WeaponLeft = { "LeftForearm" }, WeaponRight = { "RightForearm" }, CoolingSystem = { "Reactor" }, HydraulicSystem = { "Pelvis" },
} :: { [string]: { string } }
-- Plates that come off when the armour of a part is used up. A model without the plate simply shows none missing.
P.plates = {
    Chest = { "ChestArmor" }, Back = { "ChestBack" }, LeftShoulder = { "Plate_L" }, RightShoulder = { "Plate_R" }, LeftForearm = { "PanelC_L", "PanelA_L" }, RightForearm = { "PanelC_R", "PanelA_R" }, Head = { "ChestCollar" },
} :: { [string]: { string } }
-- What clings to the hull: see BattleDamage.tick
P.dirt = { "Dust", "Water", "Acid", "Soot", "Blood" }

-- In a frame: one letter for each part, then one for each kind of dirt, then the plates that are gone as bits of six. 64 steps are plenty for a picture.
local ABC = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz-_"
local BACK: { [number]: number } = {}
for i = 1, 64 do
    BACK[string.byte(ABC, i)] = i - 1
end
P.bits = {} :: { { string } } -- plate i of the text is P.bits[i] = { part, plate }
for _, part in ipairs(P.list) do
    for _, plate in ipairs(P.plates[part] or {}) do
        table.insert(P.bits, { part, plate })
    end
end
function P.pack(integrity: (string) -> number, dirt: (string) -> number, missing: (string, string) -> boolean): string
    local out = {}
    for _, n in ipairs(P.list) do
        local v = integrity(n)
        local k = if v <= 0 then 0 else math.clamp(math.ceil(v * 0.63), 1, 63) -- nothing but 0 is told as 0
        table.insert(out, string.sub(ABC, k + 1, k + 1))
    end
    for _, n in ipairs(P.dirt) do
        local k = math.clamp(math.floor(dirt(n) * 63 + 0.5), 0, 63)
        table.insert(out, string.sub(ABC, k + 1, k + 1))
    end
    local word = 0
    for i, b in ipairs(P.bits) do
        if missing(b[1], b[2]) then
            word += 2 ^ ((i - 1) % 6)
        end
        if i % 6 == 0 or i == #P.bits then
            table.insert(out, string.sub(ABC, word + 1, word + 1))
            word = 0
        end
    end
    return table.concat(out)
end
-- Returns nil for anything that is not such a text.
function P.unpack(s: any): any
    local want = #P.list + #P.dirt + math.ceil(#P.bits / 6)
    if type(s) ~= "string" or #s ~= want then
        return nil
    end
    local v: { number } = {}
    for i = 1, want do
        local n = BACK[string.byte(s, i)]
        if not n then
            return nil
        end
        v[i] = n
    end
    local out: any = { parts = {}, dirt = {}, missing = {} }
    for i, n in ipairs(P.list) do
        out.parts[n] = v[i] / 0.63
    end
    for i, n in ipairs(P.dirt) do
        out.dirt[n] = v[#P.list + i] / 63
    end
    for i, b in ipairs(P.bits) do
        local word = v[#P.list + #P.dirt + math.ceil(i / 6)]
        if math.floor(word / 2 ^ ((i - 1) % 6)) % 2 == 1 then
            out.missing[b[2]] = b[1]
        end
    end
    return out
end
return P
