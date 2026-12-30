@echo off
setlocal

if "%OWNER_INITIAL_PASSWORD%"=="" (
  echo Error: OWNER_INITIAL_PASSWORD environment variable is not set.
  echo Set it before running build.bat, for example:
  echo   set OWNER_INITIAL_PASSWORD=YourStrongPassword
  exit /b 1
)

echo Building AXIAL Billing release binary for Windows...
@flutter build windows --release --dart-define=OWNER_INITIAL_PASSWORD=%OWNER_INITIAL_PASSWORD%
if errorlevel 1 (
  echo Release build failed.
  exit /b %errorlevel%
)

echo Build completed: build\windows\x64\runner\Release
endlocal
