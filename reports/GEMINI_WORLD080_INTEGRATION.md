# TITAN SYNC ALPHA 0.8.0 — INTEGRATION CONTRACT & ISOLATED VERIFICATION REPORT (M16, M17, M22)

- **Worktree / Branch:** `TITAN_WORLD080` / `feature/world080` (`fca65cc`)
- **Đối chiếu trực tiếp (chỉ đọc):**
  - Claude `TITAN_MASTER060` (`a587f1f`): `src/shared/CombatWorld.luau` (v0.7.0, 26 sự kiện + `payload070`) và `src/shared/Blocks.luau` (`B.from(buildings)`).
  - Codex `TITAN_HALONG_INTEGRATED`: `Bay.inc`, `build.cjs`, `live.json`, `CODEX_HALONG_INTEGRATED.md`, `HaLong_MCP_HUD.jpg`.
- **Ranh giới sở hữu đã tuân thủ 100%:** `0` chỉnh sửa tới `Battle.luau`, `Host.server.luau`, `Play.client.luau`, `Config.luau`, `CombatWorld.luau`, `HeavyLocomotion.luau`, `MechActor.luau`, `PilotActor.luau`, `Deployment.luau`, `DropScene.luau`, `DropAir.luau`, `tools/build.py` hoặc bất kỳ worktree nào khác.

---

## 1. Hợp đồng Kết nối Sự kiện Chiến đấu (`src/client/WorldCombatAdapter080.luau`)

### 1.1 Tương thích 2 chiều: Chuẩn M17 (15 sự kiện) + Claude `CombatWorld.luau` v0.7.0 (26 sự kiện)
- **Gọi trực tiếp từ Claude `CombatWorld.attach(adapter)`:**
  - `CombatWorld.attach(adapter)` kiểm tra `adapter.dispatch` và gọi `adapter:dispatch(e.type, W.payload070(e))`.
  - `WorldCombatAdapter080:dispatch(...)` tự động ánh xạ đủ 26 tên sự kiện của Claude (`FootPlant`, `HeavyStomp`, `RocketPunchImpact`, `BladeImpact`, `PlasmaImpact`, `MissileImpact`, `BodyCollision`, `ShoulderCollision`, `TailSweep`, `GrappleLock`, `GrappleRelease`, `FacadeBreach`, `HeavyLanding`, `StructuralImpact`, ...) sang 15 bộ xử lý chuẩn M17!
- **Schema chuẩn M17 (`CombatEvent080`):**
  `{ eventId, eventType, actorId, targetId, buildingId, propId, position, direction, velocity, massClass, radius, impulse, timestamp, confirmed }`
- **Bảo vệ an toàn đồng bộ Server/Client:**
  1. **Chống lặp sự kiện (`eventId` LRU 512):** Đã kiểm chứng `dedupDropped = 1` khi gửi trùng `SC01`.
  2. **Cổng xác nhận máy chủ (`confirmed`):** Sự kiện chưa xác nhận (`confirmed == false`, ví dụ `GrappleThrow` từ `CombatWorld.payload070`) chỉ chạy hiệu ứng kính/bụi/mảnh vỡ nhỏ (`Level <= 3`), **tuyệt đối không tự ý sập công trình** phía client!
  3. **Tương thích `Blocks.luau`:** `ShanghaiModularCatalog080.toClaudeBlocksFormat(placements)` xuất trực tiếp mảng `{ id, cx, cz, sx, sz, sy, materialClass, destructible }` nạp thẳng vào `Blocks.from(buildings)`.

### 1.2 Kết quả 8 Kịch bản Chiến đấu Vật lý (M17 Harness — `CLI_SIMULATION`)
| # | Kịch bản kiểm thử | Kết quả | Trạng thái |
|---|---|---|---|
| 1 | Robot đẩy Kaiju xuyên mặt kính tòa nhà | `H_SkyscraperA` vỡ mặt kính & chuyển cấp `>= 2` | `PASS` |
| 2 | Kaiju ném Robot vào cao ốc (va chạm tầng cao) | Hư hại tầng trên, **`Foundation == 100` (không hư móng!)** | `PASS` |
| 3 | Ngã đè lên ô tô | Bẹp mui / vỡ kính (`dmg >= 80`), **`exploded == false`** | `PASS` |
| 4 | Vật lộn quật đổ cột điện | Bẻ gãy cột + phát `ElectricSparks` | `PASS` |
| 5 | Đuôi Kaiju quét nhịp cầu (`TailSweep` qua `dispatch`) | Kích hoạt `SectionalSpanDrop` | `PASS` |
| 6 | Nện mạnh xuống mặt đường (`HeavyStep`) | Nứt vỡ nhựa đường (`dmg >= 70`) | `PASS` |
| 7 | Đấm hụt trúng hông trái công trình | Mặt đứng **Trái** hư hại trước mặt **Phải** (`Left < Right`) | `PASS` |
| 8 | Rơi từ cầu xuống nước (`WaterEntry`) | Kích hoạt cột nước & sóng xung kích `HaLongOcean080` | `PASS` |

---

## 2. Hợp đồng 7 Anchor của `SupportHangar080` (M16 — Độc lập với Hangar chính của Claude)

`SupportHangar080.luau` & `art/world080_overhaul/SupportHangar080.blend` là khu xưởng hỗ trợ / sửa chữa phụ trợ, gắn thuộc tính `DoesNotOverrideMainHangar = true`, xuất đủ **7 Anchor** dưới thư mục `SupportAnchors`:

| # | Tên Anchor | Tọa độ tương đối (Roblox Studs) | Khoảng trống | Mục đích chờ Claude/Codex nối |
|---|---|---|---:|---|
| 1 | `RoofDoorAnchor` | `(0, 58, 0)` | `44u` | Trục bản lề / trượt mở cửa mái hai cánh |
| 2 | `HelicopterLiftAnchor` | `(0, 76, 0)` | `60u` | Điểm treo trực thăng cẩu phía trên cửa mái |
| 3 | `MaintenanceArmAnchor` | `(-15, 22, 0)` | `16u` | Khớp tay máy thủy lực bảo trì vai mech |
| 4 | `CraneRailAnchor` | `(0, 47, -26)` | `38u` | Đường ray cầu trục trần 200 tấn |
| 5 | `RepairStationAnchor` | `(0, 0, 0)` | `32u` | Bệ sàn sửa chữa trung tâm (chuẩn 27u Mech) |
| 6 | `PilotEntryAnchor` | `(0, 24.5, 13.5)` | `10u` | Đầu cầu dẫn phi công ngang khoang lái |
| 7 | `DeploymentCableAnchor` | `(14, 34, 0)` | `14u` | Điểm neo cáp tời triển khai hai bên sườn |

---

## 3. Khuyến nghị Tích hợp cho Codex vào `TitanSync_HaLong.rbxlx` (Khắc phục lỗi `Bay.inc`)

1. **Thay 2 cụm `Gemini_Karst_1/2` (LOD2 `EditableMesh` double-offset)** bằng **24 `MeshPart` độc lập** nhập từ `art/world080_overhaul/exports/halong24/HL24_01..24_LOD0.glb` (8 đảo cận chiến) & `LOD1.glb` (16 đảo trung/hậu cảnh) theo đúng toạ độ trong `manifest_halong24.json`.
2. **Gắn `SurfaceAppearance` PBR** dùng bộ 4 PNG tại `art/world080_overhaul/textures/halong24/` (`HaLong_Limestone_*`, `HaLong_WetTidal_*`, `HaLong_Canopy_*`).
3. **Nối `WorldCombatAdapter080`** trực tiếp vào `CombatWorld.attach(adapter)` và bật `HaLongWaterCalibration080` (`SEA = 13.02u`, `49.3%` Titan / `50.6%` Kaiju).
4. **Nghiệm thu Studio Play thực tế (M22 — hiện `NOT VERIFIED`):**
   - Trong phiên này có 3 tiến trình `RobloxStudioBeta` bên ngoài (`PID 22096, 32660, 34760`) đang chạy → **KHÔNG** tự động mở hay can thiệp Studio.
   - Đánh dấu rõ ảnh `TITAN_HALONG_INTEGRATED/HaLong_MCP_HUD.jpg` trước đây là **`NOT VERIFIED (Lỗi chụp HUD nền trắng, chưa thấy 3D)`**.
   - Codex mở `build/TitanSync_World080_MasterQA.rbxlx` (298.9 KB, XML `<roblox version="4">`) để kiểm tra nút bấm 3 map, 12 thời tiết, phá hủy, nước, camera và ghi nhận FPS Roblox Studio thực tế.
