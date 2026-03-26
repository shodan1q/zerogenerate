enum WeatherCondition {
  sunny,
  cloudy,
  partlyCloudy,
  rainy,
  heavyRain,
  thunderstorm,
  snow,
  heavySnow,
  fog,
  haze,
  windy,
  unknown,
}

enum SunCycle {
  dawn,
  goldenHour,
  daylight,
  dusk,
  twilight,
  night,
}

class CityLocation {
  final String id;
  final String name;
  final String country;
  final double latitude;
  final double longitude;
  final String timezone;

  CityLocation({
    required this.id,
    required this.name,
    required this.country,
    required this.latitude,
    required this.longitude,
    required this.timezone,
  });

  factory CityLocation.fromJson(Map<String, dynamic> json) {
    return CityLocation(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      country: json['country'] as String? ?? '',
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0.0,
      timezone: json['timezone'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'country': country,
      'latitude': latitude,
      'longitude': longitude,
      'timezone': timezone,
    };
  }
}

class HourlyData {
  final DateTime time;
  final double temperature;
  final WeatherCondition condition;
  final double precipitation;
  final double windSpeed;
  final int humidity;

  HourlyData({
    required this.time,
    required this.temperature,
    required this.condition,
    required this.precipitation,
    required this.windSpeed,
    required this.humidity,
  });

  factory HourlyData.fromJson(Map<String, dynamic> json) {
    return HourlyData(
      time: DateTime.tryParse(json['time'] as String? ?? '') ?? DateTime.now(),
      temperature: (json['temperature'] as num?)?.toDouble() ?? 0.0,
      condition: WeatherCondition.values.firstWhere(
        (e) => e.name == (json['condition'] as String? ?? ''),
        orElse: () => WeatherCondition.unknown,
      ),
      precipitation: (json['precipitation'] as num?)?.toDouble() ?? 0.0,
      windSpeed: (json['windSpeed'] as num?)?.toDouble() ?? 0.0,
      humidity: json['humidity'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'time': time.toIso8601String(),
      'temperature': temperature,
      'condition': condition.name,
      'precipitation': precipitation,
      'windSpeed': windSpeed,
      'humidity': humidity,
    };
  }
}

class DailyForecast {
  final DateTime date;
  final double highTemp;
  final double lowTemp;
  final WeatherCondition condition;
  final double precipitationChance;
  final double windSpeed;
  final String windDirection;
  final List<HourlyData> hourlyData;

  DailyForecast({
    required this.date,
    required this.highTemp,
    required this.lowTemp,
    required this.condition,
    required this.precipitationChance,
    required this.windSpeed,
    required this.windDirection,
    required this.hourlyData,
  });

  factory DailyForecast.fromJson(Map<String, dynamic> json) {
    return DailyForecast(
      date: DateTime.tryParse(json['date'] as String? ?? '') ?? DateTime.now(),
      highTemp: (json['highTemp'] as num?)?.toDouble() ?? 0.0,
      lowTemp: (json['lowTemp'] as num?)?.toDouble() ?? 0.0,
      condition: WeatherCondition.values.firstWhere(
        (e) => e.name == (json['condition'] as String? ?? ''),
        orElse: () => WeatherCondition.unknown,
      ),
      precipitationChance: (json['precipitationChance'] as num?)?.toDouble() ?? 0.0,
      windSpeed: (json['windSpeed'] as num?)?.toDouble() ?? 0.0,
      windDirection: json['windDirection'] as String? ?? '',
      hourlyData: (json['hourlyData'] as List<dynamic>?)
              ?.map((e) => HourlyData.fromJson(e as Map<String, dynamic>))
              .toList() ??
          <HourlyData>[],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'date': date.toIso8601String(),
      'highTemp': highTemp,
      'lowTemp': lowTemp,
      'condition': condition.name,
      'precipitationChance': precipitationChance,
      'windSpeed': windSpeed,
      'windDirection': windDirection,
      'hourlyData': hourlyData.map((e) => e.toJson()).toList(),
    };
  }
}

class AtmosphericMetrics {
  final int airQualityIndex;
  final int humidity;
  final double windSpeed;
  final String windDirection;
  final double windDegree;
  final double uvIndex;
  final double visibilityKm;
  final double pressureHpa;
  final DateTime sunriseTime;
  final DateTime sunsetTime;

  AtmosphericMetrics({
    required this.airQualityIndex,
    required this.humidity,
    required this.windSpeed,
    required this.windDirection,
    required this.windDegree,
    required this.uvIndex,
    required this.visibilityKm,
    required this.pressureHpa,
    required this.sunriseTime,
    required this.sunsetTime,
  });

  factory AtmosphericMetrics.fromJson(Map<String, dynamic> json) {
    return AtmosphericMetrics(
      airQualityIndex: json['airQualityIndex'] as int? ?? 0,
      humidity: json['humidity'] as int? ?? 0,
      windSpeed: (json['windSpeed'] as num?)?.toDouble() ?? 0.0,
      windDirection: json['windDirection'] as String? ?? '',
      windDegree: (json['windDegree'] as num?)?.toDouble() ?? 0.0,
      uvIndex: (json['uvIndex'] as num?)?.toDouble() ?? 0.0,
      visibilityKm: (json['visibilityKm'] as num?)?.toDouble() ?? 0.0,
      pressureHpa: (json['pressureHpa'] as num?)?.toDouble() ?? 0.0,
      sunriseTime: DateTime.tryParse(json['sunriseTime'] as String? ?? '') ?? DateTime.now(),
      sunsetTime: DateTime.tryParse(json['sunsetTime'] as String? ?? '') ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'airQualityIndex': airQualityIndex,
      'humidity': humidity,
      'windSpeed': windSpeed,
      'windDirection': windDirection,
      'windDegree': windDegree,
      'uvIndex': uvIndex,
      'visibilityKm': visibilityKm,
      'pressureHpa': pressureHpa,
      'sunriseTime': sunriseTime.toIso8601String(),
      'sunsetTime': sunsetTime.toIso8601String(),
    };
  }
}

class CurrentWeather {
  final double temperature;
  final double feelsLike;
  final WeatherCondition condition;
  final String conditionLabel;
  final CityLocation location;
  final SunCycle sunCycle;
  final AtmosphericMetrics metrics;

  CurrentWeather({
    required this.temperature,
    required this.feelsLike,
    required this.condition,
    required this.conditionLabel,
    required this.location,
    required this.sunCycle,
    required this.metrics,
  });

  factory CurrentWeather.fromJson(Map<String, dynamic> json) {
    return CurrentWeather(
      temperature: (json['temperature'] as num?)?.toDouble() ?? 0.0,
      feelsLike: (json['feelsLike'] as num?)?.toDouble() ?? 0.0,
      condition: WeatherCondition.values.firstWhere(
        (e) => e.name == (json['condition'] as String? ?? ''),
        orElse: () => WeatherCondition.unknown,
      ),
      conditionLabel: json['conditionLabel'] as String? ?? '',
      location: CityLocation.fromJson(json['location'] as Map<String, dynamic>? ?? {}),
      sunCycle: SunCycle.values.firstWhere(
        (e) => e.name == (json['sunCycle'] as String? ?? ''),
        orElse: () => SunCycle.daylight,
      ),
      metrics: AtmosphericMetrics.fromJson(json['metrics'] as Map<String, dynamic>? ?? {}),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'temperature': temperature,
      'feelsLike': feelsLike,
      'condition': condition.name,
      'conditionLabel': conditionLabel,
      'location': location.toJson(),
      'sunCycle': sunCycle.name,
      'metrics': metrics.toJson(),
    };
  }
}