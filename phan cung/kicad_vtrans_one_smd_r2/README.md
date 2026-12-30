# VTrans One R2 • bản kiểm tra lắp ráp

Mở VTrans_One_R2.kicad_pro bằng KiCad 10 cùng thư viện chuẩn, mở PCB rồi nhấn Alt+3. Đây là mẫu thử chưa duyệt gia công. Bản v4 và nhánh YD một bo trước đây được giữ riêng.

## Thay đổi từ R1

- Tấm PCB giảm chiều sâu 9,9 mm. Diện tích theo đường bao ngoài giảm từ 4.070,69 còn 3.356,34 mm² (17,55%), chưa trừ lỗ khoan. Mép anten của WROOM nhô ra khoảng 5,85 mm theo STEP. Kích thước 79,5 × 46,6 mm chỉ áp dụng cho tấm PCB.
- Dời hai tụ C4 và C5, giữ vị trí các linh kiện còn lại, bốn tâm vít và GPIO. Bo nằm trong cùng bộ vỏ. Khoảng hở nhỏ nhất giữa vật liệu PCB với nắp là 0,20 mm trên STEP, cần thử dung sai thực tế.
- Đổ GND mặt trên và dưới, giữ GND lớp trong 1 và 3V3 lớp trong 2. Khe đổ đồng 0,20 mm. Thêm 33 via GND nối các vùng đồng, dùng chung một via GND cho C4/C5. Tổng 114 via. Không cho phép đồng dưới anten. Footprint WROOM cục bộ bỏ phần in lụa ngoài mép bo, giữ pad và vùng cấm.
- Báo cáo kiểm tra nằm trong reports. Khi mở KiCad, chọn hiển thị vùng đồng đã đổ. Nhấn B để tính lại sau mỗi lần chỉnh sửa.

## Phần điện

- Một PCB bốn lớp, khung bao 79,5 × 46,6 mm. F.Cu tín hiệu và nguồn, In1.Cu GND, In2.Cu 3V3, B.Cu tín hiệu. Khu vực anten WROOM cấm đồng trên cả bốn lớp. Kiểm tra lại khoảng cách đến kim loại, dây và âm thanh khi ráp.
- U1 ESP32-S3-WROOM-1-N16R8 hàn dán. Không nối IO35/36/37. Nút BOOT IO0 và RST EN phục vụ nạp ban đầu khi mở nắp. MEET 9, Wi-Fi 6, Vol+ 4, Vol− 5, RGB 48 qua 74AHCT1G125. Giữ nguyên firmware và GPIO.
- J1 GCT USB4105-GF-A là ổ cái 16 tiếp điểm USB 2.0, có ngàm xuyên lỗ. Hai chiều D− qua R6 22 Ω đến IO19, D+ qua R7 22 Ω đến IO20, TVS USBLC6-2SC6. R8/R9 mỗi chân CC một điện trở 5,1 kΩ 1% xuống GND. Không có USB PD. Chưa xác nhận dòng cấp khi vừa phát loa vừa chạy Wi-Fi. Không mặc định mọi cổng máy tính cấp đủ dòng.
- SW1 nhấn nhả điều khiển MAX16054 và AO3401A bật/tắt 5V_SYS. Mạch chốt vẫn dùng VBUS khi tắt. Cắm cáp dữ liệu, bật nguồn, giữ BOOT, nhấn rồi nhả RST, nhả BOOT khi cần vào download mode. Xác định lại cổng COM thực tế.
- MAX98357A U2 dùng VIN 5V_SYS, SD 3V3, GAIN GND, BCLK 18, LRC 8, DIN 7. Dùng hai chân thẳng nối đầu ra từ module xuống bo nếu dùng J4 thay cọc loa trên module. Kiểm tra cực theo dấu in khi lắp. Theo mô hình nhìn từ trên, chân trái số 9 là + và phải số 8 là −. Hai pad dán J4 hàn dây loa 4 Ω cần neo chống kéo. Không nối cực loa nào với GND.
- BOM.csv có tọa độ tâm footprint theo hệ vỏ, không phải CPL. Chọn đúng biến thể SOT-23 theo chân sơ đồ, kiểm tra điện dung hiệu dụng dưới điện áp làm việc. Hai dãy socket, phần thân mic và các nút hông dùng mô hình ước lượng cho việc kiểm tra lắp. Vỏ USB và chân module ampli có chi tiết xuyên lỗ.

## Mic và âm học

- Xem [ảnh mặt có lỗ âm](https://file.thegioiic.com/upload/large/32453.jpg) và [sản phẩm](https://www.thegioiic.com/inmp441-microphone-da-huong). Lắp module tròn ở (45,35) mm, hướng lỗ lên nắp. Nhìn từ phía linh kiện với USB bên phải và anten phía dưới. Theo chiều trái sang phải, hàng trên J2 là GND, 3V3, SD (17). Hàng dưới J3 là L/R nối GND, WS (16), SCK (15). Đối chiếu chữ trên bo trước khi cắm vì giắc không có khóa chống đảo.
- Hai rào cái SMD 1×3 bước 2,54 mm và hai hàng đực dưới mic. Khoảng cách tâm hai hàng **tạm lấy 7,62 mm**. Đo mẫu thật, đường kính, vị trí lỗ thu và chiều cao sau cắm trước khi đặt bo. Không suy ra kích thước module từ kích thước chip MEMS.
- Ống Mic_boot trục đứng, vật liệu mềm, không che lỗ. Tách ống khỏi khoang loa. Đặt thiết bị giữa bàn, đo cùng một câu ở tám góc cách nhau 45° với cùng khoảng cách và mức âm, so mức tín hiệu, nhiễu, nhận dạng và tiếng vọng lúc phát loa. Một mic đa hướng chưa bảo đảm chất lượng đồng đều trong phòng 20–25 m².

## Kiểm chứng và giới hạn

KiCad 10.0.2, ERC và DRC có đối chiếu sơ đồ, 0 vi phạm, 0 kết nối hở, 0 sai khác. Xem reports. Lặp lại tại thư mục dự án bằng các lệnh sau.

    kicad-cli sch erc --exit-code-violations -o erc.rpt VTrans_One_R2.kicad_sch
    kicad-cli pcb drc --refill-zones --all-track-errors --schematic-parity --exit-code-violations -o drc.rpt VTrans_One_R2.kicad_pcb
    kicad-cli pcb export step --user-origin 100x120mm --subst-models -o VTrans_One_R2.step VTrans_One_R2.kicad_pcb

Trước khi duyệt cần đối chiếu pinout thật của module và footprint, kiểm tra stackup, trở kháng và ghép cặp D±, via trong pad tản nhiệt, dòng khởi động, sụt áp và nhiệt TLV75733 khi Wi-Fi và loa cùng tải. Kiểm tra nạp USB cả hai chiều cắm, mic, loa, phím và LED trên mẫu. Chưa kiểm thử RF, âm học, nhiệt hay chống nước. Không dùng Gerber của bản cũ.

Tài liệu [WROOM](https://documentation.espressif.com/esp32-s3-wroom-1_wroom-1u_datasheet_en.pdf), [Espressif](https://docs.espressif.com/projects/esp-hardware-design-guidelines/en/latest/esp32s3/schematic-checklist.html), [MAX16054](https://www.analog.com/media/en/technical-documentation/data-sheets/max16054.pdf), [TLV757P](https://www.ti.com/lit/ds/symlink/tlv757p.pdf).
