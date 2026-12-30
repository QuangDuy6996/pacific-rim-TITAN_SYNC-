# GEMINI_080_DISASTER — Thiên Tai (15 Sự Kiện), Mất Điện Lan Tỏa & Ngập Lụt Đô Thị

## 1. Hệ Thống 15 Thiên Tai Động (`src/client/DisasterSystem080.luau`)
Đủ 15/15 sự kiện đã kiểm định vòng đời đầy đủ `TELEGRAPH → RAMP → PEAK → RECOVERY → DONE` tại **`L80_04`**:
`Thunderstorm`, `HighWind`, `TropicalTyphoon`, `GiantWaves`, `SeaFog`, `StreetFlood`, `KaijuTremor`, `KarstLandslide`, `WideBlackout`, `CollapseDustCloud`, `WindDebrisPaper`, `OffshoreWaterspout`, `TideShift`, `BridgeRoadDisruption`, `PreBossDarkClouds`.
- **Chống phá hỏng gameplay:** `maxFogDensity ≤ 0.42`, `maxCameraShake ≤ 0.35`, giới hạn số thiên tai chạy song song theo tầng (`ULTRA_LITE=1`, `LITE=2`, `BALANCED=3`, `CINEMA=4`), và chế độ `liteSimplified` tự giản lược hiệu ứng trên `LITE/ULTRA_LITE`.

## 2. Mạng Điện Thành Phố & Mất Điện Lan Tỏa (`src/client/PowerGrid080.luau`)
- **7 khu vực độc lập:** `Harbor`, `Downtown`, `Financial`, `Residential`, `Hospital`, `Transit`, `EvacCorridor`.
- **5 trạng thái (`L80_02` PASS):** `POWERED → UNSTABLE → BLACKOUT → EMERGENCY_POWER → RESTORING → POWERED`.
- **Luật lan truyền & bảo vệ khả năng nhìn:**
  - Sự cố trạm điện lan sang các khu liền kề theo độ trễ `0.75–1.8s` (`cascades = 3`).
  - **Bệnh viện (`Hospital`)** luôn bật ngay nguồn dự phòng `EMERGENCY_POWER`, không bao giờ tối hoàn toàn.
  - Sàn ambient cứng `MIN_AMBIENT_FLOOR_RGB = (86, 98, 118)` giúp robot/Kaiju và cảnh báo chiến đấu luôn rõ nét; xe cứu hộ tự tăng đèn pha `1.65×`.

## 3. Ngập Lụt Đô Thị Ven Biển (`src/client/UrbanFlood080.luau`)
- **6 trạng thái (`L80_03` PASS):** `DRY → WET → SHALLOW_FLOOD → MEDIUM_FLOOD → DEEP_FLOOD → DRAINING → DRY`.
- **4 vùng cao độ khác nhau:** `UnderpassSubway (-1.2u)` ngập sâu nhất (`10.5u`), `HarborWaterfront (0.0u)`, `CentralAvenue (+1.4u)`, `ElevatedHighGround (+4.6u, 5.2u)` nông nhất; 24 mảnh trôi pooled (`0` runtime alloc).
- **API chỉ đọc cho Claude:** `UrbanFlood080:queryWaterLevel(x, z)` trả về `{ depth, state, zoneId, flowX, flowZ, submergedRatio27u, wallWaveSplash }` — **không tự sửa tốc độ robot hay cơ chế chiến đấu**.
