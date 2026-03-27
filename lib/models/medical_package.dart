class MedicalPackage {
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
  final String packageList; // 'Standard' or 'Robotic'
  final String searchTerm; // Search term this package was found under (e.g. 'Sepsis')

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
      'PACKAGE_LIST': packageList,
      'SEARCH_TERM': searchTerm,
    };
  }

  factory MedicalPackage.fromJson(Map<String, dynamic> json, {String packageList = 'Standard'}) {
    // Helper to find a value by testing multiple possible keys (case-insensitive)
    dynamic getValue(List<String> possibleKeys) {
      for (var key in possibleKeys) {
        // Try exact match first
        if (json.containsKey(key)) return json[key];
        
        // Try case-insensitive match
        for (var jsonKey in json.keys) {
          if (jsonKey.toLowerCase() == key.toLowerCase()) {
            return json[jsonKey];
          }
        }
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
      
      final rawItems = val.split(RegExp(r'\n|;'));
      
      final cleanedItems = <String>[];
      for (var item in rawItems) {
        var cleanItem = item.replaceAll(RegExp(r'\s+'), ' ').trim();
        cleanItem = cleanItem.replaceFirst(RegExp(r'^[^a-zA-Z0-9\(\[\{<"' + "'" + r']+'), '').trim();
        
        if (cleanItem.isNotEmpty) {
          cleanedItems.add(cleanItem.toUpperCase());
        }
      }
      
      if (cleanedItems.isEmpty) return val;
      return cleanedItems.join('\n');
    }

    return MedicalPackage(
      srNo: getString(['SR NO', 'SR. NO.']),
      packageCategory: getString(['PACKAGE CATEGORY', 'PACKAGE TYPE']),
      speciality: getString(['SPECIALITY', 'SPECIALTY', 'Speciality']),
      specialityName: getString(['SPECIALITY NAME', 'SPECIALITY', 'SPECIALTY', 'Speciality']),
      shortName: getString(['SHORT NAME']),
      lityCode: getNum(['LTIY CODE']),
      packageCode: getString(['PACKAGE CODE', 'CODE']),
      packageName: getString(['PACKAGE NAME', 'Package Name']),
      rate: getNum(['RATE', 'Rate']),
      govtReserve: normalizeBoolean(getString(['GOVT RESERVE', 'RESERVE'])),
      implant: normalizeImplant(getString(['IMPLANT', 'IMPLANT PACKAGE', 'Implant'])),
      packageStratification: getString(['PACKAGE STRATIFICATION', 'STRATIFICATION PACKAGE', 'Procedure Type']),
      preAuthDocument: formatDoc(getString(['PRE AUTH DOCUMENT', 'Mandatory Documents'])),
      claimDocument: formatDoc(getString(['CLAIM DOCUMENT', 'Mandatory Documents - Claim Processing'])),
      packageList: packageList,
      searchTerm: getString(['SEARCH_TERM']),
    );
  }
}
