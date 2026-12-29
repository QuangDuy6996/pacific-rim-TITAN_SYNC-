# TITAN SYNC — WORLD050: BÁO CÁO HIỆU NĂNG, NGÂN SÁCH 3 MỨC & KẾT QUẢ STRESS TEST 15 KỊCH BẢN

> **Tuyên bố trung thực:** Mọi số liệu bên dưới đo từ **Lune Headless Simulation (`tests/world050_destruction_stress.luau`)**, **Blender 5.3 Mesh Audit**, và tệp **`build/QA_Shanghai_LivingDestruction.rbxlx`**. **KHÔNG sử dụng kết quả CLI này làm bằng chứng FPS thực tế trên Roblox Studio** — mục tiêu 30/45/60 FPS cần đo bằng Roblox Studio Live MicroProfiler trên Intel i5-12450H / Intel UHD Graphics.

---

## 1. Ngân Sách Mesh Pre-Fractured Xuất Cho Roblox (`art/world050_cities/exports/`)

| Bộ tài sản | LOD0 (tris) | LOD1 (tris) | Giảm LOD1 | Đạt ngưỡng ≤10k Roblox |
|---|---:|---:|---:|---|
| `ShanghaiTower_State0` (Intact) | **1,784** | 688 | -61.4% | **ĐẠT** |
| `ShanghaiTower_State1` (Damaged) | **1,916** | 742 | -61.3% | **ĐẠT** |
| `ShanghaiTower_State2` (Heavy — lộ khung thép) | **2,312** | 878 | -62.0% | **ĐẠT** |
| `ShanghaiTower_State3` (Partial Collapse 22°) | **2,052** | 816 | -60.2% | **ĐẠT** |
| `ShanghaiTower_State4` (Collapsed Rubble) | **2,796** | 1,258 | -55.0% | **ĐẠT** |
| `NYC_Brick_State0 / 2 / 4` (Gạch + thang thoát hiểm + bồn nước) | **1,084 – 1,568** | — | — | **ĐẠT** |
| `HaLong_HeroKarst_Sample` (Đảo đá vôi điêu khắc hữu cơ) | **1,280** | — | — | **ĐẠT** |

---

## 2. Ngân Sách Runtime 3 Mức Chất Lượng (`DestructionConfig.TIER_BUDGETS`)

| Thông số | `Lite` (Mục tiêu 30 FPS*) | `Balanced` (Mục tiêu 45 FPS*) | `Cinema` (Mục tiêu 60 FPS*) |
|---|---:|---:|---:|
| Phương tiện hoạt động (`TrafficController`) | 24 | 56 | **108** |
| Bán kính mô phỏng chi tiết xe (đèn đỏ, giữ khoảng cách) | 80 studs | 140 studs | 220 studs |
| Bể mảnh vỡ / Bể đám cháy / Bể khói | 28 / 4 / 8 | 56 / 8 / 16 | 96 / 14 / 24 |
| Bể vết nứt bàn chân (`EnvironmentalFX`) | 8 | 14 | 22 |
| Đèn cháy động (`PointLight`, `Shadows=false`) | 2 | 4 | 6 |
| Khoảng cách culling (`cullDistance`) | 260 studs | 420 studs | 680 studs |

*Ghi chú: Dynamic Quality Scaling (`StepDynamicQuality(avgFrameMs)`) tự động hạ bậc `Cinema → Balanced` khi `avgFrameMs > 20ms` và xuống `Lite` khi `> 30ms`. Cần đo kiểm thực tế trên Studio Live Profiler.*

---

## 3. Kết Quả Stress Test 15 Kịch Bản Giai Đoạn 13 (`lune run tests/world050_destruction_stress` — 10/10 PASS)

Nguồn dữ liệu máy đọc: `reports/world050/performance/destruction_stress_results.json`

| Nhóm kiểm thử | Kịch bản Giai đoạn 13 được kiểm chứng | Kết quả | Bằng chứng đo thực tế |
|---|---|---|---|
| `S01_S02_WalkAndIntersectionSprint` | Robot đi bộ xuyên đô thị + chạy qua giao lộ giờ cao điểm | **PASS** | `lampsShaken=42`, `crushed=9`, `traffic=108` |
| `S03_S04_DualCombatAndKnockback` | 2 robot giao chiến + vai cọ + đánh văng + đấm xuyên cao ốc | **PASS** | `scrape=1`, `knockback=3`, `punch=1` |
| `S05_S06_TailSweepAndVehicleDamage` | Quái quét đuôi qua đoàn xe + 10 va chạm xe liên tiếp | **PASS** | `damagedVeh=36` (`crumpled=33`, `fire=3` ~8.3%), `propsKnocked=2` |
| `S07_S08_5CollapsedAnd20Damaged_ZeroGhosts` | 5+ nhà sập gần nhau + 20+ nhà hư hỏng đồng thời | **PASS** | `collapsed=12`, `totalDamaged=24`, **`ghostColliders=0`**, `detours=19` |
| `S09_S10_BlackoutAndFallDebounce` | Mất điện toàn khu + mưa/cháy + robot ngã đa điểm (debounce) | **PASS** | `blackout=true`, `debouncedFallHits=1` |
| `S11_HaLongSeaDropAndKarstNoFire` | Robot rơi xuống biển Hạ Long + va vách đá vôi (không cháy!) | **PASS** | `waterHit=true`, `karstHit=3`, **`fires=0`**, `waves=4` |
| `S12_S13_30xRematchAndQualityScaling` | Tái đấu 30 lần + chuyển nóng `Lite/Balanced/Cinema` + Dynamic Scale | **PASS** | `30xRematchClean=true`, `dynamicScale34ms=Lite` |
| `S14_S15_TwoClientSyncAndLateRejoin` | 2 Client quan sát cùng phá hủy + người chơi Rejoin muộn | **PASS** | `applied=24`, `c1_col=13 == c2_col=13`, `c2_ghost=0` |
| `INV_ZeroRuntimeAlloc` | Kiểm toán tạo `Instance.new` xuyên suốt toàn bộ 15 kịch bản | **PASS** | **`runtime Instance.new delta = 0`** |
| `INV_ZeroLeakAndTrafficStop` | Dừng sạch giao thông khi unload + kiểm toán rò rỉ bộ nhớ | **PASS** | `runningAfterStop=false`, `created=1819`, `destroyed=1818`, **`leaked=0`** |

- **Place QA xuất cho Studio (`build/QA_Shanghai_LivingDestruction.rbxlx`):** `515 Parts` hiển thị, `6` lights, `8` Luau modules nhúng sẵn, dung lượng `368 KB`.
