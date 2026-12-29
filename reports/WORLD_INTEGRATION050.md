# Tích hợp ba bản đồ (Alpha 0.5.0)

| Bản đồ | Nhiệm vụ | Khác biệt | Nhãn |
|---|---|---|---|
| Thượng Hải | 1, 2, 4, 5, 8, 9 | Cảng đêm, tháp kính, cần cẩu, container | ROBLOX PLAY |
| New York | 6 | Phố lưới, nhà gạch, tàu điện, xe taxi, ban ngày | ROBLOX PLAY |
| Hạ Long | 3, 7 | Nước và đá vôi bằng Terrain thật, thuyền, không có nhà cao | ROBLOX PLAY |

- `C.map` phía máy chủ và `WorldMeta.mapForMode` phía client được kiểm thử là khớp nhau ở cả chín nhiệm vụ.
- Nhà có năm trạng thái (nguyên, hỏng, hỏng nặng, sập một phần, sập), ngã theo hướng đòn, để lại đống đổ nát. Xe dừng, bị hất, phanh; đèn và trụ gãy. Xe buýt và thuyền sơ tán chạy trong trận.
- Hư hại nhà là phần nhìn thấy ở client. Máy chủ giữ kết quả trận.
- Mực nước của bản đồ (`WorldTerrain.sea`) giờ là nguồn chung cho vòng sóng, tia nước, cú rơi từ trực thăng và độ cao máy quay.
- Vòng cảnh báo đòn tắt ngay khi quái chết, ở cả bốn bản đồ.
- Phím F1–F6 chỉ chạy trong Studio khi có `workspace.WorldQA`.

Chưa có: người đi bộ sơ tán, nhà có va chạm phía máy chủ, thời tiết đổi theo trận.
