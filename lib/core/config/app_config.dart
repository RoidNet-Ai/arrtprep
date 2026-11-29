/// Central app configuration. All app-wide values flow through here;
/// nothing is hardcoded in widgets.
class AppConfig {
  AppConfig._();

  // Identity
  static const String packageName = 'com.roidnet.arrtprep';
  static const String packageSuffix = 'arrtprep';
  static const String appName = 'ARRT Prep';
  static const String storeTitle = 'ARRT Prep: Radiography Practice Test 2026';
  static const String developerName = 'RoidNet';

  // Monetization: AdMob banner on Home and Practice.
  /// Free tier: full mock exams per day. Applies only when billing is
  /// configured (RevenueCat keys passed at build time).
  static const int freeMocksPerDay = 1;
  static const bool adsEnabled = true; // banner only; IDs in core/ads/ad_config.dart
  static const bool iapEnabled = true;

  // Links (all external links carry UTM tracking).
  static const String website =
      'https://roidnet.com/?utm_source=$packageSuffix';
  static const String whatsapp =
      'https://wa.me/905417121571?utm_source=$packageSuffix';
  static const String playStoreUrl =
      'https://play.google.com/store/apps/details?id=$packageName&utm_source=$packageSuffix';

  // Exam rules
  static const double passScore = 0.7; // ARRT uses a scaled score of 75 to pass; we train to 70%+
  static const int examTimePerQuestionSec = 69; // ARRT radiography: 200 questions in 230 minutes

  // Daily goal options (questions/day)
  static const List<int> dailyGoalOptions = [10, 20, 30];
  static const int defaultDailyGoal = 20;
}
