import 'package:http/http.dart' as http;
import 'package:aether_cast/models/weather_models.dart';
import 'dart:convert';

class WeatherService {
  static const String _baseUrl = 'https://api.open-meteo.com/v1';
  final http.Client _client;
  final bool useMockData;

  WeatherService({http.Client? client, this.useMockData = true})
      : _client = client ?? http.Client();

  Future<CurrentWeather> fetchCurrentWeather(double lat, double lon) async {
    if (useMockData) {
      return _mockCurrentWeather(lat, lon);
    }
    final Uri url = Uri.parse(
      '$_baseUrl/forecast'
      '?latitude=$lat'
      '&longitude=$lon'
      '&current=temperature_2m,apparent_temperature,weather_code,'
      'relative_humidity_2m,wind_speed_10m,wind_direction_10m,surface_pressure'
      '&daily=sunrise,sunset,uv_index_max'
      '&timezone=auto',
    );
    final http.Response response = await _client.get(url);
    if (response.statusCode == 200) {
      final Map<String, dynamic> data =
          jsonDecode(response.body) as Map<String, dynamic>;
      return _parseCurrentWeather(data, lat, lon);
    }
    throw Exception('Failed to fetch current weather');
  }

  Future<List<HourlyData>> fetchHourlyForecast(double lat, double lon) async {
    if (useMockData) {
      return _mockHourlyForecast();
    }
    // In production, parse from API response hourly data
    return <HourlyData>[];
  }

  Future<List<DailyForecast>> fetchSevenDayForecast(double lat, double lon) async {
    if (useMockData) {
      return _mockSevenDayForecast();
    }
    final Uri url = Uri.parse(
      '$_baseUrl/forecast'
      '?latitude=$lat'
      '&longitude=$lon'
      '&daily=temperature_2m_max,temperature_2m_min,weather_code,'
      'precipitation_probability_max,wind_speed_10m_max,wind_direction_10m_dominant'
      '&hourly=temperature_2m,weather_code,precipitation_probability,'
      'wind_speed_10m,relative_humidity_2m'
      '&timezone=auto'
      '&forecast_days=7',
    );
    final http.Response response = await _client.get(url);
    if (response.statusCode == 200) {
      final Map<String, dynamic> data =
          jsonDecode(response.body) as Map<String, dynamic>;
      return _parseDailyForecast(data);
    }
    throw Exception('Failed to fetch forecast');
  }

  Future<AtmosphericMetrics> fetchAtmosphericMetrics(double lat, double lon) async {
    if (useMockData) {
      return _mockAtmosphericMetrics();
    }
    final Uri url = Uri.parse(
      '$_baseUrl/forecast'
      '?latitude=$lat'
      '&longitude=$lon'
      '&current=relative_humidity_2m,wind_speed_10m,wind_direction_10m,'
      'surface_pressure'
      '&daily=sunrise,sunset,uv_index_max'
      '&timezone=auto',
    );
    final http.Response response = await _client.get(url);
    if (response.statusCode == 200) {
      final Map<String, dynamic> data =
          jsonDecode(response.body) as Map<String, dynamic>;
      return _parseMetrics(data);
    }
    throw Exception('Failed to fetch metrics');
  }

  Future<List<CityLocation>> searchCities(String query) async {
    final String encodedQuery = Uri.encodeQueryComponent(query);
    final Uri url = Uri.parse(
      'https://geocoding-api.open-meteo.com/v1/search'
      '?name=$encodedQuery'
      '&count=10'
      '&language=en'
      '&format=json',
    );
    final http.Response response = await _client.get(url);
    if (response.statusCode == 200) {
      final Map<String, dynamic> data =
          jsonDecode(response.body) as Map<String, dynamic>;
      return _parseCityResults(data);
    }
    throw Exception('Failed to search cities');
  }

  CurrentWeather _parseCurrentWeather(
      Map<String, dynamic> data, double lat, double lon) {
    final Map<String, dynamic> current =
        data['current'] as Map<String, dynamic>? ?? <String, dynamic>{};
    final Map<String, dynamic> daily =
        data['daily'] as Map<String, dynamic>? ?? <String, dynamic>{};

    final double temperature =
        (current['temperature_2m'] as num?)?.toDouble() ?? 0.0;
    final double apparentTemp =
        (current['apparent_temperature'] as num?)?.toDouble() ?? 0.0;
    final int weatherCode = current['weather_code'] as int? ?? 0;
    final int humidity = current['relative_humidity_2m'] as int? ?? 0;
    final double windSpeed =
        (current['wind_speed_10m'] as num?)?.toDouble() ?? 0.0;
    final double windDirection =
        (current['wind_direction_10m'] as num?)?.toDouble() ?? 0.0;
    final double pressure =
        (current['surface_pressure'] as num?)?.toDouble() ?? 0.0;

    final List<dynamic> sunriseList =
        daily['sunrise'] as List<dynamic>? ?? <dynamic>[];
    final List<dynamic> sunsetList =
        daily['sunset'] as List<dynamic>? ?? <dynamic>[];
    final List<dynamic> uvList =
        daily['uv_index_max'] as List<dynamic>? ?? <dynamic>[];

    final DateTime sunriseTime = sunriseList.isNotEmpty
        ? DateTime.tryParse(sunriseList[0] as String? ?? '') ?? DateTime.now()
        : DateTime.now();
    final DateTime sunsetTime = sunsetList.isNotEmpty
        ? DateTime.tryParse(sunsetList[0] as String? ?? '') ?? DateTime.now()
        : DateTime.now();
    final double uvIndex = uvList.isNotEmpty
        ? (uvList[0] as num?)?.toDouble() ?? 0.0
        : 0.0;

    final WeatherCondition condition = _mapWeatherCode(weatherCode);
    final String conditionLabel = _weatherCodeLabel(weatherCode);
    final SunCycle sunCycle = _computeSunCycle(
      DateTime.now(),
      sunriseTime,
      sunsetTime,
    );

    final String windDir = _degreesToCardinal(windDirection);

    final String tzIdentifier =
        data['timezone'] as String? ?? '';

    final AtmosphericMetrics metrics = AtmosphericMetrics(
      airQualityIndex: 0,
      humidity: humidity,
      windSpeed: windSpeed,
      windDirection: windDir,
      windDegree: windDirection,
      uvIndex: uvIndex,
      visibilityKm: 10.0,
      pressureHpa: pressure,
      sunriseTime: sunriseTime,
      sunsetTime: sunsetTime,
    );

    return CurrentWeather(
      temperature: temperature,
      feelsLike: apparentTemp,
      condition: condition,
      conditionLabel: conditionLabel,
      location: CityLocation(
        id: '${lat}_$lon',
        name: '',
        country: '',
        latitude: lat,
        longitude: lon,
        timezone: tzIdentifier,
      ),
      sunCycle: sunCycle,
      metrics: metrics,
    );
  }

  List<DailyForecast> _parseDailyForecast(Map<String, dynamic> data) {
    final Map<String, dynamic> daily =
        data['daily'] as Map<String, dynamic>? ?? <String, dynamic>{};
    final Map<String, dynamic> hourly =
        data['hourly'] as Map<String, dynamic>? ?? <String, dynamic>{};

    final List<dynamic> dates =
        daily['time'] as List<dynamic>? ?? <dynamic>[];
    final List<dynamic> maxTemps =
        daily['temperature_2m_max'] as List<dynamic>? ?? <dynamic>[];
    final List<dynamic> minTemps =
        daily['temperature_2m_min'] as List<dynamic>? ?? <dynamic>[];
    final List<dynamic> weatherCodes =
        daily['weather_code'] as List<dynamic>? ?? <dynamic>[];
    final List<dynamic> precipChance =
        daily['precipitation_probability_max'] as List<dynamic>? ?? <dynamic>[];
    final List<dynamic> windSpeeds =
        daily['wind_speed_10m_max'] as List<dynamic>? ?? <dynamic>[];
    final List<dynamic> windDirs =
        daily['wind_direction_10m_dominant'] as List<dynamic>? ?? <dynamic>[];

    final List<dynamic> hourlyTimes =
        hourly['time'] as List<dynamic>? ?? <dynamic>[];
    final List<dynamic> hourlyTemps =
        hourly['temperature_2m'] as List<dynamic>? ?? <dynamic>[];
    final List<dynamic> hourlyWeatherCodes =
        hourly['weather_code'] as List<dynamic>? ?? <dynamic>[];
    final List<dynamic> hourlyPrecip =
        hourly['precipitation_probability'] as List<dynamic>? ?? <dynamic>[];
    final List<dynamic> hourlyWind =
        hourly['wind_speed_10m'] as List<dynamic>? ?? <dynamic>[];
    final List<dynamic> hourlyHumidity =
        hourly['relative_humidity_2m'] as List<dynamic>? ?? <dynamic>[];

    final List<DailyForecast> forecasts = <DailyForecast>[];

    for (int i = 0; i < dates.length; i++) {
      final DateTime date =
          DateTime.tryParse(dates[i] as String? ?? '') ?? DateTime.now();
      final double high =
          (maxTemps.length > i) ? (maxTemps[i] as num?)?.toDouble() ?? 0.0 : 0.0;
      final double low =
          (minTemps.length > i) ? (minTemps[i] as num?)?.toDouble() ?? 0.0 : 0.0;
      final int code =
          (weatherCodes.length > i) ? weatherCodes[i] as int? ?? 0 : 0;
      final double precip = (precipChance.length > i)
          ? ((precipChance[i] as num?)?.toDouble() ?? 0.0) / 100.0
          : 0.0;
      final double wind = (windSpeeds.length > i)
          ? (windSpeeds[i] as num?)?.toDouble() ?? 0.0
          : 0.0;
      final double windDeg = (windDirs.length > i)
          ? (windDirs[i] as num?)?.toDouble() ?? 0.0
          : 0.0;

      final String datePrefix = dates[i] as String? ?? '';
      final List<HourlyData> hourlyForDay = <HourlyData>[];

      for (int h = 0; h < hourlyTimes.length; h++) {
        final String hourTimeStr = hourlyTimes[h] as String? ?? '';
        if (hourTimeStr.startsWith(datePrefix)) {
          hourlyForDay.add(HourlyData(
            time: DateTime.tryParse(hourTimeStr) ?? DateTime.now(),
            temperature: (hourlyTemps.length > h)
                ? (hourlyTemps[h] as num?)?.toDouble() ?? 0.0
                : 0.0,
            condition: (hourlyWeatherCodes.length > h)
                ? _mapWeatherCode(hourlyWeatherCodes[h] as int? ?? 0)
                : WeatherCondition.unknown,
            precipitation: (hourlyPrecip.length > h)
                ? ((hourlyPrecip[h] as num?)?.toDouble() ?? 0.0) / 100.0
                : 0.0,
            windSpeed: (hourlyWind.length > h)
                ? (hourlyWind[h] as num?)?.toDouble() ?? 0.0
                : 0.0,
            humidity: (hourlyHumidity.length > h)
                ? hourlyHumidity[h] as int? ?? 0
                : 0,
          ));
        }
      }

      forecasts.add(DailyForecast(
        date: date,
        highTemp: high,
        lowTemp: low,
        condition: _mapWeatherCode(code),
        precipitationChance: precip,
        windSpeed: wind,
        windDirection: _degreesToCardinal(windDeg),
        hourlyData: hourlyForDay,
      ));
    }

    return forecasts;
  }

  AtmosphericMetrics _parseMetrics(Map<String, dynamic> data) {
    final Map<String, dynamic> current =
        data['current'] as Map<String, dynamic>? ?? <String, dynamic>{};
    final Map<String, dynamic> daily =
        data['daily'] as Map<String, dynamic>? ?? <String, dynamic>{};

    final int humidity = current['relative_humidity_2m'] as int? ?? 0;
    final double windSpeed =
        (current['wind_speed_10m'] as num?)?.toDouble() ?? 0.0;
    final double windDeg =
        (current['wind_direction_10m'] as num?)?.toDouble() ?? 0.0;
    final double pressure =
        (current['surface_pressure'] as num?)?.toDouble() ?? 0.0;

    final List<dynamic> sunriseList =
        daily['sunrise'] as List<dynamic>? ?? <dynamic>[];
    final List<dynamic> sunsetList =
        daily['sunset'] as List<dynamic>? ?? <dynamic>[];
    final List<dynamic> uvList =
        daily['uv_index_max'] as List<dynamic>? ?? <dynamic>[];

    final DateTime sunriseTime = sunriseList.isNotEmpty
        ? DateTime.tryParse(sunriseList[0] as String? ?? '') ?? DateTime.now()
        : DateTime.now();
    final DateTime sunsetTime = sunsetList.isNotEmpty
        ? DateTime.tryParse(sunsetList[0] as String? ?? '') ?? DateTime.now()
        : DateTime.now();
    final double uvIndex = uvList.isNotEmpty
        ? (uvList[0] as num?)?.toDouble() ?? 0.0
        : 0.0;

    return AtmosphericMetrics(
      airQualityIndex: 0,
      humidity: humidity,
      windSpeed: windSpeed,
      windDirection: _degreesToCardinal(windDeg),
      windDegree: windDeg,
      uvIndex: uvIndex,
      visibilityKm: 10.0,
      pressureHpa: pressure,
      sunriseTime: sunriseTime,
      sunsetTime: sunsetTime,
    );
  }

  List<CityLocation> _parseCityResults(Map<String, dynamic> data) {
    final List<dynamic>? results = data['results'] as List<dynamic>?;
    if (results == null) return <CityLocation>[];
    return results.map((dynamic e) {
      final Map<String, dynamic> item = e as Map<String, dynamic>;
      return CityLocation(
        id: (item['id'] ?? '').toString(),
        name: item['name'] as String? ?? '',
        country: item['country'] as String? ?? '',
        latitude: (item['latitude'] as num?)?.toDouble() ?? 0.0,
        longitude: (item['longitude'] as num?)?.toDouble() ?? 0.0,
        timezone: item['timezone'] as String? ?? '',
      );
    }).toList();
  }

  WeatherCondition _mapWeatherCode(int code) {
    if (code == 0) return WeatherCondition.sunny;
    if (code == 1) return WeatherCondition.sunny;
    if (code == 2) return WeatherCondition.partlyCloudy;
    if (code == 3) return WeatherCondition.cloudy;
    if (code >= 45 && code <= 48) return WeatherCondition.fog;
    if (code >= 51 && code <= 55) return WeatherCondition.rainy;
    if (code >= 56 && code <= 57) return WeatherCondition.rainy;
    if (code >= 61 && code <= 63) return WeatherCondition.rainy;
    if (code >= 65 && code <= 67) return WeatherCondition.heavyRain;
    if (code >= 71 && code <= 73) return WeatherCondition.snow;
    if (code >= 75 && code <= 77) return WeatherCondition.heavySnow;
    if (code >= 80 && code <= 82) return WeatherCondition.rainy;
    if (code >= 85 && code <= 86) return WeatherCondition.snow;
    if (code >= 95 && code <= 99) return WeatherCondition.thunderstorm;
    return WeatherCondition.unknown;
  }

  String _weatherCodeLabel(int code) {
    if (code == 0) return 'Clear Sky';
    if (code == 1) return 'Mainly Clear';
    if (code == 2) return 'Partly Cloudy';
    if (code == 3) return 'Overcast';
    if (code == 45) return 'Fog';
    if (code == 48) return 'Depositing Rime Fog';
    if (code == 51) return 'Light Drizzle';
    if (code == 53) return 'Moderate Drizzle';
    if (code == 55) return 'Dense Drizzle';
    if (code == 56) return 'Light Freezing Drizzle';
    if (code == 57) return 'Dense Freezing Drizzle';
    if (code == 61) return 'Slight Rain';
    if (code == 63) return 'Moderate Rain';
    if (code == 65) return 'Heavy Rain';
    if (code == 66) return 'Light Freezing Rain';
    if (code == 67) return 'Heavy Freezing Rain';
    if (code == 71) return 'Slight Snowfall';
    if (code == 73) return 'Moderate Snowfall';
    if (code == 75) return 'Heavy Snowfall';
    if (code == 77) return 'Snow Grains';
    if (code == 80) return 'Slight Rain Showers';
    if (code == 81) return 'Moderate Rain Showers';
    if (code == 82) return 'Violent Rain Showers';
    if (code == 85) return 'Slight Snow Showers';
    if (code == 86) return 'Heavy Snow Showers';
    if (code == 95) return 'Thunderstorm';
    if (code == 96) return 'Thunderstorm with Slight Hail';
    if (code == 99) return 'Thunderstorm with Heavy Hail';
    return 'Unknown';
  }

  SunCycle _computeSunCycle(
      DateTime now, DateTime sunrise, DateTime sunset) {
    final int nowMin = now.hour * 60 + now.minute;
    final int sunriseMin = sunrise.hour * 60 + sunrise.minute;
    final int sunsetMin = sunset.hour * 60 + sunset.minute;

    final int dawnStart = sunriseMin - 30;
    final int goldenMorningEnd = sunriseMin + 60;
    final int goldenEveningStart = sunsetMin - 60;
    final int duskEnd = sunsetMin + 30;
    final int twilightEnd = sunsetMin + 90;

    if (nowMin < dawnStart) return SunCycle.night;
    if (nowMin < sunriseMin) return SunCycle.dawn;
    if (nowMin < goldenMorningEnd) return SunCycle.goldenHour;
    if (nowMin < goldenEveningStart) return SunCycle.daylight;
    if (nowMin < sunsetMin) return SunCycle.goldenHour;
    if (nowMin < duskEnd) return SunCycle.dusk;
    if (nowMin < twilightEnd) return SunCycle.twilight;
    return SunCycle.night;
  }

  String _degreesToCardinal(double degrees) {
    const List<String> directions = <String>[
      'N', 'NNE', 'NE', 'ENE',
      'E', 'ESE', 'SE', 'SSE',
      'S', 'SSW', 'SW', 'WSW',
      'W', 'WNW', 'NW', 'NNW',
    ];
    final int index = ((degrees % 360) / 22.5 + 0.5).floor() % 16;
    return directions[index];
  }

  // --- Mock Data Methods ---

  CurrentWeather _mockCurrentWeather(double lat, double lon) {
    final DateTime now = DateTime.now();
    final DateTime sunrise = DateTime(now.year, now.month, now.day, 6, 12);
    final DateTime sunset = DateTime(now.year, now.month, now.day, 18, 45);

    final AtmosphericMetrics metrics = AtmosphericMetrics(
      airQualityIndex: 45,
      humidity: 65,
      windSpeed: 12.0,
      windDirection: 'SE',
      windDegree: 135.0,
      uvIndex: 6.0,
      visibilityKm: 15.0,
      pressureHpa: 1013.0,
      sunriseTime: sunrise,
      sunsetTime: sunset,
    );

    return CurrentWeather(
      temperature: 28.0,
      feelsLike: 31.0,
      condition: WeatherCondition.sunny,
      conditionLabel: 'Clear Sky',
      location: CityLocation(
        id: '${lat}_$lon',
        name: 'Shanghai',
        country: 'China',
        latitude: lat,
        longitude: lon,
        timezone: 'Asia/Shanghai',
      ),
      sunCycle: _computeSunCycle(now, sunrise, sunset),
      metrics: metrics,
    );
  }

  List<HourlyData> _mockHourlyForecast() {
    final DateTime now = DateTime.now();
    final DateTime baseHour = DateTime(now.year, now.month, now.day, now.hour);
    final List<HourlyData> hourly = <HourlyData>[];

    // Temperature curve: peaks around 14:00, low around 05:00
    final List<double> tempPattern = <double>[
      26.0, 25.5, 25.0, 25.0, 25.5, 26.0, 27.0, 28.0,
      29.0, 30.0, 31.0, 31.5, 32.0, 32.0, 31.5, 31.0,
      30.0, 29.0, 28.0, 27.5, 27.0, 26.5, 26.0, 25.5,
    ];

    final List<WeatherCondition> condPattern = <WeatherCondition>[
      WeatherCondition.sunny, WeatherCondition.sunny, WeatherCondition.sunny,
      WeatherCondition.sunny, WeatherCondition.sunny, WeatherCondition.sunny,
      WeatherCondition.sunny, WeatherCondition.sunny, WeatherCondition.sunny,
      WeatherCondition.sunny, WeatherCondition.partlyCloudy, WeatherCondition.partlyCloudy,
      WeatherCondition.partlyCloudy, WeatherCondition.sunny, WeatherCondition.sunny,
      WeatherCondition.sunny, WeatherCondition.sunny, WeatherCondition.sunny,
      WeatherCondition.sunny, WeatherCondition.sunny, WeatherCondition.sunny,
      WeatherCondition.sunny, WeatherCondition.sunny, WeatherCondition.sunny,
    ];

    for (int i = 0; i < 24; i++) {
      final int hourOffset = i;
      final int patternIdx = (baseHour.hour + i) % 24;
      hourly.add(HourlyData(
        time: baseHour.add(Duration(hours: hourOffset)),
        temperature: tempPattern[patternIdx],
        condition: condPattern[patternIdx],
        precipitation: patternIdx >= 10 && patternIdx <= 12 ? 0.1 : 0.0,
        windSpeed: 8.0 + (patternIdx % 5) * 2.0,
        humidity: 55 + (patternIdx % 8) * 3,
      ));
    }

    return hourly;
  }

  List<DailyForecast> _mockSevenDayForecast() {
    final DateTime today = DateTime.now();
    final List<Map<String, dynamic>> dayConfigs = <Map<String, dynamic>>[
      <String, dynamic>{'high': 32.0, 'low': 25.0, 'cond': WeatherCondition.sunny, 'precip': 0.05, 'wind': 12.0, 'dir': 'SE'},
      <String, dynamic>{'high': 31.0, 'low': 24.0, 'cond': WeatherCondition.partlyCloudy, 'precip': 0.15, 'wind': 14.0, 'dir': 'S'},
      <String, dynamic>{'high': 29.0, 'low': 23.0, 'cond': WeatherCondition.cloudy, 'precip': 0.35, 'wind': 18.0, 'dir': 'SW'},
      <String, dynamic>{'high': 27.0, 'low': 22.0, 'cond': WeatherCondition.rainy, 'precip': 0.70, 'wind': 22.0, 'dir': 'W'},
      <String, dynamic>{'high': 28.0, 'low': 21.0, 'cond': WeatherCondition.rainy, 'precip': 0.55, 'wind': 16.0, 'dir': 'NW'},
      <String, dynamic>{'high': 30.0, 'low': 23.0, 'cond': WeatherCondition.partlyCloudy, 'precip': 0.10, 'wind': 10.0, 'dir': 'N'},
      <String, dynamic>{'high': 33.0, 'low': 25.0, 'cond': WeatherCondition.sunny, 'precip': 0.02, 'wind': 8.0, 'dir': 'NE'},
    ];

    final List<DailyForecast> forecasts = <DailyForecast>[];

    for (int i = 0; i < dayConfigs.length; i++) {
      final Map<String, dynamic> cfg = dayConfigs[i];
      final DateTime date = DateTime(today.year, today.month, today.day + i);
      final double high = cfg['high'] as double;
      final double low = cfg['low'] as double;

      // Generate hourly data for each day
      final List<HourlyData> hourlyForDay = <HourlyData>[];
      for (int h = 0; h < 24; h++) {
        final double fraction = h / 23.0;
        // Simple temperature curve: low at 5am, high at 14:00
        double temp;
        if (h <= 5) {
          temp = low + (high - low) * 0.1;
        } else if (h <= 14) {
          temp = low + (high - low) * ((h - 5) / 9.0);
        } else {
          temp = high - (high - low) * ((h - 14) / 10.0);
        }

        hourlyForDay.add(HourlyData(
          time: DateTime(date.year, date.month, date.day, h),
          temperature: double.parse(temp.toStringAsFixed(1)),
          condition: cfg['cond'] as WeatherCondition,
          precipitation: (cfg['precip'] as double) * (h >= 12 && h <= 16 ? 1.5 : 0.5),
          windSpeed: (cfg['wind'] as double) + (h % 3) * 1.5,
          humidity: 50 + (h % 10) * 3,
        ));
      }

      forecasts.add(DailyForecast(
        date: date,
        highTemp: high,
        lowTemp: low,
        condition: cfg['cond'] as WeatherCondition,
        precipitationChance: cfg['precip'] as double,
        windSpeed: cfg['wind'] as double,
        windDirection: cfg['dir'] as String,
        hourlyData: hourlyForDay,
      ));
    }

    return forecasts;
  }

  AtmosphericMetrics _mockAtmosphericMetrics() {
    final DateTime now = DateTime.now();
    return AtmosphericMetrics(
      airQualityIndex: 45,
      humidity: 65,
      windSpeed: 12.0,
      windDirection: 'SE',
      windDegree: 135.0,
      uvIndex: 6.0,
      visibilityKm: 15.0,
      pressureHpa: 1013.0,
      sunriseTime: DateTime(now.year, now.month, now.day, 6, 12),
      sunsetTime: DateTime(now.year, now.month, now.day, 18, 45),
    );
  }

  void dispose() {
    _client.close();
  }
}