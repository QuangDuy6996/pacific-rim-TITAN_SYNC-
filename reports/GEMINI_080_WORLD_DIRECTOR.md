# GEMINI_080_WORLD_DIRECTOR — Đạo Diễn Thế Giới Thời Gian Thực (`WorldDirector080.luau`)

- **Mã nguồn:** `src/shared/WorldDirector080.luau` (Pure Luau, **`0` lỗi `luau-analyze`**).
- **13 tín hiệu theo dõi thời gian thực:** `matchTime`, `bossPhase (0..4)`, `cityDamageRatio`, `poweredZones/totalPowerZones`, `dangerLevel`, `trafficStatus`, `civilianStatus`, `damagedBuildings`, `roadBridgesIntact/totalRoadBridges`, `weatherState`, `seaState`, `rescueProgress`, `matchEnded` cùng danh sách `activeEvents`.
- **8 cấp trạng thái có chuyển tiếp rõ ràng (`L80_01` PASS):**
  `NORMAL` → `ALERT` → `EVACUATION` → `ACTIVE_COMBAT` → `CRITICAL` → `DISASTER` → `RECOVERY` → `AFTERMATH`.
- **Chống kích hoạt dồn dập & Hạt giống tái lập (Seeded Budgets):**
  - Bộ sinh số ngẫu nhiên tuyến tính theo `seed` bảo đảm 2 thực thể cùng hạt giống cho chuỗi trạng thái và sự kiện giống nhau 100%.
  - Ngân sách đồng thời theo 4 tầng đồ họa: `ULTRA_LITE (1 sự kiện / cost ≤ 2)`, `LITE (2 / cost ≤ 4)`, `BALANCED (3 / cost ≤ 6)`, `CINEMA (4 / cost ≤ 9)` kèm hồi chiêu riêng từng loại sự kiện (`cooldowns`), chặn cứng tình trạng bung tất cả hiệu ứng cùng lúc (`reason = "budget_exceeded"`).
  - Mọi sự kiện đều chạy qua 3 pha rõ ràng: `TELEGRAPH (20%)` → `ACTIVE (60%)` → `RECOVERY (20%)`.
