# TITAN SYNC Alpha 0.4.0 — Kịch bản Cinematic Xuất kích 7-Shot Dock 07 (`qa/gemini040`)

- **Cảm hứng & nguyên tắc thiết kế:** Phát triển mở rộng từ bản `Dock 07` của Codex (`ea6d8cf` + `579ba2d`) kết hợp bài học từ Video 3 (khắc phục hoàn toàn lỗi tối mù 1–9s, cắt cảnh đột ngột 9.7–12.3s và nghiêng buồng lái mạnh 13–17s).
- **Mã nguồn chính:** `src/client/Cinematic.luau`, `src/client/Play.client.luau`, và cảnh dựng 3D `art/Hangar_Dock07_QA040.blend` (`tools/build_hero_mech_040.py`).

---

## 1. Cấu trúc 7 Shot chuẩn (`Cinematic.shotAt(u)`)

| Shot | Tên mã | Tỷ trọng (`u`) | Nội dung & Hình ảnh |
| :---: | :--- | :---: | :--- |
| 1 | `DarkHangar` | `0.00 – 0.14` | Nhà chứa Bến 07 đủ sáng rõ chân & sàn ướt, hơi nước xả quanh giàn khóa cơ khí |
| 2 | `ReactorIgnition` | `0.14 – 0.29` | Lõi phản ứng bọc kính khởi động, năng lượng lan qua đường dẫn, cánh tản nhiệt lưng sáng |
| 3 | `PilotSync` | `0.29 – 0.43` | Buồng lái & bảng điều khiển 3D kích hoạt, phản ánh trạng thái Solo/Dual thực |
| 4 | `Release` | `0.43 – 0.58` | 4 càng nhả khóa vai & khóa chân mở thủy lực, robot chuyển trọng tâm chịu tải |
| 5 | `Awakening` | `0.58 – 0.72` | Camera thấp ngước lên tôn tầm vóc, đầu nhỏ ngẩng lên, siết nắm đấm 5 ngón, bật đèn pha |
| 6 | `FirstStep` | `0.72 – 0.86` | Bước chân đầu rời bệ phóng (hông xoay trước vai, chân trụ khóa 0 trượt, nén giảm chấn) |
| 7 | `Deployment` | `0.86 – 1.00` | Cửa nhà chứa mở ra Cảng Đêm mưa gió, camera chuyển mượt về phía sau vai & kích hoạt HUD |

---

## 2. Phân tách Bản rút gọn Gameplay vs Bản đầy đủ & Quy tắc An toàn

- **Bản rút gọn gameplay (`2.8s` mặc định khi vào trận):** Vì server hiện bước vào `status == "Play"` ngay mà chưa có pha chờ 10s riêng, client **KHÔNG kéo dài thời gian Intro**; toàn bộ 7 nhịp tiêu đề & đường chạy camera thấp → vai được nén gọn trong `2.8s` mượt mà để tuyệt đối không làm người chơi chịu sát thương oan.
- **Bản đầy đủ (`8–12s`, đề xuất 9.6s):** Đã sẵn sàng ánh xạ qua `Cinematic.shotAt(u)` (và có bản diễn hoạt 3D 7-shot/launch trong `art/Hangar_Dock07_QA040.blend` + `art/preview_qa040/dock07_qa040_3s.mp4`) để bật ngay khi server bổ sung pha chuẩn bị trước trận ở phiên bản sau.
- **Quy tắc an toàn tuyệt đối (đã khóa unit test trong `tests/client_systems.luau`):**
  - Tự động **hủy tức thì** (`return "None", 0`) và không kích lại Intro khi có bất kỳ dấu hiệu nguy hiểm/khẩn cấp nào: `e.state == "Wind" | "Dive"`, `s.voting > s.t`, `m.window > s.t` (Emergency Reactor), `s.status == "Loss"`, hoặc `watch == true` (Replay).
  - Luôn có nút **Bỏ qua (`CinSkip`)** và tắt hoàn toàn trên chế độ `Lite` / `Reduce FX`.
  - Các cảnh ngắn trong trận (`FirstBreak`, `Finish`) hòa vào/ra mềm theo `sin(cinU * pi)` từ góc vai chuẩn, tránh chuyển cỡ cảnh gắt.
