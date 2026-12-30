# Phân tích video tham chiếu • Alpha 0.9.0

Đã mở đủ 16 tệp trong Downloads bằng Blender 5.3 (máy không có FFmpeg). Mỗi tệp có một bảng 16–20 khung trải đều. Hai đoạn 1798594567650 và 1798512195709 được soi thêm ở bước 10 và 9 khung. Tôi xem khung hình tĩnh, không nghe tiếng. Mốc thời gian tính từ số khung chia FPS, sai số bằng nửa bước lấy mẫu.

## Danh sách
| Video | Dài | FPS | Khung | Nội dung | Dùng cho |
|---|---|---|---|---|---|
| 1798439988581 | 19,5 s | 30 | 830×576 | Một game Roblox khác: cửa kho tròn, máy đứng tối với đèn điểm, thả xuống biển, buồng lái | chỉ học bố cục đèn |
| 1798440432199 | 38,3 s | 30 | 576×1024 | Một game Roblox khác: đêm mưa, đèn đầu chiếu luồng | chỉ học đèn trên thân |
| 1798440432239 | 11,7 s | 30 | 576×576 | Hai nhân vật đứng thở ngược nắng | nhịp đứng yên |
| 1798493341639 | 33,2 s | 30 | 1024×576 | Treo cáp, thả xuống biển, kiếm xích | xuất kích, vũ khí |
| 1798494112361 | 37,5 s | 30 | 576×1024 | Hangar đêm, tua bin sáng dần, cận mặt | khởi động, hangar |
| 1798494112412 | 43,1 s | 30 | 576×1024 | Tay máy lắp vai, siết khóa đầu, tua bin, đèn ngực bật | lắp ráp, sửa chữa |
| 1798494112459 | 55,3 s | 30 | 576×1024 | Hangar rộng, trực thăng treo cáp, đi biển, vật trong phố (hình xoay 90°) | hangar, kéo cáp |
| 1798510209291 | 281 s | 30 | 1038×576 | Trận đêm dưới mưa, phòng chỉ huy, buồng lái chật | ánh sáng, buồng lái |
| 1798510209346 | 72,5 s | 24 | 1024×576 | Quái quật máy, vặn đầu, đánh dưới nước | vật nhau |
| 1798512195764 | 35,3 s | 30 | 1024×576 | Kiếm bung từng đốt, rơi, đứng dậy trong khói | vũ khí, tiếp đất |
| 1798512195814 | 242 s | 30 | 1024×576 | Trận ở bến container, xe bay, đấm liên tiếp | combat trong phố |
| 1798512195709 | 48,6 s | 24 | 1024×576 | Pháo plasma bắn dồn ở cự ly ôm | vũ khí, phản lực |
| 1798555067102 | 13,6 s | 30 | 576×1024 | Buồng lái chật, đỏ, hơi nước, tia lửa | buồng lái |
| 1798555067058 | 63,6 s | 30 | 1024×576 | Hai máy treo dưới trực thăng, chạy nước, sóng cao hơn máy | xuất kích, nước |
| 1798594567650 | 33,3 s | 30 | 1024×576 | Bệ chân phi công, bước, siết nắm tay, tàu cá trong sóng | bệ chân, bước, đứng thế |
| 1798594567699 | 24,5 s | 30 | 1024×576 | Kho nhìn từ trên, cáp kéo, hai máy bay đi, đáp xuống biển | xuất kích |

## Điều quan sát được
**Trọng lượng**
- 1798594567650, 10,7–12,0 s: nắm đấm đi từ buông thõng lên ngang ngực trong khoảng 1,2 s. Vai đi trước, cẳng tay theo sau. Sau đó máy giữ yên gần 2 s, chỉ còn mưa và đèn động đậy. Khoảng giữ yên đó làm nó nặng.
- 1798594567650, 14–16 s: máy gần như không đổi dáng khi đi trong biển. Nước dồn trước ngực và trườn sang hai vai cao hơn thân; sóng nói lên khối lượng.
- 1798512195709, 9–16 s: mỗi phát ở cự ly ôm đẩy cả thân lùi và hạ một gối; chân sau duỗi ra làm thanh chống. Giữa hai phát có một nhịp dừng.
- 1798510209346, 0–20 s: khi bị quật, nước và khói che phần lớn hai thân. Người xem đọc được cú va nhờ hướng tia nước, không nhờ thấy hết khớp.

**Tỷ lệ**
- 1798494112361, 0–1 s: xe, người và lan can ở tiền cảnh dưới, máy chiếm cả chiều cao khung và bị cắt đầu hoặc chân.
- 1798594567699, 0–4 s: nhìn từ trên xuống, sàn có vạch sơn và xe rất nhỏ giữa hai vai máy.
- 1798594567650, 11–15 s: tàu cá sáng đèn đứng cạnh hông, trực thăng có đèn chiếu ở sau lưng.

**Ánh sáng**
- Gần như mọi cảnh là đêm hoặc trời giông. Nền xanh lạnh có sương, thân máy là mảng tối có viền sáng phía sau.
- Trên thân có nhiều đèn nhỏ trắng ấm ở ngực, vai, hông và luồng chiếu từ đầu. Mắt vàng, lõi cam là hai màu ấm duy nhất.
- Hangar: thép gần đen, điểm sáng ấm rải nhiều tầng, sương mỏng phía sau máy.

**Khởi động và lắp ráp**
- 1798494112361, 4–11 s: tua bin tối, rồi cam, rồi xanh trắng; đèn ngực và đèn đầu bật sau cùng.
- 1798494112412, 0–8 s: tay máy ép giáp vai, khói đỏ phía sau; các vòng khóa quanh đầu siết từng nấc.
- 1798594567650, 1–4 s: bệ phi công có khung giày rời, thanh đẩy song song hai bên cẳng, khớp cam nổi rõ, sàn quay tối phía dưới.

**Camera**
- Thấp, gần mặt nước hoặc tầm người, tiêu cự hẹp cho cận mặt, rộng cho cảnh xuất kích. Máy quay di chuyển chậm hơn chủ thể.

## So với bản 0.8.0 RC1 trong Studio
| Mục | RC1 | Việc của 0.9.0 |
|---|---|---|
| Hangar | sáng đều, thép vàng tươi, ít sương | hạ nền, thép tối, đèn ấm điểm, sương sau máy |
| Thân máy ngoài trời | mảng tối, thiếu viền sáng, ít đèn | đèn thân, viền sáng, luồng đèn đầu |
| Đứng thế | tay về ngay sau đòn | thêm khoảng giữ yên và hạ chậm |
| Bước | đã có đặt chân và trượt có kiểm soát | đo lại nhịp theo dải của chỉ thị |
| Thời tiết | Hạ Long ban ngày | thuộc Gemini, đề nghị thêm giông đêm |

Các đoạn phim chỉ dùng để học nhịp, tỷ lệ và ánh sáng. Không trích mesh, texture hay âm thanh. Bảng khung hình để ngoài Git.
