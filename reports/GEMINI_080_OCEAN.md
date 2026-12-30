# GEMINI_080_OCEAN — Đại Dương Thế Hệ Mới (`OceanGen2_080.luau`) & Vịnh Hạ Long 30 Góc

- **Mã nguồn:** `src/client/OceanGen2_080.luau` (mở rộng kế thừa trên `HaLongBathymetry`, `HaLongOceanEngine`, `HaLongDropFXBridge` của 0.7.0).
- **Nâng cấp kỹ thuật Alpha 0.8.0 (`L80_07` PASS):**
  - **Sóng nhiều lớp & hướng gió (`setWindAndTide`):** Kết hợp sóng chính theo vector gió, sóng giao thoa chéo, biến thiên thủy triều (`tideOffset`) và hệ số bão (`stormGain`).
  - **Sóng phản xạ gần bờ (`shoreReflection`):** Vòng sóng đập vào tường kè `shoreZ` tự sinh sóng phản xạ biên độ `0.48×` (`reflectedWaves = 5`) và tích tụ bọt ven bờ (`shoreFoamAccum`).
  - **Màu nước theo độ sâu & Vùng nước đục gần cảng:** Tách rõ độ đục cảng (`harborTurbidity = 0.85`) so với nước xanh ngọc ngoài vịnh (`openTurbidity = 0.00`).
  - **Triển khai trực thăng (`onDeploymentWaterAction`):** Phản ứng tách biệt cho `RotorDownwash`, `WaterEntry` (hai vòng sóng chồng lớp) và `HeavyLanding`.
  - **Vật lộn Robot vs Kaiju (`onGrappleWaterPush`):** Sinh 2 vòng sóng giao thoa đẩy nước giữa hai cơ thể; khi quật ngã (`isSlam = true`) tạo sóng tràn bờ (`overtoppingSpray`), xung lực tàu thuyền (`vesselImpulses`) và dòng nước rút (`backwashRate`).
  - **Không dùng vật lý động hàng nghìn phần tử:** Dùng bể vòng cố định `32` vòng (`0` runtime `Instance.new`).
- **Nghiệm thu hình ảnh `[BLENDER_RENDER]`:** Bảng **30 góc Vịnh Hạ Long** tại `renders/world080/HaLong_30Shot_Board080.png` (đủ 20 góc chuẩn + 10 góc biển bắt buộc: `Water Surface`, `Cliff Close-up`, `Fishing Village`, `Cruise Ship`, `Underwater`, `Rotor Downwash`, `Water Entry`, `Typhoon`, `Large Wave`, `Ocean Aftermath`).
- **Trạng thái Roblox Studio:** `PENDING_STUDIO` (đã tích hợp vào `build/TitanSync_LivingWorld080_QA.rbxlx`).
