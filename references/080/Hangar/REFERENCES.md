# M02 REFERENCE LIBRARY — HANGAR PHỤ TRỢ & NHÀ XƯỞNG CÔNG NGHIỆP (`references/080/Hangar/`)
> Tag: `REFERENCE` — Dùng riêng cho **`SupportHangar080`** (M16: khu hậu cần, sàn sửa chữa, cần trục, 7 Anchor chờ tích hợp). **KHÔNG** ghi đè Hangar chính của Claude.

## 1. Phân tích Video & Ảnh thực tế
| Nguồn | Mốc thời gian / Chủ đề | Chi tiết công nghiệp trích xuất cho M16 |
|---|---|---|
| `1798555067058.mp4` | `00:00–00:02` | Cánh tay cẩu bảo trì khổng lồ áp sát đầu robot, giàn giáo thép 3 tầng có kỹ thuật viên mặc áo phản quang đứng tạo tỷ lệ, ánh đèn hàn cam tương phản thép xanh lạnh |
| `1798594567699.mp4` | `00:00–00:06` | Cửa mái vòm mở hướng trời với dầm giằng hướng tâm, mặt sàn bến tròn ướt phản sáng có vạch vàng cảnh báo, phòng điều khiển kính nhiều tầng phía sau, cầu dẫn phi công (`PilotEntryAnchor`) |
| `1798494112361/412/459.mp4` | Toàn clip (đã trích ở V3) | Đường ống áp suất cặp đôi, khớp thủy lực piston bôi mỡ, ký hiệu stencil `CAUTION / BAY-07`, tia lửa hàn rơi theo trọng lực |
| NASA VAB / Boeing Everett / Drydock Shipyard | Web Search (Dreamstime / Alamy) | Dầm chữ I khổng lồ, sàn lưới thép xuyên sáng (`grated walkways`), cầu trục ray trần (`CraneRailAnchor`), hệ thống thoát nước sàn và vệt dầu/gỉ sét chân thực |

## 2. Bản đồ 7 Anchor chuẩn bị sẵn cho Claude/Codex (`SupportHangar080`)
1. `RoofDoorAnchor` — Tâm cửa mái kéo hai cánh trên đỉnh nhà xưởng (`Y = 58u`)
2. `HelicopterLiftAnchor` — Điểm treo trực thăng nâng phía trên cửa mái (`Y = 74u`)
3. `MaintenanceArmAnchor` — Khớp tay máy bảo trì thủy lực hai bên vai mech (`Y = 21u`)
4. `CraneRailAnchor` — Đường ray cầu trục 200 tấn chạy dọc trần (`Y = 46u`)
5. `RepairStationAnchor` — Tọa độ bệ neo sửa chữa trung tâm có rãnh thoát nước (`(0, 0, 0)`)
6. `PilotEntryAnchor` — Đầu cầu dẫn từ tháp điều khiển tới khoang lái (`(0, 24.5, 11)`)
7. `DeploymentCableAnchor` — Bộ tời & móc cáp triển khai hai bên sườn (`(±14, 34, 0)`)
