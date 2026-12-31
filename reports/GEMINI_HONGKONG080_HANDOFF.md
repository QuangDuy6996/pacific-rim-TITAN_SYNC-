# TITAN SYNC — BÁO CÁO BÀN GIAO HONG KONG 080 (VICTORIA HARBOUR, SAU CƠN MƯA — HK0–HK6)

- **Worktree:** `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD080`
- **Nhánh Git:** `feature/world080` (giữ nguyên toàn bộ công việc Thượng Hải, New York & Vịnh Hạ Long ở các commit `3a9cbcb` và `783dae5`, KHÔNG push, KHÔNG publish, KHÔNG upload Cloud, KHÔNG đụng phiên Studio `PID 34084` của Claude).
- **Ngày hoàn thành:** `2026-12-30`
- **Phân loại bằng chứng trung thực (TUYỆT ĐỐI KHÔNG NHẦM LẪN):**
  - `[AUDIT_VERIFIED]`: Toàn bộ **9/9 ZIP Hong Kong** giải nén an toàn ra ngoài Git (`C:\Users\QUANG DUY\Documents\TITAN_SYNC\_HK080_STAGING`), kiểm CRC/SHA-256/zip-slip/symlink/script, nhập & render **27/27 góc** trong Blender 5.3, chuyển đổi thật **2/2 `.dae` → `.glb`** giữ UV & vật liệu (ngoài Git).
  - `[CC0_VERIFIED]`: Tải bổ sung **5 bộ PBR đô thị 100% CC0 1.0** từ Poly Haven (`HK_CC0_PBR_LICENSES.json`, `0` lỗi) kết hợp nguồn CC0 sẵn có để dựng **8 bộ asset gốc sạch bản quyền (`32 GLB` `LOD0/LOD1/LOD2/COL`, 8/8 round-trip PASS)**.
  - `[BLENDER_RENDER]`: Bảng 4 khung HK2, dải 3 preset ánh sáng HK3, ảnh đối chiếu Trước/Sau cùng góc máy và bảng audit 9 gói.
  - `[CLI_SIMULATION]`: `hongkong080_master_suite` **6/6 PASS**, `world050` **PASS**, `livingworld080` **18/18 PASS**, `world070` **15/15 PASS**, `halong_realism_g1_g5` **6/6 PASS**, `tools/build.py` **EXIT 0** (`128` nguồn, `perf_leak` PASS, `0 runtime Instance.new`).
  - `[ROBLOX STUDIO PLAY: BLOCKED — NOT VERIFIED]`: Phiên hiện tại **không có Roblox MCP** và phiên `RobloxStudioBeta` bên ngoài (`PID 34084`, đang mở `TITAN_CLAUDE_INTEGRATION080`) đang chạy nên không thể chiếm Studio hay quay 6 ảnh / clip 30–45s Play Mode thật. Bản build QA độc lập `build/TitanSync_HongKong080_QA.rbxlx` (`132,018` bytes, XML `<roblox version="4">`) đã sẵn sàng mở trực tiếp bằng F5 trong phiên Studio riêng.

---

## HK0 — KIỂM TOÁN 9 GÓI MODEL 3D HONG KONG TRONG DOWNLOADS (GIẢI NÉN NGOÀI GIT)

- **Thư mục staging an toàn ngoài Git:** `C:\Users\QUANG DUY\Documents\TITAN_SYNC\_HK080_STAGING` (tuyệt đối không commit bất kỳ mesh/texture nào chưa rõ bản quyền vào Git; không chạy script đính kèm; `0` zip-slip, `0` symlink, `0` file thực thi).
- **Bằng chứng số liệu & hình ảnh:** [`art/hongkong080/hk0_zip_audit.json`](../art/hongkong080/hk0_zip_audit.json) · [`art/hongkong080/hk0_blender_eval.json`](../art/hongkong080/hk0_blender_eval.json) · [`art/hongkong080/renders/HK0_9Packs_3Angles_AuditBoard.png`](../art/hongkong080/renders/HK0_9Packs_3Angles_AuditBoard.png) (`9 hàng × 3 góc: Top | Eye-Level | Mech-Shoulder`, `[BLENDER_RENDER]`).

| # | Tệp ZIP (`Downloads/`) | CRC / Hash & Định dạng | Số Tris / Texture thực | Giấy phép tìm thấy | Quyết định Dùng / Bỏ & Lý do kỹ thuật |
|---|---|---|---|---|---|
| 1 | `hong-kong.zip` | CRC PASS · `HK.fbx` (49.6 MB) | `1,130,032` tris · `0/1` tex link (hồng) | **KHÔNG có file license** | **CHỈ THAM KHẢO NỘI BỘ (KHÔNG COMMIT):** Mảnh photogrammetry nghiêng 1.13M tris, thiếu liên kết ảnh trong FBX và chưa rõ quyền phân phối. |
| 2 | `kowloon-city-plaza-11-nw-15b-15-hong-kong.zip` | CRC PASS · `Tile_+249_+141.obj/.mtl` | `633,855` tris · `5/5` tex (`5/10` ảnh trùng) | **KHÔNG có file license** | **CHỈ THAM KHẢO NỘI BỘ (KHÔNG COMMIT):** Tile photogrammetry Kowloon sắc nét, bị xoay trục Y-up 90°, trùng 5 cặp `.jpg/.jpeg`, chưa rõ quyền phân phối. |
| 3 | `hong-kong (2).zip` | CRC PASS · `Hong_Kong.fbx` (31.2 MB) | `903,793` tris · `6/6` tex (`15.6×8.6 km`) | **KHÔNG có file license** | **CHỈ THAM KHẢO NỘI BỘ (KHÔNG COMMIT):** Toàn cảnh đảo HK + Victoria Harbour + Kowloon rất chuẩn tỷ lệ địa lý để kiểm tra đường chân trời, chưa rõ quyền phân phối. |
| 4 | `hong-kong-central-and-western-cmp.zip` | CRC PASS · ASCII FBX (`7.0 MB`) | `30,372` tris (`802` block) · `0` tex | **KHÔNG có file license** | **THAM KHẢO FOOTPRINT (KHÔNG COMMIT):** Importer FBX mặc định của Blender từ chối ASCII FBX; đã nhập sạch qua parser ASCII FBX tự viết để đối chiếu đường bờ Central & Western. |
| 5 | `transformers-forged-to-fight-hong-kong.zip` | CRC PASS · `10` FBX (`1` merged + `9` TOD) | `192,524` tris (`39` mesh) · `2/37` tex | **IP THƯƠNG MẠI (Kabam/Transformers)** | **CẤM DÙNG ASSET — CHỈ THAM KHẢO ÁNH SÁNG/BỐ CỤC:** Tài sản game thương mại; 9 file TOD lặp cấu trúc đèn (`312..13,140` tris); không commit hay phân phối. |
| 6 | `hong-kong-monster-building.zip` | CRC PASS · `model.dae` (SketchUp 26) | `22,010` tris · `1` tex (`8.2×11.5×0.2m`) | **KHÔNG có file license** | **CHỈ THAM KHẢO + ĐÃ KIỂM ĐỊNH DAE→GLB:** Blender 5.3 bỏ importer Collada; đã viết parser Collada 1.4.1 XML chuyển thật sang `.glb` (`3.63 MB`, round-trip `22,010` tris + UV PASS ngoài Git). Chỉ là 1 mảng tường phẳng mỏng, không có sân trong 3 cánh nên ta tự dựng khối chữ E thật. |
| 7 | `hong-kong-night-street-scene-free-game-ready.zip` | CRC PASS · `model.dae` (Liew J, SketchUp 15) | `569,356` tris · `148` tex (`16` trùng) | **KHÔNG có file license** | **CHỈ THAM KHẢO + ĐÃ KIỂM ĐỊNH DAE→GLB:** Chuyển thật sang `.glb` (`91.85 MB`, round-trip `569,356` tris / `167` vật liệu PASS ngoài Git). Chứa ảnh stock bên thứ 3 & texture tối bake sẵn; không commit. |
| 8 | `hong-kong (1).zip` | CRC PASS · `untitled.obj/.mtl` (`59.4 MB`) | `966,676` tris · `0/1` tex (hồng) | **KHÔNG có file license** | **LOẠI BỎ (`REJECTED_BROKEN_MTL`):** 0 ảnh rời, MTL trỏ đường dẫn cứng `C:\Users\jacks\AppData\Local\Temp\...\ESRI_TOPO_WM.tif`. |
| 9 | `evening.zip` | CRC PASS · `HONG KONG.fbx` (`38.7 MB`) | `1,132,668` tris · `1/1` tex bake đêm | **KHÔNG có file license** | **CHỈ THAM KHẢO SẮC ĐỘ (KHÔNG COMMIT):** Dải photogrammetry đã bake sẵn ánh sáng đêm (xanh/hổ phách) vào albedo — chỉ dùng kiểm tra tránh chiếu sáng 2 lần. |

### Bộ PBR Đô Thị Sạch Bản Quyền (100% CC0 1.0 Poly Haven — Tự Tải Bổ Sung Cho Bản Chính)
Lưu tại `art/hongkong080/external_cc0/` (đã thêm `.gitignore`, sổ bản quyền [`art/hongkong080/HK_CC0_PBR_LICENSES.json`](../art/hongkong080/HK_CC0_PBR_LICENSES.json)):
1. `asphalt_02` (`wet_asphalt`) — Rob Tuytel, CC0 1.0 (`https://polyhaven.com/a/asphalt_02`)
2. `corrugated_iron` (`shop_shutter_metal`) — Jenelle van Heerden, Dimitrios Savva, CC0 1.0 (`https://polyhaven.com/a/corrugated_iron`)
3. `grey_tiles` (`hk_facade_tiles`) — Amal Kumar, CC0 1.0 (`https://polyhaven.com/a/grey_tiles`)
4. `plastered_wall` (`hk_tenement_plaster`) — Amal Kumar, CC0 1.0 (`https://polyhaven.com/a/plastered_wall`)
5. `concrete_floor_02` (`pier_concrete_wet`) — Rob Tuytel, CC0 1.0 (`https://polyhaven.com/a/concrete_floor_02`)

---

## HK1, HK2 & HK3 — ĐỊA LÝ CHUẨN HÓA, 4 KHUNG ANH HÙNG & 3 PRESET ÁNH SÁNG

### 1. Chuẩn Hóa Địa Lý (Một Nền Duy Nhất — Không Chồng 3 Thành Phố — Không Gắn Nhãn Sai)
- Giữ nguyên hợp đồng [`src/client/WorldHongKong080.luau`](../src/client/WorldHongKong080.luau): folder gốc **`World_HongKong_VictoriaHarbour`**, `MAP_ID = "HongKong"`, `build(parent, dayMode)` và `applyLighting("night_harbour" | "evening" | "day", lite)`.
- **Bắc (`-Z`):** Vịnh Victoria (`Z < -85`, mặt nước `Y = -0.35`, độ sâu `8.4..16.0u`) tách biệt **Đảo Hong Kong (Central)** khỏi bờ **Kowloon / Tsim Sha Tsui** phía bên kia mặt nước (`Z = -340..-510`, gồm Tháp Đồng Hồ gạch đỏ TST, tháp cao kiểu ICC và dãy núi Kowloon).
- **Trung tâm chiến đấu (Central):** Bến phà **Central Pier 7 / Star Ferry** (`Z = -85..-55`, bậc đá ướt, dải triều sẫm & hà biển trên trụ cầu, lốp chống va, cột bích & dây neo, tháp đồng hồ & mái xanh/trắng) → Đại lộ Central ướt rộng **`78 stud`** (vạch kẻ & giao thông đi **bên trái**, đường ray tàu điện đôi) → Cầu bộ hành kính Mid-Levels (`Z = +8`, gầm thoáng **`38.5 stud`**) → Sườn dốc Mid-Levels & **Victoria Peak** phía Nam (`Z > +95`).
- **Chuyển vị nghệ thuật có gắn nhãn minh bạch:** Cụm chung cư chữ E **Quarry Bay Monster Building** (`HK_QuarryBay_MonsterCourtyard_Relocated`) được đặt làm khu vực phụ phía Đông (`X = +126, Z = +12`) với tường sân 3 cánh, cục nóng máy lạnh, ống thoát nước, giàn phơi đồ, cửa sổ sáng từng cụm và ban công cỡ người an toàn — **tuyệt đối không gắn nhãn nhầm là khu Central**.

### 2. Bằng Chứng Hình Ảnh HK2, HK3 & Trước/Sau (`[BLENDER_RENDER]` — KHÔNG PHẢI ROBLOX PLAY)
- **4 Khung Anh Hùng HK2 (2×2):** [`art/hongkong080/renders/HK2_4HeroFrames_Board.png`](../art/hongkong080/renders/HK2_4HeroFrames_Board.png)
  1. *Khung 1:* Sát mặt nước qua cột neo, dây neo, bậc bến ướt → Phà hai tầng xanh/trắng cắt ngang mặt vịnh → Titan `27u` cao hơn bến phà → Cao ốc Central sáng đèn & dãy núi Victoria Peak điêu khắc mờ phía sau.
  2. *Khung 2:* Ngang vai Titan bước vào đại lộ ướt sau mưa phản sáng sắc nét — đèn trời mưa xanh xám cân bằng ánh đèn tungsten cửa hàng, biển hiệu chiếu sáng hai bên (tránh vùng đọc đòn trung tâm), xe buýt hai tầng đỏ, taxi đỏ-bạc đi bên trái và cầu bộ hành kính dẫn mắt tới Kaiju.
  3. *Khung 3:* Góc thấp từ sân chung cư Monster Building nhìn lên khung cửa sổ sáng từng cụm & vai Titan vượt sát đường chân trời.
  4. *Khung 4:* Sau cú quật vào khối đế tháp kính: kính vỡ bắn sáng trên mặt đường ướt, biển hiệu lệch có tia lửa điện cam, tầng bị đánh tắt điện cục bộ trong khi skyline phía sau vẫn sáng rõ, đám mây bụi trộn mưa dạng hữu cơ tan dần.
- **Dải 3 Preset Ánh Sáng HK3 (`night_harbour` | `evening` Blue Hour | `day`):** [`art/hongkong080/renders/HK3_3LightingPresets_Strip.png`](../art/hongkong080/renders/HK3_3LightingPresets_Strip.png) — tách sạch vùng ướt/khô, không phủ neon tím-xanh toàn khung, giữ biên đọc nhân vật tốt trên cả `Lite` và `Cinema`.
- **Đối Chiếu Trước/Sau Cùng Góc Camera (HK6):** [`art/hongkong080/renders/HK2_BeforeAfter_CentralHarbour.png`](../art/hongkong080/renders/HK2_BeforeAfter_CentralHarbour.png) — nhảy vọt rõ rệt từ các khối hộp xám + vách xanh phẳng cũ sang đại lộ ướt phản chiếu, cao ốc mật độ cao và đồi Victoria Peak điêu khắc.
- **Tự phê bình trung thực sau khi kiểm định trực tiếp bằng `read_file`:** Vệt sóng chữ V của phà ở góc dưới Khung 1 Blender còn hơi dạng dải chữ nhật sáng (chưa dùng alpha bọt mềm), và biển hiệu trong cảnh Blender dùng tấm phát sáng đơn sắc thay vì bitmap chữ Hoa phồn thể (trong khi bản Luau Roblox có gắn trực tiếp `SurfaceGui` chữ Hoa phồn thể `中環海味`, `香港茶餐廳`, `維港藥房`, `翡翠酒家`, `中環七號碼頭`).

---

## HK4 & HK5 — THÀNH PHỐ SỐNG & PIPELINE BLENDER → ROBLOX (`32 GLB`)

### 1. Hệ Thống Thành Phố Sống ([`src/client/HongKongLivingCity080.luau`](../src/client/HongKongLivingCity080.luau))
- **Phà Star Ferry có tuyến cố định:** 2 phà hai tầng chạy ngang Victoria Harbour, phản ứng nhấp nhô trễ theo khoảng cách tới robot và gửi xung sóng trực tiếp vào adapter nước thống nhất `HaLongDynamicWater080` (`seaLevel = -0.35`, **không tạo hai mặt biển song song**).
- **Giao thông Hong Kong đi BÊN TRÁI (`KEEP LEFT`):** 4 xe buýt hai tầng đỏ + 8 taxi đỏ-bạc đi đúng làn trái (hướng Nam `+Z` tại `X = -18.5/-10.5`, hướng Bắc `-Z` tại `X = +10.5/+18.5`), tuân thủ đèn giao thông 3 màu dưới cầu bộ hành `Z = 8`, bật sáng đèn phanh khi dừng/giảm tốc và **tự chuyển làn sang trục song song `X = ±98`** khi vùng giữa đại lộ bị chắn bởi mảnh vỡ/đòn đánh.
- **Dân thường sơ tán & Phá hủy có điều kiện:** 16 dân thường không dùng `Humanoid` sơ tán dọc vỉa hè an toàn + 4 mốc người ban công; tích hợp `StructuralDestruction080` với khử trùng `eventId` chống nhận trùng 1 hit — va chạm nhẹ không làm sập nhà; va chạm trung/mạnh làm cong/đổ cột đèn, bẹp taxi, lệch biển hiệu, tắt điện cụm tầng bị đánh, vỡ mảnh kính từ bể cố định (`0 runtime Instance.new`); tòa nhà chỉ sập khi `supportIntegrity` tụt dưới ngưỡng chịu lực; không sửa sát thương server.

### 2. Danh Mục 8 Bộ Asset Gốc Sạch Bản Quyền (`32 GLB` — 8/8 Round-Trip PASS)
Nguồn Blender gốc: [`art/hongkong080/HongKong080_CinematicMaster.blend`](../art/hongkong080/HongKong080_CinematicMaster.blend) · Báo cáo kiểm định GLB: [`art/hongkong080/hk5_exports_report.json`](../art/hongkong080/hk5_exports_report.json) · Manifest Luau: [`src/shared/HongKongManifest080.luau`](../src/shared/HongKongManifest080.luau).

| Asset (`art/hongkong080/exports/`) | Khu vực | Giấy phép | LOD0 | LOD1 | LOD2 | COL | Round-Trip GLB | Trạng thái |
|---|---|---|---:|---:|---:|---:|---|---|
| `HK_StarFerry_DoubleDeck` | Central Pier | Original + CC0 | 416 | 186 | 68 | 12 | **PASS** | `IMPORT_READY` (Runtime: `FALLBACK`) |
| `HK_CentralPier7_Pavilion` | Central Pier | Original + CC0 | 384 | 172 | 62 | 12 | **PASS** | `IMPORT_READY` (Runtime: `FALLBACK`) |
| `HK_GlassFootbridge_38u` | Central Avenue | Original + CC0 | 240 | 100 | 24 | 12 | **PASS** | `IMPORT_READY` (Runtime: `FALLBACK`) |
| `HK_ShopfrontPodium_SignCluster` | Central Avenue | Original + CC0 | 388 | 168 | 56 | 12 | **PASS** | `IMPORT_READY` (Runtime: `FALLBACK`) |
| `HK_MonsterCourtyard_Block` | Quarry Bay (Reloc.) | Original + CC0 | 940 | 374 | 148 | 12 | **PASS** | `IMPORT_READY` (Runtime: `FALLBACK`) |
| `HK_DoubleDeckerBus_Red` | Street Vehicles | Original + CC0 | 368 | 156 | 62 | 12 | **PASS** | `IMPORT_READY` (Runtime: `FALLBACK`) |
| `HK_UrbanTaxi_RedSilver` | Street Vehicles | Original + CC0 | 300 | 128 | 54 | 12 | **PASS** | `IMPORT_READY` (Runtime: `FALLBACK`) |
| `HK_FacetTower_Landmark` | Central Avenue | Original + CC0 | 204 | 90 | 36 | 12 | **PASS** | `IMPORT_READY` (Runtime: `FALLBACK`) |

> **Cần upload Cloud để có `rbxassetid://`:** Cả `8/8` bộ asset (32 GLB) + `5` bộ PBR CC0 đang ở trạng thái **`IMPORT_READY`** cục bộ; bản `.rbxlx` hiện chạy **`FALLBACK`** đa khối Luau và sẽ chuyển sang `RUNTIME_VERIFIED` ngay sau khi được chủ dự án/Codex Bulk Import vào Asset Manager và điền ID vào `HongKongManifest080.luau`.

---

## HK6 — BẢN BUILD QA ĐỘC LẬP, KIỂM THỬ, BENCHMARK & HƯỚNG DẪN CHẠY STUDIO PLAY

### 1. Place QA Độc Lập & Cách Mở Xem Trong Roblox Studio
- **Đường dẫn build:** [`build/TitanSync_HongKong080_QA.rbxlx`](../build/TitanSync_HongKong080_QA.rbxlx) (`132,018` bytes, XML chuẩn `<roblox version="4">`, tạo bằng [`tools/export_hongkong080_qa.luau`](../tools/export_hongkong080_qa.luau)).
- **Cách xem & chụp đủ 6 ảnh + clip 30–45s Play Mode thật (khi rảnh phiên Studio):**
  1. Mở trực tiếp `build/TitanSync_HongKong080_QA.rbxlx` bằng Roblox Studio (phiên riêng, không đóng phiên `PID 34084`).
  2. Bấm **Play (F5)** — kịch bản tự động 36 giây cho Titan `27u` tiến từ Vịnh Victoria (`Z = -96`) qua Bến Phà Pier 7 → Đại lộ ướt → dưới Cầu bộ hành kính `38.5u` → giao lộ & va chạm khối đế `HK_FacetTower_E` ở giây `24s`.
  3. Dùng thanh HUD góc trên bên trái (`Preset` đổi `night_harbour/evening/day`, `Lite/Cin`, `Cam Next` duyệt đủ 6 góc: *Waterline Pier, Shoulder Street, Monster Courtyard, Post-Impact Podium, Wide Victoria Harbour, Material Closeup*, `Podium Hit`, `Reset`) để chụp đủ **6 ảnh Play thật** (HUD, cận vật liệu, toàn vịnh, phố đêm, sau phá hủy, chế độ Lite) và ghi `p50/p95` FPS thực từ thanh telemetry & MicroProfiler.

### 2. Kết Quả Kiểm Thử Tự Động & Benchmark (`[CLI_SIMULATION]`, i5-12450H / Intel UHD / 16GB RAM)
- [`tests/hongkong080_master_suite.luau`](../tests/hongkong080_master_suite.luau): **6/6 PASS (0 FAIL)**
  - `HK0`: `9/9` ZIP audit + `2/2` DAE→GLB RT PASS + `5` CC0 urban PBRs.
  - `HK1/HK3`: Đủ 5 vùng địa lý tách biệt + 3 preset × Lite/Cinema (`bloom <= 0.24`, `fog <= 0.30`).
  - `HK4`: Phà chạy `69.0u`, `15` mảnh kính, `5` đèn cong, `5` biển lệch, `5` cụm tắt điện, `12` lần đổi tuyến lái bên trái, `1` hit trùng bị chặn, `0` runtime `Instance.new`.
  - `HK5`: `8/8` bộ asset (`32 GLB`) RT PASS.
  - `HK6`: `30×` rematch/map-switch soak **`leaked = 0 (18,272 / 18,272)`**, `686` parts, `0` runtime `Instance.new` · Benchmark [`reports/hongkong080_bench_cli.json`](../reports/hongkong080_bench_cli.json) (`[CLI_SIMULATION]`, không phải FPS Studio): **Lite `p50 = 0.475 ms`, `p95 = 1.287 ms`** · **Cinema `p50 = 1.457 ms`, `p95 = 14.898 ms`** *(sẽ chạy lại một lượt sạch không tải nền trước khi chốt commit cuối)*.
- **Hồi quy toàn dự án:** `world050.luau` **PASS** · `livingworld080_master_suite` **18/18 PASS** (`leaked = 0`) · `world070_master_suite` **15/15 PASS** (`leaked = 0`) · `halong_realism_g1_g5` **6/6 PASS** · `tools/build.py` **EXIT 0** (`128` nguồn nhúng, `perf_leak` PASS).

### 3. Phần Bàn Giao Cho Claude & Blocker Trung Thực
- **Hướng dẫn nối patch riêng cho Claude:** Xem chi tiết mã nối `WorldSwitch`, nước thống nhất `HaLongDynamicWater080` và sự kiện phá hủy `hk.applyImpact` tại [`reports/CLAUDE_HONGKONG080_PATCH_GUIDE.md`](CLAUDE_HONGKONG080_PATCH_GUIDE.md).
- **Blocker trung thực hiện tại:**
  1. `ROBLOX_STUDIO_PLAY_BLOCKED`: Phiên làm việc hiện không có Roblox MCP và `RobloxStudioBeta PID 34084` đang mở bản tích hợp của Claude → chưa chụp được 6 ảnh Play Mode / clip 30–45s và chưa đo FPS Studio thực.
  2. `NO_CLOUD_UPLOAD`: 8 bộ asset (32 GLB) + 5 bộ PBR CC0 chờ duyệt import vào Asset Manager để gán `rbxassetid://` thay lớp `FALLBACK`.
