import 'medical_package.dart';

enum CartStatus {
  creating,           // Adding packages
  checklistGenerated, // Checklist generated, ticking docs
  done                // Completed, read-only
}

class CartModel {
  final String id;
  String number;
  final DateTime createdAt;
  CartStatus status;
  List<MedicalPackage> packages;
  List<String> completedPreAuthDocs;
  List<String> completedClaimDocs;
  String? searchQuery;
  String? patientType;

  CartModel({
    required this.id,
    required this.number,
    required this.createdAt,
    this.status = CartStatus.creating,
    List<MedicalPackage>? packages,
    List<String>? completedPreAuthDocs,
    List<String>? completedClaimDocs,
    this.searchQuery,
    this.patientType,
  })  : packages = packages ?? [],
        completedPreAuthDocs = completedPreAuthDocs ?? [],
        completedClaimDocs = completedClaimDocs ?? [];

  bool get isChecklistDone => status == CartStatus.done;
  bool get isChecklistGenerated => status == CartStatus.checklistGenerated || status == CartStatus.done;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'number': number,
      'createdAt': createdAt.toIso8601String(),
      'status': status.index,
      'packages': packages.map((p) => p.toJson()).toList(),
      'completedPreAuthDocs': completedPreAuthDocs,
      'completedClaimDocs': completedClaimDocs,
      if (searchQuery != null) 'searchQuery': searchQuery,
      if (patientType != null) 'patientType': patientType,
    };
  }

  factory CartModel.fromJson(Map<String, dynamic> json) {
    return CartModel(
      id: json['id'] as String,
      number: json['number'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      status: CartStatus.values[json['status'] as int? ?? 0],
      packages: (json['packages'] as List<dynamic>)
          .map((p) {
            final map = p as Map<String, dynamic>;
            return MedicalPackage.fromJson(
              map,
              packageList: map['PACKAGE_LIST'] ?? 'Standard',
            );
          })
          .toList(),
      completedPreAuthDocs: List<String>.from(json['completedPreAuthDocs'] ?? []),
      completedClaimDocs: List<String>.from(json['completedClaimDocs'] ?? []),
      searchQuery: json['searchQuery'] as String?,
      patientType: json['patientType'] as String?,
    );
  }
}
