-- The optional hero meshes: which model is accepted, what happens when it is not, and how it stands, walks and strikes.
-- Run: lune run tests/rc_hero040      Real client modules over a stand-in engine, not Studio. Not a frame rate test.
-- The meshes are stand-ins with the right name, place and box. Ground contact uses the outline of the real meshes.
local Stage = require("./rc_stage")
local Shape = require("./rc_hero_shape")
local rb = Stage.rb
local V, F, A, hex = rb.Vector3.new, rb.CFrame.new, rb.CFrame.Angles, rb.Color3.fromHex
local function shown(p)
    return (p.Transparency or 0) < 0.98
end
local function near(a, b)
    return math.abs(a.R - b.R) + math.abs(a.G - b.G) + math.abs(a.B - b.B) < 0.02
end
local function named(parts)
    local by = {}
    for _, p in parts do
        if p.Name then
            by[p.Name] = p
        end
    end
    return by
end

-- 1. Which model counts as the hero.
do
    local W = Stage.new()
    local Hero, List = W.load("HeroRig"), W.load("HeroParts")
    local plain = Hero.check((Stage.hero(W)))
    assert(plain and #plain.parts == #List.parts, "the hero is not accepted as built")
    -- Wherever the importer drops it, and in metres, studs or centimetres.
    for _, case in {
        { F(40, 3, -12), 1 }, { F(-7, 0, 90) * A(0, 2.2, 0), 1 }, { F(5, 60, 5) * A(0.4, -1.1, 0.7), 1 }, { F(0, 0, 0), 2.42 },
        { F(1, 2, 3) * A(0, math.pi, 0), 0.0328 }, { F(300, 20, -40) * A(-math.pi / 2, 0, 0), 9 },
    } do
        local fit, why = Hero.check((Stage.hero(W, case[1], case[2])))
        assert(fit, "a moved, turned or scaled hero is refused: " .. why)
        assert(math.abs(fit.grow * case[2] / List.studs - 1) < 1e-3, "wrong size read off the model")
        for i, off in fit.offsets do
            local want = plain.offsets[i]
            assert((off.Position - want.Position).Magnitude < 0.02, List.parts[i][1] .. " lands elsewhere")
            assert(off.UpVector:Dot(want.UpVector) > 0.9999 and off.LookVector:Dot(want.LookVector) > 0.9999, List.parts[i][1] .. " lands turned")
        end
    end
    -- An importer may give a part a turned box of its own.
    local model, parts = Stage.hero(W)
    local shin = parts.TS01_Shin_L
    shin.CFrame *= A(math.pi / 2, 0, 0)
    shin.Size = V(shin.Size.X, shin.Size.Z, shin.Size.Y)
    assert(Hero.check(model), "a part with a turned box is refused")

    local refused = 0
    for name, break_ in {
        ["missing"] = function()
            return true
        end,
        ["contains a script"] = function(_, m)
            local s = W.node("LuaSourceContainer")
            s.Parent = m
        end,
        ["no part called TS01_Hand_L"] = function(p)
            p.TS01_Hand_L:Destroy()
        end,
        ["two parts called TS01_Head"] = function(p, m)
            local twin = p.TS01_Head:Clone()
            twin.Parent = m
        end,
        ["no mesh in TS01_Torso"] = function(p)
            p.TS01_Torso.MeshId = ""
        end,
        ["TS01_Toe_R is out of place"] = function(p)
            p.TS01_Toe_R.CFrame += V(0, 0.4, 0)
        end,
        ["TS01_Forearm_R has the wrong size"] = function(p)
            p.TS01_Forearm_R.Size *= 1.4
        end,
        ["parts piled on each other"] = function(p)
            for _, q in p do
                q.CFrame = F(0, 0, 0)
            end
        end,
    } do
        local w = Stage.new()
        local m, list = Stage.hero(w)
        if break_(list, m) then
            m = nil
            function w.rep:FindFirstChild()
                return nil
            end
        end
        local H = w.load("HeroRig")
        local fit, why = H.check(m)
        assert(fit == nil and why == name, ("wanted '%s', got '%s'"):format(name, why))
        local r, own = w.rig(false, 1)
        assert(not r.hero and #own > 40 and not named(own).TS01_Head, "no built-in chassis after: " .. name)
        r.draw(Stage.mech(), 0.1, 1 / 60, 0)
        refused += 1
    end
    -- A model that raises, and frames that never wear it.
    local w = Stage.new()
    function w.rep:FindFirstChild()
        error("broken place")
    end
    assert(not w.rig(false, 1).hero, "a raising place reaches the pilot")
    w = Stage.new()
    Stage.hero(w)
    for id = 2, 6 do
        assert(not w.rig(false, id).hero, "frame " .. id .. " wears the hero")
    end
    assert(not w.rig(true, 1).hero, "a foe wears the hero")
    assert(w.rig(false, 1).hero, "frame 1 does not")
    print(("PASS hero model: accepted wherever it stands and at any scale, %d kinds of broken model refused, built-in chassis instead"):format(refused))
end

-- 2. On the move: real meshes against the ground, planted feet, joints and pistons.
do
    local worst = { slip = 0, deep = 0, deepAt = "", joined = 9, out = -9, lift = 0 }
    local List
    local function walk(name, path)
        local W = Stage.new()
        Stage.hero(W)
        List = W.load("HeroParts")
        local K = List.studs
        local r, parts = W.rig(false, 1)
        local by, row = named(parts), {}
        for _, line in List.parts do
            row[line[1]] = line
        end
        local function joint(part, bone)
            local at, mid = List.joints[bone], row[part]
            return by[part].CFrame * ((V(at[1], at[2], at[3]) - V(mid[4], mid[5], mid[6])) * K)
        end
        local shape = {}
        for part, list in Shape do
            shape[part] = {}
            for i = 1, #list, 3 do
                table.insert(shape[part], V(list[i], list[i + 1], list[i + 2]) * K)
            end
        end
        local m, stamp, x, z, held, way, slid = Stage.mech(), 0, 0, 0, {}, 0, 0
        local deep, deepAt = 0, ""
        local vx, vz = 0, 0
        for f = 1, 240 do
            local t = f / 60
            -- Speed grows the way it does on the server. A dash is instant.
            local wx, wz, yaw, extra = path(t)
            local k = if math.abs(wz) > 60 then 1 else 8 / 60
            vx += (wx - vx) * k
            vz += (wz - vz) * k
            x += vx / 60
            z += vz / 60
            if f % 5 == 1 then
                m.x, m.z, m.yaw, m.vx, m.vz, stamp = x, z, yaw, vx, vz, t
                for k, v in extra or {} do
                    m[k] = v
                end
            end
            r.draw(m, t, 1 / 60, 0, stamp)
            for part, list in shape do
                local cf = by[part].CFrame
                for i, c in list do
                    local p = cf * c
                    if p.Y < deep then
                        deep, deepAt = p.Y, ("%s, %s at %.2f s"):format(name, part, t)
                    end
                    if part:find("Foot") or part:find("Toe") then
                        local key = part .. i
                        local o = held[key]
                        if t > 1 and o and o.Y < 0.1 and p.Y < 0.1 then
                            local d = ((p - o) * V(1, 0, 1)).Magnitude
                            slid = math.max(slid, d)
                            assert(d < 0.35, ("%s: %s slides %.2f studs in a frame"):format(name, part, d))
                        end
                        held[key] = p
                    end
                end
            end
            way += math.sqrt(vx * vx + vz * vz) / 60
            for _, s in { "_L", "_R" } do
                for _, pair in {
                    { "TS01_Thigh" .. s, "TS01_Shin" .. s, "Shin" .. s }, { "TS01_Shin" .. s, "TS01_Foot" .. s, "Foot" .. s },
                    { "TS01_Foot" .. s, "TS01_Toe" .. s, "Toe" .. s }, { "TS01_Pelvis", "TS01_Thigh" .. s, "Thigh" .. s },
                    { "TS01_UpperArm" .. s, "TS01_Forearm" .. s, "Forearm" .. s }, { "TS01_Forearm" .. s, "TS01_Hand" .. s, "Hand" .. s },
                } do
                    local gap = (joint(pair[1], pair[3]) - joint(pair[2], pair[3])).Magnitude
                    assert(gap < 0.03, ("%s: %s comes %.2f studs off at %.2f s"):format(name, pair[3], gap, t))
                end
                for _, k in { "Knee", "Ankle", "Elbow" } do
                    local sleeve, rod = "TS01_" .. k .. "Sleeve" .. s, "TS01_" .. k .. "Rod" .. s
                    local top, low = joint(sleeve, k .. "Sleeve" .. s), joint(rod, k .. "Rod" .. s)
                    local axis = (low - top).Unit
                    -- From sleeve to rod, by way of the tube between them where there is one.
                    local first, reach, joined, out = nil, 0, 9, -9
                    for _, link in { sleeve, "TS01_" .. k .. "Mid" .. s, rod } do
                        if shape[link] then
                            local a, b = 1e9, -1e9
                            for _, c in shape[link] do
                                local d = (by[link].CFrame * c - top):Dot(axis)
                                a, b = math.min(a, d), math.max(b, d)
                            end
                            if first then
                                joined, out = math.min(joined, reach - a), math.max(out, first - a)
                            end
                            first, reach = first or a, b
                        end
                    end
                    worst.joined, worst.out = math.min(worst.joined, joined), math.max(worst.out, out)
                    assert(joined > 0, ("%s: %s piston comes apart by %.2f studs at %.2f s"):format(name, k, -joined, t))
                    assert(out < 0.1, ("%s: %s rod sticks %.2f studs out of its sleeve at %.2f s"):format(name, k, out, t))
                end
            end
        end
        if deep < worst.deep then
            worst.deep, worst.deepAt = deep, deepAt
        end
        worst.slip = math.max(worst.slip, slid)
        assert(deep > -0.2, ("%.2f studs under the ground: %s"):format(-deep, deepAt))
    end
    walk("stand", function()
        return 0, 0, 0
    end)
    for _, way in { 0, 45, 90, 135, 180, 270 } do
        walk("travel " .. way, function()
            return 30 * math.sin(math.rad(way)), -30 * math.cos(math.rad(way)), 0
        end)
    end
    walk("slow", function()
        return 0, -12, 0
    end)
    walk("turn", function(t)
        return 0, 0, t * 2
    end)
    walk("guard", function()
        return 12, 0, 0, { guard = 1e9 }
    end)
    walk("vent", function()
        return 0, -18, 0, { mode = "Vent" }
    end)
    walk("limp", function()
        return 0, -18, 0, { leg = 10 }
    end)
    walk("dash", function(t)
        local on = t > 1 and t < 1.26
        return 0, if on then -108 else -30, 0, { dash = if on then 1.26 else 0 }
    end)
    for _, side in { "Left", "Right" } do
        walk(side, function(t)
            return 0, 0, 0, if t > 1 then { action = side, start = 1, when = 1.3, ready = 1.7 } else nil
        end)
    end
    for _, die in { 1.1, 1.25, 1.4, 1.55 } do -- standing first, then in the middle of a step
        walk("wreck", function(t)
            return 0, if t < die and die > 1.1 then -30 else 0, 0, { hp = if t < die then 100 else 0 }
        end)
    end
    print(("PASS hero on the move: a touching corner slides at most %.2f studs a frame, %.2f studs under at most (%s), joints closed, pistons joined by %.2f and out by %.2f at most"):format(
        worst.slip, -worst.deep, worst.deepAt, worst.joined, worst.out))
end

-- 3. Lamps follow the reactor and the wreck like those of the built-in chassis.
do
    local W = Stage.new()
    Stage.hero(W)
    local List = W.load("HeroParts")
    local r, parts = W.rig(false, 1)
    local by, roles, spot, beams = named(parts), {}, nil, {}
    for _, x in W.nodes do
        if x.ClassName == "SpotLight" then
            spot = x
        end
    end
    for _, p in parts do
        if not p.Name or not p.Name:find("^TS01_") then
            table.insert(beams, p)
        end
    end
    for _, row in List.parts do
        roles[row[3]] = roles[row[3]] or {}
        table.insert(roles[row[3]], by[row[1]])
        if row[3] == "Port" then
            assert(row[4] < 0, "the red lamp is on the right")
        elseif row[3] == "Starboard" then
            assert(row[4] > 0, "the green lamp is on the left")
        end
    end
    assert(by.TS01_Forearm_R.Size.X > 0 and spot and #beams == 3, "lamps not found")
    local t = 0
    local function look(over, lod, inside)
        r.inside = inside == true
        for _ = 1, 3 do
            t += 1 / 60
            r.draw(Stage.mech(over), t, 1 / 60, lod)
        end
    end
    local function glows()
        return spot.Enabled and near(roles.Lamp[1].Color, hex("ffffff"))
    end
    look({}, 0)
    local calm = roles.Energy[1].Color
    assert(glows() and shown(beams[2]) and shown(beams[3]), "headlights must burn on a healthy hero")
    for _, p in roles.Energy do
        assert(near(p.Color, calm) and p.Material == rb.Enum.Material.Neon, "energy lines differ")
    end
    for _, p in roles.Armor do
        assert(p.Transparency == nil or p.Transparency == 0, "armour is see-through")
        assert(p.Anchored and p.CanCollide == false and p.CanQuery == false and p.CanTouch == false, "armour can be hit")
    end
    assert(roles.Glass[1].Transparency == 0.5 and roles.Glass[1].Material == rb.Enum.Material.Glass, "no glass over the core")
    look({ mode = "Vent" }, 0)
    assert(not near(roles.Energy[1].Color, calm), "energy lines ignore venting")
    for _, mode in { "Critical", "Hot", "Lock", "Vent", "Ready" } do
        look({ mode = mode }, 0)
        assert(near(roles.Port[1].Color, hex("ff334b")) and near(roles.Starboard[1].Color, hex("46ff96")), "navigation lights lost their red and green in " .. mode)
    end
    look({ hp = 0 }, 0)
    assert(not glows() and not shown(beams[2]) and not shown(beams[3]), "a wrecked hero keeps its headlights on")
    look({}, 2)
    assert(not spot.Enabled and not shown(beams[2]), "Lite keeps the headlight beams")
    look({}, 0, true)
    assert(spot.Enabled and not shown(beams[2]) and not shown(beams[3]), "beams hang in front of the cockpit window")
    print("PASS hero lamps: energy lines, headlights and navigation lights follow the reactor, the wreck, Lite and the cockpit")
end

-- 4. In a real match: the same fight with or without the meshes, no new parts, a clear view from the cockpit.
do
    local function fight(hero)
        math.randomseed(40)
        local G = Stage.game({ cinema = true, hero = hero })
        G.e.stun = 0
        local at = {
            [20] = "Right", [70] = "Left", [130] = "LeftShift", [200] = "E", [300] = "Q", [420] = "Right", [470] = "Left", [520] = "Right", [640] = "X",
        }
        local made, log = G.W.made, {}
        G.run(14, function(i)
            local k = at[i]
            if k == "Right" or k == "Left" then
                G.act(k)
            elseif k then
                G.W.press(k)
            end
            G.W.key("W", i > 100 and i < 260 or i > 560 and i < 700)
            G.W.key("D", i > 330 and i < 400)
            if i % 30 == 0 then
                local m, e = G.m, G.e
                table.insert(log, table.concat({ m.x, m.z, m.hp, m.heat, m.energy, m.action, e.x, e.z, e.hp, e.state, G.s.score or 0 }, " "))
            end
        end)
        return G, log, G.W.made - made
    end
    local plain, log1 = fight(false)
    local G, log2, made = fight(true)
    assert(named(G.chassis()).TS01_Head and not named(plain.chassis()).TS01_Head, "wrong chassis on stage")
    assert(plain.e.hp < plain.e.max and plain.m.hp < plain.m.max, "nobody was hit, so this proves nothing")
    for i, line in log1 do
        assert(line == log2[i], ("the meshes change the match after %.1f s:\n%s\n%s"):format(i / 2, line, log2[i]))
    end
    assert(made == 0, made .. " parts made in the fight")

    G = Stage.game({ cinema = true, hero = true })
    for _ = 1, #require("../src/client/CameraRig").modes() - 1 do
        G.W.press("V")
        G.run(0.1)
    end
    assert(G.cam.FieldOfView == 76, "not in the cockpit")
    local function hides(p, from, to)
        if (p.Transparency or 0) >= 0.45 then
            return false
        end
        local inv = p.CFrame:Inverse()
        local o, d = inv * from, inv:VectorToWorldSpace(to - from)
        local h, t0, t1 = p.Size / 2, 0, 0.98
        for _, axis in { "X", "Y", "Z" } do
            if math.abs(d[axis]) < 1e-9 then
                if math.abs(o[axis]) > h[axis] then
                    return false
                end
            else
                local a, b = (-h[axis] - o[axis]) / d[axis], (h[axis] - o[axis]) / d[axis]
                t0, t1 = math.max(t0, math.min(a, b)), math.min(t1, math.max(a, b))
                if t0 > t1 then
                    return false
                end
            end
        end
        return true
    end
    -- Nothing solid in the window, not even the fist for the moment of a punch.
    local tan, worst = math.tan(math.rad(38)), 0
    for _, dist in { 18, 30, 60 } do
        for _, doing in { "", "Q", "Right", "Left" } do
            G.m.yaw = 0
            G.place(0, dist / 2, 0, -dist / 2)
            if doing == "Q" then
                G.W.press("Q")
            elseif doing ~= "" then
                G.act(doing)
            end
            G.run(1, function(i)
                if i % 3 ~= 0 then
                    return
                end
                local eye, seen, lost = G.cam.CFrame.Position, 0, 0
                for _, ring in { { 0, -dist / 2, 24 }, { G.m.x, G.m.z, 23 }, { G.m.x, G.m.z, 30 } } do
                    for a = 0, 350, 10 do
                        local p = V(ring[1] + math.cos(math.rad(a)) * ring[3], 2.4, ring[2] + math.sin(math.rad(a)) * ring[3])
                        local q = G.cam.CFrame:Inverse() * p
                        if q.Z < -0.1 and math.abs(q.Y / q.Z) < tan and math.abs(q.X / q.Z) < tan * 16 / 9 then
                            seen += 1
                            for _, part in G.chassis() do
                                if hides(part, eye, p) then
                                    lost += 1
                                    break
                                end
                            end
                        end
                    end
                end
                worst = math.max(worst, lost / seen)
                for _, y in { 12, 16 } do
                    for _, x in { -6, 0, 6 } do
                        for _, part in G.chassis() do
                            assert(not hides(part, eye, V(x, y, -dist / 2)), ("%s covers the foe at %d studs"):format(part.Name or "?", dist))
                        end
                    end
                end
            end)
        end
    end
    assert(worst < 0.02, ("the hero hides %.0f%% of the attack rings from its own cockpit"):format(worst * 100))
    G.W.press("V")
    G.run(0.2)
    local arm = named(G.chassis()).TS01_Forearm_R
    assert(G.cam.FieldOfView ~= 76 and not (arm.Transparency and arm.Transparency > 0), "the arm stays clear outside the cockpit")
    print(("PASS hero in a match: same fight to the last digit, no parts made, cockpit window loses at most %.1f%% of the attack rings, punches included"):format(worst * 100))
end
