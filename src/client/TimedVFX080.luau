--!strict
-- TITAN SYNC ALPHA 0.8.0 — M15 TIMED ENVIRONMENTAL VFX & MULTI-STAGE COLLAPSE TIMELINE
-- Supports ALL 17 VFX categories + exact 8-stage collapse choreography:
--   0.00s GlassShake -> 0.20s FacadePeel -> 0.55s ColumnFail -> 1.10s FloorCollapse
--   -> 1.80s DustSpread -> 3.00s SecondaryDebris -> 6.00s DustClear -> 15.00s PersistentRubble
-- Strict pool cap prevents particle/memory runaway on Intel UHD & Mobile.

local M = {}

export type VFXKind =
	"ConcreteDust"
	| "BlackSmoke"
	| "WhiteSmoke"
	| "Steam"
	| "ElectricSparks"
	| "Glass"
	| "Metal"
	| "Shockwave"
	| "BoundedFire"
	| "Oil"
	| "Water"
	| "Rain"
	| "Lightning"
	| "Mist"
	| "Ash"
	| "Sand"
	| "TireSkids"

M.ALL_VFX_KINDS = {
	"ConcreteDust", "BlackSmoke", "WhiteSmoke", "Steam", "ElectricSparks",
	"Glass", "Metal", "Shockwave", "BoundedFire", "Oil", "Water", "Rain",
	"Lightning", "Mist", "Ash", "Sand", "TireSkids",
} :: { VFXKind }

export type CollapseStage = {
	timeSec: number,
	stage: string,
	vfx: VFXKind,
	scaleMul: number,
}

-- Exact M15 timed collapse choreography (0.0s -> 15.0s)
M.COLLAPSE_TIMELINE = {
	{ timeSec = 0.00, stage = "GlassShake", vfx = "Glass", scaleMul = 0.55 },
	{ timeSec = 0.20, stage = "FacadePeel", vfx = "Glass", scaleMul = 0.85 },
	{ timeSec = 0.55, stage = "ColumnFail", vfx = "ConcreteDust", scaleMul = 1.00 },
	{ timeSec = 1.10, stage = "FloorCollapse", vfx = "Shockwave", scaleMul = 1.20 },
	{ timeSec = 1.80, stage = "DustSpread", vfx = "ConcreteDust", scaleMul = 1.45 },
	{ timeSec = 3.00, stage = "SecondaryDebris", vfx = "WhiteSmoke", scaleMul = 0.90 },
	{ timeSec = 6.00, stage = "DustClear", vfx = "Mist", scaleMul = 0.45 },
	{ timeSec = 15.00, stage = "PersistentRubble", vfx = "Ash", scaleMul = 0.30 },
} :: { CollapseStage }

export type ActiveEmitter = {
	id: number,
	kind: VFXKind,
	position: Vector3,
	scale: number,
	opacity: number,
	age: number,
	lifetime: number,
}

export type ActiveTimeline = {
	id: number,
	buildingId: string,
	position: Vector3,
	eventScale: number,
	elapsed: number,
	nextStageIdx: number,
	triggeredStages: { string },
	completed: boolean,
}

function M.new(poolCap: number?)
	local nextId = 0
	local self: any = {
		poolCap = poolCap or 96,
		activeEmitters = {} :: { ActiveEmitter },
		activeTimelines = {} :: { ActiveTimeline },
		totalSpawned = 0,
		totalEvicted = 0,
	}

	function self.setPoolCap(s: any, cap: number)
		s.poolCap = math.max(12, cap)
		while #s.activeEmitters > s.poolCap do
			table.remove(s.activeEmitters, 1)
			s.totalEvicted += 1
		end
	end

	function self.spawn(s: any, kind: VFXKind, position: Vector3, scale: number?, lifetime: number?): ActiveEmitter
		nextId += 1
		local sc = math.clamp(scale or 1.0, 0.2, 4.5)
		local life = math.clamp(lifetime or 2.8, 0.25, 18.0)
		local em: ActiveEmitter = {
			id = nextId,
			kind = kind,
			position = position,
			scale = sc,
			opacity = math.min(0.48, 0.22 + sc * 0.08), -- never blinds player combat view
			age = 0,
			lifetime = life,
		}
		if #s.activeEmitters >= s.poolCap then
			table.remove(s.activeEmitters, 1)
			s.totalEvicted += 1
		end
		table.insert(s.activeEmitters, em)
		s.totalSpawned += 1
		return em
	end

	function self.startCollapseTimeline(s: any, buildingId: string, position: Vector3, eventScale: number?): ActiveTimeline
		nextId += 1
		local tl: ActiveTimeline = {
			id = nextId,
			buildingId = buildingId,
			position = position,
			eventScale = math.clamp(eventScale or 1.0, 0.4, 3.0),
			elapsed = 0,
			nextStageIdx = 1,
			triggeredStages = {},
			completed = false,
		}
		-- Fire 0.0s GlassShake immediately
		local st0 = M.COLLAPSE_TIMELINE[1]
		s:spawn(st0.vfx, position, tl.eventScale * st0.scaleMul, 2.2)
		table.insert(tl.triggeredStages, st0.stage)
		tl.nextStageIdx = 2

		table.insert(s.activeTimelines, tl)
		if #s.activeTimelines > 20 then
			table.remove(s.activeTimelines, 1)
		end
		return tl
	end

	function self.step(s: any, dt: number)
		local stepDt = math.clamp(dt, 0, 0.5)
		-- Step collapse timelines
		for i = #s.activeTimelines, 1, -1 do
			local tl = s.activeTimelines[i]
			tl.elapsed += stepDt
			while tl.nextStageIdx <= #M.COLLAPSE_TIMELINE do
				local st = M.COLLAPSE_TIMELINE[tl.nextStageIdx]
				if tl.elapsed >= st.timeSec then
					s:spawn(st.vfx, tl.position, tl.eventScale * st.scaleMul, if st.stage == "PersistentRubble" then 10.0 else 3.2)
					table.insert(tl.triggeredStages, st.stage)
					tl.nextStageIdx += 1
				else
					break
				end
			end
			if tl.nextStageIdx > #M.COLLAPSE_TIMELINE then
				tl.completed = true
			end
		end

		-- Step pooled emitters
		for i = #s.activeEmitters, 1, -1 do
			local em = s.activeEmitters[i]
			em.age += stepDt
			if em.age >= em.lifetime then
				table.remove(s.activeEmitters, i)
			end
		end
	end

	function self.getMetrics(s: any)
		return {
			activeEmitters = #s.activeEmitters,
			activeTimelines = #s.activeTimelines,
			poolCap = s.poolCap,
			totalSpawned = s.totalSpawned,
			totalEvicted = s.totalEvicted,
		}
	end

	function self.reset(s: any)
		table.clear(s.activeEmitters)
		table.clear(s.activeTimelines)
		s.totalSpawned = 0
		s.totalEvicted = 0
	end

	function self.destroy(s: any)
		s:reset()
	end

	return self
end

return M
