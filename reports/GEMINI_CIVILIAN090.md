# BÁO CÁO HỆ THỐNG DÂN THƯỜNG & SƠ TÁN AN TOÀN (`GEMINI_CIVILIAN090`)

- **Modules:** [`src/client/CivilianCrowd080.luau`](../src/client/CivilianCrowd080.luau) · [`src/client/HongKongLivingCity080.luau`](../src/client/HongKongLivingCity080.luau) · [`src/client/RescueEvacuation080.luau`](../src/client/RescueEvacuation080.luau).
- **Thiết kế phù hợp chuẩn an toàn Roblox:**
  - **Tuyệt đối `0` `Humanoid`** (nhẹ CPU/RAM hàng trăm lần so với nhân vật đầy đủ), dùng mô phỏng đám đông pooled + LOD cập nhật theo khoảng cách (chế độ `Lite` giảm nửa số nhân vật cập nhật).
  - **Không mô phỏng thương tích đồ họa:** Dân thường đi bộ/chờ qua đường trước trận, tự chuyển sang chạy sơ tán theo lối vỉa hè & khu trú ẩn an toàn ngay khi phát hiện tiếng động lớn / va chạm / Kaiju xuất hiện, tránh xa vùng sập & vật thể rơi.
  - Tạo mốc tỷ lệ người thật (`~1.9–2.05u` so với Titan `27u` và Kaiju `32u`) trên vỉa hè và ban công sân chung cư Monster Building.
- **Kiểm chứng:** `0` runtime `Instance.new`, `0` rò rỉ sau 30× chuyển map (`world090_living_earth_suite` + `hongkong080_master_suite` PASS).
