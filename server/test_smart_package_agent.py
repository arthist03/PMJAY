#!/usr/bin/env python3
"""
test_smart_package_agent.py — Test the intelligent package selection system.

Run: python test_smart_package_agent.py
"""
import sys
import json
from pathlib import Path

# Fix Windows encoding
sys.stdout.reconfigure(encoding='utf-8', errors='replace')

# Add server to path
sys.path.insert(0, str(Path(__file__).parent))

from tools.smart_package_agent import intelligent_package_search, search_packages_smart
from tools.medical_knowledge import (
    get_specialties_for_term,
    classify_case_type,
    is_surgical_term,
    expand_synonyms,
)


def print_section(title: str):
    """Print a section header."""
    print(f"\n{'='*60}")
    print(f"  {title}")
    print('='*60)


def print_result(result: dict):
    """Pretty print package search results."""
    print(f"\n📊 Case Type: {result.get('case_type', 'unknown')}")
    print(f"📦 Total Matched: {result.get('total_matched', 0)}")

    if result.get('warnings'):
        print("\n⚠️  Warnings:")
        for w in result['warnings']:
            print(f"    {w}")

    if result.get('primary_packages'):
        print("\n🏥 Primary Packages:")
        for i, pkg in enumerate(result['primary_packages'], 1):
            print(f"  {i}. [{pkg['package_code']}] {pkg['package_name'][:60]}...")
            print(f"     Rate: ₹{pkg['rate']:,} | Type: {pkg['package_type']}")
            print(f"     Score: {pkg.get('alignment_score', 0)} | {pkg.get('match_reasoning', '')[:50]}")

    if result.get('addon_packages'):
        print("\n➕ Add-on Packages:")
        for pkg in result['addon_packages']:
            print(f"  • [{pkg['package_code']}] {pkg['package_name'][:50]}...")

    if result.get('implant_packages'):
        print("\n🔩 Implant Packages:")
        for pkg in result['implant_packages']:
            print(f"  • [{pkg['package_code']}] {pkg['package_name'][:50]}...")
            print(f"    (Parent: {pkg.get('parent_code', 'N/A')})")

    if result.get('removed_packages'):
        print(f"\n🚫 Removed ({len(result['removed_packages'])} packages):")
        for pkg in result['removed_packages'][:3]:
            reason = pkg.get('removal_reason', 'Unknown')
            print(f"  • {pkg.get('package_name', 'Unknown')[:40]}... ({reason})")

    if result.get('llm_reasoning'):
        print(f"\n🤖 LLM Reasoning: {result['llm_reasoning'][:100]}...")


def test_medical_knowledge():
    """Test medical knowledge base functions."""
    print_section("Medical Knowledge Base Tests")

    # Test specialty mapping
    test_terms = ["appendicitis", "knee replacement", "heart attack", "fever"]
    print("\n1. Specialty Mapping:")
    for term in test_terms:
        specs = get_specialties_for_term(term)
        print(f"   {term}: {specs}")

    # Test surgical classification
    print("\n2. Surgical Term Detection:")
    surgical_tests = ["appendectomy", "cholecystectomy", "diabetes", "fever", "hernia repair"]
    for term in surgical_tests:
        is_surg = is_surgical_term(term)
        print(f"   {term}: {'✅ Surgical' if is_surg else '❌ Not Surgical'}")

    # Test case classification
    print("\n3. Case Classification:")
    test_cases = [
        ("Acute Appendicitis", [], "Laparoscopic Appendectomy"),
        ("Dengue Fever", [], ""),
        ("Fracture Femur", ["ORIF"], ""),
        ("Diabetes Type 2", [], ""),
    ]
    for diag, procs, surg in test_cases:
        case_type, reason = classify_case_type(diag, procs, surg)
        print(f"   {diag}: {case_type} ({reason[:40]}...)")

    # Test synonym expansion
    print("\n4. Synonym Expansion:")
    for term in ["appendicitis", "heart attack", "cesarean"]:
        expanded = expand_synonyms(term)
        print(f"   {term}: {expanded}")


def test_rule_1_surgical_medical():
    """Test Rule 1: Surgical + medical management cannot be booked together."""
    print_section("RULE 1: Surgical + Medical Management Exclusion")

    # Case: Appendicitis surgery (should exclude medical management)
    result = intelligent_package_search({
        "diagnosis": "Acute Appendicitis",
        "surgery_name": "Laparoscopic Appendectomy",
        "surgery_required": True,
        "department": "General Surgery",
    }, use_llm=False)

    print("\nCase: Appendicitis with Surgery")
    print_result(result)

    # Verify rule was applied
    medical_in_primary = any(
        p.get('package_type') == 'medical_management'
        for p in result.get('primary_packages', [])
    )
    if medical_in_primary:
        print("\n❌ RULE 1 FAILED: Medical management found in surgical case!")
    else:
        print("\n✅ RULE 1 PASSED: No medical management in surgical case")


def test_rule_2_standalone():
    """Test Rule 2: Stand-alone packages cannot be booked with others."""
    print_section("RULE 2: Stand-alone Package Isolation")

    # This would need a case that matches a standalone package
    # For now, let's test the logic with a general search
    result = intelligent_package_search({
        "diagnosis": "Total Knee Replacement",
        "surgery_name": "TKR",
        "surgery_required": True,
        "department": "Orthopaedics",
    }, use_llm=False)

    print("\nCase: Total Knee Replacement")
    print_result(result)

    # Check if standalone was handled
    has_standalone = result.get('case_type') == 'standalone'
    if has_standalone:
        addon_count = len(result.get('addon_packages', []))
        if addon_count == 0:
            print("\n✅ RULE 2 PASSED: Standalone isolated, no add-ons")
        else:
            print(f"\n❌ RULE 2 FAILED: Standalone has {addon_count} add-ons")
    else:
        print("\n📝 No standalone package matched (expected for this case)")


def test_rule_3_addon_requires_regular():
    """Test Rule 3: Add-on packages require a regular package."""
    print_section("RULE 3: Add-on Requires Regular Package")

    # Test with a valid surgical case (should have add-ons)
    result = intelligent_package_search({
        "diagnosis": "Cholecystitis",
        "surgery_name": "Laparoscopic Cholecystectomy",
        "surgery_required": True,
        "department": "General Surgery",
    }, use_llm=False)

    print("\nCase: Cholecystectomy (should have regular package)")
    print_result(result)

    has_primary = len(result.get('primary_packages', [])) > 0
    has_addon = len(result.get('addon_packages', [])) > 0

    if has_addon and not has_primary:
        print("\n❌ RULE 3 FAILED: Add-ons without primary package!")
    else:
        print("\n✅ RULE 3 PASSED: Add-ons properly handled")


def test_rule_5_extended_los():
    """Test Rule 5: Extended LOS requires surgery package."""
    print_section("RULE 5: Extended LOS Requires Surgery")

    # Medical case (should not have extended LOS)
    result_medical = intelligent_package_search({
        "diagnosis": "Dengue Fever",
        "surgery_required": False,
        "department": "General Medicine",
    }, use_llm=False)

    print("\nCase: Dengue Fever (Medical - no surgery)")
    print_result(result_medical)

    # Surgical case (can have extended LOS)
    result_surgical = intelligent_package_search({
        "diagnosis": "Burns >40% TBSA",
        "surgery_name": "Skin Grafting",
        "surgery_required": True,
        "department": "Burns Management",
    }, use_llm=False)

    print("\nCase: Major Burns (Surgical)")
    print_result(result_surgical)


def test_real_world_cases():
    """Test with real-world medical cases."""
    print_section("Real-World Case Tests")

    test_cases = [
        {
            "name": "Cardiac Surgery",
            "data": {
                "diagnosis": "Coronary Artery Disease",
                "surgery_name": "CABG",
                "surgery_required": True,
                "department": "Cardio Thoracic Surgery",
            }
        },
        {
            "name": "Orthopedic Fracture",
            "data": {
                "diagnosis": "Fracture Neck of Femur",
                "surgery_name": "Hip Hemiarthroplasty",
                "surgery_required": True,
                "department": "Orthopaedics",
            }
        },
        {
            "name": "Oncology",
            "data": {
                "diagnosis": "Carcinoma Breast",
                "surgery_name": "Modified Radical Mastectomy",
                "surgery_required": True,
                "department": "Surgical Oncology",
            }
        },
        {
            "name": "Eye Surgery",
            "data": {
                "diagnosis": "Cataract",
                "surgery_name": "Phacoemulsification with IOL",
                "surgery_required": True,
                "department": "Ophthalmology",
            }
        },
    ]

    for case in test_cases:
        print(f"\n{'─'*40}")
        print(f"Case: {case['name']}")
        result = intelligent_package_search(case['data'], use_llm=False)
        print_result(result)


def test_legacy_wrapper():
    """Test the legacy wrapper function."""
    print_section("Legacy Wrapper (search_packages_smart)")

    result = search_packages_smart(
        diagnosis="Appendicitis",
        speciality="General Surgery",
        surgery_name="Appendectomy",
    )

    print("\nLegacy Call: search_packages_smart('Appendicitis', ...)")
    print_result(result)


def main():
    """Run all tests."""
    print("\n" + "🧪"*30)
    print("   SMART PACKAGE AGENT TEST SUITE")
    print("🧪"*30)

    # Medical knowledge tests
    test_medical_knowledge()

    # Rule tests
    test_rule_1_surgical_medical()
    test_rule_2_standalone()
    test_rule_3_addon_requires_regular()
    test_rule_5_extended_los()

    # Real-world cases
    test_real_world_cases()

    # Legacy wrapper
    test_legacy_wrapper()

    print("\n" + "="*60)
    print("   TEST SUITE COMPLETE")
    print("="*60 + "\n")


if __name__ == "__main__":
    main()
