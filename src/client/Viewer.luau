--!strict
-- A lens the pilot turns round a machine: the 360 degree viewer of the bay, and the angles of the replay. Pure numbers and names; Play moves the camera.
local Acts = require(script.Parent.MechActs) :: any
local V = {}
V.senses = { 0.6, 1, 1.6 } -- how far the lens turns for the same drag: Record.options "sense"
V.angles = { "Side", "Front", "Foe", "Free" } -- of a replay

-- far, near, wide: studs from the middle now, at least and at most.
function V.new(far: number, near: number, wide: number): any
    return { yaw = 0.5, tilt = 0.1, far = far, want = far, near = near, wide = wide, idle = 99 }
end
function V.drag(o: any, dx: number, dy: number, sense: number)
    o.yaw = (o.yaw - dx * 0.006 * sense) % (2 * math.pi)
    o.tilt = math.clamp(o.tilt + dy * 0.004 * sense, -0.3, 1.2)
    o.idle = 0
end
function V.zoom(o: any, n: number)
    o.want = math.clamp(o.want * 0.88 ^ n, o.near, o.wide)
    o.idle = 0
end
-- turn: does it go on turning by itself while nobody touches it
function V.step(o: any, dt: number, turn: boolean)
    o.idle += dt
    if turn and o.idle > 4 then o.yaw = (o.yaw + 0.16 * dt) % (2 * math.pi) end
    o.far += (o.want - o.far) * math.min(1, dt * 8)
end
-- From the middle of the machine to the lens, x, y, z. 0: before a machine that looks along -z.
function V.off(o: any): (number, number, number)
    local flat = math.cos(o.tilt) * o.far
    return -math.sin(o.yaw) * flat, math.sin(o.tilt) * o.far, -math.cos(o.yaw) * flat
end
function V.next(angle: string): string
    return V.angles[(table.find(V.angles, angle) or 1) % #V.angles + 1]
end
-- One frame of a replay. c: the machine, e: the foe (x, y, z); fx, fz: from the machine to the foe. Side is CameraRig's own. Returns lens, what it looks at, field.
function V.replay(angle: string, o: any, c: { number }, e: { number }, fx: number, fz: number): ({ number }?, { number }, number)
    local rx, rz = -fz, fx
    local dx, dz = e[1] - c[1], e[3] - c[3]
    local dist = math.sqrt(dx * dx + dz * dz)
    local mid = { c[1] + dx * 0.5, c[2] * 0.5 + e[2] * 0.5, c[3] + dz * 0.5 }
    if angle == "Front" then -- low before the machine, past the foe's side
        local far = math.clamp(dist * 0.5, 16, 40)
        return { c[1] + fx * far - rx * (22 + dist * 0.2), 6, c[3] + fz * far - rz * (22 + dist * 0.2) }, { c[1] + dx * 0.2, c[2] + 2, c[3] + dz * 0.2 }, 58
    elseif angle == "Foe" then -- over the foe's shoulder
        return { e[1] + fx * 30 - rx * 19, e[2] + 18, e[3] + fz * 30 - rz * 19 }, { c[1], c[2] + 1, c[3] }, 60
    elseif angle == "Free" then
        local x, y, z = V.off(o)
        return { mid[1] + x, math.max(3, mid[2] + y), mid[3] + z }, mid, 56
    end
    return nil, mid, 54
end

-- What the machine of that frame (1 to 4) can show in the bay: its own blows first, then what every one of them can do.
local ORDER = { "Left", "Right", "Pin", "Pull", "Gun", "Burst", "Finish" }
local ALL = { "FrontKick", "SideKick", "Knee", "Stomp", "Push", "Shoulder", "Parry", "Evade", "HeavyBlock", "Triumph" }
function V.motions(frame: number): { { string } }
    local list, seen = {}, {}
    local function add(move: string, side: string)
        if not seen[move .. side] then
            seen[move .. side] = true
            table.insert(list, { move, side })
        end
    end
    local rows = Acts.acts[Acts.mechs[frame] or ""] or {}
    for _, action in ORDER do
        for _, r in rows[action] or {} do add(r[1], r[2] or "R") end
    end
    for _, move in ALL do add(move, "R") end
    return list
end
return V
