# Claude • Bản ứng viên Alpha 0.4.0 (qa/claude-rc040)
Worktree ../TITAN_RC040. Nền 312809e. Giao việc: ai/codex 225e0fd, reports/CLAUDE_RC_ASSIGNMENT.md.
Mọi kết quả dưới đây là mô phỏng trên máy (Luau, Lune, Blender). Chưa thử Studio trừ khi ghi rõ.

## Tiến độ
| Mục | Trạng thái | Commit |
|---|---|---|
| 1. Tích hợp | Xong | 0635f10 (Claude 7236a13), e63f107 (Gemini 8c3354a) |
| 2. Rig, camera, nước, cinematic | Xong | commit ngay sau e63f107, f9ff0dc |
| 3. Hero RC, Blender, loader | Chưa | |
| 4. Gameplay, mạng, Survival | Chưa | |
| 5. Kiểm thử tổng | Chưa | |
| 6. Bàn giao | Chưa | |

## Mục 1
- PROGRESS.md giữ đủ cả ba bên. Danh sách QA của Gemini đánh số lại 5–7 vì trùng số 4.
- Rig.luau chỉ xung đột một dòng vung tay. Giữ gaitSample: dấu của nó đã đúng (tay ngược chân), trùng ý sửa của Codex. LOD xa giữ bước chân âm theo Z của 312809e.
- build/TitanSync.rbxlx và reports/tests.txt tạo lại từ nguồn. tools/build.py đạt 148 PASS, 30 script nhúng khớp nguồn.

## Mục 2
| Hạng mục (đo bằng mô phỏng) | Trước | Sau |
|---|---|---|
| Bàn chân trụ trượt so với quãng đường | 49–144% | tối đa 6,2% |
| Đế chân thấp nhất dưới sàn | 0,39 studs | 0,11 studs |
| Xác robot chìm xuống sàn | 7–10 studs | dưới 0,9 studs |
| Tốc độ robot của mình trên màn hình khi máy chủ đi 30 studs/s | 0–126 | 29–31 |
| Rung hình (px/khung²) | 12,9–17,5 | dưới 0,5 |
| Lướt vẽ ra | 369 studs/s | 119 studs/s (máy chủ 108) |
| Khung buồng lái che vòng báo đòn ở ≤35 studs | 35–44% | tối đa 8,7%, không che thân quái |
| Vòng báo đòn khép lại | 12/60 khung có chuyển động | 60/60 |

- src/client/Gait.luau (mới, thuần toán): bàn chân trụ khóa cứng trong thế giới, hông và chân xoay theo hướng đi, thân vẫn nhìn quái, tay vung ngược chân. Dừng hẳn sau 0,98 giây. Dùng chung cho mọi LOD nên đổi LOD không giật chân.
- AnimMath: đồng hồ trận chạy đều giữa các gói mạng, robot của mình ngoại suy theo vận tốc máy chủ, quái nội suy trễ 0,09 giây nên không vẽ quá đà khi bị đẩy hoặc lặn.
- Đèn pha tắt khi hỏng, hết điện, buồng lái, hangar và Lite xa. Trước đây đèn vẫn sáng trên xác robot.
- Nước chỉ xuất hiện quá mép ngập X = ±70 và đúng chỗ đế chân chạm. Nền khô ra bụi.
- Gói cũ đến muộn bị bỏ. Trận mới và tái đấu luôn bắt đầu ngoài buồng lái, không phát lại cinematic cũ.
- dt bằng NaN, âm hoặc rất lớn không còn làm hỏng camera.
- Giữ nguyên: abort cinematic khi có báo đòn, giảm chuyển động, bỏ qua, vào lại, xem lại, giữ G.
- Giới hạn: đường truyền 250 ms mất 3% gói vẫn khựng khoảng 0,4 giây khi một gói phải gửi lại.
- Thử: rc_gait040, rc_legs040, rc_motion040, rc_client040 (đã nối vào tools/build.py). Chạy đúng các bộ này trên mã cũ thì cả 15 khối đều hỏng.
- tools/build.py: 171 PASS. perf_stress30: 30 trận, 0 Instance.new khi đang đánh, 863/940 part, 121 kết nối, bằng mốc trước.
