import 'package:drift/drift.dart';

/// Application user accounts and roles.
@DataClassName('UserRow')
class Users extends Table {
  @override
  String get tableName => 'users';

  IntColumn get id => integer().autoIncrement()();
  TextColumn get username => text().unique()();
  TextColumn get passwordHash => text()();
  TextColumn get fullName => text()();
  TextColumn get role => text()();
  IntColumn get isActive => integer().withDefault(const Constant(1))();
  IntColumn get mustChangePassword =>
      integer().withDefault(const Constant(0))();
  TextColumn get createdAt => text()();
  TextColumn get lastLogin => text().nullable()();
}
