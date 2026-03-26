import 'package:shared_preferences/shared_preferences.dart';
import 'package:aether_cast/models/weather_models.dart';
import 'dart:convert';


class PreferencesService {
  static PreferencesService? _instance;
  SharedPreferences? _prefs;

  PreferencesService._();

  static PreferencesService get instance {
    _instance ??= PreferencesService._();
    return _instance!;
  }

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  SharedPreferences get _p => _prefs!;

  // Units
  bool get useMetric => _p.getBool('useMetric') ?? true;
  Future<void> setUseMetric(bool value) => _p.setBool('useMetric', value);

  // Language
  String get languageCode => _p.getString('languageCode') ?? 'zh';
  Future<void> setLanguageCode(String value) => _p.setString('languageCode', value);

  // Notifications
  bool get notificationsEnabled => _p.getBool('notificationsEnabled') ?? false;
  Future<void> setNotificationsEnabled(bool value) => _p.setBool('notificationsEnabled', value);

  // Refresh interval in minutes
  int get refreshIntervalMinutes => _p.getInt('refreshIntervalMinutes') ?? 30;
  Future<void> setRefreshIntervalMinutes(int value) => _p.setInt('refreshIntervalMinutes', value);

  // City list
  List<CityLocation> get savedCities {
    final String? raw = _p.getString('savedCities');
    if (raw == null) return <CityLocation>[];
    final List<dynamic> decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((e) => CityLocation.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> setSavedCities(List<CityLocation> cities) {
    final String encoded = jsonEncode(cities.map((c) => c.toJson()).toList());
    return _p.setString('savedCities', encoded);
  }

  // Selected city id
  String? get selectedCityId => _p.getString('selectedCityId');
  Future<void> setSelectedCityId(String value) => _p.setString('selectedCityId', value);
}