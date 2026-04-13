class AppConfig {
  /// The base URL for all AI Search and Interactive Search services.
  static const String baseUrl = 'https://medipackages.vercel.app'; // Cloudflare tunnel
  /// Institution Branding
  static const String developedBy = 'Developed by Team AIIMS Jodhpur';
  static const String institutionName = 'AIIMS Jodhpur';

  /// Feature Flags / Limits
  static const bool enableAiUsageTracking = true;
  static const int defaultAiLimit = 100000;

  /// Private constructor to prevent instantiation
  AppConfig._();
}
