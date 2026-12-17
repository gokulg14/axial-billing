import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/errors/app_messages.dart';
import '../../../core/india/gstin.dart';
import '../../../core/india/states.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/database.dart';
import '../../../services/company_service.dart';
import 'logo_picker_field.dart';

/// Editable company profile form shared between Settings -> Company and Setup Wizard.
class CompanyTab extends ConsumerStatefulWidget {
  const CompanyTab({this.showSaveButton = true, super.key});

  final bool showSaveButton;

  @override
  ConsumerState<CompanyTab> createState() => CompanyTabState();
}

/// Public state exposing [save] so the setup wizard can persist when clicking Next.
class CompanyTabState extends ConsumerState<CompanyTab> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _gstinController = TextEditingController();
  final TextEditingController _footerController = TextEditingController();

  String _stateCode = '32';
  String? _logoPath;
  bool _initialized = false;
  bool _saving = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _gstinController.addListener(() {
      if (mounted) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _gstinController.dispose();
    _footerController.dispose();
    super.dispose();
  }

  void _syncFromRow(CompanyRow? row) {
    if (_initialized) {
      return;
    }
    _initialized = true;
    if (row == null) {
      return;
    }
    _nameController.text = row.name;
    _addressController.text = row.address;
    _phoneController.text = row.phone;
    _emailController.text = row.email;
    _gstinController.text = row.gstin;
    _footerController.text = row.invoiceFooter;
    if (kIndianStates.containsKey(row.stateCode)) {
      _stateCode = row.stateCode;
    }
    _logoPath = row.logoPath;
  }

  /// Validates and saves company details. Returns `true` if saved cleanly.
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
      await ref
          .read(companyServiceProvider)
          .save(
            CompanyRow(
              id: 1,
              name: _nameController.text,
              address: _addressController.text,
              phone: _phoneController.text,
              email: _emailController.text,
              gstin: _gstinController.text,
              stateCode: _stateCode,
              stateName: kIndianStates[_stateCode] ?? '',
              logoPath: _logoPath,
              invoiceFooter: _footerController.text,
              appName: 'AXIAL',
              appLogoPath: null,
            ),
          );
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
      AppLogger.error('company', 'Failed to save company profile', e, st);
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
    final AsyncValue<CompanyRow?> companyAsync = ref.watch(
      companyStreamProvider,
    );

    return companyAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (Object error, StackTrace stack) =>
          Center(child: Text(l10n.errUnexpected)),
      data: (CompanyRow? row) {
        _syncFromRow(row);
        final String normalizedGstin = normalizeGstin(_gstinController.text);
        final bool hasGstin = normalizedGstin.isNotEmpty;
        final bool gstinOk =
            !hasGstin || isValidGstin(normalizedGstin, _stateCode);

        return SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final bool twoCols = constraints.maxWidth >= 900;
              final List<DropdownMenuItem<String>> stateItems = kIndianStates
                  .entries
                  .map(
                    (MapEntry<String, String> entry) =>
                        DropdownMenuItem<String>(
                          value: entry.key,
                          child: Text('${entry.key} - ${entry.value}'),
                        ),
                  )
                  .toList();

              final Widget leftCol = Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  TextField(
                    controller: _nameController,
                    autofocus: true,
                    decoration: InputDecoration(labelText: l10n.companyName),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _addressController,
                    minLines: 2,
                    maxLines: 4,
                    decoration: InputDecoration(labelText: l10n.address),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: _stateCode,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: l10n.stateLabel),
                    items: stateItems,
                    onChanged: _saving
                        ? null
                        : (String? value) {
                            if (value != null) {
                              setState(() => _stateCode = value);
                            }
                          },
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _gstinController,
                    decoration: InputDecoration(
                      labelText: l10n.gstin,
                      helperText: hasGstin
                          ? (gstinOk ? l10n.gstinValid : l10n.gstinInvalidHint)
                          : null,
                      helperStyle: TextStyle(
                        color: gstinOk ? AppColors.success : colors.error,
                      ),
                    ),
                  ),
                ],
              );

              final Widget rightCol = Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  TextField(
                    controller: _phoneController,
                    decoration: InputDecoration(labelText: l10n.phone),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _emailController,
                    decoration: InputDecoration(labelText: l10n.email),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _footerController,
                    minLines: 2,
                    maxLines: 3,
                    decoration: InputDecoration(labelText: l10n.invoiceFooter),
                  ),
                  const SizedBox(height: 16),
                  LogoPickerField(
                    label: l10n.companyLogo,
                    kind: 'company',
                    logoPath: _logoPath,
                    onChanged: (String? path) =>
                        setState(() => _logoPath = path),
                  ),
                ],
              );

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  if (twoCols)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Expanded(child: leftCol),
                        const SizedBox(width: 24),
                        Expanded(child: rightCol),
                      ],
                    )
                  else ...<Widget>[
                    leftCol,
                    const SizedBox(height: 16),
                    rightCol,
                  ],
                  if (_errorText != null) ...<Widget>[
                    const SizedBox(height: 16),
                    Text(_errorText!, style: TextStyle(color: colors.error)),
                  ],
                  if (widget.showSaveButton) ...<Widget>[
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: _saving ? null : () => save(),
                      child: _saving
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(l10n.save),
                    ),
                  ],
                ],
              );
            },
          ),
        );
      },
    );
  }
}
