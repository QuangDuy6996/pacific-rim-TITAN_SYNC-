--!strict
-- src/shared/World092RequiredManifest.luau
-- TITAN SYNC ALPHA 0.9.2 — ITEM 2: INDEPENDENT AUTHORITATIVE MANIFEST OF REQUIRED DISTRICTS & REQUIRED PARTS
-- Strictly separate from caller chunk inputs! CityMeshPipeline090 cross-checks every map mount against this
-- independent manifest so missing districts (e.g. ny_empire_state omitted), duplicate districts/parts, or
-- missing 1 split part in a multi-part district (e.g. 3/4 Empire State parts) ALWAYS fail cleanly and visibly!

local Catalog091 = require(script.Parent.World091FullDetailCatalog)

local M = {}
M.VERSION = "0.9.2"

export type DistrictRequirement092 = {
	districtId: string,
	mapId: string,
	requiredCloudPartIds: { string }, -- exact LOD0 split partIds required for Full Cloud Mesh!
	requiredCloudPartCount: number,
	requiresPbrVerification: boolean,
	previewChunkId: string,
}

export type MapManifest092 = {
	mapId: string,
	requiredDistrictOrder: { string },
	requiredDistrictCount: number,
	districts: { [string]: DistrictRequirement092 },
	totalRequiredCloudParts: number,
}

local PREVIEW_CHUNK_BY_DISTRICT: { [string]: string } = {
	ny_times_square = "NY_Chunk_A",
	ny_blvd = "NY_Chunk_A",
	ny_backstreet = "NY_Chunk_A",
	ny_buildings = "NY_Chunk_A",
	ny_empire_state = "NY_Chunk_B",
	ny_manhattan_bridge = "NY_Chunk_B",
	ny_city_base = "NY_Chunk_B",
	sh_apartments = "SH_Chunk_A",
	sh_holy_trinity = "SH_Chunk_A",
	sh_decimated = "SH_Chunk_A",
	sh_sandboxie = "SH_Chunk_A",
	sh_fire_signals = "SH_Chunk_A",
	sh_crosswalk_signals = "SH_Chunk_A",
}

local ORDER_BY_MAP: { [string]: { string } } = {
	NewYork = {
		"ny_times_square", "ny_blvd", "ny_backstreet", "ny_buildings",
		"ny_empire_state", "ny_manhattan_bridge", "ny_city_base",
	},
	Shanghai = {
		"sh_apartments", "sh_holy_trinity", "sh_decimated",
		"sh_sandboxie", "sh_fire_signals", "sh_crosswalk_signals",
	},
	HongKong = {
		"HK_StarFerry_DoubleDeck", "HK_CentralPier7_Pavilion", "HK_GlassFootbridge_38u",
		"HK_ShopfrontPodium_SignCluster", "HK_MonsterCourtyard_Block",
		"HK_DoubleDeckerBus_Red", "HK_UrbanTaxi_RedSilver", "HK_FacetTower_Landmark",
	},
	HaLong = {
		"HL_FishingBoat_Curved", "HL_NavBuoy_Weathered", "HL_HarborPylon_Weathered",
		"HL_CuaVan_HouseCluster", "HL_WoodenSampan",
		"HL_Karst_01", "HL_Karst_02", "HL_Karst_03", "HL_Karst_04",
		"HL_Karst_05", "HL_Karst_06", "HL_Karst_07", "HL_Karst_08",
	},
}

-- Preview aliases used by legacy W090 HK chunk names so preview lookup resolves cleanly
M.DISTRICT_ALIASES = {
	HK_StarFerry = "HK_StarFerry_DoubleDeck",
	HK_Pier7 = "HK_CentralPier7_Pavilion",
	HK_Footbridge = "HK_GlassFootbridge_38u",
	HK_Shopfront = "HK_ShopfrontPodium_SignCluster",
	HK_MonsterCourtyard = "HK_MonsterCourtyard_Block",
	HK_Bus = "HK_DoubleDeckerBus_Red",
	HK_Taxi = "HK_UrbanTaxi_RedSilver",
	HK_FacetTower = "HK_FacetTower_Landmark",
}

function M.canonicalDistrictId(rawId: string): string
	return M.DISTRICT_ALIASES[rawId] or rawId
end

local function buildManifestForMap(mapId: string): MapManifest092
	local order = ORDER_BY_MAP[mapId] or {}
	local lod0Parts = Catalog091.getPartsForMap(mapId, "LOD0")
	local partsByDistrict: { [string]: { string } } = {}
	for _, p in ipairs(lod0Parts) do
		local dId = M.canonicalDistrictId(p.districtId)
		if not partsByDistrict[dId] then partsByDistrict[dId] = {} end
		table.insert(partsByDistrict[dId], p.partId)
	end

	local districts: { [string]: DistrictRequirement092 } = {}
	local totalCloudParts = 0
	for _, dId in ipairs(order) do
		local reqParts = partsByDistrict[dId] or { dId .. "_LOD0" }
		table.sort(reqParts)
		totalCloudParts += #reqParts
		districts[dId] = {
			districtId = dId,
			mapId = mapId,
			requiredCloudPartIds = reqParts,
			requiredCloudPartCount = #reqParts,
			requiresPbrVerification = true,
			previewChunkId = PREVIEW_CHUNK_BY_DISTRICT[dId] or (if mapId == "HongKong" then "HK_Chunk_A" else "HL_Chunk_A"),
		}
	end

	return {
		mapId = mapId,
		requiredDistrictOrder = order,
		requiredDistrictCount = #order,
		districts = districts,
		totalRequiredCloudParts = totalCloudParts,
	}
end

M.BY_MAP = {
	NewYork  = buildManifestForMap("NewYork"),
	Shanghai = buildManifestForMap("Shanghai"),
	HongKong = buildManifestForMap("HongKong"),
	HaLong   = buildManifestForMap("HaLong"),
} :: { [string]: MapManifest092 }

function M.getMapManifest(mapId: string): MapManifest092?
	return M.BY_MAP[mapId]
end

return M
