"""
tools/package_search_tool.py  —  Semantic keyword-based package matching.

Searches BOTH packages.json AND robotic_surgeries.json using diagnosis keywords,
speciality matching, and simple TF-IDF-like scoring.
No model needed — pure keyword + text matching. Fast and deterministic.
"""
from __future__ import annotations

import json
import logging
import re
from functools import lru_cache
from pathlib import Path
from typing import Any

from config.settings import PACKAGES_JSON, TOP_K_PACKAGES

logger = logging.getLogger("package_search")

# Robotic surgeries path (same directory as packages.json)
ROBOTIC_JSON = PACKAGES_JSON.parent / "robotic_surgeries.json"


@lru_cache(maxsize=1)
def _load_packages() -> list[dict[str, Any]]:
    """Load packages.json once and cache in memory."""
    if not PACKAGES_JSON.exists():
        logger.warning(f"packages.json not found at {PACKAGES_JSON}")
        return []
    with open(PACKAGES_JSON, encoding="utf-8") as f:
        data = json.load(f)
    logger.info(f"Loaded {len(data)} packages from {PACKAGES_JSON}")
    return data


@lru_cache(maxsize=1)
def _load_robotic_surgeries() -> list[dict[str, Any]]:
    """Load robotic_surgeries.json once and cache in memory."""
    if not ROBOTIC_JSON.exists():
        logger.warning(f"robotic_surgeries.json not found at {ROBOTIC_JSON}")
        return []
    with open(ROBOTIC_JSON, encoding="utf-8") as f:
        data = json.load(f)
    logger.info(f"Loaded {len(data)} robotic surgery packages from {ROBOTIC_JSON}")
    return data


def _tokenize(text: str) -> set[str]:
    """Lowercase word tokenizer, strips short tokens."""
    tokens = re.findall(r"[a-z]{3,}", text.lower())
    return set(tokens)


def _score_package(pkg: dict[str, Any], query_tokens: set[str]) -> float:
    """
    Score a package against query tokens.
    Weights: PACKAGE_NAME (3x), SPECIALITY (2x), PRE_AUTH/CLAIM docs (1x).
    """
    searchable = " ".join([
        pkg.get("PACKAGE NAME", pkg.get("Package Name", "")) * 3,
        pkg.get("SPECIALITY", pkg.get("Speciality", "")) * 2,
        pkg.get("PRE AUTH DOCUMENT", ""),
        pkg.get("CLAIM DOCUMENT", ""),
        pkg.get("PACKAGE CATEGORY", ""),
        pkg.get("Procedure Sub Category", ""),
    ])
    pkg_tokens = _tokenize(searchable)
    if not pkg_tokens:
        return 0.0

    # Jaccard-style overlap on query side
    overlap = query_tokens & pkg_tokens
    score = len(overlap) / max(len(query_tokens), 1)

    # Bonus: package name contains the query tokens directly
    pkg_name = pkg.get("PACKAGE NAME", pkg.get("Package Name", ""))
    pkg_name_tokens = _tokenize(pkg_name)
    direct_hits = len(query_tokens & pkg_name_tokens)
    score += direct_hits * 0.15  # extra weight for name match

    return round(score, 4)


def search_packages(
    diagnosis: str,
    speciality: str = "",
    extra_keywords: str = "",
    surgery_name: str = "",
    procedure_name: str = "",
    top_k: int = TOP_K_PACKAGES,
) -> list[dict[str, Any]]:
    """
    Returns top-k matching PMJAY packages for a given diagnosis.
    Searches both packages.json AND robotic_surgeries.json.
    """
    packages = _load_packages()
    robotic = _load_robotic_surgeries()
    
    if not packages and not robotic:
        return []

    query = f"{diagnosis} {speciality} {extra_keywords} {surgery_name} {procedure_name}"
    query_tokens = _tokenize(query)

    if not query_tokens:
        return []

    # Score regular packages
    scored: list[tuple[float, dict, str]] = []
    for pkg in packages:
        score = _score_package(pkg, query_tokens)
        if score > 0:
            scored.append((score, pkg, "pmjay"))

    # Score robotic surgery packages
    for pkg in robotic:
        score = _score_package(pkg, query_tokens)
        if score > 0:
            scored.append((score, pkg, "robotic"))

    # Sort descending by score, take top-k
    scored.sort(key=lambda x: x[0], reverse=True)
    results = []
    for score, pkg, source in scored[:top_k]:
        if source == "pmjay":
            results.append({
                "source": "PMJAY Package",
                "package_code": pkg.get("PACKAGE CODE", ""),
                "package_name": pkg.get("PACKAGE NAME", "").replace("\\n", " ").strip(),
                "speciality": pkg.get("SPECIALITY", ""),
                "category": pkg.get("PACKAGE CATEGORY", ""),
                "rate": pkg.get("RATE", 0),
                "govt_reserve": pkg.get("GOVT RESERVE", "NO"),
                "pre_auth_documents": pkg.get("PRE AUTH DOCUMENT", ""),
                "claim_documents": pkg.get("CLAIM DOCUMENT", ""),
                "alignment_score": int(score * 100),
            })
        else:
            results.append({
                "source": "Robotic Surgery",
                "package_code": str(pkg.get("SR. NO.", "")),
                "package_name": pkg.get("Package Name", "").replace("\\n", " ").strip(),
                "speciality": pkg.get("Speciality", ""),
                "category": pkg.get("PACKAGE TYPE", ""),
                "rate": pkg.get("Non NABH Rate", pkg.get("NABH Rate", 0)),
                "procedure_type": pkg.get("Procedure Type", ""),
                "mandatory_documents": pkg.get("Mandatory Documents - Claim Process", ""),
                "alignment_score": int(score * 100),
            })

    logger.info(f"Package search: '{diagnosis}' → {len(results)} matches (PMJAY + Robotic)")
    return results
