# TITAN SYNC — SHATTERDOCK 07 HANGAR V3.0: HỒ SƠ BÀN GIAO CHO CODEX & CLAUDE

- **Nhánh Git:** `feature/world050` (trong worktree `TITAN_WORLD050`)
- **Phạm vi bàn giao:** Toàn bộ kiến trúc, tài sản Blender, 12 vật liệu PBR, 10 module Luau độc lập, Place QA `build/QA_Hangar_V3.rbxlx` và bộ kiểm thử tự động của **Shatterdock 07 (Hangar & Maintenance V3.0)**.
- **Cam kết 0 xung đột:** Không chỉnh sửa bất kỳ tệp nào của Codex hay Claude (`Play.client.luau`, `Port.luau`, `Hud.luau`, `Battle.luau`, `Rig.luau`, `HeroRig.luau`, `AnimMath.luau`, `Effects.luau`, `Cinematic.luau`, `src/server/*`, `tools/build.py`).

---

## 1. Cách Tích Hợp Trực Tiếp Với Hệ Thống Của Claude (`MechMaintenance.luau` & `Deployment.luau`)

### A. Bảo dưỡng & Khởi động trong Hangar (`MAINTENANCE_CONTRACT050.md`)
Module chính: `src/client/HangarEnvironment.luau` (tự động require 8 module con cùng thư mục `src/client/`).

```luau
local HangarEnvironment = require(path.HangarEnvironment)
local env = HangarEnvironment.new()
env:Initialize(context)       -- context: { parent?, map?, quality?, reduceFx?, camera?, reactor?, heat?, sockets?, panels? }
env:Start()
-- Trong vòng lặp timeline của Claude:
env:HandleEvent(name, data)   -- Hỗ trợ đủ 16/16 sự kiện hợp đồng!
env:Update(dt, context)       -- Cập nhật ánh sáng theo reactor/heat, IK 4 tay hàn theo sockets, cầu trục theo panels[p].hook khi held==true!
-- Kết thúc / bỏ qua / tái sử dụng:
env:Skip()                    -- Dừng tức thì mọi tia hàn/tay máy, rút sàn, ngắt cáp, mở cổng, không để hiệu ứng treo
env:Reset()                   -- Đưa sạch về trạng thái sẵn sàng cho trận/robot tiếp theo
env:Destroy()                 -- Hủy 100% Instance (đã kiểm chứng leaked=0)
```

- **Đảm bảo khoảng hở (Clearance):** Sàn công tác lúc mở giữ khoảng hở tối thiểu **`3.5 studs`** (`>= 2.5 studs` theo hợp đồng Claude); khi nhận sự kiện `ReleasePlatform` sẽ rút gọn về **`8.9 studs`** ngoài bao thân (hoàn toàn thoáng bao thao tác `24W × 28H × 14D`).
- **Đảm bảo 0 cấp phát runtime:** Toàn bộ 327 Instance (kể cả bể 54 Part của `WeldingFX`) được cấp phát 1 lần trong `Initialize()`.
- **Hỗ trợ API tiện ích độc lập (Mục 16):** `Init`, `StartMaintenance`, `StartInspection`, `StartRepair`, `ConnectPower`, `RetractTools`, `RetractPlatforms`, `OpenDeploymentGate`, `SetAlarm`, `SetQuality`.

### B. Triển khai thả xuống biển (`DEPLOYMENT_CONTRACT050.md`)
Trong `src/client/MaintenanceBridge.luau`, gọi `MaintenanceBridge.NewDeploymentEnvironment()` để nhận đối tượng thực thi đủ 7 hàm (`Initialize`, `Start`, `Update`, `HandleEvent`, `Skip`, `Reset`, `Destroy`), hỗ trợ:
- Solo (4 trực thăng + 4 cáp treo `robots[1].lift[1..4]`) và Dual (8 trực thăng cho 2 robot).
- Mất kết nối giữa chuyến: khi `robots[2]` biến mất khỏi `context`, cụm trực thăng thứ 2 tự thả cáp và ẩn gọn không gây lỗi `nil` hay rò rỉ.
- Hiệu ứng vòng sóng khi `WaterEntry`, `GroundContact`, `FirstStep`.

---

## 2. Danh Sách Tài Sản Blender & Texture PBR Cần Import Vào Roblox Studio (Nếu Muốn Nâng Từ Fallback Lên Cinema MeshPart)

1. **Master Scenes:**
   - `art/hangar_v3/blender/Shatterdock07_V3.blend` (Toàn bộ nhà chứa 12 khu vực A–L + bản đọc TS01 chuẩn `H=27`)
   - `art/hangar_v3/blender/HangarV3_ModularKit.blend` (6 bộ asset tái sử dụng đã tách sạch)
2. **File xuất Game-Ready (`art/hangar_v3/exports/`):**
   - Nhập thẳng (< 10,000 tris/mesh): `WeldingArm_6DOF_V3_LOD0.glb/.fbx` (`1,680t`), `DoubleGirderCrane_V3_LOD0.glb/.fbx` (`2,212t`), `PipeNetwork_Umbilicals_V3_LOD0.glb/.fbx` (`6,400t`), `HBeamPortal_V3_LOD0.glb/.fbx` (`7,456t`) — kèm sẵn `LOD1.glb` (-55% tris) và `COL.glb` (12 tris).
   - Lưu ý tách cụm trước khi upload Studio: `CatwalkModule_V3` (`30,796t` = 6 tầng gộp) nên tách 1 tầng đơn (`~5,100t`) rồi nhân bản trong Studio; `TechCrew_PPE_V3` (`24,312t` = 16 kỹ sư gộp) nên xuất 1 kỹ sư chuẩn (`~1,520t`) rồi nhân bản.
3. **Thư viện 12 bộ PBR `512×512` (`art/hangar_v3/textures/`):** `m01_dark_steel` → `m12_heat_steel` (mỗi bộ có đủ `albedo`, `normal`, `rough`, `metal` sẵn sàng tạo `SurfaceAppearance`).

---

## 3. Danh Sách Kiểm Thử Studio Còn Chờ Codex Nghiệm Thu

- [ ] Mở `build/QA_Hangar_V3.rbxlx` trong Roblox Studio, xác nhận không có lỗi đỏ trong Output.
- [ ] Chạy thử `HangarEnvironment.luau` nối thật với `MechMaintenance.luau` của Claude cho đủ 4 robot (`Gipsy`, `Striker`, `Atlas`, `Hunter`) và 6 clip.
- [ ] Đo FPS thực tế & MicroProfiler trên Intel UHD Graphics cho 3 mức `Cinema` / `Balanced` / `Lite`.
- [ ] Kiểm tra trực quan khoảng hở sàn rút và móc cầu trục bám `context.panels[name].hook` khi robot cử động thật.
- [ ] Quyết định danh sách MeshPart ưu tiên upload lên Roblox Asset Manager (nên ưu tiên `WeldingArm_6DOF_V3` và `DoubleGirderCrane_V3` trước vì nhẹ nhất và tăng chất lượng thị giác mạnh nhất!).
