# TITAN SYNC V4.0 — ALPHA 0.4.0 ADVANCED CLIENT REPORT (`ai/gemini`)

- **Phiên bản mục tiêu:** Alpha 0.4.0 (giữ nguyên, không tự nâng lên Alpha 0.5.0)
- **Workspace / Nhánh:** `TITAN_GEMINI` / `ai/gemini`
- **Nền đồng bộ:** Alpha 0.3.0 (`8cceb9f`), tiếp nối 4 commit Alpha 0.4.0 M1–M3 (`cfc5e83`, `4161ddb`, `a8f693b`, `ab928eb`)
- **Các commit mới hoàn thành (đợt Advanced Client):**
  1. `f6094db` — `Alpha 0.4.0: refine combat HUD, convoy states, poise bar, Bastion missiles, High Contrast and Hangar tradeoffs`
  2. `e02bbc4` — `Alpha 0.4.0: enhance mech locomotion (Striker double-cut, 3-hit chain, hitstun), LOD hysteresis and Boss/Enemy visuals`
  3. `99804a6` — `Alpha 0.4.0: add priority VFX pool, Boss/Convoy/Dodge FX, Night Harbor emergency lights and LOD hysteresis`
  4. `a55abfc` — `Alpha 0.4.0: add regression, 11-res layout, edge-case & 30-round leak tests and fix clamp/LOD/vote overlap`
  5. `0339e41` — `Alpha 0.4.0: fix Boss roar reset on replay, preserve base alpha on High Contrast toggle and clear lodCache`

---

## 1. Danh sách tệp đã chỉnh sửa / tạo mới (phạm vi Client & Tests)

| Tệp | Loại | Tóm tắt thay đổi |
| :--- | :---: | :--- |
| `src/client/Hud.luau` | Sửa | Thêm thanh Poise (`ui.poiseGauge`), chỉ thị `ui.combatExtra` (Khựng `m.reel` / Tên lửa Bastion `m.load` / Chuỗi 3 đòn `m.chain`), đồng bộ 7 trạng thái `s.convoy.state` (`Wait`/`Come`/`Threat`/`Saved`/`Pin`/`Hit`/`Idle`) kèm `Locale.convoyResult` khớp Codex `46eb40f`, mũi tên radar ưu tiên đoàn xe bị chặn, phản hồi `Perfect Dodge` (`d.stat.dodge`), hiển thị bài tập Phòng tập (`s.drill` & `s.clean`), đánh đổi chuyên môn tại Hangar, chế độ `High Contrast` cục bộ bảo toàn độ mờ gốc, tách tọa độ `vote` (`y=286`) khỏi `emergency` (`y=488`). |
| `src/client/HudLocale.luau` | Sửa | Bổ sung đầy đủ khóa dịch song ngữ VI/EN (đối xứng 100%) cho đoàn xe (`convoySaved`/`Pin`/`Hit`/`Idle`, banner & objective `Come`/`Threat`), Poise, Tên lửa Bastion, Chuỗi 3 đòn, Khựng, Né hoàn hảo, Chuyển pha Boss, Phòng tập `s.drill`, Tương phản cao; thêm `Locale.convoyResult(lang, state, percent)` khớp hợp đồng `ai/codex` `46eb40f`, `Locale.keys()`, `Locale.hasKey()`. |
| `src/client/HudTutorial.luau` | Sửa | Ưu tiên cảnh báo đoàn xe `Come`/`Threat` theo đúng vai trò ghế & phím động; chỉ báo kết quả đoàn xe xác thực (`Saved`/`Pin`/`Hit`) từ `s.convoy.state`, tuyệt đối không suy diễn từ `s.pins`; tổng quát hóa đòn không thể đỡ qua `e.unblockable == true`. |
| `src/client/HudModals.luau` | Sửa | Thêm nút bật/tắt `TƯƠNG PHẢN: CAO/CHUẨN` (`UiContrast`) ngay thanh trợ năng của cửa sổ Đổi phím & Trợ năng (cục bộ client, không đổi schema lưu server). |
| `src/client/AnimMath.luau` | Sửa | Bổ sung `bladeEchoCurve` (song đao Striker trễ `0.14s`), `lodTierHysteresis` (vùng trễ ±12 studs chống nhấp nháy LOD), và làm chặt `clamp` + `lodTier*` trước giá trị biên `NaN` / `±math.huge`. |
| `src/client/Rig.luau` | Sửa | Hoạt ảnh nhát chém thứ 2 song đao Striker (hủy ngay khi `guarding`), tăng sức nặng/vặn thân ở đòn kết chuỗi 3 (`m.chain >= 3`), giật lùi mở tay khi khựng (`m.reel > t`), mờ đèn khi cạn pin (`m.energy < 10`); phía Quái/Boss: gầm chuyển pha Leviathan 1.4s (tự reset khi tua Replay), giơ hai tay trước + trạng thái lõi `exposed`/`struck` cho `Crush`, nghiêng trượt đà Razorback (`e.skidUntil`), vòng cung nhảy né (`e.hopUntil`), đèn tím cho mọi đòn `e.unblockable`, lắc đầu khi Poise ≥ 75%. |
| `src/client/Effects.luau` | Sửa | Nâng cấp `pickSlot` phân tầng ưu tiên (`prio = 1` bụi/khói trang trí KHÔNG được ghi đè `prio = 2` chiến đấu quan trọng); bổ sung VFX & phụ đề cho `Perfect Dodge` (`m.dodgeAt`), `Boss Phase Roar`, `Crush` mở lõi/trúng lõi, bụi trượt đà Razorback, các mốc `s.convoy.state`, và đòn `e.unblockable` tổng quát. |
| `src/client/Port.luau` | Sửa | Thêm `ColorCorrectionEffect` nhẹ (tự tắt hoàn toàn ở `Lite`), 4 đèn dẫn hướng sàn màu hổ phách kích hoạt khi `s.blackout > t`, dải mép ngập `X=±70` đổi sang cyan khi `s.flood` hoặc nhánh `Rail`, màu vòng `tele`/`inner` đồng bộ `e.unblockable` và `Crush` (`exposed`/`struck`). Không thay đổi collider, spawn hay tọa độ gameplay. |
| `src/client/Play.client.luau` | Sửa tối thiểu | Kẹp `safeDt = math.min(math.max(dt, 0.0001), 0.1)` cho camera/trauma/cinematic/HUD/Hangar; thêm `lodCache` dùng `AnimMath.lodTierHysteresis` (tự `table.clear` khi rời trận); tự xóa `repeatAction` khi mở menu/signals/replay hoặc thoát `Play` để không kẹt giữ phím đánh. |
| `tests/hud_ui.luau` | Sửa | Thêm kiểm thử đối xứng 100% khóa VI↔EN, hợp đồng `Locale.convoyResult`, toàn bộ 7 trạng thái `s.convoy.state` + chống suy diễn `s.pins`, `e.unblockable`, dữ liệu `nil`/biên, và kiểm chứng hình học không chồng lấn trên 11 độ phân giải mục tiêu (Hangar, Combat PC, Mobile tay phải/tay trái). |
| `tests/anim_fx.luau` | Sửa | Thêm kiểm thử `bladeEchoCurve`, `lodTierHysteresis` (đủ các biên ±12 studs, local player, Lite) và giá trị biên khắc nghiệt (`NaN`, `±math.huge`, `dt=5.0`, `dt=-1`). |
| `tests/perf_stress30.luau` | Mới | Stress test 30 lượt tái đấu liên tiếp trên Lune (xen kẽ Lite/Cinema, kèm 6 lượt ghép Dual → ngắt kết nối partner bàn giao Solo) khẳng định `0 runtime Instance.new`, không rò rỉ `Part` hay `Connection`. |

> **Cam kết bảo vệ dự án:** Không chỉnh sửa `src/server/`, `Battle.luau`, `Reactor.luau`, `Enemy.luau`, `Boss.luau`, `Inventory.luau`, `Config.luau`, `tools/build.py`, không thay đổi giao thức `RemoteEvent` hay schema lưu dữ liệu, không commit `build/TitanSync.rbxlx` và `reports/tests.txt`.

---

## 2. Các lỗi phát hiện và đã khắc phục (TDD + Giai đoạn 14 Self-Review)

1. **Chồng lấn khung Bỏ phiếu Đợt 3 (`vote`) và Khẩn cấp (`emergency`) (`src/client/Hud.luau`):**
   - *Nguyên nhân:* `vote` trước đây đặt tại `y=326..500`, giao 12px với `emergency` tại `y=488..644`, và chưa ẩn khi mở `menu`/`signals`/`settingsModal`.
   - *Khắc phục:* Đẩy `vote` lên `y=286..460` (tách biệt 28px khỏi `emergency`) và thêm điều kiện ẩn khi mở modal/menu. Khóa hồi quy trong `tests/hud_ui.luau`.
2. **Xử lý sai giá trị biên `+math.huge` và `NaN` trong `AnimMath.luau`:**
   - *Nguyên nhân:* `AnimMath.clamp(+math.huge, lo, hi)` trước đó trả về `lo` thay vì `hi`; `lodTier(NaN)` / `lodTierHysteresis(NaN)` ép khoảng cách về `0` khiến hệ thống nâng lên LOD 0 (đắt nhất) thay vì thoái lui về LOD 2 (nhẹ nhất).
   - *Khắc phục:* Chuẩn hóa `clamp(+inf) -> hi`, `clamp(-inf/NaN) -> lo`, và `lodTier*(NaN/+inf) -> 2`. Khóa hồi quy trong `tests/anim_fx.luau`.
3. **Kẹt trạng thái hoạt ảnh gầm Boss Leviathan khi xem Replay (`src/client/Rig.luau` — phát hiện tại Stage 14):**
   - *Nguyên nhân:* Nếu Boss chuyển pha ở `t=400s` (`roarUntil=401.4`), sau đó người chơi xem Highlight Replay (`t` lùi về `120s`) trên cùng đối tượng `beast` Rig, điều kiện `roarUntil > t` bị kẹt `true` suốt Replay.
   - *Khắc phục:* Theo dõi `lastFoeT` và reset `roarUntil = 0; lastPhase = curPhase` ngay khi `t < lastFoeT` hoặc `roarUntil - t > 2.0`.
4. **Ghi đè độ mờ gốc của `report`/`emergency`/`vote` ngay khung đầu khi chưa bật High Contrast (`src/client/Hud.luau` — phát hiện tại Stage 14):**
   - *Nguyên nhân:* `ui.appliedContrast` ban đầu là `nil` khác `ui.highContrast` (`false`), nên lượt `paint` đầu tiên đã ép `BackgroundTransparency = 0.12` lên cả các panel vốn có nền đậm (`0.04`–`0.05`).
   - *Khắc phục:* Khởi tạo `ui.appliedContrast = false` và lưu bảng `ui.contrastBaseAlpha` / `ui.contrastBaseStroke` để bật/tắt High Contrast luôn khôi phục đúng nguyên bản từng panel (đồng thời phủ thêm `tutBox`, `feedbackBox`, `subBar`).
5. **`lodCache` chưa được dọn khi rời trận (`src/client/Play.client.luau` — phát hiện tại Stage 14):**
   - *Khắc phục:* Gọi `table.clear(lodCache)` ngay trong nhánh `if not s then` khi rời trận về Hangar.
6. **Sai lệch thứ tự khai báo `ui.contrastPanels` trong `Hud.luau` (bắt sớm ở Milestone A):**
   - *Khắc phục:* Di chuyển xuống sau khi khởi tạo toàn bộ `targetBox`, `keysBox`, `vote`, `emergency`, `report`, `toast`.

---

## 3. Kết quả kiểm thử thực tế (CLI / Luau / Rojo / Lune — CHƯA chạy Roblox Studio)

| Lệnh kiểm thử | Kết quả | Chi tiết đo được |
| :--- | :---: | :--- |
| `luau-analyze src/client/{AnimMath,HudLocale,HudTutorial,Keybinds,CodexData,Cinematic}.luau` | **PASS** (`ec=0`) | 0 lỗi kiểu, 0 cảnh báo tĩnh |
| `luau tests/hud_ui.luau` | **PASS** (`ec=0`) | Đối xứng 100% khóa VI↔EN, `Locale.convoyResult`, 90s tutorial + 7 trạng thái đoàn xe + chống suy diễn `s.pins` + `unblockable` + 11 độ phân giải không chồng lấn |
| `luau tests/anim_fx.luau` | **PASS** (`ec=0`) | IK 2D, khóa chân, giảm chấn, 4 pha đòn đánh, `bladeEchoCurve`, `trauma`, `lodTierHysteresis`, `yawBasis`, biên `NaN`/`±inf`/`dt` lớn |
| `luau tests/client_systems.luau` | **PASS** (`ec=0`) | `Keybinds` (đổi phím/hoán đổi/bảo vệ phím hệ thống/reset/đa thiết bị), `CodexData`, `Cinematic` |
| `../kit/python.exe -X utf8 tools/build.py` | **PASS** (`ec=0`) | Biên dịch `10 KLOC → 362 KB bytecode`, Rojo build `build/TitanSync.rbxlx`, `28/28` script khớp nguồn, `edit view 777 parts`, toàn bộ kiểm thử server + combat + boss + enemy + trade + latency + `tests/check.luau` + `tests/perf_leak.luau` PASS |
| `lune run tests/perf_leak` | **PASS** (`ec=0`) | 10 lượt Lite/Cinema, `0 runtime Instance.new` trong 300f chiến đấu, `parts=764/841`, `connections=121` |
| `lune run tests/perf_stress30` | **PASS** (`ec=0`) | 30 lượt liên tiếp (gồm 6 lượt Dual → ngắt kết nối partner bàn giao Solo), `0 runtime Instance.new` qua 3.600 khung chiến đấu, `parts=764/841`, `connections=121`, `wall=4.31s` (mô phỏng CLI) |

> **Giới hạn kiểm thử:** Toàn bộ các kiểm thử trên chạy ở chế độ CLI/Lune ngoại tuyến; **chưa chạy Roblox Studio**, chưa kiểm thử hiển thị thực tế trên thiết bị Mobile/Gamepad thật và chưa đo FPS phần cứng thực. Xem chi tiết hiệu năng tại `reports/GEMINI_040_PERFORMANCE.md` và danh mục QA tại `reports/GEMINI_040_STUDIO_CHECKLIST.md`.

---

## 4. Yêu cầu dữ liệu / API bổ sung cho Claude và Codex (không tự giả lập ở Client)

1. **Giao diện trao đổi (`d.deal`):** Máy chủ hiện đã có `TradeSwitch.enabled = false` và trường `d.deal`. Khi dự án quyết định bật thử nghiệm UI giao dịch ở phiên bản sau, cần Codex xác nhận luồng kích hoạt mở bảng chọn đối tác để tránh chiếm diện tích Hangar.
2. **Tùy chọn `High Contrast` lưu bền (tùy chọn cho Alpha 0.5.0):** Hiện `High Contrast` hoạt động cục bộ theo phiên client để tuyệt đối không thay đổi schema lưu trữ `Record.luau`. Nếu muốn lưu bền qua các lần đăng nhập, cần Codex bổ sung 1 mã `Option` mới ở `Record.luau` / `Host.server.luau`.
3. **Thông báo trước sự cố môi trường (tùy chọn):** Hiện client phản ứng chính xác khi `s.blackout > t`, `s.flood == true`, `s.crisis > t`, `s.convoy.state == "Come" | "Threat"`. Nếu muốn thanh đếm ngược *trước khi* mất điện hoặc nước dâng, cần server gửi thêm mốc cảnh báo trước (`warnAt`) — client hiện không tự tạo bộ đếm giả.
4. **Dữ liệu góc va chạm / vùng ảnh hưởng diện rộng riêng cho đòn Boss mới (nếu mở rộng sau 0.4.0):** Hiện vòng `tele`/`inner` đọc trực tiếp `e.tx`, `e.tz`, `e.radius`, `e.duration`, `e.untilAt`, `e.unblockable`, `e.exposed`, `e.struck` do server cung cấp.

---

## 5. Phân tích nguy cơ xung đột & Hướng dẫn tích hợp cho Codex

Qua kiểm tra chỉ đọc `git log` / `git diff` so với `ai/codex` (HEAD `ea6d8cf`) và `ai/claude` (HEAD `14bfdd3`):

| Tệp | Nhánh cùng chạm | Mức độ xung đột | Hướng dẫn gộp an toàn cho Codex |
| :--- | :--- | :---: | :--- |
| `src/client/Play.client.luau` | `ai/codex` (`ea6d8cf`) | **Trung bình (rất gọn, 1 vị trí)** | Giữ nguyên camera `Intro` nâng từ boong Bến 07, bảo vệ `lateral.Magnitude > 0.001` của tên lửa, và việc bỏ góc lệch `Finish` từ `ea6d8cf`; đồng thời giữ `safeDt`, `lodCache` (`AnimMath.lodTierHysteresis` + `table.clear(lodCache)` khi rời trận) và xóa `repeatAction` khi mở menu từ `ai/gemini` (thay tham số `dt` trong hàm `view(...)` mới của `ea6d8cf` thành `safeDt`). |
| `src/client/HudLocale.luau` | `ai/codex` (`46eb40f`) | **Thấp (đã đồng bộ chữ ký)** | `ai/gemini` đã triển khai chính xác `HudLocale.convoyResult(lang, state, percent)` và mẫu `reportHarborLine` khớp `46eb40f`; giữ bản mở rộng đầy đủ khóa của `ai/gemini` để vượt kiểm tra đối xứng 100% VI↔EN. |
| `src/client/Hud.luau` & `HudTutorial.luau` | `ai/codex` (`46eb40f`, `0e0b71c`) | **Thấp** | Đều bắt nguồn từ cùng chuẩn `a8f693b`/`46eb40f`; giữ phần bổ sung `poiseGauge`, `combatExtra`, 7 trạng thái `s.convoy.state`, `High Contrast`, `vote` (`y=286`) của `ai/gemini`. |
| `src/client/Port.luau` | `ai/codex` (`0e0b71c`) | **Thấp** | `0e0b71c` đã gộp `a8f693b`; phần thêm mới (`ColorCorrectionEffect`, `emergencyLamps`, `floodEdges`, màu `tele`/`inner`) chỉ nằm gọn trong khối cuối `W.build()`. |
| `src/client/Cinematic.luau` | `ai/codex` (`ea6d8cf`) | **Không xung đột** | `ai/gemini` không sửa `Cinematic.luau` trong đợt này → giữ thẳng bản `ea6d8cf` của Codex. |
| `src/client/AnimMath.luau`, `Rig.luau`, `Effects.luau`, `HudModals.luau` | Chỉ `ai/gemini` | **Không xung đột** | Sạch 100%, gộp thẳng. |
| `src/server/*` (`Battle.luau`, `Enemy.luau`) | `ai/claude` (`14bfdd3`) / `ai/codex` | **Không xung đột** | `ai/gemini` không chạm bất kỳ tệp server nào. |
| `PROGRESS.md`, `tests/hud_ui.luau` | `ai/codex`, `ai/claude` | **Thấp** | Giữ đủ nhật ký của cả 3 nhánh trong `PROGRESS.md`; giữ cả bài kiểm thử `tests/hud_ui.luau` của `ai/gemini` và chạy lại `tools/build.py` để tái sinh `build/TitanSync.rbxlx` và `reports/tests.txt`. |
