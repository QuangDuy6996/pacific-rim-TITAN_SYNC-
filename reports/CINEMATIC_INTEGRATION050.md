# Các cảnh phim trong game (Alpha 0.5.0)

| Cảnh | Mô-đun | Dài | Bỏ qua | Nhãn |
|---|---|---|---|---|
| Trước trận, bốn mức | `HangarLive`, `CockpitSet`, `DropScene`, `Deployment`, `DropAir` | 0 đến 39 s | BỎ QUA | ROBLOX PLAY |
| Chiến thắng | `Finale` | 8,8 s | BỎ QUA hoặc Enter | ROBLOX PLAY |
| Thắng nhưng hư nặng (dưới 38% máu) | `Finale` | 9,4 s | như trên | ROBLOX PLAY |
| Mất tín hiệu | `Finale` | 8,8 s | như trên | ROBLOX PLAY |
| Rút lui khẩn cấp (thua khi máy còn đứng) | `Finale` | 7,6 s | như trên | ROBLOX PLAY |

- Bảng báo cáo chờ cảnh kết xong. Ai tắt phim hoặc bật giảm hiệu ứng thì thấy báo cáo ngay.
- Kết quả trận đã được máy chủ quyết định trước khi cảnh kết bắt đầu. Cảnh không gửi gì lên máy chủ.
- Client không có model hiển thị được sẽ tự bỏ qua phim sau 3 giây, thay vì để người chơi nhìn "0s" trong 40 giây như trước.
- Khung chat của Roblox ẩn trong lúc chiếu và trở lại sau đó.
- CLI: `tests/finale050` chạy 30 vòng × 4 cảnh, không còn vật thể nào sót lại.

- Thả trực thăng đã xem ở cả ba bản đồ; tái đấu có phim ngắn khoảng 8 giây.
- Cảnh thắng giữ trọn robot trong khung, có kiểm thử cho ba cỡ máy.

Chưa có: cảnh đội hình nhiều robot, cảnh vật nhau dưới nước, biến thể thả từ tàu biển và thang nâng.
