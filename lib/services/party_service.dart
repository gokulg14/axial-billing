import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/errors/app_exception.dart';
import '../core/india/party_validation.dart';
import '../core/india/states.dart';
import '../core/logging/app_logger.dart';
import '../core/session/permission.dart';
import '../core/session/session.dart';
import '../data/database.dart';
import '../data/providers.dart';
import '../data/repositories/company_repository.dart';
import '../data/repositories/party_repository.dart';
import 'audit_service.dart';

/// Input payload for creating or updating a customer/supplier party.
class PartyInput {
  const PartyInput({
    required this.type,
    required this.name,
    this.phone = '',
    this.address = '',
    this.stateCode = '',
    this.gstin = '',
  });

  final String type;
  final String name;
  final String phone;
  final String address;
  final String stateCode;
  final String gstin;
}

/// Manages customers and suppliers with Walk-in protection and GSTIN/state validation.
class PartyService {
  PartyService(this._db, this._parties, this._company, this._audit);

  final AppDatabase _db;
  final PartyRepository _parties;
  final CompanyRepository _company;
  final AuditService _audit;

  /// Creates a customer or supplier party. Needs [Permission.addParty].
  Future<PartyRow> create(PartyInput input) async {
    Session.requirePermission(Permission.addParty);

    final String type = validatePartyType(input.type);
    final String name = validatePartyName(input.name);
    final String phone = validatePartyPhone(input.phone);
    final String address = validatePartyAddress(input.address);
    final String stateCode = await _resolveStateCode(
      type: type,
      rawStateCode: input.stateCode,
    );
    final String gstin = validatePartyGstin(input.gstin, stateCode);

    final PartyRow created = await _db.transaction(() async {
      final PartyRow row = await _parties.insert(
        PartiesCompanion.insert(
          type: type,
          name: name,
          phone: phone,
          address: address,
          stateCode: stateCode,
          gstin: gstin,
          isWalkin: const Value<int>(0),
          isActive: const Value<int>(1),
        ),
      );
      await _audit.log(
        'party_created',
        'parties',
        row.id,
        newJson: jsonEncode(partyAuditMap(row)),
      );
      return row;
    });

    AppLogger.info('parties', 'Party created id=${created.id}');
    return created;
  }

  /// Updates an existing party (Walk-in can update phone and address only). Needs [Permission.editParties].
  Future<PartyRow> update(int id, PartyInput input) async {
    Session.requirePermission(Permission.editParties);

    final PartyRow? existing = await _parties.findById(id);
    if (existing == null) {
      throw const AppException('Party not found.', key: 'errPartyNotFound');
    }

    final String phone = validatePartyPhone(input.phone);
    final String address = validatePartyAddress(input.address);

    if (existing.isWalkin == 1) {
      final PartyRow updated = await _db.transaction(() async {
        final PartyRow saved = await _parties.updateFields(
          id,
          type: existing.type,
          name: existing.name,
          phone: phone,
          address: address,
          stateCode: existing.stateCode,
          gstin: existing.gstin,
        );
        await _audit.log(
          'party_updated',
          'parties',
          id,
          oldJson: jsonEncode(partyAuditMap(existing)),
          newJson: jsonEncode(partyAuditMap(saved)),
        );
        return saved;
      });
      AppLogger.info('parties', 'Walk-in party updated id=$id');
      return updated;
    }

    final String type = validatePartyType(input.type);
    final String name = validatePartyName(input.name);
    final String stateCode = await _resolveStateCode(
      type: type,
      rawStateCode: input.stateCode,
    );
    final String gstin = validatePartyGstin(input.gstin, stateCode);

    final PartyRow updated = await _db.transaction(() async {
      final PartyRow saved = await _parties.updateFields(
        id,
        type: type,
        name: name,
        phone: phone,
        address: address,
        stateCode: stateCode,
        gstin: gstin,
      );
      await _audit.log(
        'party_updated',
        'parties',
        id,
        oldJson: jsonEncode(partyAuditMap(existing)),
        newJson: jsonEncode(partyAuditMap(saved)),
      );
      return saved;
    });

    AppLogger.info('parties', 'Party updated id=$id');
    return updated;
  }

  /// Enables or disables a party (Walk-in cannot be disabled). Needs [Permission.editParties].
  Future<void> setActive(int id, bool active) async {
    Session.requirePermission(Permission.editParties);

    await _db.transaction(() async {
      final PartyRow? existing = await _parties.findById(id);
      if (existing == null) {
        throw const AppException('Party not found.', key: 'errPartyNotFound');
      }
      if (existing.isWalkin == 1 && !active) {
        throw const AppException(
          'Walk-in Customer cannot be disabled or renamed.',
          key: 'errWalkInProtected',
        );
      }
      if ((existing.isActive == 1) == active) {
        return;
      }
      await _parties.setActive(id, active);
      await _audit.log(
        active ? 'party_enabled' : 'party_disabled',
        'parties',
        id,
        oldJson: jsonEncode(<String, Object?>{'is_active': existing.isActive}),
        newJson: jsonEncode(<String, Object?>{'is_active': active ? 1 : 0}),
      );
    });

    AppLogger.info('parties', 'Party active=$active id=$id');
  }

  /// Searches parties by name or phone, optionally filtered by [type] and [activeOnly].
  Future<List<PartyRow>> search(
    String text, {
    String? type,
    bool activeOnly = true,
  }) {
    Session.requireUser();
    if (type != null && type.isNotEmpty && !kAllowedPartyTypes.contains(type)) {
      throw const AppException(
        'Invalid party type.',
        key: 'errInvalidSettingValue',
      );
    }
    return _parties.search(text, type: type, activeOnly: activeOnly);
  }

  /// Returns active parties with a matching phone number (duplicate warning helper).
  Future<List<PartyRow>> findByPhone(String phone, {int? excludeId}) async {
    Session.requireUser();
    final String key = canonicalPhoneKey(phone);
    if (key.isEmpty) {
      return <PartyRow>[];
    }
    final List<PartyRow> candidates = await _parties.listActiveWithPhone();
    return candidates
        .where(
          (PartyRow p) =>
              (excludeId == null || p.id != excludeId) &&
              canonicalPhoneKey(p.phone) == key,
        )
        .toList();
  }

  /// Returns the seeded Walk-in Customer record.
  Future<PartyRow> walkIn() async {
    Session.requireUser();
    final PartyRow? row = await _parties.findWalkIn();
    if (row == null) {
      throw const AppException(
        'Walk-in party missing.',
        key: 'errPartyNotFound',
      );
    }
    return row;
  }

  Future<String> _resolveStateCode({
    required String type,
    required String rawStateCode,
  }) async {
    final String stateCode = rawStateCode.trim();
    if (stateCode.isNotEmpty) {
      if (!kIndianStates.containsKey(stateCode)) {
        throw const AppException(
          'Select a valid state.',
          key: 'errInvalidState',
        );
      }
      return stateCode;
    }
    if (type == 'customer' || type == 'both') {
      final CompanyRow? company = await _company.get();
      if (company != null && kIndianStates.containsKey(company.stateCode)) {
        return company.stateCode;
      }
    }
    return '';
  }
}

/// Provides the application [PartyService].
final Provider<PartyService> partyServiceProvider = Provider<PartyService>(
  (Ref ref) => PartyService(
    ref.watch(appDatabaseProvider),
    ref.watch(partyRepositoryProvider),
    ref.watch(companyRepositoryProvider),
    ref.watch(auditServiceProvider),
  ),
);
