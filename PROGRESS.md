# PROGRESS
Flutter 3.47.9 | Dart 3.13.7 | last updated: 2026-12-07

## Done
- M1 S1 project created (commit 7bd3871; Visual Studio Community 2026 verified via `flutter doctor -v`; `flutter run -d windows` confirmed by developer)
- M1 S2 packages, config files (`pubspec.yaml`, `analysis_options.yaml`, `l10n.yaml`), and folder skeleton added (commit 48893c3)
- M1 S3 theme (`AppTheme.light()`, `AppColors`) and `window_manager` setup in `main.dart`, plus `fonts:` in `pubspec.yaml` (commit aeff4e9)
- M1 S4 languages and l10n (`app_en.arb`, `app_ml.arb`, generated `app_localizations*.dart`, `localeProvider`, Malayalam font switching) (commit 56b7fa1)
- M1 S5 14 Drift tables (`*Row` data classes), 7 indexes, `AppDatabase`, `axialDataDir()`, `openAxialConnection()`, `appDatabaseProvider`, `database.g.dart` (commit fa1a1e7)
- M1 S6 database default seeds (`seedDefaults()` in `beforeOpen` + `database_seed_test.dart`) (commit edf4e4b)
- M1 S7 `Role`, `AppException`, `localizedMessage`, money/qty/date helpers, and `CsvWriter` (commit d01ea7b)
- M1 S8 `AppLogger` (with 2 MB / 3-file rotation), `AuditService`, `acquireSingleInstanceLock`, and `main.dart` global error/lock handling; `flutter analyze` and `flutter test` (29 tests) passed

## Current
- M1 S9 app shell and router, in progress

## Deviations from the documents
- Flutter 3.47.9 checked out in the existing SDK folder (`C:\Gokul\src\flutter_windows_3.10.6-stable\flutter`) instead of cloning to `C:\dev\flutter`, so the existing `PATH` points to 3.47.9.
- M1 S2: `fonts:` section omitted from `pubspec.yaml` until M1 S4 per developer instruction; minimal `@@locale`-only placeholders created in `lib/core/l10n/app_en.arb` and `app_ml.arb` so `flutter pub get` with `generate: true` succeeds.
- `flutter pub get` automatically added `build/**` and `windows/**` to `exclude:` in `analysis_options.yaml`.
- Drift data classes use explicit `@DataClassName` names ending in `Row` (`UserRow`, `CompanyRow`, `SettingRow`, `TaxRateRow`, `ItemRow`, `PartyRow`, `NumberSeriesRow`, `SalesInvoiceRow`, `SalesInvoiceItemRow`, `PurchaseInvoiceRow`, `PurchaseInvoiceItemRow`, `StockMovementRow`, `AuditLogRow`, `BackupLogRow`), so later modules may return `*Row` classes where earlier documents say `Item`, `Party`, or `Invoice`.

## Known issues
- none yet
