import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'generated/app_localizations.dart';
import 'meme_chinese.dart';

/// Both Chinese voices share the same platform locale, date and number formats.
/// New installs use the community voice. System mode resolves to a standard language.
enum AppLanguage {
  simplified(Locale('zh'), '简体中文'),
  meme(Locale('zh'), '梗体中文'),
  english(Locale('en'), 'English'),
  system(null, null);

  const AppLanguage(this.locale, this.nativeName);
  final Locale? locale;
  final String? nativeName;

  Iterable<LocalizationsDelegate<dynamic>> delegates(Set<String> standard) => [
    if (this == meme) _MemeDelegate(standard),
    ...AppLocalizations.localizationsDelegates,
  ];
}

class _MemeDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _MemeDelegate(this.standard);
  final Set<String> standard;
  @override
  bool isSupported(Locale locale) => locale.languageCode == 'zh';

  @override
  Future<AppLocalizations> load(Locale locale) =>
      SynchronousFuture<AppLocalizations>(MemeChinese(standard));

  @override
  bool shouldReload(_MemeDelegate old) => !setEquals(old.standard, standard);
}
