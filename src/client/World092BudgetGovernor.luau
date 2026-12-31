--!strict
-- src/client/World092BudgetGovernor.luau
-- TITAN SYNC ALPHA 0.9.2 — ITEM 3 (P0): SHARED MESH+IMAGE MEMORY BUDGET GOVERNOR (ACTOR-PRIORITY)
-- Strictly ENVIRONMENT-SIDE ONLY: NEVER touches MechBody.luau or MechActor.luau!
-- Gives Codex a clean callback API (`onActorMeshBudgetPressure`) to degrade environment detail FIRST
-- whenever Claude's Hero Mech or Kaiju reports a Roblox shared mesh/picture budget error:
--   Tier 3 (FULL_ENV):                up to 2 EditableMesh slots, BALANCED/CINEMA profile
--   Tier 2 (REDUCED_ENV_1SLOT):       max 1 EditableMesh slot (evicts secondary skyline chunk), BALANCED/LITE
--   Tier 1 (MINIMAL_ENV_FALLBACK):    0 EditableMesh slots (evicts ALL env EditableMeshes for actor priority!), LITE
--   Tier 0 (EMERGENCY_ACTOR_PRIORITY): 0 EditableMesh slots + minimal VFX/water ripples + LITE
-- Also enforces strictly bounded retries (`maxRetries <= 3`) with synchronous old-chunk eviction before each retry.

local M = {}
M.VERSION = "0.9.2"

export type EnvTier092 = number -- 0 | 1 | 2 | 3

export type PressureRequest092 = {
	actorId: string?,       -- e.g. "Leatherback", "Gipsy", "Otachi"
	reason: string?,        -- "mesh_budget" | "picture_budget" | "memory_pressure"
	requestedSlots: number?, -- how many mesh/image budget units actor needs freed
	forceFallback: boolean?, -- true -> immediately jump to Tier 1 (0 env slots)
}

export type PressureResponse092 = {
	degraded: boolean,
	prevTier: number,
	newTier: number,
	freedSlots: number,
	freedEstimatedMemKB: number,
	envSlotsHeld: number,
	retryRecommended: boolean,
	reason: string,
}

M.TIER_CONFIG = {
	[3] = { name = "FULL_ENV",                 maxEditableSlots = 2, profile = "BALANCED", disableWaterVfx = false },
	[2] = { name = "REDUCED_ENV_1SLOT",        maxEditableSlots = 1, profile = "LITE",     disableWaterVfx = false },
	[1] = { name = "MINIMAL_ENV_FALLBACK",     maxEditableSlots = 0, profile = "LITE",     disableWaterVfx = false },
	[0] = { name = "EMERGENCY_ACTOR_PRIORITY", maxEditableSlots = 0, profile = "LITE",     disableWaterVfx = true  },
}

M.HARD_MAX_RETRIES = 3

function M.new(deps: {
	pipeline: any,
	streamingManager: any?,
	initialTier: number?,
})
	local initTier = math.clamp(deps.initialTier or 3, 0, 3)
	local self: any = {
		pipeline = deps.pipeline,
		streamingManager = deps.streamingManager,
		tier = initTier,
		degradeCount = 0,
		recoverCount = 0,
		totalBoundedRetries = 0,
		totalFreedSlots = 0,
		lastPressureReason = "none",
		lastPressureActor = "none",
		history = {} :: { string },
	}

	local function applyTierToPipeline(s: any)
		local cfg = M.TIER_CONFIG[s.tier] or M.TIER_CONFIG[1]
		if s.pipeline then
			s.pipeline.maxSlots = cfg.maxEditableSlots
			if cfg.maxEditableSlots == 0 then
				s.pipeline:setDisplayMode("FALLBACK_ONLY")
			elseif s.pipeline.displayMode == "FALLBACK_ONLY" then
				s.pipeline:setDisplayMode("AUTO_BEST")
			end
		end
		if s.streamingManager and s.streamingManager.setProfile and s.tier <= 2 then
			pcall(function() s.streamingManager:setProfile(cfg.profile) end)
		end
	end

	-- Official Codex hook: call when MechActor/MechBody reports a mesh or picture budget failure!
	-- Immediately lowers environment quality tier, synchronously releases old EditableMesh chunks,
	-- and reports how many slots were freed so the actor can retry cleanly!
	function self.onActorMeshBudgetPressure(s: any, req: PressureRequest092?): PressureResponse092
		local r: PressureRequest092 = req or {}
		local prevTier = s.tier
		local telBefore = s.pipeline:getTelemetry()
		local slotsBefore = telBefore.liveSlots or 0
		local memBefore = telBefore.estimatedMeshMemKB or 0

		local targetTier = prevTier
		if r.forceFallback or (r.requestedSlots and r.requestedSlots >= 2) or r.reason == "picture_budget" then
			-- Immediately release ALL environment EditableMesh slots for actor priority!
			targetTier = math.min(prevTier, 1)
			if prevTier <= 1 then targetTier = 0 end
		else
			targetTier = math.max(0, prevTier - 1)
		end

		s.tier = targetTier
		s.lastPressureReason = tostring(r.reason or "mesh_budget")
		s.lastPressureActor = tostring(r.actorId or "Actor")

		local degraded = targetTier < prevTier
		if degraded then s.degradeCount += 1 end

		-- Step 1: Synchronously free ALL currently held environment EditableMesh chunks BEFORE actor retries!
		-- (At Tier 2 we still free all old chunks immediately; next env mount/retry will cap to <=1 slot.)
		if slotsBefore > 0 then
			s.pipeline:unloadAll()
		end
		applyTierToPipeline(s)

		local telAfter = s.pipeline:getTelemetry()
		local slotsAfter = telAfter.liveSlots or 0
		local freedSlots = math.max(0, slotsBefore - slotsAfter)
		local freedMem = math.max(0, memBefore - (telAfter.estimatedMeshMemKB or 0))
		s.totalFreedSlots += freedSlots

		table.insert(s.history, string.format(
			"PRESSURE(%s:%s) T%d->T%d freed=%dslots(%dKB)",
			s.lastPressureActor, s.lastPressureReason, prevTier, targetTier, freedSlots, freedMem
		))
		if #s.history > 32 then table.remove(s.history, 1) end

		return {
			degraded = degraded or (freedSlots > 0),
			prevTier = prevTier,
			newTier = targetTier,
			freedSlots = freedSlots,
			freedEstimatedMemKB = freedMem,
			envSlotsHeld = slotsAfter,
			retryRecommended = (freedSlots > 0),
			reason = string.format("ENV_DEGRADED_T%d_TO_T%d_FREED_%d_SLOTS", prevTier, targetTier, freedSlots),
		}
	end

	-- Bounded retry mount: tries to mount environment chunks; on MESH_BUDGET_EXHAUSTED, lowers tier FIRST,
	-- frees old chunks synchronously, and retries up to maxRetries (hard-capped <= 3)!
	function self.mountWithBoundedRetry(
		s: any,
		mapId: string,
		parent: Instance,
		chunks: { any },
		mountOpts: any?,
		maxRetries: number?
	): {
		result: any,
		attempts: number,
		finalTier: number,
		exhaustedRetries: boolean,
		degradedDuringMount: boolean,
	}
		local limit = math.clamp(maxRetries or 2, 0, M.HARD_MAX_RETRIES)
		local attempts = 0
		local degradedDuring = false
		local lastRes: any = nil

		applyTierToPipeline(s)

		while true do
			attempts += 1
			local cfg = M.TIER_CONFIG[s.tier] or M.TIER_CONFIG[1]
			-- Slice preview chunks to current tier's slot cap (prioritizing Chunk_A / hero corridor first!)
			local filtered = {}
			local previewKept = 0
			for _, ch in ipairs(chunks) do
				if ch.mapId ~= mapId then continue end
				local isCloud = (ch.robloxAssetId ~= nil and ch.robloxAssetId ~= "")
				if isCloud then
					table.insert(filtered, ch)
				elseif previewKept < cfg.maxEditableSlots then
					previewKept += 1
					table.insert(filtered, ch)
				end
			end

			lastRes = s.pipeline:mountMapChunks(mapId, parent, filtered, mountOpts)

			-- Check if any district failed specifically due to mesh budget exhaustion
			local hadBudgetError = false
			local tel = s.pipeline:getTelemetry()
			for _, rec in pairs(tel.districtStates or {}) do
				if rec.state == "FAILED" and string.find(tostring(rec.reason), "BUDGET", 1, true) ~= nil then
					hadBudgetError = true
					break
				end
			end

			if not hadBudgetError then
				return {
					result = lastRes,
					attempts = attempts,
					finalTier = s.tier,
					exhaustedRetries = false,
					degradedDuringMount = degradedDuring,
				}
			end

			-- Budget error encountered: free old chunks synchronously BEFORE retry or exit!
			s.pipeline:unloadAll()
			if attempts > limit or s.tier <= 1 then
				-- Settled safely into Tier 1 FALLBACK_ONLY (0 env slots held, 0 leaks!)
				if s.tier > 1 then
					s.tier = 1
					s.degradeCount += 1
					degradedDuring = true
				end
				applyTierToPipeline(s)
				lastRes = s.pipeline:mountMapChunks(mapId, parent, {}, mountOpts)
				return {
					result = lastRes,
					attempts = attempts,
					finalTier = s.tier,
					exhaustedRetries = true,
					degradedDuringMount = degradedDuring,
				}
			end

			-- Step down tier & retry (strictly bounded!)
			s.tier = math.max(1, s.tier - 1)
			s.degradeCount += 1
			s.totalBoundedRetries += 1
			degradedDuring = true
			applyTierToPipeline(s)
		end
	end

	function self.recoverTier(s: any, targetTier: number?)
		local goal = math.clamp(targetTier or 3, 0, 3)
		if goal > s.tier then
			s.tier = goal
			s.recoverCount += 1
			applyTierToPipeline(s)
		end
	end

	function self.getHeldResources(s: any)
		local tel = s.pipeline:getTelemetry()
		local cfg = M.TIER_CONFIG[s.tier] or M.TIER_CONFIG[1]
		return {
			activeMap = tel.activeMap,
			activeTier = s.tier,
			tierName = cfg.name,
			tierMaxSlots = cfg.maxEditableSlots,
			envEditableSlotsHeld = tel.liveSlots,
			envLivePartsHeld = #s.pipeline.liveParts,
			envEstimatedMemKB = tel.estimatedMeshMemKB,
			degradeCount = s.degradeCount,
			recoverCount = s.recoverCount,
			totalBoundedRetries = s.totalBoundedRetries,
			totalFreedSlots = s.totalFreedSlots,
			lastPressureActor = s.lastPressureActor,
			lastPressureReason = s.lastPressureReason,
		}
	end

	return self
end

return M
