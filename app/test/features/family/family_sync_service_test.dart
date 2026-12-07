import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:dispensa_livre/core/db/database.dart';
import 'package:dispensa_livre/features/family/data/family_api_client.dart';
import 'package:dispensa_livre/features/family/data/family_sync_service.dart';
import 'package:dispensa_livre/features/pantry/data/pantry_repository.dart';

void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.into(db.pantries).insert(
          PantriesCompanion(
            id: const Value('fam_1'),
            name: const Value('Casa Silva'),
            memberId: const Value('mem_1'),
            memberName: const Value('Maria'),
            sessionToken: const Value('tok_123'),
            lastSyncCursor: const Value(10),
          ),
        );
  });

  tearDown(() async {
    await db.close();
  });

  test('syncNow pushes outbox, applies deltas in transaction, updates cursor',
      () async {
    await db.into(db.syncOutbox).insert(
          SyncOutboxCompanion(
            pantryId: const Value('fam_1'),
            entityType: const Value('product'),
            entitySyncId: const Value('prod_local_1'),
            op: const Value('upsert'),
            payloadJson: Value(jsonEncode({'name': 'Arroz'})),
            clientTs: const Value(1000),
          ),
        );

    late Map<String, dynamic> capturedBody;
    late String capturedAuth;

    final mockClient = MockClient((request) async {
      capturedAuth = request.headers['Authorization'] ?? '';
      capturedBody = jsonDecode(request.body) as Map<String, dynamic>;
      return http.Response(
        jsonEncode({
          'newCursor': 42,
          'appliedIds': ['prod_local_1'],
          'products': [
            {
              'syncId': 'prod_remote_1',
              'name': 'Feijão Carioca',
              'source': 'family_sync',
              'serverUpdatedAt': 2000,
            }
          ],
          'items': [
            {
              'syncId': 'item_remote_1',
              'productSyncId': 'prod_remote_1',
              'quantity': 3,
              'location': 'pantry',
              'status': 'active',
              'addedAt': 2000,
              'serverUpdatedAt': 2000,
            }
          ],
          'events': [],
        }),
        200,
      );
    });

    final api = FamilyApiClient(
      httpClient: mockClient,
      baseUrl: 'https://worker.test',
    );
    final syncService = FamilySyncService(db: db, apiClient: api);
    addTearDown(syncService.dispose);

    final ok = await syncService.syncNow();
    expect(ok, isTrue);
    expect(capturedAuth, 'Bearer tok_123');
    expect(capturedBody['cursor'], 10);
    expect((capturedBody['mutations'] as List).length, 1);

    final remainingOutbox = await db.select(db.syncOutbox).get();
    expect(remainingOutbox, isEmpty);

    final family = await (db.select(db.pantries)
          ..where((p) => p.id.equals('fam_1')))
        .getSingle();
    expect(family.lastSyncCursor, 42);

    final products = await (db.select(db.products)
          ..where((p) => p.syncId.equals('prod_remote_1')))
        .get();
    expect(products.length, 1);
    expect(products.first.name, 'Feijão Carioca');

    final items = await (db.select(db.pantryItems)
          ..where((i) => i.syncId.equals('item_remote_1')))
        .get();
    expect(items.length, 1);
    expect(items.first.quantity, 3);
  });

  test('syncNow applies exponential backoff on 429 error', () async {
    await db.into(db.syncOutbox).insert(
          SyncOutboxCompanion(
            pantryId: const Value('fam_1'),
            entityType: const Value('product'),
            entitySyncId: const Value('prod_1'),
            op: const Value('upsert'),
            payloadJson: const Value('{}'),
            clientTs: const Value(1000),
          ),
        );

    final fixedNow = DateTime(2026, 12, 4, 12, 0);
    final mockClient = MockClient(
      (_) async => http.Response(jsonEncode({'error': 'rate_limited'}), 429),
    );
    final api = FamilyApiClient(
      httpClient: mockClient,
      baseUrl: 'https://worker.test',
    );
    final syncService = FamilySyncService(
      db: db,
      apiClient: api,
      now: () => fixedNow,
    );
    addTearDown(syncService.dispose);

    final ok = await syncService.syncNow();
    expect(ok, isFalse);
    expect(syncService.state.status, FamilySyncStatus.error);

    final outbox = await db.select(db.syncOutbox).getSingle();
    expect(outbox.retryCount, 1);
    expect(
      outbox.nextAttemptAt,
      fixedNow.add(const Duration(seconds: 5)).millisecondsSinceEpoch,
    );
  });

  test('FamilyApiClient maps 409 family_full and 410 invite_expired', () async {
    final mockClient = MockClient((request) async {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      if (body['inviteCode'] == 'FULL') {
        return http.Response(jsonEncode({'error': 'family_full'}), 409);
      }
      return http.Response(jsonEncode({'error': 'invite_expired'}), 410);
    });

    final api = FamilyApiClient(
      httpClient: mockClient,
      baseUrl: 'https://worker.test',
    );

    expect(
      () => api.joinFamily(inviteCode: 'FULL', displayName: 'Ana'),
      throwsA(
        predicate<FamilyApiException>((e) => e.isFamilyFull),
      ),
    );
    expect(
      () => api.joinFamily(inviteCode: 'OLD', displayName: 'Ana'),
      throwsA(
        predicate<FamilyApiException>((e) => e.isInviteExpired),
      ),
    );
  });

  test('PantryRepository outbox emits camelCase productSyncId & triggers callback, and pull handles fieldTs Map & barcode collision', () async {
    final dbA = AppDatabase(NativeDatabase.memory());
    final dbB = AppDatabase(NativeDatabase.memory());
    addTearDown(() async {
      await dbA.close();
      await dbB.close();
    });

    for (final db in [dbA, dbB]) {
      await db.into(db.pantries).insert(
            PantriesCompanion.insert(
              id: 'fam-rt',
              name: 'Família Roundtrip',
              sessionToken: const Value('tok-rt'),
              lastSyncCursor: const Value(0),
            ),
          );
    }

    int mutationCallbacks = 0;
    final repoA = PantryRepository(
      dbA,
      onFamilyMutation: () => mutationCallbacks++,
    );

    await repoA.addProductAndItem(
      pantryId: 'fam-rt',
      name: 'Café Torrado',
      barcode: '7891234567890',
      quantity: 2,
      priceCents: 1850,
    );

    expect(mutationCallbacks, greaterThanOrEqualTo(2));

    late List<Map<String, dynamic>> capturedMutations;
    final mockClientA = MockClient((request) async {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      capturedMutations = (body['mutations'] as List<dynamic>).cast<Map<String, dynamic>>();
      return http.Response(
        jsonEncode({
          'newCursor': 2000,
          'products': const <Map<String, dynamic>>[],
          'items': const <Map<String, dynamic>>[],
          'events': const <Map<String, dynamic>>[],
          'appliedIds': capturedMutations.map((m) => m['mutationId']).toList(),
        }),
        200,
      );
    });

    final syncA = FamilySyncService(
      db: dbA,
      apiClient: FamilyApiClient(httpClient: mockClientA, baseUrl: 'https://worker.test'),
    );
    addTearDown(syncA.dispose);
    await syncA.syncNow();

    final prodMut = capturedMutations.firstWhere((m) => m['entityType'] == 'product');
    final itemMut = capturedMutations.firstWhere((m) => m['entityType'] == 'pantry_item');
    final prodPayload = prodMut['payload'] as Map<String, dynamic>;
    final itemPayload = itemMut['payload'] as Map<String, dynamic>;
    expect(prodPayload['fieldTs'], isA<Map<String, dynamic>>());
    expect(itemPayload['productSyncId'], prodMut['entitySyncId']);
    expect(itemPayload['priceCents'], 1850);

    // Pre-insert same barcode on dbB with a different local syncId to test collision handling
    await dbB.into(dbB.products).insert(
          ProductsCompanion.insert(
            pantryId: const Value('fam-rt'),
            syncId: const Value('local-old-sync-id'),
            name: 'Café Antigo',
            barcode: const Value('7891234567890'),
          ),
        );

    final mockClientB = MockClient((request) async {
      return http.Response(
        jsonEncode({
          'newCursor': 2000,
          'products': [
            {
              'syncId': prodMut['entitySyncId'],
              'name': 'Café Torrado',
              'barcode': '7891234567890',
              'categoryKey': 'beverages',
              'source': 'manual',
              'fieldTs': {'name': 2000},
              'serverUpdatedAt': 2000,
              'deletedAt': null,
            }
          ],
          'items': [
            {
              'syncId': itemMut['entitySyncId'],
              'productSyncId': prodMut['entitySyncId'],
              'quantity': 2,
              'priceCents': 1850,
              'location': 'pantry',
              'status': 'active',
              'addedAt': 2000,
              'fieldTs': {'quantity': 2000},
              'serverUpdatedAt': 2000,
              'deletedAt': null,
            }
          ],
          'events': [],
          'appliedIds': [],
        }),
        200,
      );
    });

    final syncB = FamilySyncService(
      db: dbB,
      apiClient: FamilyApiClient(httpClient: mockClientB, baseUrl: 'https://worker.test'),
    );
    addTearDown(syncB.dispose);
    final okB = await syncB.syncNow();
    expect(okB, isTrue);

    final itemsB = await dbB.select(dbB.pantryItems).get();
    expect(itemsB.length, 1);
    expect(itemsB.first.priceCents, 1850);
  });

  test('syncNow isolates failures per family and handles non-JSON 502 HTML responses', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    await db.into(db.pantries).insert(
          PantriesCompanion.insert(
            id: 'fam-fail',
            name: 'Família Falha',
            sessionToken: const Value('tok-fail'),
          ),
        );
    await db.into(db.pantries).insert(
          PantriesCompanion.insert(
            id: 'fam-ok',
            name: 'Família OK',
            sessionToken: const Value('tok-ok'),
          ),
        );

    await db.into(db.syncOutbox).insert(
          SyncOutboxCompanion.insert(
            pantryId: 'fam-fail',
            entityType: 'product',
            entitySyncId: 'p-fail',
            op: 'upsert',
            payloadJson: '{"name":"X"}',
            clientTs: 1000,
          ),
        );
    await db.into(db.syncOutbox).insert(
          SyncOutboxCompanion.insert(
            pantryId: 'fam-ok',
            entityType: 'product',
            entitySyncId: 'p-ok',
            op: 'upsert',
            payloadJson: '{"name":"Y"}',
            clientTs: 1000,
          ),
        );

    final mockClient = MockClient((request) async {
      if (request.url.path.contains('fam-fail')) {
        return http.Response('<html>502 Bad Gateway</html>', 502);
      }
      return http.Response(
        jsonEncode({
          'newCursor': 5000,
          'products': [],
          'items': [],
          'events': [],
          'appliedIds': ['2'],
        }),
        200,
      );
    });

    final syncService = FamilySyncService(
      db: db,
      apiClient: FamilyApiClient(httpClient: mockClient, baseUrl: 'https://worker.test'),
    );
    addTearDown(syncService.dispose);

    final anyOk = await syncService.syncNow();
    expect(anyOk, isTrue);

    final remaining = await db.select(db.syncOutbox).get();
    expect(remaining.length, 1);
    expect(remaining.first.pantryId, 'fam-fail');
    expect(remaining.first.retryCount, 1);
  });

  test('syncNow stops polling a family after 403 until force is true', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    await db.into(db.pantries).insert(
          PantriesCompanion.insert(
            id: 'fam-revoked',
            name: 'Família Revogada',
            sessionToken: const Value('tok-rev'),
          ),
        );

    int calls = 0;
    final mockClient = MockClient((request) async {
      calls++;
      return http.Response(jsonEncode({'error': 'forbidden'}), 403);
    });

    final syncService = FamilySyncService(
      db: db,
      apiClient: FamilyApiClient(httpClient: mockClient, baseUrl: 'https://worker.test'),
    );
    addTearDown(syncService.dispose);

    await syncService.syncNow();
    expect(calls, 1);
    expect(syncService.isFamilyRevoked('fam-revoked'), isTrue);

    await syncService.syncNow();
    expect(calls, 1);

    await syncService.syncNow(force: true);
    expect(calls, 2);
  });
}
