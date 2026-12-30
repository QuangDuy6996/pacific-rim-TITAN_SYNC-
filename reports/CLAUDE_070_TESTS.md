# Alpha 0.7.0 • Kiểm thử và ảnh minh chứng (phần 18, 19)

"Mô phỏng" là chạy mã game thật bằng Lune, không có Roblox. "Studio" là đã nhìn thấy trong Play. Không dòng nào dưới đây được tính là đạt trong Studio nếu chỉ chạy mô phỏng.

## Bản chạy đầy đủ

`python -X utf8 tools/build.py` trên bản chép đúng mã của commit này: thoát mã 0 sau 12 phút 24 giây, 255 dòng PASS, không phép thử nào hỏng

Lần chạy ngay trước đó thoát mã 1. Lý do: `camera060` đo 5,21 ms mỗi khung (giới hạn 4) trong lúc máy đang bận dựng ảnh Blender. Chạy riêng là 1,1 đến 1,4 ms. Bài này giờ lấy lượt nhanh nhất trong sáu lượt để không phụ thuộc việc khác trên máy. Giới hạn 4 ms giữ nguyên.

## Theo danh sách của phần 18

| Mục | Mô phỏng | Studio |
|---|---|---|
| Solo, cả chín nhiệm vụ đến báo cáo, xem lại, đấu lại | `rc_soak040`: 01, 04 và Dual nằm trong `build.py`. 02, 03, 05 đến 09 chạy riêng, đạt hết, mỗi trận 285 đến 617 giây | Nhiệm vụ 01, 03 từ hangar. 07 mới xem ở 0.6.0 |
| Dual: hai ghế, hold G, mất kết nối, vào lại 15 lần | `claude_dual040`, `rc_play040` | Chưa thử hai máy khách thật |
| Reactor, khẩn cấp, bỏ phiếu | `sim`, `claude_dual040` | Chưa thử lại ở 0.7.0 |
| Trùm ba pha | `boss`, `ai070` | Chưa thử phần mới |
| Xem lại, bốn góc, dừng hình | `client070` | Chưa thử |
| 30 trận đấu lại liên tiếp | `rematch070` | Chưa thử |
| Cửa trời, bỏ qua ở nhiều thời điểm | `hangar060`, `hangar050` | Đã xem trọn bản đầy đủ. Chưa thử bỏ qua |
| Phá nhà, thành phố | `clash070`, `clashcity070`, `citylife050` | Chưa thử |
| Đổi robot | `hangar060`, `next070` | Đã xem ở 0.6.0 |
| Tay cầm, màn hình nhỏ, rung | `hud_ui`, `client_systems`, `client070` | Chưa thử thiết bị thật |
| Rò rỉ bộ nhớ | `perf_leak`, `perf_stress30`, `rematch070` | Chưa đo ở 0.7.0 |
| Thời gian khung hình p95 | Không đo được ngoài Studio | Chưa đo ở 0.7.0 |

`rematch070` cố ý bỏ dở mỗi trận ở một chỗ khó: đang ghì, đang bay, mất tay, gãy gối, đang xem lại. Cả 30 trận sau đều bắt đầu sạch và số vật thể giữ nguyên ở 8.278.

## Ca đặc biệt của vật lộn

Tất cả nằm trong `clash070`.

| Ca | Kết quả |
|---|---|
| Còn một tay | Chỉ đẩy lùi hoặc ném gần hơn |
| Mất cả hai tay | Không nhấc được, cả hai cùng ngã |
| Gãy một gối | Ném được 21,5 stud, máy lành ném 27,9 |
| Kaiju lớn hơn | Trùm bay gần hơn: Atlas ném Otachi 29,1 stud, ném trùm 22,9 |
| Đối thủ tựa tường, bốn hướng phím | Không ai kẹt trong tường, tường tính một lần |
| Mép nước, ném ra và ném vào | Rơi xuống nước thì báo `WaterEntry`, rơi trên bờ thì báo `KaijuFall` |
| Phi công mất kết nối lúc đang nhấc hoặc đang bay | Cú quật tự kết thúc |
| Trùm đổi pha giữa cú ném | Cú ném vẫn kết thúc đúng |

## Mẫu Blender mới của 0.7.0 (phần 17)

Đọc thẳng dữ liệu lưới mà game nạp, không phải tệp Blender:

| Lưới | Tam giác | Mặt dẹt | Mặt ngược | Cạnh dính hơn hai mặt |
|---|---|---|---|---|
| Bệ chân | 6.390 | 0 | 0 | 0 |
| Hố máy | 3.684 | 0 | 0 | 0 |
| Khuôn mặt | 9.912 | 0 | 14 (0,14%, ở nếp gấp) | 0 |
| Kính mũ | 1.500 | 0 | 0 | 0 |

Giới hạn khớp của bệ chân ở `footrig060`, chỉ số và trọng số của khuôn mặt ở `face070`. Các lưới này chỉ có một mức chi tiết. Trên máy yếu, khuôn mặt được thay bằng kính tối.

## Ảnh minh chứng

Thư mục `build/shots070/`, ngoài Git vì có mẫu Pacific Rim. Tên tệp ghi rõ `STUDIO` hay `BLENDER`.

| Số | Nội dung | Nguồn |
|---|---|---|
| 01 | Bệ chân phi công | Studio, 0.7.0-P1 |
| 02, 22 | Buồng lái, buồng lái hai người | Studio, 0.6.0. Buồng 0.7.0 có thêm mặt phi công và bảng trạng thái, chưa có ảnh Studio |
| 03 đến 09 | Hangar, khởi động, mái mở, móc cáp, nhấc thẳng, bay, đáp nước | Studio, 0.7.0-P2 |
| 10 | Đáp xuống cảng Thượng Hải | Studio, 0.7.0-P2. Chưa có ảnh đáp giữa phố New York |
| 11, 12, 13 | Đi nặng, trúng đòn, khóa ghì | Studio, 0.6.0 |
| 14, 14b | Quật hông, quật qua vai | **Blender**, vị trí lấy từ máy chủ và mã hoạt cảnh thật |
| 15, 15b | Đâm vào nhà, húc ép vào nhà | **Blender**, như trên, hốc tường do `CityLife` tạo |
| 16 đến 20 | Hư hại robot, hư hại Kaiju, ngã, đứng dậy, sửa chữa | Studio, 0.6.0 |
| 21 | Atlas giữ hàm trùm Leviathan | **Blender**, như trên. Ảnh 21b là Studio 0.6.0 nhưng đó là Otachi thường |
| 23 | Xem lại | **Chưa có**, cần Studio |
| 24 | Trận đấu | Studio, 0.6.0 |

Ảnh 14, 15 và 21 dựng bằng `tools/town_run070.luau` rồi `tools/town_reel070.py`. Chúng cho thấy cú quật khớp với tường, không thay được ảnh trong game.

Bốn phim Blender năm giây trong `build/films070/`, đúng tốc độ thật, liền mạch từ lúc ghì đến lúc đứng dậy: quật hông xuyên mặt nhà, húc ép vào nhà, Kaiju ném robot xuyên mặt nhà, quật qua vai.

## Bảng khung của 16 video tham khảo

25 tệp trong `references/combat070/contact_sheets/`, có dấu thời gian, ngoài Git vì là hình của người khác. Đoạn bệ chân 2–4 giây, đoạn nước 5–15 giây, đoạn kho, phi công và tư thế đánh được cắt dày hơn.

## Vì sao phần lớn chưa có trong Studio

Từ 070-P3, Roblox Studio báo "The version of Roblox Studio is out of date" và không mở bản thử. Cần lưu và đóng mọi cửa sổ Studio rồi mở lại để nó cập nhật. Claude không đóng cửa sổ của người khác và không cài đặt gì.
