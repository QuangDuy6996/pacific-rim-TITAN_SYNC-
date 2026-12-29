# BÁO CÁO THÀNH PHỐ CÓ SỨC SỐNG & ÂM THANH MÔI TRƯỜNG — WORLD050 (NHÓM J, K, L, P)

## 1. Thành phố Sống (`src/client/CitySimulation.luau` — J01–J10, K01–K10, L01–L10)
- **Dân thường (Nhóm J):** 6 cụm dân cư tỷ lệ thật (`1.35u`), hỗ trợ 4 trạng thái `Normal → Siren → Evacuating → Sheltered`, tự chuyển sang tuyến sơ tán dự phòng tới hầm trú ẩn khi nhận `NotifyHazard(x, z)` từ công trình sụp đổ, culling theo khoảng cách camera và giảm mật độ ở `Balanced`/`Lite`. Không đụng số liệu cứu dân server!
- **Giao thông (Nhóm K):** Đủ 8 loại phương tiện (`Car`, `Taxi`, `Bus`, `Truck`, `ContainerTruck`, `Ambulance`, `FireTruck`, `Police`) chạy theo lane, tự giữ khoảng cách an toàn, dừng trước đèn đỏ giao lộ (`K09`), tự tách làn tránh chướng ngại (`detoured`), và tự giảm mật độ theo preset (`Cinema=8`, `Balanced=5`, `Lite=3`).
- **Lực lượng Hỗ trợ Trình diễn (Nhóm L):** 4 đơn vị bay (`TransportHeli`, `RescueHeli` quay cánh quạt, `ReconPlane`, `JetSquad` bay tuần tra), 2 tàu biển (`PatrolBoat`, `CommandShip` có vệt sóng), xe bọc giáp kỹ thuật, đèn pha tìm kiếm quét bầu trời, trạm radar quay đều và căn cứ hỗ trợ ngoài khơi.
- **Zero runtime `Instance.new`:** Toàn bộ đối tượng tạo 1 lần duy nhất và `Reset()` trả sạch vị trí ban đầu.

## 2. Âm thanh Môi trường Theo Vùng (`src/client/EnvAudio.luau` — P01–P10)
- Tự nhận diện 4 vùng âm thanh (`Hangar`, `Harbor`, `CityCanyon`, `OpenOcean`), trộn mượt 6 vòng ambient (`wind`, `rain`, `ocean`, `port`, `traffic`, `hangar`) nhưng **khóa trần tối đa 4 kênh hoạt động đồng thời** để tránh ồn nhiễu và tiết kiệm CPU.
- Pool 4 one-shot (`EvacSiren`, `HeliPass`, `ShipHorn`, `BuildingCollapse`, `Thunder`) có suy giảm theo khoảng cách (`attenuate(dist, maxDist)`), âm lượng & tắt tiếng độc lập, không chạm âm thanh robot/Kaiju/combat của Claude.
