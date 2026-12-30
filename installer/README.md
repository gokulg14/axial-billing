# AXIAL Billing — Windows Installer Build Guide

## Prerequisites
1. Flutter Windows toolchain (tested on Flutter 3.47.9 / Dart 3.13.7 with Visual Studio Community 2026 Desktop C++ workload and Windows 10 SDK).
2. **Inno Setup 6.7 or 7.x** installed on the build machine (`iscc.exe` in PATH or default install location).
3. **Microsoft Visual C++ Redistributable (x64)**:
   - Download `vc_redist.x64.exe` from Microsoft (`https://aka.ms/vs/17/release/vc_redist.x64.exe`).
   - Place the file at `installer\redist\vc_redist.x64.exe` (this folder is gitignored so binaries are not committed).

## Build Steps
1. Set the initial Owner bootstrap password in your shell environment (never hardcode or commit it):
   ```bat
   set OWNER_INITIAL_PASSWORD=<your-owner-password>
   ```
2. Run `build.bat` from the repository root (`axial_billing\`):
   ```bat
   build.bat
   ```
   This builds `build\windows\x64\runner\Release\axial_billing.exe` and its DLL/data bundle.
3. Compile the installer with Inno Setup:
   ```bat
   iscc installer\axial_setup.iss
   ```
   The installer output is written to `dist\axial_billing_setup_0.1.0.exe`.
   To override version at compile time:
   ```bat
   iscc /DMyAppVersion=0.1.0 installer\axial_setup.iss
   ```

## Clean-Machine Verification Checklist
- Install on clean **Windows 10 (64-bit)** and **Windows 11 (64-bit)** VMs or test PCs without Visual Studio or Flutter installed.
- Verify VC++ Redistributable installs silently only when missing (`HKLM\SOFTWARE\Microsoft\VisualStudio\14.0\VC\Runtimes\x64\Installed <> 1`).
- Launch AXIAL Billing, verify First-Time Setup, take a sample bill/backup, uninstall AXIAL Billing from Settings -> Apps, reinstall, and confirm existing shop database/backups under `%APPDATA%\Axial\Billing` remain intact.

## Licensing & SmartScreen Notes
- **Inno Setup License**: Inno Setup is free software under the Inno Setup License (`https://jrsoftware.org/files/is/license.txt`) and may be used to distribute commercial/proprietary applications without fee.
- **Windows SmartScreen**: Unsigned installers (`axial_billing_setup_*.exe`) will display a Windows Defender SmartScreen *"Windows protected your PC"* prompt on fresh PCs until signed with a code-signing certificate (Authenticode EV/OV signing planned for Phase 2).
