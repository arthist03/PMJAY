class AppConfig {
  /// The base URL for all AI Search and Interactive Search services.
  /// Currently using Cloudflare Tunnel for connectivity.
  static const String baseUrl = 'http://10.0.2.2:8000'; // Default for emulator. Change to tunnel URL if needed.

  /// Institution Branding
  static const String developedBy = 'Developed by Team MediPackages';
  static const String institutionName = 'AIIMS Jodhpur';

  /// Feature Flags / Limits
  static const bool enableAiUsageTracking = true;
  static const int defaultAiLimit = 100;

  /// Private constructor to prevent instantiation
  AppConfig._();
}
