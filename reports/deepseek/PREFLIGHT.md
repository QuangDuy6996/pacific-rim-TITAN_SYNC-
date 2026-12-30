# DeepSeek • D0 Preflight

- Thời điểm UTC: 2026-12-30T07:14:44Z
- Thư mục làm việc: `C:\Users\QUANG DUY\Documents\TITAN_SYNC`
- Repo thật (`git rev-parse --show-toplevel`): `C:/Users/QUANG DUY/Documents/TITAN_SYNC/TITAN_DEEPSEEK`
- Nhánh: `ai/deepseek`
- HEAD: `a587f1f77e48b2303d45a9dd588a415956d71689` (snapshot nền, không cập nhật nhánh khác)
- Trạng thái ban đầu: `## ai/deepseek` (sạch)

## Kiểm chứng công cụ

- Đọc file: OK — đã đọc `DEEPSEEK_START.md`, các báo cáo trong `AI_SHARED`, `Record.luau`, `Profiles.luau`, `Inventory.luau`, `Config.luau` và test liên quan.
- Terminal: OK — `pwsh`, `git`, `Get-ChildItem` chạy được.
- Ghi: OK — đã tạo thư mục `reports/deepseek/`, tạo chính file này trong phạm vi được phép, rồi đọc lại bằng công cụ đọc file và băm SHA-256 thành công.
- `lune.exe`: có tại `C:\Users\QUANG DUY\Documents\TITAN_SYNC\kit\lune.exe`, phiên bản `lune 0.11.2`.
- `luau.exe`: có tại `C:\Users\QUANG DUY\Documents\TITAN_SYNC\kit\luau.exe`.
- `luau-analyze.exe`: có tại `C:\Users\QUANG DUY\Documents\TITAN_SYNC\kit\luau-analyze.exe`.
- Không thấy `rojo`, `selene`, `stylua` trên PATH.

## Phạm vi được phép ghi

Chỉ `src/server/DeepSeek/`, `tests/deepseek/`, `reports/deepseek/` và nối thêm `AI_SHARED/checkpoints/DEEPSEEK.md`.
Không sửa `Profiles`, `Record`, `Host`, `Config`, combat, UI, map, model, build chính, automation hay hook.
Không dùng dữ liệu thật/DataStore thật/tài khoản thật; không publish, push hay merge.

## D0 • Khảo sát ban đầu

- `Record.luau` cung cấp migrate/sao lưu phiên bản cũ, lease theo token, `memory()` giả lập DataStore, giới hạn receipt và retry ở lớp `Profiles`.
- `Host.settle()` chỉ tạo một `Result` cho mỗi người chơi/trận với id `match.uid .. "/" .. u.id`; `Inventory.apply()` là nơi cộng CR/phế liệu, chống trùng receipt và cập nhật tuần.
- Chưa có XP, cấp phi công, thành tích, nhiệm vụ tuần, kiểm kê nguyên liệu, chế tạo, nghiên cứu hoặc báo giá sửa trong runtime; đây là các module bổ sung D3, mặc định chưa nối live.
- Điểm nối bàn giao cho Codex: sau `Host.settle()` (server đã xác nhận `match.status`), gọi module mới qua cùng lease `Profiles.change`/`P.write`, không ghi thẳng từ client.

## Bước tiếp theo

1. Đã đọc lại file này và xác nhận bằng công cụ đọc file, SHA-256 và `git status`.
2. Hoàn tất D0 bằng danh sách tính năng, rủi ro và điểm nối tại `reports/deepseek/D0_AUDIT.md`.
3. Tiếp theo: D1 — test nhận thưởng đúng một lần với fake DB trong bộ nhớ.
