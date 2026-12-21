import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dispensa_livre/features/categories/domain/app_categories.dart';
import 'package:dispensa_livre/features/family/data/family_sync_service.dart';
import 'package:dispensa_livre/features/pantry/data/pantry_repository.dart';
import 'package:dispensa_livre/features/pantry/presentation/pantry_providers.dart';
import 'package:dispensa_livre/features/receipt_import/data/nfe_document_parser.dart';
import 'package:dispensa_livre/features/receipt_import/data/receipt_fetcher.dart';
import 'package:dispensa_livre/features/receipt_import/domain/nfce_qr_code.dart';
import 'package:dispensa_livre/features/receipt_import/domain/receipt.dart';
import 'package:dispensa_livre/features/receipt_import/domain/receipt_item_draft.dart';
import 'package:dispensa_livre/features/scanner/lookup/product_lookup_source.dart';

enum ReceiptImportPhase { idle, loading, ready, error }

class ReceiptImportState {
  final ReceiptImportPhase phase;
  final ReceiptFetchError? error;
  final Receipt? receipt;
  final List<ReceiptItemDraft> items;

  const ReceiptImportState({this.phase = ReceiptImportPhase.idle, this.error, this.receipt, this.items = const []});

  List<ReceiptItemDraft> get included => items.where((i) => i.include).toList();

  int get includedCount => items.where((i) => i.include).length;

  int get includedTotalCents => items.where((i) => i.include).fold(0, (sum, i) => sum + (i.lineTotalCents ?? 0));
}

final receiptFetcherProvider = Provider<ReceiptFetcher>((ref) {
  final fetcher = ReceiptFetcher();
  ref.onDispose(fetcher.client.close);
  return fetcher;
});

class ReceiptImportController extends Notifier<ReceiptImportState> {
  /// Bumped on every new load, so a slow answer from an earlier receipt never
  /// overwrites the one on screen.
  int _generation = 0;

  @override
  ReceiptImportState build() => const ReceiptImportState();

  Future<void> load(NfceQrCode qr) async {
    final gen = ++_generation;
    state = const ReceiptImportState(phase: ReceiptImportPhase.loading);
    try {
      final receipt = await ref.read(receiptFetcherProvider).fetch(qr);
      if (gen != _generation) return;
      final lines = ReceiptItemDraft.mergeDuplicates(receipt.lines);
      state = ReceiptImportState(
        phase: ReceiptImportPhase.ready,
        receipt: receipt,
        items: lines.map(ReceiptItemDraft.fromLine).toList(),
      );
      await _applyKnownCategories(gen);
      if (gen != _generation) return;
      unawaited(_enrichFromCatalog(gen));
    } on ReceiptFetchException catch (e) {
      if (gen != _generation) return;
      state = ReceiptImportState(phase: ReceiptImportPhase.error, error: e.error);
    } catch (_) {
      if (gen != _generation) return;
      state = const ReceiptImportState(phase: ReceiptImportPhase.error, error: ReceiptFetchError.unreadable);
    }
  }

  Future<void> loadFromDocumentBytes({required Uint8List bytes, required String fileName}) async {
    final gen = ++_generation;
    state = const ReceiptImportState(phase: ReceiptImportPhase.loading);
    try {
      final receipt = NfeDocumentParser.parseFile(bytes: bytes, fileName: fileName);
      if (gen != _generation) return;
      if (receipt.lines.isEmpty) {
        debugPrint('NfeDocumentParser: 0 lines parsed for $fileName');
        state = const ReceiptImportState(phase: ReceiptImportPhase.error, error: ReceiptFetchError.unreadable);
        return;
      }
      final lines = ReceiptItemDraft.mergeDuplicates(receipt.lines);
      state = ReceiptImportState(
        phase: ReceiptImportPhase.ready,
        receipt: receipt,
        items: lines.map(ReceiptItemDraft.fromLine).toList(),
      );
      await _applyKnownCategories(gen);
      if (gen != _generation) return;
      unawaited(_enrichFromCatalog(gen));
    } catch (e, st) {
      debugPrint('NfeDocumentParser failed for $fileName: $e\n$st');
      if (gen != _generation) return;
      state = const ReceiptImportState(phase: ReceiptImportPhase.error, error: ReceiptFetchError.unreadable);
    }
  }

  /// Items whose category came from the user's own pantry history: the
  /// catalog never overrides those.
  final Set<int> _learned = {};

  /// A product already in the pantry under the same name keeps the category
  /// the user gave it then (they may have fixed our guess by hand).
  Future<void> _applyKnownCategories(int gen) async {
    _learned.clear();
    final repo = ref.read(pantryRepositoryProvider);
    final names = state.items.map((i) => i.name).toList();
    Map<String, String> known = const {};
    Map<String, ({String? photoPath, String? imageUrl})> knownPhotos = const {};
    try {
      known = await repo.knownCategoriesByName(names);
      knownPhotos = await repo.knownPhotosByName(names);
    } catch (_) {
      return;
    }
    if (!ref.mounted || (known.isEmpty && knownPhotos.isEmpty) || gen != _generation) return;
    final items = [...state.items];
    for (var i = 0; i < items.length; i++) {
      final lowerName = items[i].name.toLowerCase();
      final key = known[lowerName];
      final photo = knownPhotos[lowerName];
      var updated = items[i];
      if (key != null) {
        _learned.add(i);
        if (key != updated.categoryKey) {
          updated = updated.copyWith(categoryKey: key, location: AppCategories.defaultLocationFor(key));
        }
      }
      if (photo != null && updated.photoPath == null && updated.imageUrl == null) {
        updated = updated.copyWith(photoPath: photo.photoPath, imageUrl: photo.imageUrl);
      }
      items[i] = updated;
    }
    state = ReceiptImportState(phase: state.phase, receipt: state.receipt, items: items);
  }

  /// Receipt names are shorthand ("BISC RECH CHOC 140G"); when the line has a
  /// real barcode, the catalog / Open Food Facts usually knows the proper
  /// name, brand, photo and category. Runs after the list is on screen.
  Future<void> _enrichFromCatalog(int gen) async {
    final lookup = ref.read(productLookupServiceProvider);
    final pending = <int>[
      for (var i = 0; i < state.items.length; i++)
        if (state.items[i].barcode != null) i,
    ];
    const parallel = 4;
    for (var start = 0; start < pending.length; start += parallel) {
      if (!ref.mounted) return;
      final batch = pending.skip(start).take(parallel);
      await Future.wait(
        batch.map((index) async {
          if (!ref.mounted) return;
          final barcode = state.items[index].barcode!;
          ProductLookupResult? found;
          try {
            found = await lookup.lookup(barcode);
          } catch (_) {}
          if (found == null || !ref.mounted || gen != _generation || state.phase != ReceiptImportPhase.ready) return;
          final current = state.items[index];
          // Never overwrite what the user already changed by hand.
          if (current.name != ReceiptNames.tidy(current.line.description)) return;
          // Same order as scanning a barcode: the catalog's category, else a
          // guess from the catalog's proper name ("Biscoito Recheado…" is far
          // easier to place than "BISC RECH"), else what we already had.
          final String category;
          if (_learned.contains(index)) {
            category = current.categoryKey;
          } else if (found.categoryKey != null && found.categoryKey != 'other') {
            category = found.categoryKey!;
          } else {
            category = AppCategories.guessFromName(found.name) ?? current.categoryKey;
          }
          _replace(
            index,
            current.copyWith(
              name: found.name,
              brand: found.brand,
              imageUrl: found.imageUrl,
              photoPath: current.photoPath ?? found.photoPath,
              quantityLabel: current.line.isMeasured ? null : found.quantityLabel,
              categoryKey: category,
              location: category == current.categoryKey ? current.location : AppCategories.defaultLocationFor(category),
              matchedCatalog: true,
            ),
          );
        }),
      );
      if (gen != _generation) return;
    }
  }

  void _replace(int index, ReceiptItemDraft item) {
    final items = [...state.items];
    items[index] = item;
    state = ReceiptImportState(phase: state.phase, receipt: state.receipt, items: items);
  }

  void toggle(int index) => _replace(index, state.items[index].copyWith(include: !state.items[index].include));

  void setAllIncluded(bool include) {
    state = ReceiptImportState(
      phase: state.phase,
      receipt: state.receipt,
      items: [for (final i in state.items) i.copyWith(include: include)],
    );
  }

  void update(int index, ReceiptItemDraft item) => _replace(index, item);

  /// Saves the chosen products in one go; returns the new pantry item ids
  /// (used by "Desfazer").
  Future<List<int>> save() async {
    final chosen = state.included;
    if (chosen.isEmpty) return const [];
    final repo = ref.read(pantryRepositoryProvider);
    final pantryId = ref.read(activePantryProvider);
    final ids = await repo.addReceiptItems([
      for (final i in chosen)
        NewPantryEntry(
          name: i.name,
          barcode: i.barcode,
          brand: i.brand,
          quantityLabel: i.quantityLabel,
          imageUrl: i.imageUrl,
          photoPath: i.photoPath,
          categoryKey: i.categoryKey,
          quantity: i.quantity,
          priceCents: i.priceCents,
          expirationDate: i.expirationDate,
          location: i.location,
        ),
    ], pantryId: pantryId);
    if (pantryId != 'personal') {
      ref.read(familySyncServiceProvider).scheduleDebouncedSync();
    }
    return ids;
  }

  void reset() {
    _generation++;
    state = const ReceiptImportState();
  }
}

final receiptImportControllerProvider = NotifierProvider<ReceiptImportController, ReceiptImportState>(
  ReceiptImportController.new,
);
