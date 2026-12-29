# Thử trong Roblox Studio (Alpha 0.5.0)

Place `build/TitanSync_Play050.rbxlx`, dựng từ mã hiện tại bằng `rojo build` rồi `node tools/play_place050.mjs Gipsy Leatherback Otachi`. Điều khiển bằng phím và chuột qua Studio MCP. Một số kết quả trận được gọi bằng lệnh thử.

| Trường hợp | Nhãn |
|---|---|
| Vòng đầy đủ: sảnh → phim → trận → thắng hư nặng → báo cáo → về khoang → sửa → SYSTEM READY → sảnh | ROBLOX PLAY |
| Tái đấu có phim ngắn | ROBLOX PLAY |
| Bỏ qua phim trước trận | ROBLOX PLAY |
| Bốn cảnh kết | ROBLOX PLAY |
| Thả trực thăng ở Thượng Hải, New York, Hạ Long | ROBLOX PLAY |
| Bốn robot ở sảnh, khởi động và trong trận | ROBLOX PLAY |
| Hủy ghép trận, mất kết nối, vào lại, hai ghế, giữ G | CLI SIMULATION (`tests/check`, `rc_net040`, `squad`) |
| 30 lần tái đấu không rò rỉ | CLI SIMULATION (`finale050`, `world_matrix050`) |
| Client không có model tự thoát phim | CLI SIMULATION và ROBLOX PLAY |
| Màn hình nhỏ 780×432, cả vòng chơi (ảnh `play_20`) | ROBLOX PLAY |
| Máy ướt khi từ Hạ Long về, sáng dần theo chỗ đã sửa | ROBLOX PLAY |
| Mười một cỡ màn hình không chồng HUD | CLI SIMULATION (`hud_ui`) |
| Hai client thật trên bản 0.5.0 | **CHƯA THỬ**: chỉ còn 1,5 GB RAM khi mở một cửa sổ. Place thử có sẵn, xem `NEXT_SESSION050.md` |
| Điện thoại thật hoặc trình giả lập | **CHƯA THỬ** |
| DataStore thật, máy chủ Roblox thật | **CHƯA THỬ**, đang tắt theo yêu cầu |

## Lỗi chỉ Studio mới lộ ra và đã sửa

- Bảng nhà chứa lỗi hàm sắp xếp khi hai bộ phận hỏng bằng nhau.
- Người chơi đứng 40 giây ở "0s" khi client không có model của robot đã chọn.
- Khung chat và danh sách người chơi của Roblox đè lên HUD.
- Robot gù lưng khi đứng giữa trận.
- Vòng sóng và máy quay nằm dưới mặt nước Hạ Long; robot rơi xuống biển lại văng bê tông.
- Chân quái che máy quay ở cảnh thắng.
- Vòng cảnh báo còn sáng sau khi quái chết.
- Cảnh thắng cắt mất đầu robot khi quái đứng xa.
- Lưới vượt hạn mức làm quái hiện thân khối.

## Video (`build/films050/`, không đưa vào Git)

`06_Gipsy_Startup`, `07_Deployment_HaLong`, `07_Deployment_NewYork`, `16_SegmentedBlade`, `24_Emergency_Extraction`, `25_HeavyDamageReturn`, `30_FullDynamicRepair`, `31_COMPLETE_GAMEPLAY_LOOP`, `Striker_Attacks`, `Atlas_Attacks`, `Hunter_Attacks`. Tất cả quay từ Roblox Studio Play ở khoảng 15–20 hình/giây; việc quay làm game chậm hơn bình thường nên đừng dùng video để đánh giá FPS. Bàn tay vàng là con trỏ của công cụ thử.
