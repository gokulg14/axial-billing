# AXIAL Billing

Offline Windows GST billing and stock management application built with Flutter and SQLite.

## Requirements
- Windows 10 or Windows 11 (64-bit)
- Flutter `3.47.9` (Dart `3.13.7`)
- Visual Studio Desktop development with C++ workload (Windows 10/11 SDK)
- 4 static Noto Sans / Noto Sans Malayalam TTF fonts in `assets/fonts/`

## Build & Run (Development)
1. Install dependencies and generate code:
   ```powershell
   flutter pub get
   dart run build_runner build
   flutter gen-l10n
   ```
2. Run static analysis and tests:
   ```powershell
   flutter analyze
   flutter test
   ```
   To run without the 20k-row performance test:
   ```powershell
   flutter test -x perf
   ```
3. Run locally with an Owner seed password (only needed on first database creation when enabling Owner Tools):
   ```powershell
   flutter run -d windows --dart-define=OWNER_INITIAL_PASSWORD=<password>
   ```

## Build Release & Windows Installer
1. Set `OWNER_INITIAL_PASSWORD` in your environment and run:
   ```bat
   build.bat
   ```
2. Follow [installer/README.md](installer/README.md) to place `vc_redist.x64.exe` in `installer\redist\` and compile `installer\axial_setup.iss` with Inno Setup.

## Data Location
Live database, backups safety copies, and logs are stored per Windows user under `%APPDATA%\Axial\Billing\` (`axial.db`, `logs\`, `safety\`, `assets\`).
