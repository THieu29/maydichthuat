# Bàn giao cuối — `vtrans` Flutter App (`D:/hieu/app`)

Tài liệu nghiệm thu cho ứng dụng Flutter `D:/hieu/app`, cập nhật giai đoạn **`ui-noabbr-mt-20261129`** (`2026-11-29 00:24 UTC` / `2026-11-29 07:24 +07:00`). Mã nguồn Python backend (`D:/hieu/python/src`, `tests/`, `supabase/`) không bị chỉnh sửa.

---

## 0. Nâng cấp mới nhất — Không thay nghĩa tiếng Việt bằng từ viết tắt nếu bản gốc không dùng (`ui-noabbr-mt-20261129`)

1. **Khai triển từ viết tắt chưa nói ở bản gốc ([formal_translation_formatter.dart](file:///D:/hieu/app/lib/domain/formal_translation_formatter.dart)):**
   - Khi dịch sang tiếng Việt (`targetLang == 'vi'`), nếu từ viết tắt kỹ thuật (`LNA`, `ADC`, `DAC`, `FIR`, `IIR`, `DMA`, `LDO`, `LPF`, `HPF`, `BPF`, `BSF`, `AAF`, `FFT`, `SNR`, `BER`, `EMI`, `PCB`, `BOM`, `VNA`, `VSWR`, `AWGN`, `MCU`, `LO`, `AGC`, `VGA`, cùng mọi từ viết tắt trong `glossary`) **không** xuất hiện dưới dạng token độc lập trong `sourceText`, tự động khai triển sang nghĩa tiếng Việt đầy đủ (VD: `mạch LNA` → `bộ khuếch đại tạp âm thấp`, `bộ chuyển đổi ADC` → `bộ chuyển đổi tương tự sang số`, `bộ lọc FIR` → `bộ lọc đáp ứng xung hữu hạn`, `bộ ổn áp LDO` → `bộ ổn áp sụt áp thấp`, `cơ chế DMA` → `cơ chế truy cập bộ nhớ trực tiếp`) và hấp thụ từ phân loại trùng lặp (`mạch`/`bộ lọc`/`bộ chuyển đổi`/`bộ ổn áp`/`biến đổi`).
   - Nếu `sourceText` **có** dùng từ viết tắt (VD: `FFT`, `PLL`), giữ nguyên từ viết tắt trong bản dịch; đảm bảo lũy đẳng và an toàn với dấu tiếng Việt (`(?=$|\s)` thay cho `\b`).
2. **Truyền ngữ cảnh nguồn đồng bộ ([app_translator.dart](file:///D:/hieu/app/lib/data/services/app_translator.dart), [turn_row.dart](file:///D:/hieu/app/lib/ui/core/widgets/turn_row.dart), [meeting_minutes.dart](file:///D:/hieu/app/lib/domain/meeting_minutes.dart)):**
   - Truyền `sourceText`, `glossary` / `glossaryHits` từ `ResilientAppTranslator`, `TurnRow` và `MeetingMinutesGenerator._preferredText` để bản dịch hiển thị, dịch mới trên ứng dụng, tóm tắt và biên bản đều tuân thủ nhất quán.

### Bằng chứng kiểm tra (`ui-noabbr-mt-20261129`)

| Hạng mục | Trạng thái | Bằng chứng |
|---|---|---|
| Quét `Icons.*` = `0`, mã hex ngoài `app_tokens.dart` = `0`, `impeccable detect` | **PASS** | `ICONS_COUNT=0`, `RAW_HEX_COUNT=0`, `npx.cmd --yes impeccable detect --json lib` → `[]` |
| Phân tích tĩnh (`flutter analyze`) | **PASS** | `task-3530`, exit `0` — `No issues found! (ran in 3.8s)` |
| Toàn bộ unit + widget tests (`flutter test -r expanded`) | **PASS (95/95)** | `task-3530`, exit `0` — gồm unit test `LNA`/`ADC`/`FIR`/`DMA`/`LDO`/`FFT`/`PLL`, tính lũy đẳng và widget test lượt #3 hiển thị `bộ khuếch đại tạp âm thấp` |
| Build Web release (`flutter build web --release --no-web-resources-cdn`) | **PASS** | `task-3530`, exit `0` (`√ Built build\web` trong `57.3s`) |
| Chrome headless runtime (`node tools/browser/smoke.cjs ui-noabbr-mt-20261129`) | **PASS (15/15 checks)** | [docs/evidence/ui-noabbr-mt-20261129/browser.json](file:///D:/hieu/app/docs/evidence/ui-noabbr-mt-20261129/browser.json) — `errors: []`, `externalRequests: []`, kiểm tra ARIA lượt #3 hiển thị `và bộ khuếch đại tạp âm thấp như thế nào` |
| Preview HTTP local server (`http://127.0.0.1:8765/`) | **RUNNING** | `task-2746` — `HTTP=200 CACHE=no-store` |

### SHA-256 các file thay đổi & ảnh kiểm chứng (`ui-noabbr-mt-20261129`)

| File | SHA-256 |
|---|---|
| `lib/domain/formal_translation_formatter.dart` | `CFC16D0267DEBB76FA38461C79C981C65BED966E384870BBBA0987F1B594A1CC` |
| `lib/data/services/app_translator.dart` | `0F8F80B185FD255DAAF1F968B5DC2A390D4949AA5A8AEE4AA984783878E2B254` |
| `lib/ui/core/widgets/turn_row.dart` | `984F767111E40E83EA4C50C043BF0B4B4C8E8F45131BDE11A71EF3F53DAC540A` |
| `lib/domain/meeting_minutes.dart` | `CFE7548CA9225157D9DC74A41C9461B4EDA2376BCA4A724F83298254C6D517E5` |
| `test/unit/waveform_stt_test.dart` | `2D14A8A47C9DB727F7CA4D3337D3371A3DDAFCD4C0AEE3B666286A1EA719E23B` |
| `test/widget_test.dart` | `DBA2C17583E8488AA81139422B081607AFC8B082CFAEA928746D803A2FC9C210` |
| `tools/browser/smoke.cjs` | `1B06C3E1C1EF59AC058FAB3E3BC746FD4376A19A8A6F8367F6ED304F5DB70825` |
| `.impeccable/review/ui-noabbr-mt-20261129-turn3-desktop.png` | `79BED3B58137F1A3433661442F549F80AD3EF4F80DF2CA15BEC12646C4367AA2` |

---

## 0.0. Lịch sử giai đoạn — Văn phong chuyên nghiệp, trang trọng cho bản dịch (`ui-formal-mt-20261129`)

1. **Bộ chuẩn hóa văn phong bản dịch `FormalTranslationFormatter` ([formal_translation_formatter.dart](file:///D:/hieu/app/lib/domain/formal_translation_formatter.dart)):**
   - Chuẩn hóa đồng bộ cả tiếng Việt và tiếng Anh sang văn phong học thuật/kỹ thuật trang trọng, lũy đẳng (`format(format(x)) == format(x)`), dùng ranh giới từ Unicode tường minh (không vỡ dấu tiếng Việt) và giữ nguyên tuyệt đối thuật ngữ chuyên ngành, đơn vị đo và số liệu.
   - **Tiếng Việt:** Thay thế lời mở đầu thân mật (`Chào` → `Xin chào`, `Tốt rồi.` → `Rất tốt.`, `Dạ thưa thầy` → `Kính thưa thầy`, `em trình bày giúp thầy` → `vui lòng trình bày`, `em nhớ giữ` → `vui lòng duy trì`, `đặt tụ lọc nguồn` → `bố trí tụ lọc nguồn`, `bằng cách nào?` → `bằng phương pháp nào?`, `xài` → `sử dụng`) và lược bỏ trợ từ cuối câu (`nhé`, `nha`, `nhỉ`, `đấy`, `ạ`).
   - **Tiếng Anh:** Mở rộng các dạng viết tắt (`don't` → `do not`, `won't` → `will not`, `I'll` → `I will`, `I'm` → `I am`, `gonna` → `going to`, …), nâng cấp cách diễn đạt trang trọng (`Yes sir, I noted it down.` → `Understood; I have recorded that.`, `cut down` → `reduce`, `double-check` → `verify`, `pass it through` → `route it through`).
2. **Tích hợp xuyên suốt dịch máy và hiển thị ([app_translator.dart](file:///D:/hieu/app/lib/data/services/app_translator.dart), [turn_row.dart](file:///D:/hieu/app/lib/ui/core/widgets/turn_row.dart)):**
   - Áp dụng `FormalTranslationFormatter.format` cho đầu ra của `ResilientAppTranslator` (`chrome-ai`, `google-gtx`, `mymemory`) và bước hiển thị `TurnRow` đối với mọi bản dịch sẵn có (giữ nguyên tra cứu từ điển chính xác).

### Bằng chứng kiểm tra (`ui-formal-mt-20261129`)

| Hạng mục | Trạng thái | Bằng chứng |
|---|---|---|
| Quét `Icons.*` = `0`, mã hex ngoài `app_tokens.dart` = `0`, `impeccable detect` | **PASS** | `ICONS_COUNT=0`, `RAW_HEX_COUNT=0`, `npx.cmd --yes impeccable detect --json lib` → `[]` |
| Phân tích tĩnh (`flutter analyze`) | **PASS** | `task-3451`, exit `0` — `No issues found! (ran in 4.6s)` |
| Toàn bộ unit + widget tests (`flutter test -r expanded`) | **PASS (95/95)** | `task-3451`, exit `0` — gồm unit test `FormalTranslationFormatter` VI & EN, tính lũy đẳng, giữ nguyên `2.4 GHz`/`LNA`, widget test hiển thị `Xin chào Minh.` + `vui lòng trình bày` |
| Build Web release (`flutter build web --release --no-web-resources-cdn`) | **PASS** | `task-3451`, exit `0` (`√ Built build\web` trong `49.1s`) |
| Chrome headless runtime (`node tools/browser/smoke.cjs ui-formal-mt-20261129`) | **PASS (14/14 checks)** | [docs/evidence/ui-formal-mt-20261129/browser.json](file:///D:/hieu/app/docs/evidence/ui-formal-mt-20261129/browser.json) — `errors: []`, `externalRequests: []`, kiểm tra trực quan `ui-formal-mt-20261129-desktop.png` |
| Preview HTTP local server (`http://127.0.0.1:8765/`) | **RUNNING** | `task-2746` — `HTTP=200 CACHE=no-store` |

### SHA-256 các file thay đổi & ảnh kiểm chứng (`ui-formal-mt-20261129`)

| File | SHA-256 |
|---|---|
| `lib/domain/formal_translation_formatter.dart` | `D9E4B5F96BC99F6338C894A70FFFBB13FFEE4B4092B5BF57FDD900C69ADE6429` |
| `lib/data/services/app_translator.dart` | `A4D5406BAEC95BAA433D41E11A5C6B7DA976B83AB434BCB4FBA49719D45DD159` |
| `lib/ui/core/widgets/turn_row.dart` | `47A3DF995C8CE3A5D8196E9945CDF56DB8D41C0DEC0E17BB7E06B0CF8602959B` |
| `test/unit/waveform_stt_test.dart` | `FB31935691808CE0020A17F608D93DEF0BD76535892ED4AB5F91FE265B6B382A` |
| `test/widget_test.dart` | `E340042013EE4D02B53BA6CA1DD2ACD1CD5CE99258D0CEBDE58A75691741D47D` |
| `tools/browser/smoke.cjs` | `092E9F5107D317A929F873E943D2453F1D4DB60DD050A5ABBBB4A5C7C66A353F` |
| `.impeccable/review/ui-formal-mt-20261129-desktop.png` | `B981E7B6778FA6CC8F3120B4C836965798665A1EC9ADD7CABB6C88CB8C225796` |

---

## 0.0. Lịch sử giai đoạn — Đổi tên `Tóm tắt` & tổng hợp văn phong tự nhiên cho Tóm tắt / Biên bản (`ui-minutes-20261129`)

1. **Đổi nhãn nút & tiêu đề sang `Tóm tắt` / `Summary` ([app_vi.arb](file:///D:/hieu/app/lib/l10n/app_vi.arb), [app_en.arb](file:///D:/hieu/app/lib/l10n/app_en.arb), [meeting_minutes_dialog.dart](file:///D:/hieu/app/lib/ui/core/widgets/meeting_minutes_dialog.dart)):**
   - Đổi `summaryTabTitle` và `summarySection` từ `"Tóm tắt các ý chính"` sang **`"Tóm tắt"`** (`Summary`), đồng thời đặt `minutesSection` là **`"Biên bản cuộc họp"`** (`Meeting minutes`) và căn chỉnh độ giãn dòng (`height: 1.55`) cho dễ đọc.
2. **Tổng hợp `Tóm tắt` & `Biên bản cuộc họp` theo đoạn văn, bỏ liệt kê từng lượt ([meeting_minutes.dart](file:///D:/hieu/app/lib/domain/meeting_minutes.dart)):**
   - **`Tóm tắt` (`summary`):** Tổng hợp thành 2–3 đoạn văn ngắn gọn (bối cảnh + thành viên tham gia, `Nội dung chính:` từ top 4 ý kỹ thuật giàu thông tin nhất, và `Hướng xử lý tiếp theo:`), loại bỏ hoàn toàn tag `[#01]`/`[#02]` và danh sách gạch đầu dòng.
   - **`Biên bản cuộc họp` (`minutesMd`):** Chuẩn hóa theo bố cục văn bản biên bản chính thức (`I. THÔNG TIN CHUNG`, `II. NỘI DUNG THẢO LUẬN CHÍNH` gom theo từng nhóm chủ đề lớn kèm tường thuật theo người nói, `III. KẾT LUẬN & CÔNG VIỆC TIẾP THEO` gộp theo từng thành viên, `IV. THUẬT NGỮ CHUYÊN NGÀNH TRỌNG TÂM`), xóa bỏ phần chép lại từng lượt `### #01` / `Nguyên bản` / `Bản dịch`.

### Bằng chứng kiểm tra (`ui-minutes-20261129`)

| Hạng mục | Trạng thái | Bằng chứng |
|---|---|---|
| Sinh chuỗi đa ngôn ngữ (`flutter gen-l10n`), `Icons.*` = `0`, hex = `0`, `impeccable detect` | **PASS** | `ICONS_COUNT=0`, `RAW_HEX_COUNT=0`, `npx.cmd --yes impeccable detect --json lib` → `[]` |
| Phân tích tĩnh (`flutter analyze`) | **PASS** | `task-3394`, exit `0` — `No issues found! (ran in 4.9s)` |
| Toàn bộ unit + widget tests (`flutter test -r expanded`) | **PASS (94/94)** | `task-3394`, exit `0` — gồm unit test phân trang 501 lượt, tổng hợp VI & EN không chứa `[#01`/`### #01`/`Nguyên bản`, giữ nguyên thông số (`2,4 GHz`, `16 dB`, `Nyquist`, `SNR`, `5,8 GHz`), tooltip `Tóm tắt` |
| Build Web release (`flutter build web --release --no-web-resources-cdn`) | **PASS** | `task-3394`, exit `0` (`√ Built build\web` trong `53.2s`) |
| Chrome headless runtime (`node tools/browser/smoke.cjs ui-minutes-20261129`) | **PASS (14/14 checks)** | [docs/evidence/ui-minutes-20261129/browser.json](file:///D:/hieu/app/docs/evidence/ui-minutes-20261129/browser.json) — `errors: []`, `externalRequests: []`, kiểm tra trực quan `ui-minutes-20261129-summary-desktop.png`, `minutes-desktop.png` |
| Preview HTTP local server (`http://127.0.0.1:8765/`) | **RUNNING** | `task-2746` — `HTTP=200 CACHE=no-store` |

### SHA-256 các file thay đổi & ảnh kiểm chứng (`ui-minutes-20261129`)

| File | SHA-256 |
|---|---|
| `lib/l10n/app_vi.arb` | `971E00F6973B3AC8E15C374FF04B2EBE6736B8CF9381B870FCE3EE8F8C5A9ED2` |
| `lib/l10n/app_en.arb` | `19D3E172AA8086FF3E38067BF33EF8940811D8B5C6DD16BDD17ECA07827778CE` |
| `lib/domain/meeting_minutes.dart` | `6E0E81A04BC46419DCB2B6563407D16B66B411247A741CC5F2DEBAE33F3C86A3` |
| `lib/ui/core/widgets/meeting_minutes_dialog.dart` | `EA8BFEBBD544A084188E72E94F6F4E254F648DBF35A7C8E912534A493DE27772` |
| `test/unit/minutes_delete_test.dart` | `EDA59DE8758B751BD0D191CF834167DCDC16DA2D30EB1682036A8B608E43DD4A` |
| `test/widget_test.dart` | `C4359B9BDDC86BD0D9156E98BFFDD489E3EAAF37CED8FE434DC5BD2AD3A468DD` |
| `tools/browser/smoke.cjs` | `613DB2FBEAA09ECCB56A38E93E09A0B70AFDF2FDC1BB0E88A464387006DAA48B` |
| `.impeccable/review/ui-minutes-20261129-summary-desktop.png` | `7C9AE2BFE48DC7A4BCD5C9A4CE78BE77E7006874F3EB41924C9931FAAF82A637` |
| `.impeccable/review/ui-minutes-20261129-minutes-desktop.png` | `8222F5AD24E77F49DA82B6B6D055133614BB2AAE5096E7D8A89A8549497A37D7` |

---

## 0.0. Lịch sử giai đoạn — Gỡ nút xóa trên bong bóng chat & viết hoa từng từ cột Tiếng Anh (`ui-polish2-20261129`)

1. **Gỡ nút `Xóa` khỏi bong bóng hội thoại ([turn_row.dart](file:///D:/hieu/app/lib/ui/core/widgets/turn_row.dart), [live_session_screen.dart](file:///D:/hieu/app/lib/ui/features/live_session/live_session_screen.dart)):**
   - Xóa tham số `onDelete` và nút `Xóa` (`Key('delete-turn-*')`) trên hàng nút thao tác của `TurnRow`, chỉ giữ `Xem bản dịch` / `Ẩn bản dịch` và `Trả lời`; thao tác xóa lượt nói tiếp tục dùng nút **`Xóa lượt nói`** ở cuối `Chi tiết lượt nói` (`TurnInspector`).
2. **Viết hoa chữ cái đầu mọi từ ở cột `Tiếng Anh` ([glossary_term.dart](file:///D:/hieu/app/lib/domain/models/glossary_term.dart), [search_screen.dart](file:///D:/hieu/app/lib/ui/features/search_glossary/search_screen.dart)):**
   - Bổ sung `GlossaryTerm.capitalizeEnglishWords` viết hoa chữ cái đầu từng từ tiếng Anh (tôn trọng các dấu phân tách `-`, `/`, `(`, `)` và giữ nguyên các tiền tố đơn vị đặc thù như `dB`, `kHz`), áp dụng cho cả bảng `Thuật ngữ` và hộp thoại xác nhận xóa thuật ngữ trong `Tra cứu`.

### Bằng chứng kiểm tra (`ui-polish2-20261129`)

| Hạng mục | Trạng thái | Bằng chứng |
|---|---|---|
| Quét `Icons.*` = `0`, mã hex ngoài `app_tokens.dart` = `0`, `impeccable detect` | **PASS** | `ICONS_COUNT=0`, `RAW_HEX_COUNT=0`, `npx.cmd --yes impeccable detect --json lib` → `[]` |
| Phân tích tĩnh (`flutter analyze`) | **PASS** | `task-3322`, exit `0` — `No issues found! (ran in 5.7s)` |
| Toàn bộ unit + widget tests (`flutter test -r expanded`) | **PASS (94/94)** | `task-3322`, exit `0` — gồm unit test `GlossaryTerm.capitalizeEnglishWords`, kiểm tra không còn nút `Xóa` trên bong bóng chat, cột `Tiếng Anh` viết hoa từng từ (`Low-Pass Filter`, `Automatic Gain Control`, `Variable Gain Amplifier`) |
| Build Web release (`flutter build web --release --no-web-resources-cdn`) | **PASS** | `task-3322`, exit `0` (`√ Built build\web` trong `80.9s`) |
| Chrome headless runtime (`node tools/browser/smoke.cjs ui-polish2-20261129`) | **PASS (14/14 checks)** | [docs/evidence/ui-polish2-20261129/browser.json](file:///D:/hieu/app/docs/evidence/ui-polish2-20261129/browser.json) — `errors: []`, `externalRequests: []`, kiểm tra trực quan `ui-polish2-20261129-desktop.png`, `mobile.png`, `glossary-desktop.png` |
| Preview HTTP local server (`http://127.0.0.1:8765/`) | **RUNNING** | `task-2746` — `HTTP=200 CACHE=no-store` |

### SHA-256 các file thay đổi & ảnh kiểm chứng (`ui-polish2-20261129`)

| File | SHA-256 |
|---|---|
| `lib/ui/core/widgets/turn_row.dart` | `39DD2CBA1D3DE73E55A5DA3AC36AEC19B25A690AF5D76A1E005A8230BE59C3D3` |
| `lib/ui/features/live_session/live_session_screen.dart` | `8268A03DE44B263D48398384C30350724ACEE4E1513EF05F4B8FBEEB240BE2AE` |
| `lib/domain/models/glossary_term.dart` | `C0EE3A6AE51740C0ADB99541897DBACBB012F929DF1A1183EA767795EC4F0669` |
| `lib/ui/features/search_glossary/search_screen.dart` | `AA38E8376E4A4DD831277AD533B9D8BA4395E8DCF6B62509036DE8ACF3F64B44` |
| `test/unit/waveform_stt_test.dart` | `B6D054ED7B6026C72D216314744833614588D61C958437BE23832212BDFFCD83` |
| `test/widget_test.dart` | `289CFC709AFD61CBEC3440BDE99BB28DE7DC9273B2D4C1999CCF227D87B3D2AF` |
| `tools/browser/smoke.cjs` | `DE4A5F9363C6F2977818ED7CD03EABC18A235E9386603B698E3337CEF2203385` |
| `.impeccable/review/ui-polish2-20261129-desktop.png` | `824B8BACB45818620CBB027D66C39BEC5DAA595F75482DBDEEBFABDA8F21C88B` |
| `.impeccable/review/ui-polish2-20261129-mobile.png` | `B6D8C4E1F1812CD3F7265AF3158A08F9275E1B77096E7C347EC7DD9382CD83C6` |
| `.impeccable/review/ui-polish2-20261129-glossary-desktop.png` | `0F131D8A5B7DFB7EB18EF1F7D5D6DB302C19743EE7FF277BD0C456B359946DE3` |

---

## 0.0. Lịch sử giai đoạn — Đưa `"Âm thanh gốc"` & biểu đồ Nhận diện giọng nói vào `Chi tiết lượt nói` (`ui-inspector-20261129`)

1. **Xóa `"Âm thanh gốc"` trong bong bóng hội thoại ([turn_row.dart](file:///D:/hieu/app/lib/ui/core/widgets/turn_row.dart), [live_session_screen.dart](file:///D:/hieu/app/lib/ui/features/live_session/live_session_screen.dart)):**
   - Gỡ bỏ hoàn toàn khung `"Âm thanh gốc"` khỏi `TurnRow` để luồng chat gọn nhẹ; toàn bộ phần phát âm thanh và kiểm tra lượt nói tập trung trong `TurnInspector`.
2. **Bố cục mới của `Chi tiết lượt nói` (`TurnInspector`) ([turn_row.dart](file:///D:/hieu/app/lib/ui/core/widgets/turn_row.dart), [audio_waveform_chart.dart](file:///D:/hieu/app/lib/ui/core/widgets/audio_waveform_chart.dart), [wav_codec.dart](file:///D:/hieu/app/lib/domain/wav_codec.dart), [app_tokens.dart](file:///D:/hieu/app/lib/ui/core/theme/app_tokens.dart)):**
   - **Xóa số thứ tự (`#1`, `#11`, …)** ở đầu `TurnInspector`.
   - **Hiện `"Âm thanh gốc"`** ngay phía trên biểu đồ dạng sóng và nút `Nghe âm thanh`.
   - **Bổ sung biểu đồ `"Nhận diện giọng nói"` (`VoiceActivityChart`)** nằm giữa **`Âm thanh gốc`** và **`Thuật ngữ`**: phân tách vùng & cột theo hai màu ngữ nghĩa (`vadSpeech` xanh dương cho **Giọng nói**, `vadNoise` hổ phách cho **Tạp âm**), có ngưỡng năng lượng, tua theo tiến độ phát, và hàng chú thích tỷ lệ phần trăm ngay dưới biểu đồ (`Giọng nói (X%)`, `Tạp âm (Y%)`).
   - **Thêm nút `Xóa lượt nói`** ở cuối cùng của `TurnInspector` (`onDelete`, đồng bộ xác nhận xóa và tự đóng bottom sheet trên mobile khi xóa xong).

### Bằng chứng kiểm tra (`ui-inspector-20261129`)

| Hạng mục | Trạng thái | Bằng chứng |
|---|---|---|
| Quét `Icons.*` = `0`, mã hex ngoài `app_tokens.dart` = `0`, `impeccable detect` | **PASS** | `ICONS_COUNT=0`, `RAW_HEX_COUNT=0`, `npx.cmd --yes impeccable detect --json lib` → `[]` |
| Phân tích tĩnh (`flutter analyze`) | **PASS** | `task-3262`, exit `0` — `No issues found! (ran in 3.7s)` |
| Toàn bộ unit + widget tests (`flutter test -r expanded`) | **PASS (94/94)** | `task-3262`, exit `0` — gồm unit test `WavCodec.analyzeVoiceActivity`, kiểm tra vị trí theo trục dọc (`AudioWaveformChart` → `VoiceActivityChart` → `Thuật ngữ`), xóa lượt từ cuối `TurnInspector` trên desktop/mobile, Light & Dark, `2.0x` textScale, guidelines a11y |
| Build Web release (`flutter build web --release --no-web-resources-cdn`) | **PASS** | `task-3269`, exit `0` (`√ Built build\web` trong `49.5s`) |
| Chrome headless runtime (`node tools/browser/smoke.cjs ui-inspector-20261129`) | **PASS (14/14 checks)** | [docs/evidence/ui-inspector-20261129/browser.json](file:///D:/hieu/app/docs/evidence/ui-inspector-20261129/browser.json) — `errors: []`, `externalRequests: []`, đã kiểm tra trực quan `ui-inspector-20261129-desktop.png`, `desktop-dark.png`, `mobile.png`, `inspector-mobile.png` |
| Preview HTTP local server (`http://127.0.0.1:8765/`) | **RUNNING** | `task-2746` — `HTTP=200 CACHE=no-store` |

### SHA-256 các file thay đổi & ảnh kiểm chứng (`ui-inspector-20261129`)

| File | SHA-256 |
|---|---|
| `lib/ui/core/theme/app_tokens.dart` | `EE6F2A747C02E03869EB1DB6C432DA57471A405232F74350FB626F3245B7A921` |
| `lib/domain/wav_codec.dart` | `48895C5DE9CCD187C9DF79F23A4916C63EE92971FA07FFD4A16F723D5B852F4E` |
| `lib/ui/core/widgets/audio_waveform_chart.dart` | `86532F1E05E2CB0526CB63A79445BC737CBFA009E0D707F5DFF31C7468CDF1D1` |
| `lib/ui/core/widgets/turn_row.dart` | `D90F9D209BB7A810F8132ABCA0DBD310D136210D1F72643E17CE93D313A75B11` |
| `lib/ui/features/live_session/live_session_screen.dart` | `634A3D19FD4B8AFCEC0FE38FA8020DC63AAC0228C47AFBCECC414418B74D1151` |
| `lib/l10n/app_vi.arb` | `0C7F4A2536F2F2C8DD16E72CF1704FC9172810F5F9ECFC6B1D86881B96B06BAC` |
| `lib/l10n/app_en.arb` | `9C07F13B51AFE9190F27430D90844103B05D6940A5599FD2DEDE91018CE5DF9B` |
| `test/unit/waveform_stt_test.dart` | `87D158898ED3BB5B7B8190B34FCDC17E7BFC209C8DE64B77902C2BE19109CFF2` |
| `test/widget_test.dart` | `8E9ADF79372C37715EC3F666A54277118D520C11F56467EBB81374C5AD60A717` |
| `tools/browser/smoke.cjs` | `46280981BFAE0555E91EFD7B7045778ECAD396979A209A403D9F519527E8655B` |
| `.impeccable/review/ui-inspector-20261129-desktop.png` | `883960D7B244BCA4877610B6A4E5848F5E7B8FE887CE4E66F91C510386A25593` |
| `.impeccable/review/ui-inspector-20261129-desktop-dark.png` | `DBB97A9816E45D71D11690419E97889D0CB0D6780185DA4A8090E7EE7DBA72A6` |
| `.impeccable/review/ui-inspector-20261129-mobile.png` | `BA7523179AA09B955649D5DDA6DE058F711F625954233FB1A39B7CFF52F6907E` |
| `.impeccable/review/ui-inspector-20261129-inspector-mobile.png` | `151D78B1D79D6D2C0D0388BA9F11A7792CCAD67442E055EBC9E402E65A0E74DC` |

---

## 0.0. Lịch sử giai đoạn — Tinh gọn Trang chủ & bong bóng chat (`ui-bubbles-20261129`)

1. **Xóa hộp tiêu đề `Trang chủ` ([home_workspace_screen.dart](file:///D:/hieu/app/lib/ui/features/home/home_workspace_screen.dart)):**
   - Gỡ bỏ thẻ hero gradient `"Trang chủ"` phía trên nút **`+ Tạo hội thoại`**, **`Chọn tất cả`**, **`Xóa tất cả`** để danh sách hội thoại gọn và bắt đầu ngay từ đỉnh khung.
2. **Bỏ đánh số & ẩn/hiện `"Âm thanh gốc"` theo lượt nhấn ([turn_row.dart](file:///D:/hieu/app/lib/ui/core/widgets/turn_row.dart)):**
   - Xóa badge đánh số `#01`, `#02`, … trên đầu mỗi bong bóng chat.
   - Ẩn khung phát `"Âm thanh gốc"` trên các đoạn chat chưa chọn; chỉ mở ra mượt mà (`AnimatedSize`) khi người dùng nhấn chọn đoạn chat đó (hoặc ngay sau khi vừa thu âm xong).

### Bằng chứng kiểm tra (`ui-bubbles-20261129`)

| Hạng mục | Trạng thái | Bằng chứng |
|---|---|---|
| Quét `Icons.*` = `0`, mã hex ngoài `app_tokens.dart` = `0`, `impeccable detect` | **PASS** | `ICONS_COUNT=0`, `RAW_HEX_COUNT=0`, `npx.cmd --yes impeccable detect --json lib` → `[]` |
| Phân tích tĩnh (`flutter analyze`) | **PASS** | `task-3148`, exit `0` — `No issues found! (ran in 5.0s)` |
| Toàn bộ unit + widget tests (`flutter test -r expanded`) | **PASS (93/93)** | `task-3148`, exit `0` — gồm kiểm tra xóa thẻ `Trang chủ`, ẩn `#01`/`#02`, ẩn `"Âm thanh gốc"` khi chưa nhấn & hiện khi nhấn chọn, Desktop/Mobile Light & Dark, `2.0x` textScale, guidelines a11y |
| Build Web release (`flutter build web --release --no-web-resources-cdn`) | **PASS** | `task-3156`, exit `0` (`√ Built build\web` trong `48.5s`) |
| Chrome headless runtime (`node tools/browser/smoke.cjs ui-bubbles-20261129`) | **PASS (14/14 checks)** | [docs/evidence/ui-bubbles-20261129/browser.json](file:///D:/hieu/app/docs/evidence/ui-bubbles-20261129/browser.json) — `errors: []`, `externalRequests: []`, kiểm tra trực quan `ui-bubbles-20261129-desktop.png`, `sessions-mobile.png`, `mobile.png`, `desktop-dark.png` |
| Preview HTTP local server (`http://127.0.0.1:8765/`) | **RUNNING** | `task-2746` — `HTTP=200 CACHE=no-store` |

### SHA-256 các file thay đổi & ảnh kiểm chứng (`ui-bubbles-20261129`)

| File | SHA-256 |
|---|---|
| `lib/ui/features/home/home_workspace_screen.dart` | `A76133C9EB75C13AF49F99CAEA3BD234A96DBF3944CC0B47B9F677349AD6C5C5` |
| `lib/ui/core/widgets/turn_row.dart` | `63BADFC791FAD4C7A1F17DD66CAC56617388CCD85F7B1ABDE27B1B53B63697A0` |
| `test/widget_test.dart` | `38944DA95E7FE2E101BD7A0DCBD83694B0FB990B1CB4C04778B57A738AC127C4` |
| `tools/browser/smoke.cjs` | `2BA1A2AC00D69D56194A27FD89EBD04AEE98D8C5EC7D9529F21EFF1C911E07EC` |
| `.impeccable/review/ui-bubbles-20261129-desktop.png` | `0D689F6B705A7B36730A3DF3744F9587AD1C6D02CDBB30AEB70495C8621A440E` |
| `.impeccable/review/ui-bubbles-20261129-sessions-mobile.png` | `EDB6E7EE70F7A4B9D08AC090CF525A03467C39C086F0A6BFCD99F0CA9FE3081C` |
| `.impeccable/review/ui-bubbles-20261129-mobile.png` | `C24588CC3D90462DB682BAE0950A7BA4584F80B0C23EB03509104EBDC3EB65FC` |
| `.impeccable/review/ui-bubbles-20261129-desktop-dark.png` | `D580627160EA739CAEF308F75172C31E8F8DB0395F519ADE8B75507C13ACE97B` |

---

## 0.0. Lịch sử giai đoạn — Dọn gọn các thẻ & nút thừa theo phản hồi (`ui-clean-20261129`)

1. **Hộp Trang chủ ([home_workspace_screen.dart](file:///D:/hieu/app/lib/ui/features/home/home_workspace_screen.dart)):**
   - Gỡ bỏ cụm badge `"1 hội thoại"` và `"Thiết bị ngắt kết nối"` / `"Thiết bị đã kết nối"` trong thẻ đầu `Trang chủ`, cùng helper `_buildStatPill`.
2. **Tiêu đề phiên & luồng tin nhắn ([live_session_screen.dart](file:///D:/hieu/app/lib/ui/features/live_session/live_session_screen.dart)):**
   - Gỡ bỏ nút **`Xóa cuộc hội thoại`** và nút **`+ Thêm lượt mẫu`** ở thanh tiêu đề phiên chính (vẫn giữ nút icon xóa gọn bên phải từng thẻ hội thoại trên `Trang chủ`).
   - Gỡ bỏ thanh **`Thầy giáo & người tham gia khác | Phía tôi`** phía trên danh sách lượt nói.

### Bằng chứng kiểm tra (`ui-clean-20261129`)

| Hạng mục | Trạng thái | Bằng chứng |
|---|---|---|
| Quét `Icons.*` = `0`, mã hex ngoài `app_tokens.dart` = `0`, `impeccable detect` | **PASS** | `ICONS_COUNT=0`, `RAW_HEX_COUNT=0`, `impeccable.cmd detect --json lib` → `[]` |
| Phân tích tĩnh (`flutter analyze`) | **PASS** | `task-3091`, exit `0` — `No issues found! (ran in 4.7s)` |
| Toàn bộ unit + widget tests (`flutter test -r expanded`) | **PASS (93/93)** | `task-3091`, exit `0` — xác minh đầy đủ việc gỡ các nhãn/nút thừa, bố cục Desktop/Mobile Light & Dark, `2.0x` textScale, guidelines a11y |
| Build Web release (`flutter build web --release --no-web-resources-cdn`) | **PASS** | `task-3091`, exit `0` (`√ Built build\web` trong `47.4s`) |
| Chrome headless runtime (`node tools/browser/smoke.cjs ui-clean-20261129`) | **PASS (14/14 checks)** | [docs/evidence/ui-clean-20261129/browser.json](file:///D:/hieu/app/docs/evidence/ui-clean-20261129/browser.json) — `errors: []`, `externalRequests: []`, kiểm tra trực quan ảnh `.impeccable/review/ui-clean-20261129-*.png` |
| Preview HTTP local server (`http://127.0.0.1:8765/`) | **RUNNING** | `task-2746` — `HTTP=200 CACHE=no-store` |

### SHA-256 các file thay đổi (`ui-clean-20261129`)

| File | SHA-256 |
|---|---|
| `lib/ui/features/home/home_workspace_screen.dart` | `A6F317A8124609302040BD30F45298D08E22F2E8DEEBF35F3821170AD2263FC2` |
| `lib/ui/features/live_session/live_session_screen.dart` | `B66617EC45878E0885FA80FCF03D9F75E9030243B7E3EDC0E2FF23192F829A2A` |
| `test/widget_test.dart` | `2E0B6A0AE190B48ACA273AA022FB5A9C1E11D54F3676864AAEC536E5FE550D5B` |
| `tools/browser/smoke.cjs` | `5D4D6727AA6ACA09C771CE519CC22722E34DC68FED89ED7CEB1B8A4691908BF1` |

---

## 0.0. Lịch sử giai đoạn — Tinh gọn giao diện (`ui-polish-20261129`)

1. **Trang chủ gọn gàng hơn ([home_workspace_screen.dart](file:///D:/hieu/app/lib/ui/features/home/home_workspace_screen.dart), [sessions_devices_screen.dart](file:///D:/hieu/app/lib/ui/features/sessions_devices/sessions_devices_screen.dart)):**
   - Xóa dòng chú thích dưới tiêu đề `Trang chủ` (`homeSubtitle`) và căn nội dung từ đỉnh khung (`Alignment.topCenter`).
   - Chuyển nút `Sửa hội thoại` & `Xóa cuộc hội thoại` trên từng thẻ hội thoại thành 2 nút icon gọn bên phải (`edit-session-*`, `delete-session-*`).
2. **Tiêu đề phiên & thẻ lượt nói tinh giản ([live_session_screen.dart](file:///D:/hieu/app/lib/ui/features/live_session/live_session_screen.dart), [turn_row.dart](file:///D:/hieu/app/lib/ui/core/widgets/turn_row.dart), [app_vi.arb](file:///D:/hieu/app/lib/l10n/app_vi.arb), [app_en.arb](file:///D:/hieu/app/lib/l10n/app_en.arb)):**
   - Xóa nút `Làm mới` ở thanh tiêu đề phiên chính, giữ đúng 2 nút icon bên phải cho **`Tóm tắt các ý chính`** (`MorphIcons.sparkles`) và **`Biên bản`** (`MorphIcons.file`).
   - Đổi nhãn mục tóm tắt sang **`Tóm tắt các ý chính`** (`Key points summary`).
   - Xóa nhãn `Desk Demo · ...` và badge đếm `... lượt nói` ở đầu phiên chính; ẩn nhãn `Hoàn tất` ở các lượt đã hoàn thành (chỉ hiển thị trạng thái khi `Đang xử lý` / `Không có lời nói` / `Lỗi xử lý`).

### Bằng chứng kiểm tra (`ui-polish-20261129`)

| Hạng mục | Trạng thái | Bằng chứng |
|---|---|---|
| Quét `Icons.*` = `0`, mã hex ngoài `app_tokens.dart` = `0`, `impeccable detect` | **PASS** | `ICONS_COUNT=0`, `RAW_HEX_COUNT=0`, `impeccable.cmd detect --json lib` → `[]` |
| Phân tích tĩnh (`flutter analyze`) | **PASS** | `task-3027`, exit `0` — `No issues found! (ran in 5.1s)` |
| Toàn bộ unit + widget tests (`flutter test -r expanded`) | **PASS (93/93)** | `task-3027`, exit `0` — Desktop/Mobile Light & Dark, `2.0x` textScale, guidelines a11y, xác minh vắng mặt chú thích/Desk Demo/lượt nói/Hoàn tất/Làm mới |
| Build Web release (`flutter build web --release --no-web-resources-cdn`) | **PASS** | `task-3027`, exit `0` (`√ Built build\web` trong `59.9s`) |
| Chrome headless runtime (`node tools/browser/smoke.cjs ui-polish-20261129`) | **PASS (15/15 checks)** | [docs/evidence/ui-polish-20261129/browser.json](file:///D:/hieu/app/docs/evidence/ui-polish-20261129/browser.json) — `errors: []`, `externalRequests: []`, đã kiểm tra ảnh chụp `.impeccable/review/ui-polish-20261129-*.png` |
| Preview HTTP local server (`http://127.0.0.1:8765/`) | **RUNNING** | `task-2746` — `HTTP=200 CACHE=no-store` |

### SHA-256 các file thay đổi (`ui-polish-20261129`)

| File | SHA-256 |
|---|---|
| `lib/ui/core/widgets/turn_row.dart` | `3B94720C8B051C796CABDD67124BDE25C3AFC2F325AC56B983F40103C93017C4` |
| `lib/ui/features/home/home_workspace_screen.dart` | `761B7F4358EA1F35395237BF9EEF8FB63490594BFEF7B3D58ED714FAA9F34B41` |
| `lib/ui/features/live_session/live_session_screen.dart` | `EC57A46478116996705BBA7DF94D3DB42564B89F25DE7458EDABEA00E8639595` |
| `lib/ui/features/sessions_devices/sessions_devices_screen.dart` | `BB4A003DB79650EBD54B12C69159CD21C1C47B8B7014B6800D5833613A36874E` |
| `lib/l10n/app_vi.arb` | `EFD8D324DD7FC7916DEA224F66274FFD76DDCE8E80E4BB6F5CCD8A95EB32EA98` |
| `lib/l10n/app_en.arb` | `B997D998E7092B4CADB153D782B9273FF782095FCC4BD6F6B1AC9203796EBC29` |
| `test/widget_test.dart` | `FD55B61A87B0C6719C808889EEE1F6CF48E4DCA0AC06BEC4B5377DF48CA58CFB` |
| `tools/browser/smoke.cjs` | `DD2AB68F31894FF2032E1AF41932F1EF5C2D8A70553FBB31CF0B46F017CBD7A8` |

---

## 0.0. Lịch sử giai đoạn — Tab Thiết bị & Người nói riêng (`home-devices-split-20261129`)

1. **Tách tab `Thiết bị & Người nói` thành 1 tab độc lập ([app.dart](file:///D:/hieu/app/lib/app.dart), [adaptive_scaffold.dart](file:///D:/hieu/app/lib/ui/core/widgets/adaptive_scaffold.dart), [sessions_devices_screen.dart](file:///D:/hieu/app/lib/ui/features/sessions_devices/sessions_devices_screen.dart)):**
   - Thanh điều hướng gồm 4 tab: **`Trang chủ` | `Thiết bị & Người nói` | `Tra cứu` | `Cài đặt`** (trên mobile 390px hiển thị nhãn gọn **`Thiết bị`** kèm tooltip đầy đủ).
   - Bổ sung **`deleteSpeaker`** xuyên suốt [workspace_repository.dart](file:///D:/hieu/app/lib/data/repositories/workspace_repository.dart), [demo_repository.dart](file:///D:/hieu/app/lib/data/repositories/demo_repository.dart), [live_workspace_repository.dart](file:///D:/hieu/app/lib/data/repositories/live_workspace_repository.dart), [supabase_gateway.dart](file:///D:/hieu/app/lib/data/services/supabase_gateway.dart), [workspace_view_model.dart](file:///D:/hieu/app/lib/ui/features/live_session/workspace_view_model.dart) và nút **`Xóa người tham gia`** có hộp thoại xác nhận + thông báo SnackBar.
   - Khi nhấn **`Thêm vào hội thoại`**, mở hộp thoại **`Chọn phiên tham gia`** (`DropdownButtonFormField`) cho phép chọn bất kỳ hội thoại nào để tham gia và hiển thị thông báo `SnackBar` ngay (`Đã thêm <Tên> vào hội thoại "<Tên phiên>"`).
2. **Xóa phần thêm phiên nhỏ — `Trang chủ` chỉ quản lý phiên chính ([home_workspace_screen.dart](file:///D:/hieu/app/lib/ui/features/home/home_workspace_screen.dart)):**
   - Gỡ bỏ `SessionGrouping` và các nút `Thêm phiên nhỏ` / nhóm lồng nhau; danh sách trên `Trang chủ` hiển thị trực tiếp từng cuộc hội thoại chính kèm avatar đa sắc, nút sửa, nút xóa, chọn tất cả và xóa hàng loạt.
3. **Tách riêng `Tóm tắt` & `Biên bản` thành 2 nút icon ở bên phải ([meeting_minutes_dialog.dart](file:///D:/hieu/app/lib/ui/core/widgets/meeting_minutes_dialog.dart), [live_session_screen.dart](file:///D:/hieu/app/lib/ui/features/live_session/live_session_screen.dart)):**
   - Phần đầu phiên chính hiển thị tiêu đề bên trái và cụm 2 icon riêng ở **bên phải**: icon **`Tóm tắt`** (`MorphIcons.sparkles`, màu Violet) và icon **`Biên bản`** (`MorphIcons.file`, màu Cobalt), mở hộp thoại độc lập (`MeetingDocumentSection.summary` / `MeetingDocumentSection.minutes`) kèm sao chép/tạo lại/xóa riêng biệt.

### Bằng chứng kiểm tra (`home-devices-split-20261129`)

| Hạng mục | Trạng thái | Bằng chứng |
|---|---|---|
| Quét `Icons.*` = `0`, mã hex ngoài `app_tokens.dart` = `0`, `impeccable detect` | **PASS** | `ICONS_COUNT=0`, `RAW_HEX_COUNT=0`, `impeccable.cmd detect --json lib` → `[]` |
| Phân tích tĩnh (`flutter analyze`) | **PASS** | `task-2927`, exit `0` — `No issues found! (ran in 4.9s)` |
| Toàn bộ unit + widget tests (`flutter test -r expanded`) | **PASS (93/93)** | `task-2927`, exit `0` — gồm unit tests `deleteSpeaker` (Demo, VM, `SupabaseGateway` mock) & `attachSpeaker(targetSessionId:)`, widget tests 4 tab, tách dialog Tóm tắt/Biên bản, chọn phiên tham gia, xóa người tham gia, mobile a11y & textScale `2.0x` |
| Build Web release (`flutter build web --release --no-web-resources-cdn`) | **PASS** | `task-2932`, exit `0` (`Wasm dry run succeeded`, `√ Built build\web` trong `59.8s`) |
| Chrome headless runtime (`node tools/browser/smoke.cjs home-devices-split-20261129`) | **PASS (15/15 checks)** | [docs/evidence/home-devices-split-20261129/browser.json](file:///D:/hieu/app/docs/evidence/home-devices-split-20261129/browser.json) — `errors: []`, `externalRequests: []`, kiểm tra trực quan Desktop/Mobile (Light/Dark, Tóm tắt, Biên bản, Thiết bị & Người nói, Tra cứu, Cài đặt) |
| Preview HTTP local server (`http://127.0.0.1:8765/`) | **RUNNING** | `task-2746` — `HTTP=200 CACHE=no-store` |

### SHA-256 các file thay đổi (`home-devices-split-20261129`)

| File | SHA-256 |
|---|---|
| `lib/app.dart` | `4B76F4F2D5BB49C4FDB13D799F41BBFF16C8949CF63E2DC0466E1139316D6A2C` |
| `lib/domain/models/models.dart` | `7A6B7EBEBF696FFFFDF91D74BC785127F97D2527AA7844BF70B1B8A89085D51D` |
| `lib/data/repositories/workspace_repository.dart` | `4F656D6E65B995738C81899274CCBF64574F9D420484CD745A73FAF54360ACE5` |
| `lib/data/repositories/demo_repository.dart` | `CA652DF93D98DEDFA114675755152A0DCBFC66FAB309C8FB594DFE3873F9724F` |
| `lib/data/repositories/live_workspace_repository.dart` | `DA955E16CEC5F410D7BD6EB94C017A0DBD83BB8FABF19CF5B252BA1A40F07981` |
| `lib/data/services/supabase_gateway.dart` | `C43CF9B94621016847C98744C7D1E06DEE9C7D3A976F8E98E01DAF807E356AB1` |
| `lib/ui/core/widgets/adaptive_scaffold.dart` | `C0EF6430907720E5F6B34EA23DB9655A3AF89154ECC6063B7CDB076C4B8D89C2` |
| `lib/ui/core/widgets/meeting_minutes_dialog.dart` | `6D6E0672085EF52C7E3363BA49DCA3B93E229DF34947E31EB1940CCB84CEA9D0` |
| `lib/ui/features/home/home_workspace_screen.dart` | `43823E3B8161DB2368E0102B0BC15BFA7D64A510150A93B6F8F55237BDCE4370` |
| `lib/ui/features/live_session/live_session_screen.dart` | `7DB0A82298B620598D19FA41D3F4AE52CE1DCDBF1FCB8CAF2077AB016F41DB6C` |
| `lib/ui/features/live_session/workspace_view_model.dart` | `478835A3647A297E9248C5108958A57D55F439ED00D1373D9210E4B67E340F57` |
| `lib/ui/features/sessions_devices/sessions_devices_screen.dart` | `D437DA42010DB29C0B4C06884820A6E698857202B71F1AAD31C62F0B6BAB31D9` |
| `lib/l10n/app_vi.arb` | `D17B773B02C3B93174F85BA3E785A47478BB00BAA055850CF4EE40601AD71997` |
| `lib/l10n/app_en.arb` | `2A1825588B15E9F125864A44BFE78FCF10964C540E62E56E640148920FA16C22` |
| `DESIGN.md` | `307CA1E80381EA3A5ADD310D0E13B59C482209E24859F41419C6395148E84D0C` |
| `design-system/ai-meeting-interpreter/MASTER.md` | `D348283D0CABDABDEF6D4DFA8FB95B831E83103352F0A555377DF64E064BA5FD` |
| `test/unit/live_services_test.dart` | `4C348EF53F03191E6D1A649AD621CFB14717DACCF64F03F45F7DC0039A55715E` |
| `test/unit/minutes_delete_test.dart` | `3AFFBD4F3C6F2DCEF17DEA928776721405304B17143EC3C4D24957A80E5CBD4F` |
| `test/widget_test.dart` | `E9A285024BC17402B4DB0EA73F3F9759D9E6F289EAAF8A770C4D1F2D0BB200B0` |
| `tools/browser/smoke.cjs` | `8024EB767F43D110E5AA471B5A5216347982E07A8A84DE09A1951F82A8F79E1E` |

---

## 0.1. Lịch sử giai đoạn — Trang chủ hợp nhất (`home-lively-ui-20261129`)

1. **Hợp nhất điều hướng thành 3 mục & tên `Trang chủ` ([app.dart](file:///D:/hieu/app/lib/app.dart), [adaptive_scaffold.dart](file:///D:/hieu/app/lib/ui/core/widgets/adaptive_scaffold.dart), [morph_icon.dart](file:///D:/hieu/app/lib/ui/core/widgets/morph_icon.dart)):**
   - Gộp tab `Biên bản` và `Hội thoại & thiết bị` thành một tab duy nhất **`Trang chủ`** (`Trang chủ` | `Tra cứu` | `Cài đặt`) sử dụng bộ icon SVG từ repo `morphicons` (`MorphIcons.home`, `MorphIcons.arrowLeft`, `MorphIcons.layers`).
   - Bổ sung thẻ tiêu đề `VTrans` kèm logo gradient tròn bo góc và điều hướng hai chế độ Desktop Rail (`84dp`) / Mobile NavigationBar (`74dp`).
2. **Phân cấp 2 tầng Danh sách cuộc hội thoại -> Phiên nhỏ ([session_grouping.dart](file:///D:/hieu/app/lib/domain/session_grouping.dart), [home_workspace_screen.dart](file:///D:/hieu/app/lib/ui/features/home/home_workspace_screen.dart), [sessions_devices_screen.dart](file:///D:/hieu/app/lib/ui/features/sessions_devices/sessions_devices_screen.dart)):**
   - Tầng 1 hiển thị **Danh sách các cuộc hội thoại** nhóm theo tiền tố tiêu đề `Cuộc hội thoại · Phiên nhỏ` kèm avatar tròn đa sắc tố, số đếm phiên nhỏ, huy hiệu trạng thái biên bản và nút `+ Thêm phiên nhỏ`.
   - Khi nhấn vào một cuộc hội thoại sẽ mở danh sách **các phiên nhỏ** với đầy đủ tính năng: mở chi tiết phiên nhỏ, **`Tóm tắt & biên bản`** (giữ nguyên logic tóm tắt & Markdown), **`Sửa hội thoại`**, **`Xóa cuộc hội thoại`**, chọn hàng loạt (`Chọn tất cả` / `Xóa đã chọn` / `Xóa tất cả`), cùng tab **`Thiết bị & Người nói`** ngay trong `Trang chủ` (`Hội thoại` | `Thiết bị & Người nói`).
   - Trên Desktop rộng (`>= 1000dp` và `textScale <= 1.5`), panel trái (`320dp`) hiển thị song song với luồng hội thoại & thanh thu âm [LiveSessionScreen](file:///D:/hieu/app/lib/ui/features/live_session/live_session_screen.dart); trên Mobile/hẹp mở màn hình chi tiết phiên nhỏ với nút quay lại **`Danh sách hội thoại`**.
3. **Giao diện sinh động đa sắc tố ([app_tokens.dart](file:///D:/hieu/app/lib/ui/core/theme/app_tokens.dart), [app_theme.dart](file:///D:/hieu/app/lib/ui/core/theme/app_theme.dart), [turn_row.dart](file:///D:/hieu/app/lib/ui/core/widgets/turn_row.dart)):**
   - Thêm token `brandGradientStart`/`brandGradientEnd`, nhóm accent Violet/Emerald/Amber đạt tương phản WCAG AA cho Light/Dark, cùng `avatarColorFor` gán màu avatar tròn đa sắc theo tên hội thoại/người nói mà vẫn giữ nền đọc văn bản sạch.

### Bằng chứng kiểm tra (`home-lively-ui-20261129`)

| Hạng mục | Trạng thái | Bằng chứng |
|---|---|---|
| Quét `Icons.*` = `0`, mã hex ngoài `app_tokens.dart` = `0`, `impeccable detect` | **PASS** | `ICONS_COUNT=0`, `RAW_HEX_COUNT=0`, `impeccable.cmd detect --json lib` → `[]` |
| Phân tích tĩnh (`flutter analyze`) | **PASS** | `task-2769`, exit `0` — `No issues found! (ran in 4.9s)` |
| Toàn bộ unit + widget tests (`flutter test`) | **PASS (95/95)** | `task-2769`, exit `0` — Light/Dark, VI/EN, `390×844` / `800×900` / `1280×800`, textScale `1.0x`/`1.3x`/`2.0x`, nhóm hội thoại -> phiên nhỏ, `androidTapTargetGuideline`/`iOSTapTargetGuideline`/`labeledTapTargetGuideline`/`textContrastGuideline` |
| Build Web release (`flutter build web --release --no-web-resources-cdn`) | **PASS** | `task-2769`, exit `0` (`Wasm dry run succeeded`, `√ Built build\web` trong `53.1s`) |
| Chrome headless runtime (`node tools/browser/smoke.cjs home-lively-ui-20261129`) | **PASS (20/20 checks)** | [docs/evidence/home-lively-ui-20261129/browser.json](file:///D:/hieu/app/docs/evidence/home-lively-ui-20261129/browser.json) — `errors: []`, `externalRequests: []`, kiểm tra trực quan 8 ảnh Desktop/Mobile Light & Dark trong `.impeccable/review/` |
| Preview HTTP local server (`http://127.0.0.1:8765/`) | **RUNNING** | `task-2746` — `HTTP=200 CACHE=no-store` |

### SHA-256 các file thay đổi (`home-lively-ui-20261129`)

| File | SHA-256 |
|---|---|
| `lib/domain/session_grouping.dart` | `B93DC969F27D58449B670261BFD95A7B803632F1EF9DD9A8F99110907585628F` |
| `lib/domain/models/models.dart` | `51CE1A56091B87564AAE7EE7DBDDA3E979EBC4C0CCE7D2C0BEC82AC82869298E` |
| `lib/app.dart` | `5C11ECDE3E0AF25A9437E1403AEB47B7D1FFEC42433761575E61C562A3E553A9` |
| `lib/ui/core/theme/app_tokens.dart` | `DCCB9A0744162A5A6FBCD499DA1A288DBE403A21432F526CC900017E4D3D62BD` |
| `lib/ui/core/theme/app_theme.dart` | `51B37FDBE9299C31AF2F5A7B2F0EA63DFB7F1CE327B707EFC4F8855D2A386CD6` |
| `lib/ui/core/widgets/adaptive_scaffold.dart` | `61FA307E49233835C6220FFA0931B90CC598DBD9D36A0A9FCB3F294CED78C608` |
| `lib/ui/core/widgets/morph_icon.dart` | `FA23AB83C4B37B8E09E6E52112B744AB5A7697B98844D8E814CB0E4795175732` |
| `lib/ui/core/widgets/turn_row.dart` | `7B1B9B8F1C86F5EFB59530592624368560A51F2E695A8957D4E40C5768982818` |
| `lib/ui/features/home/home_workspace_screen.dart` | `12896BF21CFF9D6252A5E754C7ED6F3DDFD738E1EFCF468903D4D575D18D5F86` |
| `lib/ui/features/live_session/live_session_screen.dart` | `9C0A5C0903BCA1C54416E5E0F420390F575E0D2427DE353F82A54CECCE092CAF` |
| `lib/ui/features/sessions_devices/sessions_devices_screen.dart` | `455766692A4D4CBE81B3A8200306567580FB8FF5B990A32CF785C96B7221E75B` |
| `lib/l10n/app_vi.arb` | `4D503CCE6BFD3848B6F9100DD59F74CB6C4EC73AA4FAFFD9407F0164C4017BE4` |
| `lib/l10n/app_en.arb` | `B65E7246DD1AC72C38B579ADEDEFEA8CA9AE95B5BE5A0E37A7F6195637B36594` |
| `DESIGN.md` | `884009A787753A53E01E1C9D33D4BA92DAC68330F4AD808C13C664BE795A91E3` |
| `design-system/ai-meeting-interpreter/MASTER.md` | `A59EB8D79D279639B246D685F7638FC880F8A3E537357163884672C8E1301F00` |
| `test/unit/session_grouping_test.dart` | `DC6DC04350497B1F63CBC4967F67D5AE42A33429FED638B1B7FA6A8A09FE46E0` |
| `test/widget_test.dart` | `4566241375054E1C85A56D715F8C53937F75F7A161F43235514405405B0550FC` |
| `tools/browser/smoke.cjs` | `B93DB4141E0B6980041E569B132060221BEC5DF61871DC98CC9A1F43F184D418` |

---

## 0.0. Lịch sử giai đoạn — Thiết kế lại giao diện Messenger / Zalo (`messenger-zalo-ui-20261129`)

1. **Hệ màu & Theme Zalo / Messenger Clean Blue ([app_tokens.dart](file:///D:/hieu/app/lib/ui/core/theme/app_tokens.dart), [app_theme.dart](file:///D:/hieu/app/lib/ui/core/theme/app_theme.dart)):**
   - Bảng màu chuẩn Messenger/Zalo đạt tương phản WCAG AA (`#005CE6` Light / `#7CB8FF` Dark), nền luồng chat (`#EEF1F6` Light / `#18191A` Dark), bong bóng tin nhắn đến (`#FFFFFF` / `#242526`) và tin nhắn của tôi (`#E5F1FF` / `#152E52`), chip âm thanh nội tuyến, và thanh `NavigationBar` nền sáng/tối gọn trên mobile (`74dp`).
2. **Bố cục 4 vùng Desktop & Bong bóng chat ([adaptive_scaffold.dart](file:///D:/hieu/app/lib/ui/core/widgets/adaptive_scaffold.dart), [live_session_screen.dart](file:///D:/hieu/app/lib/ui/features/live_session/live_session_screen.dart), [turn_row.dart](file:///D:/hieu/app/lib/ui/core/widgets/turn_row.dart)):**
   - Desktop rộng (`>= 1120dp`): thanh điều hướng Zalo Blue (`84dp`) | danh sách cuộc hội thoại bên trái (`240dp` kèm avatar chữ cái đầu) | vùng chat chính (header ghim + luồng bong bóng + dock thu âm/trả lời ghim dưới) | ngăn kéo chi tiết lượt nói & biểu đồ dạng sóng (`308dp`).
   - Mobile (`< 600dp`) và tỷ lệ chữ lớn (`> 1.25x` / `2.0x`): tự động cuộn đồng bộ header/thu âm trong `CustomScrollView` để tránh tràn khung hoặc che nút; `TurnInspector` mở bằng bottom sheet `75%`.
   - Bong bóng hội thoại bo góc bất đối xứng kiểu Messenger/Zalo (`18dp` / đuôi `4dp`), avatar tròn đặt ngoài bong bóng bên trái, khối trích dẫn trả lời bo tròn viền `1px`, nút phát âm thanh hình tròn trong pill.
3. **Đồng bộ màn hình phụ & tài liệu thiết kế:**
   - Cập nhật avatar tròn hội thoại trong [sessions_devices_screen.dart](file:///D:/hieu/app/lib/ui/features/sessions_devices/sessions_devices_screen.dart), thanh tìm kiếm bo tròn trong [search_screen.dart](file:///D:/hieu/app/lib/ui/features/search_glossary/search_screen.dart), biểu tượng tròn trong [sign_in_screen.dart](file:///D:/hieu/app/lib/ui/features/auth/sign_in_screen.dart), cùng [DESIGN.md](file:///D:/hieu/app/DESIGN.md) & [MASTER.md](file:///D:/hieu/app/design-system/ai-meeting-interpreter/MASTER.md).

### Bằng chứng kiểm tra (`messenger-zalo-ui-20261129`)

| Hạng mục | Trạng thái | Bằng chứng |
|---|---|---|
| Quét `Icons.*` = `0`, mã hex ngoài `app_tokens.dart` = `0`, `impeccable detect` | **PASS** | `ICONS_COUNT=0`, `RAW_HEX_COUNT=0`, `impeccable.cmd detect --json lib` → `[]` |
| Phân tích tĩnh (`flutter analyze`) | **PASS** | `task-2530`, exit `0` — `No issues found! (ran in 4.9s)` |
| Toàn bộ unit + widget tests (`flutter test -r expanded`) | **PASS (93/93)** | `task-2530`, exit `0` — Light/Dark, VI/EN, `390×844` / `800×900` / `1280×800`, textScale `1.0x`/`1.3x`/`2.0x`, `androidTapTargetGuideline`/`iOSTapTargetGuideline`/`labeledTapTargetGuideline`/`textContrastGuideline` |
| Build Web release (`flutter build web --release --no-web-resources-cdn`) | **PASS** | `task-2537`, exit `0` (`Wasm dry run succeeded`, `√ Built build\web`) |
| Chrome headless runtime (`node tools/browser/smoke.cjs messenger-zalo-ui-20261129`) | **PASS (19/19 checks)** | [docs/evidence/messenger-zalo-ui-20261129/browser.json](file:///D:/hieu/app/docs/evidence/messenger-zalo-ui-20261129/browser.json) — `errors: []`, `externalRequests: []`, kiểm tra trực quan 7 ảnh chụp Desktop/Mobile Light & Dark trong `.impeccable/review/` |
| Preview HTTP local server (`http://127.0.0.1:8765/`) | **RUNNING** | `task-2542` — `HTTP=200 CACHE=no-store` |

### SHA-256 các file thay đổi (`messenger-zalo-ui-20261129`)

| File | SHA-256 |
|---|---|
| `lib/ui/core/theme/app_tokens.dart` | `37A7F577BA54422CACD87C62B340F5BE6A91606F3F8D6A7F14173711EC55C363` |
| `lib/ui/core/theme/app_theme.dart` | `D52714BD2C196833680B6760C76FE8AE6A0FEFA2C1307F52C1A496CB08E6A624` |
| `lib/ui/core/widgets/adaptive_scaffold.dart` | `250D7A5DC4939D90BC086F29593C35C859BF4F83F6A747A741655F7A24D978FC` |
| `lib/ui/core/widgets/turn_row.dart` | `9613F9AB7D3465D144BB8C8CF05CFC8504FDF1082C6833A59B17EB1AE769CCC7` |
| `lib/ui/features/live_session/live_session_screen.dart` | `8671B704B13004D88AC8CFBF029BC980110E1BA7D06D8F442760EB35199EA964` |
| `lib/ui/features/sessions_devices/sessions_devices_screen.dart` | `D5CA03C840AD71D84E1A4A275634DD7716BCD65163281FCCE211B664EB0FA550` |
| `lib/ui/features/search_glossary/search_screen.dart` | `A5A85E8806B031C206DC692D54D4EC320F7FC205F1158E14A49C027849390648` |
| `lib/ui/features/auth/sign_in_screen.dart` | `BCD9F6F50B6DE8212A66DB9AF962033D7D4F82296436D91BAE8AAA44AFF1D218` |
| `DESIGN.md` | `D220CFC36809D4763B9E2838C9A5C38DFF0521DC9B11D7FC279F08139E2452A5` |
| `design-system/ai-meeting-interpreter/MASTER.md` | `F3637E16A4719D4BDCAD34A6E986741D5AAA0D4D6F9F8DEAA1602123D5990793` |

---

## 0.1. Lịch sử giai đoạn trước — Chỉnh sửa & Xóa thuật ngữ (`glossary-crud-20261129`)

1. **Model & Repository/Gateway/ViewModel:**
   - Bổ sung `GlossaryTerm.owner` (`owner: ?owner` trong `toJson`) tại [glossary_term.dart](file:///D:/hieu/app/lib/domain/models/glossary_term.dart).
   - Bổ sung `updateGlossaryTerm` & `deleteGlossaryTerm` xuyên suốt [workspace_repository.dart](file:///D:/hieu/app/lib/data/repositories/workspace_repository.dart), [demo_repository.dart](file:///D:/hieu/app/lib/data/repositories/demo_repository.dart), [live_workspace_repository.dart](file:///D:/hieu/app/lib/data/repositories/live_workspace_repository.dart), [supabase_gateway.dart](file:///D:/hieu/app/lib/data/services/supabase_gateway.dart) (PATCH chỉ gửi đúng cột được cấp quyền `vi, en, abbr, aliases_en`, `DELETE` theo `id`), và [workspace_view_model.dart](file:///D:/hieu/app/lib/ui/features/live_session/workspace_view_model.dart).
2. **Giao diện Tra cứu / Thuật ngữ & Song ngữ:**
   - Cập nhật [app_vi.arb](file:///D:/hieu/app/lib/l10n/app_vi.arb) & [app_en.arb](file:///D:/hieu/app/lib/l10n/app_en.arb) và chạy `flutter gen-l10n`.
   - Trong [search_screen.dart](file:///D:/hieu/app/lib/ui/features/search_glossary/search_screen.dart): mở rộng `GlossaryTermEditor` hỗ trợ chỉnh sửa thuật ngữ có sẵn; thêm nút Sửa (`MorphIcons.edit`) & Xóa (`MorphIcons.trash`) + hộp thoại xác nhận `confirm-delete-glossary-btn` thích ứng desktop (`>= 600px`: cột `Thao tác`) và mobile (`< 600px`: hàng `Wrap` `TextButton.icon`); ẩn nút sửa/xóa trên các dòng hệ thống chỉ đọc ở chế độ Live (`term.owner == null`).
3. **Migration Supabase RLS cho `PATCH` thuật ngữ (`rahgtyduxampufklgbbf`):**
   - Đã tạo file [20261129_glossary_update_rls.sql](file:///D:/hieu/app/docs/migrations/20261129_glossary_update_rls.sql) (`grant update (abbr, aliases_en, aliases_vi, en, vi)` + policy `glossary_update`). Policy `glossary_delete` đã có sẵn trên `rahgtyduxampufklgbbf`; cần chạy `20261129_glossary_update_rls.sql` trong Supabase SQL Editor để kích hoạt `PATCH` trực tiếp trên server thật (công cụ `supabase_mcp` `execute_sql` bị IDE client tự hủy xác nhận).

### Bằng chứng kiểm tra (`glossary-crud-20261129`)

| Hạng mục | Trạng thái | Bằng chứng |
|---|---|---|
| Quét `Icons.*` = `0`, mã hex ngoài `app_tokens.dart` = `0`, `impeccable detect` | **PASS** | `ICONS_COUNT=0`, `RAW_HEX_COUNT=0`, `impeccable.cmd detect --json lib` → `[]` |
| Phân tích tĩnh (`flutter analyze`) | **PASS** | `task-2375`, exit `0` — `No issues found! (ran in 4.2s)` |
| Toàn bộ unit + widget tests (`flutter test -r expanded`) | **PASS (93/93)** | `task-2375`, exit `0` — gồm unit tests `updateGlossaryTerm`/`deleteGlossaryTerm` (Demo, ViewModel, `SupabaseGateway` mock PATCH/DELETE), widget tests chỉnh sửa/xóa thuật ngữ, mobile a11y `390x844` & textScale `2.0x` |
| Build Web release (`flutter build web --release --no-web-resources-cdn`) | **PASS** | `task-2385`, exit `0` (`Wasm dry run succeeded`, `√ Built build\web`) |
| Chrome headless runtime (`node tools/browser/smoke.cjs glossary-crud-20261129`) | **PASS (19/19 checks)** | [docs/evidence/glossary-crud-20261129/browser.json](file:///D:/hieu/app/docs/evidence/glossary-crud-20261129/browser.json) — `errors: []`, `externalRequests: []`, kiểm tra trực quan [desktop](file:///D:/hieu/app/.impeccable/review/glossary-crud-20261129-glossary-desktop.png) & [mobile](file:///D:/hieu/app/.impeccable/review/glossary-crud-20261129-glossary-mobile.png) |
| Preview HTTP local server (`http://127.0.0.1:8765/`) | **RUNNING** | `task-2391` — `HTTP=200 CACHE=no-store` |
| Áp dụng `20261129_glossary_update_rls.sql` & `PATCH`/`DELETE` live trên `rahgtyduxampufklgbbf` | **NOT RUN LIVE** | `execute_sql` bị client tự hủy xác nhận; `SupabaseGateway` đã kiểm thử qua `MockClient` + Demo runtime |

### SHA-256 các file thay đổi (`glossary-crud-20261129`)

| File | SHA-256 |
|---|---|
| `docs/migrations/20261129_glossary_update_rls.sql` | `D0153BB40116286B63CED1AA680707F89B1A9D2A7F48B5DB05F6C34F38460967` |
| `lib/domain/models/glossary_term.dart` | `A72BB1A21BE4C3FC984397572A88ACE8F0BC4C85D7BDB5D1F54B707D24746833` |
| `lib/data/repositories/workspace_repository.dart` | `DA2D03F6825F8ECCF397AE25E287E58139DBBEEB252B43785426ED250CD4BE69` |
| `lib/data/repositories/demo_repository.dart` | `3C46BE3C98BCFB33153F1D55343F29F7CFD4E3168D7274FA92E88CDD7C96BFA7` |
| `lib/data/repositories/live_workspace_repository.dart` | `548B0BFB85BC98167F0FFD62BEDC50D396EBEDC0BE04441865DD48C0B6B4C909` |
| `lib/data/services/supabase_gateway.dart` | `3B053520630BA7E6F112486D9C7D3463441E91E818B39BE4683FF75E1DDA33CC` |
| `lib/ui/features/live_session/workspace_view_model.dart` | `EAE5470AD51E1D23F3796E38480C089A9FCA82371BE1B2A3A1B459BC973E43C8` |
| `lib/ui/features/search_glossary/search_screen.dart` | `58B8216824E7F4284CD266CABEED656EE1B0A4380F75057822352E41EE7DB341` |
| `lib/l10n/app_vi.arb` | `7C50AAF251646E3F7EFE878324E67226266857A86BA7FB13E39D81D227527FBE` |
| `lib/l10n/app_en.arb` | `A979E24202E5541AE04FF112586B718E2B33205609C3EBF93D1003BD796D701A` |
| `test/unit/minutes_delete_test.dart` | `4009531831DE01B4270A01B633141CB829412FB413786C86C1BD89561B0E5EB5` |
| `test/unit/live_services_test.dart` | `B84EBE9C8F9EF075FE362F6545514B929D8E525F9EE9D607BF2B2C428C4C052D` |
| `test/widget_test.dart` | `3F354B4E5E39D4361898CB7D80AC68B089A72B8B59A2622BACDF5ECC98E438C5` |
| `tools/browser/smoke.cjs` | `BFF444D4251F056083A093E6FA7B50943E00623BAAE53B3B51141BA6B26FFC1F` |

---

## 1. Đánh giá 2 repo tham khảo & tích hợp skill (lịch sử `supabase-reply-wave-20261123`)

1. **`https://github.com/mattpocock/skills.git` (MIT, Stars: ~331k):** **Phù hợp & đã clone** tại `D:/hieu/app/third_party/mattpocock-skills`. Bộ skill ngắn gọn, độc lập nền tảng; các phần bổ trợ hữu ích (`domain-modeling`, `improve-codebase-architecture`, `diagnosing-bugs`, `grill-me`, `handoff`, `to-spec`, `writing-for-agents`) đã được dẫn chiếu vào [AGENTS.md](file:///D:/hieu/app/AGENTS.md) mà không đè lên `.agents/skills`.
2. **`https://github.com/github/spec-kit.git` (MIT, Stars: ~151k):** **Không clone vào repo dự án.** Spec Kit là toolkit CLI Python `.specify/` hướng khởi tạo dự án mới theo chu trình spec/plan/tasks, trùng lặp với `spec-driven-development`, `planning-and-task-breakdown`, `AGENTS.md` và quy trình nghiệm thu hiện có.

---

## 2. Các nâng cấp giai đoạn `supabase-reply-wave-20261123`

1. **Áp dụng tài khoản & dự án Supabase `rahgtyduxampufklgbbf` cho toàn bộ dự án:**
   - Cố định URL `https://rahgtyduxampufklgbbf.supabase.co` và publishable key `sb_publishable_cs7bbYW097bhMusdEP3Kyw_3R4tY584` qua `AppConfig.defaultSupabaseUrl` / `defaultPublishableKey` trong [app_config.dart](file:///D:/hieu/app/lib/domain/models/app_config.dart), tự đồng bộ cấu hình cũ khi thiếu URL/key trong [settings_view_model.dart](file:///D:/hieu/app/lib/ui/features/settings/settings_view_model.dart).
   - Tách `supabaseReady` khỏi `apiReady` (`liveReady => supabaseReady`): `LiveWorkspaceRepository` làm việc trực tiếp với Supabase (`createTurn`, `deleteTurn`, `signUp`, `signIn`) ngay cả khi chưa bật Python FastAPI local (`api == null`), đồng thời chuyển trạng thái `demo: false` khi đăng nhập/đăng ký thành công trong [bootstrap.dart](file:///D:/hieu/app/lib/bootstrap.dart) & [sign_in_screen.dart](file:///D:/hieu/app/lib/ui/features/auth/sign_in_screen.dart).
   - Áp dụng SQL migration trực tiếp trên dự án Supabase `rahgtyduxampufklgbbf` (lưu tại [20261123_turns_reply_delete_rls.sql](file:///D:/hieu/app/docs/migrations/20261123_turns_reply_delete_rls.sql)): thêm cột `public.turns.reply_to_turn_id`, chỉ mục `turns_reply_to_turn_id_idx`, cấp quyền `INSERT` theo cột + `DELETE` cho role `authenticated`, tạo policy RLS `turns_insert` và `turns_delete`. Kiểm tra `get_advisors(security)` trả `{"lints":[]}`.
2. **Xóa & Trả lời từng lượt nói nhỏ trong cuộc hội thoại:**
   - Sinh thêm icon `send` và `undo` (`MorphIcons.reply`) từ repo clone `guillermolg00/morphicons` bằng [generate_morph_icons.cjs](file:///D:/hieu/app/tools/generate_morph_icons.cjs).
   - Thêm `Turn.replyToTurnId` trong [turn.dart](file:///D:/hieu/app/lib/domain/models/turn.dart), phương thức `deleteTurn` và `createReplyTurn` từ Gateway đến ViewModel, banner trích dẫn lượt được trả lời và nút **Trả lời** / **Xóa** trên mỗi [TurnRow](file:///D:/hieu/app/lib/ui/core/widgets/turn_row.dart), cùng thanh soạn trả lời ghim cuối luồng hội thoại trong [live_session_screen.dart](file:///D:/hieu/app/lib/ui/features/live_session/live_session_screen.dart).
3. **Biểu đồ dạng sóng tương tác tối giản (nghe lại & tua trực tiếp):**
   - Trong [audio_waveform_chart.dart](file:///D:/hieu/app/lib/ui/core/widgets/audio_waveform_chart.dart): xóa tiêu đề `"Biểu đồ dạng sóng"`, xóa tag `"PCM16 · 16000 Hz"` / `"Mô phỏng mẫu demo"` và xóa dòng `Đỉnh/RMS dBFS`.
   - Bổ sung chạm/kéo trực tiếp trên thanh sóng (`onSeek` + playhead + nút trượt) nối tới `AppAudioPlayer.seek` / `initialFraction` và `WorkspaceViewModel.seekAudio`.
4. **Dọn nhãn phần Tra cứu & Thuật ngữ:**
   - Sửa `app_vi.arb` / `app_en.arb`: bỏ chữ `"ĐT–VT"` (còn `"Thuật ngữ"` / `"Glossary"`) và bỏ chữ `"không cần dấu"` (còn `"Tìm nội dung, thuật ngữ…"` / `"Find text or terms…"`).
   - Viết hoa chữ cái đầu cho mọi mục tiếng Anh và tiếng Việt qua `GlossaryTerm.capitalizeFirst` tại [search_screen.dart](file:///D:/hieu/app/lib/ui/features/search_glossary/search_screen.dart) và [turn_row.dart](file:///D:/hieu/app/lib/ui/core/widgets/turn_row.dart).

---

## 3. Checklist nghiệm thu có bằng chứng (`supabase-reply-wave-20261123`)

| Hạng mục | Trạng thái | Bằng chứng |
|---|---|---|
| Supabase `rahgtyduxampufklgbbf`: schema + RLS `reply_to_turn_id` / `turns_insert` / `turns_delete` & `get_advisors(security)` | **PASS** | `information_schema.columns` có `reply_to_turn_id (uuid)`, `pg_policies` có `turns_insert`/`turns_delete`/`turns_select`, `get_advisors(security)` = `{"lints":[]}` |
| Quét `Icons.*` = `0`, mã hex ngoài `app_tokens.dart` = `0`, `impeccable detect` | **PASS** | `ICONS_COUNT=0`, `RAW_HEX_COUNT=0`, `impeccable.cmd detect --json lib` → `[]` |
| Phân tích tĩnh (`flutter analyze`) | **PASS** | Exit `0` — `No issues found! (ran in 4.5s)` |
| Toàn bộ unit + widget tests (`flutter test -r expanded`) | **PASS (93/93)** | `task-2208`, exit `0` — gồm unit tests reply/delete/seek/AppConfig (`waveform_stt_test.dart`, `live_services_test.dart`) và widget tests đầy đủ (`widget_test.dart`) |
| Build Web release (`flutter build web --release --no-web-resources-cdn`) | **PASS** | `task-2208`, exit `0` (`Wasm dry run succeeded`, `√ Built build\web`) |
| Chrome headless runtime (`node tools/browser/smoke.cjs supabase-reply-wave-20261123`) | **PASS (17/17 checks)** | [docs/evidence/supabase-reply-wave-20261123/browser.json](file:///D:/hieu/app/docs/evidence/supabase-reply-wave-20261123/browser.json) — `errors: []`, `externalRequests: []`, đã kiểm tra ảnh `.impeccable/review/supabase-reply-wave-20261123-*.png` |
| Preview HTTP local server (`http://127.0.0.1:8765/`) | **RUNNING** | `HTTP=200 CACHE=no-store` |
| Đăng nhập/đăng ký tài khoản Supabase thật & phát/tua âm thanh thật trên trình duyệt | **NOT RUN END-TO-END** | Đã kiểm chứng SQL/RLS trên `rahgtyduxampufklgbbf` và kiểm thử HTTP `MockClient` + fake recorder/player; chưa đăng nhập bằng email/mật khẩu thật của người dùng trong phiên này |

---

## 4. Phiên bản mã đã sửa & tạo mới (`supabase-reply-wave-20261123`, SHA-256)

| File | SHA-256 |
|---|---|
| `AGENTS.md` | `9A28FC3E80CC4A6695A33B13D8E7E9661594B45F990F6952AFB3FA93D625B3F2` |
| `docs/migrations/20261123_turns_reply_delete_rls.sql` | `FC9BE700540404DBF83CD81737291EAE4090408CCEEDE616C2CFB5785FAEE3ED` |
| `tools/generate_morph_icons.cjs` | `6851EADBFD8D45D38E5296FE90875666A7CEC0C00CE5A3BEECA4D465D7E2A1E7` |
| `lib/domain/models/app_config.dart` | `E57A9943555BA2D7A5FBCCE5D41A9991E473052A4C06576AC6115BA7D31B160D` |
| `lib/domain/models/turn.dart` | `D17B4829A047A3B620F27910644D591402E8ED640531251B663542C8D95AF2EE` |
| `lib/domain/models/glossary_term.dart` | `394BECC32B61C9A567F8A214ECEE6DEA9890D3B6DB361FB6C11DD7920134ADA0` |
| `lib/data/repositories/auth_repository.dart` | `B58B97C0DD2CED4F3C65642649411928A6CDB2AD85F97121704D3FB14339CC46` |
| `lib/data/repositories/workspace_repository.dart` | `A39F6D4F8844CB0EA5AD7F19090AE2F219E65C92E9A1269ED32DE360AF7F63CD` |
| `lib/data/repositories/demo_repository.dart` | `47529562FC4D58E09C7D628899CFAE4E20F6319A84BCE80523CEB76D5863A6BF` |
| `lib/data/repositories/live_workspace_repository.dart` | `8381960AAA83F6181ED5DC4AFD3C16BB8A756B7506740E9832F5EF841CBC07EC` |
| `lib/data/services/app_translator.dart` | `20C1EB12B9D56C228C946DC99B1CB37981702095EE4294413B7DAC6675A9A86B` |
| `lib/data/services/app_audio_player.dart` | `73452969DC4E7519545DC140541040D8E0F005653DCFF271725A5BE3B369F303` |
| `lib/data/services/app_audio_player_stub.dart` | `DF324CDC2D3B6501E0AEB53AF2E20E45461624EBBD3C45B237F132EC0154A3B5` |
| `lib/data/services/app_audio_player_web.dart` | `48DE5BBF366B58BC6C8A92589BE8EB96EB2C14BA0076DD85D9BCB6C97E44D187` |
| `lib/data/services/supabase_gateway.dart` | `28FFE4E1F39A7C751779307CDDBFA133C247E9D1C5035D964641D952A7FF1B1D` |
| `lib/bootstrap.dart` | `CD5E1056852082C1A650701FFF24351B425F994EE6BAF42E06000BC39BBB701E` |
| `lib/ui/core/widgets/morph_icon.dart` | `F388DE0973C5E777BF58C5E27216EE02CB09A9AE823387DB81DD1DAE947AC26B` |
| `lib/ui/core/widgets/morph_icons_data.g.dart` | `0F8D4A4EC3A602F3AF4672DEA391E50DD88D9CF3F3076EB6AC9EDA00C0A5E2AE` |
| `lib/ui/core/widgets/audio_waveform_chart.dart` | `C11837F97CC5B30219C9B1E6CCA62845B1EB2097F03725E9E87561944FA9C939` |
| `lib/ui/core/widgets/turn_row.dart` | `60537BC3EE1F8D0CFCEFA983432DA47983A483FE8F144F5E4D2FB9A7D19FB9D9` |
| `lib/ui/features/auth/sign_in_screen.dart` | `B4F8BF24E857A367207C13346AEB3919FEB788A8900AE36EFC0DD7AD1AA6E4BB` |
| `lib/ui/features/live_session/workspace_view_model.dart` | `98D716E0A909ACBFA0908FFFE60CA3E661DC155B9A2D2F13C259AA5B7A7A9263` |
| `lib/ui/features/live_session/live_session_screen.dart` | `22DA49459524A0BB3E133D8E68FA42E3AC0AF345805A334CD76EBB45F31DC341` |
| `lib/ui/features/search_glossary/search_screen.dart` | `FA2D4D1888E55CE34D24E96E7C5C138720809CCE9C4A4B859EE6891F7BBE5097` |
| `lib/ui/features/settings/settings_view_model.dart` | `0DBECC86C74B65596A34348507C3FBA01DB696D18940E751FF6E02B3053C8356` |
| `lib/l10n/app_vi.arb` | `5DB07DFDB4CB9642193BE7C1F8C4F3BACB2F290D754A94820F5E446B4631AFE1` |
| `lib/l10n/app_en.arb` | `5A8796D711A500E06A684B457176845F853527CCB1EC36C0A1779EE11B0709D2` |
| `test/support.dart` | `C42DA62F8BE8726898229FDC700F66623A2D33FA7909E8335AFD7F75D58C85C6` |
| `test/unit/minutes_delete_test.dart` | `4930B291985CBBB333E15B8C5EBBC411494FF9EA6B2C6622A464A873324898D9` |
| `test/unit/waveform_stt_test.dart` | `2D7EC8649FC457BE974CE31833700CD7F866CC3E6B2DC2FA4BED58F1B680ED99` |
| `test/unit/live_services_test.dart` | `612ED4E1C8511AD2E8EBFF426E62F5D5461C727FE5C94BB194B877FAF64BEE14` |
| `test/widget_test.dart` | `6FB955221FF4043FAD49284403D4CE9165A5650B09B4CD142DEEB2E2423A2B1F` |
| `tools/browser/smoke.cjs` | `2E0F23BF90579853A753C1EC353CB604554DD1BD405C8F92BE1ED7BB5A878C51` |
