--!strict
-- TITAN SYNC ALPHA 0.8.0 — M18 PERFORMANCE MANAGER (i5-12450H / INTEL UHD / MOBILE)
-- Implements:
--   * Spatial partition chunk grid (64u cells)
--   * Hysteresis LOD switching (LOD0 / LOD1 / LOD2 / Culled) to stop popping flicker
--   * Distance culling, pooled VFX/debris caps, adaptive quality tiers (Lite / Balanced / Cinema / Ultra)
--   * Table reuse & BulkMoveTo batching helper
--   * Distant update throttling, light/physics caps, frame-spread loading queue, clean map-switch GC

local M = {}

export type QualityTier = "Lite" | "Balanced" | "Cinema" | "Ultra"
export type LODState = "LOD0" | "LOD1" | "LOD2" | "Culled"

export type QualityBudget = {
	tier: QualityTier,
	lod0Dist: number,
	lod1Dist: number,
	lod2Dist: number,
	hysteresis: number,
	vfxPoolCap: number,
	debrisPoolCap: number,
	oceanPoolCap: number,
	maxDynamicLights: number,
	distantTickInterval: number,
	frameLoadBudget: number,
}

M.TIERS = {
	Lite = {
		tier = "Lite", lod0Dist = 110, lod1Dist = 260, lod2Dist = 540, hysteresis = 14,
		vfxPoolCap = 32, debrisPoolCap = 45, oceanPoolCap = 24, maxDynamicLights = 8,
		distantTickInterval = 0.25, frameLoadBudget = 6,
	},
	Balanced = {
		tier = "Balanced", lod0Dist = 165, lod1Dist = 360, lod2Dist = 760, hysteresis = 18,
		vfxPoolCap = 64, debrisPoolCap = 85, oceanPoolCap = 48, maxDynamicLights = 16,
		distantTickInterval = 0.14, frameLoadBudget = 10,
	},
	Cinema = {
		tier = "Cinema", lod0Dist = 230, lod1Dist = 480, lod2Dist = 980, hysteresis = 22,
		vfxPoolCap = 96, debrisPoolCap = 120, oceanPoolCap = 64, maxDynamicLights = 28,
		distantTickInterval = 0.08, frameLoadBudget = 14,
	},
	Ultra = {
		tier = "Ultra", lod0Dist = 290, lod1Dist = 600, lod2Dist = 1250, hysteresis = 24,
		vfxPoolCap = 128, debrisPoolCap = 160, oceanPoolCap = 84, maxDynamicLights = 40,
		distantTickInterval = 0.05, frameLoadBudget = 18,
	},
} :: { [QualityTier]: QualityBudget }

export type TrackedObject = {
	id: string,
	position: Vector3,
	chunkKey: string,
	lod: LODState,
	isHeroCloseUp: boolean,
}

local CHUNK_SIZE = 64

local function chunkKeyFor(pos: Vector3): string
	return tostring(math.floor(pos.X / CHUNK_SIZE)) .. ":" .. tostring(math.floor(pos.Z / CHUNK_SIZE))
end

function M.new(initialTier: QualityTier?)
	local startTier: QualityTier = initialTier or "Balanced"
	local self: any = {
		tier = startTier,
		budget = M.TIERS[startTier],
		objects = {} :: { [string]: TrackedObject },
		chunks = {} :: { [string]: { string } },
		loadQueue = {} :: { () -> () },
		-- Reusable scratch buffers for zero per-frame table churn in BulkMoveTo batching
		scratchParts = {} :: { BasePart },
		scratchCFrames = {} :: { CFrame },
		distantAccum = 0,
		qualitySwitches = 0,
		bulkMovesExecuted = 0,
		lastCounts = { LOD0 = 0, LOD1 = 0, LOD2 = 0, Culled = 0 },
	}

	function self.setQuality(s: any, tier: QualityTier): QualityBudget
		local b = M.TIERS[tier] or M.TIERS.Balanced
		s.tier = b.tier
		s.budget = b
		s.qualitySwitches += 1
		return b
	end

	function self.registerObject(s: any, id: string, pos: Vector3, isHeroCloseUp: boolean?)
		local ck = chunkKeyFor(pos)
		s.objects[id] = {
			id = id,
			position = pos,
			chunkKey = ck,
			lod = "LOD1",
			isHeroCloseUp = isHeroCloseUp == true,
		}
		local bucket = s.chunks[ck]
		if not bucket then
			bucket = {}
			s.chunks[ck] = bucket
		end
		table.insert(bucket, id)
	end

	function self.enqueueSpreadLoad(s: any, taskFn: () -> ())
		table.insert(s.loadQueue, taskFn)
	end

	function self.processSpreadLoad(s: any): number
		local ran = 0
		local limit = s.budget.frameLoadBudget
		while ran < limit and #s.loadQueue > 0 do
			local fn: any = table.remove(s.loadQueue, 1)
			if type(fn) == "function" then
				fn()
				ran += 1
			end
		end
		return ran
	end

	function self.updateLOD(s: any, cameraPos: Vector3, dt: number): { LOD0: number, LOD1: number, LOD2: number, Culled: number }
		local b = s.budget
		local h = b.hysteresis
		s.distantAccum += math.clamp(dt, 0, 0.25)
		local updateDistant = (s.distantAccum >= b.distantTickInterval)
		if updateDistant then
			s.distantAccum = 0
		end

		local c0, c1, c2, cc = 0, 0, 0, 0
		for _, obj in pairs(s.objects) do
			local dist = (obj.position - cameraPos).Magnitude
			-- Hero close-up detail preservation: NEVER downgrade close-up hero assets inside 90u!
			if obj.isHeroCloseUp and dist <= 90 then
				obj.lod = "LOD0"
			elseif updateDistant or dist < b.lod1Dist then
				local cur = obj.lod
				if cur == "LOD0" then
					if dist > b.lod0Dist + h then obj.lod = "LOD1" end
				elseif cur == "LOD1" then
					if dist < b.lod0Dist - h then obj.lod = "LOD0"
					elseif dist > b.lod1Dist + h then obj.lod = "LOD2" end
				elseif cur == "LOD2" then
					if dist < b.lod1Dist - h then obj.lod = "LOD1"
					elseif dist > b.lod2Dist + h then obj.lod = "Culled" end
				else -- Culled
					if dist < b.lod2Dist - h then obj.lod = "LOD2" end
				end
			end

			if obj.lod == "LOD0" then c0 += 1
			elseif obj.lod == "LOD1" then c1 += 1
			elseif obj.lod == "LOD2" then c2 += 1
			else cc += 1 end
		end

		s.lastCounts.LOD0 = c0
		s.lastCounts.LOD1 = c1
		s.lastCounts.LOD2 = c2
		s.lastCounts.Culled = cc
		return s.lastCounts
	end

	function self.batchMove(s: any, pairsList: { { part: BasePart, cf: CFrame } })
		table.clear(s.scratchParts)
		table.clear(s.scratchCFrames)
		for i, item in ipairs(pairsList) do
			s.scratchParts[i] = item.part
			s.scratchCFrames[i] = item.cf
		end
		if #s.scratchParts > 0 then
			pcall(function()
				workspace:BulkMoveTo(s.scratchParts, s.scratchCFrames, Enum.BulkMoveMode.FireCFrameChanged)
			end)
			s.bulkMovesExecuted += 1
		end
	end

	function self.cleanupForMapSwitch(s: any)
		table.clear(s.objects)
		table.clear(s.chunks)
		table.clear(s.loadQueue)
		table.clear(s.scratchParts)
		table.clear(s.scratchCFrames)
		s.lastCounts.LOD0 = 0
		s.lastCounts.LOD1 = 0
		s.lastCounts.LOD2 = 0
		s.lastCounts.Culled = 0
	end

	function self.getMetrics(s: any)
		local chunkCount = 0
		for _ in pairs(s.chunks) do chunkCount += 1 end
		return {
			tier = s.tier,
			chunks = chunkCount,
			pendingLoads = #s.loadQueue,
			qualitySwitches = s.qualitySwitches,
			bulkMovesExecuted = s.bulkMovesExecuted,
			lodCounts = s.lastCounts,
			budget = s.budget,
		}
	end

	return self
end

return M
