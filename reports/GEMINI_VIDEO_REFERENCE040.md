# TITAN SYNC V4.0 — Phân tích 3 Video Tham khảo Hình ảnh (`Alpha 0.4.0`)

Tài liệu này tổng hợp kết quả đọc trực tiếp các khung hình từ 3 video tham khảo chính thức và quy đổi thành tiêu chuẩn kỹ thuật **nguyên bản** cho TITAN SYNC (tuyệt đối không sao chép nhân vật, logo, watermark hay giao diện mạng xã hội).

---

## 1. Video 1 — Nước, Mưa đêm, Đèn pha & Quy mô Thành phố
- **Nguồn:** `1798440432199_184451750253870373_3393570033027352498.mp4` (33s)
- **Quan sát trực tiếp từ khung hình:**
  - `00:00–00:08, 00:16–00:22`: Robot di chuyển trong nước ngập sâu ban đêm; hai luồng **đèn pha hình nón (`SpotLight` + `Beam`)** rọi xiên qua màn mưa tạo cảm giác quy mô lập tức và chiếu sáng bọt sóng trước chân. Nước văng thành màn giọt sáng hai bên hông/chân, để lại vệt wake phía sau; tia sét xa (`00:18, 00:30`) làm nổi bật silhouette khổng lồ.
  - `00:10–00:12, 00:24–00:28`: Robot đứng ngang tầm các tòa nhà cao tầng sáng cửa sổ vàng/trắng cạnh cầu vượt/đường cao tốc; tỷ lệ **đầu nhỏ đặt sâu giữa hai vai rộng** là chìa khóa tạo cảm giác cao 50–80m.
- **Chuyển hóa nguyên bản vào TITAN SYNC:**
  - Xây hệ thống `src/client/WaterFx.luau` (pooled 100%, 0 runtime `Instance.new`): phản ứng đứng yên, bước chân, chạy wake, Dash tách sóng, ngã/Boss trồi lên — **chỉ kích hoạt khi ở vùng ngập thật (`s.flood`, `s.branch == "Rail"`, mép cảng)**, tuyệt đối không bắn nước trên nền khô.
  - Gắn hệ thống đèn trực tiếp vào `Rig.luau`: đèn pha chính (`SpotLight` + chùm sáng `Beam` trong sương mưa), đèn vai, đèn hàng hải đỏ/xanh lá, đèn lõi lò phản ứng và đèn nhận diện mặt sau lưng (có cắt giảm cho `Lite`).
  - Nâng cấp mưa 3 lớp chiều sâu + chớp sét xa dịu nhẹ (tắt trên `Lite`/`ReduceFX`) + bổ sung mốc tỷ lệ 3 tầng (container, xe tải, tàu hàng, cần cẩu, cầu vượt và đường chân trời thành phố sáng đèn) ngoài vùng va chạm gameplay.

## 2. Video 2 — Dáng đi trên cạn, Trọng tâm & Vật liệu Kim loại Hoàng hôn
- **Nguồn:** `1798440432239_184451750253870373_3393570033027352498.mp4` (8s)
- **Quan sát trực tiếp từ khung hình:**
  - `00:00–00:06`: Tỷ lệ đầu nhỏ – vai cao bè – eo cơ khí thắt – chân dài khỏe; khi bước đi có rõ **chuyển trọng tâm sang chân trụ**, hông nghiêng ngang nhẹ, thân trên ngả theo quán tính bước, khuỷu tay gập nhẹ và **tay vung ngược pha chân** tự nhiên (không cứng đơ).
  - Ánh sáng hoàng hôn phản chiếu trên giáp kim loại sơn mờ + ký hiệu số hiệu in mờ trên ngực; đặt cạnh hàng cây và địa hình bờ biển làm nổi bật tầm vóc khổng lồ.
- **Chuyển hóa nguyên bản vào TITAN SYNC:**
  - Nâng cấp Hero Mech Blender 5.3 (`art/HeroMech_TS01.blend`) đúng tỷ lệ **đầu nhỏ có cổ nhiều khớp, vai nhiều lớp, ngực chịu lực có decal `TS-07`, chân phân đoạn 3 khối & piston 2 điểm**.
  - Bổ sung bộ PBR Texture Roblox-ready (`art/textures/ts01_{albedo,roughness,metallic,normal}.png`) và render thử trên cả môi trường **ban ngày/hoàng hôn** lẫn **mưa đêm**.
  - Củng cố `AnimMath.luau` + `Rig.luau`: nhấc gót/mũi chân theo pha bước, nghiêng hông ngang theo trọng tâm, giảm tốc có bước ổn định khi dừng, tay vung ngược chân có độ trễ vai, và tạo preset ánh sáng concept **Coastal Defense (hoàng hôn)**.

## 3. Video 3 — Nhà chứa Xuất kích, Góc thấp & Buồng lái 3D
- **Nguồn:** `1798439988581_184451750253870373_3393570033027352498.mp4` (18s)
- **Quan sát trực tiếp từ khung hình:**
  - **Điểm mạnh học hỏi:** Khung cổng vòm nhà chứa công nghiệp đồ sộ (`00:00`), đèn ngực/vai bật sáng dần trước xuất kích (`00:06`), chùm đèn pha mạnh xuyên sương (`00:10`), và không gian buồng lái 3D có các màn hình trạng thái phát sáng bên trong kính (`00:12–00:16`).
  - **Khuyết điểm cần tránh trong TITAN SYNC:**
    1. `00:02–00:08` quá tối mù, mất chi tiết bàn chân và cấu trúc máy → TITAN SYNC bổ sung đèn sàn công nghiệp & đèn rim để luôn đọc rõ chân/khóa/vai ngay từ Shot 1.
    2. `00:09–00:12` cắt góc đột ngột → TITAN SYNC dùng chuyển cảnh mượt (bản rút gọn 2.8s cho gameplay + kịch bản 7 shot đầy đủ có Skip & tự hủy khi có nguy hiểm).
    3. `00:12–00:16` buồng lái nghiêng quá gắt (`>30°`) gây chóng mặt → TITAN SYNC gắn khung buồng lái & bảng điều khiển 3D theo dữ liệu thật nhưng khóa góc nghiêng nghiêm ngặt trong `±0.008 rad`.
