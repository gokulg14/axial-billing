import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/errors/app_messages.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/logging/app_logger.dart';
import '../../../services/settings_service.dart';

/// Billing and operational rule switches shared between Settings and Setup Wizard.
class RulesTab extends ConsumerStatefulWidget {
  const RulesTab({this.showSaveButton = true, super.key});

  final bool showSaveButton;

  @override
  ConsumerState<RulesTab> createState() => RulesTabState();
}

/// Public state exposing [save] for the setup wizard Next button.
class RulesTabState extends ConsumerState<RulesTab> {
  final TextEditingController _idleLockController = TextEditingController();

  bool _pricesIncludeTax = false;
  bool _allowNegativeStock = false;
  String _discountMode = 'percent';
  bool _roundOff = true;
  bool _purchaseByUser = false;
  String _receiptWidthMm = '80';

  bool _initialized = false;
  bool _saving = false;
  String? _errorText;
  Map<String, String> _loadedValues = const <String, String>{};

  @override
  void dispose() {
    _idleLockController.dispose();
    super.dispose();
  }

  void _sync(Map<String, String> values) {
    _loadedValues = values;
    if (_initialized) {
      return;
    }
    _initialized = true;
    _pricesIncludeTax = values['prices_include_tax'] == '1';
    _allowNegativeStock = values['allow_negative_stock'] == '1';
    _discountMode = values['discount_mode'] == 'amount' ? 'amount' : 'percent';
    _roundOff = values['round_off'] != '0';
    _purchaseByUser = values['purchase_by_user'] == '1';
    _receiptWidthMm = values['receipt_width_mm'] == '58' ? '58' : '80';
    _idleLockController.text = values['idle_lock_minutes'] ?? '0';
  }

  /// Validates and persists changed rule settings. Returns `true` on success.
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
      final Map<String, String> desired = <String, String>{
        'prices_include_tax': _pricesIncludeTax ? '1' : '0',
        'allow_negative_stock': _allowNegativeStock ? '1' : '0',
        'discount_mode': _discountMode,
        'round_off': _roundOff ? '1' : '0',
        'purchase_by_user': _purchaseByUser ? '1' : '0',
        'receipt_width_mm': _receiptWidthMm,
        'idle_lock_minutes': _idleLockController.text,
      };
      for (final MapEntry<String, String> entry in desired.entries) {
        if (_loadedValues[entry.key] != entry.value ||
            entry.key == 'idle_lock_minutes') {
          await settings.set(entry.key, entry.value);
        }
      }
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
      AppLogger.error('settings', 'Failed saving rules settings', e, st);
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
        return SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                SwitchListTile(
                  title: Text(l10n.pricesIncludeTax),
                  subtitle: Text(l10n.pricesIncludeTaxHelp),
                  value: _pricesIncludeTax,
                  onChanged: _saving
                      ? null
                      : (bool v) => setState(() => _pricesIncludeTax = v),
                ),
                SwitchListTile(
                  title: Text(l10n.allowNegativeStock),
                  subtitle: Text(l10n.allowNegativeStockHelp),
                  value: _allowNegativeStock,
                  onChanged: _saving
                      ? null
                      : (bool v) => setState(() => _allowNegativeStock = v),
                ),
                SwitchListTile(
                  title: Text(l10n.roundOff),
                  subtitle: Text(l10n.roundOffHelp),
                  value: _roundOff,
                  onChanged: _saving
                      ? null
                      : (bool v) => setState(() => _roundOff = v),
                ),
                SwitchListTile(
                  title: Text(l10n.purchaseByUser),
                  subtitle: Text(l10n.purchaseByUserHelp),
                  value: _purchaseByUser,
                  onChanged: _saving
                      ? null
                      : (bool v) => setState(() => _purchaseByUser = v),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: _discountMode,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: l10n.discountMode,
                    helperText: l10n.discountModeHelp,
                  ),
                  items: <DropdownMenuItem<String>>[
                    DropdownMenuItem<String>(
                      value: 'percent',
                      child: Text(l10n.discountPercent),
                    ),
                    DropdownMenuItem<String>(
                      value: 'amount',
                      child: Text(l10n.discountAmount),
                    ),
                  ],
                  onChanged: _saving
                      ? null
                      : (String? v) {
                          if (v != null) {
                            setState(() => _discountMode = v);
                          }
                        },
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: _receiptWidthMm,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: l10n.receiptWidthMm,
                    helperText: l10n.receiptWidthHelp,
                  ),
                  items: <DropdownMenuItem<String>>[
                    DropdownMenuItem<String>(
                      value: '80',
                      child: Text(l10n.receiptWidth80),
                    ),
                    DropdownMenuItem<String>(
                      value: '58',
                      child: Text(l10n.receiptWidth58),
                    ),
                  ],
                  onChanged: _saving
                      ? null
                      : (String? v) {
                          if (v != null) {
                            setState(() => _receiptWidthMm = v);
                          }
                        },
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _idleLockController,
                  decoration: InputDecoration(
                    labelText: l10n.idleLockMinutes,
                    helperText: l10n.idleLockHelp,
                  ),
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
