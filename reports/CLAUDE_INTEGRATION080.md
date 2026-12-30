# Alpha 0.8.0 RC1 • Báo cáo tích hợp

**Bản chơi:** `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_CLAUDE_INTEGRATION080\build\TitanSync_Play080_RC1.rbxlx`
99,8 MB, SHA-256 `7fc6ef0021508eab4139ce4f05cb24c0001e7183975dbc23670c4cd5b45ec718`, dựng từ `6a90506`. Tệp chứa model Pacific Rim nên nằm ngoài Git và chỉ dùng để thử trên máy này.

**Cách chơi:** mở tệp trong Studio, bấm Play. Ở sảnh bấm nút BẢN ĐỒ để đổi Thượng Hải → Hạ Long → New York, rồi Enter. Nút TRƯỚC TRẬN chọn đoạn xuất kích đầy đủ hoặc ngắn. Nút BỎ QUA dừng đoạn phim bất kỳ lúc nào.

## Nội dung gộp
| Nguồn | SHA |
|---|---|
| Combat (Claude, Codex sửa) | `fca8ee2` |
| Thế giới (Gemini, Codex sửa) | `a236d38` |
| Gộp, build trọn đạt | `f84ae1a` |
| Chọn bản đồ, mặt nước, Thượng Hải mới, nhịp đòn | `bb08191` |
| Sửa bài thử trụ neo, bản thử Dual | `ed6af9d`, `6a90506` |

## Đã kiểm
| Việc | Loại | Kết quả |
|---|---|---|
| Build trọn trong bản sao | Mô phỏng | Dừng ở một lỗi: `pylon060` đi vào ngôi nhà mới của Thượng Hải. Đã chuyển bài thử ra mặt nước, rồi chạy lại 18 bài Luau trong `src` cùng hai bài thế giới, đều đạt. Chưa chạy lại trọn build một lượt liền mạch sau khi sửa |
| 24 trận dài (8 nhiệm vụ × 3 bản đồ) | Mô phỏng | 24/24 |
| Chơi ba bản đồ, đấm, ghim, phá giáp | Studio Play | Đạt, không thiếu mesh |
| Xuất kích trọn đoạn, Bỏ qua ở giây 2, 9, 20 | Studio Play | Đạt |
| Dual: ghế trái mất kết nối khi giữ G | Studio, máy chủ và hai client | Đạt: ghế phải thành Solo, lõi Critical → Lock → Normal, nhiệt 40 |
| Dual: ghế phải mất kết nối khi giữ G | Studio, máy chủ và hai client | Đạt, cùng kết quả |
| Mất tay trái → thắng → chẩn đoán → thay tay → sảnh | Studio Play | Đạt. Dùng lệnh thử để gây mất tay và kết thúc trận |
| 10 lần đấu lại, xen kẽ thắng và thua | Studio Play | Đạt: luôn 4837 vật thể, 1168 phần giao diện, vào lại trận sau 4,5–4,9 s |

Dual chạy trên `build/DualQA050.rbxlx`, dùng cùng mã nhưng thân máy là khối, vì hai client cùng nạp model sẽ vượt bộ nhớ máy thử.

## Tốc độ khung hình đo thật
Studio Play, i5-12450H, 16 GB RAM, cửa sổ khoảng 859×496, 12 giây đứng trong trận, không quay phim. Studio giới hạn 60 FPS.

| Bản đồ | Chế độ | p50 | p95 | p99 |
|---|---|---|---|---|
| Thượng Hải | Lite | 16,7 ms | 19,4 ms | 25,0 ms |
| Thượng Hải | Cinema | 16,6 ms | 19,0 ms | 21,8 ms |
| Hạ Long | Lite | 16,6 ms | 18,9 ms | 22,6 ms |
| Hạ Long | Cinema | 16,4 ms | 18,8 ms | 31,5 ms |
| New York | Lite | 16,6 ms | 18,7 ms | 20,4 ms |
| New York | Cinema | 16,7 ms | 18,4 ms | 19,2 ms |

Hangar chỉ đạt 43–50 FPS. Chưa đo trên điện thoại, chưa đo lúc đòn dồn dập, chưa đo ở toàn màn hình. Client dùng 2,6–3,7 GB trong Studio, quá cao cho máy yếu.

## Module thật sự chạy
117 trong 205 module được Host hoặc Play gọi tới. Của thế giới 070/080 có `CityOcclusion070`, `ShanghaiModularCatalog080`, `HaLongWaterCalibration080`, `HaLongLivingBay080`, `HaLongOcean080`. Những module 080 khác nằm trong tệp nhưng chưa ai gọi: thời tiết, sơ tán, giao thông, quân đội, phá hủy Gen-2, Tokyo, San Francisco và Hong Kong. Đừng tính chúng là tính năng của RC1.

**Dự phòng:** thiếu mesh thì máy và Kaiju thành khối như bản trước. `WorldCombatAdapter080` không nối vì nó giữ sổ riêng, nối vào thì mỗi cú va bị tính hai lần.

## Hình và phim
`assets_local/play080/` (ngoài Git): `halong_a`, `halong_b`, `shanghai_a`, `newyork_a`, `launch_a/b/c` và ảnh `loop_1..4`.

## Còn lỗi hoặc chưa làm
- Sau khi Bỏ qua, máy đen vài giây vì lưới sáng tính lại sau cú nhảy camera.
- Kaiju trượt khoảng 10 studs khi đứng dậy sau cú quật.
- Khuôn mặt phi công đôi khi không nạp được khi chọn Hạ Long, do hết chỗ EditableMesh.
- PENDING: phim 20–30 giây có cú ném xuống nước, mất kết nối giữa lúc vật nhau hoặc giữa phim trong Studio, mạng trễ thật.

## Dựng lại
```
rojo build -o build/TitanSync.rbxlx
lune run tests/check          (EXPORT_SCENE=1)
lune run tools/stage
```
Phần nạp model cục bộ dùng `tools/` trong nhánh này và thư mục `assets_local`, theo mục RC1 trong PROGRESS.md.
