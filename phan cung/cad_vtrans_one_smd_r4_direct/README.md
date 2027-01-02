# VTrans R4 Direct · Đế cũ, lỗ USB trên nắp

**Mẫu kiểm tra biên dạng. Chưa duyệt in cả vỏ.** Mở SolidWorks/VTrans_R4_Direct.SLDASM và giữ 10 tệp SLDPRT cùng thư mục. Chọn Case - Closed hoặc PCB - Open. Bản lắp dùng SolidWorks Design Standard for Students 2027.

## Thay đổi

- Khôi phục đế nguyên bản ở commit 755618e, trước khi thêm thành bù. STL/Base.stl giống từng byte với bản gốc. Không có viền rời, đường rãnh dọc hay tấm ghép ở cổng. Giữ bo R4, bốn tâm vít, nắp nút, mic, vị trí nút và thân 90 × 70 × 53,5 mm.
- Lỗ ngoài trên thành phải rộng 9,54 mm, cao 3,76 mm, R1,58. Tâm Y = 35, Z = 32,3312 mm. USB4105 nhô 0,50 mm. Lỗ cách vỏ kim loại 0,30 mm. Bên trong có hai hốc cục bộ tránh tai ổ và mép PCB. Khe mép PCB 0,20 mm, thành còn mỏng nhất 0,30 mm ngay trước phần bo nhô. Kiểm tra lớp in ở vùng này.
- Tệp DXF chỉ có biên dạng lỗ mặt ngoài theo mm. Không dùng DXF để cắt xuyên cả hai hốc trong. 9 STL dùng chung hệ trục lắp ráp.

## Kiểm tra và giới hạn

- SolidWorks mở lại đủ 10 chi tiết, 272 khối bo, 0 giao khối giữa các chi tiết ở vị trí đóng. Khi mở báo 32 NeedsRegen, sau rebuild còn 0, Save3 thành công. Như R4, SLDPRT bo đã giản lược lớp nổi trang trí trên nền ampli, STEP giữ mô hình KiCad.
- Khi đã bắt bo lên đế, nắp cứng không thể hạ thẳng qua cổng. Ở độ nâng 1 mm, nắp giao cả PCB và ổ USB. Trượt ngang ở cao độ đóng cũng bị gờ đế và nút Vol chặn. Chưa xác minh được đường lắp giữ đồng thời cả đế cũ, USB nhô và nắp liền. Không ép nắp. Nếu bắt buộc lắp từ trên, cần đổi cấu trúc gá hoặc vị trí USB trong một phương án được duyệt riêng.
- Đây là kiểm tra hình học. Chưa thử mẫu thực, ép nhiệt, độ bền thành mỏng, dung sai máy in, độ kín, âm học và đường dây loa.

## Đề xuất, chưa thay đổi mạch hoặc đế

Bốn trụ Ø6 có lỗ trơn Ø3 sâu 8 mm. Lỗ bo Ø3,2. Vít máy M3 không bám trực tiếp vào lỗ trơn này. Nếu dùng nhựa nhiệt dẻo in FDM, thử trên mẫu trụ với 4 insert M2 dài 5 mm, OD 3,2 mm được chỉ định cho lỗ 3,0 mm, 4 vít M2 × 6 đầu thấp và 4 long đền cách điện Ø ngoài 5 mm dày 0,5 mm. Vít đi vào insert khoảng 3,9 mm. Dùng vòng định tâm có vai hoặc dưỡng khi siết vì độ rơ hướng kính 0,60 mm lớn hơn khe 0,30 mm của cổng. Đã kiểm khoảng trống đầu vít và long đền, chưa kiểm lực giữ. Nếu muốn giữ vít M3, chỉ dùng sau khi xác nhận có ren M3 thực hoặc duyệt thay đổi lỗ trụ. [Bảng chọn insert](https://www.3dprintergear.com.au/m2-brass-threaded-heat-set-insert).

Ưu tiên giữ một PCB. Đặt mic INMP441 cắm rào cái trên giá sát tâm nắp và dùng dây ngắn về J2/J3 đúng chân. Đệm mềm ôm quanh lỗ thu, tránh bịt lỗ hoặc truyền rung từ nút. Giữ WS2812B và ống dẫn sáng trên vị trí hiện hành. Đưa công tắc nhấn nhả thường hở MEET lên nắp, hai dây song song với SW5 về GPIO9 và GND. Chưa sửa phần điện. Cần thử nhiễu I²S, ánh sáng và tiếng nhấn khi thu. [Hướng dẫn ghép âm của TDK](https://invensense.tdk.com/documents/mems-microphones/app-notes-user-guides/an-1003-recommendations-for-mounting-and-connecting-invensense-mems-microphones.pdf).
