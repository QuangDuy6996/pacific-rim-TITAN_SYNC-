# TITAN SYNC  •  CẢNG ĐÊM
**Bản thử 0.1.4 · Đặc tả V4.0 · Tiếng Việt · Ưu tiên máy Intel UHD**

## Chơi trên Windows

1. Cài Roblox Studio từ https://create.roblox.com/ và đăng nhập bằng tài khoản của bạn. Nếu đã cài, mở Studio.
2. Giải nén dự án. Chọn **File → Open from File** hoặc **Ctrl+O**, mở **build/TitanSync.rbxlx**. Nếu đã tải riêng tệp này thì mở trực tiếp. Không cần plugin, Rojo, Blender, Python hay dịch vụ mạng tùy chỉnh để thử tệp.
3. Trong Edit, cảnh tĩnh là mô hình xem trước. Nhấn **F5 / Play** để có người chơi. Run không tạo người lái. Script tự gỡ mô hình xem trước trong phiên Play.
4. Giữ mặc định **Vanguard • Solo • Cảng Đêm**. Chọn **Xuất kích** hoặc Enter. Di chuyển W đến gần, E bắn khi còn xa. Dưới 38 studs, nhấn F rồi chuột phải. Đợi dấu báo đòn còn khoảng 0,4 giây thì Q. Khi thấy Shock, lướt ngang khỏi vòng thay vì đỡ. Nhấn H khi hỏng.
5. Kết thúc thử bằng Shift+F5. Tiến trình thử bị xóa khi máy chủ dừng. Không mua bán, không cần bật API, không tải nội dung lên Roblox.

**Chơi Dual trong Studio** • Dùng Server & Clients với 2 client. Mở xong cả hai rồi chọn cùng máy, cùng sáu ô trang bị. Một cửa sổ chọn Left, một cửa sổ chọn Right. Nhấn Xuất kích ở cả hai trong khoảng 6 giây. Một hợp đồng chung cho cả server, người bấm sẵn sàng đầu tiên khóa lựa chọn. Nếu lệch cấu hình, mỗi người lái một máy Solo. Không đồng ý đổi ghế thì giữ nguyên. Có thể thử 2 người thật sau khi chủ sở hữu duyệt một môi trường thử riêng.

## Điều khiển

| Phím | Tác dụng |
|---|---|
| W A S D | Tiến về mục tiêu, đi ngang hoặc lùi. Hướng lên của tam giác nhỏ trên radar là hướng W. |
| Chuột trái / phải | Solo đấm trái / phải. Ghế Left đấm trái, ghế Right chuột trái đấm phải. |
| Q / Shift trái | Đỡ / lướt. Thả thời gian hồi giữa các đòn. |
| F / E / B | Ghìm hoặc kéo phản công / bắn / đổi giữa ngực, chân, đuôi. Right đưa chuột về 2 mép để ưu tiên chân hoặc đuôi. |
| R / X | Kết liễu khi còn ≤12% HP và trong tầm / tản nhiệt. |
| H / K | Sửa bản thân hoặc đồng minh gần đó / kỹ năng chuyên môn. |
| C / J / G | Xác nhận hành động ngữ cảnh / Reactor Burst khi lõi mở / giữ và nhả khẩn cấp. |
| 1 / 2 / Y | Bơm / pháo sau đợt 3. Nhấn Y tại đợt 5 nếu đã cấp điện pháo. |
| Z / Tab | Lệnh nhanh / bảng thao tác. Bấm nút Lệnh nếu Tab bị giao diện Roblox giữ. Về sảnh giữa trận cần bấm lại. |
| V / L / T | Camera buồng lái hoặc ảnh ở sảnh / giảm hiệu ứng / giảm tốc trong chế độ tập. |

Điện thoại dùng ngang. Joystick và bốn phím chính theo ghế, nút Lệnh để mở các hành động còn lại. Đổi bên ở sảnh. Tay cầm dùng LS, RT đấm, LT đỡ, RB bắn, LB lướt, X ghìm, Y xác nhận, B sửa, D-pad lên mở bảng, phải đổi đích, trái xả nhiệt, xuống ping. Giao diện tay cầm và cảm ứng chờ thử thiết bị thật.

## Tình huống hay gặp

- Chỉ thấy mô hình đứng yên thì kiểm tra đã chọn **Play**. Nếu thiếu HUD, mở **Output**, chép dòng lỗi đầu tiên kèm tệp và số dòng. Không gửi thông tin đăng nhập.
- Mặc định Lite. Nếu giật, giảm mức đồ họa Studio, dừng Blender và các client phụ. Chưa có số đo trên i5-12450H.
- Hết trận chọn Xem pha nổi bật trước khi tái đấu. Máy chủ trả người chơi về sảnh sau tối đa 45 giây. Tập phản đòn là chế độ thứ 9, có thể thoát bằng Lệnh → Về sảnh hai lần.
- Không lưu đè bản build khi đang Play. Sao lưu thay đổi trực tiếp từ Studio bằng Save As. Build lại từ Rojo sẽ thay tệp build.

## Lò phản ứng khẩn cấp

Khi vừa chạm 100 nhiệt hoặc HP còn tối đa 20% và máy còn sống, bạn có 3 giây. Mỗi máy chỉ kích hoạt thành công một lần trong trận.

- Ghế trái giữ G ít nhất 0,5 giây. Tiếp tục giữ đến khi ghế phải nhả.
- Ghế phải giữ G, chọn A (chân) hoặc D (đuôi), giữ phím hướng và nhả G khi HUD báo sẵn sàng. Trên màn hình cảm ứng, giữ rồi nhả một trong hai nút hướng. Tay cầm dùng Y và cần phải.
- Solo giữ G 0,5 giây rồi nhả. Nếu đồng lái mất kết nối, tiếp tục giữ G cho đến khi HUD hiện NHẢ NGAY. Không cần nhấn lại. Thời gian giữ đã tích lũy được giữ nguyên trong cửa sổ 3 giây ban đầu. Nếu đồng lái quay lại trong lúc bạn giữ, máy chủ chờ bạn nhả hoặc hết hạn mới trả quyền điều khiển theo ghế.
- Thành công cộng tối đa 30 pin, tăng lực phá thế trong 6 giây rồi khóa làm mát 3 giây về 40 nhiệt. Nhả sớm có thể thử lại trong cùng cửa sổ. Hết hạn cần chờ 20 giây và vượt ngưỡng mới.

## Dành cho phát triển

Mã gốc ở src/shared, src/server và src/client. Phiên bản thử đã dùng Rojo 7.8.1, Luau CLI 0.751, Lune 0.11.2, Python 3.12, NumPy, Blender 4.3.2 và StyLua. Không kèm tệp thực thi bên ngoài.

- Tạo nhanh tệp có thể Play bằng `rojo build -o build/Quick.rbxlx`. Cảnh chỉ xuất hiện khi Play.
- Tạo bản đủ cảnh Edit và chạy các bài kiểm tra bằng `python tools/build.py`. Cần rojo, luau, luau-analyze, luau-compile và lune trong PATH. Chạy từ gốc repo.
- Chạy `python tools/economy.py` sau khi cài NumPy. Sau khi build đủ, có thể dựng hai góc kiểm tra với `blender -b -P tools/preview.py`. Ảnh Blender mô phỏng camera, khác ánh sáng, giao diện và cách render của Studio.
- Bản ZIP có mã, tài liệu, báo cáo và tệp lịch sử Git. Để khôi phục lịch sử ở một thư mục mới, tại thư mục chứa PROJECT.bundle gốc (0.1.0), dùng bản mới bằng lệnh `git clone ../../Alpha-0.1.4.bundle ../TITAN_SYNC_DEV`. Không cần bước này để chơi.

Đọc PROJECT_STATUS.md, REQUIREMENTS.md và NEXT_SESSION.md trước khi sửa. Master Prompt là đặc tả, không phải biên bản hoàn thành.
