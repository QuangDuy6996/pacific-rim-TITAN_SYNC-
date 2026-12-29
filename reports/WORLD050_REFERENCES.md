# TITAN SYNC WORLD050 — Tài liệu Tham chiếu Địa danh Thật & 3 Video Gameplay (M0)

- **Worktree / Nhánh:** `../TITAN_WORLD050` / `feature/world050`
- **Commit gốc đã xác minh:** `225e0fd` (bản tích hợp `ai/codex` đã có Cảng Đêm hoạt động đầy đủ; tách biệt hoàn toàn khỏi nhánh `qa/claude-mech050` của Claude).
- **Kích thước Robot thử nghiệm (đọc từ `src/client/Rig.luau`):** cao `~25.5 studs` (hông `12.1`, thân trên `17.0`, đầu `22.4`), vai rộng `~18 studs`, sải tay `~24 studs`. Tỷ lệ mốc người/công trình: cửa công nhân cao `1.4 studs` (gấp ~18× nhỏ hơn robot), xe tải/buýt cao `2.6–3.2 studs`, tầng nhà phố `3.2 studs/tầng`.

---

## 1. Tham chiếu Địa lý Thực tế cho 3 Chiến trường

### Map 1 — Thượng Hải | Dock 07 trên Sông Hoàng Phố (Bờ Tây → Lục Gia Chủy)
- **Khu vực địa lý thực:** Bến Thượng Hải (*The Bund / Waitan*, dọc đường Trung Sơn Đông 1, bờ Tây Puxi) nhìn sang phía Đông qua sông Hoàng Phố hướng về khu tài chính **Lục Gia Chủy (*Lujiazui*, Pudong)**.
- **Nguồn công khai đã tra cứu (sơ đồ, góc ngang mặt sông, góc toàn cảnh):**
  - Vị trí địa lý & dòng chảy Hoàng Phố (chảy từ phải sang trái khi đứng ở Bến Thượng Hải nhìn sang Đông): https://www.foyochinatrip.com / https://www.citywalk-shanghai.com / https://www.mingtiandi.com
  - Thứ tự tương đối đường chân trời Lục Gia Chủy từ **trái sang phải** khi nhìn từ bờ Tây sang bờ Đông: https://www.sinogo.travel / https://www.chinatravel101.com
- **Xác minh thứ tự đường chân trời (Trái → Phải khi nhìn về hướng Đông / `-Z` trong game):**
  1. **Tháp Đông Phương Minh Châu (*Oriental Pearl Tower*)** — nằm bên trái (phía Bắc cụm trung tâm): kết cấu chân kiềng + 2 quả cầu lớn hồng/tím + 1 cầu nhỏ trên đỉnh + chóp kim cao `~220 studs`.
  2. **Tháp Kim Mậu (*Jin Mao Tower*)** — cụm tầng giật cấp kiểu bảo tháp nằm kẹt giữa Đông Phương Minh Châu và SWFC (`~195 studs`).
  3. **Trung tâm Tài chính Thế giới Thượng Hải (*SWFC*)** — nằm trung tâm-phải: hình khối vát nghiêng đỉnh có **ô khoét chữ nhật "mở chai"** đặc trưng (`~235 studs`).
  4. **Tháp Thượng Hải (*Shanghai Tower*)** — nằm bên phải và **cao nhất**: khối xoắn trôn ốc vươn cao (`~285 studs`).
- **Phần hư cấu do TITAN SYNC sáng tạo:** Bến kỹ thuật quân sự **Dock 07** đặt trên bờ Tây (cửa hangar tại `Z = 144` mở về `-Z`, cửa công nhân + cầu bảo trì + thang xuống bến + đệm cao su chống va tàu dọc bờ kè, tuyến đường dịch vụ ven sông cho đoàn xe dọc `Z = 90`, bến hàng mở làm đấu trường Boss tại `Z = -111` giữ nguyên 100% tọa độ gameplay `Battle.luau`).

### Map 2 — New York | Hộ tống qua Lower Manhattan
- **Khu vực địa lý thực:** Hành lang phố **Lower Manhattan / Financial District** (trục Nam → Bắc/Tây Bắc kiểu phố Broadway / Greenwich / West St hướng thẳng về **One World Trade Center**), phía Tây (trái) là **sông Hudson**, phía Đông (phải/sau phải) là **sông East River & Cầu Brooklyn**.
- **Nguồn công khai đã tra cứu (sơ đồ khu phố, hướng nhìn One WTC, định hướng 2 con sông & Cầu Brooklyn):**
  - Bản đồ & ranh giới khu World Trade Center (Vesey, Church, Fulton, West St) và hướng 2 bờ sông: https://en.wikipedia.org/wiki/Lower_Manhattan
  - Định hướng góc nhìn phố về One WTC & vị trí Cầu Brooklyn trên East River (bên phải/Đông Bắc, KHÔNG đặt sai sang bờ sông Hudson): https://www.ryo.co / https://www.getstrolio.com
- **Xác minh vị trí địa lý:**
  - Đi theo hành lang phố từ Nam lên Bắc (`+Z → -Z`) hướng về **One World Trade Center** (khối bát giác vát 8 mặt tam giác kính + chóp ăng-ten cao `~265 studs` đặt tại cuối trục Tây-Bắc).
  - **Sông Hudson** mở rộng bên trái/Tây (`X < -140`) nối vào khu bờ sông đấu trường mở (`Z = -60..-147`).
  - **Cầu Brooklyn** (2 tháp đá vòm đôi Gothic + dây văng rẽ quạt) đặt đúng phía **Đông / bên phải xa (`X > +210`, bắc qua East River)** — chỉ xuất hiện ở các góc nhìn nghiêng sang phải / toàn cảnh, tuyệt đối không đặt sai sang bờ Tây!
- **Phần hư cấu do TITAN SYNC sáng tạo:** Bãi triển khai bên bến phía Nam (`Z = 144`), tuyến hộ tống có khoảng lùi và **giao lộ hở sườn rộng** tại `Z = 55..90` với hai trục phố cắt ngang (tạo áp lực quan sát hai bên sườn khi đoàn xe qua giao lộ), khu bờ sông Hudson đủ thoáng để giao chiến 360°.

### Map 3 — Vịnh Hạ Long | Leviathan giữa các Đảo Đá Vôi (Việt Nam)
- **Khu vực địa lý thực:** Vùng nước **Tây Nam Vịnh Hạ Long** (cách bến Tuần Châu khoảng 5 km về phía Tây Nam, nằm trên tuyến luồng tàu gần **Hòn Trống Mái** và **Hòn Đỉnh Hương**).
- **Nguồn công khai đã tra cứu (bản đồ vịnh, hình thái karst, Hòn Trống Mái):**
  - Vị trí Hòn Trống Mái (Tây Nam bến Tuần Châu, cao ~13.9m, 2 khối đá nghiêng đối mặt qua khe nước): https://vinpearl.com / https://wanderlog.com
  - Địa chất đá vôi karst bị sóng triều khoét lõm chân đá (*wave-cut notches*), thảm cây xanh bám đỉnh/vách, luồng tàu xanh ngọc: https://en.wikipedia.org/wiki/H%E1%BA%A1_Long_Bay / https://vietnamtourism.com
- **Xác minh hình thái địa chất & tầm nhìn:**
  - Mặt nước xanh ngọc lam sâu, có **sương mù theo chiều sâu** tách ít nhất 3 lớp đảo (tiền cảnh sẫm xanh → trung cảnh ngả lam → nền xa mờ xám xanh).
  - **Hòn Trống Mái** đặt làm mốc nhận diện rõ ở hướng nhìn chếch Đông-Bắc (`X ≈ +62, Z ≈ -74`, phía ngoài biên chiến đấu hoặc góc nhìn không cản lối), gồm 2 trụ đá vôi thắt chân cổ chai nghiêng đầu đối mặt nhau.
  - Ba họ hình khối đảo: (1) vách đảo dài đỉnh gãy nhiều tầng có mảng cây xanh trên đỉnh/gờ, (2) cụm đảo đôi tạo **khe nước hẹp ở `Z = -40..-70`** để người chơi thấy **vệt sóng Leviathan lướt qua khe đảo trước khi lộ toàn thân**, (3) trụ đá đơn thắt chân ở xa.
- **Phần hư cấu do TITAN SYNC sáng tạo:** Bến triển khai nổi (`Z = 144`) + cầu phao dịch vụ + trạm nổi + hệ thống phao dẫn luồng xanh/đỏ đánh dấu đường về bến và ranh giới vùng nước sâu/nguy hiểm (`|X| >= 70` khớp vùng ngập/chậm gameplay).

---

## 2. Phân tích 3 Video Gameplay (Tối đa 3 timestamp/clip → Quyết định Map)

| Video | Timestamp quan sát | Quan sát thị giác cụ thể | Quyết định áp dụng lên Map World050 |
| :--- | :---: | :--- | :--- |
| **Video 1** (`...339357...mp4` — Nước & Thành phố đêm) | `00:04` | Nước tối chiếm ~45% dưới khung hình, bọt sóng sáng nổi bật cạnh đầu gối robot | Đặt mặt nước sông Hoàng Phố / Vịnh Hạ Long phản chiếu cao, tương phản rõ với bọt sóng và phao sáng |
| | `00:12` | Robot đứng cạnh các cao ốc nhiều cửa sổ sáng vàng/trắng & cầu vượt ngang tầm bụng | Đặt chuỗi công trình sát bến/phố có tầng cửa sổ phát sáng đúng tỷ lệ `3.2 studs/tầng` ngang tầm vai robot |
| | `00:18` | Bầu trời đêm chiếm ~40% khung trên, đèn pha + chớp sáng tách silhouette vai robot | Giữ bầu trời thoáng trên đường chân trời Lục Gia Chủy & Manhattan; bố trí đèn hắt ngược nhẹ sau bến |
| **Video 2** (`...339357...mp4` — Đi bộ hoàng hôn) | `00:00` | Hàng cây dừa tí hon & địa hình đất ven bờ ngay cạnh bàn chân tạo quy mô khổng lồ | Đặt cụm vật thể nhỏ (cửa công nhân `1.4 studs`, xe tải/buýt, cột đèn, cầu phao, phao biển) sát chân robot ở cả 3 map |
| | `00:04` | Ánh nắng xiên ban ngày/hoàng hôn tách khối giáp kim loại rất rõ so với nền | Tạo preset ánh sáng **Chiều âm u** (Thượng Hải), **Hoàng hôn đô thị** (New York), **Sương biển sáng** (Hạ Long) |
| | `00:06` | Tỷ lệ nước/đất + núi xa xếp lớp mờ dần theo độ sâu không gian | Dựng 3 lớp đảo Hạ Long & 3 lớp skyline Thượng Hải/NYC có độ sáng sương khác nhau để tách lớp |
| **Video 3** (`...339357...mp4` — Nhà chứa & Xuất kích) | `00:00` | Khung cổng vòm công nghiệp khổng lồ với cầu bảo trì & đèn tín hiệu 2 bên cửa | Nâng cấp Hangar Dock 07 có cổng trượt công nghiệp khổng lồ, trục bản lề, sàn lưới bảo trì & cửa công nhân dưới chân |
| | `00:06` | Cảnh trong hangar quá tối mù, mất hình khối chân & cửa | Thêm đèn rọi sàn công nghiệp + đèn cửa bến (có kiểm soát `blackout`) giúp robot màu tối vẫn đọc rõ đầu/vai/tay |
| | `00:10` | Ngay khi mở ra ngoài trời, góc máy rộng thấy toàn thân robot + mặt nước + đèn pha | Giữ khoảng trống thoáng ở ngưỡng cửa hangar Thượng Hải (`Z = 144 → 100`) mở thẳng góc nhìn ra sông Hoàng Phố & Lục Gia Chủy |
