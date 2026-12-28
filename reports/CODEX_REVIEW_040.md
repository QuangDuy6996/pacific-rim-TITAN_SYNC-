# CODEX REVIEW 040 — Bàn giao Nghiệm thu Tích hợp Alpha 0.4.0

## Tóm tắt nhanh cho Codex (≤ 12 dòng)
1. **Worktree / Nhánh QA:** `../TITAN_QA040` | nhánh `qa/gemini040` (base `579ba2d`, tách khỏi `TITAN_GEMINI`/`TITAN_CODEX`/`TITAN_CLAUDE`).
2. **Chuỗi commit mã & art:** `c515797` (merge Claude `14bfdd3`) → `36b0a4a` (merge Gemini `11e446e`) → `6092361` (camera/ánh sáng/sửa lỗi xoay hông trước vai) → `5618cc3` (Blender 5.3 mech/hangar/rig/audit/exports/3s MP4); commit báo cáo & file build sinh tự động tách riêng phía sau.
3. **Xung đột đã xử lý (5 tệp, không ours/theirs):** `Play.client.luau` (giữ camera Dock 07 + guard tên lửa `ea6d8cf` + `safeDt`/`lodCache`/xóa `repeatAction`), `Hud.luau`, `HudLocale.luau` (khớp `convoyResult`), `tests/hud_ui.luau` (giữ đủ 2 bộ assert), `PROGRESS.md` (giữ đủ lịch sử 3 nhánh).
4. **Lỗi phát hiện & đã sửa:** `AnimMath.strikeCurveInto` trước đây vặn vai sớm hơn xoay hông ở đầu Pha 2 → đã sửa chuẩn động học + khóa TDD (`tests/anim_fx.luau`); tinh chỉnh `FirstBreak`/`Finish` hòa mềm, ổn định buồng lái `±0.008 rad`, tăng sáng sàn Cảng Đêm.
5. **Test trượt:** **0** — `luau-analyze`, `tools/build.py` (`28/28` script, `harbor040` Hunt/convoy/vote/Rail, `rewards040`, `hud_ui`, `anim_fx`, `client_systems`, `check`, `perf_leak` 10 lượt) và `lune run tests/perf_stress30` (30 lượt / 3.600f, `0` runtime `Instance.new`, `parts=764/841`, `conn=121`) đều PASS.
6. **Blender 5.3:** `art/Dock07_QA040.blend` (23 khớp tách riêng, `14.840` tris mech, `5.244` tris hangar, `0` lỗi scale/pivot/normals), xuất cục bộ `art/export/TitanSync_MK1_QA040.{glb,fbx}` (chưa upload), giữ nguyên `art/Dock07.blend` gốc & rig khối hộp fallback.
7. **Phần chưa thử:** Chưa chạy **Roblox Studio / MCP** (Solo, Dual giữ `G` mất ghế, Boss/Crush, Mobile/Gamepad thật, đo FPS trung bình & frametime p95 trên `i5-12450H / Intel UHD`).
8. **Bằng chứng:** `reports/GEMINI_QA040.md`, `reports/tests.txt`, `build/TitanSync.rbxlx`, `art/export/mesh_audit_qa040.json`, `art/preview_qa040/{before_dock07_orig,after_launch_f18,after_step_f50,after_hero_f72}.png`, `art/preview_qa040/dock07_qa040_3s.mp4`.
9. **Việc cần Codex duyệt:** (a) Rà diff tích hợp `579ba2d..6092361` trên `src/client/` (server chỉ nhận `14bfdd3` của Claude); (b) Chạy Roblox Studio MCP QA & đo FPS p95 trên `build/TitanSync.rbxlx`; (c) Duyệt ảnh/video/mesh Blender trước khi quyết định nhập mesh ở bước sau và hợp nhất chính thức vào `ai/codex`.

---

## 1. Chi tiết đối chiếu cho Codex

### A. Tệp mã nguồn thay đổi so với `579ba2d` (chỉ nằm trong phạm vi cho phép)
- **Server (từ merge nguyên bản Claude `14bfdd3`, Gemini không sửa thêm):** `src/server/Battle.luau`, `tests/harbor040.luau`, `reports/CLAUDE_040.md`.
- **Client (từ merge Gemini `11e446e` + tinh chỉnh QA `6092361`):**
  - `src/client/Play.client.luau`: giữ camera Dock 07, bảo vệ tên lửa `lateral.Magnitude > 0.001` & bỏ góc `Finish` lệch từ `ea6d8cf`; thêm `safeDt`, `lodCache` (`AnimMath.lodTierHysteresis` + `table.clear` khi về sảnh), xóa `repeatAction` khi mở menu/signals/replay; hòa mềm `FirstBreak`/`Finish`, giảm roll buồng lái `±0.008 rad` & FOV `76`.
  - `src/client/Cinematic.luau`: giữ nguyên bản `ea6d8cf` (bảo vệ Emergency/Vote/Wind/Dive/Loss, Intro 2.8s).
  - `src/client/Port.luau`: `ColorCorrectionEffect` (tắt ở Lite), 4 đèn khẩn cấp sàn `blackout`, đổi màu mép ngập `X=±70`, màu vòng `tele`/`inner` cho `unblockable`/`Crush`, nâng nhẹ `Brightness 2.0→2.25` & `EnvironmentDiffuseScale 0.48→0.56` khắc phục thiếu sáng 1–9s.
  - `src/client/AnimMath.luau` & `src/client/Rig.luau`: song đao Striker (`bladeEchoCurve` 0.14s, hủy khi đỡ), chuỗi 3 đòn, khựng `m.reel`, cạn pin `<10`, `lodTierHysteresis` ±12 studs, **sửa hông xoay trước vai ở Pha 2**, Boss Leviathan gầm chuyển pha (tự reset khi Replay), `Crush` 2 tay + lõi `exposed`/`struck`, Razorback `skidUntil`, nhảy né `hopUntil`, đèn `unblockable`.
  - `src/client/Effects.luau`: bể hạt ưu tiên 2 tầng (`prio 1` không đè `prio 2`), VFX & phụ đề Perfect Dodge, Boss Roar, Crush, Razorback skid, sự kiện đoàn xe.
  - `src/client/Hud.luau`, `HudLocale.luau`, `HudTutorial.luau`, `HudModals.luau`: Poise bar, Bastion missiles (`m.load`), chuỗi 3 (`m.chain`), khựng (`m.reel`), đủ 7 trạng thái `s.convoy.state` khớp `Locale.convoyResult`, `High Contrast` cục bộ bảo toàn độ mờ gốc, tách `vote` (`y=286`) khỏi `emergency` (`y=488`), phòng tập `s.drill`, đánh đổi chuyên môn Hangar.
- **Kiểm thử:** `tests/hud_ui.luau`, `tests/anim_fx.luau`, `tests/client_systems.luau`, `tests/perf_stress30.luau`.

### B. Kết quả kiểm định mô hình Blender 5.3 (`art/export/mesh_audit_qa040.json`)
- **Phiên bản:** Blender `5.3.1` | Script tái tạo hoàn toàn tự động: `tools/dock07_qa040.py` (không đụng `art/Dock07.blend` & `tools/dock07.py` gốc).
- **Cấu trúc tách khớp:** `23` đối tượng mesh gắn vào Armature `TS_MK1_Rig` (gồm `Pelvis`, `Spine`, `Torso`, `ReactorCore`, `Head`, `Shoulder/UpperArm/Forearm/Hand L/R`, `Thigh/Shin/Foot L/R`, và 4 cụm piston thủy lực `AnklePiston/ShoulderPiston L/R` co giãn bằng `STRETCH_TO`).
- **Kiểm định kỹ thuật:**
  - Tổng tam giác Mech: **`14.840` tris** (dưới ngưỡng 25.000 tris Roblox Studio); Nhà chứa Dock 07: `5.244` tris.
  - `scale_failures = 0` (toàn bộ 23/23 part có scale `(1, 1, 1)`).
  - `pivot_failures = 0` (`pivot_err_m = 0.0` trùng chính xác tâm khớp xương).
  - `normal_failures = 0` (`signed_volume > 0` trên 100% part, không mặt ngược).
- **Chuyển động 3 giây (`dock07_qa040_3s.mp4`, 90f @ 30fps):** Mở thấp đủ sáng rõ bàn chân & 4 càng nhả khóa → chuyển tải trọng sang chân trụ trái (0 trượt) → xoay hông trước vai → đạp bước chân phải có giảm chấn tiếp đất & piston co giãn → vào thế khiên/pháo vững vàng.

### C. Checklist Nghiệm thu Roblox Studio dành cho Codex
1. **Tích hợp & hồi quy hệ thống:** Mở `../TITAN_QA040/build/TitanSync.rbxlx` trong bản Studio QA riêng; xác nhận 28 script khớp nguồn, `persist` và `TradeSwitch` vẫn đang tắt.
2. **Solo & Dual QA:** Chạy Solo, Dual 2 client, giữ & nhả `G` mất một ghế (Left & Right) → xác nhận bàn giao Solo, hồi chiêu Reactor, và `Cinematic` tự hủy tức thì khi có `Emergency` / `Vote` / `Wind` / `Dive`.
3. **Gameplay & HUD Alpha 0.4.0:** Thử Hunt + Pháo Ray với giáp vỡ 1 phần & bấm lần 2; thử 7 trạng thái `s.convoy.state`, `vote` vs `emergency`, nút `High Contrast` bật/tắt, phòng tập `s.drill`, `Skip` cinematic, `Rejoin`, `Replay` sau trận Boss Leviathan (xác nhận không kẹt hoạt ảnh gầm), và chế độ `Lite`.
4. **Cảm giác điều khiển & Thiết bị:** Kiểm tra camera mở Dock 07, buồng lái (`V`), ánh sáng sàn Cảng Đêm (1–9s & blackout), Mobile Emulator (`800×360` / `844×390`, đổi tay trái/phải) và Gamepad focus.
5. **Đo hiệu năng thực tế:** Ghi nhận FPS trung bình & frametime p95 ở `Lite` và `Cinema` trên `Intel Core i5-12450H / Intel UHD Graphics` (ghi rõ độ phân giải, số máy, Đợt 1/3/5).
