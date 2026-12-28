# TITAN SYNC V4.0 — ALPHA 0.4.0 ROBLOX STUDIO QA CHECKLIST (CHO CODEX)

Tài liệu này liệt kê các điểm cần nghiệm thu trực quan và đo hiệu năng thực tế trên **Roblox Studio** (PC Intel Core i5-12450H / Intel UHD Graphics, Mobile Device Emulator và Gamepad) sau khi tích hợp nhánh `ai/gemini` (`0339e41`).

---

## 1. HUD Chiến đấu, Đoàn xe Alpha 0.4.0, Trợ năng & Không chồng lấn

- [ ] **Thanh Poise Boss (`ui.poiseGauge`):** Hiện mảnh ngay dưới thanh HP Boss khi đánh quái/Boss có `poiseMax > 0`, chuyển màu nổi bật khi Poise ≥ 75%, không che dòng `mission` hay `objective`.
- [ ] **Chỉ thị trạng thái phụ (`ui.combatExtra`):**
  - [ ] Chọn **Bastion** → đỡ đòn nặng thấy chấm tên lửa `●●● (3/3)` cập nhật đúng `m.load`.
  - [ ] Đánh chuỗi 3 đòn liên tiếp → thấy báo `CHUỖI ×2` → `ĐÒN KẾT ×3` (`m.chain`).
  - [ ] Khi bị trúng đòn khựng (`m.reel > t`) → hiện `KHỰNG!` màu đỏ.
- [ ] **7 trạng thái Đoàn xe (`s.convoy.state`):**
  - [ ] Ở Đợt 1 Cảng Đêm, kiểm tra `Come` / `Threat` bật banner cảnh báo, đổi màu mũi tên radar chỉ thẳng vào đoàn xe và ưu tiên hộp Hướng dẫn 90s theo đúng ghế (`Solo`/`Left`/`Right`).
  - [ ] Đẩy quái khỏi đoàn xe (`Saved`), dồn vào trụ neo (`Pin`), hoặc để đoàn xe trúng đòn (`Hit`): kiểm tra pop-up phản hồi tức thì, phụ đề và dòng tổng kết cuối trận dùng `Locale.convoyResult` khớp bản Codex `46eb40f` (không lặp thông báo).
- [ ] **Chế độ Tương phản cao (`High Contrast`):** Mở `PHÍM / TRỢ NĂNG` → bật `TƯƠNG PHẢN: CAO` → toàn bộ panel HUD đậm nền, viền dày rõ nét; tắt lại → khôi phục đúng độ trong suốt gốc của `report`/`emergency`/`vote` (không bị mờ hơn ban đầu).
- [ ] **Bỏ phiếu Đợt 3 (`vote`) & Khẩn cấp (`emergency`):** Kiểm tra `vote` nằm gọn vùng trên (`y=286..460`), không bao giờ đè lên khung `emergency` (`y=488..644`), và tự ẩn khi mở `Menu`/`Settings`.
- [ ] **Phòng tập (`mode == 9`):** Thua một trận rồi vào Phòng tập → kiểm tra `trainUi` hiện tên đòn đang tập từ `s.drill.attack` và bộ đếm `s.clean/3`.
- [ ] **Hangar:** Chuyển 4 chuyên môn (`Assault`, `Vanguard`, `Tactical`, `Support`) → kiểm tra dòng mô tả hiện đủ đánh đổi (`+20% công / +15% sát thương nhận`, v.v.) và không bị cắt chữ ở cả VI và EN.

## 2. Đa độ phân giải, Mobile & Gamepad

- [ ] Kiểm tra trong **Device Emulator** tại các cỡ nhỏ nhất (`844×390`, `800×360`, `667×375`) và phổ biến (`1920×1080`, `1366×768`, `1280×720`, Tablet, Ultrawide):
  - [ ] Không có panel chồng lấn, chữ tiếng Việt đủ dấu và không cắt đuôi.
  - [ ] Chuyển **Mobile Tay phải / Tay trái** (`Hand`): kiểm tra `readout`, `tutBox`, `stick`, 4 nút `main[1..4]` và `emergency` cách nhau thoáng, không kẹt giữ nút khi mất focus hoặc đóng menu.
- [ ] Kiểm tra **Gamepad:** điều hướng menu không kẹt focus, bỏ phiếu Đợt 3 tự focus vào `vPump`, nhãn nút hiển thị đúng nút thật (`LT`/`RB`/`LB`/`X`/`Y`/`B`/`D-Pad`).
- [ ] Đổi ngôn ngữ **VI ↔ EN** ngay trong trận: toàn bộ HUD, Hangar, Codex, Settings, Tutorial cập nhật tức thì không cần vào lại trận.

## 3. Hoạt ảnh Robot, Boss & Replay

- [ ] **Striker song đao:** Đánh cận chiến thấy tay nghịch chém nối nhịp thứ 2 (trễ ~`0.14s`); bấm Đỡ (`Q`) ngay sau cú đầu thấy nhát chém 2 bị hủy gọn.
- [ ] **Chuỗi 3 đòn & Khựng & Cạn pin:** Đòn thứ 3 vung mạnh và vặn thân sâu hơn; khi dính `reel` thân ngả lùi, tay mở; khi `energy < 10` đèn năng lượng mech mờ xuống rõ rệt.
- [ ] **Chân thích ứng địa hình (Raycast `LOD 0`):** Đi trên mặt sàn cảng và mép gờ thấy bàn chân trụ chắc không trượt bất thường, không lật ngược đầu gối.
- [ ] **Quái vật & Boss Leviathan:**
  - [ ] Razorback húc hụt (`skidUntil`) thấy nghiêng thân trượt đà + bụi khói dưới chân.
  - [ ] Quái né nhảy (`hopUntil`) thấy vòng cung nhảy nhẹ rõ ràng.
  - [ ] Leviathan chuyển pha 2 / pha 3 thấy hoạt ảnh gầm 1.4s + sóng xung kích hồng + phụ đề.
  - [ ] Đòn `Crush`: Boss giơ 2 tay trước, vòng báo đổi sang cyan khi `exposed` và xanh ngọc khi `struck`.
  - [ ] **Kiểm tra Replay sau khi đánh Boss:** Vào xem Highlight Replay ngay sau trận Leviathan pha 2–3 → xác nhận hoạt ảnh gầm (`roarUntil`) **KHÔNG bị kẹt** suốt đoạn tua lại!

## 4. VFX Ưu tiên, Môi trường Cảng Đêm & Hiệu năng Thực tế

- [ ] **Priority Pool VFX:** Tạo nhiều bụi/bước chân đồng thời với Parry / Perfect Dodge / Phá giáp → tia lửa chiến đấu vẫn xuất hiện sắc nét, không bị bụi trang trí chiếm mất slot.
- [ ] **Mất điện (`blackout`) & Ngập nước (`flood`/`Rail`):**
  - [ ] Khi mất điện: 4 dải đèn khẩn cấp màu hổ phách dọc trục giữa (`X=±24, Z=±56`) sáng lên rõ ràng, giữ lối đi dễ đọc.
  - [ ] Khi ngập hoặc chọn Pháo Ray: dải cảnh báo ở `X=±70` chuyển sang màu cyan rõ mép vùng chậm.
- [ ] **Đo FPS thực tế trên phần cứng (bắt buộc trước khi công bố đạt mục tiêu FPS):**
  - [ ] Bật chế độ **Lite** và **Cinema** trên PC `i5-12450H / Intel UHD Graphics` (1080p & 720p) và giả lập Mobile: ghi nhận FPS trung bình và p95 tại Đợt 1, Đợt 3, Đợt 5 (Boss + tên lửa + mưa) bằng đồng hồ FPS HUD / Studio MicroProfiler.
  - [ ] Chạy thử kịch bản **Dual + mất kết nối + giữ/nhả G** để xác nhận không có hồi quy với bản QA 0.3.0/0.4.0 của Codex.
