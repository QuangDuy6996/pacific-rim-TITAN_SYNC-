--!strict
-- Machine sound in layers, led by the marks of the moves and by the engine's own numbers, so that nothing sounds before it happens.
-- Every layer is a sound that comes with Roblox itself, bent by pitch and filters. They are stand-ins with the right timing:
-- real recordings can take their place in KIT without touching anything else. Nothing here comes from a film.
local S = {}
S.__index = S
local P = "rbxasset://sounds/"
local BOOM, CLANK, STEP, RISE, WIND, WATER = P .. "impact_explosion_03.mp3", P .. "action_jump_land.mp3", P .. "action_footsteps_plastic.mp3", P .. "action_get_up.mp3", P .. "action_falling.mp3", P .. "impact_water.mp3"
-- sound, speed, volume, seconds later, low tones lifted?
S.kit = {
    Servo = { { RISE, 0.42, 0.22, 0 } }, PistonLoad = { { RISE, 0.3, 0.35, 0 }, { WIND, 1.6, 0.12, 0, 0.35 } }, PistonFire = { { CLANK, 0.5, 0.45, 0 }, { WIND, 2.2, 0.25, 0, 0.25 } },
    PanelUnlock = { { CLANK, 0.9, 0.3, 0 }, { CLANK, 1.15, 0.2, 0.06 } }, PanelLock = { { CLANK, 0.62, 0.5, 0 }, { STEP, 0.45, 0.35, 0.03 } }, PanelClose = { { RISE, 0.5, 0.28, 0 } },
    BitLight = { { CLANK, 1.9, 0.22, 0 } }, BitHeavy = { { CLANK, 0.85, 0.5, 0 }, { BOOM, 1.4, 0.3, 0 }, { CLANK, 1.3, 0.2, 0.09 } }, WireOff = { { CLANK, 1.4, 0.3, 0 }, { WIND, 3, 0.3, 0, 0.45 } }, FlapUp = { { RISE, 0.5, 0.3, 0 }, { CLANK, 0.8, 0.25, 0.5 } },
    LimbSeat = { { BOOM, 0.6, 0.45, 0 }, { CLANK, 0.32, 0.9, 0 }, { CLANK, 0.75, 0.4, 0.22 }, { CLANK, 0.8, 0.35, 0.4 } },
    TowerGo = { { CLANK, 0.4, 0.6, 0 }, { RISE, 0.22, 0.5, 0 }, { WIND, 0.5, 0.35, 0, 2.6 } }, TowerStop = { { CLANK, 0.36, 0.8, 0 }, { BOOM, 0.5, 0.35, 0 }, { CLANK, 0.6, 0.3, 0.16 } },
    RackLock = { { CLANK, 0.7, 0.45, 0 }, { CLANK, 0.8, 0.35, 0.07 } }, ChestLamps = { { CLANK, 2.2, 0.12, 0 } }, Lock = { { CLANK, 0.55, 0.5, 0 } }, Settle = { { STEP, 0.4, 0.3, 0 } }, Strain = { { RISE, 0.26, 0.4, 0 } },
    ThrustPilot = { { WIND, 2.6, 0.2, 0, 0.3 } }, ThrustFire = { { BOOM, 0.75, 0.7, 0 }, { WIND, 1.3, 0.6, 0, 0.8 } }, ThrustOut = { { WIND, 0.8, 0.25, 0, 0.5 } }, Vent = { { WIND, 2.9, 0.35, 0, 0.9 } }, Overheat = { { WIND, 3.2, 0.4, 0, 0.7 }, { CLANK, 1.8, 0.25, 0 } },
    PlasmaDeploy = { { CLANK, 0.8, 0.35, 0 }, { RISE, 0.55, 0.3, 0.05 } }, PlasmaCharge = { { WIND, 1.9, 0.35, 0, 0.9 } }, PlasmaReady = { { CLANK, 1.5, 0.25, 0 } }, PlasmaFire = { { BOOM, 1.35, 0.75, 0 }, { WIND, 2.4, 0.55, 0, 0.7 } }, PlasmaEnd = { { CLANK, 0.6, 0.3, 0 } },
    BladeSlide = { { RISE, 1.5, 0.3, 0 }, { CLANK, 1.7, 0.2, 0.05 } }, BladeLock = { { CLANK, 1.3, 0.45, 0 } }, BladeSwing = { { WIND, 1.5, 0.45, 0, 0.35 } }, BladePull = { { RISE, 1.2, 0.3, 0 } }, Jam = { { CLANK, 1, 0.45, 0 }, { STEP, 0.7, 0.3, 0.05 } },
    MissileFire = { { BOOM, 1.7, 0.4, 0 }, { WIND, 2.2, 0.3, 0, 0.5 } }, CannonFire = { { BOOM, 0.9, 0.9, 0 } }, GroundSlam = { { BOOM, 0.45, 1, 0 }, { STEP, 0.3, 0.8, 0.02 } }, BodyCollision = { { BOOM, 0.6, 0.8, 0 }, { CLANK, 0.4, 0.7, 0 } },
    Clamp = { { CLANK, 0.5, 0.5, 0 } }, Deflect = { { CLANK, 1.1, 0.7, 0 }, { BOOM, 1.5, 0.3, 0 } }, HandPlant = { { STEP, 0.32, 0.6, 0 }, { BOOM, 0.6, 0.35, 0 } }, KneePlant = { { STEP, 0.3, 0.7, 0 }, { BOOM, 0.5, 0.45, 0 } }, KaijuFall = { { BOOM, 0.35, 1, 0 }, { STEP, 0.25, 0.8, 0.04 } }, HeadDown = { { STEP, 0.3, 0.5, 0 } },
    MechFall = { { BOOM, 0.4, 1, 0 }, { CLANK, 0.34, 0.9, 0 }, { STEP, 0.28, 0.8, 0.04 }, { CLANK, 0.5, 0.5, 0.17 }, { CLANK, 0.66, 0.3, 0.33 } }, HeadDown = { { STEP, 0.36, 0.7, 0 }, { BOOM, 0.7, 0.4, 0 } }, FootPlant = { { STEP, 0.36, 0.45, 0 }, { BOOM, 0.5, 0.2, 0 } },
    Scrape = { { CLANK, 0.4, 0.35, 0 }, { WIND, 0.7, 0.4, 0, 0.45 } }, WallHit = { { BOOM, 0.5, 0.9, 0 }, { CLANK, 0.4, 0.7, 0.02 }, { STEP, 0.5, 0.5, 0.12 } }, WaterEntry = { { WATER, 0.45, 1, 0 }, { BOOM, 0.45, 0.6, 0 }, { WATER, 0.62, 0.6, 0.18 } }, WaterRise = { { WATER, 0.7, 0.5, 0 } },
    HitMetal = { { CLANK, 0.45, 0.9, 0 }, { BOOM, 0.8, 0.7, 0 }, { STEP, 0.4, 0.6, 0.05 } }, HitFlesh = { { STEP, 0.36, 0.9, 0 }, { BOOM, 0.55, 0.75, 0 } }, HitGuard = { { CLANK, 0.75, 0.9, 0 } }, Cut = { { CLANK, 1.6, 0.6, 0 }, { WIND, 2.5, 0.4, 0, 0.3 } },
    TearMetal = { { BOOM, 0.7, 0.9, 0 }, { CLANK, 0.3, 0.9, 0.02 }, { CLANK, 1.4, 0.6, 0.09 }, { RISE, 0.8, 0.5, 0.12 }, { WIND, 3, 0.5, 0.15, 0.6 } }, TearFlesh = { { STEP, 0.26, 1, 0 }, { WATER, 0.5, 0.6, 0.03 }, { RISE, 0.22, 0.6, 0.05 }, { BOOM, 0.5, 0.6, 0.02 } },
    Step = { { STEP, 0.34, 0.5, 0 }, { BOOM, 0.42, 0.25, 0 }, { CLANK, 0.42, 0.16, 0.11 } }, StepWet = { { WATER, 0.6, 0.5, 0 }, { STEP, 0.34, 0.3, 0 } },
} :: { [string]: { { any } } }

function S.new(parent: Instance, volume: number?): any
    local folder = Instance.new("Folder")
    folder.Name, folder.Parent = "MechSound", parent
    local self: any = setmetatable({ folder = folder, volume = volume or 1, voices = {}, at = 0, wait = {}, last = {}, clock = 0 }, S)
    for i = 1, 20 do -- a fixed choir; the oldest voice gives way
        local p = Instance.new("Part")
        p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Transparency, p.Size = true, false, false, false, 1, Vector3.new(1, 1, 1)
        p.Parent = folder
        local s = Instance.new("Sound")
        s.RollOffMode, s.RollOffMinDistance, s.RollOffMaxDistance = Enum.RollOffMode.InverseTapered, 30, 500
        s.Parent = p
        self.voices[i] = { part = p, sound = s, stop = 0 }
    end
    return self
end
-- size: a heavy body sounds lower.
function S:play(name: string, at: Vector3, strength: number?, size: number?)
    local kit = S.kit[name]
    if not kit or self.volume <= 0 or self.clock - (self.last[name] or -1) < 0.04 then
        return
    end
    self.last[name] = self.clock
    for _, l in kit do
        table.insert(self.wait, { l, at, strength or 1, size or 1, l[4] })
    end
end
function S:step(dt: number)
    self.clock += dt
    for i = #self.wait, 1, -1 do
        local w = self.wait[i]
        w[5] -= dt
        if w[5] <= 0 then
            table.remove(self.wait, i)
            self.at = self.at % #self.voices + 1
            local v, l = self.voices[self.at], w[1]
            v.part.Position = w[2]
            local s = v.sound
            s:Stop()
            if s.SoundId ~= l[1] then s.SoundId = l[1] end
            s.PlaybackSpeed = l[2] * (0.96 + 0.08 * math.random()) / w[4] ^ 0.4
            s.Volume = l[3] * math.clamp(0.4 + 0.6 * w[3], 0.2, 1.6) * self.volume
            s.TimePosition = 0
            s:Play()
            v.stop, v.level = if l[5] then self.clock + l[5] else 0, s.Volume
        end
    end
    for _, v in self.voices do
        if v.stop > 0 and self.clock > v.stop then -- noise is cut to the length of its event, softly
            v.sound.Volume -= v.level * dt * 7
            if v.sound.Volume <= 0.005 then
                v.sound:Stop()
                v.stop = 0
            end
        end
    end
end
function S:Destroy()
    self.folder:Destroy()
    table.clear(self.voices)
end
return S
