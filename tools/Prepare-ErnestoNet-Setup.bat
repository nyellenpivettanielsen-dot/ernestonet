@echo off
setlocal
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0Prepare-ErnestoNet-Setup.ps1"
if errorlevel 1 (
  echo.
  echo O assistente terminou com erro. Leia a mensagem acima.
  pause
  exit /b 1
)
echo.
pause
