# TITAN SYNC — BÁO CÁO TRIỂN KHAI & BÀN GIAO ĐẤU TRƯỜNG TRONG PHỐ (`PILOT_LIFT_CITY.md`)

- **Phạm vi Gemini:** `TITAN_HALONG_OCEAN`, nhánh `feature/gemini-halong-ocean` (commit cục bộ theo mốc, **không tự push**, **không phát hành**, **không tải asset**, **không đổi luật server**).
- **Chuỗi mốc cục bộ (đã kiểm tra trong `AI_SHARED/AUTO_PROGRESS.md`):**
  - **C1 (`7c6981d`):** Đo kích thước thực robot/vũ khí/Boss, hợp đồng `CityArenaContract070.luau`, `WorldMeta.luau`, làm mờ vật che client `CityOcclusion070.luau`, đối chiếu video `references/city_street_070/VIDEO_SCALE_AUDIT.md`.
  - **C2 (`48e87ad`):** Dựng lại `WorldShanghai.luau`, `WorldNewYork.luau` thành đấu trường thật trong phố (không khoét rỗng tâm, giữ nguyên tiền tố `World_*` cho `CameraClear` và giữ Vịnh Hạ Long là vịnh) + nâng cấp `CitySimulation.luau` phản ứng theo đúng hướng lực, reroute sau sập và đồng bộ Dual.
  - **C3 (`fd52077`):** Bộ kiểm thử 5 bước `tests/city_street070.luau` (**8/8 PASS**), benchmark CLI `Lite`/`Cinema` (`reports/city_street070_benchmark.json`), xuất place QA độc lập `build/TitanSync_CityStreet070_QA.rbxlx` (302 KB XML, 14 module, HUD Studio 5 bước + đo p95 thật).
  - **C4:** Render đối chiếu Trước/Sau cùng góc camera & chuỗi 4 bước trong Blender 5.3 (`renders/city_street070/`) + kiểm định `read_file` + bàn giao cho Claude & Codex.

---

## 1. Bảng Đo Kích Thước Thực (từ `TITAN_MASTER060/assets_local` & `Rig.luau`, `SCALE = 27 / 79.299`)

| Thực thể | Rộng thân | Rộng gồm vũ khí | Cao | Sâu/Dài | Bán kính xoay |
|---|---:|---:|---:|---:|---:|
| Gipsy Danger (+ Chain Sword) | `13.78u` | `22.30u` | `27.02u` | `8.19u` | `14.0u` |
| **Striker Eureka (+ Twin Blades)** | `16.44u` | **`25.40u`** | `25.96u` | `10.04u` | `14.0u` |
| Atlas Destroyer (+ Shield) | `14.19u` | `22.00u` | `26.78u` | `7.29u` | `14.0u` |
| Hunter Vertigo (+ Cannon) | `15.53u` | `18.50u` | `25.36u` | `7.77u` | `14.0u` |
| Rig dự phòng (`Bastion MK IV`) | `18.00u` | `24.00u` | `25.50u` | `10.00u` | `14.0u` |
| Leatherback | `22.32u` | `26.00u` | `26.29u` | `23.91u` | `15.0u` |
| Otachi (xếp cánh mặt đất) | `26.00u` | `30.00u` | `24.95u` | `57.61u` | `16.0u` |
| **Leviathan Boss (`1.38× Otachi`)** | **`32.00u`** | **`34.00u`** | **`34.43u`** | `79.50u` | **`18.0u`** |

- **Đại lộ chiến đấu chính:** rộng `76–80u` mặt tiền-đến-mặt tiền (`X = ±40u`) → vượt hai chiều `Striker (25.4u) + Boss (32.0u) = 57.4u` còn dư `18.6–22.6u` cho né ngang & vung vũ khí, đồng thời mặt tiền sát hai bên + ô tô & cột đèn ở `X = ±29..±35u` ngay chân robot khi đáp.
- **Hai đường vòng (`WestLoop` / `EastLoop`):** rộng `38u` (`X = ±96u` Thượng Hải, `X = ±98u` New York) → đủ rộng cho cả Boss `34u` và Robot quay vòng `28u` khi đại lộ chính bị công trình sập chặn.
- **Gầm cầu vượt Thượng Hải (`SH_Overpass_MainSpan` tại `Z = -14`):** cao thoáng **`38.0u`** (`> 34.43u` Boss), nằm cách xa các điểm đáp thông trời.

---

## 2. Dữ Liệu Bàn Giao Cho Claude (`src/shared/CityArenaContract070.luau` & `CombatWorld.attach`)

### A. Điểm đáp thông trời (`openSkyRadius ≥ 28u`, không có cầu vượt/mái che phía trên)
| Map | Drop ID | Tọa độ `(X, Y, Z)` | Trục thông trời `R` | Mặt tiền 2 bên | Mặt đường |
|---|---|---|---:|---|---|
| Shanghai | `SH_Drop_SouthCanyon` | `(0, 0, 47)` | `36u` | `X = -40 / +40` | Asphalt |
| Shanghai | `SH_Drop_MidCross` | `(0, 0, -50)` | `28u` | `X = -40 / +40` | Asphalt |
| Shanghai | `SH_Drop_BundWaterfront` | `(0, 0, -111)` | `38u` | `X = -40 / +40` | Concrete |
| NewYork | `NY_Drop_GrandAve` | `(0, 0, 47)` | `36u` | `X = -40 / +40` | Asphalt |
| NewYork | `NY_Drop_StaggeredMid` | `(0, 0, -34)` | `34u` | `X = -40 / +40` | Asphalt |
| NewYork | `NY_Drop_Waterfront` | `(0, 0, -111)` | `38u` | `X = -40 / +40` | Asphalt |
| HaLong | `HL_Drop_BayChannel` | `(0, 0, 47)` | `46u` | Vịnh mở (`X = -58/+56`) | ShallowWater |

### B. Mã công trình phá hủy, Collider AABB & Cạnh đường bị chặn khi sập
- **Thượng Hải (8 công trình, thư mục `World_Shanghai_Dock07`, giữ Pylons `±62, ±55` thoáng):**
  - `SH_Blk_CanyonSW` (`-58, 28`, `36×68×36`, `GlassCurtain`, chặn `SH_E_CentralMid`), `SH_Blk_CanyonSE` (`+58, 28`, `36×76×36`, chặn `SH_E_CentralMid`),
  - `SH_Blk_NorthW` (`-58, -82`, `36×84×34`, chặn `SH_E_CentralNorth`), `SH_Blk_NorthE` (`+58, -82`, `36×92×34`, chặn `SH_E_CentralNorth`),
  - `SH_Blk_OuterSW/NW/SE/NE` (`X = ±132`, tạo 2 đường vòng `WestLoop X=-96` & `EastLoop X=+96`).
- **New York (11 công trình so le + Công viên nhỏ `NY_PocketPark_West (-60, 14)`, thư mục `World_NewYork_Manhattan`):**
  - `NY_Blk_EastDrop` (`+58, +31`, `36×80×34`), `NY_Blk_WestDrop` (`-58, +42`, `36×64×18`, gạch đỏ + cầu thang sắt),
  - `NY_Blk_WestStag` (`-58, -24`, `36×88×36`, **so le** với hẻm Đông `Z = -18`!), `NY_Blk_EastNorth`/`WestNorth` (`±58, -82`),
  - `NY_Blk_SouthW/E` (`±62, +136`) và `NY_Blk_LoopW1/W2/E1/E2` (`X = ±134`, tạo 2 lối vòng `WestLoop X=-98` & `EastLoop X=+98`).

### C. Cách Claude nối server & `CombatWorld.attach` (không cần đổi luật server)
```lua
local Contract = require(RS.Titan.CityArenaContract070)
local world = WorldShanghai.build(workspace, false) -- hoặc WorldNewYork.build
local adapter = WorldCombatAdapter060.new({ mapName = "Shanghai", waterLevel = -2.2 })
world.attachCombatAdapter(adapter) -- đăng ký đúng 8/11 tòa nhà phố khớp 1:1 collider!
local detach = require(script.Parent.CombatWorld).attach(adapter)
-- Mỗi frame camera sau lưng (client-only, không chạm server collision):
world.occlusion:step(dt, camPos, mechChestPos, opponentPos)
-- Tìm đường AI tránh đống sập tự động qua WestLoop / EastLoop:
local path, dist = Contract.findPath("Shanghai", "SH_N_Drop", "SH_N_BundC", blockedEdges, 34)
```

---

## 3. Bằng Chứng Kiểm Thử (Tách Rõ `[MÔ PHỎNG CLI]`, `[BLENDER RENDER]` và `[CHỜ ROBLOX STUDIO PLAY]`)

### `[MÔ PHỎNG CLI]` — Chạy trên CPU rảnh (0 lỗi)
- `luau-analyze src/shared/CityArenaContract070.luau src/client/WorldMeta.luau`: **0 lỗi**.
- `luau tests/world050.luau`: **PASS** (giữ nguyên tương thích 27+ marker, quay 90°/180°, LOS đoàn xe & sóng Hạ Long).
- `lune run tests/city_street070`: **8/8 PASS (0 FAIL)** (`reports/city_street070_benchmark.json`):
  - Chuỗi 5 bước Thượng Hải & New York: đáp thông trời → rượt qua 2 giao lộ → áp tường làm mờ mặt tiền (`wallPinFade ≥ 1`, `oppClear = true`) → đẩy vào tầng 3 hỏng cục bộ (`topIntact = true`, không sập ngay) → đủ hư kết cấu mới sập (`ghosts = 0`, `CanCollide = false`) → AI reroute vòng qua `WestLoop`/`EastLoop` (`7` nút SH / `6` nút NY) → xe/đèn/kính/dân phản ứng đúng hướng lực → đồng bộ Dual 2 client 100% → reset tái đấu sạch (`fade = 0`, `CanCollide = true`, `runtimeAlloc = 0`, `leaked = 0`).
  - **CLI Benchmark `Lite` vs `Cinema` (300 frames/run, gồm `WorldCombatAdapter060 + CitySimulation + CityOcclusion070`):**
    - **Shanghai:** `Lite` p50 `0.165ms` / **p95 `0.382ms`** | `Cinema` p50 `0.346ms` / **p95 `0.709ms`**
    - **NewYork:** `Lite` p50 `0.187ms` / **p95 `0.436ms`** | `Cinema` p50 `0.340ms` / **p95 `0.735ms`**
- Hồi quy toàn kho: `halong_ocean_overhaul` (**18/18**), `world060_destruction_t01_t30` (**30/30**), `allmaps070_integration` (**40/40**), `overnight070_benchmark_edges` (**8/8**), `tools/build.py` (**EXIT 0**, `perf_leak` `0` runtime `Instance.new`).

### `[BLENDER RENDER]` — Đối chiếu Trước/Sau cùng góc camera & chuỗi 4 bước
- `renders/city_street070/Shanghai_CityArena_BeforeAfter.png` & `Shanghai_CityArena_4Steps.png` (`art/city_street070/Shanghai_CityArena070.blend`)
- `renders/city_street070/NewYork_CityArena_BeforeAfter.png` & `NewYork_CityArena_4Steps.png` (`art/city_street070/NewYork_CityArena070.blend`)

### `[CHỜ ROBLOX STUDIO PLAY]` — Cần Codex / Chủ dự án chạy trực tiếp (do PID 32660 đang mở của phiên khác)
- Mở `build/TitanSync_CityStreet070_QA.rbxlx` → bấm **F5 (Play)** → dùng HUD góc trên trái để:
  1. Đổi qua lại **Shanghai ↔ New York** và chạy tuần tự 5 nút Playtest (`1. Drop → 2. Chase 2 Intersections → 3. Wall-Pin Fade → 4. Floor-3 Slam → 5. Collapse + Loop Detour → Reset`).
  2. Chuyển **`Lite ↔ Cinema`** để ghi `Studio FPS` và `p95` thực tế trên GPU Intel UHD (chưa tự bịa số liệu Studio FPS).
  3. Chụp ảnh Play Mode thật & chạy Dual 2 client thật khi ghép cùng nhánh `TITAN_MASTER060` của Claude.
