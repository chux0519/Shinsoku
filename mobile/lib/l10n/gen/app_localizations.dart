import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_fr.dart';
import 'app_localizations_it.dart';
import 'app_localizations_ja.dart';
import 'app_localizations_ko.dart';
import 'app_localizations_pt.dart';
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
/// import 'gen/app_localizations.dart';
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
  static const List<Locale> supportedLocales = <Locale>[
    Locale('de'),
    Locale('en'),
    Locale('en', 'XA'),
    Locale('es'),
    Locale('fr'),
    Locale('it'),
    Locale('ja'),
    Locale('ko'),
    Locale('pt'),
    Locale('pt', 'BR'),
    Locale('zh'),
    Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans'),
    Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
  ];

  /// Tooltip of back buttons and the accessibility label of the back arrow.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get commonBack;

  /// Button that dismisses a sheet or dialog without changing anything.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// Button that saves the current edit.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get commonSave;

  /// Button or swipe label that deletes an item.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get commonDelete;

  /// Button label and tooltip that copies text to the clipboard.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get commonCopy;

  /// Button that finishes editing the transcript on the Record screen.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get commonDone;

  /// Menu item that empties the transcript text.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get commonClear;

  /// Snack bar action that restores something just deleted.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get commonUndo;

  /// Button that opens the iOS Settings app.
  ///
  /// In en, this message translates to:
  /// **'Open Settings'**
  String get commonOpenSettings;

  /// Bottom tab: the recording screen. One word.
  ///
  /// In en, this message translates to:
  /// **'Record'**
  String get tabRecord;

  /// Bottom tab: the list of saved transcripts. One word.
  ///
  /// In en, this message translates to:
  /// **'Drafts'**
  String get tabDrafts;

  /// Bottom tab: use the phone as a microphone for a computer. One word.
  ///
  /// In en, this message translates to:
  /// **'Desktop'**
  String get tabDesktop;

  /// Bottom tab: app settings. One word.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get tabSettings;

  /// Accessibility label of the switch that chooses which page the second pane shows (Drafts, Desktop, Settings) on a foldable.
  ///
  /// In en, this message translates to:
  /// **'Pane'**
  String get paneSwitcherLabel;

  /// Placeholder in the empty transcript area on the Record screen.
  ///
  /// In en, this message translates to:
  /// **'Tap the microphone and start speaking.'**
  String get recordPlaceholder;

  /// Placeholder in the transcript area while the microphone is open and nothing was heard yet.
  ///
  /// In en, this message translates to:
  /// **'Listening…'**
  String get recordListeningPlaceholder;

  /// Status text while the final text is being produced.
  ///
  /// In en, this message translates to:
  /// **'Processing…'**
  String get recordProcessing;

  /// Accessibility label of the transcript text area.
  ///
  /// In en, this message translates to:
  /// **'Transcript'**
  String get recordTranscriptLabel;

  /// Snack bar after copying the transcript.
  ///
  /// In en, this message translates to:
  /// **'Copied. Insert it from the keyboard or paste it.'**
  String get recordCopied;

  /// Status line after tapping Done on an edited transcript.
  ///
  /// In en, this message translates to:
  /// **'Saved. Insert it from the keyboard.'**
  String get recordSavedInsert;

  /// Status line detail after a recording finished; the text was copied automatically.
  ///
  /// In en, this message translates to:
  /// **'Copied. Paste it anywhere, or insert it from the keyboard.'**
  String get recordResultCopied;

  /// Status when a recording ended early because of a problem.
  ///
  /// In en, this message translates to:
  /// **'Recording stopped'**
  String get recordStopped;

  /// Status detail: the words recognized before a failure are not lost.
  ///
  /// In en, this message translates to:
  /// **'What was heard is kept here and in Drafts.'**
  String get recordHeardTextKept;

  /// Button on the status line that starts a new recording after a failure.
  ///
  /// In en, this message translates to:
  /// **'Record again'**
  String get recordTryAgain;

  /// Status line when idle.
  ///
  /// In en, this message translates to:
  /// **'Ready to record'**
  String get recordStatusReady;

  /// Status line while recording.
  ///
  /// In en, this message translates to:
  /// **'Listening'**
  String get recordStatusListening;

  /// Detail under the Listening status.
  ///
  /// In en, this message translates to:
  /// **'Tap stop when you are done speaking.'**
  String get recordStatusListeningDetail;

  /// Status line and accessibility label while the recording is turned into text.
  ///
  /// In en, this message translates to:
  /// **'Transcribing'**
  String get recordStatusTranscribing;

  /// Status line after a recording was turned into text.
  ///
  /// In en, this message translates to:
  /// **'Recording transcribed'**
  String get recordTranscribed;

  /// Detail while the recording is sent to the speech provider.
  ///
  /// In en, this message translates to:
  /// **'Uploading recorded audio to the selected provider.'**
  String get recordTranscribingDetail;

  /// Status line when a recording could not start or finish.
  ///
  /// In en, this message translates to:
  /// **'Recording failed'**
  String get recordFailed;

  /// Status line when the microphone permission is denied.
  ///
  /// In en, this message translates to:
  /// **'Microphone access is off'**
  String get recordMicOffLabel;

  /// Detail telling how to fix the denied microphone permission.
  ///
  /// In en, this message translates to:
  /// **'Allow microphone access in iOS Settings, then try recording again.'**
  String get recordMicOffDetail;

  /// Detail when the recorder cannot start.
  ///
  /// In en, this message translates to:
  /// **'Microphone permission was granted but the recorder is not ready. Try again.'**
  String get recordRecorderNotReady;

  /// Status line when no speech provider key is saved.
  ///
  /// In en, this message translates to:
  /// **'Provider settings required'**
  String get recordKeyRequiredLabel;

  /// Detail asking for an API key. Bailian and Soniox are provider names.
  ///
  /// In en, this message translates to:
  /// **'Save a Bailian or Soniox API key before recording.'**
  String get recordKeyRequiredDetail;

  /// Accessibility label of the profile selector under the transcript.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get recordProfileLabel;

  /// Accessibility label of the record button when idle.
  ///
  /// In en, this message translates to:
  /// **'Start recording'**
  String get recordButtonStart;

  /// Accessibility label of the record button while recording.
  ///
  /// In en, this message translates to:
  /// **'Stop recording'**
  String get recordButtonStop;

  /// Accessibility label of the record button when it cannot be used.
  ///
  /// In en, this message translates to:
  /// **'Recording unavailable'**
  String get recordButtonUnavailable;

  /// Line under the status: the active profile and why it is active. {why} is one of the next three strings.
  ///
  /// In en, this message translates to:
  /// **'{name} · {why}'**
  String profileReasonLine(String name, String why);

  /// Why the profile is active: the user picked it.
  ///
  /// In en, this message translates to:
  /// **'set by you'**
  String get profileReasonManual;

  /// Why the profile is active: a Shortcuts automation set it.
  ///
  /// In en, this message translates to:
  /// **'set by automation'**
  String get profileReasonAutomation;

  /// Why the profile is active: it is the default.
  ///
  /// In en, this message translates to:
  /// **'default'**
  String get profileReasonDefault;

  /// Page title of the saved transcripts list.
  ///
  /// In en, this message translates to:
  /// **'Drafts'**
  String get draftsTitle;

  /// Empty state of the Drafts list.
  ///
  /// In en, this message translates to:
  /// **'Your transcripts appear here after you record.'**
  String get draftsEmpty;

  /// Date group heading.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get draftsToday;

  /// Date group heading.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get draftsYesterday;

  /// Tooltip of the copy button on a draft row.
  ///
  /// In en, this message translates to:
  /// **'Copy draft'**
  String get draftsCopyDraft;

  /// Snack bar after deleting a draft.
  ///
  /// In en, this message translates to:
  /// **'Draft deleted'**
  String get draftsDeleted;

  /// Snack bar after copying a draft.
  ///
  /// In en, this message translates to:
  /// **'Draft copied to clipboard.'**
  String get draftsCopied;

  /// Title of the draft editor page.
  ///
  /// In en, this message translates to:
  /// **'Draft'**
  String get draftEditorTitle;

  /// Caption in the draft editor: when it was recorded and with which profile.
  ///
  /// In en, this message translates to:
  /// **'{time} · {profile}'**
  String draftEditorCaptured(String time, String profile);

  /// Page title.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// Section label for speech recognition settings.
  ///
  /// In en, this message translates to:
  /// **'Recognition'**
  String get settingsSectionRecognition;

  /// Settings row title.
  ///
  /// In en, this message translates to:
  /// **'Microphone access'**
  String get settingsMicrophoneTitle;

  /// Row subtitle when the microphone permission is granted.
  ///
  /// In en, this message translates to:
  /// **'Allowed for voice capture'**
  String get settingsMicrophoneAllowed;

  /// Row subtitle when the microphone permission is not granted.
  ///
  /// In en, this message translates to:
  /// **'Tap to allow microphone access'**
  String get settingsMicrophoneTapToAllow;

  /// Accessibility label of the provider switch (Bailian / Soniox).
  ///
  /// In en, this message translates to:
  /// **'Speech provider'**
  String get settingsSpeechProvider;

  /// Settings row: use an AI model to clean up or translate the transcript.
  ///
  /// In en, this message translates to:
  /// **'Text post-processing'**
  String get settingsPostProcessingTitle;

  /// Subtitle of the post-processing row. {model} is a model name.
  ///
  /// In en, this message translates to:
  /// **'Use {model} for cleanup or translation'**
  String settingsPostProcessingSubtitle(String model);

  /// Settings row title.
  ///
  /// In en, this message translates to:
  /// **'Cloud processing'**
  String get settingsCloudTitle;

  /// Row subtitle when an API key is stored.
  ///
  /// In en, this message translates to:
  /// **'Provider credentials are saved'**
  String get settingsCloudSaved;

  /// Row subtitle when no API key is stored.
  ///
  /// In en, this message translates to:
  /// **'Save provider credentials before real transcription'**
  String get settingsCloudNotSaved;

  /// Status while stored settings load.
  ///
  /// In en, this message translates to:
  /// **'Loading saved settings'**
  String get settingsLoading;

  /// Field label for the Soniox real-time model name.
  ///
  /// In en, this message translates to:
  /// **'Realtime model'**
  String get settingsRealtimeModel;

  /// Label and accessibility label of the Bailian mode switch.
  ///
  /// In en, this message translates to:
  /// **'Recognition mode'**
  String get settingsRecognitionMode;

  /// Mode option: text appears while speaking.
  ///
  /// In en, this message translates to:
  /// **'Streaming'**
  String get settingsModeStreaming;

  /// Field label for the streaming recognition model name.
  ///
  /// In en, this message translates to:
  /// **'Streaming ASR model'**
  String get settingsStreamingModel;

  /// Field label for the batch recognition model name.
  ///
  /// In en, this message translates to:
  /// **'Qwen-ASR batch model'**
  String get settingsBatchModel;

  /// Field label for the API address.
  ///
  /// In en, this message translates to:
  /// **'OpenAI-compatible base URL'**
  String get settingsBaseUrl;

  /// Settings section label: post-processing (polishing) of the transcript with a language model.
  ///
  /// In en, this message translates to:
  /// **'Post-processing'**
  String get settingsSectionPostProcessing;

  /// Settings row title: which service post-processes the text.
  ///
  /// In en, this message translates to:
  /// **'Provider'**
  String get settingsPolishProvider;

  /// Post-processing provider option: any server that speaks the OpenAI chat API.
  ///
  /// In en, this message translates to:
  /// **'Custom (OpenAI-compatible)'**
  String get settingsPolishProviderCustom;

  /// Title of the sheet that lists post-processing providers.
  ///
  /// In en, this message translates to:
  /// **'Post-processing provider'**
  String get settingsPolishProviderSheetTitle;

  /// Toggle: post-processing uses the same Bailian API key as recognition.
  ///
  /// In en, this message translates to:
  /// **'Same key as recognition'**
  String get settingsPolishSameKey;

  /// Subtitle of the same-key toggle.
  ///
  /// In en, this message translates to:
  /// **'Uses the Bailian API key above'**
  String get settingsPolishSameKeySubtitle;

  /// Field label: the post-processing model id.
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get settingsPolishModel;

  /// Button: open the list of models from the provider.
  ///
  /// In en, this message translates to:
  /// **'Browse models'**
  String get settingsPolishBrowse;

  /// Button: send one short request with the chosen model to check it works.
  ///
  /// In en, this message translates to:
  /// **'Test'**
  String get settingsPolishTest;

  /// Status while the post-processing test runs.
  ///
  /// In en, this message translates to:
  /// **'Testing…'**
  String get settingsPolishTesting;

  /// Status after a successful post-processing test. {model} is the model id.
  ///
  /// In en, this message translates to:
  /// **'“{model}” answered. Post-processing works.'**
  String settingsPolishTestOk(String model);

  /// Status title after a failed post-processing test; the reason follows as detail.
  ///
  /// In en, this message translates to:
  /// **'Test failed'**
  String get settingsPolishTestFailed;

  /// Warning under the post-processing base URL: not a web address.
  ///
  /// In en, this message translates to:
  /// **'Enter an address that starts with https://'**
  String get settingsPolishBaseInvalid;

  /// Warning under the base URL: plain http to a public server is blocked.
  ///
  /// In en, this message translates to:
  /// **'Plain http works only for a server on your local network. Use https.'**
  String get settingsPolishBaseInsecure;

  /// Warning under the base URL: the path has no API version segment such as /v1.
  ///
  /// In en, this message translates to:
  /// **'No version in the address (like /v1). Most providers need it.'**
  String get settingsPolishBaseNoVersion;

  /// Note under the base URL: a server on the local network works in the app only.
  ///
  /// In en, this message translates to:
  /// **'Local server: works in the app. The keyboard can\'t reach it and inserts your words as said.'**
  String get settingsPolishBaseLocal;

  /// Note for a custom post-processing server. {host} is the server's host name.
  ///
  /// In en, this message translates to:
  /// **'Your key and dictated text go to {host}.'**
  String settingsPolishCustomHost(String host);

  /// Warning under the model field: the saved model id is not in the provider's latest list. {model} is the id.
  ///
  /// In en, this message translates to:
  /// **'“{model}” isn\'t in this provider\'s list. Choose another model.'**
  String settingsPolishModelMissing(String model);

  /// Warning under the model field: the provider rejected this model during a recent dictation. {model} is the id.
  ///
  /// In en, this message translates to:
  /// **'“{model}” was unavailable in a recent dictation. Choose another model.'**
  String settingsPolishModelFlagged(String model);

  /// Title of the model browser sheet.
  ///
  /// In en, this message translates to:
  /// **'Models'**
  String get polishModelsTitle;

  /// Search field in the model browser; the text can also be used as a model id.
  ///
  /// In en, this message translates to:
  /// **'Search or type a model id'**
  String get polishModelsSearch;

  /// Row in the model browser: use the typed text as the model id. {id} is the typed id.
  ///
  /// In en, this message translates to:
  /// **'Use “{id}”'**
  String polishModelsUse(String id);

  /// Toggle in the model browser: also show models that look like speech, image or embedding models.
  ///
  /// In en, this message translates to:
  /// **'Show all models'**
  String get polishModelsShowAll;

  /// Subtitle of the show-all toggle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 hidden: speech, image or embedding} other{{count} hidden: speech, image or embedding}}'**
  String polishModelsShowAllSubtitle(int count);

  /// Button: fetch the model list again.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get polishModelsRefresh;

  /// Status while the model list loads.
  ///
  /// In en, this message translates to:
  /// **'Loading models…'**
  String get polishModelsLoading;

  /// Caption: when the shown model list was fetched.
  ///
  /// In en, this message translates to:
  /// **'List from {date}'**
  String polishModelsListFrom(DateTime date);

  /// Model browser: nothing matches the search.
  ///
  /// In en, this message translates to:
  /// **'No models match. You can still use the id you typed.'**
  String get polishModelsEmpty;

  /// Model browser error: the provider rejected the API key.
  ///
  /// In en, this message translates to:
  /// **'The provider did not accept the key. Check it, then refresh.'**
  String get polishModelsErrKey;

  /// Model browser error: the provider has no model list endpoint.
  ///
  /// In en, this message translates to:
  /// **'This provider has no model list. Type the model id.'**
  String get polishModelsErrNoList;

  /// Model browser error: the list took too long.
  ///
  /// In en, this message translates to:
  /// **'The model list took too long. Try again.'**
  String get polishModelsErrTimeout;

  /// Model browser error: no connection to the provider.
  ///
  /// In en, this message translates to:
  /// **'Can\'t reach the provider. Check your connection.'**
  String get polishModelsErrNetwork;

  /// Model browser error: any other failure.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load the model list. Type the model id or try again.'**
  String get polishModelsErrOther;

  /// Badge on a model that reasons before answering (slower).
  ///
  /// In en, this message translates to:
  /// **'Reasoning'**
  String get polishModelsReasoning;

  /// Badge: the model's context window in thousands of tokens.
  ///
  /// In en, this message translates to:
  /// **'{k}K context'**
  String polishModelsContext(int k);

  /// Field label for the real-time WebSocket address.
  ///
  /// In en, this message translates to:
  /// **'Realtime WebSocket URL'**
  String get settingsRealtimeUrl;

  /// Snack bar when saving failed. {reason} is a short explanation sentence.
  ///
  /// In en, this message translates to:
  /// **'Settings were not saved. {reason}'**
  String settingsSaveFailed(String reason);

  /// Section label for voice profiles.
  ///
  /// In en, this message translates to:
  /// **'Profiles'**
  String get settingsSectionProfiles;

  /// Row that creates a new profile.
  ///
  /// In en, this message translates to:
  /// **'Add profile'**
  String get settingsAddProfile;

  /// Row and page title: switch profile automatically when an app opens.
  ///
  /// In en, this message translates to:
  /// **'Use in apps'**
  String get settingsUseInApps;

  /// Subtitle of the Use in apps row.
  ///
  /// In en, this message translates to:
  /// **'Switch profile when you open an app'**
  String get settingsUseInAppsSubtitle;

  /// Row and page title: choose a profile per kind of text field.
  ///
  /// In en, this message translates to:
  /// **'Field rules'**
  String get settingsFieldRules;

  /// Subtitle listing the field kinds.
  ///
  /// In en, this message translates to:
  /// **'Search, web address, email, message'**
  String get settingsFieldRulesSubtitle;

  /// Section label for the keyboard.
  ///
  /// In en, this message translates to:
  /// **'Keyboard'**
  String get settingsSectionKeyboard;

  /// Row title: how to add the Shinsoku keyboard.
  ///
  /// In en, this message translates to:
  /// **'Keyboard setup'**
  String get settingsKeyboardSetup;

  /// Subtitle of the keyboard setup row.
  ///
  /// In en, this message translates to:
  /// **'Add Shinsoku and allow Full Access'**
  String get settingsKeyboardSetupSubtitle;

  /// Switch row in Settings › Keyboard (kb-inline-01 kill switch). Exact name: the keyboard setup text and the App Review notes refer to it.
  ///
  /// In en, this message translates to:
  /// **'Record inside the keyboard'**
  String get settingsRecordInKeyboard;

  /// Subtitle of the Record inside the keyboard switch: what happens when it is off.
  ///
  /// In en, this message translates to:
  /// **'When off, the keyboard opens Shinsoku to record.'**
  String get settingsRecordInKeyboardSubtitle;

  /// Field label for the provider API key.
  ///
  /// In en, this message translates to:
  /// **'API key'**
  String get settingsApiKey;

  /// Tooltip of the button that reveals the API key.
  ///
  /// In en, this message translates to:
  /// **'Show key'**
  String get settingsShowKey;

  /// Tooltip of the button that hides the API key.
  ///
  /// In en, this message translates to:
  /// **'Hide key'**
  String get settingsHideKey;

  /// Page title of the keyboard setup guide.
  ///
  /// In en, this message translates to:
  /// **'Keyboard'**
  String get keyboardSetupTitle;

  /// Intro line of the keyboard setup guide.
  ///
  /// In en, this message translates to:
  /// **'Use Shinsoku from any text field.'**
  String get keyboardSetupIntro;

  /// Step 1. Use the exact iOS menu names of this language.
  ///
  /// In en, this message translates to:
  /// **'Open Settings › General › Keyboard › Keyboards.'**
  String get keyboardStep1;

  /// Step 2. Use the exact iOS button name of this language.
  ///
  /// In en, this message translates to:
  /// **'Tap Add New Keyboard and choose Shinsoku.'**
  String get keyboardStep2;

  /// Step 3. Use the exact iOS switch name of this language.
  ///
  /// In en, this message translates to:
  /// **'Tap Shinsoku and turn on Allow Full Access, so the keyboard can record and insert your text.'**
  String get keyboardStep3;

  /// Paragraph under the keyboard setup steps: why Full Access is needed, what is sent where, the kill switch. “Record inside the keyboard” is the Settings row name.
  ///
  /// In en, this message translates to:
  /// **'Why Full Access? To let you dictate right in the keyboard, Shinsoku records with the microphone permission you gave the app. Only while you dictate, the audio goes straight to the speech provider you chose and the text to your AI service, or recognition runs on this iPhone with no network. Nothing goes to Potafree. A dictation that is not finished stays on this iPhone until you insert or discard it. Turn off “Record inside the keyboard” in Settings and the keyboard opens the app to record instead.'**
  String get keyboardFullAccessWhy;

  /// Intro of the Use in apps page. Shortcuts is the iOS app name.
  ///
  /// In en, this message translates to:
  /// **'Shinsoku can switch profile by itself when you open an app. Shortcuts watches for the app; Shinsoku sets the profile.'**
  String get useInAppsSummary;

  /// Section label for the automation that runs when an app opens.
  ///
  /// In en, this message translates to:
  /// **'When the app is opened'**
  String get useInAppsWhenOpened;

  /// Section label for the automation that runs when an app closes.
  ///
  /// In en, this message translates to:
  /// **'When the app is closed'**
  String get useInAppsWhenClosed;

  /// Step. Use the exact iOS names of this language.
  ///
  /// In en, this message translates to:
  /// **'In Shortcuts, open Automation and tap New Automation.'**
  String get useInAppsOpenStep1;

  /// Step. Use the exact iOS names of this language.
  ///
  /// In en, this message translates to:
  /// **'Choose App, pick the app, and select Is Opened. Turn on Run Immediately.'**
  String get useInAppsOpenStep2;

  /// Step. 'Set Shinsoku Profile' is the action name shown in Shortcuts.
  ///
  /// In en, this message translates to:
  /// **'Add the action Set Shinsoku Profile and choose the profile for that app.'**
  String get useInAppsOpenStep3;

  /// Step. Use the exact iOS names of this language.
  ///
  /// In en, this message translates to:
  /// **'Add a second automation for the same app and select Is Closed. Turn on Run Immediately.'**
  String get useInAppsCloseStep1;

  /// Step.
  ///
  /// In en, this message translates to:
  /// **'Add Set Shinsoku Profile and choose your default profile, so other apps go back to it.'**
  String get useInAppsCloseStep2;

  /// Note under the steps.
  ///
  /// In en, this message translates to:
  /// **'You can also tap the profile name in the keyboard to switch. It stays until an automation runs again.'**
  String get useInAppsKeyboardNote;

  /// Note under the steps: the app adds one Shortcuts action per profile by itself. The quoted example must match the Shortcuts phrase 'Switch ${applicationName} to ${profile}' in this language; 'Chat' is an example profile name.
  ///
  /// In en, this message translates to:
  /// **'Each profile also has a ready-made action in the Shortcuts app, such as “Switch Shinsoku to Chat”. No setup needed.'**
  String get useInAppsReadyMade;

  /// Warning on old iOS versions.
  ///
  /// In en, this message translates to:
  /// **'The Shortcuts actions need iOS 16 or later.'**
  String get useInAppsIosNote;

  /// Button that opens the Shortcuts app.
  ///
  /// In en, this message translates to:
  /// **'Open Shortcuts'**
  String get useInAppsOpenShortcuts;

  /// Page title.
  ///
  /// In en, this message translates to:
  /// **'Field rules'**
  String get fieldRulesTitle;

  /// Intro of the Field rules page.
  ///
  /// In en, this message translates to:
  /// **'Use a profile automatically in certain kinds of field. It applies only when you have not picked a profile in the keyboard and no automation has set one.'**
  String get fieldRulesSummary;

  /// Choice meaning no profile rule for this kind of field.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get fieldRulesNone;

  /// Kind of text field: a search box.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get fieldKindSearch;

  /// Kind of text field: a URL box.
  ///
  /// In en, this message translates to:
  /// **'Web address'**
  String get fieldKindUrl;

  /// Kind of text field: an email address or email body.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get fieldKindEmail;

  /// Kind of text field: a chat message.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get fieldKindMessage;

  /// Sheet title.
  ///
  /// In en, this message translates to:
  /// **'New profile'**
  String get profileNewTitle;

  /// Add-profile chooser row: a new profile with the default instruction.
  ///
  /// In en, this message translates to:
  /// **'Blank'**
  String get profileBlankTitle;

  /// Subtitle of the Blank row.
  ///
  /// In en, this message translates to:
  /// **'Start from the default instruction'**
  String get profileBlankSubtitle;

  /// Add-profile chooser row and the title of the target-language list.
  ///
  /// In en, this message translates to:
  /// **'Translate to…'**
  String get profileTranslateTitle;

  /// Subtitle of the Translate to… row.
  ///
  /// In en, this message translates to:
  /// **'Speech comes out in the language you pick'**
  String get profileTranslateSubtitle;

  /// Name of a translation profile created from the target list. {language} is the target language in its own name (日本語, Deutsch).
  ///
  /// In en, this message translates to:
  /// **'To {language}'**
  String profileTranslateToName(String language);

  /// List description of a translation profile whose instruction is unchanged. {language} is the target language in its own name.
  ///
  /// In en, this message translates to:
  /// **'Translate speech into {language}'**
  String profileTranslateToDescription(String language);

  /// Name of a duplicated profile. {name} is the original name.
  ///
  /// In en, this message translates to:
  /// **'{name} copy'**
  String profileCopyName(String name);

  /// Button in the profile editor that opens a new profile prefilled with a copy.
  ///
  /// In en, this message translates to:
  /// **'Duplicate profile'**
  String get profileDuplicate;

  /// Sheet title.
  ///
  /// In en, this message translates to:
  /// **'Edit profile'**
  String get profileEditTitle;

  /// Field label for the profile name.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get profileNameLabel;

  /// Field label for the instruction given to the AI model.
  ///
  /// In en, this message translates to:
  /// **'Post-processing prompt'**
  String get profilePromptLabel;

  /// Helper text with an example instruction.
  ///
  /// In en, this message translates to:
  /// **'Example: Translate Chinese speech into natural English.'**
  String get profilePromptHelper;

  /// Label and accessibility label of what is typed after the inserted text.
  ///
  /// In en, this message translates to:
  /// **'After the text'**
  String get profileAfterText;

  /// Option: add nothing after the text.
  ///
  /// In en, this message translates to:
  /// **'Nothing'**
  String get profileSuffixNothing;

  /// Option: add a space after the text.
  ///
  /// In en, this message translates to:
  /// **'Space'**
  String get profileSuffixSpace;

  /// Option: add a line break after the text.
  ///
  /// In en, this message translates to:
  /// **'New line'**
  String get profileSuffixNewLine;

  /// Switch title: insert the text without a review step.
  ///
  /// In en, this message translates to:
  /// **'Auto commit'**
  String get profileAutoCommit;

  /// Switch subtitle.
  ///
  /// In en, this message translates to:
  /// **'Insert without a review step'**
  String get profileAutoCommitSubtitle;

  /// Button and dialog title that deletes a profile.
  ///
  /// In en, this message translates to:
  /// **'Delete profile'**
  String get profileDelete;

  /// Confirmation question. {name} is the profile name.
  ///
  /// In en, this message translates to:
  /// **'Delete \"{name}\"?'**
  String profileDeleteConfirm(String name);

  /// Snack bar when trying to delete the last profile.
  ///
  /// In en, this message translates to:
  /// **'Keep at least one profile'**
  String get profileKeepOne;

  /// Name given to a profile saved without a name.
  ///
  /// In en, this message translates to:
  /// **'Untitled'**
  String get profileUntitled;

  /// Default instruction for a new profile. It is sent to an AI model; keep it a clear instruction.
  ///
  /// In en, this message translates to:
  /// **'Clean up the transcript. Return only the final text.'**
  String get profileDefaultIntent;

  /// Name of the built-in profile for plain dictation.
  ///
  /// In en, this message translates to:
  /// **'Dictation'**
  String get profileDictationName;

  /// Instruction of the Dictation profile.
  ///
  /// In en, this message translates to:
  /// **'Clean speech into natural prose'**
  String get profileDictationIntent;

  /// Name of the built-in profile for chat messages.
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get profileChatName;

  /// Instruction of the Chat profile.
  ///
  /// In en, this message translates to:
  /// **'Make the text concise and conversational'**
  String get profileChatIntent;

  /// Name of the built-in profile that holds text for manual review.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get profileReviewName;

  /// Description of the Review profile.
  ///
  /// In en, this message translates to:
  /// **'Hold transcript for manual review'**
  String get profileReviewIntent;

  /// One-line description of the built-in translation profiles (ZH -> EN, Translate -> EN, …) in the profile list. Their instruction to the AI model stays English; this text replaces it in the list while the instruction is unchanged.
  ///
  /// In en, this message translates to:
  /// **'Translate speech into English'**
  String get profileTranslationDescription;

  /// Name of the built-in Chinese-to-English profile.
  ///
  /// In en, this message translates to:
  /// **'ZH -> EN'**
  String get profileZhToEnName;

  /// Instruction of the ZH -> EN profile. It is sent to an AI model; keep it a clear instruction in English.
  ///
  /// In en, this message translates to:
  /// **'Translate Chinese speech into natural English. Preserve the meaning, keep it concise, and return only the English text.'**
  String get profileZhToEnIntent;

  /// Name of the built-in profile that translates speech in any language into English (devices whose language has no own translation profile, e.g. English).
  ///
  /// In en, this message translates to:
  /// **'Translate -> EN'**
  String get profileTranslateToEnName;

  /// Instruction of the Translate -> EN profile. It is sent to an AI model; keep it a clear instruction in English.
  ///
  /// In en, this message translates to:
  /// **'Translate the speech into natural English, whatever language it is in. Preserve the meaning, keep it concise, and return only the English text.'**
  String get profileTranslateToEnIntent;

  /// Name of the built-in Japanese-to-English profile (devices set to Japanese). Translators: use the short form your language uses for "Japanese to English".
  ///
  /// In en, this message translates to:
  /// **'JA -> EN'**
  String get profileJaToEnName;

  /// Instruction of the JA -> EN profile. It is sent to an AI model; keep it a clear instruction in English.
  ///
  /// In en, this message translates to:
  /// **'Translate Japanese speech into natural English. Preserve the meaning, keep it concise, and return only the English text.'**
  String get profileJaToEnIntent;

  /// Name of the built-in Korean-to-English profile (devices set to Korean). Translators: use the short form your language uses for "Korean to English".
  ///
  /// In en, this message translates to:
  /// **'KO -> EN'**
  String get profileKoToEnName;

  /// Instruction of the KO -> EN profile. It is sent to an AI model; keep it a clear instruction in English.
  ///
  /// In en, this message translates to:
  /// **'Translate Korean speech into natural English. Preserve the meaning, keep it concise, and return only the English text.'**
  String get profileKoToEnIntent;

  /// Name of the built-in German-to-English profile (devices set to German). Translators: use the short form your language uses for "German to English".
  ///
  /// In en, this message translates to:
  /// **'DE -> EN'**
  String get profileDeToEnName;

  /// Instruction of the DE -> EN profile. It is sent to an AI model; keep it a clear instruction in English.
  ///
  /// In en, this message translates to:
  /// **'Translate German speech into natural English. Preserve the meaning, keep it concise, and return only the English text.'**
  String get profileDeToEnIntent;

  /// Name of the built-in Spanish-to-English profile (devices set to Spanish). Translators: use the short form your language uses for "Spanish to English".
  ///
  /// In en, this message translates to:
  /// **'ES -> EN'**
  String get profileEsToEnName;

  /// Instruction of the ES -> EN profile. It is sent to an AI model; keep it a clear instruction in English.
  ///
  /// In en, this message translates to:
  /// **'Translate Spanish speech into natural English. Preserve the meaning, keep it concise, and return only the English text.'**
  String get profileEsToEnIntent;

  /// Name of the built-in French-to-English profile (devices set to French). Translators: use the short form your language uses for "French to English".
  ///
  /// In en, this message translates to:
  /// **'FR -> EN'**
  String get profileFrToEnName;

  /// Instruction of the FR -> EN profile. It is sent to an AI model; keep it a clear instruction in English.
  ///
  /// In en, this message translates to:
  /// **'Translate French speech into natural English. Preserve the meaning, keep it concise, and return only the English text.'**
  String get profileFrToEnIntent;

  /// Name of the built-in Portuguese-to-English profile (devices set to Portuguese). Translators: use the short form your language uses for "Portuguese to English".
  ///
  /// In en, this message translates to:
  /// **'PT -> EN'**
  String get profilePtToEnName;

  /// Instruction of the PT -> EN profile. It is sent to an AI model; keep it a clear instruction in English.
  ///
  /// In en, this message translates to:
  /// **'Translate Portuguese speech into natural English. Preserve the meaning, keep it concise, and return only the English text.'**
  String get profilePtToEnIntent;

  /// Name of the built-in Italian-to-English profile (devices set to Italian). Translators: use the short form your language uses for "Italian to English".
  ///
  /// In en, this message translates to:
  /// **'IT -> EN'**
  String get profileItToEnName;

  /// Instruction of the IT -> EN profile. It is sent to an AI model; keep it a clear instruction in English.
  ///
  /// In en, this message translates to:
  /// **'Translate Italian speech into natural English. Preserve the meaning, keep it concise, and return only the English text.'**
  String get profileItToEnIntent;

  /// Snack bar when a second recording is requested.
  ///
  /// In en, this message translates to:
  /// **'Shinsoku is already recording.'**
  String get shellAlreadyRecording;

  /// Snack bar when a profile needs post-processing and it was switched on. {profile} is the profile name.
  ///
  /// In en, this message translates to:
  /// **'Text post-processing enabled for {profile}.'**
  String shellPostProcessingEnabled(String profile);

  /// Snack bar when switching post-processing on failed. {reason} is a short explanation sentence.
  ///
  /// In en, this message translates to:
  /// **'Post-processing setting was not saved. {reason}'**
  String shellPostProcessingNotSaved(String reason);

  /// Snack bar when copying failed. {reason} is a short explanation sentence.
  ///
  /// In en, this message translates to:
  /// **'Could not copy the text. {reason}'**
  String shellClipboardFailed(String reason);

  /// Friendly error: a request timed out.
  ///
  /// In en, this message translates to:
  /// **'The provider took too long to answer. Check your connection and try again.'**
  String get failureTimeout;

  /// Friendly error: network failure.
  ///
  /// In en, this message translates to:
  /// **'No connection to the provider. Check your network and try again.'**
  String get failureNetwork;

  /// Friendly error: a streaming connection dropped.
  ///
  /// In en, this message translates to:
  /// **'The connection was lost. Try again.'**
  String get failureConnectionLost;

  /// Friendly error: provider key missing.
  ///
  /// In en, this message translates to:
  /// **'No API key is saved. Add one in Settings.'**
  String get failureKeyMissing;

  /// Friendly error: key rejected.
  ///
  /// In en, this message translates to:
  /// **'The provider did not accept your API key. Check it in Settings.'**
  String get failureKeyInvalid;

  /// Friendly error: the post-processing model was removed or is not available to this key. The recording's text is kept. {model} is the model id, e.g. qwen-flash.
  ///
  /// In en, this message translates to:
  /// **'Model “{model}” is no longer available. Choose another in Settings.'**
  String failureModelUnavailable(String model);

  /// Friendly error: the post-processing server answered 404 for the chat address (usually a base URL without /v1). The recording's text is kept.
  ///
  /// In en, this message translates to:
  /// **'The post-processing server did not find this address. Check the base URL in Settings.'**
  String get failurePolishEndpointNotFound;

  /// Friendly error: quota or rate limit.
  ///
  /// In en, this message translates to:
  /// **'The provider reports no quota left or too many requests. Check your account.'**
  String get failureQuota;

  /// Failure line when the recognition or post-processing server refused (quota, rate limit, a relay's limit) with its own readable message. {message} is the server's text, shown as is (often English).
  ///
  /// In en, this message translates to:
  /// **'Provider: {message}'**
  String failureProviderMessage(String message);

  /// Friendly error: empty result.
  ///
  /// In en, this message translates to:
  /// **'No speech was recognized. Try again.'**
  String get failureNothingHeard;

  /// Friendly error: recorder problem.
  ///
  /// In en, this message translates to:
  /// **'The recording could not be completed. Try again.'**
  String get failureRecording;

  /// Friendly error: microphone problem.
  ///
  /// In en, this message translates to:
  /// **'The microphone is not available. Check microphone access in Settings.'**
  String get failureMicrophone;

  /// Fallback friendly error.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Try again.'**
  String get failureGeneric;

  /// Title of the Desktop tab page (use the phone as a microphone for a computer).
  ///
  /// In en, this message translates to:
  /// **'Desktop Mic'**
  String get nearbyTitle;

  /// Subtitle of the Desktop page: the connection stays on the local network.
  ///
  /// In en, this message translates to:
  /// **'Private local connection'**
  String get nearbySubtitle;

  /// Section label above the list of desktops.
  ///
  /// In en, this message translates to:
  /// **'Desktop'**
  String get nearbySectionDesktop;

  /// Button that searches the local network for Shinsoku desktops.
  ///
  /// In en, this message translates to:
  /// **'Find Desktops'**
  String get nearbyFindDesktops;

  /// Tooltip of the icon button that reveals manual entry.
  ///
  /// In en, this message translates to:
  /// **'Add desktop manually'**
  String get nearbyAddManually;

  /// Field label: a secure WebSocket address such as wss://host:port. Keep 'WSS'.
  ///
  /// In en, this message translates to:
  /// **'WSS endpoint'**
  String get nearbyEndpointLabel;

  /// Field label for the desktop certificate's SHA-256 fingerprint.
  ///
  /// In en, this message translates to:
  /// **'Certificate SHA-256'**
  String get nearbyCertificateLabel;

  /// Button that adds the manually entered desktop.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get nearbyAdd;

  /// Section label for verifying the desktop's certificate.
  ///
  /// In en, this message translates to:
  /// **'Trust'**
  String get nearbySectionTrust;

  /// Heading when this desktop has been paired before.
  ///
  /// In en, this message translates to:
  /// **'Trusted desktop'**
  String get nearbyTrustedDesktop;

  /// Heading above the desktop certificate fingerprint to verify.
  ///
  /// In en, this message translates to:
  /// **'Certificate fingerprint'**
  String get nearbyCertificateFingerprint;

  /// Switch title: the user confirms the fingerprint equals the one on the desktop.
  ///
  /// In en, this message translates to:
  /// **'Matches desktop Settings'**
  String get nearbyMatchesTitle;

  /// Switch subtitle explaining where to compare the fingerprint.
  ///
  /// In en, this message translates to:
  /// **'Compare it with Settings on the desktop'**
  String get nearbyMatchesSubtitle;

  /// Field label for the two-digit pairing code.
  ///
  /// In en, this message translates to:
  /// **'Pairing code shown on the desktop'**
  String get nearbyPairingCodeLabel;

  /// Button that closes the connection to the desktop.
  ///
  /// In en, this message translates to:
  /// **'Disconnect'**
  String get nearbyDisconnect;

  /// Button that connects to an already trusted desktop.
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get nearbyConnect;

  /// Button that pairs with a new desktop and connects.
  ///
  /// In en, this message translates to:
  /// **'Pair and Connect'**
  String get nearbyPairAndConnect;

  /// Tooltip of the icon button that removes trust of the desktop.
  ///
  /// In en, this message translates to:
  /// **'Forget desktop'**
  String get nearbyForget;

  /// Section label for the dictation controls of the Desktop page.
  ///
  /// In en, this message translates to:
  /// **'Remote input'**
  String get nearbySectionRemoteInput;

  /// Row title for choosing which profile the desktop uses.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get nearbyProfileRow;

  /// Profile choice meaning the desktop picks its own profile.
  ///
  /// In en, this message translates to:
  /// **'Desktop automatic'**
  String get nearbyProfileAutomatic;

  /// Title of the sheet to choose the desktop profile.
  ///
  /// In en, this message translates to:
  /// **'Desktop profile'**
  String get nearbyProfileSheetTitle;

  /// Label of the record button and hint while dictating into the desktop.
  ///
  /// In en, this message translates to:
  /// **'Stop and transcribe'**
  String get nearbyStopAndTranscribe;

  /// Label of the record button and hint when connected.
  ///
  /// In en, this message translates to:
  /// **'Start remote dictation'**
  String get nearbyStartRemote;

  /// Hint below the disabled record button when not connected.
  ///
  /// In en, this message translates to:
  /// **'Connect to a desktop to dictate into it'**
  String get nearbyConnectToDictate;

  /// Status while connecting. {name} is the desktop's name.
  ///
  /// In en, this message translates to:
  /// **'Connecting to {name}'**
  String nearbyConnectingTo(String name);

  /// Status when connected. {name} is the desktop's name.
  ///
  /// In en, this message translates to:
  /// **'Connected to {name}'**
  String nearbyConnectedTo(String name);

  /// Status while the microphone audio is sent to the desktop.
  ///
  /// In en, this message translates to:
  /// **'Streaming microphone audio'**
  String get nearbyStreaming;

  /// Status when some audio frames did not arrive. {count} is the number of missing frames.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Streaming with 1 missing frame} other{Streaming with {count} missing frames}}'**
  String nearbyStreamingGaps(int count);

  /// Status after dictation finished and was delivered.
  ///
  /// In en, this message translates to:
  /// **'Recording sent to desktop'**
  String get nearbyRecordingSent;

  /// Status when there is no connection to a desktop.
  ///
  /// In en, this message translates to:
  /// **'Not connected'**
  String get nearbyNotConnected;

  /// Status when the desktop closed the connection.
  ///
  /// In en, this message translates to:
  /// **'Desktop disconnected'**
  String get nearbyDisconnected;

  /// Status while looking for desktops.
  ///
  /// In en, this message translates to:
  /// **'Searching the local network'**
  String get nearbySearching;

  /// Status when the search found nothing.
  ///
  /// In en, this message translates to:
  /// **'No Shinsoku desktop found'**
  String get nearbyNoneFound;

  /// Status after the search. {count} is how many desktops were found.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 desktop found} other{{count} desktops found}}'**
  String nearbyDesktopsFound(int count);

  /// Status after choosing a desktop that was paired before.
  ///
  /// In en, this message translates to:
  /// **'Trusted desktop selected'**
  String get nearbyTrustedSelected;

  /// Status asking the user to compare the certificate fingerprint.
  ///
  /// In en, this message translates to:
  /// **'Verify the desktop fingerprint'**
  String get nearbyVerifyFingerprint;

  /// Status after forgetting a desktop.
  ///
  /// In en, this message translates to:
  /// **'Local trust removed'**
  String get nearbyTrustRemoved;

  /// Error: the pairing code is missing.
  ///
  /// In en, this message translates to:
  /// **'Enter the two-digit code shown on desktop.'**
  String get nearbyErrorPairingCodeRequired;

  /// Error for a malformed certificate fingerprint.
  ///
  /// In en, this message translates to:
  /// **'The certificate fingerprint is not valid. Enter all 64 hexadecimal characters.'**
  String get nearbyErrorFingerprintInvalid;

  /// Error for a malformed address. Keep 'wss://'.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid wss:// host and port.'**
  String get nearbyErrorEndpointInvalid;

  /// Error when the desktop's certificate differs from the trusted one.
  ///
  /// In en, this message translates to:
  /// **'The desktop certificate has changed. Forget it and pair again.'**
  String get nearbyErrorCertificateChanged;

  /// Error: the desktop trusts the phone but the phone lost its credential.
  ///
  /// In en, this message translates to:
  /// **'This desktop remembers this device, but the local credential is missing. Revoke it on the desktop and pair again.'**
  String get nearbyErrorCredentialMissing;

  /// Error: no pairing code is active on the desktop.
  ///
  /// In en, this message translates to:
  /// **'Create a pairing code in desktop Settings, then connect again.'**
  String get nearbyErrorPairingUnavailable;

  /// Error: pairing code expired.
  ///
  /// In en, this message translates to:
  /// **'The desktop pairing code expired. Create a new one.'**
  String get nearbyErrorPairingExpired;

  /// Error: wrong pairing code.
  ///
  /// In en, this message translates to:
  /// **'The pairing code is incorrect.'**
  String get nearbyErrorWrongCode;

  /// Error: too many wrong pairing codes.
  ///
  /// In en, this message translates to:
  /// **'Pairing attempts are used up. Create a new code on the desktop.'**
  String get nearbyErrorAttemptsExhausted;

  /// Error: the desktop cannot start a new dictation.
  ///
  /// In en, this message translates to:
  /// **'The desktop is already recording or processing audio.'**
  String get nearbyErrorDesktopBusy;

  /// Error: tried to record without a connection.
  ///
  /// In en, this message translates to:
  /// **'Connect to a desktop before recording.'**
  String get nearbyErrorConnectFirst;

  /// Error: no answer from the desktop.
  ///
  /// In en, this message translates to:
  /// **'The desktop did not respond in time.'**
  String get nearbyErrorTimeout;

  /// Error: the connection closed or failed.
  ///
  /// In en, this message translates to:
  /// **'The connection to the desktop was lost.'**
  String get nearbyErrorConnectionLost;

  /// Error: microphone permission denied.
  ///
  /// In en, this message translates to:
  /// **'Microphone access is required. Allow it in Settings.'**
  String get nearbyErrorMicDenied;

  /// Error: the recorder is not ready.
  ///
  /// In en, this message translates to:
  /// **'The microphone is not ready. Try again.'**
  String get nearbyErrorRecorderNotReady;

  /// Error: the audio stream failed.
  ///
  /// In en, this message translates to:
  /// **'The microphone stopped unexpectedly.'**
  String get nearbyErrorMicStream;

  /// Error: discovery of desktops failed.
  ///
  /// In en, this message translates to:
  /// **'Could not search the local network. Check Wi-Fi and try again.'**
  String get nearbyErrorDiscovery;

  /// Error: protocol mismatch or invalid reply.
  ///
  /// In en, this message translates to:
  /// **'The desktop sent an unexpected response. Update Shinsoku on both devices and try again.'**
  String get nearbyErrorUnexpectedResponse;

  /// Fallback error for the Desktop page.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong with the desktop connection.'**
  String get nearbyErrorGeneric;

  /// Name of the one-time in-app purchase; sheet title and Settings row. Usually kept as is.
  ///
  /// In en, this message translates to:
  /// **'Shinsoku Pro'**
  String get proName;

  /// Small badge on rows and pages that need Shinsoku Pro. Keep it very short.
  ///
  /// In en, this message translates to:
  /// **'Pro'**
  String get proBadge;

  /// Pro sheet: first thing Pro adds (title).
  ///
  /// In en, this message translates to:
  /// **'Custom profiles'**
  String get proFeatureProfilesTitle;

  /// Pro sheet: first thing Pro adds (one line).
  ///
  /// In en, this message translates to:
  /// **'Create your own profiles and edit any profile\'s prompt and settings.'**
  String get proFeatureProfilesBody;

  /// Pro sheet: second thing Pro adds (title).
  ///
  /// In en, this message translates to:
  /// **'Automatic switching per app'**
  String get proFeatureAutoTitle;

  /// Pro sheet: second thing Pro adds (one line).
  ///
  /// In en, this message translates to:
  /// **'Field rules and Shortcuts pick the profile for the app you\'re typing in.'**
  String get proFeatureAutoBody;

  /// Pro sheet: third thing Pro adds (title); the Desktop tab.
  ///
  /// In en, this message translates to:
  /// **'Desktop'**
  String get proFeatureDesktopTitle;

  /// Pro sheet: third thing Pro adds (one line).
  ///
  /// In en, this message translates to:
  /// **'Use this iPhone as the microphone for Shinsoku on your computer.'**
  String get proFeatureDesktopBody;

  /// Pro sheet: note under the list.
  ///
  /// In en, this message translates to:
  /// **'One-time purchase. Family Sharing included.'**
  String get proNote;

  /// Pro sheet primary button with the App Store price, e.g. 'Unlock for $4.99'.
  ///
  /// In en, this message translates to:
  /// **'Unlock for {price}'**
  String proBuyWithPrice(String price);

  /// Primary button when the price is not known (store unreachable), and the action on locked pages.
  ///
  /// In en, this message translates to:
  /// **'Unlock Shinsoku Pro'**
  String get proBuy;

  /// Pro sheet primary button while the App Store price loads.
  ///
  /// In en, this message translates to:
  /// **'Loading price…'**
  String get proPriceLoading;

  /// Button and Settings row: restore an earlier purchase (App Store wording).
  ///
  /// In en, this message translates to:
  /// **'Restore Purchases'**
  String get proRestore;

  /// Pro sheet status when Pro is owned.
  ///
  /// In en, this message translates to:
  /// **'Shinsoku Pro is unlocked. Thank you!'**
  String get proOwned;

  /// Settings › Shinsoku Pro row value when owned.
  ///
  /// In en, this message translates to:
  /// **'Unlocked'**
  String get proStatusUnlocked;

  /// Settings › Shinsoku Pro row subtitle: what Pro adds.
  ///
  /// In en, this message translates to:
  /// **'Custom profiles, per-app switching, Desktop'**
  String get proSettingsSubtitle;

  /// Pro sheet status: purchase pending (Ask to Buy / bank approval).
  ///
  /// In en, this message translates to:
  /// **'Waiting for approval. Pro unlocks as soon as the purchase is approved.'**
  String get proNoticePending;

  /// Pro sheet status: the user closed the payment sheet.
  ///
  /// In en, this message translates to:
  /// **'Purchase cancelled. Nothing was charged.'**
  String get proNoticeCancelled;

  /// Pro sheet status: purchase or restore failed.
  ///
  /// In en, this message translates to:
  /// **'The purchase didn\'t go through. Please try again.'**
  String get proNoticeFailed;

  /// Pro sheet status: the store cannot be reached.
  ///
  /// In en, this message translates to:
  /// **'The App Store isn\'t available right now. Try again later.'**
  String get proNoticeUnavailable;

  /// Pro sheet status: restore found the purchase.
  ///
  /// In en, this message translates to:
  /// **'Purchase restored. Shinsoku Pro is unlocked.'**
  String get proNoticeRestored;

  /// Pro sheet status: restore found nothing.
  ///
  /// In en, this message translates to:
  /// **'No earlier purchase of Shinsoku Pro was found for this Apple Account.'**
  String get proNoticeNothingToRestore;

  /// Profile editor without Pro: why the fields are read-only.
  ///
  /// In en, this message translates to:
  /// **'Editing profiles needs Shinsoku Pro. You can still pick this profile on the Record screen and in the keyboard.'**
  String get proLockedProfileEditor;

  /// Field rules page without Pro.
  ///
  /// In en, this message translates to:
  /// **'Field rules need Shinsoku Pro. Rules you set are kept and apply again once Pro is unlocked.'**
  String get proLockedFieldRules;

  /// Use in apps page without Pro (same wording as the Shortcuts dialog).
  ///
  /// In en, this message translates to:
  /// **'Switching profiles from Shortcuts needs Shinsoku Pro.'**
  String get proLockedUseInApps;

  /// Desktop tab without Pro: what it is.
  ///
  /// In en, this message translates to:
  /// **'Use this iPhone as a wireless microphone for Shinsoku on your Mac or PC: speak here, the text lands on the computer. Desktop is part of Shinsoku Pro.'**
  String get proLockedDesktop;

  /// Short button next to Cancel in the profile editor without Pro: opens the Shinsoku Pro sheet.
  ///
  /// In en, this message translates to:
  /// **'Get Pro'**
  String get proUnlockShort;

  /// Title of the Record screen card for a keyboard dictation that stopped before its text was delivered (kb-inline-01 K4).
  ///
  /// In en, this message translates to:
  /// **'Recovered dictation'**
  String get recoveredTitle;

  /// Recovered card metadata: when the dictation started and how long its audio is (m:ss).
  ///
  /// In en, this message translates to:
  /// **'{time} · {duration}'**
  String recoveredMeta(String time, String duration);

  /// Recovered card metadata: more recovered dictations waiting behind this one.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 more} other{{count} more}}'**
  String recoveredMore(int count);

  /// Recovered card body before it is transcribed.
  ///
  /// In en, this message translates to:
  /// **'The keyboard stopped before this was transcribed. The audio stays on this iPhone until you insert or discard it.'**
  String get recoveredBody;

  /// Recovered card button: transcribe the audio and make it the latest dictation (keyboard Insert key, Drafts, clipboard).
  ///
  /// In en, this message translates to:
  /// **'Insert'**
  String get recoveredInsert;

  /// Recovered card button: delete the recovered audio.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get recoveredDiscard;

  /// Recovered card while the audio is being transcribed.
  ///
  /// In en, this message translates to:
  /// **'Transcribing…'**
  String get recoveredTranscribing;

  /// Recovered card: transcription failed; followed by the reason.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t transcribe.'**
  String get recoveredFailed;

  /// Recovered card button after a failed transcription.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get recoveredTryAgain;

  /// Snack bar after Insert on the Recovered card.
  ///
  /// In en, this message translates to:
  /// **'Added to Drafts. Insert it from the keyboard.'**
  String get recoveredInserted;

  /// Snack bar after Copy on the Recovered card.
  ///
  /// In en, this message translates to:
  /// **'Copied.'**
  String get recoveredCopied;

  /// Recovered card: the network dropped and the words heard until then were already inserted; Try again transcribes the whole audio.
  ///
  /// In en, this message translates to:
  /// **'Connection lost · part of this was already inserted'**
  String get recoveredPartialInserted;

  /// Recovered card: the network dropped and the words heard until then were kept as the latest dictation.
  ///
  /// In en, this message translates to:
  /// **'Connection lost · part of this is already your latest dictation'**
  String get recoveredPartialLatest;

  /// Recovered card: tooltip / label of the info button that shows or hides the explanation.
  ///
  /// In en, this message translates to:
  /// **'About recovered dictations'**
  String get recoveredAbout;

  /// Recovered card in its one-row form (little space): tap opens the full card. duration is m:ss.
  ///
  /// In en, this message translates to:
  /// **'Recovered dictation · {duration}'**
  String recoveredRow(String duration);

  /// Settings row (Recognition): use iOS on-device speech recognition instead of a cloud provider. No key needed.
  ///
  /// In en, this message translates to:
  /// **'On this iPhone'**
  String get settingsOnDeviceTitle;

  /// Subtitle of the On this iPhone row when the language model is installed. {language} is a language name like English (US).
  ///
  /// In en, this message translates to:
  /// **'No key needed · {language} is on this iPhone'**
  String settingsOnDeviceReady(String language);

  /// On this iPhone: the language model is not on the phone yet. {language} is a language name like English (US).
  ///
  /// In en, this message translates to:
  /// **'{language} needs a one-time download'**
  String settingsOnDeviceNeedsDownload(String language);

  /// Action that downloads the on-device language model.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get settingsOnDeviceDownload;

  /// On this iPhone: download in progress. {language} is a language name, {percent} 0–100.
  ///
  /// In en, this message translates to:
  /// **'Downloading {language}… {percent}%'**
  String settingsOnDeviceDownloading(String language, int percent);

  /// On this iPhone: the language model download failed.
  ///
  /// In en, this message translates to:
  /// **'Download failed — check the connection and try again'**
  String get settingsOnDeviceDownloadFailed;

  /// Subtitle of the disabled On this iPhone row on iOS versions before 26.
  ///
  /// In en, this message translates to:
  /// **'Needs iOS 26'**
  String get settingsOnDeviceNeedsIos26;

  /// Subtitle of the disabled On this iPhone row: the hardware has no on-device recognizer.
  ///
  /// In en, this message translates to:
  /// **'Not available on this iPhone'**
  String get settingsOnDeviceUnavailable;

  /// On this iPhone: the selected language has no on-device model. {language} is a language name like English (US).
  ///
  /// In en, this message translates to:
  /// **'{language} isn\'t available on this iPhone'**
  String settingsOnDeviceUnsupported(String language);

  /// On this iPhone is on but no Bailian key is saved, so polishing is skipped.
  ///
  /// In en, this message translates to:
  /// **'No Bailian key: text stays as spoken, without polishing'**
  String get settingsOnDeviceNoPolish;

  /// On this iPhone: hint above the Download action. The model is downloaded once; the keyboard can then record on the device too.
  ///
  /// In en, this message translates to:
  /// **'Downloaded once and kept by iOS; the keyboard uses it too'**
  String get settingsOnDeviceDownloadHint;

  /// Record screen status detail while listening: no network, so this recording uses iOS on-device recognition and is not polished (same wording as the keyboard).
  ///
  /// In en, this message translates to:
  /// **'Offline · on this iPhone, no polish'**
  String get recordOfflineOnDevice;

  /// Settings row and sheet title: which Chinese script (Simplified / Traditional Taiwan / Traditional Hong Kong) recognized and post-processed text is written in.
  ///
  /// In en, this message translates to:
  /// **'Chinese output'**
  String get settingsChineseOutputTitle;

  /// Chinese output option: keep the characters the speech recognizer returns (no conversion). The default.
  ///
  /// In en, this message translates to:
  /// **'As recognized'**
  String get settingsChineseOutputAsRecognized;

  /// Chinese output option: Simplified characters.
  ///
  /// In en, this message translates to:
  /// **'Simplified Chinese'**
  String get settingsChineseOutputSimplified;

  /// Chinese output option: Traditional characters with Taiwan vocabulary (e.g. 軟體, 影片).
  ///
  /// In en, this message translates to:
  /// **'Traditional Chinese (Taiwan)'**
  String get settingsChineseOutputTaiwan;

  /// Chinese output option: Traditional characters as used in Hong Kong.
  ///
  /// In en, this message translates to:
  /// **'Traditional Chinese (Hong Kong)'**
  String get settingsChineseOutputHongKong;

  /// Note under the Chinese output choices in the sheet.
  ///
  /// In en, this message translates to:
  /// **'Converts Chinese text from recognition and post-processing, in the app and the keyboard. Other languages stay as they are.'**
  String get settingsChineseOutputNote;

  /// Title of the sheet a provider setup link opens (provider-import-01).
  ///
  /// In en, this message translates to:
  /// **'Set up providers'**
  String get providerImportTitle;

  /// Setup link sheet: intro above the list of changes when the link has no label.
  ///
  /// In en, this message translates to:
  /// **'This link changes these settings:'**
  String get providerImportIntro;

  /// Setup link sheet: intro when the link names who it is from. {label} is the link's own text, e.g. a relay name.
  ///
  /// In en, this message translates to:
  /// **'{label} sets up these settings:'**
  String providerImportIntroFrom(String label);

  /// Setup link sheet row: the link replaces the API key above it (the key itself is never shown).
  ///
  /// In en, this message translates to:
  /// **'API key: replaced'**
  String get providerImportKeyReplaced;

  /// Snackbar when storing an imported setup link failed; the old settings are kept.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t import. Your settings are unchanged.'**
  String get providerImportFailed;

  /// Snackbar when a setup link arrives before the stored settings could be read (e.g. before first unlock); nothing was changed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t read your settings yet. Unlock your iPhone and open the link again.'**
  String get providerImportNotLoaded;

  /// Snackbar for a setup link of a newer format; nothing was changed.
  ///
  /// In en, this message translates to:
  /// **'This link needs a newer version of Shinsoku.'**
  String get providerImportNewer;

  /// Snackbar for a setup link with an http:// or otherwise unsafe address; nothing was changed.
  ///
  /// In en, this message translates to:
  /// **'This setup link isn\'t secure: its addresses must start with https:// or wss://.'**
  String get providerImportInsecure;

  /// Snackbar for a setup link that cannot be read (bad encoding, too long, nothing to set); nothing was changed.
  ///
  /// In en, this message translates to:
  /// **'This setup link is damaged or incomplete.'**
  String get providerImportInvalid;

  /// Settings, under the recognition provider: label of the server host, shown only when it is not the provider's own server.
  ///
  /// In en, this message translates to:
  /// **'Server'**
  String get settingsServer;

  /// Settings: button that puts the recognition server back to the provider's own.
  ///
  /// In en, this message translates to:
  /// **'Reset to default'**
  String get settingsServerReset;

  /// Settings › Recognition: row that reads the clipboard (only on tap) for a provider setup link copied from a chat app.
  ///
  /// In en, this message translates to:
  /// **'Paste setup link'**
  String get settingsPasteSetupLink;

  /// Settings › Recognition: subtitle of the paste-setup-link row.
  ///
  /// In en, this message translates to:
  /// **'For a link from a chat app that can\'t open it'**
  String get settingsPasteSetupLinkSubtitle;

  /// Snackbar after tapping Paste setup link when the clipboard holds no setup link; nothing was changed.
  ///
  /// In en, this message translates to:
  /// **'No setup link on the clipboard.'**
  String get providerPasteNone;

  /// Settings › Recognition, first row: opens the list of service configurations (sets of keys, servers and models for recognition and post-processing); its value is the name of the one in use (provider-configs-01).
  ///
  /// In en, this message translates to:
  /// **'Service configuration'**
  String get settingsServiceConfig;

  /// Title of the page listing the service configurations.
  ///
  /// In en, this message translates to:
  /// **'Service configurations'**
  String get providerConfigsTitle;

  /// Service configurations page: intro above the list.
  ///
  /// In en, this message translates to:
  /// **'Each configuration keeps its own keys, servers and models for recognition and post-processing. Tap one to use it; the keyboard uses it too.'**
  String get providerConfigsIntro;

  /// Name of the configuration made from the settings a person had before configurations existed (until renamed).
  ///
  /// In en, this message translates to:
  /// **'My configuration'**
  String get providerConfigDefaultName;

  /// Service configurations page: tooltip / VoiceOver label of the button that opens Rename and Delete for one configuration.
  ///
  /// In en, this message translates to:
  /// **'Options for {name}'**
  String providerConfigOptions(String name);

  /// Service configurations page: action that renames a configuration.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get providerConfigRename;

  /// Title of the sheet that renames a service configuration.
  ///
  /// In en, this message translates to:
  /// **'Rename configuration'**
  String get providerConfigRenameTitle;

  /// Rename sheet: label of the name field.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get providerConfigNameLabel;

  /// Title of the confirmation before deleting a service configuration.
  ///
  /// In en, this message translates to:
  /// **'Delete configuration?'**
  String get providerConfigDeleteTitle;

  /// Confirmation message before deleting a service configuration.
  ///
  /// In en, this message translates to:
  /// **'“{name}” and its keys will be removed from this iPhone.'**
  String providerConfigDeleteMessage(String name);

  /// Options sheet of the configuration in use: why Delete is not offered.
  ///
  /// In en, this message translates to:
  /// **'The configuration in use can’t be deleted. Switch to another one first.'**
  String get providerConfigInUseNote;

  /// Snackbar after switching to (or importing and using) a service configuration.
  ///
  /// In en, this message translates to:
  /// **'Now using {name}.'**
  String providerConfigSwitched(String name);

  /// Snackbar when storing the chosen configuration failed; the previous one stays in use.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t switch. {name} is still in use.'**
  String providerConfigSwitchFailed(String name);

  /// Snackbar when renaming or deleting a configuration could not be stored.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save the change.'**
  String get providerConfigSaveFailed;

  /// Setup link sheet: primary button; adds a new configuration from the link and switches to it.
  ///
  /// In en, this message translates to:
  /// **'Add and use'**
  String get providerImportAddAndUse;

  /// Setup link sheet: secondary button; adds the configuration without switching to it.
  ///
  /// In en, this message translates to:
  /// **'Add only'**
  String get providerImportAddOnly;

  /// Setup link sheet: primary button when a configuration from the same source exists; replaces its settings and switches to it.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get providerImportUpdate;

  /// Setup link sheet: note under the list of changes (new configuration).
  ///
  /// In en, this message translates to:
  /// **'This adds a new configuration, “{name}”. Your other configurations keep their keys. What the link doesn’t set is copied from the one in use.'**
  String providerImportAddsConfig(String name);

  /// Setup link sheet: note when a configuration from the same link source exists.
  ///
  /// In en, this message translates to:
  /// **'You already have “{name}” from this source. Update replaces its settings and switches to it. Other configurations keep their keys.'**
  String providerImportUpdatesConfig(String name);

  /// Snackbar after Add only.
  ///
  /// In en, this message translates to:
  /// **'Added {name}. Switch to it in Service configuration.'**
  String providerImportAdded(String name);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>[
    'de',
    'en',
    'es',
    'fr',
    'it',
    'ja',
    'ko',
    'pt',
    'zh',
  ].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when language+script codes are specified.
  switch (locale.languageCode) {
    case 'zh':
      {
        switch (locale.scriptCode) {
          case 'Hans':
            return AppLocalizationsZhHans();
          case 'Hant':
            return AppLocalizationsZhHant();
        }
        break;
      }
  }

  // Lookup logic when language+country codes are specified.
  switch (locale.languageCode) {
    case 'en':
      {
        switch (locale.countryCode) {
          case 'XA':
            return AppLocalizationsEnXa();
        }
        break;
      }
    case 'pt':
      {
        switch (locale.countryCode) {
          case 'BR':
            return AppLocalizationsPtBr();
        }
        break;
      }
  }

  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'fr':
      return AppLocalizationsFr();
    case 'it':
      return AppLocalizationsIt();
    case 'ja':
      return AppLocalizationsJa();
    case 'ko':
      return AppLocalizationsKo();
    case 'pt':
      return AppLocalizationsPt();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
