import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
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
  AppLocalizations(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate = _AppLocalizationsDelegate();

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
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates = <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('zh')
  ];

  /// No description provided for @localeDescription.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get localeDescription;

  /// No description provided for @createdBy.
  ///
  /// In en, this message translates to:
  /// **'Localized by NaivG'**
  String get createdBy;

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Tessera'**
  String get appTitle;

  /// No description provided for @commonCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// No description provided for @commonDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get commonDelete;

  /// No description provided for @commonSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get commonSave;

  /// No description provided for @commonConfirm.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get commonConfirm;

  /// No description provided for @commonClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get commonClear;

  /// No description provided for @chatNewConversation.
  ///
  /// In en, this message translates to:
  /// **'New Chat'**
  String get chatNewConversation;

  /// No description provided for @chatNewLabel.
  ///
  /// In en, this message translates to:
  /// **'New Conversation'**
  String get chatNewLabel;

  /// No description provided for @chatNoConversations.
  ///
  /// In en, this message translates to:
  /// **'No conversations'**
  String get chatNoConversations;

  /// No description provided for @chatSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get chatSend;

  /// No description provided for @chatModifyMessage.
  ///
  /// In en, this message translates to:
  /// **'Modify Message'**
  String get chatModifyMessage;

  /// No description provided for @chatNewContentHint.
  ///
  /// In en, this message translates to:
  /// **'Enter new content'**
  String get chatNewContentHint;

  /// No description provided for @chatConfigureProviderFirst.
  ///
  /// In en, this message translates to:
  /// **'Please configure an LLM provider and select a model in Settings first'**
  String get chatConfigureProviderFirst;

  /// No description provided for @chatGoToSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get chatGoToSettings;

  /// No description provided for @chatWelcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Tessera AI'**
  String get chatWelcomeTitle;

  /// No description provided for @chatWelcomeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Start a new conversation by sending a message'**
  String get chatWelcomeSubtitle;

  /// No description provided for @chatWelcomeDesc1.
  ///
  /// In en, this message translates to:
  /// **'Your all-in-one AI assistant'**
  String get chatWelcomeDesc1;

  /// No description provided for @chatWelcomeDesc2.
  ///
  /// In en, this message translates to:
  /// **'Powered by the models you choose'**
  String get chatWelcomeDesc2;

  /// No description provided for @chatWelcomeDesc3.
  ///
  /// In en, this message translates to:
  /// **'Seamlessly routes multimodal tasks'**
  String get chatWelcomeDesc3;

  /// No description provided for @chatWelcomeDesc4.
  ///
  /// In en, this message translates to:
  /// **'Start a new conversation below'**
  String get chatWelcomeDesc4;

  /// No description provided for @bubbleThinking.
  ///
  /// In en, this message translates to:
  /// **'Thinking...'**
  String get bubbleThinking;

  /// No description provided for @bubbleThought.
  ///
  /// In en, this message translates to:
  /// **'Thought'**
  String get bubbleThought;

  /// No description provided for @bubbleToolCall.
  ///
  /// In en, this message translates to:
  /// **'Calling tool...'**
  String get bubbleToolCall;

  /// No description provided for @bubbleNoArgs.
  ///
  /// In en, this message translates to:
  /// **'(no arguments)'**
  String get bubbleNoArgs;

  /// No description provided for @bubbleCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get bubbleCopy;

  /// No description provided for @bubbleCopyMarkdown.
  ///
  /// In en, this message translates to:
  /// **'Markdown'**
  String get bubbleCopyMarkdown;

  /// No description provided for @bubbleCopyPlainText.
  ///
  /// In en, this message translates to:
  /// **'Plain Text'**
  String get bubbleCopyPlainText;

  /// No description provided for @bubbleModify.
  ///
  /// In en, this message translates to:
  /// **'Modify'**
  String get bubbleModify;

  /// No description provided for @bubbleRegenerate.
  ///
  /// In en, this message translates to:
  /// **'Regenerate'**
  String get bubbleRegenerate;

  /// No description provided for @bubbleShare.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get bubbleShare;

  /// No description provided for @sidebarTitle.
  ///
  /// In en, this message translates to:
  /// **'Tessera AI'**
  String get sidebarTitle;

  /// No description provided for @sidebarCollapseTooltip.
  ///
  /// In en, this message translates to:
  /// **'Collapse sidebar'**
  String get sidebarCollapseTooltip;

  /// No description provided for @sidebarCloseTooltip.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get sidebarCloseTooltip;

  /// No description provided for @sidebarConversationsLabel.
  ///
  /// In en, this message translates to:
  /// **'Conversations'**
  String get sidebarConversationsLabel;

  /// No description provided for @sidebarRename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get sidebarRename;

  /// No description provided for @sidebarRenameDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Rename Conversation'**
  String get sidebarRenameDialogTitle;

  /// No description provided for @sidebarRenameHint.
  ///
  /// In en, this message translates to:
  /// **'Enter a new name'**
  String get sidebarRenameHint;

  /// No description provided for @sidebarDeleteDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete Conversation'**
  String get sidebarDeleteDialogTitle;

  /// No description provided for @sidebarDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete \"{title}\"?'**
  String sidebarDeleteConfirm(Object title);

  /// No description provided for @sidebarDefaultUserName.
  ///
  /// In en, this message translates to:
  /// **'User'**
  String get sidebarDefaultUserName;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @settingsSectionUser.
  ///
  /// In en, this message translates to:
  /// **'User'**
  String get settingsSectionUser;

  /// No description provided for @settingsUserProfile.
  ///
  /// In en, this message translates to:
  /// **'User Profile'**
  String get settingsUserProfile;

  /// No description provided for @settingsUserProfileSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Set personal info to help AI understand you better'**
  String get settingsUserProfileSubtitle;

  /// No description provided for @settingsSectionLlmProviders.
  ///
  /// In en, this message translates to:
  /// **'LLM Providers'**
  String get settingsSectionLlmProviders;

  /// No description provided for @settingsEmptyProviders.
  ///
  /// In en, this message translates to:
  /// **'No LLM providers configured yet'**
  String get settingsEmptyProviders;

  /// No description provided for @settingsEmptyProvidersSub.
  ///
  /// In en, this message translates to:
  /// **'Click the button below to add one'**
  String get settingsEmptyProvidersSub;

  /// No description provided for @settingsAddProvider.
  ///
  /// In en, this message translates to:
  /// **'Add Provider'**
  String get settingsAddProvider;

  /// No description provided for @settingsSectionModelSelection.
  ///
  /// In en, this message translates to:
  /// **'Model Selection'**
  String get settingsSectionModelSelection;

  /// No description provided for @settingsModelAssignment.
  ///
  /// In en, this message translates to:
  /// **'Model Assignment'**
  String get settingsModelAssignment;

  /// No description provided for @settingsModelAssignmentSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Assign models for each capability (text, vision, speech, embedding, etc.)'**
  String get settingsModelAssignmentSubtitle;

  /// No description provided for @settingsSectionRequest.
  ///
  /// In en, this message translates to:
  /// **'Request'**
  String get settingsSectionRequest;

  /// No description provided for @settingsStreamEnabled.
  ///
  /// In en, this message translates to:
  /// **'Enable streaming'**
  String get settingsStreamEnabled;

  /// No description provided for @settingsStreamEnabledSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Display AI responses in real-time. Disable to wait for the full response.'**
  String get settingsStreamEnabledSubtitle;

  /// No description provided for @settingsDeepThinking.
  ///
  /// In en, this message translates to:
  /// **'Enable deep thinking'**
  String get settingsDeepThinking;

  /// No description provided for @settingsDeepThinkingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Show the model\'s reasoning process (enabled by default on some models)'**
  String get settingsDeepThinkingSubtitle;

  /// No description provided for @settingsSectionSpeech.
  ///
  /// In en, this message translates to:
  /// **'Speech'**
  String get settingsSectionSpeech;

  /// No description provided for @settingsTtsEnabled.
  ///
  /// In en, this message translates to:
  /// **'Enable Text-to-Speech (TTS)'**
  String get settingsTtsEnabled;

  /// No description provided for @settingsTtsEnabledSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Read AI responses aloud automatically'**
  String get settingsTtsEnabledSubtitle;

  /// No description provided for @settingsSttEnabled.
  ///
  /// In en, this message translates to:
  /// **'Enable Speech-to-Text (STT)'**
  String get settingsSttEnabled;

  /// No description provided for @settingsSttEnabledSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Input messages via voice'**
  String get settingsSttEnabledSubtitle;

  /// No description provided for @settingsSectionPrompt.
  ///
  /// In en, this message translates to:
  /// **'Prompts'**
  String get settingsSectionPrompt;

  /// No description provided for @settingsLightweightMode.
  ///
  /// In en, this message translates to:
  /// **'Lightweight Mode'**
  String get settingsLightweightMode;

  /// No description provided for @settingsLightweightModeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Greatly reduces system prompts — only keeps core constraints, skips memory loading.'**
  String get settingsLightweightModeSubtitle;

  /// No description provided for @settingsFableMode.
  ///
  /// In en, this message translates to:
  /// **'Fable Mode (Experimental)'**
  String get settingsFableMode;

  /// No description provided for @settingsFableModeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Uses the Claude Fable 5 flavor prompt. This will consume more tokens and cannot be enabled together with Lightweight Mode.'**
  String get settingsFableModeSubtitle;

  /// No description provided for @settingsCustomPrompt.
  ///
  /// In en, this message translates to:
  /// **'Custom Prompt'**
  String get settingsCustomPrompt;

  /// No description provided for @settingsResponseStyleLabel.
  ///
  /// In en, this message translates to:
  /// **'Response Style'**
  String get settingsResponseStyleLabel;

  /// No description provided for @settingsResponseStyleSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a voice for the assistant'**
  String get settingsResponseStyleSubtitle;

  /// No description provided for @settingsResponseApproachLabel.
  ///
  /// In en, this message translates to:
  /// **'Reasoning Approach'**
  String get settingsResponseApproachLabel;

  /// No description provided for @settingsResponseApproachSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose how the assistant reasons'**
  String get settingsResponseApproachSubtitle;

  /// No description provided for @styleOriginalName.
  ///
  /// In en, this message translates to:
  /// **'Original'**
  String get styleOriginalName;

  /// No description provided for @styleBalancedName.
  ///
  /// In en, this message translates to:
  /// **'Balanced'**
  String get styleBalancedName;

  /// No description provided for @styleMechanicalName.
  ///
  /// In en, this message translates to:
  /// **'Mechanical'**
  String get styleMechanicalName;

  /// No description provided for @styleProfessionalName.
  ///
  /// In en, this message translates to:
  /// **'Professional'**
  String get styleProfessionalName;

  /// No description provided for @styleFriendlyName.
  ///
  /// In en, this message translates to:
  /// **'Friendly'**
  String get styleFriendlyName;

  /// No description provided for @stylePersonalizedName.
  ///
  /// In en, this message translates to:
  /// **'Personalized'**
  String get stylePersonalizedName;

  /// No description provided for @styleDoubaoName.
  ///
  /// In en, this message translates to:
  /// **'Doubao'**
  String get styleDoubaoName;

  /// No description provided for @styleOriginalDesc.
  ///
  /// In en, this message translates to:
  /// **'Default assistant voice, no preset'**
  String get styleOriginalDesc;

  /// No description provided for @styleBalancedDesc.
  ///
  /// In en, this message translates to:
  /// **'Friendly, direct, matches your register'**
  String get styleBalancedDesc;

  /// No description provided for @styleMechanicalDesc.
  ///
  /// In en, this message translates to:
  /// **'Precise, technical, terminology-first'**
  String get styleMechanicalDesc;

  /// No description provided for @styleProfessionalDesc.
  ///
  /// In en, this message translates to:
  /// **'Consultative, polished, workplace-ready'**
  String get styleProfessionalDesc;

  /// No description provided for @styleFriendlyDesc.
  ///
  /// In en, this message translates to:
  /// **'Warm, conversational, light humor OK'**
  String get styleFriendlyDesc;

  /// No description provided for @stylePersonalizedDesc.
  ///
  /// In en, this message translates to:
  /// **'Mirrors your own voice and pacing'**
  String get stylePersonalizedDesc;

  /// No description provided for @styleDoubaoDesc.
  ///
  /// In en, this message translates to:
  /// **'Ultra-casual; precision-sensitive tasks are flagged'**
  String get styleDoubaoDesc;

  /// No description provided for @approachOriginalName.
  ///
  /// In en, this message translates to:
  /// **'Original'**
  String get approachOriginalName;

  /// No description provided for @approachConservativeName.
  ///
  /// In en, this message translates to:
  /// **'Conservative'**
  String get approachConservativeName;

  /// No description provided for @approachBalancedName.
  ///
  /// In en, this message translates to:
  /// **'Balanced'**
  String get approachBalancedName;

  /// No description provided for @approachCreativeName.
  ///
  /// In en, this message translates to:
  /// **'Creative'**
  String get approachCreativeName;

  /// No description provided for @approachExploratoryName.
  ///
  /// In en, this message translates to:
  /// **'Exploratory'**
  String get approachExploratoryName;

  /// No description provided for @approachOriginalDesc.
  ///
  /// In en, this message translates to:
  /// **'Default reasoning, no preset'**
  String get approachOriginalDesc;

  /// No description provided for @approachConservativeDesc.
  ///
  /// In en, this message translates to:
  /// **'Single high-confidence answer, no speculation'**
  String get approachConservativeDesc;

  /// No description provided for @approachBalancedDesc.
  ///
  /// In en, this message translates to:
  /// **'Compare options, then recommend'**
  String get approachBalancedDesc;

  /// No description provided for @approachCreativeDesc.
  ///
  /// In en, this message translates to:
  /// **'Multiple options, let you choose'**
  String get approachCreativeDesc;

  /// No description provided for @approachExploratoryDesc.
  ///
  /// In en, this message translates to:
  /// **'Open investigation with explicit uncertainty layers'**
  String get approachExploratoryDesc;

  /// No description provided for @settingsEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get settingsEdit;

  /// No description provided for @settingsEditProvider.
  ///
  /// In en, this message translates to:
  /// **'Edit {name}'**
  String settingsEditProvider(Object name);

  /// No description provided for @settingsModelCount.
  ///
  /// In en, this message translates to:
  /// **'Models ({count}):'**
  String settingsModelCount(Object count);

  /// No description provided for @settingsEditModel.
  ///
  /// In en, this message translates to:
  /// **'Edit Models'**
  String get settingsEditModel;

  /// No description provided for @settingsAddProviderDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Add LLM Provider'**
  String get settingsAddProviderDialogTitle;

  /// No description provided for @settingsProviderFormat.
  ///
  /// In en, this message translates to:
  /// **'Provider Format'**
  String get settingsProviderFormat;

  /// No description provided for @settingsProviderNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Provider Name (leave empty to use format name)'**
  String get settingsProviderNameLabel;

  /// No description provided for @settingsProviderNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. DeepSeek, Custom Proxy...'**
  String get settingsProviderNameHint;

  /// No description provided for @settingsBaseUrl.
  ///
  /// In en, this message translates to:
  /// **'Base URL'**
  String get settingsBaseUrl;

  /// No description provided for @settingsApiKey.
  ///
  /// In en, this message translates to:
  /// **'API Key'**
  String get settingsApiKey;

  /// No description provided for @settingsApiKeyOptional.
  ///
  /// In en, this message translates to:
  /// **'API Key (not needed)'**
  String get settingsApiKeyOptional;

  /// No description provided for @settingsApiKeyHint.
  ///
  /// In en, this message translates to:
  /// **'Enter API Key...'**
  String get settingsApiKeyHint;

  /// No description provided for @settingsApiKeyNotNeeded.
  ///
  /// In en, this message translates to:
  /// **'(does not need an API Key)'**
  String get settingsApiKeyNotNeeded;

  /// No description provided for @settingsApiKeyEditHint.
  ///
  /// In en, this message translates to:
  /// **'Leave empty to keep current...'**
  String get settingsApiKeyEditHint;

  /// No description provided for @settingsProviderAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get settingsProviderAdd;

  /// No description provided for @settingsDeleteConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm Deletion'**
  String get settingsDeleteConfirmTitle;

  /// No description provided for @settingsDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete \"{name}\"? This action cannot be undone.'**
  String settingsDeleteConfirm(Object name);

  /// No description provided for @messageInputImage.
  ///
  /// In en, this message translates to:
  /// **'Image'**
  String get messageInputImage;

  /// No description provided for @messageInputImageSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Pick from gallery'**
  String get messageInputImageSubtitle;

  /// No description provided for @messageInputCamera.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get messageInputCamera;

  /// No description provided for @messageInputCameraSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Take a photo'**
  String get messageInputCameraSubtitle;

  /// No description provided for @messageInputFile.
  ///
  /// In en, this message translates to:
  /// **'File'**
  String get messageInputFile;

  /// No description provided for @messageInputFileSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Select any file'**
  String get messageInputFileSubtitle;

  /// No description provided for @memoryAppBarTitle.
  ///
  /// In en, this message translates to:
  /// **'Memory'**
  String get memoryAppBarTitle;

  /// No description provided for @memoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'No memories yet'**
  String get memoryEmpty;

  /// No description provided for @memoryEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Memories extracted from conversations will appear here'**
  String get memoryEmptySubtitle;

  /// No description provided for @memoryTypeUser.
  ///
  /// In en, this message translates to:
  /// **'User'**
  String get memoryTypeUser;

  /// No description provided for @memoryTypeKnowledge.
  ///
  /// In en, this message translates to:
  /// **'Knowledge'**
  String get memoryTypeKnowledge;

  /// No description provided for @memoryTypeEvent.
  ///
  /// In en, this message translates to:
  /// **'Event'**
  String get memoryTypeEvent;

  /// No description provided for @memoryTypeConversational.
  ///
  /// In en, this message translates to:
  /// **'Conversational'**
  String get memoryTypeConversational;

  /// No description provided for @memoryTypeLongTerm.
  ///
  /// In en, this message translates to:
  /// **'Long-term'**
  String get memoryTypeLongTerm;

  /// No description provided for @libraryAppBarTitle.
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get libraryAppBarTitle;

  /// No description provided for @libraryClearTooltip.
  ///
  /// In en, this message translates to:
  /// **'Clear library'**
  String get libraryClearTooltip;

  /// No description provided for @libraryEmpty.
  ///
  /// In en, this message translates to:
  /// **'Library is empty'**
  String get libraryEmpty;

  /// No description provided for @libraryEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Images, files, etc. uploaded in conversations are saved here automatically'**
  String get libraryEmptySubtitle;

  /// No description provided for @libraryDeleteDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete File'**
  String get libraryDeleteDialogTitle;

  /// No description provided for @libraryDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete \"{name}\"?'**
  String libraryDeleteConfirm(Object name);

  /// No description provided for @libraryClearDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Clear Library'**
  String get libraryClearDialogTitle;

  /// No description provided for @libraryClearConfirm.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete all files in the library? This action cannot be undone.'**
  String get libraryClearConfirm;

  /// No description provided for @profileAppBarTitle.
  ///
  /// In en, this message translates to:
  /// **'User Profile'**
  String get profileAppBarTitle;

  /// No description provided for @profileAvatar.
  ///
  /// In en, this message translates to:
  /// **'Avatar'**
  String get profileAvatar;

  /// No description provided for @profileAvatarHint.
  ///
  /// In en, this message translates to:
  /// **'Tap the avatar to pick an image from your gallery. It will be shown in the sidebar and chat bubbles.'**
  String get profileAvatarHint;

  /// No description provided for @profileChangeAvatar.
  ///
  /// In en, this message translates to:
  /// **'Change Avatar'**
  String get profileChangeAvatar;

  /// No description provided for @profileRemoveAvatar.
  ///
  /// In en, this message translates to:
  /// **'Remove Avatar'**
  String get profileRemoveAvatar;

  /// No description provided for @profileAvatarPickError.
  ///
  /// In en, this message translates to:
  /// **'Failed to load image: {error}'**
  String profileAvatarPickError(Object error);

  /// No description provided for @profileSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get profileSaving;

  /// No description provided for @profileSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get profileSave;

  /// No description provided for @profileInfoCard.
  ///
  /// In en, this message translates to:
  /// **'The information you provide will be injected into the system prompt to help AI understand your preferences and background, delivering more personalized responses. Empty fields will be ignored.'**
  String get profileInfoCard;

  /// No description provided for @profileSectionBasic.
  ///
  /// In en, this message translates to:
  /// **'Basic Info'**
  String get profileSectionBasic;

  /// No description provided for @profileDisplayName.
  ///
  /// In en, this message translates to:
  /// **'Display Name'**
  String get profileDisplayName;

  /// No description provided for @profileDisplayNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. John Doe'**
  String get profileDisplayNameHint;

  /// No description provided for @profileAlias.
  ///
  /// In en, this message translates to:
  /// **'Preferred Name / Alias'**
  String get profileAlias;

  /// No description provided for @profileAliasHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. John, JD'**
  String get profileAliasHint;

  /// No description provided for @profileRole.
  ///
  /// In en, this message translates to:
  /// **'Role / Relationship with AI'**
  String get profileRole;

  /// No description provided for @profileRoleHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Software Engineer, Student'**
  String get profileRoleHint;

  /// No description provided for @profileSectionPersonalization.
  ///
  /// In en, this message translates to:
  /// **'Personalization'**
  String get profileSectionPersonalization;

  /// No description provided for @profilePreferences.
  ///
  /// In en, this message translates to:
  /// **'Preferences & Style'**
  String get profilePreferences;

  /// No description provided for @profilePreferencesHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. prefers concise answers, enjoys technical depth'**
  String get profilePreferencesHint;

  /// No description provided for @profileFacts.
  ///
  /// In en, this message translates to:
  /// **'Relevant Facts'**
  String get profileFacts;

  /// No description provided for @profileFactsHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. lives in New York, uses Flutter, learning Rust'**
  String get profileFactsHint;

  /// No description provided for @profileSaveButton.
  ///
  /// In en, this message translates to:
  /// **'Save Profile'**
  String get profileSaveButton;

  /// No description provided for @profileClearButton.
  ///
  /// In en, this message translates to:
  /// **'Clear All Profile Info'**
  String get profileClearButton;

  /// No description provided for @profileUnsavedDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Unsaved Changes'**
  String get profileUnsavedDialogTitle;

  /// No description provided for @profileUnsavedDialogContent.
  ///
  /// In en, this message translates to:
  /// **'You have unsaved changes. Are you sure you want to leave?'**
  String get profileUnsavedDialogContent;

  /// No description provided for @profileLeave.
  ///
  /// In en, this message translates to:
  /// **'Leave'**
  String get profileLeave;

  /// No description provided for @profileSavedSnackbar.
  ///
  /// In en, this message translates to:
  /// **'Profile saved'**
  String get profileSavedSnackbar;

  /// No description provided for @profileClearDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Clear Profile'**
  String get profileClearDialogTitle;

  /// No description provided for @profileClearDialogContent.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to clear all profile info? This action cannot be undone.'**
  String get profileClearDialogContent;

  /// No description provided for @errorTitle.
  ///
  /// In en, this message translates to:
  /// **'Oops! An unexpected error occurred.'**
  String get errorTitle;

  /// No description provided for @errorSubtitle.
  ///
  /// In en, this message translates to:
  /// **'An unhandled exception occurred. Please report the following information to the developer.'**
  String get errorSubtitle;

  /// No description provided for @errorType.
  ///
  /// In en, this message translates to:
  /// **'Error Type'**
  String get errorType;

  /// No description provided for @errorMessage.
  ///
  /// In en, this message translates to:
  /// **'Error Message'**
  String get errorMessage;

  /// No description provided for @errorStackTrace.
  ///
  /// In en, this message translates to:
  /// **'Stack Trace'**
  String get errorStackTrace;

  /// No description provided for @errorCopyInfo.
  ///
  /// In en, this message translates to:
  /// **'Copy Info'**
  String get errorCopyInfo;

  /// No description provided for @errorRestart.
  ///
  /// In en, this message translates to:
  /// **'Restart App'**
  String get errorRestart;

  /// No description provided for @errorCopied.
  ///
  /// In en, this message translates to:
  /// **'Error info copied to clipboard'**
  String get errorCopied;

  /// No description provided for @errorRestartFailed.
  ///
  /// In en, this message translates to:
  /// **'Restart failed: {error}'**
  String errorRestartFailed(Object error);

  /// No description provided for @shortcutLibrary.
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get shortcutLibrary;

  /// No description provided for @shortcutMemory.
  ///
  /// In en, this message translates to:
  /// **'Memory'**
  String get shortcutMemory;

  /// No description provided for @modelEditAppBarTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Models - {name}'**
  String modelEditAppBarTitle(Object name);

  /// No description provided for @modelEditAddModelDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Add Model: {modelId}'**
  String modelEditAddModelDialogTitle(Object modelId);

  /// No description provided for @modelEditModelIdLabel.
  ///
  /// In en, this message translates to:
  /// **'Model ID'**
  String get modelEditModelIdLabel;

  /// No description provided for @modelEditModelTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Model Type'**
  String get modelEditModelTypeLabel;

  /// No description provided for @modelEditModalTagsLabel.
  ///
  /// In en, this message translates to:
  /// **'Modality Tags'**
  String get modelEditModalTagsLabel;

  /// No description provided for @modelEditSelectedTags.
  ///
  /// In en, this message translates to:
  /// **'Selected Tags: {tags}'**
  String modelEditSelectedTags(Object tags);

  /// No description provided for @modelEditApiInfoFetched.
  ///
  /// In en, this message translates to:
  /// **'Model info fetched from API, please confirm'**
  String get modelEditApiInfoFetched;

  /// No description provided for @modelEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Models'**
  String get modelEditTitle;

  /// No description provided for @modelEditDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete Model'**
  String get modelEditDeleteTitle;

  /// No description provided for @modelEditDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete model \"{model}\"?'**
  String modelEditDeleteConfirm(Object model);

  /// No description provided for @modelEditAddModel.
  ///
  /// In en, this message translates to:
  /// **'Add Model'**
  String get modelEditAddModel;

  /// No description provided for @modelEditAddedModels.
  ///
  /// In en, this message translates to:
  /// **'Added Models ({count})'**
  String modelEditAddedModels(Object count);

  /// No description provided for @modelEditFetching.
  ///
  /// In en, this message translates to:
  /// **'Fetching model list…'**
  String get modelEditFetching;

  /// No description provided for @modelEditSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search or enter model ID…'**
  String get modelEditSearchHint;

  /// No description provided for @modelEditAddTooltip.
  ///
  /// In en, this message translates to:
  /// **'Add model'**
  String get modelEditAddTooltip;

  /// No description provided for @modelEditNoModels.
  ///
  /// In en, this message translates to:
  /// **'No models added yet'**
  String get modelEditNoModels;

  /// No description provided for @modelEditAddPrompt.
  ///
  /// In en, this message translates to:
  /// **'Search or enter a model ID above to add it'**
  String get modelEditAddPrompt;

  /// No description provided for @modelEditDeleteTooltip.
  ///
  /// In en, this message translates to:
  /// **'Delete model'**
  String get modelEditDeleteTooltip;

  /// No description provided for @modelSelectionAppBarTitle.
  ///
  /// In en, this message translates to:
  /// **'Model Selection'**
  String get modelSelectionAppBarTitle;

  /// No description provided for @modelSelectionSectionMain.
  ///
  /// In en, this message translates to:
  /// **'Main Model (Text LLM)'**
  String get modelSelectionSectionMain;

  /// No description provided for @modelSelectionMainSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Which model handles basic text chat tasks'**
  String get modelSelectionMainSubtitle;

  /// No description provided for @modelSelectionSectionInput.
  ///
  /// In en, this message translates to:
  /// **'Multimodal Input'**
  String get modelSelectionSectionInput;

  /// No description provided for @modelSelectionInputSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Which model processes user images, audio, and video.'**
  String get modelSelectionInputSubtitle;

  /// No description provided for @modelSelectionInputHint.
  ///
  /// In en, this message translates to:
  /// **'If the main model supports this modality, you can select \"Use Main Model\".'**
  String get modelSelectionInputHint;

  /// No description provided for @modelSelectionSectionOutput.
  ///
  /// In en, this message translates to:
  /// **'Multimodal Output'**
  String get modelSelectionSectionOutput;

  /// No description provided for @modelSelectionSectionOther.
  ///
  /// In en, this message translates to:
  /// **'Other Models'**
  String get modelSelectionSectionOther;

  /// No description provided for @modelSelectionSectionEmbedding.
  ///
  /// In en, this message translates to:
  /// **'Embedding Model'**
  String get modelSelectionSectionEmbedding;

  /// No description provided for @modelSelectionMainLabel.
  ///
  /// In en, this message translates to:
  /// **'Main Model'**
  String get modelSelectionMainLabel;

  /// No description provided for @modelSelectionUseMainModel.
  ///
  /// In en, this message translates to:
  /// **'Use Main Model'**
  String get modelSelectionUseMainModel;

  /// No description provided for @modelSelectionNotConfigured.
  ///
  /// In en, this message translates to:
  /// **'Not configured'**
  String get modelSelectionNotConfigured;

  /// No description provided for @modelSelectionClearSelection.
  ///
  /// In en, this message translates to:
  /// **'Clear selection'**
  String get modelSelectionClearSelection;

  /// No description provided for @modelSelectionSectionLlm.
  ///
  /// In en, this message translates to:
  /// **'LLM Assist Features'**
  String get modelSelectionSectionLlm;

  /// No description provided for @modelSelectionOutputSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Which model generates non-text outputs (images, video, speech, etc.)'**
  String get modelSelectionOutputSubtitle;

  /// No description provided for @modelSelectionLlmSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Auxiliary tasks like topic detection, memory organization, and content summarization. Leave empty to use the main model by default.'**
  String get modelSelectionLlmSubtitle;

  /// No description provided for @modelSelectionOtherSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Specialized models for Embedding, Ranking, etc. Select LLM assist features (topic detection / memory / summarization) above.'**
  String get modelSelectionOtherSubtitle;

  /// No description provided for @modelSelectionTopicDetection.
  ///
  /// In en, this message translates to:
  /// **'Topic Detection'**
  String get modelSelectionTopicDetection;

  /// No description provided for @modelSelectionTopicDetectionHint.
  ///
  /// In en, this message translates to:
  /// **'Detect conversation topics and intent classification'**
  String get modelSelectionTopicDetectionHint;

  /// No description provided for @modelSelectionMemoryOrganization.
  ///
  /// In en, this message translates to:
  /// **'Memory Organization'**
  String get modelSelectionMemoryOrganization;

  /// No description provided for @modelSelectionMemoryOrganizationHint.
  ///
  /// In en, this message translates to:
  /// **'Organize long-term memory and extract knowledge'**
  String get modelSelectionMemoryOrganizationHint;

  /// No description provided for @modelSelectionContentSummarization.
  ///
  /// In en, this message translates to:
  /// **'Content Summarization'**
  String get modelSelectionContentSummarization;

  /// No description provided for @modelSelectionContentSummarizationHint.
  ///
  /// In en, this message translates to:
  /// **'Generate conversation/document summaries'**
  String get modelSelectionContentSummarizationHint;

  /// No description provided for @modelSelectionEmbeddingHint.
  ///
  /// In en, this message translates to:
  /// **'Generate text embedding vectors'**
  String get modelSelectionEmbeddingHint;

  /// No description provided for @modelSelectionRankingModel.
  ///
  /// In en, this message translates to:
  /// **'Ranking Model'**
  String get modelSelectionRankingModel;

  /// No description provided for @modelSelectionRankingHint.
  ///
  /// In en, this message translates to:
  /// **'Re-rank search results'**
  String get modelSelectionRankingHint;

  /// No description provided for @modelSelectionNoModelsFound.
  ///
  /// In en, this message translates to:
  /// **'No available models found. Please add the corresponding model in Settings first.'**
  String get modelSelectionNoModelsFound;

  /// No description provided for @modelSelectionPickTitle.
  ///
  /// In en, this message translates to:
  /// **'Select Model'**
  String get modelSelectionPickTitle;

  /// No description provided for @systemPrompt.
  ///
  /// In en, this message translates to:
  /// **'System Prompt'**
  String get systemPrompt;

  /// No description provided for @customPromptEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Custom Prompt'**
  String get customPromptEditTitle;

  /// No description provided for @customPromptLength.
  ///
  /// In en, this message translates to:
  /// **'{length} chars'**
  String customPromptLength(Object length);

  /// No description provided for @notSetting.
  ///
  /// In en, this message translates to:
  /// **'not set'**
  String get notSetting;

  /// No description provided for @customPromptHint.
  ///
  /// In en, this message translates to:
  /// **'Content entered here will be injected into the \"User Custom Instruction\" block of the system prompt. Leave empty to skip.'**
  String get customPromptHint;

  /// No description provided for @customPromptHintTemplate.
  ///
  /// In en, this message translates to:
  /// **'For example: prefer concise answers, favor English, emphasize code quality, etc.'**
  String get customPromptHintTemplate;

  /// No description provided for @memoryFormatJustNow.
  ///
  /// In en, this message translates to:
  /// **'Just now'**
  String get memoryFormatJustNow;

  /// No description provided for @memoryFormatMinutesAgo.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min ago'**
  String memoryFormatMinutesAgo(Object minutes);

  /// No description provided for @memoryFormatHoursAgo.
  ///
  /// In en, this message translates to:
  /// **'{hours}h ago'**
  String memoryFormatHoursAgo(Object hours);

  /// No description provided for @memoryFormatDaysAgo.
  ///
  /// In en, this message translates to:
  /// **'{days}d ago'**
  String memoryFormatDaysAgo(Object days);

  /// No description provided for @mediaTypeImage.
  ///
  /// In en, this message translates to:
  /// **'Image'**
  String get mediaTypeImage;

  /// No description provided for @mediaTypeVideo.
  ///
  /// In en, this message translates to:
  /// **'Video'**
  String get mediaTypeVideo;

  /// No description provided for @mediaTypeAudio.
  ///
  /// In en, this message translates to:
  /// **'Audio'**
  String get mediaTypeAudio;

  /// No description provided for @mediaTypeFile.
  ///
  /// In en, this message translates to:
  /// **'File'**
  String get mediaTypeFile;

  /// No description provided for @settingsSectionAbout.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get settingsSectionAbout;

  /// No description provided for @settingsSectionLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsSectionLanguage;

  /// No description provided for @settingsLanguageSystem.
  ///
  /// In en, this message translates to:
  /// **'Follow System'**
  String get settingsLanguageSystem;

  /// No description provided for @settingsLanguageZh.
  ///
  /// In en, this message translates to:
  /// **'简体中文'**
  String get settingsLanguageZh;

  /// No description provided for @settingsLanguageEn.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get settingsLanguageEn;

  /// No description provided for @modelTypeText.
  ///
  /// In en, this message translates to:
  /// **'Text Generation'**
  String get modelTypeText;

  /// No description provided for @modelTypeImage.
  ///
  /// In en, this message translates to:
  /// **'Text-to-Image'**
  String get modelTypeImage;

  /// No description provided for @modelTypeVideo.
  ///
  /// In en, this message translates to:
  /// **'Text-to-Video'**
  String get modelTypeVideo;

  /// No description provided for @modelTypeSpeech.
  ///
  /// In en, this message translates to:
  /// **'Text-to-Speech'**
  String get modelTypeSpeech;

  /// No description provided for @modelTypeEmbedding.
  ///
  /// In en, this message translates to:
  /// **'Embedding'**
  String get modelTypeEmbedding;

  /// No description provided for @modelTypeRanking.
  ///
  /// In en, this message translates to:
  /// **'Ranking'**
  String get modelTypeRanking;

  /// No description provided for @modelTagText.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get modelTagText;

  /// No description provided for @modelTagVision.
  ///
  /// In en, this message translates to:
  /// **'Vision'**
  String get modelTagVision;

  /// No description provided for @modelTagAudible.
  ///
  /// In en, this message translates to:
  /// **'Audio'**
  String get modelTagAudible;

  /// No description provided for @modelTagVideo.
  ///
  /// In en, this message translates to:
  /// **'Video'**
  String get modelTagVideo;

  /// No description provided for @modelTagsOmni.
  ///
  /// In en, this message translates to:
  /// **'Omni-modal'**
  String get modelTagsOmni;

  /// No description provided for @modelTagsTextOnly.
  ///
  /// In en, this message translates to:
  /// **'Text-only'**
  String get modelTagsTextOnly;

  /// No description provided for @toolboxLabel.
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get toolboxLabel;

  /// No description provided for @pluginAppBarTitle.
  ///
  /// In en, this message translates to:
  /// **'Plugins'**
  String get pluginAppBarTitle;

  /// No description provided for @pluginSectionInstalled.
  ///
  /// In en, this message translates to:
  /// **'Installed'**
  String get pluginSectionInstalled;

  /// No description provided for @pluginSectionBundled.
  ///
  /// In en, this message translates to:
  /// **'Bundled Sources'**
  String get pluginSectionBundled;

  /// No description provided for @pluginSectionInstallFromFile.
  ///
  /// In en, this message translates to:
  /// **'Install from File'**
  String get pluginSectionInstallFromFile;

  /// No description provided for @pluginInstallFromFileAction.
  ///
  /// In en, this message translates to:
  /// **'Select .plugin File'**
  String get pluginInstallFromFileAction;

  /// No description provided for @pluginEmpty.
  ///
  /// In en, this message translates to:
  /// **'No plugins found'**
  String get pluginEmpty;

  /// No description provided for @pluginLoadError.
  ///
  /// In en, this message translates to:
  /// **'Failed to load plugins'**
  String get pluginLoadError;

  /// No description provided for @pluginRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get pluginRetry;

  /// No description provided for @pluginInstall.
  ///
  /// In en, this message translates to:
  /// **'Install'**
  String get pluginInstall;

  /// No description provided for @pluginUninstall.
  ///
  /// In en, this message translates to:
  /// **'Uninstall'**
  String get pluginUninstall;

  /// No description provided for @pluginInstalled.
  ///
  /// In en, this message translates to:
  /// **'Installed'**
  String get pluginInstalled;

  /// No description provided for @pluginBundled.
  ///
  /// In en, this message translates to:
  /// **'Bundled'**
  String get pluginBundled;

  /// No description provided for @pluginInstallSuccess.
  ///
  /// In en, this message translates to:
  /// **'Plugin \"{name}\" installed successfully'**
  String pluginInstallSuccess(Object name);

  /// No description provided for @pluginInstallFailed.
  ///
  /// In en, this message translates to:
  /// **'Install failed: {error}'**
  String pluginInstallFailed(Object error);

  /// No description provided for @pluginUninstallSuccess.
  ///
  /// In en, this message translates to:
  /// **'Plugin \"{name}\" uninstalled'**
  String pluginUninstallSuccess(Object name);

  /// No description provided for @pluginUninstallFailed.
  ///
  /// In en, this message translates to:
  /// **'Uninstall failed: {error}'**
  String pluginUninstallFailed(Object error);

  /// No description provided for @pluginUninstallConfirm.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to uninstall \"{name}\"?\nThis will delete the plugin files.'**
  String pluginUninstallConfirm(Object name);

  /// No description provided for @pluginUninstallDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Uninstall Plugin'**
  String get pluginUninstallDialogTitle;

  /// No description provided for @pluginEnableFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to enable plugin \"{name}\"'**
  String pluginEnableFailed(Object name);

  /// No description provided for @pluginByAuthor.
  ///
  /// In en, this message translates to:
  /// **'by {author}'**
  String pluginByAuthor(Object author);

  /// No description provided for @pluginInstallFromZip.
  ///
  /// In en, this message translates to:
  /// **'Install from ZIP'**
  String get pluginInstallFromZip;

  /// No description provided for @pluginInstallConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Install Plugin'**
  String get pluginInstallConfirmTitle;

  /// No description provided for @pluginInvalidZip.
  ///
  /// In en, this message translates to:
  /// **'Invalid plugin package: {error}'**
  String pluginInvalidZip(Object error);

  /// No description provided for @pluginShortcut.
  ///
  /// In en, this message translates to:
  /// **'Plugins'**
  String get pluginShortcut;

  /// No description provided for @statsAppBarTitle.
  ///
  /// In en, this message translates to:
  /// **'Usage Statistics'**
  String get statsAppBarTitle;

  /// No description provided for @statsOverall.
  ///
  /// In en, this message translates to:
  /// **'Overall'**
  String get statsOverall;

  /// No description provided for @statsTotalTokens.
  ///
  /// In en, this message translates to:
  /// **'Total Tokens'**
  String get statsTotalTokens;

  /// No description provided for @statsPromptTokens.
  ///
  /// In en, this message translates to:
  /// **'Prompt'**
  String get statsPromptTokens;

  /// No description provided for @statsCompletionTokens.
  ///
  /// In en, this message translates to:
  /// **'Completion'**
  String get statsCompletionTokens;

  /// No description provided for @statsCacheHitRate.
  ///
  /// In en, this message translates to:
  /// **'Cache Hit Rate'**
  String get statsCacheHitRate;

  /// No description provided for @statsRequests.
  ///
  /// In en, this message translates to:
  /// **'Requests'**
  String get statsRequests;

  /// No description provided for @statsReset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get statsReset;

  /// No description provided for @statsResetConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm Reset'**
  String get statsResetConfirmTitle;

  /// No description provided for @statsResetConfirm.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to reset all usage statistics? This action cannot be undone.'**
  String get statsResetConfirm;

  /// No description provided for @statsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No usage data yet'**
  String get statsEmpty;

  /// No description provided for @statsEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Usage data will appear here after you start chatting with AI models'**
  String get statsEmptySubtitle;

  /// No description provided for @statsShortcut.
  ///
  /// In en, this message translates to:
  /// **'Stats'**
  String get statsShortcut;

  /// No description provided for @conversationSelectMode.
  ///
  /// In en, this message translates to:
  /// **'Select Mode'**
  String get conversationSelectMode;

  /// No description provided for @conversationCurrentMode.
  ///
  /// In en, this message translates to:
  /// **'Current: {mode}'**
  String conversationCurrentMode(Object mode);

  /// No description provided for @conversationSwitchSession.
  ///
  /// In en, this message translates to:
  /// **'Switch Session'**
  String get conversationSwitchSession;

  /// No description provided for @conversationMainSession.
  ///
  /// In en, this message translates to:
  /// **'Main Session'**
  String get conversationMainSession;

  /// No description provided for @planExecuteTitle.
  ///
  /// In en, this message translates to:
  /// **'Execution Plan'**
  String get planExecuteTitle;

  /// No description provided for @subAgentTitle.
  ///
  /// In en, this message translates to:
  /// **'Sub-Agent: {task}'**
  String subAgentTitle(Object task);

  /// No description provided for @subAgentViewSession.
  ///
  /// In en, this message translates to:
  /// **'View Sub-Agent Session'**
  String get subAgentViewSession;

  /// No description provided for @subAgentRunning.
  ///
  /// In en, this message translates to:
  /// **'Running'**
  String get subAgentRunning;

  /// No description provided for @subAgentCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get subAgentCompleted;

  /// No description provided for @subAgentFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get subAgentFailed;

  /// No description provided for @askUserCardTitle.
  ///
  /// In en, this message translates to:
  /// **'Question for you'**
  String get askUserCardTitle;

  /// No description provided for @askUserOtherLabel.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get askUserOtherLabel;

  /// No description provided for @askUserOtherHint.
  ///
  /// In en, this message translates to:
  /// **'Type your own answer…'**
  String get askUserOtherHint;

  /// No description provided for @askUserSubmit.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get askUserSubmit;

  /// No description provided for @askUserCancel.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get askUserCancel;

  /// No description provided for @askUserAnsweredPrefix.
  ///
  /// In en, this message translates to:
  /// **'You answered'**
  String get askUserAnsweredPrefix;

  /// No description provided for @askUserSkipped.
  ///
  /// In en, this message translates to:
  /// **'Skipped'**
  String get askUserSkipped;

  /// No description provided for @readOnlyBannerMessage.
  ///
  /// In en, this message translates to:
  /// **'Running \"{title}\" — this conversation is read-only'**
  String readOnlyBannerMessage(Object title);

  /// No description provided for @readOnlyJumpToRunning.
  ///
  /// In en, this message translates to:
  /// **'Jump'**
  String get readOnlyJumpToRunning;

  /// No description provided for @readOnlyInputDisabledHint.
  ///
  /// In en, this message translates to:
  /// **'Please stop the running conversation first'**
  String get readOnlyInputDisabledHint;

  /// No description provided for @deleteRunningConversationBlocked.
  ///
  /// In en, this message translates to:
  /// **'Conversation is running. Please stop it first.'**
  String get deleteRunningConversationBlocked;

  /// No description provided for @sidebarRunningIndicator.
  ///
  /// In en, this message translates to:
  /// **'Running'**
  String get sidebarRunningIndicator;

  /// No description provided for @modeNormal.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get modeNormal;

  /// No description provided for @modePlan.
  ///
  /// In en, this message translates to:
  /// **'Plan'**
  String get modePlan;

  /// No description provided for @modeAgent.
  ///
  /// In en, this message translates to:
  /// **'Agent'**
  String get modeAgent;

  /// No description provided for @modeAgentCluster.
  ///
  /// In en, this message translates to:
  /// **'Agent Cluster(Beta)'**
  String get modeAgentCluster;

  /// No description provided for @settingsSectionWorkspace.
  ///
  /// In en, this message translates to:
  /// **'Workspaces'**
  String get settingsSectionWorkspace;

  /// No description provided for @settingsWorkspaceManage.
  ///
  /// In en, this message translates to:
  /// **'Manage Workspaces'**
  String get settingsWorkspaceManage;

  /// No description provided for @workspaceNoneActive.
  ///
  /// In en, this message translates to:
  /// **'No active workspace'**
  String get workspaceNoneActive;

  /// No description provided for @workspaceAppBarTitle.
  ///
  /// In en, this message translates to:
  /// **'Workspaces'**
  String get workspaceAppBarTitle;

  /// No description provided for @workspaceEmpty.
  ///
  /// In en, this message translates to:
  /// **'No workspaces yet'**
  String get workspaceEmpty;

  /// No description provided for @workspaceEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Add a folder to let Tessera read and write files in it.'**
  String get workspaceEmptySubtitle;

  /// No description provided for @workspaceAddTitle.
  ///
  /// In en, this message translates to:
  /// **'Add Workspace'**
  String get workspaceAddTitle;

  /// No description provided for @workspacePickFolder.
  ///
  /// In en, this message translates to:
  /// **'Pick Folder'**
  String get workspacePickFolder;

  /// No description provided for @workspaceNameHint.
  ///
  /// In en, this message translates to:
  /// **'Workspace name'**
  String get workspaceNameHint;

  /// No description provided for @workspacePathLabel.
  ///
  /// In en, this message translates to:
  /// **'Path: {path}'**
  String workspacePathLabel(Object path);

  /// No description provided for @workspaceSetActive.
  ///
  /// In en, this message translates to:
  /// **'Set as Active'**
  String get workspaceSetActive;

  /// No description provided for @workspaceRename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get workspaceRename;

  /// No description provided for @workspaceRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove Workspace'**
  String get workspaceRemove;

  /// No description provided for @workspaceActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get workspaceActive;

  /// No description provided for @workspaceSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search files…'**
  String get workspaceSearchHint;

  /// No description provided for @workspaceApprovalTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm File Operation'**
  String get workspaceApprovalTitle;

  /// No description provided for @workspaceApprovalMessage.
  ///
  /// In en, this message translates to:
  /// **'The assistant wants to {action} \"{path}\" in workspace \"{ws}\". Allow?'**
  String workspaceApprovalMessage(Object action, Object path, Object ws);

  /// No description provided for @workspaceApprovalActionWrite.
  ///
  /// In en, this message translates to:
  /// **'write to'**
  String get workspaceApprovalActionWrite;

  /// No description provided for @workspaceApprovalActionEdit.
  ///
  /// In en, this message translates to:
  /// **'edit'**
  String get workspaceApprovalActionEdit;

  /// No description provided for @workspaceApprovalActionMkdir.
  ///
  /// In en, this message translates to:
  /// **'create directory'**
  String get workspaceApprovalActionMkdir;

  /// No description provided for @workspaceApprovalActionDelete.
  ///
  /// In en, this message translates to:
  /// **'delete'**
  String get workspaceApprovalActionDelete;

  /// No description provided for @workspaceApprovalDeny.
  ///
  /// In en, this message translates to:
  /// **'Deny'**
  String get workspaceApprovalDeny;

  /// No description provided for @workspaceApprovalAllow.
  ///
  /// In en, this message translates to:
  /// **'Allow'**
  String get workspaceApprovalAllow;

  /// No description provided for @workspaceUnsupportedPlatform.
  ///
  /// In en, this message translates to:
  /// **'Workspaces are not supported on this platform.'**
  String get workspaceUnsupportedPlatform;

  /// No description provided for @workspaceOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get workspaceOpenSettings;

  /// No description provided for @genImageBubbleGenerated.
  ///
  /// In en, this message translates to:
  /// **'Generated image'**
  String get genImageBubbleGenerated;

  /// No description provided for @genImageBubblePrompt.
  ///
  /// In en, this message translates to:
  /// **'Prompt'**
  String get genImageBubblePrompt;

  /// No description provided for @genImageBubbleModel.
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get genImageBubbleModel;

  /// No description provided for @genImageBubbleCopyPrompt.
  ///
  /// In en, this message translates to:
  /// **'Copy prompt'**
  String get genImageBubbleCopyPrompt;

  /// No description provided for @genImageBubblePromptCopied.
  ///
  /// In en, this message translates to:
  /// **'Prompt copied to clipboard'**
  String get genImageBubblePromptCopied;

  /// No description provided for @genImageBubbleSaveGallery.
  ///
  /// In en, this message translates to:
  /// **'Save to gallery'**
  String get genImageBubbleSaveGallery;

  /// No description provided for @genImageBubbleSavedToGallery.
  ///
  /// In en, this message translates to:
  /// **'Saved to gallery'**
  String get genImageBubbleSavedToGallery;

  /// No description provided for @genImageBubbleSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Save failed: {error}'**
  String genImageBubbleSaveFailed(Object error);

  /// No description provided for @genImageBubbleRegenerate.
  ///
  /// In en, this message translates to:
  /// **'Vary (new seed)'**
  String get genImageBubbleRegenerate;

  /// No description provided for @genImageBubbleRegenerating.
  ///
  /// In en, this message translates to:
  /// **'Varying…'**
  String get genImageBubbleRegenerating;

  /// No description provided for @genImageBubbleRegenerateFailed.
  ///
  /// In en, this message translates to:
  /// **'Variation failed: {error}'**
  String genImageBubbleRegenerateFailed(Object error);

  /// No description provided for @genImageBubbleDetails.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get genImageBubbleDetails;

  /// No description provided for @genImageBubbleSeed.
  ///
  /// In en, this message translates to:
  /// **'Seed'**
  String get genImageBubbleSeed;

  /// No description provided for @genImageBubbleSteps.
  ///
  /// In en, this message translates to:
  /// **'Steps'**
  String get genImageBubbleSteps;

  /// No description provided for @genImageBubbleCfg.
  ///
  /// In en, this message translates to:
  /// **'CFG'**
  String get genImageBubbleCfg;

  /// No description provided for @genImageBubbleSize.
  ///
  /// In en, this message translates to:
  /// **'Size'**
  String get genImageBubbleSize;

  /// No description provided for @genImageBubbleFullscreen.
  ///
  /// In en, this message translates to:
  /// **'Generated image'**
  String get genImageBubbleFullscreen;

  /// No description provided for @genImageBubbleError.
  ///
  /// In en, this message translates to:
  /// **'Image generation failed'**
  String get genImageBubbleError;

  /// No description provided for @genImageBubblePhaseCanvas.
  ///
  /// In en, this message translates to:
  /// **'Setting up the canvas'**
  String get genImageBubblePhaseCanvas;

  /// No description provided for @genImageBubblePhaseComposing.
  ///
  /// In en, this message translates to:
  /// **'Composing the image'**
  String get genImageBubblePhaseComposing;

  /// No description provided for @genImageBubblePhaseDetails.
  ///
  /// In en, this message translates to:
  /// **'Adding some details'**
  String get genImageBubblePhaseDetails;

  /// No description provided for @genImageBubblePhaseAlmostDone.
  ///
  /// In en, this message translates to:
  /// **'Almost done'**
  String get genImageBubblePhaseAlmostDone;

  /// No description provided for @genImageBubbleRegenerateDisabled.
  ///
  /// In en, this message translates to:
  /// **'Vary is only available for images produced by an image-generation provider'**
  String get genImageBubbleRegenerateDisabled;

  /// No description provided for @settingsProviderSdApi.
  ///
  /// In en, this message translates to:
  /// **'Stable Diffusion'**
  String get settingsProviderSdApi;

  /// No description provided for @settingsProviderSdApiHttpWarning.
  ///
  /// In en, this message translates to:
  /// **'Note: the SD(A1111 and its fork) server typically runs on plain HTTP. Browsers may block mixed content — desktop/mobile is fine.'**
  String get settingsProviderSdApiHttpWarning;

  /// No description provided for @modelEditGenerationParamsTitle.
  ///
  /// In en, this message translates to:
  /// **'Stable Diffusion generation parameters'**
  String get modelEditGenerationParamsTitle;

  /// No description provided for @modelEditGenerationParamsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Stored per model. Sampler / scheduler / checkpoint vary by checkpoint — set once and forget.'**
  String get modelEditGenerationParamsSubtitle;

  /// No description provided for @modelEditGenParamSampler.
  ///
  /// In en, this message translates to:
  /// **'Sampler name'**
  String get modelEditGenParamSampler;

  /// No description provided for @modelEditGenParamScheduler.
  ///
  /// In en, this message translates to:
  /// **'Scheduler'**
  String get modelEditGenParamScheduler;

  /// No description provided for @modelEditGenParamCheckpoint.
  ///
  /// In en, this message translates to:
  /// **'Checkpoint name'**
  String get modelEditGenParamCheckpoint;

  /// No description provided for @modelEditGenParamEnableHr.
  ///
  /// In en, this message translates to:
  /// **'Enable Hires fix'**
  String get modelEditGenParamEnableHr;

  /// No description provided for @modelEditGenParamHrScale.
  ///
  /// In en, this message translates to:
  /// **'Hires scale'**
  String get modelEditGenParamHrScale;

  /// No description provided for @modelEditGenParamHrUpscaler.
  ///
  /// In en, this message translates to:
  /// **'Hires upscaler'**
  String get modelEditGenParamHrUpscaler;

  /// No description provided for @modelEditGenParamDenoisingStrength.
  ///
  /// In en, this message translates to:
  /// **'Denoising strength'**
  String get modelEditGenParamDenoisingStrength;

  /// No description provided for @modelEditGenParamRestoreFaces.
  ///
  /// In en, this message translates to:
  /// **'Restore faces'**
  String get modelEditGenParamRestoreFaces;

  /// No description provided for @modelEditGenParamTiling.
  ///
  /// In en, this message translates to:
  /// **'Tiling'**
  String get modelEditGenParamTiling;

  /// No description provided for @settingsSectionNetwork.
  ///
  /// In en, this message translates to:
  /// **'Network'**
  String get settingsSectionNetwork;

  /// No description provided for @settingsWebToolsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Configure network tools: toggle, allowed domains, defaults'**
  String get settingsWebToolsSubtitle;

  /// No description provided for @webSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Network Settings'**
  String get webSettingsTitle;

  /// No description provided for @webFetchToolToggle.
  ///
  /// In en, this message translates to:
  /// **'Enable web_fetch'**
  String get webFetchToolToggle;

  /// No description provided for @webFetchToolToggleSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Allow the model to fetch arbitrary HTTP/HTTPS URLs and convert HTML to Markdown'**
  String get webFetchToolToggleSubtitle;

  /// No description provided for @webSearchToolToggle.
  ///
  /// In en, this message translates to:
  /// **'Enable web_search'**
  String get webSearchToolToggle;

  /// No description provided for @webSearchToolToggleSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Allow the model to query the configured web search engine'**
  String get webSearchToolToggleSubtitle;

  /// No description provided for @webSearchEngineLabel.
  ///
  /// In en, this message translates to:
  /// **'Search engine'**
  String get webSearchEngineLabel;

  /// No description provided for @webSearchEngineSubtitle.
  ///
  /// In en, this message translates to:
  /// **'The active search engine for web_search'**
  String get webSearchEngineSubtitle;

  /// No description provided for @webAllowlistToggle.
  ///
  /// In en, this message translates to:
  /// **'Restrict access by domain allowlist'**
  String get webAllowlistToggle;

  /// No description provided for @webAllowlistToggleSubtitle.
  ///
  /// In en, this message translates to:
  /// **'When enabled, only hosts matching one of the patterns below are allowed. Private/loopback IPs are always blocked (SSRF protection).'**
  String get webAllowlistToggleSubtitle;

  /// No description provided for @webAllowlistEmpty.
  ///
  /// In en, this message translates to:
  /// **'Allowlist is empty. With restriction enabled, all requests will be rejected.'**
  String get webAllowlistEmpty;

  /// No description provided for @webAllowlistAddHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. example.com or *.example.com'**
  String get webAllowlistAddHint;

  /// No description provided for @webAllowlistAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get webAllowlistAdd;

  /// No description provided for @webAllowlistRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get webAllowlistRemove;

  /// No description provided for @webUserAgent.
  ///
  /// In en, this message translates to:
  /// **'Default User-Agent'**
  String get webUserAgent;

  /// No description provided for @webUserAgentHint.
  ///
  /// In en, this message translates to:
  /// **'Used when a tool call doesn\'t specify its own user_agent'**
  String get webUserAgentHint;

  /// No description provided for @webTimeout.
  ///
  /// In en, this message translates to:
  /// **'Default timeout (seconds)'**
  String get webTimeout;

  /// No description provided for @webMaxChars.
  ///
  /// In en, this message translates to:
  /// **'Default max chars (web_fetch)'**
  String get webMaxChars;

  /// No description provided for @webMaxCharsHint.
  ///
  /// In en, this message translates to:
  /// **'Truncated output is annotated with the original length'**
  String get webMaxCharsHint;

  /// No description provided for @webEngineOptions.
  ///
  /// In en, this message translates to:
  /// **'Engine options'**
  String get webEngineOptions;

  /// No description provided for @webEngineOptionsHint.
  ///
  /// In en, this message translates to:
  /// **'Engine-specific query parameters (e.g. Bing: mkt, cc, setlang)'**
  String get webEngineOptionsHint;

  /// No description provided for @webResetDefaults.
  ///
  /// In en, this message translates to:
  /// **'Reset to defaults'**
  String get webResetDefaults;

  /// No description provided for @webResetConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset network settings'**
  String get webResetConfirmTitle;

  /// No description provided for @webResetConfirm.
  ///
  /// In en, this message translates to:
  /// **'Reset all network settings to defaults?'**
  String get webResetConfirm;

  /// No description provided for @webSettingsSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get webSettingsSaved;

  /// No description provided for @webSettingsInvalid.
  ///
  /// In en, this message translates to:
  /// **'Invalid input'**
  String get webSettingsInvalid;

  /// No description provided for @webTestSearchEngine.
  ///
  /// In en, this message translates to:
  /// **'Test'**
  String get webTestSearchEngine;

  /// No description provided for @webTestSearchEngineDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Test search engine'**
  String get webTestSearchEngineDialogTitle;

  /// No description provided for @webTestSearchEngineQueryLabel.
  ///
  /// In en, this message translates to:
  /// **'Test query'**
  String get webTestSearchEngineQueryLabel;

  /// No description provided for @webTestSearchEngineQueryHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. test'**
  String get webTestSearchEngineQueryHint;

  /// No description provided for @webTestSearchEngineRun.
  ///
  /// In en, this message translates to:
  /// **'Run'**
  String get webTestSearchEngineRun;

  /// No description provided for @webTestSearchEngineRunning.
  ///
  /// In en, this message translates to:
  /// **'Running…'**
  String get webTestSearchEngineRunning;

  /// No description provided for @webTestSearchEngineEmpty.
  ///
  /// In en, this message translates to:
  /// **'No results.'**
  String get webTestSearchEngineEmpty;

  /// No description provided for @webTestSearchEngineError.
  ///
  /// In en, this message translates to:
  /// **'Test failed: {error}'**
  String webTestSearchEngineError(Object error);

  /// No description provided for @webTestSearchEngineResultsTitle.
  ///
  /// In en, this message translates to:
  /// **'Results ({count}):'**
  String webTestSearchEngineResultsTitle(Object count);

  /// No description provided for @extraFeaturesTitle.
  ///
  /// In en, this message translates to:
  /// **'Extra Features'**
  String get extraFeaturesTitle;

  /// No description provided for @mcpAppBarTitle.
  ///
  /// In en, this message translates to:
  /// **'MCP Servers'**
  String get mcpAppBarTitle;

  /// No description provided for @mcpShortcut.
  ///
  /// In en, this message translates to:
  /// **'MCP'**
  String get mcpShortcut;

  /// No description provided for @mcpSectionConfigured.
  ///
  /// In en, this message translates to:
  /// **'Configured Servers'**
  String get mcpSectionConfigured;

  /// No description provided for @mcpAddServer.
  ///
  /// In en, this message translates to:
  /// **'Add Server'**
  String get mcpAddServer;

  /// No description provided for @mcpEditServer.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get mcpEditServer;

  /// No description provided for @mcpDeleteServer.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get mcpDeleteServer;

  /// No description provided for @mcpDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete MCP server \"{name}\"?'**
  String mcpDeleteConfirm(Object name);

  /// No description provided for @mcpDeleteDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete MCP Server'**
  String get mcpDeleteDialogTitle;

  /// No description provided for @mcpName.
  ///
  /// In en, this message translates to:
  /// **'Display Name'**
  String get mcpName;

  /// No description provided for @mcpNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Display name is required'**
  String get mcpNameRequired;

  /// No description provided for @mcpEnabled.
  ///
  /// In en, this message translates to:
  /// **'Enabled'**
  String get mcpEnabled;

  /// No description provided for @mcpTransport.
  ///
  /// In en, this message translates to:
  /// **'Transport'**
  String get mcpTransport;

  /// No description provided for @mcpTransportStdio.
  ///
  /// In en, this message translates to:
  /// **'stdio'**
  String get mcpTransportStdio;

  /// No description provided for @mcpTransportHttp.
  ///
  /// In en, this message translates to:
  /// **'HTTP'**
  String get mcpTransportHttp;

  /// No description provided for @mcpCommand.
  ///
  /// In en, this message translates to:
  /// **'Command (absolute path)'**
  String get mcpCommand;

  /// No description provided for @mcpCommandRequired.
  ///
  /// In en, this message translates to:
  /// **'Command is required'**
  String get mcpCommandRequired;

  /// No description provided for @mcpArgs.
  ///
  /// In en, this message translates to:
  /// **'Arguments (one per line)'**
  String get mcpArgs;

  /// No description provided for @mcpArgsHelper.
  ///
  /// In en, this message translates to:
  /// **'One argument per line. Empty lines are ignored.'**
  String get mcpArgsHelper;

  /// No description provided for @mcpCwd.
  ///
  /// In en, this message translates to:
  /// **'Working Directory'**
  String get mcpCwd;

  /// No description provided for @mcpCwdHelper.
  ///
  /// In en, this message translates to:
  /// **'Optional. Falls back to the active workspace when empty.'**
  String get mcpCwdHelper;

  /// Shown under the MCP cwd field when an active workspace is set, so the user can see which path will be used if they leave cwd empty.
  ///
  /// In en, this message translates to:
  /// **'Active workspace: {workspacePath}'**
  String mcpCwdActiveWorkspace(String workspacePath);

  /// No description provided for @mcpCwdNoActiveWorkspace.
  ///
  /// In en, this message translates to:
  /// **'No active workspace. Leave empty and the server will fail to start unless you set this field or activate a workspace in Workspace settings.'**
  String get mcpCwdNoActiveWorkspace;

  /// No description provided for @mcpEnv.
  ///
  /// In en, this message translates to:
  /// **'Environment (KEY=VALUE per line)'**
  String get mcpEnv;

  /// No description provided for @mcpEnvHelper.
  ///
  /// In en, this message translates to:
  /// **'One KEY=VALUE pair per line. Lines without \'=\' are ignored.'**
  String get mcpEnvHelper;

  /// No description provided for @mcpUrl.
  ///
  /// In en, this message translates to:
  /// **'URL'**
  String get mcpUrl;

  /// No description provided for @mcpUrlRequired.
  ///
  /// In en, this message translates to:
  /// **'URL is required'**
  String get mcpUrlRequired;

  /// No description provided for @mcpUrlInvalid.
  ///
  /// In en, this message translates to:
  /// **'URL must start with http:// or https://'**
  String get mcpUrlInvalid;

  /// No description provided for @mcpAuthToken.
  ///
  /// In en, this message translates to:
  /// **'Authorization Token'**
  String get mcpAuthToken;

  /// No description provided for @mcpTestConnection.
  ///
  /// In en, this message translates to:
  /// **'Test Connection'**
  String get mcpTestConnection;

  /// No description provided for @mcpTestSuccess.
  ///
  /// In en, this message translates to:
  /// **'Discovered {count} tool(s).'**
  String mcpTestSuccess(Object count);

  /// No description provided for @mcpTestFailed.
  ///
  /// In en, this message translates to:
  /// **'Connection failed: {error}'**
  String mcpTestFailed(Object error);

  /// No description provided for @mcpTestFirst.
  ///
  /// In en, this message translates to:
  /// **'Please test the connection before saving'**
  String get mcpTestFirst;

  /// No description provided for @mcpAddSuccess.
  ///
  /// In en, this message translates to:
  /// **'MCP server \"{name}\" added'**
  String mcpAddSuccess(Object name);

  /// No description provided for @mcpAddFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed: {error}'**
  String mcpAddFailed(Object error);

  /// No description provided for @mcpConnected.
  ///
  /// In en, this message translates to:
  /// **'Connected ({count} tools)'**
  String mcpConnected(Object count);

  /// No description provided for @mcpDisconnected.
  ///
  /// In en, this message translates to:
  /// **'Disconnected'**
  String get mcpDisconnected;

  /// No description provided for @mcpEmpty.
  ///
  /// In en, this message translates to:
  /// **'No MCP servers configured yet.\nTap + to add one.'**
  String get mcpEmpty;

  /// No description provided for @mcpAbsolutePathRequired.
  ///
  /// In en, this message translates to:
  /// **'Desktop requires an absolute path (e.g. /usr/bin/python or C:\\python.exe)'**
  String get mcpAbsolutePathRequired;

  /// No description provided for @mcpStdioUnsupportedOnPlatform.
  ///
  /// In en, this message translates to:
  /// **'stdio is unavailable on this platform. Switch to HTTP server transport instead.'**
  String get mcpStdioUnsupportedOnPlatform;
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['en', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {


  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en': return AppLocalizationsEn();
    case 'zh': return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.'
  );
}
