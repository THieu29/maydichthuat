import 'package:flutter/widgets.dart';

import '../../data/services/vtrans_api_client.dart';
import '../../l10n/app_localizations.dart';
export '../../l10n/app_localizations.dart';

extension LocalizationContext on BuildContext {
  AppLocalizations get l => AppLocalizations.of(this);

  String apiErrorMessage(Object error) {
    if (error is VtransApiException) {
      return switch (error.code) {
        VtransErrorCode.invalidAudio => l.invalidAudio,
        VtransErrorCode.sessionExpired => l.sessionExpired,
        VtransErrorCode.notFound => l.notFound,
        VtransErrorCode.deviceConflict => l.deviceConflict,
        VtransErrorCode.audioTooLarge => l.audioTooLarge,
        VtransErrorCode.rejectedAudio => l.rejectedAudio,
        VtransErrorCode.requestFailed => l.requestFailed,
      };
    }
    return l.requestFailed;
  }
}
