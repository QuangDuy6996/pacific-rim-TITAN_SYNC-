--!strict
-- StreetAssetCatalog070.luau
-- TITAN SYNC Alpha 0.7.0 — PHẦN 6: Modular Street Detail Asset Catalog (40 Reusable Groups)
-- Pure Luau (ZERO Roblox globals -> runs in luau, luau-analyze, Lune & Roblox Studio).
-- Every entry specifies exact scale (studs calibrated to 27u Titan), pivot mode, PBR material group,
-- LOD0/LOD1/LOD2 triangle budgets, collision mode, impact behavior & damaged variant ID.

local StreetAssetCatalog070 = {}
StreetAssetCatalog070.VERSION = "0.7.0"

export type CollisionMode = "Box" | "Cylinder" | "None" | "Trigger"
export type ImpactBehavior =
	"BendAndSnap"
	| "CrushDeform"
	| "KickLaunch"
	| "Shatter"
	| "WaterJetBurst"
	| "FlickerDrop"
	| "ToppleDirectional"
	| "SparkBlackout"
	| "CrackSurface"
	| "ScatterDebris"

export type StreetAssetSpec = {
	id: string,
	group: string,
	nameVi: string,
	size: { x: number, y: number, z: number }, -- studs (1u ≈ 3m for giant-scale or human-calibrated street props)
	pivot: "BottomCenter" | "Center" | "WallMount",
	material: string,
	lod0Tris: number,
	lod1Tris: number,
	lod2Tris: number,
	collision: CollisionMode,
	behavior: ImpactBehavior,
	hasDamagedVariant: boolean,
	cities: { string },
}

-- All 40 Required Street & Urban Detail Asset Groups (PHẦN 6)
StreetAssetCatalog070.ASSETS = {
	{ id = "STR_01_StreetLamp",      group = "Lighting",       nameVi = "Cột đèn đường",         size = { 2.6, 9.0, 0.8 },  pivot = "BottomCenter", material = "DarkSteel_Emissive", lod0Tris = 420,  lod1Tris = 180, lod2Tris = 64,  collision = "Cylinder", behavior = "BendAndSnap",       hasDamagedVariant = true,  cities = { "Shanghai", "NewYork" } },
	{ id = "STR_02_TrafficSignal",   group = "Lighting",       nameVi = "Đèn tín hiệu giao thông",size = { 4.2, 8.8, 1.0 },  pivot = "BottomCenter", material = "YellowSteel_Neon",   lod0Tris = 540,  lod1Tris = 220, lod2Tris = 72,  collision = "Box",      behavior = "BendAndSnap",       hasDamagedVariant = true,  cities = { "Shanghai", "NewYork" } },
	{ id = "STR_03_UtilityPole",     group = "Power",          nameVi = "Cột điện công nghiệp",  size = { 2.4, 11.5, 0.9 }, pivot = "BottomCenter", material = "Concrete_Steel",     lod0Tris = 480,  lod1Tris = 190, lod2Tris = 68,  collision = "Cylinder", behavior = "SparkBlackout",     hasDamagedVariant = true,  cities = { "Shanghai", "NewYork" } },
	{ id = "STR_04_PowerLines",      group = "Power",          nameVi = "Dây điện treo",         size = { 24.0, 1.2, 0.4 }, pivot = "Center",       material = "DarkRubberCable",    lod0Tris = 160,  lod1Tris = 64,  lod2Tris = 24,  collision = "None",     behavior = "SparkBlackout",     hasDamagedVariant = true,  cities = { "Shanghai", "NewYork" } },
	{ id = "STR_05_RoadSign",        group = "Signage",        nameVi = "Biển báo giao thông",   size = { 1.4, 4.4, 0.4 },  pivot = "BottomCenter", material = "PaintedAluminum",    lod0Tris = 140,  lod1Tris = 60,  lod2Tris = 20,  collision = "Cylinder", behavior = "BendAndSnap",       hasDamagedVariant = true,  cities = { "Shanghai", "NewYork" } },
	{ id = "STR_06_BusStopShelter",  group = "Transit",        nameVi = "Trạm xe buýt",          size = { 5.4, 3.2, 2.2 },  pivot = "BottomCenter", material = "Steel_TemperedGlass",lod0Tris = 680,  lod1Tris = 260, lod2Tris = 96,  collision = "Box",      behavior = "Shatter",           hasDamagedVariant = true,  cities = { "Shanghai", "NewYork" } },
	{ id = "STR_07_ParkBench",       group = "Furniture",      nameVi = "Ghế công viên",         size = { 2.6, 1.1, 0.9 },  pivot = "BottomCenter", material = "WoodSlats_CastIron", lod0Tris = 240,  lod1Tris = 96,  lod2Tris = 32,  collision = "Box",      behavior = "ScatterDebris",     hasDamagedVariant = true,  cities = { "Shanghai", "NewYork" } },
	{ id = "STR_08_TreePlanter",     group = "Vegetation",     nameVi = "Bồn cây đô thị",        size = { 3.2, 1.0, 3.2 },  pivot = "BottomCenter", material = "Granite_Soil",       lod0Tris = 180,  lod1Tris = 72,  lod2Tris = 24,  collision = "Box",      behavior = "ScatterDebris",     hasDamagedVariant = true,  cities = { "Shanghai", "NewYork" } },
	{ id = "STR_09_StreetTree",      group = "Vegetation",     nameVi = "Cây ven đường",         size = { 6.5, 9.5, 6.5 },  pivot = "BottomCenter", material = "Bark_Foliage",       lod0Tris = 1120, lod1Tris = 420, lod2Tris = 140, collision = "Cylinder", behavior = "ToppleDirectional", hasDamagedVariant = true,  cities = { "Shanghai", "NewYork" } },
	{ id = "STR_10_TrashBin",        group = "Furniture",      nameVi = "Thùng rác công cộng",   size = { 0.9, 1.3, 0.9 },  pivot = "BottomCenter", material = "GalvanizedSteel",    lod0Tris = 120,  lod1Tris = 48,  lod2Tris = 16,  collision = "Box",      behavior = "KickLaunch",        hasDamagedVariant = true,  cities = { "Shanghai", "NewYork" } },
	{ id = "STR_11_FireHydrant",     group = "Utility",        nameVi = "Trụ cứu hỏa",           size = { 0.7, 1.3, 0.7 },  pivot = "BottomCenter", material = "PaintedCastIronRed", lod0Tris = 260,  lod1Tris = 110, lod2Tris = 36,  collision = "Cylinder", behavior = "WaterJetBurst",     hasDamagedVariant = true,  cities = { "Shanghai", "NewYork" } },
	{ id = "STR_12_ManholeCover",    group = "RoadSurface",    nameVi = "Nắp cống mặt đường",    size = { 1.4, 0.12, 1.4 }, pivot = "BottomCenter", material = "CastIronWet",        lod0Tris = 64,   lod1Tris = 28,  lod2Tris = 12,  collision = "None",     behavior = "CrackSurface",      hasDamagedVariant = false, cities = { "Shanghai", "NewYork" } },
	{ id = "STR_13_LaneMarkings",    group = "RoadSurface",    nameVi = "Vạch kẻ đường",         size = { 0.6, 0.05, 12.0 },pivot = "BottomCenter", material = "ReflectivePaint",    lod0Tris = 12,   lod1Tris = 12,  lod2Tris = 12,  collision = "None",     behavior = "CrackSurface",      hasDamagedVariant = false, cities = { "Shanghai", "NewYork" } },
	{ id = "STR_14_Crosswalk",       group = "RoadSurface",    nameVi = "Vạch qua đường",        size = { 3.6, 0.05, 5.2 }, pivot = "BottomCenter", material = "WhiteRoadPaint",     lod0Tris = 12,   lod1Tris = 12,  lod2Tris = 12,  collision = "None",     behavior = "CrackSurface",      hasDamagedVariant = false, cities = { "Shanghai", "NewYork" } },
	{ id = "STR_15_JerseyBarrier",   group = "RoadSafety",     nameVi = "Dải phân cách bê tông", size = { 1.0, 1.3, 4.2 },  pivot = "BottomCenter", material = "WeatheredConcrete",  lod0Tris = 96,   lod1Tris = 40,  lod2Tris = 18,  collision = "Box",      behavior = "ScatterDebris",     hasDamagedVariant = true,  cities = { "Shanghai", "NewYork" } },
	{ id = "STR_16_GuardRailFence",  group = "RoadSafety",     nameVi = "Hàng rào chắn vỉa hè",  size = { 0.4, 1.4, 6.0 },  pivot = "BottomCenter", material = "PaintedSteel",       lod0Tris = 180,  lod1Tris = 72,  lod2Tris = 24,  collision = "Box",      behavior = "BendAndSnap",       hasDamagedVariant = true,  cities = { "Shanghai", "NewYork" } },
	{ id = "STR_17_Bollard",         group = "RoadSafety",     nameVi = "Cọc chống xe",          size = { 0.45, 1.2, 0.45 },pivot = "BottomCenter", material = "Steel_YellowStripe", lod0Tris = 96,   lod1Tris = 40,  lod2Tris = 16,  collision = "Cylinder", behavior = "BendAndSnap",       hasDamagedVariant = true,  cities = { "Shanghai", "NewYork" } },
	{ id = "STR_18_TrafficCamera",   group = "Utility",        nameVi = "Camera giao thông",     size = { 0.9, 1.2, 1.4 },  pivot = "WallMount",    material = "WhiteMetal_Lens",    lod0Tris = 210,  lod1Tris = 88,  lod2Tris = 28,  collision = "None",     behavior = "FlickerDrop",       hasDamagedVariant = true,  cities = { "Shanghai", "NewYork" } },
	{ id = "STR_19_GantryWayfinder", group = "Signage",        nameVi = "Bảng chỉ dẫn làn đường",size = { 16.0, 2.8, 0.8 }, pivot = "Center",       material = "GreenReflective",    lod0Tris = 320,  lod1Tris = 130, lod2Tris = 48,  collision = "Box",      behavior = "FlickerDrop",       hasDamagedVariant = true,  cities = { "Shanghai", "NewYork" } },
	{ id = "STR_20_StorefrontBay",   group = "Architecture",   nameVi = "Mặt tiền cửa hàng",     size = { 1.0, 4.2, 8.0 },  pivot = "BottomCenter", material = "Granite_WarmGlass",  lod0Tris = 460,  lod1Tris = 190, lod2Tris = 64,  collision = "Box",      behavior = "Shatter",           hasDamagedVariant = true,  cities = { "Shanghai", "NewYork" } },
	{ id = "STR_21_ShopAwning",      group = "Architecture",   nameVi = "Mái hiên cửa hàng",     size = { 2.2, 0.6, 6.4 },  pivot = "WallMount",    material = "CanvasFabric_Steel", lod0Tris = 180,  lod1Tris = 72,  lod2Tris = 24,  collision = "None",     behavior = "ScatterDebris",     hasDamagedVariant = true,  cities = { "Shanghai", "NewYork" } },
	{ id = "STR_22_NeonBillboard",   group = "Signage",        nameVi = "Đèn quảng cáo neon",    size = { 0.8, 12.0, 3.2 }, pivot = "WallMount",    material = "SteelFrame_Neon",    lod0Tris = 380,  lod1Tris = 150, lod2Tris = 48,  collision = "Box",      behavior = "FlickerDrop",       hasDamagedVariant = true,  cities = { "Shanghai", "NewYork" } },
	{ id = "STR_23_Bicycle",         group = "VehicleLight",   nameVi = "Xe đạp đô thị",         size = { 0.6, 1.1, 1.8 },  pivot = "BottomCenter", material = "PaintedTube",        lod0Tris = 280,  lod1Tris = 110, lod2Tris = 36,  collision = "None",     behavior = "KickLaunch",        hasDamagedVariant = true,  cities = { "Shanghai", "NewYork" } },
	{ id = "STR_24_ScooterMoto",     group = "VehicleLight",   nameVi = "Xe máy đô thị",         size = { 0.8, 1.2, 2.1 },  pivot = "BottomCenter", material = "GlossPaint_Rubber",  lod0Tris = 380,  lod1Tris = 150, lod2Tris = 48,  collision = "Box",      behavior = "KickLaunch",        hasDamagedVariant = true,  cities = { "Shanghai", "NewYork" } },
	{ id = "STR_25_SedanCar",        group = "Vehicle",        nameVi = "Ô tô con / Taxi",       size = { 2.3, 1.6, 4.9 },  pivot = "BottomCenter", material = "CarPaint_Glass",     lod0Tris = 1480, lod1Tris = 560, lod2Tris = 180, collision = "Box",      behavior = "CrushDeform",       hasDamagedVariant = true,  cities = { "Shanghai", "NewYork" } },
	{ id = "STR_26_BoxTruck",        group = "Vehicle",        nameVi = "Xe tải hàng",           size = { 2.7, 3.0, 8.2 },  pivot = "BottomCenter", material = "AluminumBox_Steel",  lod0Tris = 1620, lod1Tris = 620, lod2Tris = 210, collision = "Box",      behavior = "CrushDeform",       hasDamagedVariant = true,  cities = { "Shanghai", "NewYork" } },
	{ id = "STR_27_ContainerTruck",  group = "VehicleHeavy",   nameVi = "Xe đầu kéo container",  size = { 3.0, 3.6, 13.5 }, pivot = "BottomCenter", material = "CorrugatedSteel",    lod0Tris = 2100, lod1Tris = 820, lod2Tris = 260, collision = "Box",      behavior = "CrushDeform",       hasDamagedVariant = true,  cities = { "Shanghai", "NewYork" } },
	{ id = "STR_28_Ambulance",       group = "VehicleEmerg",   nameVi = "Xe cứu thương",         size = { 2.5, 2.5, 6.6 },  pivot = "BottomCenter", material = "WhiteRed_Lightbar",  lod0Tris = 1560, lod1Tris = 580, lod2Tris = 190, collision = "Box",      behavior = "CrushDeform",       hasDamagedVariant = true,  cities = { "Shanghai", "NewYork" } },
	{ id = "STR_29_FireTruck",       group = "VehicleEmerg",   nameVi = "Xe cứu hỏa có thang",   size = { 2.9, 3.3, 10.6 }, pivot = "BottomCenter", material = "FireRed_Chrome",     lod0Tris = 2240, lod1Tris = 880, lod2Tris = 280, collision = "Box",      behavior = "CrushDeform",       hasDamagedVariant = true,  cities = { "Shanghai", "NewYork" } },
	{ id = "STR_30_PoliceCruiser",   group = "VehicleEmerg",   nameVi = "Xe cảnh sát",           size = { 2.3, 1.7, 5.1 },  pivot = "BottomCenter", material = "DarkBlue_Lightbar",  lod0Tris = 1520, lod1Tris = 570, lod2Tris = 185, collision = "Box",      behavior = "CrushDeform",       hasDamagedVariant = true,  cities = { "Shanghai", "NewYork" } },
	{ id = "STR_31_DumpTruck",       group = "Construction",   nameVi = "Xe ben công trình",     size = { 3.0, 3.4, 8.8 },  pivot = "BottomCenter", material = "HazardYellowSteel",  lod0Tris = 1840, lod1Tris = 720, lod2Tris = 230, collision = "Box",      behavior = "CrushDeform",       hasDamagedVariant = true,  cities = { "Shanghai", "NewYork" } },
	{ id = "STR_32_Excavator",       group = "Construction",   nameVi = "Máy xúc thủy lực",      size = { 3.2, 3.8, 7.6 },  pivot = "BottomCenter", material = "HazardYellow_Track", lod0Tris = 2360, lod1Tris = 920, lod2Tris = 310, collision = "Box",      behavior = "CrushDeform",       hasDamagedVariant = true,  cities = { "Shanghai", "NewYork" } },
	{ id = "STR_33_TowerCrane",      group = "Construction",   nameVi = "Cần cẩu tháp",          size = { 38.0, 56.0, 6.0 },pivot = "BottomCenter", material = "LatticeSteelYellow", lod0Tris = 3400, lod1Tris = 1320,lod2Tris = 420, collision = "Box",      behavior = "ToppleDirectional", hasDamagedVariant = true,  cities = { "Shanghai", "NewYork" } },
	{ id = "STR_34_ShippingCont",    group = "Industrial",     nameVi = "Container 40ft",        size = { 2.8, 3.0, 12.2 }, pivot = "BottomCenter", material = "CorrugatedRustPaint",lod0Tris = 720,  lod1Tris = 280, lod2Tris = 96,  collision = "Box",      behavior = "KickLaunch",        hasDamagedVariant = true,  cities = { "Shanghai", "NewYork", "HaLong" } },
	{ id = "STR_35_Footbridge",      group = "Infrastructure", nameVi = "Cầu đi bộ trên cao",    size = { 42.0, 4.5, 4.2 }, pivot = "Center",       material = "SteelTruss_Glass",   lod0Tris = 1920, lod1Tris = 760, lod2Tris = 240, collision = "Box",      behavior = "FlickerDrop",       hasDamagedVariant = true,  cities = { "Shanghai", "NewYork" } },
	{ id = "STR_36_GuardBooth",      group = "Industrial",     nameVi = "Chốt bảo vệ / Kiosk",   size = { 3.2, 3.0, 3.2 },  pivot = "BottomCenter", material = "PaintedSteel_Glass", lod0Tris = 340,  lod1Tris = 140, lod2Tris = 48,  collision = "Box",      behavior = "Shatter",           hasDamagedVariant = true,  cities = { "Shanghai", "NewYork", "HaLong" } },
	{ id = "STR_37_TransformerSub",  group = "Power",          nameVi = "Trạm biến áp điện",     size = { 4.2, 3.4, 3.6 },  pivot = "BottomCenter", material = "IndustrialGreySteel",lod0Tris = 620,  lod1Tris = 250, lod2Tris = 88,  collision = "Box",      behavior = "SparkBlackout",     hasDamagedVariant = true,  cities = { "Shanghai", "NewYork" } },
	{ id = "STR_38_DieselGen",       group = "Power",          nameVi = "Máy phát điện dự phòng",size = { 2.4, 2.2, 4.8 },  pivot = "BottomCenter", material = "HazardSteel",        lod0Tris = 540,  lod1Tris = 210, lod2Tris = 76,  collision = "Box",      behavior = "SparkBlackout",     hasDamagedVariant = true,  cities = { "Shanghai", "NewYork", "HaLong" } },
	{ id = "STR_39_HVACVentDuct",    group = "Mechanical",     nameVi = "Ống thông gió HVAC",    size = { 3.6, 2.4, 4.2 },  pivot = "BottomCenter", material = "GalvanizedSheet",    lod0Tris = 380,  lod1Tris = 150, lod2Tris = 52,  collision = "Box",      behavior = "ScatterDebris",     hasDamagedVariant = true,  cities = { "Shanghai", "NewYork" } },
	{ id = "STR_40_StormDrain",      group = "RoadSurface",    nameVi = "Cống thoát nước vỉa hè",size = { 1.6, 0.15, 0.9 }, pivot = "BottomCenter", material = "CastIronGrate",      lod0Tris = 84,   lod1Tris = 32,  lod2Tris = 12,  collision = "None",     behavior = "CrackSurface",      hasDamagedVariant = false, cities = { "Shanghai", "NewYork" } },
} :: { StreetAssetSpec }

function StreetAssetCatalog070.count(): number
	return #StreetAssetCatalog070.ASSETS
end

function StreetAssetCatalog070.byId(id: string): StreetAssetSpec?
	for _, a in ipairs(StreetAssetCatalog070.ASSETS) do
		if a.id == id then return a end
	end
	return nil
end

function StreetAssetCatalog070.validateBudgets(maxLod0Tris: number?): (boolean, { string })
	local cap = maxLod0Tris or 10000
	local errs: { string } = {}
	local seen: { [string]: boolean } = {}
	for _, a in ipairs(StreetAssetCatalog070.ASSETS) do
		if seen[a.id] then table.insert(errs, "duplicate:" .. a.id) end
		seen[a.id] = true
		if a.lod0Tris > cap then table.insert(errs, "lod0_over_budget:" .. a.id) end
		if a.lod1Tris > a.lod0Tris or a.lod2Tris > a.lod1Tris then
			table.insert(errs, "lod_order_invalid:" .. a.id)
		end
	end
	return #errs == 0, errs
end

return StreetAssetCatalog070
