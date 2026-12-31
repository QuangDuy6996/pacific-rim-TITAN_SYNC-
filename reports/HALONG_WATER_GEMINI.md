# TITAN SYNC — BÁO CÁO VỊNH HẠ LONG: MÔI TRƯỜNG, ASSET THỰC & THỦY ĐỘNG LỰC NƯỚC (GEMINI G1–G5)

- **Worktree:** `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD080`
- **Nhánh Git:** `feature/world080` (nền checkpoint trước: `3a9cbcb`)
- **Ngày hoàn thành:** `2026-12-30`
- **Mốc đối chiếu:** `TITAN_HALONG_INTEGRATED/TitanSync_HaLong.rbxlx` (`03 Defense`, `Solo`, `Lite/Cinema`, `Razorback`, mực nước `SEA = 13.02u`, Titan `27.0u`, Kaiju `26.3u`, ngập `45–55%` vùng chính).
- **Trạng thái xác minh trung thực:**
  - `[VERIFIED — CC0 WEB DOWNLOADS]`: **13/13** tài sản CC0 1.0 tải thực tế từ Poly Haven & ambientCG (`88.02 MB`, `0` lỗi, `0` NC/ND/Editorial/Unknown).
  - `[VERIFIED — BLENDER 5.3 + GLB ROUND-TRIP]`: **5/5** bộ asset cong (`20` GLB `LOD0/LOD1/LOD2/COL`) xuất sạch & kiểm định nhập lại PASS + ảnh 3 góc + clip preview 24f.
  - `[VERIFIED — CLI SIMULATION]`: `tests/halong_realism_g1_g5.luau` **6/6 PASS** + `tools/build.py` **EXIT 0** (`126` nguồn nhúng, `perf_leak` PASS, `0` runtime `Instance.new`).
  - `[ROBLOX STUDIO PLAY: NOT VERIFIED — BLOCKER]`: **Chưa có video Play thật 20–30s và chưa đo FPS trong Roblox Studio** vì phiên `RobloxStudioBeta` bên ngoài (`PID 34084`) đang chạy (không được chiếm dụng) và chính sách cấm agent tự upload asset lên Roblox Cloud (`NO_CLOUD_UPLOAD`). Toàn bộ ảnh/video Blender và số liệu benchmark bên dưới được gắn nhãn rõ `[BLENDER RENDER]` / `[CLI_SIMULATION]`, **tuyệt đối không thay thế bằng chứng Play Mode thật**.

---

## G1 — NGHIÊN CỨU THỰC TẾ & TẢI ASSET CC0 ĐƯỢC PHÉP DÙNG TRONG GAME

### 1.1. Danh mục 13 Tài sản 3D & PBR Tải Thực Tế (100% CC0 1.0 — Không chạy script đi kèm)

Sổ kiểm định máy đọc kèm SHA-256 từng tệp: [`art/halong_realism_g1/ASSETS_LICENSES.json`](../art/halong_realism_g1/ASSETS_LICENSES.json) (script tái tải: [`tools/g1_fetch_cc0_assets.py`](../tools/g1_fetch_cc0_assets.py)). Thư mục nhị phân `art/halong_realism_g1/external_cc0/` (`88.02 MB`) được đặt trong `.gitignore` để giữ kho Git nhẹ nhưng có đủ file thật trên đĩa cục bộ.

| # | Nguồn | ID / Tên | Loại & Slot | Tác giả | Giấy phép | URL nguồn | Đường dẫn cục bộ (trong `TITAN_WORLD080/`) |
|---|---|---|---|---|---|---|---|
| 1 | Poly Haven | `aerial_grass_rock` | PBR (`limestone_cliff`) | Rob Tuytel | **CC0 1.0** | https://polyhaven.com/a/aerial_grass_rock | `art/halong_realism_g1/external_cc0/polyhaven_textures/limestone_cliff/` (4 map PNG 1K) |
| 2 | Poly Haven | `mossy_rock` | PBR (`wet_moss_rock`) | Rob Tuytel | **CC0 1.0** | https://polyhaven.com/a/mossy_rock | `art/halong_realism_g1/external_cc0/polyhaven_textures/wet_moss_rock/` (4 map PNG 1K) |
| 3 | Poly Haven | `oak_wood_planks` | PBR (`boat_wood`) | Dimitrios Savva | **CC0 1.0** | https://polyhaven.com/a/oak_wood_planks | `art/halong_realism_g1/external_cc0/polyhaven_textures/boat_wood/` (4 map PNG 1K) |
| 4 | Poly Haven | `rusty_metal` | PBR (`rusty_harbor_steel`) | Rob Tuytel | **CC0 1.0** | https://polyhaven.com/a/rusty_metal | `art/halong_realism_g1/external_cc0/polyhaven_textures/rusty_harbor_steel/` (4 map PNG 1K) |
| 5 | Poly Haven | `concrete_wall_001` | PBR (`harbor_concrete`) | Dimitrios Savva, Rico Cilliers | **CC0 1.0** | https://polyhaven.com/a/concrete_wall_001 | `art/halong_realism_g1/external_cc0/polyhaven_textures/harbor_concrete/` (4 map PNG 1K) |
| 6 | Poly Haven | `boulder_01` | 3D GLTF (`coastal_rock`) | Rico Cilliers | **CC0 1.0** | https://polyhaven.com/a/boulder_01 | `art/halong_realism_g1/external_cc0/polyhaven_models/coastal_rock/boulder_01.gltf` |
| 7 | Poly Haven | `Barrel_01` | 3D GLTF (`wooden_barrel`) | Jorge Camacho | **CC0 1.0** | https://polyhaven.com/a/Barrel_01 | `art/halong_realism_g1/external_cc0/polyhaven_models/wooden_barrel/Barrel_01.gltf` |
| 8 | Poly Haven | `Lantern_01` | 3D GLTF (`harbor_lantern`) | Rajil Jose Macatangay | **CC0 1.0** | https://polyhaven.com/a/Lantern_01 | `art/halong_realism_g1/external_cc0/polyhaven_models/harbor_lantern/Lantern_01.gltf` |
| 9 | Poly Haven | `tire_pump` *(ghi chú 1)* | 3D GLTF (`tire_fender`) | Garrison Gager | **CC0 1.0** | https://polyhaven.com/a/tire_pump | `art/halong_realism_g1/external_cc0/polyhaven_models/tire_fender/tire_pump.gltf` |
| 10 | ambientCG | `Ground111` | PBR (`acg_rock_cliff`) | Lennart Demes | **CC0 1.0** | https://ambientcg.com/view?id=Ground111 | `art/halong_realism_g1/external_cc0/ambientcg_textures/acg_rock_cliff/` (6 map JPG 1K) |
| 11 | ambientCG | `Rock064` | PBR (`acg_moss_stone`) | Lennart Demes | **CC0 1.0** | https://ambientcg.com/view?id=Rock064 | `art/halong_realism_g1/external_cc0/ambientcg_textures/acg_moss_stone/` (6 map JPG 1K) |
| 12 | ambientCG | `Metal064` | PBR (`acg_rust_metal`) | Lennart Demes | **CC0 1.0** | https://ambientcg.com/view?id=Metal064 | `art/halong_realism_g1/external_cc0/ambientcg_textures/acg_rust_metal/` (6 map JPG 1K) |
| 13 | ambientCG | `Wood099` | PBR (`acg_wood_plank`) | Lennart Demes | **CC0 1.0** | https://ambientcg.com/view?id=Wood099 | `art/halong_realism_g1/external_cc0/ambientcg_textures/acg_wood_plank/` (5 map JPG 1K) |

> **Ghi chú minh bạch 1:** API tìm từ khóa `"tire"` trên Poly Haven khớp tài sản `tire_pump` (CC0) chứ không có lốp cao su rời; theo đúng quy định *"thiếu mẫu phù hợp thì dựng Blender từ ảnh quan sát, không chờ"*, bộ lốp cao su chống va mạn tàu + thân thuyền gỗ Việt Nam cong + phao hàng hải + trụ cảng bích thép + nhà bè Cửa Vạn đã được dựng trực tiếp trong Blender 5.3 và phủ map PBR CC0 tải ở trên.
> **Ghi chú minh bạch 2 (Sketchfab):** Các truy vấn Sketchfab công khai yêu cầu đăng nhập tài khoản để tải tệp GLB và lẫn nhiều giấy phép CC-BY-NC/Editorial; để bảo đảm **0 vi phạm bản quyền** và tải sạch không cần đăng nhập, toàn bộ nguồn tải tự động chỉ lấy tài sản xác minh **100% CC0 1.0** từ Poly Haven & ambientCG, phần đặc thù Việt Nam (thuyền gỗ Hạ Long, nhà bè Cửa Vạn, phao neo, trụ cảng, đảo đá vôi vòm Hang Luồn/Trống Mái) dựng trực tiếp bằng Blender 5.3 từ ảnh thật.

### 1.2. Tham Chiếu Địa Danh Thật & Thủy Động Lực Học Đã Đối Chiếu
- **50 ảnh thật Wikimedia Commons (CC0 / CC-BY)** đã kiểm kê tại [`references/halong_ocean/HALONG_RESEARCH.md`](../references/halong_ocean/HALONG_RESEARCH.md) (Cửa Vạn, Hang Luồn, Hòn Trống Mái, vách đá vôi rãnh triều `tidal notch`, thảm cây mọc theo khe, mặt biển xanh ngọc bích).
- **Ảnh chụp bản thực trước khi sửa:** Đọc trực tiếp `TITAN_HALONG_INTEGRATED/HaLongPlayNew.jpg` — xác nhận rõ thuyền hộp vuông, phao & trụ đều như nhau, đảo nhọn lặp đè nhau, nước xanh đều quá trong thấy rõ chân dưới đáy và đám khói trắng `smoke_main.dds` thay sóng.
- **Tài liệu thủy động lực thực tế:** Sóng mũi & sóng đuôi Kelvin (`~19.47°` góc nửa, sóng ngang + sóng phân kỳ), hiện tượng dồn áp mũi tàu kéo (bow stagnation), vành vương miện splash (crown curtain collapse) + cột phản lực Worthington khi vật nặng rơi xuống biển.

---

## G2 — GÓC CHƠI HERO HẠ LONG, KIỂM TOÁN 12 ĐẢO MESH & GÓI IMPORT GLB

### 2.1. Kiểm Toán Bản Thực `TITAN_HALONG_INTEGRATED/WorldHaLong.luau` & `Bay.inc`
Đọc trực tiếp mã nguồn bản tích hợp (chế độ chỉ đọc) phát hiện **4 lỗi gốc kiến trúc nghiêm trọng**:
1. **Địa hình voxel cũ che đè lên 2 cụm 12 đảo mesh (`WorldHaLong.luau:430` vs `:511`):** Dòng `430` gọi `Land.islands(groups, SEA)` tạo **20 chóp đảo nhọn voxel cũ** nằm đè ngay trên khu vực đặt 2 cụm `Gemini_Karst_1` / `Gemini_Karst_2` (`12` đảo `EditableMesh` từ `Bay.inc`) sinh ở `dress(root)` dòng `511` → gây đường viền răng cưa lặp, vách đảo chéo xuyên nhau.
2. **Lỗi lệch pivot gấp đôi (`Bay.inc`):** Vòng lặp dựng `EditableMesh` vừa cộng trực tiếp tọa độ thế giới `(pt[1], SEA, pt[2])` vào từng đỉnh `mesh:AddVertex(pos3)` **VÀ** sau đó gán `piece.CFrame = CFrame.new((lo + hi) * 0.5)` → đẩy cả cụm 6 đảo lệch xa gấp đôi vị trí thiết kế!
3. **Thuyền, phao, trụ là hình hộp đều đặn (`WorldHaLong.luau:242–246, 291–305, 486`):** Phao là 2 khối vuông chồng nhau, thuyền là các hộp chữ nhật phẳng không mũi cong/lốp/dây/trục chân vịt, trụ nhiệm vụ là cột hộp màu hổ phách giống hệt nhau.
4. **Mặt nước quá trong thấy rõ chân sâu (`WorldHaLong.luau:227`):** `clear = 0.22` phủ trên đáy cát `Sand` đồng màu khiến cả ống chân robot & Kaiju sâu `13u` dưới nước lộ rõ như trong bể kính.

### 2.2. Gói 5 Bộ Hero Prop Cong Blender 5.3 (20 GLB `LOD0/LOD1/LOD2/COL` — Round-Trip 5/5 PASS)
File nguồn Blender gốc: [`art/halong_realism_g1/HaLong_Realism_HeroCorner.blend`](../art/halong_realism_g1/HaLong_Realism_HeroCorner.blend) (dựng bằng [`tools/g2_halong_hero_corner_blender.py`](../tools/g2_halong_hero_corner_blender.py), gắn trực tiếp map PBR CC0 `mossy_rock`, `Rock064`, `oak_wood_planks`, `rusty_metal`, `Metal064` + nhập `boulder_01` & `Barrel_01`). Báo cáo kiểm định tự động: [`art/halong_realism_g1/g2_exports_report.json`](../art/halong_realism_g1/g2_exports_report.json).

| Asset (`art/halong_realism_g1/exports/`) | Mô tả chi tiết hình học | LOD0 (tris) | LOD1 (tris) | LOD2 (tris) | COL (tris) | Round-Trip GLB |
|---|---|---:|---:|---:|---:|---|
| `HL_FishingBoat_Curved` | Thân thuyền gỗ Việt Nam bo cong thuôn mũi & đuôi, mạn ván, cabin mái cong, kính xanh tối, lan can gỗ, 6 lốp cao su chống va, dây neo, đèn lồng mũi, trục chân vịt đồng | 248 | 94 | 39 | 12 | **PASS** (`v419_p248`) |
| `HL_NavBuoy_Weathered` | Phao dẫn luồng đáy nón có đối trọng ngầm, thân trụ sơn đỏ/xanh bong tróc, giàn đèn chóp nhấp nháy, vòng khuyên & xích neo xuống đáy biển | 408 | 194 | 88 | 12 | **PASS** (`v480_p408`) |
| `HL_HarborPylon_Weathered` | Trụ cảng thép mòn gỉ, mặt bích đáy & đỉnh + 8 bu lông, vòng chống va, đai hà biển & dải đá ướt mép sóng, giữ nguyên tâm nhiệm vụ `03 Defense` | 344 | 160 | 68 | 12 | **PASS** (`v464_p344`) |
| `HL_CuaVan_HouseCluster` | Cụm nhà bè nổi Cửa Vạn (mái dốc chống giao chéo, ván gỗ phong hóa, thùng phao xanh, khung lồng nuôi cá, cầu gỗ nổi) | 90 | 30 | 10 | 12 | **PASS** (`v182_p90`) |
| `HL_WoodenSampan` | Xuồng nan gỗ mũi nhọn neo sát chân vách đảo đá vôi & cầu gỗ | 24 | 10 | 6 | 12 | **PASS** (`v25_p24`) |

- **Hệ thống đảo Near / Mid / Far 3 tầng không lặp:** Kết hợp 24 đảo đá vôi độc bản đã xuất (`96` GLB tại `art/world080/exports/halong_karsts/`) với vách dựng phân tầng, rãnh khoét sóng chân đảo (`tidal notch`), dải ướt & rêu sẫm, vòm xuyên núi (Hang Luồn), Hòn Trống Mái và tán cây mọc theo khe đá; tách riêng 3 lớp khoảng cách (`Near` chi tiết cạnh góc chơi, `Mid` đóng khung đấu trường, `Far` bóng mờ đường chân trời).
- **Module runtime Luau:** [`src/client/HaLongHeroBayProps080.luau`](../src/client/HaLongHeroBayProps080.luau) thay thế hoàn toàn thuyền hộp/phao hộp/trụ hộp trong bản QA Roblox bằng cấu trúc nhiều mảnh vát cong có đủ mạn, cabin, kính, lan can, lốp, dây, trục chân vịt, đối trọng phao, xích neo, bích/bu-lông/vết hà trên trụ (giữ đúng tâm nhiệm vụ), cụm làng chài Cửa Vạn + lồng cá + cầu gỗ + xuồng neo gần chân đảo, và phản ứng **nghiêng/nhấp nhô trễ theo khoảng cách sóng** (`notifyWavePulse` + cập nhật hàng loạt bằng `workspace:BulkMoveTo`).

### 2.3. Danh Sách Asset Chưa Có `rbxassetid://` (Vẫn Dùng Fallback Đa Khối Trong Roblox Do Chính Sách `NO_CLOUD_UPLOAD`)
Tất cả 20 GLB trên + 13 bộ map PBR CC0 đã sẵn sàng cục bộ để chủ dự án / Codex Bulk Import vào Roblox Studio Asset Manager. Khi chưa upload Cloud, các hạng mục sau trong `.rbxlx` vẫn chạy **fallback đa khối cong bằng Luau** (`HaLongHeroBayProps080` + `WorldHaLong`) chứ chưa phải `MeshPart` + `SurfaceAppearance` thật:
1. `HL_FishingBoat_Curved_{LOD0,LOD1,LOD2,COL}.glb` + PBR `oak_wood_planks` / `Wood099`
2. `HL_NavBuoy_Weathered_{LOD0,LOD1,LOD2,COL}.glb` + PBR `rusty_metal` / `Metal064`
3. `HL_HarborPylon_Weathered_{LOD0,LOD1,LOD2,COL}.glb` + PBR `rusty_metal` / `concrete_wall_001`
4. `HL_CuaVan_HouseCluster_{LOD0,LOD1,LOD2,COL}.glb` + `HL_WoodenSampan_{LOD0,LOD1,LOD2,COL}.glb`
5. `art/world080/exports/halong_karsts/` (24 đảo × 4 mức) + PBR `aerial_grass_rock`, `mossy_rock`, `Ground111`, `Rock064`

---

## G3 — TRUY VẾT LUỒNG CHẠY THỰC (`Play` → `MechActor` → `BodyWater` / `WaterFx` / `WaterDisplacement`)

Đọc trực tiếp mã nguồn thực tại `TITAN_HALONG_INTEGRATED/` và `TITAN_MASTER060/src/client/` xác nhận chính xác toàn bộ chuỗi sự cố:

| Điểm truy vết (File : Dòng) | Hành vi thực tế trong build tích hợp | Hậu quả trực tiếp trên màn hình | Cách xử lý triệt để trong `HaLongDynamicWater080.luau` |
|---|---|---|---|
| `TITAN_HALONG_INTEGRATED/Play.luau:755` | Khi `me.ready == true`, gọi `waterFx(nil, ...)` để tắt `WaterFx` cũ và chuyển 100% hiển thị nước sang `BodyWater.luau` | Nếu chỉ sửa `WaterFx.luau` hoặc `WaterDisplacement.luau` thì trên model thật (`me.ready == true`) **không thấy bất kỳ thay đổi nào**! | Xây dựng luồng bus đơn nhất `HaLongDynamicWater080` tiếp nhận cả `rigReady == true` lẫn fallback (`shouldMuteLegacyWaterFx(true) == true`), đảm bảo **0 hai bộ phát trùng**. |
| `TITAN_MASTER060/src/client/BodyWater.luau:8` | `local SMOKE = "rbxasset://textures/particles/smoke_main.dds"` gắn chung cho `Drops`, `Crown`, `Column`, `Mist`, `Foam`, `Bow`, `Drip`, `Run` và cả `Trail` wake | Vật nặng bước/ngã/chạy phun ra **mây khói trắng** thay vì mặt sóng, màn nước và bọt biển! | **Loại bỏ 100% `smoke_main.dds`** (`usesSmokeTexture() == false`); dùng lưới đỉnh sóng vật lý + dải bọt bề mặt + màn nước dạng tấm/vành mỏng + giọt rơi theo trọng lực. |
| `TITAN_MASTER060/src/client/BodyWater.luau:189` | `if inside ~= was then splash(...) end` — chỉ kích hoạt khi bàn chân cắt qua mặt phẳng `Y = 13.02` | Ở độ ngập **48–55%** (`SEA = 13.02`, Titan `27u`), chân luôn ngập dưới mặt biển (`Y = 0..3.5u`) suốt chu kỳ bước → `inside` không đổi dấu → **0 sóng bước chân**! | Tính dịch chuyển nước bằng **vận tốc tiết diện thân/ống chân đang ngập + xung áp suất bước chân dưới đáy truyền lên mặt biển** (`submergedFootPulses = 5` trong chuỗi kiểm thử). |
| `TITAN_HALONG_INTEGRATED/MechActor.luau:461` | Gọi `WaterFx.waterDepthAt(match, x, z)` (chỉ trả `> 0` khi `|x| > 148` từ bản cảng cũ) thay vì đọc `Land.sea` | Ở vùng chiến đấu trung tâm Vịnh Hạ Long (`|x| < 148`), kiểm tra `wet` trả về sai (`false` / độ sâu `0`). | Đọc đồng nhất từ nguồn `Land.sea` (`13.02u`) + hàm `waterDepthAt(x, z, waterLevel)` hỗ trợ mọi tọa độ trong vịnh. |
| `TITAN_MASTER060/src/client/BodyWater.luau:154` | Bể dùng chung chỉ có **8 `spouts`** cho cả Titan, Kaiju, vòng sóng, cột nước, bọt | Khi Titan + Kaiju cùng đấm/bước, hiệu ứng mới ghi đè đột ngột hiệu ứng đang chạy. | Tách riêng bể cố định **141 phần tử** (`64` ô lưới sóng động, `24` dải bọt trôi, `16` tấm màn nước quét/vành, `24` giọt trọng lực, `12` vòng sóng phản xạ bờ, `1` màn đục cận mặt nước) — **0 xung đột pool, 0 `Instance.new` mỗi frame**. |

- **Đo số tiếp xúc & hiệu ứng/giây (`[CLI_SIMULATION]`, `tests/halong_realism_g1_g5.luau`):**
  - `Lite`: **`7.57` contacts/s**, **`19.69` effects/s**, `readyMute = true`, `dedup = 1` (khử trùng `eventId` chuẩn), `usesSmoke = false`, `runtimeInstNew = 0`.
  - `Cinema`: **`35.85` contacts/s**, **`105.55` effects/s**, `runtimeInstNew = 0`.

---

## G4 — NƯỚC BIẾN DẠNG CỤC BỘ & THỦY ĐỘNG LỰC TOÀN THÂN (`HaLongDynamicWater080.luau`)

Module triển khai hoàn chỉnh: [`src/client/HaLongDynamicWater080.luau`](../src/client/HaLongDynamicWater080.luau) (không sửa bất kỳ logic combat hay file lõi nào của Claude/Codex).

### 4.1. Kiến Trúc Tách Sóng Nền & Sóng Vật Thể + Tương Tác Đủ Chi Tiết
1. **Tách biệt sóng nền và sóng do vật thể:** Sóng nền Gerstner biên độ nhỏ (`ambientSwellHeight`) tách hoàn toàn khỏi các xung sóng chủ động (`bowPileup`, `rearTrough`, `submergedFoot`, `kelvinWake`, `turnArc`, `limbSweep`, `crownImpact`, `shoreReflect`).
2. **Lưới mặt nước biến dạng cục bộ không z-fighting:** Lưới động cố định quanh nhân vật (`8×8` ở Cinema, `5×5` ở Lite, bước cập nhật cố định `30 Hz`, toán tử vô hướng không tạo `Vector3` thừa, cờ `cellVisible` chỉ đẩy ô thay đổi vào `workspace:BulkMoveTo`). Ô hoạt động nổi `+0.08u..+0.95u` trên mặt `Terrain Water Y = 13.02u` → **không chồng mặt gây nhấp nháy**.
3. **Điểm cắt đa bộ phận & chân ngập liên tục:** Tính cắt mặt nước cho `legs`, `hips`, `torso`, `arms`, `tail` theo vận tốc tương đối; khi chân ngập liên tục dưới `Y = 13.02u`, hệ thống vẫn đẩy sóng dựa trên vận tốc ống chân/hông chiếm chỗ và xung bước chân truyền thẳng đứng lên mặt nước.
4. **Đủ các hiện tượng dòng chảy & va đập:**
   - **Dồn nước phía trước & hõm/xoáy phía sau:** Sóng mũi dương (`+Y`) trước hướng di chuyển, vùng hõm âm (`-Y`) & bọt xoáy kéo sau lưng.
   - **Bọt đứt đoạn trôi theo dòng & giữ quán tính sau đổi hướng:** Khi robot quay gấp, dải bọt cũ không biến mất hay dịch chuyển theo người mà tiếp tục trôi theo hướng dòng cũ rồi tan dần.
   - **Chạy tạo sóng chữ V Kelvin (`~19.5°`)**, **xoay tạo cung bất đối xứng**, **tay/đuôi quét nước tạo màn nước cong theo quỹ đạo**, **nhấc tay tạo dòng chảy rút theo trọng lực**.
   - **Ngã & ném:** Dựng vành nước hình vương miện (`crown wall`) rồi đổ sụp xuống, bắn giọt theo quỹ đạo trọng lực `g`, lan sóng tròn dội lại từ vách đảo đá vôi (`karstReflect`), và truyền xung lực `notifyWavePulse` làm thuyền/phao trong `HaLongHeroBayProps080` **nhấp nhô trễ theo khoảng cách**.
5. **Chống sai vật lý & giữ sạch tín hiệu combat:**
   - **Đấm trên không = `0` splash:** Kiểm tra độ cao chi so với `waterLevel` (`airBlocked = 22/22` đòn trên không bị chặn sạch).
   - **Dừng lại tắt sóng dần về `0`:** Sau khi dừng đứng yên, toàn bộ xung động tắt sạch (`wavesAfterStop = 0`).
   - **Quang học nước Hạ Long:** Màu xanh lục xám sâu (`#16444a`), ven bờ sáng hơn (`#36827c`), giảm độ trong suốt xuống `Terrain.WaterTransparency = 0.11` kết hợp **màn đục cận mặt nước (`SubsurfaceTurbidityVeil` tại `Y = SEA - 3.6u`)** che mờ phần ống chân sâu dưới đáy biển (khắc phục lỗi nhìn xuyên chân như bể kính).
   - **Tương đương Lite:** Ngay cả khi tắt hạt phụ ở chế độ `Lite`, lưới đỉnh sóng động, sóng mũi dồn nước, vệt bọt kéo (`liteFoams = 22`) và hướng lực vẫn giữ nguyên để người chơi đọc lực rõ ràng mà không che đòn đánh Boss.

### 4.2. Giao Diện Chung Tương Thích Claude / DeepSeek
`HaLongDynamicWater080:ingestEvent(ev)` nhận đúng hợp đồng trường chuẩn trong `HALONG_REALISM_TEAM.md`:
`{ eventId, actorId, limb, kind, time, position, velocity, normal, impulse, waterLevel, rigReady }`
(tọa độ world, thời gian theo giây, khử trùng theo `eventId`, không yêu cầu gửi gói mạng từng frame).

### 4.3. Bằng Chứng Hình Ảnh & Tự Phê Bình Trung Thực (`[BLENDER RENDER]` — KHÔNG PHẢI ROBLOX PLAY)
- Bảng đối chiếu 3 góc (Vai | Ngang Mặt Biển | Toàn Vịnh): [`art/halong_realism_g1/renders/G2_G4_HaLong_3Angles_Board.png`](../art/halong_realism_g1/renders/G2_G4_HaLong_3Angles_Board.png) `[BLENDER RENDER]`
- Video mô phỏng sóng động 24 khung H.264: [`art/halong_realism_g1/renders/G4_HaLong_Water_Dynamics_BlenderPreview.mp4`](../art/halong_realism_g1/renders/G4_HaLong_Water_Dynamics_BlenderPreview.mp4) `[BLENDER RENDER]`
- **Tự kiểm định thẳng thắn sau khi mở trực tiếp bằng `read_file`:**
  - **Điểm đạt tốt:** Vách đá vôi phủ PBR CC0 `mossy_rock` + `Rock064` sắc nét, thuyền gỗ cong có cabin/kính/lốp/đèn lồng, trụ cảng có bích/bu-lông, phao dẫn luồng cân đối, mặt biển xanh lục xám đậm có phản sáng tốt.
  - **Điểm còn yếu cần sửa tiếp ở pass sau:** Các mảng bọt tĩnh `G4_FoamCrest` và dải chữ V `G4_KelvinWake` trong cảnh Blender preview hiện hơi tròn/cứng như mảnh trắng nổi rời bên hông robot; cần thay bằng lưới vertex-displacement kết hợp bản đồ alpha bọt mềm (`sea foam alpha feathering`) ở lượt nâng cấp đồ họa tiếp theo.

---

## G5 — BENCHMARK TRƯỚC/SAU, TỐI ƯU HIỆU NĂNG & PLACE QA ĐỘC LẬP

### 5.1. Số Liệu Benchmark Trên Cùng Máy (Intel Core i5-12450H / Intel UHD / 16GB RAM, Blender IDLE)
Tệp JSON kết quả: [`reports/halong_water_g5_bench_cli.json`](../reports/halong_water_g5_bench_cli.json) · Bộ kiểm thử: [`tests/halong_realism_g1_g5.luau`](../tests/halong_realism_g1_g5.luau) (**6/6 PASS**).

| Cấu hình đo (`[CLI_SIMULATION]`, KHÔNG PHẢI Studio FPS) | Frame Time `p95` | Pool Parts cố định | `Instance.new` mỗi frame | Contacts / giây | Effects / giây | Sóng bước chân ngập liên tục | Ghi chú kỹ thuật |
|---|---:|---:|---:|---:|---:|---:|---|
| **TRƯỚC:** `WaterDisplacement` (Lite cũ) | `0.033 ms` | `20` | `0` | N/A | N/A | `0` (không hỗ trợ) | Chỉ 20 thanh/cầu tĩnh, không có lưới sóng động hay thủy động lực toàn thân |
| **SAU (trước tối ưu):** `HaLongDynamicWater080` Lite / Cinema | `5.001 / 16.614 ms` | `177` | `0` | `7.57 / 35.85` | `19.69 / 105.55` | `5` | Lưới `10×10` tạo `1,800` `Vector3.new`/frame + gửi ô ẩn vào `BulkMoveTo` |
| **SAU (đã tối ưu 4–5.6×):** `HaLongDynamicWater080` **Lite** | **`1.090 ms`** | **`141`** | **`0`** | **`7.57`** | **`19.69`** | **`5`** | Lưới gần `5×5` @ 30 Hz + toán vô hướng + dirty visibility flags |
| **SAU (đã tối ưu 4–5.6×):** `HaLongDynamicWater080` **Cinema** | **`2.954 ms`** | **`141`** | **`0`** | **`35.85`** | **`105.55`** | **`5`** | Lưới gần `8×8` @ 30 Hz + cắt gọn phần tử xa, `550` lần `BulkMoveTo` sạch |

- **Kiểm thử rò rỉ 10× tái đấu (`G5_10xRematchCleanupZeroLeaksAndBenchmark`):** **`leaked = 0`** (0 part/connection tồn dư sau 10 chu kỳ tạo–hủy liên tiếp).
- **Hồi quy toàn dự án (`tools/build.py`):** **EXIT 0** (`126` nguồn nhúng, toàn bộ Combat / Dual / Solo / HUD / AnimFX / `perf_leak` PASS, `0 runtime Instance.new` trong 300 khung chiến đấu).

### 5.2. Place QA Độc Lập Cho Roblox Studio (`03 Defense · Solo · Lite/Cinema · Razorback`)
- **Đường dẫn:** [`build/TitanSync_HaLongRealism_QA.rbxlx`](../build/TitanSync_HaLongRealism_QA.rbxlx) (`152,625` bytes, chuẩn XML `<roblox version="4">`, tạo bởi [`tools/export_halong_realism_qa.luau`](../tools/export_halong_realism_qa.luau)).
- **Cách mở & quay clip Play thật 20–30s (khi đóng phiên Studio `PID 34084` đang bận):**
  1. Mở trực tiếp `build/TitanSync_HaLongRealism_QA.rbxlx` trong Roblox Studio (không ghi đè `TitanSync_HaLong.rbxlx`).
  2. Bấm **Play (F5)** — kịch bản tự động 24 giây sẽ chạy đúng thứ tự bắt buộc: **Đứng yên → Đi ngập 49.3% → Quay gấp → Đấm hụt trên không (0 splash) → Quét tay mặt nước → Đỡ đòn → Ngã xuống biển & tàu nhấp nhô trễ**.
  3. Dùng thanh HUD QA góc trên để chuyển **Lite / Cinema**, đổi 3 góc máy khớp mốc so sánh (**Vai | Ngang Mặt Biển | Toàn Vịnh**) và đọc **Frame Time `p95` thực tế** trực tiếp từ MicroProfiler/Heartbeat trên máy.

---

## BLOCKER & HẠNG MỤC BÀN GIAO CHO CODEX / CLAUDE / DEEPSEEK

1. **Blocker 1 — Chưa quay được Video Roblox Studio Play 20–30s & Chưa đo FPS Studio thực:** Phiên `RobloxStudioBeta` bên ngoài (`PID 34084`) đang chạy và quy tắc cấm can thiệp Studio người khác → trạng thái Studio Play là **`NOT VERIFIED`**. Cần chủ dự án hoặc Codex mở `build/TitanSync_HaLongRealism_QA.rbxlx` quay clip 24s Lite + Cinema để đóng vòng nghiệm thu.
2. **Blocker 2 — Chính sách `NO_CLOUD_UPLOAD`:** 20 file GLB (`art/halong_realism_g1/exports/`) và 13 bộ CC0 PBR (`art/halong_realism_g1/external_cc0/`) nằm sẵn trên đĩa cục bộ; chờ phê duyệt upload Asset Manager để thay các fallback đa khối cong trong Roblox bằng `MeshPart` + `SurfaceAppearance` thật.
3. **Đề xuất bản vá cho Codex trên bản tích hợp (`TITAN_HALONG_INTEGRATED`):**
   - Tắt lời gọi `Land.islands(groups, SEA)` tại `WorldHaLong.luau:430` khi đã nạp cụm đảo mesh (tránh 20 chóp voxel cũ đè lên 12 đảo mesh).
   - Sửa lỗi double-offset pivot trong `Bay.inc` (chỉ dịch đỉnh về tâm cục bộ `(0,0,0)` trước khi đặt `piece.CFrame`, không cộng đôi tọa độ thế giới).
   - Nối đường `me.ready == true` tại `Play.luau:755` sang `HaLongDynamicWater080` thay cho `BodyWater.luau` dùng `smoke_main.dds`, và đọc độ sâu từ `Land.sea` trong `MechActor.luau:461`.
