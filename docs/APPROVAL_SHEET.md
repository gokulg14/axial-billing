# AXIAL Billing — Client Approval & Sign-Off Sheet

**Build Version:** `0.1.0+1` (Prototype)  
**Demo Date:** ____________________  
**Client / Store Name:** ________________________________________  
**Presenter / Engineer:** _______________________________________

---

## 1. Prototype Feature Acceptance

| # | Module / Capability | Approved (Yes / No) | Notes |
|---|---|---|---|
| 1 | Login, First-Time Setup, Admin/User/Owner roles & Audit Log | | |
| 2 | Company Setup Wizard, Kerala/Other-State GSTIN & Tax Rates | | |
| 3 | Financial-Year Numbering (`INV/FY/NNNN`, `PUR/FY/NNNN`) | | |
| 4 | Items, HSN Validation, Auto Barcodes (`AX...`) & Stock Ledger | | |
| 5 | Customers & Suppliers (Walk-in Protection & Duplicate Phone Check) | | |
| 6 | Sales Billing (`F2`/`F5`/`F8`, Barcode Scan, Edit & Cancel) | | |
| 7 | Purchase Entry (`F5`, Supplier Duplicate Check, Price Update) | | |
| 8 | Dashboard KPIs, 7-Day Chart & 4 Reports (PDF / CSV Export) | | |
| 9 | Printing: A4 Tax Invoice, 58/80 mm Receipt & A4 Barcode Labels | | |
| 10 | Backup & Restore (Folder / USB Drives, Startup Restore & Safety Copy) | | |
| 11 | Full Malayalam UI (`app_ml.arb`) & Malayalam Bill Printing (`PrintStrings`) | | |
| 12 | Windows Installer (`axial_billing_setup_0.1.0.exe`, Data Preserved on Uninstall) | | |

---

## 2. Numbered Change Requests (From Demo / Review)

| CR # | Screen / Area | Requested Change | Priority (Must / Should / Nice) | Target (Prototype Fix / Phase 2) |
|---|---|---|---|---|
| 1 | | | | |
| 2 | | | | |
| 3 | | | | |
| 4 | | | | |
| 5 | | | | |

---

## 3. Deferred to Phase 2

- Windows 7 legacy support decision (current release targets 64-bit Windows 10 & Windows 11).
- Multi-terminal / two-computer LAN data sharing.
- Cloud / Google Drive automated backup sync.
- Sales returns / credit-debit notes module.
- Bulk Excel/CSV item & opening-stock import screen.
- Direct thermal ZPL/TSPL label printer command driver.
- Per-PC license key activation & enforcement.
- Authenticode code signing certificate for Windows SmartScreen.
- Idle auto-lock timeout enforcement (`idle_lock_minutes` setting stored and reserved for Phase 2).
- Final human review of `check` rows in `axial_billing/docs/TRANSLATION_REVIEW.csv`.

---

## 4. Signatures

| Role | Name | Signature | Date |
|---|---|---|---|
| Client Representative | | | |
| Project Lead / Developer | | | |
