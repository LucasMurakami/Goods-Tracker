import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_pt.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('pt')];

  /// Título principal do aplicativo
  ///
  /// In pt, this message translates to:
  /// **'Despensa Livre'**
  String get appTitle;

  /// No description provided for @navPantry.
  ///
  /// In pt, this message translates to:
  /// **'Minha Despensa'**
  String get navPantry;

  /// No description provided for @navAdd.
  ///
  /// In pt, this message translates to:
  /// **'Adicionar'**
  String get navAdd;

  /// No description provided for @navAlerts.
  ///
  /// In pt, this message translates to:
  /// **'Avisos'**
  String get navAlerts;

  /// No description provided for @navSettings.
  ///
  /// In pt, this message translates to:
  /// **'Configurações'**
  String get navSettings;

  /// No description provided for @pantryEmptyTitle.
  ///
  /// In pt, this message translates to:
  /// **'Sua despensa está vazia'**
  String get pantryEmptyTitle;

  /// No description provided for @pantryEmptySubtitle.
  ///
  /// In pt, this message translates to:
  /// **'Toque no botão abaixo para adicionar seu primeiro produto.'**
  String get pantryEmptySubtitle;

  /// No description provided for @addFirstProduct.
  ///
  /// In pt, this message translates to:
  /// **'Adicionar primeiro produto'**
  String get addFirstProduct;

  /// No description provided for @summaryTotal.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{1 produto} other{{count} produtos}}'**
  String summaryTotal(num count);

  /// No description provided for @summaryExpiringSoon.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{1 vence logo} other{{count} vencem logo}}'**
  String summaryExpiringSoon(num count);

  /// No description provided for @summaryExpired.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{1 vencido} other{{count} vencidos}}'**
  String summaryExpired(num count);

  /// No description provided for @filterAll.
  ///
  /// In pt, this message translates to:
  /// **'Todos'**
  String get filterAll;

  /// No description provided for @filterPantry.
  ///
  /// In pt, this message translates to:
  /// **'Despensa'**
  String get filterPantry;

  /// No description provided for @filterFridge.
  ///
  /// In pt, this message translates to:
  /// **'Geladeira'**
  String get filterFridge;

  /// No description provided for @filterFreezer.
  ///
  /// In pt, this message translates to:
  /// **'Freezer'**
  String get filterFreezer;

  /// No description provided for @filterLavabo.
  ///
  /// In pt, this message translates to:
  /// **'Lavabo'**
  String get filterLavabo;

  /// No description provided for @statusOk.
  ///
  /// In pt, this message translates to:
  /// **'Tudo certo'**
  String get statusOk;

  /// No description provided for @statusAttention.
  ///
  /// In pt, this message translates to:
  /// **'Atenção'**
  String get statusAttention;

  /// No description provided for @statusUrgent.
  ///
  /// In pt, this message translates to:
  /// **'Vence amanhã / hoje'**
  String get statusUrgent;

  /// No description provided for @statusExpired.
  ///
  /// In pt, this message translates to:
  /// **'Vencido'**
  String get statusExpired;

  /// No description provided for @statusExpiresInDays.
  ///
  /// In pt, this message translates to:
  /// **'{days, plural, =1{Vence em 1 dia} other{Vence em {days} dias}}'**
  String statusExpiresInDays(num days);

  /// No description provided for @statusExpiredDaysAgo.
  ///
  /// In pt, this message translates to:
  /// **'{days, plural, =1{Venceu ontem} other{Venceu há {days} dias}}'**
  String statusExpiredDaysAgo(num days);

  /// No description provided for @statusExpiresToday.
  ///
  /// In pt, this message translates to:
  /// **'Vence hoje'**
  String get statusExpiresToday;

  /// No description provided for @statusExpiresTomorrow.
  ///
  /// In pt, this message translates to:
  /// **'Vence amanhã'**
  String get statusExpiresTomorrow;

  /// No description provided for @statusNoDate.
  ///
  /// In pt, this message translates to:
  /// **'Sem data de validade'**
  String get statusNoDate;

  /// No description provided for @btnConfirm.
  ///
  /// In pt, this message translates to:
  /// **'Sim, é esse'**
  String get btnConfirm;

  /// No description provided for @btnCorrect.
  ///
  /// In pt, this message translates to:
  /// **'Corrigir'**
  String get btnCorrect;

  /// No description provided for @btnContinue.
  ///
  /// In pt, this message translates to:
  /// **'Continuar'**
  String get btnContinue;

  /// No description provided for @btnBack.
  ///
  /// In pt, this message translates to:
  /// **'Voltar'**
  String get btnBack;

  /// No description provided for @btnSave.
  ///
  /// In pt, this message translates to:
  /// **'Salvar'**
  String get btnSave;

  /// No description provided for @btnCancel.
  ///
  /// In pt, this message translates to:
  /// **'Cancelar'**
  String get btnCancel;

  /// No description provided for @btnManualInput.
  ///
  /// In pt, this message translates to:
  /// **'Digitar manualmente'**
  String get btnManualInput;

  /// No description provided for @btnScanBarcode.
  ///
  /// In pt, this message translates to:
  /// **'Escanear código de barras'**
  String get btnScanBarcode;

  /// No description provided for @btnAddAnother.
  ///
  /// In pt, this message translates to:
  /// **'Adicionar outro'**
  String get btnAddAnother;

  /// No description provided for @btnViewPantry.
  ///
  /// In pt, this message translates to:
  /// **'Ver minha despensa'**
  String get btnViewPantry;

  /// No description provided for @actionUsedOne.
  ///
  /// In pt, this message translates to:
  /// **'Usei 1'**
  String get actionUsedOne;

  /// No description provided for @actionFinished.
  ///
  /// In pt, this message translates to:
  /// **'Acabou'**
  String get actionFinished;

  /// No description provided for @actionDiscarded.
  ///
  /// In pt, this message translates to:
  /// **'Joguei fora'**
  String get actionDiscarded;

  /// No description provided for @actionUndo.
  ///
  /// In pt, this message translates to:
  /// **'Desfazer'**
  String get actionUndo;

  /// No description provided for @scannerTorchOn.
  ///
  /// In pt, this message translates to:
  /// **'Ligar lanterna'**
  String get scannerTorchOn;

  /// No description provided for @scannerTorchOff.
  ///
  /// In pt, this message translates to:
  /// **'Desligar lanterna'**
  String get scannerTorchOff;

  /// No description provided for @scannerHintBarcode.
  ///
  /// In pt, this message translates to:
  /// **'Aponte a câmera para o código de barras'**
  String get scannerHintBarcode;

  /// No description provided for @scannerNeedMoreLight.
  ///
  /// In pt, this message translates to:
  /// **'Ambiente escuro. Ligue a lanterna.'**
  String get scannerNeedMoreLight;

  /// No description provided for @scannerMoveCloser.
  ///
  /// In pt, this message translates to:
  /// **'Aproxime um pouco mais a câmera.'**
  String get scannerMoveCloser;

  /// No description provided for @scannerHoldSteady.
  ///
  /// In pt, this message translates to:
  /// **'Segure firme a câmera.'**
  String get scannerHoldSteady;

  /// No description provided for @scannerNotFound.
  ///
  /// In pt, this message translates to:
  /// **'Não conseguimos ler automaticamente.'**
  String get scannerNotFound;

  /// No description provided for @categoryDairy.
  ///
  /// In pt, this message translates to:
  /// **'Laticínios e ovos'**
  String get categoryDairy;

  /// No description provided for @categoryMeat.
  ///
  /// In pt, this message translates to:
  /// **'Carnes e peixes'**
  String get categoryMeat;

  /// No description provided for @categoryBakery.
  ///
  /// In pt, this message translates to:
  /// **'Pães e bolos'**
  String get categoryBakery;

  /// No description provided for @categoryProduce.
  ///
  /// In pt, this message translates to:
  /// **'Frutas e verduras'**
  String get categoryProduce;

  /// No description provided for @categoryFrozen.
  ///
  /// In pt, this message translates to:
  /// **'Congelados'**
  String get categoryFrozen;

  /// No description provided for @categoryBeverages.
  ///
  /// In pt, this message translates to:
  /// **'Bebidas'**
  String get categoryBeverages;

  /// No description provided for @categoryGrains.
  ///
  /// In pt, this message translates to:
  /// **'Grãos, massas e farinhas'**
  String get categoryGrains;

  /// No description provided for @categoryCanned.
  ///
  /// In pt, this message translates to:
  /// **'Enlatados e conservas'**
  String get categoryCanned;

  /// No description provided for @categoryCondiments.
  ///
  /// In pt, this message translates to:
  /// **'Temperos e molhos'**
  String get categoryCondiments;

  /// No description provided for @categorySnacks.
  ///
  /// In pt, this message translates to:
  /// **'Biscoitos e doces'**
  String get categorySnacks;

  /// No description provided for @categoryHygiene.
  ///
  /// In pt, this message translates to:
  /// **'Higiene e limpeza'**
  String get categoryHygiene;

  /// No description provided for @categoryOther.
  ///
  /// In pt, this message translates to:
  /// **'Outros'**
  String get categoryOther;

  /// No description provided for @locationPantry.
  ///
  /// In pt, this message translates to:
  /// **'Despensa'**
  String get locationPantry;

  /// No description provided for @locationFridge.
  ///
  /// In pt, this message translates to:
  /// **'Geladeira'**
  String get locationFridge;

  /// No description provided for @locationFreezer.
  ///
  /// In pt, this message translates to:
  /// **'Freezer'**
  String get locationFreezer;

  /// No description provided for @locationLavabo.
  ///
  /// In pt, this message translates to:
  /// **'Lavabo'**
  String get locationLavabo;

  /// No description provided for @productNameLabel.
  ///
  /// In pt, this message translates to:
  /// **'Nome do produto'**
  String get productNameLabel;

  /// No description provided for @productBrandLabel.
  ///
  /// In pt, this message translates to:
  /// **'Marca (opcional)'**
  String get productBrandLabel;

  /// No description provided for @quantityLabel.
  ///
  /// In pt, this message translates to:
  /// **'Quantidade'**
  String get quantityLabel;

  /// No description provided for @priceLabel.
  ///
  /// In pt, this message translates to:
  /// **'Preço pago (opcional)'**
  String get priceLabel;

  /// No description provided for @locationLabel.
  ///
  /// In pt, this message translates to:
  /// **'Onde vai guardar?'**
  String get locationLabel;

  /// No description provided for @categoryLabel.
  ///
  /// In pt, this message translates to:
  /// **'Categoria'**
  String get categoryLabel;

  /// No description provided for @expiryDateLabel.
  ///
  /// In pt, this message translates to:
  /// **'Data de validade'**
  String get expiryDateLabel;

  /// No description provided for @savedSuccess.
  ///
  /// In pt, this message translates to:
  /// **'Pronto! Guardamos {productName} na sua despensa.'**
  String savedSuccess(Object productName);

  /// No description provided for @itemRemovedUsed.
  ///
  /// In pt, this message translates to:
  /// **'Item registrado como consumido.'**
  String get itemRemovedUsed;

  /// No description provided for @itemRemovedDiscarded.
  ///
  /// In pt, this message translates to:
  /// **'Item descartado.'**
  String get itemRemovedDiscarded;

  /// No description provided for @settingsTitle.
  ///
  /// In pt, this message translates to:
  /// **'Configurações'**
  String get settingsTitle;

  /// No description provided for @settingsNotificationTime.
  ///
  /// In pt, this message translates to:
  /// **'Horário do lembrete diário'**
  String get settingsNotificationTime;

  /// No description provided for @settingsViewModeTitle.
  ///
  /// In pt, this message translates to:
  /// **'Visualização da despensa'**
  String get settingsViewModeTitle;

  /// No description provided for @settingsViewModeSubtitle.
  ///
  /// In pt, this message translates to:
  /// **'Escolha como os produtos aparecem na tela principal'**
  String get settingsViewModeSubtitle;

  /// No description provided for @settingsViewModeList.
  ///
  /// In pt, this message translates to:
  /// **'Lista detalhada (Recomendado)'**
  String get settingsViewModeList;

  /// No description provided for @settingsViewModeListDesc.
  ///
  /// In pt, this message translates to:
  /// **'Ideal para idosos: texto grande, aviso de validade em cores e dias restantes.'**
  String get settingsViewModeListDesc;

  /// No description provided for @settingsViewModeGrid.
  ///
  /// In pt, this message translates to:
  /// **'Grade com fotos'**
  String get settingsViewModeGrid;

  /// No description provided for @settingsViewModeGridDesc.
  ///
  /// In pt, this message translates to:
  /// **'Exibe fotos grandes dos produtos em cartões lado a lado.'**
  String get settingsViewModeGridDesc;

  /// No description provided for @settingsAbout.
  ///
  /// In pt, this message translates to:
  /// **'Sobre o Despensa Livre'**
  String get settingsAbout;

  /// No description provided for @settingsAboutDescription.
  ///
  /// In pt, this message translates to:
  /// **'Aplicativo gratuito e acessível para controle de validade e organização da despensa.'**
  String get settingsAboutDescription;

  /// No description provided for @settingsCredits.
  ///
  /// In pt, this message translates to:
  /// **'Dados de produtos: Open Food Facts (ODbL).'**
  String get settingsCredits;

  /// No description provided for @searchHint.
  ///
  /// In pt, this message translates to:
  /// **'Buscar por nome ou categoria...'**
  String get searchHint;

  /// No description provided for @filterAllCategories.
  ///
  /// In pt, this message translates to:
  /// **'Todas as categorias'**
  String get filterAllCategories;

  /// No description provided for @filterByCategory.
  ///
  /// In pt, this message translates to:
  /// **'Filtrar por categoria'**
  String get filterByCategory;

  /// No description provided for @clearCategoryFilter.
  ///
  /// In pt, this message translates to:
  /// **'Limpar categoria'**
  String get clearCategoryFilter;

  /// No description provided for @unitSingle.
  ///
  /// In pt, this message translates to:
  /// **'unidade'**
  String get unitSingle;

  /// No description provided for @unitPlural.
  ///
  /// In pt, this message translates to:
  /// **'unidades'**
  String get unitPlural;

  /// No description provided for @fullnessLabel.
  ///
  /// In pt, this message translates to:
  /// **'Nível do produto'**
  String get fullnessLabel;

  /// No description provided for @fullness100.
  ///
  /// In pt, this message translates to:
  /// **'Cheio (Fechado)'**
  String get fullness100;

  /// No description provided for @fullness75.
  ///
  /// In pt, this message translates to:
  /// **'Mais da metade'**
  String get fullness75;

  /// No description provided for @fullness50.
  ///
  /// In pt, this message translates to:
  /// **'Pela metade'**
  String get fullness50;

  /// No description provided for @fullness25.
  ///
  /// In pt, this message translates to:
  /// **'Menos da metade'**
  String get fullness25;

  /// No description provided for @fullness10.
  ///
  /// In pt, this message translates to:
  /// **'Quase acabando'**
  String get fullness10;

  /// No description provided for @btnUpdateFullness.
  ///
  /// In pt, this message translates to:
  /// **'Atualizar quanto sobrou'**
  String get btnUpdateFullness;

  /// No description provided for @btnUpdateExpiry.
  ///
  /// In pt, this message translates to:
  /// **'Atualizar validade'**
  String get btnUpdateExpiry;

  /// No description provided for @expiryEditTitle.
  ///
  /// In pt, this message translates to:
  /// **'Editar data de validade'**
  String get expiryEditTitle;

  /// No description provided for @expiryEditSubtitle.
  ///
  /// In pt, this message translates to:
  /// **'Quando este produto vence?'**
  String get expiryEditSubtitle;

  /// No description provided for @expiryNoDate.
  ///
  /// In pt, this message translates to:
  /// **'Este produto não tem data de validade'**
  String get expiryNoDate;

  /// No description provided for @actionRemove.
  ///
  /// In pt, this message translates to:
  /// **'Remover da despensa'**
  String get actionRemove;

  /// No description provided for @confirmRemoveTitle.
  ///
  /// In pt, this message translates to:
  /// **'Remover produto?'**
  String get confirmRemoveTitle;

  /// No description provided for @confirmRemoveMessage.
  ///
  /// In pt, this message translates to:
  /// **'O produto será removido da sua despensa ativa, mas continuará salvo no histórico.'**
  String get confirmRemoveMessage;

  /// No description provided for @itemRemovedSuccess.
  ///
  /// In pt, this message translates to:
  /// **'Produto removido da despensa'**
  String get itemRemovedSuccess;

  /// No description provided for @scannerLoadingTitle.
  ///
  /// In pt, this message translates to:
  /// **'Iniciando a câmera...'**
  String get scannerLoadingTitle;

  /// No description provided for @scannerLoadingHint.
  ///
  /// In pt, this message translates to:
  /// **'Aguarde um instante enquanto preparamos a lente para você.'**
  String get scannerLoadingHint;

  /// No description provided for @scannerLoadingTakingLonger.
  ///
  /// In pt, this message translates to:
  /// **'Ainda ajustando a câmera no aparelho... Quase pronto!'**
  String get scannerLoadingTakingLonger;

  /// No description provided for @scannerErrorTitle.
  ///
  /// In pt, this message translates to:
  /// **'Câmera indisponível'**
  String get scannerErrorTitle;

  /// No description provided for @scannerErrorMessage.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível inicializar a câmera. Você pode digitar os dados do produto manualmente.'**
  String get scannerErrorMessage;

  /// No description provided for @btnRetry.
  ///
  /// In pt, this message translates to:
  /// **'Tentar novamente'**
  String get btnRetry;

  /// No description provided for @scannerStateNoCodeSeen.
  ///
  /// In pt, this message translates to:
  /// **'Nenhum código no visor. Posicione a embalagem dentro da moldura.'**
  String get scannerStateNoCodeSeen;

  /// No description provided for @scannerStateStabilizing.
  ///
  /// In pt, this message translates to:
  /// **'Código detectado! Mantenha a câmera firme...'**
  String get scannerStateStabilizing;

  /// No description provided for @scannerStateProcessing.
  ///
  /// In pt, this message translates to:
  /// **'Código lido com sucesso! Processando...'**
  String get scannerStateProcessing;

  /// No description provided for @scannerStateTroubleNoCode.
  ///
  /// In pt, this message translates to:
  /// **'Ainda não vimos um código. Centralize o produto ou digite manualmente.'**
  String get scannerStateTroubleNoCode;

  /// No description provided for @scannerStateTroubleUnfocused.
  ///
  /// In pt, this message translates to:
  /// **'Dificuldade para ler? Tente afastar a câmera ou ligue a lanterna.'**
  String get scannerStateTroubleUnfocused;

  /// No description provided for @scannerSearchingLocal.
  ///
  /// In pt, this message translates to:
  /// **'Consultando histórico da sua despensa...'**
  String get scannerSearchingLocal;

  /// No description provided for @scannerSearchingOnline.
  ///
  /// In pt, this message translates to:
  /// **'Buscando dados no catálogo online...'**
  String get scannerSearchingOnline;

  /// No description provided for @scannerSearchingTitle.
  ///
  /// In pt, this message translates to:
  /// **'Processando produto...'**
  String get scannerSearchingTitle;

  /// No description provided for @scannerBarcodeLabel.
  ///
  /// In pt, this message translates to:
  /// **'Código:'**
  String get scannerBarcodeLabel;

  /// No description provided for @storageDistributionTitle.
  ///
  /// In pt, this message translates to:
  /// **'Onde estão guardados'**
  String get storageDistributionTitle;

  /// No description provided for @storageDistributionAll.
  ///
  /// In pt, this message translates to:
  /// **'Total'**
  String get storageDistributionAll;

  /// No description provided for @storageDistributionSubtitle.
  ///
  /// In pt, this message translates to:
  /// **'Distribuição por local de armazenamento'**
  String get storageDistributionSubtitle;

  /// No description provided for @bulkSelect.
  ///
  /// In pt, this message translates to:
  /// **'Selecionar vários'**
  String get bulkSelect;

  /// No description provided for @bulkSelectAll.
  ///
  /// In pt, this message translates to:
  /// **'Selecionar todos'**
  String get bulkSelectAll;

  /// No description provided for @bulkDeselectAll.
  ///
  /// In pt, this message translates to:
  /// **'Desmarcar todos'**
  String get bulkDeselectAll;

  /// No description provided for @bulkRemoveAction.
  ///
  /// In pt, this message translates to:
  /// **'Remover em lote'**
  String get bulkRemoveAction;

  /// No description provided for @bulkConfirmRemoveTitle.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{Remover 1 produto?} other{Remover {count} produtos?}}'**
  String bulkConfirmRemoveTitle(num count);

  /// No description provided for @bulkConfirmRemoveMessage.
  ///
  /// In pt, this message translates to:
  /// **'Os produtos selecionados serão removidos da sua despensa ativa. Você poderá desfazer caso tenha removido por engano.'**
  String get bulkConfirmRemoveMessage;

  /// No description provided for @bulkRemoveSuccess.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{1 produto removido da despensa} other{{count} produtos removidos da despensa}}'**
  String bulkRemoveSuccess(num count);

  /// No description provided for @batchRemoveAction.
  ///
  /// In pt, this message translates to:
  /// **'Remover'**
  String get batchRemoveAction;

  /// No description provided for @batchRemoveSideBySide.
  ///
  /// In pt, this message translates to:
  /// **'Remover compra'**
  String get batchRemoveSideBySide;

  /// No description provided for @batchConfirmRemoveTitle.
  ///
  /// In pt, this message translates to:
  /// **'Remover lote da despensa?'**
  String get batchConfirmRemoveTitle;

  /// No description provided for @batchConfirmRemoveMessage.
  ///
  /// In pt, this message translates to:
  /// **'Tem certeza de que deseja remover este lote da despensa?'**
  String get batchConfirmRemoveMessage;

  /// No description provided for @batchRemovedSuccess.
  ///
  /// In pt, this message translates to:
  /// **'Lote removido da despensa'**
  String get batchRemovedSuccess;

  /// No description provided for @batchRemovalSheetTitle.
  ///
  /// In pt, this message translates to:
  /// **'Remover compras'**
  String get batchRemovalSheetTitle;

  /// No description provided for @batchRemovalSheetSubtitle.
  ///
  /// In pt, this message translates to:
  /// **'Marque as compras que saem da despensa:'**
  String get batchRemovalSheetSubtitle;

  /// No description provided for @batchRemoveSelected.
  ///
  /// In pt, this message translates to:
  /// **'Remover lote(s) selecionado(s)'**
  String get batchRemoveSelected;

  /// No description provided for @confirmDiscardTitle.
  ///
  /// In pt, this message translates to:
  /// **'Jogou fora este produto?'**
  String get confirmDiscardTitle;

  /// No description provided for @confirmDiscardMessage.
  ///
  /// In pt, this message translates to:
  /// **'Ele sai da sua despensa e fica anotado como desperdício. Você pode desfazer logo depois.'**
  String get confirmDiscardMessage;

  /// No description provided for @btnDiscard.
  ///
  /// In pt, this message translates to:
  /// **'Sim, joguei fora'**
  String get btnDiscard;

  /// No description provided for @homeUseFirstTitle.
  ///
  /// In pt, this message translates to:
  /// **'Use primeiro'**
  String get homeUseFirstTitle;

  /// No description provided for @homeUseFirstSubtitle.
  ///
  /// In pt, this message translates to:
  /// **'Vencidos ou vencendo agora'**
  String get homeUseFirstSubtitle;

  /// No description provided for @homeRestTitle.
  ///
  /// In pt, this message translates to:
  /// **'Restante da despensa'**
  String get homeRestTitle;

  /// No description provided for @homeAllTitle.
  ///
  /// In pt, this message translates to:
  /// **'Toda a despensa'**
  String get homeAllTitle;

  /// No description provided for @homeAllGood.
  ///
  /// In pt, this message translates to:
  /// **'Tudo em dia por aqui'**
  String get homeAllGood;

  /// No description provided for @homeWhereStored.
  ///
  /// In pt, this message translates to:
  /// **'Onde está guardado'**
  String get homeWhereStored;

  /// No description provided for @homeSeeAlerts.
  ///
  /// In pt, this message translates to:
  /// **'Ver avisos'**
  String get homeSeeAlerts;

  /// No description provided for @chipCategory.
  ///
  /// In pt, this message translates to:
  /// **'Categoria'**
  String get chipCategory;

  /// No description provided for @chipViewList.
  ///
  /// In pt, this message translates to:
  /// **'Lista'**
  String get chipViewList;

  /// No description provided for @chipViewGrid.
  ///
  /// In pt, this message translates to:
  /// **'Grade'**
  String get chipViewGrid;

  /// No description provided for @chipSelect.
  ///
  /// In pt, this message translates to:
  /// **'Selecionar'**
  String get chipSelect;

  /// No description provided for @sortChipExpiry.
  ///
  /// In pt, this message translates to:
  /// **'Ordem: validade'**
  String get sortChipExpiry;

  /// No description provided for @sortChipName.
  ///
  /// In pt, this message translates to:
  /// **'Ordem: A–Z'**
  String get sortChipName;

  /// No description provided for @sortSheetTitle.
  ///
  /// In pt, this message translates to:
  /// **'Ordenar a lista'**
  String get sortSheetTitle;

  /// No description provided for @sortOptionExpiry.
  ///
  /// In pt, this message translates to:
  /// **'Por validade: o que vence primeiro no topo'**
  String get sortOptionExpiry;

  /// No description provided for @sortOptionName.
  ///
  /// In pt, this message translates to:
  /// **'Por nome: de A a Z'**
  String get sortOptionName;

  /// No description provided for @homeAzTitle.
  ///
  /// In pt, this message translates to:
  /// **'De A a Z'**
  String get homeAzTitle;

  /// No description provided for @chipClearCategory.
  ///
  /// In pt, this message translates to:
  /// **'Limpar categoria'**
  String get chipClearCategory;

  /// No description provided for @homeNoResultsTitle.
  ///
  /// In pt, this message translates to:
  /// **'Nenhum produto encontrado'**
  String get homeNoResultsTitle;

  /// No description provided for @homeNoResultsSubtitle.
  ///
  /// In pt, this message translates to:
  /// **'Tente outra palavra ou limpe os filtros.'**
  String get homeNoResultsSubtitle;

  /// No description provided for @homeClearFilters.
  ///
  /// In pt, this message translates to:
  /// **'Limpar filtros'**
  String get homeClearFilters;

  /// No description provided for @homeSelectedCount.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =0{Nenhum selecionado} =1{1 selecionado} other{{count} selecionados}}'**
  String homeSelectedCount(int count);

  /// No description provided for @countdownExpired.
  ///
  /// In pt, this message translates to:
  /// **'VENCEU'**
  String get countdownExpired;

  /// No description provided for @countdownToday.
  ///
  /// In pt, this message translates to:
  /// **'HOJE'**
  String get countdownToday;

  /// No description provided for @countdownTomorrow.
  ///
  /// In pt, this message translates to:
  /// **'AMANHÃ'**
  String get countdownTomorrow;

  /// No description provided for @countdownDays.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{dia} other{dias}}'**
  String countdownDays(int count);

  /// No description provided for @countdownNoDate.
  ///
  /// In pt, this message translates to:
  /// **'SEM DATA'**
  String get countdownNoDate;

  /// No description provided for @unitCount.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{1 unidade} other{{count} unidades}}'**
  String unitCount(int count);

  /// No description provided for @batchDatesCount.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{1 validade} other{{count} validades}}'**
  String batchDatesCount(int count);

  /// No description provided for @batchLabel.
  ///
  /// In pt, this message translates to:
  /// **'Compra {index}'**
  String batchLabel(int index);

  /// No description provided for @batchSectionTitle.
  ///
  /// In pt, this message translates to:
  /// **'Validades diferentes ({count})'**
  String batchSectionTitle(int count);

  /// No description provided for @batchAddAnother.
  ///
  /// In pt, this message translates to:
  /// **'Adicionar compra'**
  String get batchAddAnother;

  /// No description provided for @batchAddAnotherLong.
  ///
  /// In pt, this message translates to:
  /// **'Adicionar outra compra deste produto'**
  String get batchAddAnotherLong;

  /// No description provided for @batchRemoveOneTitle.
  ///
  /// In pt, this message translates to:
  /// **'Remover a compra {index}?'**
  String batchRemoveOneTitle(int index);

  /// No description provided for @batchRemoveOneMessage.
  ///
  /// In pt, this message translates to:
  /// **'{product}: {quantity}. Ela sai da sua despensa, mas você pode desfazer logo depois.'**
  String batchRemoveOneMessage(String product, String quantity);

  /// No description provided for @batchRemoveManyTitle.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{Remover 1 compra?} other{Remover {count} compras?}}'**
  String batchRemoveManyTitle(int count);

  /// No description provided for @batchRemoveManyMessage.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{1 compra de \"{product}\" sai da sua despensa.} other{{count} compras de \"{product}\" saem da sua despensa.}} Você pode desfazer logo depois.'**
  String batchRemoveManyMessage(int count, String product);

  /// No description provided for @batchRemovedMany.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{1 compra de {product} removida} other{{count} compras de {product} removidas}}'**
  String batchRemovedMany(int count, String product);

  /// No description provided for @bulkRemoveButton.
  ///
  /// In pt, this message translates to:
  /// **'Remover ({count})'**
  String bulkRemoveButton(int count);

  /// No description provided for @bulkHintTapItems.
  ///
  /// In pt, this message translates to:
  /// **'Toque nos produtos para marcar'**
  String get bulkHintTapItems;

  /// No description provided for @bulkHintRemove.
  ///
  /// In pt, this message translates to:
  /// **'Remover da despensa'**
  String get bulkHintRemove;

  /// No description provided for @bulkConfirmYesOne.
  ///
  /// In pt, this message translates to:
  /// **'Sim, remover'**
  String get bulkConfirmYesOne;

  /// No description provided for @bulkConfirmYesMany.
  ///
  /// In pt, this message translates to:
  /// **'Sim, remover todos'**
  String get bulkConfirmYesMany;

  /// No description provided for @filteringWithin.
  ///
  /// In pt, this message translates to:
  /// **'Filtrando em: {location}'**
  String filteringWithin(String location);

  /// No description provided for @allLocations.
  ///
  /// In pt, this message translates to:
  /// **'Todos os locais'**
  String get allLocations;

  /// No description provided for @loadError.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível carregar a despensa. Feche e abra o app de novo.'**
  String get loadError;

  /// No description provided for @detailTitle.
  ///
  /// In pt, this message translates to:
  /// **'Produto'**
  String get detailTitle;

  /// No description provided for @detailNotFound.
  ///
  /// In pt, this message translates to:
  /// **'Este produto não está mais na sua despensa.'**
  String get detailNotFound;

  /// No description provided for @detailChangePhoto.
  ///
  /// In pt, this message translates to:
  /// **'Trocar foto'**
  String get detailChangePhoto;

  /// No description provided for @detailExpiryTitle.
  ///
  /// In pt, this message translates to:
  /// **'Validade'**
  String get detailExpiryTitle;

  /// No description provided for @detailChange.
  ///
  /// In pt, this message translates to:
  /// **'Alterar'**
  String get detailChange;

  /// No description provided for @detailQuantityTitle.
  ///
  /// In pt, this message translates to:
  /// **'Quantos você tem'**
  String get detailQuantityTitle;

  /// No description provided for @detailWhereStored.
  ///
  /// In pt, this message translates to:
  /// **'Onde está guardado'**
  String get detailWhereStored;

  /// No description provided for @detailHowMuchLeft.
  ///
  /// In pt, this message translates to:
  /// **'Quanto sobrou'**
  String get detailHowMuchLeft;

  /// No description provided for @detailOpenedOn.
  ///
  /// In pt, this message translates to:
  /// **'Aberto em {date}'**
  String detailOpenedOn(String date);

  /// No description provided for @detailPricePaid.
  ///
  /// In pt, this message translates to:
  /// **'Preço pago'**
  String get detailPricePaid;

  /// No description provided for @detailAddedOn.
  ///
  /// In pt, this message translates to:
  /// **'Cadastrado em'**
  String get detailAddedOn;

  /// No description provided for @detailDeleteMistake.
  ///
  /// In pt, this message translates to:
  /// **'Cadastrei errado: apagar'**
  String get detailDeleteMistake;

  /// No description provided for @detailActionsHint.
  ///
  /// In pt, this message translates to:
  /// **'O que aconteceu com este produto?'**
  String get detailActionsHint;

  /// No description provided for @decreaseQuantity.
  ///
  /// In pt, this message translates to:
  /// **'Diminuir quantidade'**
  String get decreaseQuantity;

  /// No description provided for @increaseQuantity.
  ///
  /// In pt, this message translates to:
  /// **'Aumentar quantidade'**
  String get increaseQuantity;

  /// No description provided for @quantityUpdated.
  ///
  /// In pt, this message translates to:
  /// **'Quantidade: {quantity}'**
  String quantityUpdated(String quantity);

  /// No description provided for @usedOneRemaining.
  ///
  /// In pt, this message translates to:
  /// **'Pronto, usou 1. {count, plural, =0{Acabou.} =1{Sobrou 1.} other{Sobraram {count}.}}'**
  String usedOneRemaining(int count);

  /// No description provided for @finishedDone.
  ///
  /// In pt, this message translates to:
  /// **'{product} acabou e saiu da despensa.'**
  String finishedDone(String product);

  /// No description provided for @discardedDone.
  ///
  /// In pt, this message translates to:
  /// **'{product} foi anotado como jogado fora.'**
  String discardedDone(String product);

  /// No description provided for @fullnessFullDesc.
  ///
  /// In pt, this message translates to:
  /// **'Fechado ou quase intocado'**
  String get fullnessFullDesc;

  /// No description provided for @fullnessMoreThanHalfDesc.
  ///
  /// In pt, this message translates to:
  /// **'Usado poucas vezes'**
  String get fullnessMoreThanHalfDesc;

  /// No description provided for @fullnessHalfDesc.
  ///
  /// In pt, this message translates to:
  /// **'Sobrou metade'**
  String get fullnessHalfDesc;

  /// No description provided for @fullnessLessThanHalfDesc.
  ///
  /// In pt, this message translates to:
  /// **'Abaixo da metade'**
  String get fullnessLessThanHalfDesc;

  /// No description provided for @fullnessAlmostEmptyDesc.
  ///
  /// In pt, this message translates to:
  /// **'Só um pouquinho no fundo'**
  String get fullnessAlmostEmptyDesc;

  /// No description provided for @btnClose.
  ///
  /// In pt, this message translates to:
  /// **'Fechar'**
  String get btnClose;

  /// No description provided for @datePickerDay.
  ///
  /// In pt, this message translates to:
  /// **'Dia'**
  String get datePickerDay;

  /// No description provided for @datePickerMonth.
  ///
  /// In pt, this message translates to:
  /// **'Mês'**
  String get datePickerMonth;

  /// No description provided for @datePickerYear.
  ///
  /// In pt, this message translates to:
  /// **'Ano'**
  String get datePickerYear;

  /// No description provided for @datePickerChoose.
  ///
  /// In pt, this message translates to:
  /// **'Ou toque na data da embalagem'**
  String get datePickerChoose;

  /// No description provided for @datePickerQuickTitle.
  ///
  /// In pt, this message translates to:
  /// **'Atalhos'**
  String get datePickerQuickTitle;

  /// No description provided for @datePickerQuickHelper.
  ///
  /// In pt, this message translates to:
  /// **'Para frutas, verduras e o que não tem data impressa'**
  String get datePickerQuickHelper;

  /// No description provided for @datePresetWeek.
  ///
  /// In pt, this message translates to:
  /// **'+7 dias'**
  String get datePresetWeek;

  /// No description provided for @datePresetTwoWeeks.
  ///
  /// In pt, this message translates to:
  /// **'+15 dias'**
  String get datePresetTwoWeeks;

  /// No description provided for @datePresetMonth.
  ///
  /// In pt, this message translates to:
  /// **'+1 mês'**
  String get datePresetMonth;

  /// No description provided for @datePresetThreeMonths.
  ///
  /// In pt, this message translates to:
  /// **'+3 meses'**
  String get datePresetThreeMonths;

  /// No description provided for @datePresetSixMonths.
  ///
  /// In pt, this message translates to:
  /// **'+6 meses'**
  String get datePresetSixMonths;

  /// No description provided for @datePresetNoExpiry.
  ///
  /// In pt, this message translates to:
  /// **'Sem validade'**
  String get datePresetNoExpiry;

  /// No description provided for @relativeExpired.
  ///
  /// In pt, this message translates to:
  /// **'{days, plural, =1{Venceu ontem} other{Venceu há {days} dias}}'**
  String relativeExpired(int days);

  /// No description provided for @relativeToday.
  ///
  /// In pt, this message translates to:
  /// **'Vence hoje'**
  String get relativeToday;

  /// No description provided for @relativeTomorrow.
  ///
  /// In pt, this message translates to:
  /// **'Vence amanhã'**
  String get relativeTomorrow;

  /// No description provided for @relativeDays.
  ///
  /// In pt, this message translates to:
  /// **'Vence em {days} dias'**
  String relativeDays(int days);

  /// No description provided for @relativeMonths.
  ///
  /// In pt, this message translates to:
  /// **'{months, plural, =1{Vence em cerca de 1 mês} other{Vence em cerca de {months} meses}}'**
  String relativeMonths(int months);

  /// No description provided for @relativeYears.
  ///
  /// In pt, this message translates to:
  /// **'{years, plural, =1{Vence em cerca de 1 ano} other{Vence em cerca de {years} anos}}'**
  String relativeYears(int years);

  /// No description provided for @saveDate.
  ///
  /// In pt, this message translates to:
  /// **'Salvar data'**
  String get saveDate;

  /// No description provided for @stepProgress.
  ///
  /// In pt, this message translates to:
  /// **'Passo {step} de {total}'**
  String stepProgress(int step, int total);

  /// No description provided for @stepProductTitle.
  ///
  /// In pt, this message translates to:
  /// **'Qual é o produto?'**
  String get stepProductTitle;

  /// No description provided for @stepProductSubtitle.
  ///
  /// In pt, this message translates to:
  /// **'Digite o nome. A categoria é escolhida sozinha, mas você pode trocar.'**
  String get stepProductSubtitle;

  /// No description provided for @stepProductHint.
  ///
  /// In pt, this message translates to:
  /// **'Digite o nome do produto para continuar'**
  String get stepProductHint;

  /// No description provided for @stepExpiryTitle.
  ///
  /// In pt, this message translates to:
  /// **'Quando vence?'**
  String get stepExpiryTitle;

  /// No description provided for @stepExpirySubtitle.
  ///
  /// In pt, this message translates to:
  /// **'Toque num atalho ou no mês e dia impressos na embalagem.'**
  String get stepExpirySubtitle;

  /// No description provided for @stepExpiryHint.
  ///
  /// In pt, this message translates to:
  /// **'Escolha a data ou toque em \"Sem validade\" para continuar'**
  String get stepExpiryHint;

  /// No description provided for @stepDetailsTitle.
  ///
  /// In pt, this message translates to:
  /// **'Quantos e onde?'**
  String get stepDetailsTitle;

  /// No description provided for @stepDetailsSubtitle.
  ///
  /// In pt, this message translates to:
  /// **'Quantidade, onde vai guardar e, se quiser, o preço.'**
  String get stepDetailsSubtitle;

  /// No description provided for @categorySuggested.
  ///
  /// In pt, this message translates to:
  /// **'Sugerida pelo nome'**
  String get categorySuggested;

  /// No description provided for @doneTitle.
  ///
  /// In pt, this message translates to:
  /// **'Pronto!'**
  String get doneTitle;

  /// No description provided for @doneMessage.
  ///
  /// In pt, this message translates to:
  /// **'{product} foi guardado na sua despensa.'**
  String doneMessage(String product);

  /// No description provided for @doneAddAnother.
  ///
  /// In pt, this message translates to:
  /// **'Adicionar outro produto'**
  String get doneAddAnother;

  /// No description provided for @doneSameProduct.
  ///
  /// In pt, this message translates to:
  /// **'Mesmo produto, outra data'**
  String get doneSameProduct;

  /// No description provided for @doneSummaryExpiry.
  ///
  /// In pt, this message translates to:
  /// **'Validade'**
  String get doneSummaryExpiry;

  /// No description provided for @doneSummaryQuantity.
  ///
  /// In pt, this message translates to:
  /// **'Quantidade'**
  String get doneSummaryQuantity;

  /// No description provided for @doneSummaryWhere.
  ///
  /// In pt, this message translates to:
  /// **'Onde'**
  String get doneSummaryWhere;

  /// No description provided for @alertsTitle.
  ///
  /// In pt, this message translates to:
  /// **'Avisos'**
  String get alertsTitle;

  /// No description provided for @alertsGroupExpired.
  ///
  /// In pt, this message translates to:
  /// **'Já venceram'**
  String get alertsGroupExpired;

  /// No description provided for @alertsGroupUrgent.
  ///
  /// In pt, this message translates to:
  /// **'Vencem hoje ou amanhã'**
  String get alertsGroupUrgent;

  /// No description provided for @alertsGroupAttention.
  ///
  /// In pt, this message translates to:
  /// **'Vencem em breve'**
  String get alertsGroupAttention;

  /// No description provided for @alertsEmptyTitle.
  ///
  /// In pt, this message translates to:
  /// **'Nenhum aviso agora'**
  String get alertsEmptyTitle;

  /// No description provided for @alertsEmptyMessage.
  ///
  /// In pt, this message translates to:
  /// **'Nada vencido nem perto de vencer. Muito bem!'**
  String get alertsEmptyMessage;

  /// No description provided for @alertsCountExpired.
  ///
  /// In pt, this message translates to:
  /// **'Vencidos'**
  String get alertsCountExpired;

  /// No description provided for @alertsCountUrgent.
  ///
  /// In pt, this message translates to:
  /// **'Urgentes'**
  String get alertsCountUrgent;

  /// No description provided for @alertsCountAttention.
  ///
  /// In pt, this message translates to:
  /// **'Em breve'**
  String get alertsCountAttention;

  /// No description provided for @alertsCountTotal.
  ///
  /// In pt, this message translates to:
  /// **'Total'**
  String get alertsCountTotal;

  /// No description provided for @scannerTorchLabel.
  ///
  /// In pt, this message translates to:
  /// **'Lanterna'**
  String get scannerTorchLabel;

  /// No description provided for @navPantryShort.
  ///
  /// In pt, this message translates to:
  /// **'Despensa'**
  String get navPantryShort;

  /// No description provided for @productPhotoOptional.
  ///
  /// In pt, this message translates to:
  /// **'Foto do produto (opcional)'**
  String get productPhotoOptional;

  /// No description provided for @photoTakeWithCamera.
  ///
  /// In pt, this message translates to:
  /// **'Tirar foto com a câmera'**
  String get photoTakeWithCamera;

  /// No description provided for @photoChooseFromGallery.
  ///
  /// In pt, this message translates to:
  /// **'Escolher da galeria'**
  String get photoChooseFromGallery;

  /// No description provided for @photoRemove.
  ///
  /// In pt, this message translates to:
  /// **'Remover foto'**
  String get photoRemove;

  /// No description provided for @productPhotoChange.
  ///
  /// In pt, this message translates to:
  /// **'Trocar foto do produto'**
  String get productPhotoChange;

  /// No description provided for @productPhotoAdd.
  ///
  /// In pt, this message translates to:
  /// **'Adicionar foto do produto (opcional)'**
  String get productPhotoAdd;

  /// No description provided for @productPhotoAdded.
  ///
  /// In pt, this message translates to:
  /// **'Foto adicionada'**
  String get productPhotoAdded;

  /// No description provided for @productConfirmTitle.
  ///
  /// In pt, this message translates to:
  /// **'Confirme o produto'**
  String get productConfirmTitle;

  /// No description provided for @productConfirmSubtitle.
  ///
  /// In pt, this message translates to:
  /// **'Verifique se os dados estão corretos.'**
  String get productConfirmSubtitle;

  /// No description provided for @productNameHint.
  ///
  /// In pt, this message translates to:
  /// **'Ex: Arroz Branco 1kg'**
  String get productNameHint;

  /// No description provided for @productBrandHint.
  ///
  /// In pt, this message translates to:
  /// **'Ex: Camil, Tio João, Nestlé'**
  String get productBrandHint;

  /// No description provided for @categorySheetSubtitle.
  ///
  /// In pt, this message translates to:
  /// **'Selecione a categoria para organizar sua despensa'**
  String get categorySheetSubtitle;

  /// No description provided for @categoryShowAllSubtitle.
  ///
  /// In pt, this message translates to:
  /// **'Mostrar todos os produtos'**
  String get categoryShowAllSubtitle;

  /// No description provided for @unitNone.
  ///
  /// In pt, this message translates to:
  /// **'Nenhum'**
  String get unitNone;

  /// No description provided for @unitMl.
  ///
  /// In pt, this message translates to:
  /// **'ML'**
  String get unitMl;

  /// No description provided for @unitLiter.
  ///
  /// In pt, this message translates to:
  /// **'Litro'**
  String get unitLiter;

  /// No description provided for @unitGrams.
  ///
  /// In pt, this message translates to:
  /// **'Gramas'**
  String get unitGrams;

  /// No description provided for @unitKilograms.
  ///
  /// In pt, this message translates to:
  /// **'Quilogramas'**
  String get unitKilograms;

  /// No description provided for @unitOther.
  ///
  /// In pt, this message translates to:
  /// **'Outros (inserir valor)'**
  String get unitOther;

  /// No description provided for @quantityLabelHint.
  ///
  /// In pt, this message translates to:
  /// **'Ex: 330 ml, 6 latas, 1 pacote...'**
  String get quantityLabelHint;

  /// No description provided for @settingsPermissionTitle.
  ///
  /// In pt, this message translates to:
  /// **'Lembretes de Validade'**
  String get settingsPermissionTitle;

  /// No description provided for @settingsPermissionMessage.
  ///
  /// In pt, this message translates to:
  /// **'Para que o Despensa Livre possa avisar você quando um produto estiver perto de vencer, precisamos da sua permissão para enviar avisos.'**
  String get settingsPermissionMessage;

  /// No description provided for @settingsPermissionLater.
  ///
  /// In pt, this message translates to:
  /// **'Agora não'**
  String get settingsPermissionLater;

  /// No description provided for @settingsPermissionAllow.
  ///
  /// In pt, this message translates to:
  /// **'Permitir avisos'**
  String get settingsPermissionAllow;

  /// No description provided for @settingsPeriodMorning.
  ///
  /// In pt, this message translates to:
  /// **'Manhã'**
  String get settingsPeriodMorning;

  /// No description provided for @settingsPeriodAfternoon.
  ///
  /// In pt, this message translates to:
  /// **'Tarde'**
  String get settingsPeriodAfternoon;

  /// No description provided for @settingsPeriodEvening.
  ///
  /// In pt, this message translates to:
  /// **'Noite'**
  String get settingsPeriodEvening;

  /// No description provided for @unitCommonSizes.
  ///
  /// In pt, this message translates to:
  /// **'Tamanhos comuns ({unit}):'**
  String unitCommonSizes(String unit);

  /// Android notification channel name for the daily expiry reminders
  ///
  /// In pt, this message translates to:
  /// **'Lembretes de Validade'**
  String get reminderChannelName;

  /// No description provided for @reminderChannelDescription.
  ///
  /// In pt, this message translates to:
  /// **'Avisos diários sobre produtos perto de vencer'**
  String get reminderChannelDescription;

  /// Title of the daily expiry reminder notification
  ///
  /// In pt, this message translates to:
  /// **'Aviso de validade'**
  String get reminderDigestTitle;

  /// No description provided for @reminderDigestOneToday.
  ///
  /// In pt, this message translates to:
  /// **'1 produto vence hoje:'**
  String get reminderDigestOneToday;

  /// No description provided for @reminderDigestThisWeek.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{1 produto vence esta semana:} other{{count} produtos vencem esta semana:}}'**
  String reminderDigestThisWeek(int count);

  /// Reminder body: prefix (e.g. '2 produtos vencem esta semana:') then the product names
  ///
  /// In pt, this message translates to:
  /// **'{prefix} {names}.'**
  String reminderDigestBody(String prefix, String names);

  /// Reminder body when more products expire than are named
  ///
  /// In pt, this message translates to:
  /// **'{prefix} {names} e mais {remainder}.'**
  String reminderDigestBodyWithMore(String prefix, String names, int remainder);

  /// Gentle check-in notification sent after the last precomputed daily reminder
  ///
  /// In pt, this message translates to:
  /// **'Abra o Despensa Livre para conferir a validade dos seus produtos.'**
  String get reminderCheckInBody;

  /// No description provided for @receiptEntryTitle.
  ///
  /// In pt, this message translates to:
  /// **'Ler nota fiscal'**
  String get receiptEntryTitle;

  /// No description provided for @receiptScanHint.
  ///
  /// In pt, this message translates to:
  /// **'Aponte para o QR Code quadrado no fim da nota fiscal'**
  String get receiptScanHint;

  /// No description provided for @receiptPasteLink.
  ///
  /// In pt, this message translates to:
  /// **'Colar link da nota'**
  String get receiptPasteLink;

  /// No description provided for @receiptPasteTitle.
  ///
  /// In pt, this message translates to:
  /// **'Colar o link da nota'**
  String get receiptPasteTitle;

  /// No description provided for @receiptPasteSubtitle.
  ///
  /// In pt, this message translates to:
  /// **'Copie o endereço que aparece embaixo do QR Code ou no e-mail da compra.'**
  String get receiptPasteSubtitle;

  /// No description provided for @receiptPasteHint.
  ///
  /// In pt, this message translates to:
  /// **'https://www.sefaz...'**
  String get receiptPasteHint;

  /// No description provided for @receiptPasteSubmit.
  ///
  /// In pt, this message translates to:
  /// **'Buscar nota'**
  String get receiptPasteSubmit;

  /// No description provided for @receiptPasteInvalid.
  ///
  /// In pt, this message translates to:
  /// **'Esse link não é de uma nota fiscal. Confira se copiou o endereço inteiro.'**
  String get receiptPasteInvalid;

  /// No description provided for @receiptNotAReceipt.
  ///
  /// In pt, this message translates to:
  /// **'Esse código não é de nota fiscal. Procure o QR Code quadrado no fim do cupom.'**
  String get receiptNotAReceipt;

  /// No description provided for @receiptLoadingTitle.
  ///
  /// In pt, this message translates to:
  /// **'Buscando sua nota…'**
  String get receiptLoadingTitle;

  /// No description provided for @receiptLoadingBody.
  ///
  /// In pt, this message translates to:
  /// **'Estamos pegando a lista de produtos no site da Fazenda do seu estado.'**
  String get receiptLoadingBody;

  /// No description provided for @receiptErrorNetworkTitle.
  ///
  /// In pt, this message translates to:
  /// **'Não conseguimos abrir a nota'**
  String get receiptErrorNetworkTitle;

  /// No description provided for @receiptErrorNetworkBody.
  ///
  /// In pt, this message translates to:
  /// **'Confira se a internet está ligada e tente de novo. O site da Fazenda às vezes fica fora do ar.'**
  String get receiptErrorNetworkBody;

  /// No description provided for @receiptErrorUnreadableTitle.
  ///
  /// In pt, this message translates to:
  /// **'Não conseguimos ler os produtos'**
  String get receiptErrorUnreadableTitle;

  /// No description provided for @receiptErrorUnreadableBody.
  ///
  /// In pt, this message translates to:
  /// **'O site da Fazenda mostrou esta nota de um jeito que ainda não sabemos ler. Você pode adicionar os produtos um por um.'**
  String get receiptErrorUnreadableBody;

  /// No description provided for @receiptAddOneByOne.
  ///
  /// In pt, this message translates to:
  /// **'Adicionar um por um'**
  String get receiptAddOneByOne;

  /// No description provided for @receiptReviewTitle.
  ///
  /// In pt, this message translates to:
  /// **'Nota fiscal'**
  String get receiptReviewTitle;

  /// No description provided for @receiptStoreUnknown.
  ///
  /// In pt, this message translates to:
  /// **'Sua compra'**
  String get receiptStoreUnknown;

  /// No description provided for @receiptProductsCount.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{1 produto na nota} other{{count} produtos na nota}}'**
  String receiptProductsCount(int count);

  /// No description provided for @receiptReviewHint.
  ///
  /// In pt, this message translates to:
  /// **'Desmarque o que não vai guardar. Toque para mudar.'**
  String get receiptReviewHint;

  /// No description provided for @receiptSaveShort.
  ///
  /// In pt, this message translates to:
  /// **'Guardar na despensa'**
  String get receiptSaveShort;

  /// No description provided for @receiptNoExpiry.
  ///
  /// In pt, this message translates to:
  /// **'Sem validade'**
  String get receiptNoExpiry;

  /// No description provided for @receiptSetExpiry.
  ///
  /// In pt, this message translates to:
  /// **'Pôr validade'**
  String get receiptSetExpiry;

  /// No description provided for @receiptExpiryOn.
  ///
  /// In pt, this message translates to:
  /// **'Vence {date}'**
  String receiptExpiryOn(String date);

  /// No description provided for @receiptSaveButton.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =0{Nenhum produto marcado} =1{Guardar 1 produto} other{Guardar {count} produtos}}'**
  String receiptSaveButton(int count);

  /// No description provided for @receiptSaved.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{Pronto! 1 produto guardado na despensa.} other{Pronto! {count} produtos guardados na despensa.}}'**
  String receiptSaved(int count);

  /// No description provided for @receiptSaveError.
  ///
  /// In pt, this message translates to:
  /// **'Não conseguimos guardar os produtos. Tente de novo.'**
  String get receiptSaveError;

  /// No description provided for @receiptEditTitle.
  ///
  /// In pt, this message translates to:
  /// **'Editar produto'**
  String get receiptEditTitle;

  /// No description provided for @receiptEditName.
  ///
  /// In pt, this message translates to:
  /// **'Nome do produto'**
  String get receiptEditName;

  /// No description provided for @receiptEditDone.
  ///
  /// In pt, this message translates to:
  /// **'Pronto'**
  String get receiptEditDone;

  /// No description provided for @receiptPrintedAs.
  ///
  /// In pt, this message translates to:
  /// **'Na nota: {text}'**
  String receiptPrintedAs(String text);

  /// No description provided for @receiptIncludeLabel.
  ///
  /// In pt, this message translates to:
  /// **'Guardar {name}'**
  String receiptIncludeLabel(String name);

  /// No description provided for @receiptLeaveTitle.
  ///
  /// In pt, this message translates to:
  /// **'Sair sem guardar?'**
  String get receiptLeaveTitle;

  /// No description provided for @receiptLeaveMessage.
  ///
  /// In pt, this message translates to:
  /// **'Os produtos desta nota ainda não foram guardados na despensa.'**
  String get receiptLeaveMessage;

  /// No description provided for @receiptLeaveConfirm.
  ///
  /// In pt, this message translates to:
  /// **'Sair sem guardar'**
  String get receiptLeaveConfirm;

  /// No description provided for @receiptLookingUp.
  ///
  /// In pt, this message translates to:
  /// **'Buscando nomes e fotos…'**
  String get receiptLookingUp;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['pt'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'pt':
      return AppLocalizationsPt();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
