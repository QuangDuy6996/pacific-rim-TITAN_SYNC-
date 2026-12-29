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
