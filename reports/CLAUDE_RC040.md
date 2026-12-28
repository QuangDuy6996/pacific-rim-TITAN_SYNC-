# Claude • Bản ứng viên Alpha 0.4.0 (qa/claude-rc040)
Worktree ../TITAN_RC040. Nền 312809e. Giao việc: ai/codex 225e0fd, reports/CLAUDE_RC_ASSIGNMENT.md.
Mọi kết quả dưới đây là mô phỏng trên máy (Luau, Lune, Blender). Chưa thử Studio trừ khi ghi rõ.

## Tiến độ
| Mục | Trạng thái | Commit |
|---|---|---|
| 1. Tích hợp | Xong | 0635f10 (Claude 7236a13), e63f107 (Gemini 8c3354a) |
| 2. Rig, camera, nước, cinematic | Xong | 48eb9aa |
| 3. Hero RC, Blender, loader | Xong | dcd5711 (mã), cac5d92 (mesh, video) |
| 4. Gameplay, mạng, Survival | Xong | b4757c7 (mã, bộ thử), bb19734 (Survival, báo cáo) |
| 5. Kiểm thử tổng | Xong | e4c44a7 |
| 6. Bàn giao | Xong | commit cuối nhánh |

## Tóm tắt cho Codex
**Nhánh** qa/claude-rc040, từ 312809e, đã gộp 7236a13 và 8c3354a. Gộp thử với ai/codex 225e0fd: không xung đột. Chưa gộp, chưa push.

**Lỗi đã sửa**
1. Bàn chân trượt 49–144% quãng đường, chìm sàn, xác robot chìm 7–10 studs.
2. Robot giật giữa các gói mạng, lướt vẽ sai tốc độ, vòng báo đòn khép giật.
3. Khung buồng lái và cánh tay che vòng báo đòn.
4. Đèn pha sáng trên xác robot. Nước hiện sai chỗ.
5. Cinematic cũ phát lại khi vào lại trận. Cảnh nhả khóa dài hơn lúc quái ra đòn đầu.
6. Hero gốc bị ngược trái phải, chân chìm sàn, 141 MeshPart. Bản RC còn 61.
7. Một gói rớt ở 250 ms làm robot dừng, đồng hồ đòn đứng.
8. Phiên cũ bị thay vẫn giữ G.

**Chưa đạt hoặc chưa thử**
- Không có bộ thử nào hỏng. Chưa thử: Studio, máy thật, mạng thật, hai người thật, cảm ứng, tay cầm.
- Ở 250 ms mất 3% gói, thỉnh thoảng vẫn lỡ một lần đỡ hoàn hảo.
- Hero lún tối đa 0,15 studs khi khập khiễng. Xác robot có một ca lún 1,02 studs trong 144.

**Cần Codex duyệt**
- Host chờ 0,6 giây thay vì 0,4 trước khi dừng robot không còn lệnh đi.
- Robot của mình và quái được vẽ ở mọi khung, cả Lite. Đo thời gian khung thật bằng RC040QA trước khi nhận.
- Dual rớt cả hai ghế khi còn người khác trên máy chủ thì trận đóng sau 1 giây. Có sẵn từ trước, tôi không đổi.

**Cần chủ dự án quyết định**
- Nhập mesh Hero vào Studio. Việc này tải mesh lên tài khoản Roblox.
- Thời gian Survival, xem bảng ở mục 4.

**Cách chạy**
- Chơi thử: mở build/TitanSync.rbxlx trong Studio rồi bấm Play.
- Kiểm tra tự động trong Studio: xem bảng ba place QA ở mục 5.
- Kiểm tra trên máy: python -X utf8 tools/build.py từ menu TITAN_AI.
- Xem phim: art/renders_rc040/HeroRC_preview.mp4.

## Mục 1
- PROGRESS.md giữ đủ cả ba bên. Danh sách QA của Gemini đánh số lại 5–7 vì trùng số 4.
- Rig.luau chỉ xung đột một dòng vung tay. Giữ gaitSample: dấu của nó đã đúng (tay ngược chân), trùng ý sửa của Codex. LOD xa giữ bước chân âm theo Z của 312809e.
- build/TitanSync.rbxlx và reports/tests.txt tạo lại từ nguồn. tools/build.py đạt 149 PASS, 30 script nhúng khớp nguồn.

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
- Đèn pha tắt khi hỏng, hết điện, ở hangar và Lite xa. Trong buồng lái chùm sáng ẩn đi, đèn vẫn rọi sàn. Trước đây đèn vẫn sáng trên xác robot.
- Nước chỉ xuất hiện quá mép ngập X = ±70 và đúng chỗ đế chân chạm. Nền khô ra bụi.
- Gói cũ đến muộn bị bỏ. Trận mới và tái đấu luôn bắt đầu ngoài buồng lái, không phát lại cinematic cũ.
- dt bằng NaN, âm hoặc rất lớn không còn làm hỏng camera.
- Giữ nguyên: abort cinematic khi có báo đòn, giảm chuyển động, bỏ qua, vào lại, xem lại, giữ G.
- Khựng khi mất gói ở 250 ms: đã sửa ở mục 4.
- Thử: rc_gait040, rc_legs040, rc_motion040, rc_client040 (đã nối vào tools/build.py). Chạy đúng các bộ này trên mã cũ thì cả 15 khối đều hỏng.
- tools/build.py: 171 PASS. perf_stress30: 30 trận, 0 Instance.new khi đang đánh, 863/940 part, 121 kết nối, bằng mốc trước.

## Mục 3
### Hero gốc và Hero RC (đo bằng tools/hero_audit040.py, Blender 5.3 headless)
| Hạng mục | HeroMech_TS01 | HeroMech_TS01_RC |
|---|---|---|
| Vật liệu | 2–14 mỗi bộ phận, thành 141 MeshPart trong Roblox | 1 mỗi bộ phận, 61 MeshPart, một atlas 2048 |
| Tam giác | 15.044, có 48 tam giác diện tích 0 | 14.682, không còn |
| Bên trái, phải | Ngược: pháo ở tay trái, game bắn từ tay phải | Đúng cả pháo, khiên, đèn đỏ trái, xanh phải |
| Điểm gắn | Không có | 10 (pháo, khiên, lõi, mắt, hai nắm tay, hai đế, vent, đèn ngực) |
| Piston | Kéo giãn bằng scale, Roblox không chạy được | Ống lồng, không scale, luôn khớp ít nhất 0,22 m |
| Đi: đế chân so với sàn | −0,226 đến +0,127 m, 41/60 khung chìm | −0,014 đến +0,517 m, 0/156 khung chìm |
| Đi: tổng quãng chân trượt | 12,2 m trong 60 khung | 0,63 m trong 156 khung (1,4% quãng đường) |
| Đấm: hai chân cùng rời sàn | 25/60 khung | 0/102 khung |
| Bộ phận xuyên nhau | cẳng tay xuyên vai ở 5/20 khung đấm | 0/110 khung kiểm |
| Tay ngược pha chân cùng bên (−1 là ngược hẳn) | −0,88 | −0,94 |

- File nguồn HeroMech_TS01.blend chỉ được đọc, không sửa. MK1 trong march040.py chỉ để tham khảo.
- Động tác RC_Walk, RC_Punch, RC_Launch ghi lại từ chính Gait, Rig và camera của game, nên xem trong Blender giống trong trận.

### Loader (src/client/HeroRig.luau)
- Tìm model HeroMech_TS01_RC trong ReplicatedStorage. Chỉ dùng khi đủ 61 bộ phận, đúng tên, chỗ và cỡ, có mesh, không kèm script. Thiếu hoặc sai thì giữ khung máy cũ. Không có asset ID nào trong mã.
- Chỉ thay hình của khung 1. Hitbox và sát thương nằm ở máy chủ. Thử cùng một trận có và không có Hero: kết quả giống hệt.
- Muốn thấy trong Studio: nhập art/export/TitanSync_HeroMech_RC_Parts.glb, đặt tên model đúng như trên, kéo vào ReplicatedStorage. **Công cụ nhập của Studio tải mesh lên tài khoản, nên cần chủ dự án đồng ý trước.** Tôi chưa nhập.

### Cảnh nhả khóa (src/client/Dock.luau, Cinematic.luau)
- Dài 1,8 giây, xong ở giây 1,9 của trận. Đòn đầu tiên bắt đầu báo ở giây 2,0 nên không bao giờ bị che. Trận không chờ cảnh.
- Khung hình có đủ hai chân, khóa và quái. Khóa rời chân sau tối đa 0,4 giây. Bấm phím, đi, G, Bỏ qua hoặc có báo đòn thì cảnh tắt ngay.
- 20 part tạo một lần rồi dùng lại, 0 Instance.new khi chạy.

### Dáng đi, cả khung máy cũ
| Hạng mục (mô phỏng) | Sau mục 2 | Bây giờ |
|---|---|---|
| Bàn chân trụ trượt | tối đa 6,2% | tối đa 1,2% |
| Hông thấp nhất khi bắt đầu đi (đứng yên là 12,1) | 9,1, giật 62 studs/s | 10,2, tối đa 27 studs/s |
| Bộ phận chìm khi chiến đấu | 0,77 studs | 0,29 studs |
| Xác robot chìm khi gục giữa bước, 144 ca | 1,54 studs | 0,66 studs, riêng một ca 1,02 |
| Tay che vòng báo đòn trong buồng lái khi đấm | 21%, Hero 33% | 0%, tay trong một nửa khi ngồi trong buồng lái |

### Xem và chạy lại
- art/renders_rc040/HeroRC_preview.mp4: 19,7 giây, 1280×720. Đi 8 bước toàn thân, cận bàn chân, sau vai, rồi đấm phải, thu tay, đấm trái ở hai góc.
- Thử: rc_hero040, rc_launch040 và phần thêm trong rc_gait040, rc_legs040, rc_client040. Tôi cố ý phá mã 15 chỗ, chỗ nào cũng có ít nhất một bộ báo hỏng.
- Dựng lại mesh: tools/hero_rc040.py, cách dùng ở đầu file. Cần Blender 5.3.
- Còn lại: Hero lún nhiều nhất 0,15 studs (khoảng 6 cm) khi đi khập khiễng hoặc gục. Chưa xem trong Studio.

## Mục 4
### Mạng, qua client thật và Host thật, đường truyền giả lập
| Độ trễ khứ hồi | Mất lệnh đi | Bấm đấm → ra đòn | Bấm đỡ → đỡ hoàn hảo | Bấm → máy chủ / → thấy trên hình | Giữ G |
|---|---|---|---|---|---|
| 0 ms | 0% | 81 → 81 | 36 → 36 | 17 / 17 ms | 8/8 |
| 50 ±10 ms | 0% | 81 → 81 | 36 → 36 | 39 / 69 ms | 8/8 |
| 150 ±30 ms | 0% | 81 → 81 | 37 → 37 | 100 / 228 ms | 8/8 |
| 250 ±50 ms | 0% | 81 → 81 | 42 → 42 | 159 / 322 ms | 8/8 |
| 150 ms, mất 3% | 0% | 81 → 81 | 37 → 32 | 115 / 262 ms | 8/8 |
| 250 ms, mất 3% | 2,2% | 81 → 81 | 41 → 35 | 176 / 390 ms | 7/8 |
| 150 ms, mất 3%, đảo thứ tự | 0% | 81 → 79 | 36 → 33 | 99 / 231 ms | 5/8 |
| 250 ms, mất 3%, đảo thứ tự | 0% | 81 → 81 | 42 → 41 | 158 / 325 ms | 6/8 |

Bảng đo trước khi sửa. Người lái thử ở bảng nhả G theo đồng hồ, không nhìn vòng trên HUD; bộ thử mới nhìn HUD và đạt mọi ca. RemoteEvent luôn giữ thứ tự nên hai dòng cuối chỉ để kiểm độ an toàn.

Đã sửa, đo ở 250 ms mất 3%:
| Lỗi | Trước | Sau |
|---|---|---|
| Giữ phím đi nhưng máy chủ dừng robot vì một gói trễ (Host, 0,4 → 0,6 giây) | 24 lần khựng trong 80 giây | 0 |
| Đồng hồ vòng báo đòn đứng yên | 14,3% số khung | 0,7% |
| Robot của mình đứng hình khi đang đi | 9,1% | 3,4% |
| Phiên mới vào khi phiên cũ chưa báo thoát: G của phiên cũ vẫn giữ lò | có | nhả ngay |

- Đánh đổi: người chơi mất tín hiệu hẳn sẽ đi thêm 0,2 giây rồi mới dừng.
- Còn lại: mỗi gói rớt ở 250 ms vẫn có thể làm hỏng một lần đỡ hoàn hảo.

### Rà lỗi
| Phần | Cách thử | Kết quả |
|---|---|---|
| Trọn trận cả 9 chế độ, Lite và Cinema, có và không Hero | rc_soak040, bot bấm phím như người chơi | 8/8 thắng, có báo cáo, xem lại, tái đấu, không lỗi client, không nhãn nào hiện nil hoặc nan |
| Dual hai client đánh trọn trận | rc_soak040 dual | Thắng, tái đấu đúng ghế |
| Boss, xe tải, bỏ phiếu, trạm điện, pháo ray trong Hunt | rc_soak040, claude_regression040, harbor040, boss | Đạt |
| Cả hai ghế rớt khi cùng giữ G rồi vào lại | rc_play040 | Lò nhả ngay, giữ lại được, không kẹt gì |
| Lệnh cũ, gói hỏng, gói đến hai lần, thưởng trùng | claude_dual040, rc_net040 | Không đánh hai lần, thưởng một lần |
| Quái kẹt hoặc đứng yên, 11 kiểu né, 3 loại quái, 198 trận | rc_play040 | Lâu nhất 5 giây giữa hai đòn, không kẹt |

### Survival 330, 450 và 600 giây (tools/survival040.luau, 96 trận mỗi ô, 4 kiểu bot, Solo và Dual)
| Thời gian | CR mỗi giờ, mức 1 / 2 / 3 | Lượt rút lõi mỗi giờ | Quái hạ (người mới, mức 1) | Tỷ lệ thắng |
|---|---|---|---|---|
| 330 giây (đang dùng) | 1646 / 1755 / 1755 | 10,3 | 4,2 | 100% |
| 450 giây | 1226 / 1375 / 1384 | 7,7 | 5,7 | 100% |
| 600 giây | 929 / 1045 / 1152 | 5,8 | 6,9 | 100%, riêng bot trung bình mức 3 là 98% |

- So sánh: Cảng Đêm cho 541 / 743 / 1049 CR mỗi giờ với người mới / trung bình / giỏi.
- Đề xuất: 600 giây đưa Survival về ngang các chế độ khác. Tôi chưa đổi gì, chờ chủ dự án chọn.

### Ghi chú cho Codex
- Khi cả hai ghế rớt mà trên máy chủ còn người khác, trận kết thúc sau 1 giây thay vì 90 giây. Đây là thiết kế có sẵn, tôi giữ nguyên.
- Player:GetNetworkPing() trả về 0 khi Studio giả lập trễ bằng Incoming Replication Lag. Vì vậy thử đỡ đòn có trễ trong Studio sẽ khó hơn thật.
- Bấm G trước khi khung chứa cửa sổ khẩn cấp tới máy người chơi thì client bỏ qua. Thiết kế có sẵn.

## Mục 5
| Lệnh | Kết quả |
|---|---|
| python -X utf8 tools/build.py | Đạt, 187 PASS, 34 script nhúng khớp nguồn từng ký tự, khoảng 1 phút |
| lune run tests/claude_dual040 | Đạt |
| lune run tests/perf_stress30 | Đạt, 30 trận, 0 Instance.new khi đang đánh, 883/960 part, 121 kết nối |
| luau tests/claude_stress040.luau -a 100 1 | Đạt, 100 trận ngẫu nhiên, 0 trận hỏng luật |
| lune run tests/rc_soak040 | Đạt cả 9 chế độ và Dual |

Không bộ thử nào có sẵn bị sửa hay hạ mức. git diff e63f107 HEAD -- tests chỉ có tệp rc_* mới. claude_pilots chỉ dùng làm thư viện bot.

### So với mốc cũ
| | Codex 312809e | Vừa gộp e63f107 | RC |
|---|---|---|---|
| PASS | 149 | 149 | 187 |
| Script trong place | 28 | 30 | 34 |
| Part tối đa (perf_stress30) | chưa đo riêng | 863/940 | 883/960, thêm 20 part khóa bến |
| Vẽ một robot một lần, chỉ tính Luau | | 0,26 ms | 0,26 ms |
| Luau mỗi khung khi chạy 60 khung/giây, Lite / Cinema | | 0,25 / 0,43 ms | 0,61 / 0,58 ms |

- Thời gian trên đo bằng Lune với engine giả trên máy này, chỉ để so hai bản. Không phải FPS.
- RC tốn hơn vì vẽ robot của mình và quái ở mọi khung, bản cũ chỉ khoảng 23 lần mỗi giây nên hình giật. Ở 30 khung/giây hai bản vẽ như nhau.

### Bộ thử Studio cho Codex
Không có MCP Studio trong phiên này nên tôi chưa chạy Studio. Đã chuẩn bị ba place QA riêng, tạo từ place RC, git bỏ qua, không được publish:

| Lệnh tạo | Place | Cách chạy |
|---|---|---|
| python -X utf8 tools/studio_rc040.py | build/RC040QA.rbxlx | Play một người, không chạm phím khoảng 110 giây. Robot tự qua 9 cảnh ở Cinema rồi Lite, nhãn trên cùng nói cần nhìn gì |
| python -X utf8 tools/dual_studio.py | build/DualQA.rbxlx | 2 client |
| python -X utf8 tools/drop_studio.py | build/DropWarmQA.rbxlx | 4 client, tự ngắt từng ghế khi đang giữ G |

- Cửa sổ Output in TS_RC_FRAME (thời gian khung thật của từng cảnh), TS_RC_OK hoặc TS_RC_BAD, cuối cùng TS_RC_RESULT PASS hoặc FAIL.
- Cả ba đã chạy khô trên engine giả của bộ thử và đạt: RC040QA cả hai lượt, Dual 2 client, Drop 4 client.

## Nguồn tham khảo
- [Mỗi MeshPart một SurfaceAppearance](https://create.roblox.com/docs/onboarding/artists), lý do Hero RC dùng một vật liệu cho mỗi bộ phận.
- [Giới hạn texture](https://create.roblox.com/docs/art/modeling/texture-specifications).
- [GetNetworkPing là thời gian khứ hồi](https://devforum.roblox.com/t/playergetnetworkping-lacks-documentation/1544599), theo thảo luận trên diễn đàn, không phải tài liệu chính thức.
- [GetNetworkPing bỏ qua Incoming Replication Lag của Studio](https://devforum.roblox.com/t/playergetnetworkping-does-not-account-for-studios-incoming-replication-lag-setting/3278226).
