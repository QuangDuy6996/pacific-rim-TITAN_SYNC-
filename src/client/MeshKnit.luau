--!strict
-- Makes a MeshPart with bones out of the text that tools/worker060.py, tools/footrig060.py and tools/face070.py write. Needs the engine; call it through MeshTurn.
-- span: metres that 16384 steps mean. pictured: every point has a place in a picture instead of every face a colour.
local V, F = Vector3.new, CFrame.new
return function(text: string, order: { string }, rest: { [string]: Vector3 }, scale: number, span: number?, pictured: boolean?): any
    local Assets = game:GetService("AssetService") :: any
    local raw = game:GetService("EncodingService"):Base64Decode(buffer.fromstring(text))
    local verts, normals, tris = buffer.readu16(raw, 0), buffer.readu16(raw, 2), buffer.readu16(raw, 4)
    local mesh = Assets:CreateEditableMesh()
    if not mesh then error("no room for a mesh") end
    local step = scale * (span or 2) / 16384
    local points, at = table.create(verts), 6
    local low, high = V(1e9, 1e9, 1e9), V(-1e9, -1e9, -1e9)
    for i = 1, verts do
        local p = V(buffer.readi16(raw, at), buffer.readi16(raw, at + 2), buffer.readi16(raw, at + 4)) * step
        points[i], at = p, at + 6
        low, high = low:Min(p), high:Max(p)
    end
    local middle = (low + high) / 2
    local bones, vs = {}, table.create(verts)
    for i, name in order do bones[i] = mesh:AddBone({ Name = name, Virtual = false, CFrame = F(rest[name] * scale - middle) }) end
    for i = 1, verts do
        local v = mesh:AddVertex(points[i] - middle)
        local a, b, share = buffer.readu8(raw, at), buffer.readu8(raw, at + 1), buffer.readu8(raw, at + 2) / 255
        at += 3
        vs[i] = v
        if share > 0.99 then
            mesh:SetVertexBones(v, { bones[a + 1] })
            mesh:SetVertexBoneWeights(v, { 1 })
        else
            mesh:SetVertexBones(v, { bones[a + 1], bones[b + 1] })
            mesh:SetVertexBoneWeights(v, { share, 1 - share })
        end
    end
    local ns = table.create(normals)
    for i = 1, normals do
        ns[i] = mesh:AddNormal(V(buffer.readi8(raw, at), buffer.readi8(raw, at + 1), buffer.readi8(raw, at + 2)).Unit)
        at += 3
    end
    local colours = {} -- low four bits: the column of the strip of colours, the next two: one of its four rows
    if pictured then
        local uv = at + tris * 12
        for i = 1, verts do
            colours[i] = mesh:AddUV(Vector2.new(buffer.readu16(raw, uv) / 65535, buffer.readu16(raw, uv + 2) / 65535))
            uv += 4
        end
    end
    for i = 0, if pictured then -1 else 63 do colours[i] = mesh:AddUV(Vector2.new((i % 16 + 0.5) / 16, (i // 16 + 0.5) / 4)) end
    for i = 0, tris - 1 do
        local function pick(from: { number }, base: number): (number, number, number)
            return from[buffer.readu16(raw, base) + 1], from[buffer.readu16(raw, base + 2) + 1], from[buffer.readu16(raw, base + 4) + 1]
        end
        local face = mesh:AddTriangle(pick(vs, at + i * 6))
        mesh:SetFaceNormals(face, { pick(ns, at + tris * 6 + i * 6) })
        if pictured then
            mesh:SetFaceUVs(face, { pick(colours, at + i * 6) })
        else
            local c = colours[buffer.readu8(raw, at + tris * 12 + i)]
            mesh:SetFaceUVs(face, { c, c, c })
        end
    end
    local fixed = Assets:CreateEditableMeshAsync((Content :: any).fromObject(mesh), { FixedSize = true })
    mesh:Destroy()
    if not fixed then error("no room for the finished mesh") end
    local part = Assets:CreateMeshPartAsync((Content :: any).fromObject(fixed)) :: MeshPart
    part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
    part.Material, part.Color, part.DoubleSided = Enum.Material.SmoothPlastic, Color3.new(1, 1, 1), true
    for _, name in order do
        local bone = Instance.new("Bone")
        bone.Name, bone.CFrame, bone.Parent = name, F(rest[name] * scale - middle), part
    end
    return { part = part, middle = middle, keep = fixed }
end
