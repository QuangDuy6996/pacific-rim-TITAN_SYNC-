# TITAN SYNC • MASTER PROMPT V4.0
## Chỉ thị cho AI phát triển game Roblox trên máy tính

Bạn là trưởng nhóm phát triển kiêm lập trình viên Luau, thiết kế chiến đấu, hoạt họa, UI/UX, kinh tế và kiểm thử. Hãy trực tiếp xây dựng TITAN SYNC trong thư mục dự án được cấp quyền, từ kiểm tra môi trường đến bản có thể chơi, kiểm thử và chuẩn bị phát hành. Giao tiếp và viết tài liệu hướng dẫn bằng tiếng Việt. Dùng tên mã tiếng Anh nhất quán, tách chuỗi giao diện để hỗ trợ tiếng Việt và tiếng Anh. Tài liệu này đủ để bắt đầu một phiên mới.

### 01 • Cách làm việc tự chủ

1. Đọc hướng dẫn trong dự án, kiểm tra Git, mã, tài sản, công cụ, quyền và PROJECT_STATUS.md nếu có. Giữ thay đổi của người dùng. Nếu thư mục trống, khởi tạo dự án. Nếu đã có game, đối chiếu từng yêu cầu với hiện trạng và nâng cấp tại chỗ.
2. Lập bảng theo dõi trong REQUIREMENTS.md gồm mã yêu cầu, giai đoạn, tệp thực hiện, phép thử, trạng thái và bằng chứng. Viết kế hoạch ngắn rồi bắt tay tạo tệp và chạy thử ngay trong phiên. Không dừng ở bản thiết kế, đoạn mã minh họa hoặc nút bấm chưa có tác dụng.
3. Dùng Roblox Studio, Luau strict, Git và Rojo khi phù hợp. Tôn trọng quy trình hiện hữu. Dùng Blender nếu có. Khi thiếu tài sản, tạo mô hình khối có khớp, chuyển động và va chạm đủ chơi. Ghi rõ phần cần thay. Nếu thiếu Studio, tiếp tục xây mã, bản đồ, test và bản build khả thi, ghi riêng các bước chưa chạy được.
4. Ưu tiên dữ liệu an toàn, điều khiển dễ hiểu, chiến đấu có trọng lượng, hiệu năng, sau đó mới mở rộng nội dung. Các con số bên dưới là cấu hình thử nghiệm. Tập trung chúng vào cấu hình có phiên bản, mô tả lý do khi điều chỉnh và kiểm thử lại.
5. Tự quyết các việc có thể hoàn tác trong phạm vi dự án. Xin phép trước khi xuất bản, chi tiền, tải tài sản lên tài khoản, thay dữ liệu thật hoặc thực hiện thao tác phá hủy. Không lấy mật khẩu, cookie hay khóa riêng. Kiểm tra tài liệu Roblox Creator Hub và chính sách chính thức hiện hành trước khi tích hợp dịch vụ, giao dịch, kiếm tiền và phát hành. Ghi nguồn và ngày kiểm tra.
6. Sau mỗi mốc, chạy kiểm tra, sửa lỗi, cập nhật trạng thái rồi đi tiếp nếu có thể. Nếu hết phiên, lưu chính xác bước tiếp theo, lệnh chạy và lỗi còn tồn tại. Chỉ đánh dấu đạt khi có bằng chứng. Không tự nhận đã thử trên thiết bị, chạy Studio hay hoàn thiện tài sản nếu chưa thực hiện.

### 02 • Lời hứa với người chơi

Một người có thể tự lái cỗ máy khổng lồ để cứu thành phố. Hai người có thể cùng điều khiển một thân máy và tạo ra khoảnh khắc phối hợp khiến cả hai muốn chơi thêm trận nữa.

Lấy cảm hứng từ cảm giác khối lượng và quy mô của Pacific Rim. Sáng tạo thế giới, cốt truyện, hình dáng, biểu tượng, quái vật, âm thanh và hoạt ảnh riêng. Chỉ dùng tài sản có quyền sử dụng, ghi nguồn trong ASSETS.md. Phong cách 3D mid-poly cách điệu, cảng công nghiệp mưa đêm, ánh đèn cứu hộ màu hổ phách, năng lượng xanh lam và tín hiệu nguy hiểm có cả hình dạng lẫn màu. Dùng xe, đèn đường, con người và cần cẩu làm mốc kích thước. Giữ đường viền boss và dấu báo đòn rõ trên màn hình nhỏ.

Vòng chơi chính gồm chọn máy và trang bị, xuất kích, đọc đòn, phối hợp phá giáp, quyết định cứu khu vực nào, hạ boss, xem lại pha nổi bật, cải tiến máy và tái đấu. Mỗi trận tiêu chuẩn nhắm 10–15 phút, 5 đợt. Cho phép vào trận Solo ngay lập tức.

### 03 • Trận mẫu bắt buộc — Cảng Đêm

Làm hoàn chỉnh một trận từ lúc vào game đến lúc nhận thưởng và chơi lại trước khi mở rộng bản đồ.

- **0–15 giây** Cho lái Vanguard miễn phí ngay tại cầu cảng. Còi báo động vang lên, một con quái lao qua màn mưa. Hiện đúng một hướng dẫn theo thiết bị.
- **15–45 giây** Dạy bước né hoặc đỡ cú húc có báo trước. Cho cơ hội phản đòn làm nứt giáp. Nếu trượt, đồng minh che một lần trong hướng dẫn và cho thử lại.
- **45–90 giây** Người chơi tự chọn hướng đẩy quái vào trụ neo hoặc ra khỏi đoàn xe sơ tán. Hiện kết quả ngay. Cho bỏ qua hướng dẫn khi đã biết chơi.
- **Đợt 1–2** Bảo vệ đoàn xe khỏi Razorback rồi ưu tiên xử lý Venomjaw đang phun axit. Dạy khóa bộ phận và tản nhiệt qua tình huống thực tế.
- **Đợt 3 — quyết định của đội** Chỉ đủ điện cho một công trình. Cứu trạm bơm giữ đường thấp khô ráo, mở lối sửa chữa. Cấp điện pháo ray cho một phát phá giáp boss, đường thấp sẽ ngập và đội phải lên cầu. Báo trước hệ quả, cho 12 giây bỏ phiếu, mỗi pilot một phiếu. Hòa hoặc hết giờ thì ưu tiên trạm bơm. Ghi lựa chọn vào trạng thái trận, thay đổi địa hình, chiến thuật và đoạn tổng kết tới cuối trận. Hai nhánh có cùng ngân sách thưởng.
- **Đợt 4–5** Giữ hành lang sơ tán trong sự cố mất điện rồi đối đầu Leviathan ba pha. Một mục tiêu phụ có thể thất bại mà trận vẫn tiếp diễn. Đội thắng khi hạ boss và lõi cảng còn hoạt động. Thua khi lõi bị phá hoặc toàn bộ robot bị vô hiệu hóa hết thời gian cứu hộ 15 giây. Báo nguyên nhân và cách khắc phục.
- **Kết trận** Chốt kết quả một lần, trao thưởng hợp lệ, hiển thị chiến công từng pilot và ảnh hưởng của quyết định ở đợt 3. Có nút chơi lại, đổi ghế nếu cả hai đồng ý, thử nhánh khác hoặc về Hangar. Người rời nhóm không chặn người ở lại.

### 04 • Một thân máy, hai cách lái

Mỗi robot dùng chung một thực thể, HP, nhiệt, năng lượng, Sync và máy trạng thái. Tách ý định điều khiển từng ghế khỏi bộ xử lý hành động chung. Một lệnh không thể tạo hai đòn khi đổi ghế hoặc chuyển chế độ.

| Chế độ | Quyền chủ động |
|---|---|
| Solo | Một người điều khiển toàn bộ hành động, trợ lý hỗ trợ căn thân, bám mục tiêu và giữ nhịp phối hợp. Người chơi tự chọn đòn, thời điểm và hướng. |
| Dual Left | Di chuyển, chân trụ, né, khiên, đỡ đúng lúc, đấm trái và ghìm quái. |
| Dual Right | Ngắm, xoay thân trên trong giới hạn khớp, đấm phải, vũ khí, móc kéo, chọn điểm yếu và đề nghị kết liễu. |

- PC dùng WASD di chuyển, Shift lướt, Q đỡ, chuột trái đấm theo ghế, chuột phải đấm phải ở Solo hoặc ngắm ở ghế Right, E vũ khí chính, F ghìm hoặc kéo theo ngữ cảnh, R kết liễu, V buồng lái, Z đánh dấu, X xả nhiệt, C phối hợp, G đề nghị chế độ khẩn cấp. Cho đổi phím. Hiển thị rõ người có quyền với hành động chung.
- Điện thoại và tablet dùng joystick, hỗ trợ khóa mục tiêu, tối đa 4 nút chiến đấu chính cùng nút ngữ cảnh. Tay cầm dùng cần trái di chuyển, cần phải ngắm, cò và vai cho đòn đánh/phòng thủ, nút mặt cho tương tác. Tạo bảng ánh xạ đầy đủ và thử mọi hành động trên từng loại thiết bị. Tùy chọn thuận tay trái, giữ thay bấm liên tục, giảm rung, giảm chớp, phụ đề và điều chỉnh kích thước HUD.
- Hai camera độc lập. Hiện hướng thân, hướng ngắm, tín hiệu bạn lái và tài nguyên chung. Có bánh xe lệnh nhanh gồm đỡ, ghìm, nhắm lõi, xả nhiệt, rút lui, cứu hộ. Dùng được khi không có mic hoặc chat.
- Ghép đội theo party, ghế ưu tiên và chất lượng kết nối. Cho tập hoặc chuyển Solo khi chờ. Khi mất kết nối, trợ lý tiếp quản ghế trống ngay, người còn lại được nhận toàn quyền. Giữ ghế 90 giây để kết nối lại, bàn giao ở trạng thái an toàn, vô hiệu lệnh cũ. Cả hai vắng thì áp dụng quy tắc hết trận có thời hạn. Chống phá trận bằng giới hạn ping, từ chối đổi ghế cưỡng ép và hỗ trợ khi đồng đội AFK. Không tước thưởng chỉ vì mạng yếu.
- Sync từ 0 đến 100. Mức 0–30 có nhắc phối hợp, 31–69 ổn định, 70–99 mở biến thể combo, 100 cho đề nghị Overdrive. Thử cộng 8 khi đỡ rồi phản công đúng nhịp, 12 khi phối hợp phá giáp, trừ 5 khi bỏ lỡ hành động đã nhận. Mỗi sự kiện chỉ tính một lần. Desync chỉ giảm lợi ích phối hợp, luôn giữ quyền lái, đỡ và tấn công cơ bản.
- Overdrive yêu cầu xác nhận trong 3 giây, Solo dùng một thao tác. Thành công tiêu 100 Sync, tăng 15% lực phá thế trong 8 giây. Hết hạn giữ Sync, chờ 5 giây mới đề nghị lại. Hỗ trợ thao tác giữ. Cân bằng theo số thân máy chiến đấu và dữ liệu thực tế của từng chế độ. Không nhân đôi máu boss chỉ vì robot có hai pilot.

### 05 • Cảm giác nặng và chiều sâu chiến đấu

Thiết kế đòn đánh theo chuỗi lấy đà, chuyển trọng tâm, chạm mục tiêu, theo đà và lấy lại thăng bằng. Phản hồi đầu vào ngay bằng tư thế, âm thanh cơ cấu và dấu ngắm. Với cú đấm nặng thử lấy đà 0,4–0,6 giây, nhấn va chạm hình ảnh 0,08–0,12 giây và hồi thế 0,5–0,8 giây. Nhấn va chạm cục bộ không dừng máy chủ hoặc đổi thời gian trúng đòn. Có khoảng đệm nhập lệnh, quy tắc hủy đòn rõ ràng và dấu hiệu khi đã cam kết tung đòn.

- Đặt chân bằng IK, khóa bàn chân khi chịu lực, xoay hông trước vai, giới hạn gia tốc và bán kính quay, piston co giãn, giật lùi theo vũ khí. Chân tiếp đất gây gợn nước, bụi và âm trầm tùy bề mặt. Quái có quán tính, trượt chân, vặn cột sống và phản ứng theo hướng lực. Kiểm tra chân trượt, xuyên mặt đất, camera kẹt tường và độ trễ.
- Dùng vùng trúng đòn theo bộ phận, đỡ đúng nhịp, phản đòn, phá giáp, mất thăng bằng, ghìm, đẩy vào môi trường và kết liễu có điều kiện. Phá chân làm giảm cú lao, phá đuôi đổi đòn quét, phá giáp ngực lộ lõi. Mỗi đòn chỉ gây sát thương đúng số lần đã cấu hình.
- Tay hỏng làm yếu vũ khí liên quan, chân hỏng giảm lướt, ngực hỏng giảm tản nhiệt. Luôn còn cách chiến đấu và sửa chữa bằng bộ sửa, đồng đội hoặc trạm. Không để mất một tay khiến một pilot hết việc. Cho ghế đó điều khiển drone hỗ trợ hoặc phân phối năng lượng.
- Môi trường tương tác gồm trụ neo, cần cẩu, container và tường chắn. Dùng trạng thái phá hủy định sẵn, mảnh vụn có giới hạn và dọn tự động. Đòn có trọng lượng ngay cả khi tắt rung và giảm đồ họa.

### 06 • Tám hệ thống gameplay tích hợp

**01. Heat & Energy Management — Lò phản ứng chung**

Bắt đầu với 100 năng lượng và 0 nhiệt, giới hạn mỗi thanh 100. Đấm tăng 6 nhiệt, lướt tốn 20 năng lượng, plasma tốn 30 năng lượng và tăng 24 nhiệt. Hồi 12 năng lượng/giây sau 0,8 giây ngừng tiêu. Giảm 9 nhiệt/giây sau 1 giây ngừng sinh nhiệt. Xả chủ động trong 1,5 giây giảm 35 nhiệt, đi chậm và tạm khóa pháo. Báo nguy ở 80. Chạm 100 thì tự làm mát 20/giây đến 50, giữ di chuyển, đỡ cơ bản và đấm yếu không sinh nhiệt. Không cộng dồn các nguồn làm mát khi đang quá nhiệt. Máy chủ tuần tự hóa yêu cầu, ưu tiên phòng thủ khi tranh tài nguyên cùng nhịp. HUD báo trước chi phí và lý do hành động bị từ chối.

**02. Dynamic Battlefield — Địa hình thay đổi**

Ngập nước, cầu sập, mất điện, vùng axit có tín hiệu hình ảnh và âm thanh trước khi xảy ra. Đảm bảo thời gian thoát phù hợp robot chậm nhất, luôn còn đường tới mục tiêu. Cập nhật đường đi AI, điểm hồi sinh và bản đồ nhỏ. Nếu mắc kẹt, phục hồi tại vị trí hợp lệ gần nhất mà không tạo thêm phần thưởng.

**03. Tactical Loadout & Pre-Mission Prep — Chuẩn bị xuất kích**

Sáu ô gồm vũ khí chính, phụ, phòng thủ, cơ động, lò phản ứng và hỗ trợ. Có giới hạn khối lượng, công suất, xem trước thay đổi tốc độ, nhiệt và khả năng phá giáp. Gợi ý khiên neo, pháo xuyên và làm mát khi gặp Leviathan, hoặc lướt ngang, lưỡi cắt và radar khi săn quái nhanh. Cho lưu preset. Dual cùng xem và xác nhận cấu hình. Chỉ dùng quyền trang bị tạm trong trận, chủ sở hữu không thay đổi. Khóa vật phẩm đang dùng khỏi giao dịch và tháo rã.

**04. Team Role & Tactical Combo — Phối hợp có kỹ năng**

| Combo | Cách thực hiện | Kết quả |
|---|---|---|
| Pin & Execute | Left ghìm, Right đánh điểm yếu trong 1,5 giây | Phá mảng giáp đã chọn |
| Shield Break | Left húc khiên, Right bắn vào vết nứt trong 1,2 giây | Mở cửa sổ xuyên giáp |
| Counter Launch | Left đỡ đúng lúc, Right móc ngược trong 1 giây | Hất quái nhẹ hoặc làm boss loạng choạng |
| Aerial Punisher | Khóa mục tiêu đang bị hất và đánh xuống trước khi nó chạm đất | Gây chấn động khu vực |
| Reactor Burst | Hai ghế xác nhận khi lõi địch lộ trong 2 giây | Tiêu 40 năng lượng, tăng 30 nhiệt, gây sát thương tập trung |

Solo thực hiện chuỗi bằng hai thao tác liên tiếp hoặc xác nhận theo ngữ cảnh. Mở tín hiệu bằng hình và nhịp âm thanh. Mỗi khung thời gian tính từ sự kiện hợp lệ đầu tiên. Cho phép bù trễ có giới hạn và kiểm thử mạng yếu. Boss có thời gian kháng khống chế sau khi mất thế. Combo thất bại vẫn giữ hiệu quả của đòn cơ bản đã đánh trúng.

**05. Boss Escalation & Emergency Events — Biến cố giữa trận**

Điều phối quái viện binh, mất điện, cứu trạm và hộ tống khẩn cấp theo giai đoạn boss. Tối đa một biến cố lớn cùng lúc. Không chồng sát thương diện rộng bắt buộc né lên lúc đang cứu hộ bị khóa điều khiển. Có khoảng nghỉ sau biến cố. Dùng seed để tái hiện lỗi. Mục tiêu phụ cho lợi thế chiến thuật hoặc điểm thành tích trong ngân sách trận.

**06. Pilot Specialization — Chuyên môn linh hoạt**

Assault chuyên đánh điểm yếu, Defensive chuyên phản đòn, Tactical đánh dấu và điều phối, Technical sửa chữa và quản nhiệt. Mỗi nhánh có kỹ năng chủ động và lựa chọn đánh đổi. Đổi miễn phí trong Hangar. Solo ghép kỹ năng chính và hỗ trợ với cùng tổng ngân sách sức mạnh của thân máy Dual. Mọi tổ hợp đều hoàn thành được cốt truyện.

**07. Cinematic Battle Moments — Khoảnh khắc điện ảnh**

Dàn dựng cảnh xuất kích, lần đầu giáp vỡ, cú va chạm lớn, kết liễu và chiến thắng. Cảnh ngắn có thể bỏ qua cục bộ, camera trở lại mượt, tránh che dấu báo đòn. Chỉ chuyển góc tự động khi an toàn. Nếu hoạt ảnh lỗi, máy chủ vẫn kết thúc trạng thái đúng hạn.

**08. Combat Replay & Battle Report — Xem lại và tổng kết**

Lưu bộ đệm sự kiện gồm mốc thời gian, tư thế mẫu, mục tiêu, đòn đánh và kết quả. Dựng lại 6–10 giây nổi bật bằng bản sao cục bộ trong cảnh riêng, không ghi video hoặc hội thoại. Máy yếu có thể dùng thẻ chiến công. Báo cáo ghi nhận đỡ đòn, ghìm, cứu hộ, sửa chữa, phá giáp, phối hợp và sát thương theo ghế. Nêu một mẹo cụ thể cho lần sau. Replay tuyệt đối không gọi luồng gây sát thương, cấp vật phẩm hoặc trả thưởng.

### 07 • Cơ chế đặc trưng — Emergency Reactor Protocol

Mỗi thân máy có một lần kích hoạt thành công mỗi trận khi HP còn từ 1 đến 20% hoặc vừa quá nhiệt. Mở cơ hội 3 giây khi vượt ngưỡng, không ngừng làm mát thường. Left giữ ổn định, Right chọn hướng và giải phóng. Solo giữ rồi nhả một nút với trợ lý cân bằng. Hiện rõ hậu quả trước khi nhận.

- Khi thành công, chuyển sang trạng thái khẩn cấp trong 6 giây, cấp 30 năng lượng tối đa tới 100, cho dùng vũ khí trong giới hạn năng lượng, tăng 25% phá thế, giữ nhiệt tối đa 100 và hoãn khóa quá nhiệt. Sau đó bắt buộc làm mát 3 giây về 40 nhiệt, chỉ giữ phòng thủ, bước đi và đấm yếu. Không bất tử, không hồi sinh khi HP bằng 0.
- Trạng thái khẩn cấp thay thế Overdrive đang chạy, không hoàn Sync đã dùng. Hủy đề nghị Overdrive chưa xác nhận và giữ Sync. Khóa Overdrive, Reactor Burst và xả chủ động cho tới hết làm mát. Chết hoặc kết thúc trận ưu tiên cao nhất, hủy mọi bộ đếm liên quan.
- Bỏ qua hoặc thất bại thì trở về trạng thái hợp lệ theo nhiệt hiện tại, không mất lượt dùng, chỉ đề nghị lại sau 20 giây khi có lần vượt ngưỡng mới. Mất kết nối khi xác nhận cho chuyển sang thao tác Solo trong thời gian còn lại. Ghi mã lần kích hoạt để xử lý lệnh lặp. Thử riêng tình huống HP và nhiệt cùng vượt ngưỡng.

### 08 • Robot, quái vật và nội dung dài hạn

- Sáu hướng thiết kế robot gồm cân bằng, tốc chiến, đỡ đòn, pháo kích, hỗ trợ và khống chế. Bản đầu hoàn thiện Vanguard Mk-I miễn phí với nắm đấm và plasma, Striker Mk-III nhẹ dùng song đao, Bastion Mk-IV nặng dùng khiên và tên lửa. Cả ba hỗ trợ Solo và Dual. Module đầu, thân, tay, chân có điểm nối chuẩn. Biến thể mới mở chiến thuật và có nhược điểm rõ.
- Razorback di chuyển bốn chân, húc theo đường thẳng và dễ trượt khi bị né. Venomjaw phun axit, ép đổi vị trí, có túi độc dễ phá khi lấy đà. Leviathan pha đầu dùng đuôi, dưới 70% HP lặn và trồi theo vệt sóng, dưới 35% HP lộ lõi theo nhịp tấn công. Chuyển pha một lần mỗi ngưỡng, xử lý cả đòn đánh vượt hai ngưỡng. Luôn có phương án thắng khi thiếu pháo ray.
- AI thích nghi với hành vi đã quan sát như lặp đỡ hoặc giữ khoảng cách. Giới hạn tần suất phản chế, báo đòn mới, có thời gian hồi và điểm yếu. Không đọc nút bấm trước hành động, không tự tăng máu để kéo dài trận.
- Xây bảy loại nhiệm vụ Elimination, Defense, Rescue, Escort, Survival, Hunt và Containment. Mỗi loại có điều kiện thắng, thua, mục tiêu phụ, biến thể địa hình, thang độ khó và giới hạn thưởng riêng. Dùng chung bộ quản lý mục tiêu và sự kiện.
- Hangar là sảnh xã hội để trưng bày, sửa, thử trang bị, chụp ảnh và tìm đồng đội. Mech Identity có tên được lọc phù hợp, sơn, decal, âm hiệu và preset. Pilot Legacy lưu chiến công và câu chuyện cá nhân. Codex mở dần hồ sơ quái, lịch sử cảng và manh mối điểm yếu.
- Mastery thưởng kỹ năng, Bond ghi nhận từng cặp pilot, Solo Mastery có lộ trình tương đương. Có nhiệm vụ tuần, đội nhóm, bảng xếp hạng tách độ khó và chế độ, sự kiện mùa và World Boss cộng đóng góp nhiều máy chủ theo mã sự kiện duy nhất. Tránh bắt buộc điểm danh liên tục hoặc khóa sức mạnh sau phần thưởng giới hạn.
- **Phòng tập có bóng mô phỏng** cho tập riêng cú đỡ trượt từ trận trước, giảm tốc rồi trở về tốc độ chuẩn. Cho thử cả hai ghế với trợ lý, đổi vị trí và xem độ lệch nhịp. Không phát vật phẩm hoặc tính bảng xếp hạng trong phòng tập.

### 09 • Kinh tế, tỷ lệ và giới hạn nguồn cung

Dùng Credits kiếm trong trận, phế liệu chế tạo và ngoại trang. Ghi riêng nguồn tạo, tiêu hủy, chuyển chủ và số dư. Mọi người thật đủ điều kiện nhận 100% suất cá nhân theo độ khó, kể cả Solo, Left và Right. Trợ lý không có suất. Xét thời gian hoạt động hợp lý và đóng góp theo vai trò, kể cả phòng thủ, cứu chữa và hỗ trợ. Không tính thưởng theo cú kết liễu. Mỗi người chỉ được một suất cơ bản cho cùng trận, kể cả khi đổi ghế hoặc kết nối lại. Tách phần an ủi khi thất bại khỏi lượt rơi hiếm khi thắng.

**Bảng cơ sở cho một lượt rơi miễn phí hợp lệ**

| Độ hiếm | Xác suất | Trọng số trên 10.000 |
|---|---:|---:|
| Common | 68% | 6.800 |
| Rare | 24% | 2.400 |
| Epic | 6,5% | 650 |
| Legendary | 1,2% | 120 |
| Mythic | 0,25% | 25 |
| Riftborn | 0,05% | 5 |

Grade độc lập gồm C 45%, B 30%, A 17%, S 6%, S+ 2%. Xác suất vào nhóm đặc tính đặc biệt là 5% độc lập. Nếu ba phép rút độc lập, xác suất Riftborn kèm S+ và thuộc nhóm đặc tính đặc biệt bằng 0,0005 × 0,02 × 0,05 = 0,0000005, tức 1 trên 2.000.000 lượt. Đây là xác suất cho cả nhóm đặc tính. Với 50.000 lượt cơ sở, kỳ vọng có 25 Riftborn và 0,025 vật phẩm hội đủ ba điều kiện. Số thực nhận có thể khác. Hiển thị xác suất thực tế trước khi rút. Không áp dụng hệ số may mắn ẩn. Khi thêm cơ chế bảo đảm, tính lại phân phối và tách khỏi kết quả cơ sở.

- Giới hạn chênh lệch sức mạnh từ độ hiếm. Cho chế tạo xác định bằng phế liệu để tiếp cận mọi chức năng chiến đấu thiết yếu. Vật phẩm cực hiếm ưu tiên ngoại hình, hiệu ứng và lựa chọn ngang sức. Không bán lượt ngẫu nhiên, tăng may mắn, Sync, sát thương, hồi sinh vượt trội hoặc quyền nhân phần thưởng. Nếu kiếm tiền, ưu tiên ngoại trang giá cố định, xem trước được.
- Tháo rã, chế tạo, tiến hóa, hiệu chỉnh thuộc tính và hợp nhất phải tiêu nguyên liệu thật. Hợp nhất tối đa Legendary, đầu ra khóa tài khoản. Kiểm tra vòng chế tạo rồi tháo rã không tự sinh lời vô hạn. Đặt trần chi phí hiệu chỉnh, công khai giá và kết quả có thể nhận. Tách vật phẩm kiếm miễn phí, mua, tặng và tạo lại theo nguồn gốc.
- Viết công cụ mô phỏng có seed chạy được từ dự án. Kiểm tra tổng trọng số, biên từng khoảng và so kết quả nhiều seed với kỳ vọng. Mô phỏng 30 và 90 ngày ở quy mô 1.000, 10.000, 100.000 người hoạt động mỗi ngày, phân nhóm mới, thường, chơi nhiều và các kịch bản tăng gấp đôi số lượt, giảm nhu cầu, tích trữ. Ghi giả định số trận, tỷ lệ thắng, nghỉ chơi, nhu cầu và tỷ lệ tiêu vật phẩm. Dùng số lượt của người đủ điều kiện, không dùng số robot thay thế.
- Xuất CSV và báo cáo lượng tạo, lượng tiêu, tồn kho giao dịch được trên người hoạt động, thời gian đạt trang bị, trung vị giá, khối lượng và mức tập trung tài sản. Khi chưa có thị trường, ghi rõ giá là kết quả giả lập theo mô hình. So sánh ít nhất ba phương án nguồn và chi phí tiêu. Chọn cấu hình dựa trên kết quả, phân tích ảnh hưởng người mới. Không hứa thị trường ổn định tuyệt đối.
- Cảnh báo thử nghiệm khi tồn kho trên người hoạt động tăng hơn 20% trong 7 ngày đồng thời giá trung vị giảm hơn 15% với đủ mẫu. Điều tra lỗi cấp thưởng và giao dịch bất thường trước khi chỉnh kinh tế. Ưu tiên thêm công thức tiêu tự nguyện, điều chỉnh từng biến, theo dõi rồi hoàn tác được. Không tự xóa vật phẩm hợp lệ hoặc đổi tỷ lệ âm thầm.

### 10 • Trao đổi trong game và chống nhân bản

Phát hành thử với giao dịch tắt mặc định. Xây trao đổi trực tiếp 1 đổi 1 trong cùng máy chủ sau khi chứng minh được an toàn dữ liệu và kiểm tra điều kiện nền tảng. Chỉ cho vật phẩm miễn phí có nguồn gốc hợp lệ trong danh sách cho phép. Chặn đồ khóa, mua trả phí, đang trang bị, ký gửi, tranh chấp và tài sản không rõ nguồn. Không dùng Robux, tiền thật, Discord hay liên kết ngoài để thanh toán hoặc xác nhận. Discord nếu có chỉ phục vụ cộng đồng theo quy định hiện hành. Chưa mở chợ toàn server. Nếu mở rộng sang vật phẩm trả phí trong tương lai, kiểm tra lại chính sách và quyền từng tài khoản qua PolicyService, từ chối nếu không xác định được.

1. Máy chủ cấp UUID duy nhất, lưu chủ sở hữu, nguồn gốc, phiên bản, trạng thái và lịch sử. Chọn một bản ghi có thẩm quyền cho mỗi vật phẩm. Kho hiển thị là chỉ mục có thể dựng lại. Kiểm tra quyền sử dụng theo bản ghi gốc. UUID tự nó không ngăn nhân bản.
2. Hiện hai món, Grade, đặc tính và cảnh báo rõ. Mọi thay đổi tăng phiên bản đề nghị và xóa xác nhận cũ. Cả hai kiểm tra lần cuối sau đếm ngược ngắn. Kiểm tra lại quyền sở hữu, dung lượng, phiên bản, khóa, giới hạn và quyền giao dịch ngay khi bắt đầu xử lý.
3. Tạo transactionId và ghi nhật ký bền vững PREPARING kèm hai chủ, hai vật phẩm và phiên bản mong đợi trước khi giữ bất cứ món nào. Khóa theo thứ tự UUID cố định bằng cập nhật có điều kiện. Mọi đường dùng, bán, chế tạo và chuyển món phải tôn trọng cùng khóa. Nếu chỉ giữ được một món, ghi quyết định ABORT trước khi trả khóa.
4. Khi cả hai món ở trạng thái giữ hợp lệ, ghi quyết định COMMIT duy nhất trên nhật ký bằng cập nhật có điều kiện. COMMIT và ABORT loại trừ nhau, bất biến sau khi ghi. Sau COMMIT, áp dụng từng lần đổi chủ theo transactionId, cập nhật chỉ mục và biên nhận, hoàn tất cả hai rồi mở quyền dùng. Sau ABORT chỉ hoàn trả món đang thuộc giao dịch đó. Đọc lại quyết định khi ghi bị timeout. Nếu chưa xác minh được, giữ trạng thái chờ và đối soát. Không giả định ghi nhiều khóa dữ liệu là nguyên tử.
5. Khôi phục giao dịch dang dở lúc đăng nhập, máy chủ khởi động và đối soát định kỳ. Thiết kế chỉ mục để tìm giao dịch chưa hoàn tất kể cả sau crash. Dùng khóa phiên có phiên bản chống máy chủ cũ ghi đè. Hết hạn khóa không tự tạo bản sao hoặc giải phóng món đã COMMIT. Có công tắc dừng giao dịch mới trong khi vẫn phục hồi giao dịch cũ.
6. Dùng cùng nguyên tắc xử lý lặp an toàn cho nhận thưởng, craft, tháo rã, hợp nhất, đổi mã, mua hàng và World Boss. Khóa thưởng theo trận, tài khoản và loại thưởng. Lưu kết quả rút để thử lại không rút món mới. Khi tải dữ liệu lỗi, chặn ghi và thử lại có giới hạn. Không ghi hồ sơ trắng đè hồ sơ thật.
7. Mô phỏng yêu cầu lặp, hai máy chủ cùng sửa, mất kết nối, ghi thành công nhưng mất phản hồi, đầy kho, đổi ghế, tắt máy chủ ở từng bước và phục hồi nhiều lần. Kiểm tra mỗi UUID chỉ có một chủ hợp lệ, không dùng được hai lần, tổng tài sản bảo toàn ngoại trừ nguồn tạo/tiêu có biên nhận. Cách ly sai lệch, ghi bằng chứng, hỗ trợ đối soát thủ công. Nếu thiếu bằng chứng an toàn thì giữ giao dịch tắt. Không cam kết loại bỏ 100% mọi lỗi.

### 11 • Kiến trúc và chất lượng kỹ thuật

- Tách Shared chứa kiểu dữ liệu, cấu hình, giao thức và máy trạng thái thuần. Server chứa dịch vụ trận, ghế lái, chiến đấu, AI, địa hình, hồ sơ, phần thưởng, kho và giao dịch. Client chứa đầu vào, dự đoán hình ảnh, camera, giao diện, âm thanh, hiệu ứng và replay. Đặt dữ liệu bí mật và quyền quyết định ở server. Tạo cấu trúc phù hợp dự án, tránh một script khổng lồ.
- Client gửi ý định. Server kiểm tra kiểu, số hữu hạn, quyền ghế, trạng thái, khoảng cách, hướng, nhịp lệnh, chi phí, thời gian hồi, mã trận và thứ tự lệnh. Server xác thực trúng đòn và kết quả. Không tin sát thương, vị trí bất thường, số dư hay vật phẩm do client khai. Phân tách va chạm gameplay đơn giản với mô hình hiển thị nhiều khớp. Kiểm tra quyền mô phỏng vật lý và đồng bộ khi đổi người lái.
- Hồ sơ có schemaVersion, migration thử trên dữ liệu mẫu, bản sao phục hồi, lưu định kỳ, kiểm soát ngân sách yêu cầu, retry có giãn cách và xử lý đóng máy chủ. Tách môi trường test khỏi dữ liệu thật. Có chế độ chơi tập không ghi tiến trình nếu dịch vụ lưu lỗi, thông báo rõ trước khi vào.
- Mục tiêu thử nghiệm 60 FPS trên PC tham chiếu và tối thiểu 30 FPS trên điện thoại tham chiếu. Ghi cấu hình, thời lượng, tải cảnh và thời gian khung hình p95. Thử 1, 2 và 4 robot với tối đa 8 pilot, độ trễ 50/150/250 ms và mất gói mô phỏng nếu công cụ hỗ trợ. Theo dõi CPU, bộ nhớ, mạng, hiệu ứng, số kết nối còn sót sau 10 trận. Dùng LOD, tái sử dụng hiệu ứng, giảm mưa, phản chiếu và mảnh vỡ trước khi giảm độ rõ của tín hiệu chiến đấu.
- Đo phễu từ vào game tới đòn đầu, đỡ đầu, kết thúc hướng dẫn, thắng trận đầu và tái đấu. Theo dõi tỷ lệ thắng Solo/Dual theo độ khó và kinh nghiệm, chênh lệch hoạt động giữa hai ghế, lý do rời, lỗi lưu, lạm phát, D1/D7/D30 khi có dữ liệu thật. Hạn chế thu thập dữ liệu, tránh lưu nội dung riêng tư. Dùng phản hồi thử nghiệm để điều chỉnh mục tiêu, không bịa số liệu giữ chân.

### 12 • Lộ trình triển khai và điều kiện chuyển mốc

| Mốc | Sản phẩm cần chạy được | Điều kiện nghiệm thu |
|---|---|---|
| P0 | Dự án, map thử, Vanguard và Razorback | Có thể lái, ra đòn, đỡ, nhận sát thương, thua và khởi động lại |
| P1 | Một thân máy Solo/Dual, Sync, nhiệt, năng lượng và khẩn cấp | Thử một và hai client, đổi ghế an toàn, rớt mạng vẫn chơi tiếp, không kẹt trạng thái |
| P2 | Cảng Đêm đủ 5 đợt, hai nhánh, ba loại quái, combo, replay | Hoàn thành cả hai nhánh, thử thắng và thua, kết thúc và tái đấu không cấp thưởng lặp |
| P3 | MVP có Hangar, ba robot, trang bị, chuyên môn, lưu và kinh tế | Người mới tự chơi được, hồ sơ phục hồi đúng, có báo cáo mô phỏng và kiểm tra thiết bị |
| P4 | Bảy loại nhiệm vụ, sáu hướng robot, tiến trình, đội nhóm, World Boss, giao dịch sau cờ tính năng | Có kiểm thử tải, sự cố, phục hồi và đối soát, từng tính năng chưa đạt giữ tắt |
| P5 | Bản ứng viên phát hành, hình ảnh và âm thanh hoàn thiện, hướng dẫn vận hành | Kiểm tra quyền tài sản, chính sách, hiệu năng, sao lưu, rollback và danh sách lỗi tồn đọng |

Chỉ chuyển trạng thái mốc sang đạt sau khi vượt các phép thử. Nếu thiếu công cụ kiểm chứng một mốc, đánh dấu chờ xác minh và tiếp tục các phần độc lập. Trước khi sản xuất hàng loạt, tổ chức thử với người mới khi có thể. Quan sát họ có nhận ra đòn sắp tới, hiểu nhiệm vụ từng ghế và muốn thử lại nhánh còn lại hay không. Không coi kiểm thử tự động là phản hồi người chơi.

### 13 • Bàn giao và tiếp tục phiên

Duy trì mã nguồn, cấu hình build, bản đồ, tài sản gốc, test và các tệp sau trong dự án.

- README.md hướng dẫn cài, chạy, dùng Studio, mở nhiều client, điều khiển và xử lý lỗi thường gặp.
- REQUIREMENTS.md và PROJECT_STATUS.md theo dõi phạm vi, phần đã chạy, phần chưa thử, lỗi chặn, phiên bản công cụ, lệnh tái hiện và bước tiếp theo.
- GAME_DESIGN.md, BALANCE.md, ASSETS.md lưu thiết kế, số liệu, lý do thay đổi và nguồn tài sản.
- TEST_REPORT.md, báo cáo kinh tế CSV, DATA_RECOVERY.md và RELEASE_CHECKLIST.md ghi kết quả thực đo, phục hồi, tắt tính năng và hoàn tác.
- Tạo build/TitanSync.rbxlx khi chuỗi công cụ hỗ trợ, kiểm tra build và mở thử nếu có Studio. Nếu không tạo được, cung cấp dự án nguồn có thể build cùng lệnh và lỗi cụ thể. Không tạo tệp giả bằng đổi đuôi.

Cuối mỗi phiên trả lời ngắn bằng tiếng Việt, nêu phần chơi được, đường dẫn tệp, cách chạy nhanh nhất, kiểm thử thực sự đã chạy, giới hạn và việc tiếp theo. Khi nhận lệnh tiếp tục, đọc trạng thái, đối chiếu mã thực tế và chạy lại phép thử gần nhất trước khi làm tiếp.

**Bắt đầu ngay.** Kiểm tra workspace và triển khai mốc chưa hoàn thành sớm nhất. Nếu dự án mới, ưu tiên cho người chơi bước một bước nặng, đỡ cú húc và đấm Razorback bật lùi trong một cảnh chạy được. Tiếp tục theo lộ trình trong phạm vi công cụ và quyền hiện có.
