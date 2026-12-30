--!strict
-- src/client/WorldHongKong080.luau
-- TITAN SYNC ALPHA 0.8.0 — GIAI ĐOẠN 15: MAP 5 — HONG KONG (Victoria Harbour · Dense Towers · Walkways · Hillside)
-- Root folder starts with "World_" ("World_HongKong_VictoriaHarbour") for Claude CameraClear compatibility!
-- Seamless combat transition from shallow harbor water (Z<-85) -> ferry pier -> 78u dense tower avenue -> mountain backdrop!

local Kit = require(script.Parent.WorldKit)
local V, F, A = Kit.V, Kit.F, Kit.A
local rgb = Kit.rgb
local glow = Kit.mat.glow
local steel = Kit.mat.steel
local concrete = Kit.mat.concrete

local WorldHongKong080 = {}
WorldHongKong080.MAP_ID = "HongKong"

function WorldHongKong080.applyLighting(preset: "night_harbour" | "day", lite: boolean?)
	local ok, L = pcall(function() return game:GetService("Lighting") end)
	if not ok or not L then return end
	if preset == "day" then
		(L :: any).ClockTime = 13.5
		;(L :: any).Brightness = 2.7
		;(L :: any).Ambient = rgb("90a2b0")
		;(L :: any).OutdoorAmbient = rgb("b4c6d4")
		;(L :: any).FogColor = rgb("9ab8ca")
		;(L :: any).FogStart = 200
		;(L :: any).FogEnd = if lite then 1000 else 900
	else
		(L :: any).ClockTime = 20.6
		;(L :: any).Brightness = 2.05
		;(L :: any).Ambient = rgb("667a8a")
		;(L :: any).OutdoorAmbient = rgb("8098aa")
		;(L :: any).FogColor = rgb("264256")
		;(L :: any).FogStart = 155
		;(L :: any).FogEnd = if lite then 860 else 760
	end
end

function WorldHongKong080.build(parent: Instance, dayMode: boolean?)
	local root = Instance.new("Folder")
	root.Name = "World_HongKong_VictoriaHarbour"
	root.Parent = parent

	local seaCol = rgb("104e60")
	local asphalt = rgb("1a222b")
	local glassTeal = rgb("204258")
	local resTower = rgb("464e58")
	local hkAmber = rgb("ff9a3c")
	local hkMint = rgb("42ffaa")
	local hkPink = rgb("ff4f86")
	local warmWin = rgb("ffe29c")
	local ferryGreen = rgb("1e7d52")

	-- 1. Victoria Harbour combat water (Z < -85, knee-deep 30% for 27u Titan!) + Ferry Pier (-85..-55)
	local sea = Kit.box(root, V(1800, 4, 900), F(0, -2.1, -535), seaCol, Enum.Material.SmoothPlastic)
	sea.Reflectance = 0.34
	Kit.box(root, V(340, 3, 250), F(0, -1.5, 40), rgb("29323d"), concrete) -- Urban quay + city deck
	Kit.box(root, V(78, 0.12, 210), F(0, 0.06, 20), asphalt, Enum.Material.Slate).Reflectance = 0.22
	Kit.box(root, V(38, 0.12, 200), F(-98, 0.06, 24), asphalt, Enum.Material.Slate)
	Kit.box(root, V(38, 0.12, 200), F( 98, 0.06, 24), asphalt, Enum.Material.Slate)
	-- Tramway twin tracks down central avenue
	Kit.box(root, V(0.35, 0.08, 195), F(-2.2, 0.12, 24), rgb("8e99a6"), steel)
	Kit.box(root, V(0.35, 0.08, 195), F( 2.2, 0.12, 24), rgb("8e99a6"), steel)

	-- Star Ferry Terminal & iconic Green/White Ferry Boat in harbour!
	local pier = Instance.new("Model"); pier.Name = "HK_FerryTerminal"; pier.Parent = root
	Kit.box(pier, V(48, 8.5, 22), F(-54, 4.25, -72), rgb("d6ddd8"), concrete)
	Kit.box(pier, V(52, 1.4, 24), F(-54, 9.2, -72), ferryGreen, steel)
	Kit.box(pier, V(9, 4.0, 24), F(-22, 1.4, -108), rgb("eef4f0"), steel) -- Ferry upper hull
	Kit.box(pier, V(9.2, 1.6, 24.4), F(-22, 0.3, -108), ferryGreen, steel) -- Green lower hull
	Kit.box(pier, V(8.4, 1.2, 18), F(-22, 3.0, -108), warmWin, glow)

	-- 2. Dense Hong Kong High-Rises + Triangular Faceted Landmark + Elevated Multi-Level Walkways (38.5u clear!)
	local towers = {
		{ id = "HK_CentralGlass_W", cx = -58, cz = -20, sx = 34, sy = 96,  sz = 34, face =  1, col = glassTeal, neon = hkMint },
		{ id = "HK_FacetTower_E",   cx =  58, cz = -20, sx = 34, sy = 112, sz = 34, face = -1, col = rgb("264e68"), neon = hkAmber, facet = true },
		{ id = "HK_PencilRes_SW",   cx = -58, cz =  36, sx = 32, sy = 88,  sz = 36, face =  1, col = resTower,  neon = hkPink },
		{ id = "HK_PencilRes_SE",   cx =  58, cz =  36, sx = 32, sy = 92,  sz = 36, face = -1, col = resTower,  neon = hkAmber },
		{ id = "HK_MarketBlk_W",    cx = -134,cz =   8, sx = 28, sy = 76,  sz = 54, face =  1, col = rgb("3c4550"), neon = hkPink },
		{ id = "HK_MarketBlk_E",    cx =  134,cz =   8, sx = 28, sy = 84,  sz = 54, face = -1, col = glassTeal, neon = hkMint },
	}
	for idx, t in ipairs(towers) do
		local bm = Instance.new("Model"); bm.Name = "Building_" .. t.id; bm.Parent = root
		Kit.box(bm, V(t.sx, t.sy, t.sz), F(t.cx, t.sy * 0.5, t.cz), t.col, steel, nil, nil, true).Name = t.id
		if t.facet then
			-- Iconic diagonal structural X-bracing inspired by Hong Kong financial towers
			Kit.box(bm, V(1.2, t.sy * 0.96, 1.4), F(t.cx - t.sx * 0.5 - 0.3, t.sy * 0.5, t.cz) * A(0.28, 0, 0), rgb("c6e8ff"), glow)
			Kit.box(bm, V(1.2, t.sy * 0.96, 1.4), F(t.cx - t.sx * 0.5 - 0.3, t.sy * 0.5, t.cz) * A(-0.28, 0, 0), rgb("c6e8ff"), glow)
		end
		local fx = t.cx + t.face * (t.sx * 0.5 + 0.45)
		-- Projecting Hong Kong street signs + warm street market awnings
		Kit.box(bm, V(5.2, 3.2, 0.7), F(fx + t.face * 2.6, 14, t.cz + 8), t.neon, glow)
		Kit.box(bm, V(4.8, 2.8, 0.7), F(fx + t.face * 2.4, 24, t.cz - 8), hkAmber, glow)
		Kit.box(bm, V(3.0, 0.45, t.sz * 0.8), F(fx + t.face * 1.4, 4.2, t.cz), rgb("b5402e"), steel)
		Kit.addVariedWindows(bm, t.cx, 7, t.cz, t.sx, t.sy - 10, t.sz, "X", t.face, 600 + idx * 19, warmWin, rgb("b8f0ff"), {})
	end

	-- Multi-level Elevated Covered Pedestrian Walkway spanning Central Avenue (Y=40.0 -> 38.5u clear!)
	local walk = Instance.new("Model"); walk.Name = "HK_MidLevelsWalkway"; walk.Parent = root
	Kit.box(walk, V(84, 1.2, 6.0), F(0, 39.2, 8), rgb("404b56"), concrete, nil, nil, true)
	Kit.box(walk, V(84, 0.8, 6.4), F(0, 44.0, 8), rgb("283440"), steel)
	Kit.box(walk, V(82, 0.4, 0.4), F(0, 38.6, 5.0), hkMint, glow)
	Kit.box(walk, V(82, 0.4, 0.4), F(0, 38.6, 11.0), hkMint, glow)

	-- 3. Victoria Peak Steep Green Hillside Backdrop (South Z=+95..+185)
	local hill = Instance.new("Model"); hill.Name = "HK_VictoriaPeakHillside"; hill.Parent = root
	for hi, hs in ipairs({
		{ x = -110, z = 148, w = 120, h = 68, d = 72 },
		{ x =    0, z = 162, w = 150, h = 92, d = 80 },
		{ x =  115, z = 146, w = 120, h = 76, d = 74 },
	}) do
		Kit.box(hill, V(hs.w, hs.h, hs.d), F(hs.x, hs.h * 0.5, hs.z), rgb("1f4d32"), Enum.Material.Grass)
		-- Mid-Levels terraced apartments perched along the hillside!
		Kit.box(hill, V(22, 46, 20), F(hs.x - 18 + hi * 8, hs.h * 0.45 + 20, hs.z - 32), resTower, concrete)
		Kit.box(hill, V(18, 2.2, 0.6), F(hs.x - 18 + hi * 8, hs.h * 0.45 + 34, hs.z - 42.4), warmWin, glow)
	end

	WorldHongKong080.applyLighting(if dayMode then "day" else "night_harbour", false)

	return {
		root = root,
		mapId = "HongKong",
		applyLighting = WorldHongKong080.applyLighting,
		reset = function() end,
		destroy = function() root:Destroy() end,
	}
end

return WorldHongKong080
