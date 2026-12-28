# CODEX REVIEW 040 — Bàn giao Nghiệm thu Tích hợp & Visual Target Update (Alpha 0.4.0)

## Tóm tắt nhanh cho Codex (≤ 12 dòng)
1. **Worktree / Nhánh QA:** `../TITAN_QA040` | nhánh `qa/gemini040` (base `579ba2d`, không đụng `TITAN_GEMINI`/`TITAN_CODEX`/`TITAN_CLAUDE`).
2. **Chuỗi commit mã & art:** `c515797` (merge Claude `14bfdd3`) → `36b0a4a` (merge Gemini `11e446e`) → `6092361` (camera/ánh sáng/sửa hông xoay trước vai) → `5618cc3` (Dock07 3s MP4) → `23a0549` (`WaterFx`, `CameraRig` 5 chế độ + Buồng lái 3D, đèn pha/dáng đi, mưa 3 lớp & quy mô 3 tầng, Cinematic 7-shot) → `d8fefd0` (Hero Mech `TS-01` & Hangar Dock 07 Blender 5.3 + 10 PBR mats + 5 texture PNG + 4 actions + 10 renders); báo cáo & build tách commit riêng phía sau.
3. **Xung đột đã xử lý thủ công (5 tệp, không ours/theirs):** `Play.client.luau` (giữ camera Dock 07 + guard tên lửa `ea6d8cf` + `safeDt`/`lodCache`/xóa `repeatAction`), `Hud.luau`, `HudLocale.luau` (`convoyResult`), `tests/hud_ui.luau`, `PROGRESS.md`.
4. **Lỗi phát hiện & đã sửa:** `AnimMath.strikeCurveInto` vặn vai trước hông ở Pha 2 → sửa chuẩn động học + TDD; sửa 3 lỗi thẩm mỹ Hero Mech qua xem ảnh trực tiếp (tách decal tiling, lật UV lưng đọc xuôi `TS-07`, đảo đúng chiều hình nón đèn pha + hạt nước bắn).
5. **Test trượt:** **0** — `tools/build.py` (`11 KLOC → 390 KB`, `30/30` script khớp nguồn, `edit view 830 parts`, `harbor040` Hunt/convoy/vote/Rail, `rewards040`, `hud_ui`, `anim_fx` + `gaitSample`, `client_systems` + 5-mode `CameraRig` + 7-shot `Cinematic`, `check` 2 lượt, `perf_leak` 10 lượt) và `lune run tests/perf_stress30` (30 lượt / 3.600f, `0 runtime Instance.new`, `WaterFx.waterDepthAt`, `parts=863/940`, `conn=121`) đều PASS.
6. **Blender 5.3 (xuất cục bộ, chưa upload Roblox):** `art/HeroMech_TS01.blend` + `art/Hangar_Dock07_QA040.blend` (28 khớp tách riêng, `15.044` tris, `0` lỗi scale/pivot/normals, không xuyên khớp), 5 PBR PNG (`art/textures/`), xuất `art/export/TitanSync_HeroMech_Gameplay.{glb,fbx}`, đủ bộ ảnh so sánh trước/sau/nhiều góc/đa môi trường (`art/renders_hero040/`) + video 3s (`art/preview_qa040/dock07_qa040_3s.mp4`).
7. **Phần chưa thử:** Chưa chạy **Roblox Studio / MCP** (Solo, Dual giữ `G` mất ghế, Boss/Crush, WaterFx/Đèn pha/Buồng lái 3D thực tế, Mobile/Gamepad thật, đo FPS trung bình & frametime p95 trên `i5-12450H / Intel UHD`).
8. **Báo cáo chuyên đề đầy đủ:** `reports/GEMINI_VIDEO_REFERENCE040.md`, `reports/GEMINI_HERO_MECH040.md`, `reports/GEMINI_WATER040.md`, `reports/GEMINI_CAMERA040.md`, `reports/GEMINI_CINEMATIC040.md`, `reports/GEMINI_QA040.md`.
9. **Việc cần Codex duyệt:** (a) Rà diff `579ba2d..23a0549` trên `src/client/` (server chỉ nhận nguyên bản `14bfdd3` của Claude); (b) Nghiệm thu Roblox Studio MCP & đo FPS p95 trên `build/TitanSync.rbxlx` (`30` scripts); (c) Duyệt Hero Mech Blender + bộ ảnh/video trước khi quyết định lộ trình nhập MeshPart và hợp nhất chính thức vào `ai/codex`.

---

## 1. Hệ thống mới bổ sung trong Visual Target Update (`23a0549` & `d8fefd0`)

| Hạng mục | Tệp triển khai | Bằng chứng & Báo cáo |
| :--- | :--- | :--- |
| **Phân tích 3 Video Tham khảo** | Đọc trực tiếp 3 video `.mp4` từ Downloads | `reports/GEMINI_VIDEO_REFERENCE040.md` |
| **Hero Mech TS-01 & Hangar Dock 07 (Blender 5.3)** | `tools/gen_mech_textures.py`, `tools/build_hero_mech_040.py`, `art/HeroMech_TS01.blend`, `art/Hangar_Dock07_QA040.blend`, `art/textures/*.png`, `art/export/TitanSync_HeroMech_Gameplay.{glb,fbx}` | `reports/GEMINI_HERO_MECH040.md`, `art/export/hero_mech_audit_040.json`, 11 ảnh `art/renders_hero040/*.png`, video `art/preview_qa040/dock07_qa040_3s.mp4` |
| **Hệ thống Mặt nước, Đèn pha, Mưa 3 lớp & Quy mô 3 tầng** | `src/client/WaterFx.luau` (mới), `src/client/Rig.luau`, `src/client/Port.luau`, `src/client/Play.client.luau` | `reports/GEMINI_WATER040.md`, `tests/perf_stress30.luau` (`waterDepthAt` + 0 leak 30 lượt) |
| **Giant Mech Locomotion & Combat Impact** | `src/client/AnimMath.luau` (`gaitSample`, sửa `hipLead` trước `torsoTwist`), `src/client/Rig.luau` (`decelSpring`, `guardSpread`, vung tay ngược chân) | `tests/anim_fx.luau` PASS |
| **Camera 5 Chế độ + Buồng lái 3D** | `src/client/CameraRig.luau` (mới), `src/client/Play.client.luau` | `reports/GEMINI_CAMERA040.md`, `tests/client_systems.luau` PASS |
| **Cinematic 7-Shot Dock 07** | `src/client/Cinematic.luau` (`shotAt`/`shotCount`), `src/client/Play.client.luau` | `reports/GEMINI_CINEMATIC040.md`, `tests/client_systems.luau` PASS |

---

## 2. Checklist Nghiệm thu Roblox Studio dành cho Codex
1. **Build & Bảo toàn Server:** Mở `../TITAN_QA040/build/TitanSync.rbxlx` trong Studio QA riêng; xác nhận `30` scripts khớp nguồn, `persist` và `TradeSwitch` vẫn tắt, server chỉ mang bản sửa Hunt `14bfdd3` của Claude.
2. **Solo / Dual / Emergency / Hunt / Convoy:** Thử Solo, Dual 2 client giữ/nhả `G` mất từng ghế, Hunt bắn Pháo Ray khi vỡ giáp 1 phần & bấm lần 2, 7 trạng thái `s.convoy.state`, `vote` vs `emergency`, `High Contrast`, `s.drill`, `Rejoin`, `Replay` sau trận Boss Leviathan (xác nhận không kẹt hoạt ảnh gầm).
3. **Nước, Đèn pha & Mưa 3 lớp (`WaterFx` + `Rig` + `Port`):**
   - Đi trên trục giữa khô (`|x| < 68`) → xác nhận **0 nước bắn**.
   - Bước/chạy/Dash sang mép ngập khi `s.flood` hoặc nhánh `Rail` (`|x| >= 68`) và khi Boss trồi lên → kiểm tra vòng sóng, tia nước bắn, wake chữ V.
   - Kiểm tra độ rõ chùm đèn pha ngực/vai + đèn hàng hải đỏ/xanh lá + đèn lưng trong mưa đêm 3 lớp & khi chuyển `Lite` (tắt mưa/chùm đèn pha/buồng lái 3D).
4. **Camera 5 chế độ (`V`) & Cinematic 7-shot:** Xoay vòng `Standard → Heavy → Wide → Combat → Cockpit`, kiểm tra khung kính & 6 đèn trạng thái Buồng lái 3D không che mục tiêu và không nghiêng chóng mặt (`|roll| <= 0.008 rad`), xác nhận `Intro` tự hủy ngay nếu có `Wind`/`Dive`/`voting`/`emergency`.
5. **Đo FPS & Frametime p95 thực tế:** Ghi nhận FPS trung bình & p95 ở `Lite` và `Cinema` trên `Intel Core i5-12450H / Intel UHD Graphics` + Mobile Emulator (`800×360` / `844×390`) trước khi đánh giá đạt mục tiêu 60/30 FPS.
