# Dispensa Livre 🥫

> **Organizador de despensa simples, acessível e pensado para idosos primeiro.**
> *"Aponte a câmera, e o aplicativo cuida da sua despensa por você."*

Dispensa Livre é um aplicativo Android desenvolvido em **Flutter** para controle de despensa e combate ao desperdício de alimentos. Projetado desde o primeiro dia com acessibilidade sênior: botões grandes (≥ 56 dp), tipografia de alta legibilidade (Atkinson Hyperlegible), alto contraste, avisos gentis de validade e cadastro rápido em menos de 15 segundos sem digitação obrigatória.

---

## ✨ Funcionalidades Principais

* **Minha Dispensa**: Lista de produtos organizada por urgência de validade (*Vencido*, *Vence amanhã / hoje*, *Atenção*, *Tudo certo*), com filtros rápidos (*Despensa*, *Geladeira*, *Freezer*).
* **Scanner de Código de Barras (ML Kit & GS1)**: Leitura rápida e offline de códigos de barras (EAN-13, GS1 DataMatrix, GS1 Digital Link) com confirmação em 2 frames e resposta tátil/sonora.
* **Cascata de Busca de Produtos**:
  1. *Catálogo do Usuário* (instantâneo, histórico local de preços)
  2. *Banco Semente Offline* (catálogo básico brasileiro embutido em SQLite)
  3. *Open Food Facts API* (busca online com limite de 5 segundos)
  4. *Entrada Manual* (fallback sempre disponível)
* **Reconhecimento Óptico de Validade (OCR)**: Leitura de datas de validade (`VAL`, `VALIDADE`, `VENC`, `EXP`) direto da embalagem com filtragem de datas de fabricação (`FAB`).
* **Ações em 1 Toque**: **`Usei 1`**, **`Acabou`** e **`Joguei fora`** com barra de desfazer (*Undo*).
* **Avisos Diários Suaves**: Lembrete diário único precomputado para os próximos 14 dias no horário escolhido pelo usuário (padrão 09:00).
* **100% Offline-First**: Banco SQLite local (Drift), sem necessidade de login ou conta em nuvem.

---

## 🛠️ Tecnologias e Arquitetura

* **Framework:** Flutter (Android-first)
* **Gerenciamento de Estado:** `flutter_riverpod`
* **Navegação:** `go_router`
* **Banco de Dados Local:** `drift` + `sqlite3`
* **Visão Computacional & ML:** `google_mlkit_barcode_scanning` e `google_mlkit_text_recognition`
* **Notificações:** `flutter_local_notifications` + `timezone`
* **Internacionalização:** Flutter `gen-l10n` via arquivos ARB (`lib/core/l10n/app_pt.arb`)

---

## 🚀 Como Executar o Projeto

### Pré-requisitos
* Flutter SDK (3.13.5 ou superior)
* Android SDK (API 24+) / Android Studio
* Python 3.9+ (para scripts de ferramentas de dados)

### Passos de Instalação

1. Clone o repositório e navegue até a pasta da aplicação:
   ```bash
   git clone https://github.com/your-username/GoodsTracker.git
   cd GoodsTracker/app
   ```

2. Instale as dependências:
   ```bash
   flutter pub get
   ```

3. Gere o banco de dados semente de produtos (opcional, já incluído):
   ```bash
   cd ..
   python tools/seed_db/build_seed.py
   cd app
   ```

4. Execute os testes automatizados:
   ```bash
   flutter test
   ```

5. Inicie no emulador ou dispositivo conectado:
   ```bash
   flutter run
   ```

---

## 🧪 Estrutura de Especificações (SDD)

O projeto segue um fluxo de **Spec-Driven Development (SDD)**:
* `plan.md` — Visão geral, personas, modelo de dados e log de decisões arquiteturais.
* `infrastructure-plan.md` — Detalhes de infraestrutura, banco de dados, ML e design system.
* `specs/001-pantry-mvp/` — Especificação do MVP (`spec.md`), plano (`plan.md`) e lista de tarefas rastreáveis (`tasks.md`).

---

## 📜 Licença e Créditos

* Licenciado para uso pessoal/aberto.
* Dados de produtos fornecidos em colaboração com a base de dados aberta do **Open Food Facts** sob a licença **ODbL (Open Database License)**.
