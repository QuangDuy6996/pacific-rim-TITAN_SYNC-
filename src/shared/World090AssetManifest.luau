--!strict
-- src/shared/World090AssetManifest.luau
-- TITAN SYNC ALPHA 0.9.0 — SECTION 02 & 03: COMPLETE 24-ZIP + 37-ORIGINAL-CC0 ASSET REGISTRY
-- Explicitly distinguishes all 7 pipeline stages (NEVER collapses them into "DONE"):
--   SOURCE_GLB | OPTIMIZED_GLB | ROBLOX_IMPORT_READY | ROBLOX_UPLOADED | RUNTIME_MESHPART | LOCAL_EDITABLEMESH_PREVIEW | FALLBACK

local M = {}
M.VERSION = "0.9.0"

export type UserZipAudit090 = {
	id: string,
	map: "NewYork" | "Shanghai" | "HongKong",
	zipName: string,
	existsInDownloads: boolean,
	format: string,
	sourceTris: number,
	textures: number,
	license: string,
	decision: string,
	pipelineStage: string,
}

M.ALL_24_DOWNLOADS_ZIPS = {
	-- NEW YORK (8 ZIPs)
	{ id = "ny_times_square",     map = "NewYork",  zipName = "times-square-new-york-city-ny-usa.zip",          existsInDownloads = true, format = "GLB/FBX", sourceTris = 1367756, textures = 1,   license = "UNKNOWN_INTERNAL_QA_ONLY", decision = "OPTIMIZED_CLUSTER_NY_CHUNK_A", pipelineStage = "LOCAL_EDITABLEMESH_PREVIEW + ROBLOX_IMPORT_READY" },
	{ id = "ny_city_base",        map = "NewYork",  zipName = "new-york-city.zip",                              existsInDownloads = true, format = "FBX",     sourceTris = 309757,  textures = 71,  license = "UNKNOWN_INTERNAL_QA_ONLY", decision = "OPTIMIZED_CLUSTER_NY_CHUNK_B", pipelineStage = "LOCAL_EDITABLEMESH_PREVIEW + ROBLOX_IMPORT_READY" },
	{ id = "ny_backstreet",       map = "NewYork",  zipName = "new-york-backstreet.zip",                        existsInDownloads = true, format = "OBJ/MTL", sourceTris = 19642,   textures = 25,  license = "UNKNOWN_INTERNAL_QA_ONLY", decision = "OPTIMIZED_CLUSTER_NY_CHUNK_A", pipelineStage = "LOCAL_EDITABLEMESH_PREVIEW + ROBLOX_IMPORT_READY" },
	{ id = "ny_buildings",        map = "NewYork",  zipName = "new-york-buildings.zip",                         existsInDownloads = true, format = "FBX",     sourceTris = 5438,    textures = 15,  license = "UNKNOWN_INTERNAL_QA_ONLY", decision = "OPTIMIZED_CLUSTER_NY_CHUNK_A", pipelineStage = "LOCAL_EDITABLEMESH_PREVIEW + ROBLOX_IMPORT_READY" },
	{ id = "ny_manhattan_bridge", map = "NewYork",  zipName = "manhattan-bridge-brooklyn-new-york-ny-usa.zip",  existsInDownloads = true, format = "GLB/FBX", sourceTris = 1404978, textures = 1,   license = "UNKNOWN_INTERNAL_QA_ONLY", decision = "OPTIMIZED_CLUSTER_NY_CHUNK_B", pipelineStage = "LOCAL_EDITABLEMESH_PREVIEW + ROBLOX_IMPORT_READY" },
	{ id = "ny_blvd",             map = "NewYork",  zipName = "new-york-blvd.zip",                              existsInDownloads = true, format = "FBX",     sourceTris = 747899,  textures = 2,   license = "UNKNOWN_INTERNAL_QA_ONLY", decision = "OPTIMIZED_CLUSTER_NY_CHUNK_A (P0_BUDGET_FIXED)", pipelineStage = "LOCAL_EDITABLEMESH_PREVIEW + ROBLOX_IMPORT_READY" },
	{ id = "ny_manhattan_base",   map = "NewYork",  zipName = "new-york-city-manhattan.zip",                    existsInDownloads = true, format = "OBJ",     sourceTris = 336580,  textures = 0,   license = "UNKNOWN_INTERNAL_QA_ONLY", decision = "EXCLUDED_OVERLAP_USE_NY_CITY_BASE", pipelineStage = "SOURCE_GLB" },
	{ id = "ny_empire_state",     map = "NewYork",  zipName = "empire-state-building-new-york-city-ny-usa.zip", existsInDownloads = true, format = "GLB/FBX", sourceTris = 1339988, textures = 4,   license = "UNKNOWN_INTERNAL_QA_ONLY", decision = "OPTIMIZED_CLUSTER_NY_CHUNK_B (P0_BUDGET_FIXED, batmanCharMAIN_REMOVED)", pipelineStage = "LOCAL_EDITABLEMESH_PREVIEW + ROBLOX_IMPORT_READY" },
	-- SHANGHAI (7 ZIPs)
	{ id = "sh_holy_trinity",      map = "Shanghai", zipName = "holy-trinity-church-shanghai.zip",                 existsInDownloads = true, format = "OBJ",     sourceTris = 500000,  textures = 1,   license = "UNKNOWN_INTERNAL_QA_ONLY", decision = "OPTIMIZED_CLUSTER_SH_CHUNK_A", pipelineStage = "LOCAL_EDITABLEMESH_PREVIEW + ROBLOX_IMPORT_READY" },
	{ id = "sh_decimated",         map = "Shanghai", zipName = "shanghai-decimated.zip",                           existsInDownloads = true, format = "GLB",     sourceTris = 119330,  textures = 60,  license = "UNKNOWN_INTERNAL_QA_ONLY", decision = "OPTIMIZED_CLUSTER_SH_CHUNK_A (GROUND_SNAPPED)", pipelineStage = "LOCAL_EDITABLEMESH_PREVIEW + ROBLOX_IMPORT_READY" },
	{ id = "sh_fire_signals",      map = "Shanghai", zipName = "vintage-shanghai-fire-station-traffic-signals.zip",existsInDownloads = true, format = "GLB",     sourceTris = 33616,   textures = 4,   license = "UNKNOWN_INTERNAL_QA_ONLY", decision = "OPTIMIZED_CLUSTER_SH_CHUNK_A", pipelineStage = "LOCAL_EDITABLEMESH_PREVIEW + ROBLOX_IMPORT_READY" },
	{ id = "sh_circuit_2018",      map = "Shanghai", zipName = "shanghai-international-circuit-2018-layout.zip",   existsInDownloads = true, format = "FBX",     sourceTris = 1366382, textures = 145, license = "UNKNOWN_INTERNAL_QA_ONLY", decision = "EXCLUDED_F1_TRACK_NOT_DOWNTOWN", pipelineStage = "SOURCE_GLB" },
	{ id = "sh_crosswalk_signals", map = "Shanghai", zipName = "vintage-shanghai-crosswalk-signals.zip",           existsInDownloads = true, format = "GLB",     sourceTris = 50682,   textures = 4,   license = "UNKNOWN_INTERNAL_QA_ONLY", decision = "OPTIMIZED_CLUSTER_SH_CHUNK_A (P0_BUDGET_FIXED)", pipelineStage = "LOCAL_EDITABLEMESH_PREVIEW + ROBLOX_IMPORT_READY" },
	{ id = "sh_apartments",        map = "Shanghai", zipName = "apartment-buildings-in-central-shanghai.zip",      existsInDownloads = true, format = "OBJ/MTL", sourceTris = 394240,  textures = 1,   license = "UNKNOWN_INTERNAL_QA_ONLY", decision = "OPTIMIZED_CLUSTER_SH_CHUNK_A", pipelineStage = "LOCAL_EDITABLEMESH_PREVIEW + ROBLOX_IMPORT_READY" },
	{ id = "sh_sandboxie",         map = "Shanghai", zipName = "city-shanghai-sandboxie.zip",                      existsInDownloads = true, format = "GLB",     sourceTris = 418534,  textures = 0,   license = "UNKNOWN_INTERNAL_QA_ONLY", decision = "OPTIMIZED_CLUSTER_SH_CHUNK_A (ADAPTIVE_QUANT_NO_OVERFLOW)", pipelineStage = "LOCAL_EDITABLEMESH_PREVIEW + ROBLOX_IMPORT_READY" },
	-- HONG KONG (9 ZIPs — ALL audited in _HK080_STAGING outside Git!)
	{ id = "hk01_hong_kong",          map = "HongKong", zipName = "hong-kong.zip",                                  existsInDownloads = true, format = "FBX",     sourceTris = 1130032, textures = 2,   license = "UNKNOWN_NO_LICENSE_FILE", decision = "REFERENCE_ONLY_OUTSIDE_GIT", pipelineStage = "SOURCE_GLB" },
	{ id = "hk02_kowloon_city_plaza", map = "HongKong", zipName = "kowloon-city-plaza-11-nw-15b-15-hong-kong.zip",  existsInDownloads = true, format = "OBJ/MTL", sourceTris = 633855,  textures = 5,   license = "UNKNOWN_NO_LICENSE_FILE", decision = "REFERENCE_ONLY_OUTSIDE_GIT", pipelineStage = "SOURCE_GLB" },
	{ id = "hk03_hong_kong_2",        map = "HongKong", zipName = "hong-kong (2).zip",                              existsInDownloads = true, format = "FBX",     sourceTris = 903793,  textures = 30,  license = "UNKNOWN_NO_LICENSE_FILE", decision = "REFERENCE_ONLY_OUTSIDE_GIT", pipelineStage = "SOURCE_GLB" },
	{ id = "hk04_central_western_cmp",map = "HongKong", zipName = "hong-kong-central-and-western-cmp.zip",          existsInDownloads = true, format = "ASCII_FBX",sourceTris = 30372,  textures = 0,   license = "UNKNOWN_NO_LICENSE_FILE", decision = "FOOTPRINT_REFERENCE_ONLY_OUTSIDE_GIT", pipelineStage = "SOURCE_GLB" },
	{ id = "hk05_transformers_hk",    map = "HongKong", zipName = "transformers-forged-to-fight-hong-kong.zip",     existsInDownloads = true, format = "FBX(x10)",sourceTris = 192524,  textures = 60,  license = "RESTRICTED_COMMERCIAL_IP", decision = "LIGHTING_REF_ONLY_DO_NOT_DISTRIBUTE", pipelineStage = "SOURCE_GLB" },
	{ id = "hk06_monster_building",   map = "HongKong", zipName = "hong-kong-monster-building.zip",                 existsInDownloads = true, format = "DAE->GLB",sourceTris = 22010,   textures = 1,   license = "UNKNOWN_NO_LICENSE_FILE", decision = "DAE_GLB_VERIFIED_REPLACED_BY_ORIGINAL_3WING", pipelineStage = "SOURCE_GLB" },
	{ id = "hk07_night_street_scene", map = "HongKong", zipName = "hong-kong-night-street-scene-free-game-ready.zip",existsInDownloads = true,format = "DAE->GLB",sourceTris = 569356,  textures = 232, license = "UNKNOWN_NO_LICENSE_FILE", decision = "DAE_GLB_VERIFIED_STOCK_TEX_REF_ONLY", pipelineStage = "SOURCE_GLB" },
	{ id = "hk08_hong_kong_1",        map = "HongKong", zipName = "hong-kong (1).zip",                              existsInDownloads = true, format = "OBJ/MTL", sourceTris = 966676,  textures = 0,   license = "UNKNOWN_NO_LICENSE_FILE", decision = "REJECTED_BROKEN_HARDCODED_MTL_PATH", pipelineStage = "SOURCE_GLB" },
	{ id = "hk09_evening",            map = "HongKong", zipName = "evening.zip",                                    existsInDownloads = true, format = "FBX",     sourceTris = 1132668, textures = 2,   license = "UNKNOWN_NO_LICENSE_FILE", decision = "BAKED_NIGHT_CHROMATICITY_REF_ONLY", pipelineStage = "SOURCE_GLB" },
} :: { UserZipAudit090 }

M.ORIGINAL_CC0_SHIPPABLE_SUMMARY = {
	hongKongHeroAssets = 8,    -- 32 GLBs (LOD0/1/2/COL) + 5 Poly Haven CC0 PBR sets -> HK_Chunk_A
	haLongCurvedProps = 5,     -- 20 GLBs (LOD0/1/2/COL) + 13 Poly Haven/ambientCG CC0 sets -> HL_Chunk_A
	haLongUniqueKarsts = 24,   -- 96 GLBs (LOD0/1/2/COL) + 4-map PBR -> HL_Chunk_A
	totalOriginalGLBs = 148,
	cloudUploadStatus = "BLOCKED_NEEDS_EXPERIENCE_ID_AND_OWNER_APPROVAL",
}

return M
