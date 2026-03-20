"""
main.py  —  FastAPI production server for the LangGraph OCR pipeline.

Endpoints:
  POST /extract        — Main OCR endpoint (called by Flutter app)
  POST /feedback       — Human-in-the-loop response (approve/reject with corrections)
  GET  /health         — Health check (LLM + system status)
  GET  /stats          — Pipeline statistics from long-term memory

Usage:
  uvicorn main:app --host 0.0.0.0 --port 8000
"""
from __future__ import annotations

import base64
import gc
import logging
import os
import time
import uuid
from contextlib import asynccontextmanager
from typing import Optional

from fastapi import FastAPI, File, HTTPException, UploadFile, Depends, Security
from fastapi.security.api_key import APIKeyHeader
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse, StreamingResponse
from pydantic import BaseModel
import json
import asyncio

from config.settings import MAX_UPLOAD_MB, SERVER_HOST, SERVER_PORT, LOG_LEVEL, GROQ_API_KEY, API_AUTH_TOKEN

# ── Logging ────────────────────────────────────────────────────────────
logging.basicConfig(
    level=getattr(logging, LOG_LEVEL, logging.INFO),
    format="%(asctime)s │ %(name)s │ %(levelname)s │ %(message)s",
)
logger = logging.getLogger("server")

# ── Valid MIME types ───────────────────────────────────────────────────
VALID_MIME_TYPES = frozenset(
    {"image/jpeg", "image/jpg", "image/png", "image/webp", "image/bmp"})
MAX_FILE_BYTES = MAX_UPLOAD_MB * 1024 * 1024

# ── Global pipeline (compiled once at startup) ─────────────────────────
_pipeline = None
_pending_sessions: dict[str, dict] = {}  # session_id → session data
SESSION_TTL_SECONDS = 3600  # sessions older than 1h are pruned


def _prune_stale_sessions() -> None:
    """Remove sessions older than SESSION_TTL_SECONDS to prevent memory leaks."""
    now = time.time()
    stale = [
        sid for sid, data in _pending_sessions.items()
        if now - data.get("created_at", now) > SESSION_TTL_SECONDS
    ]
    for sid in stale:
        _pending_sessions.pop(sid, None)
    if stale:
        logger.info(f"Pruned {len(stale)} stale session(s)")


@asynccontextmanager
async def lifespan(app: FastAPI):
    global _pipeline
    gc.collect()

    # Check Groq API key
    if not GROQ_API_KEY:
        logger.error(
            "⚠️ GROQ_API_KEY not set! Get one at https://console.groq.com/keys")
    else:
        logger.info("✅ Groq API key configured")

    logger.info("🚀 Compiling LangGraph pipeline…")
    try:
        from graph.pipeline import get_compiled_graph
        _pipeline = get_compiled_graph()
        logger.info("✅ LangGraph pipeline ready")
    except Exception as e:
        logger.error(f"Failed to compile pipeline: {e}")
        _pipeline = None

    yield

    gc.collect()
    logger.info("Server shutdown complete")


# ── App ────────────────────────────────────────────────────────────────
app = FastAPI(
    title="MediPackages OCR Server (Groq Vision)",
    version="4.0.0",
    description="Groq-powered medical OCR: Image → Extraction → Validation → Package Matching",
    lifespan=lifespan,
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=os.getenv("CORS_ORIGINS", "*").split(","),
    allow_methods=["*"],
    allow_headers=["*"],
)

# ── Security ───────────────────────────────────────────────────────────
api_key_header = APIKeyHeader(name="X-API-Key", auto_error=False)


def get_api_key(api_key_header: str = Security(api_key_header)):
    if api_key_header == API_AUTH_TOKEN:
        return api_key_header
    logger.warning(
        "Unauthorized access attempt with invalid or missing API Key")
    raise HTTPException(
        status_code=403,
        detail="Could not validate credentials",
    )


# ── Request models ─────────────────────────────────────────────────────
class FeedbackRequest(BaseModel):
    session_id: str
    decision: str          # "approved" or "rejected"
    reason: Optional[str] = ""
    corrections: Optional[dict] = None   # {field_name: corrected_value}


# ── Helper ─────────────────────────────────────────────────────────────
def _detect_mime(upload: UploadFile) -> str:
    mime = getattr(upload, "content_type", None)
    if not mime or mime in ("application/octet-stream", "application/x-www-form-urlencoded"):
        filename = (upload.filename or "").lower()
        if filename.endswith(".png"):
            return "image/png"
        if filename.endswith(".webp"):
            return "image/webp"
        return "image/jpeg"
    return mime


async def _run_pipeline_async(state: dict | None, config: dict) -> dict:
    """Run the pipeline asynchronously and return final state."""
    final_state = state or {}
    async for event in _pipeline.astream(state, config=config, stream_mode="values"):
        final_state = event
    return final_state


# ── Routes ─────────────────────────────────────────────────────────────
@app.post("/extract")
async def extract_ocr(image: UploadFile = File(...), api_key: str = Depends(get_api_key)):
    """
    Extract structured medical data from an uploaded document image.
    Returns the same JSON schema as before for full Flutter compatibility.
    """
    if _pipeline is None:
        raise HTTPException(503, "Pipeline not initialized")

    # Validate MIME type
    mime_type = _detect_mime(image)
    if mime_type not in VALID_MIME_TYPES:
        raise HTTPException(415, f"Unsupported file type: {mime_type}")

    # Read & size-check iteratively to avoid memory bombs
    try:
        contents = bytearray()
        while chunk := await image.read(1024 * 1024):  # 1MB chunks
            contents.extend(chunk)
            if len(contents) > MAX_FILE_BYTES:
                await image.close()
                raise HTTPException(
                    413, f"File too large. Max: {MAX_UPLOAD_MB}MB")
        contents = bytes(contents)
    except HTTPException:
        raise
    except Exception as e:
        logger.error(f"File upload error: {e}")
        raise HTTPException(400, "Failed to read upload")
    finally:
        await image.close()

    logger.info(
        f"Processing: {image.filename} ({len(contents)/1024:.0f}KB, {mime_type})")

    # Resize image to reduce LLM token count for vision model
    import io
    from PIL import Image
    try:
        with Image.open(io.BytesIO(contents)) as pil_img:
            if pil_img.mode in ("RGBA", "P"):
                pil_img = pil_img.convert("RGB")

            max_dim = 1024
            if max(pil_img.size) > max_dim:
                ratio = max_dim / max(pil_img.size)
                new_size = (int(pil_img.size[0] * ratio),
                            int(pil_img.size[1] * ratio))
                pil_img = pil_img.resize(new_size, Image.Resampling.LANCZOS)

                buffer = io.BytesIO()
                pil_img.save(buffer, format="JPEG", quality=85)
                contents = buffer.getvalue()
                mime_type = "image/jpeg"
                logger.info(
                    f"Image resized to {new_size} ({len(contents)/1024:.0f}KB) to optimize API tokens")
    except Exception as e:
        logger.warning(
            f"Failed to resize image, continuing with original: {e}")

    session_id = str(uuid.uuid4())
    image_b64 = base64.b64encode(contents).decode("utf-8")
    del contents  # free early

    # Initial state
    initial_state = {
        "session_id": session_id,
        "image_b64": image_b64,
        "mime_type": mime_type,
        "retry_count": 0,
        "supervisor_notes": [],
    }

    config = {"configurable": {"thread_id": session_id}}

    async def event_generator():
        start_t = time.time()
        yield f"data: {json.dumps({'status': 'progress', 'message': 'Image pre-processing completed.'})}\n\n"

        try:
            final_state = initial_state

            # Phase A: OCR → Extraction → Validation → INTERRUPT (always)
            async for event in _pipeline.astream(initial_state, config=config, stream_mode="values"):
                final_state = event

                notes = event.get("supervisor_notes", [])
                msg = notes[-1] if notes else "Pipeline step completed..."
                yield f"data: {json.dumps({'status': 'progress', 'message': msg})}\n\n"

                # Check interruption (human review point)
                if event.get("__interrupt__") or "__interrupt__" in event:
                    final_state["__interrupted__"] = True
                    break

            elapsed = time.time() - start_t

            # Phase A complete → always send pending_review with AI Doctor summary
            extracted = final_state.get("extracted", {})
            validation = final_state.get("validation", {})

            # Store session for resume
            _pending_sessions[session_id] = {
                "thread_id": session_id,
                "extracted": extracted,
                "validation": validation,
                "retry_count": 0,
                "image_b64": image_b64,
                "mime_type": mime_type,
                "raw_text": final_state.get("raw_text", ""),
                "vision_text": final_state.get("vision_text", ""),
                "created_at": time.time(),
            }

            # Prune old sessions on each new request to avoid unbounded growth
            _prune_stale_sessions()

            resp = {
                "success": True,
                "status": "pending_review",
                "session_id": session_id,
                "message": "AI Doctor summary ready — please verify.",
                "preview": extracted,
                "validation": validation,
                "processing_time_seconds": round(elapsed, 2),
            }
            logger.info(
                f"✅ Phase A complete in {elapsed:.2f}s — awaiting user verification")
            yield f"data: {json.dumps(resp)}\n\n"

        except Exception as e:
            logger.exception("Pipeline streaming error")
            yield f"data: {json.dumps({'success': False, 'status': 'error', 'error': str(e)})}\n\n"

    return StreamingResponse(event_generator(), media_type="text/event-stream")


@app.post("/feedback")
async def submit_feedback(req: FeedbackRequest, api_key: str = Depends(get_api_key)):
    """
    Human-in-the-loop feedback endpoint.
    - Approved: resumes pipeline → package matching → final result
    - Rejected: stores rejection in memory, returns retry_available
    """
    session_id = req.session_id
    if session_id not in _pending_sessions:
        raise HTTPException(404, f"No pending session: {session_id}")

    if req.decision not in ("approved", "rejected"):
        raise HTTPException(400, "decision must be 'approved' or 'rejected'")

    session = _pending_sessions[session_id]

    if req.decision == "rejected":
        # Store rejection in memory for learning
        try:
            from memory.sqlite_store import AgentMemory
            mem = AgentMemory()
            request_id = mem.create_request(
                session_id, session.get("raw_text", ""))
            mem.update_request(request_id, session.get(
                "extracted", {}), status="rejected")
            mem.store_feedback(
                request_id=request_id,
                decision="rejected",
                reason=req.reason or "User rejected AI Doctor summary",
            )
            logger.info(
                f"❌ Rejection stored in memory (request {request_id}): {req.reason}")
        except Exception as e:
            logger.warning(f"Failed to store rejection: {e}")

        retry_count = session.get("retry_count", 0)
        can_retry = retry_count < 3

        return {
            "success": True,
            "status": "rejected",
            "message": "Rejection stored. AI will learn from this.",
            "retry_available": can_retry,
            "retry_count": retry_count,
        }

    # User approved → Phase B: resume pipeline (package matching → supervisor)
    config = {"configurable": {"thread_id": session_id}}

    # Merge session data with user feedback
    resume_state = {
        "session_id": session_id,
        "extracted": session.get("extracted", {}),
        "validation": session.get("validation", {}),
        "image_b64": session.get("image_b64", ""),
        "mime_type": session.get("mime_type", "image/jpeg"),
        "human_decision": "approved",
        "human_reason": req.reason or "",
        "human_correction": req.corrections or {},
    }

    # Apply corrections if provided
    if req.corrections:
        for field, value in req.corrections.items():
            resume_state["extracted"][field] = value

    try:
        # Update the state with user feedback
        _pipeline.update_state(config, resume_state)
        # Resume the pipeline
        result = await _run_pipeline_async(None, config)
        _pending_sessions.pop(session_id, None)

        final = result.get("final_response", {})
        if not final:
            logger.warning(
                "Pipeline returned no final_response. Constructing fallback.")
            final = {
                "success": True,
                "data": {
                    **resume_state.get("extracted", {}),
                    "_agentic_data": {
                        "best_packages": result.get("best_packages", [])
                    }
                }
            }

        # Store approval in memory
        try:
            from memory.sqlite_store import AgentMemory
            mem = AgentMemory()
            request_id = mem.create_request(
                session_id, session.get("raw_text", ""))
            mem.update_request(request_id, session.get(
                "extracted", {}), status="completed")
            mem.store_feedback(request_id=request_id, decision="approved")
        except Exception as e:
            logger.warning(f"Failed to store approval: {e}")

        return final
    except HTTPException:
        raise
    except Exception as e:
        logger.exception("Feedback processing error")
        raise HTTPException(
            500, "Internal Server Error during feedback processing")


@app.post("/retry")
async def retry_extraction(req: FeedbackRequest, api_key: str = Depends(get_api_key)):
    """
    Re-run extraction with rejection context from memory.
    Uses the same image but with improved prompts.
    """
    session_id = req.session_id
    if session_id not in _pending_sessions:
        raise HTTPException(404, f"No pending session: {session_id}")

    session = _pending_sessions[session_id]
    retry_count = session.get("retry_count", 0) + 1

    if retry_count > 3:
        _pending_sessions.pop(session_id, None)
        return {
            "success": False,
            "status": "max_retries",
            "message": "Maximum retry attempts reached. Please try scanning again.",
        }

    # Re-run Phase A with the same image
    image_b64 = session.get("image_b64", "")
    mime_type = session.get("mime_type", "image/jpeg")

    if not image_b64:
        raise HTTPException(400, "No image data available for retry")

    new_session_id = str(uuid.uuid4())
    initial_state = {
        "session_id": new_session_id,
        "image_b64": image_b64,
        "mime_type": mime_type,
        "retry_count": retry_count,
        "supervisor_notes": [],
    }
    config = {"configurable": {"thread_id": new_session_id}}

    async def event_generator():
        start_t = time.time()
        yield f"data: {json.dumps({'status': 'progress', 'message': f'Retry {retry_count}/3 — re-analyzing with improved prompts...'})}\n\n"

        try:
            final_state = initial_state
            async for event in _pipeline.astream(initial_state, config=config, stream_mode="values"):
                final_state = event
                notes = event.get("supervisor_notes", [])
                msg = notes[-1] if notes else "Pipeline step completed..."
                yield f"data: {json.dumps({'status': 'progress', 'message': msg})}\n\n"
                if event.get("__interrupt__") or "__interrupt__" in event:
                    final_state["__interrupted__"] = True
                    break

            elapsed = time.time() - start_t
            extracted = final_state.get("extracted", {})
            validation = final_state.get("validation", {})

            # Store new session
            _pending_sessions.pop(session_id, None)  # remove old
            _pending_sessions[new_session_id] = {
                "thread_id": new_session_id,
                "extracted": extracted,
                "validation": validation,
                "retry_count": retry_count,
                "image_b64": image_b64,
                "mime_type": mime_type,
                "raw_text": final_state.get("raw_text", ""),
                "vision_text": final_state.get("vision_text", ""),
                "created_at": time.time(),
            }

            resp = {
                "success": True,
                "status": "pending_review",
                "session_id": new_session_id,
                "message": f"Retry {retry_count}/3 — AI Doctor summary re-generated.",
                "preview": extracted,
                "validation": validation,
                "processing_time_seconds": round(elapsed, 2),
            }
            logger.info(f"✅ Retry {retry_count} complete in {elapsed:.2f}s")
            yield f"data: {json.dumps(resp)}\n\n"

        except Exception as e:
            logger.exception("Retry pipeline error")
            yield f"data: {json.dumps({'success': False, 'status': 'error', 'error': str(e)})}\n\n"

    return StreamingResponse(event_generator(), media_type="text/event-stream")


@app.get("/health")
async def health():
    """Health check: Groq API reachability + pipeline status."""
    llm_ok = False
    try:
        from tools.llm_tool import check_llm_connection
        llm_ok = check_llm_connection()
    except Exception:
        pass

    status = "healthy" if (llm_ok and _pipeline is not None) else "degraded"
    code = 200 if status == "healthy" else 503

    return JSONResponse(status_code=code, content={
        "status": status,
        "mode": "Groq Vision OCR v4",
        "pipeline_ready": _pipeline is not None,
        "groq_reachable": llm_ok,
        "pending_sessions": len(_pending_sessions),
    })


@app.get("/stats")
async def stats(api_key: str = Depends(get_api_key)):
    """Return pipeline statistics from long-term memory."""
    try:
        from memory.sqlite_store import AgentMemory
        mem = AgentMemory()
        return {
            "top_rejection_patterns": mem.get_top_rejection_patterns(limit=10),
            "recent_approvals_count": len(mem.get_recent_approvals(limit=50)),
        }
    except Exception as e:
        raise HTTPException(500, str(e))


# ── Dev entry point ────────────────────────────────────────────────────
if __name__ == "__main__":
    import uvicorn
    uvicorn.run("main:app", host=SERVER_HOST, port=SERVER_PORT, reload=False)
