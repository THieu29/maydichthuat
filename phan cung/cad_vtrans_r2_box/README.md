# VTrans One R2 • thử lắp bo với vỏ

Mở `SolidWorks/VTrans_R2_Box.SLDASM` trong SolidWorks 2027. Giữ 10 tệp SLDPRT cùng thư mục. Mẫu dùng các khối nhập và chi tiết cố định tại gốc chung. Đây là bộ kiểm kích thước, chưa có mate mô phỏng hành trình. Xem `PCB1.png` và `PCB2.png` khi ẩn nắp, trục MEET, ống mic và ống sáng. `Case1.png` là ảnh đóng nắp.

## Điều chỉnh

| Vị trí | Kết quả theo mô hình, mm |
|---|---|
| Thân | 90 × 70 × 53,5, chân đế 7. Giữ nguyên PCB 79,5 × 46,6 và bốn vít tại (10,24), (10,46), (80,24), (80,46) |
| Mặt tựa | Đặt đáy PCB tại Z 29,00 thay vì 29,05. Tấm bo tựa trên bốn trụ. Với STEP bo R2 từ KiCad, dịch +29,00 theo Z. STEP lắp đã có phép dịch này |
| Trụ góc phải | Tạo hai mặt phẳng tránh mép bo từ dưới đến Z 32, tại Y 14,15 và 55,85. Khe nhỏ nhất giữa tấm PCB và nắp tăng từ 0,20 lên 0,6012 |
| USB-C | Tâm Y 35, Z 32,325. Cửa 15,2 × 9,2, góc R1,5. Dưỡng vỏ cáp 13,6 × 7,6 R1,25 cách cửa 0,80. Miệng ổ lùi 4,50 so với thành ngoài |
| Nút hông | Tâm Z 31,595. Khe dẫn hướng mỗi bên 0,35. Vol+ và Vol− ở Y 39,3 và 30,7. Power và Wi-Fi ở Y 52,1 và 17,9 |
| Năm nút | Khe đầu ty đến công tắc 0,20, gồm MEET. Vai MEET cách trần trong 0,05 ở tư thế mô hình, cần kiểm độ trượt sau in |
| Mic | Tâm (45,35), ống mềm cao 8,865 từ Z 42,135 đến 51. Thêm vòng định tâm trên nắp, hở hướng kính 0,30. Hai mặt ống vừa tiếp xúc, chưa tính nén |
| LED | Ống trong suốt tại X 45, Y 54,5, khe LED 0,35. Thêm vòng định tâm, hở hướng kính 0,30 |

## Kết quả

- SolidWorks 2027 mở lạnh từ thư mục dự án sau khi đã đóng hết bộ lắp thử. Nạp đủ 10/10 chi tiết, đúng biến đổi và đường dẫn, không chi tiết nào bị ẩn do suppression. Mở và Save3 đều 0 lỗi, 0 cảnh báo. Interference Detection báo 0 va chạm giữa các chi tiết, không tính tiếp xúc hay giao khối nội bộ một Part. Xem `solidworks.txt`.
- STEP lắp giữ nguyên mô hình điện tử gốc. Đọc lại 10 cụm, 280 khối. Riêng trong VT2_Board.SLDPRT, SolidWorks tách sai nền module MAX98357A khi nhập. Đã đối chiếu tâm khối và thể tích để giữ 270 khối khớp và đùn mặt đáy gốc của nền ampli dày 1,55, giữ lỗ. Bỏ chi tiết bề mặt nổi tối đa 0,03 trên nền đó. PCB đa khối trong bộ lắp có 271 khối. Không sửa dữ liệu KiCad.
- Open Cascade không phát hiện giao thể tích trên ngưỡng 0,00001 mm³ khi đóng, với 4 dưỡng vít đầu Ø6 cao 3 và khi hạ nắp ở 14 độ nâng từ 40 đến 0,2. Mỗi nút được kiểm ở 0,1 đến 0,5, bước 0,1. Sau khi chạm, phép thử chỉ kiểm các vật cản ngoài công tắc đích. Đây là kiểm tra theo mẫu vị trí, không mô phỏng lực, lò xo hay biến dạng.
- 9 STL kín cạnh, không tam giác suy biến. STL theo hệ lắp, đơn vị mm. Đặt lại hướng in từng chi tiết. Dùng đủ bộ STL này vì nắp và các nút hông đi cùng nhau.

## Cần thử trên mẫu

Đo rào mic (tạm lấy 7,62 giữa hai hàng), đầu cáp thực, module ampli, nút và hành trình. Thử gắn nút và các ống vào nắp trước khi hạ nắp. Kiểm tra vai giữ, độ rơ, độ nén ống mic và đường dây loa. Dưỡng cáp chỉ mô phỏng thân ngoài. Không có dây, loa thật, tải cơ hoặc gioăng nén trong phép thử. Chưa xác nhận âm học hoặc độ kín nước.
