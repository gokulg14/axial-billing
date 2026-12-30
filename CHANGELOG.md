# Changelog

## 0.1.0 (Prototype)
- Initial offline Windows desktop billing prototype built with Flutter, Drift/SQLite (WAL mode), Riverpod, GoRouter, and PDF/printing libraries.
- Role-based access control (`Owner`, `Admin`, `User`), PBKDF2-HMAC-SHA256 authentication, and single-instance Windows lock.
- Store setup wizard, Indian state & GSTIN validation, tax rates, and financial-year document numbering (`INV/FY/NNNN`, `PUR/FY/NNNN`).
- Items, barcode auto-generation (`AX00000001+`), stock movement ledger, and customer/supplier parties with Walk-in protection.
- Integer-paise GST tax engine, sales entry/register (F2/F5/F8, edit & cancel), purchase entry/register, 7-day dashboard, and 4 GST/HSN/register reports with PDF/CSV export.
- A4 tax invoice PDF, 58 mm / 80 mm thermal receipt PDF, barcode label sheet PDF, offline-aware printer selection, and scanner input handling.
- Local `.db` backup & pre-open startup restore, audit log viewer, diagnostics folder export, sample demo data loader, complete English/Malayalam UI & print translations, and Inno Setup installer configuration.
