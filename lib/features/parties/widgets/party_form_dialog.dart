import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/errors/app_messages.dart';
import '../../../core/india/states.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/logging/app_logger.dart';
import '../../../data/database.dart';
import '../../../services/company_service.dart';
import '../../../services/party_service.dart';
import 'party_form_fields.dart';

/// Opens the dialog to create or edit a customer/supplier party; returns the saved [PartyRow] or `null`.
Future<PartyRow?> showPartyFormDialog(
  BuildContext context,
  WidgetRef ref, {
  PartyRow? existing,
  String defaultType = 'customer',
  String? initialType,
}) async {
  return showDialog<PartyRow?>(
    context: context,
    builder: (BuildContext dialogContext) => _PartyFormDialog(
      ref: ref,
      existing: existing,
      defaultType: initialType ?? defaultType,
    ),
  );
}

class _PartyFormDialog extends StatefulWidget {
  const _PartyFormDialog({
    required this.ref,
    this.existing,
    required this.defaultType,
  });

  final WidgetRef ref;
  final PartyRow? existing;
  final String defaultType;

  @override
  State<_PartyFormDialog> createState() => _PartyFormDialogState();
}

class _PartyFormDialogState extends State<_PartyFormDialog> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _gstinController = TextEditingController();

  late String _type;
  String _stateCode = '';
  bool _saving = false;
  String? _errorText;

  bool get _isEdit => widget.existing != null;
  bool get _isWalkIn => widget.existing?.isWalkin == 1;

  @override
  void initState() {
    super.initState();
    final PartyRow? existing = widget.existing;
    if (existing != null) {
      _type = existing.type;
      _nameController.text = existing.name;
      _phoneController.text = existing.phone;
      _addressController.text = existing.address;
      _stateCode = existing.stateCode;
      _gstinController.text = existing.gstin;
    } else {
      _type = widget.defaultType;
      Future<void>.microtask(_prefillCompanyState);
    }
    _gstinController.addListener(() {
      if (mounted) {
        setState(() {});
      }
    });
  }

  Future<void> _prefillCompanyState() async {
    if (_type != 'customer' && _type != 'both') {
      return;
    }
    final CompanyRow? company = await widget.ref
        .read(companyServiceProvider)
        .get();
    if (!mounted || _stateCode.isNotEmpty || company == null) {
      return;
    }
    if (kIndianStates.containsKey(company.stateCode)) {
      setState(() => _stateCode = company.stateCode);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _gstinController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) {
      return;
    }
    final AppLocalizations l10n = AppLocalizations.of(context);
    setState(() {
      _saving = true;
      _errorText = null;
    });

    try {
      final PartyService service = widget.ref.read(partyServiceProvider);
      final List<PartyRow> dupes = await service.findByPhone(
        _phoneController.text,
        excludeId: widget.existing?.id,
      );
      if (!mounted) {
        return;
      }
      if (dupes.isNotEmpty) {
        final bool proceed = await showDuplicatePhoneDialog(context, dupes);
        if (!proceed || !mounted) {
          return;
        }
      }

      final PartyInput input = PartyInput(
        type: _type,
        name: _nameController.text,
        phone: _phoneController.text,
        address: _addressController.text,
        stateCode: _stateCode,
        gstin: _gstinController.text,
      );
      final PartyRow savedParty = _isEdit
          ? await service.update(widget.existing!.id, input)
          : await service.create(input);
      if (!mounted) {
        return;
      }
      Navigator.of(context).pop(savedParty);
    } on AppException catch (e) {
      if (mounted) {
        setState(() => _errorText = localizedMessage(l10n, e));
      }
    } catch (e, st) {
      AppLogger.error('parties', 'Failed saving party', e, st);
      if (mounted) {
        setState(() => _errorText = l10n.errUnexpected);
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);

    return AlertDialog(
      title: Text(_isEdit ? l10n.editParty : l10n.addParty),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: PartyFormFields(
            saving: _saving,
            isWalkIn: _isWalkIn,
            type: _type,
            stateCode: _stateCode,
            nameController: _nameController,
            phoneController: _phoneController,
            addressController: _addressController,
            gstinController: _gstinController,
            errorText: _errorText,
            onTypeChanged: (String t) => setState(() => _type = t),
            onStateChanged: (String s) => setState(() => _stateCode = s),
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(null),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: _saving ? null : _submit,
          child: Text(l10n.save),
        ),
      ],
    );
  }
}
