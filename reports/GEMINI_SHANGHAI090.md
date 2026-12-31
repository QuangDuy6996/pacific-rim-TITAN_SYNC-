# BÁO CÁO BẢN ĐỒ SHANGHAI 0.9.0 (`GEMINI_SHANGHAI090`)

- **Worktree / Module:** `src/client/WorldShanghai.luau`, `src/client/ShanghaiModularCatalog080.luau`, `art/world090/local_preview/SH_Chunk_A.w090bin`
- **Các khu vực & chuyển tiếp cảng → phố:** Lujiazui / Pudong (`sh_sandboxie`: Shanghai Tower, SWFC, Jin Mao, Oriental Pearl — chống tràn số `int16` nhờ lượng tử hóa thích ứng `W090`), Bến Thượng Hải & Nhà thờ Holy Trinity (`sh_holy_trinity`), Khu cổ Dự Viên (`sh_decimated` — **đã sửa lỗi lơ lửng `+8.91u`**), Chung cư trung tâm (`sh_apartments`), Cột đèn trạm cứu hỏa (`sh_fire_signals`) & đèn qua đường (`sh_crosswalk_signals` — **đã sửa lỗi mất do mesh budget!**), Cảng Dock 07, Cầu vượt gầm thoáng `38u`, 2 trục vòng `X = ±96`.
- **Loại bỏ đúng bối cảnh:** Giữ nguyên quyết định loại trường đua F1 `sh_circuit_2018` khỏi khu trung tâm thành phố.
- **P0 Super-Atlas:** Cả **6/6 quận Thượng Hải** chạy gọn trong **1 `EditableMesh` duy nhất** (`SH_Chunk_A`: `8,819` đỉnh, `13,360` tam giác, `150.7 KB`, `y = [-0.6 .. 84.25]`), `0` lỗi mesh budget.
- **Bằng chứng hình ảnh (`[BLENDER RENDER]` — KHÔNG PHẢI ROBLOX PLAY):**
  - 12 góc chuẩn Polish: [`art/world080_overhaul/renders/Shanghai_12Shot_Polish080.png`](../art/world080_overhaul/renders/Shanghai_12Shot_Polish080.png)
  - 6 góc ZIP thực tế: [`art/city_zips080/renders/Z4_Shanghai_6Shots_Board.png`](../art/city_zips080/renders/Z4_Shanghai_6Shots_Board.png)
  - `[ROBLOX STUDIO PLAY]`: **`PENDING`** (chờ chạy phiên Studio riêng với `build/TitanSync_World090_QA.rbxlx`).
