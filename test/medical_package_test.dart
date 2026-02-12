import 'package:flutter_test/flutter_test.dart';
import 'package:maa_yojana_tracker/models/medical_package.dart';

void main() {
  group('MedicalPackage.fromJson', () {
    test('parses clean data correctly', () {
      final json = {
        'SR NO': '1',
        'PACKAGE CATEGORY': 'General Surgery',
        'SPECIALITY': 'Surgery',
        'PACKAGE CODE': 'S001',
        'PACKAGE NAME': 'Appendectomy',
        'RATE': 15000,
        'GOVT RESERVE': 'NO',
        'IMPLANT': 'NO',
        'PACKAGE STRATIFICATION': 'Standard',
        'PRE AUTH DOCUMENT': 'Referral',
        'CLAIM DOCUMENT': 'Bill'
      };

      final package = MedicalPackage.fromJson(json);

      expect(package.srNo, '1');
      expect(package.packageCategory, 'General Surgery');
      expect(package.rate, 15000);
      expect(package.govtReserve, 'NO');
    });

    test('handles messy keys and aliases', () {
      final json = {
        'sr. no.': '2',
        'package type': 'Ortho',
        'Specialty': 'Orthopedics',
        'CODE': 'O002',
        'Short Name': 'Knee Replacement',
        'Rate': '1,20,000', // Comma separated string
        'RESERVE': 'Y', // Should normalize to YES
        'IMPLANT PACKAGE': 'Yes',
        'Procedure Type': 'Complex',
        'Mandatory Documents': 'Referral ; ID Proof', // Should format
        'Mandatory Documents - Claim Processing': 'Bill'
      };

      final package = MedicalPackage.fromJson(json);

      expect(package.srNo, '2');
      expect(package.packageCategory, 'Ortho');
      expect(package.packageCode, 'O002');
      expect(package.rate, 120000);
      expect(package.govtReserve, 'YES');
      expect(package.implant, 'YES');
      expect(package.preAuthDocument, '• Referral\n• ID Proof'); // Bullet points
    });

    test('handles missing fields gracefully', () {
      final json = <String, dynamic>{};
      final package = MedicalPackage.fromJson(json);
      
      expect(package.rate, 0);
      expect(package.packageName, '');
      expect(package.govtReserve, '');
    });
  });
}
