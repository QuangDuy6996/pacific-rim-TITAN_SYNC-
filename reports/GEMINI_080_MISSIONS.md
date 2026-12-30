# GEMINI_080_MISSIONS — Hệ Thống 20 Nhiệm Vụ Môi Trường Động (`DynamicMissions080.luau`)

- **Mã nguồn:** `src/shared/DynamicMissions080.luau` (Pure Luau, **`0` lỗi `luau-analyze`**).
- **Quy tắc an toàn:** Hoàn toàn độc lập phía môi trường; **KHÔNG sửa logic phần thưởng hay tiền tệ trên server chính**. Chỉ xuất `getRewardProposal()` gắn cờ `proposalOnly = true` để Codex duyệt khi tích hợp.

| ID | Tên tiếng Việt | Tên tiếng Anh | Điều kiện xuất hiện | Thời hạn | Đề xuất CR |
| :--- | :--- | :--- | :--- | :---: | :---: |
| `M01_ProtectConvoy` | Bảo vệ đoàn xe sơ tán | Protect Evacuation Convoy | `EVACUATION` | 65s | `45` |
| `M02_ProtectHospital` | Bảo vệ bệnh viện | Protect Field Hospital | `ACTIVE_COMBAT` | 70s | `55` |
| `M03_ProtectBridge` | Bảo vệ cầu | Defend Arterial Bridge | `ACTIVE_COMBAT` | 60s | `50` |
| `M04_HoldRetreatLane` | Giữ đường rút lui | Hold Evacuation Corridor | `CRITICAL` | 55s | `45` |
| `M05_SaveCruiseShip` | Cứu tàu du lịch | Save Ha Long Cruise Ship | `HALONG_WAVE` | 60s | `60` |
| `M06_ProtectHarbor` | Bảo vệ bến cảng | Protect Harbor Pier | `ACTIVE_COMBAT` | 75s | `50` |
| `M07_ProtectShelter` | Bảo vệ khu trú ẩn | Protect Underground Shelter | `EVACUATION` | 65s | `55` |
| `M08_PreventFloodZone` | Ngăn khu vực bị ngập | Protect Floodgate Pump | `STREET_FLOOD` | 50s | `50` |
| `M09_AssistPowerRestore` | Hỗ trợ khôi phục điện | Protect Substation Restoration | `WIDE_BLACKOUT` | 45s | `55` |
| `M10_ProtectRescueTeam` | Bảo vệ đội cứu hộ | Protect Rescue Squad | `CRITICAL` | 55s | `45` |
| `M11_EscortAmbulance` | Dẫn đường cho xe cứu thương | Clear Path for Ambulance | `EVACUATION` | 45s | `40` |
| `M12_KeepBossFromHomes` | Giữ Boss tránh xa khu dân cư | Keep Boss Out of Residential Zone | `BOSS_PHASE_1` | 60s | `65` |
| `M13_EscortRescueBoat` | Hộ tống tàu cứu hộ | Escort Maritime Rescue Vessel | `HALONG_STORM` | 60s | `55` |
| `M14_ProtectStation` | Bảo vệ nhà ga | Defend Transit Rail Station | `ACTIVE_COMBAT` | 65s | `50` |
| `M15_ProtectCommandPost` | Bảo vệ trung tâm chỉ huy | Defend Mobile Command Post | `CRITICAL` | 60s | `55` |
| `M16_RescueTrappedGroup` | Giải cứu nhóm dân bị mắc kẹt | Clear Rubble for Trapped Group | `BUILDING_HIT` | 50s | `50` |
| `M17_LureFightOutOfCrowd` | Di chuyển trận đấu khỏi khu đông người | Draw Combat Away From Crowd | `EVACUATION` | 40s | `45` |
| `M18_ProtectLandmark` | Bảo vệ công trình quan trọng | Protect City Landmark | `BOSS_PHASE_2` | 70s | `65` |
| `M19_SurviveTyphoon` | Sinh tồn trong bão | Hold the Line Through Typhoon | `TYPHOON` | 55s | `60` |
| `M20_DefendInBlackout` | Phòng thủ trong điều kiện mất điện | Defend District During Blackout | `WIDE_BLACKOUT` | 50s | `65` |

- **Kiểm định tự động (`L80_11` PASS):** 20/20 có đủ VI + EN, tọa độ, bán kính, marker hex, quy tắc thắng/thua; xác nhận vòng đời `M01` `SUCCEEDED` (`+45 CR proposalOnly`) và `M02` `FAILED` khi mất độ bền.
