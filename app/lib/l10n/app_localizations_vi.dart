// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Vietnamese (`vi`).
class AppLocalizationsVi extends AppLocalizations {
  AppLocalizationsVi([String locale = 'vi']) : super(locale);

  @override
  String get audioFileNav => 'Dịch tệp';

  @override
  String get audioFileTitle => 'Dịch tệp âm thanh';

  @override
  String get chooseWavFile => 'Chọn tệp WAV';

  @override
  String get wavLimits => 'WAV · Tối đa 60 giây và 2,5 MiB';

  @override
  String get translateAudioFile => 'Dịch âm thanh';

  @override
  String get translatingFile => 'Đang nhận dạng và dịch…';

  @override
  String get fileNeedsApi =>
      'Đăng nhập và kết nối FastAPI trong Cài đặt để dịch tệp.';

  @override
  String get fileNeedsSession =>
      'Mở hoặc tạo hội thoại ở Trang chủ để lưu bản dịch.';

  @override
  String get fileDestination => 'Kết quả sẽ được lưu vào hội thoại';

  @override
  String get fileTooLong => 'Chọn đoạn âm thanh dài tối đa 60 giây.';

  @override
  String get changeFile => 'Đổi tệp';

  @override
  String get mediaLimits =>
      'WAV, MP3, M4A · Tối đa 30 phút và 64 MiB. Tự động phân nhóm người nói.';

  @override
  String get pickMedia => 'Chọn tệp âm thanh';

  @override
  String get localOnly =>
      'Dùng FastAPI trên 127.0.0.1 để dịch tệp dài, MP3, M4A, tách người nói và tạo giọng đọc.';

  @override
  String get mediaInvalid =>
      'Không đọc được âm thanh. Chọn WAV, MP3 hoặc M4A hợp lệ.';

  @override
  String get unidentified => 'Chưa xác định';

  @override
  String get localVoice => 'Giọng đọc AI cục bộ';

  @override
  String get pickVoice => 'Chọn mẫu giọng WAV';

  @override
  String get voiceHint =>
      'Mẫu WAV PCM 16-bit, 3–8 giây, một người nói. Mẫu chỉ được xử lý trên máy này.';

  @override
  String get voiceConsent => 'Tôi có quyền dùng mẫu này để tạo giọng đọc AI.';

  @override
  String get listenTranslation => 'Nghe bản dịch';

  @override
  String get voiceFailed =>
      'Không tạo được giọng đọc. Kiểm tra mẫu và VieNeu trên máy này.';

  @override
  String get voiceBusy => 'Đang tạo giọng…';

  @override
  String get removeSample => 'Bỏ mẫu';

  @override
  String get appTitle => 'Vi - En Translate';

  @override
  String get live => 'Biên bản';

  @override
  String get sessions => 'Hội thoại & thiết bị';

  @override
  String get search => 'Tra cứu';

  @override
  String get settings => 'Cài đặt';

  @override
  String get demoBanner =>
      'Demo · Dữ liệu mẫu ngoại tuyến, không phải thiết bị đang hoạt động.';

  @override
  String get liveBanner => 'Đã kết nối · Dữ liệu của bạn';

  @override
  String get workspace => 'Không gian phiên dịch';

  @override
  String get sessionTitle => 'Tiến độ đồ án · Tầng thu RF';

  @override
  String get noSession => 'Chưa có hội thoại';

  @override
  String get chooseSession => 'Chọn hội thoại';

  @override
  String get refresh => 'Làm mới';

  @override
  String get loading => 'Đang tải dữ liệu…';

  @override
  String get retry => 'Thử lại';

  @override
  String get loadError =>
      'Không tải được dữ liệu. Kiểm tra kết nối rồi thử lại.';

  @override
  String get emptyTurns => 'Hội thoại chưa có lượt nói';

  @override
  String get emptyTurnsBody =>
      'Chọn một hội thoại khác, thu âm trên ứng dụng hoặc thêm lượt mẫu để xem biên bản song ngữ.';

  @override
  String get addDemoTurn => 'Thêm lượt mẫu';

  @override
  String get newTurns => 'Có lượt mới · Chuyển đến cuối';

  @override
  String get older => 'Tải lượt cũ hơn';

  @override
  String get original => 'Nguyên bản';

  @override
  String get translation => 'Bản dịch';

  @override
  String get teacher => 'Giảng viên';

  @override
  String get student => 'Sinh viên';

  @override
  String get other => 'Người nói';

  @override
  String get processing => 'Đang xử lý';

  @override
  String get ok => 'Hoàn tất';

  @override
  String get noSpeech => 'Không có lời nói';

  @override
  String get error => 'Lỗi xử lý';

  @override
  String get waiting => 'Đang chờ bản dịch…';

  @override
  String get inspect => 'Chi tiết lượt nói';

  @override
  String get inspectHint =>
      'Chọn một lượt để xem thuật ngữ và thời gian xử lý.';

  @override
  String get close => 'Đóng';

  @override
  String get glossary => 'Thuật ngữ';

  @override
  String get latency => 'Thời gian xử lý';

  @override
  String get notMeasured => 'Không có số đo trong dữ liệu mẫu';

  @override
  String get speakerMatch => 'Độ tương đồng người nói';

  @override
  String get identification => 'Nhận diện ngôn ngữ';

  @override
  String get audio => 'Nghe âm thanh';

  @override
  String get audioUnavailable =>
      'Âm thanh gốc chỉ phát được khi có bản thu trên ứng dụng hoặc kết nối hội thoại thật.';

  @override
  String get upload => 'Tải WAV';

  @override
  String get liveOnly => 'Tính năng này cần kết nối hội thoại thật.';

  @override
  String get sessionList => 'Các hội thoại';

  @override
  String get devices => 'Thiết bị';

  @override
  String get speakers => 'Người tham gia';

  @override
  String get newSession => 'Tạo hội thoại';

  @override
  String get editSession => 'Sửa hội thoại';

  @override
  String get titleLabel => 'Tên hội thoại';

  @override
  String get translationMode => 'Ngữ cảnh dịch';

  @override
  String get independent => 'Độc lập';

  @override
  String get glossaryMode => 'Kèm thuật ngữ';

  @override
  String get glossaryHistory => 'Thuật ngữ & lịch sử';

  @override
  String get historyTurns => 'Số lượt lịch sử';

  @override
  String get languageLock => 'Khóa ngôn ngữ';

  @override
  String get automatic => 'Tự động';

  @override
  String get save => 'Lưu';

  @override
  String get cancel => 'Hủy';

  @override
  String get saved => 'Đã lưu';

  @override
  String get invalidTitle => 'Nhập tên từ 1 đến 200 ký tự.';

  @override
  String get invalidHistory => 'Nhập số nguyên lớn hơn hoặc bằng 0.';

  @override
  String get bind => 'Gắn vào hội thoại đang chọn';

  @override
  String get unbind => 'Ngắt liên kết hội thoại';

  @override
  String get unbound => 'Chưa gắn hội thoại';

  @override
  String get lastSeen => 'Hoạt động gần nhất';

  @override
  String get sampleDevice => 'Thiết bị mẫu · không có telemetry trực tiếp';

  @override
  String get enroll => 'Thu giọng người nói';

  @override
  String get searchHint => 'Tìm nội dung, thuật ngữ…';

  @override
  String get searchTurns => 'Trong biên bản';

  @override
  String get noResults => 'Không có kết quả phù hợp';

  @override
  String get appearance => 'Giao diện';

  @override
  String get systemTheme => 'Theo hệ thống';

  @override
  String get lightTheme => 'Sáng';

  @override
  String get darkTheme => 'Tối';

  @override
  String get language => 'Ngôn ngữ';

  @override
  String get connection => 'Kết nối';

  @override
  String get demoMode => 'Chế độ Demo ngoại tuyến';

  @override
  String get demoNote =>
      'Bản Demo hoạt động không cần tài khoản. Thay đổi hội thoại mẫu chỉ được giữ trong lần chạy này.';

  @override
  String get supabaseUrl => 'URL Supabase';

  @override
  String get publicKey => 'Khóa publishable / anon';

  @override
  String get apiUrl => 'URL máy chủ VTrans';

  @override
  String get invalidUrl =>
      'Dùng HTTPS hoặc HTTP với localhost / 127.0.0.1, không kèm tài khoản hay tham số.';

  @override
  String get invalidKey => 'Chỉ dùng khóa publishable hoặc anon của dự án.';

  @override
  String get configRequired =>
      'Điền hai URL hợp lệ và khóa công khai trước khi kết nối.';

  @override
  String get saveError => 'Không lưu được cài đặt. Hãy thử lại.';

  @override
  String get configRecovered =>
      'Cài đặt lưu trước đó không hợp lệ. Đã trở về Demo an toàn.';

  @override
  String get signIn => 'Đăng nhập';

  @override
  String get email => 'Email';

  @override
  String get password => 'Mật khẩu';

  @override
  String get continueDemo => 'Tiếp tục Demo';

  @override
  String get signInNote => 'Đăng nhập vào không gian làm việc của bạn.';

  @override
  String get slice2Notice =>
      'Kết nối tài khoản thật sẽ được bật ở Slice 2. Bạn có thể khám phá bản Demo ngay.';

  @override
  String get signOut => 'Đăng xuất';

  @override
  String get invalidEmail => 'Nhập địa chỉ email hợp lệ.';

  @override
  String get passwordRequired => 'Nhập mật khẩu.';

  @override
  String get authError => 'Đăng nhập thất bại. Kiểm tra thông tin và kết nối.';

  @override
  String get sessionExpired => 'Đăng nhập đã hết hạn. Hãy đăng nhập lại.';

  @override
  String get audioTooLarge => 'WAV phải nhỏ hơn hoặc bằng 2,5 MiB.';

  @override
  String get invalidAudio => 'Chọn tệp WAV hợp lệ.';

  @override
  String get rejectedAudio =>
      'Âm thanh bị từ chối. Kiểm tra nội dung WAV rồi thử lại.';

  @override
  String get deviceConflict => 'Thiết bị chưa được gắn vào hội thoại.';

  @override
  String get notFound =>
      'Không tìm thấy tài nguyên hoặc bạn không có quyền truy cập.';

  @override
  String get requestFailed => 'Yêu cầu thất bại. Hãy thử lại.';

  @override
  String get health => 'Kiểm tra máy chủ';

  @override
  String get healthy => 'Máy chủ phản hồi';

  @override
  String get enrollment => 'Thu mẫu giọng';

  @override
  String get enrollFile => 'Tải WAV thu giọng';

  @override
  String get speakerName => 'Tên người nói';

  @override
  String get addSpeaker => 'Thêm người nói';

  @override
  String get attach => 'Thêm vào hội thoại';

  @override
  String get attached => 'Đã tham gia hội thoại';

  @override
  String get invalidName => 'Nhập tên từ 1 đến 100 ký tự.';

  @override
  String get emptyDevices => 'Chưa có thiết bị được cấp cho tài khoản.';

  @override
  String get emptySpeakers =>
      'Chưa có người nói. Thêm người tham gia trước khi thu giọng.';

  @override
  String get sampleMetrics =>
      'Các lượt mẫu chỉ minh họa nội dung; không có số đo hiệu năng.';

  @override
  String get connected => 'Đã kết nối';

  @override
  String get connecting => 'Đang kết nối…';

  @override
  String get offline => 'Mất kết nối · thử làm mới';

  @override
  String get selectSpeaker => 'Chọn người nói để thu giọng';

  @override
  String get startEnrollment => 'Bắt đầu thu giọng qua thiết bị';

  @override
  String get stopEnrollment => 'Dừng thu giọng qua thiết bị';

  @override
  String get playbackError => 'Không phát được âm thanh. Hãy thử lại.';

  @override
  String get stopAudio => 'Dừng phát';

  @override
  String get speakerRole => 'Vai trò';

  @override
  String get clearSearch => 'Xóa tìm kiếm';

  @override
  String get deleteSession => 'Xóa cuộc hội thoại';

  @override
  String deleteSelected(int count) {
    return 'Xóa đã chọn ($count)';
  }

  @override
  String get deleteAllSessions => 'Xóa tất cả';

  @override
  String get selectAll => 'Chọn tất cả';

  @override
  String get clearSelection => 'Bỏ chọn';

  @override
  String get confirmDeleteTitle => 'Xác nhận xóa cuộc hội thoại';

  @override
  String confirmDeleteSingle(String title) {
    return 'Xóa cuộc hội thoại \"$title\" và toàn bộ lượt nói liên quan? Thao tác này không thể hoàn tác.';
  }

  @override
  String confirmDeleteMultiple(int count) {
    return 'Xóa $count cuộc hội thoại đã chọn và toàn bộ lượt nói liên quan? Thao tác này không thể hoàn tác.';
  }

  @override
  String get deleteAction => 'Xóa';

  @override
  String deletedSessions(int count) {
    return 'Đã xóa $count cuộc hội thoại';
  }

  @override
  String get meetingMinutes => 'Tóm tắt & biên bản';

  @override
  String get generateMinutes => 'Tạo tóm tắt & biên bản';

  @override
  String get regenerateMinutes => 'Tạo lại biên bản';

  @override
  String get summarySection => 'Tóm tắt';

  @override
  String get minutesSection => 'Biên bản cuộc họp';

  @override
  String get copyMinutes => 'Sao chép biên bản';

  @override
  String get copied => 'Đã sao chép biên bản';

  @override
  String get minutesUpdated => 'Đã tạo và lưu biên bản cuộc họp';

  @override
  String get noMinutesYet =>
      'Chưa có biên bản cho cuộc họp này. Bấm nút bên dưới để tự động tổng hợp từ các lượt nói.';

  @override
  String get hasMinutes => 'Đã có biên bản';

  @override
  String turnCount(int count) {
    return '$count lượt nói';
  }

  @override
  String get deleteMinutes => 'Xóa biên bản';

  @override
  String get confirmDeleteMinutesTitle => 'Xóa biên bản cuộc họp?';

  @override
  String confirmDeleteMinutesBody(String title) {
    return 'Xóa tóm tắt và biên bản đã lưu của \"$title\"? Các lượt nói của cuộc hội thoại vẫn được giữ nguyên.';
  }

  @override
  String get minutesDeleted => 'Đã xóa tóm tắt và biên bản';

  @override
  String get addGlossaryTerm => 'Thêm từ ngữ';

  @override
  String get colAbbreviation => 'Từ viết tắt';

  @override
  String get colEnglish => 'Tiếng Anh';

  @override
  String get colVietnamese => 'Tiếng Việt';

  @override
  String get abbreviationHint => 'VD: FFT, SNR, OFDM (không bắt buộc)';

  @override
  String get invalidTermText =>
      'Nhập thuật ngữ tiếng Anh và tiếng Việt từ 1 đến 120 ký tự';

  @override
  String get invalidAbbreviation => 'Từ viết tắt tối đa 32 ký tự';

  @override
  String get glossaryTermAdded => 'Đã thêm từ ngữ mới vào bảng tra cứu';

  @override
  String get duplicateGlossaryTerm =>
      'Thuật ngữ tiếng Anh và tiếng Việt này đã tồn tại';

  @override
  String get originalAudio => 'Âm thanh gốc';

  @override
  String get showTranslation => 'Xem bản dịch';

  @override
  String get hideTranslation => 'Ẩn bản dịch';

  @override
  String get meLabel => 'Tôi';

  @override
  String get othersSideLabel => 'Thầy giáo & người tham gia khác';

  @override
  String get meSideLabel => 'Phía tôi';

  @override
  String get deviceConnected => 'Thiết bị đã kết nối';

  @override
  String get deviceDisconnected => 'Thiết bị ngắt kết nối';

  @override
  String get recordInApp => 'Thu âm trên ứng dụng';

  @override
  String stopAndSend(String duration) {
    return 'Dừng & gửi ($duration)';
  }

  @override
  String get cancelRecording => 'Hủy thu';

  @override
  String get recordingInProgress => 'Đang thu âm trực tiếp trên ứng dụng…';

  @override
  String get sendingAudio => 'Đang xử lý bản thu…';

  @override
  String get recordingFallbackNotice =>
      'Ngắt kết nối — thu âm trực tiếp trên ứng dụng.';

  @override
  String get micPermissionError =>
      'Không thể truy cập micro. Hãy cấp quyền micro cho trình duyệt rồi thử lại.';

  @override
  String get recordingUnsupported =>
      'Trình duyệt hoặc thiết bị hiện chưa hỗ trợ thu âm trực tiếp.';

  @override
  String get recordingTooShort =>
      'Bản thu quá ngắn. Hãy nói dài hơn rồi thử lại.';

  @override
  String get sampleAudioLabel => 'Mẫu demo';

  @override
  String get recordedOnApp => 'Thu trên ứng dụng';

  @override
  String get speakerRoleHint => 'VD: Giảng viên, Phản biện, Thư ký, Kỹ sư RF…';

  @override
  String get invalidRole => 'Nhập vai trò từ 1 đến 60 ký tự.';

  @override
  String get roleSuggestionReviewer => 'Phản biện';

  @override
  String get roleSuggestionSecretary => 'Thư ký';

  @override
  String get waveformTitle => 'Biểu đồ dạng sóng';

  @override
  String waveformMeasured(int sampleRate) {
    return 'PCM16 · $sampleRate Hz';
  }

  @override
  String get waveformDemoPreview => 'Mô phỏng mẫu demo';

  @override
  String waveformPeakRms(String peak, String rms) {
    return 'Đỉnh $peak dBFS · RMS $rms dBFS';
  }

  @override
  String get recordLangVi => 'VI → EN';

  @override
  String get recordLangEn => 'EN → VI';

  @override
  String listeningLive(String text) {
    return 'Đang nghe: $text';
  }

  @override
  String get noSpeechDetected =>
      'Không nghe thấy lời nói rõ ràng trong bản thu.';

  @override
  String get speechRecognitionUnavailable =>
      'Trình duyệt chưa hỗ trợ nhận diện giọng nói trực tiếp cho bản thu này.';

  @override
  String get translationUnavailable =>
      'Đã giữ nguyên văn bản nghe được nhưng dịch vụ dịch hiện chưa phản hồi.';

  @override
  String get replyTurn => 'Trả lời';

  @override
  String replyingTo(int idx, String speaker) {
    return 'Trả lời #$idx · $speaker';
  }

  @override
  String get replyHint => 'Nhập câu trả lời…';

  @override
  String get sendReply => 'Gửi trả lời';

  @override
  String get deleteTurn => 'Xóa';

  @override
  String get confirmDeleteTurnTitle => 'Xóa lượt nói này?';

  @override
  String confirmDeleteTurnBody(int idx) {
    return 'Xóa lượt #$idx khỏi cuộc hội thoại? Thao tác này không thể hoàn tác.';
  }

  @override
  String deletedTurn(int idx) {
    return 'Đã xóa lượt #$idx';
  }

  @override
  String waveformSeekLabel(String current, String total) {
    return 'Thanh tua âm thanh: $current trên $total';
  }

  @override
  String get createAccount => 'Tạo tài khoản mới';

  @override
  String get haveAccountSignIn => 'Đã có tài khoản? Đăng nhập';

  @override
  String get signUpConfirmEmail =>
      'Đã tạo tài khoản. Kiểm tra email để xác nhận rồi đăng nhập lại.';

  @override
  String get editGlossaryTerm => 'Chỉnh sửa thuật ngữ';

  @override
  String get deleteGlossaryTerm => 'Xóa thuật ngữ';

  @override
  String get glossaryActions => 'Thao tác';

  @override
  String get editAction => 'Sửa';

  @override
  String get glossaryTermUpdated => 'Đã cập nhật thuật ngữ';

  @override
  String get glossaryTermDeleted => 'Đã xóa thuật ngữ';

  @override
  String get confirmDeleteGlossaryTitle => 'Xóa thuật ngữ này?';

  @override
  String confirmDeleteGlossaryBody(String en, String vi) {
    return 'Xóa thuật ngữ \"$en\" ($vi) khỏi danh sách?';
  }

  @override
  String get home => 'Trang chủ';

  @override
  String get conversationsTab => 'Hội thoại';

  @override
  String get devicesSpeakersTab => 'Thiết bị & Người nói';

  @override
  String get devicesSpeakersNav => 'Thiết bị';

  @override
  String conversationsCount(int count) {
    return '$count hội thoại';
  }

  @override
  String subSessionsCount(int count) {
    return '$count phiên nhỏ';
  }

  @override
  String get addSubSession => 'Thêm phiên nhỏ';

  @override
  String get subSessionTitleLabel => 'Tên phiên nhỏ';

  @override
  String get defaultSubSessionName => 'Phiên chính';

  @override
  String get backToConversations => 'Danh sách hội thoại';

  @override
  String get homeSubtitle =>
      'Chọn cuộc hội thoại để theo dõi bản dịch, xem tóm tắt và tạo biên bản.';

  @override
  String get noConversationSelected =>
      'Chọn một cuộc hội thoại để bắt đầu theo dõi bản dịch và tạo biên bản.';

  @override
  String get summaryTabTitle => 'Tóm tắt';

  @override
  String get minutesTabTitle => 'Biên bản';

  @override
  String get generateSummary => 'Tạo tóm tắt';

  @override
  String get regenerateSummary => 'Tạo lại tóm tắt';

  @override
  String get copySummary => 'Sao chép tóm tắt';

  @override
  String get copiedSummary => 'Đã sao chép tóm tắt';

  @override
  String get summaryUpdated => 'Đã tạo và lưu tóm tắt cuộc họp';

  @override
  String get noSummaryYet =>
      'Chưa có tóm tắt cho cuộc họp này. Bấm nút bên dưới để tự động tóm tắt từ các lượt nói.';

  @override
  String get deleteSummary => 'Xóa tóm tắt';

  @override
  String get deleteSpeaker => 'Xóa người tham gia';

  @override
  String get confirmDeleteSpeakerTitle => 'Xóa người tham gia?';

  @override
  String confirmDeleteSpeakerBody(String name) {
    return 'Xóa \"$name\" khỏi danh sách người tham gia? Thao tác này không thể hoàn tác.';
  }

  @override
  String speakerDeleted(String name) {
    return 'Đã xóa người tham gia $name';
  }

  @override
  String get selectSessionForSpeakerTitle => 'Chọn phiên tham gia';

  @override
  String get selectSessionLabel => 'Phiên hội thoại';

  @override
  String speakerAttachedToSession(String name, String session) {
    return 'Đã thêm $name vào hội thoại \"$session\"';
  }

  @override
  String speakerAdded(String name) {
    return 'Đã thêm người tham gia $name';
  }

  @override
  String get noSessionToAttach =>
      'Cần có ít nhất một cuộc hội thoại trước khi thêm người tham gia.';

  @override
  String supabaseProjectLabel(String host) {
    return 'Dự án Supabase: $host';
  }

  @override
  String get voiceActivityTitle => 'Nhận diện giọng nói';

  @override
  String get vadSpeechLabel => 'Giọng nói';

  @override
  String get vadNoiseLabel => 'Tạp âm';

  @override
  String vadSummaryLabel(int speech, int noise) {
    return 'Nhận diện giọng nói: Giọng nói $speech%, Tạp âm $noise%';
  }

  @override
  String get deleteTurnAction => 'Xóa';

  @override
  String get orContinueWith => 'Hoặc tiếp tục với';

  @override
  String get continueWithGoogle => 'Tiếp tục với Google';

  @override
  String get continueWithGithub => 'Tiếp tục với GitHub';

  @override
  String oauthProviderDisabled(String provider) {
    return 'Đăng nhập bằng $provider chưa được bật trên máy chủ xác thực.';
  }

  @override
  String get setupDeviceWifi => 'Cấu hình Wi-Fi thiết bị';

  @override
  String get setupDeviceWifiTitle => 'Cấu hình Wi-Fi cho VTrans Go 3';

  @override
  String get setupDeviceWifiSteps =>
      '1. Giữ nút Wi-Fi trên thiết bị 2,5 giây (đèn RGB nhấp nháy tím).\n2. Kết nối điện thoại/máy tính vào Wi-Fi \"VTrans-Go3-Setup\" (không mật khẩu). Trang cài đặt sẽ tự mở, hoặc cấu hình ngay tại đây.';

  @override
  String get setupDeviceWifiHttpsNote =>
      'Nếu dùng bản Web HTTPS, trình duyệt có thể chặn gọi thẳng http://192.168.4.1 — hãy mở trực tiếp địa chỉ đó hoặc dùng cửa sổ Captive Portal tự bật khi nối Wi-Fi thiết bị.';

  @override
  String get scanDeviceWifi => 'Quét Wi-Fi từ thiết bị';

  @override
  String get scanningWifi => 'Đang quét mạng 2.4 GHz…';

  @override
  String get noWifiFound =>
      'Chưa thấy mạng 2.4 GHz nào. Bạn có thể tự nhập SSID bên dưới.';

  @override
  String get wifiSsidLabel => 'Tên Wi-Fi (SSID, 2.4 GHz)';

  @override
  String get wifiPasswordLabel => 'Mật khẩu Wi-Fi';

  @override
  String get wifiPasswordHint => 'Để trống nếu mạng mở';

  @override
  String get wifiSsidRequired => 'Nhập tên Wi-Fi (SSID) trước khi kết nối.';

  @override
  String get wifiAdvancedOptions => 'Tùy chọn nâng cao (Server & Token)';

  @override
  String get deviceTokenOptional => 'Device Token (để trống để giữ token cũ)';

  @override
  String get connectDeviceWifi => 'Kết nối thiết bị';

  @override
  String get connectingDeviceWifi => 'Đang gửi cấu hình tới thiết bị…';

  @override
  String deviceWifiConnected(String ssid, String ip) {
    return 'Đã kết nối \"$ssid\" (IP: $ip). Mạng VTrans-Go3-Setup sẽ tự tắt.';
  }

  @override
  String get deviceWifiUnreachable =>
      'Chưa liên lạc được với thiết bị tại http://192.168.4.1. Hãy đảm bảo bạn đã nối Wi-Fi VTrans-Go3-Setup.';

  @override
  String get deviceWifiConnectFailed =>
      'Thiết bị không kết nối được Wi-Fi. Kiểm tra mật khẩu hoặc chọn mạng 2.4 GHz.';

  @override
  String get thisIsMe => 'Đây là tôi';

  @override
  String get identityHint =>
      'Chọn “Đây là tôi” để hiện lượt nói của bạn bên phải. Lựa chọn được lưu riêng cho tài khoản đang đăng nhập trên thiết bị này.';

  @override
  String get readSampleHint =>
      'Đọc đoạn sau bằng giọng tự nhiên. Nói ít nhất 3 giây. Bản thu tự lưu sau 15 giây.';

  @override
  String get startSample => 'Bắt đầu thu';

  @override
  String get samplePassageVi =>
      'Sáng nay, tôi đi bộ qua công viên và nghe tiếng chim hót. Trời mát, nắng nhẹ, nên tôi dừng lại một lúc để ngắm những hàng cây.';

  @override
  String get samplePassageEn =>
      'This morning, I walked through the park and heard the birds singing. The air was cool, so I stopped to enjoy the sunshine.';

  @override
  String get recordVoiceSample => 'Thu mẫu giọng';

  @override
  String get stopVoiceSample => 'Dừng & lưu mẫu';

  @override
  String voiceSampleSaved(String name, String seconds) {
    return 'Đã lưu mẫu giọng cho $name (${seconds}s).';
  }

  @override
  String get translateButton => 'Dịch';

  @override
  String get exportResultsTitle => 'Xuất kết quả';

  @override
  String get exportTranslationPdf => 'Bản dịch (PDF)';

  @override
  String get exportTranslationWord => 'Bản dịch (Word)';

  @override
  String get exportMinutesFile => 'Biên bản tóm tắt';

  @override
  String get selectMyVoiceLabel => 'Chọn giọng của tôi';

  @override
  String get otherParticipantsLabel => 'Những người còn lại';

  @override
  String exportedFileNotice(String filename) {
    return 'Đã xuất $filename';
  }

  @override
  String get exportFailed => 'Không thể xuất tệp. Hãy thử lại.';

  @override
  String get serverUnavailableAudio =>
      'Không kết nối được máy chủ dịch. Kiểm tra FastAPI đang chạy hoặc URL máy chủ trong Cài đặt.';

  @override
  String get audioFileSummaryTitle => 'Tóm tắt cuộc họp';
}
