--!strict
-- tests/world091_pipeline_tdd.luau
-- TITAN SYNC ALPHA 0.9.1 — TDD RED-THEN-GREEN VERIFICATION FOR CityMeshPipeline090
-- Tests Item 1 & Item 2 from AI_SHARED/GEMINI_WORLD091.md:
--   * Strict separation of runnable vs hasFullMesh (real MeshPart) vs hasFullPbr
--   * Fallback and CLI simulation NEVER counted as real mesh or preview
--   * Every district has EXACTLY ONE mutually-exclusive state, reason, and assetId (if any)
--   * Fault injection: missing chunk, corrupt binary/index/NaN, EditableMesh budget OOM,
--     cloud load failure, missing AssetService, and async map-switch race condition
--   * Temp EditableMesh / MeshPart destruction on error & stale cancellation (0 leaks, 0 cross-map bleed)
--   * Cloud MeshPart transform: pivot, scale, orientation, grounded bottom Y, per-part material & SurfaceAppearance PBR
--   * Cloud dry-run for missing rbxassetid:// (no auto-upload!)

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local task = require("@lune/task")

-- Full 3x3 rotation-capable CFrame & Vector3 mock for accurate transform/grounding verification!
local Vector3 = {}
Vector3.__index = Vector3
function Vector3.new(x: number?, y: number?, z: number?)
	local vx, vy, vz = x or 0, y or 0, z or 0
	return setmetatable({ X = vx, Y = vy, Z = vz, Magnitude = math.sqrt(vx * vx + vy * vy + vz * vz) }, Vector3)
end
Vector3.zero = Vector3.new(0, 0, 0)
function Vector3.__add(a, b) return Vector3.new(a.X + b.X, a.Y + b.Y, a.Z + b.Z) end
function Vector3.__sub(a, b) return Vector3.new(a.X - b.X, a.Y - b.Y, a.Z - b.Z) end
function Vector3.__mul(a, b)
	if type(a) == "number" then return Vector3.new(a * b.X, a * b.Y, a * b.Z) end
	if type(b) == "number" then return Vector3.new(a.X * b, a.Y * b, a.Z * b) end
	return Vector3.new(a.X * b.X, a.Y * b.Y, a.Z * b.Z)
end

local CFrame = {}
CFrame.__index = CFrame
local function makeCF(px, py, pz, r00, r01, r02, r10, r11, r12, r20, r21, r22)
	return setmetatable({
		X = px, Y = py, Z = pz,
		Position = Vector3.new(px, py, pz),
		_m = { r00, r01, r02, r10, r11, r12, r20, r21, r22 },
		GetComponents = function(self)
			local m = self._m
			return self.X, self.Y, self.Z, m[1], m[2], m[3], m[4], m[5], m[6], m[7], m[8], m[9]
		end,
		ToEulerAnglesYXZ = function(self)
			local m = self._m
			local rx = math.asin(math.clamp(-m[6], -1, 1))
			local ry = math.atan2(m[3], m[9])
			local rz = math.atan2(m[4], m[5])
			return rx, ry, rz
		end,
	}, CFrame)
end
function CFrame.new(x: any, y: any, z: any)
	if type(x) == "table" and x.X then
		return makeCF(x.X, x.Y, x.Z, 1, 0, 0, 0, 1, 0, 0, 0, 1)
	end
	return makeCF(x or 0, y or 0, z or 0, 1, 0, 0, 0, 1, 0, 0, 0, 1)
end
function CFrame.Angles(rx: number, ry: number, rz: number)
	local cx, sx = math.cos(rx), math.sin(rx)
	local cy, sy = math.cos(ry), math.sin(ry)
	local cz, sz = math.cos(rz), math.sin(rz)
	-- Roblox CFrame.Angles(rx, ry, rz) = Rx * Ry * Rz
	local r00 = cy * cz
	local r01 = -cy * sz
	local r02 = sy
	local r10 = cx * sz + sx * sy * cz
	local r11 = cx * cz - sx * sy * sz
	local r12 = -sx * cy
	local r20 = sx * sz - cx * sy * cz
	local r21 = sx * cz + cx * sy * sz
	local r22 = cx * cy
	return makeCF(0, 0, 0, r00, r01, r02, r10, r11, r12, r20, r21, r22)
end
function CFrame.__mul(a, b)
	local am, bm = a._m, b._m
	local px = a.X + am[1] * b.X + am[2] * b.Y + am[3] * b.Z
	local py = a.Y + am[4] * b.X + am[5] * b.Y + am[6] * b.Z
	local pz = a.Z + am[7] * b.X + am[8] * b.Y + am[9] * b.Z
	local r00 = am[1] * bm[1] + am[2] * bm[4] + am[3] * bm[7]
	local r01 = am[1] * bm[2] + am[2] * bm[5] + am[3] * bm[8]
	local r02 = am[1] * bm[3] + am[2] * bm[6] + am[3] * bm[9]
	local r10 = am[4] * bm[1] + am[5] * bm[4] + am[6] * bm[7]
	local r11 = am[4] * bm[2] + am[5] * bm[5] + am[6] * bm[8]
	local r12 = am[4] * bm[3] + am[5] * bm[6] + am[6] * bm[9]
	local r20 = am[7] * bm[1] + am[8] * bm[4] + am[9] * bm[7]
	local r21 = am[7] * bm[2] + am[8] * bm[5] + am[9] * bm[8]
	local r22 = am[7] * bm[3] + am[8] * bm[6] + am[9] * bm[9]
	return makeCF(px, py, pz, r00, r01, r02, r10, r11, r12, r20, r21, r22)
end

local Color3 = {
	fromRGB = function(r, g, b) return { R = (r or 0) / 255, G = (g or 0) / 255, B = (b or 0) / 255 } end,
	new = function(r, g, b) return { R = r or 0, G = g or 0, B = b or 0 } end,
}
local Enum = setmetatable({}, { __index = function(_, k) return setmetatable({}, { __index = function(_, v) return k .. "." .. v end }) end })
local Content = {
	fromUri = function(uri: string) return { _kind = "Uri", Uri = uri } end,
	fromObject = function(obj: any) return { _kind = "Object", Object = obj } end,
}

local function makeInst(cls: string)
	local obj: any = {
		ClassName = cls, Name = cls, _children = {}, _parent = nil, _destroyed = false,
		Size = Vector3.new(2, 2, 2), CFrame = CFrame.new(0, 0, 0), PivotOffset = CFrame.new(0, 0, 0),
		Color = Color3.new(1, 1, 1), Material = Enum.Material.SmoothPlastic,
		Anchored = false, CanCollide = true, DoubleSided = false,
		ColorMap = "", NormalMap = "", MetalnessMap = "", RoughnessMap = "",
	}
	function obj:Destroy()
		if self._destroyed then return end
		self._destroyed = true
		local kids = table.clone(self._children)
		table.clear(self._children)
		for _, ch in ipairs(kids) do ch:Destroy() end
		if self._parent and self._parent._children then
			local idx = table.find(self._parent._children, self)
			if idx then table.remove(self._parent._children, idx) end
		end
		self._parent = nil
	end
	function obj:GetChildren() return self._children end
	function obj:FindFirstChild(n) for _, c in ipairs(self._children) do if c.Name == n then return c end end return nil end
	function obj:FindFirstChildOfClass(c) for _, ch in ipairs(self._children) do if ch.ClassName == c then return ch end end return nil end
	function obj:IsA(c) return self.ClassName == c or (c == "BasePart" and (self.ClassName == "Part" or self.ClassName == "MeshPart")) end
	return setmetatable(obj, {
		__index = function(t, k) if k == "Parent" then return rawget(t, "_parent") end return rawget(t, k) end,
		__newindex = function(t, k, v)
			if k == "Parent" then
				local old = rawget(t, "_parent")
				if old and old._children then local idx = table.find(old._children, t); if idx then table.remove(old._children, idx) end end
				rawset(t, "_parent", v)
				if v and v._children then table.insert(v._children, t) end
			else rawset(t, k, v) end
		end,
	})
end

-- Helper to construct valid synthetic W090 binary hex (1 clean triangle grounded at y=0..10)
local function makeValidW090Hex(): string
	local b = buffer.create(36 + 3 * 8 + 1 * 6)
	buffer.writestring(b, 0, "W090", 4)
	buffer.writeu32(b, 4, 3)
	buffer.writeu32(b, 8, 1)
	buffer.writef32(b, 12, -10)
	buffer.writef32(b, 16, 0)
	buffer.writef32(b, 20, -10)
	buffer.writef32(b, 24, 20 / 65535)
	buffer.writef32(b, 28, 10 / 65535)
	buffer.writef32(b, 32, 20 / 65535)
	-- 3 vertices
	buffer.writeu16(b, 36, 0);     buffer.writeu16(b, 38, 0);     buffer.writeu16(b, 40, 0);     buffer.writeu16(b, 42, 0x888)
	buffer.writeu16(b, 44, 65535); buffer.writeu16(b, 46, 0);     buffer.writeu16(b, 48, 0);     buffer.writeu16(b, 50, 0x888)
	buffer.writeu16(b, 52, 32768); buffer.writeu16(b, 54, 65535); buffer.writeu16(b, 56, 65535); buffer.writeu16(b, 58, 0xaaa)
	-- 1 triangle (0, 1, 2)
	local t0 = 36 + 24
	buffer.writeu16(b, t0, 0); buffer.writeu16(b, t0 + 2, 1); buffer.writeu16(b, t0 + 4, 2)
	local raw = buffer.tostring(b)
	local out = table.create(#raw)
	for i = 1, #raw do out[i] = string.format("%02x", string.byte(raw, i)) end
	return table.concat(out)
end

local function makeCorruptIndexW090Hex(): string
	local b = buffer.create(36 + 3 * 8 + 1 * 6)
	buffer.writestring(b, 0, "W090", 4)
	buffer.writeu32(b, 4, 3)
	buffer.writeu32(b, 8, 1)
	buffer.writef32(b, 12, 0); buffer.writef32(b, 16, 0); buffer.writef32(b, 20, 0)
	buffer.writef32(b, 24, 1); buffer.writef32(b, 28, 1); buffer.writef32(b, 32, 1)
	-- out-of-range vertex index 99!
	local t0 = 36 + 24
	buffer.writeu16(b, t0, 0); buffer.writeu16(b, t0 + 2, 1); buffer.writeu16(b, t0 + 4, 99)
	local raw = buffer.tostring(b)
	local out = table.create(#raw)
	for i = 1, #raw do out[i] = string.format("%02x", string.byte(raw, i)) end
	return table.concat(out)
end

-- Mock Roblox AssetService factory with fault injection & leak tracking!
local function makeMockAssetService(cfg: {
	budgetMax: number?,
	failEditableAtCall: number?,
	failMeshPartAtUri: { [string]: string }?,
	failMeshPartFromObjectAtCall: number?,
	delayMeshPartSec: number?,
	naturalSize: any?,
}?)
	local c = cfg or {}
	local state = {
		liveEditable = 0,
		createdEditable = 0,
		destroyedEditable = 0,
		createdMeshParts = 0,
		destroyedMeshParts = 0,
		editableCalls = 0,
		meshPartObjCalls = 0,
	}
	local svc: any = { _state = state }
	local function makeEM(fixed: boolean)
		if c.budgetMax and state.liveEditable >= c.budgetMax then
			return nil
		end
		state.liveEditable += 1
		state.createdEditable += 1
		local em: any = { _destroyed = false, _fixed = fixed, _verts = 0, _tris = 0 }
		function em:AddVertex(_p) self._verts += 1; return self._verts end
		function em:AddColor(_c, _a) return 1 end
		function em:AddTriangle(a, b, cIdx)
			assert(a ~= nil and b ~= nil and cIdx ~= nil, "nil_vertex_id")
			self._tris += 1
			return self._tris
		end
		function em:SetFaceColors(_f, _cols) end
		function em:Destroy()
			if self._destroyed then return end
			self._destroyed = true
			state.liveEditable -= 1
			state.destroyedEditable += 1
		end
		return em
	end

	function svc:CreateEditableMesh()
		state.editableCalls += 1
		if c.failEditableAtCall and state.editableCalls == c.failEditableAtCall then
			return nil
		end
		return makeEM(false)
	end

	function svc:CreateEditableMeshAsync(_content, opts)
		if c.delayMeshPartSec and c.delayMeshPartSec > 0 then
			task.wait(c.delayMeshPartSec)
		end
		local fixed = makeEM(opts and opts.FixedSize == true)
		if not fixed then error("editable_mesh_fixed_budget") end
		return fixed
	end

	function svc:CreateMeshPartAsync(content, _opts)
		if c.delayMeshPartSec and c.delayMeshPartSec > 0 then
			task.wait(c.delayMeshPartSec)
		end
		if content and content._kind == "Uri" then
			if c.failMeshPartAtUri and c.failMeshPartAtUri[content.Uri] then
				error(c.failMeshPartAtUri[content.Uri])
			end
			local mp = makeInst("MeshPart")
			mp.MeshId = content.Uri
			mp.Size = c.naturalSize or Vector3.new(10, 20, 10)
			state.createdMeshParts += 1
			local origDestroy = mp.Destroy
			function mp:Destroy()
				if not self._destroyed then state.destroyedMeshParts += 1 end
				origDestroy(self)
			end
			return mp
		else
			state.meshPartObjCalls += 1
			if c.failMeshPartFromObjectAtCall and state.meshPartObjCalls == c.failMeshPartFromObjectAtCall then
				error("create_meshpart_from_object_failed")
			end
			local mp = makeInst("MeshPart")
			mp.Size = Vector3.new(20, 10, 20)
			state.createdMeshParts += 1
			local origDestroy = mp.Destroy
			function mp:Destroy()
				if not self._destroyed then state.destroyedMeshParts += 1 end
				origDestroy(self)
			end
			return mp
		end
	end

	return svc
end

-- Load CityMeshPipeline090 with injectable game.GetService("AssetService")!
local function loadPipeline(mockAssetSvc: any?)
	local src = fs.readFile("src/client/CityMeshPipeline090.luau")
	local env: any = {
		print = print, warn = print, assert = assert, error = error, pcall = pcall, xpcall = xpcall,
		type = type, typeof = function(v) return type(v) end,
		tonumber = tonumber, tostring = tostring, pairs = pairs, ipairs = ipairs, next = next, select = select,
		setmetatable = setmetatable, getmetatable = getmetatable, rawget = rawget, rawset = rawset,
		math = math, string = string, table = table, os = os, bit32 = bit32, buffer = buffer, task = task,
		Vector3 = Vector3, CFrame = CFrame, Color3 = Color3, Enum = Enum, Content = Content,
		Instance = { new = makeInst },
		game = {
			GetService = function(_, svcName)
				if svcName == "AssetService" then
					if mockAssetSvc == "THROW" then error("AssetService unavailable") end
					return mockAssetSvc
				elseif svcName == "ContentProvider" then
					return {
						PreloadAsync = function(_, uris, cb)
							for _, u in ipairs(uris) do
								if cb then cb(u, Enum.AssetFetchStatus.Success) end
							end
						end,
					}
				end
				return makeInst(svcName)
			end,
		},
		script = { Name = "CityMeshPipeline090", Parent = {} },
	}
	return luau.load(luau.compile(src), { debugName = "CityMeshPipeline090", environment = env })()
end

local passed, failed = 0, 0
local function check(name: string, fn: () -> string)
	local ok, res = pcall(fn)
	if ok then
		passed += 1
		print(string.format("[PASS] %s — %s", name, tostring(res)))
	else
		failed += 1
		print(string.format("[FAIL] %s — %s", name, tostring(res)))
	end
end

local validHex = makeValidW090Hex()

-- RED TEST 1: Missing AssetService / CLI NEVER counted as realMesh OR preview!
check("TDD_01_MissingAssetService_CLI_NeverCountedAsRealOrPreview", function()
	local Pipe = loadPipeline(nil) -- NO AssetService (CLI/headless!)
	local p = Pipe.new({ maxSlots = 2 })
	local root = makeInst("Folder")
	local res = p:mountMapChunks("NewYork", root, {
		{ chunkId = "NY_A", mapId = "NewYork", districts = { "ny_times_square", "ny_blvd" }, w090Hex = validHex, expectedVerts = 3, expectedTris = 1 },
	})
	assert(type(res.runnable) == "boolean" and type(res.hasFullMesh) == "boolean" and type(res.hasFullPbr) == "boolean", "Missing separated runnable/hasFullMesh/hasFullPbr verdicts!")
	assert(res.runnable == true, "CLI path should still report runnable=true")
	assert(res.hasFullMesh == false, "CLI/missing AssetService MUST NOT set hasFullMesh=true!")
	assert(res.hasFullPbr == false, "CLI MUST NOT set hasFullPbr=true!")
	local tel = p:getTelemetry()
	assert(tel.counts and tel.counts.realMesh == 0 and tel.counts.preview == 0, "CLI/missing AssetService MUST NOT increment realMesh or preview counts!")
	assert(tel.districtStates and tel.districtStates.ny_times_square and tel.districtStates.ny_blvd, "Missing per-district states!")
	assert(tel.districtStates.ny_times_square.state == "CLI_SIMULATION_ONLY", "Expected CLI_SIMULATION_ONLY state, got " .. tostring(tel.districtStates.ny_times_square.state))
	assert(tel.districtStates.ny_times_square.reason ~= "" and tel.districtStates.ny_times_square.assetId == nil, "Expected reason + nil assetId")
	p:destroy(); root:Destroy()
	return "CLI separated cleanly: runnable=true, hasFullMesh=false, hasFullPbr=false, realMesh=0, preview=0"
end)

-- RED TEST 2: Fallback & Local Preview NEVER counted as realMesh or fullPbr!
check("TDD_02_LocalPreviewAndFallback_SeparatedFromRealMeshAndPBR", function()
	local svc = makeMockAssetService({ budgetMax = 4 })
	local Pipe = loadPipeline(svc)
	local p = Pipe.new({ maxSlots = 2 })
	local root = makeInst("Folder")
	local res = p:mountMapChunks("NewYork", root, {
		{ chunkId = "NY_A", mapId = "NewYork", districts = { "ny_times_square" }, w090Hex = validHex, expectedVerts = 3, expectedTris = 1 },
		{ chunkId = "NY_FB", mapId = "NewYork", districts = { "ny_blvd" }, w090Hex = nil, expectedVerts = 0, expectedTris = 0 },
	})
	assert(res.runnable == true, "Expected runnable=true")
	assert(res.hasFullMesh == false, "Preview + Fallback MUST NOT count as hasFullMesh!")
	assert(res.hasFullPbr == false, "Preview + Fallback MUST NOT count as hasFullPbr!")
	local tel = p:getTelemetry()
	assert(tel.counts.realMesh == 0 and tel.counts.preview == 1 and tel.counts.fallback == 1 and tel.counts.error == 0,
		string.format("Bad counts: real=%s prev=%s fb=%s err=%s", tostring(tel.counts.realMesh), tostring(tel.counts.preview), tostring(tel.counts.fallback), tostring(tel.counts.error)))
	assert(tel.districtStates.ny_times_square.state == "LOCAL_EDITABLEMESH_PREVIEW", "Expected LOCAL_EDITABLEMESH_PREVIEW")
	assert(tel.districtStates.ny_blvd.state == "FALLBACK_PROCEDURAL" and tel.districtStates.ny_blvd.reason == "MISSING_CHUNK", "Expected FALLBACK_PROCEDURAL + MISSING_CHUNK")
	p:destroy(); root:Destroy()
	assert(svc._state.liveEditable == 0, "EditableMesh leaked on destroy: " .. svc._state.liveEditable)
	return "1 preview + 1 fallback strictly separated; hasFullMesh=false, hasFullPbr=false, 0 leaks"
end)

-- RED TEST 3: Corrupt binary (bad magic, truncated, out-of-range tri index, NaN) + Missing chunk!
check("TDD_03_CorruptBinaryAndMissingChunk_RejectedCleanly", function()
	local svc = makeMockAssetService({ budgetMax = 4 })
	local Pipe = loadPipeline(svc)
	assert(Pipe.parseW090Buffer(buffer.fromstring("XXXX")).ok == false, "Should reject short/bad magic")
	local badIdxHex = makeCorruptIndexW090Hex()
	local p = Pipe.new({ maxSlots = 2 })
	local root = makeInst("Folder")
	local res = p:mountMapChunks("Shanghai", root, {
		{ chunkId = "SH_BAD_HEX", mapId = "Shanghai", districts = { "sh_apartments" }, w090Hex = "zzzz", expectedVerts = 3, expectedTris = 1 },
		{ chunkId = "SH_BAD_IDX", mapId = "Shanghai", districts = { "sh_crosswalk_signals" }, w090Hex = badIdxHex, expectedVerts = 3, expectedTris = 1 },
	}, { expectedDistricts = { "sh_apartments", "sh_crosswalk_signals", "sh_decimated" } })
	local tel = p:getTelemetry()
	assert(tel.districtStates.sh_apartments.state == "FAILED", "Corrupt hex should fail")
	assert(tel.districtStates.sh_crosswalk_signals.state == "FAILED", "Corrupt tri index should fail")
	assert(tel.districtStates.sh_decimated and tel.districtStates.sh_decimated.reason == "MISSING_CHUNK", "Missing district sh_decimated must be explicitly recorded with MISSING_CHUNK!")
	assert(res.hasFullMesh == false and tel.counts.error >= 2, "Expected error count >= 2")
	assert(svc._state.liveEditable == 0, "Corrupt chunk leaked EditableMesh!")
	p:destroy(); root:Destroy()
	return "Corrupt hex, corrupt tri index & omitted expected district all caught with 0 leaks"
end)

-- RED TEST 4: OOM / EditableMesh Budget Exhausted + Temp Mesh Cleanup on Mid-Build Error!
check("TDD_04_BudgetOOM_And_MidBuildError_DestroysTempMeshes", function()
	-- Failure during CreateMeshPartAsync(Object) MUST destroy both tmpMesh and finalMesh!
	local svcErr = makeMockAssetService({ budgetMax = 4, failMeshPartFromObjectAtCall = 1 })
	local Pipe1 = loadPipeline(svcErr)
	local p1 = Pipe1.new({ maxSlots = 2 })
	local root1 = makeInst("Folder")
	local r1 = p1:mountMapChunks("NewYork", root1, {
		{ chunkId = "NY_A", mapId = "NewYork", districts = { "ny_empire_state" }, w090Hex = validHex, expectedVerts = 3, expectedTris = 1 },
	})
	assert(r1.hasFullMesh == false and p1:getTelemetry().counts.error == 1, "Mid-build error not recorded")
	assert(svcErr._state.liveEditable == 0, "LEAK! Temp/final EditableMesh was NOT destroyed on CreateMeshPartAsync error! live=" .. svcErr._state.liveEditable)
	p1:destroy(); root1:Destroy()

	-- Budget OOM on chunk 2 (budgetMax = 1 allows 1 fixed mesh; chunk 2 CreateEditableMesh returns nil)
	local svcOom = makeMockAssetService({ budgetMax = 2, failEditableAtCall = 2 })
	local Pipe2 = loadPipeline(svcOom)
	local p2 = Pipe2.new({ maxSlots = 2 })
	local root2 = makeInst("Folder")
	p2:mountMapChunks("NewYork", root2, {
		{ chunkId = "NY_A", mapId = "NewYork", districts = { "ny_times_square" }, w090Hex = validHex, expectedVerts = 3, expectedTris = 1 },
		{ chunkId = "NY_B", mapId = "NewYork", districts = { "ny_empire_state" }, w090Hex = validHex, expectedVerts = 3, expectedTris = 1 },
	})
	local tel2 = p2:getTelemetry()
	assert(tel2.districtStates.ny_times_square.state == "LOCAL_EDITABLEMESH_PREVIEW", "Chunk 1 should succeed")
	assert(tel2.districtStates.ny_empire_state.state == "FAILED" and string.find(tel2.districtStates.ny_empire_state.reason, "BUDGET", 1, true) ~= nil,
		"Chunk 2 OOM should be FAILED with BUDGET reason, got " .. tostring(tel2.districtStates.ny_empire_state.reason))
	p2:destroy(); root2:Destroy()
	assert(svcOom._state.liveEditable == 0, "OOM path leaked liveEditable=" .. svcOom._state.liveEditable)
	return "Mid-build error & OOM budget exhaustion cleaned ALL temp EditableMeshes (live=0)"
end)

-- RED TEST 5: Async Map Switch Race Condition — Old Map NEVER Mounts Into New Map & Temp Meshes Destroyed!
check("TDD_05_AsyncMapSwitchRace_NoCrossMapContamination_ZeroLeaks", function()
	local svc = makeMockAssetService({ budgetMax = 6, delayMeshPartSec = 0.06 })
	local Pipe = loadPipeline(svc)
	local p = Pipe.new({ maxSlots = 2 })
	local rootNY = makeInst("Folder"); rootNY.Name = "NY_Root"
	local rootSH = makeInst("Folder"); rootSH.Name = "SH_Root"

	local resNY: any = nil
	task.spawn(function()
		resNY = p:mountMapChunks("NewYork", rootNY, {
			{ chunkId = "NY_A", mapId = "NewYork", districts = { "ny_empire_state" }, w090Hex = validHex, expectedVerts = 3, expectedTris = 1 },
		})
	end)
	-- Yield slightly so NY is suspended mid-CreateEditableMeshAsync, then switch to Shanghai!
	task.wait(0.02)
	local resSH = p:mountMapChunks("Shanghai", rootSH, {
		{ chunkId = "SH_A", mapId = "Shanghai", districts = { "sh_crosswalk_signals" }, w090Hex = validHex, expectedVerts = 3, expectedTris = 1 },
	})
	-- Wait for stale NY coroutine to finish waking up
	task.wait(0.12)

	assert(resNY ~= nil and resNY.cancelled == true, "Stale NY load MUST return cancelled=true!")
	assert(#rootNY:GetChildren() == 0, "RACE BUG! Stale NY mounted parts into rootNY after switch! count=" .. #rootNY:GetChildren())
	assert(#rootSH:GetChildren() == 1, "SH should have exactly 1 mounted part, got " .. #rootSH:GetChildren())
	assert(p.activeMap == "Shanghai", "Stale NY overwrote activeMap!")
	local tel = p:getTelemetry()
	assert(tel.districtStates.ny_empire_state == nil, "Stale NY contaminated Shanghai districtStates!")
	assert(tel.districtStates.sh_crosswalk_signals and tel.districtStates.sh_crosswalk_signals.state == "LOCAL_EDITABLEMESH_PREVIEW", "SH state corrupted!")
	assert(svc._state.liveEditable == 1, "Stale NY leaked EditableMesh! liveEditable=" .. svc._state.liveEditable)
	p:destroy(); rootNY:Destroy(); rootSH:Destroy()
	assert(svc._state.liveEditable == 0, "Cleanup leaked liveEditable=" .. svc._state.liveEditable)
	return "Stale NY cancelled cleanly, 0 parts in rootNY, 0 cross-map state bleed, 0 leaked EditableMeshes"
end)

-- RED TEST 6: Cloud Failure Recorded Explicitly (Not Silently Masked!) + Cloud MeshPart Transform, Grounding & PBR!
check("TDD_06_CloudTransformPivotScaleGroundPBR_And_CloudFailure", function()
	local svc = makeMockAssetService({
		budgetMax = 4,
		naturalSize = Vector3.new(20, 40, 20),
		failMeshPartAtUri = { ["rbxassetid://999999"] = "HTTP_503_CLOUD_FAIL" },
	})
	local Pipe = loadPipeline(svc)
	local p = Pipe.new({ maxSlots = 2 })
	local root = makeInst("Folder")

	-- Case A: Full Cloud MeshPart WITH PBR + explicit position, yaw, scale, groundY & foundationSkirt
	local rOk = p:mountMapChunks("NewYork", root, {
		{
			chunkId = "ny_empire_state_LOD0_01aa",
			mapId = "NewYork",
			districts = { "ny_empire_state" },
			robloxAssetId = "rbxassetid://12345678",
			expectedVerts = 1000, expectedTris = 500,
			cloudTransform = {
				position = { 185, 0, -210 },
				rotationDeg = { 0, 90, 0 },
				scale = { 1.5, 2.0, 1.5 }, -- natural (20,40,20) -> scaled (30,80,30)
				groundY = 0,
				foundationSkirt = -0.6,
				canCollide = true,
			},
			cloudMaterial = {
				material = "Concrete",
				colorMap = "rbxassetid://22220001",
				normalMap = "rbxassetid://22220002",
				roughnessMap = "rbxassetid://22220003",
				metalnessMap = "rbxassetid://22220004",
			},
		},
	})
	assert(rOk.runnable == true and rOk.hasFullMesh == true and rOk.hasFullPbr == true,
		string.format("Cloud PBR load verdicts wrong: run=%s mesh=%s pbr=%s", tostring(rOk.runnable), tostring(rOk.hasFullMesh), tostring(rOk.hasFullPbr)))
	local mp = root:FindFirstChild("MeshPart_ny_empire_state_LOD0_01aa")
	assert(mp ~= nil, "Cloud MeshPart not mounted!")
	-- Verify scale (30, 80, 30)
	assert(math.abs(mp.Size.X - 30) < 0.01 and math.abs(mp.Size.Y - 80) < 0.01 and math.abs(mp.Size.Z - 30) < 0.01,
		string.format("Scale not applied! got (%.2f,%.2f,%.2f)", mp.Size.X, mp.Size.Y, mp.Size.Z))
	-- Verify grounded center Y: bottom = groundY(0) + skirt(-0.6) -> centerY = -0.6 + 80/2 = 39.4!
	assert(math.abs(mp.CFrame.X - 185) < 0.01 and math.abs(mp.CFrame.Y - 39.4) < 0.01 and math.abs(mp.CFrame.Z - (-210)) < 0.01,
		string.format("Cloud CFrame/grounding NOT applied! got (%.2f,%.2f,%.2f) expected (185,39.4,-210)", mp.CFrame.X, mp.CFrame.Y, mp.CFrame.Z))
	-- Verify PivotOffset at bottom-center (0, -40, 0)
	assert(math.abs(mp.PivotOffset.Y - (-40)) < 0.01, "PivotOffset not set to bottom-center! got " .. tostring(mp.PivotOffset.Y))
	-- Verify yaw=90 deg rotation applied
	local _, ry, _ = mp.CFrame:ToEulerAnglesYXZ()
	assert(math.abs(math.deg(ry) - 90) < 0.5, "Rotation yaw 90 deg not applied! got " .. tostring(math.deg(ry)))
	-- Verify SurfaceAppearance PBR attached
	local sa = mp:FindFirstChildOfClass("SurfaceAppearance")
	assert(sa ~= nil and sa.ColorMap == "rbxassetid://22220001" and sa.NormalMap == "rbxassetid://22220002", "SurfaceAppearance PBR maps missing!")
	local tel = p:getTelemetry()
	assert(tel.districtStates.ny_empire_state.state == "RUNTIME_MESHPART_PBR" and tel.districtStates.ny_empire_state.assetId == "rbxassetid://12345678", "Bad PBR state/ID")

	-- Case B: Cloud MeshPart WITHOUT PBR maps -> RUNTIME_MESHPART_NO_PBR (hasFullMesh=true, hasFullPbr=false!)
	local rNoPbr = p:mountMapChunks("Shanghai", root, {
		{
			chunkId = "sh_crosswalk_LOD0_01",
			mapId = "Shanghai",
			districts = { "sh_crosswalk_signals" },
			robloxAssetId = "rbxassetid://888888",
			expectedVerts = 500, expectedTris = 200,
			cloudTransform = { position = { 22, 0, 24 }, rotationDeg = { 0, 180, 0 }, scale = 0.55, groundY = 0, foundationSkirt = 0 },
		},
	})
	assert(rNoPbr.hasFullMesh == true and rNoPbr.hasFullPbr == false, "MeshPart without PBR must have hasFullMesh=true, hasFullPbr=false!")

	-- Case C: Cloud failure recorded explicitly (not silently hidden!)
	local rFail = p:mountMapChunks("NewYork", root, {
		{
			chunkId = "ny_fail_cloud",
			mapId = "NewYork",
			districts = { "ny_blvd" },
			robloxAssetId = "rbxassetid://999999",
			expectedVerts = 100, expectedTris = 50,
		},
	})
	assert(rFail.hasFullMesh == false and p:getTelemetry().districtStates.ny_blvd.state == "FAILED", "Cloud failure must mark district FAILED!")
	assert(string.find(p:getTelemetry().districtStates.ny_blvd.reason, "CLOUD_LOAD_FAILED", 1, true) ~= nil, "Missing CLOUD_LOAD_FAILED reason!")
	p:destroy(); root:Destroy()
	return "Cloud CFrame/Scale/Yaw/BottomPivot/GroundSkirt/SurfaceAppearance PBR + No-PBR separation + Cloud Error all PASS"
end)

-- RED TEST 7: Cloud Dry-Run for Missing Asset IDs (Never Auto-Uploads, Computes Exact Transforms!)
check("TDD_07_CloudDryRun_MissingAssetIds_ComputesTransformsNoUpload", function()
	local Pipe = loadPipeline(nil)
	assert(type(Pipe.dryRunCloudPlan) == "function", "Missing CityMeshPipeline090.dryRunCloudPlan()!")
	local plan = Pipe.dryRunCloudPlan("NewYork", {
		{
			partId = "ny_empire_state_LOD0_01aa",
			districtId = "ny_empire_state",
			mapId = "NewYork",
			sourceGlb = "ny_empire_state_LOD0_01aa.glb",
			robloxAssetId = nil,
			sourceBoundsMin = { -30, -12, -25 },
			sourceBoundsMax = { 30, 148, 25 },
			position = { 185, 0, -210 },
			rotationDeg = { 0, 0, 0 },
			scale = 1.0,
			groundY = 0,
			foundationSkirt = -0.6,
			materials = { { material = "Concrete", colorMap = nil } },
		},
	})
	assert(plan.totalParts == 1 and plan.missingAssetId == 1 and plan.withAssetId == 0, "Dry-run missing ID count wrong")
	assert(plan.parts[1].status == "DRY_RUN_MISSING_ASSET_ID", "Expected DRY_RUN_MISSING_ASSET_ID")
	assert(math.abs(plan.parts[1].computedBottomY - (-0.6)) < 0.01, "Expected grounded bottom -0.6, got " .. tostring(plan.parts[1].computedBottomY))
	return "Cloud dry-run validated transforms & flagged missing rbxassetid:// without uploading"
end)

-- RED TEST 8: AssetService Throws Error + NaN / Negative Scale / Truncated / Zero-Count Corrupt Buffers
check("TDD_08_AssetServiceThrows_And_AllCorruptBufferVariants", function()
	local Pipe = loadPipeline("THROW")
	-- Bad NaN/Inf, negative scale, zero counts, truncated buffer
	local bNan = buffer.create(36 + 3 * 8 + 6)
	buffer.writestring(bNan, 0, "W090", 4); buffer.writeu32(bNan, 4, 3); buffer.writeu32(bNan, 8, 1)
	buffer.writef32(bNan, 12, 0 / 0) -- NaN!
	assert(Pipe.parseW090Buffer(bNan).ok == false and Pipe.parseW090Buffer(bNan).err == "CORRUPT_NONFINITE_BOUNDS", "Failed to reject NaN bounds")

	local bNeg = buffer.create(36 + 3 * 8 + 6)
	buffer.writestring(bNeg, 0, "W090", 4); buffer.writeu32(bNeg, 4, 3); buffer.writeu32(bNeg, 8, 1)
	buffer.writef32(bNeg, 24, -1.0)
	assert(Pipe.parseW090Buffer(bNeg).ok == false and Pipe.parseW090Buffer(bNeg).err == "CORRUPT_NEGATIVE_SCALE", "Failed to reject negative scale")

	local bTrunc = buffer.create(40)
	buffer.writestring(bTrunc, 0, "W090", 4); buffer.writeu32(bTrunc, 4, 100); buffer.writeu32(bTrunc, 8, 50)
	buffer.writef32(bTrunc, 24, 0.1); buffer.writef32(bTrunc, 28, 0.1); buffer.writef32(bTrunc, 32, 0.1)
	assert(Pipe.parseW090Buffer(bTrunc).ok == false and Pipe.parseW090Buffer(bTrunc).err == "CORRUPT_TRUNCATED_PAYLOAD", "Failed to reject truncated buffer")

	local p = Pipe.new({ maxSlots = 2 })
	local root = makeInst("Folder")
	local rCloud = p:mountMapChunks("NewYork", root, {
		{ chunkId = "NY_CLOUD", mapId = "NewYork", districts = { "ny_empire_state" }, robloxAssetId = "rbxassetid://11111", expectedVerts = 10, expectedTris = 5 },
	})
	assert(rCloud.hasFullMesh == false and p:getTelemetry().districtStates.ny_empire_state.state == "FAILED", "Cloud with throwing AssetService must FAIL")
	assert(p:getTelemetry().districtStates.ny_empire_state.reason == "MISSING_ASSET_SERVICE_FOR_CLOUD", "Expected MISSING_ASSET_SERVICE_FOR_CLOUD")
	p:destroy(); root:Destroy()
	return "Throwing AssetService + NaN/NegativeScale/Truncated buffers all safely rejected"
end)

-- RED TEST 9: Async Cloud MeshPart Race Condition — Old Map Cloud MeshPart Destroyed Immediately!
check("TDD_09_AsyncCloudLoadRace_DestroysStaleMeshPart", function()
	local svc = makeMockAssetService({ budgetMax = 4, delayMeshPartSec = 0.06 })
	local Pipe = loadPipeline(svc)
	local p = Pipe.new({ maxSlots = 2 })
	local rootNY = makeInst("Folder")
	local rootSH = makeInst("Folder")

	local resNY: any = nil
	task.spawn(function()
		resNY = p:mountMapChunks("NewYork", rootNY, {
			{ chunkId = "NY_C1", mapId = "NewYork", districts = { "ny_empire_state" }, robloxAssetId = "rbxassetid://777001", expectedVerts = 100, expectedTris = 50 },
		})
	end)
	task.wait(0.02)
	local resSH = p:mountMapChunks("Shanghai", rootSH, {
		{ chunkId = "SH_C1", mapId = "Shanghai", districts = { "sh_crosswalk_signals" }, robloxAssetId = "rbxassetid://777002", expectedVerts = 100, expectedTris = 50 },
	})
	task.wait(0.10)

	assert(resNY and resNY.cancelled == true, "Stale Cloud NY load must return cancelled=true")
	assert(resSH and resSH.hasFullMesh == true, "Active Cloud SH load must succeed")
	assert(#rootNY:GetChildren() == 0, "Stale Cloud NY leaked MeshPart into rootNY!")
	assert(#rootSH:GetChildren() == 1, "SH missing its Cloud MeshPart!")
	assert(svc._state.destroyedMeshParts >= 1, "Stale NY Cloud MeshPart was NOT destroyed!")
	p:destroy(); rootNY:Destroy(); rootSH:Destroy()
	return "Stale async Cloud MeshPart destroyed immediately; 0 cross-map mount"
end)

-- RED TEST 10: Multi-Part Cloud District Single-State Aggregation + 30x NY(7) <-> SH(6) Switch Integrity!
check("TDD_10_MultiPartAggregation_And_30xNYSHSwitchIntegrity", function()
	local svc = makeMockAssetService({
		budgetMax = 4,
		failMeshPartAtUri = { ["rbxassetid://555004"] = "PART4_404" },
	})
	local Pipe = loadPipeline(svc)
	local p = Pipe.new({ maxSlots = 2 })
	local root = makeInst("Folder")

	-- Multi-part district (4 split GLBs for ny_empire_state): 3 succeed + 1 fails => SINGLE state = FAILED!
	local rMix = p:mountMapChunks("NewYork", root, {
		{ chunkId = "es_01aa", mapId = "NewYork", districts = { "ny_empire_state" }, robloxAssetId = "rbxassetid://555001", expectedVerts = 100, expectedTris = 50, cloudMaterial = { colorMap = "rbxassetid://1", normalMap = "rbxassetid://2" } },
		{ chunkId = "es_01ab", mapId = "NewYork", districts = { "ny_empire_state" }, robloxAssetId = "rbxassetid://555002", expectedVerts = 100, expectedTris = 50, cloudMaterial = { colorMap = "rbxassetid://1", normalMap = "rbxassetid://2" } },
		{ chunkId = "es_01ba", mapId = "NewYork", districts = { "ny_empire_state" }, robloxAssetId = "rbxassetid://555003", expectedVerts = 100, expectedTris = 50, cloudMaterial = { colorMap = "rbxassetid://1", normalMap = "rbxassetid://2" } },
		{ chunkId = "es_01bb", mapId = "NewYork", districts = { "ny_empire_state" }, robloxAssetId = "rbxassetid://555004", expectedVerts = 100, expectedTris = 50, cloudMaterial = { colorMap = "rbxassetid://1", normalMap = "rbxassetid://2" } },
	})
	local telMix = p:getTelemetry()
	assert(telMix.counts.total == 1 and telMix.counts.error == 1 and telMix.districtStates.ny_empire_state.state == "FAILED",
		"Multi-part district with 1 failed split MUST collapse to single FAILED state!")
	assert(rMix.hasFullMesh == false and rMix.hasFullPbr == false, "Partial failed district MUST NOT report hasFullMesh!")

	-- 30x rapid NY (7 districts, 2 slots) <-> SH (6 districts, 1 slot) switches!
	local nyChunks = {
		{ chunkId = "NY_A", mapId = "NewYork", districts = { "ny_times_square", "ny_blvd", "ny_backstreet", "ny_buildings" }, w090Hex = validHex, expectedVerts = 3, expectedTris = 1 },
		{ chunkId = "NY_B", mapId = "NewYork", districts = { "ny_empire_state", "ny_manhattan_bridge", "ny_city_base" }, w090Hex = validHex, expectedVerts = 3, expectedTris = 1 },
		{ chunkId = "SH_A", mapId = "Shanghai", districts = { "sh_apartments", "sh_holy_trinity", "sh_decimated", "sh_sandboxie", "sh_fire_signals", "sh_crosswalk_signals" }, w090Hex = validHex, expectedVerts = 3, expectedTris = 1 },
	}
	for i = 1, 30 do
		local isNY = (i % 2) == 1
		local mapId = if isNY then "NewYork" else "Shanghai"
		local res = p:mountMapChunks(mapId, root, nyChunks)
		local tel = p:getTelemetry()
		if isNY then
			assert(res.slotsUsed == 2 and tel.counts.preview == 7 and tel.counts.error == 0, "NY failed on switch " .. i)
			assert(tel.districtStates.ny_empire_state and tel.districtStates.ny_blvd, "Missing NY P0 landmarks on switch " .. i)
			assert(tel.districtStates.sh_crosswalk_signals == nil, "SH leaked into NY on switch " .. i)
		else
			assert(res.slotsUsed == 1 and tel.counts.preview == 6 and tel.counts.error == 0, "SH failed on switch " .. i)
			assert(tel.districtStates.sh_crosswalk_signals ~= nil, "Missing sh_crosswalk_signals on switch " .. i)
			assert(tel.districtStates.ny_empire_state == nil, "NY leaked into SH on switch " .. i)
		end
		assert(svc._state.liveEditable <= 2, "Exceeded live EditableMesh slot cap on switch " .. i)
	end
	p:destroy(); root:Destroy()
	assert(svc._state.liveEditable == 0, "30x NY<->SH leaked liveEditable=" .. svc._state.liveEditable)
	return "Multi-part single-state aggregation + 30x NY(7)<->SH(6) switches (<=2 live slots, 0 leaks) PASS"
end)

print(string.format("\nWORLD091_PIPELINE_TDD: %d/%d PASS (%d FAIL)", passed, passed + failed, failed))
if failed > 0 then process.exit(1) end
