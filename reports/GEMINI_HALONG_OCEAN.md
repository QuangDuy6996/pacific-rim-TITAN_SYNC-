# TITAN SYNC — BÁO CÁO ĐẠI TU MÔI TRƯỜNG & ĐẠI DƯƠNG VỊNH HẠ LONG (`GEMINI_HALONG_OCEAN`)

- **Worktree độc lập:** `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_HALONG_OCEAN`
- **Nhánh Git:** `feature/gemini-halong-ocean` (khởi tạo từ `f0df43a`, không chạm nhánh/worktree của Claude hay Codex)
- **Phạm vi phụ trách (Gemini):** Toàn bộ địa hình karst Hạ Long, độ sâu đáy biển theo chiều cao robot, mô phỏng đại dương đa tầng, tương tác nước robot & trực thăng thả robot (qua module giao tiếp chung), làng chài nổi, tàu thuyền, phá hủy môi trường theo cấp lực, 6 preset ánh sáng, tối ưu `Lite/Balanced/Cinema` và bản Roblox QA riêng.
- **Lưu ý trung thực (Mục XI):** Phân tách tuyệt đối **`[BLENDER RENDER]`**, **`[MÔ PHỎNG CLI LUNE/LUAU]`** và **`[CHỜ ROBLOX STUDIO PLAY MODE]`**. Tại thời điểm chạy phiên này, `RobloxStudioBeta` (PID `32660`) đang được phiên khác sử dụng nên Gemini không chiếm quyền Studio; toàn bộ place QA đã xuất chuẩn XML để mở kiểm tra trực tiếp Play Mode ngay.

---

## I. Nghiên Cứu Thực Tế (50 Ảnh Mở Wikimedia Commons + Vật Lý Đại Dương)

- Hồ sơ phân tích chi tiết 11 nhóm từ khóa: [`HALONG_RESEARCH.md`](file:///C:/Users/QUANG%20DUY/Documents/TITAN_SYNC/TITAN_HALONG_OCEAN/references/halong_ocean/HALONG_RESEARCH.md)
- Contact Sheet ảnh thật Hạ Long & Hàng hải:
  - [`REF_HALONG_BAY_SHEET_01.png`](file:///C:/Users/QUANG%20DUY/Documents/TITAN_SYNC/TITAN_HALONG_OCEAN/references/halong_ocean/REF_HALONG_BAY_SHEET_01.png) (`50` ảnh mở CC0/CC-BY/CC-BY-SA lập chỉ mục đầy đủ)
  - [`REF_MARITIME_WATER_SHEET_02.png`](file:///C:/Users/QUANG%20DUY/Documents/TITAN_SYNC/TITAN_HALONG_OCEAN/references/halong_ocean/REF_MARITIME_WATER_SHEET_02.png)
- **Điểm đột phá rút ra từ ảnh thật:** Đảo đá vôi Hạ Long thật **không phải chóp tam giác nhọn** mà có vách đá vôi đứng dựng phân lớp trầm tích loang sọc đen–ngà, chân đảo có **rãnh khoét sóng triều lõm vào (tidal notch)** sẫm ướt + dải hàu/rêu, đỉnh tròn phủ thảm rừng rậm hữu cơ nhiều lớp tràn xuống khe đá, mặt biển xanh ngọc gợn sóng lăn tăn theo độ sâu đáy và 3 tầng chiều sâu đảo không bị sương trắng dày đặc che khuất.

---

## II. Thư Viện 12 Biến Thể Đảo Đá Vôi Blender 5.3 + PBR & LOD0/LOD1

- **File nguồn Blender:**
  - Thư viện 12 đảo chính: [`HaLong_KarstLibrary12.blend`](file:///C:/Users/QUANG%20DUY/Documents/TITAN_SYNC/TITAN_HALONG_OCEAN/art/halong_overhaul/blender/HaLong_KarstLibrary12.blend)
  - Cảnh tổng thể Vịnh Hạ Long Overhaul: [`HaLong_BayOverhaul_Master.blend`](file:///C:/Users/QUANG%20DUY/Documents/TITAN_SYNC/TITAN_HALONG_OCEAN/art/halong_overhaul/blender/HaLong_BayOverhaul_Master.blend)
  - Manifest kiểm kê hình học: [`karst_library_manifest.json`](file:///C:/Users/QUANG%20DUY/Documents/TITAN_SYNC/TITAN_HALONG_OCEAN/art/halong_overhaul/karst_library_manifest.json)
- **10 Texture PBR `512×512` tự dựng** tại `art/halong_overhaul/textures/`: `hl_karst_{albedo,normal,rough}.png`, `hl_tidal_barnacle_{albedo,normal}.png`, `hl_canopy_{albedo,normal}.png`, `hl_ocean_{normal,foam}.png`, `hl_teak_wood_albedo.png`.
- **12 biến thể đảo đá vôi độc lập (24 file `.glb` LOD0 + LOD1 tại `art/halong_overhaul/exports/glb/`):**
  1. `HL_Karst_01_LuonSeaArch` — Vòm đá xuyên biển thực sự (Hang Luồn) có vòm thông thủy sát mặt nước.
  2. `HL_Karst_02_SungSotSeaCave` — Đảo có cửa hang biển khoét lõm sâu vào chân vách.
  3. `HL_Karst_03_HonTrongMai` — Cặp trụ đá nghiêng bất đối xứng chân khoét sóng sâu.
  4. `HL_Karst_04_CathedralSpire` — Đỉnh tháp đá vôi vách đứng cao `76u`.
  5. `HL_Karst_05_TwinDomeCitadel` — Đảo thành lũy hai vòm phủ rừng rậm.
  6. `HL_Karst_06_MushroomOverhang` — Đảo nấm khoét chân sâu (`notch_depth = 0.38`).
  7. `HL_Karst_07_LagoonBowl` — Vòng cung 3 khối vây hồ ngọc cạn.
  8. `HL_Karst_08_SteppedTerrace` — Vách bậc thang phân tầng trầm tích rõ nét.
  9. `HL_Karst_09_SplitCleftMonolith` — Khe nứt đứng chẻ đôi hai đỉnh núi rừng.
  10. `HL_Karst_10_RockslideCliff` — Vách đá sạt lở kèm đá tảng chân núi.
  11. `HL_Karst_11_ReefArchipelago` — Cụm đá ngầm & đá nổi thấp ven luồng.
  12. `HL_Karst_12_HorizonBackbone` — Dãy núi hậu cảnh nhiều đỉnh tạo đường chân trời.

---

## III–X. 6 Module Luau Môi Trường, Độ Sâu, Đại Dương, Trực Thăng Thả Robot & Tối Ưu

Tất cả đều nằm độc lập tại `src/client/` (không sửa `Battle.luau`, `Rig.luau`, `Deployment.luau` hay camera của Claude):

1. **[`HaLongBathymetry.luau`](file:///C:/Users/QUANG%20DUY/Documents/TITAN_SYNC/TITAN_HALONG_OCEAN/src/client/HaLongBathymetry.luau) (Mục III):**
   - Chuẩn hóa theo chiều cao thật của Robot **`H = 27.0 studs`** (khớp `DropAir.luau` / TS01):
     - Ven đảo (`IslandShoal`): **`11.0%` (`2.97 studs`)** — nằm chuẩn trong `10–20%`.
     - Vùng chiến đấu chính (`CombatChannel`): **`32.5%` (`8.78 studs`)** — nằm chuẩn trong `25–40%`.
     - Luồng sâu (`DeepChannel`): **`49.4%` (`13.34 studs`)** — nằm chuẩn trong `40–55%`.
     - Rãnh sâu Kaiju (`KaijuAbyss`): **`84.0%` (`22.68 studs`)** — chuyển mượt tối đa `0.780 studs/stud`, đồng bộ `groundY(x, z)` và sắc xanh ngọc theo độ sâu.
2. **[`HaLongOceanEngine.luau`](file:///C:/Users/QUANG%20DUY/Documents/TITAN_SYNC/TITAN_HALONG_OCEAN/src/client/HaLongOceanEngine.luau) (Mục IV, V, X):**
   - Sóng Gerstner `2/3/4` tầng theo `Lite/Balanced/Cinema`, dòng chảy, xoáy nước, bọt khí dưới nước.
   - Bước chân Robot (`onRobotStep`: đẩy nước hai bên, vòng sóng lan, dòng nước chảy khi nhấc chân, vệt bọt tan dần), chạy tốc độ cao (`onRobotSprint`: sóng mũi chữ V góc Kelvin `~19.5°` + vệt bọt dài), đấm/ngã (`onRobotImpact`: cột nước đúng hướng lực + gửi xung lực sóng làm tàu gần đó nghiêng lắc).
   - Bể cố định (`36/84/160` node, `0` runtime `Instance.new`) + culling ngoài tầm camera (`180/280/420 studs`).
3. **[`HaLongDropFXBridge.luau`](file:///C:/Users/QUANG%20DUY/Documents/TITAN_SYNC/TITAN_HALONG_OCEAN/src/client/HaLongDropFXBridge.luau) (Mục VI):**
   - Tuân thủ đúng chuỗi 8 sự kiện thống nhất trong `AI_SHARED/NEXT_STEPS.md`:
     `DeploymentStart → RotorDownwash → CableRelease → MechFreeFall → WaterEntry → HeavyLanding → MechRecovery → DeploymentComplete`
     kèm đủ `{ time, position, direction, velocity, depth, mass }` và **chống kích hoạt hai lần (idempotent dedup)**.
   - Triển khai đầy đủ: `RotorDownwash` (lõm mặt nước `-1.18 studs` + sương nước tỏa ngang + vòng sóng chồng), `WaterEntry` (2 cột nước chân + màng nước cong + bọt dày + sóng làm tàu lắc), `HeavyLanding` (đợt sóng thứ hai khi khuỵu gối), `MechRecovery` (dòng nước chảy từ vai/tay/ngực).
4. **[`HaLongLivingBay.luau`](file:///C:/Users/QUANG%20DUY/Documents/TITAN_SYNC/TITAN_HALONG_OCEAN/src/client/HaLongLivingBay.luau) (Mục VII, VIII):**
   - Làng chài nổi Cửa Vạn, lồng nuôi cá, cầu phao, du thuyền nhiều tầng, tàu cá gỗ, thuyền kayak, đèn hàng hải, đàn chim biển, dân thường sơ tán và tàu cứu hộ.
   - Phá hủy có phân cấp (tuyệt đối không tự nổ khi chạm nhẹ): va nhẹ `E<25` → tàu rung lắc (`ROCKING`), va vừa `25–64` → hỏng lan can/thân tàu (`DAMAGED`), va mạnh `≥65` → tàu nghiêng/chìm (`LISTING/SINKING/SUNK`), nhà bè bung liên kết (`UNCOUPLED`), cầu phao gãy khớp (`BROKEN_HINGE`); vách đá rụng đá nhỏ trước và chỉ sạt lở khi tích lũy đủ lực `≥100`; mảnh gỗ/phao nổi, đá/thép chìm.
5. **[`HaLongLighting070.luau`](file:///C:/Users/QUANG%20DUY/Documents/TITAN_SYNC/TITAN_HALONG_OCEAN/src/client/HaLongLighting070.luau) (Mục IX):**
   - Đủ 6 preset: `Dawn`, `ClearDay`, `Sunset`, `Overcast`, `Thunderstorm`, `Night`; giới hạn `atmosphereDensity ≤ 0.32` chống sương mù trắng đục, giữ độ tương phản silhouette `≥ 4.2`.
6. **[`HaLongBayOverhaul070.luau`](file:///C:/Users/QUANG%20DUY/Documents/TITAN_SYNC/TITAN_HALONG_OCEAN/src/client/HaLongBayOverhaul070.luau) (Mục X):**
   - Bộ điều phối tổng thể `Lite / Balanced / Cinema`, ngủ vật lý vật thể ở xa (`>155 studs`), đo step-time trực tiếp, `reset()` / `destroy()` sạch.

---

## XI. Nghiệm Thu Hình Ảnh, Place Roblox QA & Kiểm Thử Tự Động

### 1. Place Thử Nghiệm Roblox Studio Riêng
- File XML chuẩn `<roblox version="4">`: [`build/TitanSync_HaLongOverhaul_QA.rbxlx`](file:///C:/Users/QUANG%20DUY/Documents/TITAN_SYNC/TITAN_HALONG_OCEAN/build/TitanSync_HaLongOverhaul_QA.rbxlx) (`387.0 KB`, `273` Parts, 12 đảo karst đa tầng có vòm đá/cửa hang/rãnh triều & tán rừng khối cầu, đáy biển phân tầng độ sâu, làng chài nổi + lồng cá + du thuyền + TS01 `27u` + Kaiju + đủ 6 module Luau + **HUD QA Studio bấm chuyển 6 preset ánh sáng, đổi `Lite/Balanced/Cinema`, kích hoạt 8 pha thả trực thăng, sóng V-wake, đấm nước, Kaiju, 7 bookmark camera và đo FPS thật**).

### 2. Kết Quả Kiểm Thử Tự Động `[MÔ PHỎNG CLI — CHƯA CHẠY STUDIO PLAY]`
- `lune run tests/halong_ocean_overhaul`: **18/18 PASS (0 FAIL)** ([`halong_overhaul_tests.json`](file:///C:/Users/QUANG%20DUY/Documents/TITAN_SYNC/TITAN_HALONG_OCEAN/reports/halong_overhaul_tests.json))
  - `HL01–HL03`: Độ sâu `11.0% / 32.5% / 49.4% / 84.0%`, bước đáy mượt `0.780`, màu xanh ngọc giảm dần theo độ sâu.
  - `HL07–HL09`: Đủ 8 pha thả trực thăng, chống gọi trùng `duplicatesIgnored=1`, lõm mặt nước rotor `-1.18 studs`.
  - `HL10–HL14`: Phá hủy phân cấp `0` vụ nổ vô lý, sạt lở vách đá theo lực tích lũy `115`, gỗ nổi `-0.27` / đá chìm `-10.80`, `24/24` dân sơ tán an toàn.
  - `HL16–HL18`: Culling + far-vessel sleep hoạt động, `30× rematch` `runtimeAllocDelta = 0`, chiến đấu `combatAlloc = 0`, khởi tạo `223` / hủy `223` (`leaked = 0`), `stepMs = 3.117 ms`.
- `lune run tests/world060_destruction_t01_t30`: **30/30 PASS (0 FAIL)**.
- `..\kit\python.exe -X utf8 tools/build.py`: **EXIT 0** (`26 KLOC → 808 KB`, `82` nguồn nhúng, toàn bộ test hồi quy + `perf_leak` PASS).

### 3. Bộ 12 Ảnh Nghiệm Thu & 6 Preset Ánh Sáng `[BLENDER RENDER — V3 VERIFIED]`
Đã trực tiếp kiểm định từng tấm qua `read_file` (sau 3 lượt lặp V1 → V2 → V3 khắc phục triệt để tán cây tròn, lỗi khung đen góc `05`/`10` và hạt nước lục giác):
- Contact Sheet 6 Preset Ánh Sáng: [`HaLong_6LightingPresets_Sheet.png`](file:///C:/Users/QUANG%20DUY/Documents/TITAN_SYNC/TITAN_HALONG_OCEAN/renders/halong_overhaul/HaLong_6LightingPresets_Sheet.png)
- Contact Sheet Đủ 12 Góc Nghiệm Thu (`01_Aerial` → `12_LiteVsCinema`, `0` khung đen/bị che): [`HaLong_12Shots_VerificationSheet.png`](file:///C:/Users/QUANG%20DUY/Documents/TITAN_SYNC/TITAN_HALONG_OCEAN/renders/halong_overhaul/HaLong_12Shots_VerificationSheet.png)
- 3 Tấm So Sánh Trước / Sau (`World060` cũ vs `HaLong Overhaul 0.7.0`):
  - [`BeforeAfter_01_Aerial.png`](file:///C:/Users/QUANG%20DUY/Documents/TITAN_SYNC/TITAN_HALONG_OCEAN/renders/halong_overhaul/BeforeAfter_01_Aerial.png)
  - [`BeforeAfter_02_SeaLevel.png`](file:///C:/Users/QUANG%20DUY/Documents/TITAN_SYNC/TITAN_HALONG_OCEAN/renders/halong_overhaul/BeforeAfter_02_SeaLevel.png)
  - [`BeforeAfter_06_RobotInWater.png`](file:///C:/Users/QUANG%20DUY/Documents/TITAN_SYNC/TITAN_HALONG_OCEAN/renders/halong_overhaul/BeforeAfter_06_RobotInWater.png)

---

## XII. Lỗi Đã Sửa Trong Phiên & Việc Còn Thiếu

### Lỗi tự phát hiện & đã sửa ngay:
1. **Pass 1 Blender:** Tán cây trên vách đá dùng icosphere mịn gây cảm giác tròn như viên bi xanh, và góc chụp ánh sáng đứng sát Hòn Trống Mái bị che mất bầu trời → Đã nâng cấp lên tán rừng nhiều tầng răng cưa phẳng cạnh phân mảnh bám đỉnh & gờ tầng đá, mở rộng hành lang vịnh trung tâm cho thấy 40% bầu trời chân trời, và tăng biên độ tương phản giữa `ClearDay / Sunset / Thunderstorm / Night`.
2. **Test `HL09` & `HL13`:** Tham chiếu `Vector3.zero` ngoài môi trường `env` → Đã sửa sang `V3(0, 0, 0)`, đạt **18/18 PASS**.

### Việc còn thiếu (Chờ Roblox Studio & Phê duyệt):
1. **Chụp ảnh Play Mode & đo FPS thực tế trong Roblox Studio** trên Intel UHD Graphics cho cả 3 mức `Lite / Balanced / Cinema` bằng file [`build/TitanSync_HaLongOverhaul_QA.rbxlx`](file:///C:/Users/QUANG%20DUY/Documents/TITAN_SYNC/TITAN_HALONG_OCEAN/build/TitanSync_HaLongOverhaul_QA.rbxlx) (hiện đang có phiên `RobloxStudioBeta` khác chạy nên chưa tự mở Studio để tránh xung đột).
2. **Upload 24 file `.glb` (12 đảo karst LOD0/LOD1) + 10 texture PBR `512×512`** lên Roblox Asset Manager khi chủ dự án cho phép, thay cho khối đá đa tầng native trong bản QA để đạt chất lượng 8/10 trực tiếp trong Play Mode.
3. **Nối thực tế với `Deployment.luau` của Claude** trên nhánh tích hợp khi Codex duyệt merge `feature/gemini-halong-ocean`.
