# Phi công 0.6.0

Tự dựng trong dự án, không dùng tài sản ngoài. Toàn bộ hình khối nằm trong `tools/pilot_field060.py` (một trường khoảng cách, đơn vị mét), nên mô hình dựng lại được từ mã.

Thứ tự lệnh (`P` = Python của Blender, `B` = `blender -b --factory-startup -P`, `W` = một thư mục tạm):

1. `P tools/pilot_bake060.py grid W/grid.npz 2.5`
2. `B tools/pilot_mesh060.py -- W/grid.npz W raw`
3. `P tools/pilot_bake060.py snap W/raw.npz W/snap.npz`
4. `B tools/pilot_mesh060.py -- W/snap.npz W hero`
5. `P tools/pilot_bake060.py skin W/<bản>.npz W/<bản>_skin.npz` cho `hero`, `lod0`, `lod1`, `lod2`
6. `P tools/pilot_bake060.py maps W/lod0.npz W/maps_game.npz 1024` và `… maps W/hero.npz W/maps_hero.npz 2048`
7. `B tools/pilot_scene060.py -- W save` ghi `Pilot060.blend` (17 MB, không đưa vào Git) và dữ liệu game trong `assets_local/game/Pilot/`

| Bản | Tam giác | Dùng ở |
| --- | --- | --- |
| Hero | 64 000 | Ảnh dựng trong Blender |
| Gameplay (LOD0) | 18 000 | Cảnh phi công vào buồng lái |
| LOD1 | 7 000 | Buồng lái trong trận |
| LOD2 | 2 200 | Dự phòng khi hết bộ nhớ |

41 khớp, tay năm ngón. Bốn màu áo: Slate, Bone, Rust, Olive. `preview.jpg` là ảnh render Blender.
