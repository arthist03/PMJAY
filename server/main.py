"""
🏥 Simple Medical OCR Server
Uses Qwen2.5-VL-3B via local chandra-ocr inference
"""
import os
import io
import base64
import time
import logging
import warnings

from fastapi import FastAPI, UploadFile, File
from fastapi.middleware.cors import CORSMiddleware
from PIL import Image

# 1. Suppress all unnecessary warnings
warnings.filterwarnings("ignore")
logging.getLogger("transformers").setLevel(logging.ERROR)

# 2. Configure environment for GPU and Half-Precision BEFORE importing chandra
os.environ["MODEL_CHECKPOINT"] = "Qwen/Qwen2.5-VL-3B-Instruct"
os.environ["TORCH_DEVICE"] = "cuda"
os.environ["TORCH_DTYPE"] = "bfloat16"

# 3. Patch Chandra's Qwen3 logic to work with the Qwen2.5 model 
from transformers import Qwen2_5_VLForConditionalGeneration, Qwen2_5_VLProcessor
import chandra.model.hf as chandra_hf
chandra_hf.Qwen3VLForConditionalGeneration = Qwen2_5_VLForConditionalGeneration
chandra_hf.Qwen3VLProcessor = Qwen2_5_VLProcessor

# 4. Import Chandra components
from chandra.settings import settings
from chandra.model import InferenceManager
from chandra.model.schema import BatchInputItem

# Setup App
app = FastAPI(title="Chandra OCR Server")
app.add_middleware(CORSMiddleware, allow_origins=["*"], allow_methods=["*"], allow_headers=["*"])
logger = logging.getLogger("chandra_server")
logging.basicConfig(level=logging.INFO)

# Load Model Globally
logger.info("loading 3B Vision Model into GPU...")
vision_manager = InferenceManager(method="hf")
logger.info("✅ Model Ready")


@app.post("/extract")
def extract_ocr(image: UploadFile = File(...)):
    start_t = time.time()
    logger.info(f"Processing image: {image.filename}")
    
    try:
        # Read and Convert Image
        contents = image.file.read()
        pil_image = Image.open(io.BytesIO(contents)).convert("RGB")
        
        # Scale if necessary
        min_dim = settings.MIN_IMAGE_DIM
        if pil_image.width < min_dim or pil_image.height < min_dim:
            scale = min_dim / min(pil_image.width, pil_image.height)
            new_size = (int(pil_image.width * scale), int(pil_image.height * scale))
            pil_image = pil_image.resize(new_size, Image.Resampling.LANCZOS)
            
        # Run OCR Inference
        batch = [BatchInputItem(image=pil_image)]
        results = vision_manager.generate(batch)
        
        if results[0].error:
            raise RuntimeError("Chandra OCR extraction failed.")
        
        raw_text = results[0].markdown
        logger.info(f"✅ OCR Done in {time.time() - start_t:.2f}s | {len(raw_text)} chars")
        
        # Return exact simple structure Flutter app currently expects
        return {
            "success": True,
            "data": {
                "full_raw_text": raw_text,
                "doctor_name": "",
                "qualifications": "",
                "clinic_name": "",
                "clinic_address": "",
                "patient_name": "",
                "patient_age": None,
                "patient_gender": "",
                "date": "",
                "diagnosis": "",
                "chief_complaints": [],
                "medications": [],
                "lab_tests": [],
                "procedures": [],
                "vitals": {"bp": "", "pulse": "", "temperature": "", "spo2": "", "weight": ""},
                "follow_up_date": "",
                "_validation": {
                    "confidence": 1.0, "issues": [], "drugs_verified": 0, "drugs_total": 0
                }
            },
            "processing_time_seconds": round(time.time() - start_t, 2),
        }

    except Exception as e:
        logger.exception(f"❌ Error processing image")
        return {"success": False, "error": str(e)}

@app.get("/health")
def health():
    return {"status": "ok", "mode": "Local Chandra OCR 3B GPU"}

if __name__ == "__main__":
    import uvicorn
    uvicorn.run("main:app", host="0.0.0.0", port=8000)