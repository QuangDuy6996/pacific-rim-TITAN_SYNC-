--!strict
-- src/client/CityMeshPipeline090.luau
-- TITAN SYNC ALPHA 0.9.2 — HARDENED REAL MESH PIPELINE (P0: 091 + 092)
-- Guarantees (AI_SHARED/GEMINI_WORLD091.md & AI_SHARED/GEMINI_WORLD092.md Items 1–3):
--   1) Real Display Mode switching (AUTO_BEST | PREVIEW_VISIBLE | PREVIEW_HIDDEN | FALLBACK_ONLY) that PERSISTS
--      across map switches and explicitly reports `visibleSource` (Cloud / Preview / Hidden / Fallback / CLI).
--   2) Strictly separated verdicts: runnable vs hasFullMesh (real Cloud MeshPart) vs hasFullPreview vs hasFullPbr,
--      plus separated `evaluateAcceptance()` (30x switch stability NEVER masquerades as Real Mesh Acceptance!).
--   3) Independent Required-Manifest enforcement: catches missing required districts (e.g. omitted ny_empire_state),
--      duplicate districts/parts, and missing 1 split part in a multi-part Cloud district (e.g. 3/4 Empire State).
--   4) Distinguishes ID Assigned vs Mesh Loaded vs PBR Verified: NEVER grants RUNTIME_MESHPART_PBR or hasFullPbr
--      without verified texture preload (`ContentProvider:PreloadAsync` Success or verified callback); logs every
--      failed asset/texture ID, actual vs expected part count, and elapsed loadDurationMs!
--   5) Async cancellation guard (`loadGeneration`) checked after CreateMeshPartAsync, CreateEditableMeshAsync,
--      AND texture PreloadAsync; destroys temporary meshes/parts immediately on error or stale map switch (0 leaks).

local M = {}
M.VERSION = "0.9.2"

export type AssetStage090 =
	"SOURCE_GLB"
	| "OPTIMIZED_GLB"
	| "ROBLOX_IMPORT_READY"
	| "ROBLOX_UPLOADED"
	| "RUNTIME_MESHPART"
	| "LOCAL_EDITABLEMESH_PREVIEW"
	| "FALLBACK"

export type DisplayMode092 =
	"AUTO_BEST"
	| "PREVIEW_VISIBLE"
	| "PREVIEW_HIDDEN"
	| "FALLBACK_ONLY"

export type VisibleSource092 =
	"CLOUD_MESH_PBR"
	| "CLOUD_MESH_NO_PBR"
	| "LOCAL_PREVIEW_VISIBLE"
	| "PREVIEW_HIDDEN"
	| "FALLBACK_ONLY"
	| "CLI_SIMULATION"
	| "MIXED_CLOUD_PREVIEW"
	| "FAILED_OR_EMPTY"

export type DistrictState091 =
	"RUNTIME_MESHPART_PBR"
	| "RUNTIME_MESHPART_NO_PBR"
	| "LOCAL_EDITABLEMESH_PREVIEW"
	| "CLI_SIMULATION_ONLY"
	| "FALLBACK_PROCEDURAL"
	| "FAILED"
	| "CANCELLED_STALE_MAP"

export type FailedAssetRecord092 = {
	assetId: string,
	districtId: string,
	partId: string,
	kind: "mesh" | "texture" | "district" | "part" | "duplicate",
	reason: string,
}

export type DistrictRecord091 = {
	districtId: string,
	mapId: string,
	state: DistrictState091,
	reason: string,
	assetId: string?,
	chunkId: string?,
	isRealMesh: boolean,
	isPreview: boolean,
	hasPbr: boolean,
	pbrVerified: boolean,
	partCount: number,
	expectedPartCount: number,
	assignedIdCount: number,
	loadedIdCount: number,
	failedTextureIds: { string },
	missingPartIds: { string },
}

export type CloudTransformSpec091 = {
	position: { number }?,
	rotationDeg: { number }?,
	scale: any?,
	pivotOffset: { number }?,
	sourceBoundsMin: { number }?,
	sourceBoundsMax: { number }?,
	groundY: number?,
	foundationSkirt: number?,
	canCollide: boolean?,
	collisionFidelity: string?,
	renderFidelity: string?,
}

export type CloudMaterialSpec091 = {
	material: string?,
	colorRgb: { number }?,
	colorMap: string?,
	normalMap: string?,
	metalnessMap: string?,
	roughnessMap: string?,
	alphaMode: string?,
	doubleSided: boolean?,
}

export type ChunkDescriptor = {
	chunkId: string,
	mapId: string,
	districts: { string },
	robloxAssetId: string?,
	w090Hex: string?,
	expectedVerts: number,
	expectedTris: number,
	cloudTransform: CloudTransformSpec091?,
	cloudMaterial: CloudMaterialSpec091?,
}

export type CloudPartSpec091 = {
	partId: string,
	districtId: string,
	mapId: string,
	lod: string?,
	sourceGlb: string,
	robloxAssetId: string?,
	position: { number }?,
	rotationDeg: { number }?,
	scale: any?,
	pivotOffset: { number }?,
	sourceBoundsMin: { number }?,
	sourceBoundsMax: { number }?,
	groundY: number?,
	foundationSkirt: number?,
	canCollide: boolean?,
	collisionFidelity: string?,
	renderFidelity: string?,
	materials: { CloudMaterialSpec091 }?,
}

M.MAX_CONCURRENT_EDITABLE_SLOTS = 2
M.DISPLAY_MODES = { "AUTO_BEST", "PREVIEW_VISIBLE", "PREVIEW_HIDDEN", "FALLBACK_ONLY" } :: { DisplayMode092 }

local function isFinite(n: number): boolean
	return type(n) == "number" and n == n and math.abs(n) < math.huge
end

local function isRealAssetUri(uri: string?): boolean
	if type(uri) ~= "string" or uri == "" then return false end
	return string.sub(uri, 1, 13) == "rbxassetid://" and #uri > 13
end

local function safeDestroy(obj: any)
	if obj ~= nil then
		pcall(function() obj:Destroy() end)
	end
end

local function isFetchSuccess(status: any): boolean
	if status == nil then return false end
	local okEnum, eq = pcall(function() return status == Enum.AssetFetchStatus.Success end)
	if okEnum and eq then return true end
	local s = tostring(status)
	return s == "Enum.AssetFetchStatus.Success" or s == "AssetFetchStatus.Success" or s == "Success"
end

local function hexToBuffer(hexStr: string): (buffer?, string?)
	if type(hexStr) ~= "string" or #hexStr < 72 then
		return nil, "CORRUPT_HEX_TOO_SHORT"
	end
	if (#hexStr % 2) ~= 0 then
		return nil, "CORRUPT_HEX_ODD_LENGTH"
	end
	if string.find(hexStr, "[^0-9a-fA-F]") ~= nil then
		return nil, "CORRUPT_HEX_INVALID_CHAR"
	end
	local len = #hexStr // 2
	local buf = buffer.create(len)
	for i = 0, len - 1 do
		local b = tonumber(string.sub(hexStr, i * 2 + 1, i * 2 + 2), 16)
		if b == nil then return nil, "CORRUPT_HEX_PARSE" end
		buffer.writeu8(buf, i, b)
	end
	return buf, nil
end

function M.parseW090Buffer(bytes: buffer): {
	ok: boolean, magic: string, verts: number, tris: number,
	minX: number, minY: number, minZ: number,
	scaleX: number, scaleY: number, scaleZ: number,
	maxX: number, maxY: number, maxZ: number,
	bytesLen: number, err: string?,
}
	local function fail(errCode: string, magic: string?, nv: number?, nt: number?, blen: number)
		return {
			ok = false, magic = magic or "", verts = nv or 0, tris = nt or 0,
			minX = 0, minY = 0, minZ = 0, scaleX = 0, scaleY = 0, scaleZ = 0,
			maxX = 0, maxY = 0, maxZ = 0, bytesLen = blen, err = errCode,
		}
	end
	local blen = buffer.len(bytes)
	if blen < 36 then return fail("CORRUPT_HEADER_TOO_SHORT", "", 0, 0, blen) end
	local magic = buffer.readstring(bytes, 0, 4)
	if magic ~= "W090" then return fail("CORRUPT_BAD_MAGIC_" .. magic, magic, 0, 0, blen) end
	local nVerts = buffer.readu32(bytes, 4)
	local nTris = buffer.readu32(bytes, 8)
	if nVerts < 3 or nVerts > 65535 or nTris < 1 or nTris > 20000 then
		return fail("CORRUPT_COUNTS", magic, nVerts, nTris, blen)
	end
	local minX = buffer.readf32(bytes, 12)
	local minY = buffer.readf32(bytes, 16)
	local minZ = buffer.readf32(bytes, 20)
	local scaleX = buffer.readf32(bytes, 24)
	local scaleY = buffer.readf32(bytes, 28)
	local scaleZ = buffer.readf32(bytes, 32)
	if not (isFinite(minX) and isFinite(minY) and isFinite(minZ) and isFinite(scaleX) and isFinite(scaleY) and isFinite(scaleZ)) then
		return fail("CORRUPT_NONFINITE_BOUNDS", magic, nVerts, nTris, blen)
	end
	if scaleX < 0 or scaleY < 0 or scaleZ < 0 then
		return fail("CORRUPT_NEGATIVE_SCALE", magic, nVerts, nTris, blen)
	end
	local expectedLen = 36 + nVerts * 8 + nTris * 6
	if blen < expectedLen then return fail("CORRUPT_TRUNCATED_PAYLOAD", magic, nVerts, nTris, blen) end

	local triBase = 36 + nVerts * 8
	for t = 0, nTris - 1 do
		local toff = triBase + t * 6
		local a = buffer.readu16(bytes, toff)
		local b = buffer.readu16(bytes, toff + 2)
		local c = buffer.readu16(bytes, toff + 4)
		if a >= nVerts or b >= nVerts or c >= nVerts then return fail("CORRUPT_TRI_INDEX_OOB", magic, nVerts, nTris, blen) end
		if a == b or b == c or c == a then return fail("CORRUPT_DEGENERATE_TRI", magic, nVerts, nTris, blen) end
	end

	return {
		ok = true, magic = magic, verts = nVerts, tris = nTris,
		minX = minX, minY = minY, minZ = minZ, scaleX = scaleX, scaleY = scaleY, scaleZ = scaleZ,
		maxX = minX + scaleX * 65535, maxY = minY + scaleY * 65535, maxZ = minZ + scaleZ * 65535,
		bytesLen = blen, err = nil,
	}
end

local function parseScaleVec(scale: any?): Vector3
	if type(scale) == "number" then
		local s = if isFinite(scale) and scale > 0 then scale else 1.0
		return Vector3.new(s, s, s)
	elseif type(scale) == "table" then
		local sx = tonumber(scale[1]) or 1.0
		local sy = tonumber(scale[2]) or sx
		local sz = tonumber(scale[3]) or sx
		return Vector3.new(
			if isFinite(sx) and sx > 0 then sx else 1.0,
			if isFinite(sy) and sy > 0 then sy else 1.0,
			if isFinite(sz) and sz > 0 then sz else 1.0
		)
	end
	return Vector3.new(1, 1, 1)
end

function M.computeCloudPartTransform(spec: CloudTransformSpec091?, naturalSize: Vector3?): {
	size: Vector3, cframe: CFrame, pivotOffset: CFrame,
	computedBottomY: number, targetBottomY: number, groundError: number,
	rotationDeg: { number }, scaleVec: Vector3,
}
	local tr: CloudTransformSpec091 = spec or {}
	local scaleVec = parseScaleVec(tr.scale)
	local baseSize = naturalSize
	if baseSize == nil then
		if tr.sourceBoundsMin and tr.sourceBoundsMax then
			local bMin, bMax = tr.sourceBoundsMin, tr.sourceBoundsMax
			baseSize = Vector3.new(
				math.max(0.05, (bMax[1] or 1) - (bMin[1] or 0)),
				math.max(0.05, (bMax[2] or 1) - (bMin[2] or 0)),
				math.max(0.05, (bMax[3] or 1) - (bMin[3] or 0))
			)
		else
			baseSize = Vector3.new(1, 1, 1)
		end
	end
	local finalSize = Vector3.new(
		math.max(0.05, baseSize.X * scaleVec.X),
		math.max(0.05, baseSize.Y * scaleVec.Y),
		math.max(0.05, baseSize.Z * scaleVec.Z)
	)
	local rot = tr.rotationDeg or { 0, 0, 0 }
	local rx, ry, rz = tonumber(rot[1]) or 0, tonumber(rot[2]) or 0, tonumber(rot[3]) or 0
	local rotCF = CFrame.Angles(math.rad(rx), math.rad(ry), math.rad(rz))

	local halfH = finalSize.Y * 0.5
	local okComp, _, _, _, _, _, _, r10, r11, r12 = pcall(function() return rotCF:GetComponents() end)
	if okComp and type(r10) == "number" and type(r11) == "number" and type(r12) == "number" then
		halfH = 0.5 * (math.abs(r10) * finalSize.X + math.abs(r11) * finalSize.Y + math.abs(r12) * finalSize.Z)
	end

	local pos = tr.position or { 0, 0, 0 }
	local px, pyRel, pz = tonumber(pos[1]) or 0, tonumber(pos[2]) or 0, tonumber(pos[3]) or 0
	local groundY = if tr.groundY ~= nil then tr.groundY else 0.0
	local skirt = if tr.foundationSkirt ~= nil then tr.foundationSkirt else 0.0

	local targetBottomY = groundY + skirt + pyRel
	local centerY = targetBottomY + halfH
	local worldCF = CFrame.new(px, centerY, pz) * rotCF
	local piv = tr.pivotOffset
	local pivotCF = if piv
		then CFrame.new(tonumber(piv[1]) or 0, tonumber(piv[2]) or 0, tonumber(piv[3]) or 0)
		else CFrame.new(0, -finalSize.Y * 0.5, 0)

	local computedBottomY = centerY - halfH
	return {
		size = finalSize, cframe = worldCF, pivotOffset = pivotCF,
		computedBottomY = computedBottomY, targetBottomY = targetBottomY,
		groundError = math.abs(computedBottomY - targetBottomY),
		rotationDeg = { rx, ry, rz }, scaleVec = scaleVec,
	}
end

-- Applies per-part Material + SurfaceAppearance AND explicitly distinguishes assigned PBR URIs vs VERIFIED loaded textures!
function M.applyCloudMaterial(
	mp: any,
	matSpec: CloudMaterialSpec091?,
	contentProvider: any?,
	textureVerifier: ((uris: { string }) -> { ok: boolean, failedUris: { string }? })?
): {
	hasPbrAssigned: boolean,
	hasPbr: boolean, -- true ONLY when PBR textures are explicitly VERIFIED loaded!
	pbrVerified: boolean,
	materialName: string,
	pbrChannels: number,
	assignedTextureUris: { string },
	failedTextureUris: { string },
	pbrReason: string,
}
	if not matSpec then
		return {
			hasPbrAssigned = false, hasPbr = false, pbrVerified = false, materialName = "Default",
			pbrChannels = 0, assignedTextureUris = {}, failedTextureUris = {}, pbrReason = "NO_PBR_SPEC",
		}
	end

	local matName = matSpec.material or "Concrete"
	if matSpec.material then
		pcall(function()
			local enumMat = (Enum.Material :: any)[matSpec.material]
			if enumMat ~= nil then mp.Material = enumMat end
		end)
	end
	if matSpec.colorRgb and #matSpec.colorRgb >= 3 then
		pcall(function() mp.Color = Color3.fromRGB(matSpec.colorRgb[1], matSpec.colorRgb[2], matSpec.colorRgb[3]) end)
	end
	if matSpec.doubleSided ~= nil then
		pcall(function() mp.DoubleSided = matSpec.doubleSided == true end)
	end

	local assignedUris: { string } = {}
	local hasColor = isRealAssetUri(matSpec.colorMap)
	local hasNorm = isRealAssetUri(matSpec.normalMap)
	local hasRough = isRealAssetUri(matSpec.roughnessMap)
	local hasMetal = isRealAssetUri(matSpec.metalnessMap)
	if hasColor and matSpec.colorMap then table.insert(assignedUris, matSpec.colorMap) end
	if hasNorm and matSpec.normalMap then table.insert(assignedUris, matSpec.normalMap) end
	if hasRough and matSpec.roughnessMap then table.insert(assignedUris, matSpec.roughnessMap) end
	if hasMetal and matSpec.metalnessMap then table.insert(assignedUris, matSpec.metalnessMap) end

	local pbrSpecComplete = hasColor and (hasNorm or hasRough or hasMetal)
	if #assignedUris == 0 then
		return {
			hasPbrAssigned = false, hasPbr = false, pbrVerified = false, materialName = matName,
			pbrChannels = 0, assignedTextureUris = {}, failedTextureUris = {}, pbrReason = "NO_PBR_TEXTURES_ASSIGNED",
		}
	end

	local sa: any = nil
	local okSa, createdSa = pcall(function() return Instance.new("SurfaceAppearance") end)
	if okSa and createdSa then
		sa = createdSa
		sa.Name = "W091_PBR_SurfaceAppearance"
		if hasColor then sa.ColorMap = matSpec.colorMap end
		if hasNorm then sa.NormalMap = matSpec.normalMap end
		if hasRough then sa.RoughnessMap = matSpec.roughnessMap end
		if hasMetal then sa.MetalnessMap = matSpec.metalnessMap end
		if matSpec.alphaMode then
			pcall(function() sa.AlphaMode = (Enum.AlphaMode :: any)[matSpec.alphaMode] end)
		end
		sa.Parent = mp
	end

	if not pbrSpecComplete then
		return {
			hasPbrAssigned = false, hasPbr = false, pbrVerified = false, materialName = matName,
			pbrChannels = #assignedUris, assignedTextureUris = assignedUris, failedTextureUris = {},
			pbrReason = "INCOMPLETE_PBR_CHANNELS",
		}
	end

	-- STRICT 0.9.2 RULE: NEVER grant FullPBR just because URI strings were assigned! Verify actual texture fetch!
	local failedUris: { string } = {}
	local verified = false
	local pbrReason = "PBR_UNVERIFIED_NO_CONTENT_PROVIDER"

	if type(textureVerifier) == "function" then
		local okV, vRes = pcall(textureVerifier, assignedUris)
		if okV and type(vRes) == "table" then
			if vRes.failedUris then
				for _, fu in ipairs(vRes.failedUris) do table.insert(failedUris, fu) end
			end
			if vRes.ok == true and #failedUris == 0 then
				verified = true
				pbrReason = "PBR_TEXTURES_VERIFIED"
			else
				pbrReason = "TEXTURE_LOAD_FAILED:" .. table.concat(if #failedUris > 0 then failedUris else assignedUris, ",")
			end
		else
			for _, u in ipairs(assignedUris) do table.insert(failedUris, u) end
			pbrReason = "TEXTURE_VERIFIER_ERROR:" .. tostring(vRes)
		end
	elseif contentProvider ~= nil and type(contentProvider.PreloadAsync) == "function" then
		local statusByUri: { [string]: boolean } = {}
		local okPre, preErr = pcall(function()
			contentProvider:PreloadAsync(assignedUris, function(uri: string, fetchStatus: any)
				statusByUri[uri] = isFetchSuccess(fetchStatus)
			end)
		end)
		if okPre then
			for _, u in ipairs(assignedUris) do
				if statusByUri[u] ~= true then
					table.insert(failedUris, u)
				end
			end
			if #failedUris == 0 then
				verified = true
				pbrReason = "PBR_TEXTURES_VERIFIED"
			else
				pbrReason = "TEXTURE_LOAD_FAILED:" .. table.concat(failedUris, ",")
			end
		else
			for _, u in ipairs(assignedUris) do table.insert(failedUris, u) end
			pbrReason = "TEXTURE_PRELOAD_ERROR:" .. tostring(preErr)
		end
	end

	return {
		hasPbrAssigned = true,
		hasPbr = verified,
		pbrVerified = verified,
		materialName = matName,
		pbrChannels = #assignedUris,
		assignedTextureUris = assignedUris,
		failedTextureUris = failedUris,
		pbrReason = pbrReason,
	}
end

function M.dryRunCloudPlan(mapId: string, partSpecs: { CloudPartSpec091 }): {
	mapId: string, totalParts: number, withAssetId: number, missingAssetId: number,
	withPbrMaps: number, maxGroundError: number, readyForCloudMount: boolean, parts: { any },
}
	local results = {}
	local withId, missingId, withPbr = 0, 0, 0
	local maxGroundErr = 0.0
	for _, ps in ipairs(partSpecs) do
		if ps.mapId ~= mapId then continue end
		local tr = M.computeCloudPartTransform({
			position = ps.position, rotationDeg = ps.rotationDeg, scale = ps.scale,
			pivotOffset = ps.pivotOffset, sourceBoundsMin = ps.sourceBoundsMin, sourceBoundsMax = ps.sourceBoundsMax,
			groundY = ps.groundY, foundationSkirt = ps.foundationSkirt, canCollide = ps.canCollide,
		}, nil)
		maxGroundErr = math.max(maxGroundErr, tr.groundError)
		local hasId = isRealAssetUri(ps.robloxAssetId)
		if hasId then withId += 1 else missingId += 1 end
		local pbrOk = false
		if ps.materials and #ps.materials > 0 then
			local m0 = ps.materials[1]
			pbrOk = isRealAssetUri(m0.colorMap) and (isRealAssetUri(m0.normalMap) or isRealAssetUri(m0.roughnessMap) or isRealAssetUri(m0.metalnessMap))
		end
		if pbrOk then withPbr += 1 end
		table.insert(results, {
			partId = ps.partId, districtId = ps.districtId, sourceGlb = ps.sourceGlb, lod = ps.lod or "LOD0",
			robloxAssetId = ps.robloxAssetId,
			status = if hasId then "DRY_RUN_READY_FOR_MOUNT" else "DRY_RUN_MISSING_ASSET_ID",
			hasPbrMaps = pbrOk, size = tr.size, cframe = tr.cframe, pivotOffset = tr.pivotOffset,
			computedBottomY = tr.computedBottomY, targetBottomY = tr.targetBottomY, groundError = tr.groundError,
			materialCount = if ps.materials then #ps.materials else 0,
		})
	end
	return {
		mapId = mapId, totalParts = #results, withAssetId = withId, missingAssetId = missingId,
		withPbrMaps = withPbr, maxGroundError = maxGroundErr,
		readyForCloudMount = (#results > 0 and missingId == 0), parts = results,
	}
end

local function computeCounts(districtStates: { [string]: DistrictRecord091 })
	local c = { realMesh = 0, pbrReady = 0, preview = 0, fallback = 0, cliSimulation = 0, error = 0, total = 0 }
	for _, rec in pairs(districtStates) do
		c.total += 1
		if rec.state == "RUNTIME_MESHPART_PBR" then
			c.realMesh += 1; c.pbrReady += 1
		elseif rec.state == "RUNTIME_MESHPART_NO_PBR" then
			c.realMesh += 1
		elseif rec.state == "LOCAL_EDITABLEMESH_PREVIEW" then
			c.preview += 1
		elseif rec.state == "FALLBACK_PROCEDURAL" then
			c.fallback += 1
		elseif rec.state == "CLI_SIMULATION_ONLY" then
			c.cliSimulation += 1
		else
			c.error += 1
		end
	end
	return c
end

local function computeVisibleSource(displayMode: DisplayMode092, counts: any, isCliRuntime: boolean): VisibleSource092
	if displayMode == "FALLBACK_ONLY" then
		return "FALLBACK_ONLY"
	end
	if isCliRuntime and counts.cliSimulation > 0 then
		return "CLI_SIMULATION"
	end
	if displayMode == "PREVIEW_HIDDEN" and (counts.preview > 0 or counts.realMesh > 0) then
		return "PREVIEW_HIDDEN"
	end
	if counts.realMesh > 0 and counts.preview > 0 then
		return "MIXED_CLOUD_PREVIEW"
	elseif counts.realMesh > 0 and counts.error == 0 and counts.realMesh == counts.total then
		return if counts.pbrReady == counts.total then "CLOUD_MESH_PBR" else "CLOUD_MESH_NO_PBR"
	elseif counts.preview > 0 then
		return "LOCAL_PREVIEW_VISIBLE"
	elseif counts.fallback > 0 then
		return "FALLBACK_ONLY"
	else
		return "FAILED_OR_EMPTY"
	end
end

function M.new(opts: {
	maxSlots: number?,
	assetService: any?,
	contentApi: any?,
	contentProvider: any?,
	textureVerifier: ((uris: { string }) -> { ok: boolean, failedUris: { string }? })?,
	displayMode: DisplayMode092?,
}?)
	local o = opts or {}
	local maxSlots = math.clamp(o.maxSlots or M.MAX_CONCURRENT_EDITABLE_SLOTS, 0, M.MAX_CONCURRENT_EDITABLE_SLOTS)

	local self: any = {
		maxSlots = maxSlots,
		injectedAssetService = o.assetService,
		injectedContentApi = o.contentApi,
		injectedContentProvider = o.contentProvider,
		textureVerifier = o.textureVerifier,
		displayMode = (o.displayMode or "AUTO_BEST") :: DisplayMode092,
		visibleSource = "FAILED_OR_EMPTY" :: VisibleSource092,
		activeMap = nil :: string?,
		loadGeneration = 0,
		liveEditableMeshes = {} :: { any },
		liveParts = {} :: { Instance },
		livePartMeta = {} :: { [any]: { chunkId: string, mapId: string, source: "cloud" | "preview", pbrVerified: boolean, districts: { string } } },
		configuredMapChunks = 0,
		mountedChunkCount = 0,
		districtStates = {} :: { [string]: DistrictRecord091 },
		loadedDistricts = {} :: { string },
		failedDistricts = {} :: { [string]: string },
		failedAssetIds = {} :: { FailedAssetRecord092 },
		counts = { realMesh = 0, pbrReady = 0, preview = 0, fallback = 0, cliSimulation = 0, error = 0, total = 0 },
		verdicts = { runnable = false, hasFullMesh = false, hasFullPreview = false, hasFullPbr = false },
		stageCounts = { RUNTIME_MESHPART = 0, LOCAL_EDITABLEMESH_PREVIEW = 0, FALLBACK = 0, CLI_SIMULATION = 0, FAILED = 0 },
		assignedAssetIds = 0,
		loadedAssetIds = 0,
		assignedPbrTextures = 0,
		verifiedPbrTextures = 0,
		actualPartsLoaded = 0,
		expectedPartsTotal = 0,
		loadDurationMs = 0,
		estimatedMeshMemKB = 0,
		switchCount = 0,
		totalCreates = 0,
		totalDestroys = 0,
		tempMeshesCleanedOnError = 0,
		staleLoadsCancelled = 0,
		_lastIsCli = false,
		_lastMountArgs = nil :: { mapId: string, parent: Instance, chunks: { ChunkDescriptor }, mountOpts: any? }?,
	}

	local function resolveAssetService(s: any): (any?, boolean, boolean)
		local svc = s.injectedAssetService
		if svc == nil then
			local okSvc, found = pcall(function() return game:GetService("AssetService") end)
			if okSvc and found ~= nil then svc = found end
		end
		if svc == nil then return nil, false, false end
		return svc, type((svc :: any).CreateEditableMesh) == "function", type((svc :: any).CreateMeshPartAsync) == "function"
	end

	local function resolveContentProvider(s: any): any?
		if s.injectedContentProvider ~= nil then return s.injectedContentProvider end
		local okCp, cp = pcall(function() return game:GetService("ContentProvider") end)
		return if okCp then cp else nil
	end

	local function resolveContentApi(s: any): any
		if s.injectedContentApi ~= nil then return s.injectedContentApi end
		return Content
	end

	local function applyPartVisibility(s: any)
		local hide = (s.displayMode == "PREVIEW_HIDDEN" or s.displayMode == "FALLBACK_ONLY")
		for _, p in ipairs(s.liveParts) do
			pcall(function()
				if p:IsA("BasePart") then
					(p :: any).Transparency = if hide then 1 else 0
				end
			end)
		end
		s.visibleSource = computeVisibleSource(s.displayMode, s.counts, s._lastIsCli)
	end

	-- Item 1: Genuine persistent Display Mode switch (persists across map switches!)
	function self.setDisplayMode(s: any, mode: DisplayMode092, remountIfNeeded: boolean?)
		local prevMode = s.displayMode
		s.displayMode = mode
		if mode == "FALLBACK_ONLY" then
			-- Actually evict all live EditableMeshes/MeshParts so 0 preview/cloud memory is held!
			for _, p in ipairs(s.liveParts) do safeDestroy(p); s.totalDestroys += 1 end
			table.clear(s.liveParts)
			table.clear(s.livePartMeta)
			for _, em in ipairs(s.liveEditableMeshes) do safeDestroy(em) end
			table.clear(s.liveEditableMeshes)
			s.mountedChunkCount = 0
			s.estimatedMeshMemKB = 0
			for dId, rec in pairs(s.districtStates) do
				rec.state = "FALLBACK_PROCEDURAL"
				rec.reason = "USER_FALLBACK_ONLY_MODE"
				rec.isRealMesh = false; rec.isPreview = false; rec.hasPbr = false; rec.pbrVerified = false; rec.partCount = 0
			end
			table.clear(s.loadedDistricts)
			s.counts = computeCounts(s.districtStates)
			s.verdicts.hasFullMesh = false; s.verdicts.hasFullPreview = false; s.verdicts.hasFullPbr = false
			s.visibleSource = "FALLBACK_ONLY"
		elseif mode == "PREVIEW_HIDDEN" then
			applyPartVisibility(s)
		else
			-- AUTO_BEST or PREVIEW_VISIBLE
			if prevMode == "FALLBACK_ONLY" and remountIfNeeded ~= false and s._lastMountArgs ~= nil then
				local lm = s._lastMountArgs
				s:mountMapChunks(lm.mapId, lm.parent, lm.chunks, lm.mountOpts)
			else
				applyPartVisibility(s)
			end
		end
		return { displayMode = s.displayMode, visibleSource = s.visibleSource, liveSlots = #s.liveEditableMeshes }
	end

	local function recordDistrict(
		districtMap: { [string]: DistrictRecord091 },
		districtId: string,
		mapId: string,
		state: DistrictState091,
		reason: string,
		assetId: string?,
		chunkId: string?,
		partDelta: number,
		assignedDelta: number,
		loadedDelta: number,
		failedTexs: { string }?
	)
		local existing = districtMap[districtId]
		if existing == nil then
			local ftex = {}
			if failedTexs then for _, u in ipairs(failedTexs) do table.insert(ftex, u) end end
			districtMap[districtId] = {
				districtId = districtId,
				mapId = mapId,
				state = state,
				reason = reason,
				assetId = assetId,
				chunkId = chunkId,
				isRealMesh = (state == "RUNTIME_MESHPART_PBR" or state == "RUNTIME_MESHPART_NO_PBR"),
				isPreview = (state == "LOCAL_EDITABLEMESH_PREVIEW"),
				hasPbr = (state == "RUNTIME_MESHPART_PBR"),
				pbrVerified = (state == "RUNTIME_MESHPART_PBR"),
				partCount = partDelta,
				expectedPartCount = math.max(1, partDelta),
				assignedIdCount = assignedDelta,
				loadedIdCount = loadedDelta,
				failedTextureIds = ftex,
				missingPartIds = {},
			}
			return
		end

		existing.partCount += partDelta
		existing.assignedIdCount += assignedDelta
		existing.loadedIdCount += loadedDelta
		if failedTexs then
			for _, u in ipairs(failedTexs) do table.insert(existing.failedTextureIds, u) end
		end
		if state == "FAILED" or state == "CANCELLED_STALE_MAP" then
			existing.state = state
			existing.reason = reason
			existing.isRealMesh = false; existing.isPreview = false; existing.hasPbr = false; existing.pbrVerified = false
		elseif existing.state == "RUNTIME_MESHPART_PBR" and state == "RUNTIME_MESHPART_NO_PBR" then
			existing.state = "RUNTIME_MESHPART_NO_PBR"
			existing.reason = reason
			existing.hasPbr = false; existing.pbrVerified = false
		end
	end

	function self.unloadAll(s: any)
		s.loadGeneration += 1
		for _, p in ipairs(s.liveParts) do
			safeDestroy(p)
			s.totalDestroys += 1
		end
		table.clear(s.liveParts)
		table.clear(s.livePartMeta)
		for _, em in ipairs(s.liveEditableMeshes) do
			safeDestroy(em)
		end
		table.clear(s.liveEditableMeshes)
		s.configuredMapChunks = 0
		s.mountedChunkCount = 0
		table.clear(s.districtStates)
		table.clear(s.loadedDistricts)
		table.clear(s.failedDistricts)
		table.clear(s.failedAssetIds)
		s.counts = { realMesh = 0, pbrReady = 0, preview = 0, fallback = 0, cliSimulation = 0, error = 0, total = 0 }
		s.verdicts = { runnable = false, hasFullMesh = false, hasFullPreview = false, hasFullPbr = false }
		s.stageCounts = { RUNTIME_MESHPART = 0, LOCAL_EDITABLEMESH_PREVIEW = 0, FALLBACK = 0, CLI_SIMULATION = 0, FAILED = 0 }
		s.assignedAssetIds = 0; s.loadedAssetIds = 0
		s.assignedPbrTextures = 0; s.verifiedPbrTextures = 0
		s.actualPartsLoaded = 0; s.expectedPartsTotal = 0
		s.estimatedMeshMemKB = 0
		s.activeMap = nil
		s.visibleSource = "FAILED_OR_EMPTY"
	end

	function self.mountMapChunks(
		s: any,
		mapId: string,
		parent: Instance,
		chunks: { ChunkDescriptor },
		mountOpts: { expectedDistricts: { string }?, requiredManifest: any? }?
	): {
		ok: boolean, runnable: boolean, hasFullMesh: boolean, hasFullPreview: boolean, hasFullPbr: boolean,
		cancelled: boolean, slotsUsed: number, loadedDistricts: number, failedCount: number,
		counts: any, visibleSource: VisibleSource092, loadDurationMs: number,
		assignedAssetIds: number, loadedAssetIds: number, actualPartsLoaded: number, expectedPartsTotal: number,
		failedAssetIds: { FailedAssetRecord092 },
	}
		local tStart = os.clock()
		s:unloadAll()
		local myGen = s.loadGeneration
		s.activeMap = mapId
		s.switchCount += 1
		s._lastMountArgs = { mapId = mapId, parent = parent, chunks = chunks, mountOpts = mountOpts }

		local function isStale(): boolean
			return s.loadGeneration ~= myGen or s.activeMap ~= mapId
		end

		local assetSvc, hasEditableApi, hasMeshPartApi = resolveAssetService(s)
		local contentProv = resolveContentProvider(s)
		local contentApi = resolveContentApi(s)
		local isCliRuntime = (not hasEditableApi) and (not hasMeshPartApi)
		s._lastIsCli = isCliRuntime

		local localParts: { Instance } = {}
		local localPartMeta: { [any]: { chunkId: string, mapId: string, source: "cloud" | "preview", pbrVerified: boolean, districts: { string } } } = {}
		local localMeshes: { any } = {}
		local configuredChunksForMap = 0
		for _, ch in ipairs(chunks) do
			if ch.mapId == mapId then configuredChunksForMap += 1 end
		end
		local localDistricts: { [string]: DistrictRecord091 } = {}
		local localFailedIds: { FailedAssetRecord092 } = {}
		local seenCloudPartIds: { [string]: boolean } = {}
		local seenPreviewDistricts: { [string]: boolean } = {}
		local loadedCloudPartsByDistrict: { [string]: { [string]: boolean } } = {}
		local slotsUsed, memKB = 0, 0
		local assignedIds, loadedIds = 0, 0
		local assignedTex, verifiedTex = 0, 0
		local actualParts = 0

		local function pushFail(aid: string, did: string, pid: string, kind: "mesh" | "texture" | "district" | "part" | "duplicate", rsn: string)
			table.insert(localFailedIds, { assetId = aid, districtId = did, partId = pid, kind = kind, reason = rsn })
		end

		local function abortStale()
			for _, lp in ipairs(localParts) do safeDestroy(lp) end
			for _, lm in ipairs(localMeshes) do safeDestroy(lm) end
			table.clear(localParts); table.clear(localMeshes)
			s.staleLoadsCancelled += 1
			local dur = (os.clock() - tStart) * 1000
			return {
				ok = false, runnable = false, hasFullMesh = false, hasFullPreview = false, hasFullPbr = false,
				cancelled = true, slotsUsed = 0, loadedDistricts = 0, failedCount = 0,
				counts = { realMesh = 0, pbrReady = 0, preview = 0, fallback = 0, cliSimulation = 0, error = 0, total = 0 },
				visibleSource = "FAILED_OR_EMPTY" :: VisibleSource092, loadDurationMs = dur,
				assignedAssetIds = assignedIds, loadedAssetIds = loadedIds, actualPartsLoaded = 0, expectedPartsTotal = 0,
				failedAssetIds = localFailedIds,
			}
		end

		-- If user or BudgetGovernor forced FALLBACK_ONLY mode, skip mounting EditableMeshes/Cloud & honor persistently!
		if s.displayMode == "FALLBACK_ONLY" then
			local reqMan = mountOpts and mountOpts.requiredManifest
			if reqMan and reqMan.requiredDistrictOrder then
				for _, dId in ipairs(reqMan.requiredDistrictOrder) do
					recordDistrict(localDistricts, dId, mapId, "FALLBACK_PROCEDURAL", "USER_FALLBACK_ONLY_MODE", nil, nil, 0, 0, 0, nil)
				end
			else
				for _, ch in ipairs(chunks) do
					if ch.mapId ~= mapId then continue end
					for _, d in ipairs(ch.districts) do
						recordDistrict(localDistricts, d, mapId, "FALLBACK_PROCEDURAL", "USER_FALLBACK_ONLY_MODE", nil, ch.chunkId, 0, 0, 0, nil)
					end
				end
			end
		else
			for _, ch in ipairs(chunks) do
				if isStale() then return abortStale() end
				if ch.mapId ~= mapId then continue end

				-- PATH 1: Cloud MeshPart (when robloxAssetId is assigned)
				if ch.robloxAssetId ~= nil and ch.robloxAssetId ~= "" then
					assignedIds += 1
					-- Duplicate cloud partId guard!
					if seenCloudPartIds[ch.chunkId] then
						for _, d in ipairs(ch.districts) do
							pushFail(ch.robloxAssetId, d, ch.chunkId, "duplicate", "DUPLICATE_PART_ID")
							recordDistrict(localDistricts, d, mapId, "FAILED", "DUPLICATE_PART_ID:" .. ch.chunkId, ch.robloxAssetId, ch.chunkId, 0, 1, 0, nil)
						end
						continue
					end
					seenCloudPartIds[ch.chunkId] = true

					if not hasMeshPartApi or assetSvc == nil then
						for _, d in ipairs(ch.districts) do
							pushFail(ch.robloxAssetId, d, ch.chunkId, "mesh", "MISSING_ASSET_SERVICE_FOR_CLOUD")
							recordDistrict(localDistricts, d, mapId, "FAILED", "MISSING_ASSET_SERVICE_FOR_CLOUD", ch.robloxAssetId, ch.chunkId, 0, 1, 0, nil)
						end
						continue
					end
					if not isRealAssetUri(ch.robloxAssetId) then
						for _, d in ipairs(ch.districts) do
							pushFail(ch.robloxAssetId, d, ch.chunkId, "mesh", "INVALID_ASSET_ID_FORMAT")
							recordDistrict(localDistricts, d, mapId, "FAILED", "INVALID_ASSET_ID_FORMAT", ch.robloxAssetId, ch.chunkId, 0, 1, 0, nil)
						end
						continue
					end

					local okMp, mpOrErr = pcall(function()
						return (assetSvc :: any):CreateMeshPartAsync(contentApi.fromUri(ch.robloxAssetId))
					end)
					if isStale() then
						if okMp and mpOrErr then safeDestroy(mpOrErr) end
						return abortStale()
					end

					if okMp and mpOrErr then
						local mp: any = mpOrErr
						local okApply, applyErr = pcall(function()
							mp.Name = "MeshPart_" .. ch.chunkId
							mp.Anchored = true
							local trSpec = ch.cloudTransform
							local tr = M.computeCloudPartTransform(trSpec, mp.Size)
							mp.Size = tr.size
							mp.PivotOffset = tr.pivotOffset
							mp.CFrame = tr.cframe
							mp.CanCollide = if trSpec and trSpec.canCollide ~= nil then (trSpec.canCollide == true) else false
							if s.displayMode == "PREVIEW_HIDDEN" then mp.Transparency = 1 end

							local matRes = M.applyCloudMaterial(mp, ch.cloudMaterial, contentProv, s.textureVerifier)
							if isStale() then
								safeDestroy(mp)
								return
							end

							assignedTex += #matRes.assignedTextureUris
							if matRes.pbrVerified then verifiedTex += #matRes.assignedTextureUris end
							if #matRes.failedTextureUris > 0 then
								for _, furi in ipairs(matRes.failedTextureUris) do
									for _, d in ipairs(ch.districts) do
										pushFail(furi, d, ch.chunkId, "texture", matRes.pbrReason)
									end
								end
							end

							mp.Parent = parent
							table.insert(localParts, mp)
							localPartMeta[mp] = {
								chunkId = ch.chunkId,
								mapId = mapId,
								source = "cloud",
								pbrVerified = matRes.hasPbr == true,
								districts = table.clone(ch.districts),
							}
							loadedIds += 1
							actualParts += 1

							local st: DistrictState091 = if matRes.hasPbr then "RUNTIME_MESHPART_PBR" else "RUNTIME_MESHPART_NO_PBR"
							local rsn = if matRes.hasPbr then "CLOUD_MESHPART_PBR_VERIFIED" else matRes.pbrReason
							for _, d in ipairs(ch.districts) do
								if not loadedCloudPartsByDistrict[d] then loadedCloudPartsByDistrict[d] = {} end
								loadedCloudPartsByDistrict[d][ch.chunkId] = true
								recordDistrict(localDistricts, d, mapId, st, rsn, ch.robloxAssetId, ch.chunkId, 1, 1, 1, matRes.failedTextureUris)
							end
						end)
						if isStale() then
							safeDestroy(mp)
							return abortStale()
						end
						if not okApply then
							safeDestroy(mp)
							s.tempMeshesCleanedOnError += 1
							for _, d in ipairs(ch.districts) do
								pushFail(ch.robloxAssetId, d, ch.chunkId, "mesh", "CLOUD_TRANSFORM_ERROR:" .. tostring(applyErr))
								recordDistrict(localDistricts, d, mapId, "FAILED", "CLOUD_TRANSFORM_ERROR:" .. tostring(applyErr), ch.robloxAssetId, ch.chunkId, 0, 1, 0, nil)
							end
						end
					else
						for _, d in ipairs(ch.districts) do
							pushFail(ch.robloxAssetId, d, ch.chunkId, "mesh", "CLOUD_LOAD_FAILED:" .. tostring(mpOrErr))
							recordDistrict(localDistricts, d, mapId, "FAILED", "CLOUD_LOAD_FAILED:" .. tostring(mpOrErr), ch.robloxAssetId, ch.chunkId, 0, 1, 0, nil)
						end
					end
					continue
				end

				-- PATH 2: Local W090 EditableMesh Preview (<= maxSlots per map!)
				-- Duplicate district check across preview chunks!
				local hasDupDist = false
				for _, d in ipairs(ch.districts) do
					if seenPreviewDistricts[d] then
						hasDupDist = true
						pushFail("none", d, ch.chunkId, "duplicate", "DUPLICATE_DISTRICT_INPUT")
						recordDistrict(localDistricts, d, mapId, "FAILED", "DUPLICATE_DISTRICT_INPUT:" .. ch.chunkId, nil, ch.chunkId, 0, 0, 0, nil)
					end
				end
				if hasDupDist then continue end
				for _, d in ipairs(ch.districts) do seenPreviewDistricts[d] = true end

				if ch.w090Hex == nil or ch.w090Hex == "" then
					for _, d in ipairs(ch.districts) do
						recordDistrict(localDistricts, d, mapId, "FALLBACK_PROCEDURAL", "MISSING_CHUNK", nil, ch.chunkId, 0, 0, 0, nil)
					end
					continue
				end

				local bytes, hexErr = hexToBuffer(ch.w090Hex)
				if not bytes then
					for _, d in ipairs(ch.districts) do
						pushFail("none", d, ch.chunkId, "mesh", hexErr or "CORRUPT_HEX")
						recordDistrict(localDistricts, d, mapId, "FAILED", hexErr or "CORRUPT_HEX", nil, ch.chunkId, 0, 0, 0, nil)
					end
					continue
				end

				local hdr = M.parseW090Buffer(bytes)
				if not hdr.ok then
					for _, d in ipairs(ch.districts) do
						pushFail("none", d, ch.chunkId, "mesh", hdr.err or "CORRUPT_BINARY")
						recordDistrict(localDistricts, d, mapId, "FAILED", hdr.err or "CORRUPT_BINARY", nil, ch.chunkId, 0, 0, 0, nil)
					end
					continue
				end

				if isCliRuntime or not hasEditableApi or assetSvc == nil then
					memKB += math.floor((hdr.verts * 48 + hdr.tris * 18) / 1024)
					for _, d in ipairs(ch.districts) do
						recordDistrict(localDistricts, d, mapId, "CLI_SIMULATION_ONLY", "MISSING_ASSET_SERVICE_CLI", nil, ch.chunkId, 0, 0, 0, nil)
					end
					continue
				end

				if slotsUsed >= s.maxSlots then
					for _, d in ipairs(ch.districts) do
						pushFail("none", d, ch.chunkId, "mesh", "MESH_BUDGET_EXHAUSTED_MAX_SLOTS_" .. tostring(s.maxSlots))
						recordDistrict(localDistricts, d, mapId, "FAILED", "MESH_BUDGET_EXHAUSTED_MAX_SLOTS_" .. tostring(s.maxSlots), nil, ch.chunkId, 0, 0, 0, nil)
					end
					continue
				end

				local tmpMesh: any = nil
				local finalMesh: any = nil
				local part: any = nil
				local cancelledMidBuild = false

				local okBuild, buildErr = pcall(function()
					tmpMesh = (assetSvc :: any):CreateEditableMesh()
					if not tmpMesh then error("MESH_BUDGET_EXHAUSTED_CREATE_NIL") end

					local nV = hdr.verts
					local vs = table.create(nV)
					local cs = table.create(nV)
					local pal: { [number]: any } = {}
					local loX, loY, loZ = 1e9, 1e9, 1e9
					local hiX, hiY, hiZ = -1e9, -1e9, -1e9

					for i = 0, nV - 1 do
						local off = 36 + i * 8
						local px = hdr.minX + buffer.readu16(bytes, off) * hdr.scaleX
						local py = hdr.minY + buffer.readu16(bytes, off + 2) * hdr.scaleY
						local pz = hdr.minZ + buffer.readu16(bytes, off + 4) * hdr.scaleZ
						if px < loX then loX = px end; if py < loY then loY = py end; if pz < loZ then loZ = pz end
						if px > hiX then hiX = px end; if py > hiY then hiY = py end; if pz > hiZ then hiZ = pz end
						vs[i] = tmpMesh:AddVertex(Vector3.new(px, py, pz))
						local c = buffer.readu16(bytes, off + 6)
						local cid = pal[c]
						if not cid then
							local r = math.floor(c / 256) * 16 + 8
							local g = (math.floor(c / 16) % 16) * 16 + 8
							local b = (c % 16) * 16 + 8
							cid = tmpMesh:AddColor(Color3.fromRGB(r, g, b), 1)
							pal[c] = cid
						end
						cs[i] = cid
					end

					local triBase = 36 + nV * 8
					for t = 0, hdr.tris - 1 do
						local toff = triBase + t * 6
						local a = buffer.readu16(bytes, toff)
						local b = buffer.readu16(bytes, toff + 2)
						local c = buffer.readu16(bytes, toff + 4)
						local f = tmpMesh:AddTriangle(vs[a], vs[b], vs[c])
						tmpMesh:SetFaceColors(f, { cs[a], cs[b], cs[c] })
					end

					finalMesh = tmpMesh
					if type((assetSvc :: any).CreateEditableMeshAsync) == "function" then
						local okFix, fixed = pcall(function()
							return (assetSvc :: any):CreateEditableMeshAsync(contentApi.fromObject(tmpMesh), { FixedSize = true })
						end)
						if isStale() then
							if okFix and fixed and fixed ~= tmpMesh then safeDestroy(fixed) end
							cancelledMidBuild = true; return
						end
						if okFix and fixed then
							finalMesh = fixed
							safeDestroy(tmpMesh)
							tmpMesh = nil
						end
					end
					if isStale() then cancelledMidBuild = true; return end

					part = (assetSvc :: any):CreateMeshPartAsync(contentApi.fromObject(finalMesh), { CollisionFidelity = Enum.CollisionFidelity.Box })
					if isStale() then cancelledMidBuild = true; return end
					if not part then error("CREATE_MESHPART_FROM_EDITABLE_NIL") end

					part.Name = "W090_EditablePreview_" .. ch.chunkId
					part.Anchored = true; part.CanCollide = false; part.CanTouch = false; part.CanQuery = false
					part.DoubleSided = true; part.Color = Color3.new(1, 1, 1)
					part.Transparency = if s.displayMode == "PREVIEW_HIDDEN" then 1 else 0
					part.CFrame = CFrame.new((loX + hiX) * 0.5, (loY + hiY) * 0.5, (loZ + hiZ) * 0.5)
					part.Parent = parent
				end)

				if cancelledMidBuild or isStale() then
					safeDestroy(part)
					if finalMesh ~= nil and finalMesh ~= tmpMesh then safeDestroy(finalMesh) end
					safeDestroy(tmpMesh)
					return abortStale()
				end

				if okBuild and part ~= nil then
					table.insert(localParts, part)
					localPartMeta[part] = {
						chunkId = ch.chunkId,
						mapId = mapId,
						source = "preview",
						pbrVerified = false,
						districts = table.clone(ch.districts),
					}
					if finalMesh ~= nil then table.insert(localMeshes, finalMesh) end
					slotsUsed += 1; actualParts += 1
					memKB += math.floor((hdr.verts * 48 + hdr.tris * 18) / 1024)
					for _, d in ipairs(ch.districts) do
						recordDistrict(localDistricts, d, mapId, "LOCAL_EDITABLEMESH_PREVIEW", "LOCAL_W090_PREVIEW_NO_CLOUD_ID", nil, ch.chunkId, 1, 0, 0, nil)
					end
				else
					safeDestroy(part)
					if finalMesh ~= nil and finalMesh ~= tmpMesh then safeDestroy(finalMesh) end
					safeDestroy(tmpMesh)
					s.tempMeshesCleanedOnError += 1
					local errStr = tostring(buildErr)
					local reason = if string.find(errStr, "BUDGET", 1, true) ~= nil
						then "MESH_BUDGET_EXHAUSTED:" .. errStr
						else "EDITABLE_BUILD_FAILED:" .. errStr
					for _, d in ipairs(ch.districts) do
						pushFail("none", d, ch.chunkId, "mesh", reason)
						recordDistrict(localDistricts, d, mapId, "FAILED", reason, nil, ch.chunkId, 0, 0, 0, nil)
					end
				end
			end
		end

		if isStale() then return abortStale() end

		-- ITEM 2: Cross-check against INDEPENDENT requiredManifest (catch missing districts AND missing multi-part splits!)
		local expectedPartsTotal = actualParts
		local reqMan = mountOpts and mountOpts.requiredManifest
		if reqMan and reqMan.requiredDistrictOrder and s.displayMode ~= "FALLBACK_ONLY" then
			expectedPartsTotal = 0
			for _, reqDistId in ipairs(reqMan.requiredDistrictOrder) do
				local dReq = reqMan.districts[reqDistId]
				local rec = localDistricts[reqDistId]
				local cloudMap = loadedCloudPartsByDistrict[reqDistId]
				if rec == nil then
					-- Required district completely omitted from input (e.g. missing ny_empire_state!)
					local expCnt = if dReq then dReq.requiredCloudPartCount else 1
					expectedPartsTotal += expCnt
					pushFail("none", reqDistId, "none", "district", "MISSING_REQUIRED_DISTRICT_FROM_INPUT")
					recordDistrict(localDistricts, reqDistId, mapId, "FAILED", "MISSING_REQUIRED_DISTRICT_FROM_INPUT", nil, nil, 0, 0, 0, nil)
					localDistricts[reqDistId].expectedPartCount = expCnt
				elseif dReq and cloudMap ~= nil then
					-- District mounted in Cloud mode: verify ALL required split parts were loaded!
					local expCnt = dReq.requiredCloudPartCount
					expectedPartsTotal += expCnt
					rec.expectedPartCount = expCnt
					local missing: { string } = {}
					for _, reqPartId in ipairs(dReq.requiredCloudPartIds) do
						if not cloudMap[reqPartId] then
							table.insert(missing, reqPartId)
							pushFail("none", reqDistId, reqPartId, "part", "MISSING_REQUIRED_PART")
						end
					end
					if #missing > 0 then
						rec.missingPartIds = missing
						rec.state = "FAILED"
						rec.isRealMesh = false; rec.hasPbr = false; rec.pbrVerified = false
						rec.reason = string.format("INCOMPLETE_DISTRICT_PARTS:%d/%d_missing=%s", rec.partCount, expCnt, table.concat(missing, ","))
					end
				else
					expectedPartsTotal += 1
				end
			end
		elseif mountOpts and mountOpts.expectedDistricts and s.displayMode ~= "FALLBACK_ONLY" then
			for _, expD in ipairs(mountOpts.expectedDistricts) do
				if localDistricts[expD] == nil then
					recordDistrict(localDistricts, expD, mapId, "FALLBACK_PROCEDURAL", "MISSING_CHUNK", nil, nil, 0, 0, 0, nil)
				end
			end
		end

		-- Commit cleanly to live pipeline state
		s.configuredMapChunks = configuredChunksForMap
		s.mountedChunkCount = #localParts
		for _, lp in ipairs(localParts) do
			table.insert(s.liveParts, lp)
			if localPartMeta[lp] then s.livePartMeta[lp] = localPartMeta[lp] end
			s.totalCreates += 1
		end
		for _, lm in ipairs(localMeshes) do table.insert(s.liveEditableMeshes, lm) end
		for _, fi in ipairs(localFailedIds) do table.insert(s.failedAssetIds, fi) end
		for dId, rec in pairs(localDistricts) do
			s.districtStates[dId] = rec
			if rec.isRealMesh or rec.isPreview then
				table.insert(s.loadedDistricts, dId)
			elseif rec.state == "FAILED" or rec.state == "CANCELLED_STALE_MAP" then
				s.failedDistricts[dId] = rec.reason
			end
		end

		local counts = computeCounts(s.districtStates)
		local durMs = (os.clock() - tStart) * 1000
		s.counts = counts
		applyPartVisibility(s)
		s.assignedAssetIds = assignedIds
		s.loadedAssetIds = loadedIds
		s.assignedPbrTextures = assignedTex
		s.verifiedPbrTextures = verifiedTex
		s.actualPartsLoaded = actualParts
		s.expectedPartsTotal = expectedPartsTotal
		s.loadDurationMs = durMs
		s.estimatedMeshMemKB = memKB
		s.stageCounts.RUNTIME_MESHPART = counts.realMesh
		s.stageCounts.LOCAL_EDITABLEMESH_PREVIEW = counts.preview
		s.stageCounts.FALLBACK = counts.fallback
		s.stageCounts.CLI_SIMULATION = counts.cliSimulation
		s.stageCounts.FAILED = counts.error

		local runnable = true
		local hasFullMesh = (not isCliRuntime) and s.displayMode ~= "FALLBACK_ONLY" and s.displayMode ~= "PREVIEW_HIDDEN" and counts.total > 0 and counts.realMesh == counts.total and counts.error == 0
		local hasFullPreview = (not isCliRuntime) and s.displayMode ~= "FALLBACK_ONLY" and counts.total > 0 and (counts.realMesh + counts.preview) == counts.total and counts.error == 0
		local hasFullPbr = hasFullMesh and counts.pbrReady == counts.total and (assignedTex == 0 or verifiedTex == assignedTex)

		s.verdicts = {
			runnable = runnable,
			hasFullMesh = hasFullMesh,
			hasFullPreview = hasFullPreview,
			hasFullPbr = hasFullPbr,
		}
		s.visibleSource = computeVisibleSource(s.displayMode, counts, isCliRuntime)

		return {
			ok = runnable and counts.error == 0,
			runnable = runnable,
			hasFullMesh = hasFullMesh,
			hasFullPreview = hasFullPreview,
			hasFullPbr = hasFullPbr,
			cancelled = false,
			slotsUsed = slotsUsed,
			loadedDistricts = counts.realMesh + counts.preview,
			failedCount = counts.error,
			counts = counts,
			visibleSource = s.visibleSource,
			loadDurationMs = durMs,
			assignedAssetIds = assignedIds,
			loadedAssetIds = loadedIds,
			actualPartsLoaded = actualParts,
			expectedPartsTotal = expectedPartsTotal,
			failedAssetIds = s.failedAssetIds,
		}
	end

	-- Item 1: Strictly separates map-switch stability from Real Cloud Mesh Acceptance!
	function self.evaluateAcceptance(s: any)
		local c = s.counts
		local realMeshAccepted = s.verdicts.hasFullMesh == true
		local rejectionReason: string? = nil
		if not realMeshAccepted then
			if s.displayMode == "FALLBACK_ONLY" then
				rejectionReason = "DISPLAY_MODE_FALLBACK_ONLY"
			elseif s.displayMode == "PREVIEW_HIDDEN" then
				rejectionReason = "PREVIEW_HIDDEN_BY_USER"
			elseif c.error > 0 then
				rejectionReason = string.format("DISTRICT_ERRORS:%d/%d", c.error, c.total)
			elseif c.cliSimulation > 0 then
				rejectionReason = "CLI_SIMULATION_NOT_REAL_MESH"
			else
				rejectionReason = string.format("INSUFFICIENT_REAL_CLOUD_MESH:%d/%d_cloud_%d/%d_preview", c.realMesh, c.total, c.preview, c.total)
			end
		end
		return {
			switchRunnable = s.verdicts.runnable,
			realMeshAccepted = realMeshAccepted,
			fullPbrAccepted = s.verdicts.hasFullPbr == true,
			realMeshRejectionReason = rejectionReason,
			visibleSource = s.visibleSource,
			displayMode = s.displayMode,
		}
	end

	-- F03 (092-R1): Direct reconciliation of logical Districts vs Chunks vs physical scene MeshParts (Held vs Visible, Source & PBR)!
	function self.reconcileSceneMeshParts(s: any, sceneRoot: Instance?)
		local c = s.counts
		local cloudPbrDist = c.pbrReady or 0
		local cloudNoPbrDist = math.max(0, (c.realMesh or 0) - cloudPbrDist)

		local heldTotal = #s.liveParts
		local visibleTotal, hiddenTotal = 0, 0
		local cloudPbrHeld, cloudPbrVisible = 0, 0
		local cloudNoPbrHeld, cloudNoPbrVisible = 0, 0
		local previewHeld, previewVisible = 0, 0
		local heldSet: { [any]: boolean } = {}

		for _, lp in ipairs(s.liveParts) do
			heldSet[lp] = true
			local meta = s.livePartMeta[lp]
			local trans = 0
			local hasParent = false
			pcall(function()
				trans = tonumber((lp :: any).Transparency) or 0
				hasParent = (lp :: any).Parent ~= nil
			end)
			local isVis = hasParent and (trans < 0.99)
			if isVis then visibleTotal += 1 else hiddenTotal += 1 end

			if meta and meta.source == "cloud" then
				if meta.pbrVerified then
					cloudPbrHeld += 1
					if isVis then cloudPbrVisible += 1 end
				else
					cloudNoPbrHeld += 1
					if isVis then cloudNoPbrVisible += 1 end
				end
			else
				previewHeld += 1
				if isVis then previewVisible += 1 end
			end
		end

		local sceneTotal = heldTotal
		local sceneVisibleTotal = visibleTotal
		local sceneHiddenTotal = hiddenTotal
		local scenePipelineMatched = heldTotal
		local externalOrOrphanMeshParts = 0
		local sceneVerified = false
		local sceneMeshNames: { string } = {}

		if sceneRoot ~= nil and type((sceneRoot :: any).GetDescendants) == "function" then
			sceneVerified = true
			sceneTotal = 0
			sceneVisibleTotal = 0
			sceneHiddenTotal = 0
			scenePipelineMatched = 0
			for _, inst in ipairs((sceneRoot :: any):GetDescendants()) do
				local isMp = false
				pcall(function()
					isMp = inst.ClassName == "MeshPart" or (type(inst.IsA) == "function" and inst:IsA("MeshPart"))
				end)
				if isMp then
					sceneTotal += 1
					local tr = 0
					pcall(function() tr = tonumber((inst :: any).Transparency) or 0 end)
					if tr < 0.99 then sceneVisibleTotal += 1 else sceneHiddenTotal += 1 end
					table.insert(sceneMeshNames, tostring(inst.Name))
					if heldSet[inst] then
						scenePipelineMatched += 1
					else
						externalOrOrphanMeshParts += 1
					end
				end
			end
		end

		local synced = (not sceneVerified) or (
			scenePipelineMatched == heldTotal
			and externalOrOrphanMeshParts == 0
			and sceneVisibleTotal == visibleTotal
		)
		return {
			districts = {
				total = c.total or 0,
				cloudPbr = cloudPbrDist,
				cloudNoPbr = cloudNoPbrDist,
				preview = c.preview or 0,
				fallback = c.fallback or 0,
				cli = c.cliSimulation or 0,
				error = c.error or 0,
			},
			chunks = {
				configured = s.configuredMapChunks or 0,
				mounted = s.mountedChunkCount or heldTotal,
				editableSlotsHeld = #s.liveEditableMeshes,
				maxSlotsCap = s.maxSlots,
			},
			meshParts = {
				sceneVerified = sceneVerified,
				sceneTotal = sceneTotal,
				sceneVisibleTotal = sceneVisibleTotal,
				sceneHiddenTotal = sceneHiddenTotal,
				scenePipelineMatched = scenePipelineMatched,
				externalOrOrphanInScene = externalOrOrphanMeshParts,
				reconciled = synced,
				heldTotal = heldTotal,
				visibleTotal = visibleTotal,
				hiddenTotal = hiddenTotal,
				cloudPbrHeld = cloudPbrHeld,
				cloudPbrVisible = cloudPbrVisible,
				cloudNoPbrHeld = cloudNoPbrHeld,
				cloudNoPbrVisible = cloudNoPbrVisible,
				previewHeld = previewHeld,
				previewVisible = previewVisible,
				sceneMeshNames = sceneMeshNames,
			},
		}
	end

	function self.getTelemetry(s: any, sceneRoot: Instance?)
		local units = s:reconcileSceneMeshParts(sceneRoot)
		return {
			activeMap = s.activeMap,
			displayMode = s.displayMode,
			visibleSource = s.visibleSource,
			liveSlots = #s.liveEditableMeshes,
			maxSlotsCap = s.maxSlots,
			configuredChunks = s.configuredMapChunks,
			mountedChunks = s.mountedChunkCount,
			unitBreakdown = units,
			loadedDistricts = #s.loadedDistricts,
			failedDistricts = s.failedDistricts,
			failedAssetIds = s.failedAssetIds,
			districtStates = s.districtStates,
			counts = s.counts,
			verdicts = s.verdicts,
			acceptance = s:evaluateAcceptance(),
			runnable = s.verdicts.runnable,
			hasFullMesh = s.verdicts.hasFullMesh,
			hasFullPreview = s.verdicts.hasFullPreview,
			hasFullPbr = s.verdicts.hasFullPbr,
			runtimeMeshParts = s.counts.realMesh,
			localEditablePreviews = s.counts.preview,
			fallbacks = s.counts.fallback,
			cliSimulated = s.counts.cliSimulation,
			errors = s.counts.error,
			assignedAssetIds = s.assignedAssetIds,
			loadedAssetIds = s.loadedAssetIds,
			assignedPbrTextures = s.assignedPbrTextures,
			verifiedPbrTextures = s.verifiedPbrTextures,
			actualPartsLoaded = s.actualPartsLoaded,
			expectedPartsTotal = s.expectedPartsTotal,
			loadDurationMs = s.loadDurationMs,
			estimatedMeshMemKB = s.estimatedMeshMemKB,
			switchCount = s.switchCount,
			tempMeshesCleanedOnError = s.tempMeshesCleanedOnError,
			staleLoadsCancelled = s.staleLoadsCancelled,
		}
	end

	function self.destroy(s: any)
		s:unloadAll()
	end

	return self
end

return M
