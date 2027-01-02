# Trạng thái Mảng Phần cứng — ESP32-S3 / KiCad 10 / SolidWorks 2027 (`phan cung/`)

## Tổng kết ngày 2027-01-02

- **Updated:** 2027-01-02 23:07 (+07)
- **Agent:** ChatGPT/Codex
- **Commit:** cf53459 (base)
- **State:** IN_PROGRESS

## Completed Since Last Sync
- edcd64b khôi phục đế cũ, khoét USB-C trực tiếp, SolidWorks R4 Direct 0 giao khối tĩnh. 9e50d0b, 904a82b và cf53459 cập nhật quy tắc usage và thông điệp commit.
- R5 đang ở workspace work/r5. Đã đi lại nguồn, USB, I2S, phím và RGB, đổ lại đồng. KiCad 10.0.2 ERC/DRC, chân hở và sai khác sơ đồ đều 0. STEP khớp 272 khối theo tâm, thể tích và hộp bao.

## Next Steps
1. Nới khe via GND U5.3, chạy lại KiCad, xuất lại tệp gia công và kiểm tra SolidWorks R5.

## Blocker / Takeover Request
- Nắp R4 Direct vướng USB khi hạ thẳng. Chưa xác minh đường lắp hoặc mẫu vật lý. Chưa duyệt in và gia công.

## Cross-Stream Impact
- Giữ GPIO, cơ khí, API và schema.

---

## Lịch sử kiểm tra PCB R4

- **Updated:** 2027-01-02 22:52 (+07)
- **Agent:** ChatGPT/Codex
- **Commit:** `904a82b` (base) + R4 Direct trong commit này
- **State:** IN_PROGRESS

## Completed Since Last Sync
- `phan cung/cad_vtrans_one_smd_r4_direct/SolidWorks/VTrans_R4_Direct.SLDASM` khôi phục đế trước thành bù, STL trùng từng byte với 755618e. Bỏ viền và rãnh dọc. Khoét thành nắp 9,54 × 3,76 mm R1,58, khe 0,30 mm quanh USB, mép PCB cách hốc trong 0,20 mm. Hai ngàm USB được tránh bằng hốc cục bộ phía trong. Giữ độ nhô 0,50 mm.
- SolidWorks 2027 mở lại đủ 10 chi tiết, 272 khối bo, 0 giao khối tĩnh. Sau rebuild hết yêu cầu dựng lại, Save3 sạch. 9 STL kín. Xem Fit-check.txt để phân biệt trạng thái đóng và chuyển động lắp.
- Đã kiểm tra quy tắc cập nhật bàn giao và tổng kết ngày khi usage còn ≤5% trong 8 tệp hướng dẫn và Rule 6 của handoff/PROTOCOL.md. Commit 9e50d0b và 904a82b đã có trên main.

## Next Steps
1. Chọn cách lắp cơ khí trước khi in cả bộ. Thử trụ bằng insert M2 dài 5 mm OD 3,2, vít M2 × 6 và vòng định tâm cách điện nếu đế in FDM nhiệt dẻo. Đo mic, thử mic và MEET trên nắp bằng dây ngắn, giữ LED cùng ống dẫn sáng. Chưa sửa PCB.

## Blocker / Takeover Request
- Không thể hạ nắp thẳng qua USB khi bo đã cố định. Trượt ngang cũng vướng gờ đế, Vol và góc bo. Chưa xác minh đường lắp khả thi cho nắp liền. Không duyệt in nguyên bộ, không tự thay đế hoặc dịch PCB.

## Cross-Stream Impact
- Giữ nguyên PCB R4, GPIO, firmware, API, schema. Phương án ốc và mic, RGB, MEET mới là đề xuất.

---

## Lịch sử kiểm tra PCB R4

- **Updated:** 2026-12-31 04:51 (+07)
- **Agent:** ChatGPT/Codex
- **Commit:** `3e87a3d` (base) + vỏ R4-USB trong commit này
- **State:** READY

## Completed Since Last Sync
- `phan cung/cad_vtrans_one_smd_r4_usb/SolidWorks/VTrans_R4_USB.SLDASM` dùng bo R4. Đo USB4105 8,94 × 3,16 mm R1,28 trên STEP. Tạo viền rời lắp phẳng có lỗ 9,54 × 3,76 mm R1,58, hở 0,30 mm. Giữ USB nhô 0,50 mm. Cập nhật đáy, nắp, xuất STEP, STL, DXF và ảnh cận cảnh trong thư mục mới.
- SolidWorks mở lại đủ 11 chi tiết, 272 khối bo. Interference Detection = 0. Cảnh báo 32 NeedsRegen khi mở, sau rebuild NeedsRebuild2 = 0 và Save3 thành công. Open Cascade kiểm tra 16 vị trí nắp và 14 vị trí đưa viền từ ngoài. Hai va chạm trong phép thử lắp sai thứ tự xác nhận phải tháo viền trước khi nhấc nắp.

## Next Steps
1. In thử USB-face-down.stl, đo lỗ và thử đầu cáp hai chiều trên bo thật. Kiểm tra phần mỏng 0,30 mm và lớp dán 0,10 mm. Dùng cùng bộ Base, Lid, USB mới. Đóng nắp trước, gắn viền sau.

## Blocker / Takeover Request
- Không cần tiếp quản CAD. Chưa thử mẫu thật hoặc kiểm tra độ kín.

## Cross-Stream Impact
- Giữ nguyên PCB, vỏ ngoài 90 × 70 × 53,5 mm, vít, tâm mic, GPIO, API và schema. Giữ bộ R4 trước đây riêng.

---

## Lịch sử kiểm tra PCB R4

- **Updated:** 2026-12-31 04:41 (+07)
- **Agent:** ChatGPT/Codex
- **Commit:** `755618e` (base) + bản lắp SolidWorks R4 trong commit này
- **State:** READY

## Completed Since Last Sync
- Trong `phan cung/cad_vtrans_one_smd_r4/`, đã xử lý điểm kẹt khi hạ nắp qua USB-C bằng rãnh thông xuống dưới và thành bù liền đáy. Khe mép bo 0,55 mm, phía dưới 0,45 mm và trên USB 0,4888 mm. Khe vai và gờ MEET 0,20 mm. Thay STEP và STL Base, Lid, Meet.
- `SolidWorks/VTrans_R4_Fit.SLDASM` với 10 SLDPRT và hai display state PCB - Open / Case - Closed. Đóng hết tài liệu và mở lại trong SolidWorks 2027, đủ 272 khối bo, Interference Detection giữa chi tiết = 0. OpenDoc6 cảnh báo 32 NeedsRegen, sau rebuild NeedsRebuild2 = 0 và Save3 err/warn = 0. Riêng tấm nền ampli trong SLDPRT dùng mặt đáy đùn 1,55 mm, lược lớp nổi tối đa 0,03 mm. STEP giữ nguyên hình học bo.
- Open Cascade kiểm 16 vị trí nâng nắp, 4 dưỡng vít, cáp và 5 nút, không thấy giao khối. 9 STL kín cạnh. Xem README.md và Fit-check.txt cùng thư mục.

## Next Steps
1. Thử lắp thật với mic tròn, hàng rào 7,62 mm, loa và dây, đo chân cọc loa, hành trình nút và cáp trước khi duyệt in/gia công.

## Blocker / Takeover Request
- Không còn chặn kiểm tra SolidWorks. Mẫu vật lý và độ kín chưa được xác nhận.

## Cross-Stream Impact
- Giữ nguyên PCB, Gerber, firmware, GPIO, API và schema. Giữ thân 90 × 70 × 53,5 mm, bốn tâm vít, tâm mic và USB-C nhô 0,50 mm. Dùng đồng bộ đáy, nắp và MEET mới.

---

## Lịch sử kiểm tra PCB R4

- **Updated:** 2026-12-31 04:26 (+07)
- **Agent:** ChatGPT/Codex
- **Commit:** `1c4ca21` (base) + R4 trong commit này
- **State:** BLOCKED_NEED_OTHER_AGENT

## Completed Since Last Sync
- `phan cung/kicad_vtrans_one_smd_r4/VTrans_One_R4.kicad_pro` kế thừa R2 local của Antigravity và phần USB nhô 0,5 mm của R3. Bỏ U2.8/U2.9 khỏi sơ đồ, thư viện và bo. Đấu loa vào cọc OUT± của MAX98357A. Hàng U2 giữ 7 lỗ Ø1 mm. Đi lại nguồn, I²S, USB và phím. 5V_SYS và USB D± không đổi lớp. Đã đổ lại đồng 4 lớp.
- KiCad 10.0.2 ERC, DRC, unconnected và schematic parity đều 0. Kiểm tra Gerber và Drill xác nhận U2 chỉ còn 7 chân. Xuất lại BOM, CPL 40 linh kiện SMT, STEP và ảnh. Xem `reports/QA.txt`.
- `phan cung/cad_vtrans_one_smd_r4/VTrans-R4-fit.STEP` mở lại 281 khối, 0 giao khối tĩnh giữa cụm PCB và vỏ theo Open Cascade. Căn lại mô hình U2, sửa đáy ống âm 0,0062 mm theo stackup. 9 STL kín cạnh.

## Next Steps
1. Đo khoảng hở chân cọc loa thực (STEP khoảng 0,48 mm), rào mic 7,62 mm và hành trình nút. Xác nhận trở kháng USB, thử nạp hai chiều và tải loa + Wi-Fi trước khi duyệt sản xuất.

## Blocker / Takeover Request
- Antigravity mở `phan cung/cad_vtrans_one_smd_r4/VTrans-R4-fit.STEP` bằng SolidWorks 2027, lưu riêng bộ R4, mở lạnh và chạy Evaluate → Interference Detection. Kiểm tra thêm dây loa và dung sai thực. Không dùng bộ Gerber R2 cho R4.

## Cross-Stream Impact
- Giữ GPIO, firmware, API, schema, tâm mic, bốn vị trí vít và kích thước thân. Dùng bo và vỏ R4 cùng nhau.

---

## Lịch sử trước R4

- **Updated:** 2026-12-30 21:12 (+07)
- **Agent:** ChatGPT/Codex
- **Commit:** ff73c43 (base) + bộ lắp SolidWorks R2 trong commit này
- **State:** READY

## Completed Since Last Sync
- Đã ướm bo R2 và chỉnh vỏ riêng trong `phan cung/cad_vtrans_r2_box/`. PCB tựa bốn trụ Z 29. Mở khoảng tránh hai trụ góc phải, tăng khe mép bo và nắp từ 0,20 lên 0,6012 mm. Căn USB-C, ty nút và vòng định tâm mic/LED. Giữ tâm vít, mic và kích thước ngoài.
- SolidWorks 2027 `SolidWorks/VTrans_R2_Box.SLDASM` mở lạnh 10/10 chi tiết đúng tệp, 0 va chạm giữa các chi tiết, mở và Save3 đều err=0 warn=0. Đã gộp bo 271 khối, đơn giản hóa bề mặt nền module ampli trên Part như README. STEP giữ hình học gốc của bo.
- Open Cascade kiểm 14 vị trí hạ nắp, 5 mức nhấn mỗi nút, dưỡng M3 và thân cáp. STEP đọc lại 280 khối. 9 STL kín cạnh. Mốc kiểm mô hình đã xong, chưa duyệt sản xuất.

## Next Steps
1. Đo mic thật, hai hàng rào, hành trình các nút và thân cáp. In thử nhóm nắp, nút và ống cùng phiên bản. Kiểm dây loa, độ nén ống và dung sai lắp.
2. Xác nhận điện, nhiệt và âm học trên mẫu trước khi sản xuất.

## Blocker / Takeover Request
- Không còn chặn ở bước SolidWorks. Chưa có phép đo mẫu vật lý.

## Cross-Stream Impact
- Không đổi GPIO, PCB, firmware, API hoặc schema. Dùng bộ vỏ này với `kicad_vtrans_one_smd_r2`.

---

## Nhật ký trước khi thử lắp R2

- **Updated:** 2026-12-30 20:37 (+07)
- **Agent:** ChatGPT/Codex
- **Commit:** 8a968f0 (base) + VTrans One R2 trong commit này
- **State:** BLOCKED_NEED_OTHER_AGENT

## Completed Since Last Sync
- Dùng `phan cung/kicad_vtrans_one_smd_r2/VTrans_One_R2.kicad_pro`. Giữ dự án R1 riêng. Thu PCB còn 79,5 × 46,6 mm, diện tích đường bao 3.356,34 mm², giảm 17,55%. Chỉ dời C4/C5. Giữ bốn vít, USB-C, nút, tâm mic, GPIO và kích thước vỏ.
- F.Cu / B.Cu / In1.Cu đổ GND, In2.Cu đổ 3V3, thêm 33 via nối đất. Đã lưu vùng đổ, kiểm tra vùng cấm đồng anten. KiCad 10.0.2 `sch erc` và `pcb drc --refill-zones --all-track-errors --schematic-parity` đạt 0 vi phạm, 0 hở, 0 sai khác.
- `phan cung/cad_vtrans_one_smd_r2/VTrans-One-R2-fit.STEP` đã đọc lại. Đã vát góc cạnh ampli để loại giao khối với nắp. Open Cascade không phát hiện va chạm tĩnh. Khe tấm PCB với nắp nhỏ nhất 0,20 mm. Anten nhô khỏi mép PCB khoảng 5,85 mm.

## Next Steps
1. Xác minh dung sai thật tại góc vát, chân nút và USB-C. Đo hai hàng mic (7,62 mm tạm), chiều cao lắp và đầu ra ampli.
2. Kiểm tra stackup, USB D±, nhiệt, dòng tải và thử nạp hai chiều trước khi duyệt sản xuất.

## Blocker / Takeover Request
- Antigravity mở `phan cung/cad_vtrans_one_smd_r2/VTrans-One-R2-fit.STEP` trong SolidWorks 2027, lưu bộ chi tiết riêng, mở lạnh và chạy Evaluate → Interference Detection. Kiểm tra hành trình, dung sai và thử phần cứng thật.

## Cross-Stream Impact
- Không đổi GPIO, firmware, API, schema hoặc vỏ ngoài. Dùng PCB R2 với STEP R2.

---

## Nhật ký VTrans One R1

- **Updated:** 2026-12-30 20:20 (+07)
- **Agent:** ChatGPT/Codex
- **Commit:** 04caa01 (base) + VTrans One R1 trong commit này
- **State:** BLOCKED_NEED_OTHER_AGENT

## Completed Since Last Sync
- Thêm `phan cung/kicad_vtrans_one_smd/VTrans_One.kicad_pro`, schematic, PCB bốn lớp, BOM, thư viện, ảnh và reports. WROOM-1-N16R8 dán, USB4105 cái cấp nguồn và USB gốc, INMP441 tròn cắm hai rào cái, MAX98357A. KiCad 10.0.2 `sch erc` và `pcb drc --refill-zones --all-track-errors --schematic-parity` đều sạch, không hở mạch, đã mở PCB Editor.
- Thêm `phan cung/cad_vtrans_one_smd/` gồm STEP lắp, STEP bo và 9 STL. Bản dùng nắp hông mới, trục MEET, ống sáng và ống mic. Giữ thân 90 × 70 × 53,5, bốn vít, mic (45,35). Không phát hiện giao thể tích tĩnh trong Open Cascade kể cả dưỡng đầu vít Ø6 × 3 và đầu cáp 13,6 × 7,6. Đã đọc lại STEP, kiểm lưới kín 9/9. Không sửa mẫu YD cũ.

## Next Steps
1. Đo INMP441 thật (thứ tự chân, khoảng cách hàng tạm 7,62 mm, chiều cao cắm, lỗ âm), đầu ra ampli, đầu cáp và nút. Kiểm stackup, D±, nguồn, nhiệt và dòng khởi động trước khi duyệt PCB.
2. Nhập STEP trong SolidWorks, thử hành trình nút, in nháp cụm tiếp giáp, kiểm cấp nguồn và nạp USB hai chiều, thu phát và thử tám góc quanh bàn trên mẫu.

## Blocker / Takeover Request
- Antigravity mở `phan cung/cad_vtrans_one_smd/VTrans-One-fit.STEP` trong SolidWorks 2027, lưu thành bộ SLDASM/SLDPRT riêng, mở lạnh và chạy Evaluate → Interference Detection. Đối chiếu mẫu thật và ghi kết quả trước khi đặt bo. Chưa có xác nhận phần cứng hay kiểm thử âm học.

## Cross-Stream Impact
- Giữ nguyên GPIO, API, schema và firmware. SW1 nhấn nhả qua MAX16054 + AO3401A, VBUS vẫn nuôi mạch chốt. Xác minh lại COM khi nạp.

---

## Nhật ký bàn giao trước VTrans One R1

- **Updated:** 2026-12-29 20:01 (+07)
- **Agent:** ChatGPT/Codex
- **Commit:** f06470d (base) + sửa 4 PCB trong commit này
- **State:** BLOCKED_NEED_OTHER_AGENT

## Completed Since Last Sync
- KiCad 10.0.2 pcb drc --refill-zones --all-track-errors --schematic-parity --format json. Cả 4 PCB đạt 0 lỗi, 0 cảnh báo, 0 unconnected, 0 sai khác schematic. Không hạ rule hay thêm ngoại lệ. Cập nhật STEP, report và README trong phan cung/kicad_vtrans_go3.
- PCB1 vẫn 4 lỗ Ø3,2. Tích hợp MH3 trong footprint U3. OpenCascade đo bao đầu vít M3 Ø4,2 cao 1,0 mm cách U3 0,30 mm, cách pad VBUS 0,25 mm. Không dùng đầu vít lớn hơn. Kiểm tra ren và lắp MH3 trước U3. PCB2 dời J_L1 tới (62.5,49), hai SW Vol ra ngoài 0,4 mm mỗi bên. Khe nắp nghỉ 0,155 mm.
- PCB3 bỏ JST phía J_R1 do va SW_PWR và SW_WIFI, thay bằng 4 pad dây, vẫn cắm JST-XH 4P vào J_RIGHT. Xem bảng dây README. PCB4 dịch J_T1 tới Y=62,285 mm. Giữ nguyên mic và LED. Kiểm tra STEP mới của 3 bo con với vỏ, nút và bo chính không thấy giao khối. Không thay SLDPRT/SLDASM.
- Các thay đổi song song U2 SD/GAIN ở máy không gộp vào commit này. DRC đạt cả khi tách thay đổi đó. Cần đồng bộ riêng U2 trước sản xuất.

### Trước khi xử lý courtyard
- PCB1: đi lại +5V_SYS và GND trong đường bao, bỏ via ngoài bo, nối đặc GND U1.22, chỉnh BTN_WIFI. Thu đồng 15 pad U1 (24–30, 34–36, 40–44) còn 1.70 × 2.00 mm, đồng bộ YD-ESP32-S3.kicad_mod. Giữ nguyên tâm, khoan 1 mm, GPIO, đường bao và vị trí module.
- PCB2: mở rộng vùng GND tới Y=48 mm để J_L1.3 đủ nhánh nhiệt. KiCad CLI 10.0.2 pcb drc --refill-zones --all-track-errors --schematic-parity: PCB1 32 → 1 lỗi, PCB2 3 → 2 lỗi, 0 unconnected. PCB3/4 giữ nguyên 6/2 lỗi. Không loại trừ lỗi. Còn 11 lỗi courtyard và cảnh báo silk, thư viện, parity MH1–4. Chưa đặt mạch.

### Kiểm tra trước sửa
- Kiểm tra d1caf13 trên bản sao bằng KiCad 10.0.2 (kicad-cli pcb drc --refill-zones --all-track-errors --schematic-parity --format json). Cả 4 bo 0 unconnected nhưng còn 43 lỗi DRC. Chưa đặt PCB.
- PCB1 có 32 lỗi. Hai via GND (125.2,108.20368) và (126.8,108.20368) mm nằm ngoài biên dạng tại góc khoét X > 124.5, Y > 105. Đường GND cắt Edge.Cuts, via +5V_SYS (124.2,110.5) cách biên 0 mm. Tổng 9 lỗi mép, 21 clearance (BTN_WIFI tới U1.26 chỉ 0.02 mm so với 0.20 mm), MH3 trong courtyard U3 và thermal U1.22.
- PCB2 có 2 lỗi courtyard J_L1/SW_VOL_UP và thermal J_L1.3. PCB3 có 6 lỗi courtyard J_R1/SW_PWR/SW_WIFI. PCB4 có 2 lỗi courtyard MOD_MIC/J_T1. Cần kiểm tra chân hàn thực tế ở hai mặt.
- 7 STL có cạnh ghép kín sau làm tròn 0.00001 mm, không có tam giác diện tích 0. Đáy và thân rộng 90 × 70 mm. Mặt cắt thẳng cho khe danh nghĩa mỗi bên 0.30 mm ở thân nút, 0.10 mm tại gờ (7.8/8 và 21.8/22 mm nếu đồng tâm). Rãnh gioăng rộng 1.50 sâu 0.80 mm tại giữa cạnh. Chưa xác nhận độ nén, hành trình hoặc độ kín.

### Mốc phần mềm trước
- MEET gửi tên mặc định từ vtrans_client.h. FastAPI local đặt Cuộc họp 1, 2, 3… theo chủ thiết bị. Giữ tên tùy chỉnh và các phiên cũ. Không cần nạp firmware.
- pytest 28/28, Flutter analyze sạch và test 119/119. VTrans-Uvicorn đã nạp bản mới, healthz 200. Ruff còn 6 cảnh báo E501 có từ trước.

### Mốc trước
- **Thêm Captive Portal SoftAP `VTrans-Go3-Setup` (`phan cung/vtrans_esp32s3/wifi_portal.h`):**
  - Tự phát Wi-Fi mở `VTrans-Go3-Setup` (`192.168.4.1`) kèm DNS wildcard (cổng 53) & route Captive Portal đa nền tảng (Android/iOS/Windows) khi chưa lưu Wi-Fi hoặc hết thời gian kết nối.
  - Giao diện web responsive quét mạng 2.4 GHz (chạm chọn SSID), nhập mật khẩu, tùy chọn `Server URL`/`Device Token` (không lộ mật khẩu/token cũ), SVG inline (không emoji).
  - 3 API JSON có CORS + Private-Network: `GET /api/info`, `GET /api/scan`, `POST /api/connect` (lưu NVS, giữ AP nếu sai mật khẩu, tự tắt AP sau `1.5s` khi kết nối thành công).
  - Nút Wi-Fi (`GPIO 6`): nhấn ngắn kết nối lại; **nhấn giữ `2.5s`** mở ngay Portal (`PortalMode`, LED tím nhấp nháy `350 ms`). Thêm lệnh Serial `portal` và `portal-stop`.
- **Nạp & xác minh trực tiếp trên `COM9` (`CH343`, `CDCOnBoot=default`, `--jobs 1`):**
  - Flash `1,124,235 B (35%)`, RAM `63,460 B (19%)` → `Hash of data verified`.
  - Log `status` (`115200`): `PSRAM free: 7,569,892 bytes`, `Mic I2S0: OK`, `Loa I2S1: OK`, **`Portal AP: BAT - VTrans-Go3-Setup @ http://192.168.4.1`**, `Server URL: http://192.168.3.120:8000`, `Device Token: vtd_...Xk`.

## Next Steps
- Trên ESP32 kết nối FastAPI local, nhấn MEET hai lần cách nhau sau mỗi lần báo thành công, đối chiếu tên và phiên đang hoạt động. Nếu thiết bị dùng vtrans-api.vercel.app, cần triển khai riêng backend cloud.
1. **Kết nối LIVE tới backend:** chuyển sang mạng Wi-Fi **2.4 GHz** (lưu ý PC đang nối `CaPheOngBau` kênh 48 = 5 GHz), cấu hình NVS qua Serial `COM10` (`set wifi`, `set server http://<LAN-IP>:8000`, `set token <vtd_...>`) rồi test `health`, `new-meeting`, `test-mic`, `test-speaker`.
2. Đồng bộ phần U2 đang sửa song song, kiểm tra SD=3V3 và GAIN=GND. Thử vít MH3, ren, cách điện, hành trình nút, mối hàn và dây. Cập nhật mô hình SolidWorks từ STEP mới trước khi đặt bo.
3. **SolidWorks & In 3D:** kiểm tra mở lạnh (cold reload) `vtrans_go3_testfit.SLDASM` và kiểm tra dung sai in 3D các file `.STL` (khấc nắp nút, rãnh gioăng O-ring).

## Blocker / Takeover Request
- Antigravity: cập nhật 4 PCB đa khối trong cad_vtrans_go3 từ kicad_vtrans_go3/step/*.step, giữ hệ tọa độ. Kiểm tra USB-C với đầu vít thật, ren cột và lối tháo vít. Thử cắm JST, uốn dây và hành trình hai nút Vol. Chưa có kiểm tra vật lý.
- Antigravity có SolidWorks MCP. Mở lạnh phan cung/cad_vtrans_go3/vtrans_go3_testfit.SLDASM, Ctrl+Q, kiểm tra tham chiếu và chạy check_interference cho 11 chi tiết. Đo khe tại gờ khi nhấn và nhả, kiểm tra đuôi chân JST, in thử nút và đối chiếu tiết diện gioăng thực tế. Codex chưa có MCP SolidWorks trong phiên này.
- Các tác vụ **GUI/MCP SolidWorks 2027**, **GUI/MCP KiCad 10**, và **compile/flash/Serial `COM9`/`COM10`** cần **Antigravity** chạy cục bộ.

## Cross-Stream Impact
- Không đổi GPIO, API, schema hoặc kích thước vỏ. Bó dây J_RIGHT thay đổi cách đấu tại PCB3.

### Trước sửa courtyard
- Chỉ thay đồng PCB1/2 và footprint U1 trong thư viện Go3. Không đổi API, schema, GPIO hay kích thước cơ khí.

### Trước sửa PCB
- Kiểm tra cơ khí và PCB không đổi GPIO, API, schema hay file thiết kế.

### Mốc trước
- Thay đổi tên mặc định trả về cho nút MEET, không đổi payload, GPIO hoặc schema. Số cao nhất có thể dùng lại sau xóa. Khóa tạo phiên trong một tiến trình FastAPI.
- Backend `server` đã bổ sung `POST /v1/device/sessions` → contract khớp 100% với `vtrans_client.h`.
