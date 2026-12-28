# BÁO CÁO BÀN GIAO CODEX — WORLD050 (THƯỢNG HẢI · NEW YORK · VỊNH HẠ LONG)

- **Worktree:** `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD050`
- **Nhánh Git:** `feature/world050`
- **Commit gốc (Codex baseline):** `225e0fd`
- **Phạm vi tuân thủ:** Chỉ sửa đổi trong `TITAN_WORLD050`; không chạm `src/server/`, `Battle.luau`, `Rig.luau`, `Effects.luau`, `Cinematic.luau`, không sửa các worktree khác (`TITAN_GEMINI`, `TITAN_CODEX`, `TITAN_CLAUDE`, `TITAN_MECH050`, `TITAN_RC040`, `TITAN_QA040`), không động hai file ZIP Pacific Rim của Claude, không push GitHub hay upload/publish Roblox.

---

## 1. Điểm Tích Hợp Tối Thiểu Cho Codex

Toàn bộ kiến trúc môi trường mới được tách vào **6 module client độc lập** để giảm tối đa nguy cơ xung đột khi merge:

- **Module mới (zero conflict):**
  - `src/client/WorldMeta.luau` — Hợp đồng tọa độ, 27 Marker cho Claude, `sampleSurface`, `hasClearance`, `hasLineOfSight` (thuần Luau, đạt `luau-analyze`).
  - `src/client/WorldKit.luau` — Thư viện dựng kết cấu công nghiệp tái sử dụng, `buildConvoy` (cập nhật trực tiếp từng Part con nên chuẩn cả Roblox Studio lẫn Lune headless), `buildPylons`, `buildRain3Layers`, `buildDarkRobotProxy`.
  - `src/client/WorldShanghai.luau` — Chiến trường Thượng Hải (Dock 07 + Hangar cửa trượt + Lục Gia Chủy 4 siêu tháp + `overcast_day`/`night_rain` + `blackout` + `resetForRematch`).
  - `src/client/WorldNewYork.luau` — Chiến trường New York Lower Manhattan (One WTC + Cầu Brooklyn bờ Đông + giao lộ hở sườn + Subway/xe buýt/taxi/đèn giao thông + `resetForRematch`).
  - `src/client/WorldHaLong.luau` — Chiến trường Vịnh Hạ Long (3 họ đảo karst chân khoét lõm + Hòn Trống Mái + dấu sóng Leviathan + phao ranh giới `|X|=70` + bến nổi).
  - `src/client/WorldSwitch.luau` — Bộ chuyển đổi 3 map + quản lý 1 cặp `BloomEffect` / `ColorCorrectionEffect` duy nhất trong `Lighting`.
- **Điểm nối tối thiểu trong file chung (chỉ 2 file):**
  1. `src/client/Port.luau`: giữ nguyên 100% API `W.box`, `W.ring`, `W.place`, `W.build()` trả về hàm `port(s, lite)` như cũ; đọc thêm `Workspace.World050_DefaultMap` (`StringValue`, an toàn với mock Lune) để các place QA mở đúng map mặc định.
  2. `src/client/Play.client.luau`: chỉ chèn **16 dòng** trong `UIS.InputBegan` cho phím QA `F1` (Thượng Hải), `F2` (New York), `F3` (Vịnh Hạ Long), `F4` (đổi sáng Thượng Hải) khi `W.controller` tồn tại. Không sửa bất kỳ phím gameplay, camera, rig hay cinematic nào.

---

## 2. Kết Quả Kiểm Thử Tự Động (CLI / Lune / Luau — Bản Mở Rộng Alpha 0.6.0)

> **Lưu ý trung thực:** Toàn bộ số liệu dưới đây đo bằng công cụ CLI cục bộ (`luau`, `luau-analyze`, `luau-compile`, `rojo`, `lune`, `tools/build.py`). **Chưa chạy trực tiếp trong Roblox Studio / Mobile Emulator** do phiên làm việc không kết nối Roblox MCP (và máy có 2 tiến trình `RobloxStudioBeta` mở sẵn nên không can thiệp). Mọi gói Blender `.glb`/`.fbx` & Texture PBR đều chỉ lưu cục bộ, chưa upload lên Roblox.

| Bài kiểm thử | Lệnh chạy | Kết quả |
| :--- | :--- | :--- |
| Type check 6 module thuần Luau | `luau-analyze WorldMeta StructuralState FractureLibrary DestructionLOD WorldMapUI WorldOptimizer` | **PASS** (0 lỗi, 0 cảnh báo) |
| Kiểm thử hình học 3 bản đồ (gồm 6 bài thử NY) | `luau tests/world050.luau` | **PASS** (27 markers, NY quay 90°/180°/tay 24u/đoàn xe/Boss LOS, SH 3-tín hiệu, HL sóng Boss) |
| Toàn bộ build pipeline | `../kit/python.exe -X utf8 tools/build.py` | **PASS** (51 scripts exact source equality, 24 bộ test Luau, `tests/check`, `claude_dual040`, `tools/stage`) |
| Rò rỉ hiệu năng 10 vòng Rematch | `lune run tests/perf_leak` | **PASS** (10 vòng Lite/Cinema, `0 runtime Instance.new`, `parts=606/683`, `connections=121`) |
| Ma trận 2,160 tổ hợp + Stress 100× | `lune run tests/world_matrix050` | **PASS** (`1,908 PASS / 252 FILTERED / 0 FAIL`, 100× reset/weather/time, 50× destruction, 30× rematch, abnormal dt, Hangar, Bridge 13 API, Lab R01–R10, 10 Prototypes D01–D10) |
| Đóng gói 6 Place QA `.rbxlx` | `lune run tools/export_world050_qa` | **PASS** (`TitanSync_WorldLab050`, `QA_Shanghai`, `QA_NewYork`, `QA_HaLong`, `QA_Hangar`, `QA_Destruction` đều qua deserialize round-trip, `0 shadowParts`, `0 shadowLights`) |
| Thư viện Blender 150 module + 5 `.blend` + 10 Texture | `blender --background --python tools/build_world050_arch_library.py` | **PASS** (`modules=150`, `textures=10`, `hero_blends=4 + ModularKit`, GLB/FBX round-trip PASS) |

---

## 3. Kiểm Kê Ngân Sách Hiệu Năng CLI & Cụm Tốn Nhất

So với Dock 07 gốc (`225e0fd`: **780 Part** hiển thị trong `duel.csv`), cả 3 bản đồ mới đều nhẹ hơn đáng kể:

| Bản đồ | Tổng Part | Part hiển thị | `CastShadow=true` | Đèn đổ bóng (`Shadows=true`) | Rematch leak (5 vòng) | Cụm nặng nhất (ưu tiên tối ưu kế tiếp nếu cần LOD) |
| :--- | :---: | :---: | :---: | :---: | :---: | :--- |
| **Dock 07 gốc (`225e0fd`)** | ~780 | 780 | 0 | 0 | — | Skyscraper background ngẫu nhiên |
| **Thượng Hải (Mới)** | 473 | **459** (-41%) | **0** | **0** | **0** | `Part` sàn/vạch bến (212) & `Lujiazui_Skyline` (140) |
| **New York (Mới)** | 488 | **477** (-39%) | **0** | **0** | **0** | `Manhattan_Building` (227 — dải cửa sổ nhiều tầng, ứng viên số 1 để gộp bằng Texture/SurfaceAppearance khi lên bản chính thức) |
| **Vịnh Hạ Long (Mới)** | 322 | **313** (-60%) | **0** | **0** | **0** | `HaLong_Karst_Islands` (158 — có thể giảm lớp đảo xa trên Mobile bằng LOD) |

---

## 4. Bảng Kiểm Kê Asset Thực Tế Trong Roblox vs Gói Blender Cục Bộ

| Hạng mục | Hiển thị thực tế trong `.rbxlx` hiện tại | Tệp nguồn / Gói import cục bộ (chưa upload Roblox) |
| :--- | :--- | :--- |
| **3 chiến trường đầy đủ** (`WorldShanghai`, `WorldNewYork`, `WorldHaLong`) | **CÓ — 100% hiển thị ngay offline** bằng native Roblox `Part` (Block/Ball/Cylinder), `BillboardGui`, `ParticleEmitter`, `Lighting` — không phụ thuộc `MeshId` chưa upload! | Script nguồn `src/client/World*.luau` |
| **27 Marker cho Claude** | **CÓ** trong `WorldMarkers` (runtime) & `QA_WorldMarkers` (Edit view) | `src/client/WorldMeta.luau` |
| **Thư viện module 3D Blender 5.3** (HangarFrame + LOD1, QuayWall, Pylon, Warehouse, OrientalPearl, SWFC, ShanghaiTower, Manhattan Facade, Subway, Karst Stack, Hòn Trống Mái) | **Chưa upload `MeshPart` lên Roblox** (tuân thủ quy tắc chỉ thao tác cục bộ; bản QA dùng hình khối native đúng kích thước tương ứng) | `art/world050/World050_ModularKit.blend`, `art/world050/export/Mod_Dock07_HangarFrame.{glb,fbx}`, `World050_Industrial_Core.glb`, `World050_Shanghai_Skyline.glb`, `World050_Manhattan_Facades.glb`, `World050_HaLong_Karst.glb`, `module_audit.json` |

---

## 5. Các Bài Thử Roblox Studio Còn Chờ Nghiệm Thu

Do không có Roblox MCP kết nối trực tiếp trong phiên làm việc đêm nay, đề nghị Codex chạy danh sách nghiệm thu ngắn sau trên **Roblox Studio** (`build/TitanSync_World050_QA.rbxlx`):

1. **Đo FPS & Frame Time p95 thực tế** (ghi rõ thiết bị, độ phân giải, thời gian lấy mẫu ≥ 60s) so sánh `Lite` vs `Cinema` trên cả 3 map (`F1`/`F2`/`F3`) ở PC và **Mobile Emulator**.
2. **Thử chơi thật tuyến nhiệm vụ Thượng Hải:** kiểm tra ánh sáng `night_rain` vs `overcast_day` (`F4`), sự kiện `blackout`, ngập nước `|X|>=70`, và 2 vòng **Rematch** xác nhận đèn, cửa Hangar, trụ neo và nước trở về sạch trạng thái ban đầu.
3. **Thử 3 thao tác không gian thực tế tại New York (`F2`):** quay 90° qua góc giao lộ, lùi sát tường cao ốc, và vung tay tại giao lộ với camera chiến đấu thật của Claude để xác nhận không bị kẹp camera hay che tầm nhìn.
4. **Thử Vịnh Hạ Long (`F3`) ở cả `Lite` và `Cinema`:** kiểm tra tầm nhìn về bến nổi, phân biệt ranh giới phao đỏ/xanh lá `|X|=70`, và khớp dấu sóng `Leviathan_WaveReveal` khi Boss thực hiện `Dive`.
5. **Quyết định sản phẩm:** nếu duyệt đưa `WorldSwitch` vào gameplay chính (không chỉ QA), nối `WorldMeta.mapForMode(mode)` vào màn chọn nhiệm vụ và bỏ phím nóng QA `F1..F4` khỏi bản release.
