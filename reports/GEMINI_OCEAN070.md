# GEMINI_OCEAN070 — Đại Dương Vịnh Hạ Long & Phản Ứng Mặt Nước Mở Rộng

## 1. Kiến Trúc Mặt Nước & Độ Sâu Theo Tỷ Lệ Robot `27u`
- **Bản đồ đáy biển liên tục (`HaLongBathymetry.luau`, `HL01–HL03`):**
  - Ven đảo (`Shoal`): `11.0%` chiều cao robot (`~2.99u`), chuyển mượt `maxStepDelta = 0.780 studs/stud`.
  - Vùng chiến đấu (`Combat`): `32.5%` chiều cao robot (ngập ngang gối).
  - Vùng sâu (`Deep`): `49.4%` và rãnh Kaiju (`Abyss`): `84.0%`, phân sắc xanh ngọc theo độ sâu (`shoalG=0.62 > combatG=0.41 > abyssG=0.17`).
- **Sóng Gerstner đa tầng & Fast-Path (`HaLongOceanEngine.luau`):** `sampleHeightFast` 0 cấp phát bảng, gợn sóng nhỏ giao thoa, xoáy nước (`addWhirlpool`), bọt sóng & bọt khí dưới nước cố định trong pool (`Lite=36 / Balanced=84 / Cinema=160`).

## 2. Mở Rộng Alpha 0.7.0 — Phản Ứng Chiến Đấu Dưới Nước & Đô Thị (PHẦN 15 & 16)
- **`onMechWaterFall(pos, dir, mass)`:** Tạo 2 luồng đẩy nước hai bên thân giáp + cột nước rơi lớn + bong bóng khí + sóng xung kích lắc tàu xung quanh.
- **`onKaijuDive(pos, dir, speed)`:** Tạo xoáy nước hút (`addWhirlpool`), chuỗi bong bóng nổi dọc hướng di chuyển dưới nước và sóng nhiễu mặt biển báo trước hướng trồi lên.
- **`onKaijuEmerge(pos, dir, mass)`:** Cột nước trồi cực đại + vòng sóng lớn `R=130u` + xung lực lắc tàu thuyền gần đó (`_emitVesselImpulse`).
- **`HaLongDropFXBridge.luau` (`W70_11`):** Bảo toàn nguyên vẹn **8 pha hàng hải chuẩn (`CONTRACT_STAGES = 8`)** theo `AI_SHARED/NEXT_STEPS.md`, đồng thời chấp nhận thêm pha mở rộng **`UrbanLanding`** (`EXTENDED_STAGES = 9`) cho chuyển tiếp trực thăng thả robot xuống mặt đường thành phố.

## 3. Kết Quả Kiểm Chứng & Hình Ảnh
- **`tests/halong_ocean_overhaul.luau`:** **18/18 PASS (0 FAIL)** (`combatAlloc=0`, `leaked=0`).
- **`tests/world070_master_suite.luau` (`W70_11`, `W70_14`):** `CONTRACT_STAGES=8` nguyên vẹn, `UrbanLanding=OK`, `onMechWaterFall`/`onKaijuDive`/`onKaijuEmerge` sinh đúng `plumes=2, rings=4, foam=34, vesselImpulses=3`; stress **20 sóng tác động liên tiếp** `runtimeAlloc=0`.
- **Tài sản & Render `[BLENDER RENDER]`:** 12 đảo karst `48` GLB (`LOD0/LOD1/LOD2/COL`), video flythrough `HaLong_Bay_CinemaFlythrough.mp4`, và bảng 12 góc mới **`renders/world070_master/HaLong_12Shot_Board070.png`** (đã tự kiểm định bằng `read_file`).
- **`[CHỜ ROBLOX STUDIO PLAY]`:** Chưa đo FPS nước thực tế trong Roblox Studio Play Mode.
