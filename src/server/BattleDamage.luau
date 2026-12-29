--!strict
-- Which part of a mech took which blow, what is left of it when the match closes, and how long the bay needs for it.
-- Battle decides the damage; this only keeps the books. Nothing here changes a hit point, a reward or a price, and no client can write into it.
return function(P: any)
    local D: any = { schema = 1 }
    local FIELDS = 24 -- the most parts a snapshot can hold
    local KIND = { Rush = "Impact", Slam = "Impact", Dive = "Impact", Shock = "Electrical", Acid = "Acid", Crush = "Crush" } :: { [string]: string }
    -- What the server's three old values cover, and how often each part is the one that was met.
    local GROUP = {
        arm = { { "Shoulder", 3 }, { "Arm", 2 }, { "Forearm", 3 }, { "Hand", 1 }, { "Weapon", 1 } },
        leg = { { "Leg", 3 }, { "Knee", 3 }, { "Foot", 1 }, { "Pelvis", 2 } },
        chest = { { "Chest", 5 }, { "Reactor", 1 }, { "Head", 2 }, { "Visor", 1 }, { "CoolingSystem", 1 } },
    } :: { [string]: any }
    local CENTRE = { Chest = true, Reactor = true, Head = true, Visor = true, CoolingSystem = true, Pelvis = true, Back = true, HydraulicSystem = true }
    local function side(name: string, left: boolean): string
        if CENTRE[name] then
            return name
        elseif name == "Weapon" then
            return if left then "WeaponLeft" else "WeaponRight"
        end
        return (if left then "Left" else "Right") .. name
    end
    local function roll(r: any): number
        r.seed = (r.seed * 48271) % 2147483647
        return r.seed / 2147483647
    end

    function D.new(seed: number): any
        local r: any = { seed = seed % 2147483646 + 1, parts = {}, dirt = {}, blows = 0 }
        for _, n in ipairs(P.list) do
            r.parts[n] = {
                Integrity = 100, MaximumIntegrity = 100, ArmorIntegrity = 100, DamageType = "", DamageSeverity = 0, LocalImpactPosition = { 0, 0, 0 }, DamageDirection = { 0, 0 },
                MissingPanels = {}, HeatDamage = 0, ElectricalDamage = 0, HydraulicDamage = 0, FunctionalState = "OK", RepairState = "None",
            }
        end
        for _, n in ipairs(P.dirt) do
            r.dirt[n] = 0
        end
        return r
    end
    local function judge(p: any)
        local level = P.level(p.Integrity)
        p.DamageSeverity, p.FunctionalState = level - 1, P.states[level]
        p.RepairState = if level > 1 or #p.MissingPanels > 0 or p.ArmorIntegrity < 90 then "Waiting" else "None"
    end
    -- One part takes loss points of 100. Armour takes the most of it while there is some.
    local function wear(r: any, name: string, loss: number, kind: string, dx: number, dz: number)
        local p = r.parts[name]
        local cover = p.ArmorIntegrity / 100
        p.ArmorIntegrity = math.max(0, p.ArmorIntegrity - loss * 1.5)
        p.Integrity = math.max(0, p.Integrity - loss * (1 - 0.4 * cover))
        p.DamageType = kind
        p.DamageDirection = { math.floor(dx * 100 + 0.5) / 100, math.floor(dz * 100 + 0.5) / 100 }
        if kind == "Electrical" then
            p.ElectricalDamage = math.min(100, p.ElectricalDamage + loss)
        elseif kind == "Acid" or kind == "Heat" then
            p.HeatDamage = math.min(100, p.HeatDamage + loss)
        end
        if (kind == "Impact" or kind == "Crush") and (string.find(name, "Knee") or string.find(name, "Leg") or string.find(name, "Arm") or name == "Pelvis") then
            p.HydraulicDamage = math.min(100, p.HydraulicDamage + loss * 0.7)
        end
        for i, plate in ipairs(P.plates[name] or {}) do
            if p.ArmorIntegrity <= (if i == 1 then 8 else 0) and p.Integrity < 72 and not table.find(p.MissingPanels, plate) then
                table.insert(p.MissingPanels, plate)
            end
        end
        judge(p)
    end
    -- Where the foe stands, seen from the mech: how far ahead, how far to the right.
    local function bearing(hit: any): (number, number)
        local dx, dz = hit.x - hit.mx, hit.z - hit.mz
        local long = math.max(0.001, math.sqrt(dx * dx + dz * dz))
        dx, dz = dx / long, dz / long
        local c, s = math.cos(hit.yaw), math.sin(hit.yaw)
        return dx * s - dz * c, dx * c + dz * s -- forward is (sin yaw, -cos yaw), right is (cos yaw, sin yaw)
    end
    -- The part that is met. Battle asks before it tells the clients where the blow landed, so that the picture and the books agree.
    function D.where(r: any, hit: any): string
        local ahead, right = bearing(hit)
        local left = if math.abs(right) > 0.35 then right < 0 else roll(r) < 0.5
        if hit.blocked then
            return side("Forearm", left)
        elseif ahead < -0.45 and hit.group == "chest" then
            return if roll(r) < 0.75 then "Back" else "CoolingSystem"
        end
        -- An open wound is met again: the foe goes for it and the pilot can no longer cover it. So a lost fight ends with a few deep wounds, not with scratches everywhere.
        local function chance(e: any): number
            return e[2] * (1 + (100 - r.parts[side(e[1], left)].Integrity) / 9)
        end
        local list, sum = GROUP[hit.group] or GROUP.chest, 0
        for _, e in ipairs(list) do
            sum += chance(e)
        end
        local at = roll(r) * sum
        for _, e in ipairs(list) do
            at -= chance(e)
            if at <= 0 then
                return side(e[1], left)
            end
        end
        return side(list[#list][1], left)
    end
    -- hit: { amount, max, group = "arm" | "leg" | "chest", attack, blocked, x, z = where it came from, mx, mz, yaw, last = it went down, part = what D.where said }
    function D.hit(r: any, hit: any): string
        local loss = hit.amount / math.max(1, hit.max) * 100
        if not (loss > 0) then
            return ""
        end
        local ahead, right = bearing(hit)
        if hit.steady then -- standing in acid: the feet first, then what is above them
            r.dirt.Acid = math.min(1, r.dirt.Acid + loss * 0.03)
            for _, n in ipairs({ "LeftFoot", "RightFoot", "LeftKnee", "RightKnee" }) do
                wear(r, n, loss * (if string.find(n, "Foot") then 0.6 else 0.25), "Acid", 0, 0)
            end
            return "LeftFoot"
        end
        local kind = KIND[hit.attack] or "Impact"
        local name = if hit.part and r.parts[hit.part] then hit.part else D.where(r, hit)
        local left = string.sub(name, 1, 4) == "Left" or name == "WeaponLeft"
        r.blows += 1
        wear(r, name, loss * 3.1, kind, right, ahead)
        if hit.last and r.parts[name].Integrity > 0 then -- the blow that brought it down breaks what it met
            wear(r, name, math.max(loss * 3, r.parts[name].Integrity - 30), kind, right, ahead)
        end
        r.parts[name].LocalImpactPosition = { math.floor(right * 100 + 0.5) / 100, math.floor(roll(r) * 60 + 20) / 100, math.floor(ahead * 100 + 0.5) / 100 }
        for i, n in ipairs(P.near[name] or {}) do
            wear(r, n, loss * (if i == 1 then 0.8 else 0.45), kind, right, ahead)
        end
        if hit.blocked then
            wear(r, side("Forearm", not left), loss * 1.2, kind, right, ahead)
        end
        if kind == "Acid" then
            r.dirt.Acid = math.min(1, r.dirt.Acid + 0.22)
        elseif kind == "Electrical" then
            r.dirt.Soot = math.min(1, r.dirt.Soot + 0.12)
        end
        return name
    end
    -- An arm came off. Nothing of it is left to repair in the field; the bay needs a new one.
    local TORN = { ArmL = { "LeftArm", "LeftForearm", "LeftHand", "WeaponLeft" }, ArmR = { "RightArm", "RightForearm", "RightHand", "WeaponRight" } } :: { [string]: { string } }
    function D.tear(r: any, limb: string)
        for i, n in ipairs(TORN[limb] or {}) do
            local p = r.parts[n]
            p.Integrity, p.ArmorIntegrity, p.DamageType, p.Torn = 0, 0, "Torn", true
            p.HydraulicDamage, p.ElectricalDamage = 100, math.max(p.ElectricalDamage, 60)
            p.MissingPanels = table.clone(P.plates[n] or {})
            judge(p)
            if i == 1 then
                wear(r, side("Shoulder", limb == "ArmL"), 30, "Crush", 0, 0)
            end
        end
        r.lost = limb
    end
    -- The three old values went up: a repair in the field. It closes wounds, it does not bring plates back.
    function D.mend(r: any, group: string, share: number)
        for _, e in ipairs(GROUP[group] or {}) do
            for _, left in ipairs({ true, false }) do
                local p = r.parts[side(e[1], left)]
                if p.Torn then continue end
                p.Integrity = math.min(100, p.Integrity + (100 - p.Integrity) * share * 0.6)
                judge(p)
            end
        end
    end
    -- Called once a step for each mech: heat, dirt, field repairs. scene: { wet = 0..1, city = boolean }
    function D.tick(r: any, m: any, dt: number, scene: any)
        for _, g in ipairs({ "arm", "leg", "chest" }) do
            local was = r[g] or m[g]
            if m[g] > was + 1 then
                D.mend(r, g, math.clamp((m[g] - was) / 100, 0, 1))
            end
            r[g] = m[g]
        end
        if (m.lost or "") ~= "" and r.lost ~= m.lost then
            D.tear(r, m.lost)
        end
        if m.mode ~= r.mode then
            if m.mode == "Lock" or m.mode == "Critical" then
                wear(r, "CoolingSystem", 9, "Heat", 0, 0)
                wear(r, "Reactor", 4, "Heat", 0, 0)
                r.dirt.Soot = math.min(1, r.dirt.Soot + 0.1)
            end
            r.mode = m.mode
        end
        r.heat = m.heat
        local d = r.dirt
        d.Water = math.clamp(d.Water + (if scene.wet > 0 then scene.wet * 0.05 else -0.02) * dt, 0, 1)
        if (m.walk or 0) > 0.1 then
            d.Dust = math.clamp(d.Dust + (if scene.wet > 0 then -0.02 elseif scene.city then 0.008 else 0.004) * dt, 0, 1)
        end
    end
    function D.splash(r: any, amount: number) -- it stood beside a foe that bled
        r.dirt.Blood = math.min(1, r.dirt.Blood + amount)
    end
    function D.pack(r: any): string
        return P.pack(function(n)
            return r.parts[n].Integrity
        end, function(n)
            return r.dirt[n]
        end, function(part, plate)
            return table.find(r.parts[part].MissingPanels, plate) ~= nil
        end)
    end

    local function round(x: number): number
        return math.floor(x * 10 + 0.5) / 10
    end
    -- What the match leaves behind, taken before the match is cleared. Plain values only, and only parts that are not as new.
    function D.snapshot(r: any, meta: any): any
        local parts, count, gone, sum, armor, weapon = {}, 0, {}, 0, 0, 0
        for _, n in ipairs(P.list) do
            local p = r.parts[n]
            sum += p.Integrity
            armor += p.ArmorIntegrity
            if p.RepairState ~= "None" and count < FIELDS then
                count += 1
                parts[n] = {
                    Integrity = round(p.Integrity), MaximumIntegrity = p.MaximumIntegrity, ArmorIntegrity = round(p.ArmorIntegrity), DamageType = p.DamageType, DamageSeverity = p.DamageSeverity,
                    LocalImpactPosition = table.clone(p.LocalImpactPosition), DamageDirection = table.clone(p.DamageDirection), MissingPanels = table.clone(p.MissingPanels),
                    HeatDamage = round(p.HeatDamage), ElectricalDamage = round(p.ElectricalDamage), HydraulicDamage = round(p.HydraulicDamage), FunctionalState = p.FunctionalState, RepairState = p.RepairState,
                }
            end
            for _, plate in ipairs(p.MissingPanels) do
                table.insert(gone, plate)
            end
        end
        weapon = math.min(r.parts.WeaponLeft.Integrity, r.parts.WeaponRight.Integrity)
        local dirt = {}
        for _, n in ipairs(P.dirt) do
            dirt[n] = math.floor(r.dirt[n] * 100 + 0.5) / 100
        end
        local jobs, long = D.jobs(parts, r.lost)
        return {
            Schema = D.schema, MatchId = meta.MatchId, MechId = meta.MechId, PilotIds = meta.PilotIds, MissionId = meta.MissionId, MapId = meta.MapId, MatchResult = meta.MatchResult,
            PartDamage = parts, Overall = round(sum / #P.list), ArmorDamage = round(100 - armor / #P.list), WeaponDamage = round(100 - weapon), ReactorCondition = round(r.parts.Reactor.Integrity), HeatCondition = round(r.heat or 0),
            HydraulicCondition = round(r.parts.HydraulicSystem.Integrity), MissingParts = gone, LostLimb = r.lost or "", CosmeticDamage = dirt, RepairRequirements = { Jobs = jobs, Seconds = long }, Packed = D.pack(r),
        }
    end

    -- Which work a part needs. The names are those of RepairDirector's procedures.
    local WORK = { Head = "Head", Visor = "Head", Chest = "ChestArmor", Reactor = "Reactor", Back = "ChestArmor", CoolingSystem = "Cooling", HydraulicSystem = "Leg", Pelvis = "Leg" } :: { [string]: string }
    function D.work(name: string, p: any): string
        if #p.MissingPanels > 0 then
            return "MissingPart"
        elseif p.DamageSeverity <= 1 then
            return "Light"
        end
        return WORK[name] or if string.find(name, "Shoulder") then "Shoulder" elseif string.find(name, "Weapon") then "Weapon" elseif string.find(name, "Arm") or string.find(name, "Forearm") or string.find(name, "Hand") then "Arm" else "Leg"
    end
    -- Safety first (reactor, cooling, hydraulics), then what carries the body, then the worst wound. At most five are shown; the rest is done beside them.
    local URGENT = { Reactor = 60, CoolingSystem = 45, HydraulicSystem = 40, LeftKnee = 20, RightKnee = 20, LeftLeg = 20, RightLeg = 20, Pelvis = 15, Chest = 10, Head = 8 } :: { [string]: number }
    -- lost: "ArmL" or "ArmR" is replaced whole: one job ("Limb"), the first; what hung on that arm is new together with it.
    function D.jobs(parts: any, lost: string?): (any, number)
        local list, with = {}, {}
        local torn = TORN[lost or ""] or {}
        local worst = 0
        for _, n in ipairs(P.list) do
            local p = parts[n]
            if p and table.find(torn, n) then
                worst = 5
                if n == torn[1] then table.insert(list, { Part = n, Work = "Limb", Severity = 5, Priority = 999 }) else table.insert(with, n) end
            elseif p then
                worst = math.max(worst, p.DamageSeverity, if #p.MissingPanels > 0 then 3 else 0)
                table.insert(list, { Part = n, Work = D.work(n, p), Severity = p.DamageSeverity, Priority = p.DamageSeverity * 30 + #p.MissingPanels * 25 + (if p.DamageSeverity >= 2 then URGENT[n] or 0 else 0) })
            end
        end
        table.sort(list, function(a, b)
            return a.Priority > b.Priority or (a.Priority == b.Priority and P.index[a.Part] < P.index[b.Part])
        end)
        -- light 5 to 10 seconds, medium 10 to 20, heavy 20 to 35, critical 30 to 45
        local band = ({ [0] = { 0, 0 }, { 5, 10 }, { 10, 20 }, { 20, 35 }, { 30, 45 }, { 30, 45 } })[worst]
        local long = if #list == 0 then 0 else math.min(band[2], band[1] + (#list - 1) * 1.6)
        local show = math.min(#list, 5)
        local sum = 0
        for i = 1, show do
            sum += if list[i].Work == "Limb" then 10 else 1 + list[i].Severity
        end
        local at, jobs = 0, {}
        for i, j in ipairs(list) do
            if i > show then
                table.insert(jobs, { Part = j.Part, Work = j.Work, Severity = j.Severity, Start = 0, Seconds = round(long), Aside = true })
            else
                local mine = long * (if j.Work == "Limb" then 10 else 1 + j.Severity) / sum
                table.insert(jobs, { Part = j.Part, Work = j.Work, Severity = j.Severity, Start = round(at), Seconds = round(mine) })
                if j.Work == "Limb" then for _, n in ipairs(with) do table.insert(jobs, { Part = n, Work = "Limb", Severity = 5, Start = round(at), Seconds = round(mine), Aside = true }) end end
                at += mine
            end
        end
        return jobs, round(long)
    end
    return D
end
