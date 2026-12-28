# Cân bằng thử nghiệm
Thông số chính ở Config, Battle, Reactor và Inventory. Tăng độ bền từ đối thủ thứ hai lên ×1,9 trong Cảng Đêm sau khi bot hoàn thành quá nhanh. Không áp dụng tăng cho phòng tập. Tăng theo số thân máy, không theo số ghế. Tốc độ người chơi thật cần đo lại. Ghế Right chọn màu của máy Dual. Màu chỉ thay đổi đèn, không tăng sức mạnh.

Mỗi người đủ đóng góp nhận một lần, không tính số ghế trống. Thắng 120 CR + thưởng mục tiêu phụ có trần theo nhiệm vụ và độ khó (xem cuối tệp), 12 phế liệu, một lượt màu. Thua nhận 20 CR và 3 phế liệu nếu đủ điều kiện. Đủ 3 thắng trong tuần nhận thêm 25 phế liệu. Tháo rã nhận 3 × bậc. Chế tạo Rare A tốn 120 CR và 45 phế liệu. Hợp nhất ba món cùng độ hiếm tốn 90 CR, đầu ra khóa và tối đa Legendary. Tăng Grade có trần 180 CR. Chưa bật tiền thật hoặc giao dịch.

## Kiểm tra xác suất
Riftborn 5/10.000. S+ 2/100 và đặc tính 5/100 độc lập. Giao ba điều kiện là 1 trên 2 triệu, không phải cơ chế đảm bảo. Kỳ vọng 25 Riftborn trên 50.000 lượt. Ba mẫu NumPy cho 28, 31 và 19. Bài kiểm tra Luau kiểm tra cả hai đầu mọi khoảng xác suất thực.

## Mô hình nguồn cung
Xem reports/economy.csv. 3 quy mô DAU × 3 seed × 3 kịch bản tiêu × 4 tình huống × 2 mốc = 216 dòng. Giả định nhóm mới/thường/chơi nhiều 45/45/10%, số trận mỗi ngày 1/3/8, tỷ lệ thắng 42/62/79%. Tổng theo DAU ổn định. Mẫu cá nhân giả định 6% nghỉ ngày, theo dõi tối đa 5.000 người đại diện. Kịch bản double tăng gấp đôi lượt, slump giảm nửa nhu cầu, hoard còn 25%. Giả lập chỉ đo độ nhạy, không mô phỏng sổ lệnh hay toàn bộ lựa chọn craft. Chỉ số giá là đại lượng quy ước theo cung và nhu cầu. Chưa có giá giao dịch thật.

Với 10.000 DAU, seed 17, điều kiện thường ngày 90, kịch bản tiêu thấp / vừa / cao cho tồn kho mỗi người 7,125 / 3,676 / 2,152 và dư CR toàn hệ thống khoảng 112,69 / 51,55 / 0 triệu. Chọn mức vừa để thử kín. Dư CR vẫn dương nên thử thêm tùy chỉnh sơn hấp dẫn trước khi tăng phí. Mức cao hút cạn CR theo giả định. Không bật chợ. Khi đủ mẫu trong tương lai, cảnh báo nếu tồn kho/người tăng trên 20% và giá trung vị giảm trên 15% trong 7 ngày. Điều tra nguồn bất thường trước khi đổi giá.

## Cảm giác chiến đấu (Config.tune.fight)
- Đệm lệnh 0,25 giây ở cuối hồi đòn. Trong hitstun (0,3 giây) lệnh được giữ suốt thời gian khựng.
- Chuỗi Trái → Phải → Trái trong 0,6 giây: đòn hai nhanh hơn (×0,82), đòn ba mạnh ×1,65, thêm 3 nhiệt, 4 Sync và 0,14 giây hồi.
- Đỡ trước mốc commit (55% thời gian vung) hủy đòn. Sau mốc đó khiên được xếp hàng. Pháo không hạ khiên. Lướt cắt được hồi đòn, không cắt đòn đã commit.
- Đòn nặng không đỡ đẩy lùi 6 studs và khựng 0,3 giây. Đỡ thường chỉ bị đẩy 3 studs.
- Parry hồi 10 pin, giảm 8 nhiệt, +35 poise. Né hoàn hảo hồi 10 pin, +5 Sync, bỏ phần hồi lướt và mở cửa sổ phản công 0,9 giây. Cửa sổ Counter Launch tính lúc bấm.
- Poise đầy thì quái loạng choạng, cắt đòn đang vung. Boss khó ghìm hơn (thời gian ×0,5, miễn khống chế 5 giây).

## AI quái (Config.tune.ai, C.foes, C.attacks)
- Chọn mục tiêu mỗi 0,5 giây theo sát thương gây ra, khoảng cách, máy yếu máu, có độ bám mục tiêu cũ. Mỗi đòn nhắm vào một máy làm máy đó bớt hấp dẫn một thời gian, nên bốn máy ngang nhau bị đánh gần đều.
- Razorback húc hụt vào trụ neo: vỡ trụ, −75 HP, choáng 1,6 giây. Quái đang lấy đà húc bị đẩy 35%.
- Elimination giới hạn 660 giây. Số liệu ở reports/CLAUDE_BALANCE040.md.
- Mỗi quái có ít nhất hai đòn (húc/cắn, nhổ/quật, húc/đuôi/đập). Không lặp một đòn quá hai lần. Mọi đòn báo trước ít nhất 1,15 giây ở mức Thường, không bao giờ dưới 1,1 giây ở mức khó hơn (C.windFloor).
- Né nhảy: chỉ phản ứng với cú đấm đã hiện 0,2 giây, tối đa một lần mỗi 5 giây, tỷ lệ tăng nhẹ nếu người chơi đấm lặp. Ghìm và đấm thứ hai trong chuỗi khó né.
- Dưới 30% HP quái thường lùi một lần trong 2 giây. Bị kéo chạy quá 2,5 giây thì tăng tốc, quá 5 giây không đánh được thì húc từ xa.
- Quái mở đầu và phòng tập không né, không lùi, chỉ dùng đòn cơ bản để giữ bài học đỡ.

## Boss Leviathan • Kẻ Gác Khe Nứt (Config.boss)
- Ba pha ở 100%, 70%, 35%. Đổi pha: gầm 1,4 giây, hủy đòn đang vung. Giáp mọc lại, bộ phận đã phá chỉ còn một nửa.
- Khe Nứt Nghiền từ pha 2 (mỗi đòn thứ ba, pha 3 mỗi đòn thứ hai). Báo trước 2,8 giây, lõi lộ 1,4 giây cuối. Ghìm, parry và poise không cắt được.
- Phá đòn: bắn pháo, đấm phải hoặc Burst trúng lõi đang lộ, đồng thời có khiên trong vòng nổ. Thưởng: hủy đòn, choáng 3 giây, mở lõi 6 giây, trừ 4% HP. Dual bắt buộc hai ghế. Solo bấm Q và E. Đi ra khỏi vòng là phương án an toàn, không có thưởng.
- HP gốc 3400 → 3800 để bù giáp mọc yếu và thưởng phá đòn. Trận của bot mô phỏng 417–642 giây, vẫn dưới mục tiêu 600–900 giây của MASTER_PROMPT (trước đợt này là 490–685).

## Nhịp trận 10–15 phút (đo bằng tests/bots.luau, Solo, 6 khung)
| Hồ sơ bot | Trung vị trước | Trung vị sau | Thắng trước → sau |
|---|---|---|---|
| Mới (đỡ 55%, đánh 1,7 giây/lần) | 648 giây | 987 giây (16 phút) | 19/48 → 24/24 |
| Thường (đỡ 80%, đánh 1 giây/lần) | 477 giây | 716 giây (12 phút) | 48/48 → 24/24 |
| Giỏi (đỡ 95%, combo) | 336 giây | 513 giây (8,5 phút) | 48/48 → 24/24 |

Đổi: hpScale 1,9 → 2,7, boss 3800 → 5000, sát thương quái ×0,6, sang đợt sửa 35% máy (tối thiểu 56), sự cố 87 → 120 giây, giới hạn 900 → 1200 giây. Quái đầu tiên vẫn 570 HP nhưng cũng đánh nhẹ hơn. Cột "trước" đo khi bot chưa làm mục tiêu phụ nên tỷ lệ thắng của người mới không so sánh trực tiếp. Đây là mô hình bot, cần người chơi thật xác nhận.

## Đánh đổi chuyên môn (C.skills)
- Assault: +20% sát thương 7 giây, nhận thêm 15%. Defensive: nhận bớt 45% trong 9 giây, gây bớt 15%. Tactical: mở lõi 6 giây, tốn 20 pin. Technical: hạ 30 nhiệt và hồi 55 HP, hồi chiêu 30 giây thay vì 24.

## Độ khó và mục tiêu phụ (C.tiers, C.missions)
| Mức | HP quái | Sát thương | Báo đòn | Nhịp sự cố | Trần thưởng | Bot mới / thường / giỏi thắng |
|---|---|---|---|---|---|---|
| Thường | ×1 | ×1 | ×1 | ×1 | ×1 | 12/12 • 12/12 • 12/12 |
| Khó | ×1,15 | ×1,35 | ×0,92 | ×0,9 | ×1,5 | 8/12 • 12/12 • 12/12 |
| Ác mộng | ×1,3 | ×1,75 | ×0,85 | ×0,8 | ×2 | 0/12 • 12/12 • 12/12 |

- Độ khó chỉ nâng trần CR, không thêm lượt rút màu. Phòng tập không có độ khó. Mỗi nhiệm vụ có một mục tiêu phụ (+2 thưởng), một biến thể địa hình (trụ neo, ngập hai rìa, mất điện đầu trận) và trần riêng 30–45 CR. Hỏng mục tiêu phụ không làm thua.
- Trần cao nhất là 90 CR (Containment, Ác mộng). tools/economy.py chưa tính phần thưởng này, chỉ tính 120 CR mỗi trận thắng, nên nguồn CR thật sẽ cao hơn mô hình. Cần đưa vào mô hình trước khi chỉnh kinh tế.

## Vũ khí riêng (C.arms)
- Striker song đao: mỗi cú đấm chém hai nhát. Nhát sau 0,14 giây, đủ lực vào chỗ vỡ giáp, chỉ 40% vào giáp còn nguyên. Giơ khiên hoặc ra khỏi tầm thì mất nhát sau. Thời gian trận của bot gần như giữ nguyên (813/517/401 → 770/502/394 giây).
- Bastion khiên tên lửa: pháo bay tới sau 0,2–0,6 giây, nhắm chỗ quái đứng lúc bắn nên quái lặn hoặc chạy xa 20 studs thì trượt. Đỡ mỗi đòn nặng nạp thêm một quả, tối đa ba. Bot nhanh hơn khoảng 2–4%. Shield Break tính lúc phóng.

## Bù trễ (T.lag)
- Máy chủ tự đo ping, cộng 0,04 giây tuổi khung hình, trần 0,15 giây. Không tin đồng hồ client. Đòn trúng máy chưa đỡ được giữ lại đúng bằng độ trễ đó để chờ lệnh đang trên đường. Cửa sổ Parry vẫn là 0,45 giây trên màn hình người chơi. Các cửa sổ combo được cộng cùng mức.
- tests/latency (mô phỏng): Parry giữ được ở 50 / 150 / 250 ms kèm dao động là 100 / 98 / 68%, không bù là 81 / 46 / 15%.
