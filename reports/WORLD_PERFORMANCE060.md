# TITAN SYNC — WORLD PERFORMANCE & MEMORY REPORT 0.6.0 (G21)

- **Worktree / Nhánh:** `TITAN_WORLD060` (`feature/gemini-world060`)
- **Phần cứng phát triển:** Intel Core i5-12450H • Intel UHD Graphics • RAM 16 GB • Windows
- **Lưu ý trung thực:** Các số liệu dưới đây đo thực tế trên **Lune CLI / Luau headless (`tests/world060_destruction_t01_t30.luau` & `tools/build.py`)**; **chưa đo FPS trực tiếp trong Roblox Studio Play Mode** (để tránh tự tạo số liệu FPS chưa kiểm chứng).

---

## 1. Ngân Sách Tài Nguyên Theo 3 Mức Chất Lượng

| Hạng mục | `Lite` (Mobile / Máy yếu) | `Balanced` (PC phổ thông) | `Cinema` (PC cao / Quay dựng) |
|---|---|---|---|
| Bể marker thủng mặt dựng (`breachPool`) | `24` Parts | `48` Parts | `72` Parts |
| Bể dấu vết mặt đường (`SurfaceDamage060`) | `24` Parts | `48` Parts | `72` Parts |
| Bể VFX đa pha (`HollywoodVFX060`) | `96` slots | `220` slots | `420` slots |
| Bể âm thanh không gian (`EnvAudio060`) | `16` voices | `32` voices | `48` voices |
| Sóng mặt biển đồng thời (`maxWaves`) | `8` waves | `16` waves | `28` waves |
| Dân cư sơ tán tối đa (`CivilianDirector060`) | `32` NPCs | `90` NPCs | `180` NPCs |
| Đơn vị cứu hộ tối đa (`EmergencyRouting`) | `4` units | `8` units | `14` units |

---

## 2. Cơ Chế Tối Ưu Cốt Lõi Đã Triển Khai

1. **Event-Driven Active Queue:** `LocalizedDestruction060:step(dt)` và `StreetProps060:step(dt)` chỉ cập nhật các thực thể nằm trong `activeQueue` / `activeIds`. Các tòa nhà và đèn đường nguyên vẹn tốn **`0` chi phí CPU** mỗi khung hình.
2. **Spatial Partitioning Index:** `WorldCombatAdapter060` lập chỉ mục không gian lưới `40×40 studs` (`queryNearbyBuildingIds`) phục vụ tra cứu nhanh khi thành phố mở rộng mật độ cao.
3. **Zero Runtime `Instance.new` & Zero Leak (`T28`, `T30`):**
   - Toàn bộ marker thủng mặt dựng, dấu chân, VFX và giọng âm thanh được cấp phát sẵn trong `new()` và xoay vòng theo con trỏ vòng tròn.
   - Đo thực tế `T30`: `combatNewInstances = 0` trong 25 đợt bắn phá liên hoàn; khởi tạo `153` Instance, `destroy()` thu hồi đủ `153` Instance (`leaked = 0`).
   - Đo thực tế `T28`: 30 vòng Rematch liên tiếp — `runtimeAllocDelta = 0`, `ghosts = 0`.
4. **Adaptive Quality Guard:** Trong `WorldCombatAdapter060:step(dt)`, nếu thời gian xử lý 1 khung hình vượt ngưỡng `12.0 ms`, hệ thống tự động hạ tầng chất lượng `Cinema → Balanced → Lite` để bảo vệ nhịp khung hình.
5. **Đo thời gian xử lý thực tế (Lune CLI — `T24`):**
   - Quận New York `Cinema` với **20 công trình bị hư hại đồng thời + 180 dân cư + VFX + Audio**:
     - `lastStep = 3.191 ms`, `peak = 3.191 ms` (thấp hơn rất nhiều ngưỡng mục tiêu `< 8.0 ms`).
6. **Kiểm tra hồi quy toàn dự án (`tools/build.py`):**
   - Biên dịch `24 KLOC → 763 KB bytecode` (`0.04s`).
   - `perf_leak`: 10 vòng `Lite/Cinema`, `0 runtime Instance.new` trong 300 khung hình chiến đấu, `parts = 1142/1219`, `connections = 121`.
   - `WORLD050_DESTRUCTION_STRESS`: `10/10 PASS (0 FAIL), runtimeAlloc = 0, leaked = 0`.

---

## 3. Hạng Mục Cần Đo Thêm Trong Roblox Studio

- FPS thực tế trên Intel UHD Graphics ở 3 mức `Lite / Balanced / Cinema` khi tải bản `TitanSync_World060_QA.rbxlx` và `TitanSync_DestructionLab060.rbxlx`.
- Thời gian tải mesh `.glb` và bộ nhớ VRAM texture sau khi nhập tài sản PBR AssetLab060 vào Roblox Asset Manager.
