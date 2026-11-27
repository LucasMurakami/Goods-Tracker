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
  String get btnScanExpiry => 'Escanear validade';

  @override
  String get btnAddAnother => 'Adicionar outro';

  @override
  String get btnViewPantry => 'Ver minha dispensa';

  @override
  String get actionUsedOne => 'Usei 1';

  @override
  String get actionFinished => 'Acabou';

  @override
  String get actionDiscarded => 'Descartar';

  @override
  String get actionUndo => 'Desfazer';

  @override
  String get confirmDiscardTitle => 'Descartar produto?';

  @override
  String get confirmDiscardMessage =>
      'Tem certeza de que deseja descartar este produto? Ele será movido para o histórico de descarte.';

  @override
  String get btnDiscard => 'Sim, descartar';

  @override
  String get scannerTorchOn => 'Ligar lanterna';

  @override
  String get scannerTorchOff => 'Desligar lanterna';

  @override
  String get scannerHintBarcode => 'Aponte a câmera para o código de barras';

  @override
  String get scannerHintExpiry => 'Aponte para a data de validade (VAL)';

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
  String get batchRemoveAction => 'Remover lote';

  @override
  String get batchRemoveSideBySide => 'Remover lote';

  @override
  String get batchConfirmRemoveTitle => 'Remover lote da dispensa?';

  @override
  String get batchConfirmRemoveMessage =>
      'Tem certeza de que deseja remover este lote da dispensa?';

  @override
  String get batchRemovedSuccess => 'Lote removido da dispensa';

  @override
  String get batchRemovalSheetTitle => 'Remover lote(s) do produto';

  @override
  String get batchRemovalSheetSubtitle =>
      'Selecione o(s) lote(s) que deseja remover da dispensa:';

  @override
  String get batchRemoveSelected => 'Remover lote(s) selecionado(s)';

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
}
