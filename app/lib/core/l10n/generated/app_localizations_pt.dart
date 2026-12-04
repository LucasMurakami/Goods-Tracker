// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class AppLocalizationsPt extends AppLocalizations {
  AppLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get appTitle => 'Dispensa Livre';

  @override
  String get navPantry => 'Minha Dispensa';

  @override
  String get navAdd => 'Adicionar';

  @override
  String get navAlerts => 'Avisos';

  @override
  String get navSettings => 'Configurações';

  @override
  String get pantryEmptyTitle => 'Sua dispensa está vazia';

  @override
  String get pantryEmptySubtitle =>
      'Toque no botão abaixo para adicionar seu primeiro produto.';

  @override
  String get addFirstProduct => 'Adicionar primeiro produto';

  @override
  String summaryTotal(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count produtos',
      one: '1 produto',
    );
    return '$_temp0';
  }

  @override
  String summaryExpiringSoon(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count vencem logo',
      one: '1 vence logo',
    );
    return '$_temp0';
  }

  @override
  String summaryExpired(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count vencidos',
      one: '1 vencido',
    );
    return '$_temp0';
  }

  @override
  String get filterAll => 'Todos';

  @override
  String get filterPantry => 'Despensa';

  @override
  String get filterFridge => 'Geladeira';

  @override
  String get filterFreezer => 'Freezer';

  @override
  String get filterLavabo => 'Lavabo';

  @override
  String get statusOk => 'Tudo certo';

  @override
  String get statusAttention => 'Atenção';

  @override
  String get statusUrgent => 'Vence amanhã / hoje';

  @override
  String get statusExpired => 'Vencido';

  @override
  String statusExpiresInDays(num days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Vence em $days dias',
      one: 'Vence em 1 dia',
    );
    return '$_temp0';
  }

  @override
  String statusExpiredDaysAgo(num days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Venceu há $days dias',
      one: 'Venceu ontem',
    );
    return '$_temp0';
  }

  @override
  String get statusExpiresToday => 'Vence hoje';

  @override
  String get statusExpiresTomorrow => 'Vence amanhã';

  @override
  String get statusNoDate => 'Sem data de validade';

  @override
  String get btnConfirm => 'Sim, é esse';

  @override
  String get btnCorrect => 'Corrigir';

  @override
  String get btnContinue => 'Continuar';

  @override
  String get btnBack => 'Voltar';

  @override
  String get btnSave => 'Salvar';

  @override
  String get btnCancel => 'Cancelar';

  @override
  String get btnManualInput => 'Digitar manualmente';

  @override
  String get btnScanBarcode => 'Escanear código de barras';

  @override
  String get btnAddAnother => 'Adicionar outro';

  @override
  String get btnViewPantry => 'Ver minha dispensa';

  @override
  String get actionUsedOne => 'Usei 1';

  @override
  String get actionFinished => 'Acabou';

  @override
  String get actionDiscarded => 'Joguei fora';

  @override
  String get actionUndo => 'Desfazer';

  @override
  String get scannerTorchOn => 'Ligar lanterna';

  @override
  String get scannerTorchOff => 'Desligar lanterna';

  @override
  String get scannerHintBarcode => 'Aponte a câmera para o código de barras';

  @override
  String get scannerNeedMoreLight => 'Ambiente escuro. Ligue a lanterna.';

  @override
  String get scannerMoveCloser => 'Aproxime um pouco mais a câmera.';

  @override
  String get scannerHoldSteady => 'Segure firme a câmera.';

  @override
  String get scannerNotFound => 'Não conseguimos ler automaticamente.';

  @override
  String get categoryDairy => 'Laticínios e ovos';

  @override
  String get categoryMeat => 'Carnes e peixes';

  @override
  String get categoryBakery => 'Pães e bolos';

  @override
  String get categoryProduce => 'Frutas e verduras';

  @override
  String get categoryFrozen => 'Congelados';

  @override
  String get categoryBeverages => 'Bebidas';

  @override
  String get categoryGrains => 'Grãos, massas e farinhas';

  @override
  String get categoryCanned => 'Enlatados e conservas';

  @override
  String get categoryCondiments => 'Temperos e molhos';

  @override
  String get categorySnacks => 'Biscoitos e doces';

  @override
  String get categoryHygiene => 'Higiene e limpeza';

  @override
  String get categoryOther => 'Outros';

  @override
  String get locationPantry => 'Despensa';

  @override
  String get locationFridge => 'Geladeira';

  @override
  String get locationFreezer => 'Freezer';

  @override
  String get locationLavabo => 'Lavabo';

  @override
  String get productNameLabel => 'Nome do produto';

  @override
  String get productBrandLabel => 'Marca (opcional)';

  @override
  String get quantityLabel => 'Quantidade';

  @override
  String get priceLabel => 'Preço pago (opcional)';

  @override
  String get locationLabel => 'Onde vai guardar?';

  @override
  String get categoryLabel => 'Categoria';

  @override
  String get expiryDateLabel => 'Data de validade';

  @override
  String savedSuccess(Object productName) {
    return 'Pronto! Guardamos $productName na sua dispensa.';
  }

  @override
  String get itemRemovedUsed => 'Item registrado como consumido.';

  @override
  String get itemRemovedDiscarded => 'Item descartado.';

  @override
  String get settingsTitle => 'Configurações';

  @override
  String get settingsNotificationTime => 'Horário do lembrete diário';

  @override
  String get settingsViewModeTitle => 'Visualização da dispensa';

  @override
  String get settingsViewModeSubtitle =>
      'Escolha como os produtos aparecem na tela principal';

  @override
  String get settingsViewModeList => 'Lista detalhada (Recomendado)';

  @override
  String get settingsViewModeListDesc =>
      'Ideal para idosos: texto grande, aviso de validade em cores e dias restantes.';

  @override
  String get settingsViewModeGrid => 'Grade com fotos';

  @override
  String get settingsViewModeGridDesc =>
      'Exibe fotos grandes dos produtos em cartões lado a lado.';

  @override
  String get settingsAbout => 'Sobre o Dispensa Livre';

  @override
  String get settingsAboutDescription =>
      'Aplicativo gratuito e acessível para controle de validade e organização da despensa.';

  @override
  String get settingsCredits => 'Dados de produtos: Open Food Facts (ODbL).';

  @override
  String get searchHint => 'Buscar por nome ou categoria...';

  @override
  String get filterAllCategories => 'Todas as categorias';

  @override
  String get filterByCategory => 'Filtrar por categoria';

  @override
  String get clearCategoryFilter => 'Limpar categoria';

  @override
  String get unitSingle => 'unidade';

  @override
  String get unitPlural => 'unidades';

  @override
  String get fullnessLabel => 'Nível do produto';

  @override
  String get fullness100 => 'Cheio (Fechado)';

  @override
  String get fullness75 => 'Mais da metade';

  @override
  String get fullness50 => 'Pela metade';

  @override
  String get fullness25 => 'Menos da metade';

  @override
  String get fullness10 => 'Quase acabando';

  @override
  String get btnUpdateFullness => 'Atualizar quanto sobrou';

  @override
  String get btnUpdateExpiry => 'Atualizar validade';

  @override
  String get expiryEditTitle => 'Editar data de validade';

  @override
  String get expiryEditSubtitle => 'Quando este produto vence?';

  @override
  String get expiryNoDate => 'Este produto não tem data de validade';

  @override
  String get actionRemove => 'Remover da dispensa';

  @override
  String get confirmRemoveTitle => 'Remover produto?';

  @override
  String get confirmRemoveMessage =>
      'O produto será removido da sua dispensa ativa, mas continuará salvo no histórico.';

  @override
  String get itemRemovedSuccess => 'Produto removido da dispensa';

  @override
  String get scannerLoadingTitle => 'Iniciando a câmera...';

  @override
  String get scannerLoadingHint =>
      'Aguarde um instante enquanto preparamos a lente para você.';

  @override
  String get scannerLoadingTakingLonger =>
      'Ainda ajustando a câmera no aparelho... Quase pronto!';

  @override
  String get scannerErrorTitle => 'Câmera indisponível';

  @override
  String get scannerErrorMessage =>
      'Não foi possível inicializar a câmera. Você pode digitar os dados do produto manualmente.';

  @override
  String get btnRetry => 'Tentar novamente';

  @override
  String get scannerStateNoCodeSeen =>
      'Nenhum código no visor. Posicione a embalagem dentro da moldura.';

  @override
  String get scannerStateStabilizing =>
      'Código detectado! Mantenha a câmera firme...';

  @override
  String get scannerStateProcessing =>
      'Código lido com sucesso! Processando...';

  @override
  String get scannerStateTroubleNoCode =>
      'Ainda não vimos um código. Centralize o produto ou digite manualmente.';

  @override
  String get scannerStateTroubleUnfocused =>
      'Dificuldade para ler? Tente afastar a câmera ou ligue a lanterna.';

  @override
  String get scannerSearchingLocal =>
      'Consultando histórico da sua dispensa...';

  @override
  String get scannerSearchingOnline => 'Buscando dados no catálogo online...';

  @override
  String get scannerSearchingTitle => 'Processando produto...';

  @override
  String get scannerBarcodeLabel => 'Código:';

  @override
  String get storageDistributionTitle => 'Onde estão guardados';

  @override
  String get storageDistributionAll => 'Total';

  @override
  String get storageDistributionSubtitle =>
      'Distribuição por local de armazenamento';

  @override
  String get bulkSelect => 'Selecionar vários';

  @override
  String get bulkSelectAll => 'Selecionar todos';

  @override
  String get bulkDeselectAll => 'Desmarcar todos';

  @override
  String get bulkRemoveAction => 'Remover em lote';

  @override
  String bulkConfirmRemoveTitle(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Remover $count produtos?',
      one: 'Remover 1 produto?',
    );
    return '$_temp0';
  }

  @override
  String get bulkConfirmRemoveMessage =>
      'Os produtos selecionados serão removidos da sua dispensa ativa. Você poderá desfazer caso tenha removido por engano.';

  @override
  String bulkRemoveSuccess(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count produtos removidos da dispensa',
      one: '1 produto removido da dispensa',
    );
    return '$_temp0';
  }

  @override
  String get batchRemoveAction => 'Remover';

  @override
  String get batchRemoveSideBySide => 'Remover compra';

  @override
  String get batchConfirmRemoveTitle => 'Remover lote da dispensa?';

  @override
  String get batchConfirmRemoveMessage =>
      'Tem certeza de que deseja remover este lote da dispensa?';

  @override
  String get batchRemovedSuccess => 'Lote removido da dispensa';

  @override
  String get batchRemovalSheetTitle => 'Remover compras';

  @override
  String get batchRemovalSheetSubtitle =>
      'Marque as compras que saem da dispensa:';

  @override
  String get batchRemoveSelected => 'Remover lote(s) selecionado(s)';

  @override
  String get confirmDiscardTitle => 'Jogou fora este produto?';

  @override
  String get confirmDiscardMessage =>
      'Ele sai da sua dispensa e fica anotado como desperdício. Você pode desfazer logo depois.';

  @override
  String get btnDiscard => 'Sim, joguei fora';

  @override
  String get homeUseFirstTitle => 'Use primeiro';

  @override
  String get homeUseFirstSubtitle => 'Vencidos ou vencendo agora';

  @override
  String get homeRestTitle => 'Restante da despensa';

  @override
  String get homeAllTitle => 'Toda a despensa';

  @override
  String get homeAllGood => 'Tudo em dia por aqui';

  @override
  String get homeWhereStored => 'Onde está guardado';

  @override
  String get homeSeeAlerts => 'Ver avisos';

  @override
  String get chipCategory => 'Categoria';

  @override
  String get chipViewList => 'Lista';

  @override
  String get chipViewGrid => 'Grade';

  @override
  String get chipSelect => 'Selecionar';

  @override
  String get sortChipExpiry => 'Ordem: validade';

  @override
  String get sortChipName => 'Ordem: A–Z';

  @override
  String get sortSheetTitle => 'Ordenar a lista';

  @override
  String get sortOptionExpiry => 'Por validade: o que vence primeiro no topo';

  @override
  String get sortOptionName => 'Por nome: de A a Z';

  @override
  String get homeAzTitle => 'De A a Z';

  @override
  String get chipClearCategory => 'Limpar categoria';

  @override
  String get homeNoResultsTitle => 'Nenhum produto encontrado';

  @override
  String get homeNoResultsSubtitle =>
      'Tente outra palavra ou limpe os filtros.';

  @override
  String get homeClearFilters => 'Limpar filtros';

  @override
  String homeSelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count selecionados',
      one: '1 selecionado',
      zero: 'Nenhum selecionado',
    );
    return '$_temp0';
  }

  @override
  String get countdownExpired => 'VENCEU';

  @override
  String get countdownToday => 'HOJE';

  @override
  String get countdownTomorrow => 'AMANHÃ';

  @override
  String countdownDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'dias',
      one: 'dia',
    );
    return '$_temp0';
  }

  @override
  String get countdownNoDate => 'SEM DATA';

  @override
  String unitCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count unidades',
      one: '1 unidade',
    );
    return '$_temp0';
  }

  @override
  String batchDatesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count validades',
      one: '1 validade',
    );
    return '$_temp0';
  }

  @override
  String batchLabel(int index) {
    return 'Compra $index';
  }

  @override
  String batchSectionTitle(int count) {
    return 'Validades diferentes ($count)';
  }

  @override
  String get batchAddAnother => 'Adicionar compra';

  @override
  String get batchAddAnotherLong => 'Adicionar outra compra deste produto';

  @override
  String batchRemoveOneTitle(int index) {
    return 'Remover a compra $index?';
  }

  @override
  String batchRemoveOneMessage(String product, String quantity) {
    return '$product: $quantity. Ela sai da sua dispensa, mas você pode desfazer logo depois.';
  }

  @override
  String batchRemoveManyTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Remover $count compras?',
      one: 'Remover 1 compra?',
    );
    return '$_temp0';
  }

  @override
  String batchRemoveManyMessage(int count, String product) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count compras de \"$product\" saem da sua dispensa.',
      one: '1 compra de \"$product\" sai da sua dispensa.',
    );
    return '$_temp0 Você pode desfazer logo depois.';
  }

  @override
  String batchRemovedMany(int count, String product) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count compras de $product removidas',
      one: '1 compra de $product removida',
    );
    return '$_temp0';
  }

  @override
  String bulkRemoveButton(int count) {
    return 'Remover ($count)';
  }

  @override
  String get bulkHintTapItems => 'Toque nos produtos para marcar';

  @override
  String get bulkHintRemove => 'Remover da dispensa';

  @override
  String get bulkConfirmYesOne => 'Sim, remover';

  @override
  String get bulkConfirmYesMany => 'Sim, remover todos';

  @override
  String filteringWithin(String location) {
    return 'Filtrando em: $location';
  }

  @override
  String get allLocations => 'Todos os locais';

  @override
  String get loadError =>
      'Não foi possível carregar a dispensa. Feche e abra o app de novo.';

  @override
  String get detailTitle => 'Produto';

  @override
  String get detailNotFound => 'Este produto não está mais na sua dispensa.';

  @override
  String get detailChangePhoto => 'Trocar foto';

  @override
  String get detailExpiryTitle => 'Validade';

  @override
  String get detailChange => 'Alterar';

  @override
  String get detailQuantityTitle => 'Quantos você tem';

  @override
  String get detailWhereStored => 'Onde está guardado';

  @override
  String get detailHowMuchLeft => 'Quanto sobrou';

  @override
  String detailOpenedOn(String date) {
    return 'Aberto em $date';
  }

  @override
  String get detailPricePaid => 'Preço pago';

  @override
  String get detailAddedOn => 'Cadastrado em';

  @override
  String get detailDeleteMistake => 'Cadastrei errado: apagar';

  @override
  String get detailActionsHint => 'O que aconteceu com este produto?';

  @override
  String get decreaseQuantity => 'Diminuir quantidade';

  @override
  String get increaseQuantity => 'Aumentar quantidade';

  @override
  String quantityUpdated(String quantity) {
    return 'Quantidade: $quantity';
  }

  @override
  String usedOneRemaining(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Sobraram $count.',
      one: 'Sobrou 1.',
      zero: 'Acabou.',
    );
    return 'Pronto, usou 1. $_temp0';
  }

  @override
  String finishedDone(String product) {
    return '$product acabou e saiu da dispensa.';
  }

  @override
  String discardedDone(String product) {
    return '$product foi anotado como jogado fora.';
  }

  @override
  String get fullnessFullDesc => 'Fechado ou quase intocado';

  @override
  String get fullnessMoreThanHalfDesc => 'Usado poucas vezes';

  @override
  String get fullnessHalfDesc => 'Sobrou metade';

  @override
  String get fullnessLessThanHalfDesc => 'Abaixo da metade';

  @override
  String get fullnessAlmostEmptyDesc => 'Só um pouquinho no fundo';

  @override
  String get btnClose => 'Fechar';

  @override
  String get datePickerDay => 'Dia';

  @override
  String get datePickerMonth => 'Mês';

  @override
  String get datePickerYear => 'Ano';

  @override
  String get datePickerChoose => 'Ou toque na data da embalagem';

  @override
  String get datePickerQuickTitle => 'Atalhos';

  @override
  String get datePickerQuickHelper =>
      'Para frutas, verduras e o que não tem data impressa';

  @override
  String get datePresetWeek => '+7 dias';

  @override
  String get datePresetTwoWeeks => '+15 dias';

  @override
  String get datePresetMonth => '+1 mês';

  @override
  String get datePresetThreeMonths => '+3 meses';

  @override
  String get datePresetSixMonths => '+6 meses';

  @override
  String get datePresetNoExpiry => 'Sem validade';

  @override
  String relativeExpired(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Venceu há $days dias',
      one: 'Venceu ontem',
    );
    return '$_temp0';
  }

  @override
  String get relativeToday => 'Vence hoje';

  @override
  String get relativeTomorrow => 'Vence amanhã';

  @override
  String relativeDays(int days) {
    return 'Vence em $days dias';
  }

  @override
  String relativeMonths(int months) {
    String _temp0 = intl.Intl.pluralLogic(
      months,
      locale: localeName,
      other: 'Vence em cerca de $months meses',
      one: 'Vence em cerca de 1 mês',
    );
    return '$_temp0';
  }

  @override
  String relativeYears(int years) {
    String _temp0 = intl.Intl.pluralLogic(
      years,
      locale: localeName,
      other: 'Vence em cerca de $years anos',
      one: 'Vence em cerca de 1 ano',
    );
    return '$_temp0';
  }

  @override
  String get saveDate => 'Salvar data';

  @override
  String stepProgress(int step, int total) {
    return 'Passo $step de $total';
  }

  @override
  String get stepProductTitle => 'Qual é o produto?';

  @override
  String get stepProductSubtitle =>
      'Digite o nome. A categoria é escolhida sozinha, mas você pode trocar.';

  @override
  String get stepProductHint => 'Digite o nome do produto para continuar';

  @override
  String get stepExpiryTitle => 'Quando vence?';

  @override
  String get stepExpirySubtitle =>
      'Toque num atalho ou no mês e dia impressos na embalagem.';

  @override
  String get stepExpiryHint =>
      'Escolha a data ou toque em \"Sem validade\" para continuar';

  @override
  String get stepDetailsTitle => 'Quantos e onde?';

  @override
  String get stepDetailsSubtitle =>
      'Quantidade, onde vai guardar e, se quiser, o preço.';

  @override
  String get categorySuggested => 'Sugerida pelo nome';

  @override
  String get doneTitle => 'Pronto!';

  @override
  String doneMessage(String product) {
    return '$product foi guardado na sua dispensa.';
  }

  @override
  String get doneAddAnother => 'Adicionar outro produto';

  @override
  String get doneSameProduct => 'Mesmo produto, outra data';

  @override
  String get doneSummaryExpiry => 'Validade';

  @override
  String get doneSummaryQuantity => 'Quantidade';

  @override
  String get doneSummaryWhere => 'Onde';

  @override
  String get alertsTitle => 'Avisos';

  @override
  String get alertsGroupExpired => 'Já venceram';

  @override
  String get alertsGroupUrgent => 'Vencem hoje ou amanhã';

  @override
  String get alertsGroupAttention => 'Vencem em breve';

  @override
  String get alertsEmptyTitle => 'Nenhum aviso agora';

  @override
  String get alertsEmptyMessage =>
      'Nada vencido nem perto de vencer. Muito bem!';

  @override
  String get alertsCountExpired => 'Vencidos';

  @override
  String get alertsCountUrgent => 'Urgentes';

  @override
  String get alertsCountAttention => 'Em breve';

  @override
  String get alertsCountTotal => 'Total';

  @override
  String get scannerTorchLabel => 'Lanterna';

  @override
  String get navPantryShort => 'Dispensa';

  @override
  String get productPhotoOptional => 'Foto do produto (opcional)';

  @override
  String get photoTakeWithCamera => 'Tirar foto com a câmera';

  @override
  String get photoChooseFromGallery => 'Escolher da galeria';

  @override
  String get photoRemove => 'Remover foto';

  @override
  String get productPhotoChange => 'Trocar foto do produto';

  @override
  String get productPhotoAdd => 'Adicionar foto do produto (opcional)';

  @override
  String get productPhotoAdded => 'Foto adicionada';

  @override
  String get productConfirmTitle => 'Confirme o produto';

  @override
  String get productConfirmSubtitle => 'Verifique se os dados estão corretos.';

  @override
  String get productNameHint => 'Ex: Arroz Branco 1kg';

  @override
  String get productBrandHint => 'Ex: Camil, Tio João, Nestlé';

  @override
  String get categorySheetSubtitle =>
      'Selecione a categoria para organizar sua despensa';

  @override
  String get categoryShowAllSubtitle => 'Mostrar todos os produtos';

  @override
  String get unitNone => 'Nenhum';

  @override
  String get unitMl => 'ML';

  @override
  String get unitLiter => 'Litro';

  @override
  String get unitGrams => 'Gramas';

  @override
  String get unitKilograms => 'Quilogramas';

  @override
  String get unitOther => 'Outros (inserir valor)';

  @override
  String get quantityLabelHint => 'Ex: 330 ml, 6 latas, 1 pacote...';

  @override
  String get settingsPermissionTitle => 'Lembretes de Validade';

  @override
  String get settingsPermissionMessage =>
      'Para que o Dispensa Livre possa avisar você quando um produto estiver perto de vencer, precisamos da sua permissão para enviar avisos.';

  @override
  String get settingsPermissionLater => 'Agora não';

  @override
  String get settingsPermissionAllow => 'Permitir avisos';

  @override
  String get settingsPeriodMorning => 'Manhã';

  @override
  String get settingsPeriodAfternoon => 'Tarde';

  @override
  String get settingsPeriodEvening => 'Noite';

  @override
  String unitCommonSizes(String unit) {
    return 'Tamanhos comuns ($unit):';
  }

  @override
  String get reminderChannelName => 'Lembretes de Validade';

  @override
  String get reminderChannelDescription =>
      'Avisos diários sobre produtos perto de vencer';

  @override
  String get reminderDigestTitle => 'Aviso de validade';

  @override
  String get reminderDigestOneToday => '1 produto vence hoje:';

  @override
  String reminderDigestThisWeek(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count produtos vencem esta semana:',
      one: '1 produto vence esta semana:',
    );
    return '$_temp0';
  }

  @override
  String reminderDigestBody(String prefix, String names) {
    return '$prefix $names.';
  }

  @override
  String reminderDigestBodyWithMore(
    String prefix,
    String names,
    int remainder,
  ) {
    return '$prefix $names e mais $remainder.';
  }

  @override
  String get reminderCheckInBody =>
      'Abra o Dispensa Livre para conferir a validade dos seus produtos.';

  @override
  String get receiptEntryTitle => 'Ler nota fiscal';

  @override
  String get receiptScanHint =>
      'Aponte para o QR Code quadrado no fim da nota fiscal';

  @override
  String get receiptPasteLink => 'Colar link da nota';

  @override
  String get receiptPasteTitle => 'Colar o link da nota';

  @override
  String get receiptPasteSubtitle =>
      'Copie o endereço que aparece embaixo do QR Code ou no e-mail da compra.';

  @override
  String get receiptPasteHint => 'https://www.sefaz...';

  @override
  String get receiptPasteSubmit => 'Buscar nota';

  @override
  String get receiptPasteInvalid =>
      'Esse link não é de uma nota fiscal. Confira se copiou o endereço inteiro.';

  @override
  String get receiptNotAReceipt =>
      'Esse código não é de nota fiscal. Procure o QR Code quadrado no fim do cupom.';

  @override
  String get receiptLoadingTitle => 'Buscando sua nota…';

  @override
  String get receiptLoadingBody =>
      'Estamos pegando a lista de produtos no site da Fazenda do seu estado.';

  @override
  String get receiptErrorNetworkTitle => 'Não conseguimos abrir a nota';

  @override
  String get receiptErrorNetworkBody =>
      'Confira se a internet está ligada e tente de novo. O site da Fazenda às vezes fica fora do ar.';

  @override
  String get receiptErrorUnreadableTitle => 'Não conseguimos ler os produtos';

  @override
  String get receiptErrorUnreadableBody =>
      'O site da Fazenda mostrou esta nota de um jeito que ainda não sabemos ler. Você pode adicionar os produtos um por um.';

  @override
  String get receiptAddOneByOne => 'Adicionar um por um';

  @override
  String get receiptReviewTitle => 'Nota fiscal';

  @override
  String get receiptStoreUnknown => 'Sua compra';

  @override
  String receiptProductsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count produtos na nota',
      one: '1 produto na nota',
    );
    return '$_temp0';
  }

  @override
  String get receiptReviewHint =>
      'Desmarque o que não vai guardar. Toque para mudar.';

  @override
  String get receiptSaveShort => 'Guardar na dispensa';

  @override
  String get receiptNoExpiry => 'Sem validade';

  @override
  String get receiptSetExpiry => 'Pôr validade';

  @override
  String receiptExpiryOn(String date) {
    return 'Vence $date';
  }

  @override
  String receiptSaveButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Guardar $count produtos',
      one: 'Guardar 1 produto',
      zero: 'Nenhum produto marcado',
    );
    return '$_temp0';
  }

  @override
  String receiptSaved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Pronto! $count produtos guardados na dispensa.',
      one: 'Pronto! 1 produto guardado na dispensa.',
    );
    return '$_temp0';
  }

  @override
  String get receiptSaveError =>
      'Não conseguimos guardar os produtos. Tente de novo.';

  @override
  String get receiptEditTitle => 'Editar produto';

  @override
  String get receiptEditName => 'Nome do produto';

  @override
  String get receiptEditDone => 'Pronto';

  @override
  String receiptPrintedAs(String text) {
    return 'Na nota: $text';
  }

  @override
  String receiptIncludeLabel(String name) {
    return 'Guardar $name';
  }

  @override
  String get receiptLeaveTitle => 'Sair sem guardar?';

  @override
  String get receiptLeaveMessage =>
      'Os produtos desta nota ainda não foram guardados na dispensa.';

  @override
  String get receiptLeaveConfirm => 'Sair sem guardar';

  @override
  String get receiptLookingUp => 'Buscando nomes e fotos…';
}
