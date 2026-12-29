# TITAN SYNC — WORLD050 LIVING CITIES & DESTRUCTION: HỒ SƠ BÀN GIAO CHO CODEX

- **Worktree:** `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD050`
- **Nhánh Git:** `feature/world050`
- **Cam kết 0 xung đột:** Toàn bộ **8 module Luau mới** đứng độc lập trong `src/client/`, **không sửa đổi** bất kỳ tệp nào của Codex/Claude (`Battle.luau`, `Rig.luau`, `HeroRig.luau`, `AnimMath.luau`, `Effects.luau`, `Cinematic.luau`, `Play.client.luau`, `Port.luau`, `Hud.luau`, `src/server/*`, `tools/build.py`), và **giữ nguyên 100% tương thích ngược** với toàn bộ module World050 trước đó (`tests/world050.luau` và `tests/world_matrix050.luau` đều PASS 100%).

---

## 1. Danh Mục 8 Module Luau Mới Sẵn Sàng Tích Hợp (`src/client/`)

1. `DestructionConfig.luau` — Định nghĩa 5 trạng thái (`STATE 0..4`), 6 vùng va chạm, 5 họ vật liệu (`GlassCurtain`, `ReinforcedConcrete`, `BrickMasonry`, `SteelFrame`, `LimestoneKarst`), hàm động năng & bảng ngân sách `Lite`/`Balanced`/`Cinema`.
2. `TrafficGraph.luau` — Đồ thị làn đường 2 chiều/6 làn/giao lộ/cầu vượt/luồng biển cho cả 3 bản đồ + đèn giao thông + vùng phong tỏa khi nhà sập & tìm làn vòng tránh.
3. `VehiclePool.luau` — Bể 108 phương tiện cấp phát trước (16 loại xe/tàu/trực thăng) + biến dạng móp bẹp/vỡ kính/sụp gầm + cháy cục bộ có kiểm soát (~8–20%).
4. `TrafficController.luau` — Điều phối giao thông sống (108 Cinema / 56 Balanced / 24 Lite), giữ khoảng cách, dừng đèn đỏ, né đường sập, chế độ Sơ Tán (`Evacuating`), sóng tàu Hạ Long, tắt sạch khi unload.
5. `FireSmokeController.luau` — Bể cháy đa tầng & khói trôi theo gió giới hạn trong suốt `>= 0.48` không che tầm nhìn chiến đấu.
6. `EnvironmentalFX.luau` — Dấu chân nứt đường giới hạn pool, vòi nước/hơi nước nắp cống, cột đèn rung & gãy đổ, mất điện khu vực (`Blackout`).
7. `WaterDisplacement.luau` — Sóng lan rộng, cột nước trắng, bọt chân robot, biên độ sóng cho tàu (chỉ kích hoạt khi `pos.Y <= waterY + 3.5`).
8. `WorldDestructionSystem.luau` — Bộ điều phối trung tâm tích hợp tất cả + 7 sự kiện giao tiếp với Claude (`WORLD_MECH_CONTRACT050.md`) + `ExportSnapshot()`/`ApplySnapshot()` cho Multiplayer & Late-Join Rejoin + `StepDynamicQuality()`.

---

## 2. Hợp Đồng Giao Tiếp & Tài Sản Cho Codex Nghiệm Thu

- **Hợp đồng dữ liệu Claude ↔ Gemini:** Xem chi tiết tại `reports/WORLD_MECH_CONTRACT050.md`.
- **Place QA mở ngay trong Roblox Studio:** `build/QA_Shanghai_LivingDestruction.rbxlx` (`515 Parts`, `6 lights`, `108 xe`, `24 tòa phá hủy`, `8 module` trong `StarterPlayerScripts/WorldLiving050`).
- **Tài sản 3D Pre-Fractured Game-Ready (đều `< 2,800 tris/mesh`!):**
  - `art/world050_cities/exports/shanghai/ShanghaiTower_State0..4_LOD0.glb/.fbx` + `LOD1.glb`
  - `art/world050_cities/exports/newyork/NYC_Brick_State0/2/4_LOD0.glb/.fbx`
  - `art/world050_cities/exports/halong/HaLong_HeroKarst_LOD0.glb`
  - 27 texture PBR `512×512` tại `art/world050_cities/textures/city_*_*.png`
- **Việc Studio còn chờ Codex duyệt:**
  - [ ] Mở `build/QA_Shanghai_LivingDestruction.rbxlx` trong Roblox Studio, kiểm tra Output sạch.
  - [ ] Đo FPS thực tế & MicroProfiler trên Intel i5-12450H / Intel UHD cho `Lite` / `Balanced` / `Cinema`.
  - [ ] Nối `ExportSnapshot()` / `ApplySnapshot()` vào server replication cho các tòa nhà chiến đấu quan trọng.
  - [ ] Phê duyệt upload bộ 5 mesh `ShanghaiTower_State0..4` (`1.7k–2.8k tris`) và 27 texture PBR lên Roblox Asset Manager.
