--!strict
-- TITAN SYNC ALPHA 0.8.0 — M11 ENVIRONMENTAL PROP PHYSICS (13 PROPS x 4 FORCE TIERS)
-- Differentiates material & kinetic response across Light / Medium / Heavy / Colossal impacts.
-- HARD RULE: NEVER make every prop explode! Each prop follows realistic physical deformation/failure.

local M = {}

export type PropKind =
	"UtilityPole"
	| "StreetLamp"
	| "Car"
	| "Bus"
	| "Hydrant"
	| "Sign"
	| "Concrete"
	| "Metal"
	| "Tree"
	| "BridgeSpan"
	| "Ship"
	| "Container"
	| "Asphalt"

export type ForceTier = "Light" | "Medium" | "Heavy" | "Colossal"

export type PropState = {
	id: string,
	kind: PropKind,
	position: Vector3,
	intact: boolean,
	damage: number, -- 0..100
	bendDeg: number,
	reactionTag: string,
	emitsVfx: string,
	exploded: boolean, -- MUST remain false for normal kinetic collisions!
}

M.ALL_PROP_KINDS = {
	"UtilityPole", "StreetLamp", "Car", "Bus", "Hydrant", "Sign",
	"Concrete", "Metal", "Tree", "BridgeSpan", "Ship", "Container", "Asphalt",
} :: { PropKind }

function M.classifyForce(impulse: number): ForceTier
	if impulse < 35 then return "Light" end
	if impulse < 110 then return "Medium" end
	if impulse < 260 then return "Heavy" end
	return "Colossal"
end

-- Exact physical behavior matrix (PropKind x ForceTier) — zero gratuitous explosions!
local REACTION_TABLE: { [PropKind]: { [ForceTier]: { tag: string, vfx: string, dmg: number, bend: number } } } = {
	UtilityPole = {
		Light = { tag = "WireSway", vfx = "None", dmg = 10, bend = 4 },
		Medium = { tag = "SteelBend", vfx = "ElectricSparks", dmg = 42, bend = 26 },
		Heavy = { tag = "SnapAndShortCircuit", vfx = "ElectricSparks", dmg = 85, bend = 78 },
		Colossal = { tag = "BaseShearArcFlash", vfx = "ElectricSparks", dmg = 100, bend = 90 },
	},
	StreetLamp = {
		Light = { tag = "LampFlicker", vfx = "None", dmg = 12, bend = 5 },
		Medium = { tag = "PoleTilt", vfx = "Glass", dmg = 48, bend = 32 },
		Heavy = { tag = "ToppleGlassShatter", vfx = "Glass", dmg = 90, bend = 85 },
		Colossal = { tag = "FlattenSnap", vfx = "ElectricSparks", dmg = 100, bend = 90 },
	},
	Car = {
		Light = { tag = "SuspensionBounceDent", vfx = "None", dmg = 15, bend = 0 },
		Medium = { tag = "DoorDentWindshieldCrack", vfx = "Glass", dmg = 45, bend = 8 },
		Heavy = { tag = "RoofCrushTumble", vfx = "Glass", dmg = 88, bend = 32 },
		Colossal = { tag = "FlattenSkidOilLeak", vfx = "Oil", dmg = 100, bend = 45 },
	},
	Bus = {
		Light = { tag = "ChassisRock", vfx = "None", dmg = 10, bend = 0 },
		Medium = { tag = "SideSkidTireMarks", vfx = "TireSkids", dmg = 38, bend = 6 },
		Heavy = { tag = "SidewaysFlipGlassBurst", vfx = "Glass", dmg = 82, bend = 88 },
		Colossal = { tag = "BuckledFrameSkid", vfx = "Metal", dmg = 100, bend = 90 },
	},
	Hydrant = {
		Light = { tag = "CastIronScuff", vfx = "None", dmg = 8, bend = 0 },
		Medium = { tag = "CapShearPressurizedSpray", vfx = "Water", dmg = 65, bend = 18 },
		Heavy = { tag = "FullRuptureWaterGeyser", vfx = "Water", dmg = 100, bend = 60 },
		Colossal = { tag = "BaseCrackFloodJet", vfx = "Water", dmg = 100, bend = 90 },
	},
	Sign = {
		Light = { tag = "PanelRattle", vfx = "None", dmg = 14, bend = 6 },
		Medium = { tag = "BracketBend", vfx = "Metal", dmg = 52, bend = 35 },
		Heavy = { tag = "TearOffDrop", vfx = "Metal", dmg = 92, bend = 80 },
		Colossal = { tag = "CrumpleLaunch", vfx = "ElectricSparks", dmg = 100, bend = 90 },
	},
	Concrete = {
		Light = { tag = "SurfaceScuff", vfx = "ConcreteDust", dmg = 10, bend = 0 },
		Medium = { tag = "HairlineCrackSpall", vfx = "ConcreteDust", dmg = 36, bend = 0 },
		Heavy = { tag = "ChunkFractureRebar", vfx = "ConcreteDust", dmg = 78, bend = 12 },
		Colossal = { tag = "PulverizeRubbleMound", vfx = "ConcreteDust", dmg = 100, bend = 24 },
	},
	Metal = {
		Light = { tag = "ScrapeSparks", vfx = "Metal", dmg = 8, bend = 2 },
		Medium = { tag = "PlateBuckle", vfx = "Metal", dmg = 34, bend = 18 },
		Heavy = { tag = "GirderTwistSparkShower", vfx = "Metal", dmg = 76, bend = 48 },
		Colossal = { tag = "ShearTearCollapse", vfx = "Metal", dmg = 100, bend = 82 },
	},
	Tree = {
		Light = { tag = "CanopyShakeLeafDrop", vfx = "None", dmg = 12, bend = 6 },
		Medium = { tag = "TrunkLeanBranchSnap", vfx = "None", dmg = 46, bend = 28 },
		Heavy = { tag = "RootUprootTopple", vfx = "ConcreteDust", dmg = 92, bend = 84 },
		Colossal = { tag = "SplinterClear", vfx = "ConcreteDust", dmg = 100, bend = 90 },
	},
	BridgeSpan = {
		Light = { tag = "DeckVibration", vfx = "None", dmg = 5, bend = 0 },
		Medium = { tag = "GuardrailCrushCracks", vfx = "ConcreteDust", dmg = 26, bend = 4 },
		Heavy = { tag = "SectionalSagCableSnap", vfx = "ConcreteDust", dmg = 72, bend = 24 },
		Colossal = { tag = "SectionalSpanDrop", vfx = "Shockwave", dmg = 100, bend = 65 },
	},
	Ship = {
		Light = { tag = "WaveRockFenderScuff", vfx = "Water", dmg = 8, bend = 5 },
		Medium = { tag = "RailingCrushHullDent", vfx = "Water", dmg = 36, bend = 16 },
		Heavy = { tag = "HullBreachSevereList", vfx = "Water", dmg = 80, bend = 42 },
		Colossal = { tag = "KeelSplitProgressiveSink", vfx = "Water", dmg = 100, bend = 68 },
	},
	Container = {
		Light = { tag = "CornerDentShift", vfx = "Metal", dmg = 12, bend = 0 },
		Medium = { tag = "HeavySlideFrictionSparks", vfx = "Metal", dmg = 40, bend = 6 },
		Heavy = { tag = "SideCrushDoorPop", vfx = "Metal", dmg = 78, bend = 22 },
		Colossal = { tag = "AccordionFlattenSkid", vfx = "Metal", dmg = 100, bend = 38 },
	},
	Asphalt = {
		Light = { tag = "TireAndFootScuff", vfx = "TireSkids", dmg = 6, bend = 0 },
		Medium = { tag = "RadialPavementCrack", vfx = "ConcreteDust", dmg = 32, bend = 0 },
		Heavy = { tag = "CraterHeaveSlabTilt", vfx = "ConcreteDust", dmg = 74, bend = 16 },
		Colossal = { tag = "UtilitySinkholeCollapse", vfx = "Steam", dmg = 100, bend = 34 },
	},
}

function M.new()
	local self: any = {
		props = {} :: { [string]: PropState },
		initial = {} :: { { id: string, kind: PropKind, position: Vector3 } },
		totalProcessed = 0,
	}

	function self.registerProp(s: any, id: string, kind: PropKind, pos: Vector3): PropState
		local st: PropState = {
			id = id,
			kind = kind,
			position = pos,
			intact = true,
			damage = 0,
			bendDeg = 0,
			reactionTag = "Intact",
			emitsVfx = "None",
			exploded = false,
		}
		s.props[id] = st
		table.insert(s.initial, { id = id, kind = kind, position = pos })
		return st
	end

	function self.hitProp(s: any, id: string, impulse: number): PropState?
		local st = s.props[id]
		if not st then return nil end
		local tier = M.classifyForce(impulse)
		local rule = REACTION_TABLE[st.kind][tier]
		st.damage = math.min(100, st.damage + rule.dmg)
		st.bendDeg = math.max(st.bendDeg, rule.bend)
		st.reactionTag = rule.tag
		st.emitsVfx = rule.vfx
		st.intact = (st.damage < 45)
		st.exploded = false -- strictly realistic physics, no arbitrary chain explosions!
		s.totalProcessed += 1
		return st
	end

	function self.resetAll(s: any)
		s.totalProcessed = 0
		for _, spec in ipairs(s.initial) do
			s.props[spec.id] = {
				id = spec.id,
				kind = spec.kind,
				position = spec.position,
				intact = true,
				damage = 0,
				bendDeg = 0,
				reactionTag = "Intact",
				emitsVfx = "None",
				exploded = false,
			}
		end
	end

	function self.destroy(s: any)
		table.clear(s.props)
		table.clear(s.initial)
	end

	return self
end

return M
