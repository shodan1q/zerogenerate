class UserSettings {
  final String locale;
  final String currencySymbol;
  final String themeMode;
  final String lastOpenedDate;

  UserSettings({
    this.locale = 'zh',
    this.currencySymbol = '\u00a5',
    this.themeMode = 'dark',
    this.lastOpenedDate = '',
  });

  UserSettings copyWith({
    String? locale,
    String? currencySymbol,
    String? themeMode,
    String? lastOpenedDate,
  }) {
    return UserSettings(
      locale: locale ?? this.locale,
      currencySymbol: currencySymbol ?? this.currencySymbol,
      themeMode: themeMode ?? this.themeMode,
      lastOpenedDate: lastOpenedDate ?? this.lastOpenedDate,
    );
  }

  static const String keyLocale = 'user_locale';
  static const String keyCurrency = 'user_currency';
  static const String keyThemeMode = 'user_theme_mode';
  static const String keyLastOpened = 'user_last_opened';
}
