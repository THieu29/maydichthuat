# VTrans Go3 | Phương án kiểm tra cơ khí và PCB

Giữ cấu trúc thư mục lib khi mở từng dự án. Chưa đặt mạch trước khi xác nhận cơ khí MH3, ren cột, đầu dây và nút bấm. Kiểm tra SD/GAIN của U2 theo trạng thái đồng bộ của nhánh dùng để sản xuất.

## Kiểm chứng

- KiCad CLI 10.0.2, chạy riêng từng bo với pcb drc --refill-zones --all-track-errors --schematic-parity --format json. Xem báo cáo *_drc_violations.json của từng bo. Không thêm ngoại lệ hay thay đổi mức DRC.
- STEP kiểm tra ghép từ 7 chi tiết cơ khí và 4 bo xuất mới. OpenCascade kiểm tra các bo phụ so với vỏ, nắp nút, PCB1 và linh kiện trên cùng bo. Không phát hiện giao khối trong phạm vi này. Chưa kiểm hết dây, chân hàn, các vị trí khi nhấn, dung sai in, ren hoặc khả năng tháo lắp. Tệp SolidWorks gốc chưa được thay đổi.
- PCB1 giữ 4 lỗ Ø3,2 tại (60,96), (60,74), (130,96), (130,74) mm trong KiCad. Mô hình trục Ø3 cho khe bán kính 0,10 mm mỗi lỗ. MH3 nằm dưới U3 nên thiết kế tích hợp lỗ này vào footprint riêng của cụm USB-C. KiCad không kiểm tra khoảng hở nội bộ này. Dùng riêng phép đo 3D với bao đầu vít Ø4,2 × 1,0 mm. Khe nhỏ nhất đến module 0,30 mm và pad VBUS 0,25 mm ở vị trí danh nghĩa. Không dùng đầu M3 thông thường. Cần xác nhận có vít phù hợp, cách điện, dung sai lệch tâm, ren cột, thử bắt trước khi lắp U3 và kiểm tra tháo bảo trì. Không suy ra độ bền từ phép đo hình học.
- PCB2 giữ JST-XH 3P, chuyển J_L1 đến (62,50 ; 49,00) mm, dịch hai tâm công tắc ra ngoài 0,40 mm mỗi bên. Khe tới nắp mỗi bên 0,155 mm ở trạng thái nghỉ. Kiểm tra thực tế nhấn nhả và chỗ cắm dây trước khi chốt.
- PCB3 bỏ header J_R1, hàn 4 dây vào lỗ Ø1,0 mm từ mặt sau, giữ JST-XH 4P tại J_RIGHT trên PCB1. Dùng dây có tiết diện phù hợp dòng tải và cố định chống kéo. Kiểm tra thông mạch, cực tính và cách ly +5V với GND trước cấp nguồn.
- PCB4 dịch J_T1 từ Y=63 đến 62,285 mm. Giữ nguyên mic, LED và MEET. Chú ý khe sát hàng chân RGB và mic, kiểm tra mối hàn và đầu cắm thực tế.

## Đấu dây PCB3

Nhìn từ mặt linh kiện PCB3, POWER bên trái và Wi-Fi bên phải. Từ mặt sau phải đảo trái phải. Pad 1 hình vuông.

| Vị trí mặt trước | J_R1 | Tín hiệu | J_RIGHT |
|---|---|---|---|
| Trên trái | 2 | +5V_SYS | 2 |
| Trên phải | 3 | BTN_WIFI | 3 |
| Dưới trái | 4 | GND | 4 |
| Dưới phải | 1 | VBUS_IN | 1 |

Kiểm tra lại thứ tự theo số pad khi bấm dây. Không dùng thứ tự đọc theo hàng.
