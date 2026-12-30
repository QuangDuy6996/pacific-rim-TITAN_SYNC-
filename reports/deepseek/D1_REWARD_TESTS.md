# DeepSeek • D1 — Kiểm thử nhận thưởng đúng một lần

Ngày UTC: 2026-12-30. Nền `a587f1f` + commit D0. Không sửa `Record.luau`, `Profiles.luau`, `Inventory.luau`, `Host`, `Config` hay test cũ; mọi kiểm thử mới nằm trong `tests/deepseek/`.

## 1. Kết quả chạy thực tế

| Lệnh (chạy tại gốc repo) | Kết quả | Loại |
|---|---|---|
| `luau tests/deepseek/reward_once.luau` | **7 PASS / 0 FAIL**, exit 0 | Record + Inventory thật, giả lập DB trong bộ nhớ |
| `lune run tests/deepseek/profiles_retry.luau` | **4 PASS / 0 FAIL**, exit 0 | Profiles + Record + Inventory thật; service Roblox giả lập, DB dùng chung trong bộ nhớ |
| `luau tests/deepseek/edge_validation_repro.luau` | **1 SAFE / 19 BUG-REPRO**, exit 1 theo thiết kế | Tái hiện lỗi đầu vào xấu; **suite đỏ có chủ đích** đến khi Codex vá R1 |
| `luau tests/record.luau` | 6 PASS, exit 0 | Baseline cũ |
| `luau tests/ledger.luau` | 4 PASS, exit 0 | Baseline cũ |
| `luau tests/rewards040.luau` | PASS, exit 0 | Baseline cũ |
| `lune run tests/claude_dual040.luau` | 7 PASS, exit 0; có `PASS leaving at the reward pays exactly once` | Boot **Host thật** với nhiều người chơi mô phỏng, không client/network thật |

Lưu ý: test đỏ của D1 là test tái hiện lỗi, không phải lỗi test. Bằng chứng chi tiết:

- `injected timeout after write landed`: DB giả ghi xong rồi ném lỗi. `Rec.change` ném ra ngoài; lần gửi lại cùng `event.id` trả `"Đã xử lý"`; CR vẫn chỉ tăng một lần; không có receipt thứ hai.
- Với `Profiles` thật, lỗi sau commit được `Profiles.retry` bắt và thử lại ngay; lời gọi `P.write` trả `"Đã xử lý"` sau retry, `u.readonly` vẫn `nil`, số dư không đổi lần hai.
- Hai phiên S1/S2 dùng chung DB: S2 bị từ chối khi lease còn hạn; S1 gia hạn lease bằng lần ghi; sau 150 s im lặng S2 tiếp quản token mới; token cũ không ghi được, không đóng được lease của S2; S1 chuyển `readonly`; S2 ghi đúng một lần.
- Reconnect (đóng sạch rồi mở lại) cấp token mới, lease mới; gửi lại kết quả cũ vẫn no-op.
- Hồ sơ `schemaVersion=1`: `Rec.open` tạo backup `backup:1:<id>` y nguyên bản cũ; receipt cũ (mốc 0) vẫn chặn; thưởng mới trả đúng một lần; win thứ 3 trong tuần cộng đúng +25 phế liệu một lần.
- Sai người chơi: token pilot A gọi vào key pilot B (hoặc ngược lại, token rác) nhận `"Mất quyền ghi hồ sơ"`, hồ sơ B không đổi; chỉ đúng chủ + token mới ghi được.

## 2. Ma trận kịch bản

| Kịch bản | Nơi kiểm | Mã thực hay mô phỏng | Kết quả |
|---|---|---|---|
| Trả thưởng lần đầu (thắng/thua, cap 30–45, bonus, item) | `reward_once`, `profiles_retry` | `Inventory.apply`, `Battle.cap`, `Record`, `Profiles` thật | PASS |
| Gửi lại 25 lần cùng kết quả | `reward_once` | Record + Inventory thật, DB giả | PASS, no-op |
| Ghi xong rồi mất phản hồi | `reward_once`, `profiles_retry` | DB giả ném lỗi sau khi ghi; adapter thật | PASS, không trả lần hai |
| Hai phiên tranh lease | `reward_once`, `profiles_retry` | Tuần tự trên DB giả atomic (không phải đa luồng/DataStore thật) | PASS |
| Reconnect / close rồi mở lại | `reward_once`, `profiles_retry`, `claude_dual040` | Record/Profiles thật; Host thật trong test cũ | PASS |
| Dữ liệu cũ schema 1 | `reward_once`, `profiles_retry` | `Rec.migrate/open` thật | PASS, backup nguyên vẹn |
| Dữ liệu mới hơn / hỏng | `reward_once` | Record thật | PASS, không ghi đè |
| Sai người, sai token | `reward_once`, `profiles_retry` | Record/Profiles thật | PASS, bị chặn |
| Số âm/NaN/vô cực/thiếu trường | `edge_validation_repro` | Inventory thật, payload độc hại cố ý | **19 BUG-REPRO** (R1) |
| Trọng tâm: client không tự trừ/cộng tiền | Toàn bộ D1 + `Host.settle` | Host chỉ tạo `Result` phía server; test mới không gọi Host từ client | Không có đường client trong mã đã đọc |

Phần **mô phỏng** trong các test mới: Roblox service (`game`, `HttpService`, `task`, `os.time`) và database đều là bản giả trong bộ nhớ; không có DataStore thật, không có hai máy chủ/mạng thật, interleaving là tuần tự có kiểm soát. Phần **mã thực**: `Profiles.luau`, `Record.luau`, `Inventory.luau`, `Config.luau`, `Battle.luau` (tính cap), `BattleDamage` không dùng ở D1. `tests/claude_dual040.luau` cũ đã boot Host thật với player giả nên bổ sung bằng chứng end-to-end.

## 3. Lỗi D1 xác nhận bằng test (R1)

Chạy `edge_validation_repro.luau` cho kết quả thực tế:

| Đầu vào xấu | Hành vi hiện tại của `Inventory.apply` | Mức |
|---|---|---|
| `bonus=-100` | Nhận, cộng `-880 CR`, thông báo `+-880 CR`, ghi receipt | Cao nếu dữ liệu không được kiểm soát |
| `cap=-100, bonus=100` | Nhận, chỉ cộng 20 CR thay vì từ chối | Trung bình |
| `bonus=NaN` / `bonus=+inf` | Bị `math.min` che một phần, vẫn nhận và trả 150 CR | Trung bình |
| `cap=NaN` | Nhận, `credits=NaN` | Cao |
| `cap=+inf, bonus=+inf` | Nhận, `credits=+inf` | Cao |
| `at=NaN` / `at=+inf` | Nhận và ghi receipt bất thường | Trung bình |
| `week=NaN` | Nhận, không reset tuần đúng | Trung bình |
| `week="week"` | Ném lỗi so sánh | Thấp |
| `frame=NaN` / `frame=0` | NaN: ném lỗi sau khi đã cộng CR/scrap; 0: nhận, mastery[0] tăng | Trung bình |
| `foe=+inf` / `foe=-1` | inf: ném lỗi giữa vòng lặp sau khi cộng; -1: nhận, bỏ qua codex | Trung bình |
| `win="yes"` | Nhận như thắng | Thấp |
| Thiếu `id` | Cộng CR/scrap/win/item rồi ném `table index is nil`; không receipt | Cao nếu gọi trực tiếp |
| `id=""` | Nhận, dùng khóa rỗng | Thấp |
| Thiếu `item` khi thắng | Vẫn trả CR, ghi win, không có item | Trung bình |
| `item.uid=""` | Vẫn nhận và cấp item uid rỗng | Thấp |

Đánh giá: live hiện tại tạo event trong `Host.settle()` từ số liệu server, id luôn là chuỗi `match.uid .. "/" .. userId`, frame/foe/week/cap/bonus hợp lệ. Vì vậy đây là lỗ hổng phòng thủ theo chiều sâu, chưa chứng minh khai thác được từ client. Tuy nhiên hàm được thiết kế như cổng cuối của ledger nên phải từ chối payload xấu một cách nguyên tử: kiểm tra trước mọi thay đổi, không ném lỗi giữa chừng.

## 4. Đề xuất patch cho Codex (chưa áp dụng — ngoài phạm vi DeepSeek)

Thêm helper gần đầu `src/server/Inventory.luau` (sau các hằng số):

```lua
local function finite(n: any): boolean
    return type(n) == "number" and n == n and n ~= math.huge and n ~= -math.huge
end
local function whole(n: any, lo: number, hi: number): boolean
    return finite(n) and n % 1 == 0 and n >= lo and n <= hi
end
local function validDrop(v: any): boolean
    return type(v) == "table"
        and type(v.uid) == "string" and v.uid ~= "" and #v.uid <= 128
        and whole(v.tier, 1, #I.tiers) and whole(v.grade, 1, #I.grades)
        and type(v.trait) == "boolean" and (v.origin == "Earned" or v.origin == "Bound")
        and whole(v.rerolls, 0, 1000000) and whole(v.version, 1, 1000000)
end
```

Sửa đầu `I.apply(p, event)` (trước nhánh `Result`) thành thứ tự dưới đây. Điểm quan trọng: validate **trước** khi sửa `p.week`, `p.credits`, `p.scrap`, `p.items` hay bất kỳ trường nào:

```lua
function I.apply(p: any, event: any): string
    if type(p) ~= "table" or p.schemaVersion ~= I.schema then
        return "Sai phiên bản hồ sơ"
    end
    if type(event) ~= "table" or type(event.id) ~= "string" or event.id == "" or #event.id > 160 then
        return "Mã giao dịch không hợp lệ"
    end
    if type(p.receipts) ~= "table" then
        return "Hồ sơ không hợp lệ"
    end
    if p.receipts[event.id] then
        return "Đã xử lý"
    end
    local at = if event.at == nil then os.time() else event.at
    if not whole(at, 0, 9007199254740991) then
        return "Thời điểm không hợp lệ"
    end
    if at <= p.floor then
        return "Yêu cầu quá cũ"
    end
    local k = event.kind
    local msg = ""
    if k == "Result" then
        local cap = if event.cap == nil then 30 else event.cap
        local bonus = if event.bonus == nil then 0 else event.bonus
        if type(event.win) ~= "boolean"
            or not whole(event.week, 0, 1000000)
            or not whole(event.frame, 1, 64)
            or not whole(event.foe, 0, 16)
            or not whole(event.wave, 0, 1000000)
            or not whole(cap, 0, 1000000)
            or not whole(bonus, 0, 1000000)
            or type(event.route) ~= "string" or #event.route > 32
            or (event.partner ~= nil and (type(event.partner) ~= "string" or #event.partner == 0 or #event.partner > 64))
            or (event.win and #p.items < 80 and not validDrop(event.item))
        then
            return "Kết quả trận không hợp lệ"
        end
        if event.week > p.week then
            p.week = event.week
            p.weekly = 0
        end
        local n = if event.win then 120 + math.min(cap, 10 * bonus) else 20
        -- Phần còn lại giữ nguyên I.apply hiện tại, chỉ dùng cap/bonus đã validate.
```

Lưu ý tích hợp cho Codex:

- Giữ thứ tự kiểm receipt trước `at` để event trùng luôn trả `"Đã xử lý"` (tương thích hành vi cũ); nhưng phải kiểm `id` trước khi ghi receipt.
- Nên bổ sung kiểm tra bất biến số dư (`p.credits`, `p.scrap` hữu hạn, nguyên, không âm, dưới 1e12) và tránh tràn số khi cộng; `Record.check` đã kiểm khi mở hồ sơ nhưng `I.apply` vẫn nên tự vệ.
- Với item: nếu kho đã đủ 80, event thắng không cần item (chuyển +30 scrap như hiện tại) nên điều kiện `validDrop` chỉ áp dụng khi `#p.items < 80`.
- Sau khi vá, chạy lại `luau tests/deepseek/edge_validation_repro.luau`; kỳ vọng **0 BUG-REPRO** và toàn bộ `reward_once`, `profiles_retry`, `tests/record`, `tests/ledger`, `tests/rewards040`, `tests/claude_dual040` vẫn xanh. Nếu hành vi cũ được sửa, test repro sẽ tự thành suite xanh và không còn exit 1.
- Không gộp kiểm tra mới vào `Record.check` chỉ để tránh thay đổi schema; patch này giữ schema 2.

## 5. Cách chạy lại

```powershell
cd C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_DEEPSEEK
..\kit\luau.exe tests\deepseek\reward_once.luau
..\kit\lune.exe run tests\deepseek\profiles_retry.luau
..\kit\luau.exe tests\deepseek\edge_validation_repro.luau   # mong đợi đỏ đến khi R1 được vá
..\kit\lune.exe run tests\claude_dual040.luau
```

## 6. Kết luận D1

- Yêu cầu “nhận thưởng đúng một lần” đạt trên đường server hiện tại: receipt id, ghi xong mất phản hồi, gửi lại, reconnect, hai phiên tranh lease, dữ liệu cũ, sai người chơi đều được kiểm chứng bằng mã thật ở mức có thể.
- Rủi ro R1 được tái hiện bằng 19 test đỏ về kiểm tra đầu vào; không vá vì ngoài phạm vi ghi, đã kèm patch đề xuất.
- Rủi ro còn mở R2/R3 (retry tối đa 4 lần có thể mất thưởng khi outage kéo dài; tuần epoch thứ Năm) đã ghi ở D0, không thuộc phạm vi D1.
