--!strict
-- src/client/WorldTokyo080.luau
-- TITAN SYNC ALPHA 0.8.0 — GIAI ĐOẠN 14: MAP 4 — TOKYO (Shinjuku · Shibuya Scramble · Elevated Rail · Bay)
-- Root folder starts with "World_" ("World_Tokyo_ShibuyaShinjuku") for Claude CameraClear compatibility!
-- Supports BOTH "day" and "rain_night" lighting presets; 80u Shibuya central crossing; 38.5u elevated railway viaduct.

local Kit = require(script.Parent.WorldKit)
local V, F, A = Kit.V, Kit.F, Kit.A
local rgb = Kit.rgb
local glow = Kit.mat.glow
local steel = Kit.mat.steel
local concrete = Kit.mat.concrete

local WorldTokyo080 = {}
WorldTokyo080.MAP_ID = "Tokyo"

function WorldTokyo080.applyLighting(preset: "rain_night" | "day", lite: boolean?)
	local ok, L = pcall(function() return game:GetService("Lighting") end)
	if not ok or not L then return end
	if preset == "day" then
		(L :: any).ClockTime = 11.4
		;(L :: any).Brightness = 2.75
		;(L :: any).Ambient = rgb("94a0b2")
		;(L :: any).OutdoorAmbient = rgb("bac6d8")
		;(L :: any).FogColor = rgb("a6bad0")
		;(L :: any).FogStart = 210
		;(L :: any).FogEnd = if lite then 1040 else 940
	else
		(L :: any).ClockTime = 21.8
		;(L :: any).Brightness = 1.95
		;(L :: any).Ambient = rgb("626a8e")
		;(L :: any).OutdoorAmbient = rgb("7c86b0")
		;(L :: any).FogColor = rgb("2a3052")
		;(L :: any).FogStart = 155
		;(L :: any).FogEnd = if lite then 860 else 760
	end
end

function WorldTokyo080.build(parent: Instance, dayMode: boolean?)
	local root = Instance.new("Folder")
	root.Name = "World_Tokyo_ShibuyaShinjuku"
	root.Parent = parent

	local asphalt = rgb("181d2b")
	local sidewalk = rgb("464d5c")
	local glassIndigo = rgb("1f2e4a")
	local towerSlate = rgb("2d3448")
	local neonRed = rgb("ff3366")
	local neonCyan = rgb("2ce6ff")
	local neonViolet = rgb("9d5cff")
	local warmWin = rgb("ffe098")
	local white = rgb("eef4ff")

	-- Tokyo Bay water north edge + urban concrete/asphalt base deck
	local bay = Kit.box(root, V(1800, 4, 900), F(0, -4.0, -560), rgb("122444"), Enum.Material.SmoothPlastic)
	bay.Reflectance = 0.28
	Kit.box(root, V(340, 3, 300), F(0, -1.5, 10), rgb("232938"), concrete)

	-- 80u Central Shibuya Crossing Avenue + 2 Flanking Loops (X=+-98) + Diagonal Scramble Crosswalks!
	local road = Kit.box(root, V(80, 0.12, 260), F(0, 0.06, 0), asphalt, Enum.Material.Slate)
	road.Reflectance = 0.26
	Kit.box(root, V(260, 0.12, 76), F(0, 0.06, 0), asphalt, Enum.Material.Slate).Reflectance = 0.24
	Kit.box(root, V(38, 0.12, 240), F(-98, 0.06, 0), asphalt, Enum.Material.Slate)
	Kit.box(root, V(38, 0.12, 240), F( 98, 0.06, 0), asphalt, Enum.Material.Slate)
	-- Iconic diagonal Shibuya scramble stripes
	for k = -5, 5 do
		Kit.box(root, V(4.2, 0.05, 6.2), F(k * 5.2, 0.12, k * 5.2) * A(0, math.pi / 4, 0), white, concrete)
		Kit.box(root, V(4.2, 0.05, 6.2), F(k * 5.2, 0.12, -k * 5.2) * A(0, -math.pi / 4, 0), white, concrete)
	end

	-- Elevated Railway Viaduct (Z=-28, deck Y=40.0 -> clearance 38.5u > Boss 34.43u!) + 4-Car Commuter Train!
	local rail = Instance.new("Model"); rail.Name = "Tokyo_ElevatedRailway"; rail.Parent = root
	Kit.box(rail, V(290, 2.8, 11), F(0, 40.0, -28), rgb("3a4052"), concrete, nil, nil, true)
	Kit.box(rail, V(290, 0.4, 0.4), F(0, 41.6, -25.5), rgb("9ba6ba"), steel)
	Kit.box(rail, V(290, 0.4, 0.4), F(0, 41.6, -30.5), rgb("9ba6ba"), steel)
	for _, px in ipairs({ -116, -44, 44, 116 }) do
		Kit.box(rail, V(3.8, 38.5, 4.6), F(px, 19.25, -28), rgb("353b4a"), concrete, nil, nil, true)
	end
	local trainCars: { Part } = {}
	for ci = 0, 3 do
		local car = Kit.box(rail, V(15.5, 3.6, 3.4), F(-60 + ci * 17, 43.4, -28), rgb("d4dde8"), steel)
		Kit.box(rail, V(14.0, 1.3, 3.6), F(-60 + ci * 17, 43.8, -28), warmWin, glow)
		Kit.box(rail, V(15.6, 0.45, 3.55), F(-60 + ci * 17, 42.3, -28), rgb("42c968"), steel) -- Yamanote green stripe
		table.insert(trainCars, car)
	end

	-- Shinjuku High-Rise Towers + Low Commercial Shops + Original Neon Blade Signs
	local bldgs = {
		{ id = "TK_Shinjuku_SW", cx = -60, cz =  58, sx = 34, sy = 88, sz = 36, face =  1, col = glassIndigo, neon = neonRed },
		{ id = "TK_Shinjuku_SE", cx =  60, cz =  58, sx = 34, sy = 96, sz = 36, face = -1, col = towerSlate,  neon = neonCyan },
		{ id = "TK_Shibuya_NW",  cx = -60, cz = -76, sx = 34, sy = 80, sz = 36, face =  1, col = towerSlate,  neon = neonViolet },
		{ id = "TK_Shibuya_NE",  cx =  60, cz = -76, sx = 34, sy = 104,sz = 36, face = -1, col = glassIndigo, neon = neonRed },
		{ id = "TK_Izakaya_W",   cx = -134,cz =  44, sx = 28, sy = 24, sz = 44, face =  1, col = rgb("3c3438"), neon = neonRed },
		{ id = "TK_Retail_E",    cx =  134,cz =  44, sx = 28, sy = 28, sz = 44, face = -1, col = rgb("2b3546"), neon = neonCyan },
		{ id = "TK_BayTower_W",  cx = -134,cz = -72, sx = 30, sy = 74, sz = 42, face =  1, col = glassIndigo, neon = neonViolet },
		{ id = "TK_BayTower_E",  cx =  134,cz = -72, sx = 30, sy = 82, sz = 42, face = -1, col = towerSlate,  neon = neonCyan },
	}
	for idx, b in ipairs(bldgs) do
		local bm = Instance.new("Model"); bm.Name = "Building_" .. b.id; bm.Parent = root
		Kit.box(bm, V(b.sx + 4, 0.5, b.sz + 4), F(b.cx, 0.25, b.cz), sidewalk, concrete)
		Kit.box(bm, V(b.sx, b.sy, b.sz), F(b.cx, b.sy * 0.5, b.cz), b.col, steel, nil, nil, true).Name = b.id
		Kit.box(bm, V(b.sx * 0.68, 9, b.sz * 0.68), F(b.cx, b.sy + 4.5, b.cz), rgb("23293a"), steel)
		local fx = b.cx + b.face * (b.sx * 0.5 + 0.45)
		Kit.box(bm, V(0.7, 18, 2.2), F(fx + b.face * 0.6, 20, b.cz + 6), b.neon, glow)
		Kit.box(bm, V(0.7, 14, 2.0), F(fx + b.face * 0.6, 38, b.cz - 7), neonCyan, glow)
		Kit.box(bm, V(0.6, 4.2, b.sz * 0.84), F(fx, 2.5, b.cz), warmWin, glow)
		Kit.addVariedWindows(bm, b.cx, 8, b.cz, b.sx, b.sy - 12, b.sz, "X", b.face, 400 + idx * 17, warmWin, rgb("a6dcff"), {})
	end

	-- Urban Park Pocket (Cherry Blossom & Emerald Trees at X=-60, Z=102)
	local park = Instance.new("Model"); park.Name = "Tokyo_SakuraPark"; park.Parent = root
	Kit.box(park, V(34, 0.3, 28), F(-60, 0.15, 102), rgb("2d5a3b"), Enum.Material.Grass)
	for _, pt in ipairs({ { -70, 96 }, { -50, 96 }, { -70, 108 }, { -50, 108 } }) do
		Kit.addOrganicTree(park, pt[1], 0.3, pt[2], 8.5, rgb("e68ab4"), rgb("f7bdd8"))
	end

	-- Tokyo Bay Industrial Harbor Quay (Z=-132) + Crane
	local pier = Instance.new("Model"); pier.Name = "Tokyo_BayHarbor"; pier.Parent = root
	Kit.box(pier, V(280, 2.4, 22), F(0, 0.6, -132), rgb("3a404c"), concrete)
	Kit.box(pier, V(4, 34, 4), F(82, 17, -132), rgb("cc3b2c"), steel)
	Kit.box(pier, V(34, 3, 4), F(78, 34, -132), rgb("eef4ff"), steel)

	WorldTokyo080.applyLighting(if dayMode then "day" else "rain_night", false)

	return {
		root = root,
		mapId = "Tokyo",
		applyLighting = WorldTokyo080.applyLighting,
		reset = function() end,
		destroy = function() root:Destroy() end,
	}
end

return WorldTokyo080
