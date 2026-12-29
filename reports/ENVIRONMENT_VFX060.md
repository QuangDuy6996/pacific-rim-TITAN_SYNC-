# TITAN SYNC — HOLLYWOOD VFX, WIND, POWER GRID, WEATHER/OCEAN & SPATIAL AUDIO 0.6.0 (G15–G19)

- **Worktree / Nhánh:** `TITAN_WORLD060` (`feature/gemini-world060`)
- **Module triển khai:** [`HollywoodVFX060.luau`](file:///C:/Users/QUANG%20DUY/Documents/TITAN_SYNC/TITAN_WORLD060/src/client/HollywoodVFX060.luau)

---

## 1. G15 — VFX Đa Pha Không Cấp Phát Runtime (8 Nhóm × 6 Pha)

- **8 Nhóm VFX:** `ConcreteDebris`, `GlassShatter`, `DustCloud`, `Fire`, `Smoke`, `Sparks`, `WaterSpray`, `Explosions`.
- **6 Pha Vòng Đời:** `Ignition (0–8%) → Expansion (8–25%) → Sustain (25–55%) → Drift (55–80%) → Decay (80–100%) → Cleanup`.
- **Bể đối tượng cấp phát sẵn:** `Lite = 96`, `Balanced = 220`, `Cinema = 420` slot; `runtimeAllocations = 0` trong suốt trận đánh.

## 2. G16 — Hệ Thống Gió Môi Trường (`WorldWindController`)

- Kết hợp gió nền theo thời tiết (có nhịp gió giật hình sin `gust`) + các xung gió hướng tâm (`addWindImpulse`) sinh ra bởi cú đáp `LandingImpact`, nổ `PlasmaBlast` và tiếng gầm `KaijuRoar`.
- Gió trực tiếp cuốn lệch cột khói (`Smoke`, `DustCloud`) theo vector thực tế mỗi khung hình.

## 3. G17 — Lưới Điện Khu Vực Tắt Dần (`PowerGrid060`)

- Thành phố chia thành các quận điện độc lập (`registerDistrict`).
- Khi trạm biến áp (`Transformer`) bị đánh trúng hoặc nhận `ElectricLevel ≥ 0.6`:
  1. Quận mục tiêu lập tức phát hồ quang (`Sparks` + `TransformerArc`), chuyển `POWERED → FLICKERING (1.2s)` với đèn tắt dần tuần tự (`staggeredOffCount`).
  2. Chuyển sang `OUTAGE` (tắt toàn bộ đèn quận đó, trong khi quận khác như `DIST_SOUTH` vẫn `POWERED` bình thường!).
  3. Sau `3.5s` tự bật máy phát dự phòng `EMERGENCY_BACKUP` (ánh sáng đỏ khẩn cấp).
- **Xác minh thực tế tại `T17`:** `POWERED → FLICKERING → OUTAGE → EMERGENCY_BACKUP (DIST_SOUTH stayed POWERED)`.

## 4. G18 — 11 Preset Thời Tiết & Tương Tác Đại Dương

- **11 Preset đầy đủ:** `Clear`, `Overcast`, `Fog`, `LightRain`, `HeavyRain`, `Storm`, `Typhoon`, `Night`, `Dusk`, `BattleSmoke`, `PostBattle`.
- **Tương tác Mưa ↔ Lửa (`T20`):** Dưới `HeavyRain` / `Storm` / `Typhoon`, cường độ lửa giảm theo `fireDampRate` rồi tự chuyển thành cột hơi nước / khói trắng (`firesDamped = 1, finalGroup = Smoke`).
- **Tương tác Bờ Biển ↔ Sóng (`T21`):** Sự kiện `WaterEntry` / `WaterExit` hoặc sập công trình ven biển Vịnh Hạ Long tạo sóng vòng lan rộng (`spawnWaterDisplacement`), phản hồi ngay vào hàm `sampleWaterHeight(x, z)` (`sampleH = 11.72`).

## 5. G19 — 18 Nhóm Âm Thanh Môi Trường Không Gian (`EnvAudio060`)

- Hỗ trợ đủ **18 danh mục:** `ConcreteCrack`, `ConcreteCollapse`, `GlassShatter`, `SteelGroan`, `MetalImpact`, `CarCrush`, `StreetLightSnap`, `TransformerArc`, `PowerShutdown`, `WaterBurst`, `WaveCrash`, `FireRoar`, `RainAmbience`, `Thunder`, `CityTraffic`, `EmergencySiren`, `CivilianEvac`, `HeavyFootstep`.
- Bể giọng cố định (`16 / 32 / 48` theo `Lite / Balanced / Cinema`), suy giảm âm lượng nghịch đảo bình phương theo khoảng cách tới `listenerPos`, và mô phỏng độ trễ tốc độ âm thanh (`delay = dist / 343.0`).
