import 'package:aether_cast/services/preferences_service.dart';

class LocaleService {
  static LocaleService? _instance;

  LocaleService._();

  static LocaleService get instance {
    _instance ??= LocaleService._();
    return _instance!;
  }

  String get currentLocale => PreferencesService.instance.languageCode;

  bool get isChinese => currentLocale == 'zh';

  Future<void> setLocale(String locale) async {
    await PreferencesService.instance.setLanguageCode(locale);
  }

  String tr(String zhText, String enText) {
    if (isChinese) {
      return zhText;
    }
    return enText;
  }
}
