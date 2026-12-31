# CLAUDE INTEGRATION PATCH GUIDE — HONG KONG 080 (VICTORIA HARBOUR)

- **Worktree bàn giao (chỉ đọc):** `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD080` (`feature/world080`)
- **Nguyên tắc:** Gemini không chạm mã combat, rig, server, `Play.client.luau`, `WorldSwitch.luau` hay nhánh `integration/claude080` của Claude. Tài liệu này cung cấp chính xác các điểm nối gọn nhất để Claude/Codex ghép bản đồ Hong Kong 080 vào bản tích hợp chính.

---

## 1. Hợp Đồng Bản Đồ & Không Gian (`WorldHongKong080.luau`)
- **Root Folder Name:** `World_HongKong_VictoriaHarbour` (giữ nguyên tiền tố `World_` tương thích `CameraClear` của Claude).
- **MAP_ID:** `"HongKong"`
- **API công khai (giữ nguyên tương thích ngược 100%):**
  ```lua
  local WorldHK = require(client.WorldHongKong080)
  local hk = WorldHK.build(workspace, dayMode) -- trả về { root, mapId, living, heroCameras, applyLighting, update, applyImpact, reset, destroy }
  hk.applyLighting("night_harbour" | "evening" | "day", liteMode)
  ```
- **Tọa độ chiến đấu chuẩn hóa (khớp `src/shared/WorldHeightQuery080.luau`):**
  - **Bắc (`-Z`):** Vịnh Victoria (`Z < -85`, độ sâu `8.4..16.0u`, mặt nước `Y = -0.35`, phía bên kia vịnh là Kowloon/TST `Z = -340..-510`).
  - **Central Pier 7 (Bến Phà Sao):** `Z = -85 .. -55`, `Y = 0.0`.
  - **Đại lộ Central ướt sau mưa (lái xe BÊN TRÁI — Hong Kong):** `X = -39 .. +39` (rộng `78 stud`), `Z = -55 .. +65`, `Y = 0.0`.
  - **Cầu bộ hành kính Mid-Levels (`HK_MidLevelsWalkway`):** `Z = +8`, gầm thoáng **`38.5 stud`** (`Y = 39.2 .. 44.2`) — đủ khoảng không cho Titan `27u`, Kaiju `34.4u` và đòn quăng vật!
  - **Khu sân chung cư Quarry Bay Monster Building (Chuyển vị nghệ thuật phía Đông):** `X = +112 .. +144`, `Z = -14 .. +38`.
  - **Nam (`+Z > +65`):** Sườn dốc Mid-Levels lên Victoria Peak (`WorldHeightQuery080.sample("HongKong", x, z)` trả về `height`, pháp tuyến `(nx, ny, nz)`, `slopeDeg`, `waterDepth`, `surface`).

---

## 2. Điểm Nối Đề Xuất Cho `WorldSwitch.luau` / Menu Chọn Map
```lua
-- Trong WorldSwitch.luau (chỉ áp dụng khi Codex/Claude tích hợp vào integration/claude080):
local HongKong = require(script.Parent.WorldHongKong080)
-- Thêm "HongKong" vào nhánh mount(id):
elseif id == "HongKong" then
    active = HongKong.build(workspace, false)
    if active.applyLighting then active.applyLighting("night_harbour", lite) end
```

---

## 3. Điểm Nối Nước Thống Nhất (KHÔNG Tạo Hai Mặt Biển Song Song)
- Khi Titan hoặc Kaiju di chuyển trong Victoria Harbour (`Z < -80`), nối trực tiếp vào `HaLongDynamicWater080` đã có với `waterLevel = -0.35`:
  ```lua
  local DynWater = require(client.HaLongDynamicWater080)
  local water = DynWater.new(hk.root, { waterLevel = -0.35, lite = liteMode })
  if hk.living then hk.living.waterAdapter = water end
  -- Trong vòng lặp Heartbeat/RenderStepped:
  if mechPos.Z < -80 then
      water:stepActor("Titan", mechPos, mechVel, mechYawRate, dt, rigReady)
  end
  water:step(dt)
  hk.update(dt, liteMode, mechPos)
  ```

---

## 4. Điểm Nối Phá Hủy Theo Va Chạm Từ `CombatWorld` (Server-Authoritative, Chống Nhận Trùng)
Khi server xác nhận cú đấm/quật vào khối đế công trình hoặc đường phố (`confirmed == true`), chuyển tiếp sự kiện vào `hk.applyImpact`:
```lua
hk.applyImpact({
    eventId = payload.eventId,           -- bắt buộc để chống nhận trùng 1 hit
    buildingId = payload.buildingId,     -- "HK_CentralGlass_W" | "HK_FacetTower_E" | "HK_PencilRes_SW" | "HK_PencilRes_SE" | "HK_MonsterCourtyard" | "HK_MidLevelsWalkway"
    position = payload.position,         -- Vector3 world-space
    direction = payload.direction,       -- Vector3 hướng lực
    impulse = payload.impulse,           -- <45 nhẹ (không sập), 45..140 vỡ kính/lệch biển/cong đèn, >=140 hư hại kết cấu/tắt điện từng cụm
    confirmed = payload.confirmed == true,
})
```
- **Bảo đảm an toàn gameplay:** Không tự sửa sát thương server; đòn chạm nhẹ tuyệt đối không làm sập tòa nhà; tòa nhà chỉ sập khi `supportIntegrity` trong `StructuralDestruction080` giảm dưới ngưỡng chịu lực; toàn bộ pool chạy `0 runtime Instance.new` mỗi frame.
