# HỢP ĐỒNG TÍCH HỢP MÔI TRƯỜNG ↔ MECH / KAIJU — WORLD_MECH_INTEGRATION

**Adapter chính thức cho Claude:** `src/client/WorldBridge.luau` (bọc trực tiếp `WorldMeta`, `DestructionController`, `OceanController`, `WeatherController`, `LightingZones`, `HangarFacility`, `CitySimulation`, `EnvAudio` — **không trùng lặp hệ thống, không chạm RemoteEvent**).

---

## 1. Quy ước Không gian, Tỷ lệ & Kích thước Giới hạn
- **Hệ tọa độ Roblox:** `X+` Đông (phải khi nhìn về Bắc), `Y+` Lên trên, `Z-` Bắc (**hướng Forward chuẩn xuất kích**).
- **Tỷ lệ Stud:** `1 stud ≈ 3.0 m` công trình công nghiệp (`cửa công nhân = 1.45u`, `người đi bộ = 1.35u`, `taxi = 2.4×1.8×5.2u`, `xe buýt = 3.2×3.2×11.8u`, `tầng cao ốc = 5.0u`).
- **Kích thước tối đa Robot (khớp `Rig.luau`):** Cao `≤ 28u` (mẫu thử `25.5u`), vai rộng `≤ 20u`, sải tay `≤ 24u`, bán kính xoay `14u` (mọi hành lang/giao lộ New York, cửa Hangar Thượng Hải và khe đảo Hạ Long đã qua kiểm thử clearance `≥ 24u`).
- **Kích thước tối đa Kaiju / Boss:** Cao `≤ 42u`, sải cánh `≤ 56u` (khe đảo Hạ Long rộng `132u`, vịnh Boss mở `> 220u`, đấu trường Thượng Hải & New York mở `≥ 150u`).
- **Biên chiến đấu chuẩn `Battle.luau`:** `X ∈ [-138, 138]`, `Z ∈ [-147, 147]`; Spawn Mech `(0, 0, 47)`; Tuyến đoàn xe `Z = 90` (`X = -86..+90`); 4 Trụ neo `(±62, ±55)`; Boss `(0, 0, -111)`; Biên ngập / nước sâu `|X| >= 70`.

## 2. Giao diện API `WorldBridge.luau` (Đủ 13 Hàm Chuẩn)

| API | Tham số | Giá trị trả về / Hành vi |
| :--- | :--- | :--- |
| `GetSpawnPoint()` | — | `{ x=0, y=0, z=47, yaw=0 }` khớp `Battle.luau` |
| `GetDeploymentPoint()` | — | Marker `SH_DeployPad` / `NY_DeployPier` / `HL_FloatingDock` |
| `GetBossRevealPoint()` | — | Marker `SH_BossArena` / `NY_WaterfrontBoss` / `HL_BossWaveReveal` (`(0,0.4,-88)`, cửa sổ tầm nhìn `2.4–3.2s`) |
| `GetCameraMarker(name)` | `string` | Trả Marker vùng camera an toàn (`SH_SafeCam_*`, `NY_SafeCam_*`, `HL_SafeCam_Reveal`) |
| `GetSurfaceType(x, z, flooded?)` | `number, number, boolean?` | `"dry" \| "wet_dock" \| "flood_edge" \| "channel" \| "open_water"` |
| `GetGroundHeight(x, z)` | `number, number` | Cao độ mặt sàn/nước tại `(x, z)` |
| `GetWaterLevel(x, z, t?)` | `number, number, number?` | Cao độ sóng động từ `OceanController.GetWaterHeight` |
| `GetWeatherState()` | — | `{ weather, windSpeed, wetness, waveAmp, lightningFlash, allowLightning }` |
| `GetDestructionState()` | — | `{ totalStructures, intact, damaged, collapsed, damagePercent, eventsLogged }` |
| `ApplyVisualImpact(pos, dir, str, rad)` | `Vector3, Vector3, number, number` | Trình diễn nứt/sập công trình, phóng pool mảnh vỡ, tạo sóng nếu chạm nước, báo dân cư tránh & phát âm thanh đổ (không tính sát thương server) |
| `SetBlackout(zone, active)` | `PowerZone, boolean` | Tắt/bật điện độc lập 1 trong 6 khu (`Hangar`, `Docks`, `Residential`, `FinancialDistrict`, `Bridge`, `EvacuationRoute`) |
| `SetAlarm(active)` | `boolean` | Kích hoạt đèn báo động Hangar, chuyển dân cư sang sơ tán & phát còi `EvacSiren` |
| `ResetWorld()` | — | Khôi phục sạch 100% phá hủy, đại dương, thời tiết, đèn điện, Hangar, giao thông/dân cư & âm thanh khi Rematch |

## 3. Hangar 3D API riêng cho Cinematic Xuất Kích (`HangarFacility.luau`)
- `PrepareBay()`, `OpenHangarDoors()` (cánh trượt `HangarDoor_L/R` tại `Z=132` hoặc Hangar 3D 2 lớp mở rộng `44u`, thời gian khuyến nghị `1.6–2.2s`), `CloseHangarDoors()`, `ReleasePlatform()`, `SetAlarm(on)`, `ResetHangar()`.
- Danh sách chi tiết tọa độ 27 Marker xem thêm tại `reports/WORLD050_CLAUDE_MARKERS.md`.
