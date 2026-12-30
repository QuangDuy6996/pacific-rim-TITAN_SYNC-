# DeepSeek • D0 Audit — luồng thưởng, tiến trình và kinh tế hiện có

## 1. Bằng chứng môi trường

- Repo: `C:/Users/QUANG DUY/Documents/TITAN_SYNC/TITAN_DEEPSEEK`; nhánh `ai/deepseek`; HEAD `a587f1f77e48b2303d45a9dd588a415956d71689`.
- `PREFLIGHT.md` đã ghi và đọc lại thành công; đây là kiểm chứng write/readback trong phạm vi được phép.
- Công cụ: `kit/lune.exe` 0.11.2, `kit/luau.exe`, `kit/luau-analyze.exe`. Không có `rojo/selene/stylua` trên PATH.
- Test nền chạy thực tế, đều exit 0:
  - `luau tests/record.luau` — 6 PASS (migration, dữ liệu lạ, lease, mất phản hồi, receipt bound, option).
  - `luau tests/ledger.luau` — 4 PASS (biên tần suất, 200 lần gửi thành 4 lần trả, journal, Season, equip/salvage).
  - `luau tests/rewards040.luau` — PASS toàn bộ mission × tier × bonus × route × thắng/thua và receipt trùng.

## 2. Luồng phần thưởng thật (đọc mã, không sửa)

1. `Host.settle()` (`src/server/Host.server.luau:328-361`) chạy khi trận đã có `match.status`, gọi `record()` chụp hư hại, gọi `O.complete(match)` rồi mới xét thưởng.
2. Điều kiện nhận: không phải phòng tập (`match.mode ~= 9`), thời gian tham gia `u.engaged >= 4` và tổng `damage + block + aid + combo >= 1`.
3. Mỗi người nhận tạo event `kind="Result"` với `id = match.uid .. "/" .. u.id` (tức khóa trận + người chơi), `win`, `bonus` từ mục tiêu phụ, `cap = B.cap(match)`, `partner`, `week = floor(os.time()/604800)`, `foe`, `frame`, `item` rolled bởi server, `route`, `wave`.
4. `P.write(u, event)` (`Profiles.luau:125-130`) gán `event.at = os.time()` rồi gọi `P.change(u, ...)`, thực chất là `Rec.change(db, u.id, u.token, now, fn)`.
5. `Profiles.retry()` (`Profiles.luau:29-40`) thử tối đa 4 lần, có backoff khi chạy DataStore thật. `P.change` giữ khóa cục bộ `u.writing`; thành công cập nhật `u.p`; thất bại đặt `u.readonly` và không trả tiền lần hai.
6. `Record.change()` (`Record.luau:223-239`) chỉ cho callback chạy khi `schemaVersion == I.schema` và `session.token` trùng token của server; gia hạn lease 150 giây, làm mới 60 giây.
7. `Inventory.apply()` (`Inventory.luau:79-211`) kiểm tra receipt, floor thời gian, rồi cộng thưởng:
   - Thắng: `120 + min(cap, 10*bonus)` CR; `12` phế liệu; `+1` win/weekly; mastery theo frame; mỗi 3 win/tuần thêm `25` phế liệu; bond/partner hoặc solo; rơi item (kho dưới 80) hoặc +30 phế liệu khi đầy; codex theo `foe`; legacy tối đa 12.
   - Thua: `20` CR và `3` phế liệu (không tăng win/mastery/item).
   - Receipt được ghi sau khi áp dụng; kho receipt giới hạn 200 và có `floor` chặn phát lại.
8. `Battle.cap()` (`Battle.luau:339-341`) = `floor(C.missions[mode].cap * C.tiers[tier].cap)`. Trần nhiệm vụ 30–45 CR (trừ phòng tập 0); hệ số độ khó 1 / 1.5 / 2.

## 3. Tính năng đã có

| Nhóm | Đã có | Nguồn |
|---|---|---|
| Lưu hồ sơ | `Record` thuần logic, `memory()` giả lập atomic deep-copy, migrate theo bước, backup bản cũ một lần | `src/server/Record.luau` |
| Lease | Một server sở hữu pilot; token đổi khi mở; hết hạn 150 s; `close` nhường ngay | `Record.open/change/close` |
| Adapter live | `Profiles` bọc Record, persist tắt mặc định, retry, readonly khi lỗi, vault read/update | `src/server/Profiles.luau` |
| Thưởng trận | CR/phế liệu/item/win/weekly/mastery/bond/codex/legacy, receipt idempotent | `Inventory.luau` |
| Chống trùng | Receipt id, floor, kho tối đa 200; event id theo trận + người chơi | `Inventory.luau:59-89`, `Host:343-356` |
| Kết thúc trận | Điều kiện tham gia, chặn phòng tập, ghi hồ sơ sau khi server xác nhận kết quả | `Host.settle()` |
| Kinh tế hiện có | START 120, DEFEAT 20, craft 120 CR + 45 scrap, tune 50–180 CR + 18 scrap, fuse 90 CR, evolve 300 CR + 18 scrap, recycle 3×bậc, weekly +25 scrap | `Inventory.luau`, `Config.luau` |
| Thời lượng | Survival thắng khi tới 330 s; limit mặc định 1200 s; Elimination limit 660 s | `Battle.luau:1704,1937-1941`, `Config.luau` |
| Sửa chữa | Hư hại 24 bộ phận, snapshot việc/thời gian sửa; sửa miễn phí, tự động, không ghi hồ sơ | `BattleDamage.luau`, `DYNAMIC_REPAIR050.md` |
| Tiến trình hiện có | `wins`, `solo`, `bonds`, `mastery`, `codex`, `legacy`, `weekly`; **chưa có XP/cấp phi công** | `Inventory.luau`, `Record.luau` |
| Kiểm thử | Reward, migration, lease, lost-response, ledger, Host hai ghế, bot mô phỏng | `tests/record.luau`, `tests/ledger.luau`, `tests/rewards040.luau`, `tests/claude_dual040.luau`, `tests/claude_pilots.luau` |

## 4. Rủi ro phát hiện

### R1 — `Inventory.apply` chấp nhận payload số thiếu kiểm tra (bằng chứng chạy thực tế)

Thử trực tiếp `Inventory.apply` với bản sao `I.new()` trong Luau CLI:

- `bonus = -100`, `cap = 30` → thành công, `credits = -880`, thông báo `+-880 CR`, vẫn ghi receipt. Đây là lỗi logic rõ ràng: trừ tiền thay vì từ chối.
- `cap = 0/0` (NaN) → `credits = NaN`; `cap = math.huge, bonus = math.huge` → `credits = inf`.
- `event.id = nil`: cộng CR/phế liệu/item/win trước, sau đó ném lỗi `table index is nil` tại `I.receipt`; bảng hồ sơ đã bị sửa dở nhưng không có receipt. Khi gọi qua `Record.change`, callback ném lỗi nên DB copy không commit, nhưng hàm thuần không atomic.
- `event.item = nil`: vẫn trả CR và ghi nhận win nhưng không thêm item (msg `+120 CR / —`).
- `frame = NaN` hoặc `foe = math.huge`: ném lỗi giữa chừng sau khi đã cộng một phần; `week = "x"` ném lỗi so sánh.
- `at = NaN`/`inf` được chấp nhận, receipt lưu giá trị bất thường; `at` không hữu hạn có thể làm hỏng logic `floor` khi trim.

Trong live hiện tại `Host.settle()` tạo event từ dữ liệu server (frame/mode/tier hợp lệ, bonus/cap nguyên không âm), nên đây chủ yếu là lỗ hổng phòng thủ theo chiều sâu khi tích hợp thêm hoặc nếu dữ liệu bị lỗi. Đề xuất patch cho Codex: xem `reports/deepseek/D1_REWARD_TESTS.md` mục “Đề xuất patch”.

### R2 — Kết nối mất phản hồi và giới hạn retry

- Khi `db.update` đã ghi nhưng ném lỗi, retry lặp cùng event id; receipt chặn trả lần hai (test hiện có + D1). Không phát hiện trả trùng.
- Tuy nhiên `Profiles.retry` chỉ thử 4 lần rồi bỏ và đặt `u.readonly`; phần thưởng không được lưu vào hàng đợi bền. Kết quả là **có thể mất thưởng khi DataStore lỗi kéo dài**, không phải trả trùng. Codex cần quyết định outbox/đối soát nếu muốn bảo đảm “ít nhất một lần”.
- `P.close` không kiểm tra kết quả sau retry; nếu close thất bại, lease có thể giữ tới 150 s khiến lần mở ở server khác bị từ chối tạm thời.

### R3 — Mốc tuần

- Live dùng `week = floor(os.time()/604800)`, tức tuần cố định theo epoch Unix và đổi vào **00:00 UTC thứ Năm**, không phải thứ Hai. `Inventory.apply` chỉ reset khi `event.week > p.week`.
- Nếu tích hợp nhiệm vụ tuần D3, phải thống nhất mốc tuần (đề xuất module D3 dùng thứ Hai 00:00 UTC) hoặc thay đổi live có chủ đích; không âm thầm trộn hai định nghĩa.
- Event trễ từ tuần cũ vẫn được trả thưởng và có thể cộng vào `weekly` hiện tại nếu đến sau khi đã reset tuần mới.

### R4 — Chống lạm dụng & thiết kế

- Ngưỡng đóng góp thấp (`engaged >= 4` giây và tổng điểm >= 1) cho phép đi ké; đây là vấn đề đã ghi ở `CLAUDE_040_ADVANCED.md`, chưa sửa.
- Thưởng dùng `event.at` mặc định `os.time()` phía server; không nhận từ client. Nếu đồng hồ server lùi, giao dịch mới có thể bị coi là quá cũ; nếu đồng hồ nhảy, không thể trả trùng do receipt.
- Trần kho 80 item chuyển thành +30 scrap; hồ sơ không có chuỗi kiểm tra toàn bộ `items` sau mỗi lần thêm trong `Rec.check` (chỉ ở migrate), nhưng item do server roll.
- Sửa chữa hiện miễn phí, không lưu hồ sơ; mọi giá sửa D2/D3 chỉ là mô hình đề xuất, chưa nối live.
- Chưa có XP, cấp phi công, thành tích, nhiệm vụ tuần, kiểm kê nguyên liệu, chế tạo, nghiên cứu trong runtime. D3 phải là module thuần, mặc định không nối live, không tạo kho lưu riêng.

## 5. Điểm nối đề xuất cho D3 và Codex

1. Gọi phần tiến trình **sau khi** server xác nhận `match.status` trong `Host.settle()`, cùng nhịp với event Result; tuyệt đối không nhận `Result`/XP/cấp/giá sửa từ client.
2. Thực hiện mọi thay đổi hồ sơ trong **một callback `P.change`/`Rec.change`** (một lease, một atomic update), không mở DataStore hoặc khóa lưu riêng.
3. Dùng `event.id` ổn định theo `match.uid .. "/" .. userId` và ghi nhận idempotency vào chính hồ sơ; nên gọi `Inventory.apply` và module tiến trình theo thứ tự xác định trong cùng callback để retry an toàn.
4. D3 chỉ đọc `p` hiện có, thêm nhánh dữ liệu mở rộng có phiên bản (ví dụ `p.deepseek`) theo cách chịu được hồ sơ cũ/thiếu khóa; không sửa `Record.check`, `Inventory`, `Config` hay `Host`.
5. Báo giá sửa chữa nên nhận snapshot hư hại hoặc summary từ `BattleDamage`/mô phỏng, trả breakdown; không tự trừ CR. Trừ tiền thật (nếu sau này Codex bật) phải là bút toán server trong cùng giao dịch và kiểm tra số dư.
6. Các đề xuất XP/cấp/thành tích/nhiệm vụ/giá sửa cần được Codex rà lại cùng chủ dự án trước khi nối; D2 chỉ mô phỏng kịch bản, không đổi balance.

## 6. Kết luận D0

Đủ quyền đọc/ghi/terminal; đúng repo/nhánh; baseline test xanh; luồng lưu và phần thưởng đã được lập bản đồ. Không sửa mã live. Chuyển sang D1: bộ test Luau riêng dùng fake DB trong bộ nhớ, kiểm thử Record/Inventory/Profiles thật ở mức có thể, tái hiện các lỗi R1 bằng test và ghi rõ phần mô phỏng.
