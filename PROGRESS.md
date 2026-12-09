# PROGRESS
Flutter 3.47.9 | Dart 3.13.7 | last updated: 2026-12-09

## Done
- M1 S1 project created (commit 7bd3871; Visual Studio Community 2026 verified via `flutter doctor -v`; `flutter run -d windows` confirmed by developer)
- M1 S2 packages, config files (`pubspec.yaml`, `analysis_options.yaml`, `l10n.yaml`), and folder skeleton added (commit 48893c3)
- M1 S3 theme (`AppTheme.light()`, `AppColors`) and `window_manager` setup in `main.dart`, plus `fonts:` in `pubspec.yaml` (commit aeff4e9)
- M1 S4 languages and l10n (`app_en.arb`, `app_ml.arb`, generated `app_localizations*.dart`, `localeProvider`, Malayalam font switching) (commit 56b7fa1)
- M1 S5 14 Drift tables (`*Row` data classes), 7 indexes, `AppDatabase`, `axialDataDir()`, `openAxialConnection()`, `appDatabaseProvider`, `database.g.dart` (commit fa1a1e7)
- M1 S6 database default seeds (`seedDefaults()` in `beforeOpen` + `database_seed_test.dart`) (commit edf4e4b)
- M1 S7 `Role`, `AppException`, `localizedMessage`, money/qty/date helpers, and `CsvWriter` (commit d01ea7b)
- M1 S8 `AppLogger` (with 2 MB / 3-file rotation), `AuditService`, `acquireSingleInstanceLock`, and `main.dart` global error/lock handling (commit ea3eab5)
- M1 S9 `AppShell`, `appRouterProvider`, `devRoleProvider`, placeholder routes, and widget tests (commit 7d9c83d)
- M1 verification cleanup (`chore(m1): verification`, tagged `m1-done`)

## Current
- M1 Foundation complete (`m1-done`); ready for M2

## Facts for later modules
- `build_runner` 2.17.1 ignores `--delete-conflicting-outputs`; use `dart run build_runner build`.
- `flutter_riverpod` 3.5.0 does not export `Override` from the root import (`package:flutter_riverpod/flutter_riverpod.dart`); never write `List<Override>` types, let type inference work.
- Visual Studio Community 2026 (18.12.1) with Windows 10 SDK `10.0.26100.0` is in use.
- `lib/widgets/app_shell.dart` has a part file, `lib/widgets/app_shell_bars.dart`.
- Drift row classes end in `Row`: `UserRow`, `CompanyRow`, `SettingRow`, `TaxRateRow`, `ItemRow`, `PartyRow`, `NumberSeriesRow`, `SalesInvoiceRow`, `SalesInvoiceItemRow`, `PurchaseInvoiceRow`, `PurchaseInvoiceItemRow`, `StockMovementRow`, `AuditLogRow`, `BackupLogRow`.

### Resolved Package Versions

| Package | Resolved version | Date |
|---|---|---|
| Flutter | 3.47.9 | 2026-12-03 |
| Dart | 3.13.7 | 2026-12-03 |
| drift | 2.35.4 | 2026-12-03 |
| drift_dev | 2.35.3 | 2026-12-03 |
| sqlite3 | 3.9.2 | 2026-12-03 |
| path | 1.9.1 | 2026-12-03 |
| flutter_riverpod | 3.5.0 | 2026-12-03 |
| go_router | 18.1.5 | 2026-12-03 |
| window_manager | 0.5.2 | 2026-12-03 |
| pdf | 3.13.1 | 2026-12-03 |
| printing | 5.15.1 | 2026-12-03 |
| file_picker | 13.4.1 | 2026-12-03 |
| fl_chart | 1.3.2 | 2026-12-03 |
| cryptography | 2.9.0 | 2026-12-03 |
| intl | 0.20.3 | 2026-12-03 |
| build_runner | 2.17.1 | 2026-12-03 |
| flutter_lints | 6.0.0 | 2026-12-03 |
| mocktail | 1.0.5 | 2026-12-03 |

## Deviations from the documents
- Flutter 3.47.9 checked out in the existing SDK folder (`C:\Gokul\src\flutter_windows_3.10.6-stable\flutter`) instead of cloning to `C:\dev\flutter`, so the existing `PATH` points to 3.47.9.
- Visual Studio Community 2026 (18.12.1) with Windows 10 SDK `10.0.26100.0` is used instead of Visual Studio 2022.
- `flutter pub get` automatically added `build/**` and `windows/**` to `exclude:` in `analysis_options.yaml`.
- Drift data classes use explicit `@DataClassName` names ending in `Row` (listed above), so later modules may return `*Row` classes where earlier documents say `Item`, `Party`, or `Invoice`.
- `AppShell` helper widgets (`_Sidebar`, `_TopBar`) live in `lib/widgets/app_shell_bars.dart` as a `part` of `lib/widgets/app_shell.dart` to keep every file under 300 lines.

## Known issues
- none yet
