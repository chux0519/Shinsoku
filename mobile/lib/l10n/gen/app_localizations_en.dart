// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get commonBack => 'Back';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonSave => 'Save';

  @override
  String get commonDelete => 'Delete';

  @override
  String get commonCopy => 'Copy';

  @override
  String get commonDone => 'Done';

  @override
  String get commonClear => 'Clear';

  @override
  String get commonUndo => 'Undo';

  @override
  String get commonOpenSettings => 'Open Settings';

  @override
  String get tabRecord => 'Record';

  @override
  String get tabDrafts => 'Drafts';

  @override
  String get tabDesktop => 'Desktop';

  @override
  String get tabSettings => 'Settings';

  @override
  String get paneSwitcherLabel => 'Pane';

  @override
  String get recordPlaceholder => 'Tap the microphone and start speaking.';

  @override
  String get recordListeningPlaceholder => 'Listening…';

  @override
  String get recordProcessing => 'Processing…';

  @override
  String get recordTranscriptLabel => 'Transcript';

  @override
  String get recordCopied => 'Copied. Insert it from the keyboard or paste it.';

  @override
  String get recordSavedInsert => 'Saved. Insert it from the keyboard.';

  @override
  String get recordResultCopied =>
      'Copied. Paste it anywhere, or insert it from the keyboard.';

  @override
  String get recordStopped => 'Recording stopped';

  @override
  String get recordHeardTextKept =>
      'What was heard is kept here and in Drafts.';

  @override
  String get recordTryAgain => 'Record again';

  @override
  String get recordStatusReady => 'Ready to record';

  @override
  String get recordStatusListening => 'Listening';

  @override
  String get recordStatusListeningDetail =>
      'Tap stop when you are done speaking.';

  @override
  String get recordStatusTranscribing => 'Transcribing';

  @override
  String get recordTranscribed => 'Recording transcribed';

  @override
  String get recordTranscribingDetail =>
      'Uploading recorded audio to the selected provider.';

  @override
  String get recordFailed => 'Recording failed';

  @override
  String get recordMicOffLabel => 'Microphone access is off';

  @override
  String get recordMicOffDetail =>
      'Allow microphone access in iOS Settings, then try recording again.';

  @override
  String get recordRecorderNotReady =>
      'Microphone permission was granted but the recorder is not ready. Try again.';

  @override
  String get recordKeyRequiredLabel => 'Provider settings required';

  @override
  String get recordKeyRequiredDetail =>
      'Save a Bailian or Soniox API key before recording.';

  @override
  String get recordProfileLabel => 'Profile';

  @override
  String get recordButtonStart => 'Start recording';

  @override
  String get recordButtonStop => 'Stop recording';

  @override
  String get recordButtonUnavailable => 'Recording unavailable';

  @override
  String profileReasonLine(String name, String why) {
    return '$name · $why';
  }

  @override
  String get profileReasonManual => 'set by you';

  @override
  String get profileReasonAutomation => 'set by automation';

  @override
  String get profileReasonDefault => 'default';

  @override
  String get draftsTitle => 'Drafts';

  @override
  String get draftsEmpty => 'Your transcripts appear here after you record.';

  @override
  String get draftsToday => 'Today';

  @override
  String get draftsYesterday => 'Yesterday';

  @override
  String get draftsCopyDraft => 'Copy draft';

  @override
  String get draftsDeleted => 'Draft deleted';

  @override
  String get draftsCopied => 'Draft copied to clipboard.';

  @override
  String get draftEditorTitle => 'Draft';

  @override
  String draftEditorCaptured(String time, String profile) {
    return '$time · $profile';
  }

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsSectionRecognition => 'Recognition';

  @override
  String get settingsMicrophoneTitle => 'Microphone access';

  @override
  String get settingsMicrophoneAllowed => 'Allowed for voice capture';

  @override
  String get settingsMicrophoneTapToAllow => 'Tap to allow microphone access';

  @override
  String get settingsSpeechProvider => 'Speech provider';

  @override
  String get settingsPostProcessingTitle => 'Text post-processing';

  @override
  String settingsPostProcessingSubtitle(String model) {
    return 'Use $model for cleanup or translation';
  }

  @override
  String get settingsCloudTitle => 'Cloud processing';

  @override
  String get settingsCloudSaved => 'Provider credentials are saved';

  @override
  String get settingsCloudNotSaved =>
      'Save provider credentials before real transcription';

  @override
  String get settingsLoading => 'Loading saved settings';

  @override
  String get settingsRealtimeModel => 'Realtime model';

  @override
  String get settingsRecognitionMode => 'Recognition mode';

  @override
  String get settingsModeStreaming => 'Streaming';

  @override
  String get settingsStreamingModel => 'Streaming ASR model';

  @override
  String get settingsBatchModel => 'Qwen-ASR batch model';

  @override
  String get settingsBaseUrl => 'OpenAI-compatible base URL';

  @override
  String get settingsSectionPostProcessing => 'Post-processing';

  @override
  String get settingsPolishProvider => 'Provider';

  @override
  String get settingsPolishProviderCustom => 'Custom (OpenAI-compatible)';

  @override
  String get settingsPolishProviderSheetTitle => 'Post-processing provider';

  @override
  String get settingsPolishSameKey => 'Same key as recognition';

  @override
  String get settingsPolishSameKeySubtitle => 'Uses the Bailian API key above';

  @override
  String get settingsPolishModel => 'Model';

  @override
  String get settingsPolishBrowse => 'Browse models';

  @override
  String get settingsPolishTest => 'Test';

  @override
  String get settingsPolishTesting => 'Testing…';

  @override
  String settingsPolishTestOk(String model) {
    return '“$model” answered. Post-processing works.';
  }

  @override
  String get settingsPolishTestFailed => 'Test failed';

  @override
  String get settingsPolishBaseInvalid =>
      'Enter an address that starts with https://';

  @override
  String get settingsPolishBaseInsecure =>
      'Plain http works only for a server on your local network. Use https.';

  @override
  String get settingsPolishBaseNoVersion =>
      'No version in the address (like /v1). Most providers need it.';

  @override
  String get settingsPolishBaseLocal =>
      'Local server: works in the app. The keyboard can\'t reach it and inserts your words as said.';

  @override
  String settingsPolishCustomHost(String host) {
    return 'Your key and dictated text go to $host.';
  }

  @override
  String settingsPolishModelMissing(String model) {
    return '“$model” isn\'t in this provider\'s list. Choose another model.';
  }

  @override
  String settingsPolishModelFlagged(String model) {
    return '“$model” was unavailable in a recent dictation. Choose another model.';
  }

  @override
  String get polishModelsTitle => 'Models';

  @override
  String get polishModelsSearch => 'Search or type a model id';

  @override
  String polishModelsUse(String id) {
    return 'Use “$id”';
  }

  @override
  String get polishModelsShowAll => 'Show all models';

  @override
  String polishModelsShowAllSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hidden: speech, image or embedding',
      one: '1 hidden: speech, image or embedding',
    );
    return '$_temp0';
  }

  @override
  String get polishModelsRefresh => 'Refresh';

  @override
  String get polishModelsLoading => 'Loading models…';

  @override
  String polishModelsListFrom(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'List from $dateString';
  }

  @override
  String get polishModelsEmpty =>
      'No models match. You can still use the id you typed.';

  @override
  String get polishModelsErrKey =>
      'The provider did not accept the key. Check it, then refresh.';

  @override
  String get polishModelsErrNoList =>
      'This provider has no model list. Type the model id.';

  @override
  String get polishModelsErrTimeout =>
      'The model list took too long. Try again.';

  @override
  String get polishModelsErrNetwork =>
      'Can\'t reach the provider. Check your connection.';

  @override
  String get polishModelsErrOther =>
      'Couldn\'t load the model list. Type the model id or try again.';

  @override
  String get polishModelsReasoning => 'Reasoning';

  @override
  String polishModelsContext(int k) {
    return '${k}K context';
  }

  @override
  String get settingsRealtimeUrl => 'Realtime WebSocket URL';

  @override
  String settingsSaveFailed(String reason) {
    return 'Settings were not saved. $reason';
  }

  @override
  String get settingsSectionProfiles => 'Profiles';

  @override
  String get settingsAddProfile => 'Add profile';

  @override
  String get settingsUseInApps => 'Use in apps';

  @override
  String get settingsUseInAppsSubtitle => 'Switch profile when you open an app';

  @override
  String get settingsFieldRules => 'Field rules';

  @override
  String get settingsFieldRulesSubtitle =>
      'Search, web address, email, message';

  @override
  String get settingsSectionKeyboard => 'Keyboard';

  @override
  String get settingsKeyboardSetup => 'Keyboard setup';

  @override
  String get settingsKeyboardSetupSubtitle =>
      'Add Shinsoku and allow Full Access';

  @override
  String get settingsRecordInKeyboard => 'Record inside the keyboard';

  @override
  String get settingsRecordInKeyboardSubtitle =>
      'When off, the keyboard opens Shinsoku to record.';

  @override
  String get settingsApiKey => 'API key';

  @override
  String get settingsShowKey => 'Show key';

  @override
  String get settingsHideKey => 'Hide key';

  @override
  String get keyboardSetupTitle => 'Keyboard';

  @override
  String get keyboardSetupIntro => 'Use Shinsoku from any text field.';

  @override
  String get keyboardStep1 => 'Open Settings › General › Keyboard › Keyboards.';

  @override
  String get keyboardStep2 => 'Tap Add New Keyboard and choose Shinsoku.';

  @override
  String get keyboardStep3 =>
      'Tap Shinsoku and turn on Allow Full Access, so the keyboard can record and insert your text.';

  @override
  String get keyboardFullAccessWhy =>
      'Why Full Access? To let you dictate right in the keyboard, Shinsoku records with the microphone permission you gave the app. Only while you dictate, the audio goes straight to the speech provider you chose and the text to your AI service, or recognition runs on this iPhone with no network. Nothing goes to Potafree. A dictation that is not finished stays on this iPhone until you insert or discard it. Turn off “Record inside the keyboard” in Settings and the keyboard opens the app to record instead.';

  @override
  String get useInAppsSummary =>
      'Shinsoku can switch profile by itself when you open an app. Shortcuts watches for the app; Shinsoku sets the profile.';

  @override
  String get useInAppsWhenOpened => 'When the app is opened';

  @override
  String get useInAppsWhenClosed => 'When the app is closed';

  @override
  String get useInAppsOpenStep1 =>
      'In Shortcuts, open Automation and tap New Automation.';

  @override
  String get useInAppsOpenStep2 =>
      'Choose App, pick the app, and select Is Opened. Turn on Run Immediately.';

  @override
  String get useInAppsOpenStep3 =>
      'Add the action Set Shinsoku Profile and choose the profile for that app.';

  @override
  String get useInAppsCloseStep1 =>
      'Add a second automation for the same app and select Is Closed. Turn on Run Immediately.';

  @override
  String get useInAppsCloseStep2 =>
      'Add Set Shinsoku Profile and choose your default profile, so other apps go back to it.';

  @override
  String get useInAppsKeyboardNote =>
      'You can also tap the profile name in the keyboard to switch. It stays until an automation runs again.';

  @override
  String get useInAppsReadyMade =>
      'Each profile also has a ready-made action in the Shortcuts app, such as “Switch Shinsoku to Chat”. No setup needed.';

  @override
  String get useInAppsIosNote => 'The Shortcuts actions need iOS 16 or later.';

  @override
  String get useInAppsOpenShortcuts => 'Open Shortcuts';

  @override
  String get fieldRulesTitle => 'Field rules';

  @override
  String get fieldRulesSummary =>
      'Use a profile automatically in certain kinds of field. It applies only when you have not picked a profile in the keyboard and no automation has set one.';

  @override
  String get fieldRulesNone => 'None';

  @override
  String get fieldKindSearch => 'Search';

  @override
  String get fieldKindUrl => 'Web address';

  @override
  String get fieldKindEmail => 'Email';

  @override
  String get fieldKindMessage => 'Message';

  @override
  String get profileNewTitle => 'New profile';

  @override
  String get profileBlankTitle => 'Blank';

  @override
  String get profileBlankSubtitle => 'Start from the default instruction';

  @override
  String get profileTranslateTitle => 'Translate to…';

  @override
  String get profileTranslateSubtitle =>
      'Speech comes out in the language you pick';

  @override
  String profileTranslateToName(String language) {
    return 'To $language';
  }

  @override
  String profileTranslateToDescription(String language) {
    return 'Translate speech into $language';
  }

  @override
  String profileCopyName(String name) {
    return '$name copy';
  }

  @override
  String get profileDuplicate => 'Duplicate profile';

  @override
  String get profileEditTitle => 'Edit profile';

  @override
  String get profileNameLabel => 'Name';

  @override
  String get profilePromptLabel => 'Post-processing prompt';

  @override
  String get profilePromptHelper =>
      'Example: Translate Chinese speech into natural English.';

  @override
  String get profileAfterText => 'After the text';

  @override
  String get profileSuffixNothing => 'Nothing';

  @override
  String get profileSuffixSpace => 'Space';

  @override
  String get profileSuffixNewLine => 'New line';

  @override
  String get profileAutoCommit => 'Auto commit';

  @override
  String get profileAutoCommitSubtitle => 'Insert without a review step';

  @override
  String get profileDelete => 'Delete profile';

  @override
  String profileDeleteConfirm(String name) {
    return 'Delete \"$name\"?';
  }

  @override
  String get profileKeepOne => 'Keep at least one profile';

  @override
  String get profileUntitled => 'Untitled';

  @override
  String get profileDefaultIntent =>
      'Clean up the transcript. Return only the final text.';

  @override
  String get profileDictationName => 'Dictation';

  @override
  String get profileDictationIntent => 'Clean speech into natural prose';

  @override
  String get profileChatName => 'Chat';

  @override
  String get profileChatIntent => 'Make the text concise and conversational';

  @override
  String get profileReviewName => 'Review';

  @override
  String get profileReviewIntent => 'Hold transcript for manual review';

  @override
  String get profileTranslationDescription => 'Translate speech into English';

  @override
  String get profileZhToEnName => 'ZH -> EN';

  @override
  String get profileZhToEnIntent =>
      'Translate Chinese speech into natural English. Preserve the meaning, keep it concise, and return only the English text.';

  @override
  String get profileTranslateToEnName => 'Translate -> EN';

  @override
  String get profileTranslateToEnIntent =>
      'Translate the speech into natural English, whatever language it is in. Preserve the meaning, keep it concise, and return only the English text.';

  @override
  String get profileJaToEnName => 'JA -> EN';

  @override
  String get profileJaToEnIntent =>
      'Translate Japanese speech into natural English. Preserve the meaning, keep it concise, and return only the English text.';

  @override
  String get profileKoToEnName => 'KO -> EN';

  @override
  String get profileKoToEnIntent =>
      'Translate Korean speech into natural English. Preserve the meaning, keep it concise, and return only the English text.';

  @override
  String get profileDeToEnName => 'DE -> EN';

  @override
  String get profileDeToEnIntent =>
      'Translate German speech into natural English. Preserve the meaning, keep it concise, and return only the English text.';

  @override
  String get profileEsToEnName => 'ES -> EN';

  @override
  String get profileEsToEnIntent =>
      'Translate Spanish speech into natural English. Preserve the meaning, keep it concise, and return only the English text.';

  @override
  String get profileFrToEnName => 'FR -> EN';

  @override
  String get profileFrToEnIntent =>
      'Translate French speech into natural English. Preserve the meaning, keep it concise, and return only the English text.';

  @override
  String get profilePtToEnName => 'PT -> EN';

  @override
  String get profilePtToEnIntent =>
      'Translate Portuguese speech into natural English. Preserve the meaning, keep it concise, and return only the English text.';

  @override
  String get profileItToEnName => 'IT -> EN';

  @override
  String get profileItToEnIntent =>
      'Translate Italian speech into natural English. Preserve the meaning, keep it concise, and return only the English text.';

  @override
  String get shellAlreadyRecording => 'Shinsoku is already recording.';

  @override
  String shellPostProcessingEnabled(String profile) {
    return 'Text post-processing enabled for $profile.';
  }

  @override
  String shellPostProcessingNotSaved(String reason) {
    return 'Post-processing setting was not saved. $reason';
  }

  @override
  String shellClipboardFailed(String reason) {
    return 'Could not copy the text. $reason';
  }

  @override
  String get failureTimeout =>
      'The provider took too long to answer. Check your connection and try again.';

  @override
  String get failureNetwork =>
      'No connection to the provider. Check your network and try again.';

  @override
  String get failureConnectionLost => 'The connection was lost. Try again.';

  @override
  String get failureKeyMissing => 'No API key is saved. Add one in Settings.';

  @override
  String get failureKeyInvalid =>
      'The provider did not accept your API key. Check it in Settings.';

  @override
  String failureModelUnavailable(String model) {
    return 'Model “$model” is no longer available. Choose another in Settings.';
  }

  @override
  String get failurePolishEndpointNotFound =>
      'The post-processing server did not find this address. Check the base URL in Settings.';

  @override
  String get failureQuota =>
      'The provider reports no quota left or too many requests. Check your account.';

  @override
  String failureProviderMessage(String message) {
    return 'Provider: $message';
  }

  @override
  String get failureNothingHeard => 'No speech was recognized. Try again.';

  @override
  String get failureRecording =>
      'The recording could not be completed. Try again.';

  @override
  String get failureMicrophone =>
      'The microphone is not available. Check microphone access in Settings.';

  @override
  String get failureGeneric => 'Something went wrong. Try again.';

  @override
  String get nearbyTitle => 'Desktop Mic';

  @override
  String get nearbySubtitle => 'Private local connection';

  @override
  String get nearbySectionDesktop => 'Desktop';

  @override
  String get nearbyFindDesktops => 'Find Desktops';

  @override
  String get nearbyAddManually => 'Add desktop manually';

  @override
  String get nearbyEndpointLabel => 'WSS endpoint';

  @override
  String get nearbyCertificateLabel => 'Certificate SHA-256';

  @override
  String get nearbyAdd => 'Add';

  @override
  String get nearbySectionTrust => 'Trust';

  @override
  String get nearbyTrustedDesktop => 'Trusted desktop';

  @override
  String get nearbyCertificateFingerprint => 'Certificate fingerprint';

  @override
  String get nearbyMatchesTitle => 'Matches desktop Settings';

  @override
  String get nearbyMatchesSubtitle => 'Compare it with Settings on the desktop';

  @override
  String get nearbyPairingCodeLabel => 'Pairing code shown on the desktop';

  @override
  String get nearbyDisconnect => 'Disconnect';

  @override
  String get nearbyConnect => 'Connect';

  @override
  String get nearbyPairAndConnect => 'Pair and Connect';

  @override
  String get nearbyForget => 'Forget desktop';

  @override
  String get nearbySectionRemoteInput => 'Remote input';

  @override
  String get nearbyProfileRow => 'Profile';

  @override
  String get nearbyProfileAutomatic => 'Desktop automatic';

  @override
  String get nearbyProfileSheetTitle => 'Desktop profile';

  @override
  String get nearbyStopAndTranscribe => 'Stop and transcribe';

  @override
  String get nearbyStartRemote => 'Start remote dictation';

  @override
  String get nearbyConnectToDictate =>
      'Connect to a desktop to dictate into it';

  @override
  String nearbyConnectingTo(String name) {
    return 'Connecting to $name';
  }

  @override
  String nearbyConnectedTo(String name) {
    return 'Connected to $name';
  }

  @override
  String get nearbyStreaming => 'Streaming microphone audio';

  @override
  String nearbyStreamingGaps(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Streaming with $countString missing frames',
      one: 'Streaming with 1 missing frame',
    );
    return '$_temp0';
  }

  @override
  String get nearbyRecordingSent => 'Recording sent to desktop';

  @override
  String get nearbyNotConnected => 'Not connected';

  @override
  String get nearbyDisconnected => 'Desktop disconnected';

  @override
  String get nearbySearching => 'Searching the local network';

  @override
  String get nearbyNoneFound => 'No Shinsoku desktop found';

  @override
  String nearbyDesktopsFound(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString desktops found',
      one: '1 desktop found',
    );
    return '$_temp0';
  }

  @override
  String get nearbyTrustedSelected => 'Trusted desktop selected';

  @override
  String get nearbyVerifyFingerprint => 'Verify the desktop fingerprint';

  @override
  String get nearbyTrustRemoved => 'Local trust removed';

  @override
  String get nearbyErrorPairingCodeRequired =>
      'Enter the two-digit code shown on desktop.';

  @override
  String get nearbyErrorFingerprintInvalid =>
      'The certificate fingerprint is not valid. Enter all 64 hexadecimal characters.';

  @override
  String get nearbyErrorEndpointInvalid =>
      'Enter a valid wss:// host and port.';

  @override
  String get nearbyErrorCertificateChanged =>
      'The desktop certificate has changed. Forget it and pair again.';

  @override
  String get nearbyErrorCredentialMissing =>
      'This desktop remembers this device, but the local credential is missing. Revoke it on the desktop and pair again.';

  @override
  String get nearbyErrorPairingUnavailable =>
      'Create a pairing code in desktop Settings, then connect again.';

  @override
  String get nearbyErrorPairingExpired =>
      'The desktop pairing code expired. Create a new one.';

  @override
  String get nearbyErrorWrongCode => 'The pairing code is incorrect.';

  @override
  String get nearbyErrorAttemptsExhausted =>
      'Pairing attempts are used up. Create a new code on the desktop.';

  @override
  String get nearbyErrorDesktopBusy =>
      'The desktop is already recording or processing audio.';

  @override
  String get nearbyErrorConnectFirst =>
      'Connect to a desktop before recording.';

  @override
  String get nearbyErrorTimeout => 'The desktop did not respond in time.';

  @override
  String get nearbyErrorConnectionLost =>
      'The connection to the desktop was lost.';

  @override
  String get nearbyErrorMicDenied =>
      'Microphone access is required. Allow it in Settings.';

  @override
  String get nearbyErrorRecorderNotReady =>
      'The microphone is not ready. Try again.';

  @override
  String get nearbyErrorMicStream => 'The microphone stopped unexpectedly.';

  @override
  String get nearbyErrorDiscovery =>
      'Could not search the local network. Check Wi-Fi and try again.';

  @override
  String get nearbyErrorUnexpectedResponse =>
      'The desktop sent an unexpected response. Update Shinsoku on both devices and try again.';

  @override
  String get nearbyErrorGeneric =>
      'Something went wrong with the desktop connection.';

  @override
  String get proName => 'Shinsoku Pro';

  @override
  String get proBadge => 'Pro';

  @override
  String get proFeatureProfilesTitle => 'Custom profiles';

  @override
  String get proFeatureProfilesBody =>
      'Create your own profiles and edit any profile\'s prompt and settings.';

  @override
  String get proFeatureAutoTitle => 'Automatic switching per app';

  @override
  String get proFeatureAutoBody =>
      'Field rules and Shortcuts pick the profile for the app you\'re typing in.';

  @override
  String get proFeatureDesktopTitle => 'Desktop';

  @override
  String get proFeatureDesktopBody =>
      'Use this iPhone as the microphone for Shinsoku on your computer.';

  @override
  String get proNote => 'One-time purchase. Family Sharing included.';

  @override
  String proBuyWithPrice(String price) {
    return 'Unlock for $price';
  }

  @override
  String get proBuy => 'Unlock Shinsoku Pro';

  @override
  String get proPriceLoading => 'Loading price…';

  @override
  String get proRestore => 'Restore Purchases';

  @override
  String get proOwned => 'Shinsoku Pro is unlocked. Thank you!';

  @override
  String get proStatusUnlocked => 'Unlocked';

  @override
  String get proSettingsSubtitle =>
      'Custom profiles, per-app switching, Desktop';

  @override
  String get proNoticePending =>
      'Waiting for approval. Pro unlocks as soon as the purchase is approved.';

  @override
  String get proNoticeCancelled => 'Purchase cancelled. Nothing was charged.';

  @override
  String get proNoticeFailed =>
      'The purchase didn\'t go through. Please try again.';

  @override
  String get proNoticeUnavailable =>
      'The App Store isn\'t available right now. Try again later.';

  @override
  String get proNoticeRestored =>
      'Purchase restored. Shinsoku Pro is unlocked.';

  @override
  String get proNoticeNothingToRestore =>
      'No earlier purchase of Shinsoku Pro was found for this Apple Account.';

  @override
  String get proLockedProfileEditor =>
      'Editing profiles needs Shinsoku Pro. You can still pick this profile on the Record screen and in the keyboard.';

  @override
  String get proLockedFieldRules =>
      'Field rules need Shinsoku Pro. Rules you set are kept and apply again once Pro is unlocked.';

  @override
  String get proLockedUseInApps =>
      'Switching profiles from Shortcuts needs Shinsoku Pro.';

  @override
  String get proLockedDesktop =>
      'Use this iPhone as a wireless microphone for Shinsoku on your Mac or PC: speak here, the text lands on the computer. Desktop is part of Shinsoku Pro.';

  @override
  String get proUnlockShort => 'Get Pro';

  @override
  String get recoveredTitle => 'Recovered dictation';

  @override
  String recoveredMeta(String time, String duration) {
    return '$time · $duration';
  }

  @override
  String recoveredMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count more',
      one: '1 more',
    );
    return '$_temp0';
  }

  @override
  String get recoveredBody =>
      'The keyboard stopped before this was transcribed. The audio stays on this iPhone until you insert or discard it.';

  @override
  String get recoveredInsert => 'Insert';

  @override
  String get recoveredDiscard => 'Discard';

  @override
  String get recoveredTranscribing => 'Transcribing…';

  @override
  String get recoveredFailed => 'Couldn\'t transcribe.';

  @override
  String get recoveredTryAgain => 'Try again';

  @override
  String get recoveredInserted =>
      'Added to Drafts. Insert it from the keyboard.';

  @override
  String get recoveredCopied => 'Copied.';

  @override
  String get recoveredPartialInserted =>
      'Connection lost · part of this was already inserted';

  @override
  String get recoveredPartialLatest =>
      'Connection lost · part of this is already your latest dictation';

  @override
  String get recoveredAbout => 'About recovered dictations';

  @override
  String recoveredRow(String duration) {
    return 'Recovered dictation · $duration';
  }

  @override
  String get settingsOnDeviceTitle => 'On this iPhone';

  @override
  String settingsOnDeviceReady(String language) {
    return 'No key needed · $language is on this iPhone';
  }

  @override
  String settingsOnDeviceNeedsDownload(String language) {
    return '$language needs a one-time download';
  }

  @override
  String get settingsOnDeviceDownload => 'Download';

  @override
  String settingsOnDeviceDownloading(String language, int percent) {
    return 'Downloading $language… $percent%';
  }

  @override
  String get settingsOnDeviceDownloadFailed =>
      'Download failed — check the connection and try again';

  @override
  String get settingsOnDeviceNeedsIos26 => 'Needs iOS 26';

  @override
  String get settingsOnDeviceUnavailable => 'Not available on this iPhone';

  @override
  String settingsOnDeviceUnsupported(String language) {
    return '$language isn\'t available on this iPhone';
  }

  @override
  String get settingsOnDeviceNoPolish =>
      'No Bailian key: text stays as spoken, without polishing';

  @override
  String get settingsOnDeviceDownloadHint =>
      'Downloaded once and kept by iOS; the keyboard uses it too';

  @override
  String get recordOfflineOnDevice => 'Offline · on this iPhone, no polish';

  @override
  String get settingsChineseOutputTitle => 'Chinese output';

  @override
  String get settingsChineseOutputAsRecognized => 'As recognized';

  @override
  String get settingsChineseOutputSimplified => 'Simplified Chinese';

  @override
  String get settingsChineseOutputTaiwan => 'Traditional Chinese (Taiwan)';

  @override
  String get settingsChineseOutputHongKong => 'Traditional Chinese (Hong Kong)';

  @override
  String get settingsChineseOutputNote =>
      'Converts Chinese text from recognition and post-processing, in the app and the keyboard. Other languages stay as they are.';

  @override
  String get providerImportTitle => 'Set up providers';

  @override
  String get providerImportIntro => 'This link changes these settings:';

  @override
  String providerImportIntroFrom(String label) {
    return '$label sets up these settings:';
  }

  @override
  String get providerImportKeyReplaced => 'API key: replaced';

  @override
  String get providerImportFailed =>
      'Couldn\'t import. Your settings are unchanged.';

  @override
  String get providerImportNotLoaded =>
      'Couldn\'t read your settings yet. Unlock your iPhone and open the link again.';

  @override
  String get providerImportNewer =>
      'This link needs a newer version of Shinsoku.';

  @override
  String get providerImportInsecure =>
      'This setup link isn\'t secure: its addresses must start with https:// or wss://.';

  @override
  String get providerImportInvalid =>
      'This setup link is damaged or incomplete.';

  @override
  String get settingsServer => 'Server';

  @override
  String get settingsServerReset => 'Reset to default';

  @override
  String get settingsPasteSetupLink => 'Paste setup link';

  @override
  String get settingsPasteSetupLinkSubtitle =>
      'For a link from a chat app that can\'t open it';

  @override
  String get providerPasteNone => 'No setup link on the clipboard.';

  @override
  String get settingsServiceConfig => 'Service configuration';

  @override
  String get providerConfigsTitle => 'Service configurations';

  @override
  String get providerConfigsIntro =>
      'Each configuration keeps its own keys, servers and models for recognition and post-processing. Tap one to use it; the keyboard uses it too.';

  @override
  String get providerConfigDefaultName => 'My configuration';

  @override
  String providerConfigOptions(String name) {
    return 'Options for $name';
  }

  @override
  String get providerConfigRename => 'Rename';

  @override
  String get providerConfigRenameTitle => 'Rename configuration';

  @override
  String get providerConfigNameLabel => 'Name';

  @override
  String get providerConfigDeleteTitle => 'Delete configuration?';

  @override
  String providerConfigDeleteMessage(String name) {
    return '“$name” and its keys will be removed from this iPhone.';
  }

  @override
  String get providerConfigInUseNote =>
      'The configuration in use can’t be deleted. Switch to another one first.';

  @override
  String providerConfigSwitched(String name) {
    return 'Now using $name.';
  }

  @override
  String providerConfigSwitchFailed(String name) {
    return 'Couldn’t switch. $name is still in use.';
  }

  @override
  String get providerConfigSaveFailed => 'Couldn’t save the change.';

  @override
  String get providerImportAddAndUse => 'Add and use';

  @override
  String get providerImportAddOnly => 'Add only';

  @override
  String get providerImportUpdate => 'Update';

  @override
  String providerImportAddsConfig(String name) {
    return 'This adds a new configuration, “$name”. Your other configurations keep their keys. What the link doesn’t set is copied from the one in use.';
  }

  @override
  String providerImportUpdatesConfig(String name) {
    return 'You already have “$name” from this source. Update replaces its settings and switches to it. Other configurations keep their keys.';
  }

  @override
  String providerImportAdded(String name) {
    return 'Added $name. Switch to it in Service configuration.';
  }
}

/// The translations for English (`en_XA`).
class AppLocalizationsEnXa extends AppLocalizationsEn {
  AppLocalizationsEnXa() : super('en_XA');

  @override
  String get commonBack => '[Bàçk lö]';

  @override
  String get commonCancel => '[Çàñçél lö]';

  @override
  String get commonSave => '[Šàvé lö]';

  @override
  String get commonDelete => '[Đéléţé lö]';

  @override
  String get commonCopy => '[Çöpý lö]';

  @override
  String get commonDone => '[Đöñé lö]';

  @override
  String get commonClear => '[Çléàr lö]';

  @override
  String get commonUndo => '[Üñđö lö]';

  @override
  String get commonOpenSettings => '[Öpéñ Šéţţîñĝš löré]';

  @override
  String get tabRecord => '[Réçörđ lö]';

  @override
  String get tabDrafts => '[Đràfţš lö]';

  @override
  String get tabDesktop => '[Đéškţöp lö]';

  @override
  String get tabSettings => '[Šéţţîñĝš lö]';

  @override
  String get paneSwitcherLabel => '[Pàñé lö]';

  @override
  String get recordPlaceholder =>
      '[Ţàp ţhé mîçröphöñé àñđ šţàrţ špéàkîñĝ. lörém îpšüm đö]';

  @override
  String get recordListeningPlaceholder => '[Lîšţéñîñĝ… lör]';

  @override
  String get recordProcessing => '[Pröçéššîñĝ… lör]';

  @override
  String get recordTranscriptLabel => '[Ţràñšçrîpţ lör]';

  @override
  String get recordCopied =>
      '[Çöpîéđ. Îñšérţ îţ fröm ţhé kéýböàrđ ör pàšţé îţ. lörém îpšüm đölör]';

  @override
  String get recordSavedInsert =>
      '[Šàvéđ. Îñšérţ îţ fröm ţhé kéýböàrđ. lörém îpšüm đ]';

  @override
  String get recordResultCopied =>
      '[Çöpîéđ. Pàšţé îţ àñýwhéré, ör îñšérţ îţ fröm ţhé kéýböàrđ. lörém îpšüm đölör šîţ]';

  @override
  String get recordStopped => '[Réçörđîñĝ šţöppéđ lörém]';

  @override
  String get recordHeardTextKept =>
      '[Whàţ wàš héàrđ îš képţ héré àñđ îñ Đràfţš. lörém îpšüm đölö]';

  @override
  String get recordTryAgain => '[Réçörđ àĝàîñ löré]';

  @override
  String get recordStatusReady => '[Réàđý ţö réçörđ lörém]';

  @override
  String get recordStatusListening => '[Lîšţéñîñĝ lör]';

  @override
  String get recordStatusListeningDetail =>
      '[Ţàp šţöp whéñ ýöü àré đöñé špéàkîñĝ. lörém îpšüm đ]';

  @override
  String get recordStatusTranscribing => '[Ţràñšçrîbîñĝ löré]';

  @override
  String get recordTranscribed => '[Réçörđîñĝ ţràñšçrîbéđ lörém î]';

  @override
  String get recordTranscribingDetail =>
      '[Üplöàđîñĝ réçörđéđ àüđîö ţö ţhé šéléçţéđ prövîđér. lörém îpšüm đölör š]';

  @override
  String get recordFailed => '[Réçörđîñĝ fàîléđ lörém]';

  @override
  String get recordMicOffLabel => '[Mîçröphöñé àççéšš îš öff lörém îpš]';

  @override
  String get recordMicOffDetail =>
      '[Àllöw mîçröphöñé àççéšš îñ îÖŠ Šéţţîñĝš, ţhéñ ţrý réçörđîñĝ àĝàîñ. lörém îpšüm đölör šîţ àmé]';

  @override
  String get recordRecorderNotReady =>
      '[Mîçröphöñé pérmîššîöñ wàš ĝràñţéđ büţ ţhé réçörđér îš ñöţ réàđý. Ţrý àĝàîñ. lörém îpšüm đölör šîţ àméţ çö]';

  @override
  String get recordKeyRequiredLabel => '[Prövîđér šéţţîñĝš réqüîréđ lörém îpš]';

  @override
  String get recordKeyRequiredDetail =>
      '[Šàvé à Bàîlîàñ ör Šöñîöx ÀPÎ kéý béföré réçörđîñĝ. lörém îpšüm đölör š]';

  @override
  String get recordProfileLabel => '[Pröfîlé lö]';

  @override
  String get recordButtonStart => '[Šţàrţ réçörđîñĝ lörém]';

  @override
  String get recordButtonStop => '[Šţöp réçörđîñĝ lörém]';

  @override
  String get recordButtonUnavailable => '[Réçörđîñĝ üñàvàîlàblé lörém î]';

  @override
  String profileReasonLine(String name, String why) {
    return '[$name ·  lö$why]';
  }

  @override
  String get profileReasonManual => '[šéţ bý ýöü lör]';

  @override
  String get profileReasonAutomation => '[šéţ bý àüţömàţîöñ lörém]';

  @override
  String get profileReasonDefault => '[đéfàülţ lö]';

  @override
  String get draftsTitle => '[Đràfţš lö]';

  @override
  String get draftsEmpty =>
      '[Ýöür ţràñšçrîpţš àppéàr héré àfţér ýöü réçörđ. lörém îpšüm đölör]';

  @override
  String get draftsToday => '[Ţöđàý lö]';

  @override
  String get draftsYesterday => '[Ýéšţérđàý lör]';

  @override
  String get draftsCopyDraft => '[Çöpý đràfţ lör]';

  @override
  String get draftsDeleted => '[Đràfţ đéléţéđ löré]';

  @override
  String get draftsCopied => '[Đràfţ çöpîéđ ţö çlîpböàrđ. lörém îpš]';

  @override
  String get draftEditorTitle => '[Đràfţ lö]';

  @override
  String draftEditorCaptured(String time, String profile) {
    return '[$time ·  lö$profile]';
  }

  @override
  String get settingsTitle => '[Šéţţîñĝš lö]';

  @override
  String get settingsSectionRecognition => '[Réçöĝñîţîöñ lör]';

  @override
  String get settingsMicrophoneTitle => '[Mîçröphöñé àççéšš lörém]';

  @override
  String get settingsMicrophoneAllowed =>
      '[Àllöwéđ för vöîçé çàpţüré lörém îpš]';

  @override
  String get settingsMicrophoneTapToAllow =>
      '[Ţàp ţö àllöw mîçröphöñé àççéšš lörém îpšüm]';

  @override
  String get settingsSpeechProvider => '[Špééçh prövîđér lörém]';

  @override
  String get settingsPostProcessingTitle => '[Ţéxţ pöšţ-pröçéššîñĝ lörém î]';

  @override
  String settingsPostProcessingSubtitle(String model) {
    return '[Üšé  lö$model för çléàñüp ör ţràñšlàţîöñ lörém îpšü]';
  }

  @override
  String get settingsCloudTitle => '[Çlöüđ pröçéššîñĝ lörém]';

  @override
  String get settingsCloudSaved =>
      '[Prövîđér çréđéñţîàlš àré šàvéđ lörém îpšüm]';

  @override
  String get settingsCloudNotSaved =>
      '[Šàvé prövîđér çréđéñţîàlš béföré réàl ţràñšçrîpţîöñ lörém îpšüm đölör š]';

  @override
  String get settingsLoading => '[Löàđîñĝ šàvéđ šéţţîñĝš lörém îp]';

  @override
  String get settingsRealtimeModel => '[Réàlţîmé möđél lörém]';

  @override
  String get settingsRecognitionMode => '[Réçöĝñîţîöñ möđé lörém]';

  @override
  String get settingsModeStreaming => '[Šţréàmîñĝ lör]';

  @override
  String get settingsStreamingModel => '[Šţréàmîñĝ ÀŠR möđél lörém î]';

  @override
  String get settingsBatchModel => '[Qwéñ-ÀŠR bàţçh möđél lörém î]';

  @override
  String get settingsBaseUrl => '[ÖpéñÀÎ-çömpàţîblé bàšé ÜRL lörém îpš]';

  @override
  String get settingsSectionPostProcessing => '[Pöšţ-pröçéššîñĝ lörém]';

  @override
  String get settingsPolishProvider => '[Prövîđér lö]';

  @override
  String get settingsPolishProviderCustom =>
      '[Çüšţöm (ÖpéñÀÎ-çömpàţîblé) lörém îpš]';

  @override
  String get settingsPolishProviderSheetTitle =>
      '[Pöšţ-pröçéššîñĝ prövîđér lörém îpš]';

  @override
  String get settingsPolishSameKey => '[Šàmé kéý àš réçöĝñîţîöñ lörém îp]';

  @override
  String get settingsPolishSameKeySubtitle =>
      '[Üšéš ţhé Bàîlîàñ ÀPÎ kéý àbövé lörém îpšüm]';

  @override
  String get settingsPolishModel => '[Möđél lö]';

  @override
  String get settingsPolishBrowse => '[Bröwšé möđélš löré]';

  @override
  String get settingsPolishTest => '[Ţéšţ lö]';

  @override
  String get settingsPolishTesting => '[Ţéšţîñĝ… lö]';

  @override
  String settingsPolishTestOk(String model) {
    return '[“ lö$model” àñšwéréđ. Pöšţ-pröçéššîñĝ wörkš. lörém îpšüm đ]';
  }

  @override
  String get settingsPolishTestFailed => '[Ţéšţ fàîléđ lör]';

  @override
  String get settingsPolishBaseInvalid =>
      '[Éñţér àñ àđđréšš ţhàţ šţàrţš wîţh hţţpš:// lörém îpšüm đölö]';

  @override
  String get settingsPolishBaseInsecure =>
      '[Plàîñ hţţp wörkš öñlý för à šérvér öñ ýöür löçàl ñéţwörk. Üšé hţţpš. lörém îpšüm đölör šîţ àméţ]';

  @override
  String get settingsPolishBaseNoVersion =>
      '[Ñö véršîöñ îñ ţhé àđđréšš (lîké /v1). Möšţ prövîđérš ñééđ îţ. lörém îpšüm đölör šîţ à]';

  @override
  String get settingsPolishBaseLocal =>
      '[Löçàl šérvér: wörkš îñ ţhé àpp. Ţhé kéýböàrđ çàñ\'ţ réàçh îţ àñđ îñšérţš ýöür wörđš àš šàîđ. lörém îpšüm đölör šîţ àméţ çöñšéçţé]';

  @override
  String settingsPolishCustomHost(String host) {
    return '[Ýöür kéý àñđ đîçţàţéđ ţéxţ ĝö ţö  lörém îpšüm$host. lö]';
  }

  @override
  String settingsPolishModelMissing(String model) {
    return '[“ lö$model” îšñ\'ţ îñ ţhîš prövîđér\'š lîšţ. Çhööšé àñöţhér möđél. lörém îpšüm đölör šîţ]';
  }

  @override
  String settingsPolishModelFlagged(String model) {
    return '[“ lö$model” wàš üñàvàîlàblé îñ à réçéñţ đîçţàţîöñ. Çhööšé àñöţhér möđél. lörém îpšüm đölör šîţ àm]';
  }

  @override
  String get polishModelsTitle => '[Möđélš lö]';

  @override
  String get polishModelsSearch => '[Šéàrçh ör ţýpé à möđél îđ lörém îpš]';

  @override
  String polishModelsUse(String id) {
    return '[Üšé “ lö$id” lö]';
  }

  @override
  String get polishModelsShowAll => '[Šhöw àll möđélš lörém]';

  @override
  String polishModelsShowAllSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hîđđéñ: špééçh, îmàĝé ör émbéđđîñĝ lörém îpšüm đ',
      one: '1 hîđđéñ: špééçh, îmàĝé ör émbéđđîñĝ lörém îpšüm đ',
    );
    return '[$_temp0]';
  }

  @override
  String get polishModelsRefresh => '[Réfréšh lö]';

  @override
  String get polishModelsLoading => '[Löàđîñĝ möđélš… lörém]';

  @override
  String polishModelsListFrom(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '[Lîšţ fröm  lör$dateString]';
  }

  @override
  String get polishModelsEmpty =>
      '[Ñö möđélš màţçh. Ýöü çàñ šţîll üšé ţhé îđ ýöü ţýpéđ. lörém îpšüm đölör šî]';

  @override
  String get polishModelsErrKey =>
      '[Ţhé prövîđér đîđ ñöţ àççépţ ţhé kéý. Çhéçk îţ, ţhéñ réfréšh. lörém îpšüm đölör šîţ à]';

  @override
  String get polishModelsErrNoList =>
      '[Ţhîš prövîđér hàš ñö möđél lîšţ. Ţýpé ţhé möđél îđ. lörém îpšüm đölör š]';

  @override
  String get polishModelsErrTimeout =>
      '[Ţhé möđél lîšţ ţöök ţöö löñĝ. Ţrý àĝàîñ. lörém îpšüm đöl]';

  @override
  String get polishModelsErrNetwork =>
      '[Çàñ\'ţ réàçh ţhé prövîđér. Çhéçk ýöür çöññéçţîöñ. lörém îpšüm đölör]';

  @override
  String get polishModelsErrOther =>
      '[Çöülđñ\'ţ löàđ ţhé möđél lîšţ. Ţýpé ţhé möđél îđ ör ţrý àĝàîñ. lörém îpšüm đölör šîţ à]';

  @override
  String get polishModelsReasoning => '[Réàšöñîñĝ lör]';

  @override
  String polishModelsContext(int k) {
    return '[${k}K çöñţéxţ lör]';
  }

  @override
  String get settingsRealtimeUrl => '[Réàlţîmé WébŠöçkéţ ÜRL lörém îp]';

  @override
  String settingsSaveFailed(String reason) {
    return '[Šéţţîñĝš wéré ñöţ šàvéđ.  lörém îpš$reason]';
  }

  @override
  String get settingsSectionProfiles => '[Pröfîléš lö]';

  @override
  String get settingsAddProfile => '[Àđđ pröfîlé lör]';

  @override
  String get settingsUseInApps => '[Üšé îñ àppš lör]';

  @override
  String get settingsUseInAppsSubtitle =>
      '[Šwîţçh pröfîlé whéñ ýöü öpéñ àñ àpp lörém îpšüm đ]';

  @override
  String get settingsFieldRules => '[Fîélđ rüléš lör]';

  @override
  String get settingsFieldRulesSubtitle =>
      '[Šéàrçh, wéb àđđréšš, émàîl, méššàĝé lörém îpšüm đ]';

  @override
  String get settingsSectionKeyboard => '[Kéýböàrđ lö]';

  @override
  String get settingsKeyboardSetup => '[Kéýböàrđ šéţüp lörém]';

  @override
  String get settingsKeyboardSetupSubtitle =>
      '[Àđđ Šhîñšökü àñđ àllöw Füll Àççéšš lörém îpšüm đ]';

  @override
  String get settingsRecordInKeyboard =>
      '[Réçörđ îñšîđé ţhé kéýböàrđ lörém îpš]';

  @override
  String get settingsRecordInKeyboardSubtitle =>
      '[Whéñ öff, ţhé kéýböàrđ öpéñš Šhîñšökü ţö réçörđ. lörém îpšüm đölör]';

  @override
  String get settingsApiKey => '[ÀPÎ kéý lö]';

  @override
  String get settingsShowKey => '[Šhöw kéý lö]';

  @override
  String get settingsHideKey => '[Hîđé kéý lö]';

  @override
  String get keyboardSetupTitle => '[Kéýböàrđ lö]';

  @override
  String get keyboardSetupIntro =>
      '[Üšé Šhîñšökü fröm àñý ţéxţ fîélđ. lörém îpšüm]';

  @override
  String get keyboardStep1 =>
      '[Öpéñ Šéţţîñĝš › Ĝéñéràl › Kéýböàrđ › Kéýböàrđš. lörém îpšüm đölör]';

  @override
  String get keyboardStep2 =>
      '[Ţàp Àđđ Ñéw Kéýböàrđ àñđ çhööšé Šhîñšökü. lörém îpšüm đöl]';

  @override
  String get keyboardStep3 =>
      '[Ţàp Šhîñšökü àñđ ţürñ öñ Àllöw Füll Àççéšš, šö ţhé kéýböàrđ çàñ réçörđ àñđ îñšérţ ýöür ţéxţ. lörém îpšüm đölör šîţ àméţ çöñšéçţéţ]';

  @override
  String get keyboardFullAccessWhy =>
      '[Whý Füll Àççéšš? Ţö léţ ýöü đîçţàţé rîĝhţ îñ ţhé kéýböàrđ, Šhîñšökü réçörđš wîţh ţhé mîçröphöñé pérmîššîöñ ýöü ĝàvé ţhé àpp. Öñlý whîlé ýöü đîçţàţé, ţhé àüđîö ĝöéš šţràîĝhţ ţö ţhé špééçh prövîđér ýöü çhöšé àñđ ţhé ţéxţ ţö ýöür ÀÎ šérvîçé, ör réçöĝñîţîöñ rüñš öñ ţhîš îPhöñé wîţh ñö ñéţwörk. Ñöţhîñĝ ĝöéš ţö Pöţàfréé. À đîçţàţîöñ ţhàţ îš ñöţ fîñîšhéđ šţàýš öñ ţhîš îPhöñé üñţîl ýöü îñšérţ ör đîšçàrđ îţ. Ţürñ öff “Réçörđ îñšîđé ţhé kéýböàrđ” îñ Šéţţîñĝš àñđ ţhé kéýböàrđ öpéñš ţhé àpp ţö réçörđ îñšţéàđ. lörém îpšüm đölör šîţ àméţ çöñšéçţéţür àđîpîšçîñĝ élîţ šéđ đö]';

  @override
  String get useInAppsSummary =>
      '[Šhîñšökü çàñ šwîţçh pröfîlé bý îţšélf whéñ ýöü öpéñ àñ àpp. Šhörţçüţš wàţçhéš för ţhé àpp; Šhîñšökü šéţš ţhé pröfîlé. lörém îpšüm đölör šîţ àméţ çöñšéçţéţür àđîpîšç]';

  @override
  String get useInAppsWhenOpened => '[Whéñ ţhé àpp îš öpéñéđ lörém îp]';

  @override
  String get useInAppsWhenClosed => '[Whéñ ţhé àpp îš çlöšéđ lörém îp]';

  @override
  String get useInAppsOpenStep1 =>
      '[Îñ Šhörţçüţš, öpéñ Àüţömàţîöñ àñđ ţàp Ñéw Àüţömàţîöñ. lörém îpšüm đölör šî]';

  @override
  String get useInAppsOpenStep2 =>
      '[Çhööšé Àpp, pîçk ţhé àpp, àñđ šéléçţ Îš Öpéñéđ. Ţürñ öñ Rüñ Îmméđîàţélý. lörém îpšüm đölör šîţ àméţ ç]';

  @override
  String get useInAppsOpenStep3 =>
      '[Àđđ ţhé àçţîöñ Šéţ Šhîñšökü Pröfîlé àñđ çhööšé ţhé pröfîlé för ţhàţ àpp. lörém îpšüm đölör šîţ àméţ ç]';

  @override
  String get useInAppsCloseStep1 =>
      '[Àđđ à šéçöñđ àüţömàţîöñ för ţhé šàmé àpp àñđ šéléçţ Îš Çlöšéđ. Ţürñ öñ Rüñ Îmméđîàţélý. lörém îpšüm đölör šîţ àméţ çöñšéçţ]';

  @override
  String get useInAppsCloseStep2 =>
      '[Àđđ Šéţ Šhîñšökü Pröfîlé àñđ çhööšé ýöür đéfàülţ pröfîlé, šö öţhér àppš ĝö bàçk ţö îţ. lörém îpšüm đölör šîţ àméţ çöñšéç]';

  @override
  String get useInAppsKeyboardNote =>
      '[Ýöü çàñ àlšö ţàp ţhé pröfîlé ñàmé îñ ţhé kéýböàrđ ţö šwîţçh. Îţ šţàýš üñţîl àñ àüţömàţîöñ rüñš àĝàîñ. lörém îpšüm đölör šîţ àméţ çöñšéçţéţür]';

  @override
  String get useInAppsReadyMade =>
      '[Éàçh pröfîlé àlšö hàš à réàđý-màđé àçţîöñ îñ ţhé Šhörţçüţš àpp, šüçh àš “Šwîţçh Šhîñšökü ţö Çhàţ”. Ñö šéţüp ñééđéđ. lörém îpšüm đölör šîţ àméţ çöñšéçţéţür àđîpîš]';

  @override
  String get useInAppsIosNote =>
      '[Ţhé Šhörţçüţš àçţîöñš ñééđ îÖŠ 16 ör làţér. lörém îpšüm đölö]';

  @override
  String get useInAppsOpenShortcuts => '[Öpéñ Šhörţçüţš lörém]';

  @override
  String get fieldRulesTitle => '[Fîélđ rüléš lör]';

  @override
  String get fieldRulesSummary =>
      '[Üšé à pröfîlé àüţömàţîçàllý îñ çérţàîñ kîñđš öf fîélđ. Îţ àpplîéš öñlý whéñ ýöü hàvé ñöţ pîçkéđ à pröfîlé îñ ţhé kéýböàrđ àñđ ñö àüţömàţîöñ hàš šéţ öñé. lörém îpšüm đölör šîţ àméţ çöñšéçţéţür àđîpîšçîñĝ élîţ šéđ đ]';

  @override
  String get fieldRulesNone => '[Ñöñé lö]';

  @override
  String get fieldKindSearch => '[Šéàrçh lö]';

  @override
  String get fieldKindUrl => '[Wéb àđđréšš lör]';

  @override
  String get fieldKindEmail => '[Émàîl lö]';

  @override
  String get fieldKindMessage => '[Méššàĝé lö]';

  @override
  String get profileNewTitle => '[Ñéw pröfîlé lör]';

  @override
  String get profileBlankTitle => '[Blàñk lö]';

  @override
  String get profileBlankSubtitle =>
      '[Šţàrţ fröm ţhé đéfàülţ îñšţrüçţîöñ lörém îpšüm đ]';

  @override
  String get profileTranslateTitle => '[Ţràñšlàţé ţö… löré]';

  @override
  String get profileTranslateSubtitle =>
      '[Špééçh çöméš öüţ îñ ţhé làñĝüàĝé ýöü pîçk lörém îpšüm đöl]';

  @override
  String profileTranslateToName(String language) {
    return '[Ţö  lö$language]';
  }

  @override
  String profileTranslateToDescription(String language) {
    return '[Ţràñšlàţé špééçh îñţö  lörém îp$language]';
  }

  @override
  String profileCopyName(String name) {
    return '[$name çöpý lö]';
  }

  @override
  String get profileDuplicate => '[Đüplîçàţé pröfîlé lörém]';

  @override
  String get profileEditTitle => '[Éđîţ pröfîlé löré]';

  @override
  String get profileNameLabel => '[Ñàmé lö]';

  @override
  String get profilePromptLabel => '[Pöšţ-pröçéššîñĝ prömpţ lörém îp]';

  @override
  String get profilePromptHelper =>
      '[Éxàmplé: Ţràñšlàţé Çhîñéšé špééçh îñţö ñàţüràl Éñĝlîšh. lörém îpšüm đölör šîţ]';

  @override
  String get profileAfterText => '[Àfţér ţhé ţéxţ lörém]';

  @override
  String get profileSuffixNothing => '[Ñöţhîñĝ lö]';

  @override
  String get profileSuffixSpace => '[Špàçé lö]';

  @override
  String get profileSuffixNewLine => '[Ñéw lîñé lö]';

  @override
  String get profileAutoCommit => '[Àüţö çömmîţ lör]';

  @override
  String get profileAutoCommitSubtitle =>
      '[Îñšérţ wîţhöüţ à révîéw šţép lörém îpšü]';

  @override
  String get profileDelete => '[Đéléţé pröfîlé lörém]';

  @override
  String profileDeleteConfirm(String name) {
    return '[Đéléţé \" lö$name\"? lö]';
  }

  @override
  String get profileKeepOne => '[Kéép àţ léàšţ öñé pröfîlé lörém îpš]';

  @override
  String get profileUntitled => '[Üñţîţléđ lö]';

  @override
  String get profileDefaultIntent =>
      '[Çléàñ üp ţhé ţràñšçrîpţ. Réţürñ öñlý ţhé fîñàl ţéxţ. lörém îpšüm đölör šî]';

  @override
  String get profileDictationName => '[Đîçţàţîöñ lör]';

  @override
  String get profileDictationIntent =>
      '[Çléàñ špééçh îñţö ñàţüràl pröšé lörém îpšüm]';

  @override
  String get profileChatName => '[Çhàţ lö]';

  @override
  String get profileChatIntent =>
      '[Màké ţhé ţéxţ çöñçîšé àñđ çöñvéršàţîöñàl lörém îpšüm đöl]';

  @override
  String get profileReviewName => '[Révîéw lö]';

  @override
  String get profileReviewIntent =>
      '[Hölđ ţràñšçrîpţ för màñüàl révîéw lörém îpšüm]';

  @override
  String get profileTranslationDescription =>
      '[Ţràñšlàţé špééçh îñţö Éñĝlîšh lörém îpšüm]';

  @override
  String get profileZhToEnName => '[ZH -> ÉÑ lö]';

  @override
  String get profileZhToEnIntent =>
      '[Ţràñšlàţé Çhîñéšé špééçh îñţö ñàţüràl Éñĝlîšh. Préšérvé ţhé méàñîñĝ, kéép îţ çöñçîšé, àñđ réţürñ öñlý ţhé Éñĝlîšh ţéxţ. lörém îpšüm đölör šîţ àméţ çöñšéçţéţür àđîpîšçî]';

  @override
  String get profileTranslateToEnName => '[Ţràñšlàţé -> ÉÑ lörém]';

  @override
  String get profileTranslateToEnIntent =>
      '[Ţràñšlàţé ţhé špééçh îñţö ñàţüràl Éñĝlîšh, whàţévér làñĝüàĝé îţ îš îñ. Préšérvé ţhé méàñîñĝ, kéép îţ çöñçîšé, àñđ réţürñ öñlý ţhé Éñĝlîšh ţéxţ. lörém îpšüm đölör šîţ àméţ çöñšéçţéţür àđîpîšçîñĝ élîţ š]';

  @override
  String get profileJaToEnName => '[JÀ -> ÉÑ lö]';

  @override
  String get profileJaToEnIntent =>
      '[Ţràñšlàţé Jàpàñéšé špééçh îñţö ñàţüràl Éñĝlîšh. Préšérvé ţhé méàñîñĝ, kéép îţ çöñçîšé, àñđ réţürñ öñlý ţhé Éñĝlîšh ţéxţ. lörém îpšüm đölör šîţ àméţ çöñšéçţéţür àđîpîšçî]';

  @override
  String get profileKoToEnName => '[KÖ -> ÉÑ lö]';

  @override
  String get profileKoToEnIntent =>
      '[Ţràñšlàţé Köréàñ špééçh îñţö ñàţüràl Éñĝlîšh. Préšérvé ţhé méàñîñĝ, kéép îţ çöñçîšé, àñđ réţürñ öñlý ţhé Éñĝlîšh ţéxţ. lörém îpšüm đölör šîţ àméţ çöñšéçţéţür àđîpîšç]';

  @override
  String get profileDeToEnName => '[ĐÉ -> ÉÑ lö]';

  @override
  String get profileDeToEnIntent =>
      '[Ţràñšlàţé Ĝérmàñ špééçh îñţö ñàţüràl Éñĝlîšh. Préšérvé ţhé méàñîñĝ, kéép îţ çöñçîšé, àñđ réţürñ öñlý ţhé Éñĝlîšh ţéxţ. lörém îpšüm đölör šîţ àméţ çöñšéçţéţür àđîpîšç]';

  @override
  String get profileEsToEnName => '[ÉŠ -> ÉÑ lö]';

  @override
  String get profileEsToEnIntent =>
      '[Ţràñšlàţé Špàñîšh špééçh îñţö ñàţüràl Éñĝlîšh. Préšérvé ţhé méàñîñĝ, kéép îţ çöñçîšé, àñđ réţürñ öñlý ţhé Éñĝlîšh ţéxţ. lörém îpšüm đölör šîţ àméţ çöñšéçţéţür àđîpîšçî]';

  @override
  String get profileFrToEnName => '[FR -> ÉÑ lö]';

  @override
  String get profileFrToEnIntent =>
      '[Ţràñšlàţé Fréñçh špééçh îñţö ñàţüràl Éñĝlîšh. Préšérvé ţhé méàñîñĝ, kéép îţ çöñçîšé, àñđ réţürñ öñlý ţhé Éñĝlîšh ţéxţ. lörém îpšüm đölör šîţ àméţ çöñšéçţéţür àđîpîšç]';

  @override
  String get profilePtToEnName => '[PŢ -> ÉÑ lö]';

  @override
  String get profilePtToEnIntent =>
      '[Ţràñšlàţé Pörţüĝüéšé špééçh îñţö ñàţüràl Éñĝlîšh. Préšérvé ţhé méàñîñĝ, kéép îţ çöñçîšé, àñđ réţürñ öñlý ţhé Éñĝlîšh ţéxţ. lörém îpšüm đölör šîţ àméţ çöñšéçţéţür àđîpîšçîñ]';

  @override
  String get profileItToEnName => '[ÎŢ -> ÉÑ lö]';

  @override
  String get profileItToEnIntent =>
      '[Ţràñšlàţé Îţàlîàñ špééçh îñţö ñàţüràl Éñĝlîšh. Préšérvé ţhé méàñîñĝ, kéép îţ çöñçîšé, àñđ réţürñ öñlý ţhé Éñĝlîšh ţéxţ. lörém îpšüm đölör šîţ àméţ çöñšéçţéţür àđîpîšçî]';

  @override
  String get shellAlreadyRecording =>
      '[Šhîñšökü îš àlréàđý réçörđîñĝ. lörém îpšüm]';

  @override
  String shellPostProcessingEnabled(String profile) {
    return '[Ţéxţ pöšţ-pröçéššîñĝ éñàbléđ för  lörém îpšüm$profile. lö]';
  }

  @override
  String shellPostProcessingNotSaved(String reason) {
    return '[Pöšţ-pröçéššîñĝ šéţţîñĝ wàš ñöţ šàvéđ.  lörém îpšüm đöl$reason]';
  }

  @override
  String shellClipboardFailed(String reason) {
    return '[Çöülđ ñöţ çöpý ţhé ţéxţ.  lörém îpš$reason]';
  }

  @override
  String get failureTimeout =>
      '[Ţhé prövîđér ţöök ţöö löñĝ ţö àñšwér. Çhéçk ýöür çöññéçţîöñ àñđ ţrý àĝàîñ. lörém îpšüm đölör šîţ àméţ çö]';

  @override
  String get failureNetwork =>
      '[Ñö çöññéçţîöñ ţö ţhé prövîđér. Çhéçk ýöür ñéţwörk àñđ ţrý àĝàîñ. lörém îpšüm đölör šîţ àmé]';

  @override
  String get failureConnectionLost =>
      '[Ţhé çöññéçţîöñ wàš löšţ. Ţrý àĝàîñ. lörém îpšüm đ]';

  @override
  String get failureKeyMissing =>
      '[Ñö ÀPÎ kéý îš šàvéđ. Àđđ öñé îñ Šéţţîñĝš. lörém îpšüm đöl]';

  @override
  String get failureKeyInvalid =>
      '[Ţhé prövîđér đîđ ñöţ àççépţ ýöür ÀPÎ kéý. Çhéçk îţ îñ Šéţţîñĝš. lörém îpšüm đölör šîţ àm]';

  @override
  String failureModelUnavailable(String model) {
    return '[Möđél “ lö$model” îš ñö löñĝér àvàîlàblé. Çhööšé àñöţhér îñ Šéţţîñĝš. lörém îpšüm đölör šî]';
  }

  @override
  String get failurePolishEndpointNotFound =>
      '[Ţhé pöšţ-pröçéššîñĝ šérvér đîđ ñöţ fîñđ ţhîš àđđréšš. Çhéçk ţhé bàšé ÜRL îñ Šéţţîñĝš. lörém îpšüm đölör šîţ àméţ çöñšéç]';

  @override
  String get failureQuota =>
      '[Ţhé prövîđér répörţš ñö qüöţà léfţ ör ţöö màñý réqüéšţš. Çhéçk ýöür àççöüñţ. lörém îpšüm đölör šîţ àméţ çö]';

  @override
  String failureProviderMessage(String message) {
    return '[Prövîđér:  lör$message]';
  }

  @override
  String get failureNothingHeard =>
      '[Ñö špééçh wàš réçöĝñîzéđ. Ţrý àĝàîñ. lörém îpšüm đ]';

  @override
  String get failureRecording =>
      '[Ţhé réçörđîñĝ çöülđ ñöţ bé çömpléţéđ. Ţrý àĝàîñ. lörém îpšüm đölör]';

  @override
  String get failureMicrophone =>
      '[Ţhé mîçröphöñé îš ñöţ àvàîlàblé. Çhéçk mîçröphöñé àççéšš îñ Šéţţîñĝš. lörém îpšüm đölör šîţ àméţ]';

  @override
  String get failureGeneric => '[Šöméţhîñĝ wéñţ wröñĝ. Ţrý àĝàîñ. lörém îpšüm]';

  @override
  String get nearbyTitle => '[Đéškţöp Mîç lör]';

  @override
  String get nearbySubtitle => '[Prîvàţé löçàl çöññéçţîöñ lörém îpš]';

  @override
  String get nearbySectionDesktop => '[Đéškţöp lö]';

  @override
  String get nearbyFindDesktops => '[Fîñđ Đéškţöpš löré]';

  @override
  String get nearbyAddManually => '[Àđđ đéškţöp màñüàllý lörém î]';

  @override
  String get nearbyEndpointLabel => '[WŠŠ éñđpöîñţ löré]';

  @override
  String get nearbyCertificateLabel => '[Çérţîfîçàţé ŠHÀ-256 lörém î]';

  @override
  String get nearbyAdd => '[Àđđ lö]';

  @override
  String get nearbySectionTrust => '[Ţrüšţ lö]';

  @override
  String get nearbyTrustedDesktop => '[Ţrüšţéđ đéškţöp lörém]';

  @override
  String get nearbyCertificateFingerprint =>
      '[Çérţîfîçàţé fîñĝérprîñţ lörém îp]';

  @override
  String get nearbyMatchesTitle => '[Màţçhéš đéškţöp Šéţţîñĝš lörém îpš]';

  @override
  String get nearbyMatchesSubtitle =>
      '[Çömpàré îţ wîţh Šéţţîñĝš öñ ţhé đéškţöp lörém îpšüm đöl]';

  @override
  String get nearbyPairingCodeLabel =>
      '[Pàîrîñĝ çöđé šhöwñ öñ ţhé đéškţöp lörém îpšüm]';

  @override
  String get nearbyDisconnect => '[Đîšçöññéçţ lör]';

  @override
  String get nearbyConnect => '[Çöññéçţ lö]';

  @override
  String get nearbyPairAndConnect => '[Pàîr àñđ Çöññéçţ lörém]';

  @override
  String get nearbyForget => '[Förĝéţ đéškţöp lörém]';

  @override
  String get nearbySectionRemoteInput => '[Rémöţé îñpüţ löré]';

  @override
  String get nearbyProfileRow => '[Pröfîlé lö]';

  @override
  String get nearbyProfileAutomatic => '[Đéškţöp àüţömàţîç lörém]';

  @override
  String get nearbyProfileSheetTitle => '[Đéškţöp pröfîlé lörém]';

  @override
  String get nearbyStopAndTranscribe => '[Šţöp àñđ ţràñšçrîbé lörém î]';

  @override
  String get nearbyStartRemote => '[Šţàrţ rémöţé đîçţàţîöñ lörém îp]';

  @override
  String get nearbyConnectToDictate =>
      '[Çöññéçţ ţö à đéškţöp ţö đîçţàţé îñţö îţ lörém îpšüm đöl]';

  @override
  String nearbyConnectingTo(String name) {
    return '[Çöññéçţîñĝ ţö  lörém$name]';
  }

  @override
  String nearbyConnectedTo(String name) {
    return '[Çöññéçţéđ ţö  löré$name]';
  }

  @override
  String get nearbyStreaming => '[Šţréàmîñĝ mîçröphöñé àüđîö lörém îpš]';

  @override
  String nearbyStreamingGaps(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Šţréàmîñĝ wîţh  lörém$countString mîššîñĝ fràméš lörém',
      one: 'Šţréàmîñĝ wîţh 1 mîššîñĝ fràmé lörém îpšüm',
    );
    return '[$_temp0]';
  }

  @override
  String get nearbyRecordingSent => '[Réçörđîñĝ šéñţ ţö đéškţöp lörém îpš]';

  @override
  String get nearbyNotConnected => '[Ñöţ çöññéçţéđ löré]';

  @override
  String get nearbyDisconnected => '[Đéškţöp đîšçöññéçţéđ lörém î]';

  @override
  String get nearbySearching => '[Šéàrçhîñĝ ţhé löçàl ñéţwörk lörém îpšü]';

  @override
  String get nearbyNoneFound => '[Ñö Šhîñšökü đéškţöp föüñđ lörém îpš]';

  @override
  String nearbyDesktopsFound(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString đéškţöpš föüñđ lörém',
      one: '1 đéškţöp föüñđ lörém',
    );
    return '[$_temp0]';
  }

  @override
  String get nearbyTrustedSelected => '[Ţrüšţéđ đéškţöp šéléçţéđ lörém îpš]';

  @override
  String get nearbyVerifyFingerprint =>
      '[Vérîfý ţhé đéškţöp fîñĝérprîñţ lörém îpšüm]';

  @override
  String get nearbyTrustRemoved => '[Löçàl ţrüšţ rémövéđ lörém î]';

  @override
  String get nearbyErrorPairingCodeRequired =>
      '[Éñţér ţhé ţwö-đîĝîţ çöđé šhöwñ öñ đéškţöp. lörém îpšüm đölö]';

  @override
  String get nearbyErrorFingerprintInvalid =>
      '[Ţhé çérţîfîçàţé fîñĝérprîñţ îš ñöţ vàlîđ. Éñţér àll 64 héxàđéçîmàl çhàràçţérš. lörém îpšüm đölör šîţ àméţ çöñ]';

  @override
  String get nearbyErrorEndpointInvalid =>
      '[Éñţér à vàlîđ wšš:// höšţ àñđ pörţ. lörém îpšüm đ]';

  @override
  String get nearbyErrorCertificateChanged =>
      '[Ţhé đéškţöp çérţîfîçàţé hàš çhàñĝéđ. Förĝéţ îţ àñđ pàîr àĝàîñ. lörém îpšüm đölör šîţ àm]';

  @override
  String get nearbyErrorCredentialMissing =>
      '[Ţhîš đéškţöp rémémbérš ţhîš đévîçé, büţ ţhé löçàl çréđéñţîàl îš mîššîñĝ. Révöké îţ öñ ţhé đéškţöp àñđ pàîr àĝàîñ. lörém îpšüm đölör šîţ àméţ çöñšéçţéţür àđîpî]';

  @override
  String get nearbyErrorPairingUnavailable =>
      '[Çréàţé à pàîrîñĝ çöđé îñ đéškţöp Šéţţîñĝš, ţhéñ çöññéçţ àĝàîñ. lörém îpšüm đölör šîţ àm]';

  @override
  String get nearbyErrorPairingExpired =>
      '[Ţhé đéškţöp pàîrîñĝ çöđé éxpîréđ. Çréàţé à ñéw öñé. lörém îpšüm đölör š]';

  @override
  String get nearbyErrorWrongCode =>
      '[Ţhé pàîrîñĝ çöđé îš îñçörréçţ. lörém îpšüm]';

  @override
  String get nearbyErrorAttemptsExhausted =>
      '[Pàîrîñĝ àţţémpţš àré üšéđ üp. Çréàţé à ñéw çöđé öñ ţhé đéškţöp. lörém îpšüm đölör šîţ àm]';

  @override
  String get nearbyErrorDesktopBusy =>
      '[Ţhé đéškţöp îš àlréàđý réçörđîñĝ ör pröçéššîñĝ àüđîö. lörém îpšüm đölör šî]';

  @override
  String get nearbyErrorConnectFirst =>
      '[Çöññéçţ ţö à đéškţöp béföré réçörđîñĝ. lörém îpšüm đö]';

  @override
  String get nearbyErrorTimeout =>
      '[Ţhé đéškţöp đîđ ñöţ réšpöñđ îñ ţîmé. lörém îpšüm đ]';

  @override
  String get nearbyErrorConnectionLost =>
      '[Ţhé çöññéçţîöñ ţö ţhé đéškţöp wàš löšţ. lörém îpšüm đöl]';

  @override
  String get nearbyErrorMicDenied =>
      '[Mîçröphöñé àççéšš îš réqüîréđ. Àllöw îţ îñ Šéţţîñĝš. lörém îpšüm đölör šî]';

  @override
  String get nearbyErrorRecorderNotReady =>
      '[Ţhé mîçröphöñé îš ñöţ réàđý. Ţrý àĝàîñ. lörém îpšüm đöl]';

  @override
  String get nearbyErrorMicStream =>
      '[Ţhé mîçröphöñé šţöppéđ üñéxpéçţéđlý. lörém îpšüm đ]';

  @override
  String get nearbyErrorDiscovery =>
      '[Çöülđ ñöţ šéàrçh ţhé löçàl ñéţwörk. Çhéçk Wî-Fî àñđ ţrý àĝàîñ. lörém îpšüm đölör šîţ àm]';

  @override
  String get nearbyErrorUnexpectedResponse =>
      '[Ţhé đéškţöp šéñţ àñ üñéxpéçţéđ réšpöñšé. Üpđàţé Šhîñšökü öñ böţh đévîçéš àñđ ţrý àĝàîñ. lörém îpšüm đölör šîţ àméţ çöñšéçţ]';

  @override
  String get nearbyErrorGeneric =>
      '[Šöméţhîñĝ wéñţ wröñĝ wîţh ţhé đéškţöp çöññéçţîöñ. lörém îpšüm đölör š]';

  @override
  String get proName => '[Šhîñšökü Prö löré]';

  @override
  String get proBadge => '[Prö lö]';

  @override
  String get proFeatureProfilesTitle => '[Çüšţöm pröfîléš lörém]';

  @override
  String get proFeatureProfilesBody =>
      '[Çréàţé ýöür öwñ pröfîléš àñđ éđîţ àñý pröfîlé\'š prömpţ àñđ šéţţîñĝš. lörém îpšüm đölör šîţ àméţ]';

  @override
  String get proFeatureAutoTitle => '[Àüţömàţîç šwîţçhîñĝ pér àpp lörém îpšü]';

  @override
  String get proFeatureAutoBody =>
      '[Fîélđ rüléš àñđ Šhörţçüţš pîçk ţhé pröfîlé för ţhé àpp ýöü\'ré ţýpîñĝ îñ. lörém îpšüm đölör šîţ àméţ ç]';

  @override
  String get proFeatureDesktopTitle => '[Đéškţöp lö]';

  @override
  String get proFeatureDesktopBody =>
      '[Üšé ţhîš îPhöñé àš ţhé mîçröphöñé för Šhîñšökü öñ ýöür çömpüţér. lörém îpšüm đölör šîţ àmé]';

  @override
  String get proNote =>
      '[Öñé-ţîmé pürçhàšé. Fàmîlý Šhàrîñĝ îñçlüđéđ. lörém îpšüm đölö]';

  @override
  String proBuyWithPrice(String price) {
    return '[Üñlöçk för  lör$price]';
  }

  @override
  String get proBuy => '[Üñlöçk Šhîñšökü Prö lörém î]';

  @override
  String get proPriceLoading => '[Löàđîñĝ prîçé… lörém]';

  @override
  String get proRestore => '[Réšţöré Pürçhàšéš lörém]';

  @override
  String get proOwned => '[Šhîñšökü Prö îš üñlöçkéđ. Ţhàñk ýöü! lörém îpšüm đ]';

  @override
  String get proStatusUnlocked => '[Üñlöçkéđ lö]';

  @override
  String get proSettingsSubtitle =>
      '[Çüšţöm pröfîléš, pér-àpp šwîţçhîñĝ, Đéškţöp lörém îpšüm đölö]';

  @override
  String get proNoticePending =>
      '[Wàîţîñĝ för àpprövàl. Prö üñlöçkš àš šööñ àš ţhé pürçhàšé îš àpprövéđ. lörém îpšüm đölör šîţ àméţ]';

  @override
  String get proNoticeCancelled =>
      '[Pürçhàšé çàñçélléđ. Ñöţhîñĝ wàš çhàrĝéđ. lörém îpšüm đöl]';

  @override
  String get proNoticeFailed =>
      '[Ţhé pürçhàšé đîđñ\'ţ ĝö ţhröüĝh. Pléàšé ţrý àĝàîñ. lörém îpšüm đölör š]';

  @override
  String get proNoticeUnavailable =>
      '[Ţhé Àpp Šţöré îšñ\'ţ àvàîlàblé rîĝhţ ñöw. Ţrý àĝàîñ làţér. lörém îpšüm đölör šîţ]';

  @override
  String get proNoticeRestored =>
      '[Pürçhàšé réšţöréđ. Šhîñšökü Prö îš üñlöçkéđ. lörém îpšüm đölör]';

  @override
  String get proNoticeNothingToRestore =>
      '[Ñö éàrlîér pürçhàšé öf Šhîñšökü Prö wàš föüñđ för ţhîš Àpplé Àççöüñţ. lörém îpšüm đölör šîţ àméţ]';

  @override
  String get proLockedProfileEditor =>
      '[Éđîţîñĝ pröfîléš ñééđš Šhîñšökü Prö. Ýöü çàñ šţîll pîçk ţhîš pröfîlé öñ ţhé Réçörđ šçrééñ àñđ îñ ţhé kéýböàrđ. lörém îpšüm đölör šîţ àméţ çöñšéçţéţür àđîp]';

  @override
  String get proLockedFieldRules =>
      '[Fîélđ rüléš ñééđ Šhîñšökü Prö. Rüléš ýöü šéţ àré képţ àñđ àpplý àĝàîñ öñçé Prö îš üñlöçkéđ. lörém îpšüm đölör šîţ àméţ çöñšéçţé]';

  @override
  String get proLockedUseInApps =>
      '[Šwîţçhîñĝ pröfîléš fröm Šhörţçüţš ñééđš Šhîñšökü Prö. lörém îpšüm đölör šî]';

  @override
  String get proLockedDesktop =>
      '[Üšé ţhîš îPhöñé àš à wîréléšš mîçröphöñé för Šhîñšökü öñ ýöür Màç ör PÇ: špéàk héré, ţhé ţéxţ làñđš öñ ţhé çömpüţér. Đéškţöp îš pàrţ öf Šhîñšökü Prö. lörém îpšüm đölör šîţ àméţ çöñšéçţéţür àđîpîšçîñĝ élîţ šéđ]';

  @override
  String get proUnlockShort => '[Ĝéţ Prö lö]';

  @override
  String get recoveredTitle => '[Réçövéréđ đîçţàţîöñ lörém î]';

  @override
  String recoveredMeta(String time, String duration) {
    return '[$time ·  lö$duration]';
  }

  @override
  String recoveredMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count möré lö',
      one: '1 möré lö',
    );
    return '[$_temp0]';
  }

  @override
  String get recoveredBody =>
      '[Ţhé kéýböàrđ šţöppéđ béföré ţhîš wàš ţràñšçrîbéđ. Ţhé àüđîö šţàýš öñ ţhîš îPhöñé üñţîl ýöü îñšérţ ör đîšçàrđ îţ. lörém îpšüm đölör šîţ àméţ çöñšéçţéţür àđîpî]';

  @override
  String get recoveredInsert => '[Îñšérţ lö]';

  @override
  String get recoveredDiscard => '[Đîšçàrđ lö]';

  @override
  String get recoveredTranscribing => '[Ţràñšçrîbîñĝ… löré]';

  @override
  String get recoveredFailed => '[Çöülđñ\'ţ ţràñšçrîbé. lörém î]';

  @override
  String get recoveredTryAgain => '[Ţrý àĝàîñ lör]';

  @override
  String get recoveredInserted =>
      '[Àđđéđ ţö Đràfţš. Îñšérţ îţ fröm ţhé kéýböàrđ. lörém îpšüm đölör]';

  @override
  String get recoveredCopied => '[Çöpîéđ. lö]';

  @override
  String get recoveredPartialInserted =>
      '[Çöññéçţîöñ löšţ · pàrţ öf ţhîš wàš àlréàđý îñšérţéđ lörém îpšüm đölör š]';

  @override
  String get recoveredPartialLatest =>
      '[Çöññéçţîöñ löšţ · pàrţ öf ţhîš îš àlréàđý ýöür làţéšţ đîçţàţîöñ lörém îpšüm đölör šîţ àm]';

  @override
  String get recoveredAbout => '[Àböüţ réçövéréđ đîçţàţîöñš lörém îpš]';

  @override
  String recoveredRow(String duration) {
    return '[Réçövéréđ đîçţàţîöñ ·  lörém îp$duration]';
  }

  @override
  String get settingsOnDeviceTitle => '[Öñ ţhîš îPhöñé lörém]';

  @override
  String settingsOnDeviceReady(String language) {
    return '[Ñö kéý ñééđéđ ·  lörém$language îš öñ ţhîš îPhöñé lörém]';
  }

  @override
  String settingsOnDeviceNeedsDownload(String language) {
    return '[$language ñééđš à öñé-ţîmé đöwñlöàđ lörém îpš]';
  }

  @override
  String get settingsOnDeviceDownload => '[Đöwñlöàđ lö]';

  @override
  String settingsOnDeviceDownloading(String language, int percent) {
    return '[Đöwñlöàđîñĝ  löré$language…  lö$percent% lö]';
  }

  @override
  String get settingsOnDeviceDownloadFailed =>
      '[Đöwñlöàđ fàîléđ — çhéçk ţhé çöññéçţîöñ àñđ ţrý àĝàîñ lörém îpšüm đölör šî]';

  @override
  String get settingsOnDeviceNeedsIos26 => '[Ñééđš îÖŠ 26 löré]';

  @override
  String get settingsOnDeviceUnavailable =>
      '[Ñöţ àvàîlàblé öñ ţhîš îPhöñé lörém îpšü]';

  @override
  String settingsOnDeviceUnsupported(String language) {
    return '[$language îšñ\'ţ àvàîlàblé öñ ţhîš îPhöñé lörém îpšüm]';
  }

  @override
  String get settingsOnDeviceNoPolish =>
      '[Ñö Bàîlîàñ kéý: ţéxţ šţàýš àš špökéñ, wîţhöüţ pölîšhîñĝ lörém îpšüm đölör šîţ]';

  @override
  String get settingsOnDeviceDownloadHint =>
      '[Đöwñlöàđéđ öñçé àñđ képţ bý îÖŠ; ţhé kéýböàrđ üšéš îţ ţöö lörém îpšüm đölör šîţ]';

  @override
  String get recordOfflineOnDevice =>
      '[Öfflîñé · öñ ţhîš îPhöñé, ñö pölîšh lörém îpšüm đ]';

  @override
  String get settingsChineseOutputTitle => '[Çhîñéšé öüţpüţ lörém]';

  @override
  String get settingsChineseOutputAsRecognized => '[Àš réçöĝñîzéđ löré]';

  @override
  String get settingsChineseOutputSimplified => '[Šîmplîfîéđ Çhîñéšé lörém]';

  @override
  String get settingsChineseOutputTaiwan =>
      '[Ţràđîţîöñàl Çhîñéšé (Ţàîwàñ) lörém îpšü]';

  @override
  String get settingsChineseOutputHongKong =>
      '[Ţràđîţîöñàl Çhîñéšé (Höñĝ Köñĝ) lörém îpšüm]';

  @override
  String get settingsChineseOutputNote =>
      '[Çöñvérţš Çhîñéšé ţéxţ fröm réçöĝñîţîöñ àñđ pöšţ-pröçéššîñĝ, îñ ţhé àpp àñđ ţhé kéýböàrđ. Öţhér làñĝüàĝéš šţàý àš ţhéý àré. lörém îpšüm đölör šîţ àméţ çöñšéçţéţür àđîpîšçîñ]';

  @override
  String get providerImportTitle => '[Šéţ üp prövîđérš lörém]';

  @override
  String get providerImportIntro =>
      '[Ţhîš lîñk çhàñĝéš ţhéšé šéţţîñĝš: lörém îpšüm]';

  @override
  String providerImportIntroFrom(String label) {
    return '[$label šéţš üp ţhéšé šéţţîñĝš: lörém îpš]';
  }

  @override
  String get providerImportKeyReplaced => '[ÀPÎ kéý: réplàçéđ lörém]';

  @override
  String get providerImportFailed =>
      '[Çöülđñ\'ţ împörţ. Ýöür šéţţîñĝš àré üñçhàñĝéđ. lörém îpšüm đölör]';

  @override
  String get providerImportNotLoaded =>
      '[Çöülđñ\'ţ réàđ ýöür šéţţîñĝš ýéţ. Üñlöçk ýöür îPhöñé àñđ öpéñ ţhé lîñk àĝàîñ. lörém îpšüm đölör šîţ àméţ çö]';

  @override
  String get providerImportNewer =>
      '[Ţhîš lîñk ñééđš à ñéwér véršîöñ öf Šhîñšökü. lörém îpšüm đölör]';

  @override
  String get providerImportInsecure =>
      '[Ţhîš šéţüp lîñk îšñ\'ţ šéçüré: îţš àđđréššéš müšţ šţàrţ wîţh hţţpš:// ör wšš://. lörém îpšüm đölör šîţ àméţ çöñš]';

  @override
  String get providerImportInvalid =>
      '[Ţhîš šéţüp lîñk îš đàmàĝéđ ör îñçömpléţé. lörém îpšüm đöl]';

  @override
  String get settingsServer => '[Šérvér lö]';

  @override
  String get settingsServerReset => '[Réšéţ ţö đéfàülţ lörém]';

  @override
  String get settingsPasteSetupLink => '[Pàšţé šéţüp lîñk lörém]';

  @override
  String get settingsPasteSetupLinkSubtitle =>
      '[För à lîñk fröm à çhàţ àpp ţhàţ çàñ\'ţ öpéñ îţ lörém îpšüm đölör]';

  @override
  String get providerPasteNone =>
      '[Ñö šéţüp lîñk öñ ţhé çlîpböàrđ. lörém îpšüm]';

  @override
  String get settingsServiceConfig => '[Šérvîçé çöñfîĝüràţîöñ lörém î]';

  @override
  String get providerConfigsTitle => '[Šérvîçé çöñfîĝüràţîöñš lörém îp]';

  @override
  String get providerConfigsIntro =>
      '[Éàçh çöñfîĝüràţîöñ kéépš îţš öwñ kéýš, šérvérš àñđ möđélš för réçöĝñîţîöñ àñđ pöšţ-pröçéššîñĝ. Ţàp öñé ţö üšé îţ; ţhé kéýböàrđ üšéš îţ ţöö. lörém îpšüm đölör šîţ àméţ çöñšéçţéţür àđîpîšçîñĝ élîţ]';

  @override
  String get providerConfigDefaultName => '[Mý çöñfîĝüràţîöñ lörém]';

  @override
  String providerConfigOptions(String name) {
    return '[Öpţîöñš för  löré$name]';
  }

  @override
  String get providerConfigRename => '[Réñàmé lö]';

  @override
  String get providerConfigRenameTitle => '[Réñàmé çöñfîĝüràţîöñ lörém î]';

  @override
  String get providerConfigNameLabel => '[Ñàmé lö]';

  @override
  String get providerConfigDeleteTitle => '[Đéléţé çöñfîĝüràţîöñ? lörém î]';

  @override
  String providerConfigDeleteMessage(String name) {
    return '[“ lö$name” àñđ îţš kéýš wîll bé rémövéđ fröm ţhîš îPhöñé. lörém îpšüm đölör]';
  }

  @override
  String get providerConfigInUseNote =>
      '[Ţhé çöñfîĝüràţîöñ îñ üšé çàñ’ţ bé đéléţéđ. Šwîţçh ţö àñöţhér öñé fîršţ. lörém îpšüm đölör šîţ àméţ]';

  @override
  String providerConfigSwitched(String name) {
    return '[Ñöw üšîñĝ  lör$name. lö]';
  }

  @override
  String providerConfigSwitchFailed(String name) {
    return '[Çöülđñ’ţ šwîţçh.  lörém$name îš šţîll îñ üšé. lörém]';
  }

  @override
  String get providerConfigSaveFailed =>
      '[Çöülđñ’ţ šàvé ţhé çhàñĝé. lörém îpš]';

  @override
  String get providerImportAddAndUse => '[Àđđ àñđ üšé lör]';

  @override
  String get providerImportAddOnly => '[Àđđ öñlý lö]';

  @override
  String get providerImportUpdate => '[Üpđàţé lö]';

  @override
  String providerImportAddsConfig(String name) {
    return '[Ţhîš àđđš à ñéw çöñfîĝüràţîöñ, “ lörém îpšüm$name”. Ýöür öţhér çöñfîĝüràţîöñš kéép ţhéîr kéýš. Whàţ ţhé lîñk đöéšñ’ţ šéţ îš çöpîéđ fröm ţhé öñé îñ üšé. lörém îpšüm đölör šîţ àméţ çöñšéçţéţür à]';
  }

  @override
  String providerImportUpdatesConfig(String name) {
    return '[Ýöü àlréàđý hàvé “ lörém$name” fröm ţhîš šöürçé. Üpđàţé réplàçéš îţš šéţţîñĝš àñđ šwîţçhéš ţö îţ. Öţhér çöñfîĝüràţîöñš kéép ţhéîr kéýš. lörém îpšüm đölör šîţ àméţ çöñšéçţéţür àđ]';
  }

  @override
  String providerImportAdded(String name) {
    return '[Àđđéđ  lö$name. Šwîţçh ţö îţ îñ Šérvîçé çöñfîĝüràţîöñ. lörém îpšüm đöl]';
  }
}
