# CLAUDE 090 • Chuyển động

Nhãn: **[STUDIO]** đã xem trong Roblox Studio Play. **[MÔ PHỎNG]** chỉ chạy bằng Lune hoặc Luau. **[CHƯA]** chưa kiểm.

## Số động tác thật
Đếm bằng cách so toàn bộ khung khóa, bỏ tên. Không có bản nào trùng bản nào.

| Thư viện | Số động tác | Khác nhau |
|---|---|---|
| `MechMoves` (đòn, thủ, di chuyển của robot) | 67 | 67 |
| `ReactMoves` (trúng đòn, ngã, đứng dậy) | 70 | 70 |
| `KaijuMoves` | 17 | 17 |
| `ThrowMoves` | 8 | 8 |
| `ClinchMoves` (ghì, khóa, kết liễu) | 25 | 25 |
| **Tổng** | **187** | **187** |

Đi, chạy, xoay và đặt chân do `HeavyLocomotion` và `CreatureLocomotion` tính theo thời gian thực, không nằm trong số này.

## Đã đổi ở 0.9.0
- Bước cạnh quái và lúc bắt đầu kéo dài 0,91 đến 1,15 giây. Chân bị thương bước 1,3 đến 1,8 giây. Cần điều khiển vẫn đáp sau 0,32 giây. [MÔ PHỎNG: `heavy070`, `inertia070`]
- Robot đi bộ rồi mới chạy, và chỉ chạy khi có khoảng trống. [STUDIO]
- Quái bị quật nằm và đứng dậy đúng chỗ máy chủ tính: lệch 2,2 studs, trước đó khoảng 11. Tốc độ quay tối đa 4,5 rad/giây, trước đó 39. [STUDIO, `rise090`]
- Robot bị quật khi đang lướt không còn bay xuyên tường. [MÔ PHỎNG]

## Còn lại
- Sau cú quật, thân Leatherback lún rồi bật lên một nhịp, khoảng 0,5 giây sau khi đứng dậy.
- HALO và ANCHOR dùng chung bộ đòn với Gipsy và Hunter.
