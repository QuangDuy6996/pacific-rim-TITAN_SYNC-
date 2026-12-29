# Phiên tiếp theo • Alpha 0.6.0

Thư mục `TITAN_MASTER060`, nhánh `qa/claude-master060`. Xem `PROGRESS.md` mục 0.6.0, rồi `reports/CLAUDE_MASTER060.md`.

## Mở để chơi
`node tools/play_place060.mjs` tạo `build/TitanSync_Play060.rbxlx` (cần `assets_local/`). Mở bằng Studio, bấm Play. Phím L đổi Lite và Cinema, V đổi máy ảnh, F1–F4 đổi bản đồ khi thử.

## Việc còn lại, theo thứ tự
1. **Dual hai máy khách thật**: `tools/dual_studio050.py` hoặc Studio Test với hai người. Xem giữ G, rời trận, `DualPilot`, cùng bỏ qua phim.
2. **Trận tự nhiên**: chơi trọn vài trận không dùng lệnh QA, ghi lại tần suất ngã, ghì, mất tay có gây khó chịu không. Số chỉnh nằm ở `C.tune.body` và `C.tune.ai`.
3. **Cảnh sửa**: đã xem cả bốn robot. Còn góc máy của Atlas lúc ráp tay bị một cột khoang che, và đo FPS cảnh sửa khi máy rảnh.
4. **Thả máy 12–15 giây** như `AI_SHARED/NEXT_STEPS.md` mục 3: hiện vẫn là cảnh 0.5.0, chưa nâng trong đợt này.
5. **Mẫu hư hại riêng trong Blender** cho từng mức; vá mức chi tiết thấp của Otachi (cánh) và Gipsy (bàn chân).
6. **Gộp thế giới 0.6.0 của Gemini** rồi gọi `CombatWorld.attach`.
7. **Điện thoại**: chưa thử.

## Đừng làm lại
60 phản ứng, ngã trên đất thật, mất tay, ghì hai chiều, hangar, công nhân, phi công, buồng lái, nước quanh thân, sửa theo hư hại, 1.296 trận thử, 17 phim.
