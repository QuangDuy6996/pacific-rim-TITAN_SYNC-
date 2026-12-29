--!strict
-- What a mech does in its bay: checks, open armour, the reactor coming up, waking. Only a picture; nothing here touches a match.
-- A clip is one row of keys over seconds: the body's channels (see MechMoves), armour, light, cameras, states and events.
-- Events come once each and in order whatever the frame rate; after Skip only Cleanup follows. See reports/MAINTENANCE_CONTRACT050.md.
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local M = {}
M.__index = M
M.clips = {} :: { [string]: any }

-- the pose without power: head down, shoulders sunk, hands loose
local OFF = { hip = { 0, 0, 0.02, 0 }, chest = { 0, -0.1, 0 }, near = { 0.08, 0.02, 0, 0.08, 0.38 }, far = { 0.05, 0.03, 0, 0.12, 0.34 }, head = { 0, -0.36 }, shrug = { -0.8 } }
local ON = { hip = { 0, 0, 0, 0 }, chest = { 0, 0, 0 }, near = { 0.02, 0.07, 0, 0.2, 0.3 }, far = { 0.02, 0.07, 0, 0.2, 0.3 }, head = { 0, 0 }, shrug = { 0 } }
local TRACKS = { "reactor", "spin", "visor", "lamps", "heat", "vent", "blue" }

local function row(t: number, v: { number }): { number }
    local r = { t }
    for i, x in v do
        r[i + 1] = x
    end
    return r
end
-- keys: what happens between the pose at the start and the pose at the end
local function clip(name: string, long: number, from: any, to: any, m: any)
    m.name, m.long, m.pose = name, long, true
    for _, ch in { "hip", "chest", "near", "far", "head", "shrug" } do
        local keys = { row(0, from[ch]) }
        for _, k in m[ch] or {} do
            table.insert(keys, k)
        end
        if keys[#keys][1] < long then
            table.insert(keys, row(math.max(keys[#keys][1] + 0.01, long - (m.settle or 0.8)), to[ch]))
        end
        m[ch] = keys
    end
    for _, t in TRACKS do
        m[t] = m[t] or { { 0, if to == ON and from == ON and t ~= "heat" and t ~= "vent" and t ~= "blue" then (if t == "spin" then 2.2 else 1) else 0 } }
    end
    m.stay = to == OFF
    M.clips[name] = m
end
local FISTS = { 1.0, 1.0, 1.0, 1.0, 0.9 }
M.add, M.OFF, M.ON = clip, OFF, ON -- for MechStartup

clip("Offline", 4, OFF, OFF, { states = { { 0, "Offline" } }, cams = { { 0, "FullBodyReveal" } }, events = {} })
clip("FirstStartup", 18.5, OFF, ON, {
    settle = 1.4,
    reactor = { { 0, 0 }, { 2.0, 0 }, { 2.5, 0.06 }, { 2.6, 0.02 }, { 2.75, 0.07 }, { 4.5, 0.12 }, { 5.5, 0.55 }, { 5.7, 0.42 }, { 6.5, 0.8 }, { 7.0, 1.15 }, { 8, 1 } },
    spin = { { 0, 0 }, { 2.5, 0 }, { 3.5, 1.2 }, { 4.5, 5 }, { 6.5, 11 }, { 9, 7 }, { 18.5, 2.2 } },
    lamps = { { 0, 0 }, { 7.3, 0 }, { 7.38, 1 }, { 7.46, 0.1 }, { 7.6, 1 } },
    visor = { { 0, 0 }, { 8.1, 0 }, { 8.2, 0.7 }, { 8.28, 0.15 }, { 8.45, 0.9 }, { 8.55, 0.5 }, { 9.0, 1 } },
    head = { row(8.4, OFF.head), { 9.5, 0, 0.03 }, { 9.8, 0, -0.01 }, { 10.3, 0.2, 0 }, { 10.75, 0.2, 0 }, { 11.4, -0.16, 0.02 }, { 11.7, -0.16, 0.02 }, { 12.3, 0, 0 } },
    tapN = { { 0, 0, 0, 0, 0, 0 }, { 10.4, 0, 0, 0, 0, 0 }, { 10.75, 0, 0, 0, 1, 0 }, { 11.05, 0, 0, 1, 1, 0 }, { 11.35, 0, 1, 1, 1, 0 }, { 11.65, 1, 1, 1, 1, 0 }, row(11.95, FISTS), row(12.6, FISTS), { 13.3, -0.25, -0.25, -0.25, -0.25, -0.2 }, { 14.2, 0, 0, 0, 0, 0 } },
    tapF = { { 0, 0, 0, 0, 0, 0 }, { 10.7, 0, 0, 0, 0, 0 }, { 11.05, 0, 0, 0, 1, 0 }, { 11.35, 0, 0, 1, 1, 0 }, { 11.65, 0, 1, 1, 1, 0 }, { 11.95, 1, 1, 1, 1, 0 }, row(12.25, FISTS), row(12.8, FISTS), { 13.6, 0, 0, 0, 0, 0 } },
    near = { row(10.2, OFF.near), { 11.2, 0.3, 0.05, -0.1, 1.15, 0.35 }, { 12.6, 0.32, 0.05, -0.1, 1.2, 0.3 }, { 13.6, 0.1, 0.12, 0, 0.45, 0.3 } },
    shrug = { row(12.2, OFF.shrug), { 13.1, 1 }, { 13.5, 0.9 }, { 14.4, 0 } },
    chest = { row(12.4, OFF.chest), { 13.5, 0, 0.1, 0 }, { 14.3, 0, 0.08, 0 }, { 15.2, 0.1, 0, 0.02 }, { 16.2, -0.08, 0, -0.02 } },
    hip = { row(13.8, OFF.hip), { 14.7, 0, 0, 0.015, 0.09 }, { 15.5, 0, 0, 0.015, -0.09 }, { 16.1, 0, 0, 0.075, 0 }, { 16.5, 0, 0, 0.08, 0 }, { 17.2, 0, 0, -0.005, 0 } },
    panels = { Chest = { { 0, 0, 0, 0, 0 }, { 12.8, 0, 0, 0, 0 }, { 13.6, 0, 0, 0, 0.5 }, { 14.6, 0, 0, 0, 0.5 }, { 15.2, 0, 0, 0, 0 } } },
    vent = { { 0, 0 }, { 13.5, 0 }, { 13.7, 1 }, { 14.6, 0 } },
    states = { { 0, "Offline" }, { 0.6, "PowerConnected" }, { 2.0, "ReactorStartup" }, { 9.2, "SystemCheck" }, { 14, "PilotSync" }, { 16.6, "CombatReady" } },
    cams = { { 0, "HangarLowAngle" }, { 2.0, "ReactorCloseUp" }, { 7.2, "HeadCloseUp" }, { 10.2, "HandMechanicalTest" }, { 12.4, "ShoulderRepair" }, { 15.3, "KneePistonTest" }, { 16.8, "FullBodyReveal" } },
    events = { { 0, "MaintenanceStart" }, { 0.6, "PowerConnected" }, { 2.0, "ReactorStarting", { seconds = 4.5 } }, { 6.5, "ReactorStable" }, { 14, "PilotConnected" }, { 16.6, "RobotOnline" }, { 17.2, "ReleasePlatform" }, { 17.8, "DeploymentReady" }, { 18.4, "MaintenanceEnd" } },
})
-- A clip again from a later moment on, in a shorter time.
function M.shorter(source: string, name: string, from: number, long: number): any
    local src = M.clips[source]
    local k = long / (src.long - from)
    local function shorter(x: any): any
        if type(x) ~= "table" then
            return x
        end
        local out = {}
        for key, v in x do
            out[key] = if type(v) == "table" and type(v[1]) == "number" and type(x) == "table" and #x > 0 then (function()
                local r = table.clone(v)
                r[1] = math.max(0, (r[1] - from) * k)
                return r
            end)() else shorter(v)
        end
        return out
    end
    local m = shorter(src)
    m.name, m.long, m.pose, m.stay = name, long, true, false
    M.clips[name] = m
    return m
end
-- the same waking for a pilot who has seen it: from the reactor on, faster
M.shorter("FirstStartup", "QuickDeployment", 2.0, 6.5).cams = { { 0, "ReactorCloseUp" }, { 1.9, "HeadCloseUp" }, { 3.4, "FullBodyReveal" } }
clip("HandTest", 7, ON, ON, {
    near = { { 0.9, 0.75, 0.02, -0.15, 1.35, 0.1 }, { 6.0, 0.75, 0.02, -0.15, 1.35, 0.1 } },
    tapN = { { 0, 0, 0, 0, 0, 0 }, { 1.2, 0, 0, 0, 0, 0 }, { 1.5, 1.2, 0, 0, 0, 0 }, { 1.8, 0, 1.2, 0, 0, 0 }, { 2.1, 0, 0, 1.2, 0, 0 }, { 2.4, 0, 0, 0, 1.2, 0 }, { 2.7, 0, 0, 0, 0, 1.2 }, { 3.0, 0, 0, 0, 0, 0 }, { 3.5, 1.3, 1.3, 1.3, 1.3, 1.2 }, { 4.0, 1.3, 1.3, 1.3, 1.3, 1.2 }, { 4.5, 0, 0, 0, 0, 0 }, { 7, 0, 0, 0, 0, 0 } },
    wristN = { { 0, 0, 0 }, { 3.9, 0, 0 }, { 4.5, 0, 0.9 }, { 5.1, 0, -0.7 }, { 5.5, 0.3, 0 }, { 5.8, -0.3, 0 }, { 6.2, 0, 0 } },
    head = { { 1.2, -0.3, -0.18 }, { 5.6, -0.3, -0.18 } },
    states = { { 0, "SystemCheck" } }, cams = { { 0, "HandMechanicalTest" } }, events = { { 0, "InspectionStart", { socket = "RepairArmR" } }, { 6.9, "MaintenanceEnd" } },
})
-- The free way of every plate was measured on the mesh (tools/mech_panels050.py): front shell straight ahead, collar straight up,
-- back armour straight back. Each clears the body before it turns away to the crane.
clip("ArmorInstallation", 16, OFF, OFF, { -- plates come from the crane, slow down, line up, slide in and are bolted: back, front, collar, shoulders, arms
    reactor = { { 0, 0.05 } },
    panels = {
        ChestBack = { { 0, -11, 5, 0, 0 }, { 1.6, -4.2, 0.4, 0, 0 }, { 2.2, -3.4, 0, 0, 0 }, { 3.4, -0.3, 0, 0, 0 }, { 3.7, -0.25, 0, 0, 0 }, { 3.9, 0, 0, 0, 0 } },
        ChestArmor = { { 0, 14, 5, 0, 0 }, { 2.2, 10, 2.4, 0, 0.05 }, { 4.0, 4.4, 0.15, 0, 0 }, { 4.7, 3.8, 0, 0, 0 }, { 6.0, 0.35, 0, 0, 0 }, { 6.5, 0.3, 0, 0, 0 }, { 6.75, 0, 0, 0, 0 } },
        ChestCollar = { { 0, 3, 14, 0, 0 }, { 5.4, 1, 10, 0, 0.08 }, { 7.2, 0, 3.4, 0, 0 }, { 8.2, 0, 0.35, 0, 0 }, { 8.5, 0, 0.3, 0, 0 }, { 8.7, 0, 0, 0, 0 } },
        Plate = { { 0, 0, 10, 9, 0.5 }, { 7.0, 0, 7, 5, 0.3 }, { 9.2, 0, 2.6, 1.0, 0.08 }, { 9.8, 0, 2.3, 0.7, 0 }, { 11.0, 0, 0.25, 0, 0 }, { 11.4, 0, 0.22, 0, 0 }, { 11.6, 0, 0, 0, 0 } },
        PanelA = { { 0, 0, 0, 0, 1.2 }, { 13.1, 0, 0, 0, 1.2 }, { 13.9, 0, 0, 0, 0.06 }, { 14.1, 0, 0, 0, 0 } }, PanelB = { { 0, 0, 0, 0, 0.4 }, { 12.7, 0, 0, 0, 0.4 }, { 13.5, 0, 0, 0, 0.05 }, { 13.7, 0, 0, 0, 0 } }, PanelC = { { 0, 0, 0, 0, 0.7 }, { 12.3, 0, 0, 0, 0.7 }, { 13.1, 0, 0, 0, 0.06 }, { 13.3, 0, 0, 0, 0 } },
    },
    shakes = { { 3.9, 0.35 }, { 6.75, 0.55 }, { 7.05, 0.2 }, { 8.7, 0.3 }, { 11.6, 0.5 }, { 13.3, 0.14 }, { 13.7, 0.14 }, { 14.1, 0.14 } },
    states = { { 0, "Maintenance" }, { 1, "ArmorInstallation" }, { 14.6, "Inspection" } }, cams = { { 0, "BackArmor" }, { 4.0, "ArmorInstallation" }, { 7.0, "ShoulderRepair" }, { 12.0, "ForearmPanels" }, { 14.4, "FullBodyReveal" } },
    events = {
        { 0, "MaintenanceStart" }, { 3.4, "ArmorAttached", { panel = "ChestBack" } }, { 3.9, "ArmorLocked", { panel = "ChestBack", index = 1, count = 5 } }, { 6.0, "ArmorAttached", { panel = "ChestArmor" } }, { 6.75, "ArmorLocked", { panel = "ChestArmor", index = 2, count = 5 } },
        { 8.2, "ArmorAttached", { panel = "ChestCollar" } }, { 8.7, "ArmorLocked", { panel = "ChestCollar", index = 3, count = 5 } }, { 11.0, "ArmorAttached", { panel = "Plate" } }, { 11.6, "ArmorLocked", { panel = "Plate", index = 4, count = 5 } }, { 14.1, "ArmorLocked", { panel = "Panels", index = 5, count = 5 } }, { 15.9, "MaintenanceEnd" },
    },
})
clip("ArmorRemoval", 11, OFF, OFF, {
    reactor = { { 0, 0.05 } },
    panels = {
        PanelA = { { 0, 0, 0, 0, 0 }, { 0.6, 0, 0, 0, 0 }, { 1.5, 0, 0, 0, 1.2 } }, PanelB = { { 0, 0, 0, 0, 0 }, { 0.9, 0, 0, 0, 0 }, { 1.8, 0, 0, 0, 0.4 } }, PanelC = { { 0, 0, 0, 0, 0 }, { 1.2, 0, 0, 0, 0 }, { 2.1, 0, 0, 0, 0.7 } },
        Plate = { { 0, 0, 0, 0, 0 }, { 2.6, 0, 0, 0, 0 }, { 2.9, 0, 0.25, 0, 0 }, { 3.2, 0, 0.25, 0, 0 }, { 4.6, 0, 2.6, 1.0, 0.08 }, { 6.8, 0, 10, 9, 0.5 } },
        ChestCollar = { { 0, 0, 0, 0, 0 }, { 4.2, 0, 0, 0, 0 }, { 4.5, 0, 0.3, 0, 0 }, { 4.7, 0, 0.3, 0, 0 }, { 6.0, 0, 3.4, 0, 0 }, { 8.4, 3, 14, 0, 0 } },
        ChestArmor = { { 0, 0, 0, 0, 0 }, { 5.6, 0, 0, 0, 0 }, { 5.9, 0.35, 0, 0, 0 }, { 6.2, 0.35, 0, 0, 0 }, { 7.5, 4.2, 0, 0, 0 }, { 10.4, 14, 5, 0, 0 } },
        ChestBack = { { 0, 0, 0, 0, 0 }, { 7.0, 0, 0, 0, 0 }, { 7.3, -0.3, 0, 0, 0 }, { 7.5, -0.3, 0, 0, 0 }, { 8.7, -3.6, 0, 0, 0 }, { 10.8, -11, 5, 0, 0 } },
    },
    shakes = { { 0.6, 0.12 }, { 2.6, 0.3 }, { 4.2, 0.2 }, { 5.6, 0.4 }, { 7.0, 0.25 } },
    states = { { 0, "Maintenance" }, { 0.5, "ArmorRemoval" } }, cams = { { 0, "ForearmPanels" }, { 2.4, "ShoulderRepair" }, { 5.4, "ArmorInstallation" }, { 9.4, "FullBodyReveal" } },
    events = { { 0, "MaintenanceStart" }, { 2.6, "ArmorReleased", { panel = "Plate" } }, { 4.2, "ArmorReleased", { panel = "ChestCollar" } }, { 5.6, "ArmorReleased", { panel = "ChestArmor" } }, { 7.0, "ArmorReleased", { panel = "ChestBack" } }, { 10.9, "MaintenanceEnd" } },
})
local function repair(name: string, long: number, heavy: boolean)
    local a, b = long * 0.2, long * 0.62
    clip(name, long, ON, ON, {
        reactor = { { 0, 0.7 }, { 0.4, 0.35 }, { 0.6, 0.8 }, { 1.0, 0.3 }, { 1.6, 0.5 }, { a, 0.12 }, { b, 0.12 }, { b + 0.8, 0.7 }, { long - 1.5, 1 } }, spin = { { 0, 4 }, { a, 0.6 }, { b, 0.6 }, { long, 2.2 } },
        lamps = { { 0, 1 }, { 0.5, 0.2 }, { 0.6, 1 }, { a, 0.15 }, { b + 1, 0.15 }, { b + 1.1, 1 } }, visor = { { 0, 1 }, { a, 0.1 }, { b + 1.2, 0.1 }, { b + 1.5, 1 } },
        heat = { { 0, 1 }, { a, 0.8 }, { b, 0.1 }, { long, 0 } }, vent = { { 0, 0 }, { 0.8, 1 }, { a + 1, 0.8 }, { b, 0 } },
        near = { { a, 0.3, 0.12, 0, 0.5, 0.3 }, { b, 0.3, 0.12, 0, 0.5, 0.3 }, { b + 1.4, 0.5, 0.1, -0.1, 1.3, 0.3 }, { long - 1.6, 0.3, 0.1, 0, 0.8, 0.3 } },
        far = { row(a, OFF.far), row(b + 0.5, OFF.far) }, head = { { a, 0.12, -0.32 }, { b + 0.8, 0.12, -0.32 }, { b + 1.8, -0.25, -0.12 }, { long - 1.4, -0.25, -0.12 } },
        chest = { { a, 0.03, -0.08, 0.02 }, { b + 0.8, 0.03, -0.08, 0.02 } }, shrug = { { a, -0.7 }, { b + 0.8, -0.7 } }, hip = { { a, 0, 0, 0.02, -0.02 }, { b + 0.8, 0, 0, 0.02, -0.02 } },
        tapN = { { 0, 0, 0, 0, 0, 0 }, { b + 1.4, 0, 0, 0, 0, 0 }, row(b + 2, FISTS), { b + 2.6, 0, 0, 0, 0, 0 } },
        panels = {
            Chest = { { 0, 0, 0, 0, 0 }, { a - 0.6, 0, 0, 0, 0 }, { a + 0.5, 0, 0, 0, 0.6 }, { b, 0, 0, 0, 0.6 }, { b + 0.9, 0, 0, 0, 0 } },
            PanelA_R = { { 0, 0, 0, 0, 0 }, { a, 0, 0, 0, 0 }, { a + 0.8, 0, 0, 0, 1.2 }, { b, 0, 0, 0, 1.2 }, { b + 0.8, 0, 0, 0, 0 } }, PanelB_R = { { 0, 0, 0, 0, 0 }, { a + 0.2, 0, 0, 0, 0 }, { a + 1, 0, 0, 0, 0.4 }, { b + 0.2, 0, 0, 0, 0.4 }, { b + 1, 0, 0, 0, 0 } },
            ChestArmor = if heavy then { { 0, 0, 0, 0, 0 }, { a + 0.6, 0, 0, 0, 0 }, { a + 0.9, 0.35, 0, 0, 0 }, { a + 2.6, 5, 1.2, 0, 0 }, { b - 2, 5, 1.2, 0, 0 }, { b - 0.8, 0.35, 0, 0, 0 }, { b - 0.3, 0, 0, 0, 0 } } else nil,
        },
        shakes = { { b + 0.8, 0.25 }, { b + 1, 0.15 }, if heavy then { b - 0.3, 0.5 } else { b + 0.9, 0.2 } },
        states = { { 0, "ReturnToHangar" }, { 0.6, "Damaged" }, { a, "Inspection" }, { a + 1.2, "Repair" }, { b, "SystemCheck" }, { long - 1.2, "CombatReady" } },
        cams = { { 0, "FullBodyReveal" }, { a - 0.4, "ArmorInstallation" }, { a + (b - a) * 0.5, "ForearmPanels" }, { b + 1.2, "HeadCloseUp" }, { long - 1.6, "FullBodyReveal" } },
        events = { { 0, "MaintenanceStart" }, { a, "InspectionStart", { socket = "RepairChest" } }, { a + 1.2, "RepairStart", { socket = "RepairArmR", seconds = b - a - 1.6 } }, { b + 0.9, "ArmorLocked", { panel = "Chest", index = 1, count = 1 } }, { long - 1.2, "RobotOnline" }, { long - 0.1, "MaintenanceEnd" } },
        limpTo = b,
    })
end
repair("PostBattleRepair", 12, false)
repair("HeavyRepair", 20, true)
clip("WeaponInstallation", 8, ON, ON, {
    near = { { 1.0, 1.1, 0.1, 0, 0.45, 0.9 }, { 6.6, 1.1, 0.1, 0, 0.45, 0.9 } }, head = { { 1.0, -0.35, -0.05 }, { 6.4, -0.35, -0.05 } },
    panels = { PanelA_R = { { 0, 0, 0, 0, 0 }, { 0.8, 0, 0, 0, 0 }, { 1.7, 0, 0, 0, 1.2 }, { 3.6, 0, 0, 0, 1.2 }, { 4.4, 0, 0, 0, 0 } }, PanelB_R = { { 0, 0, 0, 0, 0 }, { 1.0, 0, 0, 0, 0 }, { 1.9, 0, 0, 0, 0.4 }, { 3.8, 0, 0, 0, 0.4 }, { 4.6, 0, 0, 0, 0 } } },
    wristN = { { 0, 0, 0 }, { 5.2, 0, 0 }, { 5.6, 0, 0.5 }, { 6.2, 0, 0 } }, blade = { 4.9, 6.6 }, shakes = { { 4.4, 0.2 }, { 5.4, 0.2 } },
    states = { { 0, "Maintenance" }, { 4.6, "SystemCheck" } }, cams = { { 0, "HandMechanicalTest" }, { 4.8, "FullBodyReveal" } },
    events = { { 0, "MaintenanceStart" }, { 1.9, "InspectionStart", { socket = "WeaponSocket" } }, { 4.6, "ArmorLocked", { panel = "Weapon", index = 1, count = 1 } }, { 7.9, "MaintenanceEnd" } },
})
clip("EmergencyShutdown", 4, ON, OFF, {
    reactor = { { 0, 1 }, { 0.2, 0.3 }, { 0.35, 1.2 }, { 0.6, 0.2 }, { 0.8, 0.7 }, { 1.5, 0.05 }, { 4, 0 } }, spin = { { 0, 9 }, { 3.6, 0 } }, lamps = { { 0, 1 }, { 0.4, 0.1 }, { 0.5, 1 }, { 1.1, 0 } }, visor = { { 0, 1 }, { 0.9, 1 }, { 1.0, 0.2 }, { 1.1, 0.7 }, { 1.4, 0 } },
    settle = 1.6, heat = { { 0, 1 }, { 4, 0.6 } }, vent = { { 0, 1 }, { 3, 0.4 } }, states = { { 0, "EmergencyShutdown" }, { 3.5, "Offline" } }, cams = { { 0, "FullBodyReveal" } }, events = { { 0, "MaintenanceStart" }, { 3.9, "MaintenanceEnd" } },
})

-- ---- cameras: joint looked at, where the lens stands from it (right, up, back; the mech faces minus Z), aim offset, view angle, drift -----------
M.cameras = {
    ReactorCloseUp = { "Turbine", V(3.2, -1.6, -8.5), V(0, 0.2, 0), 38, V(-1.4, 0.8, 1.6) },
    HeadCloseUp = { "Head", V(-3.6, -1.4, -7.5), V(0, 0.4, 0), 36, V(1.6, 0.9, 0.6) },
    ShoulderRepair = { "Torso", V(12, 6.5, -11), V(1.5, 1.8, 0), 40, V(-2, -0.6, 0) },
    HandMechanicalTest = { "Forearm_R", V(5, 2.6, -14), V(-0.6, 0, -4.6), 42, V(-1.6, 0.5, 0.6) },
    ForearmPanels = { "Forearm_R", V(8, 0.6, -8), V(0, -1.6, -0.6), 42, V(-1.4, 0.4, 0.4) },
    BackArmor = { "Torso", V(-13, 4, 15), V(0, 0.6, 2.6), 42, V(2.4, -0.4, 0) },
    KneePistonTest = { "Shin_R", V(7, 1.5, -10), V(-1.5, 0.5, 0), 42, V(-1, 1.2, 0) },
    ArmorInstallation = { "Torso", V(-15, 1.2, -15), V(0, -0.8, -2.5), 42, V(3, 0.6, 0) },
    FullBodyReveal = { "Spine", V(-13, -8, -40), V(0, -1.2, 0), 44, V(4, 1.5, -3) },
    HangarLowAngle = { "Spine", V(6, -12.6, -24), V(0, 2.5, 0), 58, V(-3, 0.6, 0) },
    PilotEntry = { "Head", V(0.5, 7, 9), V(0, 0, -1), 46, V(0, -2.4, -1.5) },
    DeploymentTransition = { "Spine", V(16, 4, 30), V(0, 3, -20), 50, V(0, 1, -8) },
} :: { [string]: any }

local function read(keys: any, t: number, ease: boolean): { number }
    local n, i = #keys, 1
    while i < n and keys[i + 1][1] <= t do
        i += 1
    end
    local a, b = keys[i], keys[math.min(i + 1, n)]
    local k = if b[1] > a[1] then math.clamp((t - a[1]) / (b[1] - a[1]), 0, 1) else 1
    if ease then
        k = k * k * (3 - 2 * k)
    end
    local out = {}
    for j = 2, #a do
        out[j - 1] = a[j] + (b[j] - a[j]) * k
    end
    return out
end
M.read = read

-- colour of the reactor by its level: dull red when it catches, orange when it carries, nearly white at the peak
function M.heatColor(level: number): (number, number, number)
    local a = math.clamp(level / 0.55, 0, 1)
    local b = math.clamp((level - 0.55) / 0.65, 0, 1)
    return 0.55 + 0.45 * a, 0.03 + 0.27 * a + 0.5 * b, 0.01 + 0.05 * a + 0.5 * b
end

-- loco: the HeavyLocomotion body. on(name, data): called for every event.
function M.new(loco: any, on: (string, any) -> ()): any
    return setmetatable({ loco = loco, on = on, clip = nil, t = 0, state = "CombatReady", reactor = 1, spin = 2.2, visor = 1, lamps = 1, heat = 0, vent = 0, blue = 0, camera = nil }, M)
end
local function fire(self: any, name: string, data: any?)
    local d = if data then table.clone(data) else {}
    d.time, d.clip = self.t, self.clip and self.clip.name
    self.on(name, d)
end
function M:play(name: string, side: string?)
    if self.clip then
        self:Skip()
    end
    local c = M.clips[name]
    assert(c, `no clip {name}`)
    self.clip, self.t, self.event, self.shake = c, 0, 1, 1
    self.loco:play(c, nil, side)
end
local function tracks(self: any)
    local c, t = self.clip, self.t
    for _, k in TRACKS do
        self[k] = read(c[k], t, false)[1]
    end
    local put = self.loco.panels
    local size = self.loco.scale / 0.3404835
    for name, keys in c.panels or {} do
        local v = read(keys, t, true)
        for _, side in { "", "_L", "_R" } do
            local j = name .. side
            if self.loco.rest[j] and not (side == "" and string.find(name, "_[LR]$") == nil and self.loco.rest[name .. "_L"]) then
                local k = if string.sub(j, -2) == "_L" then -1 elseif string.sub(j, -2) == "_R" then 1 else 0
                local still = math.abs(v[1]) + math.abs(v[2]) + math.abs(v[3]) + math.abs(v[4]) < 1e-5
                put[j] = if still then nil else F(V(k * v[3], v[2], -v[1]) * size) * (if k == 0 then A(v[4], 0, 0) else M.hinge(name, k, v[4]))
            end
        end
    end
    for _, s in c.states do
        if t >= s[1] then self.state = s[2] end
    end
    for _, s in c.cams do
        if t >= s[1] then self.camera, self.cameraAt = s[2], t - s[1] end
    end
end
-- which way each panel swings, measured with tools/mech_panels050.py turn; k is -1 on the left and 1 on the right
function M.hinge(name: string, k: number, angle: number): CFrame
    if string.find(name, "^PanelB") then
        return A(0, -k * angle, 0)
    elseif string.find(name, "^PanelC") then
        return A(0, k * angle, 0)
    elseif string.find(name, "^Plate") then
        return A(0, 0, k * angle)
    end
    return A(angle, 0, 0) -- PanelA and the chest flaps
end
-- Returns what the body needs from its input: spin of the fan, blade out.
function M:step(dt: number): any
    local c = self.clip
    if not c then
        return { spin = self.spin }
    end
    self.t = math.min(self.t + dt, c.long)
    while c.shakes and self.clip == c and c.shakes[self.shake] and self.t >= c.shakes[self.shake][1] do -- a bolt goes home: the frame answers
        local f = c.shakes[self.shake][2]
        self.loco.thud.v -= 2.4 * f
        self.loco.hitP.v += 0.5 * f
        self.loco.plate.v += 5 * f
        self.shake += 1
    end
    tracks(self)
    while self.clip == c and c.events[self.event] and self.t >= c.events[self.event][1] do
        local e = c.events[self.event]
        self.event += 1
        fire(self, e[2], e[3])
    end
    local blade = c.blade ~= nil and self.t > c.blade[1] and self.t < c.blade[2]
    if self.clip == c and self.t >= c.long then
        self:finish()
    end
    return { spin = self.spin, blade = blade }
end
function M:finish()
    fire(self, "Cleanup")
    if not (self.clip and self.clip.stay) then
        table.clear(self.loco.panels)
    end
    self.clip, self.camera = nil, nil
end
-- To the end at once. Safe at any time, also twice.
function M:Skip()
    local c = self.clip
    if not c then
        return
    end
    self.t = c.long
    tracks(self)
    fire(self, "Skip")
    if self.clip ~= c then
        return
    end
    if c.stay then
        self.loco:play(c)
        self.loco.action.t, self.loco.action.hit, self.loco.action.mark = c.long, true, 99
        self.loco.fade, self.loco.last = nil, nil
    else
        self.loco:stop()
    end
    self:finish()
end
function M:Reset()
    self:Skip()
    self.loco:stop()
    table.clear(self.loco.panels)
    self.state, self.reactor, self.spin, self.visor, self.lamps, self.heat, self.vent, self.blue = "CombatReady", 1, 2.2, 1, 1, 0, 0, 0
end
function M:Destroy()
    self:Reset()
    self.on = function() end
end
-- The lens for a named shot; time makes it drift slowly.
function M.lens(name: string, loco: any, time: number): (CFrame, number)
    local c = M.cameras[name]
    local size = loco.scale / 0.3404835
    local joint = if loco.rest[c[1]] then c[1] else "Torso"
    local body = F(loco.at) * A(0, loco.yaw, 0)
    local at = body * loco.rest[joint]
    if c[6] and loco.pose[joint] then -- a hand that is lifted: the lens looks at where it is, half of its way
        at = at:Lerp(loco.pose[joint].Position, c[6])
    end
    local k = time / (time + 6)
    return CFrame.lookAt(at + body:VectorToWorldSpace(c[2] + c[5] * k) * size, at + body:VectorToWorldSpace(c[3]) * size), c[4]
end
return M
