--!strict
-- src/client/WorldHongKong080.luau
-- TITAN SYNC ALPHA 0.8.0 — HONG KONG CINEMATIC OVERHAUL (HK1–HK4)
-- Victoria Harbour (North Z<-85) -> Central Ferry Pier 7 (-85..-55) -> 78u Wet Left-Hand Avenue (-55..+65)
-- -> Elevated Glass Footbridge (38.5u clear) -> Quarry Bay Monster Courtyard (East side, artistic relocation tagged)
-- -> Mid-Levels & Victoria Peak Hillside (South Z>+95) | Kowloon / TST Skyline across Harbour (North Z=-340..-510).
-- Preserves exact root name "World_HongKong_VictoriaHarbour" and API: build(parent, dayMode), applyLighting(preset, lite).

local Kit = require(script.Parent.WorldKit)
local okLiving, LivingCity = pcall(function()
	return require((script.Parent :: any).HongKongLivingCity080)
end)
local okManifest, Manifest = pcall(function()
	return require(((script.Parent :: any).Parent :: any).shared.HongKongManifest080)
end)

local V, F, A = Kit.V, Kit.F, Kit.A
local rgb = Kit.rgb
local glow = Kit.mat.glow
local steel = Kit.mat.steel
local concrete = Kit.mat.concrete

export type HkLightPreset = "night_harbour" | "evening" | "day"

local WorldHongKong080 = {}
WorldHongKong080.MAP_ID = "HongKong"
WorldHongKong080.GEOGRAPHY_NOTE = if okManifest and Manifest and Manifest.GEOGRAPHY_NOTE
	then Manifest.GEOGRAPHY_NOTE
	else "Central (Hong Kong Island) playable arena (Z=-85..+65); Victoria Harbour North (Z<-85); Kowloon across water (Z=-340..-510); Quarry Bay Monster Courtyard relocated East; Victoria Peak South."

-- 4 canonical HK2 hero comparison cameras (Pier -> Wet Street -> Monster Courtyard -> Post-Impact Podium)
WorldHongKong080.HERO_CAMERAS = {
	{ id = "Frame1_WaterlinePierFerry", eye = Vector3.new(-32, 4.2, -92),  target = Vector3.new(-6, 18, -32) },
	{ id = "Frame2_ShoulderWetStreet",  eye = Vector3.new(-14, 21.5, -52), target = Vector3.new(4, 15, 22) },
	{ id = "Frame3_MonsterCourtyard",   eye = Vector3.new(112, 4.5, 14),   target = Vector3.new(124, 34, 4) },
	{ id = "Frame4_PostImpactPodium",   eye = Vector3.new(-26, 12.0, -4),  target = Vector3.new(54, 18, -20) },
	{ id = "Angle_WideVictoriaHarbour", eye = Vector3.new(-95, 58, -168),  target = Vector3.new(0, 26, 20) },
	{ id = "Angle_MaterialCloseup",     eye = Vector3.new(-34, 5.2, -62),  target = Vector3.new(-42, 4.0, -76) },
}

local function upsertLightingChild(L: Instance, cls: string, name: string): any
	local existing = L:FindFirstChild(name)
	if existing and existing.ClassName == cls then
		return existing
	end
	local inst = Instance.new(cls :: any)
	inst.Name = name
	inst.Parent = L
	return inst
end

function WorldHongKong080.applyLighting(preset: HkLightPreset | string?, lite: boolean?)
	local ok, L = pcall(function() return game:GetService("Lighting") end)
	if not ok or not L then return end
	local isLite = lite == true
	local p = preset or "night_harbour"

	local atmo = upsertLightingChild(L, "Atmosphere", "HK080_Atmosphere")
	local bloom = upsertLightingChild(L, "BloomEffect", "HK080_Bloom")
	local cc = upsertLightingChild(L, "ColorCorrectionEffect", "HK080_ColorGrade")

	if p == "day" then
		(L :: any).ClockTime = 13.4
		;(L :: any).Brightness = 2.75
		;(L :: any).Ambient = rgb("94a6b4")
		;(L :: any).OutdoorAmbient = rgb("b8cad8")
		;(L :: any).FogColor = rgb("9ebac8")
		;(L :: any).FogStart = 210
		;(L :: any).FogEnd = if isLite then 1080 else 960
		atmo.Density = if isLite then 0.20 else 0.24
		atmo.Color = rgb("b4ccd8")
		atmo.Decay = rgb("6a889e")
		bloom.Intensity = if isLite then 0.08 else 0.14
		bloom.Threshold = 1.35
		bloom.Size = 14
		cc.Enabled = not isLite
		cc.Contrast = 0.05
		cc.Saturation = 0.04
		cc.TintColor = rgb("f4f9fc")
	elseif p == "evening" then
		-- Hong Kong Blue Hour (Tsim Sha Tsui / Central twilight transition after light drizzle)
		(L :: any).ClockTime = 18.25
		;(L :: any).Brightness = 1.95
		;(L :: any).Ambient = rgb("74869e")
		;(L :: any).OutdoorAmbient = rgb("a89088")
		;(L :: any).FogColor = rgb("465a78")
		;(L :: any).FogStart = 175
		;(L :: any).FogEnd = if isLite then 940 else 840
		atmo.Density = if isLite then 0.24 else 0.29
		atmo.Color = rgb("647e9e")
		atmo.Decay = rgb("3c445c")
		bloom.Intensity = if isLite then 0.12 else 0.22
		bloom.Threshold = 1.26
		bloom.Size = 16
		cc.Enabled = not isLite
		cc.Contrast = 0.07
		cc.Saturation = 0.06
		cc.TintColor = rgb("f2ecfa")
	else
		-- "night_harbour": Post-rain Hong Kong night (cool steel-blue rain sky + warm tungsten pools, NO purple neon flood!)
		(L :: any).ClockTime = 20.55
		;(L :: any).Brightness = 1.85
		;(L :: any).Ambient = rgb("687c8e")
		;(L :: any).OutdoorAmbient = rgb("7c92a6")
		;(L :: any).FogColor = rgb("263d52")
		;(L :: any).FogStart = 160
		;(L :: any).FogEnd = if isLite then 900 else 780
		atmo.Density = if isLite then 0.24 else 0.30
		atmo.Color = rgb("3c5c76")
		atmo.Decay = rgb("1c2d3e")
		bloom.Intensity = if isLite then 0.12 else 0.24
		bloom.Threshold = 1.28
		bloom.Size = 16
		cc.Enabled = not isLite
		cc.Contrast = 0.08
		cc.Saturation = 0.05
		cc.TintColor = rgb("e8f2f8")
	end
end

local function addSignLabel(parent: BasePart, text: string, bgCol: Color3, textCol: Color3)
	-- Safe optional SurfaceGui Traditional Chinese sign (verify UDim2 exists BEFORE creating SurfaceGui -> 0 leaks!)
	local hasUDim2 = pcall(function() return UDim2.fromScale(1, 1) end)
	if not hasUDim2 then return end
	local ok = pcall(function()
		for _, face in ipairs({ Enum.NormalId.Front, Enum.NormalId.Back }) do
			local gui = Instance.new("SurfaceGui")
			gui.Face = face
			gui.LightInfluence = 0.25
			gui.Parent = parent
			local lbl = Instance.new("TextLabel")
			lbl.Size = UDim2.fromScale(1, 1)
			lbl.BackgroundColor3 = bgCol
			lbl.BackgroundTransparency = 0.15
			lbl.TextColor3 = textCol
			lbl.Text = text
			lbl.TextScaled = true
			lbl.Font = Enum.Font.GothamBold
			lbl.Parent = gui
		end
	end)
	if not ok then return end
end

local function buildCentralFerryPier(root: Instance)
	local pier = Instance.new("Model")
	pier.Name = "HK_CentralPier7_StarFerry"
	pier.Parent = root

	local wetConc = rgb("343d46")
	local tidalDark = rgb("1a2224")
	local barnacle = rgb("5c6252")
	local ferryGreen = rgb("1b784e")
	local ivory = rgb("dce4de")
	local warmTung = rgb("ffd896")
	local rustSteel = rgb("4f423a")
	local rubberBlk = rgb("16181c")
	local ropeTan = rgb("8c7a5c")

	-- Main Central Pier 7 quay deck (-85..-55) with explicit wet tidal band + barnacles on pilings
	Kit.box(pier, V(156, 3.0, 30), F(0, -1.5, -70), wetConc, concrete, nil, nil, true).Reflectance = 0.18
	for px = -72, 72, 18 do
		-- Structural piling + dark wet splash zone + pale barnacle waterline belt
		Kit.box(pier, V(2.4, 12.0, 2.4), F(px, -6.2, -84.2), wetConc, concrete)
		Kit.box(pier, V(2.65, 2.4, 2.65), F(px, -1.2, -84.2), tidalDark, Enum.Material.Slate)
		Kit.box(pier, V(2.72, 0.75, 2.72), F(px, -0.35, -84.2), barnacle, Enum.Material.Pebble)
		-- Rubber dock tire fenders + rusty steel mooring bollards + angled mooring ropes
		Kit.box(pier, V(1.6, 1.5, 0.75), F(px + 4.5, -0.4, -85.15), rubberBlk, Enum.Material.SmoothPlastic)
		Kit.box(pier, V(0.9, 1.35, 0.9), F(px + 4.5, 0.65, -83.2), rustSteel, steel)
		Kit.box(pier, V(0.2, 0.2, 9.2), F(px + 5.8, -0.1, -87.4) * A(-0.14, 0.26, 0), ropeTan, Enum.Material.Fabric)
	end

	-- Wet concrete harbor steps descending into Victoria Harbour (Frame 1 foreground anchor)
	for si = 1, 5 do
		local step = Kit.box(pier, V(16, 0.42, 1.6), F(-26, -0.18 * si, -84.0 - si * 1.1), wetConc, concrete)
		step.Reflectance = 0.26
	end

	-- Iconic Star Ferry Pier 7 Pavilion (two-tier colonial green/white roof + warm tungsten arcade)
	Kit.box(pier, V(54, 8.8, 22), F(-54, 4.4, -71), ivory, concrete, nil, nil, true)
	Kit.box(pier, V(58, 1.5, 25), F(-54, 9.4, -71), ferryGreen, steel)
	Kit.box(pier, V(38, 2.8, 16), F(-54, 11.4, -71), ivory, concrete)
	Kit.box(pier, V(42, 1.0, 18), F(-54, 13.2, -71), ferryGreen, steel)
	-- Pier clock tower + warm glow strip
	Kit.box(pier, V(6.5, 19.5, 6.5), F(-31, 9.75, -69), ivory, concrete)
	Kit.box(pier, V(7.4, 2.4, 7.4), F(-31, 20.5, -69), ferryGreen, steel)
	Kit.box(pier, V(3.6, 3.6, 0.4), F(-31, 15.8, -72.4), warmTung, glow)
	local pierSign = Kit.box(pier, V(22, 2.4, 0.5), F(-54, 8.6, -82.6), ferryGreen, glow)
	addSignLabel(pierSign, "中環七號碼頭 • CENTRAL PIER 7", ferryGreen, rgb("fff6e0"))
	-- Sheltered dry walkway under pier overhang
	Kit.box(pier, V(52, 0.14, 6.0), F(-54, 0.08, -60), rgb("4b525a"), concrete)
end

local function buildKowloonAcrossHarbour(root: Instance)
	-- Geographically accurate Kowloon / Tsim Sha Tsui waterfront across Victoria Harbour (North Z = -340..-510)
	local kow = Instance.new("Model")
	kow.Name = "HK_Kowloon_TST_AcrossHarbour"
	kow.Parent = root

	local kowQuay = rgb("26303c")
	local kowGlass = rgb("1e384e")
	local kowConc = rgb("3b4450")
	local warmWin = rgb("ffd998")
	local cyanWin = rgb("8ed8f2")

	Kit.box(kow, V(1100, 8, 190), F(0, 2, -430), kowQuay, concrete)
	-- TST Red-Brick Clock Tower landmark silhouette on waterfront
	Kit.box(kow, V(10, 46, 10), F(-26, 23, -346), rgb("8c4438"), Enum.Material.Brick)
	Kit.box(kow, V(12, 8, 12), F(-26, 49, -346), rgb("d6d8d2"), concrete)
	Kit.box(kow, V(5, 5, 0.6), F(-26, 42, -340.6), warmWin, glow)

	-- ICC-inspired Kowloon West mega-tower + tiered Tsim Sha Tsui skyline (LOD2 skyline masses)
	local kTowers = {
		{ x = -230, z = -392, w = 52, h = 235, d = 52, col = kowGlass, win = cyanWin }, -- ICC West Kowloon
		{ x = -148, z = -378, w = 42, h = 128, d = 40, col = kowConc,  win = warmWin },
		{ x =  -84, z = -370, w = 46, h = 98,  d = 38, col = kowGlass, win = warmWin },
		{ x =   32, z = -372, w = 48, h = 118, d = 40, col = kowConc,  win = cyanWin },
		{ x =  106, z = -384, w = 44, h = 142, d = 42, col = kowGlass, win = warmWin },
		{ x =  182, z = -395, w = 50, h = 112, d = 44, col = kowConc,  win = warmWin },
		{ x =  268, z = -402, w = 56, h = 132, d = 46, col = kowGlass, win = cyanWin },
	}
	for i, kt in ipairs(kTowers) do
		Kit.box(kow, V(kt.w, kt.h, kt.d), F(kt.x, kt.h * 0.5, kt.z), kt.col, steel)
		-- Horizontal skyline light bands facing Victoria Harbour (+Z)
		for row = 1, 5 do
			local hy = kt.h * (0.18 + row * 0.14)
			Kit.box(kow, V(kt.w * 0.82, 2.2, 0.6), F(kt.x, hy, kt.z + kt.d * 0.5 + 0.4), if (i + row) % 2 == 0 then kt.win else warmWin, glow)
		end
	end
	-- Distant Lion Rock / Kowloon mountain ridge backdrop
	Kit.box(kow, V(980, 118, 90), F(0, 56, -505), rgb("182936"), Enum.Material.Slate)
end

local function buildMonsterCourtyardDistrict(root: Instance)
	-- Quarry Bay Monster Building (Yick Cheong / Montane style E-shaped 3-wing residential courtyard)
	-- EXPLICIT GEOGRAPHY TAG: Relocated to East side district (X=+126, Z=+12) for playable combat flow!
	local mb = Instance.new("Model")
	mb.Name = "HK_QuarryBay_MonsterCourtyard_Relocated"
	mb.Parent = root

	local plasterA = rgb("6a6258")
	local plasterB = rgb("5c686e")
	local rustPipe = rgb("464c52")
	local acUnit = rgb("8c949a")
	local warmWin = rgb("ffd892")
	local coolWin = rgb("9ad8ee")

	-- E-shaped 3 wings enclosing courtyard around (X=118, Z=12) — simple structural colliders on main walls
	local wings = {
		{ name = "MonsterWing_North", c = F(126, 38, -14), s = V(38, 76, 14), col = plasterA },
		{ name = "MonsterWing_South", c = F(126, 38,  38), s = V(38, 76, 14), col = plasterB },
		{ name = "MonsterWing_East",  c = F(144, 42,  12), s = V(14, 84, 52), col = plasterA },
	}
	for wi, w in ipairs(wings) do
		Kit.box(mb, w.s, w.c, w.col, concrete, nil, nil, true).Name = w.name
		-- Clustered interior lit windows (uneven real apartment occupancy!)
		for fl = 1, 11 do
			local fy = 6 + fl * 6.0
			if (fl + wi) % 3 ~= 0 then
				local wx = if wi == 3 then 136.6 else (114 + ((fl * 7 + wi * 5) % 4) * 6.5)
				local wz = if wi == 3 then (-8 + ((fl * 5) % 6) * 7.2) else (if wi == 1 then -6.6 else 30.6)
				local wsz = if wi == 3 then V(0.45, 2.2, 4.4) else V(4.4, 2.2, 0.45)
				Kit.box(mb, wsz, F(wx, fy, wz), if fl % 4 == 0 then coolWin else warmWin, glow)
			end
		end
	end

	-- Courtyard concrete deck + safe civilian evacuation balcony + human-scale figures (Frame 3 scale anchors!)
	Kit.box(mb, V(30, 0.3, 42), F(121, 0.15, 12), rgb("3a4046"), concrete).Reflectance = 0.24
	for fl = 1, 7 do
		local fy = 5.5 + fl * 6.0
		-- Exterior AC condenser units, galvanized drain pipes & bamboo drying laundry racks (CanCollide = false!)
		Kit.box(mb, V(1.4, 1.0, 0.9), F(116 + (fl % 3) * 6.0, fy, -6.4), acUnit, steel)
		Kit.box(mb, V(1.4, 1.0, 0.9), F(118 + ((fl + 1) % 3) * 6.0, fy, 30.4), acUnit, steel)
		Kit.box(mb, V(0.28, 0.28, 2.8), F(120 + (fl % 2) * 5.0, fy + 1.1, -5.8), rgb("a48864"), Enum.Material.Wood)
		Kit.box(mb, V(0.9, 1.2, 0.18), F(120 + (fl % 2) * 5.0, fy + 0.4, -4.9), rgb(if fl % 2 == 0 then "c84c4c" else "4c7ca8"), Enum.Material.Fabric)
	end
	-- Vertical exterior drainage pipes along courtyard corners
	Kit.box(mb, V(0.45, 72, 0.45), F(136.4, 36, -6.4), rustPipe, steel)
	Kit.box(mb, V(0.45, 72, 0.45), F(136.4, 36, 30.4), rustPipe, steel)
	-- Safe human-scale figures on upper courtyard balcony (Y=12.5) for scale reference
	Kit.box(mb, V(2.4, 0.4, 14.0), F(135.8, 11.4, 12), rgb("4c545c"), concrete)
	for hi = 1, 4 do
		Kit.box(mb, V(0.75, 1.95, 0.55), F(135.6, 12.6, 6 + hi * 2.8), rgb("d8cfc2"), Enum.Material.SmoothPlastic)
	end
end

function WorldHongKong080.build(parent: Instance, dayMode: boolean?)
	local root = Instance.new("Folder")
	root.Name = "World_HongKong_VictoriaHarbour"
	root.Parent = parent

	local seaCol = rgb("0e3e4c")
	local wetAsphalt = rgb("161e26")
	local drySidewalk = rgb("3c434a")
	local glassTeal = rgb("1c3d52")
	local resTower = rgb("434b54")
	local tungsten = rgb("ffd896")
	local hkAmber = rgb("ffaa48")
	local hkMint = rgb("42e8a8")
	local hkRed = rgb("ff5878")
	local chrome = rgb("8c98a4")

	-- 1. Victoria Harbour (Z < -85, single unified ocean plane at Y=-0.35; water physics delegates to HaLongDynamicWater080!)
	local sea = Kit.box(root, V(2000, 4, 960), F(0, -2.35, -565), seaCol, Enum.Material.SmoothPlastic)
	sea.Name = "HK_VictoriaHarbour_Water"
	sea.Reflectance = 0.42

	-- Urban foundation deck (Central Waterfront -> Mid-Levels)
	Kit.box(root, V(380, 3, 270), F(0, -1.5, 45), rgb("262e36"), concrete, nil, nil, true)

	-- 78-stud Central Wet Rain Avenue (X=-39..+39) with clear wet-road vs dry-sheltered-sidewalk contrast!
	local road = Kit.box(root, V(78, 0.14, 210), F(0, 0.07, 20), wetAsphalt, Enum.Material.SmoothPlastic)
	road.Name = "HK_CentralAvenue_WetAsphalt"
	road.Reflectance = 0.30
	-- Specular rain puddles mirroring overhead tungsten & signage
	for pi, pz in ipairs({ -42, -16, 6, 28, 48 }) do
		local pud = Kit.box(root, V(18 + (pi % 3) * 6, 0.04, 14), F(if pi % 2 == 0 then -14 else 15, 0.15, pz), rgb("1c2c38"), Enum.Material.Glass)
		pud.Transparency = 0.38
		pud.Reflectance = 0.55
	end
	-- Dry sheltered sidewalks beneath shop awnings (Reflectance = 0.04 matte concrete)
	Kit.box(root, V(7.5, 0.24, 200), F(-37.0, 0.12, 20), drySidewalk, concrete)
	Kit.box(root, V(7.5, 0.24, 200), F( 37.0, 0.12, 20), drySidewalk, concrete)
	-- Side relief avenues for rerouting traffic (X = ±98)
	Kit.box(root, V(36, 0.12, 200), F(-98, 0.06, 24), wetAsphalt, Enum.Material.Slate).Reflectance = 0.22
	Kit.box(root, V(36, 0.12, 200), F( 98, 0.06, 24), wetAsphalt, Enum.Material.Slate).Reflectance = 0.22

	-- Authentic Hong Kong Road Markings (Left-hand dashed white lanes, double yellow curb, central twin tram tracks)
	Kit.box(root, V(0.32, 0.06, 196), F(-2.1, 0.16, 22), chrome, steel)
	Kit.box(root, V(0.32, 0.06, 196), F( 2.1, 0.16, 22), chrome, steel)
	Kit.box(root, V(0.28, 0.04, 194), F(-32.8, 0.15, 22), rgb("e8be3c"), Enum.Material.SmoothPlastic)
	Kit.box(root, V(0.28, 0.04, 194), F( 32.8, 0.15, 22), rgb("e8be3c"), Enum.Material.SmoothPlastic)
	for dz = -48, 56, 10 do
		Kit.box(root, V(0.32, 0.04, 4.6), F(-14.5, 0.15, dz), rgb("cfd8e0"), Enum.Material.SmoothPlastic)
		Kit.box(root, V(0.32, 0.04, 4.6), F( 14.5, 0.15, dz), rgb("cfd8e0"), Enum.Material.SmoothPlastic)
	end

	-- 2. Central Ferry Pier 7 + Kowloon Across Victoria Harbour + Relocated Quarry Bay Monster Courtyard
	buildCentralFerryPier(root)
	buildKowloonAcrossHarbour(root)
	buildMonsterCourtyardDistrict(root)

	-- 3. Dense Central Hong Kong Skyscrapers + Shopfront Details (Awnings, Roll Shutters, Exhaust Fans, Pipes, Bus Shelter)
	local signTexts = {
		"中環海味 • DRIED SEAFOOD",
		"香港茶餐廳 • CHA CHAAN TENG",
		"維港藥房 • HARBOUR PHARMACY",
		"翡翠酒家 • JADE RESTAURANT",
		"九龍冰室 • CAFE",
		"中環金融 • CENTRAL PLAZA",
	}
	local towers = {
		{ id = "HK_CentralGlass_W", cx = -58, cz = -20, sx = 34, sy = 104, sz = 34, face =  1, col = glassTeal, neon = hkAmber, ifc = true },
		{ id = "HK_FacetTower_E",   cx =  58, cz = -20, sx = 34, sy = 122, sz = 34, face = -1, col = rgb("224862"), neon = hkMint, facet = true },
		{ id = "HK_PencilRes_SW",   cx = -58, cz =  36, sx = 32, sy = 92,  sz = 36, face =  1, col = resTower,  neon = hkRed },
		{ id = "HK_PencilRes_SE",   cx =  58, cz =  36, sx = 32, sy = 96,  sz = 36, face = -1, col = resTower,  neon = hkAmber },
		{ id = "HK_MarketBlk_W",    cx = -134,cz =   8, sx = 28, sy = 84,  sz = 54, face =  1, col = rgb("3b4450"), neon = hkMint },
		{ id = "HK_HarbourTower_NW",cx = -126,cz = -48, sx = 30, sy = 110, sz = 30, face =  1, col = glassTeal, neon = hkAmber },
	}
	for idx, t in ipairs(towers) do
		local bm = Instance.new("Model")
		bm.Name = "Building_" .. t.id
		bm.Parent = root

		-- Simple structural collider on main tower + stepped podium base
		Kit.box(bm, V(t.sx, t.sy, t.sz), F(t.cx, t.sy * 0.5, t.cz), t.col, steel, nil, nil, true).Name = t.id
		Kit.box(bm, V(t.sx + 2.2, 11.5, t.sz + 2.2), F(t.cx, 5.75, t.cz), rgb("2e363e"), concrete)

		if t.facet then
			-- Bank-of-China-inspired triangular steel cross-bracing facade (clean light line, not neon clutter)
			Kit.box(bm, V(1.1, t.sy * 0.96, 1.3), F(t.cx - t.sx * 0.5 - 0.35, t.sy * 0.5, t.cz) * A(0.28, 0, 0), rgb("b6d8f2"), glow)
			Kit.box(bm, V(1.1, t.sy * 0.96, 1.3), F(t.cx - t.sx * 0.5 - 0.35, t.sy * 0.5, t.cz) * A(-0.28, 0, 0), rgb("b6d8f2"), glow)
			Kit.box(bm, V(22, 26, 22), F(t.cx, t.sy + 12, t.cz), rgb("26526e"), steel)
		elseif t.ifc then
			-- IFC-inspired tapered stepped glass crown
			Kit.box(bm, V(t.sx * 0.78, 22, t.sz * 0.78), F(t.cx, t.sy + 11, t.cz), glassTeal, steel)
			Kit.box(bm, V(t.sx * 0.58, 12, t.sz * 0.58), F(t.cx, t.sy + 28, t.cz), rgb("72b4d8"), glow)
		end

		local fx = t.cx + t.face * (t.sx * 0.5 + 0.55)
		-- Street-level tungsten shop interior glow, corrugated roll-up shutters, angled metal awning, exhaust fan, electric box, drainpipe
		Kit.box(bm, V(0.5, 3.6, t.sz * 0.68), F(fx, 2.2, t.cz), tungsten, glow)
		Kit.box(bm, V(0.4, 3.4, 4.8), F(fx + t.face * 0.15, 2.0, t.cz - t.sz * 0.32), rgb("66707a"), Enum.Material.CorrodedMetal)
		Kit.box(bm, V(3.6, 0.4, t.sz * 0.84), F(fx + t.face * 1.6, 4.5, t.cz) * A(0, 0, -t.face * 0.14), rgb("9c382c"), steel)
		Kit.box(bm, V(0.8, 0.8, 0.8), F(fx + t.face * 0.35, 5.4, t.cz + 6), rgb("42484e"), steel) -- exhaust fan
		Kit.box(bm, V(0.55, 1.3, 0.9), F(fx + t.face * 0.3, 2.4, t.cz + t.sz * 0.38), rgb("545e64"), steel) -- junction box
		Kit.box(bm, V(0.32, t.sy * 0.85, 0.32), F(fx + t.face * 0.25, t.sy * 0.42, t.cz - t.sz * 0.44), rgb("485058"), steel) -- vertical drainpipe

		-- Traditional Chinese projecting facade sign (clear of center lane combat telegraphs)
		local signPart = Kit.box(bm, V(5.4, 2.8, 0.6), F(fx + t.face * 2.8, 13.5, t.cz + 7), t.neon, glow)
		addSignLabel(signPart, signTexts[((idx - 1) % #signTexts) + 1], t.neon, rgb("14181e"))

		Kit.addVariedWindows(bm, t.cx, 12, t.cz, t.sx, t.sy - 16, t.sz, "X", t.face, 640 + idx * 23, tungsten, rgb("b8e6fa"), {})
	end

	-- Glass Bus Shelter on West Sidewalk (Frame 2 foreground street storytelling)
	local busStop = Instance.new("Model"); busStop.Name = "HK_BusShelter_Central"; busStop.Parent = root
	Kit.box(busStop, V(2.4, 0.22, 9.6), F(-34.2, 3.6, -12), rgb("2e3842"), steel)
	local bsGlass = Kit.box(busStop, V(0.18, 3.2, 9.0), F(-35.2, 1.9, -12), rgb("a4d8ec"), Enum.Material.Glass)
	bsGlass.Transparency = 0.45
	Kit.box(busStop, V(0.35, 3.2, 1.8), F(-34.2, 1.9, -7.2), tungsten, glow)

	-- 4. Multi-Level Elevated Glass Pedestrian Footbridge spanning Central Avenue (Y=39.2..44.0 -> 38.5u clear!)
	local walk = Instance.new("Model"); walk.Name = "HK_MidLevelsWalkway"; walk.Parent = root
	Kit.box(walk, V(84, 1.2, 6.4), F(0, 39.2, 8), rgb("3a444e"), concrete, nil, nil, true)
	Kit.box(walk, V(84, 0.85, 6.8), F(0, 44.2, 8), rgb("26323e"), steel)
	local wGlassN = Kit.box(walk, V(82, 3.8, 0.22), F(0, 41.8, 4.9), rgb("a8dce8"), Enum.Material.Glass)
	wGlassN.Transparency = 0.48
	local wGlassS = Kit.box(walk, V(82, 3.8, 0.22), F(0, 41.8, 11.1), rgb("a8dce8"), Enum.Material.Glass)
	wGlassS.Transparency = 0.48
	Kit.box(walk, V(80, 0.35, 1.2), F(0, 43.5, 8), tungsten, glow) -- Warm overhead pedestrian lighting

	-- 5. Victoria Peak Steep Layered Green Hillside & Mid-Levels Terraced Towers (South Z = +95..+220)
	local hill = Instance.new("Model"); hill.Name = "HK_VictoriaPeakHillside"; hill.Parent = root
	for hi, hs in ipairs({
		{ x = -124, z = 152, w = 136, h = 76,  d = 76 },
		{ x =    0, z = 172, w = 178, h = 112, d = 88 },
		{ x =  128, z = 150, w = 136, h = 84,  d = 76 },
	}) do
		Kit.box(hill, V(hs.w, hs.h, hs.d), F(hs.x, hs.h * 0.5, hs.z), rgb("1b422c"), Enum.Material.Grass)
		Kit.box(hill, V(24, 52, 22), F(hs.x - 16 + hi * 8, hs.h * 0.42 + 24, hs.z - 34), resTower, concrete)
		Kit.box(hill, V(20, 2.2, 0.6), F(hs.x - 16 + hi * 8, hs.h * 0.42 + 38, hs.z - 45.4), tungsten, glow)
	end
	-- Peak Tower curved silhouette high on Victoria Peak crest
	Kit.box(hill, V(38, 10, 18), F(0, 118, 162), rgb("d4dce0"), concrete)
	Kit.box(hill, V(32, 2.4, 0.8), F(0, 117, 152.6), tungsten, glow)

	-- 6. Living Hong Kong City Controller (Star Ferries, Left-Hand Drive Traffic, Signals, Civilians, Localized Destruction)
	local living: any = if okLiving and LivingCity and LivingCity.new then LivingCity.new(root) else nil
	WorldHongKong080.applyLighting(if dayMode then "day" else "night_harbour", false)

	return {
		root = root,
		mapId = "HongKong",
		living = living,
		heroCameras = WorldHongKong080.HERO_CAMERAS,
		applyLighting = WorldHongKong080.applyLighting,
		update = function(dt: number?, lite: boolean?, actorPos: Vector3?)
			if living then living:step(dt or 0.0167, lite == true, actorPos) end
		end,
		applyImpact = function(ev: any)
			if living then return living:applyCombatImpact(ev) end
			return { accepted = false }
		end,
		reset = function()
			if living then living:reset() end
		end,
		destroy = function()
			if living then living:destroy() end
			root:Destroy()
		end,
	}
end

return WorldHongKong080
