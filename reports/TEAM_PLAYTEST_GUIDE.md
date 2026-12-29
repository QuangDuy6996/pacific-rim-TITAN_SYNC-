# TITAN SYNC — HƯỚNG DẪN PLAYTEST ROBLOX STUDIO & NHẬP TÀI SẢN CHO ĐỒNG ĐỘI

Dành cho **Duy** & **Phú (`luhuynhtrieuphu`)** — kiểm thử trực tiếp 4 bản đồ mới trong Roblox Studio và nhập ID tài sản Cloud.

---

## 1. Mở Bản Test 4 Bản Đồ Trong Roblox Studio (30 giây)
1. Kéo nhánh mới nhất về máy:
   ```powershell
   git fetch --all
   git checkout -b dev/phu origin/feature/gemini-halong-ocean
   ```
2. Mở **Roblox Studio** → **File → Open from File…** → chọn 1 trong 2 file XML:
   - **Tất cả 4 bản đồ + HUD chuyển Map:** `build/TitanSync_AllMaps070_QA.rbxlx`
   - **Chuyên sâu Vịnh Hạ Long (12 Bookmark Camera + Chim biển + Phao nhấp nháy):** `build/TitanSync_HaLongOverhaul_QA.rbxlx`
3. Nhấn **F5 (Play)** → dùng bảng HUD góc trên bên trái để:
   - Bấm **`Map: 1/4 HaLong (Switch)`** để nhảy nhanh giữa **Vịnh Hạ Long ↔ Thượng Hải ↔ New York ↔ Cảng Container**.
   - Bấm **`Lighting`** để kiểm tra đủ **6 preset ánh sáng** (`Dawn`, `ClearDay`, `Sunset`, `Overcast`, `Thunderstorm`, `Night`).
   - Bấm **`Quality`** chuyển **`Lite` ↔ `Balanced` ↔ `Cinema`** và ghi lại chỉ số **`Studio FPS`** thực tế trên máy của bạn.
   - Bấm **`Fire Map Test FX`** / **`Trigger Helicopter Drop`** để test sóng nước, đấm nước, tàu lắc, phá hủy công trình.

---

## 2. Danh Sách 12 Ảnh Play Mode Cần Chụp (Lưu vào `reports/playtest/`)
Trên file `TitanSync_HaLongOverhaul_QA.rbxlx`, bấm nút **`Camera Bookmark`** để lần lượt chụp đủ 12 góc:
`01_Aerial`, `02_SeaLevel`, `03_KarstBase`, `04_Village`, `05_CruiseShip`, `06_RobotWater`, `07_RobotMoving`, `08_KaijuBreach`, `09_HelicopterDrop`, `10_ShipWaves`, `11_PostBattle`, `12_LiteVsCinema`.

---

## 3. Cách Nhập Mesh `.glb`, Texture PBR & Âm Thanh Lên Roblox Cloud
1. Trong Roblox Studio mở **Asset Manager** → **Bulk Import**:
   - **12 Đảo Hạ Long (`48` file `.glb` LOD0/LOD1/LOD2/COL):** `art/halong_overhaul/exports/glb/`
   - **10 Texture PBR Hạ Long:** `art/halong_overhaul/textures/`
   - **4 Mảnh công trình tiền phân mảnh:** `art/world070/exports/glb/`
2. Sau khi Roblox duyệt xong, copy các `rbxassetid://...` dán trực tiếp vào file trung tâm:
   - **`src/shared/WorldAssetManifest070.luau`** (chỉ thay các dòng `"rbxassetid://0"` bằng ID thật, không cần sửa file nào khác!).
3. Lưu kết quả & nộp Pull Request:
   ```powershell
   git add src/shared/WorldAssetManifest070.luau reports/playtest/
   git commit -m "Phu: cap nhat rbxassetid & anh Playtest Studio"
   git push -u origin dev/phu
   ```
