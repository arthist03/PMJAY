"""
🏥 Agentic Medical AI Server — CLOUD API
Uses Qwen2.5-VL-72B via Hugging Face Inference API
3-Agent Pipeline: Vision → Reasoning → Validation
"""
import warnings
warnings.filterwarnings("ignore", message=".*pin_memory.*")

from fastapi import FastAPI, UploadFile, File
from fastapi.middleware.cors import CORSMiddleware
import requests as req
import base64
import time
import json
import logging
import os
from pathlib import Path

# Local modules
from feedback_store import save_example, format_examples_for_prompt

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

app = FastAPI(title="Agentic Medical AI Server (Cloud API)")
app.add_middleware(CORSMiddleware, allow_origins=["*"], allow_methods=["*"], allow_headers=["*"])

# ─── CONFIG ─────────────────────────────────────────────────
MODEL_ID = "Qwen/Qwen2.5-VL-72B-Instruct"
TEXT_MODEL_ID = "Qwen/Qwen2.5-72B-Instruct"  # Text-only for reasoning (faster)
API_URL = "https://router.huggingface.co/v1/chat/completions"
MAX_RETRIES = 2

# Load HF Token
def _get_hf_token() -> str:
    token = os.environ.get("HF_TOKEN", "")
    if token:
        return token
    for path in [
        os.path.expanduser("~/.cache/huggingface/token"),
        os.path.join(os.path.expanduser("~"), ".cache", "huggingface", "token"),
    ]:
        if os.path.exists(path):
            with open(path) as f:
                return f.read().strip()
    raise RuntimeError("No HF token found. Run `huggingface-cli login` first.")

HF_TOKEN = _get_hf_token()

# Load drug database
DB_PATH = Path(__file__).parent / "drug_database.json"
DRUG_DB = json.loads(DB_PATH.read_text(encoding="utf-8"))
DRUG_NAMES = {d["brand"].lower(): d for d in DRUG_DB["drugs"]}
DRUG_GENERICS = {d["generic"].lower(): d for d in DRUG_DB["drugs"]}

logger.info(f"✅ Token loaded | Vision: {MODEL_ID} | Drugs: {len(DRUG_DB['drugs'])}")


# ═══════════════════════════════════════════════════════════════
# AGENT 1: VISION OCR — Extract raw text from image
# ═══════════════════════════════════════════════════════════════

VISION_PROMPT = """You are an expert medical document reader. Read EVERY word, number, and symbol in this image.

Rules:
- Write EXACTLY what you see — do not interpret or restructure
- Include ALL text: headers, printed, handwritten, stamps, logos
- For unclear handwriting, write your best guess with [?] after it
- Preserve the layout (line by line) as much as possible
- Include symbols like Rx, #, /, +, etc.

Output ONLY the raw text, nothing else."""


def agent_vision(image_b64: str) -> str:
    """Agent 1: Extract raw text from image using vision model."""
    logger.info("  🔍 Agent 1 (Vision): Extracting raw text...")

    headers = {"Authorization": f"Bearer {HF_TOKEN}", "Content-Type": "application/json"}
    payload = {
        "model": MODEL_ID,
        "messages": [{
            "role": "user",
            "content": [
                {"type": "image_url", "image_url": {"url": f"data:image/jpeg;base64,{image_b64}"}},
                {"type": "text", "text": VISION_PROMPT},
            ],
        }],
        "max_tokens": 2000,
        "temperature": 0.1,
    }

    resp = req.post(API_URL, headers=headers, json=payload, timeout=120)
    if resp.status_code != 200:
        raise RuntimeError(f"Vision Agent failed ({resp.status_code}): {resp.text[:300]}")

    raw_text = resp.json()["choices"][0]["message"]["content"]
    logger.info(f"  🔍 Agent 1 done: {len(raw_text)} chars extracted")
    return raw_text


# ═══════════════════════════════════════════════════════════════
# AGENT 2: REASONING — Structure raw text into medical JSON
# ═══════════════════════════════════════════════════════════════

REASONING_PROMPT = """You are an expert Indian medical prescription parser with deep knowledge of:
- Doctor handwriting shortcuts (OD, BD, TDS, SOS, AC, PC, HS, STAT, PRN)
- Drug forms (Tab, Cap, Syr, Inj, Oint, Susp, Drops, Neb)
- Routes (PO, IV, IM, SC, SL, INH, TOP)
- Duration codes (/7=days, /52=weeks, /12=months, x5d=5 days)
- Medical symbols (Rx, Dx, Hx, C/O, K/C/O, H/O, N/V, SOB, Fx, Tx, Sx)
- Common Indian drug brands (Dolo, Crocin, Augmentin, Azee, Pan, Shelcal, Combiflam, Ecosprin, Montair, etc.)

## RAW TEXT FROM PRESCRIPTION:
{raw_text}

{few_shot_examples}

## TASK:
Think step-by-step:
1. Identify the doctor/clinic info (usually printed at top)
2. Find the patient details (name, age, gender, date)
3. Look for chief complaints, diagnosis
4. Parse each medication line: drug name, dosage, frequency, duration
5. Find vitals, lab tests, follow-up date

Then return ONLY valid JSON (no fences, no explanation):
{{
  "doctor_name": "",
  "qualifications": "",
  "clinic_name": "",
  "clinic_address": "",
  "patient_name": "",
  "patient_age": null,
  "patient_gender": "",
  "date": "",
  "diagnosis": "",
  "chief_complaints": [],
  "medications": [{{"drug_name": "", "generic_name": "", "dosage": "", "frequency": "", "duration": "", "route": ""}}],
  "lab_tests": [],
  "procedures": [],
  "vitals": {{"bp": "", "pulse": "", "temperature": "", "spo2": "", "weight": ""}},
  "follow_up_date": "",
  "full_raw_text": ""
}}

RULES:
- Expand ALL abbreviations (BD → Twice daily, Tab → Tablet)
- "full_raw_text" = the complete raw text you received
- For drug_name: use brand name; for generic_name: use the actual chemical name
- If a field is missing, use "" or null — NEVER skip a key"""


def agent_reasoning(raw_text: str, correction_feedback: str = "") -> dict:
    """Agent 2: Parse raw text into structured medical JSON."""
    logger.info("  🧠 Agent 2 (Reasoning): Structuring data...")

    few_shot = format_examples_for_prompt(2)
    prompt = REASONING_PROMPT.format(raw_text=raw_text, few_shot_examples=few_shot)

    if correction_feedback:
        prompt += f"\n\n## CORRECTION FEEDBACK FROM VALIDATOR:\n{correction_feedback}\nPlease fix the issues noted above."

    headers = {"Authorization": f"Bearer {HF_TOKEN}", "Content-Type": "application/json"}
    payload = {
        "model": TEXT_MODEL_ID,
        "messages": [{"role": "user", "content": prompt}],
        "max_tokens": 2048,
        "temperature": 0.1,
    }

    resp = req.post(API_URL, headers=headers, json=payload, timeout=120)
    if resp.status_code != 200:
        raise RuntimeError(f"Reasoning Agent failed ({resp.status_code}): {resp.text[:300]}")

    output = resp.json()["choices"][0]["message"]["content"]
    logger.info(f"  🧠 Agent 2 done: {len(output)} chars")

    return _parse_json(output)


# ═══════════════════════════════════════════════════════════════
# AGENT 3: VALIDATION — Cross-check and verify
# ═══════════════════════════════════════════════════════════════

def agent_validation(data: dict) -> tuple[dict, list[str], float]:
    """Agent 3: Validate medications against drug DB, add confidence."""
    logger.info("  ✅ Agent 3 (Validation): Checking data...")

    issues = []
    confidence = 1.0
    medications = data.get("medications", [])

    for i, med in enumerate(medications):
        drug_name = (med.get("drug_name") or "").strip()
        if not drug_name:
            continue

        # Try to match against drug database
        drug_lower = drug_name.lower()
        matched = None

        # Search by brand name (partial match)
        for brand, info in DRUG_NAMES.items():
            if brand in drug_lower or drug_lower in brand:
                matched = info
                break

        # Search by generic name
        if not matched:
            for generic, info in DRUG_GENERICS.items():
                if generic in drug_lower or drug_lower in generic:
                    matched = info
                    break

        if matched:
            # Auto-fill generic name if missing
            if not med.get("generic_name"):
                medications[i]["generic_name"] = matched["generic"]
            medications[i]["category"] = matched["category"]
            medications[i]["verified"] = True
        else:
            medications[i]["verified"] = False
            issues.append(f"Drug '{drug_name}' not found in database — verify manually")
            confidence -= 0.1

        # Expand frequency abbreviations
        freq = (med.get("frequency") or "").strip().upper()
        if freq in DRUG_DB["frequencies"]:
            medications[i]["frequency"] = DRUG_DB["frequencies"][freq]

    # Check for required fields
    if not data.get("patient_name"):
        issues.append("Patient name not detected")
        confidence -= 0.1
    if not data.get("diagnosis"):
        issues.append("Diagnosis not detected")
        confidence -= 0.05
    if not medications or all(not m.get("drug_name") for m in medications):
        issues.append("No medications detected")
        confidence -= 0.2

    confidence = max(0.0, min(1.0, confidence))

    data["medications"] = medications
    data["_validation"] = {
        "confidence": round(confidence, 2),
        "issues": issues,
        "drugs_verified": sum(1 for m in medications if m.get("verified")),
        "drugs_total": len([m for m in medications if m.get("drug_name")]),
    }

    logger.info(f"  ✅ Agent 3 done: confidence={confidence:.0%}, issues={len(issues)}")
    return data, issues, confidence


# ═══════════════════════════════════════════════════════════════
# PIPELINE ORCHESTRATOR
# ═══════════════════════════════════════════════════════════════

def run_pipeline(image_b64: str) -> dict:
    """Run the full 3-agent pipeline with self-correction."""

    # ── Agent 1: Vision ──
    raw_text = agent_vision(image_b64)

    # ── Agent 2 + 3: Reasoning → Validation loop ──
    correction_feedback = ""
    for attempt in range(1, MAX_RETRIES + 1):
        logger.info(f"  📋 Pipeline attempt {attempt}/{MAX_RETRIES}")

        # Agent 2: Reasoning
        structured = agent_reasoning(raw_text, correction_feedback)

        # Ensure full_raw_text is preserved
        if not structured.get("full_raw_text"):
            structured["full_raw_text"] = raw_text

        # Agent 3: Validation
        validated, issues, confidence = agent_validation(structured)

        if confidence >= 0.6 or attempt == MAX_RETRIES:
            break

        # Self-correction: feed issues back to Agent 2
        correction_feedback = "\n".join(f"- {issue}" for issue in issues)
        logger.info(f"  🔄 Retrying — confidence too low ({confidence:.0%})")

    # Save successful extraction for learning
    if confidence >= 0.5:
        try:
            save_example(raw_text, validated)
            logger.info("  💾 Saved to feedback store")
        except Exception as e:
            logger.warning(f"  Failed to save feedback: {e}")

    return validated


# ═══════════════════════════════════════════════════════════════
# HELPERS
# ═══════════════════════════════════════════════════════════════

def _parse_json(text: str) -> dict:
    """Extract JSON from model output, handling markdown fences."""
    clean = text.strip().replace("```json", "").replace("```", "").strip()
    try:
        return json.loads(clean)
    except json.JSONDecodeError:
        start = clean.find("{")
        end = clean.rfind("}") + 1
        if start >= 0 and end > start:
            try:
                return json.loads(clean[start:end])
            except json.JSONDecodeError:
                pass
        return {"full_raw_text": text.strip(), "note": "JSON parse failed"}


# ═══════════════════════════════════════════════════════════════
# API ENDPOINTS
# ═══════════════════════════════════════════════════════════════

@app.post("/extract")
def extract(image: UploadFile = File(...), hospital_id: str = "test"):
    start = time.time()
    req_id = int(time.time() * 1000)
    logger.info(f"[{hospital_id}] 🚀 Request #{req_id} - {image.filename}")

    try:
        contents = image.file.read()
        image_b64 = base64.b64encode(contents).decode("utf-8")

        data = run_pipeline(image_b64)

        total_time = round(time.time() - start, 2)
        logger.info(f"[{hospital_id}] ✅ Done #{req_id} in {total_time}s")

        return {
            "success": True,
            "data": data,
            "processing_time_seconds": total_time,
        }

    except Exception as e:
        logger.error(f"[{hospital_id}] ❌ Error: {e}", exc_info=True)
        return {
            "success": False,
            "error": str(e),
            "processing_time_seconds": round(time.time() - start, 2),
        }


@app.get("/health")
def health():
    return {
        "status": "ok",
        "pipeline": "3-Agent (Vision → Reasoning → Validation)",
        "vision_model": MODEL_ID,
        "reasoning_model": TEXT_MODEL_ID,
        "drugs_in_db": len(DRUG_DB["drugs"]),
        "mode": "HF Inference API (cloud GPU)",
    }


if __name__ == "__main__":
    import uvicorn
    uvicorn.run("main:app", host="0.0.0.0", port=8000, reload=True)