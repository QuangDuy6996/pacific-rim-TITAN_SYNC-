**Mở file này trước để xem kết quả tốt nhất:** `build/TitanSync_World050_QA.rbxlx` (bản QA hợp nhất cả 3 chiến trường, mở sẵn cảnh Thượng Hải Dock 07 và cho phép chuyển nóng cả 3 bản đồ khi bấm Play).

---

# TITAN SYNC — WORLD050 | THƯỢNG HẢI · NEW YORK · VỊNH HẠ LONG

**Worktree:** `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD050`  
**Nhánh Git:** `feature/world050` (gốc từ bản tích hợp Codex `225e0fd`)  
**Trạng thái kiểm chứng:** Tất cả 3 chiến trường đã dựng hoàn chỉnh, kiểm thử CLI / hình học / rematch / `tools/build.py` đều **PASS**, và đã kiểm định hình ảnh qua render Blender 5.3 từ chính hình học Roblox thật. Chưa chạy trực tiếp trong Roblox Studio / Mobile Emulator do phiên làm việc không kết nối Roblox MCP (danh sách kiểm thử Studio nằm trong `reports/WORLD050_CODEX_HANDOFF.md`).

---

## 1. Danh sách Place QA mở trực tiếp trong Roblox Studio

| Bản đồ | File `.rbxlx` | Trạng thái thực tế | Spawn chiến đấu |
| :--- | :--- | :--- | :--- |
| **Hợp nhất 3 Map (Khuyên mở)** | `build/TitanSync_World050_QA.rbxlx` | Mở sẵn Thượng Hải + phím nóng chuyển nóng cả 3 map khi Play | `(0, 0, 47)` |
| **Map 1 — Thượng Hải (Dock 07)** | `build/QA_Shanghai.rbxlx` | Hoàn thiện nhất: Hangar cửa trượt, cửa công nhân 1.45u, cầu bảo trì, 4 siêu tháp Lục Gia Chủy, sông Hoàng Phố, `overcast_day` / `night_rain` / `blackout` | `(0, 0, 47)` |
| **Map 2 — New York (Lower Manhattan)** | `build/QA_NewYork.rbxlx` | Hoàn thiện: One WTC trọn đỉnh, Cầu Brooklyn đúng bờ Đông, giao lộ hở sườn, lối Subway, xe buýt/taxi vàng, qua 3 bài thử không gian | `(0, 0, 47)` |
| **Map 3 — Vịnh Hạ Long (Việt Nam)** | `build/QA_HaLong.rbxlx` | Hoàn thiện: 3 họ đảo karst chân khoét lõm, Hòn Trống Mái, vệt sóng Leviathan qua khe đảo, bến nổi & phao ranh giới `|X|=70`, rõ trên cả Lite & Cinema | `(0, 0, 47)` |

---

## 2. Cách bấm Play và chuyển Map / Ánh sáng nhanh

1. Mở `build/TitanSync_World050_QA.rbxlx` (hoặc bất kỳ file `build/QA_*.rbxlx` nào) bằng **Roblox Studio**.
2. Trước khi bấm Play, `Workspace.TS_EditOnly` hiển thị đúng hình học & ánh sáng của bản đồ đó và `Workspace.QA_WorldMarkers` chứa toàn bộ tọa độ Marker bàn giao cho Claude.
3. Nhấn **Play (F5)** trong Studio, nhấn **Enter** ở Hangar để vào chế độ chiến đấu Solo:
   - **`F1`**: Chuyển ngay sang **Thượng Hải — Dock 07 Sông Hoàng Phố**.
   - **`F2`**: Chuyển ngay sang **New York — Lower Manhattan**.
   - **`F3`**: Chuyển ngay sang **Vịnh Hạ Long — Leviathan giữa các đảo đá vôi**.
   - **`F4`**: Chuyển qua lại giữa **Đêm sau mưa (`night_rain`)** và **Chiều âm u (`overcast_day`)** tại Thượng Hải.
   - **`L`**: Bật/tắt chế độ **Lite / Cinema**.

---

## 3. Nơi đứng để nhìn thấy cảnh tiêu biểu (tọa độ Roblox `X, Y, Z`)

- **Thượng Hải:**
  - *Ngưỡng cửa Hangar nhìn qua vai robot sang Lục Gia Chủy:* đứng tại `(0, 16, 152)` nhìn về `(0, 16, -60)` — thấy cửa công nhân & thang/cầu bảo trì sát cổng `Z=132`, đoàn xe `Z=90`, mặt sông Hoàng Phố phản chiếu và đúng thứ tự Trái → Phải: Đông Phương Minh Châu → Kim Mậu → SWFC (lỗ mở chai) → Shanghai Tower.
  - *Điểm đoàn xe (kiểm tra 3 tín hiệu cùng lúc):* `(-28, 22, 122)` nhìn về `(26, 12, 62)`.
  - *Đấu trường Boss mở:* `(-94, 34, 24)` nhìn về `(18, 20, -120)`.
- **New York:**
  - *Đại lộ Lower Manhattan hướng One WTC:* `(14, 22, 114)` nhìn về `(-12, 34, -220)`.
  - *Giao lộ hở sườn (quan sát sườn Đông/Tây & vòng quay đoàn xe):* `(-38, 24, 116)` nhìn về `(38, 20, 42)`.
  - *Góc rẽ 90° thấy lối Subway & Cầu Brooklyn bờ Đông:* `(-42, 22, 14)` nhìn về `(56, 22, -32)`.
- **Vịnh Hạ Long:**
  - *Qua khe đảo thấy dấu sóng Leviathan & Hòn Trống Mái:* `(14, 22, 104)` nhìn về `(8, 18, -140)` (hoặc sát điểm lộ sóng `(14, 18, 52)` nhìn `(10, 14, -120)`).
  - *Góc ngang mặt nước kiểm tra chân đá khoét lõm & phao biên `|X|=70`:* `(-48, 8, 22)` nhìn `(24, 16, -125)`.

---

## 4. Ảnh đối chiếu, Walkthrough & Tài liệu kèm theo

- **Video Walkthrough Thượng Hải (Hangar → Đoàn xe → Đấu trường Boss, render Blender 5.3 từ hình học Roblox thật):** `art/world050/walkthrough_shanghai.mp4`
- **3 cặp ảnh Trước / Sau Thượng Hải (cùng camera khóa, render Blender 5.3 từ CSV Roblox):**
  - Trước (Dock 07 gốc `225e0fd`): `art/world050/before/before_shanghai_cam1_hangar.png`, `cam2_convoy.png`, `cam3_boss.png`
  - Sau (Thượng Hải mới): `art/world050/after/after_shanghai_cam1_hangar.png`, `cam2_convoy.png`, `cam3_boss.png`
  - Thêm chiều âm u & blackout: `art/world050/after/day_shanghai_cam1_hangar.png`, `blackout_shanghai_cam1_hangar.png`
- **Ảnh sau vai không HUD cho từng địa điểm (render Blender 5.3 từ CSV Roblox):**
  - Thượng Hải: `art/world050/after/after_shanghai_shoulder.png`
  - New York: `art/world050/newyork/newyork_shoulder.png` (+ `newyork_intersection.png`, `newyork_turn90_test.png`, `newyork_waterfront.png`)
  - Vịnh Hạ Long: `art/world050/halong/halong_shoulder.png` (+ `halong_wave_reveal.png`, `halong_waterlevel.png`, `lite_halong_shoulder.png`)
- **Thư viện Blender nguồn & gói export cục bộ:** `art/world050/World050_ModularKit.blend`, `art/world050/modular_kit_overview.png`, `art/world050/export/*.glb`, `art/world050/export/module_audit.json`
- **Bảng Marker cho Claude:** `reports/WORLD050_CLAUDE_MARKERS.md`
- **Báo cáo bàn giao Codex & kiểm kê hiệu năng:** `reports/WORLD050_CODEX_HANDOFF.md`
- **Tham chiếu địa danh & phân tích 3 video:** `reports/WORLD050_REFERENCES.md`
