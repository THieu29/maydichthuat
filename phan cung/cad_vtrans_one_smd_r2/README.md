# VTrans One • cơ khí R2

Bản thử lắp STEP/STL, đơn vị mm. Dùng hệ tọa độ của vtrans_go3_testfit.STEP. Giữ đáy, chân đế 7 mm, thân 90 × 70 × 53,5 mm, bốn tâm vít và vị trí mic. Biên bao gồm nút nhô ra và chân là X từ −1,6 đến 91,6, Y từ 0 đến 70, Z từ −7 đến 56,25. Chưa sửa file SolidWorks gốc.

| Chi tiết | Hình học lắp |
|---|---|
| PCB | Xuất từ KiCad với --user-origin 100x120mm rồi dịch +29,05 theo Z. X = Xpcb − 100, Y = 120 − Ypcb |
| M3 | Ø3,2 tại (10,24), (10,46), (80,24), (80,46) |
| Vol+ và Vol− | Hông trái Y 39,3 và 30,7. Z 31,645 |
| Power và Wi-Fi | Hông phải Y 52,1 và 17,9. Z 31,645 |
| USB-C | Hông phải Y 35, Z 32,3. Lỗ 14,4 × 8,4 R2,5. Mặt ổ ở X 85,5 |
| MEET | X 45, Y 15,5. Đầu trục Z 32,695. Hở danh nghĩa 0,15 |
| LED | X 45, Y 54,5. Ống dẫn sáng trong suốt đường kính 5,4 có bích |
| Mic | X 45, Y 35. Ống mềm Z 42,185 đến 51. Lòng Ø2,8 loe lên Ø7. Đo chiều cao rào cái khi cắm, điều chỉnh theo độ nén thực tế |

Lid thay thế toàn bộ nắp cũ. Các nắp hông có vai chặn, khe mỗi bên 0,30 mm, hở đầu nút 0,15 mm. Dùng đúng các STL cùng bản. Không in trục MEET hay ống mic dính vào nắp. Các tệp STL ở tọa độ lắp, đặt lại hướng từng chi tiết khi cắt lớp. In thử phần tiếp giáp và đo hành trình, chỉnh độ co, kiểm tra gờ chặn, giữ ống sáng và chống rung. Chưa thử độ kín hay lực nhấn.

Kiểm bằng Open Cascade trên khối tĩnh, ngưỡng thể tích giao 0,00001 mm³. Không phát hiện giao khối giữa các cụm vỏ, nắp, ống và PCB. Dưỡng mô phỏng vỏ đầu cáp 13,6 × 7,6 R2,25 từ X 85,55 và bốn dưỡng đầu vít Ø6 cao 3 từ Z 30,65 đều qua kiểm tra. Chưa gồm dây thật, đầu cắm kim loại, chuyển động, độ nén hay dung sai sản xuất. STEP lắp đã đọc lại được. Cả 9 STL kín cạnh và không có tam giác suy biến. Xem stl.txt.

Bước tiếp theo trong SolidWorks 2027 là nhập VTrans-One-R2-fit.STEP, kiểm tra theo chuẩn lắp cũ, xác minh lại bằng Interference Detection và thử hành trình với linh kiện thật trước khi tạo bộ SLDPRT/SLDASM riêng. File STEP lắp nằm trong gói xem thử cục bộ.

Dùng bo VTrans_One_R2.step 79,5 × 46,6 mm. Đo trên mô hình R2, tấm PCB cách nắp tối thiểu 0,20 mm. Hình học của các chi tiết vỏ giữ nguyên so với One R1.
