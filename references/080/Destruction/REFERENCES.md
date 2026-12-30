# M02 REFERENCE LIBRARY — PHÁ HỦY KẾT CẤU & VẬT LÝ SỤP ĐỔ (`references/080/Destruction/`)
> Tag: `REFERENCE` — Tham chiếu cơ chế nứt bê tông, biến dạng thép, vỡ kính theo giai đoạn và sập có điều kiện cho M10, M11, M15.

## 1. Quy luật vật lý thực tế rút ra từ tham chiếu (Dreamstime Demolition / VFX Breakdowns)
- **Bê tông cốt thép (`Concrete + Rebar`):** Bê tông vỡ giòn thành khối lởm chởm lõi xám trắng lộ mặt cắt tươi, trong khi thép cốt (rebar) uốn cong, kéo giãn rồi mới đứt. Không vỡ tan thành bụi ngay ở va chạm nhẹ.
- **Kính mặt dựng (`Curtain Wall Glass`):** Rung và rạn chân chim ở giây `0.0s`, bung từng ô theo hướng sóng xung kích ở `0.15–0.3s` trước khi kết cấu cột chịu lực biến dạng.
- **Sập có điều kiện & dừng giữa chừng:** Công trình chỉ nghiêng hoặc sập khi mất tỷ lệ cột/lõi chịu lực (`supportIntegrity < threshold`). Đánh lệch trái làm vỡ cánh trái trước; đánh tầng cao không làm vỡ móng; nếu mất 1 góc thì chỉ sập cục bộ rồi tự ổn định (arrested collapse) thay vì biến mất cả khối.
- **Bụi cuộn theo thời gian thực (`TimedVFX080`):**
  - `0.0s` Rung kính → `0.2s` Bong mặt dựng → `0.55s` Gãy cột chịu lực → `1.1s` Sập sàn tầng → `1.8s` Bụi bê tông cuộn tràn ra mặt đường → `3.0s` Mảnh vụn thứ cấp rơi tiếp → `6.0s` Bụi tan dần trả tầm nhìn chiến đấu → `15.0s` Đống đổ nát tồn tại lâu dài (`Aftermath`).
- **Phân hóa 4 mức lực × vật liệu (`PropPhysics080`):** Chạm nhẹ chỉ trầy/lắc; không làm cột đèn, xe hơi hay thùng container đồng loạt phát nổ vô lý!
