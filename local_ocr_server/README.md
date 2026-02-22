# Local OCR Server with GLM-OCR

This server creates a local, private OCR API that extracts structured JSON data from images using the `zai-org/GLM-OCR` model.

## Features
- Fast API endpoint for local network usage
- Uses 8-bit quantization for optimized VRAM usage
- 100% Ephemeral - no data/images are saved to disk
- Provides clean snake_case JSON response

## Requirements
Ensure you have Python 3.9+ and CUDA installed (for GPU acceleration).

## Installation

```bash
cd local_ocr_server
pip install -r requirements.txt
```

## Running the Server

```bash
uvicorn main:app --host 0.0.0.0 --port 8000
```
This will start the server on port 8000, accessible from other devices on the same WiFi network.

## Testing with cURL

```bash
curl -X POST "http://localhost:8000/extract" \
  -H "accept: application/json" \
  -H "Content-Type: multipart/form-data" \
  -F "image=@/path/to/test_image.jpg"
```
