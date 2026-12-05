import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

/// Uses Chrome's Built-in Translator API when already downloaded and ready.
Future<String?> tryBrowserAiTranslate(
  String text,
  String sourceLang,
  String targetLang,
) async {
  try {
    final win = web.window as JSObject;
    if (!win.has('Translator')) return null;
    final apiAny = win['Translator'];
    if (!apiAny.isA<JSObject>()) return null;
    final api = apiAny as JSObject;

    final options = JSObject();
    options['sourceLanguage'] = sourceLang.toJS;
    options['targetLanguage'] = targetLang.toJS;

    final availPromise = api.callMethod<JSPromise<JSString>>(
      'availability'.toJS,
      options,
    );
    final status = (await availPromise.toDart).toDart;
    if (status != 'available' && status != 'readily') {
      return null;
    }

    final translatorPromise = api.callMethod<JSPromise<JSObject>>(
      'create'.toJS,
      options,
    );
    final translator = await translatorPromise.toDart;
    final resultPromise = translator.callMethod<JSPromise<JSString>>(
      'translate'.toJS,
      text.toJS,
    );
    final translated = (await resultPromise.toDart).toDart.trim();
    return translated.isEmpty ? null : translated;
  } on Object {
    return null;
  }
}
