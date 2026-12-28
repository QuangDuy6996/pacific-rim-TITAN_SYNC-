# BÁO CÁO ALPHA 0.4.0 • TITAN GEMINI (`ai/gemini`)

- **Nền đồng bộ:** Fast-forward từ `67cc9fd` lên Alpha 0.3.0 (`8cceb9f`) bằng `git merge --ff-only 8cceb9f` (bảo toàn 100% các bản sửa lỗi 0.3.0 của Codex & Claude: `Keybinds.load`/`indexOf`, `SaveOption`/`SaveBind`, `Boss Crush`, `Emergency Reactor`, `s.flood`, `tier`, `side`).
- **Phạm vi sửa đổi:** Chỉ trong `src/client/HudTutorial.luau`, `src/client/Keybinds.luau`, `src/client/HudLocale.luau`, `src/client/Hud.luau`, `src/client/Port.luau`, `tests/hud_ui.luau`, `tests/client_systems.luau`, `reports/GEMINI_040.md`, `PROGRESS.md`. **Không sửa** server, `Config.luau`, `Play.client.luau`, `Rig.luau`, `Effects.luau`, `tools/build.py` hay giao thức mạng.

---

## 1. Mã commit từng mốc trên nhánh `ai/gemini`

| Mốc | Commit | Tệp thay đổi | Nội dung chính |
|---|---|---|---|
| Đồng bộ nền | `8cceb9f` | *(fast-forward)* | Đồng bộ Alpha 0.3.0 trước khi sửa |
| Mốc 1 | `cfc5e83` | `src/client/HudTutorial.luau`, `tests/hud_ui.luau` | Chỉnh hướng dẫn sang đúng ranh giới **0–15 / 15–45 / 45–90s**, một gợi ý mỗi lúc, ưu tiên nguy hiểm (`Crush` giữ nguyên sửa lỗi 0.3.0 → `Counter` → `Wind`/`Shock` → `Heat ≥ 70`), tách chuẩn vai trò `Solo` / `Left` / `Right` (không gợi ý `Gun` cho `Left` hay `Pin` cho `Right`), thay toàn bộ phím cứng (`B`, `H`) bằng ánh xạ thực theo thiết bị (`pc` / `touch` / `gamepad`). Viết test TDD tái hiện ranh giới 15/45/90s, 2 ngôn ngữ, 3 kiểu nhập trước khi sửa. |
| Mốc 2 | `4161ddb` | `src/client/Keybinds.luau`, `src/client/HudLocale.luau`, `src/client/Hud.luau`, `tests/client_systems.luau`, `tests/hud_ui.luau` | Rà và thay toàn bộ nhắc phím cố định (`H`, `K`, `Q`, `Shift`, `F`, `E`, `B`, `J`, `Y`, `R`, `T`, `V`, `L`) bằng `Keybinds.inputLabel`, `Keybinds.formatRoleCard`, `Keybinds.formatReportTip` (chỉ dùng phím tay cầm thực sự có trong `Play.client.luau`, hành động không có phím tay cầm dẫn về `D-Pad ↑`; Touch không hiện ký hiệu phím PC). Cập nhật động 20 nút Menu lệnh, thẻ vai trò, nút ngữ cảnh, bỏ phiếu Đợt 3 (ghi rõ hòa/hết giờ ưu tiên Bơm và hậu quả ngập -44% tốc của Pháo Ray), cảnh báo mất điện (`s.blackout > t`), mục tiêu đoàn xe & trụ neo (thêm 4 điểm `■` trụ neo lên radar), và phần tổng kết hiển thị tác động thực của nhánh Đợt 3 + tiến độ đoàn xe/sơ tán/trụ neo kích hoạt từ dữ liệu hiện có. |
| Mốc 3 | `a8f693b` | `src/client/Port.luau` | Làm nổi bật **4 trụ neo** (giữ nguyên tọa độ va chạm `(-62,-55)`, `(62,-55)`, `(-62,55)`, `(62,55)`) bằng đế chữ thập hổ phách sát sàn (`y=0.12`, thấp hơn hẳn vòng báo đòn `y=2.35`), vòng trắng/hổ phách tương phản cao, đèn đỉnh và nhãn 3D `BillboardGui` VI/EN (`■ TRỤ NEO / PYLON +75`, `AlwaysOnTop=false`). Làm nổi bật **hành lang đường xe sơ tán** (`z=90`, vạch biên hổ phách-trắng + mũi tên chữ V chỉ hướng `+X` sát sàn `y=0.08`), **cổng thoát** (`x=96`, nhãn `▸ CỬA THOÁT / EXIT`) và nâng tương phản **đoàn xe** (dải nóc trắng, đèn pha `+X`, nhãn `▰ ĐOÀN XE / CONVOY →`) đọc rõ cả ở `Lite` và `blackout`. |
| Nhật ký | *(commit kế tiếp)* | `reports/GEMINI_040.md`, `PROGRESS.md` | Báo cáo kết quả, đề nghị dữ liệu Codex và hướng dẫn test màn hình nhỏ / tay cầm thật |

---

## 2. Kết quả kiểm thử thực tế (CLI Luau / Rojo / Lune — CHƯA chạy Roblox Studio)

> **Lưu ý trung thực:** Toàn bộ kiểm thử dưới đây thực hiện ngoại tuyến bằng bộ công cụ `../kit` (Luau CLI, Rojo, Lune) trên Windows PowerShell 5.1. **Chưa chạy nghiệm thu trực quan trong Roblox Studio, chưa thử trên điện thoại/màn hình nhỏ thật và chưa thử trên tay cầm thật.**

| Bài kiểm thử | Lệnh đã chạy | Kết quả |
|---|---|---|
| Phân tích kiểu Luau strict | `luau-analyze src/client/HudTutorial.luau src/client/Keybinds.luau src/client/HudLocale.luau` | **ĐẠT** (0 lỗi, 0 cảnh báo) |
| Unit test HUD & Tutorial (ranh giới 15/45/90s, 2 ngôn ngữ, 3 thiết bị, Crush, đổi phím & reset) | `luau tests/hud_ui.luau` | **ĐẠT** (`PASS hud_ui`) |
| Unit test Keybinds, CodexData, Cinematic (gồm `inputLabel`, `formatRoleCard`, `formatReportTip`, không bịa nút Gamepad) | `luau tests/client_systems.luau` | **ĐẠT** (`PASS client_systems`) |
| Build & bộ kiểm thử đầy đủ dự án | `../kit/python.exe -X utf8 tools/build.py` | **ĐẠT TOÀN BỘ** (10 KLOC → 338 KB bytecode; **28/28 script khớp nguồn**; `edit view 777 parts`; toàn bộ 18+ bộ test Luau & 2 lượt `lune run tests/check` PASS) |
| Kiểm thử rò rỉ 10 trận liên tiếp (Lite/Cinema) | `lune run tests/perf_leak` | **ĐẠT** (`10 rounds Lite/Cinema, 0 runtime Instance.new in 300f combat, parts=760/837, connections=120`) |

---

## 3. Thông báo & Đề nghị cho Codex

1. **Hai tệp sinh tự động chưa commit (theo đúng yêu cầu `GEMINI_040.md`):**
   - Sau khi chạy `../kit/python.exe -X utf8 tools/build.py`, hai tệp `build/TitanSync.rbxlx` và `reports/tests.txt` đã thay đổi trong working tree nhưng **không được stage/commit**. Nhờ Codex chạy lại `tools/build.py` và tái sinh/chốt `build/TitanSync.rbxlx` + `reports/tests.txt` khi tích hợp.
2. **Đề nghị bổ sung trường dữ liệu phía server (nếu muốn hiện kết quả riêng cho pha cứu đoàn xe ở 45–90s):**
   - Hiện tại client chỉ hiển thị những sự kiện xác nhận từ dữ liệu có sẵn (`s.pins`, `s.cart`, `s.saved`, `s.branch`, `s.blackout`, `s.side.ok`, `s.flood`).
   - Dữ liệu hiện có chưa phân biệt được sự kiện *"người chơi vừa đẩy quái tách khỏi đoàn xe sơ tán"* (như nêu ở mục 03 MASTER_PROMPT & REVIEW_040). Đề nghị Codex/Claude cân nhắc thêm trường nhẹ như `s.convoySaved` (boolean hoặc timestamp khi đẩy quái ra khỏi bán kính đe dọa quanh `s.cart`) để `HudTutorial` và `Hud` báo kết quả tức thì mà không phải suy đoán.
   - Đề nghị bổ sung tùy chọn cảnh báo trước vài giây cho sự kiện ngập (`s.floodWarnAt`) hoặc mất điện (`s.blackoutWarnAt`) nếu muốn HUD báo trước khi hiệu ứng địa hình bật.
3. **Lưu ý không sửa `Play.client.luau`:** Nhãn `BillboardGui` 3D trong `Port.luau` đang dùng định dạng song ngữ rút gọn (`TRỤ NEO / PYLON +75`, `ĐOÀN XE / CONVOY →`, `CỬA THOÁT / EXIT`) để đọc được ngay cả ở VI và EN mà không cần thay đổi chữ ký `port(s, state.lite)` trong `Play.client.luau`. Nếu Codex muốn đổi ngôn ngữ động cho nhãn 3D sau này, có thể truyền thêm tham số `lang` tùy chọn vào `port(s, state.lite, lang)`.

---

## 4. Danh sách kiểm thử thủ công cần chạy trên Studio, Màn hình nhỏ & Tay cầm thật

### A. Trên Roblox Studio (PC & 2 client Dual)
1. **Hướng dẫn 90 giây đầu (0–15 / 15–45 / 45–90s):** Vào Solo và 2-client Dual (Left/Right), kiểm tra chuyển mốc đúng giây 15, 45 và ẩn ở giây 90; kiểm tra nút `BỎ QUA ✕`; xác nhận khi Leviathan dùng `Crush` ở Pha 2 hoặc quái vào `Wind`, gợi ý khẩn cấp ghi đè ngay lập tức; xác nhận hướng dẫn ẩn hoàn toàn khi xem Replay và khi vào Phòng tập (`mode == 9`).
2. **Đổi phím & Reset:** Mở `PHÍM / TRỢ NĂNG`, đổi `Repair (H → U)`, `Guard (Q → Space)`, `Target (B → N)`, `Pin (F → P)`, `Gun (E → O)`, `Cannon (Y → I)`, `Burst (J → M)`. Xác nhận toàn bộ 20 nút Menu lệnh, thanh hồi chiêu `SỬA / KỸ NĂNG`, thẻ vai trò góc dưới phải, thông báo `Parry` / `Lộ lõi` / `Viện binh` / `Pháo ray`, hướng dẫn 90s và mẹo màn hình Tổng kết đều đổi theo phím mới; bấm `MẶC ĐỊNH` và kiểm tra trở về `H/Q/B/F/E/Y/J`.
3. **Độ rõ Cảng Đêm (Lite & Cinema & Mất điện):** Bật tắt `L` (`Lite` / `Cinema`) và thử pha mất điện (`blackout`): xác nhận 4 trụ neo (đế chữ thập + vòng sáng + nhãn `TRỤ NEO / PYLON +75`), hành lang đường xe (vạch biên + mũi tên chỉ hướng `+X`), cổng thoát (`CỬA THOÁT / EXIT`) và đoàn xe (`ĐOÀN XE / CONVOY →`) nổi bật rõ ràng và **không che vòng báo đòn** (`y = 2.35 / 2.52`) hay lệch vị trí va chạm khi đẩy quái vào trụ neo.
4. **Hai nhánh Đợt 3 & Tổng kết:** Chơi trọn 1 lượt `Pump` và 1 lượt `Rail`, kiểm tra hộp bỏ phiếu Đợt 3, thông báo ngập/mất điện, và dòng tác động Đợt 3 + tiến độ đoàn xe/sơ tán/trụ neo trên màn hình Tổng kết.

### B. Trên Màn hình nhỏ (Mobile / Tablet Emulator & thiết bị cảm ứng thật)
1. Kiểm tra ở độ phân giải nhỏ (ví dụ iPhone SE / 16:9 / 19.5:9) với cả **tay phải** và **tay trái (`Đổi tay Mobile`)**: xác nhận `readout`, `tutBox`, `trainBox`, `radar`, `vote`, `emergency`, `context`, joystick và 4 nút cảm ứng không chồng lấn, không bị cắt chữ trên nút nhiệm vụ 2 dòng.
2. Xác nhận trên chế độ cảm ứng (`TouchEnabled` không có bàn phím): **không còn hiện phím PC** (`[Q]`, `[H]`, `[E]`, `[F]`, `[R]`, `[T]`, `[L]`, `[V]`, `1 •`, `2 •`) trên thanh hồi chiêu, bảng lệnh, nút ngữ cảnh, bỏ phiếu Đợt 3 hay hướng dẫn 90s.
3. Kiểm tra độ đọc của nhãn 3D `BillboardGui` trụ neo / đoàn xe ở khoảng cách 40–150 studs trên màn hình điện thoại (không quá to che quái, không quá nhỏ khó đọc).

### C. Trên Tay cầm thật (Gamepad Xbox / PlayStation)
1. Cắm tay cầm thật và kiểm tra mọi nút đang có ánh xạ trong `Play.client.luau` (`LS`, `RS`, `RT`, `LT`, `RB`, `LB`, `X`, `Y`, `B`, `D-Pad ↑/→/←/↓`).
2. Xác nhận thẻ vai trò góc dưới phải, thanh hồi chiêu (`B SỬA • D-Pad ↑ KỸ NĂNG`), hướng dẫn 90s (kể cả `B` sửa máy ở 45–90s và `D-Pad →` đổi điểm yếu cho ghế Right), `Crush` (`LT`/`RB`), nút ngữ cảnh (`[Y]`) và bảng lệnh đều chỉ hiển thị đúng phím tay cầm hiện hữu, không nhắc nút tay cầm chưa gán.
3. Kiểm tra di chuyển focus UI bằng tay cầm (`Gui.SelectedObject`) trên Hangar, Bỏ phiếu Đợt 3 (`vPump`/`vRail`), Bảng lệnh và màn hình Tổng kết.

---

## 5. Rủi ro còn tồn tại

- **Chưa kiểm chứng trực quan kích thước chữ trong Studio:** Nhãn `BillboardGui` trên 4 trụ neo, cổng thoát và đoàn xe (`172×26 px`, `MaxDistance 200–220`) cần xem thực tế trong Studio để tinh chỉnh nếu hơi nhỏ/to ở góc camera xa.
- **Số Part sân cảng tăng nhẹ (`727 → 777` ở edit view, `710/787 → 760/837` trong `perf_leak`):** Toàn bộ là Part tĩnh `Anchored = true, CanCollide = false, CastShadow = false` (tạo 1 lần duy nhất, 0 allocation runtime), nhưng vẫn cần đo FPS p95 thực tế trên Intel UHD Graphics & điện thoại yếu trong Studio.
- **Chuỗi thông báo server (`s.notice` trong `Battle.luau`) và `C.info[9]` (`Config.luau`):** Còn vài chuỗi tiếng Việt xuất từ server chứa chữ `E`, `Q`, `H`, `T` (thuộc phạm vi `Battle.luau`/`Config.luau` ngoài phạm vi sửa của Gemini); cần Codex/Claude rà đồng bộ nếu muốn mọi thông báo server cũng theo ánh xạ phím tùy biến.
