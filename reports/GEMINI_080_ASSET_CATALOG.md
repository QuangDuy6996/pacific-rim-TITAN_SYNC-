# GEMINI_080_ASSET_CATALOG — Danh Mục Tài Sản 3D Blender 5.3 & HTML Catalog

- **Catalog HTML cục bộ có thumbnail & thông số:** [`art/world080/ASSET_CATALOG_080.html`](../art/world080/ASSET_CATALOG_080.html)
- **Báo cáo kiểm định mesh tự động JSON:** [`art/world080/asset_audit_080.json`](../art/world080/asset_audit_080.json) (**`15/15` asset, `60` GLB, `allValidationPass = true`**, `0` đảo mặt, `0` NaN, `0` biến dạng transform chưa áp dụng, pivot đặt chuẩn đáy-tâm, mọi `COL` = `12 tris / ~1.5 KB`).

## 1. Tài Sản Mới Alpha 0.8.0 (15 Bộ × 4 Cấp = 60 GLB)
- **Gói Quân Đội Hỗ Trợ (`art/world080/MilitarySupport080_Pack.blend`):** 10 đơn vị `M080_{ArmoredVehicle,CommandVehicle,TransportTruck,RescueVehicle,ReconHelicopter,RescueHelicopter,SupportAircraft,PatrolBoat,ObserverDrone,MobileCommandPost}_{LOD0,LOD1,LOD2,COL}.glb` (`564–1,228 tris` LOD0; `12 tris` COL).
- **Gói Nội Thất & Dưới Lòng Đất (`art/world080/InteriorUnderground080_Pack.blend`):** 5 bộ `I080_{Office,Residential,Mall,Warehouse}InteriorKit` + `U080_SubwayTunnelModule` (`380–760 tris` LOD0; `12 tris` COL).
- **3 Cảnh Thành Phố Mới Blender 5.3:**
  - `art/world080/Tokyo_City080.blend`
  - `art/world080/HongKong_City080.blend`
  - `art/world080/SanFrancisco_City080.blend`

## 2. Bộ Ảnh & Video Nghiệm Thu `[BLENDER_RENDER]` (`renders/world080/`)
- **Showcase 3D:** `MilitarySupport080_Showcase.png`, `InteriorUnderground080_Showcase.png`, `ThreeNewCities_Showcase080.png`, 15 ảnh thumbnail tại `renders/world080/thumbs/`.
- **Ảnh Hero 3 Thành Phố Mới:** `Tokyo_Hero080.png`, `HongKong_Hero080.png`, `SanFrancisco_Hero080.png`.
- **6 Bảng Nghiệm Thu Đủ 20 Góc (Riêng Hạ Long 30 Góc = 130 Góc Tổng Cộng):**
  - `Shanghai_20Shot_Board080.png` (`1624×782`, 20 góc)
  - `NewYork_20Shot_Board080.png` (`1624×782`, 20 góc)
  - `HaLong_30Shot_Board080.png` (`1828×916`, 20 góc chuẩn + 10 góc biển mở rộng)
  - `Tokyo_20Shot_Board080.png` (`1624×782`, 20 góc)
  - `HongKong_20Shot_Board080.png` (`1624×782`, 20 góc)
  - `SanFrancisco_20Shot_Board080.png` (`1624×782`, 20 góc — đã polish)
- **Video Flythrough:** `renders/world080/LivingWorld080_NewCities_Flythrough.mp4` (`640×360`, 24fps H.264).
- **Tài sản kế thừa bảo toàn nguyên vẹn:** 24 GLB Modular 070 (`art/world070/exports/modular070/`), 48 GLB Karst Hạ Long (`art/halong_overhaul/exports/glb/`), 8 GLB tiền nứt (`art/world070/exports/s1_fractured/`).
