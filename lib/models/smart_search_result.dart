enum SearchMode {
  normal,
  smart,  // Combined AI Selector (procedure + disease together)
}

class SmartSearchResult {
  final PackageResult? mainPackage;
  final PackageResult? autoImplant;
  final List<PackageResult> suggestedAddons;
  final List<String> blockedRules;
  final String doctorReasoning;
  final List<RawPackage> rawPackages;
  final String approvalLikelihood; // HIGH, MEDIUM, LOW, REJECTED

  SmartSearchResult({
    this.mainPackage,
    this.autoImplant,
    this.suggestedAddons = const [],
    this.blockedRules = const [],
    this.doctorReasoning = '',
    this.rawPackages = const [],
    this.approvalLikelihood = '',
  });

  factory SmartSearchResult.fromJson(Map<String, dynamic> json) {
    return SmartSearchResult(
      mainPackage: json['main_package'] != null
          ? PackageResult.fromJson(json['main_package'])
          : null,
      autoImplant: json['auto_implant'] != null
          ? PackageResult.fromJson(json['auto_implant'])
          : null,
      suggestedAddons: (json['suggested_addons'] as List<dynamic>?)
              ?.map((e) => PackageResult.fromJson(e))
              .toList() ??
          [],
      blockedRules: (json['blocked_rules'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      doctorReasoning: json['doctor_reasoning'] ?? '',
      rawPackages: (json['raw_packages'] as List<dynamic>?)
              ?.map((e) => RawPackage.fromJson(e))
              .toList() ??
          [],
      approvalLikelihood: json['approval_likelihood'] ?? '',
    );
  }
}

class PackageResult {
  final String packageCode;
  final String packageName;
  final double rate;
  final String speciality;
  final String category;
  final bool isMain;
  final bool isAddon;
  final bool isImplant;
  final String? medicalReason;

  PackageResult({
    required this.packageCode,
    required this.packageName,
    required this.rate,
    required this.speciality,
    required this.category,
    this.isMain = false,
    this.isAddon = false,
    this.isImplant = false,
    this.medicalReason,
  });

  factory PackageResult.fromJson(Map<String, dynamic> json) {
    return PackageResult(
      packageCode: json['package_code'] ?? '',
      packageName: json['package_name'] ?? '',
      rate: (json['rate'] as num?)?.toDouble() ?? 0.0,
      speciality: json['speciality'] ?? '',
      category: json['category'] ?? '',
      isMain: json['is_main'] ?? false,
      isAddon: json['is_addon'] ?? false,
      isImplant: json['is_implant'] ?? false,
      medicalReason: json['medical_reason'],
    );
  }
}

class RawPackage {
  final String code;
  final String name;
  final num rate;
  final String speciality;

  RawPackage({
    required this.code,
    required this.name,
    required this.rate,
    required this.speciality,
  });

  factory RawPackage.fromJson(Map<String, dynamic> json) {
    return RawPackage(
      code: json['code'] ?? '',
      name: json['name'] ?? '',
      rate: json['rate'] ?? 0,
      speciality: json['speciality'] ?? '',
    );
  }
}
