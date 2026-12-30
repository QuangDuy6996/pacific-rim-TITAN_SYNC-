--!strict
-- src/client/ArtDirection080.luau
-- TITAN SYNC ALPHA 0.8.0 — GIAI ĐOẠN 20: Environmental Art Direction (6 Maps Distinct Palettes & Anti-Plastic Guardrails)
-- Controls Lighting, Atmosphere, Bloom (capped <= 0.28), ColorCorrection, Exposure, Contrast, Fog (<= 0.42),
-- Water tint & Emissive balance so NO map looks like plastic toys or crushes detail into pitch black!

local ArtDirection080 = {}
ArtDirection080.VERSION = "0.8.0"

export type MapId080 = "Shanghai" | "NewYork" | "HaLong" | "Tokyo" | "HongKong" | "SanFrancisco"

export type ArtProfile080 = {
	mapId: MapId080,
	paletteSummaryVi: string,
	primaryHex: string,
	secondaryHex: string,
	accentHex: string,
	clockTime: number,
	brightness: number,
	ambientRGB: { number },
	fogColorRGB: { number },
	fogDensity: number,          -- <= 0.42 guaranteed!
	bloomIntensity: number,      -- <= 0.28 guaranteed (no neon blowout!)
	exposure: number,
	contrast: number,
	waterColorRGB: { number },
	minSurfaceRoughness: number, -- >= 0.28 anti-plastic toy guardrail!
}

ArtDirection080.PROFILES = {
	Shanghai = {
		mapId = "Shanghai", paletteSummaryVi = "Cyan, xanh đêm, cam công nghiệp",
		primaryHex = "#16283e", secondaryHex = "#2ce6ff", accentHex = "#ff9b38",
		clockTime = 5.95, brightness = 2.15, ambientRGB = { 104, 122, 144 }, fogColorRGB = { 48, 72, 98 },
		fogDensity = 0.32, bloomIntensity = 0.22, exposure = 0.08, contrast = 0.12,
		waterColorRGB = { 18, 62, 86 }, minSurfaceRoughness = 0.30,
	},
	NewYork = {
		mapId = "NewYork", paletteSummaryVi = "Xám xanh, vàng đô thị, ánh sáng cửa sổ",
		primaryHex = "#2e3946", secondaryHex = "#f5c438", accentHex = "#ffd88a",
		clockTime = 18.25, brightness = 2.25, ambientRGB = { 112, 120, 134 }, fogColorRGB = { 66, 78, 94 },
		fogDensity = 0.30, bloomIntensity = 0.20, exposure = 0.05, contrast = 0.11,
		waterColorRGB = { 26, 52, 70 }, minSurfaceRoughness = 0.34,
	},
	HaLong = {
		mapId = "HaLong", paletteSummaryVi = "Xanh ngọc, xanh rừng, đá xám, ánh nắng ấm",
		primaryHex = "#208c84", secondaryHex = "#2e6b3e", accentHex = "#f6c97a",
		clockTime = 10.2, brightness = 2.75, ambientRGB = { 134, 148, 154 }, fogColorRGB = { 142, 178, 192 },
		fogDensity = 0.24, bloomIntensity = 0.16, exposure = 0.04, contrast = 0.10,
		waterColorRGB = { 28, 146, 138 }, minSurfaceRoughness = 0.36,
	},
	Tokyo = {
		mapId = "Tokyo", paletteSummaryVi = "Neon, xanh tím, đỏ quảng cáo nguyên bản",
		primaryHex = "#181d38", secondaryHex = "#36d6ff", accentHex = "#ff3366",
		clockTime = 21.8, brightness = 1.95, ambientRGB = { 98, 106, 142 }, fogColorRGB = { 42, 48, 82 },
		fogDensity = 0.31, bloomIntensity = 0.26, exposure = 0.10, contrast = 0.14,
		waterColorRGB = { 20, 36, 68 }, minSurfaceRoughness = 0.28,
	},
	HongKong = {
		mapId = "HongKong", paletteSummaryVi = "Xanh biển, ánh đèn dày đặc, tương phản cao",
		primaryHex = "#0f384e", secondaryHex = "#ff9a3c", accentHex = "#42ffaa",
		clockTime = 20.6, brightness = 2.05, ambientRGB = { 102, 122, 138 }, fogColorRGB = { 38, 66, 86 },
		fogDensity = 0.29, bloomIntensity = 0.25, exposure = 0.10, contrast = 0.15,
		waterColorRGB = { 16, 78, 96 }, minSurfaceRoughness = 0.30,
	},
	SanFrancisco = {
		mapId = "SanFrancisco", paletteSummaryVi = "Xanh lạnh, sương trắng, cam hoàng hôn",
		primaryHex = "#4e6d86", secondaryHex = "#dce6ef", accentHex = "#e26a32",
		clockTime = 17.4, brightness = 2.45, ambientRGB = { 126, 136, 148 }, fogColorRGB = { 154, 168, 182 },
		fogDensity = 0.36, bloomIntensity = 0.18, exposure = 0.06, contrast = 0.10,
		waterColorRGB = { 32, 74, 96 }, minSurfaceRoughness = 0.34,
	},
} :: { [MapId080]: ArtProfile080 }

function ArtDirection080.get(mapId: MapId080): ArtProfile080
	return ArtDirection080.PROFILES[mapId] or ArtDirection080.PROFILES.Shanghai
end

function ArtDirection080.validateAll(): (boolean, { string })
	local errs: { string } = {}
	for id, p in pairs(ArtDirection080.PROFILES) do
		if p.bloomIntensity > 0.28 then table.insert(errs, id .. ":bloom_too_high") end
		if p.fogDensity > 0.42 then table.insert(errs, id .. ":fog_too_dense") end
		local avgAmb = (p.ambientRGB[1] + p.ambientRGB[2] + p.ambientRGB[3]) / 3
		if avgAmb < 86 then table.insert(errs, id .. ":ambient_too_dark") end
		if p.minSurfaceRoughness < 0.28 then table.insert(errs, id .. ":plastic_roughness") end
	end
	return #errs == 0, errs
end

return ArtDirection080
