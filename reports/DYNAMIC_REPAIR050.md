# Trở về và sửa chữa theo hư hại (Alpha 0.5.0)

## Dòng dữ liệu

Đòn máy chủ đã xác nhận → sổ `BattleDamage` (24 bộ phận) → ảnh chụp trước khi trận bị xóa → nhà chứa đọc ảnh chụp → `RepairPlan` xếp việc → `HangarLive` diễn từng việc → kiểm tra → SYSTEM READY.

Robot trở về là chính thân đã đánh trận, cùng vết hỏng và tấm giáp đã mất. Máy còn dưới 72% hoặc mất tấm giáp thì được xe trượt kéo vào; máy khá hơn tự đi vào.

## Mười loại việc

Giáp ngực, vai, cánh tay, chân, lò phản ứng, làm mát, vũ khí, đầu, thay tấm giáp đã mất, xây xát. Mỗi việc có sáu bước: đưa sàn tới, kiểm tra, mở vỏ, làm, đóng vỏ, thử. Thợ và dụng cụ chỉ tới đúng bộ phận hỏng. Bảng chẩn đoán lấy số từ ảnh chụp, bấm vào một bộ phận thì camera tới đó.

Sửa miễn phí, tự động, có nút HOÀN TẤT NGAY. Không ghi vào hồ sơ người chơi.

## Trạng thái kiểm thử

| Trường hợp | Nhãn |
|---|---|
| Thua, về nhà chứa, sửa, SYSTEM READY | ROBLOX PLAY |
| Thắng nhưng hư nặng, quỵ gối, trực thăng tới | ROBLOX PLAY |
| HOÀN TẤT NGAY, VỀ SẢNH | ROBLOX PLAY |
| Ảnh chụp không nhân đôi, giới hạn cỡ, vào lại | CLI SIMULATION (`tests/mech050_damage.luau`, `tests/hangar050`) |
| Lưu lịch sử vào DataStore | Không làm, chờ Codex |
