import 'package:drift/native.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sollu_pos_client/core/database/app_database.dart';
import 'package:sollu_pos_client/core/network/dio_client.dart';
import 'package:sollu_pos_client/core/services/secure_storage_service.dart';
import 'package:sollu_pos_client/features/auth/data/employee_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late EmployeeRepository repository;

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    dotenv.testLoad(mergeWith: {
      'API_BASE_URL': 'http://api.sollu.test',
      'APP_NAME': 'Sollu POS',
    });

    db = AppDatabase.forTesting(NativeDatabase.memory());
    final dioClient = DioClient(SecureStorageService());
    repository = EmployeeRepository(dioClient, db);
  });

  tearDown(() async {
    await db.close();
  });

  test('getEmployees returns employees sorted alphabetically by name (case-insensitive)', () async {
    await db.into(db.employees).insert(
          EmployeesCompanion.insert(id: 'emp-1', name: 'Zaki'),
        );
    await db.into(db.employees).insert(
          EmployeesCompanion.insert(id: 'emp-2', name: 'andi'),
        );
    await db.into(db.employees).insert(
          EmployeesCompanion.insert(id: 'emp-3', name: 'Budi'),
        );
    await db.into(db.employees).insert(
          EmployeesCompanion.insert(id: 'emp-4', name: 'cici'),
        );

    final result = await repository.getEmployees();

    expect(
      result.map((e) => e.name).toList(),
      equals(['andi', 'Budi', 'cici', 'Zaki']),
    );
  });
}
