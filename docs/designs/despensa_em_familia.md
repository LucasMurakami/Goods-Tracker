# Despensa em Família — Dispensa Livre

*   **Author:** Lucas Murakami
*   **Status:** Draft
*   **Date:** 2026-12-04

--------------------------------------------------------------------------------

## Overview

Este documento define o design da funcionalidade **Despensa em Família** no aplicativo Android **Dispensa Livre** (`D:\Projects\GoodsTracker`, Flutter + Drift/SQLite). A mudança permite que até 5 moradores compartilhem o controle dos alimentos de casa em uma despensa sincronizada, separada da **Despensa Pessoal** local, mantendo custo externo zero (Cloudflare Workers + D1 no plano gratuito) durante a fase de protótipo distribuído via APK. Toda a experiência continua offline-first, acessível para usuários idosos e com garantia estrita de preservação de todos os dados já armazenados no banco local dos usuários atuais.

## The Problem

Hoje o Dispensa Livre opera integralmente no SQLite local de um único aparelho. Quando duas ou mais pessoas dividem a mesma casa, não há forma de ver o que outro morador comprou, consumiu ou descartou — gerando compras duplicadas, alimentos vencidos fora do radar e esforço duplicado de cadastro.

Para validar o compartilhamento em protótipo via APK sem gerar custos de servidor, a solução proposta introduz uma **Despensa em Família** sincronizada ao lado da **Despensa Pessoal** local, com entrada leve por código curto ou QR code, envio opcional (copiar ou mover) de itens pessoais ao criar a família, resolução automática de conflitos sem modais técnicos e migração local segura do banco atual antes da camada de sincronização em Cloudflare Workers + D1.

## Goals

*   **Preservação integral dos dados locais existentes (invariante crítico):** Usuários que atualizarem o APK sobre uma instalação existente não podem perder nenhum registro de `Categories`, `Products` (incluindo `photoPath`), `PantryItems` (incluindo `fullnessPercent`, `openedAt`, validades e status), `PriceRecords` ou `ConsumptionEvents`. Todos os registros atuais devem permanecer acessíveis na Despensa Pessoal após a migração.
*   **Separação clara entre Despensa Pessoal e Despensa em Família:** Usuários fora de uma família continuam vendo a interface atual sem seletor adicional; usuários em família veem indicação visual permanente do contexto ativo e do destino ao cadastrar itens.
*   **Entrada de baixo atrito para até 5 membros com permissões iguais:** Um morador cria a família e convida até outros 4 moradores via QR code ou código curto legível, sem exigir senha complexa (sessão anônima leve com nome, podendo vincular e-mail/Google depois).
*   **Transferência opcional ao criar a família:** O criador pode enviar itens selecionados ou toda a Despensa Pessoal para a Família escolhendo explicitamente entre mover (*"Tirar da minha e colocar na Família"*) ou criar cópia independente (*"Criar cópia separada na Família"*).
*   **Sincronização offline-first a custo externo zero:** Operar dentro da camada gratuita do Cloudflare Workers + D1 (sem cartão de crédito e sem pausa automática de 7 dias), sincronizando `Products`, `PantryItems` e `ConsumptionEvents` da despensa familiar dentro e fora de casa.
*   **Zero perda de progresso em conflitos, sem modais técnicos:** Resolver edições concorrentes automaticamente por mesclagem por campo, regra *edição vence exclusão* e exclusão lógica recuperável com botão simples **"Desfazer"**.
*   **Avisos unificados com clareza de origem:** `Avisos` e o lembrete diário devem cobrir tanto a Despensa Pessoal quanto a Despensa em Família, exibindo o selo da despensa em cada item.

## Non-Goals

*   **Upload e sincronização de fotos da câmera (`photoPath`) na Fase 1:** Fotos locais permanecem apenas no aparelho de origem; outros membros veem `imageUrl` (Open Food Facts) ou o ícone da categoria.
*   **Múltiplas despensas familiares por usuário:** Na Fase 1, cada usuário pode ter no máximo 1 Despensa Pessoal e participar de 1 Despensa em Família.
*   **Hierarquia de papéis ou expulsão de membros:** Todos os membros têm permissões iguais na Fase 1; cada usuário gerencia apenas sua própria saída.
*   **Sincronização em tempo real por WebSocket permanente:** A sincronização ocorre em eventos (abrir app, salvar, puxar para atualizar) com backoff exponencial em falhas.
*   **Sincronização de `PriceRecords`, categorias customizadas ou notificações push entre aparelhos (FCM).**

## Open Questions

*   **Vinculação opcional de e-mail/Google na Fase 1:** Para o primeiro APK de validação, a entrada apenas por sessão anônima + código/QR basta (deixando vínculo de e-mail/Google para uma iteração seguinte), ou o vínculo de conta precisa entrar já na Fase 1?
*   **Validade (TTL) do código/QR de convite:** Um convite deve expirar em 24 horas (com botão de gerar novo código) ou permanecer válido até ser rotacionado manualmente?

## Critical User Journeys (CUJs)

### CUJ 1: Atualização sem perda de dados para usuários atuais
*   **Given**: Um usuário já utiliza o Dispensa Livre (schema v2) com produtos cadastrados, fotos locais (`photoPath`), itens ativos/consumidos, histórico de preços e eventos de consumo.
*   **When**: O usuário instala a nova versão do APK e abre o aplicativo pela primeira vez.
*   **Then**: A migração v2 → v3 executa de forma atômica, preserva 100% dos registros e associa tudo à Despensa Pessoal (`pantryId = 'personal'`). Nenhum seletor de família aparece até que o usuário opte por criar ou entrar em uma família.

### CUJ 2: Criar Despensa em Família e transferir itens iniciais
*   **Given**: Um usuário com itens na Despensa Pessoal deseja compartilhar a despensa com a casa.
*   **When**: Ele toca em "Criar Despensa em Família", define um nome para a família, seleciona itens específicos (ou todos) da sua Despensa Pessoal e escolhe mover ou criar cópia separada.
*   **Then**: A Despensa em Família é criada localmente e registrada no backend (quando online, ou enfileirada no outbox), os itens escolhidos aparecem na Família (removidos da Pessoal apenas se "mover" foi escolhido), e o aplicativo exibe um QR code e um código curto de convite.

### CUJ 3: Morador entra na família por QR code ou código curto
*   **Given**: Um segundo morador (inclusive usuário idoso) possui o APK instalado e recebe o QR code ou código curto de 6–8 caracteres.
*   **When**: Ele lê o QR pela câmera do app (ou digita o código) e informa seu primeiro nome.
*   **Then**: O servidor valida atomicamente se a família tem menos de 5 membros e se o convite é válido, cria uma sessão anônima autenticada e baixa os produtos e itens ativos da Família para o Drift local. Se a família já estiver cheia ou o código expirado, exibe mensagem clara sem alterar a Despensa Pessoal do usuário.

### CUJ 4: Edição simultânea offline sem perda de dados e sem modal técnico
*   **Given**: Dois membros da família ficam temporariamente sem internet. O membro A altera a validade do leite e o membro B marca o mesmo item como "Acabou" (ou altera a quantidade).
*   **When**: Ambos os aparelhos voltam a ter conexão e sincronizam com o Cloudflare Worker + D1.
*   **Then**: As alterações convergem automaticamente sem exibir modal de conflito: edições em campos distintos são mescladas, edições vencem exclusões concorrentes (o item não some silenciosamente) e ações destrutivas ficam recuperáveis por 30 dias em um histórico curto com botão **"Desfazer"**.

### CUJ 5: Saída da família (incluindo saída do último membro)
*   **Given**: Um membro deseja sair da Despensa em Família.
*   **When**: Ele aciona "Sair da Despensa em Família" e confirma a ação.
*   **Then**: Os dados da Família são removidos da visão local daquele aparelho e sua Despensa Pessoal permanece intacta. Se ele for o último membro da família, o aplicativo oferece salvar uma cópia local dos itens familiares na sua Despensa Pessoal antes de encerrar a família, impedindo perda de progresso.

## Technical Plan (Architecture)

A arquitetura mantém o **Drift/SQLite como única fonte de verdade da interface** (offline-first). A UI nunca chama a rede diretamente: toda leitura e escrita ocorre no banco local, e mutações na Despensa em Família são gravadas em uma fila local (`SyncOutbox`) dentro da mesma transação SQLite. Um serviço de sincronização (`FamilySyncService`) envia lotes de mutações e busca deltas incrementais em um **Cloudflare Worker** conectado ao **Cloudflare D1** (SQLite na borda).

```text
+-------------------------------------------------------------------+
|                     Dispensa Livre (Flutter)                      |
|                                                                   |
|  UI (PantryScreen / AlertsScreen / Add / FamilySetup)             |
|     |                                                             |
|     v                                                             |
|  Riverpod Providers (activePantryProvider,                        |
|                      allActivePantryItemsStreamProvider)          |
|     |                                                             |
|     v                                                             |
|  PantryRepository  <------>  FamilySyncService (HTTP + Backoff)   |
|     |                              |                              |
|     v                              | HTTPS (POST /v1/families/*)  |
|  Drift / SQLite (v3)               |                              |
|   - Products, PantryItems,         |                              |
|     ConsumptionEvents,             |                              |
|     Pantries, SyncOutbox           |                              |
+------------------------------------+------------------------------+
                                     |
                                     v
                   +-----------------------------------+
                   |     Cloudflare Workers (API)      |
                   |  - Web Crypto HMAC-SHA256 Auth    |
                   |  - Atomic 5-member Join Check     |
                   |  - Field-level Merge + Tombstones |
                   +-----------------+-----------------+
                                     |
                                     v
                   +-----------------------------------+
                   |     Cloudflare D1 (SQLite)        |
                   |  - families, family_members       |
                   |  - sync_products (indexed)        |
                   |  - sync_pantry_items (indexed)    |
                   |  - sync_consumption_events (idx)  |
                   +-----------------------------------+
```

### 1. Modelo de Dados Local e Migração Segura (Drift v2 → v3)

Para preservar 100% dos dados dos usuários atuais e não quebrar as rotas existentes (`/pantry/item/:id`, `/item/:id` em `router.dart` usam `int.parse`), os `id` inteiros locais são mantidos como chave primária da UI. A identidade distribuída passa a ser carregada por `syncId` (UUID v4) e o isolamento de despensa por `pantryId`.

*   **Backup pré-migração:** Antes de executar `onUpgrade(from: 2, to: 3)`, copiar o arquivo `dispensa_livre.db` para `dispensa_livre_v2_backup.db` no diretório de dados do app. O backup só é removido após a abertura bem-sucedida na v3.
*   **Recriação atômica da tabela `Products`:** Hoje `Products.barcode` tem `.unique()` global (`database.dart:20`), o que impede o mesmo produto de existir na Despensa Pessoal e na Despensa em Família. Como o SQLite não remove restrições `UNIQUE` via `ALTER TABLE`, a migração executa em transação atômica (`PRAGMA foreign_keys = OFF` durante a troca + `PRAGMA foreign_key_check` ao final):
    1.  Cria `products_v3` com as novas colunas (`pantry_id TEXT NOT NULL DEFAULT 'personal'`, `sync_id TEXT NOT NULL`, `updated_at INTEGER NOT NULL`, `deleted_at INTEGER`, `field_ts_json TEXT`) e índice único parcial `UNIQUE(pantry_id, barcode) WHERE barcode IS NOT NULL`.
    2.  Copia 100% das linhas de `products` preservando o `id` original, `photoPath` e demais colunas, preenchendo `pantry_id = 'personal'` e gerando um UUID v4 para `sync_id`.
    3.  Remove a tabela antiga e renomeia `products_v3` para `products`.
*   **Alterações em `PantryItems` e `ConsumptionEvents`:**
    *   `PantryItems`: adiciona `pantry_id` (`DEFAULT 'personal'`), `sync_id` (UUID v4 preenchido para linhas existentes), `updated_at`, `deleted_at`, `updated_by_name` e `field_ts_json`.
    *   `ConsumptionEvents`: adiciona `pantry_id` (`DEFAULT 'personal'`), `sync_id` e `deleted_at`. O método `undoStatus` em `PantryRepository` passa a gravar `deletedAt` (tombstone) em vez de executar `DELETE` físico quando o evento pertence à despensa familiar.
*   **Novas tabelas locais:**
    *   `Pantries`: registra `'personal'` e (quando ativa) a despensa `'family'` com `id`, `name`, `member_id`, `member_name`, `session_token`, `invite_code`, `invite_expires_at` e `last_sync_cursor` (`INTEGER`, timestamp do servidor em ms).
    *   `SyncOutbox`: `id` (autoIncrement), `pantry_id`, `entity_type` (`product` | `pantry_item` | `consumption_event`), `entity_sync_id`, `op` (`upsert` | `delete`), `payload_json`, `client_ts`, `retry_count`, `next_attempt_at`. Toda escrita em itens da família grava na tabela principal e no `SyncOutbox` na mesma transação Drift.

### 2. Escopo de Despensas, Transferência Inicial e Avisos

*   **`activePantryProvider`:** Novo provider em `pantry_providers.dart` com padrão `'personal'`. Enquanto não existir registro de família em `Pantries`, o seletor de despensa fica oculto e o app se comporta exatamente como na versão atual.
*   **Consultas com escopo:** `PantryRepository.watchActiveItems` recebe `String? pantryId` e filtra `deletedAt IS NULL`.
    *   `PantryScreen` e `pantryLocationCountsProvider` filtram por `activePantryProvider`.
    *   `AlertsScreen`, `activeAlertsCountProvider` e `reminderSyncProvider` observam **todas** as despensas (`pantryId == null`), exibindo um selo visual ("Pessoal" ou nome da Família) em cada item vencendo.
    *   `addProductAndItem` e `addReceiptItems` recebem `pantryId` (padrão = `activePantryProvider`) e buscam produtos existentes apenas dentro daquela despensa (`(pantryId, barcode)` ou `(pantryId, name)`).
*   **Transferência Copiar vs. Mover (`transferItemsToFamily`):** Executa em transação Drift única sobre os IDs selecionados (reaproveitando o modo de seleção já existente na `PantryScreen`):
    *   Faz upsert do `Product` na despensa familiar (reaproveitando se já existir por `(familyId, barcode)`, gerando novo `syncId` e mantendo `photoPath = null` na cópia familiar para não vazar caminho local).
    *   Cria um novo `PantryItem` na família com novo `syncId` e enfileira produto + item no `SyncOutbox`.
    *   Se o usuário escolheu **"Tirar da minha e colocar na Família"** (mover), marca o item pessoal original com `deletedAt = now` (preservando o catálogo pessoal e fotos locais intactos).

### 3. Backend em Cloudflare Workers + D1

O backend é um único Cloudflare Worker (TypeScript) conectado a um banco D1 (SQLite), sem estado em memória e sem dependências externas pagas.

*   **Tabelas D1 e índices obrigatórios (proteção de cota):**
    *   `families (id TEXT PK, name TEXT, invite_code_hash TEXT, invite_expires_at INTEGER, created_at INTEGER)`
    *   `family_members (id TEXT PK, family_id TEXT, display_name TEXT, token_hash TEXT, joined_at INTEGER, left_at INTEGER)`
    *   `sync_products (sync_id TEXT PK, family_id TEXT, barcode TEXT, name TEXT, brand TEXT, quantity_label TEXT, image_url TEXT, category_key TEXT, source TEXT, field_ts_json TEXT, server_updated_at INTEGER, deleted_at INTEGER)`
    *   `sync_pantry_items (sync_id TEXT PK, family_id TEXT, product_sync_id TEXT, quantity INTEGER, price_cents INTEGER, expiration_date INTEGER, location TEXT, status TEXT, added_at INTEGER, closed_at INTEGER, fullness_percent INTEGER, opened_at INTEGER, updated_by_name TEXT, field_ts_json TEXT, server_updated_at INTEGER, deleted_at INTEGER)`
    *   `sync_consumption_events (sync_id TEXT PK, family_id TEXT, pantry_item_sync_id TEXT, type TEXT, amount INTEGER, recorded_at INTEGER, server_updated_at INTEGER, deleted_at INTEGER)`
    *   **Índices obrigatórios:** `CREATE INDEX idx_sync_products_pull ON sync_products(family_id, server_updated_at)`, `CREATE INDEX idx_sync_items_pull ON sync_pantry_items(family_id, server_updated_at)` e `CREATE INDEX idx_sync_events_pull ON sync_consumption_events(family_id, server_updated_at)`. Sem esses índices, o D1 faria *full table scan* e esgotaria o limite diário de linhas lidas.

*   **Contrato de API HTTP (HTTPS):**
    *   `POST /v1/families` — Cria família + primeiro membro, retorna `familyId`, `memberId`, `sessionToken` e `inviteCode` (8 caracteres legíveis sem `0/O/1/I`).
    *   `POST /v1/families/join` — Valida hash do `inviteCode`, expiração e limite de 5 membros ativos em operação atômica no D1 (`INSERT ... SELECT ... WHERE (SELECT COUNT(*) FROM family_members WHERE family_id = ? AND left_at IS NULL) < 5`). Retorna `409 Conflict` se cheia ou `410 Gone` se expirada.
    *   `POST /v1/families/:id/invite/rotate` — Gera novo código/QR, invalidando o anterior.
    *   `POST /v1/families/:id/leave` — Define `left_at = now` para o membro atual e retorna `remainingMembersCount`. Se `0`, o app oferece salvar cópia local dos itens familiares na Despensa Pessoal antes de limpar a visão da família.
    *   `POST /v1/families/:id/sync` — Endpoint unificado de **push + pull** em 1 requisição: recebe `{ cursor, mutations[] }`, aplica mesclagem no D1 gravando `server_updated_at = Date.now()` do servidor e devolve `{ newCursor, products[], items[], events[], appliedIds[] }`.

### 4. Protocolo de Sincronização e Resolução de Conflitos (Sem Modal)

*   **Cursor do servidor:** Como celulares de idosos frequentemente têm relógio incorreto, o `pull` usa exclusivamente `server_updated_at > lastSyncCursor` gerado pelo Worker.
*   **Mesclagem por campo:** Cada registro sincronizável mantém `field_ts_json` (mapa de campo → timestamp lógico). Ao receber uma mutação no `/sync`, o Worker compara campo a campo e mantém o valor mais recente de cada atributo — editar validade em um celular e quantidade/local em outro preserva ambas as alterações.
*   **Edição vence exclusão + Tombstone recuperável:** Se um membro envia exclusão lógica (`deletedAt != null`) ou encerramento (`status = 'discarded'`) enquanto outro membro editou qualquer campo ativo após o último cursor comum, o Worker mantém o item ativo (`deletedAt = null`, `status = 'active'`) para impedir perda silenciosa. Quando uma exclusão prevalece, o registro permanece com `deletedAt` por 30 dias e aparece na lista curta **"Alterações recentes"** no app com botão **"Desfazer"** (que limpa `deletedAt` e reenvia ao `SyncOutbox`).
*   **Gatilhos e backoff:** O `FamilySyncService` sincroniza ao abrir o app, ao voltar do segundo plano, 2 segundos após uma escrita na família (debounce) e ao puxar para atualizar (pull-to-refresh). Em falha de rede ou `429`, aplica backoff exponencial (`5s → 15s → 60s → 5min`) sem travar a UI.

--------------------------------------------------------------------------------

## Non-Functional Requirements

*   **Segurança e Privacidade:**
    *   Tráfego exclusivamente via HTTPS (fornecido automaticamente pelo Cloudflare Workers).
    *   Sessão autenticada por token assinado com `HMAC-SHA256` via Web Crypto nativa do Worker (segredo armazenado em Cloudflare Worker Secrets, nunca no repositório ou APK); hash do token persistido em `family_members.token_hash`.
    *   Autorização estrita no servidor: toda rota `/v1/families/:id/*` verifica se o token corresponde a um membro ativo (`left_at IS NULL`) daquela `family_id`.
    *   Códigos de convite armazenados apenas como hash no D1, com rate limit básico no endpoint `/join`.
*   **Performance, Cotas Free Tier e CPU:**
    *   Worker respeita o limite gratuito de **10 ms de CPU por requisição** evitando hashing pesado em JS (usando Web Crypto nativa, < 1 ms).
    *   Push + pull agrupados em uma única chamada `/sync` com consultas indexadas em `(family_id, server_updated_at)`, mantendo 10–100 famílias abaixo de 15% das cotas diárias gratuitas (100k req/dia, 5M leituras/dia, 100k escritas/dia).
    *   Sem cartão de crédito cadastrado, não há risco de cobrança inesperada; eventual erro `429` apenas adia o flush do `SyncOutbox` até a virada do dia UTC.
*   **Rollout, Compatibilidade e Rollback:**
    *   Backup automático `dispensa_livre_v2_backup.db` antes da migração v2 → v3 e execução transacional garantem rollback seguro sem corrupção da base existente.
    *   Usuários que nunca criarem ou entrarem em uma família não realizam nenhuma chamada de rede ao Worker.

--------------------------------------------------------------------------------

## Alternatives Considered

### Alternative A: Supabase Free (Postgres + Auth + RLS)

*   **Pros**: Modelo relacional aderente ao Drift/SQLite, Row Level Security nativo, autenticação anônima/e-mail/Google pronta, 500 MB de Postgres e 1 GB de Storage sem cartão de crédito e com parada rígida.
*   **Cons**: O projeto é pausado automaticamente após 7 dias sem tráfego; continua exigindo um motor local de outbox e delta sync no app.
*   **Reason for Rejection**: Rejeitada pelo autor: a pausa automática após 7 dias de inatividade gera falhas de conexão durante testes intermitentes de protótipo via APK.

### Alternative B: VM Gratuita (Oracle Cloud Always Free / GCP `e2-micro`) com PocketBase ou Postgres

*   **Pros**: Sem pausa automática de 7 dias, controle total sobre o ambiente e possibilidade de rodar PocketBase (binário único com SQLite, Auth e API REST).
*   **Cons**: Exige cartão de crédito no cadastro (com risco de bloqueio de cartões pré-pagos ou encerramento de contas ociosas); transfere para o protótipo toda a carga operacional de sistema operacional, firewall, certificado HTTPS/TLS (obrigatório no Android) e rotina externa de backups.
*   **Reason for Rejection**: Rejeitada pelo autor: exige cartão de crédito e adiciona sobrecarga operacional e risco de perda de dados caso a VM falhe sem backup externo.

### Alternative C: Firebase Spark (Cloud Firestore + Auth Anônima)

*   **Pros**: Persistência offline nativa no SDK Flutter e operações atômicas (`FieldValue.increment`), reduzindo o código de sincronização no cliente.
*   **Cons**: Firebase Storage exige plano Blaze (cartão de crédito) em projetos novos; listeners em tempo real consomem leituras a cada reconexão; obriga a traduzir o modelo relacional do Drift para documentos NoSQL.
*   **Reason for Rejection**: Descartada por exigir cartão de crédito para Storage futuro, escalar mal em leituras por reconexão e introduzir um modelo de dados NoSQL paralelo ao SQLite/Drift.

### Alternative D: Sincronização apenas em Rede Local (Wi-Fi / mDNS / P2P)

*   **Pros**: Custo externo permanentemente zero e sem dependência de serviços de terceiros.
*   **Cons**: Não funciona fora de casa (ex.: consultar a despensa no supermercado); falha em roteadores com isolamento de clientes (AP isolation); sofre com restrições de execução em segundo plano no Android; exige dois aparelhos ligados na mesma rede simultaneamente.
*   **Reason for Rejection**: Descartada pela baixa confiabilidade em redes domésticas reais e por impedir o uso fora de casa.

### Alternative E: Despensa Única Compartilhada (sem separar Pessoal e Família)

*   **Pros**: Elimina o seletor de despensa na interface, reduz risco cognitivo para usuários idosos e dispensa o fluxo de copiar/mover itens.
*   **Cons**: Não permite manter itens individuais privados fora da despensa da casa e aumenta o risco de compartilhar registros pessoais por engano ao entrar em um grupo.
*   **Reason for Rejection**: Rejeitada pelo autor: o produto exige separação explícita entre Despensa Pessoal (local) e Despensa em Família (sincronizada).

### Alternative F: Modal de Confirmação em Conflitos de Sincronização

*   **Pros**: Dá controle manual explícito ao usuário antes de descartar ou alterar um item em conflito.
*   **Cons**: Exige compreensão de estado distribuído e gera ansiedade ou bloqueio de uso em usuários idosos.
*   **Reason for Rejection**: Rejeitada pelo autor após revisão de ergonomia sênior: substituída por mesclagem por campo, regra *edição vence exclusão* e exclusão lógica recuperável com botão **"Desfazer"**.

--------------------------------------------------------------------------------

### Future Improvements

*   **Miniaturas de fotos da câmera (`photoPath`)**: Enviar versões altamente comprimidas (WebP <= 25–50 KB) para Cloudflare R2 (free tier de 10 GB) após validar a demanda nos testes de campo.
*   **Vínculo opcional de conta (e-mail/Google)**: Permitir vincular a sessão anônima a uma conta para recuperação automática em troca de aparelho sem precisar de novo QR code.
*   **Múltiplas despensas familiares**: Suportar participação em mais de uma família (ex.: casa própria + casa dos pais).

--------------------------------------------------------------------------------

## Detailed Implementation Plan

A implementação segue rigorosamente a ordem definida: primeiro a **Fundação Local (Drift v2 → v3 e isolamento de despensas)** garantindo preservação integral dos dados existentes, depois o **Backend Cloudflare Workers + D1**, seguido pelo **Motor de Sincronização e Telas de Família**.

### Target Files to Create/Modify

#### 1. `app/pubspec.yaml` (Modify)
*   **Type / Scope**: Dependências Flutter.
*   **Proposed Changes**: Adicionar `uuid` (geração de `syncId` UUID v4 na migração e em novos registros) e `qr_flutter` (exibição do QR code de convite da família). Reaproveitar `http`, `camera` e `google_mlkit_barcode_scanning` já presentes.

#### 2. `app/lib/core/db/database.dart` (Modify) e `app/lib/core/db/database.g.dart` (Regenerate)
*   **Type / Scope**: Schema Drift (v2 → v3) e migração segura.
*   **Proposed Changes**:
    *   Elevar `schemaVersion` para `3`.
    *   Adicionar colunas `pantryId` (default `'personal'`), `syncId`, `updatedAt`, `deletedAt` e `fieldTsJson` em `Products` e `PantryItems` (mais `updatedByName` em `PantryItems`); adicionar `pantryId`, `syncId` e `deletedAt` em `ConsumptionEvents`.
    *   Remover `.unique()` global de `Products.barcode` e definir índice único parcial `(pantryId, barcode) WHERE barcode IS NOT NULL`.
    *   Criar tabelas `Pantries` (metadados da despensa pessoal e familiar ativa, sessão, convite e `lastSyncCursor`) e `SyncOutbox` (fila transacional de mutações pendentes com controle de retry/backoff).
    *   Implementar `onUpgrade(from < 3)` com backup pré-migração (`dispensa_livre_v2_backup.db`), recriação atômica da tabela `products` preservando `id`, `photoPath` e 100% das linhas existentes com `pantry_id = 'personal'` e UUID v4 gerado, mais `PRAGMA foreign_key_check` antes de confirmar.

#### 3. `app/lib/features/pantry/data/pantry_repository.dart` (Modify)
*   **Type / Scope**: Repositório local e gravação transacional no outbox.
*   **Proposed Changes**:
    *   Atualizar `watchActiveItems`, `addProductAndItem`, `addReceiptItems` e `knownCategoriesByName` para aceitar `String? pantryId` e filtrar `deletedAt IS NULL`.
    *   Alterar `undoStatus` para gravar `deletedAt` (tombstone) em vez de `DELETE` físico em `ConsumptionEvents` quando o item pertencer à despensa familiar.
    *   Enfileirar mutações no `SyncOutbox` na mesma transação Drift sempre que `pantryId != 'personal'`, atualizando `fieldTsJson` por campo modificado.
    *   Adicionar `transferItemsToFamily({required String familyId, required List<int> itemIds, required bool removeFromPersonal})` para copiar ou mover itens selecionados em transação atômica.
    *   Adicionar `watchRecentFamilyChanges()` e `restoreDeletedItem(int itemId)` para suportar o botão **"Desfazer"** sem modal de conflito.

#### 4. `app/lib/features/pantry/presentation/pantry_providers.dart` (Modify)
*   **Type / Scope**: Estado Riverpod.
*   **Proposed Changes**:
    *   Criar `familyPantryStreamProvider` (observa se existe família ativa em `Pantries`) e `activePantryProvider` (alterna entre `'personal'` e `familyId`, oculto se não houver família).
    *   Manter `allActivePantryItemsStreamProvider` sem filtro de despensa para `AlertsScreen`, `activeAlertsCountProvider` e `reminderSyncProvider`.
    *   Criar `scopedActivePantryItemsProvider` filtrado por `activePantryProvider` para alimentar `PantryScreen` e `pantryLocationCountsProvider`.

#### 5. `app/lib/features/add_product/presentation/add_product_controller.dart` e `app/lib/features/receipt_import/presentation/receipt_import_controller.dart` (Modify)
*   **Type / Scope**: Fluxos de cadastro manual, código de barras e nota fiscal.
*   **Proposed Changes**: Repassar `activePantryProvider` como `pantryId` ao chamar `addProductAndItem` e `addReceiptItems`, e exibir o nome da despensa de destino no cabeçalho da tela de confirmação quando houver família ativa.

#### 6. `app/lib/features/pantry/presentation/pantry_screen.dart` e `app/lib/features/pantry/presentation/widgets/pantry_home_widgets.dart` (Modify)
*   **Type / Scope**: UI principal da despensa.
*   **Proposed Changes**:
    *   Exibir seletor fixo com cor e ícone distintos ("Minha despensa" vs. nome da Família) no topo apenas quando `familyPantryStreamProvider` retornar família ativa.
    *   Adicionar suporte a pull-to-refresh disparando `FamilySyncService.syncNow()` quando na aba Família e acesso rápido à lista curta "Alterações recentes" com botão **"Desfazer"**.
    *   Reaproveitar `_isSelectionMode` para permitir enviar itens da Despensa Pessoal para a Família a qualquer momento.

#### 7. `app/lib/features/alerts/presentation/alerts_screen.dart` e `app/lib/features/alerts/domain/digest_builder.dart` (Modify)
*   **Type / Scope**: Avisos de validade e lembrete diário.
*   **Proposed Changes**: Exibir o selo da despensa ("Pessoal" ou nome da Família) nos cards de `AlertsScreen` e no texto do lembrete diário em `digest_builder.dart` sempre que o usuário participar de uma família.

#### 8. `app/lib/core/widgets/product_thumb.dart` (Modify)
*   **Type / Scope**: Widget de miniatura de produto.
*   **Proposed Changes**: Garantir fallback limpo para `imageUrl` (Open Food Facts) ou ícone da categoria quando `photoPath` for nulo ou não existir no disco do dispositivo (caso esperado em itens recebidos via sync na Fase 1).

#### 9. `app/lib/features/family/data/family_api_client.dart` e `app/lib/features/family/data/family_sync_service.dart` (Create)
*   **Type / Scope**: Cliente HTTP e motor de sincronização offline-first.
*   **Proposed Changes**:
    *   `FamilyApiClient`: encapsula chamadas HTTPS (`POST /v1/families`, `/join`, `/:id/invite/rotate`, `/:id/leave`, `/:id/sync`) com header `Authorization: Bearer <sessionToken>` e URL configurável via `--dart-define=FAMILY_API_BASE_URL`.
    *   `FamilySyncService`: observa ciclo de vida do app (`AppLifecycleState.resumed`), debounce de 2s pós-escrita e pull-to-refresh; lê lotes do `SyncOutbox`, executa `/sync`, aplica deltas retornados em transação Drift única (atualizando `lastSyncCursor` do servidor) e aplica backoff exponencial (`5s → 15s → 60s → 5min`) em erros de rede ou `429`.

#### 10. `app/lib/features/family/presentation/family_setup_screen.dart`, `family_transfer_screen.dart`, `family_join_screen.dart` e `family_settings_screen.dart` (Create)
*   **Type / Scope**: Telas de criação, transferência inicial, entrada por QR/código e saída.
*   **Proposed Changes**:
    *   `FamilySetupScreen`: criar família (nome da família + primeiro nome do usuário) ou escolher entrar por convite.
    *   `FamilyTransferScreen`: lista itens da Despensa Pessoal com seleção de todos ou individuais e duas ações explícitas (*"Tirar da minha e colocar na Família"* vs. *"Criar cópia separada na Família"*).
    *   `FamilyJoinScreen`: leitura de QR code reaproveitando `google_mlkit_barcode_scanning` + `camera` ou digitação de código curto, com mensagens claras para família cheia (`409`) ou código expirado (`410`).
    *   `FamilySettingsScreen`: exibe QR/código atual, botão de gerar novo código, lista de membros ativos (até 5), histórico curto "Alterações recentes" com "Desfazer" e fluxo seguro de "Sair da família" (oferecendo cópia local se `remainingMembersCount == 0`).

#### 11. `app/lib/features/settings/presentation/settings_screen.dart`, `app/lib/app/router.dart` e `app/lib/core/l10n/app_pt.arb` (Modify)
*   **Type / Scope**: Navegação, configurações e textos em português.
*   **Proposed Changes**:
    *   Adicionar entrada "Despensa em Família" em `SettingsScreen` e registrar rotas `/family/setup`, `/family/transfer`, `/family/join` e `/family/settings` em `router.dart`.
    *   Adicionar todas as strings acessíveis em `app_pt.arb` e regenerar `app_localizations*.dart`.

#### 12. `worker/wrangler.toml`, `worker/migrations/0001_init.sql` e `worker/src/index.ts` (+ módulos `auth.ts`, `families.ts`, `sync.ts`) (Create)
*   **Type / Scope**: Backend Cloudflare Workers + D1 (TypeScript).
*   **Proposed Changes**:
    *   `0001_init.sql`: cria `families`, `family_members`, `sync_products`, `sync_pantry_items`, `sync_consumption_events` e os índices compostos obrigatórios `(family_id, server_updated_at)` e `UNIQUE(family_id, barcode) WHERE barcode IS NOT NULL`.
    *   `auth.ts`: assinatura e verificação de tokens com Web Crypto nativa (`HMAC-SHA256`), geração de códigos curtos sem `0/O/1/I` e hash de convites.
    *   `families.ts`: handlers de `/v1/families`, `/join` (com verificação atômica `< 5` membros), `/invite/rotate` e `/leave`.
    *   `sync.ts`: handler de `/v1/families/:id/sync` com mesclagem por campo via `field_ts_json`, regra *edição vence exclusão*, atualização de `server_updated_at = Date.now()` e pull incremental indexado.

#### 13. Arquivos de Teste (Create / Modify)
*   `app/test/core/db/database_migration_v2_to_v3_test.dart` (Create): cria banco v2 real populado com produtos, `photoPath`, itens, preços e eventos; executa upgrade para v3; valida 0% de perda de dados, `pantryId == 'personal'`, UUIDs gerados, `PRAGMA foreign_key_check` limpo e permissão de mesmo `barcode` em duas despensas distintas.
*   `app/test/features/pantry/pantry_transfer_and_scope_test.dart` (Create): testa isolamento entre Pessoal e Família, copiar vs. mover (`transferItemsToFamily`), alertas agregados com selo de origem e tombstone no `undoStatus`.
*   `app/test/features/family/family_sync_service_test.dart` (Create): testa enfileiramento no `SyncOutbox`, push/pull incremental com mock HTTP, backoff exponencial em erro `429`/offline e botão "Desfazer".
*   `worker/test/sync_and_join.test.ts` (Create): testa no Miniflare/Vitest o limite atômico de 5 membros em chamadas concorrentes, expiração de convite, autorização por `family_id`, mesclagem por campo e regra *edição vence exclusão*.

### Verification Plan

*   **Code Generation & Static Analysis (Flutter):**
    *   `cd app && dart run build_runner build --delete-conflicting-outputs`
    *   `cd app && flutter gen-l10n`
    *   `cd app && flutter analyze` (zero erros ou avisos novos)
*   **Unit & Migration Tests (Flutter):**
    *   `cd app && flutter test` (todos os testes existentes + `database_migration_v2_to_v3_test.dart`, `pantry_transfer_and_scope_test.dart` e `family_sync_service_test.dart` passando)
*   **Backend Tests & Dry-Run (Cloudflare Worker + D1):**
    *   `cd worker && npm test` (validação de merge por campo, edição vence exclusão, limite atômico de 5 membros e autorização)
    *   `cd worker && npx wrangler d1 migrations apply dispensa-livre-db --local`
    *   Verificar via `EXPLAIN QUERY PLAN` no D1 local que as queries de pull usam os índices `idx_sync_*_pull` (zero `SCAN` de tabela inteira).
*   **Build APK & Validação Manual:**
    *   `cd app && flutter build apk --release --dart-define=FAMILY_API_BASE_URL=https://<worker-url>`
    *   Instalar o novo APK por cima de uma instalação v2 já populada em aparelho Android real e confirmar preservação total dos itens pessoais, criação da família, entrada via QR em um 2º aparelho, edição simultânea offline e recuperação via "Desfazer".

--------------------------------------------------------------------------------

*Drafted with EGM*
