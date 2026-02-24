from fastapi import FastAPI, UploadFile, File
from fastapi.middleware.cors import CORSMiddleware
from transformers import AutoProcessor, AutoModelForImageTextToText
import torch
import time
import io
import json
import asyncio
from PIL import Image

# ── App Setup ────────────────────────────────────────────────────────────────
app = FastAPI(title="GLM-OCR Local Server")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# ── Model Loading (once at startup) ─────────────────────────────────────────
device = "cpu"
if torch.backends.mps.is_available():
    device = "mps"
elif torch.cuda.is_available():
    device = "cuda"

print(f"[INFO] Loading {model_id} on {device}...")
try:
    processor = AutoProcessor.from_pretrained(model_id)
    model = AutoModelForImageTextToText.from_pretrained(
        model_id,
        torch_dtype=torch.float16, # Half precision saves 50% of Mac Mini RAM
        device_map="auto" if device == "cuda" else None,
    )
    if device in ["cpu", "mps"]:
        model = model.to(device)
    model.eval()
    print("[INFO] Model loaded successfully!")
except Exception as e:
    print(f"[ERROR] Failed to load model: {e}")
    processor = None
    model = None

# A strict lock so that if 10 people upload at exactly the same time,
# they are put in a queue and processed one by one. This stops the Mac Mini
# RAM from exploding and crashing the computer.
server_lock = asyncio.Lock()

# ── Prompt ───────────────────────────────────────────────────────────────────
PROMPT = (
    "You are an expert medical document and handwriting parser specializing in "
    "doctor prescriptions and clinical notes. Carefully examine this image and "
    "extract ALL visible handwritten and printed information as clean, valid JSON. "
    "Use snake_case keys. Detect and include fields such as: "
    "doctor_name, doctor_qualifications, clinic_name, clinic_address, clinic_phone, "
    "registration_number, patient_name, patient_age, patient_gender, patient_weight, "
    "date, diagnosis, chief_complaints, "
    "medications (as a list where each item includes: drug_name, dosage, frequency, "
    "duration, route, instructions), "
    "lab_tests_advised, procedures_advised, referral, "
    "vitals (bp, pulse, temperature, spo2), "
    "follow_up_date, special_instructions, diet_advice, "
    "full_raw_text (complete transcription of all visible text line by line). "
    "For medications, interpret common medical abbreviations: "
    "OD=once daily, BD=twice daily, TDS=three times daily, QID=four times daily, "
    "SOS=as needed, AC=before food, PC=after food, HS=at bedtime, "
    "stat=immediately, PRN=as needed, tab=tablet, cap=capsule, "
    "syp=syrup, inj=injection, ml=milliliters, mg=milligrams. "
    "If any field is unclear or illegible, set its value to 'illegible' with your "
    "best guess in parentheses like 'illegible (possibly amoxicillin)'. "
    "Never hallucinate or invent information not visible in the image. "
    "Return ONLY valid JSON, no markdown, no explanations, no extra text."
)

# ── Request counter ──────────────────────────────────────────────────────────
request_count = 0

# ── Endpoint ─────────────────────────────────────────────────────────────────
@app.post("/extract")
async def extract(image: UploadFile = File(...)):
    global request_count
    request_count += 1
    req_id = request_count
    start_time = time.time()

    print(f"\n{'='*60}")
    print(f"📥 REQUEST #{req_id} received — {image.filename or 'unnamed'}")
    print(f"{'='*60}")

    try:
        # ── Step 1: Read image ────────────────────────────────────
        contents = await image.read()
        size_kb = len(contents) / 1024
        pil_image = Image.open(io.BytesIO(contents)).convert("RGB")
        w, h = pil_image.size
        step1_time = time.time() - start_time
        print(f"  ✅ Image loaded: {w}x{h}px, {size_kb:.1f} KB ({step1_time:.2f}s)")

        if model is None or processor is None:
            print(f"  ❌ Model not loaded!")
            return {
                "success": False,
                "error": "Model not loaded. Check server logs.",
                "processing_time_seconds": round(time.time() - start_time, 2),
            }

        # The Lock guarantees only ONE request hits the AI logic at a time
        async with server_lock:
            print(f"  🔒 Lock acquired for Request #{req_id}")
            
            # ── Step 2: Build chat messages ───────────────────────────
            messages = [
                {
                    "role": "user",
                    "content": [
                        {"type": "image", "image": pil_image},
                        {"type": "text", "text": PROMPT},
                    ],
                }
            ]

            # ── Step 3: Tokenize ──────────────────────────────────────
            print(f"  ⏳ Tokenizing...")
            tokenize_start = time.time()
            inputs = processor.apply_chat_template(
                messages,
                tokenize=True,
                add_generation_prompt=True,
                return_dict=True,
                return_tensors="pt",
            ).to(model.device)
            inputs.pop("token_type_ids", None)
            input_tokens = inputs["input_ids"].shape[1]
            tokenize_time = time.time() - tokenize_start
            print(f"  ✅ Tokenized: {input_tokens} input tokens ({tokenize_time:.2f}s)")

            # ── Step 4: Generate ──────────────────────────────────────
            # Running generation in a background thread prevents FastAPI
            # from completely freezing other incoming requests
            print(f"  ⏳ Generating response (max 8192 new tokens)...")
            gen_start = time.time()
            with torch.no_grad():
                generated_ids = await asyncio.to_thread(
                    model.generate, **inputs, max_new_tokens=8192
                )
            output_tokens = generated_ids.shape[1] - input_tokens
            gen_time = time.time() - gen_start
            tokens_per_sec = output_tokens / gen_time if gen_time > 0 else 0
            print(f"  ✅ Generated: {output_tokens} tokens in {gen_time:.2f}s ({tokens_per_sec:.1f} tok/s)")

            # ── Step 5: Decode ────────────────────────────────────────
            print(f"  ⏳ Decoding...")
            output_text = processor.decode(
                generated_ids[0][input_tokens:],
                skip_special_tokens=False,
            )

            # Strip markdown wrappers if present
            clean_text = output_text.replace("```json", "").replace("```", "").strip()
            print(f"  ✅ Decoded: {len(clean_text)} chars")

        # ── Step 6: Parse JSON ────────────────────────────────────
        try:
            parsed_json = json.loads(clean_text)
            num_fields = len(parsed_json) if isinstance(parsed_json, dict) else 1
            print(f"  ✅ Parsed as JSON: {num_fields} fields")
        except json.JSONDecodeError:
            parsed_json = {"full_raw_text": clean_text}
            print(f"  ⚠️  Not valid JSON — returned as raw text")

        total_time = round(time.time() - start_time, 2)
        print(f"\n  🏁 DONE — Request #{req_id} completed in {total_time}s")
        print(f"{'='*60}\n")

        return {
            "success": True,
            "data": parsed_json,
            "processing_time_seconds": total_time,
        }

    except Exception as e:
        total_time = round(time.time() - start_time, 2)
        print(f"  ❌ ERROR: {e}")
        print(f"  🏁 FAILED — Request #{req_id} after {total_time}s")
        print(f"{'='*60}\n")
        return {
            "success": False,
            "error": str(e),
            "processing_time_seconds": total_time,
        }


# ── Health check ─────────────────────────────────────────────────────────────
@app.get("/health")
async def health():
    return {
        "status": "ok",
        "model_loaded": model is not None,
        "device": device,
    }


if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=8000)
