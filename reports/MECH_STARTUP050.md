# Khởi động từng robot (Alpha 0.5.0)

Mã: `src/client/MechStartup.luau`, `MechMaintenance.luau`. Trình tự do `HangarLive` phát theo giờ máy chủ gửi trong `prep`.

| Robot | Đầy đủ | Thứ tự riêng |
|---|---|---|
| Gipsy Danger | 9,8 s | Lõi đỏ mờ → cam → trắng ấm → xanh, năng lượng xuống chân, rồi đầu ngẩng và kính mắt sáng, nắm tay, vai |
| Striker Eureka | 6,8 s | Cảm biến sáng ngay, quét đầu, thử song kiếm, bước mạnh sang bên |
| Atlas | 10,6 s | Thủy lực nâng thân, khóa vai trái rồi vai phải, chạm hai nắm đấm, một bước chậm |
| Hunter | 8,2 s | Quét cảm biến, căn từng nòng pháo vai, nắm tay, hạ trọng tâm |

Mỗi robot có thêm bản ngắn, bản khẩn cấp, bản sau sửa chữa (thử đúng bộ phận vừa sửa), tư thế chờ bảo trì và chờ chiến đấu.

Chỉ Gipsy có tấm giáp, nòng và bánh răng tách rời trong gói model. Ba robot kia không được gắn cơ cấu giả: chuyển động của chúng dùng khớp có thật.

## Phim trước trận

`Đầy đủ`: tìm thấy trận 2 s, thu giàn 4 s, đồng bộ 5 s (2,9 s trong buồng lái với phi công thật, rồi ra ngoài nhìn kính mắt), khởi động, xuất kích 3,4 s, thả bằng trực thăng 13,6 s. Các mức khác: ngắn, lướt, bỏ qua. Bấm BỎ QUA bất cứ lúc nào.

## Bằng chứng

- ROBLOX PLAY: cả bốn robot đã xem trong Studio. Ảnh `reports/preview050/play_12_striker_startup.jpeg`, `play_13_hunter_drop_*.jpeg`.
- CLI SIMULATION: `tests/mech050_motion bay`, `skip`; `tests/mech050_bay`; `tests/hangar050`.
