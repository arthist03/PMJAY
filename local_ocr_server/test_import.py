"""Diagnostic script - run: python test_import.py"""
import sys
print(f"Python: {sys.version}")

# 1) Check transformers version
try:
    import transformers
    print(f"transformers: {transformers.__version__}")
except Exception as e:
    print(f"transformers MISSING: {e}")
    sys.exit(1)

# 2) Check key dependencies
for mod in ["torch", "PIL", "torchvision", "accelerate", "tiktoken", "einops", "sentencepiece"]:
    try:
        __import__(mod)
        print(f"  {mod}: OK")
    except ImportError:
        print(f"  {mod}: MISSING")

# 3) Try direct import (bypasses lazy loading wrapper)
print("\n--- Direct Import Test ---")
try:
    from transformers.models.auto.processing_auto import AutoProcessor
    print("AutoProcessor: OK (direct)")
except Exception as e:
    print(f"AutoProcessor FAILED (direct): {e}")

try:
    from transformers.models.auto.modeling_auto import AutoModelForImageTextToText
    print("AutoModelForImageTextToText: OK (direct)")
except Exception as e:
    print(f"AutoModelForImageTextToText FAILED (direct): {e}")

# 4) Try top-level import
print("\n--- Top-level Import Test ---")
try:
    from transformers import AutoProcessor
    print("AutoProcessor: OK (top-level)")
except Exception as e:
    print(f"AutoProcessor FAILED (top-level): {e}")

try:
    from transformers import AutoModelForImageTextToText
    print("AutoModelForImageTextToText: OK (top-level)")
except Exception as e:
    print(f"AutoModelForImageTextToText FAILED (top-level): {e}")

# 5) Try loading the GLM-OCR processor
print("\n--- GLM-OCR Processor Test ---")
try:
    from transformers.models.auto.processing_auto import AutoProcessor
    proc = AutoProcessor.from_pretrained("zai-org/GLM-OCR")
    print(f"Processor loaded: {type(proc)}")
except Exception as e:
    print(f"Processor load FAILED: {e}")
