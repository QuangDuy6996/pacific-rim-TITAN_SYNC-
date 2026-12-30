# GEMINI_080_INTERIOR — Nội Thất Tòa Nhà (4 Bộ) & Thế Giới Dưới Lòng Đất

- **Mã nguồn:** `src/client/InteriorUnderground080.luau` (`0` lỗi `luau-analyze`).
- **Tài sản Blender 5.3:** `art/world080/InteriorUnderground080_Pack.blend` + **20 GLB** (`5` bộ × `LOD0/LOD1/LOD2/COL 12 tris`, `allValidationPass = true`), ảnh kiểm định `renders/world080/InteriorUnderground080_Showcase.png` `[BLENDER_RENDER]`.

## 1. Thư Viện Nội Thất 4 Loại Công Trình (GIAI ĐOẠN 12)
| Bộ nội thất | Thành phần bên trong | Mô-đun Blender GLB (`LOD0 / COL`) |
| :--- | :--- | :--- |
| **Office** (`I080_OfficeInteriorKit`) | Bàn, ghế, màn hình, tủ, vách kính, đèn trần, cửa thang máy, phòng họp | `760 tris` / `12 tris` |
| **Residential** (`I080_ResidentialInteriorKit`) | Cửa, bàn ăn, ghế, rèm, lan can ban công, đèn đứng, hành lang, cầu thang | `716 tris` / `12 tris` |
| **CommercialMall** (`I080_MallInteriorKit`) | Cửa hàng, biển chỉ dẫn phát sáng, thang cuốn đôi, quầy kiosk, đèn trang trí | `380 tris` / `12 tris` |
| **Warehouse** (`I080_WarehouseInteriorKit`) | Container đỏ, giá hàng thép, xe nâng vàng, thùng gỗ, ống dẫn | `520 tris` / `12 tris` |

- **Cơ chế Lazy Reveal (`L80_09` PASS):** Toàn bộ nội thất được ẩn hoàn toàn khi tòa nhà nguyên vẹn và camera ở xa (`> 58u` → `interiorsVisible = 0`), và tự bật ngay lập tức khi `onBuildingBreached` kích hoạt hoặc camera áp sát (`≤ 58u`).

## 2. Thế Giới Dưới Lòng Đất (GIAI ĐOẠN 11 — 9 Khu Vực)
- Đăng ký 9 khu dưới mặt đường tại vị trí dễ quan sát từ gameplay: `SubwayStation`, `RailTracks`, `RoadTunnel`, `ParkingGarage`, `BuildingBasement`, `UtilityPipes`, `ShelterHall`, `EmergencyExit`, `TechRoom`, đi kèm mô-đun 3D **`U080_SubwayTunnelModule`** (`668 tris LOD0 / 12 tris COL`: vòm bê tông, đường ray thép đôi, tà vẹt gỗ, mép ga vàng & đèn hầm).
- Khi `exposeRoadCrater(x, z, radius, floodDepth)` được gọi do đòn nặng nứt mặt đường (`L80_09` PASS): tự lộ các khu ngầm trong bán kính, tạo mảnh bê tông, giữ ánh sáng dưới hầm và cho phép nước ngập tràn vào khu thấp (`floodedUndergroundZones = 2`).
