# CLAUDE 090 • Kinh tế, tiến trình, lưu dữ liệu (D0 đến D4)

Tất cả là [MÔ PHỎNG] với cơ sở dữ liệu giả. Không chạm DataStore thật, không đổi mức thưởng.

## P0 • Kết quả sai (R1) và mất thưởng
- Ba bộ thử D1 của DeepSeek (`a5cb9b3`) đã chuyển sang `tests/economy/`. Không nới assert nào.
- **19/19 ca R1 bị từ chối**, hồ sơ không đổi. Bộ thử hiện có thêm 3 ca biên và 1 ca hợp lệ vẫn trả đúng, tổng 23. Bản vá kiểm đầu vào đã có sẵn trong nhánh này trước khi tôi nhận việc. Tôi chỉ chứng minh nó đúng.
- **Lỗi thật đã sửa (R2):** kho lưu im lặng quá 4 lần thử thì phần thưởng mất luôn. Nay thưởng được nhớ và trả đúng một lần khi hồ sơ mở lại hoặc khi người chơi rời đi, kể cả khi lần ghi đầu thật ra đã thành công. Nếu máy chủ tắt trước lúc đó thì vẫn mất.

## D2 • Mô phỏng 11.664 trận
108 hạt giống cho mỗi ô (chế độ × bậc × bot). Mỗi trận chạy mã chiến đấu thật và `Inventory.apply` thật. Trong đó 10.368 trận dùng luật hiện tại, 1.296 trận là Survival 600 giây để so sánh. Chạy lại cùng hạt giống ra cùng dấu vết.

**Giả định, không phải số thật:** nghỉ 60 giây giữa hai trận; bot thay cho người; chơi Solo; hư hại do nhiệt và bụi không tính vào báo giá.

| Chế độ | Thắng | Giây, trung vị / p95 | CR/giờ | CR/giờ từng trận, trung vị / p95 |
|---|---|---|---|---|
| Cảng Đêm | 87% | 662 / 1185 | 658 | 873 / 1112 |
| Elimination | 88% | 373 / 660 | 1114 | 1450 / 1831 |
| Defense | 88% | 673 / 1196 | 716 | 943 / 1236 |
| Rescue | 88% | 666 / 1170 | 664 | 877 / 1162 |
| Escort | 88% | 661 / 1178 | 689 | 907 / 1221 |
| **Survival 330 s** | **100%** | 330 / 330 | **1537** | 1569 / 1569 |
| Hunt | 89% | 692 / 1200 | 673 | 878 / 1174 |
| Containment | 87% | 661 / 1166 | 737 | 980 / 1246 |
| *Survival 600 s, so sánh* | 99,9% | 600 / 600 | 979 | 982 / 1091 |

| Bot | Thắng | CR/giờ | XP/giờ (đề xuất) | Báo giá sửa/giờ |
|---|---|---|---|---|
| Mới | 58% | 386 | 919 | 934 |
| Thường | 100% | 824 | 1151 | 698 |
| Giỏi | 100% | 1093 | 1294 | 288 |
| Tối ưu | 100% | 1100 | 1297 | 256 |

**Ba điều đáng xử lý. Tôi chưa đổi gì:**
1. **Survival trả gấp 2,3 lần Cảng Đêm** và không bot nào thua, kể cả bot mới ở bậc 3, trong khi cùng bot đó chỉ thắng 2 đến 5% ở bảy chế độ kia. Kéo lên 600 giây thì còn 1,5 lần, và chỉ thua 1 trong 1.296 trận.
2. **Bậc khó trả ít hơn bậc dễ:** 854, 787 rồi 718 CR/giờ. Người chơi không có lý do kinh tế để chọn bậc 3.
3. **Đừng bật phí sửa theo báo giá này.** Người mới sẽ tốn 934 CR/giờ trong khi chỉ kiếm 386.

Bảng đầy đủ: `economy090_tables.md`, từng ô: `economy090.csv`.

## D3 • `src/server/Progress.luau`
Mô-đun thuần, **chưa nối vào máy chủ thật**. Mọi con số là đề xuất.

| Hàm | Việc |
|---|---|
| `G.apply(p, event)` | Trả `true, lời` khi đã áp dụng, `false, lý do` khi từ chối và hồ sơ không đổi |
| `event.kind = "Progress"` | XP, thành tựu, nhiệm vụ tuần, vật liệu từ một kết quả đã xác nhận |
| `"Make"`, `"Study"`, `"Cancel"` | Chế tạo; bắt đầu nghiên cứu; hủy và hoàn đúng số đã trả, chỉ trước trận đầu tiên |
| `G.level(xp)` | Cấp, XP trong cấp, XP cần thêm. Cấp cao nhất là 50 |
| `G.weekOf(at)` | Tuần bắt đầu **thứ Hai 00:00 UTC** |
| `G.quote(snapshot)` | Báo giá sửa, `due` luôn bằng 0 |

- Dữ liệu nằm trong nhánh `p.progress`, có `version`. Hồ sơ cũ tự có nhánh rỗng. Nhánh hỏng hoặc mới hơn thì giữ nguyên và từ chối ghi.
- Khi nối: gọi `I.apply` và `G.apply` trong **cùng một** `P.change` sau khi `match.status` đã chốt, để thưởng và XP cùng vào hoặc cùng không.
- Không mục nào tăng sức mạnh trong trận.
- `tests/economy/progress.luau`, 9 nhóm đạt: ranh giới tuần, trả một lần, biên cấp, thiếu đúng 1 vật liệu, hủy giao dịch, 20.000 yêu cầu hỏng, rollback, mất lease, hồ sơ cũ.

## Lỗi và giới hạn còn lại
- Phế liệu tuần trong `Inventory` vẫn đổi tuần vào **thứ Năm** 00:00 UTC, khác với `Progress`. Cần chọn một mốc trước khi nối.
- Chưa mô phỏng tổ đội và Dual trong kinh tế.
- Chưa thử với DataStore thật.

## Cách chạy
```powershell
python -X utf8 tools/economy090.py 108 5
```
Lệnh trên mất khoảng 40 phút khi máy còn chạy việc khác. Các bộ thử `tests/economy/*` đã nằm trong `tools/build.py`.
