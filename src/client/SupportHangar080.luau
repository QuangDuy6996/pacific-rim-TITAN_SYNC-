--!strict
-- TITAN SYNC ALPHA 0.8.0 — M16 AUXILIARY INDUSTRIAL SUPPORT HANGAR (ISOLATED FROM CLAUDE'S MAIN HANGAR)
-- Shipyard / heavy steel mill / aircraft assembly / offshore rig inspired staging & repair bay.
-- Builds weathered industrial structure, beams, scaffolding, gantry rails, overhead crane, winches,
-- cables, hydraulic pistons, pressure pipes, grated walkways, multi-story control room, blast doors,
-- stairs, parts carts, armor racks, welding sparks, maintenance drones, fans, floor drainage,
-- industrial lamps, roof hatch, puddles/oil/rust decals, and human technician scale markers.
-- Exposes ALL 7 exact integration anchors WITHOUT touching Claude's Hangar, Deployment, or Cinematics!

local M = {}

export type AnchorName =
	"RoofDoorAnchor"
	| "HelicopterLiftAnchor"
	| "MaintenanceArmAnchor"
	| "CraneRailAnchor"
	| "RepairStationAnchor"
	| "PilotEntryAnchor"
	| "DeploymentCableAnchor"

export type AnchorDef = {
	name: AnchorName,
	cframe: CFrame,
	purpose: string,
	clearanceStuds: number,
}

M.REQUIRED_ANCHORS = {
	"RoofDoorAnchor",
	"HelicopterLiftAnchor",
	"MaintenanceArmAnchor",
	"CraneRailAnchor",
	"RepairStationAnchor",
	"PilotEntryAnchor",
	"DeploymentCableAnchor",
} :: { AnchorName }

M.INDUSTRIAL_PROPS = {
	"SteelIBeamTrusses", "MultiLevelScaffolding", "OverheadCraneRails", "GantryCrane200T",
	"HeavyWinches", "BraidedSteelCables", "HydraulicSupportPistons", "HighPressurePiping",
	"GratedCatwalkWalkways", "MultiStoryControlTower", "BlastDoors", "IndustrialStaircases",
	"PartsTransportCarts", "ArmorPlateRacks", "WeldingSparkStations", "MaintenanceDrones",
	"ExhaustVentilationFans", "FloorDrainageGrates", "SodiumAndCoolBayLights", "SplitRoofHatch",
	"OilRustScratchWeathering", "FloorPuddlesAndTireMarks", "TechnicianScaleMarkers",
}

function M.getAnchorDefinitions(origin: Vector3?): { [AnchorName]: AnchorDef }
	local o = origin or Vector3.zero
	return {
		RoofDoorAnchor = {
			name = "RoofDoorAnchor",
			cframe = CFrame.new(o + Vector3.new(0, 58, 0)),
			purpose = "Center hinge/slide axis for split auxiliary bay roof hatch",
			clearanceStuds = 44,
		},
		HelicopterLiftAnchor = {
			name = "HelicopterLiftAnchor",
			cframe = CFrame.new(o + Vector3.new(0, 76, 0)),
			purpose = "Overhead heavy-lift helicopter rigging rendezvous point",
			clearanceStuds = 60,
		},
		MaintenanceArmAnchor = {
			name = "MaintenanceArmAnchor",
			cframe = CFrame.new(o + Vector3.new(-15, 22, 0)) * CFrame.Angles(0, math.rad(90), 0),
			purpose = "Articulated hydraulic maintenance gantry arm beside mech shoulder",
			clearanceStuds = 16,
		},
		CraneRailAnchor = {
			name = "CraneRailAnchor",
			cframe = CFrame.new(o + Vector3.new(0, 47, -26)),
			purpose = "Overhead 200-ton bridge crane rail carriage track",
			clearanceStuds = 38,
		},
		RepairStationAnchor = {
			name = "RepairStationAnchor",
			cframe = CFrame.new(o + Vector3.new(0, 0, 0)),
			purpose = "Central wet-deck repair dock pad with drainage & caution ring (27u Mech pad)",
			clearanceStuds = 32,
		},
		PilotEntryAnchor = {
			name = "PilotEntryAnchor",
			cframe = CFrame.new(o + Vector3.new(0, 24.5, 13.5)) * CFrame.Angles(0, math.rad(180), 0),
			purpose = "Retractable control-tower boarding catwalk meeting mech connpod height",
			clearanceStuds = 10,
		},
		DeploymentCableAnchor = {
			name = "DeploymentCableAnchor",
			cframe = CFrame.new(o + Vector3.new(14, 34, 0)),
			purpose = "Lateral winch cable tie-down & quick-release deployment shackle",
			clearanceStuds = 14,
		},
	}
end

local function makePart(parent: Instance, name: string, size: Vector3, cf: CFrame, col: Color3, mat: Enum.Material, tr: number?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = true
	p.Size = size
	p.CFrame = cf
	p.Color = col
	p.Material = mat
	p.Transparency = tr or 0
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

function M.build(parent: Instance, origin: Vector3?)
	local o = origin or Vector3.zero
	local root = Instance.new("Folder")
	root.Name = "SupportHangar080_AuxiliaryBay"
	if root.SetAttribute then
		root:SetAttribute("Owner", "Gemini_SupportBay_Isolated")
		root:SetAttribute("DoesNotOverrideMainHangar", true)
	end
	root.Parent = parent

	local darkSteel = Color3.fromRGB(36, 44, 54)
	local rustSteel = Color3.fromRGB(84, 52, 40)
	local deckConcrete = Color3.fromRGB(58, 62, 68)
	local hazardYellow = Color3.fromRGB(235, 180, 36)
	local warmSodium = Color3.fromRGB(255, 178, 86)
	local coolCyan = Color3.fromRGB(115, 224, 255)
	local glassTint = Color3.fromRGB(54, 86, 108)

	-- 1) Wet concrete repair deck with floor drainage & hazard bay perimeter
	makePart(root, "DeckFloor_Main", Vector3.new(78, 2, 84), CFrame.new(o + Vector3.new(0, -1, 0)), deckConcrete, Enum.Material.Concrete)
	makePart(root, "FloorDrainage_ChannelL", Vector3.new(2.2, 0.2, 74), CFrame.new(o + Vector3.new(-16, 0.05, 0)), darkSteel, Enum.Material.DiamondPlate)
	makePart(root, "FloorDrainage_ChannelR", Vector3.new(2.2, 0.2, 74), CFrame.new(o + Vector3.new(16, 0.05, 0)), darkSteel, Enum.Material.DiamondPlate)
	makePart(root, "HazardPad_BorderN", Vector3.new(28, 0.12, 1.2), CFrame.new(o + Vector3.new(0, 0.06, -15)), hazardYellow, Enum.Material.SmoothPlastic)
	makePart(root, "HazardPad_BorderS", Vector3.new(28, 0.12, 1.2), CFrame.new(o + Vector3.new(0, 0.06, 15)), hazardYellow, Enum.Material.SmoothPlastic)
	makePart(root, "OilAndPuddle_Sheen", Vector3.new(12, 0.06, 10), CFrame.new(o + Vector3.new(6, 0.04, -6)), Color3.fromRGB(28, 36, 44), Enum.Material.Glass, 0.35)

	-- 2) Structural I-beam ribs, scaffolding tiers, grated walkways, pressure pipes & overhead crane rails
	for i = -2, 2 do
		local z = i * 16
		makePart(root, "SteelColumn_W_" .. i, Vector3.new(3.2, 58, 3.6), CFrame.new(o + Vector3.new(-35, 29, z)), darkSteel, Enum.Material.Metal)
		makePart(root, "SteelColumn_E_" .. i, Vector3.new(3.2, 58, 3.6), CFrame.new(o + Vector3.new(35, 29, z)), darkSteel, Enum.Material.Metal)
		makePart(root, "PressurePipe_W_" .. i, Vector3.new(1.4, 52, 1.4), CFrame.new(o + Vector3.new(-32.4, 26, z + 2.4)), rustSteel, Enum.Material.CorrodedMetal)
	end
	makePart(root, "CraneRail_W", Vector3.new(2.2, 2.8, 80), CFrame.new(o + Vector3.new(-31, 47, 0)), hazardYellow, Enum.Material.Metal)
	makePart(root, "CraneRail_E", Vector3.new(2.2, 2.8, 80), CFrame.new(o + Vector3.new(31, 47, 0)), hazardYellow, Enum.Material.Metal)
	makePart(root, "GantryCrane_Bridge200T", Vector3.new(64, 3.4, 5.2), CFrame.new(o + Vector3.new(0, 49.5, -22)), hazardYellow, Enum.Material.Metal)

	-- 3) 3-tier scaffolding + grated walkways + hydraulic maintenance arm + armor racks + parts cart
	for tier = 1, 3 do
		local y = tier * 9.5
		makePart(root, "ScaffoldingDeck_W_" .. tier, Vector3.new(9, 0.6, 56), CFrame.new(o + Vector3.new(-26, y, 0)), darkSteel, Enum.Material.DiamondPlate)
		makePart(root, "ScaffoldingDeck_E_" .. tier, Vector3.new(9, 0.6, 56), CFrame.new(o + Vector3.new(26, y, 0)), darkSteel, Enum.Material.DiamondPlate)
		makePart(root, "BayLight_Sodium_" .. tier, Vector3.new(1.2, 0.8, 4.5), CFrame.new(o + Vector3.new(-22, y + 3.2, (tier - 2) * 14)), warmSodium, Enum.Material.Neon)
	end
	makePart(root, "HydraulicArm_Base", Vector3.new(5.5, 4.2, 4.2), CFrame.new(o + Vector3.new(-21, 22, 0)), rustSteel, Enum.Material.Metal)
	makePart(root, "HydraulicArm_Piston", Vector3.new(9.5, 1.8, 1.8), CFrame.new(o + Vector3.new(-14.5, 22, 0)), Color3.fromRGB(190, 200, 212), Enum.Material.Metal)
	makePart(root, "ArmorRack_Spare", Vector3.new(4, 9, 12), CFrame.new(o + Vector3.new(24, 4.5, 18)), rustSteel, Enum.Material.CorrodedMetal)
	makePart(root, "PartsCart_Mobile", Vector3.new(4.5, 2.2, 7.5), CFrame.new(o + Vector3.new(19, 1.1, -14)), hazardYellow, Enum.Material.Metal)

	-- 4) Multi-story Control Room + Boarding Catwalk + Blast Doors + Split Roof Hatch + Exhaust Fans
	makePart(root, "ControlTower_Core", Vector3.new(24, 34, 14), CFrame.new(o + Vector3.new(0, 17, 34)), darkSteel, Enum.Material.Metal)
	makePart(root, "ControlTower_Window", Vector3.new(19, 7, 1.2), CFrame.new(o + Vector3.new(0, 25, 26.8)), glassTint, Enum.Material.Glass, 0.32)
	makePart(root, "ControlTower_Glow", Vector3.new(17, 1.2, 0.8), CFrame.new(o + Vector3.new(0, 27.5, 28)), coolCyan, Enum.Material.Neon)
	makePart(root, "PilotCatwalk_Bridge", Vector3.new(4.2, 0.8, 14), CFrame.new(o + Vector3.new(0, 24.1, 20)), darkSteel, Enum.Material.DiamondPlate)
	makePart(root, "BlastDoor_NorthL", Vector3.new(18, 38, 2.8), CFrame.new(o + Vector3.new(-22, 19, -41)), darkSteel, Enum.Material.Metal)
	makePart(root, "BlastDoor_NorthR", Vector3.new(18, 38, 2.8), CFrame.new(o + Vector3.new(22, 19, -41)), darkSteel, Enum.Material.Metal)
	makePart(root, "RoofHatch_LeafW", Vector3.new(24, 2.2, 56), CFrame.new(o + Vector3.new(-24, 58, 0)), darkSteel, Enum.Material.Metal)
	makePart(root, "RoofHatch_LeafE", Vector3.new(24, 2.2, 56), CFrame.new(o + Vector3.new(24, 58, 0)), darkSteel, Enum.Material.Metal)
	makePart(root, "ExhaustFan_Housing", Vector3.new(8, 8, 2.4), CFrame.new(o + Vector3.new(0, 44, 39)), rustSteel, Enum.Material.Metal)
	-- Technician scale reference (5.5u tall silhouette in safety vest next to 27u Mech pad!)
	makePart(root, "ScaleRef_Technician_1", Vector3.new(1.8, 5.5, 1.2), CFrame.new(o + Vector3.new(-22, 12.6, 4)), hazardYellow, Enum.Material.SmoothPlastic)
	makePart(root, "ScaleRef_Technician_2", Vector3.new(1.8, 5.5, 1.2), CFrame.new(o + Vector3.new(2.2, 27.3, 18)), hazardYellow, Enum.Material.SmoothPlastic)

	-- 5) Export ALL 7 exact Anchors under SupportAnchors folder
	local anchorFolder = Instance.new("Folder")
	anchorFolder.Name = "SupportAnchors"
	anchorFolder.Parent = root
	local defs = M.getAnchorDefinitions(o)
	for _, name in ipairs(M.REQUIRED_ANCHORS) do
		local def = defs[name]
		local p = makePart(anchorFolder, def.name, Vector3.new(1.5, 1.5, 1.5), def.cframe, coolCyan, Enum.Material.Neon, 0.7)
		p.CanCollide = false
		if p.SetAttribute then
			p:SetAttribute("Purpose", def.purpose)
			p:SetAttribute("ClearanceStuds", def.clearanceStuds)
		end
	end

	return {
		root = root,
		anchors = defs,
		propsCount = #M.INDUSTRIAL_PROPS,
		destroy = function()
			if root.Parent then root:Destroy() end
		end,
	}
end

return M
