--!strict
-- TITAN SYNC — WORLD050 LIVING CITIES & VEHICLE DESTRUCTION (M15 & M17)
-- VehiclePool.luau: Pre-allocated Pool of up to 110 Urban & Maritime Vehicles (16 Distinct Types!)
-- Includes authentic VehicleDamage:
--   - Intact -> Crushed/Deformed (squashed chassis, collapsed suspension, shattered dark glass, smoke)
--   - Only high-impulse fuel-tank hits (~20% deterministic threshold) ignite localized fire/explosion — NEVER every car!
-- ZERO runtime Instance.new after new()!

local VehiclePool = {}

export type VehicleType =
	"Sedan"
	| "SUV"
	| "Taxi"
	| "Truck"
	| "ContainerTruck"
	| "Bus"
	| "FireTruck"
	| "Ambulance"
	| "Police"
	| "Military"
	| "Motorbike"
	| "CargoShip"
	| "CruiseBoat"
	| "Speedboat"
	| "FishingBoat"
	| "RescueHeli"

export type DamageState = "Intact" | "Crumpled" | "WreckedFire"

export type VehicleSlot = {
	id: number,
	kind: VehicleType,
	active: boolean,
	damage: DamageState,
	body: Part,
	cabin: Part,
	headLamp: Part,
	tailLamp: Part,
	baseLen: number,
	baseWidth: number,
	baseHeight: number,
	x: number,
	y: number,
	z: number,
	yaw: number,
	velX: number,
	velZ: number,
	laneId: string,
	posAlong: number,
	speed: number,
	maxSpeed: number,
	fireTimer: number,
	bobPhase: number,
	shakenTimer: number,
}

export type PoolHandle = {
	slots: { VehicleSlot },
	root: Folder,
	ApplyCrush: (self: PoolHandle, slot: VehicleSlot, impactStrength: number, dirX: number, dirZ: number) -> boolean,
	ApplyVibration: (self: PoolHandle, x: number, z: number, radius: number) -> number,
	ResetAll: (self: PoolHandle) -> (),
	Destroy: (self: PoolHandle) -> (),
	GetDamageStats: (self: PoolHandle) -> { intact: number, crumpled: number, fireWrecks: number },
}

local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromHex

local SPECS: { [VehicleType]: { l: number, w: number, h: number, col: Color3, cabCol: Color3, emerg: boolean } } = {
	Sedan = { l = 4.2, w = 1.85, h = 1.35, col = rgb("687a8c"), cabCol = rgb("1e2a36"), emerg = false },
	SUV = { l = 4.6, w = 2.00, h = 1.60, col = rgb("26303c"), cabCol = rgb("18222c"), emerg = false },
	Taxi = { l = 4.3, w = 1.85, h = 1.38, col = rgb("e8b218"), cabCol = rgb("1d2732"), emerg = false },
	Truck = { l = 7.8, w = 2.45, h = 2.65, col = rgb("8c96a0"), cabCol = rgb("334455"), emerg = false },
	ContainerTruck = { l = 12.0, w = 2.60, h = 3.10, col = rgb("b44830"), cabCol = rgb("253445"), emerg = false },
	Bus = { l = 10.2, w = 2.55, h = 2.75, col = rgb("225cb0"), cabCol = rgb("dbe6f2"), emerg = false },
	FireTruck = { l = 9.6, w = 2.55, h = 2.85, col = rgb("c8201e"), cabCol = rgb("f0f4f8"), emerg = true },
	Ambulance = { l = 6.2, w = 2.25, h = 2.25, col = rgb("edf2f7"), cabCol = rgb("d42424"), emerg = true },
	Police = { l = 4.5, w = 1.90, h = 1.42, col = rgb("1b2b42"), cabCol = rgb("edf2f7"), emerg = true },
	Military = { l = 6.8, w = 2.45, h = 2.35, col = rgb("3b4a3e"), cabCol = rgb("28342b"), emerg = true },
	Motorbike = { l = 2.1, w = 0.85, h = 1.05, col = rgb("c84a20"), cabCol = rgb("1c222a"), emerg = false },
	CargoShip = { l = 38.0, w = 9.5, h = 5.5, col = rgb("3a4a5a"), cabCol = rgb("d0dce8"), emerg = false },
	CruiseBoat = { l = 15.0, w = 4.2, h = 3.8, col = rgb("edf0f4"), cabCol = rgb("966238"), emerg = false },
	Speedboat = { l = 6.4, w = 2.2, h = 1.4, col = rgb("e2edf5"), cabCol = rgb("2268a8"), emerg = false },
	FishingBoat = { l = 7.8, w = 2.4, h = 1.6, col = rgb("5c3a22"), cabCol = rgb("26588c"), emerg = false },
	RescueHeli = { l = 9.2, w = 2.6, h = 2.4, col = rgb("d95a1e"), cabCol = rgb("22303c"), emerg = true },
}

local function makeP(parent: Instance, name: string, sz: Vector3, col: Color3, mat: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = mat or Enum.Material.Metal
	p.Color = col
	p.Size = sz
	p.CFrame = F(0, -400, 0)
	p.Transparency = 1
	p.Parent = parent
	return p
end

function VehiclePool.PoseSlot(slot: VehicleSlot)
	if not slot.active then
		slot.body.Transparency = 1
		slot.cabin.Transparency = 1
		slot.headLamp.Transparency = 1
		slot.tailLamp.Transparency = 1
		return
	end
	local squash = if slot.damage == "Intact" then 1.0 else 0.44
	local roll = if slot.damage == "Intact" then (if slot.shakenTimer > 0 then math.sin(slot.bobPhase * 28.0) * 0.06 else 0.0) else 0.24
	local hEff = slot.baseHeight * squash
	local baseCF = F(slot.x, slot.y + hEff * 0.5 + 0.12, slot.z) * A(0, slot.yaw, roll)
	slot.body.Transparency = 0
	slot.body.Size = V(slot.baseWidth, hEff * 0.65, slot.baseLen)
	slot.body.CFrame = baseCF
	slot.cabin.Transparency = 0
	slot.cabin.Size = V(slot.baseWidth * 0.86, hEff * 0.42, slot.baseLen * 0.54)
	slot.cabin.CFrame = baseCF * F(0, hEff * 0.46, 0)

	if slot.damage == "Intact" then
		slot.headLamp.Transparency = 0.05
		slot.tailLamp.Transparency = 0.05
		slot.headLamp.CFrame = baseCF * F(0, 0.05, -slot.baseLen * 0.51)
		slot.tailLamp.CFrame = baseCF * F(0, 0.05, slot.baseLen * 0.51)
	elseif slot.damage == "WreckedFire" then
		slot.headLamp.Transparency = 0.1
		slot.headLamp.Color = rgb("ff4e0a")
		slot.headLamp.CFrame = baseCF * F(0, hEff * 0.6, 0)
		slot.tailLamp.Transparency = 1
	else
		slot.headLamp.Transparency = 1
		slot.tailLamp.Transparency = 1
	end
end

function VehiclePool.new(parent: Instance, poolSize: number?, mapId: string?): PoolHandle
	local folder = Instance.new("Folder")
	folder.Name = "World050_VehiclePool"
	folder.Parent = parent

	local count = poolSize or 108
	local landTypes: { VehicleType } = { "Taxi", "Sedan", "SUV", "Bus", "Truck", "ContainerTruck", "Police", "FireTruck", "Ambulance", "Military", "Motorbike" }
	local seaTypes: { VehicleType } = { "CruiseBoat", "FishingBoat", "Speedboat", "CargoShip" }

	local slots: { VehicleSlot } = {}
	for i = 1, count do
		local kind: VehicleType
		if i > count - 2 then
			kind = "RescueHeli"
		elseif mapId == "HaLong" and i <= math.floor(count * 0.65) then
			kind = seaTypes[(i % #seaTypes) + 1]
		elseif mapId == "Shanghai" and i > count - 8 then
			kind = seaTypes[(i % #seaTypes) + 1]
		else
			kind = landTypes[(i % #landTypes) + 1]
		end
		local sp = SPECS[kind]
		local body = makeP(folder, "VehBody_" .. kind .. "_" .. i, V(sp.w, sp.h * 0.65, sp.l), sp.col)
		local cab = makeP(folder, "VehCab_" .. i, V(sp.w * 0.86, sp.h * 0.42, sp.l * 0.54), sp.cabCol)
		local hl = makeP(folder, "VehHead_" .. i, V(sp.w * 0.72, 0.25, 0.14), rgb("f2f8ff"), Enum.Material.Neon)
		local tl = makeP(folder, "VehTail_" .. i, V(sp.w * 0.72, 0.25, 0.14), rgb("ff2018"), Enum.Material.Neon)
		table.insert(slots, {
			id = i,
			kind = kind,
			active = false,
			damage = "Intact",
			body = body,
			cabin = cab,
			headLamp = hl,
			tailLamp = tl,
			baseLen = sp.l,
			baseWidth = sp.w,
			baseHeight = sp.h,
			x = 0,
			y = -400,
			z = 0,
			yaw = 0,
			velX = 0,
			velZ = 0,
			laneId = "",
			posAlong = 0,
			speed = 14,
			maxSpeed = 18,
			fireTimer = 0,
			bobPhase = i * 0.73,
			shakenTimer = 0,
		})
	end

	local destroyed = false

	local handle: PoolHandle = {
		slots = slots,
		root = folder,
		ApplyCrush = function(_, slot, impactStrength, dirX, dirZ)
			if destroyed or not slot.active or slot.damage == "WreckedFire" then
				return false
			end
			-- Deterministic realistic fire chance (~20% on very strong impact; NEVER explode every car!)
			local ignites = impactStrength >= 1.25 and (slot.id % 5 == 0)
			slot.damage = if ignites then "WreckedFire" else "Crumpled"
			slot.speed = 0
			slot.velX = dirX * math.clamp(impactStrength * 8.0, 2.0, 18.0)
			slot.velZ = dirZ * math.clamp(impactStrength * 8.0, 2.0, 18.0)
			slot.fireTimer = if ignites then 14.0 else 0.0
			slot.body.Color = if ignites then rgb("241b18") else rgb("3a4048")
			slot.cabin.Color = rgb("11151a") -- Shattered dark windshield!
			VehiclePool.PoseSlot(slot)
			return ignites
		end,
		ApplyVibration = function(_, x, z, radius)
			local r2 = radius * radius
			local hit = 0
			for _, s in ipairs(slots) do
				if s.active and s.damage == "Intact" then
					local dx = s.x - x
					local dz = s.z - z
					if (dx * dx + dz * dz) <= r2 then
						s.shakenTimer = 0.55
						hit += 1
					end
				end
			end
			return hit
		end,
		ResetAll = function(_)
			for _, s in ipairs(slots) do
				local sp = SPECS[s.kind]
				s.damage = "Intact"
				s.body.Color = sp.col
				s.cabin.Color = sp.cabCol
				s.headLamp.Color = rgb("f2f8ff")
				s.velX = 0
				s.velZ = 0
				s.fireTimer = 0
				s.shakenTimer = 0
			end
		end,
		Destroy = function(_)
			if destroyed then
				return
			end
			destroyed = true
			folder:Destroy()
		end,
		GetDamageStats = function(_)
			local intact, crumpled, fireW = 0, 0, 0
			for _, s in ipairs(slots) do
				if s.active then
					if s.damage == "Intact" then
						intact += 1
					elseif s.damage == "Crumpled" then
						crumpled += 1
					else
						fireW += 1
					end
				end
			end
			return { intact = intact, crumpled = crumpled, fireWrecks = fireW }
		end,
	}

	return handle
end

return VehiclePool
