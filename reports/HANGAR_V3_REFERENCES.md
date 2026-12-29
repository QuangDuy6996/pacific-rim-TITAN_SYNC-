# TITAN SYNC — SHATTERDOCK 07 HANGAR V3.0: HỒ SƠ THAM CHIẾU THỊ GIÁC & KỸ THUẬT
**Phương pháp:** Visual Reference Driven Development — Mọi kết cấu, thiết bị, vật liệu và ánh sáng của **Shatterdock 07** đều trích trực tiếp từ 4 video nguồn và 10 nhóm công trình công nghiệp thực tế ngoài đời.

---

## 1. Phân tích 4 Video Nguồn & 6 Bảng Tham Chiếu (`art/hangar_v3/references/`)

- **Tỷ lệ khung hình gốc được bảo toàn 100%** (không kéo méo video dọc thành ngang), lọc frame trùng/mờ, đóng dấu timestamp rõ trên từng frame.
- **4 Contact Sheet:** `video_A/contact_sheet_A.png`, `video_B/contact_sheet_B.png`, `video_C/contact_sheet_C.png`, `video_D/contact_sheet_D.png`.
- **6 Bảng Tham Chiếu Đầu Vào Blender:**
  1. `REF_01_Hangar.png` — Quy mô nhà xưởng cao tầng (Video A `0.0–1.5s`, B `0.0–4.0s`, C `0.0–3.0s`): kết cấu khung thép nhiều tầng bọc quanh thân robot cao 27 studs, ánh sáng lạnh chiếu xuyên sương từ mái cao.
  2. `REF_02_Scaffolding.png` — Cận cảnh giàn giáo & tỷ lệ người (Video A `0.2–2.0s`, B `0.2s`, C `3.5s`): cầu bảo trì lưới thép, lan can vàng mảnh cao ~0.45 stud, cầu thang zic-zac, kỹ sư (~0.75 stud) và xe dịch vụ dưới hố bảo trì tạo đối trọng tỷ lệ khổng lồ.
  3. `REF_03_Welding.png` — Diễn biến tia lửa hàn theo trọng lực (Video A `0.0–2.2s`): tâm hồ quang trắng-xanh cực gắt → chùm tia lửa cam-vàng rơi thành thác dài xuống nhiều tầng cầu → ánh sáng cam ấm hắt mạnh lên giáp vai và dầm thép tối.
  4. `REF_04_Mechanical.png` — Cận cảnh cơ khí & lò phản ứng (Video A `6.0s`, B `12–28s`, C `5.0–6.5s`): giáp kim loại đa lớp có khe bóng sâu, bu lông/khóa chốt, turbine lõi cam phát sáng, bề mặt kim loại ướt dầu/nước, piston thủy lực và bó ống dẫn.
  5. `REF_05_Lighting.png` — Tương phản ánh sáng công nghiệp (Video A `2–14s`, B `20–32s`, C `2.0s`): nguồn đèn mái trắng-xanh lạnh (`6500K–8000K`) tương phản trực tiếp nguồn hàn cam nóng (`2400K`) và sương hơi nước tách lớp tiền cảnh/trung cảnh/hậu cảnh.
  6. `REF_06_Deployment.png` — Trực thăng vận chuyển & triển khai biển (Video D `0.5–10.5s`): đội hình trực thăng 2 cánh quạt nâng robot bằng hệ 4 cáp treo vai, xuyên mây bão và thả xuống mặt biển tạo cột nước bắn trắng.

---

## 2. Quy chuẩn Tỷ lệ & Hợp đồng Tích hợp Claude (`H = 27.0 studs`)

Đối chiếu trực tiếp từ `../TITAN_MECH050/reports/MAINTENANCE_CONTRACT050.md` và `DEPLOYMENT_CONTRACT050.md`:
- **Chiều cao robot chuẩn:** `H = 27.0 studs` (`≈ 79.3 m` nguyên bản; bao ngoài thao tác `24 × 28 × 14 studs`, gốc `(0, 0, 0)` giữa hai bàn chân, mặt nhìn `-Z`).
- **Tỷ lệ kỹ sư trực quan:** Cao `0.85–1.05 studs` (kỹ sư gần camera `~1.05u`, lan can công nghiệp `0.55u`, khoảng cách tầng cầu kỹ thuật `3.6–4.2u` → 6 tầng cầu thao tác ôm dọc chiều cao robot, tái hiện đúng cảm giác choáng ngợp của Video A & NASA VAB!).
- **Kích thước SHATTERDOCK 07 (`1.65H × 2.2H × 2.65H`):**
  - Cao mái kết cấu: **`45.0 studs`** (`1.67H`), ray cần cẩu dầm đôi ở `Y = 39.0 studs`.
  - Rộng lòng nhà xưởng: **`60.0 studs`** (`X = -30..+30`, `2.22H`), khu bảo trì phụ ở sườn Đông/Tây.
  - Sâu nhà xưởng: **`72.0 studs`** (`Z = -36..+36`, `2.67H`), cửa triển khai khổng lồ tại `Z = -34` rộng **`32 studs` × cao `34 studs`** (`1.26H`).
  - Hố bảo dưỡng ngầm (Underground Machinery Pit): `Y = -5.5..0.0 studs` dưới bệ đỡ robot với tường bê tông ướt dầu, cầu thang thép và rãnh thoát nước.
- **10 Marker cố định khớp 100% hợp đồng Claude:** `RepairHead (0,24.6,-2.2)`, `RepairChest (0,20.5,-3.4)`, `RepairArmL/R (∓6.6,17.1,1.0)`, `RepairLegL/R (∓3.2,6.5,-1.8)`, `ReactorSocket (0,20.5,-1.3)`, `PowerSocket (0,19.6,3.6)`, `CoolingSocket (0,17.4,3.2)`, `ShoulderHookL/R (∓4.6,25.3,1.2)`, `MaintenancePlatform (0,0,0)`, `WeaponSocket (6.2,16.0,0.5)`.

---

## 3. Bảng 10 Nhóm Tham Chiếu Công Nghiệp Thực Tế Ngoài Đời

| Nhóm | Công trình / Thiết bị thật | Nguồn tham chiếu | Đặc điểm hình học trích xuất | Vật liệu PBR áp dụng | File Blender V3 tương ứng |
|---|---|---|---|---|---|
| **01. Quy mô nhà xưởng** | NASA Vehicle Assembly Building (160m × 218m × 158m, 10 tầng sàn kéo rút trên ray, cửa cao 139m); Boeing Everett Factory (26 cầu trục trần, dầm giàn mái nhịp lớn) | `nasa.gov`, `worldspaceflight.com`, `palldynamics.com`, `howstuffworks.com` | Cột hộp thép chữ H bản cánh dày + giằng chéo chữ X + dầm mái giàn tam giác nhịp lớn + 6 tầng sàn thao tác kéo rút | `M01 Painted Dark Steel`, `M06 Galvanized Steel` | `Shatterdock07_V3.blend` (`01_Structure_Frame`) |
| **02. Nhà máy đóng tàu** | HD Hyundai Heavy Industries Ulsan H-Dock (490m × 115m × 13.5m sâu); Mitsubishi Heavy Industries Dry Dock | `hhi.co.kr`, `hd-hhi.com`, `ship-technology.com`, `trusteddocks.com` | Hố bảo trì bê tông có bậc thang thoát hiểm, rãnh thu nước sàn, giàn giáo treo đa tầng, ray cẩu nặng, vệt dầu & gỉ muối biển | `M04 Wet Concrete`, `M05 Oil Stained Floor`, `M11 Rusted Metal` | `Shatterdock07_V3.blend` (`02_DryDock_Pit`) |
| **03. Cánh tay hàn robot** | KUKA KR 1000 Titan, ABB IRB 6700/7600, FANUC M-2000iA (6-DOF articulated + ray trục thứ 7) | `progressiverobotics.ai` (Big Three industrial robotics specs) | Đế trượt ray ngang → mâm xoay turret → khớp vai trụ kép + motor servo lồi → cánh tay trên có piston cân bằng → khớp khuỷu → cẳng tay → cổ tay 3 trục → mỏ hàn hồ quang + ống cáp bảo vệ đen | `M07 Worn Yellow Paint`, `M02 Brushed Steel`, `M03 Hydraulic Chrome`, `M08 Reinforced Rubber` | `HangarV3_Kit.blend` (`WeldingArm_6DOF_V3`) |
| **04. Cần cẩu khổng lồ** | Double Girder Overhead Bridge Crane (325–1,200 tấn), Trolley, Cable Drum Winch & Hook Block | `nasa.gov`, `progressiverobotics.ai` | Hai dầm hộp vàng-đen song song chạy trên ray cột; cụm xe con trolley nằm giữa 2 dầm có tang cuốn cáp có rãnh, 4 sợi cáp thép ròng rọc, puly & cụm móc/ngàm kẹp giáp | `M07 Worn Yellow Paint`, `M01 Painted Dark Steel`, `M02 Brushed Steel` | `HangarV3_Kit.blend` (`DoubleGirderCrane_V3`) |
| **05. Thủy lực & Đường ống** | Power Plant Pipe Racks, High-pressure Hydraulic Cylinders, Steel Braided Hoses, Flanges & Valve Wheels | `csgrating.com`, `qymetaltech.com`, `steelgratingpro.com` | Giá treo ống hình chữ U, đường ống cách nhiệt lớn Ø0.8–1.4u có mặt bích bắt bu-lông, khuỷu cong 90°, van tay quay đỏ, đồng hồ áp suất, ống cao su mềm nối vào `CoolingSocket` & `PowerSocket` | `M09 Copper Pipe`, `M08 Reinforced Rubber`, `M03 Hydraulic Chrome`, `M02 Brushed Steel` | `HangarV3_Kit.blend` (`PipeNetwork_V3`, `HydraulicUnit_V3`) |
| **06. Sàn & Giàn giáo** | Galvanized Steel Bar Grating Catwalks, OSHA Yellow Safety Railings, Industrial Staircases & Ladders | `csgrating.com`, `amezz.com`, `steelgratingpro.com` | Mặt sàn lưới thép xuyên sáng có nẹp chân kickplate chống rơi dụng cụ, lan can ống thép vàng 2 thanh ngang + trụ đứng mảnh, cầu thang bậc rỗng có tay vịn & lồng thang leo đứng | `M06 Galvanized Steel`, `M07 Worn Yellow Paint` | `HangarV3_Kit.blend` (`Catwalk_Grating_V3`) |
| **07. Vật liệu công nghiệp** | 12 bề mặt thực tế có quy luật mòn vật lý (mép thang mòn sáng, khớp rỉ dầu, vùng hàn ám nhiệt, chân cột bám bụi ướt) | `dreamstime.com` & 4 video nguồn A/B/C | 12 bộ PBR đầy đủ BaseColor/Normal/Roughness/Metalness + bảng kiểm chứng 3 ánh sáng `MaterialLibrary_V3_Balls.png` | `M01` → `M12` (12 vật liệu chuẩn Mục 11) | `art/hangar_v3/textures/m01..m12_*.png` |
| **08. Ánh sáng điện ảnh** | Industrial Night Shipyard & Welding Workshop Volumetric Lighting | Video A (`0–3s`, `14s`), Video B (`0–4s`, `20s`), Video C (`0–6s`) | Đèn mái lạnh cyan-trắng chiếu rọi mạnh tạo ánh sáng viền trên đỉnh vai robot; đèn cam hàn nóng cục bộ + đèn sàn vàng + sương công nghiệp tách chiều sâu | 6 preset (`MaintenanceDay`, `MaintenanceNight`, `EmergencyRepair`, `ReactorStartup`, `Deployment`, `Shutdown`) | `Shatterdock07_V3.blend` + `IndustrialLighting.luau` |
| **09. Phòng điều khiển** | NASA Mission Control Room & Shipyard Operations Observation Deck | `nasa.gov` | Đài quan sát vách kính nghiêng chống chói ở tầng cao `Y=24u`, bàn điều khiển 2 tầng với cụm màn hình dữ liệu xanh cyan/hổ phách nhìn thẳng vào ngực và đầu robot | `M10 Industrial Glass`, `M01 Painted Dark Steel`, màn hình telemetry | `Shatterdock07_V3.blend` (`07_ControlRoom`) |
| **10. Công nhân & Thiết bị** | Industrial Maintenance Crew PPE (mũ bảo hộ, áo phản quang, kính hàn, bộ đàm, tablet), Tool Trolley, MEWP Scissor Lift | Video A (`0–2s`), Video B (`0.2s`) | Mô hình kỹ sư tỷ lệ thật (~1.0u) chia 7 vai trò (điện, cơ khí, thợ hàn, kiểm tra, điều phối, an toàn, lái cẩu) đứng đúng vị trí lan can, bảng tủ điện, xe đẩy dụng cụ & hố chân robot | Đồng phục xanh đậm, mũ vàng/trắng/cam, dải phản quang neon nhẹ | `HangarV3_Kit.blend` (`TechCrew_PPE_V3`, `ToolCart_V3`) |
