# GEMINI_080_AUDIO — Hệ Thống Âm Thanh Môi Trường Không Gian 3D (`EnvAudio080.luau`)

- **Mã nguồn:** `src/client/EnvAudio080.luau` (`0` lỗi `luau-analyze`).
- **Chính sách bản quyền:** Chỉ quản lý 26 nhóm tín hiệu môi trường nguyên bản / đã cấp quyền; **KHÔNG trích âm thanh từ phim, KHÔNG nhạc bản quyền, KHÔNG tự upload file âm thanh**.

## 1. 26 Nhóm Tín Hiệu Không Gian (3 Vùng Sinh Thái)
- **Thành phố (12 nhóm):** `CityTraffic`, `CarHorn`, `SignalTick`, `ElevatedTrain`, `EvacSiren` (pri 9), `AmbulanceWail` (pri 7), `CrowdMurmur`, `GlassShatter` (pri 8), `MetalFall` (pri 7), `ConcreteBreak` (pri 8), `BuildingCollapse` (pri 10), `CanyonWind`.
- **Biển (8 nhóm):** `OceanWaves`, `SeaWind`, `HullSplash`, `ShipHorn` (pri 7), `Seabirds`, `FoamHiss`, `UnderwaterImpact` (pri 9), `GiantWaveRoar` (pri 9).
- **Thời tiết (6 nhóm):** `RainLoop`, `GaleWind`, `ThunderRoll` (pri 8), `RainOnMetalRoof`, `RainOnWater`, `RainOnAsphalt`.

## 2. Cơ Chế Xử Lý Không Gian & Kiểm Chứng (`L80_13` PASS)
- **Suy giảm khoảng cách:** `atten = 1 / (1 + d / refDist)`, cắt gọn ngoài `maxDist`.
- **Giới hạn số kênh phát đồng thời & Tranh quyền ưu tiên:** `ULTRA_LITE = 6`, `LITE = 10`, `BALANCED = 16`, `CINEMA = 24`. Khi đầy 6/6 kênh trên `ULTRA_LITE`, âm `BuildingCollapse` (ưu tiên `10`) tự chiếm chỗ `SignalTick` (ưu tiên `1`, `preempted = 1`).
- **Âm thanh dưới nước & Che khuất (Occlusion):** Khi tai nghe xuống dưới mặt nước (`listenerY < waterY`), hệ số thông thấp tự giảm về `0.28` (`lowPassFactor = 0.28`); khi bị tòa nhà chắn (`occluded = true`), giảm về `0.52`; hòa mềm giữa vùng phố và biển bằng `zoneBlend`.
