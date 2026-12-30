# Phần Claude (TITAN_MASTER060)

# Phiên tiếp theo • Alpha 0.6.0

Thư mục `TITAN_MASTER060`, nhánh `qa/claude-master060`. Xem `PROGRESS.md` mục 0.6.0, rồi `reports/CLAUDE_MASTER060.md`.

## Mở để chơi
`node tools/play_place060.mjs` tạo `build/TitanSync_Play060.rbxlx` (cần `assets_local/`). Mở bằng Studio, bấm Play. Phím L đổi Lite và Cinema, V đổi máy ảnh, F1–F4 đổi bản đồ khi thử.

## Việc còn lại, theo thứ tự
1. **Dual hai máy khách thật**: `tools/dual_studio050.py` hoặc Studio Test với hai người. Xem giữ G, rời trận, `DualPilot`, cùng bỏ qua phim.
2. **Trận tự nhiên**: chơi trọn vài trận không dùng lệnh QA, ghi lại tần suất ngã, ghì, mất tay có gây khó chịu không. Số chỉnh nằm ở `C.tune.body` và `C.tune.ai`.
3. **Cảnh sửa**: đã xem cả bốn robot. Còn góc máy của Atlas lúc ráp tay bị một cột khoang che, và đo FPS cảnh sửa khi máy rảnh.
4. **Thả máy 12–15 giây** như `AI_SHARED/NEXT_STEPS.md` mục 3: hiện vẫn là cảnh 0.5.0, chưa nâng trong đợt này.
5. **Mẫu hư hại riêng trong Blender** cho từng mức; vá mức chi tiết thấp của Otachi (cánh) và Gipsy (bàn chân).
6. **Gộp thế giới 0.6.0 của Gemini** rồi gọi `CombatWorld.attach`.
7. **Điện thoại**: chưa thử.

## Đừng làm lại
60 phản ứng, ngã trên đất thật, mất tay, ghì hai chiều, hangar, công nhân, phi công, buồng lái, nước quanh thân, sửa theo hư hại, 1.296 trận thử, 17 phim.

---

# Phần Gemini (TITAN_WORLD060)

# TITAN SYNC — NEXT SESSION HANDOFF (WORLD 0.6.0)

- **Worktree:** `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD060`
- **Nhánh:** `feature/gemini-world060`
- **Trạng thái hoàn thiện:** Toàn bộ kiến trúc phần mềm 0.6.0 (7 module Luau), 2 place Roblox XML QA, kiểm thử tự động `30/30 PASS`, tích hợp AssetLab060 lên 4 bản đồ Blender + Pass 2 tinh chỉnh hình ảnh, 16 video minh họa phá hủy G24 và 11 báo cáo đã hoàn tất.

---

## Việc Chưa Làm Do Phạm Vi Cách Ly / Đợi Nghiệm Thu

1. **Nghiệm thu trực tiếp trong Roblox Studio Play Mode (Codex / Chủ dự án):**
   - Mở [`build/TitanSync_World060_QA.rbxlx`](file:///C:/Users/QUANG%20DUY/Documents/TITAN_SYNC/TITAN_WORLD060/build/TitanSync_World060_QA.rbxlx) kiểm tra 4 khu vực Shanghai, New York, Ha Long, Container Port.
   - Mở [`build/TitanSync_DestructionLab060.rbxlx`](file:///C:/Users/QUANG%20DUY/Documents/TITAN_SYNC/TITAN_WORLD060/build/TitanSync_DestructionLab060.rbxlx) nhấn nút `>> FIRE TEST IMPACT <<`, đổi thời tiết, đổi Robot Class, kiểm tra Slow-Motion và bảng Telemetry sống; đo FPS thực tế trên Intel UHD Graphics.
2. **Upload Mesh `.glb` & Texture PBR từ `TITAN_ASSETLAB060/exports/` lên Roblox Cloud:**
   - Theo quy tắc an toàn, Gemini không tự upload tài sản lên Roblox Cloud. Khi chủ dự án cho phép upload hàng loạt, có thể thay các `Part` đại diện trong `World060` bằng `MeshPart` + `SurfaceAppearance` thật từ `TITAN_ASSETLAB060/exports/glb/` và `exports/textures/`.
3. **Nối sự kiện Combat thật của Claude:**
   - Khi Codex hợp nhất nhánh `feature/gemini-world060` với nhánh Mech/Kaiju của Claude, nối 19 sự kiện trong [`WORLD_COMBAT_CONTRACT060.md`](file:///C:/Users/QUANG%20DUY/Documents/TITAN_SYNC/TITAN_WORLD060/reports/WORLD_COMBAT_CONTRACT060.md) vào `WorldCombatAdapter060:dispatchEvent(payload)`.
4. **Hiệu chỉnh thêm mô hình nội thất 3D phá hủy chi tiết (`Pre-fractured LOD`):**
   - Có thể mở rộng thêm biến thể mảnh sập mặt dựng riêng cho từng công trình biểu tượng (Tháp Thượng Hải, One WTC, Đảo đá vôi Hạ Long) ở mốc Alpha 0.6.5 sau khi Studio xác nhận ngân sách draw-call thực tế.
