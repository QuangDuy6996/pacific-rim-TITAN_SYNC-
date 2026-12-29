# TITAN SYNC — SHATTERDOCK 07 HANGAR V3.0: KẾ HOẠCH PHIÊN TIẾP THEO

## 1. Đã Hoàn Thành 100% Trong Phiên Này

- Trích xuất 169 frame chuẩn tỷ lệ từ 4 video nguồn + 6 bảng tham chiếu (`REF_01`..`REF_06`) + nghiên cứu 10 nhóm công trình công nghiệp ngoài đời (`HANGAR_V3_REFERENCES.md`).
- Xây dựng 12 bộ vật liệu PBR công nghiệp (`50` map `512×512`) và bảng kiểm chứng 3 ánh sáng (`MaterialLibrary_V3_3Lights.png`).
- Dựng hoàn chỉnh cảnh **Shatterdock 07** (`Shatterdock07_V3.blend`), chuẩn hóa read-only TS01 `H = 27.0 studs`, hoàn thiện **HERO SHOT 01** (4 ảnh + bảng 2×2 showcase đạt **86/100** Cycles AgX), **10/10 cảnh bắt buộc** (`SCENE_01..10`), **Modular Kit V3** (6 bộ asset có LOD0/LOD1/COL + Round-Trip PASS), video hoạt ảnh tay hàn **`WeldingCycle_V3.mp4`**, và tấm so sánh trung thực **`HeroShot01_Blender_vs_Roblox.png`**.
- Triển khai **10 module Luau Hangar V3** tương thích 100% hợp đồng Claude (`MAINTENANCE_CONTRACT050.md` + `DEPLOYMENT_CONTRACT050.md`), vượt qua **11/11 stress test** (`runtimeAlloc=0`, `leaked=0`), và đóng gói **`build/QA_Hangar_V3.rbxlx`** (`258 Parts`, `333 KB`).

---

## 2. Việc Cần Làm Ở Phiên Sau (Sau Khi Codex Nghiệm Thu Studio)

1. **Nghiệm thu & nâng cấp MeshPart + SurfaceAppearance trong Roblox Studio:**
   - Khi Codex duyệt danh sách tài sản được phép tải lên Roblox Asset Manager, tách riêng 1 tầng catwalk đơn (`<5,500t`) và 1 nhân vật kỹ sư đơn (`~1,520t`) để đưa lên cùng `WeldingArm_6DOF_V3`, `DoubleGirderCrane_V3`, `PipeNetwork_Umbilicals_V3`, `HBeamPortal_V3` → kéo chất lượng trực tiếp trong Roblox từ `62/100` (Native Part Fallback) lên `≥ 82/100`!
2. **Đồng bộ thực tế với 4 Jaeger mới của Claude (`Gipsy`, `Striker`, `Atlas`, `Hunter`):**
   - Kiểm tra trực tiếp trên Studio với tọa độ `context.sockets` và `context.panels` thật khi `MechMaintenance.luau` chạy, tinh chỉnh biên độ vươn của 4 cánh tay `IndustrialArm.luau` nếu cần cho robot có sải vai rộng hơn.
3. **Bổ sung âm thanh công nghiệp có Asset ID bản quyền sạch:**
   - Gắn `SoundId` đã được dự án phê duyệt cho `HangarAmbientHum` và `WeldingArcLoop` trong `HangarEnvironment.luau`, kết hợp tiếng còi mở cửa khi `DeploymentReady` và tiếng khóa chốt khi `ArmorLocked`.
4. **Đo FPS thực tế trên Roblox Studio MicroProfiler (Intel i5-12450H / Intel UHD):**
   - Ghi lại chỉ số FPS thực cho `Cinema` / `Balanced` / `Lite` và cập nhật bảng trong `HANGAR_V3_PERFORMANCE.md`.
