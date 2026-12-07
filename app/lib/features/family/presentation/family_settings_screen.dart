import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/db/database.dart';
import '../../../core/widgets/app_back_button.dart';
import '../../pantry/data/pantry_repository.dart';
import '../../pantry/presentation/pantry_providers.dart';
import '../data/family_api_client.dart';
import '../data/family_sync_service.dart';

class FamilySettingsScreen extends ConsumerStatefulWidget {
  final String? initialFamilyId;

  const FamilySettingsScreen({super.key, this.initialFamilyId});

  @override
  ConsumerState<FamilySettingsScreen> createState() =>
      _FamilySettingsScreenState();
}

class _FamilySettingsScreenState extends ConsumerState<FamilySettingsScreen> {
  bool _isRotating = false;
  bool _isLeaving = false;
  bool _isLoadingMembers = false;
  String? _removingMemberId;
  String? _membersError;
  String? _loadedMembersForFamilyId;
  FamilyMembersResponse? _membersResponse;
  String? _selectedFamilyId;
  String? _changesStreamFamilyId;
  Stream<List<PantryItemWithProduct>>? _recentChangesStream;
  Timer? _expiryTicker;

  @override
  void initState() {
    super.initState();
    _selectedFamilyId = widget.initialFamilyId;
    _expiryTicker = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _expiryTicker?.cancel();
    super.dispose();
  }

  String _formatInviteExpiry(DateTime expiresAt) {
    final now = DateTime.now();
    if (expiresAt.isBefore(now)) {
      return 'Código expirado — gere um novo código abaixo';
    }
    final diff = expiresAt.difference(now);
    final hours = diff.inHours;
    final mins = diff.inMinutes % 60;
    final hh = expiresAt.hour.toString().padLeft(2, '0');
    final mm = expiresAt.minute.toString().padLeft(2, '0');
    if (hours > 0) {
      return 'Válido por ${hours}h ${mins}min (até $hh:$mm)';
    }
    if (mins > 0) {
      return 'Válido por ${mins}min (até $hh:$mm)';
    }
    return 'Expira em menos de 1 min (até $hh:$mm)';
  }

  Future<void> _loadMembers(Pantry family, {bool force = false}) async {
    final token = family.sessionToken;
    if (token == null || token.isEmpty) return;
    if (!force && _loadedMembersForFamilyId == family.id && _membersResponse != null) {
      return;
    }
    setState(() {
      _isLoadingMembers = true;
      _membersError = null;
      _loadedMembersForFamilyId = family.id;
    });
    try {
      final res = await ref.read(familyApiClientProvider).listMembers(
            familyId: family.id,
            sessionToken: token,
          );
      if (!mounted) return;
      setState(() {
        _membersResponse = res;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _membersError = 'Não foi possível carregar os membros agora.';
      });
    } finally {
      if (mounted) {
        setState(() => _isLoadingMembers = false);
      }
    }
  }

  Future<void> _removeMember(Pantry family, FamilyMemberInfo member) async {
    final token = family.sessionToken;
    if (token == null || token.isEmpty) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Remover ${member.displayName}?'),
        content: const Text(
          'Esta pessoa perderá o acesso à Despensa em Família e precisará de um novo convite para entrar.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Remover'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _removingMemberId = member.memberId);
    try {
      await ref.read(familyApiClientProvider).removeMember(
            familyId: family.id,
            sessionToken: token,
            targetMemberId: member.memberId,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${member.displayName} foi removido(a).')),
      );
      await _loadMembers(family, force: true);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Não foi possível remover este membro agora.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _removingMemberId = null);
      }
    }
  }

  Future<void> _rotateInvite(Pantry family) async {
    final token = family.sessionToken;
    if (token == null || token.isEmpty) return;
    setState(() => _isRotating = true);
    try {
      final api = ref.read(familyApiClientProvider);
      final res = await api.rotateInvite(
        familyId: family.id,
        sessionToken: token,
      );
      final db = ref.read(databaseProvider);
      await (db.update(db.pantries)..where((p) => p.id.equals(family.id)))
          .write(
        PantriesCompanion(
          inviteCode: Value(res.inviteCode),
          inviteExpiresAt: Value(
            DateTime.fromMillisecondsSinceEpoch(res.inviteExpiresAt),
          ),
        ),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Novo código de convite gerado.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Não foi possível gerar um novo código agora.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _isRotating = false);
    }
  }

  Future<void> _leaveFamily(Pantry family) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sair da Despensa em Família?'),
        content: const Text(
          'Sua Despensa Pessoal continuará intacta no seu aparelho.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Sair'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _isLeaving = true);
    try {
      int remainingMembersCount = 1;
      final token = family.sessionToken;
      if (token != null && token.isNotEmpty) {
        try {
          final api = ref.read(familyApiClientProvider);
          final res = await api.leaveFamily(
            familyId: family.id,
            sessionToken: token,
          );
          remainingMembersCount = res.remainingMembersCount;
        } on FamilyApiException catch (e) {
          if (e.statusCode != 401 && e.statusCode != 403) rethrow;
          remainingMembersCount = 1;
        }
      }

      bool copyToPersonal = false;
      if (remainingMembersCount == 0 && mounted) {
        final saveCopy = await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => AlertDialog(
            title: const Text('Você é o último morador'),
            content: const Text(
              'Deseja salvar uma cópia dos itens da família na sua Despensa Pessoal antes de encerrar?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: const Text('Não salvar'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                child: const Text('Salvar na minha despensa'),
              ),
            ],
          ),
        );
        copyToPersonal = saveCopy ?? false;
      }

      final repo = ref.read(pantryRepositoryProvider);
      await repo.leaveFamilyLocal(
        familyId: family.id,
        copyToPersonal: copyToPersonal,
      );
      await ref.read(alertPantriesProvider.notifier).removePantry(family.id);
      if (ref.read(defaultPantryProvider) == family.id) {
        await ref.read(defaultPantryProvider.notifier).setDefaultPantry('personal');
      } else {
        ref.read(activePantryProvider.notifier).setPantry('personal');
      }

      if (!mounted) return;
      context.go('/pantry');
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Não foi possível sair da família. Tente novamente.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _isLeaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final familiesAsync = ref.watch(familyPantriesStreamProvider);
    final repo = ref.watch(pantryRepositoryProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(fallbackRoute: '/pantry'),
        title: const Text('Despensa em Família'),
      ),
      body: familiesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Erro: $e')),
        data: (families) {
          if (families.isEmpty) {
            return SafeArea(
              top: false,
              child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Você ainda não está em uma Despensa em Família.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 16),
                    ),
                    const SizedBox(height: 16),
                    ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: () => context.push('/family/setup'),
                          child: const Text(
                            'Criar Despensa em Família',
                            softWrap: true,
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          onPressed: () => context.push('/family/join'),
                          child: const Text(
                            'Entrar com código',
                            softWrap: true,
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            );
          }

          final activePantry = ref.read(activePantryProvider);
          final targetId = _selectedFamilyId ??
              (activePantry != 'personal' ? activePantry : null);
          final family = families.where((f) => f.id == targetId).firstOrNull ??
              families.first;
          final inviteCode = family.inviteCode;

          if (_loadedMembersForFamilyId != family.id && !_isLoadingMembers) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) _loadMembers(family);
            });
          }

          final membersRes = _membersResponse;
          final creatorText = membersRes?.creatorName != null
              ? 'Criada por ${membersRes!.creatorName} • Você: ${family.memberName ?? 'Morador'}'
              : 'Conectado como ${family.memberName ?? 'Morador'}';

          if (_changesStreamFamilyId != family.id) {
            _changesStreamFamilyId = family.id;
            _recentChangesStream = repo.watchRecentFamilyChanges(family.id);
          }

          return ListView(
            padding: EdgeInsets.fromLTRB(
              20,
              20,
              20,
              MediaQuery.paddingOf(context).bottom + 40,
            ),
            children: [
              ListenableBuilder(
                listenable: ref.read(familySyncServiceProvider),
                builder: (context, _) {
                  final syncService = ref.read(familySyncServiceProvider);
                  if (!syncService.isFamilyRevoked(family.id)) {
                    return const SizedBox.shrink();
                  }
                  return Card(
                    color: theme.colorScheme.errorContainer,
                    margin: const EdgeInsets.only(bottom: 16),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Seu acesso a esta família foi revogado por outro morador.',
                            style: TextStyle(
                              color: theme.colorScheme.onErrorContainer,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            children: [
                              TextButton(
                                onPressed: () => syncService.syncNow(
                                  force: true,
                                  onlyFamilyId: family.id,
                                ),
                                child: const Text('Tentar novamente'),
                              ),
                              TextButton(
                                onPressed: _isLeaving
                                    ? null
                                    : () => _leaveFamily(family),
                                child: const Text('Sair da família'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              if (families.length > 1) ...[
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final f in families) ...[
                        ChoiceChip(
                          label: Text(f.name),
                          selected: f.id == family.id,
                          onSelected: (_) {
                            setState(() {
                              _selectedFamilyId = f.id;
                              _membersResponse = null;
                              _loadedMembersForFamilyId = null;
                            });
                          },
                        ),
                        const SizedBox(width: 8),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],
              Text(
                family.name,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                creatorText,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 20),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      const Text(
                        'Convide moradores (até 5 pessoas)',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (inviteCode != null && inviteCode.isNotEmpty) ...[
                        QrImageView(
                          data: inviteCode,
                          version: QrVersions.auto,
                          size: 180,
                          backgroundColor: Colors.white,
                        ),
                        const SizedBox(height: 12),
                        InkWell(
                          onTap: () {
                            Clipboard.setData(ClipboardData(text: inviteCode));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Código copiado!')),
                            );
                          },
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  inviteCode,
                                  style: theme.textTheme.headlineSmall?.copyWith(
                                    letterSpacing: 3,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                const Icon(Icons.copy, size: 20),
                              ],
                            ),
                          ),
                        ),
                        if (family.inviteExpiresAt != null) ...[
                          const SizedBox(height: 10),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.schedule,
                                size: 16,
                                color: family.inviteExpiresAt!.isBefore(DateTime.now())
                                    ? theme.colorScheme.error
                                    : theme.colorScheme.onSurfaceVariant,
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  _formatInviteExpiry(family.inviteExpiresAt!),
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                    color: family.inviteExpiresAt!.isBefore(DateTime.now())
                                        ? theme.colorScheme.error
                                        : theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ] else
                        const Text('Nenhum código ativo no momento.'),
                      const SizedBox(height: 16),
                      ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 48),
                        child: SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed:
                                _isRotating ? null : () => _rotateInvite(family),
                            icon: const Icon(Icons.refresh),
                            label: Text(
                              _isRotating ? 'Gerando...' : 'Gerar novo código',
                              softWrap: true,
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: FilledButton.icon(
                  onPressed: () {
                    ref.read(activePantryProvider.notifier).setPantry(family.id);
                    context.go('/pantry');
                  },
                  icon: const Icon(Icons.kitchen_outlined),
                  label: const Text(
                    'Ir para a despensa',
                    softWrap: true,
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: OutlinedButton.icon(
                  onPressed: () {
                    ref.read(activePantryProvider.notifier).setPantry('personal');
                    ref.read(pantrySelectionModeProvider.notifier).setSelectionMode(true);
                    context.go('/pantry');
                  },
                  icon: const Icon(Icons.drive_file_move_outline),
                  label: const Text(
                    'Enviar itens da minha despensa',
                    softWrap: true,
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: OutlinedButton.icon(
                  onPressed: () => context.push('/family/setup'),
                  icon: const Icon(Icons.add),
                  label: const Text(
                    'Criar ou entrar em outra família',
                    softWrap: true,
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      membersRes != null
                          ? 'Membros da família (${membersRes.members.length}/5)'
                          : 'Membros da família',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Atualizar membros',
                    onPressed: _isLoadingMembers
                        ? null
                        : () => _loadMembers(family, force: true),
                    icon: const Icon(Icons.refresh),
                  ),
                ],
              ),
              if (_isLoadingMembers)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_membersError != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    _membersError!,
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                )
              else if (membersRes != null)
                Column(
                  children: membersRes.members.map((m) {
                    final isSelf = m.memberId == family.memberId;
                    final isRemoving = _removingMemberId == m.memberId;
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: CircleAvatar(
                          child: Text(
                            m.displayName.isNotEmpty
                                ? m.displayName[0].toUpperCase()
                                : '?',
                          ),
                        ),
                        title: Text(
                          isSelf ? '${m.displayName} (Você)' : m.displayName,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(m.isCreator ? 'Criador da família' : 'Morador'),
                        trailing: (isSelf || m.isCreator)
                            ? null
                            : TextButton(
                                onPressed: isRemoving
                                    ? null
                                    : () => _removeMember(family, m),
                                style: TextButton.styleFrom(
                                  foregroundColor: theme.colorScheme.error,
                                ),
                                child: Text(isRemoving ? '...' : 'Remover'),
                              ),
                      ),
                    );
                  }).toList(),
                ),
              const SizedBox(height: 24),
              Text(
                'Alterações recentes',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              StreamBuilder<List<PantryItemWithProduct>>(
                stream: _recentChangesStream,
                builder: (context, snapshot) {
                  final changes = snapshot.data ?? const [];
                  if (changes.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Text('Nenhuma alteração recente.'),
                    );
                  }
                  return Column(
                    children: changes.take(15).map((entry) {
                      final isDeleted = entry.item.deletedAt != null;
                      final isDiscarded = entry.item.status == 'discarded';
                      final isRestorable = isDeleted || isDiscarded;
                      final who = entry.item.updatedByName ?? 'Morador';
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          title: Text(
                            entry.product.name,
                            style: TextStyle(
                              decoration: isRestorable
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                          ),
                          subtitle: Text(
                            isDeleted
                                ? 'Removido por $who'
                                : isDiscarded
                                    ? 'Descartado por $who'
                                    : 'Atualizado por $who',
                          ),
                          trailing: isRestorable
                              ? SizedBox(
                                  height: 48,
                                  child: TextButton(
                                    onPressed: () async {
                                      await repo
                                          .restoreDeletedItem(entry.item.id);
                                      ref
                                          .read(familySyncServiceProvider)
                                          .scheduleDebouncedSync();
                                    },
                                    child: const Text('Desfazer'),
                                  ),
                                )
                              : null,
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
              const SizedBox(height: 24),
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: theme.colorScheme.error,
                  ),
                  onPressed: _isLeaving ? null : () => _leaveFamily(family),
                  icon: const Icon(Icons.exit_to_app),
                  label: Text(
                    _isLeaving ? 'Saindo...' : 'Sair da Despensa em Família',
                    softWrap: true,
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
