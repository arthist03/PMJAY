enum SearchMode {
  normal,
  smart,  // Combined AI Selector (procedure + disease together)
}


class SmartSearchResult {
  final PackageResult? mainPackage;
  final PackageResult? autoImplant;
  final List<PackageResult> compatibleImplants;
  final List<PackageResult> compatibleStratifications;
  final List<PackageResult> suggestedAddons;
  final List<String> blockedRules;
  final String doctorReasoning;
  final List<RawPackage> rawPackages;
  final String approvalLikelihood; // HIGH, MEDIUM, LOW, REJECTED

  SmartSearchResult({
    this.mainPackage,
    this.autoImplant,
    this.compatibleImplants = const [],
    this.compatibleStratifications = const [],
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
        compatibleImplants: (json['compatible_implants'] as List<dynamic>?)
            ?.map((e) => PackageResult.fromJson(e))
            .toList() ??
          [],
        compatibleStratifications: (json['compatible_stratifications'] as List<dynamic>?)
            ?.map((e) => PackageResult.fromJson(e))
            .toList() ??
          [],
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
  final bool isStratification;
  final String? medicalReason;
  final String? implantType; // e.g., "BARE METAL", "DRUG ELUTING", etc.
  final int? maxQuantity; // Max quantity allowed for implant
  final String source; // 'maa' or 'pmjay'

  PackageResult({
    required this.packageCode,
    required this.packageName,
    required this.rate,
    required this.speciality,
    required this.category,
    this.isMain = false,
    this.isAddon = false,
    this.isImplant = false,
    this.isStratification = false,
    this.medicalReason,
    this.implantType,
    this.maxQuantity,
    this.source = 'maa',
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
      isStratification: json['is_stratification'] ?? false,
      medicalReason: json['medical_reason'],
      implantType: json['implant_type'],
      maxQuantity: json['max_quantity'] != null
          ? (json['max_quantity'] as num).toInt()
          : null,
      source: json['source'] ?? 'maa',
    );
  }

  /// Create a copy with modified fields
  PackageResult copyWith({
    String? packageCode,
    String? packageName,
    double? rate,
    String? speciality,
    String? category,
    bool? isMain,
    bool? isAddon,
    bool? isImplant,
    bool? isStratification,
    String? medicalReason,
    String? implantType,
    int? maxQuantity,
    String? source,
  }) {
    return PackageResult(
      packageCode: packageCode ?? this.packageCode,
      packageName: packageName ?? this.packageName,
      rate: rate ?? this.rate,
      speciality: speciality ?? this.speciality,
      category: category ?? this.category,
      isMain: isMain ?? this.isMain,
      isAddon: isAddon ?? this.isAddon,
      isImplant: isImplant ?? this.isImplant,
      isStratification: isStratification ?? this.isStratification,
      medicalReason: medicalReason ?? this.medicalReason,
      implantType: implantType ?? this.implantType,
      maxQuantity: maxQuantity ?? this.maxQuantity,
      source: source ?? this.source,
    );
  }
}

class RawPackage {
  final String code;
  final String name;
  final num rate;
  final String speciality;
  final String source; // 'maa' or 'pmjay'

  RawPackage({
    required this.code,
    required this.name,
    required this.rate,
    required this.speciality,
    this.source = 'maa',
  });

  factory RawPackage.fromJson(Map<String, dynamic> json) {
    return RawPackage(
      code: json['code'] ?? '',
      name: json['name'] ?? '',
      rate: json['rate'] ?? 0,
      speciality: json['speciality'] ?? '',
      source: json['source'] ?? 'maa',
    );
  }
}
