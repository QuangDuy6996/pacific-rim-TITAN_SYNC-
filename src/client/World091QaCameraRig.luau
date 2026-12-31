--!strict
-- src/client/World091QaCameraRig.luau
-- TITAN SYNC ALPHA 0.9.1 — ITEM 3: IN-GAME QA HUD TELEMETRY & STANDARDIZED INSPECTION CAMERAS
-- Provides:
--   * Landmark Focus Cameras directly targeting ny_empire_state, ny_blvd, sh_crosswalk_signals,
--     hk_kowloon, and hl_island_foot!
--   * Sidewalk-Level Grounding Camera (eye Y=2.1u) per map to expose any floating building base!
--   * Locked Over-Shoulder Before/After Camera at IDENTICAL immutable world coordinates per map!
--   * Structured QA HUD state formatter displaying Map, Build Hash, separated Verdicts
--     (Runnable / FullMesh / FullPreview / FullPBR), 4 Asset Buckets (RealMesh / Preview / Fallback / Error),
--     per-district single-state audit lines, and Frame p95 + Memory Before/After map switch!

local M = {}
M.VERSION = "0.9.1"

export type CameraShot091 = {
	id: string,
	label: string,
	mapId: string,
	category: "SidewalkGround" | "ShoulderLocked" | "LandmarkFocus" | "Aerial",
	targetLandmark: string?,
	eye: Vector3,
	target: Vector3,
	fov: number,
}

-- Dedicated landmark focus cameras (Item 3 required buttons: ny_empire_state, ny_blvd, sh_crosswalk_signals + HK/HL!)
M.LANDMARK_CAMERAS = {
	ny_empire_state = {
		id = "Focus_ny_empire_state",
		label = "Focus: ny_empire_state",
		mapId = "NewYork",
		category = "LandmarkFocus",
		targetLandmark = "ny_empire_state",
		eye = Vector3.new(125, 22.0, -130),
		target = Vector3.new(225, 54.0, -230),
		fov = 58,
	},
	ny_blvd = {
		id = "Focus_ny_blvd",
		label = "Focus: ny_blvd",
		mapId = "NewYork",
		category = "LandmarkFocus",
		targetLandmark = "ny_blvd",
		eye = Vector3.new(54, 11.5, 86),
		target = Vector3.new(122, 16.0, 148),
		fov = 60,
	},
	sh_crosswalk_signals = {
		id = "Focus_sh_crosswalk_signals",
		label = "Focus: sh_crosswalk_signals",
		mapId = "Shanghai",
		category = "LandmarkFocus",
		targetLandmark = "sh_crosswalk_signals",
		eye = Vector3.new(16, 5.2, -74),
		target = Vector3.new(38.5, 5.0, -92),
		fov = 56,
	},
	hk_kowloon = {
		id = "Focus_hk_kowloon",
		label = "Focus: Kowloon Corridor",
		mapId = "HongKong",
		category = "LandmarkFocus",
		targetLandmark = "hk_kowloon",
		eye = Vector3.new(-20, 8.5, -62),
		target = Vector3.new(6, 14.0, 8),
		fov = 60,
	},
	hl_island_foot = {
		id = "Focus_hl_island_foot",
		label = "Focus: Ha Long Foot",
		mapId = "HaLong",
		category = "LandmarkFocus",
		targetLandmark = "hl_island_foot",
		eye = Vector3.new(-18, 17.5, -8),
		target = Vector3.new(-108, 22.0, -52),
		fov = 58,
	},
} :: { [string]: CameraShot091 }

-- Standardized Per-Map Inspection Cameras (unobstructed by Titan27u proxy!):
--   1) SidewalkGround (eye Y=2.1u above sidewalk/waterline for base-contact / floating inspection!)
--   2) ShoulderLocked (IMMUTABLE over-shoulder coordinates ~34u behind/left of Titan proxy for Before/After!)
--   3) Aerial (full corridor & district overview)
M.MAP_CAMERAS = {
	NewYork = {
		SidewalkGround = {
			id = "NY_Sidewalk_Ground2u",
			label = "Sidewalk 2.1u (Base Check)",
			mapId = "NewYork",
			category = "SidewalkGround",
			targetLandmark = "ny_times_square",
			eye = Vector3.new(-28, 2.1, -2),
			target = Vector3.new(32, 7.0, -34),
			fov = 62,
		},
		ShoulderLocked = {
			id = "NY_Shoulder_BeforeAfter",
			label = "Shoulder Locked (Before/After)",
			mapId = "NewYork",
			category = "ShoulderLocked",
			targetLandmark = "ny_times_square",
			eye = Vector3.new(-4, 24.5, 44),
			target = Vector3.new(8, 15.5, -58),
			fov = 64,
		},
		Aerial = {
			id = "NY_Aerial_Corridor",
			label = "Aerial Overview",
			mapId = "NewYork",
			category = "Aerial",
			eye = Vector3.new(-110, 92, 128),
			target = Vector3.new(25, 20, -60),
			fov = 60,
		},
	},
	Shanghai = {
		SidewalkGround = {
			id = "SH_Sidewalk_Ground2u",
			label = "Sidewalk 2.1u (Bund Base)",
			mapId = "Shanghai",
			category = "SidewalkGround",
			targetLandmark = "sh_crosswalk_signals",
			eye = Vector3.new(-26, 2.1, -84),
			target = Vector3.new(28, 6.0, -108),
			fov = 62,
		},
		ShoulderLocked = {
			id = "SH_Shoulder_BeforeAfter",
			label = "Shoulder Locked (Before/After)",
			mapId = "Shanghai",
			category = "ShoulderLocked",
			targetLandmark = "sh_bund_waterfront",
			eye = Vector3.new(-4, 24.5, -16),
			target = Vector3.new(6, 15.0, -128),
			fov = 64,
		},
		Aerial = {
			id = "SH_Aerial_Corridor",
			label = "Aerial Overview",
			mapId = "Shanghai",
			category = "Aerial",
			eye = Vector3.new(-118, 86, -10),
			target = Vector3.new(12, 18, -112),
			fov = 60,
		},
	},
	HongKong = {
		SidewalkGround = {
			id = "HK_Sidewalk_Ground2u",
			label = "Sidewalk 2.1u (Kowloon Base)",
			mapId = "HongKong",
			category = "SidewalkGround",
			targetLandmark = "hk_kowloon",
			eye = Vector3.new(-26, 2.1, -48),
			target = Vector3.new(30, 6.5, -18),
			fov = 62,
		},
		ShoulderLocked = {
			id = "HK_Shoulder_BeforeAfter",
			label = "Shoulder Locked (Before/After)",
			mapId = "HongKong",
			category = "ShoulderLocked",
			targetLandmark = "hk_kowloon",
			eye = Vector3.new(-4, 24.0, -82),
			target = Vector3.new(10, 15.5, 16),
			fov = 64,
		},
		Aerial = {
			id = "HK_Aerial_Corridor",
			label = "Aerial Overview",
			mapId = "HongKong",
			category = "Aerial",
			eye = Vector3.new(-95, 58, -168),
			target = Vector3.new(0, 26, 20),
			fov = 60,
		},
	},
	HaLong = {
		SidewalkGround = {
			id = "HL_Waterline_FootCheck",
			label = "Waterline +2.1u (Karst Foot)",
			mapId = "HaLong",
			category = "SidewalkGround",
			targetLandmark = "hl_island_foot",
			eye = Vector3.new(-8, 15.1, 4), -- unobstructed view across floating pier to real CC0 sculpted karst foot!
			target = Vector3.new(-98, 22.0, -50),
			fov = 62,
		},
		ShoulderLocked = {
			id = "HL_Shoulder_BeforeAfter",
			label = "Shoulder Locked (Before/After)",
			mapId = "HaLong",
			category = "ShoulderLocked",
			targetLandmark = "hl_island_foot",
			eye = Vector3.new(4, 35.5, 44),
			target = Vector3.new(-22, 24.0, -48),
			fov = 64,
		},
		Aerial = {
			id = "HL_Aerial_Corridor",
			label = "Aerial Overview",
			mapId = "HaLong",
			category = "Aerial",
			eye = Vector3.new(-120, 74, 85),
			target = Vector3.new(-24, 18, -36),
			fov = 60,
		},
	},
}

-- Locked reference Titan 27u anchor per map (positioned cleanly in lower-left foreground of ShoulderLocked, 0% center-ray occlusion!)
M.SHOULDER_MECH_ANCHOR = {
	NewYork  = Vector3.new(-14, 13.5, 18),
	Shanghai = Vector3.new(-14, 13.5, -42),
	HongKong = Vector3.new(-14, 13.5, -56),
	HaLong   = Vector3.new(-12, 22.0, 18), -- standing in ~30% wading depth!
}

function M.getCameraForMap(mapId: string, mode: "SidewalkGround" | "ShoulderLocked" | "Aerial"): CameraShot091
	local m = M.MAP_CAMERAS[mapId] or M.MAP_CAMERAS.NewYork
	return m[mode] or m.ShoulderLocked
end

function M.getLandmarkCamera(landmarkKey: string): CameraShot091?
	return M.LANDMARK_CAMERAS[landmarkKey]
end

-- Formats full QA HUD status snapshot cleanly (used by Studio Play HUD & automated HUD tests!)
function M.formatHudSnapshot(args: {
	mapId: string,
	buildHash: string,
	preset: string,
	profile: string,
	camLabel: string,
	telemetry: any,
	p50Ms: number?,
	p95Ms: number?,
	frameStats: any?,
	memBeforeMB: number,
	memAfterMB: number,
	modeTag: string?, -- "QA_DEMO" | "INTEGRATED_GAMEPLAY" | "CLI_SIMULATION"
	envTier: number?,
}): {
	headerLine: string,
	verdictLine: string,
	assetCountLine: string,
	perfMemLine: string,
	districtLines: { string },
}
	local t = args.telemetry or {}
	local c = t.counts or { realMesh = 0, pbrReady = 0, preview = 0, fallback = 0, cliSimulation = 0, error = 0, total = 0 }
	local v = t.verdicts or { runnable = false, hasFullMesh = false, hasFullPreview = false, hasFullPbr = false }
	local acc = t.acceptance or { switchRunnable = v.runnable, realMeshAccepted = v.hasFullMesh, realMeshRejectionReason = nil }
	local ub = t.unitBreakdown
	local modeTag = args.modeTag or "QA_DEMO"
	local visSrc = tostring(t.visibleSource or "UNKNOWN")
	local dispMode = tostring(t.displayMode or "AUTO_BEST")
	local tierStr = if args.envTier ~= nil then ("T" .. tostring(args.envTier)) else "T3"

	local headerLine = string.format(
		"TITAN SYNC 0.9.2-R2.1 [%s] | Map=%s | Build=%s | %s / %s | View=%s (%s) | Cam=%s",
		modeTag, args.mapId, args.buildHash, args.preset, args.profile, visSrc, dispMode, args.camLabel
	)
	local verdictLine = string.format(
		"VERDICTS: Runnable=%s | FullMesh=%s | FullPreview=%s | FullPBR=%s | RealMeshAccept=%s | Slots=%d/%d (%s)",
		if v.runnable then "YES" else "NO",
		if v.hasFullMesh then "YES" else "NO",
		if v.hasFullPreview then "YES" else "NO",
		if v.hasFullPbr then "YES" else "NO",
		if acc.realMeshAccepted then "PASS" else ("NO:" .. tostring(acc.realMeshRejectionReason or "INCOMPLETE")),
		t.liveSlots or 0, t.maxSlotsCap or 2, tierStr
	)

	local mpLine = ""
	if ub and ub.meshParts and ub.chunks then
		local mp = ub.meshParts
		local chk = ub.chunks
		mpLine = string.format(
			" || CHUNKS=%d/%d || MESHPARTS(Scene=%d Held=%d Vis=%d Hid=%d | CloudPBR=%d/%d NoPBR=%d/%d Prev=%d/%d)",
			chk.mounted or 0, chk.configured or 0,
			mp.sceneTotal or 0, mp.heldTotal or 0, mp.visibleTotal or 0, mp.hiddenTotal or 0,
			mp.cloudPbrVisible or 0, mp.cloudPbrHeld or 0,
			mp.cloudNoPbrVisible or 0, mp.cloudNoPbrHeld or 0,
			mp.previewVisible or 0, mp.previewHeld or 0
		)
	end

	local assetCountLine = string.format(
		"DISTRICTS(%d): RealMesh=%d (PBR=%d) | Preview=%d | Fallback=%d | CLI=%d | Errors=%d | IDs=%d/%d (%.1fms)%s",
		c.total or 0, c.realMesh or 0, c.pbrReady or 0, c.preview or 0, c.fallback or 0, c.cliSimulation or 0, c.error or 0,
		t.loadedAssetIds or 0, t.assignedAssetIds or 0, t.loadDurationMs or 0, mpLine
	)
	local deltaMem = (args.memAfterMB or 0) - (args.memBeforeMB or 0)
	local fs = args.frameStats
	local perfMemLine: string
	if fs then
		local isInsufficient = (fs.sampleStatus == "INSUFFICIENT_SAMPLES")
			or (fs.insufficientSamples == true)
			or ((fs.sampleCount or 0) < 2)
			or (fs.frameP50Ms == nil)
			or (fs.frameP95Ms == nil)
		if isInsufficient then
			perfMemLine = string.format(
				"PERF: FrameDt(N=%d dur=%.2fs drop=%d status=INSUFFICIENT_SAMPLES) p50=N/A p95=N/A max=%.2fms | Callback p50=N/A p95=N/A max=%.2fms | Mem=%.1f->%.1fMB (Delta=%+.1fMB) | MeshEst=%dKB",
				fs.sampleCount or 0, fs.durationSec or 0, fs.droppedTransitionFrames or 0,
				fs.frameMaxMs or 0, fs.callbackMaxMs or 0,
				args.memBeforeMB or 0, args.memAfterMB or 0, deltaMem, t.estimatedMeshMemKB or 0
			)
		else
			perfMemLine = string.format(
				"PERF: FrameDt(N=%d dur=%.2fs drop=%d) p50=%.2fms p95=%.2fms max=%.2fms | Callback p50=%.2fms p95=%.2fms max=%.2fms | Mem=%.1f->%.1fMB (Delta=%+.1fMB) | MeshEst=%dKB",
				fs.sampleCount or 0, fs.durationSec or 0, fs.droppedTransitionFrames or 0,
				fs.frameP50Ms, fs.frameP95Ms, fs.frameMaxMs or 0,
				fs.callbackP50Ms or 0, fs.callbackP95Ms or 0, fs.callbackMaxMs or 0,
				args.memBeforeMB or 0, args.memAfterMB or 0, deltaMem, t.estimatedMeshMemKB or 0
			)
		end
	elseif args.p50Ms == nil or args.p95Ms == nil then
		perfMemLine = string.format(
			"PERF: status=INSUFFICIENT_SAMPLES p50=N/A p95=N/A | MemBefore=%.1fMB MemAfter=%.1fMB (Delta=%+.1fMB) | MeshEst=%dKB",
			args.memBeforeMB or 0, args.memAfterMB or 0, deltaMem, t.estimatedMeshMemKB or 0
		)
	else
		perfMemLine = string.format(
			"PERF: p50=%.2fms p95=%.2fms | MemBefore=%.1fMB MemAfter=%.1fMB (Delta=%+.1fMB) | MeshEst=%dKB",
			args.p50Ms, args.p95Ms, args.memBeforeMB or 0, args.memAfterMB or 0, deltaMem, t.estimatedMeshMemKB or 0
		)
	end

	local keys = {}
	if t.districtStates then
		for k in pairs(t.districtStates) do table.insert(keys, k) end
		table.sort(keys)
	end
	local districtLines = {}
	for _, k in ipairs(keys) do
		local rec = t.districtStates[k]
		table.insert(districtLines, string.format(
			"%s -> %s | parts=%d/%d | reason=%s | id=%s",
			rec.districtId, rec.state, rec.partCount or 0, rec.expectedPartCount or 1, rec.reason, tostring(rec.assetId or "none")
		))
	end

	return {
		headerLine = headerLine,
		verdictLine = verdictLine,
		assetCountLine = assetCountLine,
		perfMemLine = perfMemLine,
		districtLines = districtLines,
	}
end

return M
