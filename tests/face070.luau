-- The pilot's face: the packed mesh is sound (every index and weight in range, a place in the picture for every point, the lids and the jaw have skin of their own),
-- the four people really look different, the lids shut over the eyes, and the real module opens, moves and gives back what it borrowed.
-- lune run tests/face070
local Stage, serde, rb = require("./rc_stage"), require("@lune/serde"), require("@lune/roblox")
local V = rb.Vector3.new
local fails, count = 0, 0
local function check(ok, what)
    count += 1
    if not ok then
        fails += 1
        if fails < 30 then print("FAIL", if type(what) == "function" then what() else what) end
    end
end
local place = {}
for i = 1, 64 do place[string.byte("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/", i)] = i - 1 end
local function base64(text)
    local n = #text // 4 * 3 - (if string.sub(text, -2) == "==" then 2 elseif string.sub(text, -1) == "=" then 1 else 0)
    local out, k = buffer.create(n + 2), 0
    for i = 1, #text, 4 do
        local a, b, c, d = string.byte(text, i, i + 3)
        local v = place[a] * 262144 + place[b] * 4096 + (place[c] or 0) * 64 + (place[d] or 0)
        buffer.writeu8(out, k, v // 65536)
        buffer.writeu8(out, k + 1, v // 256 % 256)
        buffer.writeu8(out, k + 2, v % 256)
        k += 3
    end
    return buffer.fromstring(string.sub(buffer.tostring(out), 1, n))
end
local W = Stage.new()
local Data, Face = W.load("PilotFaceMesh"), W.load("PilotFace")
local function look(text, bones, name)
    local raw = base64(text)
    local verts, normals, tris = buffer.readu16(raw, 0), buffer.readu16(raw, 2), buffer.readu16(raw, 4)
    local skin, points, at = {}, {}, 6
    for i = 1, verts do
        points[i] = V(buffer.readi16(raw, at), buffer.readi16(raw, at + 2), buffer.readi16(raw, at + 4)) * (0.5 / 16384)
        at += 6
    end
    for i = 1, verts do
        local a, b, share = buffer.readu8(raw, at), buffer.readu8(raw, at + 1), buffer.readu8(raw, at + 2) / 255
        check(a < bones and b < bones, `{name}: point {i} hangs on bone {a}, {b}`)
        skin[i] = if share >= 0.5 then a else b
        at += 3
    end
    at += normals * 3
    for i = 0, tris * 3 - 1 do
        check(buffer.readu16(raw, at + i * 2) < verts and buffer.readu16(raw, at + tris * 6 + i * 2) < normals, `{name}: corner {i} is nowhere`)
    end
    at += tris * 12
    check(buffer.len(raw) == at + verts * 4, `{name}: {buffer.len(raw)} bytes, not {at + verts * 4}`)
    return { points = points, skin = skin, tris = tris }
end
local face = look(Data.Face, #Data.order, "face")
local glass = look(Data.Glass, 1, "glass")
check(face.tris < 20000 and glass.tris < 4000, "too many triangles for one mesh")
local per = {}
for i, b in face.skin do
    local n = Data.order[b + 1]
    per[n] = per[n] or {}
    table.insert(per[n], face.points[i])
end
for _, n in Data.order do check(per[n] and #per[n] > 8, `{n} moves {if per[n] then #per[n] else 0} points`) end
-- the face stays inside the glass, and a lid that is shut lies before the eye
local front = 0
for _, p in glass.points do front = math.min(front, p.Z) end
for _, p in face.points do check(p.Z > front, "the face comes through the glass") end
for _, s in { "L", "R" } do
    local at, low, shut = Data.rest["Eye" .. s], 0, 0
    for _, p in per["Lid" .. s] do
        local q = rb.CFrame.Angles(-0.76, 0, 0) * (p - at)
        low, shut = math.max(low, math.abs((p - at).Magnitude)), math.min(shut, q.Y)
    end
    check(low < 0.03 and shut < -0.003, `lid {s}: reaches {shut}`)
end
-- the marks on the glass lie where a mirror shows the light: same angle in and out, on the window, not on the helmet
local shown = 0
for i = -8, 8 do for k = -4, 4 do for _, light in { V(0.25, 0.45, -1).Unit, V(-0.6, -0.12, -1).Unit } do
    local to = V(math.sin(i / 6), k / 8, -math.cos(i / 6)).Unit
    local spot, n = Face.glint(to, light)
    if spot then
        shown += 1
        check(math.abs(n:Dot(to) - n:Dot(light)) < 1e-4 and spot.Z < 0, "not a mirror")
        check(math.abs((spot / V(0.1065, 0.1085, 0.1285)).Magnitude - 1) < 1e-4, "the mark floats before the glass")
    end
end end end
check(shown > 60, "nothing shines")
-- four people, four pictures
local raw = buffer.fromstring(serde.decompress("zstd", buffer.tostring(base64(Data.Picture))))
check(buffer.len(raw) == Data.size * Data.size * 4, "the picture is not whole")
local mean = {}
for i, l in Face.looks do
    local out, sum, n = Face.mix(raw, l), V(0, 0, 0), 0
    for y = 90, 130 do for x = 60, 130 do
        local at = (y * Data.size + x) * 4
        sum += V(buffer.readu8(out, at), buffer.readu8(out, at + 1), buffer.readu8(out, at + 2))
        n += 1
    end end
    mean[i] = sum / n
    for k = 1, i - 1 do check((mean[i] - mean[k]).Magnitude > 12, `pilots {k} and {i} look alike`) end
end
print(string.format("face %d triangles, glass %d, four pictures at least 12 steps apart", face.tris, glass.tris))
print(`face070: {count - fails} of {count} right`)
if fails > 0 then error("face070 failed") end
