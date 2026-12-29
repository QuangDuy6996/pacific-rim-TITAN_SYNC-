# TITAN SYNC V4.0 — BÀN GIAO TOÀN DIỆN WORLD050 TỪ GEMINI SANG CLAUDE
**Phạm vi:** Alpha 0.5.0 → Alpha 0.6.0 (World050 Base • World Rebuild V2 • Industrial Hangar V3 • Living High-Density Cities & Large-Scale Destruction)  
**Ngày bàn giao:** 2026-12-29  
**Trạng thái:** **ĐÃ ĐÓNG BĂNG CHỈNH SỬA PHÍA GEMINI** — sẵn sàng để Claude tiếp quản, kiểm định, nối Mech/Combat và tối ưu mà **không cần lịch sử hội thoại trước đó**.

> [!IMPORTANT]
> **Ranh giới an toàn đã tuân thủ:** Không merge vào `master`, không `git push`, không publish Roblox, không upload asset lên Roblox Cloud, không xóa bất kỳ file `.blend` gốc nào, không sửa bất kỳ file nào thuộc `src/server/`, `src/shared/`, `Battle.luau`, `Rig.luau`, `AnimMath.luau`, `Effects.luau`, `Cinematic.luau`, `Hud.luau`, hoặc `tools/build.py`.

---

## 1. Thông tin Git, Worktree & Các File Chưa Được Git Quản Lý

### 1.1 Vị trí làm việc & Nhánh Git
| Mục | Giá trị thực tế |
|---|---|
| Thư mục gốc toàn dự án | `C:\Users\QUANG DUY\Documents\TITAN_SYNC` |
| Worktree bàn giao | `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD050` |
| Nhánh Git | `feature/world050` |
| Commit nền (tách nhánh từ `ai/codex`) | `225e0fd` (`Delegate isolated release candidate engineering to Claude`) |
| Commit mã nguồn & tài nguyên cuối cùng trước file bàn giao | `36fd1a9` (`36fd1a947dd54191975335eb45a350ef0cb89aa0`) |
| Commit tạo tài liệu bàn giao này | Commit ngay kế tiếp sau `36fd1a9` trên `feature/world050` (xem `git log -n 2 --oneline`) |
| Bộ công cụ cục bộ (Python, Luau, Lune, Rojo) | `C:\Users\QUANG DUY\Documents\TITAN_SYNC\kit` |
| Blender cục bộ | `C:\Program Files\Blender Foundation\Blender 5.3\blender.exe` (Blender 5.3.1) |

### 1.2 Chuỗi 20 Commit đầy đủ trên `feature/world050` (từ mới nhất đến gốc)
1. `36fd1a9` — **World050 Living Destruction M15–M32:** 8 module Luau (Giao thông/Phá hủy/Lửa-Khói/FX/Nước), stress test 15 kịch bản (`10/10 PASS`), `QA_Shanghai_LivingDestruction.rbxlx`, hợp đồng `WORLD_MECH_CONTRACT050.md` & 5 báo cáo.
2. `5cdc3ec` — **World050 Living Cities M06–M14 & M30:** 27 PBR maps đô thị, 3 cảnh Blender mật độ cao (Thượng Hải/New York/Vịnh Hạ Long), 5 trạng thái phá hủy `STATE 0..4`, pass làm mềm hơi nước/bọt sóng & video `Shanghai_LivingDestruction.mp4`.
3. `3ff7fda` — **World050 M01–M05:** Nghiên cứu ảnh thực tế 3 thành phố + phá hủy + giao thông, contact sheet tỷ lệ từ 3 video gameplay.
4. `c58c30f` — **Hangar V3 M32–M40:** 10 module Luau Hangar V3, stress test `11/11 PASS`, `QA_Hangar_V3.rbxlx` & 6 báo cáo.
5. `92e87bf` — **Hangar V3 M06–M31:** `Shatterdock07_V3.blend`, Hero Shot 01, 10 cảnh bắt buộc, `HangarV3_ModularKit.blend` (`LOD0`/`LOD1`/`COL`) & `WeldingCycle_V3.mp4`.
6. `c902c38` — **Hangar V3 M00–M05+M11:** Trích xuất keyframe 4 video nguồn, 6 bảng `REF_01..06`, nghiên cứu 10 nhóm công trình & 12 bộ PBR công nghiệp (`50` PNG).
7. `a5c4930` — **World Rebuild V2 M42–M50:** `Environment_Asset_Library_V2.blend` (`11` asset `LOD0`/`LOD1`/`COL`), nâng cấp Roblox Native V2, tấm Blender-vs-Roblox, 3 video MP4 V2 & 6 báo cáo V2.
8. `a93d2bc` — **World Rebuild V2 M32–M41:** `NewYork_Rebuild_V2.blend` (One WTC 8 mặt tam giác, cầu Brooklyn Gothic, 34 block nhà nhiều tầng).
9. `ddb5a28` — **World Rebuild V2 M21–M31:** `HaLong_Rebuild_V2.blend` (32 đảo karst điêu khắc hữu cơ có chân khoét sóng, Hòn Trống Mái, Cửa Vạn).
10. `a9ac5e3` — **World Rebuild V2 M00–M20:** `Shanghai_Rebuild_V2.blend` + 38 PBR texture V2 + 4 công trình Lục Gia Chủy + Bến Thượng Hải.
11. `67cdfc6` — **World050 Phase 8:** Ảnh showcase, 10 render prototype, 3 video demo & bàn giao Alpha 0.6.0.
12. `64442bb` — **World050 Phase 5–7:** `HangarFacility`, `WorldMapUI`, `WorldOptimizer`, `WorldBridge`, `WorldLabUI`, `WorldPrototypes` & ma trận 2.160 tổ hợp (`world_matrix050.luau`).
13. `b373565` — **World050 Phase 3–4:** `BuildingDamage`, `DebrisPool`, `DestructionController`, `DestructionLOD`, `FractureLibrary`, `StructuralState`, `OceanController`, `WeatherController`, `LightingZones`, `CitySimulation`, `EnvAudio`.
14. `63f5c73` — **World050 Phase 2:** Nâng cấp 3 bản đồ Luau + Thư viện kiến trúc 150 module Blender (`E01..E10`).
15. `4ee7339` — **World050 M5:** `World050_ModularKit.blend`, kiểm chứng GLB/FBX round-trip & `walkthrough_shanghai.mp4`.
16. `dc569ec` — **World050 M4:** Hoàn thiện Lower Manhattan & bài thử hình học 90°/lùi tường/vung tay.
17. `96f4641` — **World050 M3:** Hoàn thiện Vịnh Hạ Long, Hòn Trống Mái & vệt sóng Leviathan.
18. `fa65e91` — **World050 M2:** Hoàn thiện Thượng Hải Dock 07 & đối chiếu ảnh AFTER.
19. `7b9e4d0` — **World050 M1:** 3 bản đồ chơi được (`WorldShanghai`, `WorldNewYork`, `WorldHaLong`), `WorldSwitch`, `WorldKit`, `WorldMeta`, nối tối thiểu vào `Port.luau` và `Play.client.luau`.
20. `6f6a643` — **World050 M0:** Ảnh gốc BEFORE Dock 07 khóa 3 góc máy & checkpoint khởi đầu.

### 1.3 Hai tệp dùng chung duy nhất có diff so với nền `225e0fd`
Chỉ có **2** tệp cũ bị chạm từ mốc M1 (`7b9e4d0`), toàn bộ hệ thống sau đó đều là module độc lập:
1. `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD050\src\client\Play.client.luau`: Chỉ thêm đúng **16 dòng** (phím tắt QA `F1`/`F2`/`F3` chuyển Thượng Hải/New York/Hạ Long và `F4` đổi ánh sáng Thượng Hải khi `W.controller` tồn tại).
2. `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD050\src\client\Port.luau`: Rút gọn thành lớp vỏ chuyển tiếp sang `WorldSwitch.luau` để giữ 100% tương thích ngược với chữ ký hàm cũ của `Port.build()` / `Port.sync()`.

### 1.4 Toàn bộ File Hiện Có Trên Đĩa Nhưng CHƯA Được Git Quản Lý (Audit `git status`)
Có đúng **2 tệp tracked bị sửa tự động** (cố ý không commit theo quy tắc dự án) và **201 tệp untracked** còn nằm sẵn trên đĩa:

**A. 2 tệp auto-generated cố ý KHÔNG commit (sinh lại khi chạy `tools/build.py`):**
- `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD050\build\TitanSync.rbxlx` (`1,951.2 KB`)
- `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD050\reports\tests.txt`

**B. 201 tệp untracked được giữ lại trên đĩa (cố ý không nhồi vào Git để tránh phình repo):**
| Nhóm | Số lượng | Đường dẫn tuyệt đối | Ghi chú cho Claude |
|---|---:|---|---|
| Keyframe rời Hangar V3 (4 video nguồn) | 169 | `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD050\art\hangar_v3\references\video_{A,B,C,D}\f_*.png` | Đã ghép thành `contact_sheet_{A,B,C,D}.png` và `REF_01..06_*.png` (đã commit). Có thể xóa hoặc tái sinh bằng `tools/v3_extract_video_refs.py`. |
| Keyframe rời 3 video Gameplay | 18 | `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD050\references\world050\gameplay_frames\*.png` | Đã ghép thành `GameplayScale_ContactSheet.png` (đã commit). Có thể tái sinh bằng `tools/v4_extract_gameplay_refs.py`. |
| Các file Place QA `.rbxlx` đời M1–V2 | 11 | `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD050\build\` (`QA_Destruction.rbxlx`, `QA_HaLong.rbxlx`, `QA_HaLong_V2.rbxlx`, `QA_Hangar.rbxlx`, `QA_NewYork.rbxlx`, `QA_NewYork_V2.rbxlx`, `QA_Shanghai.rbxlx`, `QA_Shanghai_V2.rbxlx`, `TitanSync_World050_QA.rbxlx`, `TitanSync_WorldLab050.rbxlx`, `TitanSync_WorldLab_V2.rbxlx`) | Đều mở trực tiếp được trong Roblox Studio. Riêng `QA_Hangar_V3.rbxlx` và `QA_Shanghai_LivingDestruction.rbxlx` **ĐÃ ĐƯỢC COMMIT** trong Git. |
| File CSV xuất geometry Hangar V3 | 1 | `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD050\reports\hangar_v3_hero_roblox.csv` | Dữ liệu trung gian dùng render `HeroShot01_RobloxFallback.png`. |
| File backup tự động của Blender | 1 | `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD050\art\world_rebuild_v2\blender\HaLong_Rebuild_V2.blend1` | Bản sao lưu tự động của Blender, an toàn để bỏ qua hoặc xóa. |
| Cache biên dịch Python | 1 | `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD050\tools\__pycache__\` | Tự sinh khi chạy Python. |

---

## 2. Toàn bộ File Blender `.blend` Gốc Có Thể Chỉnh Sửa (17 Tệp)

Tất cả đều là file gốc chỉnh sửa được bằng **Blender 5.3.1**, giữ nguyên phân cấp Collection, vật liệu PBR node-based, UV và ánh sáng.

### 2.1 Nhóm Mới Nhất — Living High-Density Cities & Destruction (Ưu tiên cao nhất)
| File `.blend` (Đường dẫn tuyệt đối) | Dung lượng | Nội dung chính |
|---|---:|---|
| `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD050\art\world050_cities\blender\Shanghai_DenseCity.blend` | 2.37 MB | Thượng Hải mật độ cao (`718` công trình biểu kiến 3 lớp + 4 công trình Lục Gia Chủy + cầu vượt 2 tầng + `108` xe giờ cao điểm + 5 trạng thái phá hủy `STATE 0..4` lộ khung thép H-beam/sàn bê tông + TS01 `H=27u` read-only). |
| `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD050\art\world050_cities\blender\NewYork_DenseCity.blend` | 1.39 MB | Lower Manhattan mật độ cao (`593` công trình gạch cầu thang thoát hiểm sắt/tháp nước gỗ xen tháp kính + One WTC + cầu Brooklyn + lối Subway + `58` xe NYC + hơi nước mặt đường `Layer Weight` mềm mịn). |
| `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD050\art\world050_cities\blender\HaLong_DenseBay.blend` | 1.53 MB | Vịnh Hạ Long (`111` đảo đá vôi karst điêu khắc + Hòn Trống Mái + sạt lở đá + đô thị Bãi Cháy `192` công trình + Cảng tàu khách + làng chài nổi Cửa Vạn `22` nhà + `56` tàu thuyền + sóng & bọt nước mềm quanh TS01). |

### 2.2 Nhóm Industrial Hangar & Maintenance V3.0 (SHATTERDOCK 07)
| File `.blend` (Đường dẫn tuyệt đối) | Dung lượng | Nội dung chính |
|---|---:|---|
| `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD050\art\hangar_v3\blender\Shatterdock07_V3.blend` | 2.22 MB | Nhà chứa 12 khu chức năng A–L: TS01 `H=27u` đã căn chuẩn theo `evaluated_depsgraph_get()`, 6 tầng catwalk lưới + lan can vàng, 4 tay hàn 6-DOF KUKA, 240 tia lửa rơi + 44 tia nảy sàn, 2 cầu trục dầm đôi, 16 kỹ sư PPE `1.08u`, phòng điều khiển kính nghiêng, cổng thép `32w×34h`. |
| `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD050\art\hangar_v3\blender\HangarV3_ModularKit.blend` | 4.80 MB | 6 bộ asset mô-đun có đủ `LOD0` / `LOD1` (`-55%..-58%`) / `COL` (`12 tris`) tách sạch từng Collection. |

### 2.3 Nhóm World Rebuild V2 (Công trình Biểu tượng & Đảo Karst Chất lượng Cao)
| File `.blend` (Đường dẫn tuyệt đối) | Dung lượng | Nội dung chính |
|---|---:|---|
| `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD050\art\world_rebuild_v2\blender\Shanghai_Rebuild_V2.blend` | 0.99 MB | Shanghai Tower xoắn 120° vỏ kép, Oriental Pearl 3 cầu, SWFC vát hình thang, Jin Mao 11 tầng, Bến Thượng Hải + mái vòm HSBC, 2 cần cẩu giàn, tàu hàng, bến bê tông ướt. |
| `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD050\art\world_rebuild_v2\blender\NewYork_Rebuild_V2.blend` | 0.62 MB | One WTC 8 mặt tam giác vát, cầu Brooklyn vòm nhọn Gothic + cáp parabol, 34 tòa Lower Manhattan 5 phong cách. |
| `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD050\art\world_rebuild_v2\blender\HaLong_Rebuild_V2.blend` | 5.31 MB | 32 đảo karst điêu khắc có chân khoét sóng + đỉnh vòm phủ rừng rậm, Hòn Trống Mái, làng chài nổi, 5 thuyền buồm gỗ, vây & sóng Leviathan. |
| `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD050\art\world_rebuild_v2\blender\Environment_Asset_Library_V2.blend` | 5.57 MB | Thư viện 11 asset hero chuẩn hóa (tất cả `≤ 6,684 tris`, đủ `LOD0`/`LOD1`/`COL`). |

### 2.4 Nhóm World050 V1 & Nền Dock 07 (Lưu trữ đối chiếu lịch sử)
- `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD050\art\world050\World050_ModularKit.blend` (`0.18 MB`)
- `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD050\art\world050\Shanghai_Architecture.blend` (`0.10 MB`)
- `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD050\art\world050\NewYork_Architecture.blend` (`0.09 MB`)
- `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD050\art\world050\HaLong_Environment.blend` (`0.11 MB`)
- `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD050\art\world050\Hangar_Industrial.blend` (`0.09 MB`)
- `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD050\art\Dock07.blend` (`0.16 MB`), `Dock07_QA040.blend` (`0.25 MB`), `Stride040.blend` (`0.28 MB`)

### 2.5 Quy tắc Phần cứng Bắt buộc cho Blender 5.3 trên máy hiện tại (Intel i5-12450H / Intel UHD)
> [!CAUTION]
> **Rất quan trọng để Claude tránh crash driver:**
> 1. **KHÔNG dùng EEVEE Vulkan hoặc GPU Compositor** trên Intel UHD Graphics — sẽ gặp lỗi `VK_ERROR_DEVICE_LOST` (`igvk64.dll`) hoặc treo compositor.
> 2. **Luôn render bằng Cycles CPU (`--threads 6`)** kèm cấu hình chuẩn đã kiểm chứng:
>    - `sc.render.engine = "CYCLES"`, `sc.cycles.device = "CPU"`
>    - `sc.render.compositor_device = "CPU"`
>    - `sc.cycles.use_light_tree = False` và `mat.cycles.emission_sampling = "NONE"` (tránh nghẽn Light Tree trên hàng nghìn ô cửa sổ phát sáng)
>    - `sc.cycles.max_bounces = 2`, `use_denoising = True`, `sc.view_settings.view_transform = "AgX"`
> 3. **Xuất video MP4 trong Blender 5.3:** Phải đặt `sc.render.image_settings.media_type = "VIDEO"` **TRƯỚC** `sc.render.image_settings.file_format = "FFMPEG"`.
> 4. **Quy ước trục Roblox → Blender:** `P = Matrix(((1,0,0,0),(0,0,-1,0),(0,1,0,0),(0,0,0,1)))`; khi đặt camera từ CSV Roblox sang Blender, luôn dùng `(t_bl - p_bl).to_track_quat("-Z", "Y").to_euler()`.
> 5. **Đo tỷ lệ Mech TS01:** Luôn đọc ở chế độ chỉ đọc từ `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_MECH050\art\blender\exports\TS01_Hero_Base.glb` (hoặc file TS01 gốc), lọc bỏ mesh `Icosphere` thừa và chuẩn hóa theo `evaluated_depsgraph_get()` về chiều cao chuẩn **`H = 27.0 studs`** (`1 Blender unit = 1 Roblox stud`).

---

## 3. Mesh Export (GLB/FBX), Thư viện PBR Texture, UV, LOD & Script Dựng Model

### 3.1 Thư viện Texture PBR `512×512` (Tổng 115 tệp PNG — đủ Albedo / Normal / Roughness / Metalness / Emission)
| Bộ PBR | Số tệp | Đường dẫn tuyệt đối | Script tái sinh |
|---|---:|---|---|
| **Living Cities PBR (6 nhóm đô thị)** | 27 PNG | `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD050\art\world050_cities\textures\` | `tools/v4_build_city_pbr.py` |
| **Industrial Hangar V3 PBR (12 vật liệu m01–m12)** | 50 PNG | `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD050\art\hangar_v3\textures\` | `tools/v3_build_hangar_pbr.py` |
| **World Rebuild V2 PBR (10 nhóm cảnh quan)** | 38 PNG | `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD050\art\world_rebuild_v2\textures\` | `tools/v2_build_pbr_textures.py` |

### 3.2 Thư mục Mesh Export (`GLB` / `FBX`) & Kiểm định Tam giác Chuẩn Roblox (`≤ 10,000 tris`)
1. **Living Cities & 5-State Destruction** — `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD050\art\world050_cities\exports\`:
   - Thượng Hải (`shanghai\ShanghaiTower_State{0..4}_LOD0.{glb,fbx}` + `LOD1.glb`):
     - `State0`: `1,784` tris (`LOD1`: `688`) | `State1`: `1,916` (`742`) | `State2`: `2,312` (`878`) | `State3`: `2,052` (`816`) | `State4`: `2,796` (`1,258`) — **100% ĐẠT ≤ 10k Roblox**.
   - New York (`newyork\NYC_Brick_State{0,2,4}_LOD0.{glb,fbx}`): `540` / `936` / `660` tris — **100% ĐẠT**.
   - Vịnh Hạ Long (`halong\HaLong_HeroKarst_LOD0.glb`): `320` tris — **ĐẠT**.
   - Tệp thống kê JSON: `shanghai_dense_stats.json`, `newyork_dense_stats.json`, `halong_dense_stats.json`.
2. **Industrial Hangar V3 Modular Kit** — `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD050\art\hangar_v3\exports\`:
   - 6 bộ đầy đủ `LOD0.{glb,fbx}` + `LOD1.glb` + `COL.glb` (`12 tris`): `WeldingArm_6DOF_V3`, `DoubleGirderCrane_V3`, `HBeamPortal_V3`, `PipeNetwork_Umbilicals_V3`, `CatwalkModule_V3`, `TechCrew_PPE_V3` (xem lưu ý tách mesh `<10k` cho `CatwalkModule_V3` và `TechCrew_PPE_V3` ở Mục 9).
3. **World Rebuild V2 Hero Landmarks** — `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD050\art\world_rebuild_v2\exports\`:
   - 11 asset hero (`ShanghaiTower_V2`, `OrientalPearl_V2`, `SWFC_V2`, `JinMao_V2`, `OneWTC_V2`, `BrooklynBridge_V2`, `Manhattan_ArtDecoSetback_V2`, `Manhattan_BrownstoneBlock_V2`, `HaLong_HonTrongMai_V2`, `HaLong_GateArch_V2`, `HaLong_OverhangCliff_V2`) — mỗi bộ có `LOD0.{glb,fbx}`, `LOD1.fbx`, `COL.fbx` (tất cả `≤ 6,684 tris`).
4. **World050 V1 Modular Architecture** — `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD050\art\world050\export\`:
   - 10 bộ `E01_GlassTowers.glb` .. `E10_CoastalPort.glb`, `Mod_Dock07_HangarFrame.{glb,fbx}`, `World050_{Shanghai,Manhattan,HaLong,Industrial}_*.glb` + `architecture_library_manifest.json`.

**Quy ước UV:** Tất cả mesh đô thị và Hangar dùng Tri-planar Box UV theo tỷ lệ thế giới (`0.04–0.35` đơn vị UV/stud), không tách mặt cửa sổ thành Part riêng; texture kính dùng 1 atlas cửa sổ + map `emit` ngẫu nhiên để giảm draw call tối đa.

### 3.3 Toàn bộ Script Tạo Model, Render & Xuất Place (`C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD050\tools\`)
| Nhóm | Tệp Script | Chức năng |
|---|---|---|
| **Living Cities (V4)** | `v4_extract_gameplay_refs.py`, `v4_build_city_pbr.py`, `v4_build_shanghai_dense.py`, `v4_build_newyork_dense.py`, `v4_build_halong_dense.py`, `v4_polish_and_video.py`, `export_world050_living_qa.luau` | Toàn bộ quy trình tạo PBR, 3 thành phố mật độ cao, 5 trạng thái phá hủy, polish hơi nước/bọt sóng, video flythrough & xuất `QA_Shanghai_LivingDestruction.rbxlx`. |
| **Hangar V3** | `v3_extract_video_refs.py`, `v3_build_hangar_pbr.py`, `v3_build_shatterdock07.py`, `v3_fast_render_all.py`, `v3_modular_kit_and_video.py`, `export_hangar_v3_qa.luau` | Trích frame 4 video, 12 PBR công nghiệp, Shatterdock 07, 10 cảnh, Modular Kit, `WeldingCycle_V3.mp4` & xuất `QA_Hangar_V3.rbxlx`. |
| **World Rebuild V2** | `v2_build_pbr_textures.py`, `v2_build_shanghai.py`, `v2_build_halong.py`, `v2_build_newyork.py`, `v2_build_asset_library.py`, `v2_render_videos_and_plates.py`, `export_world_v2_qa.luau` | Toàn bộ quy trình World Rebuild V2 & 4 place QA V2. |
| **World050 V1** | `build_world050_blender.py`, `build_world050_arch_library.py`, `export_world050_qa.luau`, `render_csv_scene.py`, `render_world050_showcase.py` | Kit V1, xuất QA V1 & render CSV fallback. |

---

## 4. Hình ảnh & Video Tham chiếu Thực tế đã Sử dụng

### 4.1 7 Video Nguồn cục bộ trên máy (`C:\Users\QUANG DUY\Downloads\`)
- **3 Video Gameplay & Quy mô Robot (World050 & Living Cities):**
  - `C:\Users\QUANG DUY\Downloads\1798440432199_184451750253870373_3393570033027352498.mp4` (Robot di chuyển dưới nước mưa đêm + đèn pha)
  - `C:\Users\QUANG DUY\Downloads\1798440432239_184451750253870373_3393570033027352498.mp4` (Robot đi bộ trên phố hoàng hôn)
  - `C:\Users\QUANG DUY\Downloads\1798439988581_184451750253870373_3393570033027352498.mp4` (Hangar & xuất kích)
- **4 Video Nhà máy, Bảo dưỡng & Triển khai (Hangar V3):**
  - Video A: `C:\Users\QUANG DUY\Downloads\1798494112361_184451750253870373_3393570033027352498.mp4`
  - Video B: `C:\Users\QUANG DUY\Downloads\1798494112412_184451750253870373_3393570033027352498.mp4`
  - Video C: `C:\Users\QUANG DUY\Downloads\1798494112459_184451750253870373_3393570033027352498.mp4`
  - Video D: `C:\Users\QUANG DUY\Downloads\1798493341639_184451750253870373_3393570033027352498.mp4`

### 4.2 Bảng tổng hợp, Contact Sheet & Link Nghiên cứu Ảnh Thật
- **Living Cities & Destruction:**
  - `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD050\references\world050\GameplayScale_ContactSheet.png` (+ `gameplay_refs_meta.json`)
  - `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD050\references\world050\shanghai\REFERENCES.md`
  - `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD050\references\world050\newyork\REFERENCES.md`
  - `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD050\references\world050\halong\REFERENCES.md`
  - `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD050\references\world050\destruction\REFERENCES.md`
  - `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD050\references\world050\traffic\REFERENCES.md`
- **Hangar V3 (6 bảng ảnh + 4 contact sheet + 10 nhóm ngoài đời):**
  - `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD050\art\hangar_v3\references\REF_01_Hangar.png` .. `REF_06_Deployment.png`
  - `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD050\art\hangar_v3\references\video_{A,B,C,D}\contact_sheet_{A,B,C,D}.png`
  - `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD050\reports\HANGAR_V3_REFERENCES.md`
- **World Rebuild V2 & World050 V1:**
  - `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD050\art\world_rebuild_v2\references\REF_{Shanghai,NewYork,HaLong}.md`
  - `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD050\reports\WORLD050_REFERENCES.md`

---

## 5. Ảnh Render Trước/Sau, Đối chiếu & Toàn bộ Video MP4

### 5.1 Living High-Density Cities & Destruction (Mới nhất)
- **22 ảnh Cycles (`SH_01..10`, `NY_01..06`, `HL_01..06`):** `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD050\reports\world050\screenshots\`
  - Điểm nhấn: `SH_02_StreetLevel.png`, `SH_05_RushHourTraffic.png`, `SH_07_Destruction_5States.png`, `SH_08_ActiveDestruction.png`, `NY_02_UrbanCanyonStreet.png` (đã polish hơi nước mềm), `NY_05_TrafficAndSteam.png` (đã polish), `HL_02_WaterLevelMech.png` (đã polish bọt sóng mềm).
- **Tấm so sánh & Showcase:**
  - `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD050\reports\world050\comparison\Shanghai_Living_Blender_vs_Roblox.png`
  - `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD050\reports\world050\comparison\ThreeCities_LivingDestruction_2x2.png`
- **Video Flythrough (`48 frames @ 24fps`, `823.6 KB`):**
  - `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD050\reports\world050\videos\Shanghai_LivingDestruction.mp4`

### 5.2 Industrial Hangar V3 (SHATTERDOCK 07)
- **Tiến trình Hero Shot 01 (Blockout → Material → Blender Final → Roblox Fallback → 2×2 Showcase → Blender vs Roblox):**
  - `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD050\art\hangar_v3\hero_shot01\` (`HeroShot01_2x2_Showcase.png`, `HeroShot01_Blender_vs_Roblox.png`, `HeroShot01_BlenderFinal.png`, `HeroShot01_Blockout.png`, `HeroShot01_Material.png`, `HeroShot01_RobloxFallback.png`)
- **Kiểm định 12 PBR dưới 3 ánh sáng:** `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD050\art\hangar_v3\materials\MaterialLibrary_V3_3Lights.png`
- **10 Cảnh Bắt buộc (`SCENE_01..10`):** `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD050\art\hangar_v3\scenes\`
- **Video Chu kỳ Hàn (`48 frames @ 24fps`):** `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD050\art\hangar_v3\videos\WeldingCycle_V3.mp4`

### 5.3 World Rebuild V2 & World050 V1 (Trước / Sau)
- **Before / After & Blender vs Roblox V2:** `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD050\art\world_rebuild_v2\before_after\` (`Shanghai_Before_After.png`, `Shanghai_Blender_Roblox.png`, `NewYork_Before_After.png`, `NewYork_Blender_Roblox.png`, `HaLong_Before_After.png`, `HaLong_Blender_Roblox.png`)
- **18 ảnh Cycles V2:** `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD050\art\world_rebuild_v2\blender\*.png`
- **3 Video V2:** `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD050\art\world_rebuild_v2\videos\{Shanghai,NewYork,HaLong}_Gameplay_V2.mp4`
- **Ảnh Trước/Sau Dock 07 V1:** `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD050\art\world050\before\` và `art\world050\after\` (+ 4 video `demo_destruction.mp4`, `demo_weather_time.mp4`, `walkthrough_shanghai.mp4`, `world050_showcase.mp4`).

---

## 6. Trạng thái Kiểm thử Roblox Thực tế & Danh sách Place QA `.rbxlx`

> [!WARNING]
> **Xác nhận trung thực 100%:** Gemini **CHƯA** chạy Play Mode trực tiếp trong Roblox Studio, **CHƯA** chụp ảnh gameplay trực tiếp từ viewport Roblox Studio, và **CHƯA** đo FPS/MicroProfiler thực tế trên engine Roblox (do hai tiến trình `RobloxStudioBeta` thuộc phiên làm việc khác của dự án và không upload asset lên Roblox Cloud). Toàn bộ ảnh có nhãn `[ROBLOX NATIVE FALLBACK]` hiện nay là ảnh render lại chính xác hình học `Part` xuất từ `.rbxlx` sang CSV để đối chiếu trung thực tỷ lệ và chất lượng trước khi upload MeshPart/SurfaceAppearance.

### Danh sách Place QA sẵn sàng mở trong Roblox Studio (`C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD050\build\`)
| Tệp `.rbxlx` | Trạng thái Git | Nội dung & Mục đích |
|---|---|---|
| `QA_Shanghai_LivingDestruction.rbxlx` (`359.8 KB`) | **Đã Commit (`36fd1a9`)** | **Place QA chính Living Destruction:** `515` visibleParts, `6` lights, `108` xe pooled, `3` tòa sụp, nhúng đủ 8 module mới trong `StarterPlayerScripts/WorldLiving050`. |
| `QA_Hangar_V3.rbxlx` (`326.0 KB`) | **Đã Commit (`c58c30f`)** | **Place QA chính Hangar V3:** `258` Parts, nhúng đủ 10 module Hangar V3 khớp hợp đồng `MAINTENANCE_CONTRACT050` & `DEPLOYMENT_CONTRACT050`. |
| `QA_Shanghai_V2.rbxlx` / `QA_NewYork_V2.rbxlx` / `QA_HaLong_V2.rbxlx` / `TitanSync_WorldLab_V2.rbxlx` | Untracked trên đĩa | 4 Place QA của đợt World Rebuild V2 (có `Atmosphere`, `Bloom`, `ColorCorrection`, `SunRays`, tái sinh qua `tools/export_world_v2_qa.luau`). |
| `QA_Shanghai.rbxlx` / `QA_NewYork.rbxlx` / `QA_HaLong.rbxlx` / `QA_Destruction.rbxlx` / `QA_Hangar.rbxlx` / `TitanSync_World050_QA.rbxlx` / `TitanSync_WorldLab050.rbxlx` | Untracked trên đĩa | Các Place QA đời World050 V1 (tái sinh qua `tools/export_world050_qa.luau`). |
| `TitanSync.rbxlx` (`1,951.2 KB`) | Modified (không commit) | Place tổng hợp sinh tự động bởi `tools/build.py` (`69` script nhúng). |

---

## 7. Kiến trúc Hệ thống Luau: Thế giới, Hangar V3, Giao thông, Phá hủy & Hiệu ứng

Tất cả 41 module dưới đây nằm trong `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD050\src\client\` và hoàn toàn độc lập với mã server/combat của Claude & Codex:

### 7.1 Nhóm Living Cities, Giao thông & Phá hủy Quy mô lớn (8 Module Mới Nhất — `36fd1a9`)
1. `DestructionConfig.luau` — 5 trạng thái (`0=INTACT`, `1=DAMAGED`, `2=HEAVY_DAMAGE`, `3=PARTIAL_COLLAPSE`, `4=COLLAPSED`), 6 Hit Zones (`LowerFacade`, `MidFloor`, `UpperFloor`, `CornerColumn`, `RoofStructure`, `WindowPanel`), 4 hồ sơ vật liệu (`GlassCurtain`, `ReinforcedConcrete`, `NYCBrick`, `LimestoneKarst` — không bắt cháy), 3 mức chất lượng (`Lite` / `Balanced` / `Cinema`) và ngưỡng Dynamic Quality Scaling (`28ms` / `33ms` / `20ms`).
2. `TrafficGraph.luau` — Đồ thị làn đường cho cả 3 thành phố (6 làn + cầu vượt Thượng Hải, lưới đại lộ Manhattan, luồng tàu Vịnh Hạ Long), đèn tín hiệu, khóa làn khi sụp đổ (`blockEdge`) và tìm tuyến vòng (`rerouteFrom`).
3. `VehiclePool.luau` — Bể tái sử dụng cố định (`108` xe Cinema / `60` Balanced / `24` Lite, `0` `Instance.new` sau `init`), hỗ trợ hư hại (`Intact` → `Crumpled` → `Fire` → `Wreck`) và LOD cập nhật theo khoảng cách camera.
4. `TrafficController.luau` — Điều phối di chuyển theo waypoint, giữ khoảng cách, dừng đèn đỏ, chuyển sang chế độ sơ tán/xe cứu hộ khi Kaiju xuất hiện (`setAlertState("Evacuation")`), tự chuyển hướng tránh đường sập và tự gỡ kẹt.
5. `FireSmokeController.luau` — Bể cố định ngọn lửa, tia lửa điện và cột khói bay lên theo gió (`Cinema: 12 fires / 24 smoke`, `Lite: 3 fires / 6 smoke`), tôn trọng `canBurn = false` của đá vôi Hạ Long.
6. `EnvironmentalFX.luau` — Phản ứng bước chân robot (bụi mặt đường, rung cột đèn trong bán kính `22u`, nghiền xe, nứt mặt đường), cột hơi nước mặt đường NYC, và sự cố chập điện khu phố (`triggerBlackout`).
7. `WaterDisplacement.luau` — Vòng sóng lan đồng tâm, vệt nước di chuyển và cột nước bắn theo độ sâu nước thực (không bắn nước trên nền khô), tối ưu pooling cho Hạ Long & ven sông Thượng Hải.
8. `WorldDestructionSystem.luau` — Bộ điều phối trung tâm: quản lý tòa nhà có thanh HP & 5 state, chống trùng va chạm rơi (`fallDebounce`), xóa sạch ghost collider khi đổi state (`ghostColliders = 0`), hỗ trợ đồng bộ 2 client & Late-Join Snapshot (`exportSnapshot()` / `applySnapshot()` — chỉ gửi bảng trạng thái gọn, **không** gửi CFrame từng mảnh vỡ qua mạng), và reset sạch 30× tái đấu (`reset()` / `destroy()`).

### 7.2 Nhóm Industrial Hangar & Maintenance V3 (10 Module — `c58c30f`)
`IndustrialLighting.luau`, `WeldingFX.luau`, `IndustrialArm.luau`, `RepairCrane.luau`, `ServicePlatform.luau`, `PowerConnector.luau`, `HangarDoor.luau`, `MaintenanceWorkers.luau`, `HangarEnvironment.luau` (triển khai đủ 7 hàm + 16 sự kiện khớp `MAINTENANCE_CONTRACT050.md`), và `MaintenanceBridge.luau` (đủ 6 clip mô phỏng + `DeploymentEnvironment` khớp `DEPLOYMENT_CONTRACT050.md`).

### 7.3 Nhóm World050 Base & WorldLab (23 Module — `7b9e4d0` → `a5c4930`)
- Bản đồ & Chuyển cảnh: `WorldMeta.luau`, `WorldKit.luau`, `WorldShanghai.luau`, `WorldNewYork.luau`, `WorldHaLong.luau`, `WorldSwitch.luau`, `WorldBridge.luau`, `WorldMapUI.luau`, `WorldLabUI.luau`, `WorldOptimizer.luau`, `WorldPrototypes.luau`, `HangarFacility.luau`.
- Môi trường & Phá hủy nền V1: `BuildingDamage.luau`, `DebrisPool.luau`, `DestructionController.luau`, `DestructionLOD.luau`, `FractureLibrary.luau`, `StructuralState.luau`, `OceanController.luau`, `WeatherController.luau`, `LightingZones.luau`, `CitySimulation.luau`, `EnvAudio.luau`.

### 7.4 Các Hợp đồng Tích hợp Cần Đọc Trước Khi Nối với Mech/Combat của Claude
- **Phá hủy & Giao thông ↔ Mech/Kaiju:** `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD050\reports\WORLD_MECH_CONTRACT050.md`
- **Tọa độ Spawn, Cửa Hangar, Mặt nước & Luồng Leviathan:** `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD050\reports\WORLD050_CLAUDE_MARKERS.md`
- **Hợp đồng Hangar Bảo dưỡng & Triển khai (của Claude trong TITAN_MECH050):**
  - `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_MECH050\reports\MAINTENANCE_CONTRACT050.md`
  - `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_MECH050\reports\DEPLOYMENT_CONTRACT050.md`

---

## 8. Kết quả Benchmark & Kiểm thử Đã Xác Minh

| Bộ Kiểm thử | Môi trường | Kết quả | Chi tiết đo được | Tệp bằng chứng |
|---|---|---|---|---|
| `tools/build.py` (toàn bộ dự án: Combat, Boss, Dual/Solo, Reactor, HUD, AnimFX, `perf_leak`) | `[SIMULATION / CLI]` | **PASS (`0` lỗi)** | `Compiled 21 KLOC → 681 KB`, `69` nguồn nhúng, `edit view 1144 parts`, `perf_leak`: 10 vòng Lite/Cinema, **`0 runtime Instance.new`**, `parts=1142/1219`, `conn=121` | `reports/tests.txt` (auto-gen) |
| `luau.exe tests/world050.luau` | `[SIMULATION / CLI]` | **PASS** | 3 bản đồ, 27 marker, kiểm tra hình học NYC 90°/lùi tường/vung tay, LOS 3 tín hiệu Thượng Hải, LOS lộ sóng Hạ Long | `tests/world050.luau` |
| `lune run tests/hangar_v3` | `[SIMULATION / CLI]` | **11/11 PASS** | 30× Repair/Startup/Gate/Skip, đổi 4 Mech, Dual Drop + Disconnect, `Cinema/Balanced/Lite`, `runtimeAlloc=0`, `leaked=0` | `tests/hangar_v3.luau` |
| `lune run tests/world050_destruction_stress` | `[SIMULATION / CLI]` | **10/10 PASS** | Phủ đủ **15 kịch bản Giai đoạn 13**: đi bộ/chạy giao lộ (`42` cột đèn rung, `9` xe bẹp), Dual + Knockback, quét đuôi (`33` xe bẹp / `3` cháy), `12` tòa sập / `24` hư hại / **`0` ghostColliders**, `19` lần chuyển hướng giao thông, Blackout, chống trùng rơi, 2-client & Late-Join khớp `100%`, Hạ Long karst `fires=0` / `waves=4`, 30× tái đấu, Dynamic Scale `34ms → Lite`, **`runtimeAllocDelta=0`**, **`leaked=0`** | `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD050\reports\world050\performance\destruction_stress_results.json` |
| `lune run tests/world_matrix050` | `[SIMULATION / CLI]` | **PASS** | `Matrix 2160`: `1908 PASS / 252 FILTERED_DESIGN / 0 FAIL / runtimeNew=0` | `tests/world_matrix050.luau` |
| Roblox Studio Live Play, MicroProfiler PC 60 FPS / Mobile 30 FPS | `[PENDING ROBLOX STUDIO LIVE]` | **CHƯA CHẠY** | Chờ Claude/Codex mở trực tiếp các `.rbxlx` QA trong Studio và đo thực tế | — |

---

## 9. Danh sách Lỗi Đã Biết, Hạn Chế & Phần Chưa Hoàn Thiện

Claude cần lưu ý rõ 8 hạng mục còn mở sau khi tiếp quản:

1. **Chưa kiểm thử trực tiếp trong Roblox Studio & chưa có ảnh gameplay Studio thật:** Chưa chạy Play Mode thực tế trên `QA_Shanghai_LivingDestruction.rbxlx`, `QA_Hangar_V3.rbxlx`, `QA_Shanghai_V2.rbxlx`, `QA_NewYork_V2.rbxlx`, `QA_HaLong_V2.rbxlx`; chưa đo FrameTime/FPS thực bằng MicroProfiler trên Intel UHD (`Lite`/`Balanced`/`Cinema`).
2. **Khoảng cách hình ảnh giữa Blender Render (`80–88/100`) và Roblox Native Blockout (`58–63/100`):** Các place `.rbxlx` cục bộ hiện chỉ dùng Roblox Native `Part` vì chưa có quyền upload `.glb`/`.fbx` và `115` PBR `SurfaceAppearance` lên Roblox Asset Manager. Khi được phép upload và thay thế bằng `MeshPart` + `SurfaceAppearance`, chất lượng hình ảnh trong Studio sẽ tiệm cận bản Blender.
3. **Cần tách nhỏ 2 mesh trước khi upload Hangar V3 lên Roblox (giới hạn `10,000 tris/MeshPart`):** Trong `art/hangar_v3/exports/`, `CatwalkModule_V3_LOD0` (cả cụm 6 tầng) và `TechCrew_PPE_V3_LOD0` (cả cụm 16 kỹ sư) cần tách thành **1 tầng catwalk đơn (`< 5.5k tris`)** và **1 kỹ sư đơn (`~1.5k tris`)** rồi nhân bản trong Studio. Toàn bộ mesh Living Cities (`540–2,796 tris`) và World Rebuild V2 (`≤ 6,684 tris`) đều đã đạt chuẩn `≤ 10k`.
4. **Cầu Brooklyn V2 chân móng Đông (`NewYork_Rebuild_V2.blend`):** Cần kéo chân trụ cầu phía Đông từ `Z = -1` xuống `Z = -6` để đảm bảo ngập sâu dưới đáy sông East River ở góc camera thấp.
5. **Chưa nối trực tiếp sự kiện sống vào mã Combat/Mech của Claude:** `WorldDestructionSystem.luau` và `HangarEnvironment.luau` hiện đã cung cấp đầy đủ hàm API và được test bằng mock trong `tests/world050_destruction_stress.luau` và `tests/hangar_v3.luau`, nhưng chưa được gọi từ `Rig.luau`, `Battle.luau`, hay `MechMaintenance.luau` (do phân quyền cấm Gemini sửa file của Claude). Claude có thể nối trực tiếp theo `reports/WORLD_MECH_CONTRACT050.md` và `MAINTENANCE_CONTRACT050.md`.
6. **Giới hạn kỹ thuật hệ thống phá hủy ở bản hiện tại:** Hệ thống phá hủy là **Pre-Fractured 5-State Swapping + Pooled Debris** (tối ưu cho Roblox Mobile/iGPU), chưa sử dụng real-time CSG/Voxel slicing và không đồng bộ vật lý mảnh vỡ qua mạng (`NetworkOwnership` hoàn toàn phía client).
7. **Hỗ trợ ngôn ngữ / UI bản đồ mở rộng:** `WorldMapUI.luau` và `WorldLabUI.luau` chủ yếu dùng cho QA cục bộ; khi gộp bản phát hành chính, cần Codex/Claude quyết định giữ hoặc hợp nhất vào `Hud.luau`.
8. **Dọn dẹp nhánh trước khi merge về `master` (việc của Codex/Claude):** Xem xét có cần xóa các tệp untracked tạm (`art/hangar_v3/references/video_*/f_*.png`, `references/world050/gameplay_frames/`, `HaLong_Rebuild_V2.blend1`) và đối chiếu 16 dòng phím tắt `F1–F4` trong `Play.client.luau` cùng `Port.luau` trước khi tích hợp lên nhánh chính.

---

## 10. Hướng dẫn Build Lại Toàn Bộ Từ Đầu (Windows PowerShell 5.1)

> Lưu ý: Windows PowerShell 5.1 **không dùng `&&` hay `||`** — dùng `;` và kiểm tra `$LASTEXITCODE`.

### Bước 1: Thiết lập môi trường & Kiểm tra toàn bộ Regression Suite
```powershell
Set-Location "C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD050"
$env:Path = "$(Resolve-Path ..\kit);$env:Path"

# 1. Build toàn bộ dự án & chạy toàn bộ unit/integration/perf_leak test
..\kit\python.exe -X utf8 tools/build.py

# 2. Chạy đầy đủ 4 bộ test chuyên biệt của World050 / Hangar V3 / Destruction
..\kit\luau.exe tests/world050.luau
lune run tests/hangar_v3
lune run tests/world050_destruction_stress
lune run tests/world_matrix050
```

### Bước 2: Tái sinh Các Place QA `.rbxlx` Độc lập
```powershell
Set-Location "C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD050"
$env:Path = "$(Resolve-Path ..\kit);$env:Path"

# Place QA Living Cities & Destruction (chính)
lune run tools/export_world050_living_qa

# Place QA Industrial Hangar V3 (chính)
lune run tools/export_hangar_v3_qa

# 4 Place QA World Rebuild V2 (tùy chọn)
lune run tools/export_world_v2_qa
```

### Bước 3: Tái sinh PBR Textures, Cảnh Blender, Mesh Export & Render (Tùy chọn khi muốn chỉnh sửa hình học)
```powershell
Set-Location "C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD050"
$BL = "C:\Program Files\Blender Foundation\Blender 5.3\blender.exe"

# --- A. Living Cities & 5-State Destruction (V4) ---
..\kit\python.exe -X utf8 tools/v4_build_city_pbr.py
& $BL --background --threads 6 --factory-startup --python tools/v4_build_shanghai_dense.py
& $BL --background --threads 6 --factory-startup --python tools/v4_build_newyork_dense.py
& $BL --background --threads 6 --factory-startup --python tools/v4_build_halong_dense.py
& $BL --background --threads 6 --factory-startup --python tools/v4_polish_and_video.py

# --- B. Industrial Hangar V3 (SHATTERDOCK 07) ---
..\kit\python.exe -X utf8 tools/v3_build_hangar_pbr.py
& $BL --background --threads 6 --factory-startup --python tools/v3_build_shatterdock07.py
& $BL --background --threads 6 --factory-startup --python tools/v3_modular_kit_and_video.py

# --- C. World Rebuild V2 (3 bản đồ + Asset Library V2) ---
..\kit\python.exe -X utf8 tools/v2_build_pbr_textures.py
& $BL --background --threads 6 --factory-startup --python tools/v2_build_shanghai.py
& $BL --background --threads 6 --factory-startup --python tools/v2_build_halong.py
& $BL --background --threads 6 --factory-startup --python tools/v2_build_newyork.py
& $BL --background --threads 6 --factory-startup --python tools/v2_build_asset_library.py
& $BL --background --threads 6 --factory-startup --python tools/v2_render_videos_and_plates.py
```

---

## 11. Chỉ mục Báo cáo Chi tiết Đã Lưu Trong Repo
Claude có thể đọc thêm từng chuyên đề tại:
- **Living Cities & Destruction:** `reports/WORLD050_PROGRESS.md`, `reports/WORLD050_DESTRUCTION.md`, `reports/WORLD050_PERFORMANCE.md`, `reports/WORLD050_VISUAL_REVIEW.md`, `reports/WORLD050_CODEX_HANDOFF.md`, `reports/WORLD_MECH_CONTRACT050.md`
- **Industrial Hangar V3:** `reports/HANGAR_V3_PROGRESS.md`, `reports/HANGAR_V3_REFERENCES.md`, `reports/HANGAR_V3_QUALITY.md`, `reports/HANGAR_V3_PERFORMANCE.md`, `reports/HANGAR_V3_CODEX_HANDOFF.md`, `reports/HANGAR_V3_NEXT_SESSION.md`
- **World Rebuild V2:** `art/world_rebuild_v2/reports/WORLD_REBUILD_V2_{PROGRESS,QUALITY,PERFORMANCE,IMPORT,CODEX_REVIEW}.md` và `NEXT_SESSION_WORLD_V2.md`
- **World050 V1 & Tọa độ Claude:** `reports/WORLD050_CLAUDE_MARKERS.md`, `reports/WORLD050_REFERENCES.md`, `reports/WORLD050_TEST_MATRIX.md`, `reports/WORLD050_ASSET_AUDIT.md`, `PROGRESS.md`

---
*Ký bàn giao: Gemini (World Building & Environment Lead) — Đã dừng toàn bộ chỉnh sửa trên `TITAN_WORLD050` (`feature/world050`) sau commit bàn giao này để tránh xung đột với Claude.*
