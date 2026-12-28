# Đối chiếu 13 phần của MASTER_PROMPT.md
Đã thử Solo trong Studio trên Windows. Các phép thử khác xem TEST_REPORT.md. Dấu hiệu kiểm tra bên dưới chỉ áp dụng phần đã lập trình.

| Mục | Mốc và mã | Có trong bản này | Việc còn mở |
|---|---|---|---|
|01|P0 tools/build.py|Rojo, Git, Luau, lưu trạng thái|Đạt trên Windows, xem PROGRESS.md|
|02|P0 Port, Rig|Cảng và nhân vật gốc, đèn, cơ cấu và phong cách khối|Art pass, tỷ lệ so với người, âm thanh riêng|
|03|P2 Battle, Hud|5 đợt, 2 nhánh, radar, 3 điểm cứu, phòng tập, báo cáo. tests/sim. Nhịp trận 10–15 phút kiểm bằng tests/pacing (bot, chưa phải người)|Thử hướng dẫn người mới, dàn cảnh thay đổi trong 90 giây đầu và nhịp trận|
|04|P1 Host, Play, Reactor|Hai ghế, nối lại cùng server, điều khiển dự phòng, báo hiệu. tests/check và reports/drop-studio.txt|Ghép party theo mạng, AI ghế trống đầy đủ, đổi phím, thử tay cầm và điện thoại thật|
|05|P0–2 Rig, Effects, Battle|Chân hai đoạn, chuyển trọng tâm, khiên, phản công, giáp, trụ neo. Đệm lệnh, combo, poise, quái trượt đà khi húc hụt (tests/combat, enemy)|IK bề mặt dốc, khóa chân chính xác, sát thương theo mesh, drone, nhiều vật thể phá được, test camera|
|06|P2–3 Config, Hud, Reactor, Port|8 nhóm cơ chế dạng thử gồm nhiệt, ngập, 6 ô, 5 combo, biến cố, 4 chuyên môn, camera, replay. Chấn động Aerial Punisher, đánh đổi 4 chuyên môn, không ép phá đòn khi có sự cố (tests/combat, boss)|Highlights đã chấm pha hay (tests/highlights.luau), cần dựng cảnh riêng, thêm cảnh intro, tinh chỉnh cử động, xác nhận giờ chơi với người thật|
|07|P1 Reactor|Khẩn cấp một lần và khóa làm mát. tests/sim|Đã thử giữ/nhả trên hai client Studio tự động, xem reports/dual-studio.txt. Đã thử mất từng ghế trên bốn client Studio, xem reports/drop-studio.txt. Cần kiểm tra hai người và cảm ứng thật|
|08|P3–4 Config, Rig, Inventory, Season, Operations|6 biến thể, 3 quái, 7 nhiệm vụ dùng chung cảnh, số liệu Mastery/Bond/Codex và thử thách phiên. Đã có bóng tập đòn đỡ trượt gần nhất (tests/enemy, check); AI theo tests/enemy, boss theo tests/boss|Truyện Legacy, Codex đầy đủ, hangar đi bộ, bang hội, xếp hạng, sự kiện mùa và boss nhiều server thật|
|09|P3 Inventory, tools/economy.py|Tỷ lệ, thu hồi, chế tạo, màu trang bị, 216 dòng kịch bản. tests/ledger|Cần dữ liệu người thật, tối ưu nguồn tiêu, xử lý đầy kho dài hạn, giám sát giá thật|
|10|P4 Journal|Máy trạng thái độc lập có kiểm thử timeout. Không giao dịch runtime|Kho UUID chung, giao diện hai bên, xác nhận và hủy, kho lưu bền, kiểm thử đồng thời, điều kiện nền tảng|
|11|P3–5 Host, Profiles, Operations|Server kiểm tra ý định, giới hạn tần suất, client Lite và đếm sự kiện cơ bản|Đo FPS p95, mạng, bộ nhớ, D1/7/30, phiên dữ liệu có khóa, migration, bản dịch Anh, kiểm tra kiểu Roblox|
|12|P0–5 reports/tests.txt|Mô phỏng CLI, Lune và kiểm tra xuất bản cục bộ|Nghiệm thu Studio từng mốc và QA chính thức|
|13|P5 README, NEXT_SESSION, reports|Mã, build, tài liệu, test, Git bundle|Phát hành sau khi có phép và vượt kiểm tra|
