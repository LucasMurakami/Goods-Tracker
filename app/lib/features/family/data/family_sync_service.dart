import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/database.dart';
import '../../../core/services/native_image_compressor.dart';
import '../../pantry/presentation/pantry_providers.dart';
import 'family_api_client.dart';

enum FamilySyncStatus { idle, syncing, error }

class FamilySyncState {
  final FamilySyncStatus status;
  final DateTime? lastSyncedAt;
  final String? lastError;

  const FamilySyncState({
    this.status = FamilySyncStatus.idle,
    this.lastSyncedAt,
    this.lastError,
  });

  FamilySyncState copyWith({
    FamilySyncStatus? status,
    DateTime? lastSyncedAt,
    String? lastError,
    bool clearError = false,
  }) {
    return FamilySyncState(
      status: status ?? this.status,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      lastError: clearError ? null : (lastError ?? this.lastError),
    );
  }
}

final familyApiClientProvider = Provider<FamilyApiClient>((ref) {
  final client = FamilyApiClient();
  ref.onDispose(client.close);
  return client;
});

final familySyncServiceProvider = Provider<FamilySyncService>((ref) {
  final db = ref.watch(databaseProvider);
  final apiClient = ref.watch(familyApiClientProvider);
  final service = FamilySyncService(db: db, apiClient: apiClient);
  ref.onDispose(service.dispose);
  return service;
});

class FamilySyncService extends ChangeNotifier {
  static const List<Duration> backoffSchedule = [
    Duration(seconds: 5),
    Duration(seconds: 15),
    Duration(seconds: 60),
    Duration(minutes: 5),
  ];

  final AppDatabase _db;
  final FamilyApiClient _apiClient;
  final DateTime Function() _now;

  FamilySyncState _state = const FamilySyncState();
  FamilySyncState get state => _state;

  Timer? _debounceTimer;
  Timer? _retryTimer;
  bool _isSyncing = false;
  int _consecutiveFailures = 0;
  final Set<String> _revokedFamilyIds = <String>{};

  bool isFamilyRevoked(String familyId) => _revokedFamilyIds.contains(familyId);

  // ignore: prefer_initializing_formals
  FamilySyncService({
    required AppDatabase db,
    required FamilyApiClient apiClient,
    DateTime Function()? now,
  })  : _db = db,
        _apiClient = apiClient,
        _now = now ?? DateTime.now;

  void scheduleDebouncedSync() {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(seconds: 2), () {
      syncNow();
    });
  }

  static const int maxMutationsPerRequest = 50;

  Future<bool> syncNow({bool force = false, String? onlyFamilyId}) async {
    if (_isSyncing) return false;
    _isSyncing = true;
    _state = _state.copyWith(status: FamilySyncStatus.syncing, clearError: true);
    notifyListeners();

    try {
      final families = await (_db.select(_db.pantries)
            ..where((p) => p.id.equals('personal').not()))
          .get();

      if (force && onlyFamilyId != null) {
        _revokedFamilyIds.remove(onlyFamilyId);
      } else if (force) {
        _revokedFamilyIds.clear();
      }

      final activeFamilies = families
          .where((f) =>
              f.sessionToken != null &&
              f.sessionToken!.isNotEmpty &&
              !_revokedFamilyIds.contains(f.id) &&
              (onlyFamilyId == null || f.id == onlyFamilyId))
          .toList();

      if (activeFamilies.isEmpty) {
        _state = _state.copyWith(status: FamilySyncStatus.idle);
        notifyListeners();
        return false;
      }

      final nowMs = _now().millisecondsSinceEpoch;
      bool anySynced = false;
      Object? lastFailure;

      for (final family in activeFamilies) {
        try {
          var cursor = family.lastSyncCursor ?? 0;
          while (true) {
            final outboxQuery = _db.select(_db.syncOutbox)
              ..where((o) => o.pantryId.equals(family.id))
              ..orderBy([(o) => OrderingTerm.asc(o.id)]);
            final allPending = await outboxQuery.get();
            final eligible = force
                ? allPending
                : allPending
                    .where((o) =>
                        o.nextAttemptAt == null || o.nextAttemptAt! <= nowMs)
                    .toList();

            final chunk = eligible.take(maxMutationsPerRequest).toList();
            final mutations = chunk.map((o) {
              Map<String, dynamic> payload = const {};
              if (o.payloadJson.isNotEmpty) {
                final decoded = jsonDecode(o.payloadJson);
                if (decoded is Map<String, dynamic>) {
                  payload = decoded;
                }
              }
              return {
                'mutationId': o.id.toString(),
                'entityType': o.entityType,
                'entitySyncId': o.entitySyncId,
                'op': o.op,
                'clientTs': o.clientTs,
                'payload': payload,
              };
            }).toList();

            final response = await _apiClient.sync(
              familyId: family.id,
              sessionToken: family.sessionToken!,
              cursor: cursor,
              mutations: mutations,
            );

            final removedCount = await _applySyncResponse(
              familyId: family.id,
              pending: chunk,
              response: response,
            );
            cursor = response.newCursor;
            anySynced = true;

            if (eligible.length <= maxMutationsPerRequest ||
                (chunk.isNotEmpty && removedCount == 0)) {
              break;
            }
          }

          await _syncPendingPhotos(
            familyId: family.id,
            sessionToken: family.sessionToken!,
          );
        } on FamilyApiException catch (e) {
          lastFailure = e;
          if (e.statusCode == 401 || e.statusCode == 403) {
            _revokedFamilyIds.add(family.id);
          }
          await _handleSyncFailure(family.id, e, retryable: e.isRetryable);
        } on SocketException catch (e) {
          lastFailure = e;
          await _handleSyncFailure(family.id, e, retryable: true);
        } on TimeoutException catch (e) {
          lastFailure = e;
          await _handleSyncFailure(family.id, e, retryable: true);
        } catch (e) {
          lastFailure = e;
          await _handleSyncFailure(family.id, e, retryable: true);
        }
      }

      if (lastFailure == null) {
        _consecutiveFailures = 0;
        _retryTimer?.cancel();
        _state = _state.copyWith(
          status: FamilySyncStatus.idle,
          lastSyncedAt: _now(),
          clearError: true,
        );
        notifyListeners();
      }
      return anySynced;
    } finally {
      _isSyncing = false;
    }
  }

  Future<void> _syncPendingPhotos({
    required String familyId,
    required String sessionToken,
  }) async {
    final products = await (_db.select(_db.products)
          ..where(
            (p) =>
                p.pantryId.equals(familyId) &
                p.deletedAt.isNull() &
                p.photoPath.isNotNull(),
          ))
        .get();

    for (final prod in products) {
      final path = prod.photoPath?.trim();
      if (path == null || path.isEmpty) continue;
      if (prod.imageUrl != null && prod.imageUrl!.contains('/v1/photos/')) {
        continue;
      }
      final file = File(path);
      if (!await file.exists()) continue;
      final bytes = await NativeImageCompressor.compressFile(path);
      if (bytes == null || bytes.isEmpty || bytes.length > 300 * 1024) {
        debugPrint(
          'FamilySyncService: skipping photo for ${prod.syncId} (${bytes?.length ?? 0} bytes)',
        );
        continue;
      }

      try {
        final remoteUrl = await _apiClient.uploadProductPhoto(
          familyId: familyId,
          sessionToken: sessionToken,
          productSyncId: prod.syncId,
          bytes: bytes,
          contentType: 'image/jpeg',
        );
        await (_db.update(_db.products)..where((t) => t.id.equals(prod.id)))
            .write(
          ProductsCompanion(
            imageUrl: Value(remoteUrl),
            updatedAt: Value(_now()),
          ),
        );
      } catch (e) {
        debugPrint('FamilySyncService: photo upload failed for ${prod.syncId}: $e');
      }
    }
  }

  Future<void> _handleSyncFailure(
    String familyId,
    Object error, {
    required bool retryable,
  }) async {
    _state = _state.copyWith(
      status: FamilySyncStatus.error,
      lastError: error.toString(),
    );
    notifyListeners();

    if (!retryable) return;

    final index = _consecutiveFailures.clamp(0, backoffSchedule.length - 1);
    final delay = backoffSchedule[index];
    _consecutiveFailures++;

    final nextAttemptMs = _now().add(delay).millisecondsSinceEpoch;
    await (_db.update(_db.syncOutbox)
          ..where((o) => o.pantryId.equals(familyId)))
        .write(
      SyncOutboxCompanion(
        retryCount: Value(_consecutiveFailures),
        nextAttemptAt: Value(nextAttemptMs),
      ),
    );

    _retryTimer?.cancel();
    _retryTimer = Timer(delay, () {
      syncNow();
    });
  }

  Future<int> _applySyncResponse({
    required String familyId,
    required List<SyncOutboxData> pending,
    required SyncResponse response,
  }) async {
    return _db.transaction(() async {
      // 1. Remove applied outbox mutations
      var removedCount = 0;
      if (pending.isNotEmpty) {
        final appliedSet = response.appliedIds.toSet();
        final idsToDelete = pending
            .where(
              (o) =>
                  appliedSet.isEmpty ||
                  appliedSet.contains(o.entitySyncId) ||
                  appliedSet.contains(o.id.toString()),
            )
            .map((o) => o.id)
            .toList();
        if (idsToDelete.isNotEmpty) {
          removedCount = await (_db.delete(_db.syncOutbox)
                ..where((o) => o.id.isIn(idsToDelete)))
              .go();
        }
      }

      // 2. Apply incoming products
      for (final p in response.products) {
        await _upsertProduct(familyId, p);
      }

      // 3. Apply incoming pantry items
      for (final item in response.items) {
        await _upsertPantryItem(familyId, item);
      }

      // 4. Apply incoming consumption events
      for (final event in response.events) {
        await _upsertConsumptionEvent(familyId, event);
      }

      // 5. Update lastSyncCursor
      await (_db.update(_db.pantries)..where((p) => p.id.equals(familyId)))
          .write(PantriesCompanion(lastSyncCursor: Value(response.newCursor)));
      return removedCount;
    });
  }

  String? _extractFieldTsJson(Map<String, dynamic> raw) {
    final fieldTsMap = raw['fieldTs'];
    if (fieldTsMap is Map) {
      return jsonEncode(fieldTsMap);
    }
    return (raw['fieldTsJson'] ?? raw['field_ts_json']) as String?;
  }

  Future<void> _upsertProduct(String familyId, Map<String, dynamic> p) async {
    final syncId = (p['syncId'] ?? p['sync_id']) as String;
    final name = (p['name'] as String?) ?? '';
    final barcode = p['barcode'] as String?;
    final brand = p['brand'] as String?;
    final quantityLabel = (p['quantityLabel'] ?? p['quantity_label']) as String?;
    final imageUrl = (p['imageUrl'] ?? p['image_url']) as String?;
    final categoryKey = (p['categoryKey'] ?? p['category_key']) as String?;
    final source = (p['source'] as String?) ?? 'family_sync';
    final fieldTsJson = _extractFieldTsJson(p);
    final updatedAtMs =
        ((p['serverUpdatedAt'] ?? p['server_updated_at'] ?? p['updatedAt']) as num?)
                ?.toInt() ??
            _now().millisecondsSinceEpoch;
    final deletedAtMs =
        ((p['deletedAt'] ?? p['deleted_at']) as num?)?.toInt();

    var existing = await (_db.select(_db.products)
          ..where((row) => row.syncId.equals(syncId)))
        .getSingleOrNull();

    if (existing == null && barcode != null && barcode.isNotEmpty) {
      existing = await (_db.select(_db.products)
            ..where(
              (row) => row.pantryId.equals(familyId) & row.barcode.equals(barcode),
            ))
          .getSingleOrNull();
    }

    final companion = ProductsCompanion(
      pantryId: Value(familyId),
      syncId: Value(syncId),
      barcode: Value(barcode),
      name: Value(name),
      brand: Value(brand),
      quantityLabel: Value(quantityLabel),
      imageUrl: Value(imageUrl),
      categoryKey: Value(categoryKey),
      source: Value(source),
      fieldTsJson: Value(fieldTsJson),
      updatedAt: Value(DateTime.fromMillisecondsSinceEpoch(updatedAtMs)),
      deletedAt: Value(
        deletedAtMs != null
            ? DateTime.fromMillisecondsSinceEpoch(deletedAtMs)
            : null,
      ),
    );

    if (existing != null) {
      final existingId = existing.id;
      await (_db.update(_db.products)..where((row) => row.id.equals(existingId)))
          .write(companion);
    } else {
      await _db.into(_db.products).insert(companion);
    }
  }

  Future<void> _upsertPantryItem(
    String familyId,
    Map<String, dynamic> item,
  ) async {
    final syncId = (item['syncId'] ?? item['sync_id']) as String;
    final productSyncId =
        (item['productSyncId'] ?? item['product_sync_id']) as String?;
    if (productSyncId == null) return;

    final product = await (_db.select(_db.products)
          ..where((row) => row.syncId.equals(productSyncId)))
        .getSingleOrNull();
    if (product == null) return;

    final existing = await (_db.select(_db.pantryItems)
          ..where((row) => row.syncId.equals(syncId)))
        .getSingleOrNull();

    final expMs =
        ((item['expirationDate'] ?? item['expiration_date']) as num?)?.toInt();
    final addedMs =
        ((item['addedAt'] ?? item['added_at']) as num?)?.toInt() ??
            _now().millisecondsSinceEpoch;
    final closedMs =
        ((item['closedAt'] ?? item['closed_at']) as num?)?.toInt();
    final openedMs =
        ((item['openedAt'] ?? item['opened_at']) as num?)?.toInt();
    final updatedAtMs = ((item['serverUpdatedAt'] ??
                item['server_updated_at'] ??
                item['updatedAt']) as num?)
            ?.toInt() ??
        _now().millisecondsSinceEpoch;
    final deletedAtMs =
        ((item['deletedAt'] ?? item['deleted_at']) as num?)?.toInt();

    final companion = PantryItemsCompanion(
      pantryId: Value(familyId),
      syncId: Value(syncId),
      productId: Value(product.id),
      quantity: Value((item['quantity'] as num?)?.toInt() ?? 1),
      priceCents: Value((item['priceCents'] ?? item['price_cents']) as int?),
      expirationDate: Value(
        expMs != null ? DateTime.fromMillisecondsSinceEpoch(expMs) : null,
      ),
      location: Value((item['location'] as String?) ?? 'pantry'),
      status: Value((item['status'] as String?) ?? 'active'),
      addedAt: Value(DateTime.fromMillisecondsSinceEpoch(addedMs)),
      closedAt: Value(
        closedMs != null ? DateTime.fromMillisecondsSinceEpoch(closedMs) : null,
      ),
      fullnessPercent: Value(
        ((item['fullnessPercent'] ?? item['fullness_percent']) as num?)
                ?.toInt() ??
            100,
      ),
      openedAt: Value(
        openedMs != null ? DateTime.fromMillisecondsSinceEpoch(openedMs) : null,
      ),
      updatedByName:
          Value((item['updatedByName'] ?? item['updated_by_name']) as String?),
      fieldTsJson: Value(_extractFieldTsJson(item)),
      updatedAt: Value(DateTime.fromMillisecondsSinceEpoch(updatedAtMs)),
      deletedAt: Value(
        deletedAtMs != null
            ? DateTime.fromMillisecondsSinceEpoch(deletedAtMs)
            : null,
      ),
    );

    if (existing != null) {
      await (_db.update(_db.pantryItems)
            ..where((row) => row.id.equals(existing.id)))
          .write(companion);
    } else {
      await _db.into(_db.pantryItems).insert(companion);
    }
  }

  Future<void> _upsertConsumptionEvent(
    String familyId,
    Map<String, dynamic> event,
  ) async {
    final syncId = (event['syncId'] ?? event['sync_id']) as String;
    final pantryItemSyncId =
        (event['pantryItemSyncId'] ?? event['pantry_item_sync_id']) as String?;
    if (pantryItemSyncId == null) return;

    final pantryItem = await (_db.select(_db.pantryItems)
          ..where((row) => row.syncId.equals(pantryItemSyncId)))
        .getSingleOrNull();
    if (pantryItem == null) return;

    final existing = await (_db.select(_db.consumptionEvents)
          ..where((row) => row.syncId.equals(syncId)))
        .getSingleOrNull();

    final recordedMs =
        ((event['recordedAt'] ?? event['recorded_at']) as num?)?.toInt() ??
            _now().millisecondsSinceEpoch;
    final deletedAtMs =
        ((event['deletedAt'] ?? event['deleted_at']) as num?)?.toInt();

    final companion = ConsumptionEventsCompanion(
      pantryId: Value(familyId),
      syncId: Value(syncId),
      pantryItemId: Value(pantryItem.id),
      type: Value((event['type'] as String?) ?? 'consumed'),
      amount: Value((event['amount'] as num?)?.toInt() ?? 1),
      recordedAt: Value(DateTime.fromMillisecondsSinceEpoch(recordedMs)),
      deletedAt: Value(
        deletedAtMs != null
            ? DateTime.fromMillisecondsSinceEpoch(deletedAtMs)
            : null,
      ),
    );

    if (existing != null) {
      await (_db.update(_db.consumptionEvents)
            ..where((row) => row.id.equals(existing.id)))
          .write(companion);
    } else {
      await _db.into(_db.consumptionEvents).insert(companion);
    }
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _retryTimer?.cancel();
    super.dispose();
  }
}
