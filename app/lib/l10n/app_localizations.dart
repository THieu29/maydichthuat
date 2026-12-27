import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_vi.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('vi'),
  ];

  /// No description provided for @audioFileNav.
  ///
  /// In vi, this message translates to:
  /// **'Dịch tệp'**
  String get audioFileNav;

  /// No description provided for @audioFileTitle.
  ///
  /// In vi, this message translates to:
  /// **'Dịch tệp âm thanh'**
  String get audioFileTitle;

  /// No description provided for @chooseWavFile.
  ///
  /// In vi, this message translates to:
  /// **'Chọn tệp WAV'**
  String get chooseWavFile;

  /// No description provided for @wavLimits.
  ///
  /// In vi, this message translates to:
  /// **'WAV · Tối đa 60 giây và 2,5 MiB'**
  String get wavLimits;

  /// No description provided for @translateAudioFile.
  ///
  /// In vi, this message translates to:
  /// **'Dịch âm thanh'**
  String get translateAudioFile;

  /// No description provided for @translatingFile.
  ///
  /// In vi, this message translates to:
  /// **'Đang nhận dạng và dịch…'**
  String get translatingFile;

  /// No description provided for @fileNeedsApi.
  ///
  /// In vi, this message translates to:
  /// **'Đăng nhập và kết nối FastAPI trong Cài đặt để dịch tệp.'**
  String get fileNeedsApi;

  /// No description provided for @fileNeedsSession.
  ///
  /// In vi, this message translates to:
  /// **'Mở hoặc tạo hội thoại ở Trang chủ để lưu bản dịch.'**
  String get fileNeedsSession;

  /// No description provided for @fileDestination.
  ///
  /// In vi, this message translates to:
  /// **'Kết quả sẽ được lưu vào hội thoại'**
  String get fileDestination;

  /// No description provided for @fileTooLong.
  ///
  /// In vi, this message translates to:
  /// **'Chọn đoạn âm thanh dài tối đa 60 giây.'**
  String get fileTooLong;

  /// No description provided for @changeFile.
  ///
  /// In vi, this message translates to:
  /// **'Đổi tệp'**
  String get changeFile;

  /// No description provided for @mediaLimits.
  ///
  /// In vi, this message translates to:
  /// **'WAV, MP3, M4A · Tối đa 30 phút và 64 MiB. Tự động phân nhóm người nói.'**
  String get mediaLimits;

  /// No description provided for @pickMedia.
  ///
  /// In vi, this message translates to:
  /// **'Chọn tệp âm thanh'**
  String get pickMedia;

  /// No description provided for @localOnly.
  ///
  /// In vi, this message translates to:
  /// **'Dùng FastAPI trên 127.0.0.1 để dịch tệp dài, MP3, M4A, tách người nói và tạo giọng đọc.'**
  String get localOnly;

  /// No description provided for @mediaInvalid.
  ///
  /// In vi, this message translates to:
  /// **'Không đọc được âm thanh. Chọn WAV, MP3 hoặc M4A hợp lệ.'**
  String get mediaInvalid;

  /// No description provided for @unidentified.
  ///
  /// In vi, this message translates to:
  /// **'Chưa xác định'**
  String get unidentified;

  /// No description provided for @localVoice.
  ///
  /// In vi, this message translates to:
  /// **'Giọng đọc AI cục bộ'**
  String get localVoice;

  /// No description provided for @pickVoice.
  ///
  /// In vi, this message translates to:
  /// **'Chọn mẫu giọng WAV'**
  String get pickVoice;

  /// No description provided for @voiceHint.
  ///
  /// In vi, this message translates to:
  /// **'Mẫu WAV PCM 16-bit, 3–8 giây, một người nói. Mẫu chỉ được xử lý trên máy này.'**
  String get voiceHint;

  /// No description provided for @voiceConsent.
  ///
  /// In vi, this message translates to:
  /// **'Tôi có quyền dùng mẫu này để tạo giọng đọc AI.'**
  String get voiceConsent;

  /// No description provided for @listenTranslation.
  ///
  /// In vi, this message translates to:
  /// **'Nghe bản dịch'**
  String get listenTranslation;

  /// No description provided for @voiceFailed.
  ///
  /// In vi, this message translates to:
  /// **'Không tạo được giọng đọc. Kiểm tra mẫu và VieNeu trên máy này.'**
  String get voiceFailed;

  /// No description provided for @voiceBusy.
  ///
  /// In vi, this message translates to:
  /// **'Đang tạo giọng…'**
  String get voiceBusy;

  /// No description provided for @removeSample.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ mẫu'**
  String get removeSample;

  /// No description provided for @appTitle.
  ///
  /// In vi, this message translates to:
  /// **'Vi - En Translate'**
  String get appTitle;

  /// No description provided for @live.
  ///
  /// In vi, this message translates to:
  /// **'Biên bản'**
  String get live;

  /// No description provided for @sessions.
  ///
  /// In vi, this message translates to:
  /// **'Hội thoại & thiết bị'**
  String get sessions;

  /// No description provided for @search.
  ///
  /// In vi, this message translates to:
  /// **'Tra cứu'**
  String get search;

  /// No description provided for @settings.
  ///
  /// In vi, this message translates to:
  /// **'Cài đặt'**
  String get settings;

  /// No description provided for @demoBanner.
  ///
  /// In vi, this message translates to:
  /// **'Demo · Dữ liệu mẫu ngoại tuyến, không phải thiết bị đang hoạt động.'**
  String get demoBanner;

  /// No description provided for @liveBanner.
  ///
  /// In vi, this message translates to:
  /// **'Đã kết nối · Dữ liệu của bạn'**
  String get liveBanner;

  /// No description provided for @workspace.
  ///
  /// In vi, this message translates to:
  /// **'Không gian phiên dịch'**
  String get workspace;

  /// No description provided for @sessionTitle.
  ///
  /// In vi, this message translates to:
  /// **'Tiến độ đồ án · Tầng thu RF'**
  String get sessionTitle;

  /// No description provided for @noSession.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có hội thoại'**
  String get noSession;

  /// No description provided for @chooseSession.
  ///
  /// In vi, this message translates to:
  /// **'Chọn hội thoại'**
  String get chooseSession;

  /// No description provided for @refresh.
  ///
  /// In vi, this message translates to:
  /// **'Làm mới'**
  String get refresh;

  /// No description provided for @loading.
  ///
  /// In vi, this message translates to:
  /// **'Đang tải dữ liệu…'**
  String get loading;

  /// No description provided for @retry.
  ///
  /// In vi, this message translates to:
  /// **'Thử lại'**
  String get retry;

  /// No description provided for @loadError.
  ///
  /// In vi, this message translates to:
  /// **'Không tải được dữ liệu. Kiểm tra kết nối rồi thử lại.'**
  String get loadError;

  /// No description provided for @emptyTurns.
  ///
  /// In vi, this message translates to:
  /// **'Hội thoại chưa có lượt nói'**
  String get emptyTurns;

  /// No description provided for @emptyTurnsBody.
  ///
  /// In vi, this message translates to:
  /// **'Chọn một hội thoại khác, thu âm trên ứng dụng hoặc thêm lượt mẫu để xem biên bản song ngữ.'**
  String get emptyTurnsBody;

  /// No description provided for @addDemoTurn.
  ///
  /// In vi, this message translates to:
  /// **'Thêm lượt mẫu'**
  String get addDemoTurn;

  /// No description provided for @newTurns.
  ///
  /// In vi, this message translates to:
  /// **'Có lượt mới · Chuyển đến cuối'**
  String get newTurns;

  /// No description provided for @older.
  ///
  /// In vi, this message translates to:
  /// **'Tải lượt cũ hơn'**
  String get older;

  /// No description provided for @original.
  ///
  /// In vi, this message translates to:
  /// **'Nguyên bản'**
  String get original;

  /// No description provided for @translation.
  ///
  /// In vi, this message translates to:
  /// **'Bản dịch'**
  String get translation;

  /// No description provided for @teacher.
  ///
  /// In vi, this message translates to:
  /// **'Giảng viên'**
  String get teacher;

  /// No description provided for @student.
  ///
  /// In vi, this message translates to:
  /// **'Sinh viên'**
  String get student;

  /// No description provided for @other.
  ///
  /// In vi, this message translates to:
  /// **'Người nói'**
  String get other;

  /// No description provided for @processing.
  ///
  /// In vi, this message translates to:
  /// **'Đang xử lý'**
  String get processing;

  /// No description provided for @ok.
  ///
  /// In vi, this message translates to:
  /// **'Hoàn tất'**
  String get ok;

  /// No description provided for @noSpeech.
  ///
  /// In vi, this message translates to:
  /// **'Không có lời nói'**
  String get noSpeech;

  /// No description provided for @error.
  ///
  /// In vi, this message translates to:
  /// **'Lỗi xử lý'**
  String get error;

  /// No description provided for @waiting.
  ///
  /// In vi, this message translates to:
  /// **'Đang chờ bản dịch…'**
  String get waiting;

  /// No description provided for @inspect.
  ///
  /// In vi, this message translates to:
  /// **'Chi tiết lượt nói'**
  String get inspect;

  /// No description provided for @inspectHint.
  ///
  /// In vi, this message translates to:
  /// **'Chọn một lượt để xem thuật ngữ và thời gian xử lý.'**
  String get inspectHint;

  /// No description provided for @close.
  ///
  /// In vi, this message translates to:
  /// **'Đóng'**
  String get close;

  /// No description provided for @glossary.
  ///
  /// In vi, this message translates to:
  /// **'Thuật ngữ'**
  String get glossary;

  /// No description provided for @latency.
  ///
  /// In vi, this message translates to:
  /// **'Thời gian xử lý'**
  String get latency;

  /// No description provided for @notMeasured.
  ///
  /// In vi, this message translates to:
  /// **'Không có số đo trong dữ liệu mẫu'**
  String get notMeasured;

  /// No description provided for @speakerMatch.
  ///
  /// In vi, this message translates to:
  /// **'Độ tương đồng người nói'**
  String get speakerMatch;

  /// No description provided for @identification.
  ///
  /// In vi, this message translates to:
  /// **'Nhận diện ngôn ngữ'**
  String get identification;

  /// No description provided for @audio.
  ///
  /// In vi, this message translates to:
  /// **'Nghe âm thanh'**
  String get audio;

  /// No description provided for @audioUnavailable.
  ///
  /// In vi, this message translates to:
  /// **'Âm thanh gốc chỉ phát được khi có bản thu trên ứng dụng hoặc kết nối hội thoại thật.'**
  String get audioUnavailable;

  /// No description provided for @upload.
  ///
  /// In vi, this message translates to:
  /// **'Tải WAV'**
  String get upload;

  /// No description provided for @liveOnly.
  ///
  /// In vi, this message translates to:
  /// **'Tính năng này cần kết nối hội thoại thật.'**
  String get liveOnly;

  /// No description provided for @sessionList.
  ///
  /// In vi, this message translates to:
  /// **'Các hội thoại'**
  String get sessionList;

  /// No description provided for @devices.
  ///
  /// In vi, this message translates to:
  /// **'Thiết bị'**
  String get devices;

  /// No description provided for @speakers.
  ///
  /// In vi, this message translates to:
  /// **'Người tham gia'**
  String get speakers;

  /// No description provided for @newSession.
  ///
  /// In vi, this message translates to:
  /// **'Tạo hội thoại'**
  String get newSession;

  /// No description provided for @editSession.
  ///
  /// In vi, this message translates to:
  /// **'Sửa hội thoại'**
  String get editSession;

  /// No description provided for @titleLabel.
  ///
  /// In vi, this message translates to:
  /// **'Tên hội thoại'**
  String get titleLabel;

  /// No description provided for @translationMode.
  ///
  /// In vi, this message translates to:
  /// **'Ngữ cảnh dịch'**
  String get translationMode;

  /// No description provided for @independent.
  ///
  /// In vi, this message translates to:
  /// **'Độc lập'**
  String get independent;

  /// No description provided for @glossaryMode.
  ///
  /// In vi, this message translates to:
  /// **'Kèm thuật ngữ'**
  String get glossaryMode;

  /// No description provided for @glossaryHistory.
  ///
  /// In vi, this message translates to:
  /// **'Thuật ngữ & lịch sử'**
  String get glossaryHistory;

  /// No description provided for @historyTurns.
  ///
  /// In vi, this message translates to:
  /// **'Số lượt lịch sử'**
  String get historyTurns;

  /// No description provided for @languageLock.
  ///
  /// In vi, this message translates to:
  /// **'Khóa ngôn ngữ'**
  String get languageLock;

  /// No description provided for @automatic.
  ///
  /// In vi, this message translates to:
  /// **'Tự động'**
  String get automatic;

  /// No description provided for @save.
  ///
  /// In vi, this message translates to:
  /// **'Lưu'**
  String get save;

  /// No description provided for @cancel.
  ///
  /// In vi, this message translates to:
  /// **'Hủy'**
  String get cancel;

  /// No description provided for @saved.
  ///
  /// In vi, this message translates to:
  /// **'Đã lưu'**
  String get saved;

  /// No description provided for @invalidTitle.
  ///
  /// In vi, this message translates to:
  /// **'Nhập tên từ 1 đến 200 ký tự.'**
  String get invalidTitle;

  /// No description provided for @invalidHistory.
  ///
  /// In vi, this message translates to:
  /// **'Nhập số nguyên lớn hơn hoặc bằng 0.'**
  String get invalidHistory;

  /// No description provided for @bind.
  ///
  /// In vi, this message translates to:
  /// **'Gắn vào hội thoại đang chọn'**
  String get bind;

  /// No description provided for @unbind.
  ///
  /// In vi, this message translates to:
  /// **'Ngắt liên kết hội thoại'**
  String get unbind;

  /// No description provided for @unbound.
  ///
  /// In vi, this message translates to:
  /// **'Chưa gắn hội thoại'**
  String get unbound;

  /// No description provided for @lastSeen.
  ///
  /// In vi, this message translates to:
  /// **'Hoạt động gần nhất'**
  String get lastSeen;

  /// No description provided for @sampleDevice.
  ///
  /// In vi, this message translates to:
  /// **'Thiết bị mẫu · không có telemetry trực tiếp'**
  String get sampleDevice;

  /// No description provided for @enroll.
  ///
  /// In vi, this message translates to:
  /// **'Thu giọng người nói'**
  String get enroll;

  /// No description provided for @searchHint.
  ///
  /// In vi, this message translates to:
  /// **'Tìm nội dung, thuật ngữ…'**
  String get searchHint;

  /// No description provided for @searchTurns.
  ///
  /// In vi, this message translates to:
  /// **'Trong biên bản'**
  String get searchTurns;

  /// No description provided for @noResults.
  ///
  /// In vi, this message translates to:
  /// **'Không có kết quả phù hợp'**
  String get noResults;

  /// No description provided for @appearance.
  ///
  /// In vi, this message translates to:
  /// **'Giao diện'**
  String get appearance;

  /// No description provided for @systemTheme.
  ///
  /// In vi, this message translates to:
  /// **'Theo hệ thống'**
  String get systemTheme;

  /// No description provided for @lightTheme.
  ///
  /// In vi, this message translates to:
  /// **'Sáng'**
  String get lightTheme;

  /// No description provided for @darkTheme.
  ///
  /// In vi, this message translates to:
  /// **'Tối'**
  String get darkTheme;

  /// No description provided for @language.
  ///
  /// In vi, this message translates to:
  /// **'Ngôn ngữ'**
  String get language;

  /// No description provided for @connection.
  ///
  /// In vi, this message translates to:
  /// **'Kết nối'**
  String get connection;

  /// No description provided for @demoMode.
  ///
  /// In vi, this message translates to:
  /// **'Chế độ Demo ngoại tuyến'**
  String get demoMode;

  /// No description provided for @demoNote.
  ///
  /// In vi, this message translates to:
  /// **'Bản Demo hoạt động không cần tài khoản. Thay đổi hội thoại mẫu chỉ được giữ trong lần chạy này.'**
  String get demoNote;

  /// No description provided for @supabaseUrl.
  ///
  /// In vi, this message translates to:
  /// **'URL Supabase'**
  String get supabaseUrl;

  /// No description provided for @publicKey.
  ///
  /// In vi, this message translates to:
  /// **'Khóa publishable / anon'**
  String get publicKey;

  /// No description provided for @apiUrl.
  ///
  /// In vi, this message translates to:
  /// **'URL máy chủ VTrans'**
  String get apiUrl;

  /// No description provided for @invalidUrl.
  ///
  /// In vi, this message translates to:
  /// **'Dùng HTTPS hoặc HTTP với localhost / 127.0.0.1, không kèm tài khoản hay tham số.'**
  String get invalidUrl;

  /// No description provided for @invalidKey.
  ///
  /// In vi, this message translates to:
  /// **'Chỉ dùng khóa publishable hoặc anon của dự án.'**
  String get invalidKey;

  /// No description provided for @configRequired.
  ///
  /// In vi, this message translates to:
  /// **'Điền hai URL hợp lệ và khóa công khai trước khi kết nối.'**
  String get configRequired;

  /// No description provided for @saveError.
  ///
  /// In vi, this message translates to:
  /// **'Không lưu được cài đặt. Hãy thử lại.'**
  String get saveError;

  /// No description provided for @configRecovered.
  ///
  /// In vi, this message translates to:
  /// **'Cài đặt lưu trước đó không hợp lệ. Đã trở về Demo an toàn.'**
  String get configRecovered;

  /// No description provided for @signIn.
  ///
  /// In vi, this message translates to:
  /// **'Đăng nhập'**
  String get signIn;

  /// No description provided for @email.
  ///
  /// In vi, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @password.
  ///
  /// In vi, this message translates to:
  /// **'Mật khẩu'**
  String get password;

  /// No description provided for @continueDemo.
  ///
  /// In vi, this message translates to:
  /// **'Tiếp tục Demo'**
  String get continueDemo;

  /// No description provided for @signInNote.
  ///
  /// In vi, this message translates to:
  /// **'Đăng nhập vào không gian làm việc của bạn.'**
  String get signInNote;

  /// No description provided for @slice2Notice.
  ///
  /// In vi, this message translates to:
  /// **'Kết nối tài khoản thật sẽ được bật ở Slice 2. Bạn có thể khám phá bản Demo ngay.'**
  String get slice2Notice;

  /// No description provided for @signOut.
  ///
  /// In vi, this message translates to:
  /// **'Đăng xuất'**
  String get signOut;

  /// No description provided for @invalidEmail.
  ///
  /// In vi, this message translates to:
  /// **'Nhập địa chỉ email hợp lệ.'**
  String get invalidEmail;

  /// No description provided for @passwordRequired.
  ///
  /// In vi, this message translates to:
  /// **'Nhập mật khẩu.'**
  String get passwordRequired;

  /// No description provided for @authError.
  ///
  /// In vi, this message translates to:
  /// **'Đăng nhập thất bại. Kiểm tra thông tin và kết nối.'**
  String get authError;

  /// No description provided for @sessionExpired.
  ///
  /// In vi, this message translates to:
  /// **'Đăng nhập đã hết hạn. Hãy đăng nhập lại.'**
  String get sessionExpired;

  /// No description provided for @audioTooLarge.
  ///
  /// In vi, this message translates to:
  /// **'WAV phải nhỏ hơn hoặc bằng 2,5 MiB.'**
  String get audioTooLarge;

  /// No description provided for @invalidAudio.
  ///
  /// In vi, this message translates to:
  /// **'Chọn tệp WAV hợp lệ.'**
  String get invalidAudio;

  /// No description provided for @rejectedAudio.
  ///
  /// In vi, this message translates to:
  /// **'Âm thanh bị từ chối. Kiểm tra nội dung WAV rồi thử lại.'**
  String get rejectedAudio;

  /// No description provided for @deviceConflict.
  ///
  /// In vi, this message translates to:
  /// **'Thiết bị chưa được gắn vào hội thoại.'**
  String get deviceConflict;

  /// No description provided for @notFound.
  ///
  /// In vi, this message translates to:
  /// **'Không tìm thấy tài nguyên hoặc bạn không có quyền truy cập.'**
  String get notFound;

  /// No description provided for @requestFailed.
  ///
  /// In vi, this message translates to:
  /// **'Yêu cầu thất bại. Hãy thử lại.'**
  String get requestFailed;

  /// No description provided for @health.
  ///
  /// In vi, this message translates to:
  /// **'Kiểm tra máy chủ'**
  String get health;

  /// No description provided for @healthy.
  ///
  /// In vi, this message translates to:
  /// **'Máy chủ phản hồi'**
  String get healthy;

  /// No description provided for @enrollment.
  ///
  /// In vi, this message translates to:
  /// **'Thu mẫu giọng'**
  String get enrollment;

  /// No description provided for @enrollFile.
  ///
  /// In vi, this message translates to:
  /// **'Tải WAV thu giọng'**
  String get enrollFile;

  /// No description provided for @speakerName.
  ///
  /// In vi, this message translates to:
  /// **'Tên người nói'**
  String get speakerName;

  /// No description provided for @addSpeaker.
  ///
  /// In vi, this message translates to:
  /// **'Thêm người nói'**
  String get addSpeaker;

  /// No description provided for @attach.
  ///
  /// In vi, this message translates to:
  /// **'Thêm vào hội thoại'**
  String get attach;

  /// No description provided for @attached.
  ///
  /// In vi, this message translates to:
  /// **'Đã tham gia hội thoại'**
  String get attached;

  /// No description provided for @invalidName.
  ///
  /// In vi, this message translates to:
  /// **'Nhập tên từ 1 đến 100 ký tự.'**
  String get invalidName;

  /// No description provided for @emptyDevices.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có thiết bị được cấp cho tài khoản.'**
  String get emptyDevices;

  /// No description provided for @emptySpeakers.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có người nói. Thêm người tham gia trước khi thu giọng.'**
  String get emptySpeakers;

  /// No description provided for @sampleMetrics.
  ///
  /// In vi, this message translates to:
  /// **'Các lượt mẫu chỉ minh họa nội dung; không có số đo hiệu năng.'**
  String get sampleMetrics;

  /// No description provided for @connected.
  ///
  /// In vi, this message translates to:
  /// **'Đã kết nối'**
  String get connected;

  /// No description provided for @connecting.
  ///
  /// In vi, this message translates to:
  /// **'Đang kết nối…'**
  String get connecting;

  /// No description provided for @offline.
  ///
  /// In vi, this message translates to:
  /// **'Mất kết nối · thử làm mới'**
  String get offline;

  /// No description provided for @selectSpeaker.
  ///
  /// In vi, this message translates to:
  /// **'Chọn người nói để thu giọng'**
  String get selectSpeaker;

  /// No description provided for @startEnrollment.
  ///
  /// In vi, this message translates to:
  /// **'Bắt đầu thu giọng qua thiết bị'**
  String get startEnrollment;

  /// No description provided for @stopEnrollment.
  ///
  /// In vi, this message translates to:
  /// **'Dừng thu giọng qua thiết bị'**
  String get stopEnrollment;

  /// No description provided for @playbackError.
  ///
  /// In vi, this message translates to:
  /// **'Không phát được âm thanh. Hãy thử lại.'**
  String get playbackError;

  /// No description provided for @stopAudio.
  ///
  /// In vi, this message translates to:
  /// **'Dừng phát'**
  String get stopAudio;

  /// No description provided for @speakerRole.
  ///
  /// In vi, this message translates to:
  /// **'Vai trò'**
  String get speakerRole;

  /// No description provided for @clearSearch.
  ///
  /// In vi, this message translates to:
  /// **'Xóa tìm kiếm'**
  String get clearSearch;

  /// No description provided for @deleteSession.
  ///
  /// In vi, this message translates to:
  /// **'Xóa cuộc hội thoại'**
  String get deleteSession;

  /// No description provided for @deleteSelected.
  ///
  /// In vi, this message translates to:
  /// **'Xóa đã chọn ({count})'**
  String deleteSelected(int count);

  /// No description provided for @deleteAllSessions.
  ///
  /// In vi, this message translates to:
  /// **'Xóa tất cả'**
  String get deleteAllSessions;

  /// No description provided for @selectAll.
  ///
  /// In vi, this message translates to:
  /// **'Chọn tất cả'**
  String get selectAll;

  /// No description provided for @clearSelection.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ chọn'**
  String get clearSelection;

  /// No description provided for @confirmDeleteTitle.
  ///
  /// In vi, this message translates to:
  /// **'Xác nhận xóa cuộc hội thoại'**
  String get confirmDeleteTitle;

  /// No description provided for @confirmDeleteSingle.
  ///
  /// In vi, this message translates to:
  /// **'Xóa cuộc hội thoại \"{title}\" và toàn bộ lượt nói liên quan? Thao tác này không thể hoàn tác.'**
  String confirmDeleteSingle(String title);

  /// No description provided for @confirmDeleteMultiple.
  ///
  /// In vi, this message translates to:
  /// **'Xóa {count} cuộc hội thoại đã chọn và toàn bộ lượt nói liên quan? Thao tác này không thể hoàn tác.'**
  String confirmDeleteMultiple(int count);

  /// No description provided for @deleteAction.
  ///
  /// In vi, this message translates to:
  /// **'Xóa'**
  String get deleteAction;

  /// No description provided for @deletedSessions.
  ///
  /// In vi, this message translates to:
  /// **'Đã xóa {count} cuộc hội thoại'**
  String deletedSessions(int count);

  /// No description provided for @meetingMinutes.
  ///
  /// In vi, this message translates to:
  /// **'Tóm tắt & biên bản'**
  String get meetingMinutes;

  /// No description provided for @generateMinutes.
  ///
  /// In vi, this message translates to:
  /// **'Tạo tóm tắt & biên bản'**
  String get generateMinutes;

  /// No description provided for @regenerateMinutes.
  ///
  /// In vi, this message translates to:
  /// **'Tạo lại biên bản'**
  String get regenerateMinutes;

  /// No description provided for @summarySection.
  ///
  /// In vi, this message translates to:
  /// **'Tóm tắt'**
  String get summarySection;

  /// No description provided for @minutesSection.
  ///
  /// In vi, this message translates to:
  /// **'Biên bản cuộc họp'**
  String get minutesSection;

  /// No description provided for @copyMinutes.
  ///
  /// In vi, this message translates to:
  /// **'Sao chép biên bản'**
  String get copyMinutes;

  /// No description provided for @copied.
  ///
  /// In vi, this message translates to:
  /// **'Đã sao chép biên bản'**
  String get copied;

  /// No description provided for @minutesUpdated.
  ///
  /// In vi, this message translates to:
  /// **'Đã tạo và lưu biên bản cuộc họp'**
  String get minutesUpdated;

  /// No description provided for @noMinutesYet.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có biên bản cho cuộc họp này. Bấm nút bên dưới để tự động tổng hợp từ các lượt nói.'**
  String get noMinutesYet;

  /// No description provided for @hasMinutes.
  ///
  /// In vi, this message translates to:
  /// **'Đã có biên bản'**
  String get hasMinutes;

  /// No description provided for @turnCount.
  ///
  /// In vi, this message translates to:
  /// **'{count} lượt nói'**
  String turnCount(int count);

  /// No description provided for @deleteMinutes.
  ///
  /// In vi, this message translates to:
  /// **'Xóa biên bản'**
  String get deleteMinutes;

  /// No description provided for @confirmDeleteMinutesTitle.
  ///
  /// In vi, this message translates to:
  /// **'Xóa biên bản cuộc họp?'**
  String get confirmDeleteMinutesTitle;

  /// No description provided for @confirmDeleteMinutesBody.
  ///
  /// In vi, this message translates to:
  /// **'Xóa tóm tắt và biên bản đã lưu của \"{title}\"? Các lượt nói của cuộc hội thoại vẫn được giữ nguyên.'**
  String confirmDeleteMinutesBody(String title);

  /// No description provided for @minutesDeleted.
  ///
  /// In vi, this message translates to:
  /// **'Đã xóa tóm tắt và biên bản'**
  String get minutesDeleted;

  /// No description provided for @addGlossaryTerm.
  ///
  /// In vi, this message translates to:
  /// **'Thêm từ ngữ'**
  String get addGlossaryTerm;

  /// No description provided for @colAbbreviation.
  ///
  /// In vi, this message translates to:
  /// **'Từ viết tắt'**
  String get colAbbreviation;

  /// No description provided for @colEnglish.
  ///
  /// In vi, this message translates to:
  /// **'Tiếng Anh'**
  String get colEnglish;

  /// No description provided for @colVietnamese.
  ///
  /// In vi, this message translates to:
  /// **'Tiếng Việt'**
  String get colVietnamese;

  /// No description provided for @abbreviationHint.
  ///
  /// In vi, this message translates to:
  /// **'VD: FFT, SNR, OFDM (không bắt buộc)'**
  String get abbreviationHint;

  /// No description provided for @invalidTermText.
  ///
  /// In vi, this message translates to:
  /// **'Nhập thuật ngữ tiếng Anh và tiếng Việt từ 1 đến 120 ký tự'**
  String get invalidTermText;

  /// No description provided for @invalidAbbreviation.
  ///
  /// In vi, this message translates to:
  /// **'Từ viết tắt tối đa 32 ký tự'**
  String get invalidAbbreviation;

  /// No description provided for @glossaryTermAdded.
  ///
  /// In vi, this message translates to:
  /// **'Đã thêm từ ngữ mới vào bảng tra cứu'**
  String get glossaryTermAdded;

  /// No description provided for @duplicateGlossaryTerm.
  ///
  /// In vi, this message translates to:
  /// **'Thuật ngữ tiếng Anh và tiếng Việt này đã tồn tại'**
  String get duplicateGlossaryTerm;

  /// No description provided for @originalAudio.
  ///
  /// In vi, this message translates to:
  /// **'Âm thanh gốc'**
  String get originalAudio;

  /// No description provided for @showTranslation.
  ///
  /// In vi, this message translates to:
  /// **'Xem bản dịch'**
  String get showTranslation;

  /// No description provided for @hideTranslation.
  ///
  /// In vi, this message translates to:
  /// **'Ẩn bản dịch'**
  String get hideTranslation;

  /// No description provided for @meLabel.
  ///
  /// In vi, this message translates to:
  /// **'Tôi'**
  String get meLabel;

  /// No description provided for @othersSideLabel.
  ///
  /// In vi, this message translates to:
  /// **'Thầy giáo & người tham gia khác'**
  String get othersSideLabel;

  /// No description provided for @meSideLabel.
  ///
  /// In vi, this message translates to:
  /// **'Phía tôi'**
  String get meSideLabel;

  /// No description provided for @deviceConnected.
  ///
  /// In vi, this message translates to:
  /// **'Thiết bị đã kết nối'**
  String get deviceConnected;

  /// No description provided for @deviceDisconnected.
  ///
  /// In vi, this message translates to:
  /// **'Thiết bị ngắt kết nối'**
  String get deviceDisconnected;

  /// No description provided for @recordInApp.
  ///
  /// In vi, this message translates to:
  /// **'Thu âm trên ứng dụng'**
  String get recordInApp;

  /// No description provided for @stopAndSend.
  ///
  /// In vi, this message translates to:
  /// **'Dừng & gửi ({duration})'**
  String stopAndSend(String duration);

  /// No description provided for @cancelRecording.
  ///
  /// In vi, this message translates to:
  /// **'Hủy thu'**
  String get cancelRecording;

  /// No description provided for @recordingInProgress.
  ///
  /// In vi, this message translates to:
  /// **'Đang thu âm trực tiếp trên ứng dụng…'**
  String get recordingInProgress;

  /// No description provided for @sendingAudio.
  ///
  /// In vi, this message translates to:
  /// **'Đang xử lý bản thu…'**
  String get sendingAudio;

  /// No description provided for @recordingFallbackNotice.
  ///
  /// In vi, this message translates to:
  /// **'Ngắt kết nối — thu âm trực tiếp trên ứng dụng.'**
  String get recordingFallbackNotice;

  /// No description provided for @micPermissionError.
  ///
  /// In vi, this message translates to:
  /// **'Không thể truy cập micro. Hãy cấp quyền micro cho trình duyệt rồi thử lại.'**
  String get micPermissionError;

  /// No description provided for @recordingUnsupported.
  ///
  /// In vi, this message translates to:
  /// **'Trình duyệt hoặc thiết bị hiện chưa hỗ trợ thu âm trực tiếp.'**
  String get recordingUnsupported;

  /// No description provided for @recordingTooShort.
  ///
  /// In vi, this message translates to:
  /// **'Bản thu quá ngắn. Hãy nói dài hơn rồi thử lại.'**
  String get recordingTooShort;

  /// No description provided for @sampleAudioLabel.
  ///
  /// In vi, this message translates to:
  /// **'Mẫu demo'**
  String get sampleAudioLabel;

  /// No description provided for @recordedOnApp.
  ///
  /// In vi, this message translates to:
  /// **'Thu trên ứng dụng'**
  String get recordedOnApp;

  /// No description provided for @speakerRoleHint.
  ///
  /// In vi, this message translates to:
  /// **'VD: Giảng viên, Phản biện, Thư ký, Kỹ sư RF…'**
  String get speakerRoleHint;

  /// No description provided for @invalidRole.
  ///
  /// In vi, this message translates to:
  /// **'Nhập vai trò từ 1 đến 60 ký tự.'**
  String get invalidRole;

  /// No description provided for @roleSuggestionReviewer.
  ///
  /// In vi, this message translates to:
  /// **'Phản biện'**
  String get roleSuggestionReviewer;

  /// No description provided for @roleSuggestionSecretary.
  ///
  /// In vi, this message translates to:
  /// **'Thư ký'**
  String get roleSuggestionSecretary;

  /// No description provided for @waveformTitle.
  ///
  /// In vi, this message translates to:
  /// **'Biểu đồ dạng sóng'**
  String get waveformTitle;

  /// No description provided for @waveformMeasured.
  ///
  /// In vi, this message translates to:
  /// **'PCM16 · {sampleRate} Hz'**
  String waveformMeasured(int sampleRate);

  /// No description provided for @waveformDemoPreview.
  ///
  /// In vi, this message translates to:
  /// **'Mô phỏng mẫu demo'**
  String get waveformDemoPreview;

  /// No description provided for @waveformPeakRms.
  ///
  /// In vi, this message translates to:
  /// **'Đỉnh {peak} dBFS · RMS {rms} dBFS'**
  String waveformPeakRms(String peak, String rms);

  /// No description provided for @recordLangVi.
  ///
  /// In vi, this message translates to:
  /// **'VI → EN'**
  String get recordLangVi;

  /// No description provided for @recordLangEn.
  ///
  /// In vi, this message translates to:
  /// **'EN → VI'**
  String get recordLangEn;

  /// No description provided for @listeningLive.
  ///
  /// In vi, this message translates to:
  /// **'Đang nghe: {text}'**
  String listeningLive(String text);

  /// No description provided for @noSpeechDetected.
  ///
  /// In vi, this message translates to:
  /// **'Không nghe thấy lời nói rõ ràng trong bản thu.'**
  String get noSpeechDetected;

  /// No description provided for @speechRecognitionUnavailable.
  ///
  /// In vi, this message translates to:
  /// **'Trình duyệt chưa hỗ trợ nhận diện giọng nói trực tiếp cho bản thu này.'**
  String get speechRecognitionUnavailable;

  /// No description provided for @translationUnavailable.
  ///
  /// In vi, this message translates to:
  /// **'Đã giữ nguyên văn bản nghe được nhưng dịch vụ dịch hiện chưa phản hồi.'**
  String get translationUnavailable;

  /// No description provided for @replyTurn.
  ///
  /// In vi, this message translates to:
  /// **'Trả lời'**
  String get replyTurn;

  /// No description provided for @replyingTo.
  ///
  /// In vi, this message translates to:
  /// **'Trả lời #{idx} · {speaker}'**
  String replyingTo(int idx, String speaker);

  /// No description provided for @replyHint.
  ///
  /// In vi, this message translates to:
  /// **'Nhập câu trả lời…'**
  String get replyHint;

  /// No description provided for @sendReply.
  ///
  /// In vi, this message translates to:
  /// **'Gửi trả lời'**
  String get sendReply;

  /// No description provided for @deleteTurn.
  ///
  /// In vi, this message translates to:
  /// **'Xóa'**
  String get deleteTurn;

  /// No description provided for @confirmDeleteTurnTitle.
  ///
  /// In vi, this message translates to:
  /// **'Xóa lượt nói này?'**
  String get confirmDeleteTurnTitle;

  /// No description provided for @confirmDeleteTurnBody.
  ///
  /// In vi, this message translates to:
  /// **'Xóa lượt #{idx} khỏi cuộc hội thoại? Thao tác này không thể hoàn tác.'**
  String confirmDeleteTurnBody(int idx);

  /// No description provided for @deletedTurn.
  ///
  /// In vi, this message translates to:
  /// **'Đã xóa lượt #{idx}'**
  String deletedTurn(int idx);

  /// No description provided for @waveformSeekLabel.
  ///
  /// In vi, this message translates to:
  /// **'Thanh tua âm thanh: {current} trên {total}'**
  String waveformSeekLabel(String current, String total);

  /// No description provided for @createAccount.
  ///
  /// In vi, this message translates to:
  /// **'Tạo tài khoản mới'**
  String get createAccount;

  /// No description provided for @haveAccountSignIn.
  ///
  /// In vi, this message translates to:
  /// **'Đã có tài khoản? Đăng nhập'**
  String get haveAccountSignIn;

  /// No description provided for @signUpConfirmEmail.
  ///
  /// In vi, this message translates to:
  /// **'Đã tạo tài khoản. Kiểm tra email để xác nhận rồi đăng nhập lại.'**
  String get signUpConfirmEmail;

  /// No description provided for @editGlossaryTerm.
  ///
  /// In vi, this message translates to:
  /// **'Chỉnh sửa thuật ngữ'**
  String get editGlossaryTerm;

  /// No description provided for @deleteGlossaryTerm.
  ///
  /// In vi, this message translates to:
  /// **'Xóa thuật ngữ'**
  String get deleteGlossaryTerm;

  /// No description provided for @glossaryActions.
  ///
  /// In vi, this message translates to:
  /// **'Thao tác'**
  String get glossaryActions;

  /// No description provided for @editAction.
  ///
  /// In vi, this message translates to:
  /// **'Sửa'**
  String get editAction;

  /// No description provided for @glossaryTermUpdated.
  ///
  /// In vi, this message translates to:
  /// **'Đã cập nhật thuật ngữ'**
  String get glossaryTermUpdated;

  /// No description provided for @glossaryTermDeleted.
  ///
  /// In vi, this message translates to:
  /// **'Đã xóa thuật ngữ'**
  String get glossaryTermDeleted;

  /// No description provided for @confirmDeleteGlossaryTitle.
  ///
  /// In vi, this message translates to:
  /// **'Xóa thuật ngữ này?'**
  String get confirmDeleteGlossaryTitle;

  /// No description provided for @confirmDeleteGlossaryBody.
  ///
  /// In vi, this message translates to:
  /// **'Xóa thuật ngữ \"{en}\" ({vi}) khỏi danh sách?'**
  String confirmDeleteGlossaryBody(String en, String vi);

  /// No description provided for @home.
  ///
  /// In vi, this message translates to:
  /// **'Trang chủ'**
  String get home;

  /// No description provided for @conversationsTab.
  ///
  /// In vi, this message translates to:
  /// **'Hội thoại'**
  String get conversationsTab;

  /// No description provided for @devicesSpeakersTab.
  ///
  /// In vi, this message translates to:
  /// **'Thiết bị & Người nói'**
  String get devicesSpeakersTab;

  /// No description provided for @devicesSpeakersNav.
  ///
  /// In vi, this message translates to:
  /// **'Thiết bị'**
  String get devicesSpeakersNav;

  /// No description provided for @conversationsCount.
  ///
  /// In vi, this message translates to:
  /// **'{count} hội thoại'**
  String conversationsCount(int count);

  /// No description provided for @subSessionsCount.
  ///
  /// In vi, this message translates to:
  /// **'{count} phiên nhỏ'**
  String subSessionsCount(int count);

  /// No description provided for @addSubSession.
  ///
  /// In vi, this message translates to:
  /// **'Thêm phiên nhỏ'**
  String get addSubSession;

  /// No description provided for @subSessionTitleLabel.
  ///
  /// In vi, this message translates to:
  /// **'Tên phiên nhỏ'**
  String get subSessionTitleLabel;

  /// No description provided for @defaultSubSessionName.
  ///
  /// In vi, this message translates to:
  /// **'Phiên chính'**
  String get defaultSubSessionName;

  /// No description provided for @backToConversations.
  ///
  /// In vi, this message translates to:
  /// **'Danh sách hội thoại'**
  String get backToConversations;

  /// No description provided for @homeSubtitle.
  ///
  /// In vi, this message translates to:
  /// **'Chọn cuộc hội thoại để theo dõi bản dịch, xem tóm tắt và tạo biên bản.'**
  String get homeSubtitle;

  /// No description provided for @noConversationSelected.
  ///
  /// In vi, this message translates to:
  /// **'Chọn một cuộc hội thoại để bắt đầu theo dõi bản dịch và tạo biên bản.'**
  String get noConversationSelected;

  /// No description provided for @summaryTabTitle.
  ///
  /// In vi, this message translates to:
  /// **'Tóm tắt'**
  String get summaryTabTitle;

  /// No description provided for @minutesTabTitle.
  ///
  /// In vi, this message translates to:
  /// **'Biên bản'**
  String get minutesTabTitle;

  /// No description provided for @generateSummary.
  ///
  /// In vi, this message translates to:
  /// **'Tạo tóm tắt'**
  String get generateSummary;

  /// No description provided for @regenerateSummary.
  ///
  /// In vi, this message translates to:
  /// **'Tạo lại tóm tắt'**
  String get regenerateSummary;

  /// No description provided for @copySummary.
  ///
  /// In vi, this message translates to:
  /// **'Sao chép tóm tắt'**
  String get copySummary;

  /// No description provided for @copiedSummary.
  ///
  /// In vi, this message translates to:
  /// **'Đã sao chép tóm tắt'**
  String get copiedSummary;

  /// No description provided for @summaryUpdated.
  ///
  /// In vi, this message translates to:
  /// **'Đã tạo và lưu tóm tắt cuộc họp'**
  String get summaryUpdated;

  /// No description provided for @noSummaryYet.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có tóm tắt cho cuộc họp này. Bấm nút bên dưới để tự động tóm tắt từ các lượt nói.'**
  String get noSummaryYet;

  /// No description provided for @deleteSummary.
  ///
  /// In vi, this message translates to:
  /// **'Xóa tóm tắt'**
  String get deleteSummary;

  /// No description provided for @deleteSpeaker.
  ///
  /// In vi, this message translates to:
  /// **'Xóa người tham gia'**
  String get deleteSpeaker;

  /// No description provided for @confirmDeleteSpeakerTitle.
  ///
  /// In vi, this message translates to:
  /// **'Xóa người tham gia?'**
  String get confirmDeleteSpeakerTitle;

  /// No description provided for @confirmDeleteSpeakerBody.
  ///
  /// In vi, this message translates to:
  /// **'Xóa \"{name}\" khỏi danh sách người tham gia? Thao tác này không thể hoàn tác.'**
  String confirmDeleteSpeakerBody(String name);

  /// No description provided for @speakerDeleted.
  ///
  /// In vi, this message translates to:
  /// **'Đã xóa người tham gia {name}'**
  String speakerDeleted(String name);

  /// No description provided for @selectSessionForSpeakerTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chọn phiên tham gia'**
  String get selectSessionForSpeakerTitle;

  /// No description provided for @selectSessionLabel.
  ///
  /// In vi, this message translates to:
  /// **'Phiên hội thoại'**
  String get selectSessionLabel;

  /// No description provided for @speakerAttachedToSession.
  ///
  /// In vi, this message translates to:
  /// **'Đã thêm {name} vào hội thoại \"{session}\"'**
  String speakerAttachedToSession(String name, String session);

  /// No description provided for @speakerAdded.
  ///
  /// In vi, this message translates to:
  /// **'Đã thêm người tham gia {name}'**
  String speakerAdded(String name);

  /// No description provided for @noSessionToAttach.
  ///
  /// In vi, this message translates to:
  /// **'Cần có ít nhất một cuộc hội thoại trước khi thêm người tham gia.'**
  String get noSessionToAttach;

  /// No description provided for @supabaseProjectLabel.
  ///
  /// In vi, this message translates to:
  /// **'Dự án Supabase: {host}'**
  String supabaseProjectLabel(String host);

  /// No description provided for @voiceActivityTitle.
  ///
  /// In vi, this message translates to:
  /// **'Nhận diện giọng nói'**
  String get voiceActivityTitle;

  /// No description provided for @vadSpeechLabel.
  ///
  /// In vi, this message translates to:
  /// **'Giọng nói'**
  String get vadSpeechLabel;

  /// No description provided for @vadNoiseLabel.
  ///
  /// In vi, this message translates to:
  /// **'Tạp âm'**
  String get vadNoiseLabel;

  /// No description provided for @vadSummaryLabel.
  ///
  /// In vi, this message translates to:
  /// **'Nhận diện giọng nói: Giọng nói {speech}%, Tạp âm {noise}%'**
  String vadSummaryLabel(int speech, int noise);

  /// No description provided for @deleteTurnAction.
  ///
  /// In vi, this message translates to:
  /// **'Xóa'**
  String get deleteTurnAction;

  /// No description provided for @orContinueWith.
  ///
  /// In vi, this message translates to:
  /// **'Hoặc tiếp tục với'**
  String get orContinueWith;

  /// No description provided for @continueWithGoogle.
  ///
  /// In vi, this message translates to:
  /// **'Tiếp tục với Google'**
  String get continueWithGoogle;

  /// No description provided for @continueWithGithub.
  ///
  /// In vi, this message translates to:
  /// **'Tiếp tục với GitHub'**
  String get continueWithGithub;

  /// No description provided for @oauthProviderDisabled.
  ///
  /// In vi, this message translates to:
  /// **'Đăng nhập bằng {provider} chưa được bật trên máy chủ xác thực.'**
  String oauthProviderDisabled(String provider);

  /// No description provided for @setupDeviceWifi.
  ///
  /// In vi, this message translates to:
  /// **'Cấu hình Wi-Fi thiết bị'**
  String get setupDeviceWifi;

  /// No description provided for @setupDeviceWifiTitle.
  ///
  /// In vi, this message translates to:
  /// **'Cấu hình Wi-Fi cho VTrans Go 3'**
  String get setupDeviceWifiTitle;

  /// No description provided for @setupDeviceWifiSteps.
  ///
  /// In vi, this message translates to:
  /// **'1. Giữ nút Wi-Fi trên thiết bị 2,5 giây (đèn RGB nhấp nháy tím).\n2. Kết nối điện thoại/máy tính vào Wi-Fi \"VTrans-Go3-Setup\" (không mật khẩu). Trang cài đặt sẽ tự mở, hoặc cấu hình ngay tại đây.'**
  String get setupDeviceWifiSteps;

  /// No description provided for @setupDeviceWifiHttpsNote.
  ///
  /// In vi, this message translates to:
  /// **'Nếu dùng bản Web HTTPS, trình duyệt có thể chặn gọi thẳng http://192.168.4.1 — hãy mở trực tiếp địa chỉ đó hoặc dùng cửa sổ Captive Portal tự bật khi nối Wi-Fi thiết bị.'**
  String get setupDeviceWifiHttpsNote;

  /// No description provided for @scanDeviceWifi.
  ///
  /// In vi, this message translates to:
  /// **'Quét Wi-Fi từ thiết bị'**
  String get scanDeviceWifi;

  /// No description provided for @scanningWifi.
  ///
  /// In vi, this message translates to:
  /// **'Đang quét mạng 2.4 GHz…'**
  String get scanningWifi;

  /// No description provided for @noWifiFound.
  ///
  /// In vi, this message translates to:
  /// **'Chưa thấy mạng 2.4 GHz nào. Bạn có thể tự nhập SSID bên dưới.'**
  String get noWifiFound;

  /// No description provided for @wifiSsidLabel.
  ///
  /// In vi, this message translates to:
  /// **'Tên Wi-Fi (SSID, 2.4 GHz)'**
  String get wifiSsidLabel;

  /// No description provided for @wifiPasswordLabel.
  ///
  /// In vi, this message translates to:
  /// **'Mật khẩu Wi-Fi'**
  String get wifiPasswordLabel;

  /// No description provided for @wifiPasswordHint.
  ///
  /// In vi, this message translates to:
  /// **'Để trống nếu mạng mở'**
  String get wifiPasswordHint;

  /// No description provided for @wifiSsidRequired.
  ///
  /// In vi, this message translates to:
  /// **'Nhập tên Wi-Fi (SSID) trước khi kết nối.'**
  String get wifiSsidRequired;

  /// No description provided for @wifiAdvancedOptions.
  ///
  /// In vi, this message translates to:
  /// **'Tùy chọn nâng cao (Server & Token)'**
  String get wifiAdvancedOptions;

  /// No description provided for @deviceTokenOptional.
  ///
  /// In vi, this message translates to:
  /// **'Device Token (để trống để giữ token cũ)'**
  String get deviceTokenOptional;

  /// No description provided for @connectDeviceWifi.
  ///
  /// In vi, this message translates to:
  /// **'Kết nối thiết bị'**
  String get connectDeviceWifi;

  /// No description provided for @connectingDeviceWifi.
  ///
  /// In vi, this message translates to:
  /// **'Đang gửi cấu hình tới thiết bị…'**
  String get connectingDeviceWifi;

  /// No description provided for @deviceWifiConnected.
  ///
  /// In vi, this message translates to:
  /// **'Đã kết nối \"{ssid}\" (IP: {ip}). Mạng VTrans-Go3-Setup sẽ tự tắt.'**
  String deviceWifiConnected(String ssid, String ip);

  /// No description provided for @deviceWifiUnreachable.
  ///
  /// In vi, this message translates to:
  /// **'Chưa liên lạc được với thiết bị tại http://192.168.4.1. Hãy đảm bảo bạn đã nối Wi-Fi VTrans-Go3-Setup.'**
  String get deviceWifiUnreachable;

  /// No description provided for @deviceWifiConnectFailed.
  ///
  /// In vi, this message translates to:
  /// **'Thiết bị không kết nối được Wi-Fi. Kiểm tra mật khẩu hoặc chọn mạng 2.4 GHz.'**
  String get deviceWifiConnectFailed;

  /// No description provided for @thisIsMe.
  ///
  /// In vi, this message translates to:
  /// **'Đây là tôi'**
  String get thisIsMe;

  /// No description provided for @identityHint.
  ///
  /// In vi, this message translates to:
  /// **'Chọn “Đây là tôi” để hiện lượt nói của bạn bên phải. Lựa chọn được lưu riêng cho tài khoản đang đăng nhập trên thiết bị này.'**
  String get identityHint;

  /// No description provided for @readSampleHint.
  ///
  /// In vi, this message translates to:
  /// **'Đọc đoạn sau bằng giọng tự nhiên. Nói ít nhất 3 giây. Bản thu tự lưu sau 15 giây.'**
  String get readSampleHint;

  /// No description provided for @startSample.
  ///
  /// In vi, this message translates to:
  /// **'Bắt đầu thu'**
  String get startSample;

  /// No description provided for @samplePassageVi.
  ///
  /// In vi, this message translates to:
  /// **'Sáng nay, tôi đi bộ qua công viên và nghe tiếng chim hót. Trời mát, nắng nhẹ, nên tôi dừng lại một lúc để ngắm những hàng cây.'**
  String get samplePassageVi;

  /// No description provided for @samplePassageEn.
  ///
  /// In vi, this message translates to:
  /// **'This morning, I walked through the park and heard the birds singing. The air was cool, so I stopped to enjoy the sunshine.'**
  String get samplePassageEn;

  /// No description provided for @recordVoiceSample.
  ///
  /// In vi, this message translates to:
  /// **'Thu mẫu giọng'**
  String get recordVoiceSample;

  /// No description provided for @stopVoiceSample.
  ///
  /// In vi, this message translates to:
  /// **'Dừng & lưu mẫu'**
  String get stopVoiceSample;

  /// No description provided for @voiceSampleSaved.
  ///
  /// In vi, this message translates to:
  /// **'Đã lưu mẫu giọng cho {name} ({seconds}s).'**
  String voiceSampleSaved(String name, String seconds);

  /// No description provided for @translateButton.
  ///
  /// In vi, this message translates to:
  /// **'Dịch'**
  String get translateButton;

  /// No description provided for @exportResultsTitle.
  ///
  /// In vi, this message translates to:
  /// **'Xuất kết quả'**
  String get exportResultsTitle;

  /// No description provided for @exportTranslationPdf.
  ///
  /// In vi, this message translates to:
  /// **'Bản dịch (PDF)'**
  String get exportTranslationPdf;

  /// No description provided for @exportTranslationWord.
  ///
  /// In vi, this message translates to:
  /// **'Bản dịch (Word)'**
  String get exportTranslationWord;

  /// No description provided for @exportMinutesFile.
  ///
  /// In vi, this message translates to:
  /// **'Biên bản tóm tắt'**
  String get exportMinutesFile;

  /// No description provided for @selectMyVoiceLabel.
  ///
  /// In vi, this message translates to:
  /// **'Chọn giọng của tôi'**
  String get selectMyVoiceLabel;

  /// No description provided for @otherParticipantsLabel.
  ///
  /// In vi, this message translates to:
  /// **'Những người còn lại'**
  String get otherParticipantsLabel;

  /// No description provided for @exportedFileNotice.
  ///
  /// In vi, this message translates to:
  /// **'Đã xuất {filename}'**
  String exportedFileNotice(String filename);

  /// No description provided for @exportFailed.
  ///
  /// In vi, this message translates to:
  /// **'Không thể xuất tệp. Hãy thử lại.'**
  String get exportFailed;

  /// No description provided for @serverUnavailableAudio.
  ///
  /// In vi, this message translates to:
  /// **'Không kết nối được máy chủ dịch. Kiểm tra FastAPI đang chạy hoặc URL máy chủ trong Cài đặt.'**
  String get serverUnavailableAudio;

  /// No description provided for @audioFileSummaryTitle.
  ///
  /// In vi, this message translates to:
  /// **'Tóm tắt cuộc họp'**
  String get audioFileSummaryTitle;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'vi'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'vi':
      return AppLocalizationsVi();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
