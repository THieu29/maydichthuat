# VTrans One R4 · KiCad 10

Mở `VTrans_One_R4.kicad_pro` với thư viện KiCad 10. Trong PCB Editor, nhấn Alt+3 để xem mô hình. Ảnh `routing.png` minh họa các nhóm đường mạch cùng hướng nhìn từ trên, ẩn vùng đổ đồng. Dùng tệp KiCad hoặc Gerber để đo.

## Lắp ampli

- U2 dùng footprint riêng `VTrans:adafruit-MAX98357_7Pin`. Chỉ hàn một hàng 7 chân Ø1 mm, bước 2,54 mm. Không có J4 hay lỗ cho cọc loa. Đấu hai dây loa vào OUT+ và OUT− trên module MAX98357A theo ký hiệu trên module. Không nối cực loa xuống GND.
- Nhìn từ mặt linh kiện, USB-C bên phải, cọc loa hướng về mép trên. Thứ tự hàng chân từ trái sang phải là LRC, BCLK, DIN, GAIN, SD, GND, VIN. GAIN nối GND, SD nối 3V3. Kiểm tra thứ tự thực trên module trước khi hàn.
- Đã căn tâm mô hình vào 7 lỗ. STEP cho khoảng 0,48 mm dưới chân cọc loa. Đo phần chân và mối hàn nhô xuống của module thật, bảo đảm không chạm bo khi lắp. Giữ dây loa xa mic và vùng anten.

## Đi dây và cơ khí

- Một bo 4 lớp, 1,6 mm danh định, ENIG. GND trên F.Cu, In1.Cu, B.Cu và 3V3 trên In2.Cu. Giữ stackup R2, vùng cấm anten, bốn lỗ Ø3,2 và GPIO. Khung bao 83,5 × 46,6 mm tính cả phần nhô USB. Vỏ ngoài 90 × 70 × 53,5 mm, miệng USB4105 nhô 0,5 mm. Dùng bộ vỏ R4 kèm theo.
- Hai đường D± đi trên F.Cu qua U6 và R6/R7, không đổi lớp. R8/R9 kéo riêng CC1 và CC2 xuống GND. Đã dịch J1, U6, R8 và R9 so với R2. Các tuyến I²S tới ampli đi thành nhóm ở B.Cu, mỗi tuyến đổi lớp một lần. I²S mic đi riêng. 5V_SYS trên F.Cu, đoạn C14 tới VIN ampli rộng 0,90 mm, không qua via. Giữ C4, C5 và C14.
- Tâm mic ở (45, 35) mm. J2/J3 dùng hai rào cái SMD. Khoảng cách hàng 7,62 mm và vị trí lỗ âm vẫn theo mô hình ước lượng. Ống âm trong bộ STEP và STL R4 ngắn hơn 0,0062 mm ở đáy để tiếp xúc với mic theo stackup hiện tại. Sai khác này nhỏ hơn dung sai in thông thường. Kiểm tra bằng mẫu thật.

## Tệp và kiểm tra

- `reports/` lưu kết quả KiCad 10.0.2 và kiểm tra độc lập. Hai tệp khoan PTH/NPTH nằm trong ZIP Gerber ở `production/`. BOM và CPL trong thư mục này chỉ gồm 40 linh kiện lắp máy. Kiểm tra lại mã hàng, chiều linh kiện và gốc xoay với nhà lắp ráp. BOM.csv ở thư mục gốc gồm cả phần lắp tay.
- STEP bo dùng gốc xuất 100 × 120 mm. STEP lắp ráp đặt bo tại Z = 29 mm. Kiểm tra giao khối tĩnh với các chi tiết vỏ bằng Open Cascade. Chưa mở lạnh bằng SolidWorks, chưa mô phỏng dây loa hay đo hành trình nút trên vật thật.
- Mẫu thử chưa duyệt sản xuất. Đối chiếu trở kháng USB với nhà PCB, thử nạp hai chiều, đo sụt áp và nhiệt khi phát loa đồng thời chạy Wi-Fi. Đo hàng chân mic, chiều cao socket, chiều dài chân cọc loa và khoảng hở sau khi siết bốn vít.
