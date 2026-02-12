import 'package:flutter_test/flutter_test.dart';
import 'package:maa_yojana_tracker/models/medical_package.dart';
import 'package:maa_yojana_tracker/services/data_service.dart';

// Mock can be simpler here since we can inject data or test logic directly if accessible.
// Since _allData is private but we have access to logic via public methods, we might need to mock loading or make fields accessible for testing.
// However, parsePackages is public top-level.
void main() {
  test('parsePackages parses list correctly', () {
    const json = '''
    [
      {
        "SR NO": "1",
        "PACKAGE CODE": "A1",
        "RATE": 100,
        "SPECIALITY": "General",
        "PACKAGE CATEGORY": "Cat1",
        "PACKAGE NAME": "Test Pkg",
        "GOVT RESERVE": "NO",
        "IMPLANT": "NO",
        "PACKAGE STRATIFICATION": "None",
        "PRE AUTH DOCUMENT": "",
        "CLAIM DOCUMENT": ""
      }
    ]
    ''';
    final result = parsePackages(json);
    expect(result.length, 1);
    expect(result.first.packageCode, 'A1');
  });
}
