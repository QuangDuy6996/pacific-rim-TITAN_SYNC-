# BÁO CÁO BẢN ĐỒ NEW YORK 0.9.0 (`GEMINI_NEWYORK090`)

- **Worktree / Module:** `src/client/WorldNewYork.luau`, `src/client/CityMeshPipeline090.luau`, `art/world090/local_preview/NY_Chunk_{A,B}.w090bin`
- **Các khu vực đã tích hợp:** Midtown Manhattan, Times Square (`ny_times_square`), Empire State District (`ny_empire_state` — **đã sửa lỗi mất do mesh budget & xóa `batmanCharMAIN`**), Brooklyn Waterfront & Manhattan Bridge (`ny_manhattan_bridge`), Commercial Avenue (`ny_blvd` — **đã sửa lỗi mất do mesh budget & lơ lửng `+11.07u`**), Backstreet Alley (`ny_backstreet`), Dense City Base (`ny_city_base`), Midtown Buildings (`ny_buildings`), Pocket Park & Evacuation Loops (`X = ±98`).
- **Tỷ lệ chiến đấu giữa phố thật:** Đại lộ rộng `76–80u` vượt qua chuẩn 2 chiều Titan (`25.4u`) + Boss (`32.0u`) = `57.4u`, các khối nhà so le đặt thật trong phố (không phải bãi trống viền skyline), làm mờ vật che theo client (`CityOcclusion070`).
- **Chi tiết đường phố & phá hủy:** Cao ốc kính, nhà gạch thoát hiểm sắt, bồn nước gỗ trên mái, HVAC, cột đèn/cứu hỏa, lối Subway, taxi vàng/bus MTA/FDNY, bảng LED Times Square tắt cục bộ khi tầng bị đánh, phá hủy 10 trạng thái `0..9` (`ProgressiveDestruction090`).
- **Bằng chứng hình ảnh (`[BLENDER RENDER]` — KHÔNG PHẢI ROBLOX PLAY):**
  - 12 góc chuẩn Polish: [`art/world080_overhaul/renders/NewYork_12Shot_Polish080.png`](../art/world080_overhaul/renders/NewYork_12Shot_Polish080.png)
  - 6 góc ZIP thực tế: [`art/city_zips080/renders/Z4_NewYork_6Shots_Board.png`](../art/city_zips080/renders/Z4_NewYork_6Shots_Board.png)
  - `[LOCAL EDITABLEMESH PREVIEW]`: `NY_Chunk_A` (`10,899` tris, `y=[-0.6..149.7]`) + `NY_Chunk_B` (`8,907` tris, `y=[-0.6..160.1]`) nhúng trong `build/TitanSync_World090_QA.rbxlx`.
  - `[ROBLOX STUDIO PLAY]`: **`PENDING`** (chờ mở `TitanSync_World090_QA.rbxlx` trong phiên Studio riêng do `PID 34084` của Claude đang mở).
