import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;

import '../../../core/db/database.dart';
import '../../../core/widgets/app_back_button.dart';
import '../../pantry/presentation/pantry_providers.dart';
import '../data/family_api_client.dart';
import '../data/family_sync_service.dart';

class FamilySetupScreen extends ConsumerStatefulWidget {
  const FamilySetupScreen({super.key});

  @override
  ConsumerState<FamilySetupScreen> createState() => _FamilySetupScreenState();
}

class _FamilySetupScreenState extends ConsumerState<FamilySetupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _familyNameController = TextEditingController();
  final _displayNameController = TextEditingController();
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _familyNameController.dispose();
    _displayNameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      final api = ref.read(familyApiClientProvider);
      final res = await api.createFamily(
        familyName: _familyNameController.text.trim(),
        displayName: _displayNameController.text.trim(),
      );

      final db = ref.read(databaseProvider);
      await db.into(db.pantries).insertOnConflictUpdate(
            PantriesCompanion(
              id: Value(res.familyId),
              name: Value(res.familyName),
              memberId: Value(res.memberId),
              memberName: Value(res.displayName),
              sessionToken: Value(res.sessionToken),
              inviteCode: Value(res.inviteCode),
              inviteExpiresAt: Value(
                DateTime.fromMillisecondsSinceEpoch(res.inviteExpiresAt),
              ),
              lastSyncCursor: const Value(0),
            ),
          );

      ref.read(activePantryProvider.notifier).setPantry(res.familyId);
      ref.read(familySyncServiceProvider).scheduleDebouncedSync();

      if (!mounted) return;
      context.go('/family/settings', extra: res.familyId);
    } on FamilyApiException catch (e) {
      setState(() {
        _errorMessage = e.message;
      });
    } on SocketException {
      setState(() {
        _errorMessage =
            'Sem conexão com a internet. Verifique seu Wi-Fi ou dados móveis.';
      });
    } on http.ClientException {
      setState(() {
        _errorMessage =
            'Não foi possível conectar ao servidor. Verifique sua internet.';
      });
    } on TimeoutException {
      setState(() {
        _errorMessage =
            'O servidor demorou para responder. Tente novamente em instantes.';
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Erro ao criar a família: $e';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(fallbackRoute: '/pantry'),
        title: const Text('Criar Despensa em Família'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Compartilhe a despensa com até 5 moradores da casa.',
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  'Sua Despensa Pessoal continua separada e segura no seu aparelho.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 24),
                TextFormField(
                  controller: _familyNameController,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Nome da família',
                    hintText: 'Ex.: Casa da Silva',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Digite um nome para a família';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _displayNameController,
                  textInputAction: TextInputAction.done,
                  decoration: const InputDecoration(
                    labelText: 'Seu nome',
                    hintText: 'Ex.: Maria',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Digite seu nome';
                    }
                    return null;
                  },
                ),
                if (_errorMessage != null) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.errorContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      _errorMessage!,
                      style: TextStyle(color: theme.colorScheme.onErrorContainer),
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 56),
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                    ),
                    onPressed: _isSubmitting ? null : _submit,
                    icon: _isSubmitting
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.group_add),
                    label: Text(
                      _isSubmitting ? 'Criando...' : 'Criar Despensa em Família',
                      softWrap: true,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 56),
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                    ),
                    onPressed: _isSubmitting ? null : () => context.push('/family/join'),
                    icon: const Icon(Icons.qr_code_scanner),
                    label: const Text(
                      'Já tenho um código',
                      softWrap: true,
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 16),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
