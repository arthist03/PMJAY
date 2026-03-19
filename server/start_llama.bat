@echo off
echo.
echo ===========================================================
echo  Starting Qwen2.5-VL-7B llama-server (GPU Optimized)
echo ===========================================================
echo.
echo GPU Flags:
echo   -ngl 99        = All model layers on GPU
echo   --flash-attn   = Flash Attention (faster generation)
echo   -c 4096        = Context limit
echo.

.\bin\llama-server.exe ^
  -m models\Qwen2.5-VL-7B-Instruct-Q4_K_M.gguf ^
  -ngl 99 ^
  --flash-attn on ^
  -c 4096 ^
  --port 8080 ^
  --host 127.0.0.1

pause
