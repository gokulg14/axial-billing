import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:axial_billing/core/errors/app_exception.dart';
import 'package:axial_billing/core/session/app_user.dart';
import 'package:axial_billing/core/session/role.dart';
import 'package:axial_billing/core/session/session.dart';
import 'package:axial_billing/data/database.dart';
import 'package:axial_billing/data/repositories/company_repository.dart';
import 'package:axial_billing/services/audit_service.dart';
import 'package:axial_billing/services/company_service.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  late AppDatabase db;
  late CompanyRepository repo;
  late AuditService audit;
  late CompanyService service;
  late Directory tempDir;

  const AppUser adminUser = AppUser(
    id: 1,
    username: 'admin',
    fullName: 'Admin',
    role: Role.admin,
    mustChangePassword: false,
  );
  const AppUser ownerUser = AppUser(
    id: 2,
    username: 'owner',
    fullName: 'Owner',
    role: Role.owner,
    mustChangePassword: false,
  );
  const AppUser staffUser = AppUser(
    id: 3,
    username: 'staff',
    fullName: 'Staff',
    role: Role.user,
    mustChangePassword: false,
  );

  CompanyRow sampleCompany({
    String name = 'Test Shop',
    String address = 'MG Road, Kochi',
    String phone = '+91 98765-43210',
    String email = 'shop@example.com',
    String gstin = '32aaaaa0000a1z5',
    String stateCode = '32',
    String invoiceFooter = 'Thank you!',
  }) {
    return CompanyRow(
      id: 1,
      name: name,
      address: address,
      phone: phone,
      email: email,
      gstin: gstin,
      stateCode: stateCode,
      stateName: '',
      logoPath: null,
      invoiceFooter: invoiceFooter,
      appName: 'AXIAL',
      appLogoPath: null,
    );
  }

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    repo = CompanyRepository(db);
    audit = AuditService(db, currentUserId: () => Session.current?.id);
    service = CompanyService(db, repo, audit);
    tempDir = await Directory.systemTemp.createTemp('axial_company_test_');
    Session.current = adminUser;
  });

  tearDown(() async {
    Session.current = null;
    await db.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test(
    'save upserts row 1, sets stateName, upper-cases GSTIN, and logs audit',
    () async {
      expect(CompanyService.isSetupComplete(await service.get()), isFalse);

      await service.save(sampleCompany());

      final CompanyRow? saved = await service.get();
      expect(saved, isNotNull);
      expect(saved!.id, 1);
      expect(saved.name, 'Test Shop');
      expect(saved.stateCode, '32');
      expect(saved.stateName, 'Kerala');
      expect(saved.gstin, '32AAAAA0000A1Z5');
      expect(CompanyService.isSetupComplete(saved), isTrue);

      final List<AuditLogRow> logs = await db.select(db.auditLog).get();
      expect(logs, hasLength(1));
      expect(logs.first.action, 'company_created');
      expect(logs.first.entity, 'company');
      expect(
        jsonDecode(logs.first.newJson!),
        containsPair('state_name', 'Kerala'),
      );
    },
  );

  test(
    'save validates required fields, state, phone, email, and GSTIN',
    () async {
      await expectLater(
        service.save(sampleCompany(name: '   ')),
        throwsA(
          isA<AppException>().having(
            (AppException e) => e.key,
            'key',
            'errRequired',
          ),
        ),
      );
      await expectLater(
        service.save(sampleCompany(address: '')),
        throwsA(
          isA<AppException>().having(
            (AppException e) => e.key,
            'key',
            'errRequired',
          ),
        ),
      );
      await expectLater(
        service.save(sampleCompany(stateCode: '99')),
        throwsA(
          isA<AppException>().having(
            (AppException e) => e.key,
            'key',
            'errInvalidState',
          ),
        ),
      );
      await expectLater(
        service.save(sampleCompany(phone: '12345')),
        throwsA(
          isA<AppException>().having(
            (AppException e) => e.key,
            'key',
            'errInvalidPhone',
          ),
        ),
      );
      await expectLater(
        service.save(sampleCompany(email: 'not-an-email')),
        throwsA(
          isA<AppException>().having(
            (AppException e) => e.key,
            'key',
            'errInvalidEmail',
          ),
        ),
      );
      await expectLater(
        service.save(sampleCompany(gstin: '33AAAAA0000A1Z5', stateCode: '32')),
        throwsA(
          isA<AppException>().having(
            (AppException e) => e.key,
            'key',
            'errInvalidGstin',
          ),
        ),
      );

      // Optional GSTIN, phone, email may be omitted.
      await service.save(sampleCompany(phone: '', email: '', gstin: ''));
      expect((await service.get())?.gstin, '');
    },
  );

  test('saveBranding requires Owner, preserves company profile, and saves preserve branding', () async {
    await expectLater(
      service.saveBranding('My Brand', null),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errNotAllowed',
        ),
      ),
    );

    Session.current = ownerUser;
    await service.saveBranding('ShopPOS', r'C:\temp\app_logo.png');
    final CompanyRow? afterBranding = await service.get();
    expect(afterBranding?.appName, 'ShopPOS');
    expect(CompanyService.isSetupComplete(afterBranding), isFalse);

    Session.current = adminUser;
    await service.save(sampleCompany());
    final CompanyRow? afterCompany = await service.get();
    expect(afterCompany?.appName, 'ShopPOS');
    expect(afterCompany?.appLogoPath, r'C:\temp\app_logo.png');
    expect(afterCompany?.name, 'Test Shop');
  });

  test(
    'copyLogo validates type and size and removes previous extensions',
    () async {
      final Directory pickDir = Directory(p.join(tempDir.path, 'picked'))
        ..createSync();
      final Directory assetsDir = Directory(p.join(tempDir.path, 'assets'));

      final File badType = File(p.join(pickDir.path, 'logo.bmp'))
        ..writeAsBytesSync(<int>[1, 2, 3]);
      await expectLater(
        service.copyLogo(badType, assetsDir, kind: 'company'),
        throwsA(
          isA<AppException>().having(
            (AppException e) => e.key,
            'key',
            'errLogoType',
          ),
        ),
      );

      final File tooLarge = File(p.join(pickDir.path, 'big.png'))
        ..writeAsBytesSync(Uint8List(CompanyService.maxLogoBytes + 1));
      await expectLater(
        service.copyLogo(tooLarge, assetsDir, kind: 'company'),
        throwsA(
          isA<AppException>().having(
            (AppException e) => e.key,
            'key',
            'errLogoTooLarge',
          ),
        ),
      );

      final File pngLogo = File(p.join(pickDir.path, 'brand.PNG'))
        ..writeAsBytesSync(<int>[10, 20, 30]);
      final String firstDest = await service.copyLogo(
        pngLogo,
        assetsDir,
        kind: 'company',
      );
      expect(firstDest, p.join(assetsDir.path, 'company_logo.png'));
      expect(File(firstDest).existsSync(), isTrue);

      final File jpgLogo = File(p.join(pickDir.path, 'brand.jpg'))
        ..writeAsBytesSync(<int>[40, 50, 60]);
      final String secondDest = await service.copyLogo(
        jpgLogo,
        assetsDir,
        kind: 'company',
      );
      expect(secondDest, p.join(assetsDir.path, 'company_logo.jpg'));
      expect(File(secondDest).existsSync(), isTrue);
      expect(File(firstDest).existsSync(), isFalse);

      Session.current = staffUser;
      await expectLater(
        service.copyLogo(jpgLogo, assetsDir, kind: 'company'),
        throwsA(
          isA<AppException>().having(
            (AppException e) => e.key,
            'key',
            'errNotAllowed',
          ),
        ),
      );

      Session.current = adminUser;
      await expectLater(
        service.copyLogo(jpgLogo, assetsDir, kind: 'app'),
        throwsA(
          isA<AppException>().having(
            (AppException e) => e.key,
            'key',
            'errNotAllowed',
          ),
        ),
      );

      Session.current = ownerUser;
      final String appDest = await service.copyLogo(
        pngLogo,
        assetsDir,
        kind: 'app',
      );
      expect(appDest, p.join(assetsDir.path, 'app_logo.png'));
      expect(File(appDest).existsSync(), isTrue);
    },
  );
}
