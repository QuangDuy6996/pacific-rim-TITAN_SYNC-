# CHECKPOINT WORLD050 — THƯỢNG HẢI · NEW YORK · VỊNH HẠ LONG

- **Mốc và commit gần nhất:** M1 (đang hoàn tất commit) — nền M0 `6f6a643`, gốc Codex `225e0fd` trên nhánh `feature/world050` (`TITAN_WORLD050`).
- **Map đang mở được, đường dẫn file và vị trí spawn:**
  - Hợp nhất 3 map (F1 Thượng Hải / F2 New York / F3 Hạ Long / F4 đổi sáng Thượng Hải): `build/TitanSync_World050_QA.rbxlx` (spawn `(0, 0, 47)`).
  - Map 1 Thượng Hải: `build/QA_Shanghai.rbxlx` (spawn `(0, 0, 47)`, Hangar `(0, 0.2, 154)`, Boss `(0, 0, -111)`).
  - Map 2 New York: `build/QA_NewYork.rbxlx` (spawn `(0, 0, 47)`, giao lộ hở sườn `(0, 0, 82)`, Boss `(0, 0, -111)`).
  - Map 3 Vịnh Hạ Long: `build/QA_HaLong.rbxlx` (spawn `(0, 0, 47)`, khe đảo `(0, 0, -42)`, dấu sóng Boss `(0, 0.4, -88)`).
- **Phần vừa làm và cách đã kiểm chứng (M1):**
  - Xây dựng bộ module môi trường độc lập (`WorldMeta`, `WorldKit`, `WorldShanghai`, `WorldNewYork`, `WorldHaLong`, `WorldSwitch`) và nối sạch qua `Port.luau` + phím QA `F1..F4` trong `Play.client.luau`.
  - PASS `luau-analyze src/client/WorldMeta.luau`, PASS `luau tests/world050.luau` (27 markers, 3 bài thử hình học NY, 3 tín hiệu đoàn xe Thượng Hải, tầm nhìn sóng Leviathan Hạ Long).
  - PASS trọn bộ `tools/build.py` (34 scripts, 24 bộ test Luau, `tests/check`, `tools/stage`, `tests/perf_leak` 10 vòng `0 runtime Instance.new`).
  - PASS `lune run tools/export_world050_qa`: 4 place `.rbxlx` mở được, 5 vòng rematch `0 leak`, `0 shadowLights`, `Shanghai=483 / NewYork=457 / HaLong=292` Part hiển thị.
- **Lỗi hoặc công cụ đang chặn:** Không có Roblox MCP trong phiên này nên kiểm thử trực tiếp trong Roblox Studio & đo FPS p95 thật được để chờ phiên Studio; sẽ kiểm chứng hình ảnh toàn diện bằng render Blender 5.3 từ chính CSV hình học Roblox ở M2–M4.
- **Việc cụ thể đầu tiên của mốc kế tiếp (M2):** Render 3 cặp ảnh AFTER Thượng Hải trùng góc camera khóa với BEFORE + ảnh chiều âm u, blackout và góc sau vai không HUD, mở từng ảnh kiểm định thị giác và sửa trực tiếp mọi điểm chưa đạt.
