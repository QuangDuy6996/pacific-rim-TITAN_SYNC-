# GEMINI_WEATHER070 — Thời Tiết, Ánh Sáng 10 Preset & 20 Loại VFX Vật Liệu

## 1. Hệ Thống 10 Preset Thời Tiết & Ánh Sáng (`src/client/WeatherLighting070.luau`)
Tất cả 10 preset (`Dawn`, `Morning`, `Noon`, `Sunset`, `Night`, `LightRain`, `HeavyRain`, `Storm`, `Fog`, `CityBlackout`) đều có thể chuyển đổi nóng trong Studio (`build/TitanSync_World070_MasterQA.rbxlx`) và được kiểm định tự động tại **`W70_04`**:

| Preset | ClockTime | Ambient RGB | Fog Density | Độ tương phản silhouette | Đèn phố / Đèn xe / Đèn mái |
| :--- | :---: | :---: | :---: | :---: | :--- |
| `Dawn` | 6.15 | `(128,124,140)` | `0.28` | `5.4` | Bật / Bật / Bật |
| `Morning` | 9.00 | `(142,152,166)` | `0.20` | `6.2` | Tắt / Tắt / Tắt |
| `Noon` | 12.60 | `(152,160,170)` | `0.16` | `6.8` | Tắt / Tắt / Tắt |
| `Sunset` | 17.70 | `(134,112,118)` | `0.29` | `5.6` | Bật / Bật / Bật |
| `Night` | 22.40 | `(96,112,134)` | `0.30` | `5.1` | Bật / Bật / Bật |
| `LightRain` | 16.40 | `(114,126,140)` | `0.31` | `4.9` | Bật / Bật / Bật |
| `HeavyRain` | 5.85 | `(104,120,140)` | `0.34` | `4.8` | Bật / Bật / Bật |
| `Storm` | 21.20 | `(92,108,132)` | `0.38` | `4.6` | Bật / Bật / Bật (có chớp sét) |
| `Fog` | 7.20 | `(126,136,148)` | `0.42` | `4.4` | Bật / Bật / Bật |
| `CityBlackout` | 23.00 | `(86,98,118)` | `0.36` | `4.3` | Tắt / Bật / Bật (đèn xe & báo mái sáng) |

- **Bảo đảm độ dễ nhìn chiến đấu (`W70_04`):** `minAmbient = 100.7 ≥ 85` (robot & Kaiju không bị bệt đen), `maxFog = 0.42 ≤ 0.44` (không sương trắng mù che tín hiệu đòn), `minContrast = 4.3 ≥ 4.2`.

## 2. Hệ Thống 20 Loại VFX Theo Chất Liệu (`src/client/CinematicVFX070.luau`)
- **Đủ 20/20 loại tái sử dụng bằng bể cố định (0 runtime `Instance.new`):** `ConcreteDust`, `RoadDust`, `GlassShards`, `MetalShards`, `BrickShards`, `ElectricSparks`, `LocalFire`, `BlackSmoke`, `WhiteSmoke`, `Steam`, `FlyingPaper`, `TreeLeaves`, `SeaFoam`, `WaterColumn`, `WaterDroplets`, `ShockwaveRing`, `FallingRock`, `DirtSpray`, `FlickeringLamp`, `RoadSkidMark`.
- **Phân nhánh đúng chất liệu (`spawnForMaterial`, `W70_05`):** Kính vỡ tạo `GlassShards + WhiteSmoke`, gạch tạo `BrickShards + ConcreteDust`, kim loại tạo `MetalShards + ElectricSparks`, nước tạo `WaterColumn + WaterDroplets + SeaFoam`, mặt đường tạo `RoadDust + DirtSpray + RoadSkidMark`, đá karst tạo `FallingRock + ConcreteDust`, cây/gỗ tạo `TreeLeaves + DirtSpray`.
- **Ngân sách pooling & distance culling:** `Lite = 72 slots (dist × 0.65)`, `Balanced = 156 slots (dist × 0.85)`, `Cinema = 280 slots (dist × 1.00)`. Kiểm định `W70_05`: 20/20 loại + 8 vật liệu PASS, `runtimeAlloc = 0`.
