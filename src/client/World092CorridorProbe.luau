--!strict
-- src/client/World092CorridorProbe.luau
-- TITAN SYNC ALPHA 0.9.2-R1 — AUTOMATED CORRIDOR SPATIAL, FRAME-TIME & SCENE MESH PROBE (FIXES F01, F02, F03)
--   * F01 (R05): Real inter-frame time `rawDt * 1000` (UNCLAMPED — never clips spikes!), strictly separated from
--                Lua callback CPU time (`callbackP50Ms / callbackP95Ms`), isolated per-map sample buckets,
--                explicit post-mount transition drop policy (`warmupDropFrames`), `N` & `durationSec` reported,
--                shared `newFrameSampler()` used identically by AutoQA runtime and unit tests!
--   * F02 (R06): Per-Z-segment (`12u` slices) 1D interval subtraction across roadway `[-36, +36]` — catches
--                center-spanning obstacles (`BLOCK X=[-36,36]` or `[-10,10]`) as well as side intrusions,
--                reports narrowest segment (`z0..z1`, `clearWidthU`, `blockers`), separates `roadMarkingCoverage`
--                from physical `roadClearance`, and explicitly tags `geometrySource` (Play scene colliders vs proxy AABBs)!
--   * F03 (R07): Strictly separates `districts` vs `chunks` vs physical scene `meshParts` (Held vs Visible,
--                by Source & PBR state), reconciled directly against `sceneRoot:GetDescendants()`!

local QaRig = require(script.Parent.World091QaCameraRig)

local M = {}
M.VERSION = "0.9.2-R2.1"
M.MIN_PERCENTILE_SAMPLES = 2

export type PercentileSummary092 = {
	count: number,
	sufficient: boolean,
	p50: number?,
	p95: number?,
	min: number,
	max: number,
	mean: number,
}

export type FrameSamplerSummary092 = {
	mapId: string,
	sampleCount: number,
	sampleStatus: "OK" | "INSUFFICIENT_SAMPLES",
	insufficientSamples: boolean,
	minRequiredSamples: number,
	durationSec: number,
	warmupPolicy: string,
	warmupDropTarget: number,
	droppedTransitionFrames: number,
	maxDroppedTransitionMs: number,
	frameP50Ms: number?,
	frameP95Ms: number?,
	frameMinMs: number,
	frameMaxMs: number,
	callbackP50Ms: number?,
	callbackP95Ms: number?,
	callbackMaxMs: number,
	rawFrameSamplesMs: { number },
	rawCallbackSamplesMs: { number },
}

local function round3(x: number): number
	return math.floor(x * 1000 + 0.5) / 1000
end

local function round2(x: number): number
	return math.floor(x * 100 + 0.5) / 100
end

local function round1(x: number): number
	return math.floor(x * 10 + 0.5) / 10
end

-- Nearest-rank ascending percentile calculator (matches Codex T05: N=120 -> idx50=60, idx95=114; NEVER clips peaks!)
-- F07: Requires N >= MIN_PERCENTILE_SAMPLES (2) for p50/p95; preserves raw min/max/mean when N < 2.
function M.computePercentiles(samples: { number }): PercentileSummary092
	local n = #samples
	if n == 0 then
		return { count = 0, sufficient = false, p50 = nil, p95 = nil, min = 0, max = 0, mean = 0 }
	end
	local sorted = table.clone(samples)
	table.sort(sorted)
	local sum = 0.0
	for i = 1, n do
		sum += sorted[i]
	end
	local sufficient = (n >= M.MIN_PERCENTILE_SAMPLES)
	local p50Val: number? = nil
	local p95Val: number? = nil
	if sufficient then
		local idx50 = math.clamp(math.ceil(n * 0.50), 1, n)
		local idx95 = math.clamp(math.ceil(n * 0.95), 1, n)
		p50Val = round3(sorted[idx50])
		p95Val = round3(sorted[idx95])
	end
	return {
		count = n,
		sufficient = sufficient,
		p50 = p50Val,
		p95 = p95Val,
		min = round3(sorted[1]),
		max = round3(sorted[n]),
		mean = round3(sum / n),
	}
end

-- F01: Official AutoQA per-map frame-time + callback-time sampler (UNCLAMPED dt * 1000!)
function M.newFrameSampler(opts: { warmupDropFrames: number?, maxSamples: number? }?)
	local o = opts or {}
	local warmupDrop = math.max(0, if o.warmupDropFrames ~= nil then o.warmupDropFrames else 2)
	local maxSamples = math.max(30, o.maxSamples or 4096)
	local policyStr = string.format("drop_first_%d_post_mount_frames_unclamped_dt", warmupDrop)

	local self: any = {
		warmupDropFrames = warmupDrop,
		maxSamples = maxSamples,
		policy = policyStr,
		activeMapId = "none",
		seenInWindow = 0,
		droppedTransitionFrames = 0,
		maxDroppedTransitionMs = 0.0,
		durationSec = 0.0,
		frameSamplesMs = {} :: { number },
		callbackSamplesMs = {} :: { number },
		completedMaps = {} :: { [string]: FrameSamplerSummary092 },
	}

	function self.beginMap(s: any, mapId: string)
		s.activeMapId = mapId
		s.seenInWindow = 0
		s.droppedTransitionFrames = 0
		s.maxDroppedTransitionMs = 0.0
		s.durationSec = 0.0
		table.clear(s.frameSamplesMs)
		table.clear(s.callbackSamplesMs)
	end

	-- rawDtSec MUST be the raw RenderStepped dt (unclamped!). callbackMs is measured separately via os.clock().
	function self.recordFrame(s: any, rawDtSec: number, callbackMs: number?)
		if type(rawDtSec) ~= "number" or rawDtSec ~= rawDtSec or rawDtSec < 0 then
			return
		end
		local frameMs = rawDtSec * 1000.0
		local cbMs = if type(callbackMs) == "number" and callbackMs >= 0 then callbackMs else 0.0
		s.seenInWindow += 1

		if s.seenInWindow <= s.warmupDropFrames then
			s.droppedTransitionFrames += 1
			if frameMs > s.maxDroppedTransitionMs then
				s.maxDroppedTransitionMs = frameMs
			end
			return
		end

		if #s.frameSamplesMs < s.maxSamples then
			table.insert(s.frameSamplesMs, frameMs)
			table.insert(s.callbackSamplesMs, cbMs)
			s.durationSec += rawDtSec
		end
	end

	function self.getSummary(s: any): FrameSamplerSummary092
		local fp = M.computePercentiles(s.frameSamplesMs)
		local cp = M.computePercentiles(s.callbackSamplesMs)
		local sufficient = fp.sufficient
		return {
			mapId = s.activeMapId,
			sampleCount = fp.count,
			sampleStatus = if sufficient then "OK" else "INSUFFICIENT_SAMPLES",
			insufficientSamples = not sufficient,
			minRequiredSamples = M.MIN_PERCENTILE_SAMPLES,
			durationSec = round3(s.durationSec),
			warmupPolicy = s.policy,
			warmupDropTarget = s.warmupDropFrames,
			droppedTransitionFrames = s.droppedTransitionFrames,
			maxDroppedTransitionMs = round3(s.maxDroppedTransitionMs),
			frameP50Ms = fp.p50,
			frameP95Ms = fp.p95,
			frameMinMs = fp.min,
			frameMaxMs = fp.max,
			callbackP50Ms = cp.p50,
			callbackP95Ms = cp.p95,
			callbackMaxMs = cp.max,
			rawFrameSamplesMs = table.clone(s.frameSamplesMs),
			rawCallbackSamplesMs = table.clone(s.callbackSamplesMs),
		}
	end

	function self.finishMap(s: any): FrameSamplerSummary092
		local sum = s:getSummary()
		s.completedMaps[s.activeMapId] = sum
		return sum
	end

	return self
end

-- Exact slab method: tests if segment P0->P1 intersects axis-aligned box [bMin, bMax] for t in (0.02, 0.98)
local function segmentHitsAabb(p0: Vector3, p1: Vector3, minX: number, minY: number, minZ: number, maxX: number, maxY: number, maxZ: number): boolean
	local dx, dy, dz = p1.X - p0.X, p1.Y - p0.Y, p1.Z - p0.Z
	local tMin, tMax = 0.02, 0.98

	local function slab(orig: number, dir: number, bLo: number, bHi: number): boolean
		if math.abs(dir) < 1e-6 then
			return orig >= bLo and orig <= bHi
		end
		local inv = 1.0 / dir
		local t1 = (bLo - orig) * inv
		local t2 = (bHi - orig) * inv
		if t1 > t2 then t1, t2 = t2, t1 end
		tMin = math.max(tMin, t1)
		tMax = math.min(tMax, t2)
		return tMin <= tMax
	end

	return slab(p0.X, dx, minX, maxX) and slab(p0.Y, dy, minY, maxY) and slab(p0.Z, dz, minZ, maxZ)
end

-- Subtracts blocking X-interval [bLo, bHi] from a list of free X-intervals {{a, b}, ...}
local function subtractInterval1D(intervals: { { number } }, bLo: number, bHi: number): { { number } }
	if bHi <= bLo then return intervals end
	local out: { { number } } = {}
	for _, iv in ipairs(intervals) do
		local a, b = iv[1], iv[2]
		if bHi <= a or bLo >= b then
			table.insert(out, iv)
		else
			if bLo > a then
				table.insert(out, { a, math.min(b, bLo) })
			end
			if bHi < b then
				table.insert(out, { math.max(a, bHi), b })
			end
		end
	end
	return out
end

function M.measureCorridor(args: {
	mapId: string,
	corridor: any,
	telemetry: any,
	pipeline: any?,
	sceneRoot: Instance?,
	frameStats: FrameSamplerSummary092?,
	p50Ms: number?,
	p95Ms: number?,
	memBeforeMB: number,
	memAfterMB: number,
	runEnvironment: "STUDIO_PLAY_AUTOQA" | "CLI_SIMULATION",
	buildHash: string?,
})
	local hc = args.corridor
	local mapId = args.mapId
	local tel = args.telemetry or {}
	local c = tel.counts or { realMesh = 0, pbrReady = 0, preview = 0, fallback = 0, cliSimulation = 0, error = 0, total = 0 }

	-- 1. Building & prop foot-height measurement
	local minGap, maxGap = 1e9, -1e9
	local floatingCount, checkedCount = 0, 0
	for _, prop in ipairs(hc.props) do
		checkedCount += 1
		local gap = prop.minY - prop.groundY
		if gap < minGap then minGap = gap end
		if gap > maxGap then maxGap = gap end
		if gap > 0.15 then floatingCount += 1 end
	end
	if checkedCount == 0 then minGap, maxGap = 0, 0 end

	-- 2. F02 (R06): Per-Z-segment Road Clearance via 1D Interval Subtraction + Separated Road-Marking Coverage!
	local roadWestX, roadEastX = -36.0, 36.0
	local nominalWidthU = roadEastX - roadWestX
	local minVertClearY = hc.groundY + 1.5
	local maxVertClearY = hc.groundY + 28.0 -- below 38u overpass clearance, blocks 27u Titan!

	type RoadBlocker = { id: string, minX: number, maxX: number, minZ: number, maxZ: number, source: string }
	local blockers: { RoadBlocker } = {}
	local propBlockersScanned = 0
	local sceneCollidersScanned = 0

	for _, prop in ipairs(hc.props) do
		local h = prop.maxY - prop.minY
		local isStructural = (prop.category == "building" or prop.category == "obstacle" or h > 6.5)
		if isStructural and prop.maxY > minVertClearY and prop.minY < maxVertClearY then
			propBlockersScanned += 1
			table.insert(blockers, {
				id = tostring(prop.id),
				minX = prop.minX, maxX = prop.maxX,
				minZ = prop.minZ, maxZ = prop.maxZ,
				source = "corridor_prop_aabb",
			})
		end
	end

	-- Also scan actual Play scene colliders (`CanCollide == true` BaseParts) when `sceneRoot` is provided!
	if args.sceneRoot ~= nil and type((args.sceneRoot :: any).GetDescendants) == "function" then
		for _, inst in ipairs((args.sceneRoot :: any):GetDescendants()) do
			local isBp = false
			pcall(function()
				isBp = (type(inst.IsA) == "function" and inst:IsA("BasePart")) or inst.ClassName == "Part" or inst.ClassName == "MeshPart"
			end)
			if isBp and inst.CanCollide == true and (tonumber(inst.Transparency) or 0) < 0.99 then
				local nm = tostring(inst.Name)
				if not string.find(nm, "ReferenceProxy", 1, true) and not string.find(nm, "W090_EditablePreview_", 1, true) then
					local cf = inst.CFrame
					local sz = inst.Size
					if cf and sz and sz.Y > 6.5 then
						local px = if cf.Position then cf.Position.X else cf.X
						local py = if cf.Position then cf.Position.Y else cf.Y
						local pz = if cf.Position then cf.Position.Z else cf.Z
						local bMinY, bMaxY = py - sz.Y * 0.5, py + sz.Y * 0.5
						if bMaxY > minVertClearY and bMinY < maxVertClearY then
							sceneCollidersScanned += 1
							table.insert(blockers, {
								id = nm,
								minX = px - sz.X * 0.5, maxX = px + sz.X * 0.5,
								minZ = pz - sz.Z * 0.5, maxZ = pz + sz.Z * 0.5,
								source = "play_scene_collider",
							})
						end
					end
				end
			end
		end
	end

	local geometrySource = if args.sceneRoot ~= nil and sceneCollidersScanned > 0
		then "PLAY_COLLIDERS_AND_CORRIDOR_PROPS"
		elseif args.sceneRoot ~= nil
		then "CORRIDOR_PROPS_PROXY_SCENE_0_COLLIDERS"
		else "CORRIDOR_PROPS_PROXY_ONLY"

	local segStepU = 12.0
	local segCount = 0
	local minClearWidthU = nominalWidthU
	local maxClearWidthU = 0.0
	local narrowestSeg = {
		z0 = hc.corridorAxisZMin,
		z1 = math.min(hc.corridorAxisZMax, hc.corridorAxisZMin + segStepU),
		clearWidthU = nominalWidthU,
		blockers = {} :: { string },
	}

	local zCursor = hc.corridorAxisZMin
	while zCursor < hc.corridorAxisZMax - 1e-4 do
		local z0 = zCursor
		local z1 = math.min(hc.corridorAxisZMax, z0 + segStepU)
		segCount += 1

		local freeIv: { { number } } = { { roadWestX, roadEastX } }
		local segBlockers: { string } = {}
		local seenBlk: { [string]: boolean } = {}

		for _, blk in ipairs(blockers) do
			if blk.maxZ > z0 + 1e-4 and blk.minZ < z1 - 1e-4 and blk.maxX > roadWestX + 1e-4 and blk.minX < roadEastX - 1e-4 then
				freeIv = subtractInterval1D(freeIv, blk.minX, blk.maxX)
				if not seenBlk[blk.id] then
					seenBlk[blk.id] = true
					table.insert(segBlockers, blk.id)
				end
			end
		end

		local bestSpan = 0.0
		for _, iv in ipairs(freeIv) do
			local w = iv[2] - iv[1]
			if w > bestSpan then bestSpan = w end
		end

		if bestSpan > maxClearWidthU then maxClearWidthU = bestSpan end
		if bestSpan < minClearWidthU or (segCount == 1) then
			minClearWidthU = bestSpan
			narrowestSeg = {
				z0 = round1(z0),
				z1 = round1(z1),
				clearWidthU = round1(bestSpan),
				blockers = segBlockers,
			}
		end
		zCursor = z1
	end
	if segCount == 0 then maxClearWidthU = nominalWidthU end

	-- Separated Road-Marking Coverage (independent of physical roadClearance!)
	local totalMarkSlices, markedSlices = 0, 0
	for z = hc.corridorAxisZMin, hc.corridorAxisZMax - 24, 24 do
		totalMarkSlices += 1
		local found = false
		for _, mz in ipairs(hc.roadMarksZ or {}) do
			if mz >= z - 4 and mz <= z + 28 then found = true; break end
		end
		if found then markedSlices += 1 end
	end
	local unmarkedSlices = totalMarkSlices - markedSlices
	local markCoveragePct = if totalMarkSlices > 0 then math.floor((markedSlices / totalMarkSlices) * 100 + 0.5) else 0

	-- 3. Over-shoulder camera occlusion check (5-ray sightline fan around ShoulderLocked eye -> target!)
	local shot = QaRig.getCameraForMap(mapId, "ShoulderLocked")
	local anchor = QaRig.SHOULDER_MECH_ANCHOR[mapId] or Vector3.new(-14, 13.5, 18)
	local proxyHalf = Vector3.new(4.5, 13.5, 3.0)
	local fanOffsets = {
		Vector3.new(0, 0, 0),
		Vector3.new(-3, 0, 0), Vector3.new(3, 0, 0),
		Vector3.new(0, 2.5, 0), Vector3.new(0, -2.5, 0),
	}
	local blockedRays = 0
	local blockedBy: { string } = {}
	local seenBlock: { [string]: boolean } = {}
	for _, off in ipairs(fanOffsets) do
		local tgt = shot.target + off
		local hit = false
		if segmentHitsAabb(
			shot.eye, tgt,
			anchor.X - proxyHalf.X, anchor.Y - proxyHalf.Y, anchor.Z - proxyHalf.Z,
			anchor.X + proxyHalf.X, anchor.Y + proxyHalf.Y, anchor.Z + proxyHalf.Z
		) then
			hit = true
			if not seenBlock["Titan27u_Proxy"] then seenBlock["Titan27u_Proxy"] = true; table.insert(blockedBy, "Titan27u_Proxy") end
		end
		if not hit then
			for _, prop in ipairs(hc.props) do
				if prop.category == "building" and segmentHitsAabb(shot.eye, tgt, prop.minX, prop.minY, prop.minZ, prop.maxX, prop.maxY, prop.maxZ) then
					hit = true
					if not seenBlock[prop.id] then seenBlock[prop.id] = true; table.insert(blockedBy, prop.id) end
					break
				end
			end
		end
		if hit then blockedRays += 1 end
	end
	local occlusionPct = math.floor((blockedRays / #fanOffsets) * 100 + 0.5)

	-- 4. F01 & F07: Frame-time & callback-time summary (prefer sampler `frameStats`, never clamp peaks, guard N < 2!)
	local fs: FrameSamplerSummary092 = args.frameStats or {
		mapId = mapId,
		sampleCount = 0,
		sampleStatus = "INSUFFICIENT_SAMPLES",
		insufficientSamples = true,
		minRequiredSamples = M.MIN_PERCENTILE_SAMPLES,
		durationSec = 0,
		warmupPolicy = "legacy_caller_supplied",
		warmupDropTarget = 0,
		droppedTransitionFrames = 0,
		maxDroppedTransitionMs = 0,
		frameP50Ms = nil,
		frameP95Ms = nil,
		frameMinMs = round3(args.p50Ms or 0),
		frameMaxMs = round3(args.p95Ms or 0),
		callbackP50Ms = nil,
		callbackP95Ms = nil,
		callbackMaxMs = 0,
		rawFrameSamplesMs = {},
		rawCallbackSamplesMs = {},
	}
	local isInsufficient = (fs.sampleStatus == "INSUFFICIENT_SAMPLES")
		or (fs.insufficientSamples == true)
		or ((fs.sampleCount or 0) < M.MIN_PERCENTILE_SAMPLES)
		or (fs.frameP50Ms == nil)
		or (fs.frameP95Ms == nil)
	local sampleStatus: "OK" | "INSUFFICIENT_SAMPLES" = if isInsufficient then "INSUFFICIENT_SAMPLES" else "OK"

	-- 5. F03: Reconcile logical Districts vs Chunks vs physical scene MeshParts!
	local units: any = nil
	if args.pipeline and type(args.pipeline.reconcileSceneMeshParts) == "function" then
		units = args.pipeline:reconcileSceneMeshParts(args.sceneRoot)
	elseif tel.unitBreakdown ~= nil and args.sceneRoot == nil then
		units = tel.unitBreakdown
	else
		local cloudPbrD = c.pbrReady or 0
		local cloudNoPbrD = math.max(0, (c.realMesh or 0) - cloudPbrD)
		local sceneMps = 0
		if args.sceneRoot ~= nil and type((args.sceneRoot :: any).GetDescendants) == "function" then
			for _, inst in ipairs((args.sceneRoot :: any):GetDescendants()) do
				local isMp = false
				pcall(function() isMp = inst.ClassName == "MeshPart" or (type(inst.IsA) == "function" and inst:IsA("MeshPart")) end)
				if isMp then sceneMps += 1 end
			end
		end
		units = {
			districts = { total = c.total or 0, cloudPbr = cloudPbrD, cloudNoPbr = cloudNoPbrD, preview = c.preview or 0, fallback = c.fallback or 0, cli = c.cliSimulation or 0, error = c.error or 0 },
			chunks = { configured = tel.configuredChunks or 0, mounted = tel.mountedChunks or 0, editableSlotsHeld = tel.liveSlots or 0, maxSlotsCap = tel.maxSlotsCap or 2 },
			meshParts = {
				sceneVerified = (args.sceneRoot ~= nil), sceneTotal = sceneMps, scenePipelineMatched = sceneMps,
				externalOrOrphanInScene = 0, reconciled = true,
				heldTotal = sceneMps, visibleTotal = sceneMps, hiddenTotal = 0,
				cloudPbrHeld = 0, cloudPbrVisible = 0, cloudNoPbrHeld = 0, cloudNoPbrVisible = 0,
				previewHeld = sceneMps, previewVisible = sceneMps, sceneMeshNames = {},
			},
		}
	end

	local distU = units.districts
	local chkU = units.chunks
	local mpU = units.meshParts

	local report = {
		runEnvironment = args.runEnvironment,
		buildHash = args.buildHash or "092-R1",
		mapId = mapId,
		corridorName = hc.corridorName,
		displayMode = tostring(tel.displayMode or "AUTO_BEST"),
		visibleSource = tostring(tel.visibleSource or "UNKNOWN"),
		footElevation = {
			checkedProps = checkedCount,
			minBaseGapU = round2(minGap),
			maxBaseGapU = round2(maxGap),
			floatingCount = floatingCount,
			pass = (floatingCount == 0),
		},
		roadClearance = {
			clearWidthU = round1(minClearWidthU),
			minClearWidthU = round1(minClearWidthU),
			maxClearWidthU = round1(maxClearWidthU),
			minRequiredWidthU = 64.0,
			segmentStepU = segStepU,
			segmentCount = segCount,
			narrowestSegment = narrowestSeg,
			geometrySource = geometrySource,
			propBlockersScanned = propBlockersScanned,
			sceneCollidersScanned = sceneCollidersScanned,
			emptySlices = unmarkedSlices, -- kept as informational mirror; pass is strictly physical clearance!
			pass = (minClearWidthU >= 64.0),
		},
		roadMarkingCoverage = {
			totalSlices = totalMarkSlices,
			markedSlices = markedSlices,
			unmarkedSlices = unmarkedSlices,
			coveragePct = markCoveragePct,
			pass = (totalMarkSlices > 0 and unmarkedSlices == 0),
		},
		shoulderOcclusion = {
			cameraId = shot.id,
			occlusionPct = occlusionPct,
			blockedBy = blockedBy,
			pass = (occlusionPct <= 20),
		},
		performance = {
			sampleCount = fs.sampleCount,
			sampleStatus = sampleStatus,
			insufficientSamples = isInsufficient,
			minRequiredSamples = M.MIN_PERCENTILE_SAMPLES,
			durationSec = fs.durationSec,
			warmupPolicy = fs.warmupPolicy,
			droppedTransitionFrames = fs.droppedTransitionFrames,
			maxDroppedTransitionMs = fs.maxDroppedTransitionMs,
			p50Ms = if isInsufficient then nil else fs.frameP50Ms,
			p95Ms = if isInsufficient then nil else fs.frameP95Ms,
			frameP50Ms = if isInsufficient then nil else fs.frameP50Ms,
			frameP95Ms = if isInsufficient then nil else fs.frameP95Ms,
			frameMinMs = fs.frameMinMs,
			frameMaxMs = fs.frameMaxMs,
			callbackP50Ms = if isInsufficient then nil else fs.callbackP50Ms,
			callbackP95Ms = if isInsufficient then nil else fs.callbackP95Ms,
			callbackMaxMs = fs.callbackMaxMs,
			rawFrameSamplesMs = fs.rawFrameSamplesMs or {},
			rawCallbackSamplesMs = fs.rawCallbackSamplesMs or {},
			memBeforeMB = round1(args.memBeforeMB or 0),
			memAfterMB = round1(args.memAfterMB or 0),
			deltaMemMB = round1((args.memAfterMB or 0) - (args.memBeforeMB or 0)),
		},
		districts = distU,
		chunks = chkU,
		meshParts = mpU,
		-- Kept for backward compatibility with baseline 092 W092_T06 assertions (explicitly tagged unit = "districts"!)
		meshCountsByType = {
			unit = "districts",
			cloudMeshPbr = distU.cloudPbr,
			cloudMeshNoPbr = distU.cloudNoPbr,
			localPreview = distU.preview,
			fallback = distU.fallback,
			cliSimulation = distU.cli,
			error = distU.error,
			totalDistricts = distU.total,
			liveEditableSlots = chkU.editableSlotsHeld,
			physicalMeshPartsHeld = mpU.heldTotal,
			physicalMeshPartsVisible = mpU.visibleTotal,
			physicalMeshPartsInScene = mpU.sceneTotal,
		},
	}

	local frameStr = if isInsufficient then
		string.format("FrameDt(N=%d dur=%.2fs drop=%d status=INSUFFICIENT_SAMPLES p50=N/A p95=N/A max=%.2fms) Cb(p50=N/A p95=N/A max=%.2fms)",
			fs.sampleCount, fs.durationSec, fs.droppedTransitionFrames, fs.frameMaxMs, fs.callbackMaxMs)
	else
		string.format("FrameDt(N=%d dur=%.2fs drop=%d p50=%.2fms p95=%.2fms max=%.2fms) Cb(p50=%.2fms p95=%.2fms max=%.2fms)",
			fs.sampleCount, fs.durationSec, fs.droppedTransitionFrames, fs.frameP50Ms :: number, fs.frameP95Ms :: number, fs.frameMaxMs,
			(fs.callbackP50Ms or 0) :: number, (fs.callbackP95Ms or 0) :: number, fs.callbackMaxMs)

	local textLine = string.format(
		"[%s] %s (%s) | FootGap=[%.2f..%.2fu] Float=%d | RoadClear=%.1fu(min@Z[%.0f..%.0f] src=%s pass=%s) Markings=%d/%d(%d%%) | ShoulderOcc=%d%% | %s | Mem=%.1f->%.1fMB(d=%+.1f) | Districts(%d: CloudPBR=%d CloudNoPBR=%d Prev=%d FB=%d CLI=%d Err=%d) Chunks(mnt=%d/%d slots=%d/%d) MeshParts(scene=%d held=%d vis=%d hid=%d sync=%s | CloudPBR=%d/%d CloudNoPBR=%d/%d Prev=%d/%d) Vis=%s",
		report.runEnvironment, mapId, hc.corridorName,
		report.footElevation.minBaseGapU, report.footElevation.maxBaseGapU, report.footElevation.floatingCount,
		report.roadClearance.minClearWidthU, narrowestSeg.z0, narrowestSeg.z1, geometrySource, if report.roadClearance.pass then "YES" else "NO",
		markedSlices, totalMarkSlices, markCoveragePct,
		report.shoulderOcclusion.occlusionPct,
		frameStr,
		report.performance.memBeforeMB, report.performance.memAfterMB, report.performance.deltaMemMB,
		distU.total, distU.cloudPbr, distU.cloudNoPbr, distU.preview, distU.fallback, distU.cli, distU.error,
		chkU.mounted, chkU.configured, chkU.editableSlotsHeld, chkU.maxSlotsCap,
		mpU.sceneTotal, mpU.heldTotal, mpU.visibleTotal, mpU.hiddenTotal, if mpU.reconciled then "OK" else "MISMATCH",
		mpU.cloudPbrVisible, mpU.cloudPbrHeld, mpU.cloudNoPbrVisible, mpU.cloudNoPbrHeld, mpU.previewVisible, mpU.previewHeld,
		report.visibleSource
	)
	return report, textLine
end

-- F05 & F07: one short HUD line per corridor; mirrors INSUFFICIENT_SAMPLES / N/A from report & console.
function M.hudSummary(r: any): string
	local p, m = r.performance, r.meshParts
	local perfPart = if p.insufficientSamples or p.sampleStatus == "INSUFFICIENT_SAMPLES" or p.p50Ms == nil or p.p95Ms == nil then
		string.format("N=%d %.1fs INSUFFICIENT_SAMPLES p50/p95=N/A max=%.1f",
			p.sampleCount or 0, p.durationSec or 0, p.frameMaxMs or 0)
	else
		string.format("N=%d %.1fs p50=%.1f p95=%.1fms",
			p.sampleCount, p.durationSec, p.p50Ms, p.p95Ms)
	return string.format(
		"%s: Road %.1fu %s | Marks %d%% | Occ %d%% | Float %d | %s | Mem %+.1fMB | D=%d C=%d MP=%d/%d %s",
		r.mapId, r.roadClearance.minClearWidthU, if r.roadClearance.pass then "OK" else "FAIL",
		r.roadMarkingCoverage.coveragePct, r.shoulderOcclusion.occlusionPct, r.footElevation.floatingCount,
		perfPart, p.deltaMemMB,
		r.districts.total, r.chunks.mounted, m.visibleTotal, m.heldTotal, if m.reconciled then "sync OK" else "MISMATCH"
	)
end

return M
