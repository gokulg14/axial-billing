import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/errors/app_messages.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/theme/app_theme.dart';
import '../../../services/number_series_service.dart';
import '../../../services/settings_service.dart';

/// Document prefix editor with next-number preview shared between Settings and Setup Wizard.
class NumberingTab extends ConsumerStatefulWidget {
  const NumberingTab({this.showSaveButton = true, super.key});

  final bool showSaveButton;

  @override
  ConsumerState<NumberingTab> createState() => NumberingTabState();
}

/// Public state exposing [save] for the setup wizard Next button.
class NumberingTabState extends ConsumerState<NumberingTab> {
  final TextEditingController _salesPrefixController = TextEditingController();
  final TextEditingController _purchasePrefixController =
      TextEditingController();

  bool _initialized = false;
  bool _saving = false;
  String? _errorText;
  String _salesPreviewTail = '2026-27/0001';
  String _purchasePreviewTail = '2026-27/0001';

  @override
  void initState() {
    super.initState();
    _salesPrefixController.addListener(() {
      if (mounted) {
        setState(() {});
      }
    });
    _purchasePrefixController.addListener(() {
      if (mounted) {
        setState(() {});
      }
    });
    Future<void>.microtask(_loadInitialPeeks);
  }

  @override
  void dispose() {
    _salesPrefixController.dispose();
    _purchasePrefixController.dispose();
    super.dispose();
  }

  Future<void> _loadInitialPeeks() async {
    final NumberSeriesService numbers = ref.read(numberSeriesServiceProvider);
    final DateTime now = DateTime.now();
    final String salesPeek = await numbers.peek('sales', now);
    final String purchasePeek = await numbers.peek('purchase', now);
    if (!mounted) {
      return;
    }
    setState(() {
      _salesPreviewTail = _tailAfterFirstSlash(salesPeek);
      _purchasePreviewTail = _tailAfterFirstSlash(purchasePeek);
    });
  }

  static String _tailAfterFirstSlash(String full) {
    final int idx = full.indexOf('/');
    return idx == -1 ? full : full.substring(idx + 1);
  }

  void _sync(Map<String, String> values) {
    if (_initialized) {
      return;
    }
    _initialized = true;
    _salesPrefixController.text = values['sales_prefix'] ?? 'INV';
    _purchasePrefixController.text = values['purchase_prefix'] ?? 'PUR';
  }

  /// Validates and persists `sales_prefix` and `purchase_prefix`. Returns `true` on success.
  Future<bool> save({bool showSavedToast = true}) async {
    if (_saving) {
      return false;
    }
    final AppLocalizations l10n = AppLocalizations.of(context);
    setState(() {
      _saving = true;
      _errorText = null;
    });

    try {
      final SettingsService settings = ref.read(settingsServiceProvider);
      await settings.set('sales_prefix', _salesPrefixController.text);
      await settings.set('purchase_prefix', _purchasePrefixController.text);
      await _loadInitialPeeks();
      if (!mounted) {
        return false;
      }
      if (showSavedToast) {
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(SnackBar(content: Text(l10n.infoSaved)));
      }
      return true;
    } on AppException catch (e) {
      if (!mounted) {
        return false;
      }
      setState(() => _errorText = localizedMessage(l10n, e));
      return false;
    } catch (e, st) {
      AppLogger.error('settings', 'Failed saving numbering prefixes', e, st);
      if (!mounted) {
        return false;
      }
      setState(() => _errorText = l10n.errUnexpected);
      return false;
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ColorScheme colors = Theme.of(context).colorScheme;
    final AsyncValue<Map<String, String>> settingsAsync = ref.watch(
      allSettingsProvider,
    );

    return settingsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (Object error, StackTrace stack) =>
          Center(child: Text(l10n.errUnexpected)),
      data: (Map<String, String> values) {
        _sync(values);
        final String salesUpper = _salesPrefixController.text
            .trim()
            .toUpperCase();
        final String purchaseUpper = _purchasePrefixController.text
            .trim()
            .toUpperCase();

        return SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                TextField(
                  controller: _salesPrefixController,
                  decoration: InputDecoration(labelText: l10n.salesPrefix),
                ),
                const SizedBox(height: 8),
                Text(
                  '${l10n.salesNumberPreview}: ${salesUpper.isEmpty ? 'INV' : salesUpper}/$_salesPreviewTail',
                  style: AppTheme.amountTextStyle,
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: _purchasePrefixController,
                  decoration: InputDecoration(labelText: l10n.purchasePrefix),
                ),
                const SizedBox(height: 8),
                Text(
                  '${l10n.purchaseNumberPreview}: ${purchaseUpper.isEmpty ? 'PUR' : purchaseUpper}/$_purchasePreviewTail',
                  style: AppTheme.amountTextStyle,
                ),
                const SizedBox(height: 12),
                Text(
                  l10n.numberingApplyNote,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                if (_errorText != null) ...<Widget>[
                  const SizedBox(height: 16),
                  Text(_errorText!, style: TextStyle(color: colors.error)),
                ],
                if (widget.showSaveButton) ...<Widget>[
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: _saving ? null : () => save(),
                    child: Text(l10n.save),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
