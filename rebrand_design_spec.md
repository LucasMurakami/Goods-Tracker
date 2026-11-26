# Dispensa Livre — Especificação de Rebranding e Design System
> **Identidade Visual Inspirada no Conceito "Warm Organic Minimalist & AI Food Health"**  
> Alinhada aos princípios de design de `ui-design-brain`, `frontend-design` e às necessidades das personas **Dona Maria (72 anos)** e **Carlos (45 anos)**.

---

## 1. Visão Geral & Filosofia da Marca

### 1.1 Do "Utilitário Suíço Frio" ao "Organizador Quente, Humano e Acolhedor"
A versão anterior do *Dispensa Livre* baseava-se em um rigoroso estilo internacional suíço (fundo branco frio, tipografia Akzidenz, vermelho stark). Embora eficiente, testes de usabilidade e feedbacks revelaram que ele passava uma sensação de formulário hospitalar/corporativo para usuários mais velhos.

A nova direção visual adota o **Warm Organic Minimalist**:
- **Tons quentes e acolhedores**: Paleta baseada em linho, leite de amêndoas e cerâmica esmaltada (`#F5EFEB` / `#FAF7F2`), substituindo o branco cirúrgico.
- **Acento Terracota / Coral Solar (`#FF7547`)**: Uma cor apetitosa, vibrante e estimulante, associada à comida fresca, frutas cítricas e energia positiva.
- **Formas orgânicas e arredondadas (16px a 32px)**: Menos quinas duras, transmitindo cuidado, calma e sensação tátil.
- **Arquitetura de Informação "Anti-Ansiedade"**: O usuário nunca sente medo de "estragar o app". Telas respiram, textos essenciais são gigantes e legíveis, e o medidor em arco comunica a saúde da despensa em um relance.

---

## 2. Matriz de Empatia e Critérios das Personas

| Critério de Design | **Dona Maria, 72 anos** (Usuária Primária) | **Carlos, 45 anos** (Filho / Cuidador) | Decisão no Novo Design |
|---|---|---|---|
| **Acuidade Visual & Presbiopia** | Usa óculos de leitura, dificuldade com cinzas claros e fontes finas. | Prioriza escaneabilidade rápida em telas OLED. | **Contraste WCAG AAA**: Texto preto grafite (`#1C1B1A`) sobre fundo creme. Numerais com peso 800/900 e tamanho mínimo de 18-28sp. |
| **Precisão Motora & Tremores** | Tremores leves nas mãos, dificuldade com ícones minúsculos. | Polegar dinâmico em trânsito. | **Alvos de toque ≥ 52-56dp**. Espaçamento entre botões ≥ 12dp para evitar toques acidentais. |
| **Compreensão de IA & Câmera** | Ansiedade com ferramentas complicadas: *"será que fiz certo?"*. | Valoriza tecnologia moderna que poupa tempo dos pais. | **Pinos Visuais de IA (Screen 2)**: Linhas e balões animados na câmera mostram exatamente o que foi lido (nome, lote, validade), com feedback sonoro e tátil. |
| **Leitura da Validade em 1 Segundo** | Quer resposta imediata: *"esse produto ainda tá bom?"*. | Quer saber se precisa comprar reposição para os pais. | **Medidor em Arco (Arc Gauge)**: Indicador visual em leque no topo da tela inicial. Verde = seguro, Laranja = atenção, Vermelho = vencendo. |
| **Paz de Espírito & Erro Reversível** | Medo de "apagar tudo sem querer". | Não quer receber ligações de socorro por botões errados. | **Confirmação visual com diálogo limpo + SnackBar de Desfazer de 5 segundos**. |

---

## 3. Tokens de Cores & Superfícies

### 3.1 Paleta Principal
```scss
// Backgrounds & Surfaces
$surface-canvas:      #F5EFEB; // Linho Quente / Bisque Natural (fundo geral)
$surface-card:        #FFFFFF; // Branco Puro Quente (cartões com sombra suave)
$surface-card-tinted: #EFE7DC; // Pílulas e botões secundários
$surface-dock:        #1C1B1A; // Grafite Profundo / Charcoal (barra de navegação)

// Text & Typography
$text-primary:        #1C1B1A; // Preto Quente Charcoal (Contraste 13:1 sobre canvas)
$text-secondary:      #5E5A54; // Sépia / Grafite Médio para metadados
$text-muted:          #8F8A82; // Rótulos sutis e unidades

// Brand Accent
$accent-coral:        #FF7547; // Terracota / Coral Solar (foco principal e scanner)
$accent-coral-soft:   #FFE9E0; // Fundo de destaque suave (badges e tags)
$accent-amber:        #E5933A; // Âmbar Quente (alerta de vencimento em 3-7 dias)

// Semantic Expiry Status (Adaptados para harmonia)
$status-safe-bg:      #EAF5EC; // Fundo Verde Sálvia
$status-safe-fg:      #2A6E3B; // Verde Folha Escuro (WCAG AAA)
$status-urgent-bg:    #FFF3E6; // Fundo Pêssego Alerta
$status-urgent-fg:    #C25700; // Laranja Queimado Alerta
$status-expired-bg:   #FDE8E8; // Fundo Rosa Pálido
$status-expired-fg:   #BA1A1A; // Vermelho Tomate Vencido
```

---

## 4. Tipografia & Escala de Leitura

A tipografia combina uma fonte sem serifa com personalidade amigável e legibilidade máxima em tamanhos grandes: **Plus Jakarta Sans** (ou **Atkinson Hyperlegible** / **Inter** com peso reforçado).

| Nível | Família | Tamanho | Peso | Line Height | Uso Principal |
|---|---|---|---|---|---|
| **Display Hero** | Plus Jakarta Sans | 32sp | 900 (Black) | 38sp | Números centrais do arco (ex: `28 itens`, `1250 kcal`) |
| **Headline H1** | Plus Jakarta Sans | 24sp | 800 (ExtraBold) | 30sp | Título de seções e tela de Onboarding AI |
| **Title H2** | Plus Jakarta Sans | 19sp | 800 (ExtraBold) | 24sp | Nomes de produtos nos cartões e detalhes |
| **Metric Large** | Plus Jakarta Sans | 18sp | 900 (Black) | 22sp | Contador de dias restantes (`03 DIAS`, `R$ 15,90`) |
| **Body Bold** | Inter / Atkinson | 16sp | 700 (Bold) | 22sp | Ações de botão, status do produto |
| **Body Regular** | Inter / Atkinson | 15sp | 500 (Medium) | 21sp | Descrições e diálogos de confirmação |
| **Label / Tag** | Plus Jakarta Sans | 12sp | 800 (Bold) | 16sp | Badges de localização, categorias e lotes |

---

## 5. Arquitetura das 3 Telas Principais (Inspiradas na Referência)

```
┌─────────────────────────┐   ┌─────────────────────────┐   ┌─────────────────────────┐
│     TELA 1: DASHBOARD   │   │     TELA 2: AI SCANNER  │   │   TELA 3: RECEITAS & CAT│
│                         │   │                         │   │                         │
│  [📅]  Minha Dispensa [🔔│   │    [FOTOGRAFIA REAL]    │   │  [ 🔍 Buscar...    🔔 ] │
│                         │   │  (Alimentos com tags)   │   │                         │
│     ╭─────────────╮     │   │   ┌────────┐            │   │  [🍲]   [🥗]   [🥫]  [🧼] │
│   ╭─╯  18 Itens   ╰─╮   │   │   │15 Nov  │───.        │   │  Todos Gelad. Desp. Lava│
│   │   Consumir 3    │   │   │   └────────┘   │        │   │                         │
│   ╰─────────────────╯   │   │             (Tomate)    │   │  Ideias p/ Não Estragar │
│                         │   │                         │   │  ┌────────────────────┐ │
│  [+ Cadastrar Compra]   │   │  "Sua Comida Decodificada│  │  │ [Foto Prato Real]   │ │
│                         │   │     por Inteligência    │   │  │ Torta de Legumes   │ │
│  ┌───────────────────┐  │   │        Artificial"      │   │  │ ⏱ 35 min • Usa 3 itens││
│  │(🍅) Tomate Carmem │  │   │                         │   │  └────────────────────┘ │
│  │2 un • Geladeira   │  │   │   "Aponte a câmera e o  │   │                         │
│  │Vence em 2 dias ✏️ │  │   │   resto é automático"   │   │  Lotes Recentes (2)     │
│  └───────────────────┘  │   │                         │   │  ┌────────────────────┐ │
│  ┌───────────────────┐  │   │   [ Começar a Usar ]    │   │  │Leite Integral (2 lot)│
│  │(🥛) Leite Integral│  │   │                         │   │  │[+ Lote] [🗑 Remover] │
│  └───────────────────┘  │   │                         │   │  └────────────────────┘ │
│  ╭───────────────────╮  │   │                         │   │  ╭───────────────────╮  │
│  │ 🏠  📖  [📷] ⭐ ⚙️│  │   │                         │   │  │ 🏠  📖  [📷] ⭐ ⚙️│  │
│  ╰───────────────────╯  │   │                         │   │  ╰───────────────────╯  │
└─────────────────────────┘   └─────────────────────────┘   └─────────────────────────┘
```

---

### 5.1 Tela 1 — Dashboard com Medidor em Arco (Health Arc Gauge)
*Inspirada na tela esquerda da referência (Dashboard com leque de calorias).*

#### Componentes:
1. **Header com Top Bar**:
   - Ícone de calendário à esquerda (para ver compras do mês).
   - Título central: `Minha Dispensa`.
   - Sino de notificações à direita com bolinha de alerta laranja (`#FF7547`).
2. **Radial Segmented Arc Gauge (Medidor em Arco de Validade)**:
   - Arco semicircular composto por 12 a 16 pastilhas chanfradas.
   - Cores das pastilhas representam o estoque ativo:
     - Pastilhas preenchidas em Laranja/Terracota: Produtos a vencer em breve.
     - Pastilhas preenchidas em Bege/Creme Mudo: Produtos com validade longa e segura.
     - Pastilha Vermelha pulsante (se houver item vencido).
   - **Centro do Arco (Tipografia Display)**:
     - Ícone de raio/folha.
     - Data atual: `08 Out`.
     - Hero Number: `28 itens` (tamanho 26sp, peso 900).
     - Subtítulo acolhedor: `3 para consumir esta semana`.
3. **Botão de Ação Rápida**:
   - Barra em pílula suave: `+ Adicionar produto ou compra` com altura de 52dp.
4. **Cards de Estoque com Macros/Informações Táticas**:
   - Foto circular do produto com borda suave de 1.5dp.
   - Título do produto + Horário ou Local (`Geladeira`, `Despensa`).
   - Contador de validade destacado à direita: `2 dias` (número grande e negrito).
   - Barra de consumo de 3 segmentos (Cheio, Metade, Acabando).
   - Ícone de lápis/edição rápida para ajuste de volume.
5. **Floating Navigation Dock (Navegação Flutuante)**:
   - Cápsula flutuante em Grafite Escuro (`#1C1B1A`) com cantos arredondados (30dp).
   - Botão Central Elevado em Coral Solar (`#FF7547`): Ícone de moldura de câmera `[ • ]` que abre o scanner de código de barras e OCR.
   - 4 ícones laterais: Início, Despensa/Receitas, Favoritos/Histórico, Configurações.

---

### 5.2 Tela 2 — Onboarding & Scanner Inteligente por IA (Vision AI Hero)
*Inspirada na tela central da referência ("Your Food, Decoded By AI").*

#### Componentes:
1. **Hero Fotográfico com Transição Orgânica**:
   - Imagens reais e hiper-nítidas de alimentos frescos e embalagens sobre fundo claro, com efeito de degradê suave fundindo a foto ao fundo linho (`#F5EFEB`).
2. **Pinos Interativos de Realidade Aumentada (AI Pins)**:
   - Marcadores flutuantes com linhas guias finas brancas apontando para os itens:
     - Tag 1 (no topo da embalagem): `VAL: 15/11/2026`
     - Tag 2 (no código de barras): `EAN: 7891000...`
     - Tag 3 (no tipo de item): `Geladeira • Laticínio`
   - O visual demonstra a inteligência do scanner sem assustar: Dona Maria entende que o aplicativo "enxerga" o que está escrito na caixinha.
3. **Tipografia Editorial de Destaque**:
   - Título: **"Sua Dispensa Organizada por Inteligência Artificial"**.
   - Subtítulo: *"Aponte a câmera para a embalagem. Nome, foto e data de validade são identificados na hora, sem digitação."*
4. **Indicador de Etapas**:
   - 3 bolinhas de paginação estilo pílula.
5. **Botão CTA em Pílula Escura**:
   - Botão largo com cantos arredondados (56dp de altura): `Começar Agora` (corpo `#1C1B1A`, texto branco).

---

### 5.3 Tela 3 — Catálogo & Aproveitamento Consciente ("Zero Desperdício")
*Inspirada na tela direita da referência (Receitas & Categorias).*

#### Componentes:
1. **Barra de Pesquisa Amigável**:
   - Pílula branca com sombra suave: `Buscar produto na dispensa...`, ícone de lupa e microfone para busca por voz.
2. **Carrossel de Categorias & Locais com Ilustrações Táteis**:
   - Pílulas horizontais com ícones 3D/claymorphic acolhedores:
     - `Todos` (cesta de compras)
     - `Geladeira` (refrigerador)
     - `Despensa` (prateleira de mantimentos)
     - `Freezer` (floco de neve)
     - `Lavabo` (sabonete e higiene)
3. **Seção "Receitas com o que vai Vencer" (Anti-Desperdício)**:
   - Título da seção com badge coral: `Ideias para Hoje (3)`.
   - Card Hero de Culinária com foto de topo apetitosa:
     - Título da receita: `Sopa Creme de Abóbora & Queijo`.
     - Badge de tempo: `⏱ 25 min`.
     - Barra de dificuldade: `Fácil` (com 5 pastilhas, 2 preenchidas).
     - Alerta de economia: `Aproveita 2 itens que vencem amanhã da sua geladeira`.
4. **Gerenciamento de Lotes Lado a Lado (Batch Management UX)**:
   - Nos cartões que possuem múltiplos lotes com datas diferentes:
     - Lista expansível de lotes com ícone de lixeira individual em cada linha.
     - **Botões Lado a Lado no Rodapé do Card**:
       - Botão 1: `[+] Adicionar outro lote / nova compra deste produto` (estilo contorno neutro).
       - Botão 2: `[🗑] Remover lote deste produto` (estilo contorno em coral/vermelho).
     - Ao tocar em remover lote, abre a folha inferior com caixas de seleção e diálogo de confirmação com botão de Desfazer.

---

## 6. Micro-Interações & Acessibilidade

### 6.1 Feedback Háptico e Auditivo
- **Ao detectar código de barras**: Vibração média (`FeedbackService.success()`) + clique suave.
- **Ao confirmar remoção ou descarte**: Vibração de aviso firme (`FeedbackService.warning()`).
- **Ao alternar seleção em lote**: Clique tátil discreto (`FeedbackService.selection()`).

### 6.2 Diálogos de Confirmação "Sem Pânico"
- Diálogos nunca usam termos técnicos como "Soft Delete" ou "Cascade Drop".
- Termos claros:
  - *"Deseja descartar este produto? Ele será movido para o histórico de descarte."*
  - Botões: `[Cancelar]` (neutro, contorno) e `[Sim, descartar]` (coral/vermelho sólido).
- **Barra de Desfazer**: Fica visível por 5 segundos com botão `DESFAZER` em destaque.

### 6.3 Adaptação Dinâmica de Fonte (Large Text Scaling)
- Todos os textos de botões utilizam `FittedBox(fit: BoxFit.scaleDown)` para impedir que palavras como *"Descartar"* ou *"Remover"* fiquem cortadas em telas compactas (360dp a 390dp) com escala de acessibilidade de 130% ativada no Android/iOS.

---

## 7. Roteiro Técnico de Implementação em Flutter

1. **Tokens no Tema (`app_theme.dart`)**:
   - Adicionar paleta de cores quentes: `surfaceCanvas = Color(0xFFF5EFEB)`, `accentCoral = Color(0xFFFF7547)`, `surfaceDock = Color(0xFF1C1B1A)`.
   - Criar tema de botões com cantos arredondados de 12px a 24px e altura padrão de 52px.
2. **Widget Customizado: `PantryHealthArcGauge`**:
   - `CustomPainter` para desenhar o leque de segmentos em arco com animação de preenchimento (`TweenAnimationBuilder`).
3. **Widget Customizado: `FloatingDockNavBar`**:
   - Barra de navegação em cápsula flutuante com elevação e botão de scanner saliente.
4. **Atualização da Tela do Scanner (`scanner_view.dart`)**:
   - Implementar overlay de balões flutuantes estilo Realidade Aumentada (AR Pins) quando o código for detectado.
5. **Integração de Receitas com o que Vence Primeiro**:
   - Filtro inteligente que lista produtos com menos de 5 dias restantes e sugere preparos rápidos.

---
*Documento aprovado para orientar o novo visual, componentes Flutter e assets de design.*
