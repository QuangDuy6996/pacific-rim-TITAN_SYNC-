# Phiên tiếp theo (Alpha 0.5.0)

Đọc tệp này, `MASTER_CHECKLIST050.md`, rồi `CODEX_FINAL_HANDOFF050.md`.

## Chạy lại từ đầu

Từ `TITAN_INTEGRATION050`, có `kit` trong PATH:

1. `python -X utf8 tools/build.py`: dựng `build/TitanSync.rbxlx` và chạy mọi bộ kiểm thử, khoảng 2,5 phút.
2. `node tools/play_place050.mjs Gipsy Leatherback Otachi`: dựng place có model, `build/TitanSync_Play050.rbxlx`. Cần `assets_local/` trên máy này.
3. Mở place trong Studio, nhấn Play.

## Việc đầu tiên: hai client thật

Máy chỉ còn 1,5 GB RAM trống khi mở một cửa sổ Studio, nên chưa chạy được. Đóng các cửa sổ Studio khác trước, rồi:

1. `python -X utf8 tools/dual_studio050.py left`, mở `build/DualQA050.rbxlx`.
2. Trong thẻ Test chọn 2 người chơi rồi Start. Hai client tự ghép Dual, cùng giữ G, một ghế bị ngắt.
3. Đạt khi nhật ký có `TS_DUAL_PASS`. Lặp lại với `right`.

## Còn lại, theo thứ tự nên làm

1. Nghe và chỉnh âm thanh.
2. Tìm nguyên nhân Hạ Long chưa giữ 60 FPS, đo bằng MicroProfiler với mức đồ họa cố định.
3. Đo trên điện thoại.
4. Va chạm nhà cửa phía máy chủ (Codex quyết định vì ảnh hưởng cân bằng).
5. Người đi bộ sơ tán, thêm kiểu xuất kích, vật nhau dưới nước.

## Cần chủ dự án quyết định

- Quyền phát hành của gói model Pacific Rim chưa được xác minh. Bản này chỉ để thử cục bộ.
- Tải model lên Roblox để thay `EditableMesh`.
- Nhãn phiên bản ở sảnh vẫn ghi `ALPHA 0.4.0`.
