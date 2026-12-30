--!strict
-- src/shared/WorldHeightQuery080.luau
-- TITAN SYNC ALPHA 0.8.0 — GIAI ĐOẠN 15 & 16: Unified Terrain Elevation, Slope Normal & Water Transition API
-- Pure Luau (0 luau-analyze errors; runs in luau, Lune & Roblox Studio).
-- Provides exact ground elevation Y, 3D unit normal (nx, ny, nz), slope angle (deg) & surface type
-- for Claude's Foot IK system across ALL 6 maps (especially San Francisco's steep hills & Hong Kong's sea-to-city transition!).

local WorldHeightQuery080 = {}
WorldHeightQuery080.VERSION = "0.8.0"

export type MapId080 = "Shanghai" | "NewYork" | "HaLong" | "Tokyo" | "HongKong" | "SanFrancisco"
export type SurfaceClass080 = "Asphalt" | "ConcretePier" | "WaterShallow" | "WaterDeep" | "HillsideRoad" | "HillsideGrass"

export type HeightSample080 = {
	height: number,
	nx: number,
	ny: number,
	nz: number,
	slopeDeg: number,
	waterDepth: number,
	surface: SurfaceClass080,
}

local function finite(v: number?, fb: number): number
	if type(v) ~= "number" or v ~= v or math.abs(v) >= 1e12 then return fb end
	return v
end

local function rawHeight(mapId: MapId080, x: number, z: number): (number, number, SurfaceClass080)
	if mapId == "SanFrancisco" then
		-- Embarcadero waterfront (Z <= -95) flat Y=0 -> smooth coastal hill climbing Z=-95..+115 to Y=+24.5u (~6.6..12 deg)!
		if z <= -125 then
			return -7.5, 7.5, "WaterDeep"
		elseif z <= -95 then
			return 0.0, 0.0, "ConcretePier"
		else
			local u = math.clamp((z + 95) / 210.0, 0.0, 1.0)
			-- S-curve steep midtown street grade + gentle lateral ridge roll
			local hZ = 24.5 * (u * u * (3 - 2 * u))
			local hX = 1.8 * math.sin(x * 0.022) * u
			local surf: SurfaceClass080 = if math.abs(x) <= 44 then "HillsideRoad" else "HillsideGrass"
			return hZ + hX, 0.0, surf
		end
	elseif mapId == "HongKong" then
		-- Sea-to-City-to-Hillside profile: Victoria Harbour (Z<-85) -> Ferry Pier (-85..-55) -> City (-55..+65) -> Mid-Levels Hill (Z>+65)
		if z < -85 then
			local d = math.clamp(8.4 + (-85 - z) * 0.08, 4.0, 16.0)
			return -d, d, if d > 10.5 then "WaterDeep" else "WaterShallow"
		elseif z < -55 then
			return 0.0, 0.0, "ConcretePier"
		elseif z <= 65 then
			return 0.0, 0.0, "Asphalt"
		else
			local u = math.clamp((z - 65) / 110.0, 0.0, 1.0)
			return 18.0 * (u * u), 0.0, "HillsideRoad"
		end
	elseif mapId == "HaLong" then
		local dist = math.sqrt(x * x + (z + 20) ^ 2)
		local d = math.clamp(8.8 + dist * 0.03, 3.0, 22.5)
		return -d, d, if d > 12 then "WaterDeep" else "WaterShallow"
	elseif mapId == "Tokyo" then
		if z < -128 then
			return -6.0, 6.0, "WaterShallow"
		end
		return 0.0, 0.0, "Asphalt"
	else
		-- Shanghai / NewYork flat urban combat road deck
		if mapId == "Shanghai" and z < -158 then
			return -6.5, 6.5, "WaterShallow"
		end
		return 0.0, 0.0, "Asphalt"
	end
end

function WorldHeightQuery080.sample(mapId: MapId080, rawX: number, rawZ: number): HeightSample080
	local x, z = finite(rawX, 0), finite(rawZ, 0)
	local h, wDepth, surf = rawHeight(mapId, x, z)
	local eps = 1.0
	local hx = rawHeight(mapId, x + eps, z)
	local hz = rawHeight(mapId, x, z + eps)
	local dhdx = (hx - h) / eps
	local dhdz = (hz - h) / eps
	local nx, ny, nz = -dhdx, 1.0, -dhdz
	local mag = math.max(1e-5, math.sqrt(nx * nx + ny * ny + nz * nz))
	nx /= mag; ny /= mag; nz /= mag
	local slopeDeg = math.deg(math.acos(math.clamp(ny, -1, 1)))
	return {
		height = h,
		nx = nx, ny = ny, nz = nz,
		slopeDeg = slopeDeg,
		waterDepth = wDepth,
		surface = surf,
	}
end

return WorldHeightQuery080
