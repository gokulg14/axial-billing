import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../../core/errors/app_exception.dart';
import '../../core/errors/app_messages.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/logging/app_logger.dart';
import '../../core/startup_restore.dart';
import '../../data/database.dart';
import '../../data/providers.dart';
import '../../services/company_service.dart';
import '../../services/demo_data_service.dart';
import '../../services/owner_tools_service.dart';
import '../../services/settings_service.dart';
import '../../services/stock_service.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/confirm_dialog.dart';
import '../backup/providers/backup_providers.dart';
import 'widgets/owner_branding_card.dart';
import 'widgets/owner_tool_cards.dart';

/// Owner-only tools screen: branding, maintenance, diagnostics export, demo dataset, and version info.
class OwnerToolsScreen extends ConsumerStatefulWidget {
  const OwnerToolsScreen({super.key});

  @override
  ConsumerState<OwnerToolsScreen> createState() => _OwnerToolsScreenState();
}

class _OwnerToolsScreenState extends ConsumerState<OwnerToolsScreen> {
  final TextEditingController _appNameController = TextEditingController();

  String? _appLogoPath;
  bool _initialized = false;
  bool _saving = false;
  String? _errorText;

  @override
  void dispose() {
    _appNameController.dispose();
    super.dispose();
  }

  void _sync(CompanyRow? company) {
    if (_initialized) return;
    _initialized = true;
    final String existingName = company?.appName.trim() ?? '';
    _appNameController.text = existingName.isEmpty ? 'AXIAL' : existingName;
    _appLogoPath = company?.appLogoPath;
  }

  Future<void> _saveBranding() async {
    if (_saving) return;
    final AppLocalizations l10n = AppLocalizations.of(context);
    setState(() {
      _saving = true;
      _errorText = null;
    });
    try {
      await ref
          .read(companyServiceProvider)
          .saveBranding(_appNameController.text, _appLogoPath);
      if (mounted) showAppToast(context, l10n.infoSaved);
    } on AppException catch (e) {
      if (mounted) setState(() => _errorText = localizedMessage(l10n, e));
    } catch (e, st) {
      AppLogger.error('owner', 'Failed saving branding settings', e, st);
      if (mounted) setState(() => _errorText = l10n.errUnexpected);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _rebuildStock() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool ok = await ConfirmDialog.show(
      context,
      title: l10n.ownerRebuildStockBtn,
      message: l10n.ownerRebuildStockConfirm,
    );
    if (!ok || !mounted) return;
    setState(() => _saving = true);
    try {
      final int changed = await ref
          .read(stockServiceProvider)
          .rebuildStockTotals();
      if (mounted) {
        showAppToast(context, l10n.ownerRebuildStockDone('$changed'));
      }
    } on AppException catch (e) {
      if (mounted) {
        showAppToast(context, localizedMessage(l10n, e), isError: true);
      }
    } catch (e, st) {
      AppLogger.error('owner', 'Rebuild stock failed', e, st);
      if (mounted) showAppToast(context, l10n.errUnexpected, isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _openLogs() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    try {
      await ref.read(ownerToolsServiceProvider).openLogsFolder();
    } on AppException catch (e) {
      if (mounted) {
        showAppToast(context, localizedMessage(l10n, e), isError: true);
      }
    } catch (e, st) {
      AppLogger.error('owner', 'Open logs folder failed', e, st);
      if (mounted) showAppToast(context, l10n.errUnexpected, isError: true);
    }
  }

  Future<void> _exportDiagnostics() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String? parent = await ref.read(backupFolderPickerProvider)();
    if (parent == null || parent.trim().isEmpty || !mounted) return;
    final Size screenSize = MediaQuery.sizeOf(context);
    final String localeCode = Localizations.localeOf(context).languageCode;
    setState(() => _saving = true);
    try {
      final Directory folder = await ref
          .read(ownerToolsServiceProvider)
          .exportDiagnostics(
            Directory(parent.trim()),
            screenSize: screenSize,
            localeCode: localeCode,
          );
      if (mounted) {
        showAppToast(
          context,
          l10n.ownerDiagnosticsExported(p.basename(folder.path)),
        );
      }
    } on AppException catch (e) {
      if (mounted) {
        showAppToast(context, localizedMessage(l10n, e), isError: true);
      }
    } catch (e, st) {
      AppLogger.error('owner', 'Diagnostics export failed', e, st);
      if (mounted) showAppToast(context, l10n.errUnexpected, isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _loadDemo() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    setState(() => _saving = true);
    try {
      await ref.read(demoDataServiceProvider).loadDemoData();
      if (mounted) showAppToast(context, l10n.ownerDemoLoaded);
    } on AppException catch (e) {
      if (mounted) {
        showAppToast(context, localizedMessage(l10n, e), isError: true);
      }
    } catch (e, st) {
      AppLogger.error('owner', 'Load demo data failed', e, st);
      if (mounted) showAppToast(context, l10n.errUnexpected, isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _removeDemo() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String? typed = await promptRemoveDemoConfirmation(context, l10n);
    if (typed == null || !mounted) return;
    setState(() => _saving = true);
    try {
      await ref
          .read(demoDataServiceProvider)
          .removeDemoData(typedConfirmation: typed);
    } on AppException catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        showAppToast(context, localizedMessage(l10n, e), isError: true);
      }
      return;
    } catch (e, st) {
      AppLogger.error('owner', 'Remove demo data failed', e, st);
      if (mounted) {
        setState(() => _saving = false);
        showAppToast(context, l10n.errUnexpected, isError: true);
      }
      return;
    }
    await ref.read(appDatabaseProvider).close();
    await ref.read(appRestarterProvider)();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final TextTheme textTheme = Theme.of(context).textTheme;
    final AsyncValue<CompanyRow?> companyAsync = ref.watch(
      companyStreamProvider,
    );
    final String safetyPath =
        (ref.watch(allSettingsProvider).value?['demo_safety_path'] ?? '')
            .trim();
    final bool canRemoveDemo =
        safetyPath.isNotEmpty && File(safetyPath).existsSync();

    return Scaffold(
      body: companyAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (Object error, StackTrace stack) =>
            Center(child: Text(l10n.errUnexpected)),
        data: (CompanyRow? company) {
          _sync(company);
          return SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(l10n.ownerTools, style: textTheme.titleLarge),
                  const SizedBox(height: 16),
                  OwnerBrandingCard(
                    appNameController: _appNameController,
                    logoPath: _appLogoPath,
                    saving: _saving,
                    errorText: _errorText,
                    onLogoChanged: (String? path) =>
                        setState(() => _appLogoPath = path),
                    onSave: _saveBranding,
                  ),
                  const SizedBox(height: 16),
                  OwnerMaintenanceCard(
                    busy: _saving,
                    onRebuildStock: _rebuildStock,
                    onOpenLogs: _openLogs,
                  ),
                  const SizedBox(height: 16),
                  OwnerDiagnosticsCard(
                    busy: _saving,
                    onExportDiagnostics: _exportDiagnostics,
                  ),
                  const SizedBox(height: 16),
                  OwnerDemoDataCard(
                    busy: _saving,
                    canRemoveDemo: canRemoveDemo,
                    onLoadDemo: _loadDemo,
                    onRemoveDemo: _removeDemo,
                  ),
                  const SizedBox(height: 16),
                  const OwnerVersionCard(),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
