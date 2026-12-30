# TITAN SYNC — LIVING TRAFFIC CHAOS, DETOURING & EMERGENCY CORRIDORS 0.6.0 (G14)

- **Worktree / Nhánh:** `TITAN_WORLD060` (`feature/gemini-world060`)
- **Module mới 0.6.0:** [`VehicleCrush060.luau`](file:///C:/Users/QUANG%20DUY/Documents/TITAN_SYNC/TITAN_WORLD060/src/client/VehicleCrush060.luau) (kết hợp tương thích ngược với `TrafficGraph.luau`, `VehiclePool.luau`, `TrafficController.luau` từ World050).
- **Tài sản 3D tích hợp từ AssetLab060:** `AssetLab_Vehicles35.blend` (`VEH_002_CitySedan`, `VEH_005_NYCYellowTaxi`, `VEH_006_ShanghaiEV`, `VEH_009_MetroBus`, `VEH_010_DoubleDeckerBus`, `VEH_012_ContainerSemi`, `VEH_019_FireEngineLadder`, `VEH_020_AmbulanceRescue`, `VEH_021_PoliceInterceptor`, `VEH_033_Sedan_Crushed`, `VEH_034_Taxi_Burnt`, `VEH_035_Bus_Damaged`).

---

## 1. Hành Vi Giao Thông Khi Chiến Đấu Bùng Phát

1. **Trước trận đấu:** Xe lưu thông hai chiều trên làn đại lộ Thượng Hải, hẻm phố Manhattan và cầu cảng Container.
2. **Kích hoạt báo động (`setEmergencyAlert(true)`):**
   - Xe dân sự giảm tốc phanh gấp (`braking = true`, tốc độ còn `45%`), sau đó tìm hướng thoát hoặc dừng sát lề.
   - Xe cứu hỏa (`FireTruck`), cứu thương (`Ambulance`) và cảnh sát (`Police`) bật chế độ ưu tiên tiếp cận vành đai sự cố.
3. **Vòng tránh đống đổ nát (Detouring — `T19`):**
   - Khi công trình đổ sập hoặc xuất hiện vật cản (`addBlockedZone(pos, radius)`), mọi phương tiện di chuyển đều kiểm tra sớm khoảng cách `radius + 3.5 studs` và chuyển hướng vòng tránh mượt `90°`, tăng bộ đếm `detourCount`.
   - **Không biến mất trước camera** và **không xuyên qua đống đổ nát**.
4. **Hư hại va chạm có chọn lọc (`T03`, `T04`, `T05`, `T22`):**
   - Bị chân Mech dẫm trực tiếp (`StepCenter` / `StepFront`): xe nén phuộc hoàn toàn, bẹp mui `38–58%`, dừng hẳn tại chỗ (`state = 3`).
   - Bị đá ngang (`KickSide` / `TailSweep`): lăn nghiêng (`roll = 0.52 rad`), trượt ngang rồi giảm tốc dần về trạng thái bất động (`T04`: trượt `6.7 studs`).
   - Va chạm 10 xe liên hoàn (`T22`): chỉ `4/10` xe bốc cháy chọn lọc khi gặp nhiệt lượng cao (`ThermalLevel ≥ 0.72`).

---

## 2. Hình Ảnh & Video Minh Họa [BLENDER RENDER]

- Ảnh đại lộ giao thông + cảnh sát + cứu hỏa + đám đông: [`05_TrafficAndCrowd.png`](file:///C:/Users/QUANG%20DUY/Documents/TITAN_SYNC/TITAN_WORLD060/renders/world060/05_TrafficAndCrowd.png)
- Video minh họa ép xe, đá xe & vòng tránh đổ nát (G24):
  - `renders/world060/videos/07_CarCrush.mp4`
  - `renders/world060/videos/08_CarKick.mp4`
  - `renders/world060/videos/17_TrafficChaosDetour.mp4`
