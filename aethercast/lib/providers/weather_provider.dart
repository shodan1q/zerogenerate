import 'package:aether_cast/models/weather_models.dart';
import 'package:aether_cast/services/weather_service.dart';
import 'package:aether_cast/services/preferences_service.dart';
import 'package:flutter/foundation.dart';


class WeatherProvider extends ChangeNotifier {
  final WeatherService _weatherService;
  final PreferencesService _preferencesService;

  CurrentWeather? _currentWeather;
  List<DailyForecast> _forecasts = <DailyForecast>[];
  List<HourlyData> _hourlyForecast = <HourlyData>[];
  AtmosphericMetrics? _metrics;
  CityLocation? _selectedCity;
  List<CityLocation> _savedCities = <CityLocation>[];
  bool _isLoading = false;
  String? _errorMessage;
  List<CityLocation> _searchResults = <CityLocation>[];

  WeatherProvider({
    WeatherService? weatherService,
    PreferencesService? preferencesService,
  })  : _weatherService = weatherService ?? WeatherService(),
        _preferencesService = preferencesService ?? PreferencesService.instance;

  CurrentWeather? get currentWeather => _currentWeather;
  List<DailyForecast> get forecasts => _forecasts;
  List<HourlyData> get hourlyForecast => _hourlyForecast;
  AtmosphericMetrics? get metrics => _metrics;
  CityLocation? get selectedCity => _selectedCity;
  List<CityLocation> get savedCities => _savedCities;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  List<CityLocation> get searchResults => _searchResults;

  Future<void> initialize() async {
    _savedCities = _preferencesService.savedCities;
    final String? cityId = _preferencesService.selectedCityId;
    if (cityId != null && _savedCities.isNotEmpty) {
      _selectedCity = _savedCities.firstWhere(
        (CityLocation c) => c.id == cityId,
        orElse: () => _savedCities.first,
      );
    } else if (_savedCities.isNotEmpty) {
      _selectedCity = _savedCities.first;
    }

    // Default to Shanghai if no cities saved
    if (_selectedCity == null) {
      final CityLocation defaultCity = CityLocation(
        id: 'shanghai_default',
        name: 'Shanghai',
        country: 'China',
        latitude: 31.2304,
        longitude: 121.4737,
        timezone: 'Asia/Shanghai',
      );
      _savedCities.add(defaultCity);
      _selectedCity = defaultCity;
      await _preferencesService.setSavedCities(_savedCities);
      await _preferencesService.setSelectedCityId(defaultCity.id);
    }

    if (_selectedCity != null) {
      await refreshWeather();
    }
    notifyListeners();
  }

  Future<void> refreshWeather() async {
    if (_selectedCity == null) return;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final double lat = _selectedCity!.latitude;
      final double lon = _selectedCity!.longitude;

      final List<Object> results = await Future.wait(<Future<Object>>[
        _weatherService.fetchCurrentWeather(lat, lon),
        _weatherService.fetchSevenDayForecast(lat, lon),
        _weatherService.fetchAtmosphericMetrics(lat, lon),
        _weatherService.fetchHourlyForecast(lat, lon),
      ]);

      final CurrentWeather fetchedWeather = results[0] as CurrentWeather;
      _currentWeather = CurrentWeather(
        temperature: fetchedWeather.temperature,
        feelsLike: fetchedWeather.feelsLike,
        condition: fetchedWeather.condition,
        conditionLabel: fetchedWeather.conditionLabel,
        location: CityLocation(
          id: _selectedCity!.id,
          name: _selectedCity!.name.isNotEmpty
              ? _selectedCity!.name
              : fetchedWeather.location.name,
          country: _selectedCity!.country.isNotEmpty
              ? _selectedCity!.country
              : fetchedWeather.location.country,
          latitude: _selectedCity!.latitude,
          longitude: _selectedCity!.longitude,
          timezone: fetchedWeather.location.timezone.isNotEmpty
              ? fetchedWeather.location.timezone
              : _selectedCity!.timezone,
        ),
        sunCycle: fetchedWeather.sunCycle,
        metrics: fetchedWeather.metrics,
      );

      _forecasts = results[1] as List<DailyForecast>;
      _metrics = results[2] as AtmosphericMetrics;
      _hourlyForecast = results[3] as List<HourlyData>;
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> selectCity(CityLocation city) async {
    _selectedCity = city;
    await _preferencesService.setSelectedCityId(city.id);
    notifyListeners();
    await refreshWeather();
  }

  Future<void> addCity(CityLocation city) async {
    final bool alreadyExists = _savedCities.any(
      (CityLocation c) => c.id == city.id,
    );
    if (alreadyExists) return;

    _savedCities.add(city);
    await _preferencesService.setSavedCities(_savedCities);
    notifyListeners();
  }

  Future<void> removeCity(CityLocation city) async {
    _savedCities.removeWhere((CityLocation c) => c.id == city.id);
    await _preferencesService.setSavedCities(_savedCities);
    if (_selectedCity?.id == city.id) {
      if (_savedCities.isNotEmpty) {
        await selectCity(_savedCities.first);
      } else {
        _selectedCity = null;
        _currentWeather = null;
        _forecasts = <DailyForecast>[];
        _hourlyForecast = <HourlyData>[];
        _metrics = null;
        notifyListeners();
      }
    } else {
      notifyListeners();
    }
  }

  Future<void> reorderCities(int oldIndex, int newIndex) async {
    if (oldIndex < 0 || oldIndex >= _savedCities.length) return;
    int adjustedNewIndex = newIndex;
    if (adjustedNewIndex > oldIndex) adjustedNewIndex -= 1;
    if (adjustedNewIndex < 0 || adjustedNewIndex >= _savedCities.length) return;

    final CityLocation city = _savedCities.removeAt(oldIndex);
    _savedCities.insert(adjustedNewIndex, city);
    await _preferencesService.setSavedCities(_savedCities);
    notifyListeners();
  }

  Future<void> searchCities(String query) async {
    if (query.trim().isEmpty) {
      _searchResults = <CityLocation>[];
      notifyListeners();
      return;
    }
    try {
      _searchResults = await _weatherService.searchCities(query.trim());
    } catch (e) {
      _searchResults = <CityLocation>[];
    }
    notifyListeners();
  }

  void clearSearchResults() {
    _searchResults = <CityLocation>[];
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _weatherService.dispose();
    super.dispose();
  }
}