"""
agents/package_matching_agent.py  —  Node 4: MAA YOJANA package matching via clinical intelligence.

Combines primary diagnosis, secondary conditions, procedures, surgery info,
and clinical flags to surface the most relevant MAA YOJANA + robotic surgery packages.
Returns structured results with booking rule enforcement.
"""
from __future__ import annotations

import logging

from graph.state import OcrPipelineState
from tools.package_search_tool import search_packages

logger = logging.getLogger("package_matching_agent")


def package_matching_agent(state: OcrPipelineState) -> dict:
    """LangGraph node: find best-fit MAA YOJANA / Ayushman Bharat packages with booking rules."""
    logger.info("📦 Package Matching Agent: MAA YOJANA + Robotic Surgery search")

    extracted = state.get("extracted", {})
    if not extracted:
        return {
            "best_packages": {
                "primary_packages": [],
                "addon_packages": [],
                "implant_packages": [],
                "warnings": [],
                "removed_packages": [],
                "total_matched": 0,
            },
            "supervisor_notes": ["Package matching: no extracted data, skipped"],
        }

    # Build a rich clinical query from all available signals
    diagnosis      = str(extracted.get("diagnosis", ""))
    secondary      = " ".join(str(d) for d in extracted.get("secondary_diagnoses", []))
    procedures     = " ".join(str(p) for p in extracted.get("procedures", []))
    complaints     = " ".join(str(c) for c in extracted.get("chief_complaints", []))
    department     = str(extracted.get("department", ""))
    surgery_name   = str(extracted.get("surgery_name", ""))
    procedure_name = str(extracted.get("procedure_name", ""))
    lab_tests      = " ".join(str(t) for t in extracted.get("lab_tests", []))

    # Merge everything into a combined keyword string for the search
    extra = " ".join(filter(None, [secondary, procedures, complaints, department, lab_tests]))

    if not diagnosis:
        if secondary:
            diagnosis = secondary.split()[0] if secondary.split() else ""
        if not diagnosis and surgery_name:
            diagnosis = surgery_name
        if not diagnosis:
            logger.info("No diagnosis found — skipping package matching")
            return {
                "best_packages": {
                    "primary_packages": [],
                    "addon_packages": [],
                    "implant_packages": [],
                    "warnings": [],
                    "removed_packages": [],
                    "total_matched": 0,
                },
                "supervisor_notes": ["Package matching: no diagnosis found"],
            }

    try:
        results = search_packages(
            diagnosis=diagnosis,
            speciality=department,
            extra_keywords=extra,
            surgery_name=surgery_name,
            procedure_name=procedure_name,
        )

        total = results.get("total_matched", 0)
        note = f"{total} packages found for '{diagnosis}'"
        if surgery_name:
            note += f" (surgery: {surgery_name})"
        if results.get("warnings"):
            note += f" [{len(results['warnings'])} rule warning(s)]"

        logger.info(f"✅ {note}")
        return {
            "best_packages": results,
            "supervisor_notes": [f"Package matching: {note}"],
        }
    except Exception as e:
        logger.exception("Package matching error")
        return {
            "best_packages": {
                "primary_packages": [],
                "addon_packages": [],
                "implant_packages": [],
                "warnings": [f"Error: {e}"],
                "removed_packages": [],
                "total_matched": 0,
            },
            "supervisor_notes": [f"Package matching error: {e}"],
        }
