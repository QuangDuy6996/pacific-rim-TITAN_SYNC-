# CHECKPOINT WORLD050 — THƯỢNG HẢI · NEW YORK · VỊNH HẠ LONG

- **Mốc và commit gần nhất:** M5 hoàn tất (gồm M0 `6f6a643`, M1 `7b9e4d0`, và các commit tinh chỉnh M2 Thượng Hải / M3 Hạ Long / M4 New York / M5 Bộ Blender, Walkthrough & Bàn giao trên nhánh `feature/world050`, worktree `TITAN_WORLD050`).
- **Map đang mở được, đường dẫn file và vị trí spawn:**
  - **Mở trước (hợp nhất 3 map, phím `F1`/`F2`/`F3`/`F4`):** `build/TitanSync_World050_QA.rbxlx` — spawn `(0, 0, 47)`.
  - **Map 1 Thượng Hải:** `build/QA_Shanghai.rbxlx` — spawn `(0, 0, 47)`, Hangar `(0, 0.2, 148)`, Boss `(0, 0, -111)`.
  - **Map 2 New York:** `build/QA_NewYork.rbxlx` — spawn `(0, 0, 47)`, giao lộ hở sườn `(0, 0, 82)`, Boss `(0, 0, -111)`.
  - **Map 3 Vịnh Hạ Long:** `build/QA_HaLong.rbxlx` — spawn `(0, 0, 47)`, khe đảo `(0, 0, -42)`, dấu sóng Leviathan `(0, 0.4, -88)`.
- **Phần vừa làm và cách đã kiểm chứng (M2–M5):**
  - M2 Thượng Hải: tinh chỉnh cổng Hangar `Z=132`, cửa công nhân `1.45u`, thang/cầu bảo trì, cân tỷ lệ trọn 4 siêu tháp Lục Gia Chủy & sàn bê tông/mặt sông Hoàng Phố; kiểm định bằng mắt thật 3 cặp ảnh Trước/Sau, chiều âm u, blackout, góc sau vai và video `walkthrough_shanghai.mp4`.
  - M3 Hạ Long: dựng 3 họ đảo karst đa diện gãy nghiêng có chân khoét lõm, đưa Hòn Trống Mái ra `(50, 0, -142)` lộ rõ qua khe đảo cạnh dấu sóng Leviathan; kiểm định mắt thật Cinema, Lite và góc ngang mặt nước.
  - M4 New York: thêm nền bờ đất Financial District (hết lơ lửng), cân trọn đỉnh One WTC, kiểm định góc sau vai, giao lộ hở sườn, Cầu Brooklyn bờ Đông và qua toàn bộ 3 bài thử hình học bắt buộc (`luau tests/world050.luau`).
  - M5: dựng thư viện nguồn `World050_ModularKit.blend`, PASS vòng tròn xuất–nhập `.glb`/`.fbx` (`384 tris`, `scale=[1,1,1]`, `pivot_z=0`), PASS chốt cuối `tools/build.py` (34 scripts, 24 suites, `perf_leak` 10 vòng `0 runtime Instance.new`) và xuất đầy đủ `START_HERE_WORLD050.md`, `WORLD050_CLAUDE_MARKERS.md`, `WORLD050_CODEX_HANDOFF.md`.
- **Lỗi hoặc công cụ đang chặn:** Không có Roblox MCP trong phiên này nên kiểm thử trực tiếp trong Roblox Studio & đo FPS p95 PC/Mobile Emulator được ghi rõ trong `reports/WORLD050_CODEX_HANDOFF.md` để Codex nghiệm thu.
- **Việc cụ thể đầu tiên của phiên kế tiếp:** Mở `build/TitanSync_World050_QA.rbxlx` trong Roblox Studio bấm Play kiểm tra trực quan 3 map (`F1..F4`), đo FPS/p95 Lite vs Cinema và xác nhận tích hợp Marker với nhánh mech của Claude.
