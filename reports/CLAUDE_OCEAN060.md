# TITAN SYNC 0.6.0 • Nước quanh robot và Kaiju

Nhánh `qa/claude-master060`. Mã: `src/client/BodyWater.luau`, `WaterFx.luau`. Bài thử: `lune run tests/water060`.
Phạm vi: chỉ nước sát thân. Mặt biển, sóng lớn, thời tiết và tàu thuộc Gemini.

## Cách làm
`BodyWater` chỉ nhìn dáng thân: phần nào xuyên mặt nước (bàn chân, tay, đuôi, ngực) thì nước đáp theo đúng tốc độ của phần đó.
- Đi: nước dồn trước ống chân, vệt chữ V và bọt phía sau.
- Ngã, bị quật: cột nước theo diện tích và tốc độ chạm, vòng sóng lan, bọt tan dần.
- Ngoi lên: nước chảy từ vai xuống ngực, hông, chân; trên khô trước, bàn tay nhỏ giọt sau cùng.
- Mọi khối và hạt được tạo một lần rồi dùng lại.

## Báo sang thế giới
`WaterEntry` và `WaterExit` qua `CombatWorld` (xem `COMBAT_WORLD_CONTRACT060.md`), kèm vị trí, vận tốc và lực. Bộ biển của Gemini có thể thêm sóng lớn từ đó.

## Sửa trong tệp thuộc phạm vi Gemini
`src/client/WorldHaLong.luau`: nâng các vòng báo nguy hiểm khoảng 0,6 stud (2,35 lên 2,95; 2,52 lên 3,12; 2,13 lên 2,8; 2,1 lên 2,7) vì sóng cắt ngang vòng làm người chơi không thấy vùng đòn. Khi gộp với bản Hạ Long mới của Gemini, cần giữ vòng báo cao hơn đỉnh sóng.

## Đã kiểm
| Việc | Kết quả | Loại |
|---|---|---|
| `water060` | Đạt | Mô phỏng |
| Đi, đánh, ngã, kết liễu `Ocean` ở Hạ Long | Đã xem, phim 14 và 15 | Studio Play, lệnh QA |
| Nhiệm vụ 03 và 07 chọn từ hangar, không dùng F3 | Ra đúng bản đồ Hạ Long | Studio Play |
| FPS ở Hạ Long, Cinema, một máy khách | 60 khi đứng, 57 khi ngã xuống biển | Đo trong Studio, i5-12450H |

## Chưa làm
Chưa chạy cùng biển 0.6.0 hay `TITAN_HALONG_OCEAN` của Gemini. Chưa thử trên điện thoại.
