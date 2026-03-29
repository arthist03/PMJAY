class AppConfig {
  /// The base URL for all AI Search and Interactive Search services.
  static const String baseUrl = 'https://alignment-facilities-holly-awesome.trycloudflare.com'; // Cloudflare tunnel
  /// Institution Branding
  static const String developedBy = 'Developed by Team MediPackages';
  static const String institutionName = 'AIIMS Jodhpur';

  /// Feature Flags / Limits
  static const bool enableAiUsageTracking = true;
  static const int defaultAiLimit = 100;

  /// Private constructor to prevent instantiation
  AppConfig._();
}
