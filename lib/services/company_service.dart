import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../core/errors/app_exception.dart';
import '../core/india/company_validation.dart';
import '../core/india/states.dart';
import '../core/logging/app_logger.dart';
import '../core/session/permission.dart';
import '../core/session/session.dart';
import '../data/database.dart';
import '../data/providers.dart';
import '../data/repositories/company_repository.dart';
import 'audit_service.dart';

/// Display branding resolved from the company table or fallback defaults.
class AppBranding {
  const AppBranding({required this.appName, this.appLogoPath});

  final String appName;
  final String? appLogoPath;
}

/// Manages the singleton company profile, GSTIN/state validation, logos, and Owner branding.
class CompanyService {
  CompanyService(this._db, this._repo, this._audit);

  static const int maxLogoBytes = 1024 * 1024;
  static const List<String> _allowedLogoExtensions = <String>[
    '.png',
    '.jpg',
    '.jpeg',
  ];

  final AppDatabase _db;
  final CompanyRepository _repo;
  final AuditService _audit;

  /// Returns the saved company row, or `null` before first setup. No special permission.
  Future<CompanyRow?> get() => _repo.get();

  /// Streams the company row (`id = 1`). No special permission.
  Stream<CompanyRow?> watch() => _repo.watch();

  /// Returns `true` when required company setup fields (name, address, state) are valid.
  static bool isSetupComplete(CompanyRow? row) {
    if (row == null) {
      return false;
    }
    return row.name.trim().isNotEmpty &&
        row.address.trim().isNotEmpty &&
        kIndianStates.containsKey(row.stateCode);
  }

  /// Validates and saves company profile details on row `id = 1`. Needs [Permission.editSettings].
  Future<void> save(CompanyRow input) async {
    Session.requirePermission(Permission.editSettings);
    final ValidatedCompany valid = validateCompanyInput(input);

    await _db.transaction(() async {
      final CompanyRow? existing = await _repo.get();
      final String preservedAppName =
          existing != null && existing.appName.trim().isNotEmpty
          ? existing.appName
          : 'AXIAL';

      await _repo.upsert(
        CompanyCompanion(
          id: const Value<int>(1),
          name: Value<String>(valid.name),
          address: Value<String>(valid.address),
          phone: Value<String>(valid.phone),
          email: Value<String>(valid.email),
          gstin: Value<String>(valid.gstin),
          stateCode: Value<String>(valid.stateCode),
          stateName: Value<String>(valid.stateName),
          logoPath: Value<String?>(valid.logoPath),
          invoiceFooter: Value<String>(valid.invoiceFooter),
          appName: Value<String>(preservedAppName),
          appLogoPath: Value<String?>(existing?.appLogoPath),
        ),
      );

      await _audit.log(
        existing == null ? 'company_created' : 'company_updated',
        'company',
        1,
        oldJson: existing == null ? null : jsonEncode(_companyJson(existing)),
        newJson: jsonEncode(<String, Object?>{
          'name': valid.name,
          'state_code': valid.stateCode,
          'state_name': valid.stateName,
          'gstin': valid.gstin,
        }),
      );
    });

    AppLogger.info('company', 'Company profile saved');
  }

  /// Updates the application branding name and logo path. Needs [Permission.ownerTools].
  Future<void> saveBranding(String appName, String? appLogoPath) async {
    Session.requirePermission(Permission.ownerTools);

    final String cleanName = appName.trim();
    if (cleanName.isEmpty) {
      throw const AppException(
        'App name is required.',
        key: 'errRequired',
        params: <String, String>{'field': 'App name'},
      );
    }
    if (cleanName.length > 100) {
      throw const AppException(
        'App name must be at most 100 characters.',
        key: 'errNameTooLong',
      );
    }

    final String? cleanLogo = cleanOptionalPath(appLogoPath);

    await _db.transaction(() async {
      final CompanyRow? existing = await _repo.get();
      await _repo.upsert(
        CompanyCompanion(
          id: const Value<int>(1),
          name: Value<String>(existing?.name ?? ''),
          address: Value<String>(existing?.address ?? ''),
          phone: Value<String>(existing?.phone ?? ''),
          email: Value<String>(existing?.email ?? ''),
          gstin: Value<String>(existing?.gstin ?? ''),
          stateCode: Value<String>(existing?.stateCode ?? ''),
          stateName: Value<String>(existing?.stateName ?? ''),
          logoPath: Value<String?>(existing?.logoPath),
          invoiceFooter: Value<String>(existing?.invoiceFooter ?? ''),
          appName: Value<String>(cleanName),
          appLogoPath: Value<String?>(cleanLogo),
        ),
      );

      await _audit.log(
        'branding_updated',
        'company',
        1,
        oldJson: existing == null
            ? null
            : jsonEncode(<String, Object?>{
                'app_name': existing.appName,
                'app_logo_path': existing.appLogoPath,
              }),
        newJson: jsonEncode(<String, Object?>{
          'app_name': cleanName,
          'app_logo_path': cleanLogo,
        }),
      );
    });

    AppLogger.info('company', 'Application branding updated');
  }

  /// Validates [picked] (`.png`/`.jpg`/`.jpeg` <= 1 MB) and copies it into [assetsDir]
  /// as `company_logo.<ext>` (`kind == 'company'`) or `app_logo.<ext>` (`kind == 'app'`).
  Future<String> copyLogo(
    File picked,
    Directory assetsDir, {
    required String kind,
  }) async {
    if (kind == 'app') {
      Session.requirePermission(Permission.ownerTools);
    } else if (kind == 'company') {
      Session.requirePermission(Permission.editSettings);
    } else {
      throw ArgumentError.value(kind, 'kind', 'Expected company or app');
    }

    final String ext = p.extension(picked.path).toLowerCase();
    if (!_allowedLogoExtensions.contains(ext) || !await picked.exists()) {
      throw const AppException(
        'Logo must be a PNG or JPG image.',
        key: 'errLogoType',
      );
    }
    if (await picked.length() > maxLogoBytes) {
      throw const AppException(
        'Logo file must be 1 MB or smaller.',
        key: 'errLogoTooLarge',
      );
    }

    if (!await assetsDir.exists()) {
      await assetsDir.create(recursive: true);
    }

    final String baseName = kind == 'app' ? 'app_logo' : 'company_logo';
    final String destinationPath = p.join(assetsDir.path, '$baseName$ext');

    for (final String candidateExt in _allowedLogoExtensions) {
      final File oldFile = File(
        p.join(assetsDir.path, '$baseName$candidateExt'),
      );
      if (!p.equals(oldFile.path, destinationPath) && await oldFile.exists()) {
        await oldFile.delete();
      }
    }

    if (!p.equals(picked.path, destinationPath)) {
      await picked.copy(destinationPath);
    }
    AppLogger.info('company', 'Logo copied kind=$kind ext=$ext');
    return destinationPath;
  }

  static Map<String, Object?> _companyJson(CompanyRow row) => <String, Object?>{
    'name': row.name,
    'state_code': row.stateCode,
    'state_name': row.stateName,
    'gstin': row.gstin,
  };
}

/// Returns the `%APPDATA%\Axial\assets` directory.
Future<Directory> axialAssetsDir() async {
  final Directory dataDir = await axialDataDir();
  final Directory assetsDir = Directory(p.join(dataDir.path, 'assets'));
  if (!await assetsDir.exists()) {
    await assetsDir.create(recursive: true);
  }
  return assetsDir;
}

/// Provides the local assets directory (override in tests with a temp directory).
final FutureProvider<Directory> assetsDirectoryProvider =
    FutureProvider<Directory>((Ref ref) => axialAssetsDir());

/// Provides the application [CompanyService].
final Provider<CompanyService> companyServiceProvider =
    Provider<CompanyService>(
      (Ref ref) => CompanyService(
        ref.watch(appDatabaseProvider),
        ref.watch(companyRepositoryProvider),
        ref.watch(auditServiceProvider),
      ),
    );

/// Streams the singleton [CompanyRow] (`id = 1`).
final StreamProvider<CompanyRow?> companyStreamProvider =
    StreamProvider<CompanyRow?>(
      (Ref ref) => ref.watch(companyServiceProvider).watch(),
    );

/// Streams whether initial company setup has been completed.
final StreamProvider<bool> setupCompleteProvider = StreamProvider<bool>(
  (Ref ref) => ref
      .watch(companyServiceProvider)
      .watch()
      .map(CompanyService.isSetupComplete),
);

/// Provides current application branding (`appName` and `appLogoPath`) with defaults.
final Provider<AppBranding> appBrandingProvider = Provider<AppBranding>((
  Ref ref,
) {
  final CompanyRow? company = ref.watch(companyStreamProvider).value;
  final String rawName = company?.appName.trim() ?? '';
  return AppBranding(
    appName: rawName.isEmpty ? 'AXIAL' : rawName,
    appLogoPath: company?.appLogoPath,
  );
});
