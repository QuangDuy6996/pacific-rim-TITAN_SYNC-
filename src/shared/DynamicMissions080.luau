--!strict
-- src/shared/DynamicMissions080.luau
-- TITAN SYNC ALPHA 0.8.0 — GIAI ĐOẠN 17: Independent Environmental Dynamic Missions Framework (20 Missions, VI + EN)
-- Pure Luau (0 luau-analyze errors).
-- NEVER mutates real player currency or server rewards! Outputs read-only `proposedRewardCR` for Codex integration.

local DynamicMissions080 = {}
DynamicMissions080.__index = DynamicMissions080
DynamicMissions080.VERSION = "0.8.0"

export type MissionState080 = "LOCKED" | "AVAILABLE" | "ACTIVE" | "SUCCEEDED" | "FAILED"

export type MissionSpec080 = {
	id: string,
	titleVi: string,
	titleEn: string,
	spawnCondition: string,
	posX: number, posY: number, posZ: number,
	radius: number,
	timeLimitSec: number,
	successRule: string,
	failRule: string,
	proposedRewardCR: number, -- PROPOSAL ONLY! Never directly awards currency!
	markerColorHex: string,
}

export type MissionRuntime080 = {
	spec: MissionSpec080,
	state: MissionState080,
	elapsed: number,
	progress: number,         -- 0..1
	integrity: number,        -- 0..1 (for protect missions)
}

DynamicMissions080.CATALOG = {
	{ id = "M01_ProtectConvoy",       titleVi = "Bảo vệ đoàn xe sơ tán",            titleEn = "Protect Evacuation Convoy",         spawnCondition = "EVACUATION",    posX =    0, posY = 2, posZ =   90, radius = 32, timeLimitSec = 65, successRule = "convoy_reaches_exit",       failRule = "convoy_destroyed",       proposedRewardCR = 45, markerColorHex = "#2ce6ff" },
	{ id = "M02_ProtectHospital",     titleVi = "Bảo vệ bệnh viện",                 titleEn = "Protect Field Hospital",            spawnCondition = "ACTIVE_COMBAT", posX =  116, posY = 4, posZ =   86, radius = 36, timeLimitSec = 70, successRule = "hospital_integrity>=0.6",   failRule = "hospital_collapsed",     proposedRewardCR = 55, markerColorHex = "#ff4d6a" },
	{ id = "M03_ProtectBridge",       titleVi = "Bảo vệ cầu",                       titleEn = "Defend Arterial Bridge",            spawnCondition = "ACTIVE_COMBAT", posX =    0, posY = 39,posZ =  -14, radius = 40, timeLimitSec = 60, successRule = "bridge_intact",             failRule = "bridge_severed",         proposedRewardCR = 50, markerColorHex = "#ffb447" },
	{ id = "M04_HoldRetreatLane",     titleVi = "Giữ đường rút lui",                titleEn = "Hold Evacuation Corridor",          spawnCondition = "CRITICAL",      posX =  -96, posY = 2, posZ =   12, radius = 34, timeLimitSec = 55, successRule = "lane_clear_55s",            failRule = "lane_blocked",           proposedRewardCR = 45, markerColorHex = "#42ff9a" },
	{ id = "M05_SaveCruiseShip",      titleVi = "Cứu tàu du lịch",                  titleEn = "Save Ha Long Cruise Ship",          spawnCondition = "HALONG_WAVE",   posX =   28, posY = 2, posZ =  -10, radius = 42, timeLimitSec = 60, successRule = "cruise_escapes_channel",    failRule = "cruise_capsized",        proposedRewardCR = 60, markerColorHex = "#2ce6ff" },
	{ id = "M06_ProtectHarbor",       titleVi = "Bảo vệ bến cảng",                  titleEn = "Protect Harbor Pier",               spawnCondition = "ACTIVE_COMBAT", posX =    0, posY = 2, posZ = -138, radius = 45, timeLimitSec = 75, successRule = "pier_integrity>=0.5",       failRule = "pier_breached",          proposedRewardCR = 50, markerColorHex = "#ffb447" },
	{ id = "M07_ProtectShelter",      titleVi = "Bảo vệ khu trú ẩn",                titleEn = "Protect Underground Shelter",       spawnCondition = "EVACUATION",    posX =  -98, posY = 2, posZ =  -92, radius = 34, timeLimitSec = 65, successRule = "shelter_safe",              failRule = "shelter_caved_in",       proposedRewardCR = 55, markerColorHex = "#42ff9a" },
	{ id = "M08_PreventFloodZone",    titleVi = "Ngăn khu vực bị ngập",             titleEn = "Protect Floodgate Pump",            spawnCondition = "STREET_FLOOD",  posX =  -40, posY = 2, posZ = -102, radius = 28, timeLimitSec = 50, successRule = "pump_intact_draining",      failRule = "pump_destroyed",         proposedRewardCR = 50, markerColorHex = "#38b6ff" },
	{ id = "M09_AssistPowerRestore",  titleVi = "Hỗ trợ khôi phục điện",            titleEn = "Protect Substation Restoration",    spawnCondition = "WIDE_BLACKOUT", posX =   96, posY = 3, posZ =  -44, radius = 30, timeLimitSec = 45, successRule = "substation_online",         failRule = "substation_destroyed",   proposedRewardCR = 55, markerColorHex = "#ffd644" },
	{ id = "M10_ProtectRescueTeam",   titleVi = "Bảo vệ đội cứu hộ",                titleEn = "Protect Rescue Squad",              spawnCondition = "CRITICAL",      posX =  106, posY = 2, posZ =  108, radius = 30, timeLimitSec = 55, successRule = "rescue_team_completes",     failRule = "rescue_forced_retreat",  proposedRewardCR = 45, markerColorHex = "#ff7844" },
	{ id = "M11_EscortAmbulance",     titleVi = "Dẫn đường cho xe cứu thương",      titleEn = "Clear Path for Ambulance",          spawnCondition = "EVACUATION",    posX =   58, posY = 2, posZ =   64, radius = 28, timeLimitSec = 45, successRule = "ambulance_reaches_hospital",failRule = "ambulance_trapped",      proposedRewardCR = 40, markerColorHex = "#ff4d6a" },
	{ id = "M12_KeepBossFromHomes",   titleVi = "Giữ Boss tránh xa khu dân cư",     titleEn = "Keep Boss Out of Residential Zone", spawnCondition = "BOSS_PHASE_1",  posX = -132, posY = 4, posZ =   26, radius = 48, timeLimitSec = 60, successRule = "boss_stays_outside_zone",   failRule = "residential_3_blocks_hit",proposedRewardCR = 65, markerColorHex = "#ff3d55" },
	{ id = "M13_EscortRescueBoat",    titleVi = "Hộ tống tàu cứu hộ",               titleEn = "Escort Maritime Rescue Vessel",     spawnCondition = "HALONG_STORM",  posX =  -24, posY = 2, posZ = -128, radius = 38, timeLimitSec = 60, successRule = "boat_reaches_cove",         failRule = "boat_sunk",              proposedRewardCR = 55, markerColorHex = "#2ce6ff" },
	{ id = "M14_ProtectStation",      titleVi = "Bảo vệ nhà ga",                    titleEn = "Defend Transit Rail Station",       spawnCondition = "ACTIVE_COMBAT", posX =  -38, posY = 4, posZ =   42, radius = 36, timeLimitSec = 65, successRule = "station_standing",          failRule = "station_collapsed",      proposedRewardCR = 50, markerColorHex = "#78aaff" },
	{ id = "M15_ProtectCommandPost",  titleVi = "Bảo vệ trung tâm chỉ huy",         titleEn = "Defend Mobile Command Post",        spawnCondition = "CRITICAL",      posX = -112, posY = 3, posZ =  114, radius = 34, timeLimitSec = 60, successRule = "command_post_online",       failRule = "command_post_lost",      proposedRewardCR = 55, markerColorHex = "#ffb447" },
	{ id = "M16_RescueTrappedGroup",  titleVi = "Giải cứu nhóm dân bị mắc kẹt",     titleEn = "Clear Rubble for Trapped Group",    spawnCondition = "BUILDING_HIT",  posX =  -58, posY = 2, posZ =   28, radius = 26, timeLimitSec = 50, successRule = "escape_path_cleared",       failRule = "timeout_trapped",        proposedRewardCR = 50, markerColorHex = "#42ff9a" },
	{ id = "M17_LureFightOutOfCrowd", titleVi = "Di chuyển trận đấu khỏi khu đông người", titleEn = "Draw Combat Away From Crowd", spawnCondition = "EVACUATION",    posX =    0, posY = 2, posZ =  -60, radius = 44, timeLimitSec = 40, successRule = "boss_lured_north_zone",     failRule = "crowd_panicked_timeout", proposedRewardCR = 45, markerColorHex = "#2ce6ff" },
	{ id = "M18_ProtectLandmark",     titleVi = "Bảo vệ công trình quan trọng",     titleEn = "Protect City Landmark",             spawnCondition = "BOSS_PHASE_2",  posX =   58, posY = 8, posZ =  -82, radius = 42, timeLimitSec = 70, successRule = "landmark_not_collapsed",    failRule = "landmark_collapsed",     proposedRewardCR = 65, markerColorHex = "#ffd644" },
	{ id = "M19_SurviveTyphoon",      titleVi = "Sinh tồn trong bão",               titleEn = "Hold the Line Through Typhoon",     spawnCondition = "TYPHOON",       posX =    0, posY = 4, posZ =    0, radius = 60, timeLimitSec = 55, successRule = "survive_typhoon_peak",      failRule = "district_overrun",       proposedRewardCR = 60, markerColorHex = "#62b5ff" },
	{ id = "M20_DefendInBlackout",    titleVi = "Phòng thủ trong điều kiện mất điện",titleEn = "Defend District During Blackout",  spawnCondition = "WIDE_BLACKOUT", posX =    0, posY = 4, posZ =   24, radius = 50, timeLimitSec = 50, successRule = "hold_until_emergency_grid", failRule = "grid_and_zone_lost",     proposedRewardCR = 65, markerColorHex = "#ff9933" },
} :: { MissionSpec080 }

local function finite(v: number?, fb: number): number
	if type(v) ~= "number" or v ~= v or math.abs(v) >= 1e12 then return fb end
	return v
end

function DynamicMissions080.new()
	local self: any = setmetatable({}, DynamicMissions080)
	self.missions = {} :: { [string]: MissionRuntime080 }
	self.order = {} :: { string }
	self.stats = {
		activated = 0,
		succeeded = 0,
		failed = 0,
		proposedRewardTotalCR = 0,
	}
	for _, sp in ipairs(DynamicMissions080.CATALOG) do
		self.missions[sp.id] = { spec = sp, state = "AVAILABLE", elapsed = 0, progress = 0, integrity = 1.0 }
		table.insert(self.order, sp.id)
	end
	return self
end

function DynamicMissions080.startMission(self: any, missionId: string): boolean
	local m = self.missions[missionId]
	if not m or m.state ~= "AVAILABLE" then return false end
	m.state = "ACTIVE"
	m.elapsed = 0
	m.progress = 0
	m.integrity = 1.0
	self.stats.activated += 1
	return true
end

function DynamicMissions080.applyObjectiveDamage(self: any, missionId: string, delta: number)
	local m = self.missions[missionId]
	if not m or m.state ~= "ACTIVE" then return end
	m.integrity = math.max(0, m.integrity - math.max(0, finite(delta, 0)))
	if m.integrity <= 0 then
		m.state = "FAILED"
		self.stats.failed += 1
	end
end

function DynamicMissions080.step(self: any, dt: number)
	if type(dt) ~= "number" or dt ~= dt or dt <= 0 or math.abs(dt) >= 1e9 then return end
	local safeDt = math.min(0.1, dt)
	for _, id in ipairs(self.order) do
		local m = self.missions[id]
		if m.state == "ACTIVE" then
			m.elapsed += safeDt
			m.progress = math.clamp(m.elapsed / m.spec.timeLimitSec, 0, 1)
			if m.elapsed >= m.spec.timeLimitSec then
				if m.integrity >= 0.4 then
					m.state = "SUCCEEDED"
					self.stats.succeeded += 1
					self.stats.proposedRewardTotalCR += m.spec.proposedRewardCR
				else
					m.state = "FAILED"
					self.stats.failed += 1
				end
			end
		end
	end
end

function DynamicMissions080.getRewardProposal(self: any): { completedCount: number, proposedCR: number, proposalOnly: boolean }
	return {
		completedCount = self.stats.succeeded,
		proposedCR = self.stats.proposedRewardTotalCR,
		proposalOnly = true,
	}
end

function DynamicMissions080.reset(self: any)
	for k in pairs(self.stats) do self.stats[k] = 0 end
	for _, id in ipairs(self.order) do
		local m = self.missions[id]
		m.state = "AVAILABLE"; m.elapsed = 0; m.progress = 0; m.integrity = 1.0
	end
end

return DynamicMissions080
