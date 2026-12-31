--!strict
-- TITAN SYNC ALPHA 0.8.0 — Z3 CITY ZIPS 15-PACK MANIFEST, GEOGRAPHIC LAYOUT & ROBLOX UPLOAD ID REGISTRY
-- Encodes exact processing, single-base non-overlap rules, Pilot #1 (Times Square) & Pilot #2 (Central Shanghai Apartments),
-- LOD0/1/2/COL streaming paths, 6 matched Blender<->Studio QA cameras per city, and Cloud Upload ID slots!

local M = {}

export type PackUsage = "ACTIVE_PILOT" | "ACTIVE_DISTRICT" | "ACTIVE_PROP" | "CROPPED_ROAD_ONLY" | "EXCLUDED_NO_OVERLAP"

export type CityPackEntry = {
	slug: string,
	zipName: string,
	city: "NewYork" | "Shanghai",
	usage: PackUsage,
	role: string,
	worldPos: Vector3,
	rotYDeg: number,
	approxSize: Vector3,
	destructible: boolean,
	materialClass: string,
	propKind: string?,
	lod0File: string?,
	lod1File: string?,
	lod2File: string?,
	colFile: string?,
	robloxMeshId: string, -- "PENDING_STUDIO_UPLOAD" until authorized upload!
	robloxTextureId: string,
	licenseStatus: string,
}

M.PACKS = {
	-- ===================== NEW YORK (8 PACKS; SINGLE BASE = ny_city_base) =====================
	{
		slug = "ny_times_square", zipName = "times-square-new-york-city-ny-usa.zip", city = "NewYork",
		usage = "ACTIVE_PILOT", role = "Hero Pilot #1 — Times Square intersection, neon signage & combat plaza",
		worldPos = Vector3.new(0, 0, -235), rotYDeg = 0, approxSize = Vector3.new(227, 156, 378),
		destructible = true, materialClass = "Glass", propKind = nil,
		lod0File = "art/city_zips080/exports/newyork/ny_times_square/ny_times_square_LOD0.glb",
		lod1File = "art/city_zips080/exports/newyork/ny_times_square/ny_times_square_LOD1.glb",
		lod2File = "art/city_zips080/exports/newyork/ny_times_square/ny_times_square_LOD2.glb",
		colFile = "art/city_zips080/exports/newyork/ny_times_square/ny_times_square_COL.glb",
		robloxMeshId = "PENDING_STUDIO_UPLOAD", robloxTextureId = "PENDING_STUDIO_UPLOAD",
		licenseStatus = "UNKNOWN_INTERNAL_QA_ONLY",
	},
	{
		slug = "ny_city_base", zipName = "new-york-city.zip", city = "NewYork",
		usage = "ACTIVE_DISTRICT", role = "Single Unified New York City Base (79 modular meshes, 71 packed textures)",
		worldPos = Vector3.new(-230, 0, 40), rotYDeg = 0, approxSize = Vector3.new(326, 148, 258),
		destructible = true, materialClass = "Concrete", propKind = nil,
		lod0File = "art/city_zips080/exports/newyork/ny_city_base/ny_city_base_LOD0.glb",
		lod1File = "art/city_zips080/exports/newyork/ny_city_base/ny_city_base_LOD1.glb",
		lod2File = "art/city_zips080/exports/newyork/ny_city_base/ny_city_base_LOD2.glb",
		colFile = "art/city_zips080/exports/newyork/ny_city_base/ny_city_base_COL.glb",
		robloxMeshId = "PENDING_STUDIO_UPLOAD", robloxTextureId = "PENDING_STUDIO_UPLOAD",
		licenseStatus = "UNKNOWN_INTERNAL_QA_ONLY",
	},
	{
		slug = "ny_backstreet", zipName = "new-york-backstreet.zip", city = "NewYork",
		usage = "ACTIVE_DISTRICT", role = "Close-up Manhattan brick alley & fire escapes (25/25 textures relinked)",
		worldPos = Vector3.new(-62, 0, -18), rotYDeg = 90, approxSize = Vector3.new(52, 34, 38),
		destructible = true, materialClass = "Brick", propKind = nil,
		lod0File = "art/city_zips080/exports/newyork/ny_backstreet/ny_backstreet_LOD0.glb",
		lod1File = "art/city_zips080/exports/newyork/ny_backstreet/ny_backstreet_LOD1.glb",
		lod2File = "art/city_zips080/exports/newyork/ny_backstreet/ny_backstreet_LOD2.glb",
		colFile = "art/city_zips080/exports/newyork/ny_backstreet/ny_backstreet_COL.glb",
		robloxMeshId = "PENDING_STUDIO_UPLOAD", robloxTextureId = "PENDING_STUDIO_UPLOAD",
		licenseStatus = "UNKNOWN_INTERNAL_QA_ONLY",
	},
	{
		slug = "ny_buildings", zipName = "new-york-buildings.zip", city = "NewYork",
		usage = "ACTIVE_DISTRICT", role = "19 Modular Iconic NY Buildings (Chrysler, Flatiron, Midtown blocks)",
		worldPos = Vector3.new(165, 0, 30), rotYDeg = 90, approxSize = Vector3.new(224, 115, 478),
		destructible = true, materialClass = "Office", propKind = nil,
		lod0File = "art/city_zips080/exports/newyork/ny_buildings/ny_buildings_LOD0.glb",
		lod1File = "art/city_zips080/exports/newyork/ny_buildings/ny_buildings_LOD1.glb",
		lod2File = "art/city_zips080/exports/newyork/ny_buildings/ny_buildings_LOD2.glb",
		colFile = "art/city_zips080/exports/newyork/ny_buildings/ny_buildings_COL.glb",
		robloxMeshId = "PENDING_STUDIO_UPLOAD", robloxTextureId = "PENDING_STUDIO_UPLOAD",
		licenseStatus = "UNKNOWN_INTERNAL_QA_ONLY",
	},
	{
		slug = "ny_manhattan_bridge", zipName = "manhattan-bridge-brooklyn-new-york-ny-usa.zip", city = "NewYork",
		usage = "ACTIVE_DISTRICT", role = "Manhattan Bridge East River span & waterfront",
		worldPos = Vector3.new(260, 0, 210), rotYDeg = 15, approxSize = Vector3.new(425, 68, 153),
		destructible = true, materialClass = "Steel", propKind = "BridgeSpan",
		lod0File = "art/city_zips080/exports/newyork/ny_manhattan_bridge/ny_manhattan_bridge_LOD0.glb",
		lod1File = "art/city_zips080/exports/newyork/ny_manhattan_bridge/ny_manhattan_bridge_LOD1.glb",
		lod2File = "art/city_zips080/exports/newyork/ny_manhattan_bridge/ny_manhattan_bridge_LOD2.glb",
		colFile = "art/city_zips080/exports/newyork/ny_manhattan_bridge/ny_manhattan_bridge_COL.glb",
		robloxMeshId = "PENDING_STUDIO_UPLOAD", robloxTextureId = "PENDING_STUDIO_UPLOAD",
		licenseStatus = "UNKNOWN_INTERNAL_QA_ONLY",
	},
	{
		slug = "ny_blvd", zipName = "new-york-blvd.zip", city = "NewYork",
		usage = "ACTIVE_DISTRICT", role = "Manhattan Boulevard corridor (2 UDIM tiles preserved)",
		worldPos = Vector3.new(65, 0, 95), rotYDeg = 0, approxSize = Vector3.new(118, 48, 196),
		destructible = true, materialClass = "Concrete", propKind = nil,
		lod0File = "art/city_zips080/exports/newyork/ny_blvd/ny_blvd_LOD0.glb",
		lod1File = "art/city_zips080/exports/newyork/ny_blvd/ny_blvd_LOD1.glb",
		lod2File = "art/city_zips080/exports/newyork/ny_blvd/ny_blvd_LOD2.glb",
		colFile = "art/city_zips080/exports/newyork/ny_blvd/ny_blvd_COL.glb",
		robloxMeshId = "PENDING_STUDIO_UPLOAD", robloxTextureId = "PENDING_STUDIO_UPLOAD",
		licenseStatus = "UNKNOWN_INTERNAL_QA_ONLY",
	},
	{
		slug = "ny_empire_state", zipName = "empire-state-building-new-york-city-ny-usa.zip", city = "NewYork",
		usage = "ACTIVE_DISTRICT", role = "Empire State skyline landmark (batmanCharMAIN removed)",
		worldPos = Vector3.new(185, 0, -210), rotYDeg = 0, approxSize = Vector3.new(233, 220, 203),
		destructible = false, materialClass = "Stone", propKind = nil,
		lod0File = "art/city_zips080/exports/newyork/ny_empire_state/ny_empire_state_LOD0.glb",
		lod1File = "art/city_zips080/exports/newyork/ny_empire_state/ny_empire_state_LOD1.glb",
		lod2File = "art/city_zips080/exports/newyork/ny_empire_state/ny_empire_state_LOD2.glb",
		colFile = "art/city_zips080/exports/newyork/ny_empire_state/ny_empire_state_COL.glb",
		robloxMeshId = "PENDING_STUDIO_UPLOAD", robloxTextureId = "PENDING_STUDIO_UPLOAD",
		licenseStatus = "UNKNOWN_INTERNAL_QA_ONLY",
	},
	{
		slug = "ny_manhattan_base", zipName = "new-york-city-manhattan.zip", city = "NewYork",
		usage = "EXCLUDED_NO_OVERLAP", role = "Excluded — untextured OBJ missing MTL; replaced by single ny_city_base",
		worldPos = Vector3.zero, rotYDeg = 0, approxSize = Vector3.zero,
		destructible = false, materialClass = "Concrete", propKind = nil,
		lod0File = nil, lod1File = nil, lod2File = nil, colFile = nil,
		robloxMeshId = "EXCLUDED", robloxTextureId = "EXCLUDED",
		licenseStatus = "UNKNOWN_INTERNAL_QA_ONLY",
	},

	-- ===================== SHANGHAI (7 PACKS; SINGLE BASE = sh_sandboxie) =====================
	{
		slug = "sh_apartments", zipName = "apartment-buildings-in-central-shanghai.zip", city = "Shanghai",
		usage = "ACTIVE_PILOT", role = "Hero Pilot #2 — Central Shanghai Apartments (OBJ+MTL+PNG upright)",
		worldPos = Vector3.new(0, 0, -105), rotYDeg = 0, approxSize = Vector3.new(124, 88, 160),
		destructible = true, materialClass = "Concrete", propKind = nil,
		lod0File = "art/city_zips080/exports/shanghai/sh_apartments/sh_apartments_LOD0.glb",
		lod1File = "art/city_zips080/exports/shanghai/sh_apartments/sh_apartments_LOD1.glb",
		lod2File = "art/city_zips080/exports/shanghai/sh_apartments/sh_apartments_LOD2.glb",
		colFile = "art/city_zips080/exports/shanghai/sh_apartments/sh_apartments_COL.glb",
		robloxMeshId = "PENDING_STUDIO_UPLOAD", robloxTextureId = "PENDING_STUDIO_UPLOAD",
		licenseStatus = "UNKNOWN_INTERNAL_QA_ONLY",
	},
	{
		slug = "sh_holy_trinity", zipName = "holy-trinity-church-shanghai.zip", city = "Shanghai",
		usage = "ACTIVE_DISTRICT", role = "Holy Trinity Cathedral Shanghai (verified single u1_v1 UV linked)",
		worldPos = Vector3.new(-95, 0, -28), rotYDeg = 0, approxSize = Vector3.new(88, 44, 68),
		destructible = true, materialClass = "Brick", propKind = nil,
		lod0File = "art/city_zips080/exports/shanghai/sh_holy_trinity/sh_holy_trinity_LOD0.glb",
		lod1File = "art/city_zips080/exports/shanghai/sh_holy_trinity/sh_holy_trinity_LOD1.glb",
		lod2File = "art/city_zips080/exports/shanghai/sh_holy_trinity/sh_holy_trinity_LOD2.glb",
		colFile = "art/city_zips080/exports/shanghai/sh_holy_trinity/sh_holy_trinity_COL.glb",
		robloxMeshId = "PENDING_STUDIO_UPLOAD", robloxTextureId = "PENDING_STUDIO_UPLOAD",
		licenseStatus = "UNKNOWN_INTERNAL_QA_ONLY",
	},
	{
		slug = "sh_decimated", zipName = "shanghai-decimated.zip", city = "Shanghai",
		usage = "ACTIVE_DISTRICT", role = "Shanghai Yu Garden Classical District (Shanghai.glb 60/60 packed tex; .blend rejected)",
		worldPos = Vector3.new(-130, 0, 110), rotYDeg = 15, approxSize = Vector3.new(94, 58, 120),
		destructible = true, materialClass = "Stone", propKind = nil,
		lod0File = "art/city_zips080/exports/shanghai/sh_decimated/sh_decimated_LOD0.glb",
		lod1File = "art/city_zips080/exports/shanghai/sh_decimated/sh_decimated_LOD1.glb",
		lod2File = "art/city_zips080/exports/shanghai/sh_decimated/sh_decimated_LOD2.glb",
		colFile = "art/city_zips080/exports/shanghai/sh_decimated/sh_decimated_COL.glb",
		robloxMeshId = "PENDING_STUDIO_UPLOAD", robloxTextureId = "PENDING_STUDIO_UPLOAD",
		licenseStatus = "UNKNOWN_INTERNAL_QA_ONLY",
	},
	{
		slug = "sh_sandboxie", zipName = "city-shanghai-sandboxie.zip", city = "Shanghai",
		usage = "ACTIVE_DISTRICT", role = "Single Unified Shanghai Skyline & Huangpu River (real Lujiazui landmarks + PBR)",
		worldPos = Vector3.new(290, 0, -180), rotYDeg = -25, approxSize = Vector3.new(1160, 210, 1200),
		destructible = false, materialClass = "Glass", propKind = nil,
		lod0File = "art/city_zips080/exports/shanghai/sh_sandboxie/sh_sandboxie_LOD0.glb",
		lod1File = "art/city_zips080/exports/shanghai/sh_sandboxie/sh_sandboxie_LOD1.glb",
		lod2File = "art/city_zips080/exports/shanghai/sh_sandboxie/sh_sandboxie_LOD2.glb",
		colFile = "art/city_zips080/exports/shanghai/sh_sandboxie/sh_sandboxie_COL.glb",
		robloxMeshId = "PENDING_STUDIO_UPLOAD", robloxTextureId = "PENDING_STUDIO_UPLOAD",
		licenseStatus = "UNKNOWN_INTERNAL_QA_ONLY",
	},
	{
		slug = "sh_fire_signals", zipName = "vintage-shanghai-fire-station-traffic-signals.zip", city = "Shanghai",
		usage = "ACTIVE_PROP", role = "Vintage Shanghai Fire Station Traffic Signals (interactive UtilityPole)",
		worldPos = Vector3.new(-16, 0, 22), rotYDeg = 0, approxSize = Vector3.new(14.5, 11.5, 2.3),
		destructible = true, materialClass = "Metal", propKind = "UtilityPole",
		lod0File = "art/city_zips080/exports/shanghai/sh_fire_signals/sh_fire_signals_LOD0.glb",
		lod1File = "art/city_zips080/exports/shanghai/sh_fire_signals/sh_fire_signals_LOD1.glb",
		lod2File = "art/city_zips080/exports/shanghai/sh_fire_signals/sh_fire_signals_LOD2.glb",
		colFile = "art/city_zips080/exports/shanghai/sh_fire_signals/sh_fire_signals_COL.glb",
		robloxMeshId = "PENDING_STUDIO_UPLOAD", robloxTextureId = "PENDING_STUDIO_UPLOAD",
		licenseStatus = "UNKNOWN_INTERNAL_QA_ONLY",
	},
	{
		slug = "sh_crosswalk_signals", zipName = "vintage-shanghai-crosswalk-signals.zip", city = "Shanghai",
		usage = "ACTIVE_PROP", role = "Vintage Shanghai Crosswalk Signals (interactive StreetLamp/Sign)",
		worldPos = Vector3.new(18, 0, 24), rotYDeg = 180, approxSize = Vector3.new(14.3, 11.5, 3.2),
		destructible = true, materialClass = "Metal", propKind = "StreetLamp",
		lod0File = "art/city_zips080/exports/shanghai/sh_crosswalk_signals/sh_crosswalk_signals_LOD0.glb",
		lod1File = "art/city_zips080/exports/shanghai/sh_crosswalk_signals/sh_crosswalk_signals_LOD1.glb",
		lod2File = "art/city_zips080/exports/shanghai/sh_crosswalk_signals/sh_crosswalk_signals_LOD2.glb",
		colFile = "art/city_zips080/exports/shanghai/sh_crosswalk_signals/sh_crosswalk_signals_COL.glb",
		robloxMeshId = "PENDING_STUDIO_UPLOAD", robloxTextureId = "PENDING_STUDIO_UPLOAD",
		licenseStatus = "UNKNOWN_INTERNAL_QA_ONLY",
	},
	{
		slug = "sh_circuit_2018", zipName = "shanghai-international-circuit-2018-layout.zip", city = "Shanghai",
		usage = "EXCLUDED_NO_OVERLAP", role = "Excluded — Single merged 1.366M-tri F1 racetrack mesh; excluded so racetrack never enters downtown Shanghai",
		worldPos = Vector3.zero, rotYDeg = 0, approxSize = Vector3.zero,
		destructible = false, materialClass = "Concrete", propKind = nil,
		lod0File = nil, lod1File = nil, lod2File = nil, colFile = nil,
		robloxMeshId = "EXCLUDED", robloxTextureId = "EXCLUDED",
		licenseStatus = "UNKNOWN_INTERNAL_QA_ONLY",
	},
} :: { CityPackEntry }

-- Exact 6 Matched Camera Coordinates (1:1 Roblox Y-Up mapping of Blender Z-Up Z4 cameras: Roblox(X, Z, -Y)!)
M.MATCHED_CAMERAS = {
	NewYork = {
		{ name = "01_Overview", pos = Vector3.new(-145, 155, 240), lookAt = Vector3.new(20, 35, -60) },
		{ name = "02_Shoulder", pos = Vector3.new(-18, 23, 42), lookAt = Vector3.new(4, 32, -95) },
		{ name = "03_Street", pos = Vector3.new(12, 7, 52), lookAt = Vector3.new(-4, 22, -75) },
		{ name = "04_Landmark", pos = Vector3.new(-35, 42, 75), lookAt = Vector3.new(165, 95, -200) },
		{ name = "05_MaterialCloseUp", pos = Vector3.new(-32, 14, 8), lookAt = Vector3.new(-62, 14, -18) },
		{ name = "06_PostImpact", pos = Vector3.new(-26, 16, 28), lookAt = Vector3.new(14, 10, -10) },
	},
	Shanghai = {
		{ name = "01_Overview", pos = Vector3.new(-155, 145, 225), lookAt = Vector3.new(30, 32, -65) },
		{ name = "02_Shoulder", pos = Vector3.new(-16, 23, 44), lookAt = Vector3.new(4, 28, -90) },
		{ name = "03_Street", pos = Vector3.new(10, 7, 54), lookAt = Vector3.new(-4, 18, -70) },
		{ name = "04_Landmark", pos = Vector3.new(-45, 46, 85), lookAt = Vector3.new(265, 92, -175) },
		{ name = "05_MaterialCloseUp", pos = Vector3.new(-10, 18, -28), lookAt = Vector3.new(0, 26, -92) },
		{ name = "06_PostImpact", pos = Vector3.new(-28, 15, 30), lookAt = Vector3.new(16, 9, -8) },
	},
}

function M.getByCity(city: "NewYork" | "Shanghai", includeExcluded: boolean?): { CityPackEntry }
	local out = {}
	for _, p in ipairs(M.PACKS) do
		if p.city == city and (includeExcluded or p.usage ~= "EXCLUDED_NO_OVERLAP") then
			table.insert(out, p)
		end
	end
	return out
end

function M.getPilots(): { CityPackEntry }
	local out = {}
	for _, p in ipairs(M.PACKS) do
		if p.usage == "ACTIVE_PILOT" then
			table.insert(out, p)
		end
	end
	return out
end

return M
