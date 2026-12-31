# GEMINI-ECO02-R1 • Phân tích & Đối chiếu Cân bằng Kinh tế Độc lập (E03–E04, đóng F09–F11)

- **Nguồn kiểm chứng:** `TITAN_CLAUDE090` commit `9eb5322d6f2f443a30319c253a8b51f6287b430a` (`9eb5322`, bản sao cô lập ngoài Git).
  - **Làm rõ quan hệ P9 (F11):** Commit P9 `d834ad8` **đã là tổ tiên** của `9eb5322` (`git merge-base --is-ancestor d834ad8 9eb5322` = `True`; tuy nhiên `market.luau` chạy mô phỏng combat máy chủ `src/server/Battle.luau`, còn P9 chủ yếu ở locomotion/client). Phần **chưa được đo** là **13 tệp diff cục bộ chưa commit** (`src/tests/tools`) trong worktree `TITAN_CLAUDE090`.
- **Tập dữ liệu đã xác minh (không chạy lại 11.664 trận):**
  - `AI_SHARED/checkpoints/ECO02_9eb5322/raw_11664.csv`: `11.664` dòng (`10.368` trận 8 chế độ thật + `1.296` trận `mode 9` chưa ghép cặp), trace `73b56d5bdd989ff8`, SHA256 `84086DDF24519918E4115FA650F5294D8AB62750999E0C242C2BCC9A6DEB7DDB`.
  - `AI_SHARED/checkpoints/ECO02_9eb5322/matched600.csv`: `1.296` dòng `Survival 600 s` ghép cặp đúng `seedNow = seed*7907 + 6*131 + tier*17` (do Codex chạy trên bản sao cô lập), SHA256 `09E4716FEC872C0C8E0422F112367100051497843A28452AA3C114C419C82801`.
- **Script tái lập số liệu (F10 — không ghi hằng kết quả):**
  ```powershell
  ..\kit\python.exe -X utf8 reports/gemini-eco02/reproduce_eco02.py
  ```
  Đối chiếu trực tiếp với `audit-eco02-0234/compare.py` và `audit-eco02-0234/paired.txt`: **khớp 100% tới 2 chữ số thập phân** trên toàn bộ chỉ số `paired + halfup + live`.
- **Phạm vi tuân thủ:** Chỉ cập nhật `reports/gemini-eco02/` và `AI_SHARED/checkpoints/GEMINI_ECO02.md`. Không chỉnh balance/gameplay, không tự chọn phương án, không suy diễn sang Dual, người chơi thật hay diff combat cục bộ chưa commit.

---

## 1. Thông số Gốc (`9eb5322`), Giả định & Kiểm tra Ghép cặp Seed (F09)

### 1.1 Tách biệt thông số gốc và giả định mô phỏng
- **Thông số gốc (`9eb5322`):**
  - `src/server/Inventory.luau:125-127`: thắng `120 + math.min(B.cap(s), 10 * event.bonus)` CR (`+12` phế liệu); thua `20` CR (`+3` phế liệu). Phần nền thắng `120` CR phẳng ở mọi chế độ và mọi bậc.
  - `src/shared/Config.luau` (`C.tiers`): Bậc 1 (`hp=1.00, damage=1.00, wind=1.00, crisis=1.00, cap=1.0`), Bậc 2 (`1.15, 1.35, 0.92, 0.90, 1.5`), Bậc 3 (`1.30, 1.75, 0.85, 0.80, 2.0`). *Lưu ý F09: nhiều thông số đổi đồng thời giữa các bậc nên không gán quan hệ nhân quả duy nhất cho HP.*
  - `src/shared/Config.luau` (`C.missions`, `C.tune`): `survive = 330s`, `limit = 1200s` (Elimination `660s`); `B.cap(s) = floor(mission.cap * tier.cap)`.
  - `src/server/Progress.luau`: `G.quote` chỉ là **báo giá** (`due = 0` trong Alpha hiện hành, chưa thu tiền thật).
  - `tests/claude_pilots.luau`: 4 bot Solo (`moi`, `thuong`, `gioi`, `toi uu`).
- **Giả định mô phỏng:** Nghỉ `BREAK = 60s` giữa 2 trận (có kiểm độ nhạy `0s / 60s / 120s`), chơi Solo, trọng số đều 25% mỗi bot, không tính hư hại nhiệt/bụi trong báo giá.

### 1.2 Khắc phục sai lệch seed giữa Survival 330s và 600s (F09)
- **Nguyên nhân:** `tests/economy/market.luau:25` tính `seedNow = seed * 7907 + mode * 131 + tier * 17`. Vì `mode = 9` (`Survival 600s`) khác `mode = 6` (`Survival 330s`), `seedNow` của `mode 9` trong `raw_11664.csv` bị cộng thêm `+393` (`3 * 131`). Do đó bản đối chứng `mode 9` gốc trong `raw_11664.csv` là **chưa ghép cặp**.
- **Kiểm tra toàn vẹn `matched600.csv` qua `reproduce_eco02.py`:**
  - Khớp đủ `1.296/1.296` khóa `(tier, skill_idx, seed)` với `mode 6` (`1..3 × 0..3 × 1..108`).
  - Khớp `1.296/1.296` công thức `seedNow = seed*7907 + 6*131 + tier*17` và cùng chỉ số khung robot `(seed - 1) % 6 + 1`.
  - So với `mode 9` chưa ghép cặp trong `raw_11664.csv`: **`1.260/1.296` dòng khác nhau**, tổng trận thắng tăng từ **`1.295` -> `1.296`** (`99,92% -> 100,00%`).
  - *Giới hạn ghép cặp:* Khớp `seedNow` đầu vào đồng bộ điều kiện ban đầu, nhưng không đảm bảo chuỗi hành vi giống hệt sau mốc 330s khi thời lượng kéo dài lên 600s.
  - *Quy tắc tập hợp:* Mỗi phương án luôn đúng **`10.368` trận** (Phương án A dùng `mode 1..8`; Phương án B và C loại `mode 6` và thay bằng `matched600.csv`, tuyệt đối không cộng cả hai Survival vào cùng một phương án).

---

## 2. Phân biệt Thước đo, Nhóm Thời lượng (F11) & Quy tắc Làm tròn Phí (F10)

### 2.1 Trung vị & p95 thời lượng theo bậc khó (`real8`, `mode 1..8` — sửa F11)
| Bậc khó | Toàn bộ 4 bot (`n = 3.456`/bậc) — Trung vị / p95 | Nhóm lành nghề bỏ `moi` (`n = 2.592`/bậc) — Trung vị / p95 |
|---|---:|---:|
| Bậc 1 | `534,75 s` / `1.068,50 s` | `513,90 s` / `780,20 s` |
| Bậc 2 | `594,15 s` / `1.191,90 s` | `571,55 s` / `842,20 s` |
| Bậc 3 | `657,10 s` / `1.200,00 s` | `634,15 s` / `955,40 s` |

*Thời lượng trận tăng theo bậc đi kèm đồng thời nhiều tham số bậc (`hp`, `damage`, `wind`, `crisis`, `cap`) và tỷ lệ thắng sụp của `moi`, không quy kết đơn biến cho riêng `hp`.*

### 2.2 Quy tắc tính phí sửa, thứ tự áp trần và làm tròn (F10)
Cho mỗi trận đấu (tính riêng từng trận trước khi cộng tổng):
1. Tính thu nhập gộp `gross` của trận.
2. Nếu `win == 0`, phí thô `raw_fee = 0` (trừ kịch bản stress test `A_hyp100` thu 100% `repair_credits`).
3. Nếu `win == 1`, áp trần **trước khi làm tròn**: `raw_fee = min(quote * tier_rate, gross * tier_cap_rate)`.
4. Làm tròn từng trận theo 2 quy ước để đối chiếu:
   - **`halfup` (mặc định trong bảng chính):** `fee = floor(raw_fee + 0.5)` (số nguyên CR/trận).
   - **`fractional` (đối chứng không làm tròn):** giữ nguyên `raw_fee` dạng số thực.
5. `net = gross - fee`.

**Giải thích chênh lệch giữa `halfup` và `fractional` bằng ca kiểm cụ thể:**
- Ở Phương án B, `gross = 150` (Bậc 1 Cảng Đêm thắng), trần `35% * 150 = 52,50`. Ví dụ ca `mode=1, tier=1, skill=moi, seed=1` (`gross=150, quote=236`): `min(236*0.25, 150*0.35) = min(59.00, 52.50) = 52.50`. Quy tắc `halfup` làm tròn `52,50 -> 53` (`+0,50` CR phí/trận). Vì nhiều trận chạm trần `.50`, toàn cục Phương án B (`paired`) lệch **`1,04` CR/giờ** giữa `halfup` (`770,75`) và `fractional` (`771,79`), khớp chính xác chênh lệch Codex ghi nhận (`770,66` vs `771,70` trên tập `unpaired`).
- Ở Phương án C, phần lớn mức trần là số nguyên hoặc phân bố đều quanh `.5`, nên `halfup` (`828,82`) và `fractional` (`828,81`) chỉ lệch `0,01` CR/giờ.

---

## 3. Bảng Đối chiếu Trước / Sau (`Unpaired` vs `Paired`) & Tách Mốc A Hiện hành (`due=0`)

### 3.1 Định nghĩa 4 kịch bản so sánh (đều trên `10.368` trận, `gap = 60s`)
- **A hiện hành (`A_live`, `due = 0`):** Luật `9eb5322` đang chạy trong Alpha (`Survival 330s`, nền thắng `120 CR`, phí sửa thu thực tế `= 0`).
- **A giả định 100% sửa (`A_hyp100` — chỉ để minh họa rủi ro):** Cùng luật `9eb5322` nhưng giả định thu đủ 100% `G.quote` (kể cả khi thua).
- **Phương án B (Bảo thủ):** `Survival 600s` (`matched600.csv`); nền thắng `120/150/186 CR` (`+0/+30/+66`), thua `20 CR`; phí sửa `0` khi thua, thắng thu `min(25% quote, 35% gross)`.
- **Phương án C (Leo bậc + Khiên B1):** `Survival 600s` (`matched600.csv`) trừ `20 CR` nền thắng riêng Survival; nền thắng `120/156/198 CR`, thua `20/30/40 CR`; **Bậc 1 miễn phí sửa 100%**, Bậc 2 `min(20% quote, 30% gross)`, Bậc 3 `min(30% quote, 35% gross)` khi thắng (`0` khi thua).

### 3.2 Bảng đối chiếu Trước (Chưa ghép cặp) vs Sau (Đã ghép cặp `matched600.csv`) — `gap = 60s`
| Tập dữ liệu & Làm tròn | Kịch bản | Toàn cục CR/giờ (gộp / phí / ròng) | TB từng trận (gộp / ròng) | Bậc 1 / 2 / 3 (toàn bộ, ròng) | Bot `moi` (ròng / TB từng trận) | SV / Cảng Đêm (gộp / ròng) | % trận âm |
|---|---|---:|---:|---:|---:|---:|---:|
| **Chưa ghép cặp (`raw` mode 9)**, `halfup` | `A_live` (`due=0`) | 783,49 / 0,00 / **783,49** | 923,39 / 923,39 | 854,05 / 787,30 / 717,70 | 385,74 / 489,68 | 2,337× / 2,337× | 0,0% |
| Chưa ghép cặp, `halfup` | `A_hyp100` (giả định) | 783,49 / 608,99 / 174,50 | 923,39 / 384,22 | 348,10 / 195,39 / 1,65 | -547,86 / -461,97 | 2,337× / 26,448× | 29,7% |
| Chưa ghép cặp, `halfup` | `B` | 883,28 / 112,62 / 770,66 | 995,37 / 887,09 | 692,89 / 776,22 / 834,25 | 299,83 / 339,70 | 1,493× / 1,533× | 0,0% |
| Chưa ghép cặp, `fractional` | `B` | 883,28 / 111,58 / 771,70 | 995,37 / 888,30 | 694,09 / 777,29 / 835,13 | 300,22 / 340,16 | 1,493× / 1,533× | 0,0% |
| Chưa ghép cặp, `halfup` | `C` | 903,73 / 75,08 / 828,65 | 1.014,86 / 941,97 | 799,54 / 817,27 / 865,32 | 388,41 / 428,15 | 1,341× / 1,332× | 0,0% |
| Chưa ghép cặp, `fractional` | `C` | 903,73 / 75,09 / 828,64 | 1.014,86 / 941,97 | 799,54 / 817,26 / 865,30 | 388,38 / 428,13 | 1,341× / 1,332× | 0,0% |
| **Đã ghép cặp (`matched600`)**, `halfup` | **`A_live` (`due=0`)** | 783,49 / 0,00 / **783,49** | 923,39 / 923,39 | 854,05 / 787,30 / 717,70 | **385,74** / 489,68 | **2,337×** / **2,337×** | **0,0%** |
| Đã ghép cặp, `halfup` | `A_hyp100` (giả định) | 783,49 / 608,99 / 174,50 | 923,39 / 384,22 | 348,10 / 195,39 / 1,65 | -547,86 / -461,97 | 2,337× / 26,448× | 29,7% |
| **Đã ghép cặp (`matched600`)**, `halfup` | **`B`** | 883,41 / 112,65 / **770,75** | 995,51 / 887,20 | **692,66 / 776,46 / 834,50** | **300,09** / 340,10 | **1,495×** / **1,535×** | **0,0%** |
| Đã ghép cặp, `fractional` | `B` | 883,41 / 111,62 / 771,79 | 995,51 / 888,40 | 693,85 / 777,52 / 835,38 | 300,48 / 340,56 | 1,495× / 1,534× | 0,0% |
| **Đã ghép cặp (`matched600`)**, `halfup` | **`C`** | 903,85 / 75,03 / **828,82** | 1.014,99 / 942,16 | **799,54 / 817,47 / 865,61** | **388,66** / 428,52 | **1,342×** / **1,334×** | **0,0%** |
| Đã ghép cặp, `fractional` | `C` | 903,85 / 75,04 / 828,81 | 1.014,99 / 942,16 | 799,54 / 817,47 / 865,58 | 388,63 / 428,50 | 1,342× / 1,334× | 0,0% |

*Đối chiếu `audit-eco02-0234/paired.txt`: Mọi chỉ số `A_live`, `B`, `C` ở hàng `Đã ghép cặp (matched600), halfup` khớp 100% tới 2 chữ số thập phân (chênh lệch = `0,00`).*

---

## 4. Tác động Chi tiết lên Từng Nhóm Người chơi, Bậc khó, Chế độ & Độ nhạy Nghỉ (`Paired + halfup`)

### 4.1 Theo trình độ bot (so trực tiếp với `A_live`, `due = 0`)
| Bot (`n = 2.592`) | `A_live` (`due=0`) ròng / TB từng trận | `A_hyp100` ròng / % âm | `B` ròng / Δ vs `A_live` / TB từng trận | `C` ròng / Δ vs `A_live` / TB từng trận |
|---|---:|---:|---:|---:|
| **`moi`** (57,7% thắng) | `385,74` / `489,68` | `-547,86` / `85,8%` | `300,09` (**-85,65**, `-22,2%`) / `340,10` | `388,66` (**+2,92**, `+0,76%`) / `428,52` |
| **`thuong`** (99,8% thắng) | `824,13` / `900,15` | `+126,18` / `33,0%` | `766,19` (**-57,94**, `-7,0%`) / `801,15` | `823,13` (**-1,00**, `-0,1%`) / `860,49` |
| **`gioi`** (100% thắng) | `1.093,46` / `1.148,52` | `+805,12` / `0,0%` | `1.158,43` (**+64,97**, `+5,9%`) / `1.194,64` | `1.193,55` (**+100,09**, `+9,2%`) / `1.232,45` |
| **`toi uu`** (100% thắng) | `1.099,71` / `1.155,21` | `+843,86` / `0,0%` | `1.175,16` (**+75,45**, `+6,9%`) / `1.212,91` | `1.206,72` (**+107,01**, `+9,7%`) / `1.247,19` |

- **Điểm đánh giá khách quan (sửa lỗi so sánh mốc phí ở F10):**
  - So với **A hiện hành (`due = 0`)**, Phương án B **làm giảm** thu nhập ròng của bot `moi` xuống `-85,65` CR/giờ (`-22,2%`) và `thuong` xuống `-57,94` CR/giờ (`-7,0%`), đổi lại thu hẹp Survival và tạo sink CR `112,65` CR/giờ mà không có trận âm (`0,0%`, ô thấp nhất `+75,61`).
  - Phương án C chỉ tăng cho bot `moi` đúng **`+2,92` CR/giờ (`+0,76%`)** so với `A_live` (tức giữ gần như đi ngang về tổng CR/giờ, trong khi trung bình từng trận của `moi` giảm từ `489,68` xuống `428,52` vì bỏ Survival 330s); lợi ích lớn nhất của C rơi vào nhóm lành nghề ở bậc cao (`gioi` `+100,09`, `toi uu` `+107,01`) và đảo chiều thang bậc khó (`799,54 -> 817,47 -> 865,61`).
  - Không có phương án nào tự chứng minh cải thiện trải nghiệm người chơi thật; mô hình phí sửa vẫn là giả định chưa được duyệt.

### 4.2 Theo bậc khó — Toàn bộ (`n = 3.456`/bậc) vs Nhóm lành nghề (`n = 2.592`/bậc)
| Bậc | `A_live` (Toàn bộ / Lành nghề) | `B` ròng (Toàn bộ / Lành nghề) | `C` ròng (Toàn bộ / Lành nghề) |
|---|---:|---:|---:|
| Bậc 1 | `854,05` / `987,50` | `692,66` / `847,41` | `799,54` / `917,58` |
| Bậc 2 | `787,30` / `999,34` | `776,46` / `1.015,54` | `817,47` / `1.056,93` |
| Bậc 3 | `717,70` / `977,18` | `834,50` / `1.137,19` | `865,61` / `1.157,80` |

### 4.3 Theo chế độ (`n = 1.296`/chế độ, `gap = 60s`, `paired + halfup`, CR ròng/giờ)
| Chế độ | `A_live` (`due=0`) | `A_hyp100` (% âm) | `B` ròng (`0%` âm) | `C` ròng (`0%` âm) |
|---|---:|---:|---:|---:|
| Cảng Đêm | `657,91` | `40,52` (37,4%) | `664,73` | `732,93` |
| Elimination | `1.113,53` | `436,05` (23,4%) | `1.192,33` | `1.284,78` |
| Defense | `715,85` | `96,23` (34,3%) | `718,70` | `788,28` |
| Rescue | `664,31` | `47,93` (37,3%) | `670,74` | `739,34` |
| Escort | `688,69` | `75,86` (36,2%) | `695,36` | `763,55` |
| Hunt | `673,08` | `75,42` (35,5%) | `676,79` | `743,30` |
| Containment | `737,18` | `117,27` (33,2%) | `741,89` | `811,89` |
| Survival (`330s` cho A; `600s paired` cho B/C) | `1.537,25` | `1.071,68` (0,4%) | `1.020,09` | `977,61` |

### 4.4 Độ nhạy thời gian nghỉ giữa 2 trận (`0s / 60s / 120s`, `paired + halfup`)
| Thời gian nghỉ | `A_live` CD / SV330 (Tỷ số) | `B` ròng CD / SV600 (Tỷ số gộp / ròng) | `C` ròng CD / SV600 (Tỷ số gộp / ròng) |
|---|---:|---:|---:|
| `0 s` | `711,77` / `1.816,75` (`2,552×`) | `719,15` / `1.122,10` (`1,520×` / `1,560×`) | `792,94` / `1.075,38` (`1,365×` / `1,356×`) |
| `60 s` | `657,91` / `1.537,25` (`2,337×`) | `664,73` / `1.020,09` (`1,495×` / `1,535×`) | `732,93` / `977,61` (`1,342×` / `1,334×`) |
| `120 s` | `611,62` / `1.332,28` (`2,178×`) | `617,96` / `935,08` (`1,474×` / `1,513×`) | `681,36` / `896,15` (`1,323×` / `1,315×`) |

---

## 5. Lỗi Còn Mở & Giới hạn Chưa Xác Minh
1. **13 tệp diff combat cục bộ chưa commit** trong `TITAN_CLAUDE090` chưa được đo ảnh hưởng kinh tế (trong khi `d834ad8` P9 đã là tổ tiên của `9eb5322`).
2. **Chưa mô phỏng tổ đội (Squad), Dual 2 ghế, người chơi thật và DataStore thật.**
3. **Survival 600s (`matched600.csv`) vẫn thắng `1.296/1.296` (`100,0%`):** đổi thưởng/thời lượng chỉ thu hẹp chênh lệch CR/giờ chứ chưa tạo rủi ro thua trong combat.
4. **`Elimination`** (`1.113,53` ở `A_live`, `1.192,33` ở `B`, `1.284,78` ở `C`) vẫn là chế độ cày nhanh nhất sau khi hạ Survival.
5. **Lệch mốc reset tuần** giữa `Inventory` (thứ Năm 00:00 UTC) và `Progress` (thứ Hai 00:00 UTC) vẫn mở.
6. **Mô hình phí sửa trong B và C chưa được duyệt**; không có khuyến nghị chọn phương án nào (quyền quyết định thuộc Codex và chủ dự án).
