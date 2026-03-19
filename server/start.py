"""
start.py  —  One-click startup script.

1. Clears all Python/CUDA/GPU cache
2. Verifies llama.cpp server is running
3. Starts the FastAPI server via uvicorn

Usage: python start.py
"""
from __future__ import annotations

import gc
import logging
import subprocess
import sys
import time
import urllib.request

logging.basicConfig(level=logging.INFO, format="%(asctime)s │ %(levelname)s │ %(message)s")
logger = logging.getLogger("startup")


def clear_cache() -> None:
    """Clear all Python object caches and GPU VRAM."""
    logger.info("🧹 Clearing memory caches…")
    gc.collect()
    try:
        import torch
        if torch.cuda.is_available():
            torch.cuda.empty_cache()
            torch.cuda.synchronize()
            free = torch.cuda.mem_get_info()[0] / 1e9
            total = torch.cuda.get_device_properties(0).total_memory / 1e9
            logger.info(f"GPU: {torch.cuda.get_device_name(0)} | Free VRAM: {free:.2f}/{total:.2f} GB")
        else:
            logger.info("No CUDA GPU detected — running CPU-only mode")
    except ImportError:
        logger.info("PyTorch not installed — skipping GPU cache clear")
    gc.collect()
    logger.info("✅ Cache cleared")


def check_llama_server(url: str = "http://localhost:8080/health", attempts: int = 3) -> bool:
    """Verify llama.cpp server is running."""
    for i in range(attempts):
        try:
            req = urllib.request.Request(url, method="GET")
            with urllib.request.urlopen(req, timeout=3) as resp:
                if resp.status == 200:
                    logger.info(f"✅ llama.cpp server is running at {url}")
                    return True
        except Exception:
            if i < attempts - 1:
                logger.warning(f"llama.cpp not ready, retrying in 2s… ({i+1}/{attempts})")
                time.sleep(2)
    return False


def main() -> None:
    clear_cache()

    from config.settings import LLAMA_SERVER_URL, SERVER_HOST, SERVER_PORT

    llama_health = LLAMA_SERVER_URL.replace("/v1", "/health")
    llama_ok = check_llama_server(llama_health)
    if not llama_ok:
        logger.warning(
            "⚠️  llama.cpp server not reachable. Start it first:\n"
            "  .\\bin\\llama-server.exe -m models\\Qwen2.5-VL-3B-Instruct-Q4_K_M.gguf "
            "-ngl 99 --port 8080 -c 4096\n"
            "Continuing anyway — /extract will fail until LLM is online."
        )

    logger.info(f"🚀 Starting FastAPI server on {SERVER_HOST}:{SERVER_PORT}")
    subprocess.run([
        sys.executable, "-m", "uvicorn",
        "main:app",
        "--host", SERVER_HOST,
        "--port", str(SERVER_PORT),
        "--workers", "1",        # single worker — GPU models are not fork-safe
        "--log-level", "info",
        "--no-access-log",
    ], check=True)


if __name__ == "__main__":
    main()
