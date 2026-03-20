"""
tools/medical_knowledge.py — Comprehensive medical knowledge base for intelligent package matching.

Contains:
1. ICD-10 to Specialty mappings
2. Procedure to Package type mappings
3. Synonym dictionaries for medical terms
4. Implicit rules for package combinations
"""
from __future__ import annotations

from typing import Dict, List, Set, Tuple


# ══════════════════════════════════════════════════════════════════════════════
# SPECIALTY MAPPINGS - Maps diagnoses/procedures to relevant specialties
# ══════════════════════════════════════════════════════════════════════════════

SPECIALTY_MAPPING: Dict[str, List[str]] = {
    # ── Burns & Trauma ─────────────────────────────────────────────────
    "burn": ["Burns Management"],
    "thermal burn": ["Burns Management"],
    "electrical burn": ["Burns Management"],
    "flame burn": ["Burns Management"],
    "chemical burn": ["Burns Management"],
    "scald": ["Burns Management"],
    "skin graft": ["Burns Management", "Plastic Surgery"],
    "contracture": ["Burns Management", "Plastic Surgery"],

    # ── Cardiology & Cardio Thoracic ────────────────────────────────────
    "heart": ["Cardiology", "Cardio Thoracic Surgery"],
    "cardiac": ["Cardiology", "Cardio Thoracic Surgery"],
    "coronary": ["Cardiology", "Cardio Thoracic Surgery"],
    "angioplasty": ["Cardiology"],
    "angiography": ["Cardiology"],
    "stent": ["Cardiology"],
    "pacemaker": ["Cardiology", "Cardio Thoracic Surgery"],
    "bypass": ["Cardio Thoracic Surgery"],
    "cabg": ["Cardio Thoracic Surgery"],
    "valve": ["Cardio Thoracic Surgery"],
    "valve replacement": ["Cardio Thoracic Surgery"],
    "mitral": ["Cardio Thoracic Surgery"],
    "aortic": ["Cardio Thoracic Surgery"],
    "arrhythmia": ["Cardiology"],
    "heart failure": ["Cardiology"],
    "myocardial infarction": ["Cardiology"],
    "mi": ["Cardiology"],
    "angina": ["Cardiology"],

    # ── General Surgery ─────────────────────────────────────────────────
    "appendix": ["General Surgery"],
    "appendicitis": ["General Surgery"],
    "appendectomy": ["General Surgery", "Laparoscopic Surgery"],
    "hernia": ["General Surgery"],
    "inguinal hernia": ["General Surgery"],
    "umbilical hernia": ["General Surgery"],
    "incisional hernia": ["General Surgery"],
    "ventral hernia": ["General Surgery"],
    "hiatal hernia": ["General Surgery"],
    "cholecystectomy": ["General Surgery", "Laparoscopic Surgery"],
    "gallbladder": ["General Surgery"],
    "gallstone": ["General Surgery"],
    "cholelithiasis": ["General Surgery"],
    "cholecystitis": ["General Surgery"],
    "intestinal obstruction": ["General Surgery"],
    "bowel": ["General Surgery"],
    "colectomy": ["General Surgery"],
    "hemorrhoid": ["General Surgery"],
    "piles": ["General Surgery"],
    "fissure": ["General Surgery"],
    "fistula": ["General Surgery"],
    "abscess": ["General Surgery"],
    "thyroid": ["General Surgery", "ENT"],
    "thyroidectomy": ["General Surgery", "ENT"],
    "breast": ["General Surgery", "Surgical Oncology"],
    "mastectomy": ["General Surgery", "Surgical Oncology"],
    "lumpectomy": ["General Surgery", "Surgical Oncology"],

    # ── Orthopaedics ────────────────────────────────────────────────────
    "fracture": ["Orthopaedics"],
    "bone": ["Orthopaedics"],
    "joint": ["Orthopaedics"],
    "knee": ["Orthopaedics"],
    "hip": ["Orthopaedics"],
    "shoulder": ["Orthopaedics"],
    "ankle": ["Orthopaedics"],
    "wrist": ["Orthopaedics"],
    "elbow": ["Orthopaedics"],
    "spine": ["Orthopaedics", "Neurosurgery"],
    "vertebra": ["Orthopaedics", "Neurosurgery"],
    "disc": ["Orthopaedics", "Neurosurgery"],
    "scoliosis": ["Orthopaedics"],
    "arthritis": ["Orthopaedics"],
    "arthroplasty": ["Orthopaedics"],
    "joint replacement": ["Orthopaedics"],
    "knee replacement": ["Orthopaedics"],
    "hip replacement": ["Orthopaedics"],
    "tkr": ["Orthopaedics"],
    "thr": ["Orthopaedics"],
    "arthroscopy": ["Orthopaedics"],
    "ligament": ["Orthopaedics"],
    "acl": ["Orthopaedics"],
    "mcl": ["Orthopaedics"],
    "meniscus": ["Orthopaedics"],
    "rotator cuff": ["Orthopaedics"],
    "tendon": ["Orthopaedics"],

    # ── Neurology & Neurosurgery ────────────────────────────────────────
    "brain": ["Neurosurgery", "Neurology"],
    "craniotomy": ["Neurosurgery"],
    "tumor brain": ["Neurosurgery"],
    "stroke": ["Neurology", "Neurosurgery"],
    "epilepsy": ["Neurology"],
    "seizure": ["Neurology"],
    "parkinson": ["Neurology"],
    "spinal cord": ["Neurosurgery"],
    "laminectomy": ["Neurosurgery", "Orthopaedics"],
    "discectomy": ["Neurosurgery", "Orthopaedics"],
    "hydrocephalus": ["Neurosurgery"],
    "shunt": ["Neurosurgery"],
    "aneurysm": ["Neurosurgery"],

    # ── Urology ─────────────────────────────────────────────────────────
    "kidney": ["Urology", "Nephrology"],
    "renal": ["Urology", "Nephrology"],
    "prostate": ["Urology"],
    "turp": ["Urology"],
    "bladder": ["Urology"],
    "ureter": ["Urology"],
    "urethra": ["Urology"],
    "nephrectomy": ["Urology"],
    "kidney stone": ["Urology"],
    "renal calculus": ["Urology"],
    "urolithiasis": ["Urology"],
    "lithotripsy": ["Urology"],
    "pcnl": ["Urology"],
    "ursl": ["Urology"],
    "cystectomy": ["Urology"],

    # ── Gynecology & Obstetrics ─────────────────────────────────────────
    "uterus": ["Obstetrics and Gynaecology"],
    "ovary": ["Obstetrics and Gynaecology"],
    "ovarian": ["Obstetrics and Gynaecology"],
    "hysterectomy": ["Obstetrics and Gynaecology"],
    "cesarean": ["Obstetrics and Gynaecology"],
    "c-section": ["Obstetrics and Gynaecology"],
    "lscs": ["Obstetrics and Gynaecology"],
    "delivery": ["Obstetrics and Gynaecology"],
    "pregnancy": ["Obstetrics and Gynaecology"],
    "fibroid": ["Obstetrics and Gynaecology"],
    "myomectomy": ["Obstetrics and Gynaecology"],
    "endometriosis": ["Obstetrics and Gynaecology"],
    "ectopic": ["Obstetrics and Gynaecology"],
    "tubal ligation": ["Obstetrics and Gynaecology"],

    # ── Ophthalmology ───────────────────────────────────────────────────
    "eye": ["Ophthalmology"],
    "cataract": ["Ophthalmology"],
    "glaucoma": ["Ophthalmology"],
    "retina": ["Ophthalmology"],
    "vitrectomy": ["Ophthalmology"],
    "cornea": ["Ophthalmology"],
    "lasik": ["Ophthalmology"],
    "squint": ["Ophthalmology"],

    # ── ENT ─────────────────────────────────────────────────────────────
    "ear": ["ENT"],
    "nose": ["ENT"],
    "throat": ["ENT"],
    "tonsil": ["ENT"],
    "tonsillectomy": ["ENT"],
    "adenoid": ["ENT"],
    "adenoidectomy": ["ENT"],
    "septoplasty": ["ENT"],
    "septum": ["ENT"],
    "sinusitis": ["ENT"],
    "sinus": ["ENT"],
    "fess": ["ENT"],
    "mastoid": ["ENT"],
    "mastoidectomy": ["ENT"],
    "cochlear": ["ENT"],
    "hearing": ["ENT"],
    "larynx": ["ENT"],
    "vocal cord": ["ENT"],

    # ── Oncology ────────────────────────────────────────────────────────
    "cancer": ["Surgical Oncology", "Medical Oncology", "Radiation Oncology"],
    "carcinoma": ["Surgical Oncology", "Medical Oncology"],
    "malignancy": ["Surgical Oncology", "Medical Oncology"],
    "tumor": ["Surgical Oncology", "Medical Oncology"],
    "lymphoma": ["Medical Oncology", "Radiation Oncology"],
    "leukemia": ["Medical Oncology"],
    "chemotherapy": ["Medical Oncology"],
    "radiation therapy": ["Radiation Oncology"],
    "brachytherapy": ["Radiation Oncology"],

    # ── Gastroenterology ────────────────────────────────────────────────
    "stomach": ["Gastroenterology", "General Surgery"],
    "gastric": ["Gastroenterology", "General Surgery"],
    "ulcer": ["Gastroenterology"],
    "endoscopy": ["Gastroenterology"],
    "colonoscopy": ["Gastroenterology"],
    "liver": ["Gastroenterology", "Surgical Gastroenterology"],
    "hepatic": ["Gastroenterology", "Surgical Gastroenterology"],
    "cirrhosis": ["Gastroenterology"],
    "pancreas": ["Gastroenterology", "Surgical Gastroenterology"],
    "pancreatitis": ["Gastroenterology"],
    "esophagus": ["Gastroenterology", "Surgical Gastroenterology"],
    "achalasia": ["Gastroenterology", "Surgical Gastroenterology"],
    "gi bleed": ["Gastroenterology"],

    # ── Pulmonology ─────────────────────────────────────────────────────
    "lung": ["Pulmonology", "Cardio Thoracic Surgery"],
    "pulmonary": ["Pulmonology"],
    "respiratory": ["Pulmonology"],
    "asthma": ["Pulmonology"],
    "copd": ["Pulmonology"],
    "pneumonia": ["Pulmonology"],
    "tuberculosis": ["Pulmonology"],
    "tb": ["Pulmonology"],
    "bronchitis": ["Pulmonology"],
    "pleural": ["Pulmonology", "Cardio Thoracic Surgery"],
    "thoracoscopy": ["Cardio Thoracic Surgery"],
    "lobectomy": ["Cardio Thoracic Surgery"],

    # ── Pediatric ───────────────────────────────────────────────────────
    "pediatric": ["Pediatric Surgery", "Pediatrics"],
    "congenital": ["Pediatric Surgery"],
    "neonatal": ["Pediatric Surgery", "Neonatology"],

    # ── Plastic Surgery ─────────────────────────────────────────────────
    "reconstructive": ["Plastic Surgery"],
    "cosmetic": ["Plastic Surgery"],
    "cleft lip": ["Plastic Surgery"],
    "cleft palate": ["Plastic Surgery"],

    # ── Vascular ────────────────────────────────────────────────────────
    "varicose": ["Vascular Surgery"],
    "vein": ["Vascular Surgery"],
    "artery": ["Vascular Surgery"],
    "aneurysm abdominal": ["Vascular Surgery"],
    "dvt": ["Vascular Surgery"],
    "embolism": ["Vascular Surgery"],

    # ── Nephrology ──────────────────────────────────────────────────────
    "dialysis": ["Nephrology"],
    "hemodialysis": ["Nephrology"],
    "peritoneal dialysis": ["Nephrology"],
    "renal failure": ["Nephrology"],
    "ckd": ["Nephrology"],
    "transplant kidney": ["Nephrology", "Urology"],

    # ── Endocrinology ───────────────────────────────────────────────────
    "diabetes": ["Endocrinology", "General Medicine"],
    "thyroid disorder": ["Endocrinology"],
    "adrenal": ["Endocrinology"],
    "pituitary": ["Endocrinology", "Neurosurgery"],

    # ── General Medicine (Medical Management) ───────────────────────────
    "fever": ["General Medicine"],
    "infection": ["General Medicine"],
    "dengue": ["General Medicine"],
    "malaria": ["General Medicine"],
    "typhoid": ["General Medicine"],
    "jaundice": ["General Medicine", "Gastroenterology"],
    "anemia": ["General Medicine", "Hematology"],
    "hypertension": ["General Medicine", "Cardiology"],
}


# ══════════════════════════════════════════════════════════════════════════════
# MEDICAL SYNONYMS - Helps match different terms for same condition
# ══════════════════════════════════════════════════════════════════════════════

MEDICAL_SYNONYMS: Dict[str, List[str]] = {
    "appendicitis": ["appendix", "appendicular", "appendectomy"],
    "cholecystitis": ["gallbladder", "gallstone", "cholelithiasis", "cholecystectomy"],
    "hernia": ["herniation", "herniorrhaphy", "hernioplasty"],
    "fracture": ["broken bone", "fx"],
    "hypertension": ["high blood pressure", "htn", "bp"],
    "diabetes": ["dm", "sugar", "diabetic", "t2dm"],
    "myocardial infarction": ["heart attack", "mi", "stemi", "nstemi"],
    "coronary artery disease": ["cad", "ischemic heart disease", "ihd"],
    "cesarean": ["c-section", "lscs", "cs"],
    "joint replacement": ["arthroplasty", "tkr", "thr"],
    "kidney stone": ["renal calculus", "urolithiasis", "nephrolithiasis"],
    "stroke": ["cva", "cerebrovascular accident"],
    "cancer": ["carcinoma", "ca", "malignancy", "tumor"],
}


# ══════════════════════════════════════════════════════════════════════════════
# PROCEDURE TYPE INDICATORS
# ══════════════════════════════════════════════════════════════════════════════

# Suffixes that indicate surgical procedures
SURGICAL_SUFFIXES: Set[str] = {
    "ectomy",   # removal (appendectomy, cholecystectomy)
    "otomy",    # cutting into (laparotomy, craniotomy)
    "plasty",   # repair/reconstruction (arthroplasty, rhinoplasty)
    "pexy",     # fixation (orchiopexy, nephropexy)
    "ostomy",   # creating opening (colostomy, tracheostomy)
    "rrhaphy",  # suturing (herniorrhaphy)
    "centesis", # puncture (thoracentesis, paracentesis)
    "scopy",    # visualization (laparoscopy, endoscopy) - may be diagnostic
}

# Words that strongly indicate surgery
SURGERY_INDICATORS: Set[str] = {
    "surgery", "operation", "operative", "surgical",
    "excision", "resection", "repair", "reconstruction",
    "replacement", "implant", "implantation", "transplant",
    "bypass", "graft", "fusion", "fixation", "removal",
    "laparoscopic", "arthroscopic", "endoscopic", "robotic",
    "open", "minimal invasive", "mis",
}

# Words that indicate medical management (non-surgical)
MEDICAL_MANAGEMENT_INDICATORS: Set[str] = {
    "conservative", "medical management", "medication",
    "fever", "infection", "viral", "bacterial",
    "typhoid", "dengue", "malaria", "jaundice",
    "pneumonia", "bronchitis", "gastritis",
    "monitoring", "observation", "supportive care",
}


# ══════════════════════════════════════════════════════════════════════════════
# PACKAGE COMBINATION RULES (Domain Knowledge)
# ══════════════════════════════════════════════════════════════════════════════

# Procedures that commonly need implants
IMPLANT_PROCEDURES: Dict[str, List[str]] = {
    "joint replacement": ["prosthesis", "implant"],
    "fracture fixation": ["plate", "screw", "nail", "k-wire"],
    "pacemaker": ["generator", "lead"],
    "stent": ["stent"],
    "valve replacement": ["valve prosthesis"],
    "hernia repair": ["mesh"],
    "spine surgery": ["cage", "screw", "rod"],
}

# Procedures that commonly need extended LOS
EXTENDED_LOS_TRIGGERS: Set[str] = {
    "major surgery", "organ transplant", "complex trauma",
    "multiple fractures", "polytrauma", "icu required",
    "ventilator", "sepsis", "burns >40%",
    "cardiac surgery", "neurosurgery major",
}


# ══════════════════════════════════════════════════════════════════════════════
# HELPER FUNCTIONS
# ══════════════════════════════════════════════════════════════════════════════

def get_specialties_for_term(term: str) -> List[str]:
    """Get relevant specialties for a medical term."""
    term_lower = term.lower()
    specialties = set()

    # Direct lookup
    if term_lower in SPECIALTY_MAPPING:
        specialties.update(SPECIALTY_MAPPING[term_lower])

    # Check if term contains any mapped keyword
    for keyword, specs in SPECIALTY_MAPPING.items():
        if keyword in term_lower or term_lower in keyword:
            specialties.update(specs)

    # Check synonyms
    for canonical, synonyms in MEDICAL_SYNONYMS.items():
        if term_lower in synonyms or any(syn in term_lower for syn in synonyms):
            if canonical in SPECIALTY_MAPPING:
                specialties.update(SPECIALTY_MAPPING[canonical])

    return list(specialties)


def is_surgical_term(term: str) -> bool:
    """Check if a term indicates a surgical procedure."""
    term_lower = term.lower()

    # Check for surgical suffixes
    for suffix in SURGICAL_SUFFIXES:
        if term_lower.endswith(suffix):
            return True

    # Check for surgical indicators
    for indicator in SURGERY_INDICATORS:
        if indicator in term_lower:
            return True

    return False


def is_medical_management_term(term: str) -> bool:
    """Check if a term indicates medical management (non-surgical)."""
    term_lower = term.lower()

    for indicator in MEDICAL_MANAGEMENT_INDICATORS:
        if indicator in term_lower:
            return True

    return False


def expand_synonyms(term: str) -> List[str]:
    """Expand a term to include all its synonyms."""
    term_lower = term.lower()
    result = [term]

    # Check if term is a synonym
    for canonical, synonyms in MEDICAL_SYNONYMS.items():
        if term_lower == canonical or term_lower in synonyms:
            result.extend(synonyms)
            result.append(canonical)

    return list(set(result))


def get_implant_types_for_procedure(procedure: str) -> List[str]:
    """Get expected implant types for a procedure."""
    procedure_lower = procedure.lower()

    for proc_type, implant_types in IMPLANT_PROCEDURES.items():
        if proc_type in procedure_lower:
            return implant_types

    return []


def needs_extended_los(case_description: str) -> bool:
    """Check if a case likely needs extended length of stay."""
    case_lower = case_description.lower()

    for trigger in EXTENDED_LOS_TRIGGERS:
        if trigger in case_lower:
            return True

    return False


def classify_case_type(
    diagnosis: str,
    procedures: List[str],
    surgery_name: str = "",
) -> Tuple[str, str]:
    """
    Classify a case as surgical or medical management.

    Returns:
        Tuple of (case_type, reasoning)
    """
    all_terms = [diagnosis] + procedures + [surgery_name]
    all_text = " ".join(all_terms).lower()

    # Check for explicit surgery
    if surgery_name:
        return "surgical", f"Surgery specified: {surgery_name}"

    # Check for surgical terms
    for term in all_terms:
        if is_surgical_term(term):
            return "surgical", f"Surgical procedure indicated: {term}"

    # Check for medical management terms
    for term in all_terms:
        if is_medical_management_term(term):
            return "medical_management", f"Medical management indicated: {term}"

    # Default based on diagnosis
    if any(ind in all_text for ind in SURGERY_INDICATORS):
        return "surgical", "Surgery indicators found in case description"

    return "unknown", "Case type could not be determined"


def get_related_packages_hint(
    diagnosis: str,
    specialties: List[str],
) -> Dict[str, List[str]]:
    """
    Get hints about what package types to look for.

    Returns dict with keys: 'search_terms', 'package_types', 'warnings'
    """
    search_terms = expand_synonyms(diagnosis)

    # Add specialty-specific terms
    for spec in specialties:
        spec_lower = spec.lower()
        for keyword, specs in SPECIALTY_MAPPING.items():
            if any(spec_lower in s.lower() for s in specs):
                search_terms.append(keyword)

    package_types = ["regular"]

    # Check for implant needs
    if get_implant_types_for_procedure(diagnosis):
        package_types.append("implant")

    # Check for extended LOS
    if needs_extended_los(diagnosis):
        package_types.append("extended_los")

    warnings = []

    # Add warnings for ambiguous cases
    if is_surgical_term(diagnosis) and is_medical_management_term(diagnosis):
        warnings.append("Case has both surgical and medical indicators - verify case type")

    return {
        "search_terms": list(set(search_terms)),
        "package_types": package_types,
        "warnings": warnings,
    }
