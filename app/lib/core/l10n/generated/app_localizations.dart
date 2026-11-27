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
  /// **'Dispensa Livre'**
  String get appTitle;

  /// No description provided for @navPantry.
  ///
  /// In pt, this message translates to:
  /// **'Minha Dispensa'**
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
  /// **'Sua dispensa está vazia'**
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

  /// No description provided for @btnScanExpiry.
  ///
  /// In pt, this message translates to:
  /// **'Escanear validade'**
  String get btnScanExpiry;

  /// No description provided for @btnAddAnother.
  ///
  /// In pt, this message translates to:
  /// **'Adicionar outro'**
  String get btnAddAnother;

  /// No description provided for @btnViewPantry.
  ///
  /// In pt, this message translates to:
  /// **'Ver minha dispensa'**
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
  /// **'Descartar'**
  String get actionDiscarded;

  /// No description provided for @actionUndo.
  ///
  /// In pt, this message translates to:
  /// **'Desfazer'**
  String get actionUndo;

  /// No description provided for @confirmDiscardTitle.
  ///
  /// In pt, this message translates to:
  /// **'Descartar produto?'**
  String get confirmDiscardTitle;

  /// No description provided for @confirmDiscardMessage.
  ///
  /// In pt, this message translates to:
  /// **'Tem certeza de que deseja descartar este produto? Ele será movido para o histórico de descarte.'**
  String get confirmDiscardMessage;

  /// No description provided for @btnDiscard.
  ///
  /// In pt, this message translates to:
  /// **'Sim, descartar'**
  String get btnDiscard;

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

  /// No description provided for @scannerHintExpiry.
  ///
  /// In pt, this message translates to:
  /// **'Aponte para a data de validade (VAL)'**
  String get scannerHintExpiry;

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
  /// **'Pronto! Guardamos {productName} na sua dispensa.'**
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
  /// **'Visualização da dispensa'**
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
  /// **'Sobre o Dispensa Livre'**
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
  /// **'Remover da dispensa'**
  String get actionRemove;

  /// No description provided for @confirmRemoveTitle.
  ///
  /// In pt, this message translates to:
  /// **'Remover produto?'**
  String get confirmRemoveTitle;

  /// No description provided for @confirmRemoveMessage.
  ///
  /// In pt, this message translates to:
  /// **'O produto será removido da sua dispensa ativa, mas continuará salvo no histórico.'**
  String get confirmRemoveMessage;

  /// No description provided for @itemRemovedSuccess.
  ///
  /// In pt, this message translates to:
  /// **'Produto removido da dispensa'**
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
  /// **'Consultando histórico da sua dispensa...'**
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
  /// **'Os produtos selecionados serão removidos da sua dispensa ativa. Você poderá desfazer caso tenha removido por engano.'**
  String get bulkConfirmRemoveMessage;

  /// No description provided for @bulkRemoveSuccess.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{1 produto removido da dispensa} other{{count} produtos removidos da dispensa}}'**
  String bulkRemoveSuccess(num count);

  /// No description provided for @batchRemoveAction.
  ///
  /// In pt, this message translates to:
  /// **'Remover lote'**
  String get batchRemoveAction;

  /// No description provided for @batchRemoveSideBySide.
  ///
  /// In pt, this message translates to:
  /// **'Remover lote'**
  String get batchRemoveSideBySide;

  /// No description provided for @batchConfirmRemoveTitle.
  ///
  /// In pt, this message translates to:
  /// **'Remover lote da dispensa?'**
  String get batchConfirmRemoveTitle;

  /// No description provided for @batchConfirmRemoveMessage.
  ///
  /// In pt, this message translates to:
  /// **'Tem certeza de que deseja remover este lote da dispensa?'**
  String get batchConfirmRemoveMessage;

  /// No description provided for @batchRemovedSuccess.
  ///
  /// In pt, this message translates to:
  /// **'Lote removido da dispensa'**
  String get batchRemovedSuccess;

  /// No description provided for @batchRemovalSheetTitle.
  ///
  /// In pt, this message translates to:
  /// **'Remover lote(s) do produto'**
  String get batchRemovalSheetTitle;

  /// No description provided for @batchRemovalSheetSubtitle.
  ///
  /// In pt, this message translates to:
  /// **'Selecione o(s) lote(s) que deseja remover da dispensa:'**
  String get batchRemovalSheetSubtitle;

  /// No description provided for @batchRemoveSelected.
  ///
  /// In pt, this message translates to:
  /// **'Remover lote(s) selecionado(s)'**
  String get batchRemoveSelected;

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
