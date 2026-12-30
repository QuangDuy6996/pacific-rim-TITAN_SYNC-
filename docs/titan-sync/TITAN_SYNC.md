
# Đặc tả dự án TITAN SYNC

Nhóm hai người • Bản 1.1 • Game đang ở Alpha 0.9.x • Chủ dự án Duy Quang

TITAN SYNC là game hành động PvE trên Roblox. Một hoặc hai phi công điều khiển chung một robot khổng lồ để chống Kaiju, bảo vệ công trình và cứu hộ. Kỹ năng cốt lõi là đọc đòn, điều phối năng lượng và phối hợp đúng thời điểm.

## 01   Phạm vi bản chơi thử kín

Đề xuất lấy nhiệm vụ Cảng Đêm tại Thượng Hải làm trận chuẩn. Người mới phải tự đi được từ chọn máy đến nhận thưởng và tái đấu. Đội phát triển dùng cùng một trận để so sánh các bản sửa.

|Mức|Phạm vi nghiệm thu|
|---|---|
|Bắt buộc|Một trận Solo và một trận Dual hoàn chỉnh. Có thể thắng, thua, mất kết nối và chơi lại an toàn. Robot và Kaiju phải hiện đúng.|
|Tiếp theo|Mở rộng sang Hạ Long và New York sau khi kiểm tra nước, địa hình, bộ nhớ và điểm xuất hiện.|
|Chờ tích hợp|Hong Kong, các tuyến phố mở rộng và biến thể thời tiết. Chỉ đưa vào danh sách chọn khi chạy được với hệ thống chiến đấu.|

## 02   Cách đọc và tình trạng kiểm thử

Cấu hình là dữ liệu đã thấy trong mã nguồn. Bản thử là tính năng có bản dựng hoặc mô phỏng riêng. Yêu cầu là hành vi cần nghiệm thu trong game. Các mục tiêu Closed Beta trong tài liệu này là đề xuất để chủ dự án duyệt.

Theo báo cáo của nhóm gameplay, hai ca mất ghế trái và phải khi giữ G đã chạy trong Studio. Mất mạng giữa lúc ghì và 19 ca từ chối dữ liệu thưởng sai mới được kiểm tra bằng mô phỏng. Khi đổi bản dựng, cần chạy lại các ca liên quan.

## 03   Điều kiện để mời người chơi

Phải có bản dựng xác định được mã commit, bằng chứng chơi thật trên cùng bản dựng và danh sách lỗi còn mở. Chặn mời thử nếu mất dữ liệu, nhân đôi thưởng, kẹt trận, mất điều khiển hoặc dùng tài sản chưa được duyệt cho phạm vi thử.

---

# Từ kho máy đến tái đấu

Mỗi bước cần có dấu hiệu để người chơi biết mình đang ở đâu, hành động tiếp theo là gì và cách trở lại khi có lỗi.

## 04   Luồng chơi và tiêu chí nghiệm thu

|Mã và bước|Hành vi yêu cầu và cách kiểm tra|
|---|---|
|F01  Chuẩn bị|Chọn khung, trang bị, nhiệm vụ, độ khó và Solo hoặc Dual. Hiển thị tải trọng, khả năng của máy và lý do nếu chưa thể xuất kích.|
|F02  Ghép trận|Máy chủ xác nhận đội, ghế và cấu hình. Hai phi công nhìn thấy cùng lựa chọn. Nếu thiếu người, cho phép chờ, hủy hoặc chuyển Solo theo quy tắc của trận.|
|F03  Khởi động|Khóa chân phi công, nối bộ điều khiển, kích hoạt nguồn và thu giàn bảo trì. Mỗi khung có một dấu hiệu khởi động riêng.|
|F04  Vận chuyển|Cửa mái mở, cáp căng trước khi chân rời bệ. Trực thăng đưa máy qua mái và thả xuống chiến trường. Bỏ qua cảnh vẫn trả đúng camera và quyền điều khiển.|
|F05  Giao chiến|Hiển thị mục tiêu, cảnh báo, giáp và tài nguyên. Trúng đòn phải khớp điểm tiếp xúc. Máy chủ xác nhận kết quả và điều kiện kết thúc.|
|F06  Trở về|Giữ ảnh chụp trạng thái hư hại cuối trận. Chỉ sửa đúng bộ phận hỏng. Mở lại kết quả hoặc kết nối lại không được cộng thưởng lần hai.|
|F07  Tái đấu|Xóa hiệu ứng, mục tiêu và liên kết điều khiển cũ. Bắt đầu trận kế tiếp với đúng robot, nhiệm vụ, camera và số dư.|

## 05   Phối hợp hai phi công

Cấu hình phân nhóm bên trái gồm đỡ, lướt, tay trái và ghìm. Bên phải gồm tay phải, pháo, kéo, kết liễu và chọn mục tiêu. Kiểm tra hai máy khách không cùng sở hữu một ghế. Nếu một người rời khi giữ G, đang vật hoặc đang bay, giải phóng thao tác và thông báo quyền điều khiển còn lại.

---

# Khung máy và nhiệm vụ

Các chỉ số dưới đây lấy từ Config.luau của nhánh gameplay Alpha 0.9.0. Tốc độ là giá trị cấu hình, có thể khác vận tốc đo được khi tăng tốc, bị thương hoặc ở dưới nước.

## 06   Sáu khung điều khiển

|Khung|HP|Tốc độ|Vũ khí|
|---|---|---|---|
|Vanguard MK I|520|30|Plasma|
|Striker MK III|390|39|Arc|
|Bastion MK IV|670|23|Missile|
|Meridian MK V|420|25|Rail|
|Halo MK VI|475|31|Pulse|
|Anchor MK VII|560|27|Tether|

Sáu lựa chọn trong cấu hình chưa chứng minh có sáu model riêng. Khi nghiệm thu, đối chiếu tên khung trong kho với ngoại hình, vũ khí và động tác trong trận.

## 07   Chín chế độ và bản đồ mặc định

|Chế độ|Bản đồ|Mục tiêu|
|---|---|---|
|Cảng Đêm|Thượng Hải|Giữ cảng, chọn nguồn điện, hạ Leviathan.|
|Elimination|Thượng Hải|Diệt hết mục tiêu trước khi hết giờ.|
|Defense|Hạ Long|Giữ lõi trên 35% đến hết trận.|
|Rescue|Thượng Hải|Đến các điểm cứu hộ trước khi hạ trùm.|
|Escort|Thượng Hải|Theo đoàn xe đến cửa thoát.|
|Survival|New York|Trụ đến khi tiếp viện tới.|
|Hunt|Hạ Long|Phá giáp ba lần và hạ trùm.|
|Containment|Thượng Hải|Giữ quái xa lõi để tránh vỡ đê.|
|Tập phản đòn|Thượng Hải|Tập đỡ đúng nhịp, không nhận thưởng.|

Ba độ khó gồm Thường, Khó và Ác mộng. Ba đối thủ trong cấu hình là Razorback, Venomjaw và Leviathan.

---

# Chiến đấu và môi trường

## 08   Cảm giác điều khiển

Robot phải phản hồi ngay khi nhận lệnh. Khối lượng thể hiện qua chuyển trọng tâm, độ trễ của thân trên và quãng phanh. Khi đổi hướng, chân trụ bám mặt đất và hông xoay trước vai. Không làm chậm đồng loạt mọi động tác.

|Mã|Yêu cầu|Cách nghiệm thu|
|---|---|---|
|C01|Đòn đánh có lấy đà, tiếp xúc và hồi đòn.|Quay chậm đấm trúng, hụt và bị đỡ. Mỗi đòn chỉ tính sát thương đúng số lần thiết kế.|
|C02|Hai bên có thể ghìm, vật, ném và thoát giữ.|Ngắt kết nối ở từng pha. Không để đối thủ treo, xuyên nền hoặc mất điều khiển.|
|C03|Hư hại đúng tay, chân, giáp hoặc nguồn.|So sánh bộ phận bị đánh, chức năng suy giảm và cảnh sửa sau trận. Khi lắp giáp, cáp chịu tải trước khi nhả chốt.|
|C04|Đòn nguy hiểm có tín hiệu rõ.|Kiểm tra cảnh báo, thời điểm đỡ và thời điểm chạm ở hai máy khách. Hiển thị cả chữ hoặc biểu tượng bên cạnh màu.|

## 09   Bốn môi trường mục tiêu

Thượng Hải cần tuyến giao chiến từ cảng đến phố cao tầng. New York cần giao lộ, hẻm và mặt tiền dễ nhận diện. Hong Kong cần phố dày đặc, địa hình dốc và cảng đêm. Giữ tầm nhìn đủ để đọc đòn giữa các công trình.

Tại Hạ Long, mục tiêu ở vùng giao chiến sâu là nước ngập 45–55% chiều cao đứng của từng thực thể. Đo từ chân đến mặt nước, chia cho chiều cao đứng. Ghi ngoại lệ khi hai thực thể chênh kích thước. Bước đi, ngã và thả từ trên cao phải tạo ba mức sóng khác nhau.

## 10   Phá hủy theo vị trí

Chạm nhẹ vào cột đèn không được làm sập nhà. Khi đánh tầng tám, kiểm tra kính và mặt tiền tầng đó trước. Chỉ sập khi kết cấu mất khả năng đỡ. Hai máy khách phải thống nhất vật cản còn tồn tại sau va chạm.

---

# Tích hợp và kiểm thử

## 11   Trách nhiệm kỹ thuật

Máy chủ Luau quản lý ghế, trận đấu, sát thương, phần thưởng và dữ liệu phi công. Máy khách dựng hình, điều khiển camera, HUD và hiệu ứng. Blender là nguồn nội dung 3D. Công cụ Python và Luau phục vụ chuyển đổi, đóng gói và kiểm thử.

CombatWorld gửi sự kiện sang WorldCombatContract090. Khi thêm tương tác, ghi rõ mã sự kiện, thời điểm, vị trí, hướng lực và thực thể liên quan. Phát lại cùng mã không được gây phá hủy lần hai.

## 12   Kiểm tra trước khi gộp

|Ca thử|Bằng chứng cần giữ|
|---|---|
|Q01  Bản dựng|Ghi mã commit của gameplay và môi trường, tệp place, chế độ đồ họa, máy thử và ngày chạy. Phân biệt ảnh Blender, bản QA và trận tích hợp.|
|Q02  Bộ nhớ|Chạy Hunter và Leatherback tại Thượng Hải. Kiểm tra từng actor thật sự hiện ra, kể cả sau tái đấu. Lưu log lỗi cấp phát dù tổng kết ghi missing none.|
|Q03  Công trình|Đổi New York và Thượng Hải 30 lượt. Đối chiếu đủ 7 và 6 cụm tương ứng. Ghi riêng mesh thật, bản xem thử, model thay thế và vật liệu tải lỗi.|
|Q04  Hiệu năng|Đo thời gian khung hình p50, p95 và bộ nhớ trước, trong, sau trận. Mục tiêu đề xuất cho Lite là p95 dưới 33,3 ms trên máy thử đã ghi cấu hình.|
|Q05  Phần thưởng|Mô phỏng ghi thành công rồi mất phản hồi, gửi lại, tranh phiên, dữ liệu âm và NaN. Chỉ ghi thưởng một lần. Số dư phải giữ nguyên khi đầu vào sai.|

## 13   Bàn giao cho người mới

Nhóm có hai người. Duy Quang nhận bản sửa và quyết định gộp mã. Thành viên mới phụ trách giao diện máy khách và bằng chứng chơi thử. Xem mục 14–18 để nhận việc.

Nguồn đối chiếu gồm MASTER_PROMPT V4.0, Config.luau và báo cáo gameplay tại mốc Claude 8833451, GEMINI_HANDOFF091 tại 70b7b99 và các checkpoint AI_SHARED. Hai mốc thuộc hai nhánh riêng. Chưa xác nhận một bản phát hành chung.

---

# Phân công nhóm hai người

## 14   Duy Quang phụ trách sản phẩm và tích hợp

Duy Quang chốt ưu tiên, cấp bản chơi thử kèm mã commit, chọn nhánh nền và duyệt thay đổi. Bạn phụ trách phần máy chủ, luật chiến đấu, robot, môi trường, lưu dữ liệu và quyền sử dụng tài sản. Bạn quyết định gộp mã và phát hành.

Đầu mỗi đợt, gửi cho thành viên mới tên nhánh, mã commit, cách mở bản chơi và một tình huống muốn cải thiện. Cuối đợt, kiểm tra lại trên bản tích hợp và ghi quyết định nhận hoặc trả kèm lý do.

## 15   Thành viên mới phụ trách trải nghiệm người chơi

Bạn sở hữu luồng hướng dẫn, tính dễ đọc của HUD và kiểm thử hồi quy trên máy khách. Bạn được đề xuất, lập trình và kiểm thử thay đổi giao diện trong nhánh riêng. Mục tiêu đầu tiên là giúp người chơi mới hiểu đòn Rush và đỡ đúng lúc mà không cần người khác chỉ.

|Phạm vi|Quyền quyết định|
|---|---|
|Tự thực hiện|Đọc mã, tái hiện lỗi, tạo ca thử, điều chỉnh bố cục và lời nhắc trong module HUD đã thống nhất. Gửi bản sửa kèm ảnh trước và sau.|
|Phối hợp|Nếu thiếu dữ liệu đòn đánh, gửi Duy Quang ví dụ trạng thái cần thêm. Không tự đổi thời điểm trúng đòn, luật sát thương, lưu dữ liệu hoặc giao thức mạng.|
|Cùng kiểm tra|Duy Quang mở trận Dual. Thành viên mới vào ghế còn lại, ghi hình, sau đó đổi ghế. Cả hai đối chiếu camera, trạng thái điều khiển và kết quả trận.|

## 16   Cách dùng Astra

Giao Astra đọc luồng dữ liệu từ trạng thái trận đến HUD, viết test từ ca lỗi và so sánh hai phiên bản giao diện. Khi có công cụ đọc video, yêu cầu chỉ ra mốc hình cụ thể. Người phụ trách phải xem lại trong Studio và kiểm tra phần mã thay đổi trước khi gửi. AI là công cụ hỗ trợ của hai thành viên.

---

# Đợt làm việc đầu tiên

## 17   Nhận đúng bản và bắt đầu

Nhánh tài liệu không kèm bản tích hợp Alpha 0.9.x. Duy Quang gửi bản thử và mã nguồn tương ứng. Thành viên mới so sánh mã commit trước khi sửa. Nếu chỉ có tệp chơi, tiếp tục ghi nhận trải nghiệm và chờ đúng mã nguồn để lập trình.

|Mã|Việc làm và đầu ra|
|---|---|
|UX01|Chơi Solo Cảng Đêm lần đầu, không xem hướng dẫn bên ngoài. Ghi thời gian từ kho đến xuất kích, lần đầu thấy Rush và lúc hiểu cách đỡ. Nộp clip hoặc ảnh có mốc thời gian.|
|UX02|Tạo nhánh feature/hud-rush từ mốc đã nhận. Tìm nơi vẽ cảnh báo trong Hud.luau hoặc module tương đương. Dùng dữ liệu sẵn có để hiện hành động đỡ, phím phù hợp và thời điểm. Xóa cảnh báo khi hủy đòn hoặc kết thúc trận.|
|UX03|So sánh cùng tình huống ở 1366 × 768 và 844 × 390. Kiểm tra khi trúng, đỡ, hủy đòn và tái đấu. Không che tâm ngắm, không tràn chữ, không để cảnh báo cũ sang trận mới.|
|UX04|Cùng Duy Quang kiểm tra mất ghế khi giữ G và khi ghì. Ghi trạng thái của cả hai máy khách trước và sau. Nếu thiếu máy thứ hai, đánh dấu Bị chặn và ghi rõ điều kiện còn thiếu.|

## 18   Bàn giao và duyệt

Mỗi bản sửa chỉ xử lý một vấn đề. Gửi yêu cầu gộp mã kèm mã ca thử, commit nền, tệp đã sửa, ảnh trước và sau, kết quả theo từng độ phân giải và lỗi còn mở. Dùng MAU_BAO_LOI.md trong cùng thư mục. Không đưa video thô hoặc thông tin tài khoản vào Git.

Duy Quang chỉ duyệt UX02 khi lời nhắc khớp trạng thái thật và không làm thay đổi cửa sổ đỡ đòn. Nếu UX04 phát hiện kẹt điều khiển, ưu tiên sửa lỗi đó trước khi mở rộng HUD.
