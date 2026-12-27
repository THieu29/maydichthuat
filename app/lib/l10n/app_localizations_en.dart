// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get audioFileNav => 'Files';

  @override
  String get audioFileTitle => 'Translate audio files';

  @override
  String get chooseWavFile => 'Choose WAV file';

  @override
  String get wavLimits => 'WAV · Up to 60 seconds and 2.5 MiB';

  @override
  String get translateAudioFile => 'Translate audio';

  @override
  String get translatingFile => 'Transcribing and translating…';

  @override
  String get fileNeedsApi =>
      'Sign in and connect to FastAPI in Settings to translate files.';

  @override
  String get fileNeedsSession =>
      'Open or create a conversation in Home to save your translation.';

  @override
  String get fileDestination => 'Results will be saved to';

  @override
  String get fileTooLong => 'Choose a clip of 60 seconds or less.';

  @override
  String get changeFile => 'Change file';

  @override
  String get mediaLimits =>
      'WAV, MP3, M4A · Up to 30 minutes and 64 MiB. Speakers are grouped automatically.';

  @override
  String get pickMedia => 'Choose audio file';

  @override
  String get localOnly =>
      'Use FastAPI on 127.0.0.1 for long files, MP3, M4A, speaker separation and voice cloning.';

  @override
  String get mediaInvalid => 'Choose a valid WAV, MP3 or M4A file.';

  @override
  String get unidentified => 'Unidentified';

  @override
  String get localVoice => 'Local AI voice';

  @override
  String get pickVoice => 'Choose voice sample';

  @override
  String get voiceHint =>
      'Use 3–8 seconds of one voice in a 16-bit PCM WAV. The sample is processed only on this device.';

  @override
  String get voiceConsent =>
      'I have permission to use this sample to synthesize speech.';

  @override
  String get listenTranslation => 'Play translation';

  @override
  String get voiceFailed =>
      'Could not generate speech. Check the sample and local VieNeu installation.';

  @override
  String get voiceBusy => 'Generating voice…';

  @override
  String get removeSample => 'Remove sample';

  @override
  String get appTitle => 'Vi - En Translate';

  @override
  String get live => 'Transcript';

  @override
  String get sessions => 'Conversations & devices';

  @override
  String get search => 'Search';

  @override
  String get settings => 'Settings';

  @override
  String get demoBanner =>
      'Demo · Offline sample data, not live device activity.';

  @override
  String get liveBanner => 'Connected · Your workspace';

  @override
  String get workspace => 'Interpreter workspace';

  @override
  String get sessionTitle => 'Thesis progress · RF receiver';

  @override
  String get noSession => 'No conversation';

  @override
  String get chooseSession => 'Select conversation';

  @override
  String get refresh => 'Refresh';

  @override
  String get loading => 'Loading data…';

  @override
  String get retry => 'Retry';

  @override
  String get loadError =>
      'Could not load data. Check your connection and retry.';

  @override
  String get emptyTurns => 'No turns in this conversation';

  @override
  String get emptyTurnsBody =>
      'Choose another conversation, record in the app, or add a sample turn to explore the bilingual transcript.';

  @override
  String get addDemoTurn => 'Add sample turn';

  @override
  String get newTurns => 'New turns · Jump to latest';

  @override
  String get older => 'Load older turns';

  @override
  String get original => 'Original';

  @override
  String get translation => 'Translation';

  @override
  String get teacher => 'Lecturer';

  @override
  String get student => 'Student';

  @override
  String get other => 'Speaker';

  @override
  String get processing => 'Processing';

  @override
  String get ok => 'Complete';

  @override
  String get noSpeech => 'No speech';

  @override
  String get error => 'Processing error';

  @override
  String get waiting => 'Waiting for translation…';

  @override
  String get inspect => 'Turn details';

  @override
  String get inspectHint =>
      'Select a turn to inspect terminology and processing time.';

  @override
  String get close => 'Close';

  @override
  String get glossary => 'Glossary';

  @override
  String get latency => 'Processing time';

  @override
  String get notMeasured => 'No measurement in the sample data';

  @override
  String get speakerMatch => 'Speaker similarity';

  @override
  String get identification => 'Language identification';

  @override
  String get audio => 'Play audio';

  @override
  String get audioUnavailable =>
      'Original audio requires an app recording or a live conversation.';

  @override
  String get upload => 'Upload WAV';

  @override
  String get liveOnly => 'This feature requires a live conversation.';

  @override
  String get sessionList => 'Conversations';

  @override
  String get devices => 'Devices';

  @override
  String get speakers => 'Speakers';

  @override
  String get newSession => 'Create conversation';

  @override
  String get editSession => 'Edit conversation';

  @override
  String get titleLabel => 'Conversation title';

  @override
  String get translationMode => 'Translation context';

  @override
  String get independent => 'Independent';

  @override
  String get glossaryMode => 'With glossary';

  @override
  String get glossaryHistory => 'Glossary & history';

  @override
  String get historyTurns => 'History turns';

  @override
  String get languageLock => 'Language lock';

  @override
  String get automatic => 'Automatic';

  @override
  String get save => 'Save';

  @override
  String get cancel => 'Cancel';

  @override
  String get saved => 'Saved';

  @override
  String get invalidTitle => 'Enter a title between 1 and 200 characters.';

  @override
  String get invalidHistory =>
      'Enter a whole number greater than or equal to 0.';

  @override
  String get bind => 'Bind to selected conversation';

  @override
  String get unbind => 'Unbind conversation';

  @override
  String get unbound => 'Unbound';

  @override
  String get lastSeen => 'Last seen';

  @override
  String get sampleDevice => 'Sample device · no live telemetry';

  @override
  String get enroll => 'Enroll speaker';

  @override
  String get searchHint => 'Find text or terms…';

  @override
  String get searchTurns => 'In transcripts';

  @override
  String get noResults => 'No matching results';

  @override
  String get appearance => 'Appearance';

  @override
  String get systemTheme => 'System';

  @override
  String get lightTheme => 'Light';

  @override
  String get darkTheme => 'Dark';

  @override
  String get language => 'Language';

  @override
  String get connection => 'Connection';

  @override
  String get demoMode => 'Offline Demo mode';

  @override
  String get demoNote =>
      'Demo works without an account. Sample conversation changes last for this run only.';

  @override
  String get supabaseUrl => 'Supabase URL';

  @override
  String get publicKey => 'Publishable / anon key';

  @override
  String get apiUrl => 'VTrans server URL';

  @override
  String get invalidUrl =>
      'Use HTTPS or HTTP on localhost / 127.0.0.1, without credentials or query parameters.';

  @override
  String get invalidKey => 'Use only the project\'s publishable or anon key.';

  @override
  String get configRequired =>
      'Enter both valid URLs and a public key before connecting.';

  @override
  String get saveError => 'Could not save settings. Please retry.';

  @override
  String get configRecovered =>
      'Saved settings were invalid. Restored safe Demo defaults.';

  @override
  String get signIn => 'Sign in';

  @override
  String get email => 'Email';

  @override
  String get password => 'Password';

  @override
  String get continueDemo => 'Continue Demo';

  @override
  String get signInNote => 'Sign in to your workspace.';

  @override
  String get slice2Notice =>
      'Live account connections arrive in Slice 2. You can explore Demo now.';

  @override
  String get signOut => 'Sign out';

  @override
  String get invalidEmail => 'Enter a valid email address.';

  @override
  String get passwordRequired => 'Enter your password.';

  @override
  String get authError =>
      'Sign-in failed. Check your credentials and connection.';

  @override
  String get sessionExpired => 'Your login has expired. Please sign in again.';

  @override
  String get audioTooLarge => 'WAV must be at most 2.5 MiB.';

  @override
  String get invalidAudio => 'Choose a valid WAV file.';

  @override
  String get rejectedAudio =>
      'Audio was rejected. Check the WAV content and retry.';

  @override
  String get deviceConflict => 'The device has no active conversation.';

  @override
  String get notFound => 'Resource not found or you do not have access.';

  @override
  String get requestFailed => 'Request failed. Please retry.';

  @override
  String get health => 'Check server';

  @override
  String get healthy => 'Server responded';

  @override
  String get enrollment => 'Voice enrollment';

  @override
  String get enrollFile => 'Upload enrollment WAV';

  @override
  String get speakerName => 'Speaker name';

  @override
  String get addSpeaker => 'Add speaker';

  @override
  String get attach => 'Attach to conversation';

  @override
  String get attached => 'Attached to conversation';

  @override
  String get invalidName => 'Enter a name between 1 and 100 characters.';

  @override
  String get emptyDevices => 'No devices provisioned for this account.';

  @override
  String get emptySpeakers =>
      'No speakers yet. Add a participant before enrollment.';

  @override
  String get sampleMetrics =>
      'Sample turns illustrate content only; no performance measurements.';

  @override
  String get connected => 'Connected';

  @override
  String get connecting => 'Connecting…';

  @override
  String get offline => 'Disconnected · try refreshing';

  @override
  String get selectSpeaker => 'Select a speaker to enroll';

  @override
  String get startEnrollment => 'Arm device enrollment';

  @override
  String get stopEnrollment => 'Disarm device enrollment';

  @override
  String get playbackError => 'Could not play audio. Please retry.';

  @override
  String get stopAudio => 'Stop playback';

  @override
  String get speakerRole => 'Role';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get deleteSession => 'Delete conversation';

  @override
  String deleteSelected(int count) {
    return 'Delete selected ($count)';
  }

  @override
  String get deleteAllSessions => 'Delete all';

  @override
  String get selectAll => 'Select all';

  @override
  String get clearSelection => 'Clear selection';

  @override
  String get confirmDeleteTitle => 'Confirm deletion';

  @override
  String confirmDeleteSingle(String title) {
    return 'Delete \"$title\" and all its turns? This action cannot be undone.';
  }

  @override
  String confirmDeleteMultiple(int count) {
    return 'Delete $count selected conversations and all their turns? This action cannot be undone.';
  }

  @override
  String get deleteAction => 'Delete';

  @override
  String deletedSessions(int count) {
    return 'Deleted $count conversations';
  }

  @override
  String get meetingMinutes => 'Summary & minutes';

  @override
  String get generateMinutes => 'Generate summary & minutes';

  @override
  String get regenerateMinutes => 'Regenerate minutes';

  @override
  String get summarySection => 'Summary';

  @override
  String get minutesSection => 'Meeting minutes';

  @override
  String get copyMinutes => 'Copy minutes';

  @override
  String get copied => 'Minutes copied to clipboard';

  @override
  String get minutesUpdated => 'Meeting minutes generated and saved';

  @override
  String get noMinutesYet =>
      'No minutes generated for this meeting yet. Use the action below to summarize its turns.';

  @override
  String get hasMinutes => 'Minutes ready';

  @override
  String turnCount(int count) {
    return '$count turns';
  }

  @override
  String get deleteMinutes => 'Delete minutes';

  @override
  String get confirmDeleteMinutesTitle => 'Delete meeting minutes?';

  @override
  String confirmDeleteMinutesBody(String title) {
    return 'Delete the saved summary and minutes for \"$title\"? Conversation turns will be kept.';
  }

  @override
  String get minutesDeleted => 'Summary and minutes deleted';

  @override
  String get addGlossaryTerm => 'Add term';

  @override
  String get colAbbreviation => 'Abbreviation';

  @override
  String get colEnglish => 'English';

  @override
  String get colVietnamese => 'Vietnamese';

  @override
  String get abbreviationHint => 'e.g. FFT, SNR, OFDM (optional)';

  @override
  String get invalidTermText =>
      'Enter English and Vietnamese terms (1–120 characters)';

  @override
  String get invalidAbbreviation =>
      'Abbreviation must be at most 32 characters';

  @override
  String get glossaryTermAdded => 'Added new term to glossary';

  @override
  String get duplicateGlossaryTerm =>
      'This English and Vietnamese term already exists';

  @override
  String get originalAudio => 'Original audio';

  @override
  String get showTranslation => 'Show translation';

  @override
  String get hideTranslation => 'Hide translation';

  @override
  String get meLabel => 'Me';

  @override
  String get othersSideLabel => 'Lecturer & other participants';

  @override
  String get meSideLabel => 'My side';

  @override
  String get deviceConnected => 'Device connected';

  @override
  String get deviceDisconnected => 'Device disconnected';

  @override
  String get recordInApp => 'Record on app';

  @override
  String stopAndSend(String duration) {
    return 'Stop & send ($duration)';
  }

  @override
  String get cancelRecording => 'Cancel';

  @override
  String get recordingInProgress => 'Recording audio directly on app…';

  @override
  String get sendingAudio => 'Processing recording…';

  @override
  String get recordingFallbackNotice =>
      'Disconnected — record directly in the app.';

  @override
  String get micPermissionError =>
      'Cannot access microphone. Grant browser mic permission and try again.';

  @override
  String get recordingUnsupported =>
      'Direct audio recording is not supported on this browser or device.';

  @override
  String get recordingTooShort =>
      'Recording is too short. Please speak longer and try again.';

  @override
  String get sampleAudioLabel => 'Demo sample';

  @override
  String get recordedOnApp => 'App recording';

  @override
  String get speakerRoleHint =>
      'e.g. Lecturer, Reviewer, Secretary, RF Engineer…';

  @override
  String get invalidRole => 'Enter a role between 1 and 60 characters.';

  @override
  String get roleSuggestionReviewer => 'Reviewer';

  @override
  String get roleSuggestionSecretary => 'Secretary';

  @override
  String get waveformTitle => 'Waveform chart';

  @override
  String waveformMeasured(int sampleRate) {
    return 'PCM16 · $sampleRate Hz';
  }

  @override
  String get waveformDemoPreview => 'Demo sample preview';

  @override
  String waveformPeakRms(String peak, String rms) {
    return 'Peak $peak dBFS · RMS $rms dBFS';
  }

  @override
  String get recordLangVi => 'VI → EN';

  @override
  String get recordLangEn => 'EN → VI';

  @override
  String listeningLive(String text) {
    return 'Listening: $text';
  }

  @override
  String get noSpeechDetected =>
      'No clear speech was detected in the recording.';

  @override
  String get speechRecognitionUnavailable =>
      'Live speech recognition is unavailable in this browser for this recording.';

  @override
  String get translationUnavailable =>
      'Kept what was heard verbatim, but translation is unavailable right now.';

  @override
  String get replyTurn => 'Reply';

  @override
  String replyingTo(int idx, String speaker) {
    return 'Replying to #$idx · $speaker';
  }

  @override
  String get replyHint => 'Write a reply…';

  @override
  String get sendReply => 'Send reply';

  @override
  String get deleteTurn => 'Delete';

  @override
  String get confirmDeleteTurnTitle => 'Delete this turn?';

  @override
  String confirmDeleteTurnBody(int idx) {
    return 'Delete turn #$idx from this conversation? This action cannot be undone.';
  }

  @override
  String deletedTurn(int idx) {
    return 'Deleted turn #$idx';
  }

  @override
  String waveformSeekLabel(String current, String total) {
    return 'Audio scrubber: $current of $total';
  }

  @override
  String get createAccount => 'Create new account';

  @override
  String get haveAccountSignIn => 'Already have an account? Sign in';

  @override
  String get signUpConfirmEmail =>
      'Account created. Verify your email, then sign in.';

  @override
  String get editGlossaryTerm => 'Edit term';

  @override
  String get deleteGlossaryTerm => 'Delete term';

  @override
  String get glossaryActions => 'Actions';

  @override
  String get editAction => 'Edit';

  @override
  String get glossaryTermUpdated => 'Term updated';

  @override
  String get glossaryTermDeleted => 'Term deleted';

  @override
  String get confirmDeleteGlossaryTitle => 'Delete this term?';

  @override
  String confirmDeleteGlossaryBody(String en, String vi) {
    return 'Delete \"$en\" ($vi) from the glossary?';
  }

  @override
  String get home => 'Home';

  @override
  String get conversationsTab => 'Conversations';

  @override
  String get devicesSpeakersTab => 'Devices & speakers';

  @override
  String get devicesSpeakersNav => 'Devices';

  @override
  String conversationsCount(int count) {
    return '$count conversations';
  }

  @override
  String subSessionsCount(int count) {
    return '$count sub-sessions';
  }

  @override
  String get addSubSession => 'Add sub-session';

  @override
  String get subSessionTitleLabel => 'Sub-session name';

  @override
  String get defaultSubSessionName => 'Main session';

  @override
  String get backToConversations => 'Conversations';

  @override
  String get homeSubtitle =>
      'Pick a conversation to follow translations, view summaries, and create minutes.';

  @override
  String get noConversationSelected =>
      'Select a conversation to follow translations and create minutes.';

  @override
  String get summaryTabTitle => 'Summary';

  @override
  String get minutesTabTitle => 'Minutes';

  @override
  String get generateSummary => 'Generate summary';

  @override
  String get regenerateSummary => 'Regenerate summary';

  @override
  String get copySummary => 'Copy summary';

  @override
  String get copiedSummary => 'Summary copied to clipboard';

  @override
  String get summaryUpdated => 'Meeting summary generated and saved';

  @override
  String get noSummaryYet =>
      'No summary generated for this meeting yet. Use the action below to summarize its turns.';

  @override
  String get deleteSummary => 'Delete summary';

  @override
  String get deleteSpeaker => 'Delete participant';

  @override
  String get confirmDeleteSpeakerTitle => 'Delete participant?';

  @override
  String confirmDeleteSpeakerBody(String name) {
    return 'Delete \"$name\" from participants? This action cannot be undone.';
  }

  @override
  String speakerDeleted(String name) {
    return 'Deleted participant $name';
  }

  @override
  String get selectSessionForSpeakerTitle => 'Choose conversation';

  @override
  String get selectSessionLabel => 'Conversation';

  @override
  String speakerAttachedToSession(String name, String session) {
    return 'Added $name to conversation \"$session\"';
  }

  @override
  String speakerAdded(String name) {
    return 'Added participant $name';
  }

  @override
  String get noSessionToAttach =>
      'Create at least one conversation before adding participants.';

  @override
  String supabaseProjectLabel(String host) {
    return 'Supabase project: $host';
  }

  @override
  String get voiceActivityTitle => 'Voice activity';

  @override
  String get vadSpeechLabel => 'Speech';

  @override
  String get vadNoiseLabel => 'Noise';

  @override
  String vadSummaryLabel(int speech, int noise) {
    return 'Voice activity: Speech $speech%, Noise $noise%';
  }

  @override
  String get deleteTurnAction => 'Delete turn';

  @override
  String get orContinueWith => 'Or continue with';

  @override
  String get continueWithGoogle => 'Continue with Google';

  @override
  String get continueWithGithub => 'Continue with GitHub';

  @override
  String oauthProviderDisabled(String provider) {
    return '$provider sign-in is not enabled on the authentication server yet.';
  }

  @override
  String get setupDeviceWifi => 'Configure device Wi-Fi';

  @override
  String get setupDeviceWifiTitle => 'Set up VTrans Go 3 Wi-Fi';

  @override
  String get setupDeviceWifiSteps =>
      '1. Hold the Wi-Fi button on the device for 2.5 seconds (RGB blinks purple).\n2. Connect your phone or computer to \"VTrans-Go3-Setup\" (open network). A setup page pops up automatically, or configure it right here.';

  @override
  String get setupDeviceWifiHttpsNote =>
      'When running on HTTPS Web, browsers may block http://192.168.4.1 requests — open that address directly or use the Captive Portal popup after joining the device Wi-Fi.';

  @override
  String get scanDeviceWifi => 'Scan Wi-Fi from device';

  @override
  String get scanningWifi => 'Scanning 2.4 GHz networks…';

  @override
  String get noWifiFound =>
      'No 2.4 GHz networks found. You can enter the SSID manually below.';

  @override
  String get wifiSsidLabel => 'Wi-Fi name (SSID, 2.4 GHz)';

  @override
  String get wifiPasswordLabel => 'Wi-Fi password';

  @override
  String get wifiPasswordHint => 'Leave empty for open networks';

  @override
  String get wifiSsidRequired => 'Enter a Wi-Fi name (SSID) before connecting.';

  @override
  String get wifiAdvancedOptions => 'Advanced options (Server & Token)';

  @override
  String get deviceTokenOptional =>
      'Device Token (leave empty to keep existing)';

  @override
  String get connectDeviceWifi => 'Connect device';

  @override
  String get connectingDeviceWifi => 'Sending configuration to device…';

  @override
  String deviceWifiConnected(String ssid, String ip) {
    return 'Connected to \"$ssid\" (IP: $ip). VTrans-Go3-Setup will turn off automatically.';
  }

  @override
  String get deviceWifiUnreachable =>
      'Could not reach the device at http://192.168.4.1. Make sure you joined VTrans-Go3-Setup Wi-Fi.';

  @override
  String get deviceWifiConnectFailed =>
      'Device could not join the Wi-Fi network. Check the password or pick a 2.4 GHz network.';

  @override
  String get thisIsMe => 'This is me';

  @override
  String get identityHint =>
      'Choose “This is me” to show your turns on the right. This device remembers the choice separately for each signed-in account.';

  @override
  String get readSampleHint =>
      'Read the passage naturally for at least 3 seconds. Recording saves automatically after 15 seconds.';

  @override
  String get startSample => 'Start recording';

  @override
  String get samplePassageVi =>
      'Sáng nay, tôi đi bộ qua công viên và nghe tiếng chim hót. Trời mát, nắng nhẹ, nên tôi dừng lại một lúc để ngắm những hàng cây.';

  @override
  String get samplePassageEn =>
      'This morning, I walked through the park and heard the birds singing. The air was cool, so I stopped to enjoy the sunshine.';

  @override
  String get recordVoiceSample => 'Record voice sample';

  @override
  String get stopVoiceSample => 'Stop & save sample';

  @override
  String voiceSampleSaved(String name, String seconds) {
    return 'Saved voice sample for $name (${seconds}s).';
  }

  @override
  String get translateButton => 'Translate';

  @override
  String get exportResultsTitle => 'Export files';

  @override
  String get exportTranslationPdf => 'Translation (PDF)';

  @override
  String get exportTranslationWord => 'Translation (Word)';

  @override
  String get exportMinutesFile => 'Meeting minutes';

  @override
  String get selectMyVoiceLabel => 'Select my voice';

  @override
  String get otherParticipantsLabel => 'Other participants';

  @override
  String exportedFileNotice(String filename) {
    return 'Exported $filename';
  }

  @override
  String get exportFailed => 'Could not export file. Please try again.';

  @override
  String get serverUnavailableAudio =>
      'Could not reach the translation server. Check your FastAPI server or Settings.';

  @override
  String get audioFileSummaryTitle => 'Meeting summary';
}
