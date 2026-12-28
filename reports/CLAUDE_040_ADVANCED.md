# Claude • Alpha 0.4.0 • Gameplay nâng cao
Nền 14bfdd3 (bản sửa pháo ray Hunt giữ nguyên, harbor040 vẫn đạt). Commit: 729219c, 78641f9, 71aae2e và các commit nối tiếp trên ai/claude.
Mọi kết quả là mô phỏng Luau/Lune trên máy. **Chưa thử Studio, mạng thật hay người chơi thật.**
Tệp này gộp phần chiến đấu, AI, hai ghế, stress và lỗi. Số liệu cân bằng ở CLAUDE_BALANCE040.md, dữ liệu client ở CLAUDE_CLIENT_CONTRACT040.md.

## 1. Đánh giá hiện trạng so với MASTER_PROMPT
| Phần | Trạng thái | Ghi chú |
|---|---|---|
| Vòng chiến đấu, trạng thái, bộ đệm | Hoàn thành | 10 trạng thái × 9 lệnh có bài thử |
| Chuỗi, ghìm, phản công, phá giáp | Hoàn thành | Đòn kết chuỗi trước đây không có giá trị, đã sửa |
| Đỡ, parry, né hoàn hảo, báo đòn | Hoàn thành | Đỡ mãi gặp Shock, né vào chỗ trống không được thưởng |
| Hư hại tay, chân, ngực | Hoàn thành | Tay <30: lực ×0,76. Chân <25: chậm ×0,6, không lướt. Ngực <30: nguội chậm ×0,62. H sửa được |
| Lò phản ứng, khẩn cấp | Hoàn thành | Không đổi giao thức G |
| Hai ghế, rời trận, vào lại | Hoàn thành ở mức mô phỏng | Cần thử mạng thật |
| AI quái | Hoàn thành | Đã sửa việc chỉ nhắm một máy |
| Boss ba pha | Hoàn thành | |
| Cảng Đêm, Hunt, 8 nhiệm vụ | Hoàn thành | Survival trả thưởng quá nhanh, xem mục 5 |
| Kinh tế | Cần quyết định | CLAUDE_BALANCE040.md |
| Cần cẩu, container, tường chắn | Chưa có | Cần hình ảnh của Gemini, để sau 0.4.0 |

## 2. Lỗi đã sửa (mỗi lỗi có bài thử trượt trước khi sửa)
1. **Lướt bị từ chối (hết pin, quá nhiệt, hỏng chân) vẫn xóa hồi đòn**, nên đấm nhanh hơn miễn phí. Lướt bị từ chối cũng làm mất cú đấm đang vung.
2. Đẩy hoặc kéo quái lúc nó lấy đà húc bị giật về chỗ cũ. Giờ quái ghì chân, chỉ nhích 35% nhưng không giật về.
3. Lõi mở bị rút ngắn: pháo ray mở 12 giây có thể còn 2,8 giây vì kỹ năng, Shield Break hoặc đòn của boss pha 3.
4. Xác máy hết giờ cứu chặn mọi lần sửa ở gần.
5. Quái chỉ nhắm một máy khi bốn máy đánh ngang nhau (108/108 đòn). Giờ khoảng 16/16/24/16, không quá 2 đòn liên tiếp. Máy đánh nhiều nhất vẫn giữ được chú ý.
6. Nhát chém thứ hai của Striker vẫn trúng sau khi máy gục rồi được cứu.
7. Burst bấm được khi đang khựng.
8. Kết liễu sau ghìm phá luôn mảng giáp vừa mọc khi boss đổi pha.
9. Kéo quái ở sát người lại đẩy nó ra.
10. Tên lửa hạ boss đúng lúc phi công cuối gục bị tính thua.
11. Người mạng chậm né cú húc không được cơ hội phản công như người mạng nhanh.
12. Lệnh đang chờ của người rời ghế vẫn chạy. Host gọi B.detach (một dòng).
13. Lõi cảng hiện số âm khi thua. Giáp boss mọc sai nếu vượt hai ngưỡng máu cùng lúc.

## 3. Nâng cấp
- Đòn kết chuỗi ×1,35 → ×1,65, thêm 4 Sync. Trước đây chuỗi Trái–Phải–Trái ngang bấm một nút, giờ hơn 7–13%.
- Razorback húc hụt vào trụ neo: vỡ trụ, −75 HP, choáng 1,6 giây. Chừa 1 HP để phi công kết liễu.
- Elimination: giới hạn 540 → 660 giây (C.missions[2].limit).
- Battle.step tạo rác ít hơn 4–10 lần.

## 4. Kiểm thử
| Bộ | Kết quả |
|---|---|
| tools/build.py | đạt, 101 PASS |
| harbor040 | 13 PASS |
| claude_regression040 | 15 PASS |
| claude_combat040 | 6 PASS. Trễ 0/50/100/150/250 ms trúng 151–156/160 lần bấm, 48 đòn kết |
| claude_ai040 | 4 PASS |
| claude_dual040 (Lune, Host thật, không client) | 7 PASS |
| claude_balance040 | 96 trận, 8 nhiệm vụ, Solo và Dual, thắng 96/96 |
| claude_stress040 | 1000/1000 trận ngẫu nhiên đạt (seed 1001–2000, đủ 8 nhiệm vụ, 3 độ khó, 1–4 máy) |
| Cố ý phá mã | 14/14 bị bắt. Lần đầu lọt 2, đã bổ sung bài thử |

Khống chế liên tục: quái thường bị giữ tối đa 35% thời gian, boss 17%, luôn đánh lại trong 8 giây.
Trong 1000 trận đó, quái chờ lâu nhất 13,3 giây, ở nhiệm vụ 1 khi nó chạy ra chặn đoàn xe. Không có quái kẹt.
Bài thử này từng báo quái "dịch chuyển" 43 studs: hai phi công cùng kéo móc trong một tick, không phải lỗi. Giới hạn của bài thử đã tính theo số đòn trúng.

Chiến thuật một nút không phòng thủ, không sửa máy: 0/24 thắng ở mọi kiểu (đấm, chuỗi, ghìm, pháo xa, chỉ đỡ). Có sửa máy: nhiều nhất 8/24. Đo trước khi tăng đòn kết.

Battle.step (µs, Luau CLI, không phải FPS Roblox), đo một trận mỗi mức:
| Máy | p50 | p95 | p99 | Rác KB/bước |
|---|---|---|---|---|
| 1 | 2,8 → 2,0 | 7,2 → 6,6 | 12,7 → 10,2 | 0,28 → 0,07 |
| 2 | 3,1 → 2,7 | 9,4 → 8,1 | 16,9 → 12,4 | 0,40 → 0,07 |
| 4 | 7,1 → 4,7 | 17,4 → 8,7 | 27,7 → 15,2 | 0,60 → 0,06 |

## 5. Còn lại, theo ưu tiên
Không còn lỗi P0 đã biết.
- **P1 • Survival trả thưởng quá nhanh.** Người mới nhận 1.645 CR/giờ và 10 lượt rút/giờ, hơn người giỏi ở Cảng Đêm (1.049 và 7). Nhiệm vụ luôn kết thúc thắng ở giây 330, kể cả Ác mộng. Cần quyết định thiết kế.
- **P1 • Băng thông.** Khung trận 4 máy ước tính 6,7 KB × 12,5 lần/giây ≈ 84 KB/giây mỗi client. 46% là trường không nhánh client nào đọc. Danh sách ở tài liệu client. Phần này của Codex.
- **P1 • Ngưỡng đóng góp thấp.** Hoạt động 4 giây và 1 sát thương là nhận đủ thưởng, nên đi ké được. Chưa sửa vì ảnh hưởng người rớt mạng.
- P2 • Dual chưa nhanh hơn Solo trong mô hình (chậm hơn 1–9%). Lợi ích là chia việc, chưa có phần thưởng riêng.
- P2 • Mục tiêu "phá 6 mảng" của Hunt quá dễ: bot bình thường phá 10–30.
- P2 • Elimination chưa hiện thời gian còn lại.
- P2 • HALO chậm nhất khi đi một mình vì vai trò là hỗ trợ đội.
- P3 • Cần cẩu, container, tường chắn. Thưởng Sync khi hai ghế khác nhau nối chuỗi.

## 6. Đánh giá thiết kế
"Đo" là có số liệu bot. "Nhận định" là ý kiến, cần người chơi thật.
1. Phút đầu: có bài đỡ, đoàn xe ở giây 45, trụ neo. Nhận định: rõ nếu HUD chỉ hướng đoàn xe.
2. Chơi tiếp: 8 nhiệm vụ, 3 độ khó, mục tiêu phụ, rút màu. Nhận định: thiếu mục tiêu dài hạn theo khung máy.
3. Solo: đủ mọi thao tác, thắng mọi nhiệm vụ (đo).
4. Dual: cần cả hai ở Burst, Overdrive, khẩn cấp và phá Nghiền. Ngoài ra vẫn chơi rời nhau được.
5. Ghế phải gây 63–77% sát thương, ghế trái lo đi, đỡ, ghìm, né (đo). Nhận định: ghế trái nhiều việc hơn, ghế phải dễ chán giữa các đợt.
6. Khung máy: Striker nhanh hơn khoảng 28% nhưng người mới ở mức Khó chỉ thắng 4/12, Bastion 12/12 (đo).
7. Không có hành động nào quá mạnh (đo, mục 4).
8. Bắn xa đơn thuần không đáng dùng: khoảng một nửa sát thương của đấm (đo). Hợp lý vì pháo để phối hợp.
9. Boss học được: bot thường thắng 12/12 kể cả Ác mộng (đo).
10. Thua luôn có lý do ở s.tip (đo).
11. Tiến trình: xem kinh tế.
12. Boss dài 220 giây với người giỏi, 440 giây với người mới (đo). Nhận định: người mới có thể thấy dài.
13. Mục tiêu phụ +2 thưởng, đáng làm. Riêng Hunt quá dễ.
14. Người mới có thể quá tải ở đợt 3: bỏ phiếu, mất điện và sự cố nối nhau. Nhận định.
15. Mobile: nhịp đòn khoảng 1,1 giây, đệm 0,25 giây nên hợp cảm ứng. Chưa thử thiết bị.

## 7. Cần thử trong Studio
Quái đổi mục tiêu có dễ đọc không. Razorback húc vào trụ có hình và tiếng không. Quái ghì chân khi bị đấm lúc lấy đà. Hai client thật rớt mạng khi giữ G, khi bỏ phiếu và lúc nhận thưởng. Độ trễ thật 100–250 ms. Băng thông với 8 người.
