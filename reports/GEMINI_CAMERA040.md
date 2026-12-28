# TITAN SYNC Alpha 0.4.0 — Hệ thống Camera 5 Chế độ & Buồng lái 3D (`qa/gemini040`)

- **Cảm hứng & rút kinh nghiệm từ Video 1, 2, 3:** Tôn chiều cao robot khổng lồ, thấy rõ mặt nước/công trình quy mô, bám mục tiêu mượt mà và khắc phục triệt để lỗi nghiêng buồng lái quá mạnh (>30°) trong Video 3.
- **Mã nguồn chính:** `src/client/CameraRig.luau` (mới), `src/client/Play.client.luau` (`23a0549`).

---

## 1. 5 Chế độ Camera Gameplay (Chuyển vòng bằng phím `V` / nút `Cockpit`)

| Chế độ | Mục tiêu trải nghiệm | Thông số cốt lõi |
| :--- | :--- | :--- |
| **`Standard`** | Third Person chuẩn sau vai, cân bằng đọc robot và mục tiêu | Lùi `29`, cao `24`, lệch phải `16..39`, FOV `61` |
| **`Heavy`** | Góc thấp nhấn mạnh tầm vóc khổng lồ, phản ứng nhẹ theo bước chân | Lùi `31`, cao `11.5`, nhìn ngước `+3.2`, nhún bước `-0.52` (tắt khi `Reduce Motion`), FOV `58` |
| **`Wide`** | Toàn thân robot, mặt nước, vệt wake & mốc công trình thành phố | Lùi `45`, lệch phải `28..48`, cao `22`, FOV `64` |
| **`Combat`** | Tự co giãn khoảng cách theo cự ly tới Boss/quái, không xoay gắt | Lùi `26..38`, nhìn trung điểm hướng mục tiêu, giữ hướng điều khiển ổn định, FOV `62` |
| **`Cockpit`** | Bên trong buồng lái + khung kính & bảng điều khiển 3D theo dữ liệu thật | FOV `76`, **khóa chặt góc nghiêng `roll ∈ [-0.008, +0.008]` rad (~0.46°)** chống chóng mặt, bám nhẹ mục tiêu |

- **Tương thích điều khiển & Trợ năng:**
  - Dùng lại đúng ánh xạ phím `Cockpit` (`V`, có thể đổi phím trong `Keybinds`) — không xung đột bất kỳ phím chiến đấu nào; đồng bộ `state.cockpit = (state.camMode == "Cockpit")` để không phá vỡ hành vi cũ.
  - Khi bật `Reduce Motion` / `Lite` / tắt rung hoặc đang `Replay`: tắt hoàn toàn bob bước chân, rung Trauma, nghiêng roll và biến đổi FOV động.

## 2. Khung Buồng lái 3D (`CameraRig.makeCockpitOverlay`)

- Tạo **1 lần duy nhất** (`10` Part gọn: 2 trụ kính vát góc ngoài rìa không che giữa màn hình, táp-lô, viền kính và **6 đèn trạng thái thời gian thực**), di chuyển bằng 1 `BulkMoveTo` duy nhất, tự ẩn xuống `Y = -160` khi ở góc nhìn ngoài hoặc chế độ `Lite`.
- 6 đèn trạng thái đồng bộ trực tiếp từ dữ liệu server thật (không tạo chỉ số giả):
  1. **Pin (`m.energy`):** Cyan → Cam (`<35`) → Đỏ (`<20`)
  2. **Nhiệt (`m.heat` / `Hot` / `Lock`):** Cyan → Cam (`>=50`) → Đỏ (`>=80`)
  3. **Sync (`m.sync`):** Tối → Cyan (`>=70`) → Xanh ngọc (`100` sẵn Overdrive)
  4. **Lò phản ứng (`m.mode` / `m.od`):** Xanh ngọc → Cyan (`Overdrive`) → Cam (`Critical`) → Đỏ (`Lock`)
  5. **Bộ phận (`min(arm, leg, chest)`):** Xanh ngọc → Cam (`<60`) → Đỏ (`<30`)
  6. **Phi công (`d.dual` / `d.other`):** Xanh ngọc (Dual đồng bộ) / Cam (Tiếp quản Solo) / Cyan (Solo)

## 3. Kiểm thử & Việc cần Codex kiểm tra trên Studio
- **Unit test thuần Luau (`tests/client_systems.luau`):** PASS kiểm chứng đủ 5 chế độ, chuyển vòng sạch, `Heavy` thấp hơn `Standard`, `Wide` xa hơn `Standard`, `Cockpit` khóa `|roll| <= 0.008 rad`, và `noMotion` khóa `roll == 0` + FOV cố định.
- **Cần kiểm tra Studio:** Trải nghiệm xoay vòng 5 chế độ bằng phím `V` khi di chuyển và đánh Boss, tầm nhìn khung kính 3D ở các tỷ lệ 16:9 / Ultrawide / Mobile (đảm bảo khung kính không che mục tiêu hay dấu báo đòn).
