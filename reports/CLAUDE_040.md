# Claude • Alpha 0.4.0 • Cảng Đêm phía máy chủ
Nền 8cceb9f (fast-forward). Commit: bdac2e8 (mốc 1), a82b97f (mốc 2). Chỉ sửa Battle.luau, Enemy.luau, tests/harbor040.luau. Mọi kết quả là mô phỏng Luau/Lune, **chưa thử Studio**.

## Mốc 1 • 90 giây đầu
- **Che đòn trượt:** đã đúng sẵn. Mỗi máy được che một lần với quái đầu tiên, quái đánh tiếp nên có cơ hội thử lại, kể cả khi bù trễ 150 ms.
- **Trụ neo, lỗi đã sửa:** +75 bị nhân theo sức mạnh khung và nhát chém thứ hai. Striker nhận 103. Giờ mọi khung nhận đúng 75, một lần mỗi trụ.
- **Đoàn xe, mới, chỉ nhiệm vụ 1:** khoảng giây 45 quái bỏ người chơi, chạy ra chặn đầu xe. Một lần mỗi trận, không cộng `s.bonus`, không đổi phần thưởng.

| s.convoy.state | Khi nào | Kết quả |
|---|---|---|
| Wait | Chưa tới lúc | – |
| Come | Quái đang chạy ra đường xe, tối đa 9 giây | – |
| Threat | Quái đang chặn xe, 12 giây tới `untilAt` | – |
| Saved | Đấm/kéo quái ra khỏi 34 studs, hạ quái, hoặc đã chặn nó tới hết giờ | +45 HP, +25 pin cho máy còn sống |
| Pin | Dồn quái vào trụ trong lúc Come/Threat | +75 sát thương và choáng của trụ, không thêm thưởng xe |
| Hit | Hết giờ mà quái còn cạnh xe | Xe dừng 6 giây, trận tiếp tục |
| Idle | Không ai can thiệp, quái không tới | Không có gì |

Escort, phòng tập và nhiệm vụ khác có `s.convoy = nil`, đường xe như cũ.

**Cho Gemini:** `s.convoy` là trường mới, tự đi theo `Frame.s`; không thêm RemoteEvent hay lệnh. Luôn kiểm `nil`. Come: chỉ dấu tới `(s.convoy.x, s.convoy.z)`. Threat: đếm ngược `untilAt - s.t`, hai lựa chọn "đẩy ra xa" và "dồn vào trụ" (`s.pins`). Kết quả lóe một lần khi state đổi. Thông báo chữ đã có qua `s.notice`.

## Mốc 2 • Bỏ phiếu và kết thúc
Không thấy lỗi, không sửa mã. Đã thử: 12 giây, một phiếu mỗi pilot và phiếu cuối có hiệu lực, hòa hoặc im lặng về Pump, phiếu sau giờ và người lạ bị từ chối, mất ghế rồi quay lại vẫn một phiếu, Rail bắn một lần và chỉ vào boss, hai nhánh nhận cùng CR/phế liệu/lượt rút, ba kiểu thua, cứu hộ 15 giây, trận trọn vẹn cho từng nhánh, tái đấu sạch trạng thái.

## Mốc 3 • Hồi quy
- `tools/build.py` đạt sau mốc 1; sau đó chỉ thêm bài thử. pacing, stories, squad, combat, boss, missions, harbor040 chạy riêng đều đạt.
- Cố ý phá 8 chốt trong bản sao: harbor040 bắt được cả 8.
- Nhịp trận trung vị (bot): mới 982 giây, 23/24 thắng; thường 716 giây; giỏi 510 giây. Trước đó 997 / 730 / 504 giây.

## Mốc 4 • Pháo ray và bộ đếm giáp (Codex tái hiện)
- Lỗi: Rail xóa giáp boss mà không cộng `s.breaks`, nên Hunt có thể thua dù giáp đã vỡ.
- Sửa ở `B.rail`: mỗi mảng còn trên 0 trước khi bắn cộng một vào `s.breaks`. Không cộng `breaks` cá nhân, không đổi sát thương 16%, 12 giây mở lõi hay `s.bonus`.
- Bài thử: giáp nguyên, trầy còn dưới 1 điểm, vỡ một, hai và cả ba mảng, bấm hai lần, phát bắn bị từ chối, Hunt thắng được ở nhánh Rail, giáp mọc lại ở pha mới chưa bị tính trước. Bài thử báo lỗi trước khi sửa, đạt sau khi sửa. tools/build.py đạt.
- Hệ quả hiển thị: `s.breaks` tăng nên client tự phát hiệu ứng vỡ giáp có sẵn khi bắn Rail. Cần nhìn lại trong Studio.

## Cần Codex
1. Thêm `harbor040` vào danh sách `suites` của tools/build.py (tôi không sửa tệp này).
2. build/TitanSync.rbxlx và reports/tests.txt có đổi khi build. Tôi đã trả về bản 0.3.0 đã commit, **nên file place trong nhánh chưa chứa mã mới**. Cần build lại sau khi gộp.
3. Lỗi Hunt + Rail đã sửa, xem mốc 4.

## Cần thử trong Studio
- Giây 45–70: quái chạy ra đường có dễ hiểu không, có kẹt cạnh xe, trụ hoặc tường không.
- Tự chọn được hướng đẩy: ra xa xe và vào hai trụ phía nam (±62, 55). Đẩy về nam gần lõi có gây tụt lõi khó chịu không.
- Dual: Left đấm đẩy, Right đấm/kéo, cả hai thấy cùng kết quả.
- Xe dừng 6 giây khi trúng đòn nhìn có rõ không.
- Bỏ phiếu với hai client thật, một người rớt mạng giữa 12 giây rồi vào lại. Hai lượt Pump và Rail từ đầu tới thưởng và tái đấu.
- Chưa thử: người mới thật, cảm ứng, tay cầm, mạng yếu thật.
