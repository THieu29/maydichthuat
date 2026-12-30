# VTrans One R4 • Lắp bo và vỏ

Mở `SolidWorks/VTrans_R4_Fit.SLDASM` trong SolidWorks 2027, giữ 10 tệp SLDPRT cùng thư mục. Trong ConfigurationManager → Display States, nhấp đúp **PCB - Open** để xem bo hoặc **Case - Closed** để xem hộp hoàn chỉnh. Bốn chi tiết được ẩn ở chế độ mở gồm nắp, nút MEET, ống mic và dẫn sáng. Bản này lưu từ SolidWorks Design Standard for Students 2027 SP0.0.

## Cách lắp

1. Dùng đồng bộ đáy và nắp trong bộ R4 này. Rãnh trên nắp thông xuống dưới để đi qua USB khi hạ nắp. Phần thành bù liền đáy che rãnh sau khi lắp. Đáy bo tựa ở Z = 29 mm, miệng USB4105 ra ngoài 0,50 mm. Không cần sửa bo hay mài mép PCB.
2. Lắp và đi dây loa trước khi đóng hộp. Đấu vào OUT+ và OUT− của MAX98357A. Giữ dây ngoài vùng vít, nút, anten và ống mic. Kiểm tra mối hàn dưới cọc loa, khoảng hở danh định chỉ khoảng 0,48 mm.
3. Đặt bo thẳng vào bốn trụ, thử bốn vít M3 tại (10,24), (10,46), (80,24), (80,46) mm. Định vị cả bốn trước khi siết. Không ép bo cong. Cắm mic đúng chân, lỗ thu hướng lên tại tâm (45,35).
4. Gắn nút hông, MEET, ống âm và dẫn sáng vào nắp. Hạ nắp thẳng, để khe hông ôm qua USB và khớp với thành bù trên đáy. Kiểm tra nút nhả tự do và đầu cáp cắm hết hành trình.

## Kích thước kiểm tra

| Hạng mục | Kết quả danh định |
|---|---|
| Thân | 90 × 70 × 53,5 mm, chân 7 mm |
| USB-C | Mặt trên cách nắp 0,4888 mm. Phần PCB nhô cách hai bên 0,55 mm và cách thành bù phía dưới 0,45 mm. Khe giữa thành bù và nắp 0,35 mm mỗi bên |
| Bo | 83,5 × 46,6 mm tính cả phần nhô USB. Bốn trụ cùng cao 29 mm. Dưỡng thân vít Ø3 qua lỗ Ø3,2 có khe hướng kính 0,10 mm |
| Nút | Khe đến công tắc hông 0,20 mm, MEET 0,1938 mm. Đã tăng khe vai và gờ dẫn MEET lên 0,20 mm |
| Mic và LED | Ống âm tiếp xúc danh định với mic và nắp. Dẫn sáng cách LED 0,3438 mm |

## Đã kiểm tra

- SolidWorks mở lại sau khi đóng toàn bộ tài liệu của cụm. Cả 10 chi tiết cố định ở gốc chung, không có chi tiết bị suppress. Kiểm tra Interference Detection giữa các chi tiết, bao gồm chi tiết ẩn, được 0 giao khối. Không coi tiếp xúc là giao khối, không tính nội bộ từng chi tiết đa khối. Khi mở, SolidWorks báo 32 (NeedsRegen). Sau rebuild, NeedsRebuild2 = 0, Save3 thành công, lỗi 0, cảnh báo 0.
- Kiểm tra khối bo bằng thể tích và trọng tâm. 271 khối khớp STEP KiCad. SolidWorks tách lỗi lớp in mỏng của ampli nên riêng tấm nền U2 được dựng lại từ biên và lỗ mặt đáy, dày 1,55 mm, bỏ nổi bề mặt tối đa 0,03 mm. Tổng 272 khối bo. STEP vẫn giữ hình học đầy đủ.
- Open Cascade kiểm tra thêm 16 mức nâng nắp từ 36 đến 0,05 mm, dưỡng quét tại cổng USB, vỏ đầu cáp 13,6 × 7,6 mm và bốn dưỡng đầu vít Ø6 cao 3 mm. Năm nút được thử ở 0,10 / 0,19 / 0,20 / 0,30 / 0,40 / 0,50 mm. Sau khi chạm công tắc, phép thử chỉ kiểm vật cản ngoài công tắc đích. Không thấy giao thể tích trên 0,00001 mm³. Xem `Fit-check.txt`.
- 9 STL theo hệ tọa độ lắp ráp, đơn vị mm. Đã kiểm tra cạnh kín và tam giác suy biến. Đặt lại hướng in từng chi tiết.

## Giới hạn

Cần đo mic thật (khoảng cách hàng giả định 7,62 mm), dung sai in, chân cọc loa và đầu cáp. Chưa mô phỏng lực, độ nén gioăng, dây và loa thật hoặc độ kín nước. Khe vít nhỏ, nên thử mẫu trước khi in cả bộ. Các chi tiết là khối nhập, chưa gán mate chuyển động.
