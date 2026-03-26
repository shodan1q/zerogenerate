import '../models/user_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PreferencesService {
  final SharedPreferences _prefs;

  PreferencesService(this._prefs);

  static Future<PreferencesService> init() async {
    final prefs = await SharedPreferences.getInstance();
    return PreferencesService(prefs);
  }

  UserSettings loadSettings() {
    return UserSettings(
      locale: _prefs.getString(UserSettings.keyLocale) ?? 'en',
      currencySymbol: _prefs.getString(UserSettings.keyCurrency) ?? '\$',
      themeMode: _prefs.getString(UserSettings.keyThemeMode) ?? 'dark',
      lastOpenedDate: _prefs.getString(UserSettings.keyLastOpened) ?? '',
    );
  }

  Future<void> saveLocale(String locale) async {
    await _prefs.setString(UserSettings.keyLocale, locale);
  }

  Future<void> saveCurrency(String currencySymbol) async {
    await _prefs.setString(UserSettings.keyCurrency, currencySymbol);
  }

  Future<void> saveThemeMode(String themeMode) async {
    await _prefs.setString(UserSettings.keyThemeMode, themeMode);
  }

  Future<void> saveLastOpenedDate(String date) async {
    await _prefs.setString(UserSettings.keyLastOpened, date);
  }
}