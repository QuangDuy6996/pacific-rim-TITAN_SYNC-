--!strict
-- TITAN SYNC ALPHA 0.8.0 — M08 SHANGHAI MODULAR ARCHITECTURE CATALOG (32 DISTINCT VARIANTS)
-- Covers Lujiazui, Huangpu Riverfront, The Bund, Shanghai Tower, Oriental Pearl, SWFC,
-- Nanpu Bridge (spiral + cable-stayed), commercial podiums, elevated expressways, alleys,
-- piers, riverside parks, tunnels, parking decks, construction cranes, and original signage.

local M = {}

export type ShanghaiZone = "Lujiazui" | "TheBund" | "Huangpu" | "NanpuBridge" | "CommercialStreet" | "ElevatedCorridor" | "WaterfrontDock"
export type MaterialClass = "Glass" | "Steel" | "Stone" | "Concrete" | "Brick" | "Office"

export type ModularSpec = {
	id: string,
	name: string,
	zone: ShanghaiZone,
	category: string,
	width: number,
	depth: number,
	height: number,
	facadeDepthLayers: number,
	hasPodium: boolean,
	hasRooftopHVAC: boolean,
	hasOriginalSignage: boolean,
	materialClass: MaterialClass,
	destructible: boolean,
	lod0TrisBudget: number,
	lod2TrisBudget: number,
}

M.CATALOG = {
	-- Iconic Landmarks (1..5)
	{ id = "SH01_ShanghaiTower", name = "Shanghai Twisted Supertall", zone = "Lujiazui", category = "Landmark", width = 46, depth = 46, height = 278, facadeDepthLayers = 4, hasPodium = true, hasRooftopHVAC = true, hasOriginalSignage = false, materialClass = "Glass", destructible = false, lod0TrisBudget = 3200, lod2TrisBudget = 480 },
	{ id = "SH02_OrientalPearl", name = "Oriental Pearl Tri-Sphere Tower", zone = "Lujiazui", category = "Landmark", width = 40, depth = 40, height = 242, facadeDepthLayers = 4, hasPodium = true, hasRooftopHVAC = false, hasOriginalSignage = false, materialClass = "Steel", destructible = false, lod0TrisBudget = 3600, lod2TrisBudget = 520 },
	{ id = "SH03_SWFC", name = "World Financial Trapezoid Tower", zone = "Lujiazui", category = "Landmark", width = 42, depth = 42, height = 248, facadeDepthLayers = 4, hasPodium = true, hasRooftopHVAC = true, hasOriginalSignage = false, materialClass = "Glass", destructible = false, lod0TrisBudget = 2400, lod2TrisBudget = 380 },
	{ id = "SH04_JinMao", name = "Jin Mao Pagoda Stepped Tower", zone = "Lujiazui", category = "Landmark", width = 38, depth = 38, height = 216, facadeDepthLayers = 4, hasPodium = true, hasRooftopHVAC = true, hasOriginalSignage = false, materialClass = "Steel", destructible = false, lod0TrisBudget = 2800, lod2TrisBudget = 420 },
	{ id = "SH05_NanpuSpiral", name = "Nanpu Bridge Spiral Approach & Cable Span", zone = "NanpuBridge", category = "Bridge", width = 94, depth = 160, height = 68, facadeDepthLayers = 3, hasPodium = false, hasRooftopHVAC = false, hasOriginalSignage = true, materialClass = "Steel", destructible = true, lod0TrisBudget = 2600, lod2TrisBudget = 460 },

	-- Lujiazui & Financial Highrises (6..12)
	{ id = "SH06_CurtainFinA", name = "Lujiazui Twin-Fin Curtain Tower", zone = "Lujiazui", category = "Highrise", width = 32, depth = 28, height = 132, facadeDepthLayers = 3, hasPodium = true, hasRooftopHVAC = true, hasOriginalSignage = true, materialClass = "Glass", destructible = true, lod0TrisBudget = 1400, lod2TrisBudget = 240 },
	{ id = "SH07_CantileverOffice", name = "Pudong Cantilever Sky-Lobby Tower", zone = "Lujiazui", category = "Highrise", width = 34, depth = 30, height = 118, facadeDepthLayers = 3, hasPodium = true, hasRooftopHVAC = true, hasOriginalSignage = true, materialClass = "Office", destructible = true, lod0TrisBudget = 1350, lod2TrisBudget = 220 },
	{ id = "SH08_DiagonalBrace", name = "Diagrid Steel Bank Tower", zone = "Lujiazui", category = "Highrise", width = 30, depth = 30, height = 144, facadeDepthLayers = 4, hasPodium = true, hasRooftopHVAC = true, hasOriginalSignage = false, materialClass = "Steel", destructible = true, lod0TrisBudget = 1550, lod2TrisBudget = 260 },
	{ id = "SH09_TerraceHotel", name = "Stepped Glass Riverfront Hotel", zone = "Lujiazui", category = "Highrise", width = 36, depth = 26, height = 98, facadeDepthLayers = 3, hasPodium = true, hasRooftopHVAC = true, hasOriginalSignage = true, materialClass = "Glass", destructible = true, lod0TrisBudget = 1200, lod2TrisBudget = 210 },
	{ id = "SH10_MediaScreenTower", name = "Pudong LED Media Facade Tower", zone = "Lujiazui", category = "Highrise", width = 28, depth = 24, height = 108, facadeDepthLayers = 3, hasPodium = true, hasRooftopHVAC = true, hasOriginalSignage = true, materialClass = "Office", destructible = true, lod0TrisBudget = 1180, lod2TrisBudget = 200 },
	{ id = "SH11_ResidentialSlabA", name = "High-Density Residential Twin Slab", zone = "CommercialStreet", category = "Residential", width = 34, depth = 18, height = 84, facadeDepthLayers = 3, hasPodium = true, hasRooftopHVAC = true, hasOriginalSignage = false, materialClass = "Concrete", destructible = true, lod0TrisBudget = 1100, lod2TrisBudget = 180 },
	{ id = "SH12_ResidentialBalcony", name = "Recessed-Balcony Apartment Tower", zone = "CommercialStreet", category = "Residential", width = 26, depth = 22, height = 74, facadeDepthLayers = 3, hasPodium = true, hasRooftopHVAC = true, hasOriginalSignage = true, materialClass = "Concrete", destructible = true, lod0TrisBudget = 1050, lod2TrisBudget = 175 },

	-- The Bund Neoclassical & Heritage Riverfront (13..17)
	{ id = "SH13_BundClockHall", name = "Bund Granite Clocktower Customs House", zone = "TheBund", category = "Heritage", width = 38, depth = 24, height = 56, facadeDepthLayers = 4, hasPodium = true, hasRooftopHVAC = false, hasOriginalSignage = false, materialClass = "Stone", destructible = true, lod0TrisBudget = 1600, lod2TrisBudget = 280 },
	{ id = "SH14_BundDomeBank", name = "Bund Copper-Dome Neoclassical Bank", zone = "TheBund", category = "Heritage", width = 34, depth = 24, height = 44, facadeDepthLayers = 4, hasPodium = true, hasRooftopHVAC = false, hasOriginalSignage = false, materialClass = "Stone", destructible = true, lod0TrisBudget = 1480, lod2TrisBudget = 260 },
	{ id = "SH15_BundColonnade", name = "Bund Arched Colonnade Block", zone = "TheBund", category = "Heritage", width = 30, depth = 22, height = 38, facadeDepthLayers = 3, hasPodium = true, hasRooftopHVAC = true, hasOriginalSignage = false, materialClass = "Stone", destructible = true, lod0TrisBudget = 1220, lod2TrisBudget = 220 },
	{ id = "SH16_BundPromenadeWall", name = "Huangpu Floodwall & Viewing Terrace", zone = "TheBund", category = "Waterfront", width = 64, depth = 16, height = 9, facadeDepthLayers = 2, hasPodium = false, hasRooftopHVAC = false, hasOriginalSignage = true, materialClass = "Stone", destructible = true, lod0TrisBudget = 420, lod2TrisBudget = 90 },
	{ id = "SH17_BundArtDecoHotel", name = "Art-Deco Pyramid-Roof Heritage Hotel", zone = "TheBund", category = "Heritage", width = 32, depth = 28, height = 64, facadeDepthLayers = 4, hasPodium = true, hasRooftopHVAC = true, hasOriginalSignage = true, materialClass = "Stone", destructible = true, lod0TrisBudget = 1420, lod2TrisBudget = 240 },

	-- Commercial Podiums, Streets & Alleys (18..23)
	{ id = "SH18_RetailPodiumA", name = "Multi-Tier Glass Commercial Mall Podium", zone = "CommercialStreet", category = "Podium", width = 44, depth = 32, height = 22, facadeDepthLayers = 3, hasPodium = true, hasRooftopHVAC = true, hasOriginalSignage = true, materialClass = "Glass", destructible = true, lod0TrisBudget = 980, lod2TrisBudget = 170 },
	{ id = "SH19_CornerArcade", name = "Street-Corner Illuminated Arcade Block", zone = "CommercialStreet", category = "Podium", width = 26, depth = 26, height = 28, facadeDepthLayers = 3, hasPodium = true, hasRooftopHVAC = true, hasOriginalSignage = true, materialClass = "Office", destructible = true, lod0TrisBudget = 860, lod2TrisBudget = 150 },
	{ id = "SH20_ShikumenAlley", name = "Narrow Brick Commercial Alley Row", zone = "CommercialStreet", category = "Alley", width = 24, depth = 16, height = 16, facadeDepthLayers = 3, hasPodium = false, hasRooftopHVAC = true, hasOriginalSignage = true, materialClass = "Brick", destructible = true, lod0TrisBudget = 780, lod2TrisBudget = 140 },
	{ id = "SH21_PedestrianSkybridge", name = "Glazed Commercial Overpass Skybridge", zone = "CommercialStreet", category = "Infrastructure", width = 36, depth = 8, height = 16, facadeDepthLayers = 3, hasPodium = false, hasRooftopHVAC = false, hasOriginalSignage = true, materialClass = "Glass", destructible = true, lod0TrisBudget = 540, lod2TrisBudget = 110 },
	{ id = "SH22_NeonSignFrame", name = "Original TITAN SYNC Vertical Holo-Billboard", zone = "CommercialStreet", category = "Signage", width = 6, depth = 12, height = 24, facadeDepthLayers = 2, hasPodium = false, hasRooftopHVAC = false, hasOriginalSignage = true, materialClass = "Steel", destructible = true, lod0TrisBudget = 320, lod2TrisBudget = 72 },
	{ id = "SH23_ParkingDeck", name = "Multi-Level Spiral Concrete Parking Deck", zone = "CommercialStreet", category = "Parking", width = 34, depth = 28, height = 24, facadeDepthLayers = 3, hasPodium = false, hasRooftopHVAC = true, hasOriginalSignage = true, materialClass = "Concrete", destructible = true, lod0TrisBudget = 920, lod2TrisBudget = 165 },

	-- Elevated Expressways, Tunnels, Parks, Piers & Construction (24..32)
	{ id = "SH24_YananViaductSpan", name = "Blue-LED Elevated Expressway Viaduct Span", zone = "ElevatedCorridor", category = "Highway", width = 24, depth = 48, height = 16, facadeDepthLayers = 3, hasPodium = false, hasRooftopHVAC = false, hasOriginalSignage = true, materialClass = "Concrete", destructible = true, lod0TrisBudget = 740, lod2TrisBudget = 135 },
	{ id = "SH25_InterchangeRamp", name = "Curved Elevated On-Ramp Pier", zone = "ElevatedCorridor", category = "Highway", width = 18, depth = 42, height = 14, facadeDepthLayers = 2, hasPodium = false, hasRooftopHVAC = false, hasOriginalSignage = true, materialClass = "Concrete", destructible = true, lod0TrisBudget = 620, lod2TrisBudget = 120 },
	{ id = "SH26_CrossRiverTunnel", name = "Huangpu Cross-River Tunnel Portal", zone = "ElevatedCorridor", category = "Tunnel", width = 28, depth = 26, height = 12, facadeDepthLayers = 3, hasPodium = false, hasRooftopHVAC = true, hasOriginalSignage = true, materialClass = "Concrete", destructible = true, lod0TrisBudget = 680, lod2TrisBudget = 130 },
	{ id = "SH27_RiverParkPlaza", name = "Lujiazui Riverside Pocket Park & Canopy", zone = "Huangpu", category = "Park", width = 36, depth = 30, height = 10, facadeDepthLayers = 2, hasPodium = false, hasRooftopHVAC = false, hasOriginalSignage = false, materialClass = "Stone", destructible = true, lod0TrisBudget = 520, lod2TrisBudget = 110 },
	{ id = "SH28_FerryPier", name = "Huangpu Commuter Ferry Terminal Pier", zone = "WaterfrontDock", category = "Pier", width = 34, depth = 22, height = 14, facadeDepthLayers = 3, hasPodium = false, hasRooftopHVAC = true, hasOriginalSignage = true, materialClass = "Steel", destructible = true, lod0TrisBudget = 820, lod2TrisBudget = 155 },
	{ id = "SH29_ContainerGantry", name = "Port Ship-to-Shore Container Gantry Crane", zone = "WaterfrontDock", category = "Port", width = 22, depth = 46, height = 52, facadeDepthLayers = 3, hasPodium = false, hasRooftopHVAC = false, hasOriginalSignage = true, materialClass = "Steel", destructible = true, lod0TrisBudget = 1120, lod2TrisBudget = 210 },
	{ id = "SH30_ConstructionCore", name = "Highrise Under-Construction Steel Core & Crane", zone = "Lujiazui", category = "Construction", width = 28, depth = 28, height = 96, facadeDepthLayers = 4, hasPodium = false, hasRooftopHVAC = false, hasOriginalSignage = true, materialClass = "Steel", destructible = true, lod0TrisBudget = 1340, lod2TrisBudget = 240 },
	{ id = "SH31_RooftopMechPack", name = "Industrial Rooftop HVAC, Chillers & Helipad", zone = "Lujiazui", category = "Rooftop", width = 24, depth = 24, height = 8, facadeDepthLayers = 3, hasPodium = false, hasRooftopHVAC = true, hasOriginalSignage = false, materialClass = "Steel", destructible = true, lod0TrisBudget = 640, lod2TrisBudget = 120 },
	{ id = "SH32_CargoBarge", name = "Huangpu Bulk Container Barge", zone = "Huangpu", category = "Maritime", width = 14, depth = 44, height = 11, facadeDepthLayers = 2, hasPodium = false, hasRooftopHVAC = false, hasOriginalSignage = false, materialClass = "Steel", destructible = true, lod0TrisBudget = 690, lod2TrisBudget = 130 },
} :: { ModularSpec }

function M.count(): number
	return #M.CATALOG
end

function M.getById(id: string): ModularSpec?
	for _, spec in ipairs(M.CATALOG) do
		if spec.id == id then
			return spec
		end
	end
	return nil
end

function M.getByZone(zone: ShanghaiZone): { ModularSpec }
	local out = {}
	for _, spec in ipairs(M.CATALOG) do
		if spec.zone == zone then
			table.insert(out, spec)
		end
	end
	return out
end

function M.toClaudeBlocksFormat(placements: { { specId: string, cx: number, cz: number } }): { { id: string, cx: number, cz: number, sx: number, sz: number, sy: number, materialClass: string, destructible: boolean } }
	-- 1:1 compatible with Claude TITAN_MASTER060 src/shared/Blocks.luau B.from(buildings)!
	local out = {}
	for i, p in ipairs(placements) do
		local spec = M.getById(p.specId)
		if spec then
			table.insert(out, {
				id = string.format("%s_%02d", spec.id, i),
				cx = p.cx,
				cz = p.cz,
				sx = spec.width,
				sz = spec.depth,
				sy = spec.height,
				materialClass = spec.materialClass,
				destructible = spec.destructible,
			})
		end
	end
	return out
end

return M
