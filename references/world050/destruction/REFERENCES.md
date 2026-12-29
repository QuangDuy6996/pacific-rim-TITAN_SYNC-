# THAM CHIẾU VẬT LÝ PHÁ HỦY & MÔ PHỎNG VỠ KẾT CẤU (DESTRUCTION PIPELINE)
**Cơ sở kỹ thuật nghiên cứu từ tài liệu VFX Breakdown, Demolition Slow-Motion & Blender Rigid Body / Voronoi Fracture:**
- Cấu trúc lõi bên trong bắt buộc: mọi cao ốc có thể phá hủy PHẢI có **khung cột thép + bản sàn bê tông nội thất** để khi mặt dựng kính/tường bị khoét lộ ra khung thép và sàn tầng thật, không bị rỗng ruột!
- Phân biệt rõ **4 loại vật liệu khi va chạm** (tuyệt đối không biến mọi va chạm thành quả cầu lửa):
  1. **Kính mặt dựng (Glass Curtain Wall):** Mảnh vỡ phản sáng rơi dày, để lộ khung mullion và văn phòng tối/sập trần.
  2. **Bê tông & Gạch (Concrete / Brick):** Bụi mù dày xám/nâu gần mặt đất, mảng gạch/bê tông rơi có trọng lượng, lộ cốt thép cong (`rebar`).
  3. **Kim loại & Phương tiện (Steel / Vehicle):** Biến dạng móp méo (crumple shell), sụp hệ thống treo, vỡ kính, tia lửa ma sát kim loại; **chỉ cháy nổ cục bộ ở ~20% xe khi lực va chạm rất mạnh/chạm bình nhiên liệu**.
  4. **Đá vôi Karst (Limestone):** Tách mảng theo thớ địa tầng, sạt lở xuống nước tạo sóng bắn, bụi đá sáng.

## 5 Trạng Thái Phá Hủy Chuẩn Hóa (`STATE 0` → `STATE 4`)
| State | Tên | Hình học Pre-Fractured Blender | Collision | VFX / Đèn |
|---|---|---|---|---|
| **0** | `INTACT` | Nguyên vẹn, kính sáng, biển hiệu LED hoạt động | Đầy đủ khối công trình | Bình thường |
| **1** | `DAMAGED` | Vết nứt cục bộ tại vùng va chạm, vỡ 15–25% ô kính, mất điện một phần cửa sổ | Nguyên khối | Bụi bê tông + mảnh kính rơi |
| **2** | `HEAVY_DAMAGE` | Mất mảng lớn mặt dựng, **lộ khung cột thép H-beam & bản sàn bên trong**, mép tường răng cưa | Thu hẹp vùng bị khoét | Khói bốc từ tầng vỡ, hồ quang điện, cháy cục bộ có kiểm soát |
| **3** | `PARTIAL_COLLAPSE` | Một góc hoặc 35–50% tầng trên gãy nghiêng theo hướng va chạm, dầm thép cong | Giảm chiều cao + dọn mặt trên đã gãy | Đám bụi lan sát mặt đất, mảnh lớn rơi |
| **4** | `COLLAPSED` | Tòa nhà sập hẳn thành **đống đổ nát bê tông + dầm thép gãy + bụi khói thấp** | **Tắt hoàn toàn collision tường cũ** (chỉ giữ đống gạch thấp đi qua/tránh kẹt robot!) | Tắt 100% đèn & biển LED, cập nhật đường đi giao thông |
