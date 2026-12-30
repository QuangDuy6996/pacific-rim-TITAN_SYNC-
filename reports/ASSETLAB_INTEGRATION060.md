# TITAN SYNC — ASSETLAB060 → WORLD060 INTEGRATION REPORT (G00, G02, G03)

- **Worktree nguồn tài nguyên (chỉ đọc, đóng băng):** `TITAN_ASSETLAB060` (nhánh `feature/gemini-assetlab060`, commit `a8a5b05`)
- **Worktree tích hợp:** `TITAN_WORLD060` (nhánh `feature/gemini-world060`)
- **Script tích hợp & tinh chỉnh hình ảnh:**
  - [`w060_integrate_assetlab_4maps.py`](file:///C:/Users/QUANG%20DUY/Documents/TITAN_SYNC/TITAN_WORLD060/tools/w060_integrate_assetlab_4maps.py)
  - [`w060_polish_4maps.py`](file:///C:/Users/QUANG%20DUY/Documents/TITAN_SYNC/TITAN_WORLD060/tools/w060_polish_4maps.py)

---

## 1. Kiểm Kê Minh Bạch Trước & Sau Tích Hợp (G00)

| Chỉ số | Kiểm kê gốc (trước World060) | Đã tích hợp vào World060 (Blender + XML QA) | Trạng thái Roblox Cloud / Play Mode |
|---|---|---|---|
| Tài sản 3D trong `TITAN_ASSETLAB060` | 454 asset (`LOD0/LOD1/LOD2/COL`) | Đã append trực tiếp **38 loại asset ưu tiên cao nhất** (nhân bản instanced thành >180 đối tượng trên 4 bản đồ) | **0** (chưa upload `.glb`/PBR lên Roblox Cloud, cần Codex/Chủ dự án nhập Studio) |
| File `.blend` nguồn | 9 thư viện AssetLab + 17 cảnh World050 | **4 file `.blend` World060 hoàn chỉnh:** `Shanghai_World060.blend`, `NewYork_World060.blend`, `HaLong_World060.blend`, `ContainerPort_World060.blend` | Chỉ lưu cục bộ trong `art/world060/blender/` |
| Vật liệu PBR & Decals | 100 PBR (`547` PNG) + 224 Decals | Kế thừa vật liệu PBR khi append từ `.blend` AssetLab060 + thêm vật liệu kính/nước/vũng ướt AgX | Chờ tải texture PNG lên Roblox Asset Manager |
| Place QA Roblox XML `.rbxlx` | World050 QA cũ | **2 file mới:** [`TitanSync_World060_QA.rbxlx`](file:///C:/Users/QUANG%20DUY/Documents/TITAN_SYNC/TITAN_WORLD060/build/TitanSync_World060_QA.rbxlx) (`283.9 KB`) & [`TitanSync_DestructionLab060.rbxlx`](file:///C:/Users/QUANG%20DUY/Documents/TITAN_SYNC/TITAN_WORLD060/build/TitanSync_DestructionLab060.rbxlx) (`151.9 KB`) | XML hợp lệ `<roblox version="4">`, chờ nghiệm thu trực tiếp trong Roblox Studio |

---

## 2. Danh Sách Tài Sản AssetLab060 Tích Hợp Từng Bản Đồ

### Map 1 — Thượng Hải (`Shanghai_World060.blend`)
- **Phương tiện (`AssetLab_Vehicles35.blend`):** `VEH_002_CitySedan`, `VEH_006_ShanghaiEV`, `VEH_009_MetroBus`, `VEH_010_DoubleDeckerBus`, `VEH_012_ContainerSemi`, `VEH_019_FireEngineLadder`, `VEH_020_AmbulanceRescue`, `VEH_021_PoliceInterceptor`, `VEH_033_Sedan_Crushed`, `VEH_034_Taxi_Burnt`, `VEH_035_Bus_Damaged`.
- **Vật thể phố (`AssetLab_StreetProps75.blend`):** `STR_001/003_streetlamp`, `STR_004/006_traffic_light`, `STR_010_fire_hydrant` (kèm tia nước trong suốt + vũng ướt), `STR_025_jersey_barrier`, `STR_046_bus_shelter`, `STR_049_street_kiosk`, `STR_055_billboard`, `STR_061_street_tree`, `STR_067_guard_booth`.
- **Phá hủy (`AssetLab_Destruction48.blend`):** `DST_C01_ConcreteDebris`, `DST_M01_MetalWreckage`, `DST_G01_BrokenGlassBay`, `DST_R01/R07_RoadDamageCrater`.
- **Dân cư sơ tán:** 96 nhân vật chạy thoát hiểm dọc hai vỉa hè & rào chắn cảnh sát.

### Map 2 — New York Lower Manhattan (`NewYork_World060.blend`)
- **Phương tiện:** `VEH_005_NYCYellowTaxi`, `VEH_009_MetroBus`, `VEH_019_FireEngineLadder`, `VEH_020_AmbulanceRescue`, `VEH_021_PoliceInterceptor`, `VEH_033_Sedan_Crushed`, `VEH_034_Taxi_Burnt`.
- **Vật thể phố & phá hủy:** Đèn đường sạch/cong, đèn giao thông, trụ cứu hỏa phun nước, nhà chờ xe buýt, sạp báo, hòm thư NYC, hố chân Titan & bê tông đổ nát + 72 người dân sơ tán.

### Map 3 — Vịnh Hạ Long (`HaLong_World060.blend`)
- **Hàng hải & Làng chài (`AssetLab_CitiesMaritime86.blend`):** `MAR_05_tugboat_Intact`, `MAR_07_vn_fishing_boat_Intact`, `MAR_09/10_halong_cruise`, `MAR_11_rescue_boat_Intact`, `MAR_15_nav_buoy_Intact`, `MAR_17_dock_pier_Intact`, `HLG_15_FloatingHouse`.

### Map 4 — Cảng Container Công Nghiệp (`ContainerPort_World060.blend`)
- **Cần cẩu & Tàu hàng:** `MAR_01_container_ship_Intact`, `MAR_04_cargo_ship_Damaged`, `MAR_05_tugboat_Intact`, `MAR_12_port_crane_Intact` (3 cần cẩu STS dọc đường ray), kết hợp 3 dãy container xếp tầng + bóng dáng TS01 Hero Mech (`27u`).
- **Thiết bị cảng & bảo trì (`AssetLab_HangarProps60.blend`):** `VEH_032_PortReachStacker`, `VEH_028_MechPartTransporter`, `VEH_023_MobileCraneTruck`, `VEH_024_HangarForklift`, `HNG_016_MobileDieselGen`, `HNG_022_MotorizedCableReel`, `HNG_024_OilDrumSpillPallet`, `HNG_044_ElectricScissorLift`, `HNG_058_IndustrialFloodTower` + 48 công nhân cảng sơ tán.

---

## 3. Tự Kiểm Định Hình Ảnh & Sửa Lỗi (Visual QA Pass 1 → Pass 2)

Sau khi mở đọc trực tiếp ảnh render Pass 1 bằng `read_file`, đã phát hiện và khắc phục **5 lỗi thị giác** ở Pass 2 (`w060_polish_4maps.py`):
1. **Cột nước trụ cứu hỏa quá đặc/giống hình nón trắng** → Thay bằng cột nước trong suốt mảnh (`Transmission=0.92`, `Alpha=0.28`) + 55 giọt nước bắn vòng cung + vũng nước phản chiếu mặt đường.
2. **Mảnh vỡ lơ lửng cũ ở Thượng Hải** (từ khung hình đóng băng World050) → Đã dọn/hạ sạch các mảnh treo ở `Z > 6.5m`.
3. **Camera Aerial (`01`) và Close-up (`06`) bị tòa nhà/nóc xe buýt che một phần** → Đưa Aerial lên trên nóc cao ốc (`Z = 145–148m`) và dịch Close-up ra khoảng thoáng thấy trọn ngã tư, trụ cứu hỏa, xe cấp cứu và người dân.
4. **Tàu du lịch Hạ Long đỗ quá sát ống kính góc `02_StreetLevel`** → Dịch sang `(44, 16)` để khung hình nhìn rõ toàn thân Robot giữa vịnh đá vôi.
5. **Cảng Container thiếu bản mẫu Robot quy mô và có 1 cần cẩu bị lỗi đỉnh lưới** → Đã đưa TS01 Hero Mech vào bến cảng và thay cần cẩu lỗi bằng `MAR_12_port_crane_Intact`.

*(Tất cả ảnh trình bày đều được gắn nhãn rõ ràng `[BLENDER RENDER — CYCLES CPU AgX]`.)*
