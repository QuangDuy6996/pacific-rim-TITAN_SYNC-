--!strict
-- src/client/Aftermath080.luau
-- TITAN SYNC ALPHA 0.8.0 — GIAI ĐOẠN 18: Post-Battle World Aftermath & Proposal Telemetry
-- Preserves battle scars (damaged buildings, wrecked cars, rubble, temporary flood),
-- tapers smoke smoothly, dispatches arriving rescue choppers/firetrucks/emergency lights,
-- restores partial power, and produces a READ-ONLY proposal report for Codex (ZERO DataStore writes!).

local Aftermath080 = {}
Aftermath080.__index = Aftermath080
Aftermath080.VERSION = "0.8.0"

export type AftermathReportProposal = {
	version: string,
	mapName: string,
	damagedBuildings: number,
	collapsedBuildings: number,
	protectedZones: number,
	civiliansEvacuated: number,
	civiliansTotal: number,
	damagedVehicles: number,
	sideMissionsCompleted: number,
	totalAffectedAreaSqU: number,
	smokeIntensityRemaining: number,
	powerZonesRestoring: number,
	rescueUnitsOnScene: number,
	proposalOnlyNoDataStoreWrite: boolean,
}

local function finite(v: number?, fb: number): number
	if type(v) ~= "number" or v ~= v or math.abs(v) >= 1e12 then return fb end
	return v
end

function Aftermath080.new(mapName: string?)
	local self: any = setmetatable({}, Aftermath080)
	self.mapName = mapName or "Shanghai"
	self.active = false
	self.elapsed = 0.0
	self.smokeIntensity = 1.0
	self.emergencyLightsOn = false
	self.rescueChoppersOverhead = 0
	self.firetrucksOnScene = 0
	self.snapshot = {
		damagedBuildings = 0,
		collapsedBuildings = 0,
		protectedZones = 0,
		civiliansEvacuated = 0,
		civiliansTotal = 0,
		damagedVehicles = 0,
		sideMissionsCompleted = 0,
		totalAffectedAreaSqU = 0,
		powerZonesRestoring = 0,
	}
	return self
end

function Aftermath080.enterAftermath(self: any, battleSummary: { [string]: any }, powerGrid: any?, urbanFlood: any?, rescueSystem: any?)
	self.active = true
	self.elapsed = 0.0
	self.smokeIntensity = 1.0
	self.emergencyLightsOn = true
	self.rescueChoppersOverhead = 2
	self.firetrucksOnScene = 3

	local s = self.snapshot
	s.damagedBuildings = math.max(0, math.floor(finite(battleSummary.damagedBuildings, 0)))
	s.collapsedBuildings = math.max(0, math.floor(finite(battleSummary.collapsedBuildings, 0)))
	s.protectedZones = math.max(0, math.floor(finite(battleSummary.protectedZones, 0)))
	s.civiliansEvacuated = math.max(0, math.floor(finite(battleSummary.civiliansEvacuated, 0)))
	s.civiliansTotal = math.max(s.civiliansEvacuated, math.floor(finite(battleSummary.civiliansTotal, 0)))
	s.damagedVehicles = math.max(0, math.floor(finite(battleSummary.damagedVehicles, 0)))
	s.sideMissionsCompleted = math.max(0, math.floor(finite(battleSummary.sideMissionsCompleted, 0)))
	s.totalAffectedAreaSqU = math.max(0, finite(battleSummary.totalAffectedAreaSqU, s.damagedBuildings * 1450 + s.damagedVehicles * 85))

	-- Begin partial power restoration & keep flood draining smoothly
	local restoring = 0
	if powerGrid and powerGrid.zoneOrder then
		for idx, zid in ipairs(powerGrid.zoneOrder) do
			if idx <= 3 and powerGrid:beginRestore(zid) then
				restoring += 1
			end
		end
	end
	s.powerZonesRestoring = restoring
	if urbanFlood then urbanFlood:beginDraining() end
	if rescueSystem then rescueSystem:issueEvacuationAlert(true) end
end

function Aftermath080.step(self: any, dt: number)
	if not self.active or type(dt) ~= "number" or dt ~= dt or dt <= 0 or math.abs(dt) >= 1e9 then return end
	local safeDt = math.min(0.1, dt)
	self.elapsed += safeDt
	-- Smoke tapers gently down to lingering 0.18 haze (battle scars remain visible!)
	self.smokeIntensity = math.max(0.18, 1.0 - self.elapsed * 0.035)
end

function Aftermath080.buildProposalReport(self: any): AftermathReportProposal
	local s = self.snapshot
	return {
		version = Aftermath080.VERSION,
		mapName = self.mapName,
		damagedBuildings = s.damagedBuildings,
		collapsedBuildings = s.collapsedBuildings,
		protectedZones = s.protectedZones,
		civiliansEvacuated = s.civiliansEvacuated,
		civiliansTotal = s.civiliansTotal,
		damagedVehicles = s.damagedVehicles,
		sideMissionsCompleted = s.sideMissionsCompleted,
		totalAffectedAreaSqU = s.totalAffectedAreaSqU,
		smokeIntensityRemaining = self.smokeIntensity,
		powerZonesRestoring = s.powerZonesRestoring,
		rescueUnitsOnScene = self.rescueChoppersOverhead + self.firetrucksOnScene,
		proposalOnlyNoDataStoreWrite = true,
	}
end

function Aftermath080.reset(self: any)
	self.active = false; self.elapsed = 0; self.smokeIntensity = 1.0
	self.emergencyLightsOn = false; self.rescueChoppersOverhead = 0; self.firetrucksOnScene = 0
	for k in pairs(self.snapshot) do self.snapshot[k] = 0 end
end

return Aftermath080
