# CLAUDE 090 • Kết quả kiểm thử

Nguồn `6f8e921`. Bản QA `build/TitanSync_Claude090_QA.rbxlx`, SHA256 `4221040beaf6ca87ca6f276bc9937158ede371350621ebf7aad28da84bd497ac`.

## [SIMULATION] Lune, Luau
| Bài | Kết quả |
|---|---|
| `python -X utf8 tools/build.py` trên bản sao sạch | exit 0, 12 phút 38 giây |
| `blow070`, bốn model | 3.100/3.100 |
| R1 kinh tế | 19/19 ca bị từ chối |
| Mô phỏng kinh tế | 11.664 trận |

Trên đường tới exit 0, build bắt được:
- `blow070 Hunter`: bàn chân lún 0,3 studs trong một khung hình. **Lỗi thật, đã sửa ở mã.**
- `rc_net040`: máy cố ý tăng tốc chậm hơn. Phép đo đổi sang tương đối theo tốc độ, ngưỡng 4% giữ nguyên.
- `mech050_motion skip`: máy khập khiễng nay bước 1,3–1,8 giây theo chỉ thị, nên số bước mong đợi trong 7 giây đổi từ >=5 thành 4–5. **Codex nên xem lại thay đổi này.**

## [ROBLOX STUDIO PLAY]
| Bài | Kết quả |
|---|---|
| 5 robot liên tiếp trong một phiên | 5/5 gặp Leatherback thật, 0 lỗi script |
| 30 đòn, 20 cú vật | 0 lỗi script, số instance không tăng |
| Hơn 30 lần bỏ qua phim, 10 lần tái đấu | đạt |
| Dual, ghế trái và phải | đạt |
| FPS ba bản đồ, Lite và Cinema | p50 16,6–16,9 ms |
| Phim New York: đấm, quật, ném vào nhà kính | `assets_local/play090/newyork_fight.mp4`, ngoài Git |

Các dòng 2–5 đo trước bản sửa chân `7e08c16`, chưa đo lại sau đó.

## Chưa thử
Điện thoại, máy yếu, nhiều máy qua mạng thật, DataStore thật.

## Lỗi còn mở
1. Chớp trắng quá mạnh khi nhà kính vỡ, che mất cú va.
2. HALO và ANCHOR mượn model của Gipsy và Hunter, chỉ khác màu.
3. Khối xám trơn trong khoang; đội kỹ thuật khó thấy ở Lite.
4. Thân máy tối vài giây sau khi bỏ qua phim; phi công có lúc thiếu mặt.
5. Leatherback giật nhẹ khi đứng lại sau cú ném.
6. Lệnh QA `Grab` thiếu tên đòn làm `Battle` báo lỗi. Chỉ có trong Studio, không tới người chơi.
