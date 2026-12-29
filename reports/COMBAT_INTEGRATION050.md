# Tích hợp chiến đấu (Alpha 0.5.0)

Máy chủ vẫn quyết định mọi đòn, sát thương và thời gian hồi như trước. Client dựng chuyển động cho đúng thời điểm máy chủ công bố.

- 65 động tác robot trong `MechMoves.luau`: đấm, đá, ghì, ném, đỡ, né, kiếm, plasma, tên lửa, pháo vai, lõi ngực, ngã, đứng dậy, quỳ. Mỗi robot có bộ đòn riêng trong `MechActs.luau`.
- Lực đi từ chân, hông, ngực tới nắm tay với độ trễ riêng cho từng khớp. Bàn chân đặt xuống không trượt: đo được 0,0000 trên cả bốn robot.
- **Mới:** khi quái ở trong 64 stud, robot vào tư thế thủ: hai tay nâng nửa chừng, ngực ưỡn, một chân bước trước. Trước đó robot đứng gù với tay buông thõng.
- Đèn phía máy quay sáng hơn nên lưng robot thấy được màu sơn trong cảnh đêm.
- Quái bị hạ ngã sang bên và gây hỏng nhà ở nơi ngã.

| Đã xem trong Roblox Play | Chỉ có mô phỏng hoặc Blender |
|---|---|
| Gipsy: chuỗi đấm trái và phải, đỡ, ghìm, pháo plasma, kiếm kết liễu | Đá, đầu gối, giậm chân, vật nhau dài |
| Leatherback, Otachi, trùm Leviathan (thân Otachi phóng to) | Đòn lặn, bay, axit của Otachi ở nhiều góc |
| Striker, Atlas, Hunter: chuỗi đấm, thế thủ, đòn kết liễu (ảnh `play_21` đến `play_23`) | Mỗi đòn từ nhiều góc |

Chưa có: vật nhau dưới nước, dùng container hoặc dầm thép làm vũ khí.
