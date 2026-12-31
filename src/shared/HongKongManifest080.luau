--!strict
-- src/shared/HongKongManifest080.luau
-- TITAN SYNC ALPHA 0.8.0 — HK0/HK5 ASSET, LICENSE, LOD & RUNTIME STATUS MANIFEST
-- Pure Luau (0 Roblox globals). Tracks all 9 audited Downloads ZIPs (strictly outside Git, INTERNAL_QA_ONLY)
-- alongside original CC0-backed Hong Kong Blender assets exported for Roblox Cloud import.

export type AssetStatus080 =
	"BLENDER_ONLY"
	| "EXPORTED"
	| "IMPORT_READY"
	| "RUNTIME_VERIFIED"
	| "FALLBACK"
	| "BLOCKED"

export type ZipAuditEntry = {
	slug: string,
	zipName: string,
	licenseStatus: string,
	decision: "REFERENCE_ONLY" | "REJECTED_BROKEN_MTL" | "INTERNAL_EVAL_ONLY",
	reason: string,
}

export type ShippableAssetEntry = {
	id: string,
	district: "CentralPier" | "CentralAvenue" | "QuarryBayRelocated" | "KowloonSkyline" | "StreetVehicles",
	source: string,
	license: string,
	lod0Tris: number,
	lod1Tris: number,
	lod2Tris: number,
	colTris: number,
	glbPath: string,
	robloxAssetId: string?, -- nil until approved Cloud upload
	status: AssetStatus080,
	destructibleZone: boolean,
}

local HongKongManifest080 = {}
HongKongManifest080.MAP_ID = "HongKong"
HongKongManifest080.GEOGRAPHY_NOTE =
	"Central (Hong Kong Island) is the main playable arena (Z=-85..+65); Victoria Harbour lies North (Z<-85) separating Central from Kowloon/Tsim Sha Tsui skyline (Z=-340..-520); Victoria Peak rises South (Z>+95). Quarry Bay Monster Building courtyard is placed as a dedicated East side district (X=+126, Z=+12) with explicit artistic-relocation tagging."

HongKongManifest080.AUDITED_ZIPS = {
	{
		slug = "hk01_hong_kong",
		zipName = "hong-kong.zip",
		licenseStatus = "UNKNOWN_NO_LICENSE_FILE",
		decision = "REFERENCE_ONLY",
		reason = "No license file; evaluated in _HK080_STAGING outside Git for skyline silhouette & proportion reference only.",
	},
	{
		slug = "hk02_kowloon_city_plaza",
		zipName = "kowloon-city-plaza-11-nw-15b-15-hong-kong.zip",
		licenseStatus = "UNKNOWN_NO_LICENSE_FILE",
		decision = "REFERENCE_ONLY",
		reason = "Photogrammetry tile 11-NW-15B-15 (5/10 duplicate textures); no license file; reference only outside Git.",
	},
	{
		slug = "hk03_hong_kong_2",
		zipName = "hong-kong (2).zip",
		licenseStatus = "UNKNOWN_NO_LICENSE_FILE",
		decision = "REFERENCE_ONLY",
		reason = "Large city block pack without license file; used strictly for skyline density reference in _HK080_STAGING.",
	},
	{
		slug = "hk04_central_western_cmp",
		zipName = "hong-kong-central-and-western-cmp.zip",
		licenseStatus = "UNKNOWN_NO_LICENSE_FILE",
		decision = "REFERENCE_ONLY",
		reason = "Untextured CADMapper Central & Western massing; used only to verify road/pier orientation & scale outside Git.",
	},
	{
		slug = "hk05_transformers_hk",
		zipName = "transformers-forged-to-fight-hong-kong.zip",
		licenseStatus = "RESTRICTED_COMMERCIAL_IP",
		decision = "REFERENCE_ONLY",
		reason = "Commercial game rip (Transformers: Forged to Fight); strictly lighting & composition reference ONLY, never committed or shipped.",
	},
	{
		slug = "hk06_monster_building",
		zipName = "hong-kong-monster-building.zip",
		licenseStatus = "UNKNOWN_NO_LICENSE_FILE",
		decision = "REFERENCE_ONLY",
		reason = "SketchUp 26 DAE without license file; verified DAE->GLB conversion outside Git; inspired original CC0-textured courtyard.",
	},
	{
		slug = "hk07_night_street_scene",
		zipName = "hong-kong-night-street-scene-free-game-ready.zip",
		licenseStatus = "UNKNOWN_NO_LICENSE_FILE",
		decision = "REFERENCE_ONLY",
		reason = "SketchUp 15 DAE (Liew J) with 16 duplicate & third-party stock textures and no license file; verified DAE->GLB outside Git, reference only.",
	},
	{
		slug = "hk08_hong_kong_1",
		zipName = "hong-kong (1).zip",
		licenseStatus = "UNKNOWN_NO_LICENSE_FILE",
		decision = "REJECTED_BROKEN_MTL",
		reason = "No license file + 0 loose textures + broken hardcoded absolute MTL path (C:\\Users\\jacks\\...\\ESRI_TOPO_WM.tif).",
	},
	{
		slug = "hk09_evening",
		zipName = "evening.zip",
		licenseStatus = "UNKNOWN_NO_LICENSE_FILE",
		decision = "REFERENCE_ONLY",
		reason = "No license file; evaluated for dusk sky chromaticity & baked-light audit only outside Git.",
	},
} :: { ZipAuditEntry }

HongKongManifest080.SHIPPABLE_ASSETS = {
	{
		id = "HK_StarFerry_DoubleDeck",
		district = "CentralPier",
		source = "Original Blender 5.3 + Poly Haven CC0 PBR (oak_wood_planks, rusty_metal)",
		license = "ORIGINAL_TITAN_SYNC + CC0_1_0",
		lod0Tris = 416,
		lod1Tris = 186,
		lod2Tris = 68,
		colTris = 12,
		glbPath = "art/hongkong080/exports/HK_StarFerry_DoubleDeck_LOD0.glb",
		robloxAssetId = nil,
		status = "IMPORT_READY",
		destructibleZone = false,
	},
	{
		id = "HK_CentralPier7_Pavilion",
		district = "CentralPier",
		source = "Original Blender 5.3 + Poly Haven CC0 PBR (concrete_floor_02, rusty_metal)",
		license = "ORIGINAL_TITAN_SYNC + CC0_1_0",
		lod0Tris = 384,
		lod1Tris = 172,
		lod2Tris = 62,
		colTris = 12,
		glbPath = "art/hongkong080/exports/HK_CentralPier7_Pavilion_LOD0.glb",
		robloxAssetId = nil,
		status = "IMPORT_READY",
		destructibleZone = true,
	},
	{
		id = "HK_GlassFootbridge_38u",
		district = "CentralAvenue",
		source = "Original Blender 5.3 + Poly Haven CC0 PBR (concrete_wall_001, corrugated_iron)",
		license = "ORIGINAL_TITAN_SYNC + CC0_1_0",
		lod0Tris = 240,
		lod1Tris = 100,
		lod2Tris = 24,
		colTris = 12,
		glbPath = "art/hongkong080/exports/HK_GlassFootbridge_38u_LOD0.glb",
		robloxAssetId = nil,
		status = "IMPORT_READY",
		destructibleZone = true,
	},
	{
		id = "HK_ShopfrontPodium_SignCluster",
		district = "CentralAvenue",
		source = "Original Blender 5.3 + Poly Haven CC0 PBR (corrugated_iron, grey_tiles, asphalt_02)",
		license = "ORIGINAL_TITAN_SYNC + CC0_1_0",
		lod0Tris = 388,
		lod1Tris = 168,
		lod2Tris = 56,
		colTris = 12,
		glbPath = "art/hongkong080/exports/HK_ShopfrontPodium_SignCluster_LOD0.glb",
		robloxAssetId = nil,
		status = "IMPORT_READY",
		destructibleZone = true,
	},
	{
		id = "HK_MonsterCourtyard_Block",
		district = "QuarryBayRelocated",
		source = "Original Blender 5.3 + Poly Haven CC0 PBR (plastered_wall, grey_tiles, corrugated_iron)",
		license = "ORIGINAL_TITAN_SYNC + CC0_1_0",
		lod0Tris = 940,
		lod1Tris = 374,
		lod2Tris = 148,
		colTris = 12,
		glbPath = "art/hongkong080/exports/HK_MonsterCourtyard_Block_LOD0.glb",
		robloxAssetId = nil,
		status = "IMPORT_READY",
		destructibleZone = true,
	},
	{
		id = "HK_DoubleDeckerBus_Red",
		district = "StreetVehicles",
		source = "Original Blender 5.3 + Poly Haven CC0 PBR (rusty_metal, grey_tiles)",
		license = "ORIGINAL_TITAN_SYNC + CC0_1_0",
		lod0Tris = 368,
		lod1Tris = 156,
		lod2Tris = 62,
		colTris = 12,
		glbPath = "art/hongkong080/exports/HK_DoubleDeckerBus_Red_LOD0.glb",
		robloxAssetId = nil,
		status = "IMPORT_READY",
		destructibleZone = true,
	},
	{
		id = "HK_UrbanTaxi_RedSilver",
		district = "StreetVehicles",
		source = "Original Blender 5.3 + Poly Haven CC0 PBR (rusty_metal)",
		license = "ORIGINAL_TITAN_SYNC + CC0_1_0",
		lod0Tris = 300,
		lod1Tris = 128,
		lod2Tris = 54,
		colTris = 12,
		glbPath = "art/hongkong080/exports/HK_UrbanTaxi_RedSilver_LOD0.glb",
		robloxAssetId = nil,
		status = "IMPORT_READY",
		destructibleZone = true,
	},
	{
		id = "HK_FacetTower_Landmark",
		district = "CentralAvenue",
		source = "Original Blender 5.3 + Poly Haven CC0 PBR (grey_tiles, concrete_wall_001)",
		license = "ORIGINAL_TITAN_SYNC + CC0_1_0",
		lod0Tris = 204,
		lod1Tris = 90,
		lod2Tris = 36,
		colTris = 12,
		glbPath = "art/hongkong080/exports/HK_FacetTower_Landmark_LOD0.glb",
		robloxAssetId = nil,
		status = "IMPORT_READY",
		destructibleZone = true,
	},
} :: { ShippableAssetEntry }

function HongKongManifest080.getPendingUploadCount(): number
	local n = 0
	for _, a in ipairs(HongKongManifest080.SHIPPABLE_ASSETS) do
		if a.robloxAssetId == nil then n += 1 end
	end
	return n
end

function HongKongManifest080.getRuntimeFallbackMode(): AssetStatus080
	return if HongKongManifest080.getPendingUploadCount() > 0 then "FALLBACK" else "RUNTIME_VERIFIED"
end

return HongKongManifest080
