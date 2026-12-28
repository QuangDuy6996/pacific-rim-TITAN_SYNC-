# TITAN SYNC Alpha 0.4.0 — Báo cáo Tích hợp Thử & QA (`qa/gemini040`)

- **Worktree / Nhánh:** `../TITAN_QA040` / `qa/gemini040` (tạo từ base `579ba2d`, hoàn toàn tách biệt khỏi `TITAN_GEMINI`, `TITAN_CODEX`, `TITAN_CLAUDE`).
- **Tích hợp nguồn:** Claude `14bfdd3` (`c515797`) + Gemini `11e446e` (`36b0a4a`), không chọn toàn bộ ours/theirs, không thay đổi logic server hay giao thức mạng.
- **Lưu ý môi trường:** Phiên Gemini không kết nối Roblox MCP → toàn bộ kiểm thử game chạy bằng CLI (`luau-analyze`, `luau`, `rojo`, `lune`) và đồ họa 3D chạy trực tiếp bằng **Blender 5.3.1** cục bộ; chưa kiểm thử trực tiếp trên Roblox Studio và chưa tuyên bố đạt FPS phần cứng.

---

## 1. Lịch sử từng mốc & mã Commit (`qa/gemini040`)

| Mốc | Commit | Nội dung chính |
| :--- | :---: | :--- |
| Base | `579ba2d` | Nền Codex Dock 07 + Blender concept gốc (`ea6d8cf` + `579ba2d`) |
| M1 — Merge Claude | `c515797` | Gộp Claude `14bfdd3` (Hunt pháo ray đếm giáp còn nguyên một lần, không sửa `stats`), gộp sạch lịch sử `PROGRESS.md` |
| M2 — Merge Gemini | `36b0a4a` | Gộp Gemini `11e446e` (Advanced Client); xử lý thủ công 5 xung đột: giữ camera Dock 07 + chặn cinematic khẩn cấp + guard vector tên lửa (`ea6d8cf`), giữ `safeDt`/`lodCache`/xóa `repeatAction`, giữ `Locale.convoyResult` + toàn bộ HUD/VFX/Rig mới, giữ cả hai bộ assert `tests/hud_ui.luau` và đủ lịch sử `PROGRESS.md` |
| M3 — Cinematic, Camera, Lighting & Kinematics | `6092361` | Tinh chỉnh `Play.client.luau` (mở thấp thấy rõ chân → nâng mượt về vai, hòa mềm `FirstBreak`/`Finish` chống nhảy cỡ cảnh, ổn định camera buồng lái giảm roll tối đa `±0.008 rad` & FOV `76`), tăng nhẹ độ sáng sàn/môi trường `Port.luau` khắc phục tối mù 1–9s, **sửa lỗi toán học động học `AnimMath.strikeCurveInto`** (hông xoay trước vai một nhịp ở đầu Pha 2, khớp mốc va chạm server `m.when`), bổ sung test TDD trong `tests/anim_fx.luau` và `tests/client_systems.luau` (`voting`/`Loss`/rematch reset) |
| M4 — Blender 5.3 Art, Rig, Audit & Preview | `5618cc3` | Dựng `tools/dock07_qa040.py` + `art/Dock07_QA040.blend` (giữ nguyên `art/Dock07.blend` & `tools/dock07.py` gốc): robot 23 bộ phận tách theo khớp có chiều dày giáp, lò phản ứng 6 nan, 4 piston thủy lực `STRETCH_TO`, bàn chân chịu tải, nhà chứa Dock 07 + 4 càng nhả khóa có thanh ty crôm, hoạt ảnh 3 giây có trọng lượng, kiểm định mesh tự động (`0` lỗi scale/pivot/normals, `14.840` tris), xuất cục bộ `.glb`/`.fbx`, render ảnh trước/sau `1280×720` và video 3 giây MP4 (`90f @ 30fps`) |
| M5 — Báo cáo & File build tái sinh | *(commit tách riêng tiếp theo)* | Lưu `reports/GEMINI_QA040.md`, `reports/CODEX_REVIEW_040.md`, `PROGRESS.md`; tách riêng commit sinh tự động `build/TitanSync.rbxlx` và `reports/tests.txt` |

---

## 2. Kết quả Kiểm thử Tự động (CLI — KHÔNG thay thế Roblox Studio)

| Lệnh đã chạy trong `../TITAN_QA040` | Kết quả | Chi tiết bằng chứng |
| :--- | :---: | :--- |
| `luau-analyze src/client/{AnimMath,HudLocale,HudTutorial,Keybinds,CodexData,Cinematic}.luau` | **PASS (`0`)** | 0 lỗi kiểu, 0 cảnh báo |
| `../kit/python.exe -X utf8 tools/build.py` | **PASS (`0`)** | `10 KLOC → 366 KB`, `28/28` script khớp nguồn `build/TitanSync.rbxlx`, `edit view 777 parts`; PASS toàn bộ `harbor040` (Hunt giáp vỡ 1 phần & bắn 2 lần, convoy 7 trạng thái, vote, Rail), `rewards040`, `hud_ui` (100% VI↔EN, 11 độ phân giải không chồng lấn), `anim_fx` (bao gồm kiểm chứng xoay hông trước vai & khớp `whenAt`), `client_systems` (Emergency/Vote/Loss/Skip/Rematch), `check` 2 lượt (rejoin/replay/Dual/Lite), `perf_leak` (10 lượt, `0 runtime Instance.new`, `parts=764/841`, `connections=121`) |
| `lune run tests/perf_stress30` | **PASS (`0`)** | 30 lượt tái đấu liên tiếp (gồm 6 lượt ghép Dual → ngắt kết nối partner bàn giao Solo), `0 runtime Instance.new` qua 3.600 khung chiến đấu, `parts=764/841`, `connections=121`, `wall=6.70s` (mô phỏng CLI) |
| `blender.exe --background --python tools/dock07_qa040.py` | **PASS (`0`)** | `Blender 5.3.1`, `parts=23`, `mech_tris=14840`, `bay_tris=5244`, `scale_fail=0`, `pivot_fail=0`, `normal_fail=0`, xuất `TitanSync_MK1_QA040.glb` (860 KB) + `.fbx` (862 KB), 3 ảnh `1280×720` + `dock07_qa040_3s.mp4` (388 KB, 90f @ 30fps) |

---

## 3. Lỗi phát hiện & khắc phục trong đợt QA

1. **Lỗi chuỗi động học `AnimMath.strikeCurveInto` (`src/client/AnimMath.luau`):** Kiểm thử TDD mới phát hiện ở đầu Pha 2 (`b ≈ 0.30`), `torsoTwist` dùng đường cong ease-out nhanh hơn `hipLead` dùng `smoothStep` → vai đang xoay trước hông. Đã sửa để `hipLead` bung trước (`ease-out` tốc độ `1.45×`), `torsoTwist` trễ một nhịp (`(b - 0.12) / 0.88`), hội tụ đúng mốc chạm `m.when` của server (`6092361`).
2. **Rủi ro nhảy cỡ cảnh & nghiêng buồng lái (`src/client/Play.client.luau`):** Chuyển `FirstBreak`/`Finish` sang hòa vào/ra mềm theo `sin(cinU * pi)` từ vị trí vai chuẩn, hạ góc nhìn đầu `Intro` xuống thấy rõ chân + bệ nhả khóa, khóa roll buồng lái trong `±0.008 rad` và giảm FOV `82 → 76` (`6092361`).
3. **Bản render đầu của Blender cắt mép bàn chân & tường sau quá sáng:** Đã điều chỉnh lens `36 → 30`, lùi camera thấy trọn 2 bàn chân chịu tải trên bệ bát giác, đưa piston thủy lực ra mặt ngoài ống chân để nhìn rõ chuyển động, đổi tường sau thành cửa cổng sẫm có gân ngang tách silhouette, và sửa `media_type = "VIDEO"` cho Blender 5.3 xuất thành công MP4 3 giây (`5618cc3`).

---

## 4. Phần chưa kiểm thử & Giới hạn còn lại

- **Chưa chạy Roblox Studio / Roblox MCP:** chưa kiểm thử trực tiếp Solo, Dual 2 người thật, giữ/nhả `G` mất ghế trong bản hợp nhất mới, Boss Leviathan/Crush, Mobile/Gamepad thật và chưa đo FPS / frame time p95 trên phần cứng thực (`Intel Core i5-12450H / Intel UHD Graphics`).
- **Mesh Blender 3D:** mới xuất cục bộ (`art/export/TitanSync_MK1_QA040.glb` & `.fbx`), **chưa upload/nhập vào Roblox Studio**; rig khối hộp hiện tại trong `src/client/Rig.luau` giữ nguyên làm fallback an toàn 100%.

---

## 5. Đường dẫn bằng chứng trong `../TITAN_QA040`

- Tích hợp & build: `build/TitanSync.rbxlx`, `reports/tests.txt`
- Blender & kiểm định mesh: `tools/dock07_qa040.py`, `art/Dock07_QA040.blend`, `art/export/mesh_audit_qa040.json`, `art/export/TitanSync_MK1_QA040.glb`, `art/export/TitanSync_MK1_QA040.fbx`
- Ảnh trước/sau & video 3 giây: `art/preview_qa040/before_dock07_orig.png`, `art/preview_qa040/after_launch_f18.png`, `art/preview_qa040/after_step_f50.png`, `art/preview_qa040/after_hero_f72.png`, `art/preview_qa040/dock07_qa040_3s.mp4`
- Hồ sơ bàn giao duyệt cuối: `reports/CODEX_REVIEW_040.md`
