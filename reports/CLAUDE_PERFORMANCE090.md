# CLAUDE 090 • Hiệu năng

Nhãn: **[STUDIO]** đã xem trong Roblox Studio Play. **[MÔ PHỎNG]** chỉ chạy bằng Lune hoặc Luau. **[CHƯA]** chưa kiểm.

Máy: i5-12450H, 16 GB. Đo 12 giây trong trận, 45 giây sau khi vào, robot Gipsy và Leatherback thật. [STUDIO]

| Bản đồ | Chế độ | p50 | p95 | p99 |
|---|---|---|---|---|
| Thượng Hải | Lite | 16,7 ms | 18,4 | 19,3 |
| Thượng Hải | Cinema | 16,8 | 19,6 | 23,5 |
| Hạ Long | Lite | 16,6 | 18,7 | 25,6 |
| Hạ Long | Cinema | 16,9 | 24,9 | 34,3 |
| New York | Lite | 16,6 | 18,7 | 19,9 |
| New York | Cinema | 16,7 | 18,6 | 19,6 |

p50 khoảng 60 FPS ở mọi ô. Đây là Studio trên một máy, chưa phải điện thoại hay máy yếu.

## Lỗi "mesh budget reached at 0, 8998" mà Codex báo
**Nguyên nhân:** trên máy khách, `EditableMesh` và `EditableImage` dùng **chung** một ngân sách. Tôi đo trong trận: chỗ trống còn lại vừa đủ 3 ảnh 1024 **hoặc** 1 lưới rỗng, không được cả hai. Robot có ba, bốn lớp da chiếm hết bằng ảnh, nên lưới Kaiju không còn chỗ. Không có rò rỉ.

**Đã sửa:** robot từ ba lớp da trở lên giữ ảnh màu 1024, còn ảnh nổi, kim loại và nhám dùng bản nhỏ. Lớp da phủ dưới 20% số tam giác của máy cũng dùng bản nhỏ (chỉ STRIKER có, lớp 0 và 3). Nếu vẫn hết chỗ thì thử lại trong 40 giây, và trận sau thử lại từ đầu.

| | Lượt đổi robot | Lượt có Kaiju thật |
|---|---|---|
| Trước khi sửa, STRIKER, BASTION, MERIDIAN | 3 | 0 |
| Sau khi sửa, STRIKER, BASTION, MERIDIAN, HALO, ANCHOR | 5 | 5 |

STRIKER và BASTION đã gặp đủ ba loại Kaiju, tải được ngay lần đầu. Lượt 5/5 được lặp lại trên `6f8e921`.

**Gemini và Codex cần biết:** mỗi lưới hoặc ảnh môi trường dựng bằng Editable đều lấy từ cùng ngân sách này.

## Bộ nhớ
Tổng bộ nhớ dao động 1,6 đến 3,9 GB trong Studio. Heap Lua khoảng 1,1 đến 1,2 GB, chủ yếu do dữ liệu model nằm trong place. Bản phát hành dùng Asset ID sẽ không mang phần này.
