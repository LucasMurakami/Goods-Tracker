import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dispensa_livre/app/app.dart';
import 'package:dispensa_livre/dev/demo_seed.dart';
import 'package:dispensa_livre/features/pantry/presentation/pantry_providers.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final container = ProviderContainer();
  if (DemoSeed.enabled) {
    // Debug-only sample data (see DemoSeed); a no-op in normal runs.
    DemoSeed.seedIfEmpty(container.read(pantryRepositoryProvider));
  }
  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const DispensaLivreApp(),
    ),
  );
}
