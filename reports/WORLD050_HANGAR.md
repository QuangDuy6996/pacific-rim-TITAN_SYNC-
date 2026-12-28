# BÁO CÁO HANGAR 3D, CĂN CỨ NGOÀI TRẬN & UI CHỌN ĐỊA ĐIỂM — WORLD050 (NHÓM M, N, O)

## 1. Hangar 3D & 10 Khu vực Căn cứ (`src/client/HangarFacility.luau`, `art/world050/Hangar_Industrial.blend`)
- **Hangar 3D (M01–M10):** Bệ đứng tròn đường kính `28u` kèm 2 khóa chân thủy lực, cổng triển khai 2 lớp (`innerDoor` + `outerDoor`), cầu bảo trì 2 tầng, 2 cánh tay cơ khí bảo dưỡng, dây cáp/ống nhiên liệu, trạm kiểm soát kính nhìn toàn khoang, thang máy & thang bộ, nhân viên kỹ thuật tỷ lệ thật (`1.35u`), và hành lang nối thẳng ra chiến trường.
- **7 trạng thái vận hành:** `Offline`, `Maintenance`, `Ready`, `Alert`, `Deployment`, `Return`, `Damaged`.
- **6 API bàn giao cho Claude:** `PrepareBay()`, `OpenHangarDoors()`, `CloseHangarDoors()`, `ReleasePlatform()`, `SetAlarm(on)`, `ResetHangar()`.
- **10 khu vực Căn cứ Ngoài Trận (N01–N10) trong `build/QA_Hangar.rbxlx`:** Command Center, Phòng chiến thuật, Phòng nghiên cứu Kaiju (bể mẫu phát sáng), Kho vũ khí, Xưởng sửa chữa, Khu huấn luyện, Phòng mô phỏng Drift, Phòng chờ Pilot, Khu trưng bày robot, Bảng nhiệm vụ thế giới.

## 2. Giao diện Ngoài Trận Độc Lập (`src/client/WorldMapUI.luau`, O01–O10)
- Độc lập hoàn toàn khỏi `Hud.luau` của combat, hỗ trợ đủ 10 bảng (`O01`–`O10`), song ngữ **VI / EN**, đa thiết bị (`PC`, `Mobile`, `Tablet`, `Gamepad`), **High Contrast**, **Reduced Motion**, chọn 3 preset (`Cinema` / `Balanced` / `Lite`) và tổng kết thiệt hại thành phố sau trận đấu.
