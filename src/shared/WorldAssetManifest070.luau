--!strict
-- WorldAssetManifest070.luau
-- TITAN SYNC Alpha 0.7.0 — Unified Roblox Cloud Asset & Audio ID Registry
-- Ready for human teammates (Duy / Phu) to paste rbxassetid:// IDs after importing .glb / PBR / Audio in Roblox Studio.
-- Zero runtime allocations; pure static read-only lookup tables.

export type LodSet = {
	lod0: string,
	lod1: string,
	lod2: string,
	col: string,
	localGlbDir: string,
}

export type PbrSet = {
	albedo: string,
	normal: string,
	roughness: string,
	localTexDir: string,
}

local WorldAssetManifest070 = {}
WorldAssetManifest070.VERSION = "0.7.0"
WorldAssetManifest070.PLACEHOLDER = "rbxassetid://0"

-- === 1. 12 HA LONG BAY SCULPTED LIMESTONE KARST ISLANDS (LOD0 / LOD1 / LOD2 / COL) ===
WorldAssetManifest070.HaLongKarst = {
	HL_Karst_01_LuonSeaArch        = { lod0 = "rbxassetid://0", lod1 = "rbxassetid://0", lod2 = "rbxassetid://0", col = "rbxassetid://0", localGlbDir = "art/halong_overhaul/exports/glb/" },
	HL_Karst_02_SungSotSeaCave     = { lod0 = "rbxassetid://0", lod1 = "rbxassetid://0", lod2 = "rbxassetid://0", col = "rbxassetid://0", localGlbDir = "art/halong_overhaul/exports/glb/" },
	HL_Karst_03_HonTrongMai        = { lod0 = "rbxassetid://0", lod1 = "rbxassetid://0", lod2 = "rbxassetid://0", col = "rbxassetid://0", localGlbDir = "art/halong_overhaul/exports/glb/" },
	HL_Karst_04_CathedralSpire     = { lod0 = "rbxassetid://0", lod1 = "rbxassetid://0", lod2 = "rbxassetid://0", col = "rbxassetid://0", localGlbDir = "art/halong_overhaul/exports/glb/" },
	HL_Karst_05_TwinDomeCitadel    = { lod0 = "rbxassetid://0", lod1 = "rbxassetid://0", lod2 = "rbxassetid://0", col = "rbxassetid://0", localGlbDir = "art/halong_overhaul/exports/glb/" },
	HL_Karst_06_MushroomOverhang   = { lod0 = "rbxassetid://0", lod1 = "rbxassetid://0", lod2 = "rbxassetid://0", col = "rbxassetid://0", localGlbDir = "art/halong_overhaul/exports/glb/" },
	HL_Karst_07_LagoonBowl         = { lod0 = "rbxassetid://0", lod1 = "rbxassetid://0", lod2 = "rbxassetid://0", col = "rbxassetid://0", localGlbDir = "art/halong_overhaul/exports/glb/" },
	HL_Karst_08_SteppedTerrace     = { lod0 = "rbxassetid://0", lod1 = "rbxassetid://0", lod2 = "rbxassetid://0", col = "rbxassetid://0", localGlbDir = "art/halong_overhaul/exports/glb/" },
	HL_Karst_09_SplitCleftMonolith = { lod0 = "rbxassetid://0", lod1 = "rbxassetid://0", lod2 = "rbxassetid://0", col = "rbxassetid://0", localGlbDir = "art/halong_overhaul/exports/glb/" },
	HL_Karst_10_RockslideCliff     = { lod0 = "rbxassetid://0", lod1 = "rbxassetid://0", lod2 = "rbxassetid://0", col = "rbxassetid://0", localGlbDir = "art/halong_overhaul/exports/glb/" },
	HL_Karst_11_ReefArchipelago    = { lod0 = "rbxassetid://0", lod1 = "rbxassetid://0", lod2 = "rbxassetid://0", col = "rbxassetid://0", localGlbDir = "art/halong_overhaul/exports/glb/" },
	HL_Karst_12_HorizonBackbone    = { lod0 = "rbxassetid://0", lod1 = "rbxassetid://0", lod2 = "rbxassetid://0", col = "rbxassetid://0", localGlbDir = "art/halong_overhaul/exports/glb/" },
} :: { [string]: LodSet }

-- === 2. HA LONG BAY 10 PBR TEXTURE SETS ===
WorldAssetManifest070.HaLongPBR = {
	KarstLimestone = { albedo = "rbxassetid://0", normal = "rbxassetid://0", roughness = "rbxassetid://0", localTexDir = "art/halong_overhaul/textures/hl_karst_*.png" },
	TidalBarnacle  = { albedo = "rbxassetid://0", normal = "rbxassetid://0", roughness = "rbxassetid://0", localTexDir = "art/halong_overhaul/textures/hl_tidal_barnacle_*.png" },
	TropicalCanopy = { albedo = "rbxassetid://0", normal = "rbxassetid://0", roughness = "rbxassetid://0", localTexDir = "art/halong_overhaul/textures/hl_canopy_*.png" },
	EmeraldOcean   = { albedo = "rbxassetid://0", normal = "rbxassetid://0", roughness = "rbxassetid://0", localTexDir = "art/halong_overhaul/textures/hl_ocean_*.png" },
	WeatheredTeak  = { albedo = "rbxassetid://0", normal = "rbxassetid://0", roughness = "rbxassetid://0", localTexDir = "art/halong_overhaul/textures/hl_teak_wood_albedo.png" },
} :: { [string]: PbrSet }

-- === 3. PRIORITY ASSETLAB060 GROUPS (SHANGHAI / NEW YORK / CONTAINER PORT / PRE-FRACTURED) ===
WorldAssetManifest070.CityAssets = {
	VEH_FireEngineLadder    = "rbxassetid://0",
	VEH_AmbulanceRescue     = "rbxassetid://0",
	VEH_PoliceInterceptor   = "rbxassetid://0",
	VEH_NYCYellowTaxi       = "rbxassetid://0",
	VEH_ShanghaiEV          = "rbxassetid://0",
	VEH_DoubleDeckerBus     = "rbxassetid://0",
	VEH_ContainerSemi       = "rbxassetid://0",
	VEH_PortReachStacker    = "rbxassetid://0",
	STR_StreetLamp          = "rbxassetid://0",
	STR_TrafficLight        = "rbxassetid://0",
	STR_FireHydrant         = "rbxassetid://0",
	STR_BusShelter          = "rbxassetid://0",
	MAR_STSGantryCrane      = "rbxassetid://0",
	MAR_ContainerShip       = "rbxassetid://0",
	MAR_HaLongCruise        = "rbxassetid://0",
	DST_ShanghaiBreachShell = "rbxassetid://0",
	DST_ShanghaiCornerSlab  = "rbxassetid://0",
	DST_NewYorkBrickBreach  = "rbxassetid://0",
	DST_NewYorkSteelFrame   = "rbxassetid://0",
} :: { [string]: string }

-- === 4. ALL 18 SPATIAL ENVIRONMENTAL AUDIO CATEGORIES (MATCHES HollywoodVFX060 / EnvAudio) ===
WorldAssetManifest070.SoundIds = {
	ConcreteCrack    = "rbxassetid://0",
	ConcreteCollapse = "rbxassetid://0",
	GlassShatter     = "rbxassetid://0",
	SteelGroan       = "rbxassetid://0",
	MetalImpact      = "rbxassetid://0",
	CarCrush         = "rbxassetid://0",
	StreetLightSnap  = "rbxassetid://0",
	TransformerArc   = "rbxassetid://0",
	PowerShutdown    = "rbxassetid://0",
	WaterBurst       = "rbxassetid://0",
	WaveCrash        = "rbxassetid://0",
	FireRoar         = "rbxassetid://0",
	RainAmbience     = "rbxassetid://0",
	Thunder          = "rbxassetid://0",
	CityTraffic      = "rbxassetid://0",
	EmergencySiren   = "rbxassetid://0",
	CivilianEvac     = "rbxassetid://0",
	HeavyFootstep    = "rbxassetid://0",
} :: { [string]: string }

function WorldAssetManifest070.isUploaded(assetId: string?): boolean
	return type(assetId) == "string" and assetId ~= "" and assetId ~= "rbxassetid://0"
end

function WorldAssetManifest070.countReady(): { karstUploaded: number, karstTotal: number, cityUploaded: number, cityTotal: number, audioUploaded: number, audioTotal: number }
	local kU, kT, cU, cT, aU, aT = 0, 0, 0, 0, 0, 0
	for _, s in pairs(WorldAssetManifest070.HaLongKarst) do
		kT += 1
		if WorldAssetManifest070.isUploaded(s.lod0) then kU += 1 end
	end
	for _, id in pairs(WorldAssetManifest070.CityAssets) do
		cT += 1
		if WorldAssetManifest070.isUploaded(id) then cU += 1 end
	end
	for _, id in pairs(WorldAssetManifest070.SoundIds) do
		aT += 1
		if WorldAssetManifest070.isUploaded(id) then aU += 1 end
	end
	return { karstUploaded = kU, karstTotal = kT, cityUploaded = cU, cityTotal = cT, audioUploaded = aU, audioTotal = aT }
end

return WorldAssetManifest070
