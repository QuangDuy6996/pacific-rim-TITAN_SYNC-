# CLAUDE 090 • Chiến đấu, vật và AI Kaiju

Nhãn: **[STUDIO]** đã xem trong Roblox Studio Play. **[MÔ PHỎNG]** chỉ chạy bằng Lune hoặc Luau. **[CHƯA]** chưa kiểm.

- **Sát thương:** máy chủ quyết định. Máy khách chỉ gửi phím.
- **AI mới:** Kaiju bậc 2 trở lên phạt cú đấm vào khoảng không (`Enemy.missed`). Nó vẫn lấy đà đầy đủ để người chơi kịp thấy, và nghỉ 8 giây giữa hai lần phạt (`ai.punishRest`). Nó chỉ biết cú đấm **sau khi** đã hụt, không đọc phím. [MÔ PHỎNG: `ai070`]
- **Vật:** quật qua nhà kính ở New York và quật xuống nước ở Hạ Long. [STUDIO]
- **Cú đánh:** quả cầu cam phẳng được thay bằng ánh sáng hắt lên thân máy. [STUDIO]
- **Hợp đồng với thế giới 0.9.0:** `CombatWorld.payload090` đổi sự kiện va chạm sang `OnStructureImpact`. Đã đối chiếu với mô-đun thật ở `TITAN_WORLD090`. [MÔ PHỎNG: `world090`]

## Thử bền [STUDIO], Thượng Hải, một trận liền

| | Số lượt | Lỗi script | Vật thể trong workspace | p50 | p95 |
|---|---|---|---|---|---|
| Đấm trái và phải | 30 | 0 | 4894 rồi 4895 | 16,6 đến 16,8 ms | 17,8 đến 24,8 ms |
| Vật (Throw, Over, Ram, Foe) | 20 | 0 | 5172, không đổi | 16,6 đến 20,7 ms | 18,3 đến 39,8 ms |

Lần đo này chạy cùng lúc với 5 tiến trình mô phỏng kinh tế, nên số khung hình bị ép xấu hơn thật. Lượt vật dùng lệnh QA để đặt vị trí, không phải người bấm tay.
