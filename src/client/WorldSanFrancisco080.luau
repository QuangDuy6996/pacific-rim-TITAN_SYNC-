--!strict
-- src/client/WorldSanFrancisco080.luau
-- TITAN SYNC ALPHA 0.8.0 — GIAI ĐOẠN 16: MAP 6 — SAN FRANCISCO (Steep Hills · Victorian Rows · Suspension Bridge · Sea Mist)
-- Root folder starts with "World_" ("World_SanFrancisco_BayHills") for Claude CameraClear compatibility!
-- Ground elevation matches WorldHeightQuery080.sample("SanFrancisco", x, z) 1:1 for Claude's Foot IK system!

local Kit = require(script.Parent.WorldKit)
local V, F, A = Kit.V, Kit.F, Kit.A
local rgb = Kit.rgb
local glow = Kit.mat.glow
local steel = Kit.mat.steel
local concrete = Kit.mat.concrete

local WorldSanFrancisco080 = {}
WorldSanFrancisco080.MAP_ID = "SanFrancisco"

local function sfHeight(x: number, z: number): number
	if z <= -95 then return 0.0 end
	local u = math.clamp((z + 95) / 210.0, 0.0, 1.0)
	return 24.5 * (u * u * (3 - 2 * u)) + 1.8 * math.sin(x * 0.022) * u
end

function WorldSanFrancisco080.applyLighting(preset: "golden_fog" | "night_mist", lite: boolean?)
	local ok, L = pcall(function() return game:GetService("Lighting") end)
	if not ok or not L then return end
	if preset == "night_mist" then
		(L :: any).ClockTime = 21.0
		;(L :: any).Brightness = 1.9
		;(L :: any).Ambient = rgb("64768c")
		;(L :: any).OutdoorAmbient = rgb("8096ae")
		;(L :: any).FogColor = rgb("40546b")
		;(L :: any).FogStart = 140
		;(L :: any).FogEnd = if lite then 780 else 680
	else
		(L :: any).ClockTime = 17.4
		;(L :: any).Brightness = 2.45
		;(L :: any).Ambient = rgb("7e8894")
		;(L :: any).OutdoorAmbient = rgb("a8b4c0")
		;(L :: any).FogColor = rgb("9aa8b6")
		;(L :: any).FogStart = 165
		;(L :: any).FogEnd = if lite then 860 else 760
	end
end

function WorldSanFrancisco080.build(parent: Instance, nightMode: boolean?)
	local root = Instance.new("Folder")
	root.Name = "World_SanFrancisco_BayHills"
	root.Parent = parent

	local bayCol = rgb("204a60")
	local bridgeOrange = rgb("c84628") -- Original International Orange suspension bridge palette
	local asphalt = rgb("2a313b")
	local warmWin = rgb("ffe09a")
	local vicPalette = { rgb("c26a58"), rgb("789882"), rgb("d8c6a2"), rgb("5b7892"), rgb("b88b54") }

	-- 1. San Francisco Bay & Embarcadero Pier (Z <= -95)
	local bay = Kit.box(root, V(2000, 4, 900), F(0, -2.5, -560), bayCol, Enum.Material.SmoothPlastic)
	bay.Reflectance = 0.30
	Kit.box(root, V(340, 3, 45), F(0, -1.5, -108), rgb("454c56"), concrete)

	-- 2. Stepped/Sloped Central Hillside Avenue + Cable Car Tracks matching WorldHeightQuery080!
	local hillFolder = Instance.new("Folder"); hillFolder.Name = "SF_SlopedTerrain"; hillFolder.Parent = root
	local segs = 14
	for i = 0, segs - 1 do
		local z0 = -95 + i * (210 / segs)
		local z1 = -95 + (i + 1) * (210 / segs)
		local zm = (z0 + z1) * 0.5
		local y0, y1 = sfHeight(0, z0), sfHeight(0, z1)
		local ym = (y0 + y1) * 0.5
		local pitch = math.atan2(y1 - y0, z1 - z0)
		local segLen = math.sqrt((z1 - z0) ^ 2 + (y1 - y0) ^ 2) + 0.6
		-- Full sloped base hillside slab + 76u central cable-car avenue + twin steel tracks!
		Kit.box(hillFolder, V(340, 4.0, segLen), F(0, ym - 2.0, zm) * A(-pitch, 0, 0), rgb("3a424c"), concrete, nil, nil, true)
		Kit.box(hillFolder, V(76, 0.20, segLen), F(0, ym + 0.08, zm) * A(-pitch, 0, 0), asphalt, Enum.Material.Slate)
		Kit.box(hillFolder, V(0.35, 0.12, segLen), F(-2.4, ym + 0.18, zm) * A(-pitch, 0, 0), rgb("9ba6b4"), steel)
		Kit.box(hillFolder, V(0.35, 0.12, segLen), F( 2.4, ym + 0.18, zm) * A(-pitch, 0, 0), rgb("9ba6b4"), steel)
	end

	-- 3. Colorful Victorian Hillside Row Houses stepping naturally up the slope + Financial District Pyramid Tower!
	local bldgFolder = Instance.new("Folder"); bldgFolder.Name = "SF_HillsideArchitecture"; bldgFolder.Parent = root
	for rowI = 0, 5 do
		local rz = -62 + rowI * 30
		for _, side in ipairs({ -1, 1 }) do
			local rx = side * 56
			local by = sfHeight(rx, rz)
			local isFin = (rowI <= 1 and side == 1)
			local bh = if isFin then 86 else (26 + (rowI % 3) * 8)
			local col = if isFin then rgb("cad0d8") else vicPalette[((rowI * 2 + (if side > 0 then 1 else 0)) % #vicPalette) + 1]
			local bm = Instance.new("Model"); bm.Name = string.format("SF_Blk_%s_%d", if side < 0 then "W" else "E", rowI); bm.Parent = bldgFolder
			-- Extended plinth reaches down into slope so ZERO floating foundations!
			Kit.box(bm, V(30, bh + 12, 24), F(rx, by + bh * 0.5 - 6, rz), col, concrete, nil, nil, true)
			if isFin and rowI == 0 then
				-- Tapered Transamerica-inspired landmark spire!
				Kit.box(bm, V(20, 26, 18), F(rx, by + bh + 13, rz), rgb("dbe0e8"), concrete)
				Kit.box(bm, V(10, 24, 10), F(rx, by + bh + 36, rz), rgb("e6ebf2"), steel)
			else
				-- Victorian bay window & cornice trim
				local fx = rx - side * 15.6
				Kit.box(bm, V(1.6, bh * 0.72, 10), F(fx, by + bh * 0.48, rz), rgb("e8ecee"), concrete)
				Kit.box(bm, V(0.5, bh * 0.55, 7.6), F(fx - side * 0.7, by + bh * 0.48, rz), warmWin, glow)
			end
		end
	end

	-- 4. Original International Orange Art Deco Suspension Bridge spanning Bay (Z = -195)
	local br = Instance.new("Model"); br.Name = "SF_SuspensionBridge_Bay"; br.Parent = root
	Kit.box(br, V(420, 3.8, 16), F(0, 38, -195), rgb("3a424c"), steel)
	for _, tx in ipairs({ -110, 110 }) do
		Kit.box(br, V(5.5, 118, 5.5), F(tx, 59, -187), bridgeOrange, steel)
		Kit.box(br, V(5.5, 118, 5.5), F(tx, 59, -203), bridgeOrange, steel)
		for _, cy in ipairs({ 58, 84, 110 }) do
			Kit.box(br, V(4.8, 4.2, 20), F(tx, cy, -195), bridgeOrange, steel)
		end
		Kit.box(br, V(1.8, 1.8, 1.8), F(tx, 120, -195), rgb("ff3d3d"), glow, "Ball")
	end
	-- Parabolic main cables + vertical suspenders across the central bay span
	for si = -9, 9 do
		local x = si * 11
		local u = x / 110.0
		local cy = 44 + 72 * (u * u)
		Kit.box(br, V(12.2, 1.4, 1.4), F(x, cy, -187), bridgeOrange, steel)
		Kit.box(br, V(12.2, 1.4, 1.4), F(x, cy, -203), bridgeOrange, steel)
		Kit.box(br, V(0.5, math.max(2, cy - 38), 0.5), F(x, (cy + 38) * 0.5, -187), bridgeOrange, steel)
	end

	WorldSanFrancisco080.applyLighting(if nightMode then "night_mist" else "golden_fog", false)

	return {
		root = root,
		mapId = "SanFrancisco",
		applyLighting = WorldSanFrancisco080.applyLighting,
		reset = function() end,
		destroy = function() root:Destroy() end,
	}
end

return WorldSanFrancisco080
