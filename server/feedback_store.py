"""
Feedback Store — gives the AI memory of past successful extractions.
Stores raw_text→JSON pairs and retrieves similar examples for few-shot prompting.
"""
import json
import os
import time
from pathlib import Path

STORE_DIR = Path(__file__).parent / "feedback_data"
STORE_FILE = STORE_DIR / "examples.json"
MAX_EXAMPLES = 100  # max stored examples


def _ensure_store():
    STORE_DIR.mkdir(exist_ok=True)
    if not STORE_FILE.exists():
        STORE_FILE.write_text("[]", encoding="utf-8")


def save_example(raw_text: str, structured_json: dict):
    """Save a successful extraction as a learning example."""
    _ensure_store()
    try:
        examples = json.loads(STORE_FILE.read_text(encoding="utf-8"))
    except (json.JSONDecodeError, FileNotFoundError):
        examples = []

    examples.append({
        "timestamp": int(time.time()),
        "raw_text": raw_text[:500],  # truncate to save space
        "structured": structured_json,
    })

    # Keep only the latest MAX_EXAMPLES
    if len(examples) > MAX_EXAMPLES:
        examples = examples[-MAX_EXAMPLES:]

    STORE_FILE.write_text(json.dumps(examples, indent=2, ensure_ascii=False), encoding="utf-8")


def get_few_shot_examples(n: int = 2) -> list[dict]:
    """Get the last N successful examples for few-shot prompting."""
    _ensure_store()
    try:
        examples = json.loads(STORE_FILE.read_text(encoding="utf-8"))
    except (json.JSONDecodeError, FileNotFoundError):
        return []

    # Return the latest N examples
    return examples[-n:] if len(examples) >= n else examples


def format_examples_for_prompt(n: int = 2) -> str:
    """Format examples as a string for inclusion in the prompt."""
    examples = get_few_shot_examples(n)
    if not examples:
        return ""

    parts = ["\n## EXAMPLES FROM PAST SUCCESSFUL EXTRACTIONS:\n"]
    for i, ex in enumerate(examples, 1):
        parts.append(f"### Example {i}:")
        parts.append(f"Raw text: {ex['raw_text'][:300]}")
        parts.append(f"Extracted JSON: {json.dumps(ex['structured'], indent=2, ensure_ascii=False)[:500]}")
        parts.append("")

    return "\n".join(parts)
