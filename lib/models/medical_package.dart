class MedicalPackage {
  static final RegExp _docSplitRegExp = RegExp('\n|;');
  static final RegExp _whitespaceRegExp = RegExp(r'\s+');
  static final RegExp _leadingCharRegExp = RegExp(r'^[^a-zA-Z0-9\(\[\{<"' "'" r']+');

  final String srNo;
  final String packageCategory;
  final String speciality;
  final String specialityName;
  final String shortName;        // Robotic: SHORT NAME
  final num lityCode;            // Robotic: LTIY CODE
  final String packageCode;
  final String packageName;
  final num rate;
  final String govtReserve;
  final String implant;
  final String packageStratification;
  final String preAuthDocument;
  final String claimDocument;
  final String preauthRequired;     // "Yes" / "No" / ""
  final String isApplicableInState; // "Yes" / "No" / ""
  final double rfPercentage;        // e.g. 0.0, 5.0
  final String packageList; // 'Standard' or 'Robotic'
  final String searchTerm; // Search term this package was found under (e.g. 'Sepsis')

  String? _searchableTargetLower;
  String get searchableTargetLower {
    return _searchableTargetLower ??= '$packageName $packageCode $speciality'.toLowerCase();
  }

  MedicalPackage({
    required this.srNo,
    required this.packageCategory,
    required this.speciality,
    this.specialityName = '',
    this.shortName = '',
    this.lityCode = 0,
    required this.packageCode,
    required this.packageName,
    required this.rate,
    required this.govtReserve,
    required this.implant,
    required this.packageStratification,
    required this.preAuthDocument,
    required this.claimDocument,
    this.preauthRequired = '',
    this.isApplicableInState = '',
    this.rfPercentage = 0.0,
    this.packageList = 'Standard',
    this.searchTerm = '',
  });

  Map<String, dynamic> toJson() {
    return {
      'SR NO': srNo,
      'PACKAGE CATEGORY': packageCategory,
      'SPECIALITY': speciality,
      'SPECIALITY NAME': specialityName,
      'SHORT NAME': shortName,
      'LTIY CODE': lityCode,
      'PACKAGE CODE': packageCode,
      'PACKAGE NAME': packageName,
      'RATE': rate,
      'GOVT RESERVE': govtReserve,
      'IMPLANT': implant,
      'PACKAGE STRATIFICATION': packageStratification,
      'PRE AUTH DOCUMENT': preAuthDocument,
      'CLAIM DOCUMENT': claimDocument,
      'PREAUTH REQUIRED': preauthRequired,
      'IS APPLICABLE IN STATE': isApplicableInState,
      'RF PERCENTAGE': rfPercentage,
      'PACKAGE_LIST': packageList,
      'SEARCH_TERM': searchTerm,
    };
  }

  factory MedicalPackage.fromJson(Map<String, dynamic> json, {String packageList = 'Standard'}) {
    // Pre-lowercase the JSON keys to avoid costly case-insensitive key scanning loops
    final lowercaseJson = <String, dynamic>{};
    json.forEach((k, v) {
      lowercaseJson[k.toLowerCase()] = v;
    });

    // Helper to find a value by testing multiple possible keys (case-insensitive)
    dynamic getValue(List<String> possibleKeys) {
      for (var key in possibleKeys) {
        if (json.containsKey(key)) return json[key];
      }
      for (var key in possibleKeys) {
        final val = lowercaseJson[key.toLowerCase()];
        if (val != null) return val;
      }
      return null;
    }

    String getString(List<String> keys, [String defaultValue = '']) {
      final val = getValue(keys);
      return val?.toString().trim() ?? defaultValue;
    }

    num getNum(List<String> keys, [num defaultValue = 0]) {
      final val = getValue(keys);
      if (val is num) return val;
      if (val is String) {
        final cleanVal = val.replaceAll(',', '').trim();
        return num.tryParse(cleanVal) ?? defaultValue;
      }
      return defaultValue;
    }

    // Normalization helper for YES/NO fields
    String normalizeBoolean(String val) {
      final upper = val.toUpperCase();
      if (['YES', 'Y', 'TRUE'].contains(upper)) return 'YES';
      if (['NO', 'N', 'FALSE'].contains(upper)) return 'NO';
      return val;
    }
    
    // Normalization helper for Implant field
    String normalizeImplant(String val) {
      final upper = val.toUpperCase();
      if (upper == 'NO IMPLANT') return val;
      return normalizeBoolean(val);
    }
    
    // Document formatting helper
    String formatDoc(String val) {
      if (val.isEmpty) return val;
      
      final rawItems = val.split(_docSplitRegExp);
      
      final cleanedItems = <String>[];
      for (var item in rawItems) {
        var cleanItem = item.replaceAll(_whitespaceRegExp, ' ').trim();
        cleanItem = cleanItem.replaceFirst(_leadingCharRegExp, '').trim();
        
        if (cleanItem.isNotEmpty) {
          cleanedItems.add(cleanItem.toUpperCase());
        }
      }
      
      if (cleanedItems.isEmpty) return val;
      return cleanedItems.join('\n');
    }

    return MedicalPackage(
      srNo: getString(['SR NO', 'SR. NO.', 'sr_no']),
      packageCategory: getString(['PACKAGE CATEGORY', 'PACKAGE TYPE', 'procedure_type']),
      speciality: getString(['SPECIALITY', 'SPECIALTY', 'Speciality', 'speciality']),
      specialityName: getString(['SPECIALITY NAME', 'SPECIALITY', 'SPECIALTY', 'Speciality', 'speciality']),
      shortName: getString(['SHORT NAME']),
      lityCode: getNum(['LTIY CODE']),
      packageCode: getString(['PACKAGE CODE', 'CODE', 'package_code']),
      packageName: getString(['PACKAGE NAME', 'Package Name', 'package_name']),
      rate: getNum(['RATE', 'Rate', 'package_amount']),
      govtReserve: normalizeBoolean(getString(['GOVT RESERVE', 'RESERVE', 'reservance'])),
      implant: normalizeImplant(getString(['IMPLANT', 'IMPLANT PACKAGE', 'Implant', 'implants'])),
      packageStratification: getString(['PACKAGE STRATIFICATION', 'STRATIFICATION PACKAGE', 'Procedure Type', 'stratification']),
      preAuthDocument: formatDoc(getString(['PRE AUTH DOCUMENT', 'pre_investigations', 'Mandatory Documents'])),
      claimDocument: formatDoc(getString(['CLAIM DOCUMENT', 'post_investigations', 'Mandatory Documents - Claim Processing'])),
      preauthRequired: getString(['PREAUTH REQUIRED', 'preauth_required']),
      isApplicableInState: getString(['IS APPLICABLE IN STATE', 'is_applicable_in_state']),
      rfPercentage: getNum(['RF PERCENTAGE', 'rf_percentage'], 0).toDouble(),
      packageList: packageList,
      searchTerm: getString(['SEARCH_TERM']),
    );
  }
}

