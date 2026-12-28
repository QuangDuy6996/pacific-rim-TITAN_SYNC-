# TITAN SYNC Alpha 0.4.0 — Hero Mech `TS-01` & Nhà chứa Dock 07 (Blender 5.3)

- **Commit:** `d8fefd0` (trên nhánh `qa/gemini040`, worktree `../TITAN_QA040`)
- **Công cụ:** Blender `5.3.1` + `tools/gen_mech_textures.py` + `tools/build_hero_mech_040.py` (giữ nguyên `art/Dock07.blend` và `tools/dock07.py` gốc của Codex)
- **Tuyên bố trung thực:** Toàn bộ tài sản 3D mới chỉ xuất thử cục bộ (`.blend`, `.glb`, `.fbx`, `.png`); **chưa upload lên Roblox và chưa thay thế rig gameplay** (`src/client/Rig.luau` giữ làm fallback an toàn 100%).

---

## 1. Kiến trúc Cơ khí & Thiết kế Nguyên bản (`art/HeroMech_TS01.blend`)

- **Tỷ lệ Giant Mech (từ Video 1 & 2):** Cao `11.2m`, vai rộng `6.8m`, đầu nhỏ đặt sâu giữa khung cổ bọc gốm nhiệt → tạo cảm giác tầm vóc khổng lồ khi đặt cạnh công trình.
- **28 bộ phận tách riêng theo khớp xương** (`TS01_Hero_Rig`), mỗi phần đặt pivot tại chính xác tâm khớp (`pivot_err_m = 0.0`):
  - **Thân & Mặt sau ưu tiên cho góc nhìn gameplay:** giáp lưng đa lớp có nắp bảo trì & số hiệu `TS-07`, **6 cánh tản nhiệt gốm xếp tầng chữ V phát sáng cyan**, 2 ống xả lưng kèm đèn cảnh báo, sống lưng đốt cơ khí lộ ty thủy lực, **4 cụm cáp cao su & ống thủy lực cong mềm** nối từ lưng/vai xuống hông, đèn nhận diện mặt sau và **đèn hàng hải đỏ (trái) / xanh lá (phải)**.
  - **Mặt trước & Vai:** giáp ngực nhiều lớp có tem `TS-07 / TITAN SYNC / CAUTION`, **lõi lò phản ứng bọc kính (`Reactor_Glass`)** + lồng 6 nan, 2 **đèn pha ngực** + 2 **đèn pha vai**, cổ nhiều khớp + đầu buồng lái kép (2 phi công).
  - **Tay & Bàn tay:** khớp cầu vai, khớp khuỷu 2 trục, **piston khuỷu crôm 2 điểm**, cẳng tay trái mang khiên đạn đạo nhiều lớp, cẳng tay phải tích hợp cụm pháo plasma 2 nòng, và **nắm đấm 5 ngón tay cơ khí** (ngón cái đối diện + 4 ngón chia 2 đốt).
  - **Chân & Bàn chân phân đoạn:** khớp gối 2 trục có giáp gối cam chịu lực, **4 piston chân liên kết đúng 2 điểm (`KneePis`, `AnklePis` dùng `STRETCH_TO`)**, cổ chân chịu lực, và **bàn chân phân đoạn 3 khối** (gót đối trọng + khung giữa + xương mũi chân `Toe_L/R` tách khớp xoay).

## 2. 10 Vật liệu PBR & Bộ Texture Tương thích Roblox (`art/textures/`)

- **10 vật liệu chuẩn PBR:** `Titanium`, `Gunmetal`, `Dark_Steel`, `Painted_Armor`, `Hydraulic_Chrome`, `Reactor_Glass`, `Rubber_Cable`, `Ceramic_HeatShield`, `Emissive_Energy`, `Warning_Paint` (không phụ thuộc shader độc quyền của Blender).
- **5 bản đồ PNG sinh thực tế (`1024×1024` & `512×512`):**
  - `art/textures/ts01_albedo.png`: panel lines, đinh tán, sơn bong mép, vết trầy, vết dầu thủy lực, khe thông gió & đường hàn.
  - `art/textures/ts01_roughness.png`, `ts01_metallic.png`, `ts01_normal.png`: đầy đủ kênh cho Roblox `SurfaceAppearance`.
  - `art/textures/ts01_decal_plate.png`: nhãn công nghiệp nguyên bản `TS-07 / TITAN SYNC / CAUTION` gắn riêng trên tấm ngực và bảng lưng (đã sửa UV lật gương ở lưng để đọc xuôi 100%).

## 3. 4 Animation Actions & Kiểm định Tự động (`art/export/hero_mech_audit_040.json`)

- **4 Actions trong `art/HeroMech_TS01.blend`:** `TS01_Idle`, `TS01_Walk` (60f: chuyển tải trọng, nhấc gót, gập gối, giảm chấn, vung tay ngược chân), `TS01_PunchGuard` (đấm xoay hông trước vai → trụ 2 chân Guard), `TS01_Launch` (90f xuất kích Bến 07).
- **Kết quả kiểm định tự động:**
  - Tổng số tam giác bản Gameplay: **`15.044` tris** (dưới ngưỡng 25.000 tris Roblox Studio).
  - `scale_failures = 0` | `pivot_failures = 0` (`pivot_err_m = 0.0`) | `normal_failures = 0` (`signed_volume > 0` 100%).
  - Kiểm tra chống xuyên khớp: khoảng cách tối thiểu giữa 2 đùi & tay-thân trong `Walk = (3.07m, 4.63m)` và `PunchGuard = (3.29m, 4.50m)` — **0 va chạm xuyên mesh**.
- **Xuất cục bộ (không upload):** `art/export/TitanSync_HeroMech_Gameplay.glb` (3.97 MB, nhúng texture) & `art/export/TitanSync_HeroMech_Gameplay.fbx` (1.26 MB).

## 4. Bộ Ảnh Render Đánh giá Thực tế (`art/renders_hero040/`) & Cải thiện qua Tự duyệt

Sau vòng render đầu tiên và mở xem trực tiếp bằng mắt, đã phát hiện và khắc phục **3 lỗi thẩm mỹ thực tế** rồi render lại vòng 2:
1. Tách chữ `TS-07` ra khỏi texture tiling toàn thân để không lặp lại trên chân/đầu.
2. Đảo trục `U` cho tấm decal mặt sau lưng (`n.y > 0`) để `TS-07` đọc xuôi chuẩn ở `03_hero_back.png` và `06_hero_gameplay.png`.
3. Đảo đúng chiều hình nón đèn pha (`radius2 = 0.22` tại ống kính, `radius1 = 3.2` hướng xuống mặt nước) và thay đĩa bọt trắng đặc bằng các tia nước bắn trong `08_hero_night_rain_water.png`.

**Danh sách đủ 11 ảnh đánh giá & video preview:**
- So sánh Trước/Sau: `01_before_orig.png` vs `02_hero_front.png` & `09_hero_hangar_dock07.png`
- Nhiều góc: `02_hero_front.png`, `03_hero_back.png`, `04_hero_side.png`, `05_hero_low.png`, `06_hero_gameplay.png`
- Đa môi trường: `07_hero_daylight_sunset.png` (hoàng hôn/ban ngày), `08_hero_night_rain_water.png` (mưa đêm + đèn pha + mặt nước), `09_hero_hangar_dock07.png` (nhà chứa `art/Hangar_Dock07_QA040.blend`)
- Hành động & Video 3s: `10a_walk_step.png`, `10b_punch_impact.png`, `art/preview_qa040/dock07_qa040_3s.mp4` (`90f @ 30fps`)
