# AXIAL Billing — QA Checklist & Manual Verification Guide

This checklist documents tests `T1`–`T20` from M9. Automated coverage lives in `test/qa/qa_regression_test.dart`, `test/qa/screen_sweep_test.dart`, and `test/perf/reports_perf_test.dart`. Items marked **[MANUAL]** require real Windows hardware, real OS process termination, or a clean Windows VM.

---

## Automated Tests (`T1`–`T20`) Summary

- **`T1`–`T9`, `T11`–`T17`, `T19`–`T20`**: Automated in `test/qa/qa_regression_test.dart` (`flutter test -x perf`).
- **`T10` (Layouts & PDF build)**: Automated with `FakePrinterGateway` in `test/qa/qa_regression_test.dart` + physical print check below (`[MANUAL]`).
- **`T14` (Service rollback & integrity)**: Automated with throwing `AuditService` in `test/qa/qa_regression_test.dart` + hard process-kill check below (`[MANUAL]`).
- **`T16` (`.iss` script safety)**: Automated in `test/qa/qa_regression_test.dart` & `test/installer/installer_script_test.dart` + clean-machine uninstall/reinstall check below (`[MANUAL]`).
- **`T18` (20k invoices budget)**: Automated in `test/qa/qa_regression_test.dart` (`@Tags(['perf'])`) and `test/perf/reports_perf_test.dart`.
- **`T19` (Route matrix)**: Automated in `test/qa/qa_regression_test.dart` + cold-start check on a 4 GB PC (`[MANUAL]`).

---

## Manual Checks Required Before Client Handover

### 1. Clean Windows 10 & Windows 11 Installer + Uninstall (`T16`) `[MANUAL]`
- **Precondition**: Build `dist\axial_billing_setup_0.1.0.exe` with `installer\redist\vc_redist.x64.exe` present.
- **Steps**:
  1. Run the installer on a clean 64-bit Windows 10/11 PC (without Flutter or Visual Studio).
  2. Confirm `vc_redist.x64.exe` installs silently if missing, and AXIAL opens without missing DLL errors.
  3. Complete setup, add 1 item and 1 invoice, and confirm files exist in `%APPDATA%\Axial\Billing\axial.db`.
  4. Uninstall AXIAL Billing from **Windows Settings -> Apps**, then verify `%APPDATA%\Axial\Billing\axial.db` and `backups`/`safety` still exist untouched.
  5. Reinstall AXIAL Billing and verify the existing item and invoice load immediately.
- **Expected Result**: All data survives uninstall + reinstall with zero data loss.

### 2. Real A4 Printer, 80 mm Thermal Printer & Barcode Label Sheet (`T10`) `[MANUAL]`
- **Steps**:
  1. Configure default A4 printer, thermal receipt printer (`80 mm` / `58 mm`), and label printer under **Settings -> Printers**.
  2. Print an A4 invoice via **Sales -> New Sale -> Save & Print (F8)** (with company logo, Kerala GSTIN, CGST+SGST, and Malayalam item name).
  3. Switch `Save & Print default format` to `Receipt` (`80 mm`) and print another bill; scan the Code 128 invoice barcode on the paper receipt.
  4. Print an A4 barcode label sheet (`3x8`, 70x37 mm) on sticker paper starting from slot 5 and scan printed stickers with a USB barcode scanner.
  5. Disconnect/power off a configured printer, click **Print**, and confirm **Printer \<name\> is offline or not ready** error message appears without crashing.
- **Expected Result**: Clean Malayalam & Latin output, scannable barcodes, exact label alignment, and graceful offline error handling.

### 3. USB Barcode Scanner & Single-Instance Lock `[MANUAL]`
- **Steps**:
  1. Open **Sales -> New Sale**, focus is already on item search; scan a barcode twice (`< 50 ms` keystroke cadence) with a hardware USB scanner.
  2. Launch a second instance of `AXIAL Billing` from the Start Menu while AXIAL is already running.
- **Expected Result**:
  - Scanner adds and increments line quantity without trapping the cursor or firing unintended shortcuts.
  - Second window displays *"AXIAL is already running on this computer."* and closes without corrupting `axial.db`.

### 4. Hard Process Kill During Save (`T14`) `[MANUAL]`
- **Steps**:
  1. Open **Backup**, take a baseline backup, then while saving a large batch or during active work, terminate `axial_billing.exe` via Windows Task Manager (**End task**).
  2. Reopen AXIAL Billing.
- **Expected Result**: WAL mode recovers cleanly; no partial/unbalanced invoice exists; `axial.db` passes integrity check on next backup/check.

### 5. Cold Startup on 4 GB RAM Target PC (`T19`) `[MANUAL]`
- **Steps**:
  1. Measure wall-clock launch time on a 4 GB RAM Windows 10/11 PC from desktop shortcut double-click to interactive **Login** screen.
  2. Log in as **Owner** (with `OWNER_INITIAL_PASSWORD` set at build time), reset a user password, open **Owner Tools -> Load demo data**, test **Export diagnostics**, and test **Remove demo data**.
  3. Verify `docs/TRANSLATION_REVIEW.csv` (`529` keys, `10` flagged `check`) with a native Malayalam shop reviewer and re-import any edits via `dart run tool/import_translation_sheet.dart`.
- **Expected Result**: Cold launch completes in under 5 seconds; Owner Tools, backup/restore restart cycle, and Malayalam wording pass client acceptance.
