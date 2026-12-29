# TITAN SYNC — WORLD050: ĐÁNH GIÁ THỊ GIÁC TRUNG THỰC & VÒNG SỬA LỖI HÌNH ẢNH

> **Phân biệt rõ nguồn ảnh:** Toàn bộ ảnh `SH_01..10`, `NY_01..06`, `HL_01..06` và video `Shanghai_LivingDestruction.mp4` là **`[BLENDER RENDER — CYCLES CPU AgX]`**. Tấm `Shanghai_Living_RobloxFallback.png` (bên phải của `Shanghai_Living_Blender_vs_Roblox.png`) là **`[ROBLOX NATIVE FALLBACK]`** tái dựng trực tiếp từ bảng 515 Part của `build/QA_Shanghai_LivingDestruction.rbxlx`. **CHƯA chụp ảnh Roblox Studio Live Playtest.**

---

## 1. Bảng Đánh Giá Trung Thực 3 Thành Phố Mật Độ Cao (Thang 10)

| Bản đồ | Mật độ biểu kiến đã dựng | `[BLENDER RENDER]` | `[ROBLOX FALLBACK]` | Nhận xét cốt lõi từ ảnh kiểm chứng trực tiếp |
|---|---|---:|---:|---|
| **Thượng Hải** (`Shanghai_DenseCity.blend`) | **718 tòa** (20 Hero + 223 trung tầng + 475 chân trời & 4 Landmark) + **108 xe** + cầu vượt 2 tầng | **8.6 / 10** | 6.1 / 10 | Đạt ấn tượng mạnh nhất: mặt đường nhựa ướt phản chiếu đèn hậu đỏ & neon cực thật (`SH_02`, `SH_06`), quy mô robot vs xe buýt/taxi thuyết phục, 5 trạng thái phá hủy (`SH_07`) + tòa khoét thủng lộ cột thép/sàn bê tông (`SH_08`) + đống đổ nát dưới cầu vượt (`SH_09`) đạt chuẩn điện ảnh. |
| **New York** (`NewYork_DenseCity.blend`) | **593 tòa** (gạch + kính + One WTC + cầu Brooklyn) + **58 xe** (taxi vàng/MTA/FDNY/NYPD) | **8.1 / 10** | 5.9 / 10 | Nhận diện Manhattan ngay lập tức nhờ hẻm phố sâu, nhà gạch đỏ có cầu thang thoát hiểm sắt zic-zac, bồn nước gỗ trên mái (`NY_01`, `NY_04`), và phản ứng phá hủy gạch khác hẳn cao ốc kính. Đã sửa lỗi cột hơi nước đa giác cứng ở vòng đánh bóng (`NY_02`, `NY_05`). |
| **Vịnh Hạ Long** (`HaLong_DenseBay.blend`) | **111 đảo karst hữu cơ** + **192 công trình Bãi Cháy** + **22 nhà bè Cửa Vạn** + **56 tàu thuyền** | **7.9 / 10** | 5.8 / 10 | Giữ trọn bản sắc Việt Nam (tuyệt đối không biến thành Manhattan): chân đảo đá vôi khoét sóng, vách có sọc địa tầng, sương bình minh 3 lớp tách hình các đảo xa (`HL_01`, `HL_03`), làng chài nổi đèn ấm & vệt sóng tàu chữ V cạnh chân TS01. Đã làm mềm độ trong suốt bọt nước (`HL_02`). |

---

## 2. Các Điểm Giả Đã Tự Phát Hiện & Sửa Ngay Trong Phiên (Quy Trình Giai Đoạn 12)

1. **`SH_05_RushHourTraffic` (Vòng 1):** Camera ở `(-28, -55, 24)` bị lọt vào trong thân cao ốc bên Tây → **Đã sửa** ra giữa đại lộ `(3, -64, 24)`, thấy trọn giao lộ, vạch zebra, vết nứt bàn chân, dòng xe và cầu vượt.
2. **`SH_07_Destruction_5States` (Vòng 1):** Khung hình hơi hẹp làm `STATE 0` và `STATE 4` sát mép → **Đã lùi camera** về `(0, -425, 42)`, nhìn trọn cả 5 trạng thái `0 → 4` phản chiếu xuống nền đường ướt.
3. **`NY_02` & `NY_05` (Vòng 1):** Cột hơi nước nắp cống dùng `icosphere` không trong suốt nhìn như khối đa giác trắng cứng → **Đã sửa** sang vật liệu hơi nước mờ mịn `Alpha = 0.14` + `smooth = True`.
4. **`HL_02` (Vòng 1):** Bọt nước bắn quanh cổ chân robot hơi đặc cứng → **Đã hạ `Alpha = 0.42`** và giảm phát sáng để hòa tự nhiên hơn với mặt nước xanh ngọc.
5. **Điểm còn cần nâng thêm ở phiên sau:** (a) Các mặt mái ngang ở nhóm trung cảnh Thượng Hải (`SH_01`) vẫn dùng chung UV tường ở một số khối phụ — có thể áp dụng `roof_mat_idx` như bản New York; (b) Cần upload 5 mesh `ShanghaiTower_State0..4` (`1.7k–2.8k tris`) + 27 map PBR lên Roblox Asset Manager để kéo chất lượng trực tiếp trong Roblox từ `6.1/10` lên `≥ 8.2/10`.
