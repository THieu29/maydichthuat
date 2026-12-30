# VTrans R4-USB • Cửa USB4105

Mở `SolidWorks/VTrans_R4_USB.SLDASM` trong SolidWorks 2027, giữ 11 tệp SLDPRT cùng thư mục. Chọn **Case - Closed** để xem viền, **PCB - Open** để xem bo. Đây là bản vỏ dùng với PCB VTrans One R4, giữ nguyên bo, thân 90 × 70 × 53,5 mm và bốn tâm vít. Bản lắp lưu bằng SolidWorks Design Standard for Students 2027.

| Kích thước theo STEP, đơn vị mm | Rộng | Cao | Bán kính góc |
|---|---:|---:|---:|
| Miệng kim loại GCT USB4105 | 8,94 | 3,16 | 1,28 |
| Lỗ trên viền | 9,54 | 3,76 | 1,58 |
| Viền lắp phẳng | 16,40 | 10,40 | 2,00 |
| Hốc trên hai nửa hộp | 16,80 | 10,80 | 2,20 |

- Tâm lỗ theo hệ tọa độ vỏ ở Y = 35,00 và Z = 32,3312. Tâm viền ở Y = 35,00 và Z = 31,50. Lỗ lệch lên 0,8312 mm để chừa chỗ cho mép PCB bên dưới. Không lắp ngược viền.
- Khe thiết kế 0,30 mm bao quanh miệng ổ, 0,20 mm quanh viền, 0,20 mm giữa mặt sau viền và PCB. Mặt ngoài ở X = 90,00, miệng ổ ở X = 90,50. Tệp `USB4105-cutout-mm.dxf` chỉ chứa đường cắt lỗ kín theo tỉ lệ 1:1, gốc tại tâm lỗ.
- Khung dày 1,20 mm, mặt sau khoét tránh PCB nên phần mỏng nhất là 0,30 mm. Hốc sâu 1,30 mm, chừa danh định 0,10 mm cho lớp dán. Viền không có ngàm.

## Lắp và in thử

1. Dùng cùng bộ Base, Lid và USB trong bản này. Nếu đã có R4 trước, cần thay cả nắp và đáy để có hốc lắp phẳng. Các chi tiết còn lại giữ nguyên.
2. In thử `USB-face-down.stl` ở tỉ lệ 100%. Tệp này là chính chi tiết `STL/USB.stl` đã xoay cho mặt ngoài áp bàn, chỉ in một trong hai. Kiểm tra trong slicer để phần 0,30 mm được in đủ lớp. Đo lại lỗ và thử viền trên ổ thật trước khi in cả hộp.
3. Cố định PCB trên bốn trụ. Lắp nút và ống dẫn, hạ nắp thẳng qua USB. Sau khi hộp đã đóng, đưa viền từ bên ngoài theo trục cắm. Đặt phần khoét tránh PCB ở dưới. Thử cáp cả hai chiều.
4. Căn đều quanh ổ rồi dán viền bằng băng dính mỏng khoảng 0,10 mm trên vùng tựa ở hai bên và phía trên. Tránh dán lên cổng, bo hoặc bắc qua đường ghép hai nửa hộp. Tháo viền trước khi nhấc nắp.

Đây là dung sai theo mô hình. Chưa đo mẫu in, độ dày băng dính, độ kín, đầu cáp hoặc độ lệch ổ sau hàn. Tấm nền ampli trong SLDPRT dùng bản R4 đã giản lược lớp nổi bề mặt. STEP giữ mô hình đầy đủ của bo.
