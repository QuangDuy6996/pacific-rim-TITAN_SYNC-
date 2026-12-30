# GEMINI_URBAN070 — Kiến Trúc Đô Thị, Đường Phố & 40 Nhóm Vật Thể

## 1. Phân Cấp Kích Thước 3 Tầng (Tương Quan Robot 27u & Boss 34.43u)
- **Đo đạc chuẩn từ `TITAN_MASTER060/assets_local`:** `Striker + TwinBlades = 25.4u`, `Boss 1.38× Otachi = 32.0u` (gập cánh `34.0u`, cao `34.43u`). Bề rộng đại lộ chính = `76u` (`≥ 57.4u` vượt 2 chiều), đường vòng = `38u` (`≥ 34u`), gầm cầu vượt & cầu đi bộ = `38.0u` (`> 34.43u` Boss).
- **Tầng cao hơn robot (`60–100u`):** 8 cao ốc thương mại Thượng Hải (`SH_Blk_*`, có đèn hàng không đỏ trên mái) và 11 cao ốc Manhattan (`NY_Blk_*`, có tháp nước gỗ mái, HVAC, cầu thang thoát hiểm sắt zic-zac).
- **Tầng ngang vai robot (`24–28u`):** Nhà xe/dân cư trung tầng `SH_ParkingDeck_Midrise` (`24u`), nhà gạch cổ điển `NY_BrownstoneLoft_MidScale` (`26u`), cầu đi bộ kính trên cao `SH_PedestrianSkybridge_East`.
- **Tầng dưới gối robot (`1.1–9.2u`):** Ô tô, taxi, xe buýt, trạm chờ xe buýt, quầy báo NYC, lối Subway xanh lá, cột đèn đường, trụ cứu hỏa đỏ, trụ chắn vỉa hè, nắp cống hơi nước.

## 2. Nâng Cấp Bản Sắc Riêng Từng Thành Phố (M070-3)
- **Thượng Hải (`src/client/WorldShanghai.luau`):** Bổ sung công trường cao ốc khung thép + cần trục tháp vàng `SH_ConstructionTower_Crane` (`74u`, đối trọng bê tông, 2 đèn hàng không đỏ), cầu đi bộ kính LED xanh `SH_PedestrianSkybridge_East` (gầm `38.0u` không chắn Boss/điểm đáp), nhà xe nhiều tầng `SH_ParkingDeck_Midrise`, đèn hàng không đỏ trên 8 đỉnh tháp, trạm xe buýt & cọc chắn vỉa hè tại điểm đáp `(0,47)`.
- **New York (`src/client/WorldNewYork.luau`):** Bổ sung giàn giáo vỉa hè xanh lá `NY_LocalLaw11_Scaffolding` có đèn làm việc bên dưới, 2 biển quảng cáo Midtown `NY_MidtownBillboards` có thể phá hủy/tắt điện, khối nhà gạch tầm vai `NY_BrownstoneLoft_MidScale`, quầy báo NYC, 2 trụ cứu hỏa đỏ và lưới hầm hơi nước.

## 3. Thư Viện 40 Nhóm Vật Thể Đường Phố (`src/shared/StreetAssetCatalog070.luau`)
- Đủ **40/40 nhóm** từ `STR_01_StreetLamp` tới `STR_40_StormDrain` (cột đèn, tín hiệu, cột điện, dây điện, biển báo, trạm buýt, ghế, bồn cây, cây, thùng rác, trụ cứu hỏa, nắp cống, vạch đường, dải phân cách, rào chắn, cọc, camera, bảng chỉ dẫn, mặt tiền, mái hiên, neon, xe đạp, xe máy, sedan/taxi, xe tải, đầu kéo, cứu thương, cứu hỏa, cảnh sát, xe ben, máy xúc, cần cẩu tháp, container, cầu đi bộ, chốt bảo vệ, trạm biến áp, máy phát, HVAC, cống thoát nước).
- **Kết quả kiểm định (`W70_01`):** 40/40 hợp lệ, `maxLOD0 = 3,400 tris` (`≤ 10,000` Roblox), `LOD0 ≥ LOD1 ≥ LOD2` đơn điệu 100%, khai báo đủ scale, pivot, material, collision, hành vi va chạm và biến thể hư hại.
- **Độ che khuất & mật độ (`W70_03`):** `Shanghai` mật độ khối `13.3%` (8 khối), `NewYork` `17.6%` (11 khối), `CityOcclusion070` tự làm mờ tường chặn camera áp tường bằng `LocalTransparencyModifier` riêng client.
