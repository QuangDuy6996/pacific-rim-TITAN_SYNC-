--!strict
-- Pooled shock rings and fragments. Local only, no interaction with the simulation.
local W = require(script.Parent.Port)
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
return function()
    local folder = Instance.new("Folder")
    folder.Name = "Wake"
    folder.Parent = workspace
    local motes: { Part } = {}
    for i = 1, 14 do
        local p =
            W.box(folder, V(0.26, 0.26, 1.8), F(0, -20, 0), Color3.fromHex("ffab39"), Enum.Material.Neon)
        motes[i] = p
    end
    local shock = W.ring(folder, Color3.fromHex("ffde9b"), 1)
    local wake = W.ring(folder, Color3.fromHex("86d3ec"), 1)
    local function sound(file: string, pitch: number, volume: number)
        local x = Instance.new("Sound")
        x.SoundId = "rbxasset://sounds/" .. file .. ".mp3"
        x.PlaybackSpeed = pitch
        x.Volume = volume
        x.Parent = folder
        return x
    end
    local boom = sound("action_jump", 0.48, 0.45)
    local clang = sound("action_get_up", 0.58, 0.28)
    local last = -1
    local strike = -1
    local start = -5
    local landed = -5
    local origin = Vector3.zero
    local step = Vector3.zero
    local function update(m: any, e: any, time: number, lite: boolean)
        if not m then
            for _, p in ipairs(motes) do
                p.Transparency = 1
            end
            shock.Transparency = 1
            wake.Transparency = 1
            return
        end
        local beat = math.floor(m.step / math.pi)
        if beat ~= last and m.walk > 3 and m.hp > 0 then
            last = beat
            landed = time
            step = V(m.x + (if beat % 2 == 0 then -3 else 3), 0.23, m.z)
            if clang.Play then
                clang:Play()
            end
        end
        if strike ~= m.impact and m.impact > 0 then
            strike = m.impact
            start = time
            origin = V(e.x, 9, e.z)
            if boom.Play then
                boom:Play()
            end
        end
        local u = (time - start) / 0.53
        local v = (time - landed) / 0.43
        if u >= 0 and u <= 1 then
            shock.Size = V(0.2, 31 * u + 0.2, 31 * u + 0.2)
            W.place(shock, origin.X, origin.Z, 2.4)
            shock.Transparency = 0.56 + 0.44 * u
        else
            shock.Transparency = 1
        end
        if v >= 0 and v < 1 then
            wake.Size = V(0.13, v * 14 + 0.2, v * 14 + 0.2)
            W.place(wake, step.X, step.Z, 0.2)
            wake.Transparency = 0.63 + 0.37 * v
        else
            wake.Transparency = 1
        end
        for i, p in ipairs(motes) do
            if u >= 0 and u < 1 and (not lite or i <= 4) then
                local a = i * 2.4
                local dir = V(math.sin(a), 0.15 + i % 5 * 0.25, math.cos(a))
                local pos = origin + dir * u * 14 - V(0, u * u * 11, 0)
                p.CFrame = F(pos) * A(u * 7, a, 0)
                p.Transparency = u
            else
                p.Transparency = 1
            end
        end
    end
    return update
end
