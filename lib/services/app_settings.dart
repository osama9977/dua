import 'package:shared_preferences/shared_preferences.dart';

class AppSettings {
  static const String _loveBadgeVisibilityKey = 'love_badge_visibility';
  static const String _appBarTextsVisibilityKey = 'appbar_texts_visibility';
  static const String _statisticsBottomBarVisibilityKey = 'statistics_bottom_bar_visibility';
  static const String _notificationsEnabledKey = 'notifications_enabled';
  static const String _fridayNotificationsEnabledKey = 'friday_notifications_enabled';

  // Singleton pattern
  static AppSettings? _instance;
  static AppSettings get instance => _instance ??= AppSettings._();
  AppSettings._();

  late SharedPreferences _prefs;

  // Initialize SharedPreferences
  Future<void> initialize() async {
    _prefs = await SharedPreferences.getInstance();
  }

  // Love Badge Visibility Settings
  bool get isLoveBadgeVisible => _prefs.getBool(_loveBadgeVisibilityKey) ?? true;
  
  Future<void> setLoveBadgeVisibility(bool isVisible) async {
    await _prefs.setBool(_loveBadgeVisibilityKey, isVisible);
  }

  // AppBar Texts Visibility Settings (النصوص التي تظهر أسفل AppBar في صفحة إضافة شخص)
  bool get areAppBarTextsVisible => _prefs.getBool(_appBarTextsVisibilityKey) ?? true;
  
  Future<void> setAppBarTextsVisibility(bool isVisible) async {
    await _prefs.setBool(_appBarTextsVisibilityKey, isVisible);
  }

  // Statistics Bottom Bar Visibility Settings (الشريط السفلي في صفحة الإحصائيات)
  bool get isStatisticsBottomBarVisible => _prefs.getBool(_statisticsBottomBarVisibilityKey) ?? true;
  
  Future<void> setStatisticsBottomBarVisibility(bool isVisible) async {
    await _prefs.setBool(_statisticsBottomBarVisibilityKey, isVisible);
  }

  // General Notifications Settings
  bool get areNotificationsEnabled => _prefs.getBool(_notificationsEnabledKey) ?? true;
  
  Future<void> setNotificationsEnabled(bool isEnabled) async {
    await _prefs.setBool(_notificationsEnabledKey, isEnabled);
  }

  // Friday Notifications Settings
  bool get areFridayNotificationsEnabled => _prefs.getBool(_fridayNotificationsEnabledKey) ?? true;
  
  Future<void> setFridayNotificationsEnabled(bool isEnabled) async {
    await _prefs.setBool(_fridayNotificationsEnabledKey, isEnabled);
  }

  // Reset all settings to default
  Future<void> resetToDefaults() async {
    await _prefs.setBool(_loveBadgeVisibilityKey, true);
    await _prefs.setBool(_appBarTextsVisibilityKey, true);
    await _prefs.setBool(_statisticsBottomBarVisibilityKey, true);
    await _prefs.setBool(_notificationsEnabledKey, true);
    await _prefs.setBool(_fridayNotificationsEnabledKey, true);
  }
}
