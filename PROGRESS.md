# PROGRESS
Flutter 3.47.9 | Dart 3.13.7 | last updated: 2026-12-20

## Done
- M1 Foundation complete (commits `7bd3871`..`3aac7b3`, tag `m1-done`)
- M2 S1 `Permission`, `RolePermissions.can`, `AppUser`, `Session`, and full permission matrix tests (commit aab43a8)
- M2 S2 `PasswordHasher` (PBKDF2-HMAC-SHA256, 16-byte salt, `defaultIterations = 50000` after benchmarking 100k = 1961 ms, 60k = 1081 ms, 50k = 867 ms) (commit e1329b0)
- M2 S3 `UserRepository`, `user_validation.dart`, `AuthService` (login, lockout, logout, change password, first admin, owner seed), and tests (commit d3d2999)
- M2 S4 `UserService` (list, create, enable/disable, reset password, Admin/Owner limits) and tests (commit bbaf12e)
- M2 S5 `sessionProvider`, `authBootstrapProvider`, `LoginScreen`, `FirstRunScreen`, `ChangePasswordScreen`, M2 ARB keys, and widget tests (commit 1c4bc72)
- M2 S6 `appRouterProvider` guards (`/first-run`, `/login`, `/change-password`, `/not-allowed`), role-filtered `AppShell` with top-bar user name & logout, removed `devRoleProvider` / `DEV_ROLE`, and routing/sidebar tests (commit 55262a4)
- M2 S7 `UsersScreen`, `AddUserDialog`, `ResetPasswordDialog`, `usersListProvider`, and widget tests; `flutter analyze` (0 issues) and `flutter test` (56 tests) passed
- Fixed blank white Windows startup screen by calling `runApp` before `window_manager` setup (`_scheduleWindowSetup` / `_configureWindow` in `lib/main.dart`) so the HWND is not shown or maximized before Flutter renders its first frame (commit b2e3243)
- M3 S1 `SettingsRepository`, `SettingsService` (whitelist, typed getters, per-key validation, audit log, `setLanguage`), startup locale persistence, M3 ARB error keys, and tests (commit ed932aa)
- M3 S2 `kIndianStates`, `isValidGstin`, `normalizeGstin`, and GSTIN/state tests (commit 780e682)
- M3 S3 `CompanyRepository`, `CompanyService` (singleton upsert, state/GSTIN/contact validation, `copyLogo` PNG/JPG <= 1 MB, Owner `saveBranding`), reactive branding/setup providers, and tests (commit 353120f)
- M3 S4 `TaxRateRepository`, `TaxRateService` (`list`, `add`, `update`, `setActive`, default `GST <n>%` name, active-duplicate check, last-active guard, audit logs) and tests (commit fa00cde)
- M3 S5 `NumberSeriesRepository`, `NumberSeriesService` (`next` atomic transaction/savepoint, `peek`, FY switch, current prefix persistence, 4+-digit padding) and tests (commit ce77fbe)
- M3 S6 `SettingsScreen` with 6 tabs (`CompanyTab`, `TaxRatesTab`, `RulesTab`, `NumberingTab`, `PrintersTab`, `LanguageTab`), `LogoPickerField`, and `/settings` route (commit e5ea928)
- M3 S7 `SetupWizardScreen` (3 steps reusing Settings widgets, Back/Next/Finish/Finish Later) and `/setup` routing redirect for incomplete company (commit 101f0da)
- M3 S8 `OwnerToolsScreen` (Branding card), LoginScreen and AppShell sidebar branding via `appBrandingProvider`, and Settings/Owner branding tests (commit 4ade45b)
- M4 S1 `kUnits`, `ItemRepository`, `StockRepository`, and M4 ARB error keys (commit 2a0e2bc)
- M4 S2 `StockService` (`applyMovement` savepoint/validation/allowNegative, `rebuildStockTotals` Owner audit) and tests (commit 57f8560)
- M4 S3 `ItemService` (`create`, `update`, `setActive`, `search`, `findByBarcode`, `generateBarcode`, `lowStock`, `adjustStock`, `movements` with running balance) and tests including 10,000-item search (commit 63c54c8)
- M4 S4 `PartyRepository`, `PartyService` (`create`, `update`, `setActive`, `search`, `findByPhone`, `walkIn`, Walk-in protection, company-state default, phone/GSTIN checks) and tests (commit c44e359)
- M4 S5 Shared `MoneyField`, `QtyField`, and `SearchField<T>` widgets and widget tests (commit 9c8bad3)
- M4 S6 `ItemsScreen`, `ItemFormDialog`, `AdjustStockDialog`, `StockHistoryDialog`, `/items` route, and widget tests (commit 8572462)
- M4 S7 `PartiesScreen`, `PartyFormDialog` (Customers/Suppliers tabs, duplicate-phone confirmation, Walk-in protection, User add-only role), `/parties` route, and widget tests
- M4 Task 0 verification: fixed `kMaxItemPricePaise = 1000000000` (₹1,00,00,000.00) per Product Rules section 4 and logged 10,000-item search timing in `test/services/item_service_test.dart`
- M5 S1 `divRoundHalfUp` (`lib/core/utils/money.dart`), `DiscountMode`/`LineInput`/`LineResult`/`InvoiceTotals` (`lib/services/tax_models.dart`), pure-Dart `TaxService` (`lib/services/tax_service.dart`), `errAmountTooHigh`, and 20 TDD unit tests
- M5 S2 `SalesRepository`, `SalesService.preview` and `create`, `sales_models.dart`, `sales_validation.dart`, `taxServiceProvider`/`salesServiceProvider`, M5 ARB error keys, and tests
- M5 S3 `SalesService.update` and `cancel` (`sales_preparation.dart` extraction, stock reversal/re-apply inside transaction, same-FY edit rule, reason validation & note append, audit JSON, rollback tests)
- M5 S4 `SalesService.get` and `list` (`SalesRepository.listInvoices` JOIN with `parties`, LIKE-escaped search, date/status filters, newest-first order, permission & multi-line tests)
- M5b Task 0 coverage verification (explicit Owner date rules, 200-line invoice save, full 6-method x 3-role permission matrix, exact `prices_include_tax` assertion, updated facts)
- M5 S5 `previousFinancialYearStart`/`financialYearBounds` (`dates.dart`), `clockProvider`, `PercentField`/`DateField`/`ConfirmDialog`/`showAppToast`, `InvoiceLinesGrid`/`GridLine`, `salesUiSettingsProvider`/`taxRatesByIdProvider`, `SalesDraftNotifier`, `sales*` ARB keys, and widget/notifier tests
- M5 S6 `SalesEntryScreen` (`/sales/new` & `/sales/:id/edit` with `Permission.editCancelSale` guard), `SalesEntryHeader`, `SalesTotalsPanel`, `SalesEntryWorkspace`, `showPartyFormDialog` returning `PartyRow?`, shortcuts (`F2`/`F5`/`Ctrl+N`/`Esc`), and widget tests
- M5 S7 `SalesListScreen` (`/sales`), `SalesListTable`, `SalesListFilterBar`, `SalesListFooter`, `InvoiceDetailDialog`, `CancelInvoiceDialog`, and widget tests
- M5 S8 Polish (shortcuts `F2`/`F5`/`Ctrl+N`/`Esc`/`Ctrl+F`/`F3`, focus restoration, 1366x768 en/ml overflow tests, draft route persistence, quick-add customer test, `m5-done`)
- M6 S1 `PurchaseRepository`, `PurchaseService.preview` and `create` (with `updateItemPrices` net unit cost update and `item_cost_updated` audit), `document_validation.dart`, `purchase_models.dart`/`purchase_validation.dart`/`purchase_preparation.dart`/`purchase_providers.dart`, M6 ARB error keys, and tests
- M6 S2 `PurchaseService.cancel` (`verifyPurchaseCancelStock` summing duplicate lines, `errCancelStockSold`, `allow_negative_stock` override, stock reversal, notes/audit, and tests)
- M6 S3 `PurchaseService.update` (reverse old lines with `allowNegative: true`, final per-item stock check throwing `errEditStockSold`, same-FY check, price-immutable rule, audit JSON, and rollback tests)
- M6 S4 `PurchaseService.get`, `list`, and `supplierInvoiceExists` (LIKE-escaped search across entry number/supplier name/supplier invoice number, case-insensitive active duplicate check with `exceptId`, full 3-role x 7-method permission tests)
- M6 S5 Extracted shared `InvoiceTotalsPanel` and `showCancelDocumentDialog` (with `SalesTotalsPanel`/`CancelInvoiceDialog` delegating), added optional `initialType` on `showPartyFormDialog`, added `purchases*` ARB keys, implemented `PurchaseDraftState` and `PurchaseDraftNotifier`, and added notifier/widget tests
- M6 S6 `PurchaseEntryScreen`, `PurchaseEntryHeader`, `PurchaseEntryWorkspace`/`PurchaseEntryShortcuts`, `/purchases/new` and `/purchases/:id/edit` routes, `/purchases` redirect to `/purchases/new` for `User` with `purchase_by_user == 1`, and widget tests (174 tests)
- M6 S7 `PurchasesListScreen`, `PurchaseDetailDialog`, `PurchasesListFilterBar`/`PurchasesListFooter`, `PurchasesListTable`, `/purchases` route, `AppShell` User-with-`purchase_by_user` sidebar shortcut to `/purchases/new`, Malayalam overflow/list widget tests, and tag `m6-done`
- M7 Task 0 `PurchaseService.supplierInvoiceExists` allowed for `Permission.createPurchase` (`purchase_by_user == 1`) + removed screen gating, `PurchaseService.preview` works without supplier or `supplierInvoiceNo` (removed `'PREVIEW'` hack), added named `sales_entry_screen_test.dart` stock-warning + edit-allowance test, and added real file-DB end-to-end test `test/integration/file_db_flow_test.dart`
- M7 S1 Added 5 `beforeOpen` reporting indexes (`CREATE INDEX IF NOT EXISTS`, `schemaVersion` unchanged at `1`), `DateRange` helpers (`todayRange`, `thisMonthRange`, `lastMonthRange`, `thisFinancialYearRange`, `isValidIsoDate`), `ColType`/`ReportColumn`/`ReportTable`, `errInvalidDateRange`/`errExportFailed`, and unit/index tests
- M7 S2 `ReportRepository` and `ReportService` (`salesRegister`, `purchaseRegister`, `gstSummary`, `hsnSummary` with char(31) subquery item-name joining, role checks, ISO range bounds) and tests
- M7 S3 `DashboardRepository`, `DashboardData`/`DayTotal`/`TopItem`, `DashboardService` (64-bit overflow-safe profit SQL, sign-aware margin, 7-day trend, top 5 items with name tie-break, low stock <= 5, User role null fields), and tests
- M7 S4 Added `assets/fonts/` to `pubspec.yaml`, implemented `PdfFonts` (with injectable loader), `buildReportPdf` (A4 landscape, repeating headers, bold totals row, Page x of y), `buildReportCsv` (UTF-8 BOM + CRLF + plain values), `ReportExportService`, and tests (real bundled fonts + Malayalam + 300-row multi-page + cancel/write/error)
- M7 S5 `ReportTableView` (fixed header, `ListView.builder` with `itemExtent: 36`, pinned totals, empty state), `ReportsHubScreen` (role-filtered cards), `ReportScreen` (quick range presets, custom `DateField`s, Show, PDF/CSV export, `reportTableProvider` family), `/reports` and `/reports/:id` guards, `reports*` ARB keys, and widget tests
- M7 S6 `DashboardScreen` (`dashboardDataProvider.autoDispose`, 6 role-filtered KPI cards in 24 pt bold tabular figures, 7-day `fl_chart` `BarChart` with `DD/MM` labels and rupee tooltips, Top 5 items & Low stock lists, New Sale/New Purchase/Refresh shortcuts), `dashboard*` ARB keys, `/dashboard` route, and widget tests (commit 325a013)
- M7 S7 Performance test (`test/perf/reports_perf_test.dart`, `@Tags(['perf'])`: 20k sales / 60k lines + 5k purchases + 2k-row PDF), optimized `buildReportPdf` (`pw.Table` with `FlexColumnWidth`, `TableCellVerticalAlignment.middle`, `maxPages: 500`; 2,000-row PDF dropped from 54.0 s to 8.96 s standalone / 10.61 s full-suite), polish checks, and tag `m7-done`
- M7 export safety (`chore(m7): export safety`): exposed `buildReportPdfHeaderRow` (`repeat: true`) + 120-row multi-page verification, enforced `kMaxPdfReportRows = 5000` (`errTooManyRowsForPdf`) on PDF export while keeping CSV unlimited, and recorded M7 facts (commit c86ee43)
- M8 S1 `amountInWords` (`0`..`1000` crore Indian numbering), `PrintStrings` (`en`/`ml` 33-key print bundle), `InvoiceLayoutBuilder` (`InvoiceLayout`), `ReceiptLayoutBuilder` (`ReceiptLayout`), and tests (commit cf15545)
- M8 S2 `PrinterGateway` (`PrintingGateway` + `printerGatewayProvider`), `PrintService` core (`listPrinters`, `printPdf`, `savePdf`, `testPrint`, `printReport`, `buildReportPdf`), `SettingsService` M8 key validation (`errInvalidLabelSetting`), `FakePrinterGateway`, and tests (commit 624f520)
- M8 S3 `buildInvoiceA4Pdf` (`invoice_pdf.dart`, `invoice_pdf_sections.dart`, `invoice_pdf_totals.dart`), `PrintService.buildInvoiceA4` & `printInvoice(PrintKind.a4)` with repeating items header, tax summary, amount in words, logo safety, `Page x of y`, diagonal `CANCELLED` watermark, and tests (commit 9add1bb)
- M8 S4 `buildReceiptPdf` (`receipt_pdf.dart`), `PrintService.buildReceipt` & `printInvoice(PrintKind.receipt)` on `PdfPageFormat.roll80`/`roll57` with 3 mm margins, 2-line items, Code 128 barcode, and tests (commit f61380d)
- M8 S5 `LabelRequest`/`LabelLayout`/`labelSlots` (`label_models.dart`), `buildLabelSheetPdf` (`label_pdf.dart`), `ItemRepository.findByIds`/`ItemService.getByIds`, `PrintService.buildLabelSheet`/`printLabels`, `errLabelLayoutTooBig`/`errTooManyLabels`/`errNoBarcodeItems`, and tests (commit eae2ac5)
- M8 S6 `PrintersTab` (`PrintersLabelGridSection`/`PrinterPickerRow`/`PrinterFormatControls`), `LanguageTab` invoice language, `PrintPreviewDialog` (`pdfPreviewBuilderProvider`), `showAppToast` action parameter, `SalesEntryScreen` Save & Print (`F8` + Retry dialog + one-off format override), `SalesListTable`/`InvoiceDetailDialog` Print & Preview menus, `ReportScreen` Print button & `ReportExportService` delegation to `PrintService.buildReportPdf`, and tests (commit a14d15e)
- M8 S7 `ItemsScreen` & `ItemsTable` selection checkboxes + Admin/Owner `Print labels` button, `LabelPrintDialog` (`label_print_dialog_rows.dart`), `ScanDetector` (`scan_detector.dart`), scanner-hardened `SearchField` (`Tab`/`Enter` without overlay, focus retention), `initialBarcode` on `ItemFormDialog`/`ItemFormFields`, repeat-scan notifier tests, and widget tests (commit c04c7ea)
- M8 S8 Full `PrintService` role permission matrix test, Malayalam overflow verification across printing screens, `PROGRESS.md` facts & deviations update, and tag `m8-done`
- M8 Task 0 (`chore(m8): coverage and printer list`): added Malayalam label PDF test, AppLogger failure assertion in `print_service_test`, English PrintPreviewDialog overflow test, `PrinterInfo` / `listPrinterInfo()` / `errPrinterOffline` offline printer support, and expanded M8 facts
- M9 S1 (`feat(m9): backup service, inspection, and safety staging`): `BackupService` (`backupTo` via `VACUUM INTO` + read-only sqlite3 verification, `validateBackup`, `history`, `lastBackup`, `usbDriveCandidates`, `requestRestore` with `RESTORE` check + 10-file safety retention + `pending_restore.json`) (commit d03a235)
- M9 S2 (`feat(m9): startup restore, lock retry, and result audit`): `applyPendingRestore`, `consumeRestoreResult`, `restartApp`, `--restarted` lock retry in `single_instance.dart`, `main.dart` startup order, `AxialApp` startup toast (commit 5ee2f07)
- M9 S3 (`feat(m9): backup screen, usb drive chips, and dashboard reminder`): `BackupScreen`, `BackupRestoreConfirmDialog`, USB drive chips, `DashboardBackupReminderBanner` (> 7 days or none), `/backup` route, and tests (commit d5a7a8b)
- M9 S4 (`feat(m9): audit log viewer, about screen, and support contact settings`): `AuditLogService`, `/audit` screen, password-hash-free audit verification, `/about` screen, `support_name`/`support_phone` on Language tab (commit 52d2bc8)
- M9 S5 (`feat(m9): owner tools, diagnostics export, and demo data`): `OwnerToolsService`, `DemoDataService` (40 items incl. 4 Malayalam / 10 customers / 5 suppliers / 4 purchases / 30 sales), `OwnerToolsScreen` cards, `demo_safety_path` setting, and tests (commit 763ea00)
- M9 S6 (`feat(m9): malayalam batch 1`..`batch 9`): Malayalam ARB translation (529 keys), `PrintStrings._ml`, `CsvReader`, `tool/export_translation_sheet.dart` (`docs/TRANSLATION_REVIEW.csv`), `tool/import_translation_sheet.dart`, placeholder & glossary tests, and `ItemsScreen` Wrap overflow fix (commit f711109)
- M9 S7 (`feat(m9): installer, windows metadata, and release build verification`): Windows installer (`installer/axial_setup.iss`, `build.bat`, `installer/README.md`), `Runner.rc`/`main.cpp` AXIAL Billing branding, `README.md`, `CHANGELOG.md`, `assets/branding/README.txt`, `.iss` verification test, and single release build (`43,312,283` bytes / `41.31 MB` in `build\windows\x64\runner\Release\`) (commit 43a65da)
- M9 S8 (`feat(m9): qa regression suite and en-ml screen sweep`): QA regression suite (`T1`–`T20` in `test/qa/qa_regression_test.dart`), canonical `kAllShellSweepRoutes`/`isAppRouteAllowed` (`lib/core/router/app_routes.dart`), and `test/qa/screen_sweep_test.dart` covering all roles (`owner`, `admin`, `user`) in `en` and `ml` at `1366x768` (commit 954c40e)
- M9 S9 Documentation (`Docs/USER_GUIDE_EN.md`, `Docs/DEMO_SCRIPT.md`, `Docs/APPROVAL_SHEET.md`, `Docs/QA_MANUAL.md`, `docs/QA_MANUAL.md`), final full test run (including `perf` tag), and tag `m9-done`

## Current
- Module M9 complete (Prototype build verified through `m9-done`)

## Facts for later modules
- `build_runner` 2.17.1 ignores `--delete-conflicting-outputs`; use `dart run build_runner build`.
- `flutter_riverpod` 3.5.0 does not export `Override` from the root import (`package:flutter_riverpod/flutter_riverpod.dart`); never write `List<Override>` types, let type inference work.
- Visual Studio Community 2026 (18.12.1) with Windows 10 SDK `10.0.26100.0` is in use.
- `lib/widgets/app_shell.dart` has a part file, `lib/widgets/app_shell_bars.dart`.
- `PasswordHasher` is an instance class provided via `passwordHasherProvider` (PBKDF2-HMAC-SHA256, `defaultIterations = 50000`, running `hash` and `verify` inside `Isolate.run` by default); widget tests override `passwordHasherProvider` with `PasswordHasher(iterations: 10, useIsolate: false)` because Flutter `FakeAsync` hangs on `Isolate.run` (unit/service tests use `iterations: 100` with `useIsolate: true`).
- `sessionProvider` (`NotifierProvider<SessionNotifier, AppUser?>`) keeps `Session.current` synchronized and drives `appRouterProvider` redirects together with `authBootstrapProvider` and `purchaseByUserProvider`.
- `Role.can` is an extension method (`RolePermissions` in `lib/core/session/permission.dart`): `bool can(Permission p, {bool purchaseByUser = false})`.
- Extra M2 ARB error/UI keys exist beyond M1 (`errTooManyLogins`, `errInvalidUsername`, `errDuplicateUsername`, `errPasswordLong`, `errInvalidOldPassword`, `errCannotDisableSelf`, `errLastAdmin`, `errNameTooLong`, plus First-Run/Login/Change-Password/Users keys).
- `Owner Tools` (`/owner`, `Permission.ownerTools`) already has a sidebar entry and route in `AppShell` and `appRouterProvider`.
- The failed-login lockout counter (`AuthService._attempts`, 5 attempts -> 30s) is kept in memory and resets when the app restarts.
- `lib/main.dart` runs `window_manager` setup inside `WidgetsBinding.instance.addPostFrameCallback` after `runApp` (waiting on `windowManager.waitUntilReadyToShow` before `runApp` caused a blank white `FLUTTERVIEW` surface on Windows).
- Drift row classes end in `Row`: `UserRow`, `CompanyRow`, `SettingRow`, `TaxRateRow`, `ItemRow`, `PartyRow`, `NumberSeriesRow`, `SalesInvoiceRow`, `SalesInvoiceItemRow`, `PurchaseInvoiceRow`, `PurchaseInvoiceItemRow`, `StockMovementRow`, `AuditLogRow`, `BackupLogRow`.
- Services return and accept Drift `*Row` classes (`UserRow`, `CompanyRow`, `TaxRateRow`, `ItemRow`, `PartyRow`, `StockMovementRow`, etc.), except `AppUser` in auth/session.
- No `Transaction` parameters exist anywhere (`db.transaction(...)` creates savepoints when nested).
- `PasswordHasher.useIsolate` is `true` in production (`Isolate.run`) and `false` in `FakeAsync` widget tests.
- `lib/main.dart` is the truth for `window_manager`: it configures the window inside `addPostFrameCallback` after `runApp` (the Tech Specs snippet awaiting `waitUntilReadyToShow` before `runApp` produced a blank white window).
- `SetupWizardScreen` includes a `Finish Later` action so Admin/Owner can leave `/setup` and resume it later.
- The `language` setting is read before the first frame via `loadSavedLocale(db)` in `lib/main.dart`.
- `StockMovementEntry` (`lib/core/constants/item_models.dart`) wraps `StockMovementRow` with computed `balanceMilli`; `adjustStock` and `movements` live in `StockService`, with `ItemService` delegating.
- `canonicalPhoneKey` (`lib/core/india/party_validation.dart`) strips separators and `+91`/`0` prefixes; `PartyService.findByPhone(String phone, {int? excludeId})` compares canonical keys across active parties with phones.
- Shared M4 widgets:
  - `MoneyField` (`lib/widgets/money_field.dart`): `label`, `onChanged` (`ValueChanged<int?>` paise), `initialPaise`, `allowNegative`, `focusNode`, `MoneyFieldState.setPaise(int?)`
  - `QtyField` (`lib/widgets/qty_field.dart`): `label`, `onChanged` (`ValueChanged<int?>` milli), `initialMilli`, `allowNegative`, `focusNode`, `QtyFieldState.setMilli(int?)`
  - `SearchField<T>` (`lib/widgets/search_field.dart`): `search`, `itemBuilder`, `onSelected`, `exactMatch`, `onNotFound`, `hint`, `autofocus`, `SearchFieldState.focus()`; scanner-speed auto-detect is deferred to M8.
- Item validation rules (`lib/core/constants/item_validation.dart`): `kMaxItemPricePaise = 1000000000` (₹1,00,00,000.00); `kMaxItemQtyMilli = 9999999999`; `validateItemHsn` allows empty HSN only at `0%` tax and otherwise requires `4`, `6`, or `8` digits (invalid non-empty HSN is rejected at `0%` as well).
- AX barcode auto-numbering (`ItemService.generateBarcode` / `ItemRepository.maxAxBarcodeNumber`): computes `max + 1` across `^AX[0-9]{8}$` (including inactive items) inside the item creation transaction.
- `divRoundHalfUp(int numerator, int denominator)` (`lib/core/utils/money.dart`): exact integer half-up division for non-negative numerators and positive denominators.
- `TaxService` (`lib/services/tax_service.dart`, `tax_models.dart`):
  - `bool isSameState(String companyState, String? partyState)`
  - `LineResult calcLine(LineInput line, {required bool pricesIncludeTax, required bool sameState})`
  - `InvoiceTotals calcInvoice(List<LineResult> lines, {required bool roundOff})`
  - Amount & line limits: `kMaxItemPricePaise = 1000000000`, `kMaxLineGrossPaise = 100000000000` (₹1,000 crore gross/line), `kMaxInvoiceGrandTotalPaise = 1000000000000` (₹10,000 crore grand total), `kMaxItemQtyMilli = 9999999999`, `kMaxDocumentLines = 200`.
- `SalesService` (`lib/services/sales_service.dart`, `sales_models.dart`, `sales_preparation.dart`, `sales_validation.dart`, `sales_providers.dart`):
  - Models: `SalesLineInput`, `SalesDraft`, `SalesPreview(lines, totals)`, `InvoiceDetail(invoice, lines, party)`, `InvoiceListRow(invoice, partyName, partyGstin)`.
  - Injectable clock: `DateTime Function()? clock` constructor parameter (default `DateTime.now`).
  - Invoice number format: `PREFIX/FY/NNNN` (via `NumberSeriesService.next('sales', date)` inside transaction so failures never consume a number).
  - Create/update/cancel rules: no future dates; `User` today-only; `Admin`/`Owner` from previous FY start (`April 1`) to today; clock guard throws `errClockWrong` when today < latest active `invoice_date` (`User` blocked, `Admin`/`Owner` can pass `confirmClockWarning: true`); `update` edits active invoices in place within the same FY (reversing stock and audit old/new JSON); `cancel` requires `1..200` char reason (appended as `[Cancelled: <reason>]` to notes, max 500 chars) and restores stock keeping invoice number & lines.
  - Methods: `preview(SalesDraft)`, `create(SalesDraft, {bool confirmClockWarning})`, `update(int invoiceId, SalesDraft, {bool confirmClockWarning})`, `cancel(int invoiceId, String reason)`, `get(int invoiceId)`, `list({String? from, String? to, String? search, String? status, int limit = 200})`.
- Shared M5 widgets & providers:
  - `clockProvider` (`lib/core/providers/clock_provider.dart`): `Provider<DateTime Function()>` used by `SalesService` and sales screens (override in tests).
  - `PercentField` (`lib/widgets/percent_field.dart`), `DateField` (`lib/widgets/date_field.dart`), `ConfirmDialog.show(...)` (`lib/widgets/confirm_dialog.dart`), `showAppToast(...)` (`lib/widgets/app_toast.dart`).
  - `previousFinancialYearStart(DateTime)` and `financialYearBounds(DateTime)` (`lib/core/utils/dates.dart`).
  - `InvoiceLinesGrid` / `GridLine` (`lib/widgets/invoice_lines_grid.dart`) — reusable in M6 (`showDiscount`, `discountMode`, `rateLabel`).
  - `showPartyFormDialog` (`lib/features/parties/widgets/party_form_dialog.dart`) returns `Future<PartyRow?>` (`null` on cancel, saved `PartyRow` on save).
  - `salesUiSettingsProvider` & `taxRatesByIdProvider` (`lib/features/sales/providers/sales_providers.dart`).
- 10,000-item search benchmark on in-memory SQLite after warm-up: name `8 ms`, code `8 ms`, barcode `7 ms` (well under `300 ms`).
- M6 shared widgets & purchase APIs:
  - `InvoiceTotalsPanel` (`lib/widgets/invoice_totals_panel.dart`) and `showCancelDocumentDialog` (`lib/widgets/cancel_document_dialog.dart`): reused by both `SalesTotalsPanel`/`CancelInvoiceDialog` and purchases (`showCancelDocumentDialog` displays `showAppToast(..., isError: true)` as well as dialog `errorText` on `AppException`, leaving the dialog open).
  - `showPartyFormDialog` accepts both `defaultType` and `initialType` (e.g. `'supplier'`).
  - `PurchaseService` (`lib/services/purchase_service.dart`, `purchase_models.dart`, `purchase_providers.dart`): `preview` (`PurchasePreview`, works without `supplierId` or `supplierInvoiceNo`), `create` (updates `items.purchase_price` via `divRoundHalfUp(taxable * 1000, qtyMilli)` from the last line per item only when `updateItemPrices == true` and `newCost != existing`, writing `item_cost_updated` audit entries; requires valid `supplierId` and `1..30` char `supplierInvoiceNo`), `update` (same-FY check, final per-item stock check throwing `errEditStockSold`, leaves `purchase_price` untouched), `cancel` (`errCancelStockSold` if reversal would go negative), `get` (`PurchaseDetail`), `list` (`List<PurchaseListRow>`, `limit: 200`), and `supplierInvoiceExists` (allowed for `Permission.viewPurchaseRegister` OR `Permission.createPurchase` including `User` when `purchase_by_user == 1`).
  - `AppShell` routes User taps on `Purchases` directly to `/purchases/new` when `purchase_by_user == 1`, and `/purchases` router redirect also sends User with `purchase_by_user == 1` to `/purchases/new`.
  - Sales & purchase draft notifiers/screens: `PurchaseDraftNotifier` (`purchaseDraftProvider`), `SalesDraftNotifier` (`salesDraftProvider`), `PurchaseEntryScreen` calls `supplierInvoiceExists` for all roles allowed to create purchases.
- M7 shared models, PDF, reporting & dashboard APIs:
  - `ColType`, `ReportColumn`, `ReportTable`, `kReportDescriptors`, the 4 report IDs (`sales-register`, `purchase-register`, `gst-summary`, `hsn-summary`), and column constants (`kSalesRegisterColumns`, `kPurchaseRegisterColumns`, `kGstSummaryColumns`, `kHsnSummaryColumns`) in `lib/services/report_models.dart`.
  - `ReportService` (`salesRegister`, `purchaseRegister`, `gstSummary`, `hsnSummary`) & `DashboardService` (`load()`, `DashboardData`, `DayTotal`, `TopItem`), plus `reportTableProvider` family (`(String id, String from, String to)`) and `dashboardDataProvider.autoDispose`.
  - `PdfFonts.theme({loader})` (`lib/core/pdf/pdf_fonts.dart`), `buildReportPdf` (`lib/services/report_pdf_builder.dart`, A4 landscape, `pw.Table` with `FlexColumnWidth`, `TableCellVerticalAlignment.middle`, repeating `buildReportPdfHeaderRow`, & `maxPages: 500`), `buildReportCsv` (`lib/services/report_csv.dart`, BOM + CRLF), `ReportExportService` (`lib/services/report_export_service.dart`, passes `bytes: Uint8List(0)` to `FilePicker.saveFile`, writes bytes with `File.writeAsBytes`, injectable `pickPath`, enforces `kMaxPdfReportRows = 5000` with `errTooManyRowsForPdf`).
  - Shared `ReportTableView` (`lib/widgets/report_table_view.dart`), `todayRange`/`thisMonthRange`/`lastMonthRange`/`thisFinancialYearRange`/`isValidIsoDate` (`lib/core/utils/dates.dart`), plus 5 `beforeOpen` reporting indexes (`schemaVersion` stays `1`).
- M8 printing, labels & scanner APIs:
  - `amountInWords(int paise)` (`lib/core/utils/amount_in_words.dart`, `0..1000000000000` paise), `PrintStrings.forLanguage` (`lib/core/pdf/print_strings.dart`), `ScanDetector` (`lib/core/utils/scan_detector.dart`, `onChanged`, `isScan`, `reset`, `cleanBarcode`: 4+ updates averaging `< 50 ms`), `showAppToast(..., actionLabel:, onAction:)`.
  - Pure layout models: `InvoiceLayout` / `InvoiceLayoutBuilder.fromDetail` (`lib/services/print/invoice_layout.dart`) and `ReceiptLayout` / `ReceiptLayoutBuilder.fromDetail` (`lib/services/print/receipt_layout.dart`), strictly reading stored document/line columns.
  - `PrinterGateway` / `PrintingGateway` / `printerGatewayProvider` (`lib/services/print/printer_gateway.dart`) with `PrinterInfo(name, available)`, `listPrinters()` (all installed names including offline), `listPrinterInfo()`, `printDirect()`, `showPrintDialog()`.
  - `PrintService` (`lib/services/print_service.dart` + `print_dispatcher.dart` + `invoice_pdf.dart` + `receipt_pdf.dart` + `label_models.dart` + `label_pdf.dart`): `listPrinters`, `listPrinterInfo`, `buildInvoiceA4`, `buildReceipt`, `printInvoice`, `buildReportPdf`, `printReport`, `buildLabelSheet`, `printLabels`, `printPdf` (empty opens dialog, missing throws `errPrinterMissing`, installed offline throws `errPrinterOffline`, `false`/exception logs error & throws `errPrintFailed`), `savePdf`, `testPrint`.
  - Thermal receipt page format: `receiptPageFormat` uses endless `PdfPageFormat.roll80` / `PdfPageFormat.roll57` with `3 mm` margins (`pdf` `3.13.1` resolves laid-out roll height dynamically).
  - Barcode label geometry & slots: `LabelLayout` (`LabelLayout.fromSettings`, `validateLabelLayout`), `LabelRequest`, `LabelBuildResult`, `labelSlots`.
  - Print settings keys: `default_invoice_printer`, `default_receipt_printer`, `default_label_printer`, `receipt_width_mm` (`58`|`80`), `print_after_save_type` (`a4`|`receipt`), `invoice_language` (`en`|`ml`), plus 8 `label_*` grid keys.
  - UI & hardening: `PrintersTab` (shows unavailable printers with `(offline)`), `LanguageTab` (`invoice_language`), `PrintPreviewDialog` (`pdfPreviewBuilderProvider`), `SalesEntryScreen` Save & Print (`F8`) with Retry/Close dialog & one-off format choice, `SalesListTable` / `InvoiceDetailDialog` Print & Preview menus, `ReportScreen` Print button, `LabelPrintDialog`, `ItemsScreen` checkboxes + `Print labels`, `SearchField` scan mode (`Tab`/`Enter` without overlay, retains focus on `Tab`), `initialBarcode` on `showItemFormDialog`/`ItemFormFields`.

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
- `PasswordHasher.defaultIterations` lowered from `100000` (1961 ms on this PC) to `50000` (867 ms) so logins stay under 1 second per M2/Decision 4; `useIsolate` defaults to `true` (`Isolate.run`) in production and is set to `false` in `FakeAsync` widget tests.
- `SettingsRepository`, `CompanyRepository`, `TaxRateRepository`, and `NumberSeriesRepository` use Drift row classes (`SettingRow`, `CompanyRow`, `TaxRateRow`, `NumberSeriesRow`) rather than separate domain structs for M3.
- `NumberSeriesService.next(String docType, DateTime date)` takes no `Transaction` parameter (per AI Guide section 1) and uses `_db.transaction` savepoints; `CompanyService.copyLogo(File picked, Directory assetsDir, {required String kind})` takes explicit `assetsDir` and `kind` (`'company'` or `'app'`) for test isolation.
- Existing M2 widget tests (`test/widgets/app_shell_test.dart`) seed a company row when testing post-setup `AppShell` routes, because M3 routes incomplete-company Admin/Owner logins to `/setup`.
- `StockService.applyMovement(...)` takes no `Transaction` parameter (AI Guide section 1); `ItemService.movements(int itemId)` returns `List<StockMovementEntry>` (`movement` + computed `balanceMilli`) instead of bare `StockMovementRow`; `PartyService.findByPhone(String phone, {int? excludeId})` includes an optional `excludeId` and normalizes `+91`/`0` prefixes; `SearchField<T>` defers barcode scanner-speed heuristics to M8.
- `SalesService.preview` returns `SalesPreview` (both line results and `InvoiceTotals`), `create`/`update` return `SalesInvoiceRow`, `list` returns `List<InvoiceListRow>` (ordered newest first with `limit = 200`, leaving the default current-month date range to the M5b UI filter), and `NumberSeriesService.next` omits the `tx` parameter per AI Guide section 1.
- M6 mirrors `SalesService`: `PurchaseService.preview` returns `PurchasePreview`, `create`/`update` return `PurchaseInvoiceRow`, `get` returns `PurchaseDetail`, `list` returns `List<PurchaseListRow>` (`limit = 200`), and `PurchaseService.preview` allows omitted supplier/`supplierInvoiceNo` so live totals update immediately as items are scanned.

- M7 `ReportExportService` passes `bytes: Uint8List(0)` in `FilePicker.saveFile` because `file_picker` `13.4.1` makes `bytes` a required parameter and deprecates `type`/`allowedExtensions`, then writes the real bytes with `File.writeAsBytes`; `buildReportPdf` uses `pw.Table` with `FlexColumnWidth`, `TableCellVerticalAlignment.middle`, and `maxPages: 500` instead of `TableHelper.fromTextArray` (`defaultVerticalAlignment: .full` + `IntrinsicColumnWidth` took 54 s for 2,000 rows vs 8.96 s).
- M8 thermal receipts use endless continuous roll height (`PdfPageFormat.roll80` / `PdfPageFormat.roll57` with `height: double.infinity` and `3 mm` margins) as `pdf` `3.13.1` natively resolves `Page` height to laid-out column size; fallback fixed page calculation is not needed unless an individual Windows driver rejects infinite roll height during hardware testing.
- M8 `SearchField` (`lib/widgets/search_field.dart`) keeps its optional `VoidCallback? onNotFound` callback alongside the new `ValueChanged<String>? onBarcodeNotFound` and `DateTime Function()? clock` parameters so existing search call sites and tests keep working unchanged.

## Known issues
- none yet
