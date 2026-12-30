--!strict
-- src/shared/WorldDirector080.luau
-- TITAN SYNC ALPHA 0.8.0 — GIAI ĐOẠN 3: Real-Time World Director
-- Pure Luau (0 luau-analyze errors; runs in luau, Lune & Roblox Studio).
-- Tracks 13 live match/world signals, orchestrates 8 clean world states (NORMAL..AFTERMATH),
-- enforces strict concurrent event budgets (NEVER fires every effect simultaneously),
-- and uses deterministic seeded scheduling for reproducible QA testing & replays.

local WorldDirector080 = {}
WorldDirector080.__index = WorldDirector080
WorldDirector080.VERSION = "0.8.0"

export type WorldState080 =
	"NORMAL"
	| "ALERT"
	| "EVACUATION"
	| "ACTIVE_COMBAT"
	| "CRITICAL"
	| "DISASTER"
	| "RECOVERY"
	| "AFTERMATH"

export type QualityTier080 = "ULTRA_LITE" | "LITE" | "BALANCED" | "CINEMA"

export type ActiveWorldEvent = {
	id: string,
	kind: string,
	cost: number,
	startedAt: number,
	duration: number,
	elapsed: number,
	phase: "TELEGRAPH" | "ACTIVE" | "RECOVERY",
}

export type DirectorSignals = {
	matchTime: number,
	bossPhase: number,           -- 0=PreBoss, 1..3=Boss Phases, 4=Defeated
	cityDamageRatio: number,     -- 0..1
	poweredZones: number,
	totalPowerZones: number,
	dangerLevel: number,         -- 0..1
	trafficStatus: "FLOWING" | "CONGESTED" | "REROUTED" | "HALTED",
	civilianStatus: "ROUTINE" | "ALERTED" | "EVACUATING" | "SHELTERED",
	damagedBuildings: number,
	roadBridgesIntact: number,
	totalRoadBridges: number,
	weatherState: string,
	seaState: string,
	rescueProgress: number,      -- 0..1
	matchEnded: boolean,
}

WorldDirector080.STATES = {
	"NORMAL", "ALERT", "EVACUATION", "ACTIVE_COMBAT", "CRITICAL", "DISASTER", "RECOVERY", "AFTERMATH",
} :: { WorldState080 }

local TIER_EVENT_BUDGET: { [QualityTier080]: { maxEvents: number, maxCost: number } } = {
	ULTRA_LITE = { maxEvents = 1, maxCost = 2 },
	LITE       = { maxEvents = 2, maxCost = 4 },
	BALANCED   = { maxEvents = 3, maxCost = 6 },
	CINEMA     = { maxEvents = 4, maxCost = 9 },
}

local function makeRng(seed: number): () -> number
	local st = math.abs(math.floor(seed)) % 2147483646 + 1
	return function(): number
		st = (st * 48271) % 2147483647
		return st / 2147483647
	end
end

local function finite(v: number?, fb: number): number
	if type(v) ~= "number" or v ~= v or math.abs(v) >= 1e12 then return fb end
	return v
end

function WorldDirector080.new(opts: { seed: number?, quality: QualityTier080?, mapName: string? }?)
	local cfg: any = opts or {}
	local seed: number = cfg.seed or 8001
	local tier: QualityTier080 = cfg.quality or "BALANCED"

	local self: any = setmetatable({}, WorldDirector080)
	self.seed = seed
	self.rng = makeRng(seed)
	self.quality = tier
	self.mapName = cfg.mapName or "Shanghai"
	self.state = "NORMAL" :: WorldState080
	self.stateTimer = 0.0
	self.simTime = 0.0
	self.cooldowns = {} :: { [string]: number }
	self.activeEvents = {} :: { ActiveWorldEvent }
	self.history = {} :: { { time: number, fromState: WorldState080, toState: WorldState080, reason: string } }
	self.eventSeq = 0

	self.signals = {
		matchTime = 0,
		bossPhase = 0,
		cityDamageRatio = 0,
		poweredZones = 6,
		totalPowerZones = 6,
		dangerLevel = 0,
		trafficStatus = "FLOWING",
		civilianStatus = "ROUTINE",
		damagedBuildings = 0,
		roadBridgesIntact = 4,
		totalRoadBridges = 4,
		weatherState = "Clear",
		seaState = "Calm",
		rescueProgress = 0,
		matchEnded = false,
	} :: DirectorSignals

	self.stats = {
		transitions = 0,
		eventsScheduled = 0,
		eventsThrottledByBudget = 0,
		eventsCompleted = 0,
	}
	return self
end

function WorldDirector080.setQuality(self: any, tier: QualityTier080)
	self.quality = tier
end

function WorldDirector080.updateSignals(self: any, patch: { [string]: any })
	if type(patch) ~= "table" then return end
	local s = self.signals
	if patch.matchTime ~= nil then s.matchTime = math.max(0, finite(patch.matchTime, s.matchTime)) end
	if patch.bossPhase ~= nil then s.bossPhase = math.clamp(math.floor(finite(patch.bossPhase, s.bossPhase)), 0, 4) end
	if patch.cityDamageRatio ~= nil then s.cityDamageRatio = math.clamp(finite(patch.cityDamageRatio, s.cityDamageRatio), 0, 1) end
	if patch.poweredZones ~= nil then s.poweredZones = math.max(0, math.floor(finite(patch.poweredZones, s.poweredZones))) end
	if patch.totalPowerZones ~= nil then s.totalPowerZones = math.max(1, math.floor(finite(patch.totalPowerZones, s.totalPowerZones))) end
	if patch.dangerLevel ~= nil then s.dangerLevel = math.clamp(finite(patch.dangerLevel, s.dangerLevel), 0, 1) end
	if patch.trafficStatus ~= nil then s.trafficStatus = patch.trafficStatus end
	if patch.civilianStatus ~= nil then s.civilianStatus = patch.civilianStatus end
	if patch.damagedBuildings ~= nil then s.damagedBuildings = math.max(0, math.floor(finite(patch.damagedBuildings, s.damagedBuildings))) end
	if patch.roadBridgesIntact ~= nil then s.roadBridgesIntact = math.max(0, math.floor(finite(patch.roadBridgesIntact, s.roadBridgesIntact))) end
	if patch.totalRoadBridges ~= nil then s.totalRoadBridges = math.max(1, math.floor(finite(patch.totalRoadBridges, s.totalRoadBridges))) end
	if patch.weatherState ~= nil then s.weatherState = tostring(patch.weatherState) end
	if patch.seaState ~= nil then s.seaState = tostring(patch.seaState) end
	if patch.rescueProgress ~= nil then s.rescueProgress = math.clamp(finite(patch.rescueProgress, s.rescueProgress), 0, 1) end
	if patch.matchEnded ~= nil then s.matchEnded = patch.matchEnded == true end
end

function WorldDirector080._transition(self: any, nextState: WorldState080, reason: string)
	if self.state == nextState then return end
	local prev = self.state
	self.state = nextState
	self.stateTimer = 0.0
	self.stats.transitions += 1
	table.insert(self.history, {
		time = self.simTime,
		fromState = prev,
		toState = nextState,
		reason = reason,
	})
end

function WorldDirector080.getCurrentEventCost(self: any): number
	local sum = 0
	for _, ev in ipairs(self.activeEvents) do
		sum += ev.cost
	end
	return sum
end

function WorldDirector080.requestEvent(self: any, kind: string, cost: number, duration: number, cooldown: number?): (boolean, string?)
	local budget = TIER_EVENT_BUDGET[self.quality] or TIER_EVENT_BUDGET.BALANCED
	local cdUntil = self.cooldowns[kind] or 0
	if self.simTime < cdUntil then
		return false, "cooldown_active"
	end
	for _, ev in ipairs(self.activeEvents) do
		if ev.kind == kind then
			return false, "already_active"
		end
	end
	local safeCost = math.max(1, math.floor(finite(cost, 2)))
	if #self.activeEvents >= budget.maxEvents or (self:getCurrentEventCost() + safeCost) > budget.maxCost then
		self.stats.eventsThrottledByBudget += 1
		return false, "budget_exceeded"
	end
	self.eventSeq += 1
	local ev: ActiveWorldEvent = {
		id = string.format("WD_%d_%03d_%s", self.seed, self.eventSeq, kind),
		kind = kind,
		cost = safeCost,
		startedAt = self.simTime,
		duration = math.max(2.0, finite(duration, 12.0)),
		elapsed = 0.0,
		phase = "TELEGRAPH",
	}
	table.insert(self.activeEvents, ev)
	self.cooldowns[kind] = self.simTime + ev.duration + math.max(2.0, finite(cooldown, 8.0))
	self.stats.eventsScheduled += 1
	return true, ev.id
end

function WorldDirector080._evaluateState(self: any)
	local s = self.signals
	local powerRatio = s.poweredZones / math.max(1, s.totalPowerZones)

	if s.matchEnded then
		if self.state == "RECOVERY" and self.stateTimer >= 4.0 then
			self:_transition("AFTERMATH", "post_match_stabilized")
		elseif self.state ~= "AFTERMATH" and self.state ~= "RECOVERY" then
			self:_transition("RECOVERY", "match_ended_begin_rescue")
		elseif self.state == "RECOVERY" and s.rescueProgress >= 0.65 then
			self:_transition("AFTERMATH", "rescue_threshold_reached")
		end
		return
	end

	-- Deterministic state progression driven by match telemetry (no chaotic ping-pong!)
	if s.cityDamageRatio >= 0.55 or powerRatio <= 0.34 or (s.bossPhase >= 3 and s.dangerLevel >= 0.85) then
		self:_transition("DISASTER", "high_city_damage_or_grid_loss")
	elseif s.bossPhase >= 2 or s.cityDamageRatio >= 0.32 or s.dangerLevel >= 0.68 then
		self:_transition("CRITICAL", "boss_escalation_or_structural_loss")
	elseif s.bossPhase >= 1 or s.dangerLevel >= 0.42 or s.damagedBuildings >= 1 then
		self:_transition("ACTIVE_COMBAT", "combat_engaged")
	elseif s.dangerLevel >= 0.24 or s.civilianStatus == "EVACUATING" then
		self:_transition("EVACUATION", "evacuation_triggered")
	elseif s.dangerLevel >= 0.10 or s.matchTime >= 8.0 then
		self:_transition("ALERT", "kaiju_signature_detected")
	else
		self:_transition("NORMAL", "baseline")
	end
end

function WorldDirector080.step(self: any, dt: number): { spawned: { string }, completed: { string } }
	local out = { spawned = {} :: { string }, completed = {} :: { string } }
	if type(dt) ~= "number" or dt ~= dt or dt <= 0 or math.abs(dt) >= 1e9 then return out end
	local safeDt = math.min(0.1, dt)
	self.simTime += safeDt
	self.stateTimer += safeDt

	-- Advance active events through TELEGRAPH (20%) -> ACTIVE (60%) -> RECOVERY (20%)
	for i = #self.activeEvents, 1, -1 do
		local ev = self.activeEvents[i]
		ev.elapsed += safeDt
		local u = ev.elapsed / ev.duration
		if u >= 1.0 then
			table.insert(out.completed, ev.kind)
			table.remove(self.activeEvents, i)
			self.stats.eventsCompleted += 1
		elseif u >= 0.80 then
			ev.phase = "RECOVERY"
		elseif u >= 0.20 then
			ev.phase = "ACTIVE"
		else
			ev.phase = "TELEGRAPH"
		end
	end

	self:_evaluateState()

	-- Seeded pacing: schedule at most ONE organic world event per tick when budget permits!
	local roll = self.rng()
	if self.state == "ALERT" and roll < 0.08 then
		local ok = self:requestEvent("PreBossDarkClouds", 1, 16, 20)
		if ok then table.insert(out.spawned, "PreBossDarkClouds") end
	elseif self.state == "EVACUATION" and roll < 0.10 then
		local ok = self:requestEvent("EmergencySirenSweep", 1, 12, 18)
		if ok then table.insert(out.spawned, "EmergencySirenSweep") end
	elseif self.state == "ACTIVE_COMBAT" and roll < 0.09 then
		local evKind = if roll < 0.045 then "Thunderstorm" else "MilitaryReconPass"
		local ok = self:requestEvent(evKind, 2, 14, 16)
		if ok then table.insert(out.spawned, evKind) end
	elseif self.state == "CRITICAL" and roll < 0.12 then
		local evKind = if roll < 0.06 then "KaijuTremor" else "DistrictUnstablePower"
		local ok = self:requestEvent(evKind, 2, 12, 15)
		if ok then table.insert(out.spawned, evKind) end
	elseif self.state == "DISASTER" and roll < 0.14 then
		local evKind = if self.mapName == "HaLong" then "GiantWaves" elseif roll < 0.07 then "WideBlackout" else "StreetFlood"
		local ok = self:requestEvent(evKind, 3, 18, 22)
		if ok then table.insert(out.spawned, evKind) end
	end

	return out
end

function WorldDirector080.exportSnapshot(self: any): { [string]: any }
	local evKinds: { string } = {}
	for _, ev in ipairs(self.activeEvents) do
		table.insert(evKinds, ev.kind .. ":" .. ev.phase)
	end
	return {
		version = WorldDirector080.VERSION,
		seed = self.seed,
		mapName = self.mapName,
		quality = self.quality,
		state = self.state,
		simTime = self.simTime,
		activeEvents = evKinds,
		activeCost = self:getCurrentEventCost(),
		transitions = self.stats.transitions,
	}
end

function WorldDirector080.reset(self: any, newSeed: number?)
	if newSeed then self.seed = newSeed end
	self.rng = makeRng(self.seed)
	self.state = "NORMAL"
	self.stateTimer = 0
	self.simTime = 0
	self.eventSeq = 0
	table.clear(self.cooldowns)
	table.clear(self.activeEvents)
	table.clear(self.history)
	for k in pairs(self.stats) do self.stats[k] = 0 end
	local s = self.signals
	s.matchTime = 0; s.bossPhase = 0; s.cityDamageRatio = 0; s.poweredZones = s.totalPowerZones
	s.dangerLevel = 0; s.trafficStatus = "FLOWING"; s.civilianStatus = "ROUTINE"
	s.damagedBuildings = 0; s.roadBridgesIntact = s.totalRoadBridges
	s.weatherState = "Clear"; s.seaState = "Calm"; s.rescueProgress = 0; s.matchEnded = false
end

return WorldDirector080
