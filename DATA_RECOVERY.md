# Dữ liệu thử nghiệm
Mặc định Profiles.persist và Operations.cloud tắt. Journal.enabled tắt và Journal không có RemoteEvent giao dịch. Trạng thái RAM bị xóa khi máy chủ dừng. Không dùng để giữ vật phẩm có giá trị. Không kết nối API Studio với universe đang phục vụ người chơi.

Trong universe thử riêng, phần ghi hồ sơ dùng UpdateAsync, schemaVersion 1 và biên nhận. Nếu đọc thất bại hoặc schema lạ, khóa ghi. Nếu mất phản hồi, tra biên nhận cùng ID trước khi thử lại. Không cấp bù thủ công khi chưa đối soát. Cần thêm lease phiên, giới hạn kích thước biên nhận, migration có kiểm chứng, phục hồi sau tắt và đối chiếu nhiều máy chủ trước khi bật lưu thật.

Journal là nguyên mẫu ghép hai khóa. Đọc quyết định duy nhất, gọi resume theo cùng ID. Commit tiếp tục đổi chủ, Abort nhả món đã giữ, Quarantine cô lập giao dịch để kiểm tra. Chưa nối kho runtime và chưa có danh sách bền vững để quét. Bắt buộc giữ ngắt giao dịch mới đến khi có kiểm thử thao tác cạnh tranh, chỉ mục, xác nhận hai bên, quyền chính sách và biên nhận trên kho thật. Không tự giải phóng khóa chưa xác định trạng thái.
