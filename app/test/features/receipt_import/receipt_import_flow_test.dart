import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:dispensa_livre/core/db/database.dart';
import 'package:dispensa_livre/features/pantry/data/pantry_repository.dart';
import 'package:dispensa_livre/features/pantry/presentation/pantry_providers.dart';
import 'package:dispensa_livre/features/receipt_import/data/receipt_fetcher.dart';
import 'package:dispensa_livre/features/receipt_import/domain/nfce_qr_code.dart';
import 'package:dispensa_livre/features/receipt_import/presentation/receipt_import_controller.dart';
import 'package:dispensa_livre/features/scanner/lookup/product_lookup_source.dart';

import 'receipt_parsing_test.dart' show nationalPage, spKey;

void main() {
  late AppDatabase db;
  late ProviderContainer container;
  late List<Uri> requested;

  ProviderContainer build(http.Client client) {
    return ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        receiptFetcherProvider.overrideWithValue(ReceiptFetcher(client: client)),
        productLookupServiceProvider.overrideWithValue(ProductLookupService(sources: [UserCatalogSource(db)])),
      ],
    );
  }

  final qr = NfceQrCode.tryParse('https://www.nfce.fazenda.sp.gov.br/qrcode?p=$spKey|2|1|1|ABC')!;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    requested = [];
    container = build(
      MockClient((req) async {
        requested.add(req.url);
        return http.Response.bytes(utf8.encode(nationalPage), 200);
      }),
    );
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  test('loads a receipt, lets the user untick a line and saves the rest at once', () async {
    final controller = container.read(receiptImportControllerProvider.notifier);
    await controller.load(qr);

    var state = container.read(receiptImportControllerProvider);
    expect(requested.single.host, 'www.nfce.fazenda.sp.gov.br');
    expect(state.phase, ReceiptImportPhase.ready);
    expect(state.items, hasLength(3), reason: 'the milk printed twice is one line');
    expect(state.includedCount, 3);

    final bananaIndex = state.items.indexWhere((i) => i.name.startsWith('Banana'));
    controller.toggle(bananaIndex);
    state = container.read(receiptImportControllerProvider);
    expect(state.includedCount, 2);
    expect(state.includedTotalCents, 1647 + 102790);

    final ids = await controller.save();
    expect(ids, hasLength(2));

    final pantry = await PantryRepository(db).watchActiveItems().first;
    expect(
      pantry.map((p) => p.product.name),
      containsAll(['Leite UHT integral italac 1 L', 'Arroz branco tipo 1 5 kg']),
    );
    final milk = pantry.firstWhere((p) => p.product.barcode == '7898080640000');
    expect(milk.item.quantity, 3);
    expect(milk.item.priceCents, 549);
    expect(milk.item.location, 'fridge');
    expect(milk.product.source, 'receipt');
  });

  test('the next receipt reuses the product, from the catalog by barcode', () async {
    final controller = container.read(receiptImportControllerProvider.notifier);
    await controller.load(qr);
    controller.update(0, container.read(receiptImportControllerProvider).items[0].copyWith(name: 'Leite Italac'));
    await controller.save();

    await controller.load(qr);
    // Let the catalog lookup (runs after the list shows) finish.
    await Future<void>.delayed(const Duration(milliseconds: 50));
    final again = container.read(receiptImportControllerProvider).items.first;
    expect(again.name, 'Leite Italac', reason: 'name learned from the first receipt');
    expect(again.matchedCatalog, isTrue);

    await controller.save();
    final products = await db.select(db.products).get();
    expect(products.where((p) => p.barcode == '7898080640000'), hasLength(1));
    expect(
      products.where((p) => p.name.startsWith('Banana')),
      hasLength(1),
      reason: 'products without a barcode are matched by name',
    );
  });

  test('a product bought again keeps the category the user gave it', () async {
    final controller = container.read(receiptImportControllerProvider.notifier);
    await controller.load(qr);
    var items = container.read(receiptImportControllerProvider).items;
    final banana = items.indexWhere((i) => i.name.startsWith('Banana'));
    expect(items[banana].categoryKey, 'produce', reason: 'guessed from the receipt name');
    controller.update(banana, items[banana].copyWith(categoryKey: 'snacks'));
    await controller.save();

    await controller.load(qr);
    items = container.read(receiptImportControllerProvider).items;
    expect(items.firstWhere((i) => i.name.startsWith('Banana')).categoryKey, 'snacks');
  });

  test('the catalog name places a product the receipt shorthand could not', () async {
    final withCatalog = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        receiptFetcherProvider.overrideWithValue(
          ReceiptFetcher(client: MockClient((_) async => http.Response.bytes(utf8.encode(nationalPage), 200))),
        ),
        productLookupServiceProvider.overrideWithValue(ProductLookupService(sources: [_NamedOnly()])),
      ],
    );
    addTearDown(withCatalog.dispose);

    await withCatalog.read(receiptImportControllerProvider.notifier).load(qr);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    final item = withCatalog.read(receiptImportControllerProvider).items.firstWhere((i) => i.barcode != null);
    expect(item.name, 'Biscoito recheado de chocolate');
    expect(item.categoryKey, 'snacks', reason: 'no catalog category, so the proper name is used');
    expect(item.location, 'pantry');
  });

  test('a network failure and an unreadable page give different errors', () async {
    final offline = build(MockClient((_) async => throw const SocketLikeException()));
    await offline.read(receiptImportControllerProvider.notifier).load(qr);
    expect(offline.read(receiptImportControllerProvider).error, ReceiptFetchError.network);
    offline.dispose();

    final captcha = build(MockClient((_) async => http.Response('<html>captcha</html>', 200)));
    await captcha.read(receiptImportControllerProvider.notifier).load(qr);
    expect(captcha.read(receiptImportControllerProvider).error, ReceiptFetchError.unreadable);
    captcha.dispose();
  });

  test('retries once on transient first-scan network failure and succeeds', () async {
    var calls = 0;
    final retryContainer = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        receiptFetcherProvider.overrideWithValue(
          ReceiptFetcher(
            retryDelay: Duration.zero,
            client: MockClient((req) async {
              calls++;
              if (calls == 1) throw const SocketLikeException();
              return http.Response.bytes(utf8.encode(nationalPage), 200);
            }),
          ),
        ),
        productLookupServiceProvider.overrideWithValue(ProductLookupService(sources: [UserCatalogSource(db)])),
      ],
    );
    addTearDown(retryContainer.dispose);

    await retryContainer.read(receiptImportControllerProvider.notifier).load(qr);
    expect(calls, 2);
    expect(retryContainer.read(receiptImportControllerProvider).phase, ReceiptImportPhase.ready);
  });

  test('upgrades http:// gov.br QR URL to https:// and preserves cookies across redirects', () async {
    final httpQr = NfceQrCode.tryParse('http://www.nfce.fazenda.sp.gov.br/qrcode?p=$spKey|2|1|1|ABC')!;
    final seen = <http.Request>[];
    final redirectContainer = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        receiptFetcherProvider.overrideWithValue(
          ReceiptFetcher(
            retryDelay: Duration.zero,
            client: MockClient((req) async {
              seen.add(req);
              if (req.url.path == '/qrcode') {
                return http.Response(
                  '',
                  302,
                  headers: {
                    'location': '/consulta',
                    'set-cookie': 'JSESSIONID=abc123; Path=/; HttpOnly',
                  },
                );
              }
              return http.Response.bytes(utf8.encode(nationalPage), 200);
            }),
          ),
        ),
        productLookupServiceProvider.overrideWithValue(ProductLookupService(sources: [UserCatalogSource(db)])),
      ],
    );
    addTearDown(redirectContainer.dispose);

    await redirectContainer.read(receiptImportControllerProvider.notifier).load(httpQr);
    expect(redirectContainer.read(receiptImportControllerProvider).phase, ReceiptImportPhase.ready);
    expect(seen.length, 2);
    expect(seen[0].url.scheme, 'https');
    expect(seen[1].url.path, '/consulta');
    expect(seen[1].headers['Cookie'], contains('JSESSIONID=abc123'));
  });
}

/// A catalog that knows the product's name but not its category.
class _NamedOnly implements ProductLookupSource {
  @override
  Future<ProductLookupResult?> lookup(String barcode) async =>
      ProductLookupResult(barcode: barcode, name: 'Biscoito recheado de chocolate', source: 'test');
}

class SocketLikeException implements Exception {
  const SocketLikeException();
}
