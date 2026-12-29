# BẢNG MARKER BÀN GIAO CHO CLAUDE — WORLD050

**Nguồn sự thật duy nhất (Single Source of Truth):** `src/client/WorldMeta.luau`  
Mọi Marker dưới đây được tự động gắn dưới dạng `Part` vô hình có tên cố định trong `Workspace.<WorldFolder>.WorldMarkers` khi vào trận và trong `Workspace.QA_WorldMarkers` ở cả 4 place QA `.rbxlx`. Claude có thể đọc trực tiếp `part.CFrame` (`Position` + `LookVector`) hoặc gọi `WorldMeta.get(mapId)` / `WorldMeta.sampleSurface(mapId, x, z, flooded)`.

---

## 1. Hợp đồng Mặt Nước & Bề Mặt (`WorldMeta.sampleSurface`)

```luau
local waterY, surfaceKind = WorldMeta.sampleSurface(mapId, x, z, isFlooded)
-- surfaceKind ∈ "dry" | "wet_dock" | "flood_edge" | "channel" | "open_water"
```

- **Thượng Hải (`Shanghai`):**
  - Sàn Hangar (`z >= 142`, `|x| <= 150`): `y = 0.2`, `"wet_dock"`
  - Sàn bến chiến đấu (`|x| < 70` hoặc không ngập): `y = 0.0`, `"dry"`
  - Hai biên ngập nước (`flooded == true` và `|x| >= 70`): `y = 2.0`, `"flood_edge"`
  - Sông Hoàng Phố ngoài bờ kè (`|x| > 150` hoặc `|z| > 158`): `y = -2.2`, `"open_water"` (hướng dòng chảy `+X`, từ phải sang trái khi nhìn về Lục Gia Chủy)
- **New York (`NewYork`):**
  - Mặt đại lộ & giao lộ Lower Manhattan: `y = 0.0`, `"dry"`
  - Ngập biên sự kiện (`flooded == true` và `|x| >= 70`): `y = 2.0`, `"flood_edge"`
  - Sông Hudson bờ Tây (`x <= -144`) & East River bờ Đông (`x >= 175`): `y = -2.8`, `"open_water"`
- **Vịnh Hạ Long (`HaLong`):**
  - Bến triển khai nổi (`z >= 126` và `|x| <= 36`): `y = 1.0`, `"wet_dock"`
  - Luồng nước nông giữa khe đảo (`|x| < 70`, `|z| < 150`): `y = 0.0`, `"channel"` (chân robot luôn tạo sóng đẩy & nước bắn!)
  - Vùng nước sâu / biên nguy hiểm (`|x| >= 70` khớp chính xác biên ngập gameplay): `y = 0.0`, `"open_water"`

---

## 2. Hợp đồng Cửa Hangar & Cơ Chế Lộ Sóng Leviathan

- **Cửa Hangar Thượng Hải (`Dock07_Hangar`):**
  - Hai cánh cửa trượt tên cố định: `HangarDoor_L` và `HangarDoor_R` đặt tại mặt phẳng `Z = 132.0`, cao `Y = 20.5` (kích thước mỗi cánh `22.5 × 41 × 2.2`).
  - **Trạng thái đóng (bắt đầu intro cinematic):** `HangarDoor_L` tại `X = -11.25`, `HangarDoor_R` tại `X = +11.25`.
  - **Trạng thái mở hoàn toàn (hành trình mở ±24.75 studs dọc trục X):** `HangarDoor_L` tại `X = -36.0`, `HangarDoor_R` tại `X = +36.0` (để thoáng khe rộng `44 studs`, gấp 2.4 lần chiều rộng vai robot `18 studs`).
  - Claude toàn quyền điều khiển thời điểm mở/đóng trong cinematic; `resetForRematch()` luôn trả hai cánh cửa về trạng thái mở sạch `±36.0`.
- **Điểm Lộ Sóng Leviathan qua Khe Đảo (Vịnh Hạ Long):**
  - **Vị trí người chơi nhìn thấy đầu tiên:** từ khu vực `HL_SafeCam_Reveal (18, 18, 52)` hoặc `HL_MechSpawn (0, 0, 47)` nhìn thẳng về `-Z` qua khe giữa hai cụm đảo `(-108, -44)` và `(+108, -44)` (khe rộng `132 studs` giữa hai mép đá).
  - **Điểm xuất hiện vệt sóng chữ V (`HL_BossWaveReveal`):** `(0, 0.4, -88)`, hướng chuyển động sóng `dir = (0.25, 0, 0.96)` (lướt chéo tiến về phía người chơi từ vịnh mở qua khe đảo).
  - **Khoảng thời gian có tầm nhìn khuyến nghị cho Claude:** `2.4s – 3.2s` trước khi toàn thân Leviathan trồi lên tại `HL_BossArenaBay (0, 0, -111)` (ở trạng thái `enemy.state == "Dive"`, `WorldHaLong.update` tự dời mô hình sóng `Leviathan_WaveReveal` theo `enemy.tx, enemy.tz`).

---

## 3. Bảng Đầy Đủ 27 Marker (Tên · Map · Tọa Độ · Hướng)

| Map | Tên Marker | Tọa độ `(X, Y, Z)` | Hướng `(dirX, dirY, dirZ)` | Vai trò / Ghi chú tích hợp |
| :--- | :--- | :---: | :---: | :--- |
| Shanghai | `SH_HangarDoor_PivotL` | `(-22, 20.5, 132)` | `(-1, 0, 0)` | Trục trượt cánh cửa Hangar trái (mở về `X=-36`, hành trình 22 studs) |
| Shanghai | `SH_HangarDoor_PivotR` | `(22, 20.5, 132)` | `(1, 0, 0)` | Trục trượt cánh cửa Hangar phải (mở về `X=+36`, hành trình 22 studs) |
| Shanghai | `SH_DeployPad` | `(0, 0.2, 148)` | `(0, 0, -1)` | Bệ đứng robot trong Hangar nhìn thẳng qua cổng `Z=132` ra Lục Gia Chủy |
| Shanghai | `SH_MechSpawn` | `(0, 0, 47)` | `(0, 0, -1)` | Điểm đặt chân chiến đấu khớp `Battle.luau` |
| Shanghai | `SH_ConvoyChoke` | `(22, 0, 90)` | `(1, 0, 0)` | Điểm đoàn xe bị chặn; tầm nhìn thoáng đủ 3 tín hiệu (xe, quái `-Z`, đường né) |
| Shanghai | `SH_HuangpuWater` | `(0, -2.2, -190)` | `(1, 0, 0)` | Mặt sông Hoàng Phố (dòng chảy từ phải sang trái) |
| Shanghai | `SH_BossArena` | `(0, 0, -111)` | `(0, 0, 1)` | Bến hàng mở đấu trường Boss khớp `Battle.luau` |
| Shanghai | `SH_SafeCam_Hangar` | `(0, 16, 152)` | `(0, 0, -1)` | Vùng camera an toàn ngưỡng cửa Hangar (không xuyên vách) |
| Shanghai | `SH_SafeCam_Convoy` | `(-28, 22, 122)` | `(0.65, -0.12, -0.75)` | Vùng camera sau vai an toàn tại điểm đoàn xe |
| NewYork | `NY_DeployPier` | `(0, 0.2, 148)` | `(0, 0, -1)` | Bến triển khai phía Nam Lower Manhattan nhìn thẳng trục One WTC |
| NewYork | `NY_MechSpawn` | `(0, 0, 47)` | `(0, 0, -1)` | Điểm đặt chân robot trên đại lộ chính |
| NewYork | `NY_IntersectionFlank` | `(0, 0, 82)` | `(0, 0, -1)` | Tâm giao lộ hở sườn (rộng `152×68`, thoáng vòng quay 90° & vung tay 24u) |
| NewYork | `NY_FlankThreatW` | `(-118, 0, 82)` | `(1, 0, 0)` | Hướng quái áp sườn từ phố nhánh phía Tây (phía sông Hudson) |
| NewYork | `NY_FlankThreatE` | `(118, 0, 82)` | `(-1, 0, 0)` | Hướng quái áp sườn từ phố nhánh phía Đông (phía East River) |
| NewYork | `NY_WaterfrontBoss` | `(0, 0, -111)` | `(0, 0, 1)` | Quảng trường ven sông Hudson cho giao chiến Boss |
| NewYork | `NY_HudsonWater` | `(-190, -2.8, -60)` | `(0, 0, 1)` | Mặt sông Hudson bờ Tây Lower Manhattan |
| NewYork | `NY_SafeCam_Corridor` | `(12, 22, 108)` | `(-0.07, 0.02, -0.99)` | Vùng camera an toàn dọc phố hướng One WTC (không bị mái hiên che) |
| NewYork | `NY_SafeCam_Turn90` | `(-42, 22, 14)` | `(0.88, -0.08, -0.46)` | Vùng camera an toàn khi xoay 90° qua góc phố hướng Cầu Brooklyn |
| HaLong | `HL_FloatingDock` | `(0, 1.0, 144)` | `(0, 0, -1)` | Bến triển khai nổi có 2 tháp beacon cyan chỉ đường về bến (Lite & Cinema) |
| HaLong | `HL_MechSpawn` | `(0, 0, 47)` | `(0, 0, -1)` | Điểm đặt chân trong luồng nước nông giữa hai cụm đảo |
| HaLong | `HL_ChannelGap` | `(0, 0, -42)` | `(0, 0, -1)` | Khe luồng hẹp giữa hai cụm đảo karst (`±108, -44`) |
| HaLong | `HL_BossWaveReveal` | `(0, 0.4, -88)` | `(0.25, 0, 0.96)` | Điểm lộ vệt sóng Leviathan qua khe đảo (trước 2.4–3.2s khi trồi lên) |
| HaLong | `HL_BossArenaBay` | `(0, 0, -111)` | `(0, 0, 1)` | Vịnh mở trận Boss Leviathan |
| HaLong | `HL_HonTrongMai` | `(50, 0, -142)` | `(-0.31, 0, 0.95)` | Mốc địa danh Hòn Trống Mái lộ rõ qua khe đảo (hướng Tây-Nam → Đông-Bắc) |
| HaLong | `HL_DeepWaterEdgeW` | `(-70, 0, 0)` | `(1, 0, 0)` | Biên nước sâu/nguy hiểm phía Tây (phao đỏ, khớp `|x|>=70`) |
| HaLong | `HL_DeepWaterEdgeE` | `(70, 0, 0)` | `(-1, 0, 0)` | Biên nước sâu/nguy hiểm phía Đông (phao xanh lá, khớp `|x|>=70`) |
| HaLong | `HL_SafeCam_Reveal` | `(18, 18, 52)` | `(-0.18, -0.06, -0.98)` | Vùng camera an toàn nhìn thấy sóng qua khe đảo trước khi thấy toàn thân Boss |
