import 'package:axial_billing/core/errors/app_exception.dart';
import 'package:axial_billing/core/session/app_user.dart';
import 'package:axial_billing/core/session/role.dart';
import 'package:axial_billing/core/session/session.dart';
import 'package:axial_billing/data/database.dart';
import 'package:axial_billing/data/repositories/company_repository.dart';
import 'package:axial_billing/data/repositories/party_repository.dart';
import 'package:axial_billing/services/audit_service.dart';
import 'package:axial_billing/services/company_service.dart';
import 'package:axial_billing/services/party_service.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late PartyRepository partyRepo;
  late CompanyRepository companyRepo;
  late AuditService audit;
  late CompanyService companyService;
  late PartyService partyService;

  const AppUser adminUser = AppUser(
    id: 1,
    username: 'admin',
    fullName: 'Admin',
    role: Role.admin,
    mustChangePassword: false,
  );
  const AppUser staffUser = AppUser(
    id: 2,
    username: 'staff',
    fullName: 'Staff',
    role: Role.user,
    mustChangePassword: false,
  );

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    partyRepo = PartyRepository(db);
    companyRepo = CompanyRepository(db);
    audit = AuditService(db, currentUserId: () => Session.current?.id);
    companyService = CompanyService(db, companyRepo, audit);
    partyService = PartyService(db, partyRepo, companyRepo, audit);
    Session.current = adminUser;
  });

  tearDown(() async {
    Session.current = null;
    await db.close();
  });

  test(
    'create customer defaults state to company state when company exists',
    () async {
      await companyService.save(
        const CompanyRow(
          id: 1,
          name: 'Test Shop',
          address: 'Kochi',
          phone: '',
          email: '',
          gstin: '32AAAAA0000A1Z5',
          stateCode: '32',
          stateName: 'Kerala',
          logoPath: null,
          invoiceFooter: '',
          appName: 'AXIAL',
          appLogoPath: null,
        ),
      );

      final PartyRow ravi = await partyService.create(
        const PartyInput(type: 'customer', name: 'Ravi', phone: '9876543210'),
      );
      expect(ravi.stateCode, '32');

      // Supplier with no state stays empty unless explicitly chosen.
      final PartyRow supNoState = await partyService.create(
        const PartyInput(type: 'supplier', name: 'Local Supplier'),
      );
      expect(supNoState.stateCode, '');
    },
  );

  test('validates name, type, phone, and GSTIN against state', () async {
    await expectLater(
      partyService.create(const PartyInput(type: 'customer', name: '  ')),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errRequired',
        ),
      ),
    );
    await expectLater(
      partyService.create(const PartyInput(type: 'vendor', name: 'Test')),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errInvalidSettingValue',
        ),
      ),
    );
    await expectLater(
      partyService.create(
        const PartyInput(type: 'customer', name: 'Ravi', phone: '12345'),
      ),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errInvalidPhone',
        ),
      ),
    );
    await expectLater(
      partyService.create(
        const PartyInput(
          type: 'supplier',
          name: 'Meera Traders',
          stateCode: '',
          gstin: '33AAAAA0000A1Z5',
        ),
      ),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errInvalidGstin',
        ),
      ),
    );

    final PartyRow meera = await partyService.create(
      const PartyInput(
        type: 'customer',
        name: 'Meera Traders',
        stateCode: '33',
        gstin: '33aaaaa0000a1z5',
      ),
    );
    expect(meera.gstin, '33AAAAA0000A1Z5');
  });

  test(
    'Walk-in party allows phone/address update only and cannot be disabled',
    () async {
      final PartyRow walkIn = await partyService.walkIn();
      expect(walkIn.isWalkin, 1);

      await expectLater(
        partyService.setActive(walkIn.id, false),
        throwsA(
          isA<AppException>().having(
            (AppException e) => e.key,
            'key',
            'errWalkInProtected',
          ),
        ),
      );

      final PartyRow updated = await partyService.update(
        walkIn.id,
        const PartyInput(
          type: 'supplier',
          name: 'Hacked Name',
          phone: '+91 9876543210',
          address: 'Counter 1',
          stateCode: '33',
        ),
      );
      expect(updated.name, 'Walk-in Customer');
      expect(updated.type, 'customer');
      expect(updated.phone, '+91 9876543210');
      expect(updated.address, 'Counter 1');
    },
  );

  test(
    'search filters customer/supplier/both and findByPhone detects duplicates',
    () async {
      final PartyRow cust = await partyService.create(
        const PartyInput(
          type: 'customer',
          name: 'Ravi Kumar',
          phone: '98765-43210',
        ),
      );
      final PartyRow sup = await partyService.create(
        const PartyInput(
          type: 'supplier',
          name: 'Kerala Supplies',
          stateCode: '32',
          gstin: '32BBBBB1111B1Z6',
          phone: '9123456789',
        ),
      );
      final PartyRow both = await partyService.create(
        const PartyInput(
          type: 'both',
          name: 'Allied Trade',
          phone: '+91 9876543210',
        ),
      );

      final List<PartyRow> customers = await partyService.search(
        '',
        type: 'customer',
      );
      expect(
        customers.map((PartyRow p) => p.id),
        containsAll(<int>[cust.id, both.id]),
      );
      expect(customers.map((PartyRow p) => p.id), isNot(contains(sup.id)));

      final List<PartyRow> suppliers = await partyService.search(
        '',
        type: 'supplier',
      );
      expect(
        suppliers.map((PartyRow p) => p.id),
        containsAll(<int>[sup.id, both.id]),
      );
      expect(suppliers.map((PartyRow p) => p.id), isNot(contains(cust.id)));

      final List<PartyRow> phoneDupes = await partyService.findByPhone(
        '9876543210',
      );
      expect(
        phoneDupes.map((PartyRow p) => p.id),
        containsAll(<int>[cust.id, both.id]),
      );

      await partyService.setActive(both.id, false);
      expect(await partyService.search('Allied'), isEmpty);
      expect(
        await partyService.search('Allied', activeOnly: false),
        hasLength(1),
      );
    },
  );

  test(
    'User role can addParty and search, but cannot update or setActive',
    () async {
      Session.current = staffUser;
      final PartyRow created = await partyService.create(
        const PartyInput(
          type: 'customer',
          name: 'Counter Customer',
          phone: '9988776655',
        ),
      );
      expect(await partyService.search('Counter'), hasLength(1));

      await expectLater(
        partyService.update(
          created.id,
          const PartyInput(type: 'customer', name: 'Changed'),
        ),
        throwsA(
          isA<AppException>().having(
            (AppException e) => e.key,
            'key',
            'errNotAllowed',
          ),
        ),
      );
      await expectLater(
        partyService.setActive(created.id, false),
        throwsA(
          isA<AppException>().having(
            (AppException e) => e.key,
            'key',
            'errNotAllowed',
          ),
        ),
      );
    },
  );
}
