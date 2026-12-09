// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Italian (`it`).
class AppLocalizationsIt extends AppLocalizations {
  AppLocalizationsIt([String locale = 'it']) : super(locale);

  @override
  String get commonBack => 'Indietro';

  @override
  String get commonCancel => 'Annulla';

  @override
  String get commonSave => 'Salva';

  @override
  String get commonDelete => 'Elimina';

  @override
  String get commonCopy => 'Copia';

  @override
  String get commonDone => 'Fine';

  @override
  String get commonClear => 'Cancella';

  @override
  String get commonUndo => 'Annulla';

  @override
  String get commonOpenSettings => 'Apri Impostazioni';

  @override
  String get tabRecord => 'Registra';

  @override
  String get tabDrafts => 'Bozze';

  @override
  String get tabDesktop => 'Computer';

  @override
  String get tabSettings => 'Impostazioni';

  @override
  String get paneSwitcherLabel => 'Pannello';

  @override
  String get recordPlaceholder => 'Tocca il microfono e inizia a parlare.';

  @override
  String get recordListeningPlaceholder => 'In ascolto…';

  @override
  String get recordProcessing => 'Elaborazione…';

  @override
  String get recordTranscriptLabel => 'Testo';

  @override
  String get recordCopied => 'Copiato. Inseriscilo dalla tastiera o incollalo.';

  @override
  String get recordSavedInsert => 'Salvato. Inseriscilo dalla tastiera.';

  @override
  String get recordResultCopied =>
      'Copiato. Incollalo dove vuoi o inseriscilo dalla tastiera.';

  @override
  String get recordStopped => 'Registrazione interrotta';

  @override
  String get recordHeardTextKept =>
      'Quello che è stato sentito resta qui e nelle Bozze.';

  @override
  String get recordTryAgain => 'Registra di nuovo';

  @override
  String get recordStatusReady => 'Pronto a registrare';

  @override
  String get recordStatusListening => 'In ascolto';

  @override
  String get recordStatusListeningDetail =>
      'Tocca Stop quando hai finito di parlare.';

  @override
  String get recordStatusTranscribing => 'Trascrizione in corso';

  @override
  String get recordTranscribed => 'Registrazione trascritta';

  @override
  String get recordTranscribingDetail =>
      'Invio dell’audio registrato al servizio selezionato.';

  @override
  String get recordFailed => 'Registrazione non riuscita';

  @override
  String get recordMicOffLabel => 'L’accesso al microfono è disattivato';

  @override
  String get recordMicOffDetail =>
      'Consenti l’accesso al microfono nelle Impostazioni di iOS, poi registra di nuovo.';

  @override
  String get recordRecorderNotReady =>
      'L’accesso al microfono è consentito, ma il registratore non è pronto. Riprova.';

  @override
  String get recordKeyRequiredLabel => 'Configura il servizio';

  @override
  String get recordKeyRequiredDetail =>
      'Salva una chiave API di Bailian o Soniox prima di registrare.';

  @override
  String get recordProfileLabel => 'Profilo';

  @override
  String get recordButtonStart => 'Avvia registrazione';

  @override
  String get recordButtonStop => 'Interrompi registrazione';

  @override
  String get recordButtonUnavailable => 'Registrazione non disponibile';

  @override
  String profileReasonLine(String name, String why) {
    return '$name · $why';
  }

  @override
  String get profileReasonManual => 'scelto da te';

  @override
  String get profileReasonAutomation => 'impostato da un’automazione';

  @override
  String get profileReasonDefault => 'predefinito';

  @override
  String get draftsTitle => 'Bozze';

  @override
  String get draftsEmpty =>
      'I tuoi testi appariranno qui dopo una registrazione.';

  @override
  String get draftsToday => 'Oggi';

  @override
  String get draftsYesterday => 'Ieri';

  @override
  String get draftsCopyDraft => 'Copia bozza';

  @override
  String get draftsDeleted => 'Bozza eliminata';

  @override
  String get draftsCopied => 'Bozza copiata negli appunti.';

  @override
  String get draftEditorTitle => 'Bozza';

  @override
  String draftEditorCaptured(String time, String profile) {
    return '$time · $profile';
  }

  @override
  String get settingsTitle => 'Impostazioni';

  @override
  String get settingsSectionRecognition => 'Riconoscimento';

  @override
  String get settingsMicrophoneTitle => 'Accesso al microfono';

  @override
  String get settingsMicrophoneAllowed => 'Consentito per l’input vocale';

  @override
  String get settingsMicrophoneTapToAllow =>
      'Tocca per consentire l’accesso al microfono';

  @override
  String get settingsSpeechProvider => 'Servizio vocale';

  @override
  String get settingsPostProcessingTitle => 'Post-elaborazione del testo';

  @override
  String settingsPostProcessingSubtitle(String model) {
    return 'Usa $model per ripulire o tradurre';
  }

  @override
  String get settingsCloudTitle => 'Elaborazione nel cloud';

  @override
  String get settingsCloudSaved => 'Le credenziali del servizio sono salvate';

  @override
  String get settingsCloudNotSaved =>
      'Salva le credenziali prima di trascrivere davvero';

  @override
  String get settingsLoading => 'Caricamento delle impostazioni salvate';

  @override
  String get settingsRealtimeModel => 'Modello in tempo reale';

  @override
  String get settingsRecognitionMode => 'Modalità di riconoscimento';

  @override
  String get settingsModeStreaming => 'Streaming';

  @override
  String get settingsStreamingModel => 'Modello ASR in streaming';

  @override
  String get settingsBatchModel => 'Modello batch Qwen-ASR';

  @override
  String get settingsBaseUrl => 'URL di base compatibile con OpenAI';

  @override
  String get settingsSectionPostProcessing => 'Post-elaborazione';

  @override
  String get settingsPolishProvider => 'Servizio';

  @override
  String get settingsPolishProviderCustom =>
      'Personalizzato (compatibile OpenAI)';

  @override
  String get settingsPolishProviderSheetTitle =>
      'Servizio di post-elaborazione';

  @override
  String get settingsPolishSameKey => 'Stessa chiave del riconoscimento';

  @override
  String get settingsPolishSameKeySubtitle =>
      'Usa la chiave API Bailian qui sopra';

  @override
  String get settingsPolishModel => 'Modello';

  @override
  String get settingsPolishBrowse => 'Sfoglia i modelli';

  @override
  String get settingsPolishTest => 'Prova';

  @override
  String get settingsPolishTesting => 'Prova in corso…';

  @override
  String settingsPolishTestOk(String model) {
    return '«$model» ha risposto. La post-elaborazione funziona.';
  }

  @override
  String get settingsPolishTestFailed => 'Prova non riuscita';

  @override
  String get settingsPolishBaseInvalid =>
      'Inserisci un indirizzo che inizia con https://';

  @override
  String get settingsPolishBaseInsecure =>
      'L’http semplice funziona solo con un server della rete locale. Usa https.';

  @override
  String get settingsPolishBaseNoVersion =>
      'Manca la versione nell’indirizzo (come /v1). Quasi tutti i servizi la richiedono.';

  @override
  String get settingsPolishBaseLocal =>
      'Server locale: funziona nell’app. La tastiera non lo raggiunge e inserisce le parole come dette.';

  @override
  String settingsPolishCustomHost(String host) {
    return 'La chiave e il testo dettato vengono inviati a $host.';
  }

  @override
  String settingsPolishModelMissing(String model) {
    return '«$model» non è nell’elenco di questo servizio. Scegli un altro modello.';
  }

  @override
  String settingsPolishModelFlagged(String model) {
    return '«$model» non era disponibile in una dettatura recente. Scegli un altro modello.';
  }

  @override
  String get polishModelsTitle => 'Modelli';

  @override
  String get polishModelsSearch => 'Cerca o scrivi l’id di un modello';

  @override
  String polishModelsUse(String id) {
    return 'Usa «$id»';
  }

  @override
  String get polishModelsShowAll => 'Mostra tutti i modelli';

  @override
  String polishModelsShowAllSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nascosti: voce, immagini o embedding',
      one: '1 nascosto: voce, immagini o embedding',
    );
    return '$_temp0';
  }

  @override
  String get polishModelsRefresh => 'Aggiorna';

  @override
  String get polishModelsLoading => 'Caricamento dei modelli…';

  @override
  String polishModelsListFrom(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'Elenco del $dateString';
  }

  @override
  String get polishModelsEmpty =>
      'Nessun modello corrisponde. Puoi comunque usare l’id scritto.';

  @override
  String get polishModelsErrKey =>
      'Il servizio non ha accettato la chiave. Controllala, poi aggiorna.';

  @override
  String get polishModelsErrNoList =>
      'Questo servizio non ha un elenco di modelli. Scrivi l’id del modello.';

  @override
  String get polishModelsErrTimeout =>
      'L’elenco dei modelli ha impiegato troppo. Riprova.';

  @override
  String get polishModelsErrNetwork =>
      'Impossibile raggiungere il servizio. Controlla la connessione.';

  @override
  String get polishModelsErrOther =>
      'Impossibile caricare l’elenco dei modelli. Scrivi l’id o riprova.';

  @override
  String get polishModelsReasoning => 'Ragionamento';

  @override
  String polishModelsContext(int k) {
    return 'Contesto ${k}K';
  }

  @override
  String get settingsRealtimeUrl => 'URL WebSocket in tempo reale';

  @override
  String settingsSaveFailed(String reason) {
    return 'Le impostazioni non sono state salvate. $reason';
  }

  @override
  String get settingsSectionProfiles => 'Profili';

  @override
  String get settingsAddProfile => 'Aggiungi profilo';

  @override
  String get settingsUseInApps => 'Usa nelle app';

  @override
  String get settingsUseInAppsSubtitle => 'Cambia profilo quando apri un’app';

  @override
  String get settingsFieldRules => 'Regole dei campi';

  @override
  String get settingsFieldRulesSubtitle =>
      'Ricerca, indirizzo web, email, messaggio';

  @override
  String get settingsSectionKeyboard => 'Tastiera';

  @override
  String get settingsKeyboardSetup => 'Configura la tastiera';

  @override
  String get settingsKeyboardSetupSubtitle =>
      'Aggiungi Shinsoku e consenti l’accesso completo';

  @override
  String get settingsRecordInKeyboard => 'Registra nella tastiera';

  @override
  String get settingsRecordInKeyboardSubtitle =>
      'Se disattivato, la tastiera apre Shinsoku per registrare.';

  @override
  String get settingsApiKey => 'Chiave API';

  @override
  String get settingsShowKey => 'Mostra chiave';

  @override
  String get settingsHideKey => 'Nascondi chiave';

  @override
  String get keyboardSetupTitle => 'Tastiera';

  @override
  String get keyboardSetupIntro => 'Usa Shinsoku in qualsiasi campo di testo.';

  @override
  String get keyboardStep1 =>
      'Apri Impostazioni › Generali › Tastiera › Tastiere.';

  @override
  String get keyboardStep2 =>
      'Tocca “Aggiungi nuova tastiera” e scegli Shinsoku.';

  @override
  String get keyboardStep3 =>
      'Tocca Shinsoku e attiva “Consenti accesso completo”, così la tastiera può registrare e inserire il tuo testo.';

  @override
  String get keyboardFullAccessWhy =>
      'Perché l’accesso completo? Per farti dettare direttamente nella tastiera, Shinsoku registra con il permesso del microfono dato all’app. Solo mentre detti, l’audio va direttamente al fornitore di riconoscimento vocale scelto e il testo al tuo servizio IA, oppure il riconoscimento avviene su questo iPhone senza rete. Nulla va a Potafree. Una dettatura non conclusa resta su questo iPhone finché non la inserisci o la scarti. Se disattivi “Registra nella tastiera” nelle Impostazioni, la tastiera apre l’app per registrare.';

  @override
  String get useInAppsSummary =>
      'Shinsoku può cambiare profilo da solo quando apri un’app. Comandi Rapidi rileva l’app, Shinsoku imposta il profilo.';

  @override
  String get useInAppsWhenOpened => 'Quando l’app viene aperta';

  @override
  String get useInAppsWhenClosed => 'Quando l’app viene chiusa';

  @override
  String get useInAppsOpenStep1 =>
      'In Comandi Rapidi, apri Automazione e tocca “Nuova automazione”.';

  @override
  String get useInAppsOpenStep2 =>
      'Scegli “App”, seleziona l’app e poi “Viene aperta”. Attiva “Esegui immediatamente”.';

  @override
  String get useInAppsOpenStep3 =>
      'Aggiungi l’azione “Imposta profilo di Shinsoku” e scegli il profilo per quell’app.';

  @override
  String get useInAppsCloseStep1 =>
      'Aggiungi una seconda automazione per la stessa app con “Viene chiusa”. Attiva “Esegui immediatamente”.';

  @override
  String get useInAppsCloseStep2 =>
      'Aggiungi “Imposta profilo di Shinsoku” e scegli il tuo profilo predefinito, così le altre app tornano a quello.';

  @override
  String get useInAppsKeyboardNote =>
      'Puoi anche toccare il nome del profilo nella tastiera per cambiarlo. Resta attivo finché non parte di nuovo un’automazione.';

  @override
  String get useInAppsReadyMade =>
      'Ogni profilo ha anche un’azione pronta nell’app Comandi Rapidi, come “Passa Shinsoku a Chat”. Nessuna configurazione necessaria.';

  @override
  String get useInAppsIosNote =>
      'Le azioni di Comandi Rapidi richiedono iOS 16 o versioni successive.';

  @override
  String get useInAppsOpenShortcuts => 'Apri Comandi Rapidi';

  @override
  String get fieldRulesTitle => 'Regole dei campi';

  @override
  String get fieldRulesSummary =>
      'Usa un profilo automaticamente in certi tipi di campo. Vale solo se non hai scelto un profilo nella tastiera e nessuna automazione ne ha impostato uno.';

  @override
  String get fieldRulesNone => 'Nessuno';

  @override
  String get fieldKindSearch => 'Ricerca';

  @override
  String get fieldKindUrl => 'Indirizzo web';

  @override
  String get fieldKindEmail => 'Email';

  @override
  String get fieldKindMessage => 'Messaggio';

  @override
  String get profileNewTitle => 'Nuovo profilo';

  @override
  String get profileBlankTitle => 'Vuoto';

  @override
  String get profileBlankSubtitle => 'Parti dall’istruzione predefinita';

  @override
  String get profileTranslateTitle => 'Traduci in…';

  @override
  String get profileTranslateSubtitle => 'Il parlato esce nella lingua scelta';

  @override
  String profileTranslateToName(String language) {
    return 'In $language';
  }

  @override
  String profileTranslateToDescription(String language) {
    return 'Traduci la voce in $language';
  }

  @override
  String profileCopyName(String name) {
    return 'Copia di $name';
  }

  @override
  String get profileDuplicate => 'Duplica profilo';

  @override
  String get profileEditTitle => 'Modifica profilo';

  @override
  String get profileNameLabel => 'Nome';

  @override
  String get profilePromptLabel => 'Istruzione di post-elaborazione';

  @override
  String get profilePromptHelper =>
      'Esempio: Traduci l’italiano parlato in un inglese naturale.';

  @override
  String get profileAfterText => 'Dopo il testo';

  @override
  String get profileSuffixNothing => 'Niente';

  @override
  String get profileSuffixSpace => 'Spazio';

  @override
  String get profileSuffixNewLine => 'A capo';

  @override
  String get profileAutoCommit => 'Inserimento automatico';

  @override
  String get profileAutoCommitSubtitle => 'Inserisci senza revisione';

  @override
  String get profileDelete => 'Elimina profilo';

  @override
  String profileDeleteConfirm(String name) {
    return 'Eliminare “$name”?';
  }

  @override
  String get profileKeepOne => 'Deve restare almeno un profilo';

  @override
  String get profileUntitled => 'Senza titolo';

  @override
  String get profileDefaultIntent =>
      'Ripulisci la trascrizione. Restituisci solo il testo finale.';

  @override
  String get profileDictationName => 'Dettatura';

  @override
  String get profileDictationIntent =>
      'Trasformare il parlato in un testo scorrevole';

  @override
  String get profileChatName => 'Chat';

  @override
  String get profileChatIntent => 'Rendere il testo breve e colloquiale';

  @override
  String get profileReviewName => 'Revisione';

  @override
  String get profileReviewIntent => 'Tenere il testo per una revisione manuale';

  @override
  String get profileTranslationDescription => 'Tradurre il parlato in inglese';

  @override
  String get profileZhToEnName => 'ZH → EN';

  @override
  String get profileZhToEnIntent =>
      'Translate Chinese speech into natural English. Preserve the meaning, keep it concise, and return only the English text.';

  @override
  String get profileTranslateToEnName => 'Traduci → EN';

  @override
  String get profileTranslateToEnIntent =>
      'Translate the speech into natural English, whatever language it is in. Preserve the meaning, keep it concise, and return only the English text.';

  @override
  String get profileJaToEnName => 'JA → EN';

  @override
  String get profileJaToEnIntent =>
      'Translate Japanese speech into natural English. Preserve the meaning, keep it concise, and return only the English text.';

  @override
  String get profileKoToEnName => 'KO → EN';

  @override
  String get profileKoToEnIntent =>
      'Translate Korean speech into natural English. Preserve the meaning, keep it concise, and return only the English text.';

  @override
  String get profileDeToEnName => 'DE → EN';

  @override
  String get profileDeToEnIntent =>
      'Translate German speech into natural English. Preserve the meaning, keep it concise, and return only the English text.';

  @override
  String get profileEsToEnName => 'ES → EN';

  @override
  String get profileEsToEnIntent =>
      'Translate Spanish speech into natural English. Preserve the meaning, keep it concise, and return only the English text.';

  @override
  String get profileFrToEnName => 'FR → EN';

  @override
  String get profileFrToEnIntent =>
      'Translate French speech into natural English. Preserve the meaning, keep it concise, and return only the English text.';

  @override
  String get profilePtToEnName => 'PT → EN';

  @override
  String get profilePtToEnIntent =>
      'Translate Portuguese speech into natural English. Preserve the meaning, keep it concise, and return only the English text.';

  @override
  String get profileItToEnName => 'IT → EN';

  @override
  String get profileItToEnIntent =>
      'Translate Italian speech into natural English. Preserve the meaning, keep it concise, and return only the English text.';

  @override
  String get shellAlreadyRecording => 'Shinsoku sta già registrando.';

  @override
  String shellPostProcessingEnabled(String profile) {
    return 'Post-elaborazione del testo attivata per $profile.';
  }

  @override
  String shellPostProcessingNotSaved(String reason) {
    return 'L’impostazione di post-elaborazione non è stata salvata. $reason';
  }

  @override
  String shellClipboardFailed(String reason) {
    return 'Impossibile copiare il testo. $reason';
  }

  @override
  String get failureTimeout =>
      'Il servizio ha impiegato troppo a rispondere. Controlla la connessione e riprova.';

  @override
  String get failureNetwork =>
      'Nessuna connessione al servizio. Controlla la rete e riprova.';

  @override
  String get failureConnectionLost =>
      'La connessione si è interrotta. Riprova.';

  @override
  String get failureKeyMissing =>
      'Nessuna chiave API salvata. Aggiungine una in Impostazioni.';

  @override
  String get failureKeyInvalid =>
      'Il servizio non ha accettato la tua chiave API. Controllala in Impostazioni.';

  @override
  String failureModelUnavailable(String model) {
    return 'Il modello «$model» non è più disponibile. Scegline un altro in Impostazioni.';
  }

  @override
  String get failurePolishEndpointNotFound =>
      'Il server di post-elaborazione non ha trovato questo indirizzo. Controlla l’URL di base in Impostazioni.';

  @override
  String get failureQuota =>
      'Il servizio segnala quota esaurita o troppe richieste. Controlla il tuo account.';

  @override
  String failureProviderMessage(String message) {
    return 'Servizio: $message';
  }

  @override
  String get failureNothingHeard => 'Nessun parlato riconosciuto. Riprova.';

  @override
  String get failureRecording =>
      'Impossibile completare la registrazione. Riprova.';

  @override
  String get failureMicrophone =>
      'Il microfono non è disponibile. Controlla l’accesso al microfono in Impostazioni.';

  @override
  String get failureGeneric => 'Si è verificato un problema. Riprova.';

  @override
  String get nearbyTitle => 'Microfono per computer';

  @override
  String get nearbySubtitle => 'Connessione locale privata';

  @override
  String get nearbySectionDesktop => 'Computer';

  @override
  String get nearbyFindDesktops => 'Cerca computer';

  @override
  String get nearbyAddManually => 'Aggiungi computer manualmente';

  @override
  String get nearbyEndpointLabel => 'Indirizzo WSS';

  @override
  String get nearbyCertificateLabel => 'SHA-256 del certificato';

  @override
  String get nearbyAdd => 'Aggiungi';

  @override
  String get nearbySectionTrust => 'Attendibilità';

  @override
  String get nearbyTrustedDesktop => 'Computer attendibile';

  @override
  String get nearbyCertificateFingerprint => 'Impronta del certificato';

  @override
  String get nearbyMatchesTitle => 'Uguale a quella del computer';

  @override
  String get nearbyMatchesSubtitle =>
      'Confrontala con le impostazioni del computer';

  @override
  String get nearbyPairingCodeLabel =>
      'Codice di abbinamento mostrato sul computer';

  @override
  String get nearbyDisconnect => 'Disconnetti';

  @override
  String get nearbyConnect => 'Connetti';

  @override
  String get nearbyPairAndConnect => 'Abbina e connetti';

  @override
  String get nearbyForget => 'Dimentica computer';

  @override
  String get nearbySectionRemoteInput => 'Input remoto';

  @override
  String get nearbyProfileRow => 'Profilo';

  @override
  String get nearbyProfileAutomatic => 'Automatico (computer)';

  @override
  String get nearbyProfileSheetTitle => 'Profilo del computer';

  @override
  String get nearbyStopAndTranscribe => 'Interrompi e trascrivi';

  @override
  String get nearbyStartRemote => 'Avvia dettatura remota';

  @override
  String get nearbyConnectToDictate =>
      'Connettiti a un computer per dettare su di esso';

  @override
  String nearbyConnectingTo(String name) {
    return 'Connessione a $name';
  }

  @override
  String nearbyConnectedTo(String name) {
    return 'Connesso a $name';
  }

  @override
  String get nearbyStreaming => 'Invio dell’audio del microfono';

  @override
  String nearbyStreamingGaps(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Invio con $countString frame mancanti',
      one: 'Invio con 1 frame mancante',
    );
    return '$_temp0';
  }

  @override
  String get nearbyRecordingSent => 'Registrazione inviata al computer';

  @override
  String get nearbyNotConnected => 'Non connesso';

  @override
  String get nearbyDisconnected => 'Computer disconnesso';

  @override
  String get nearbySearching => 'Ricerca nella rete locale';

  @override
  String get nearbyNoneFound => 'Nessun computer Shinsoku trovato';

  @override
  String nearbyDesktopsFound(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString computer trovati',
      one: '1 computer trovato',
    );
    return '$_temp0';
  }

  @override
  String get nearbyTrustedSelected => 'Computer attendibile selezionato';

  @override
  String get nearbyVerifyFingerprint => 'Verifica l’impronta del computer';

  @override
  String get nearbyTrustRemoved => 'Attendibilità locale rimossa';

  @override
  String get nearbyErrorPairingCodeRequired =>
      'Inserisci il codice a due cifre mostrato sul computer.';

  @override
  String get nearbyErrorFingerprintInvalid =>
      'L’impronta del certificato non è valida. Inserisci tutti i 64 caratteri esadecimali.';

  @override
  String get nearbyErrorEndpointInvalid =>
      'Inserisci un host e una porta wss:// validi.';

  @override
  String get nearbyErrorCertificateChanged =>
      'Il certificato del computer è cambiato. Dimenticalo e abbinalo di nuovo.';

  @override
  String get nearbyErrorCredentialMissing =>
      'Il computer ricorda questo dispositivo, ma manca la credenziale locale. Revocala sul computer e abbina di nuovo.';

  @override
  String get nearbyErrorPairingUnavailable =>
      'Crea un codice di abbinamento nelle impostazioni del computer, poi connettiti di nuovo.';

  @override
  String get nearbyErrorPairingExpired =>
      'Il codice di abbinamento è scaduto. Creane uno nuovo.';

  @override
  String get nearbyErrorWrongCode => 'Il codice di abbinamento non è corretto.';

  @override
  String get nearbyErrorAttemptsExhausted =>
      'Tentativi di abbinamento esauriti. Crea un nuovo codice sul computer.';

  @override
  String get nearbyErrorDesktopBusy =>
      'Il computer sta già registrando o elaborando audio.';

  @override
  String get nearbyErrorConnectFirst =>
      'Connettiti a un computer prima di registrare.';

  @override
  String get nearbyErrorTimeout => 'Il computer non ha risposto in tempo.';

  @override
  String get nearbyErrorConnectionLost =>
      'La connessione al computer si è interrotta.';

  @override
  String get nearbyErrorMicDenied =>
      'Serve l’accesso al microfono. Consentilo in Impostazioni.';

  @override
  String get nearbyErrorRecorderNotReady =>
      'Il microfono non è pronto. Riprova.';

  @override
  String get nearbyErrorMicStream =>
      'Il microfono si è fermato inaspettatamente.';

  @override
  String get nearbyErrorDiscovery =>
      'Impossibile cercare nella rete locale. Controlla il Wi-Fi e riprova.';

  @override
  String get nearbyErrorUnexpectedResponse =>
      'Il computer ha inviato una risposta inattesa. Aggiorna Shinsoku su entrambi i dispositivi e riprova.';

  @override
  String get nearbyErrorGeneric =>
      'Si è verificato un problema con la connessione al computer.';

  @override
  String get proName => 'Shinsoku Pro';

  @override
  String get proBadge => 'Pro';

  @override
  String get proFeatureProfilesTitle => 'Profili personalizzati';

  @override
  String get proFeatureProfilesBody =>
      'Crea i tuoi profili e modifica istruzione e impostazioni di qualsiasi profilo.';

  @override
  String get proFeatureAutoTitle => 'Cambio automatico per app';

  @override
  String get proFeatureAutoBody =>
      'Le regole dei campi e Comandi Rapidi scelgono il profilo per l’app in cui stai scrivendo.';

  @override
  String get proFeatureDesktopTitle => 'Computer';

  @override
  String get proFeatureDesktopBody =>
      'Usa questo iPhone come microfono per Shinsoku sul tuo computer.';

  @override
  String get proNote => 'Acquisto una tantum. In famiglia incluso.';

  @override
  String proBuyWithPrice(String price) {
    return 'Sblocca a $price';
  }

  @override
  String get proBuy => 'Sblocca Shinsoku Pro';

  @override
  String get proPriceLoading => 'Caricamento del prezzo…';

  @override
  String get proRestore => 'Ripristina acquisti';

  @override
  String get proOwned => 'Shinsoku Pro è sbloccato. Grazie!';

  @override
  String get proStatusUnlocked => 'Sbloccato';

  @override
  String get proSettingsSubtitle =>
      'Profili personalizzati, cambio per app, Computer';

  @override
  String get proNoticePending =>
      'In attesa di approvazione. Pro si sblocca appena l’acquisto viene approvato.';

  @override
  String get proNoticeCancelled =>
      'Acquisto annullato. Non è stato addebitato nulla.';

  @override
  String get proNoticeFailed => 'L’acquisto non è andato a buon fine. Riprova.';

  @override
  String get proNoticeUnavailable =>
      'L’App Store non è disponibile al momento. Riprova più tardi.';

  @override
  String get proNoticeRestored =>
      'Acquisto ripristinato. Shinsoku Pro è sbloccato.';

  @override
  String get proNoticeNothingToRestore =>
      'Nessun acquisto precedente di Shinsoku Pro trovato per questo Account Apple.';

  @override
  String get proLockedProfileEditor =>
      'Per modificare i profili serve Shinsoku Pro. Puoi comunque scegliere questo profilo nella schermata Registra e nella tastiera.';

  @override
  String get proLockedFieldRules =>
      'Le regole dei campi richiedono Shinsoku Pro. Le regole impostate restano salvate e tornano attive quando sblocchi Pro.';

  @override
  String get proLockedUseInApps =>
      'Per cambiare profilo da Comandi Rapidi serve Shinsoku Pro.';

  @override
  String get proLockedDesktop =>
      'Usa questo iPhone come microfono wireless per Shinsoku sul tuo Mac o PC: parli qui e il testo arriva sul computer. Computer fa parte di Shinsoku Pro.';

  @override
  String get proUnlockShort => 'Ottieni Pro';

  @override
  String get recoveredTitle => 'Dettatura recuperata';

  @override
  String recoveredMeta(String time, String duration) {
    return '$time · $duration';
  }

  @override
  String recoveredMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'altre $count',
      one: '1 altra',
    );
    return '$_temp0';
  }

  @override
  String get recoveredBody =>
      'La tastiera si è fermata prima della trascrizione. L’audio resta su questo iPhone finché non lo inserisci o lo elimini.';

  @override
  String get recoveredInsert => 'Inserisci';

  @override
  String get recoveredDiscard => 'Elimina';

  @override
  String get recoveredTranscribing => 'Trascrizione…';

  @override
  String get recoveredFailed => 'Trascrizione non riuscita.';

  @override
  String get recoveredTryAgain => 'Riprova';

  @override
  String get recoveredInserted =>
      'Aggiunto alle bozze. Inseriscilo dalla tastiera.';

  @override
  String get recoveredCopied => 'Copiato.';

  @override
  String get recoveredPartialInserted =>
      'Connessione persa · una parte è già stata inserita';

  @override
  String get recoveredPartialLatest =>
      'Connessione persa · una parte è già la tua ultima dettatura';

  @override
  String get recoveredAbout => 'Informazioni sulle dettature recuperate';

  @override
  String recoveredRow(String duration) {
    return 'Dettatura recuperata · $duration';
  }

  @override
  String get settingsOnDeviceTitle => 'Su questo iPhone';

  @override
  String settingsOnDeviceReady(String language) {
    return 'Nessuna chiave · $language è su questo iPhone';
  }

  @override
  String settingsOnDeviceNeedsDownload(String language) {
    return '$language richiede un download una tantum';
  }

  @override
  String get settingsOnDeviceDownload => 'Scarica';

  @override
  String settingsOnDeviceDownloading(String language, int percent) {
    return 'Download di $language… $percent%';
  }

  @override
  String get settingsOnDeviceDownloadFailed =>
      'Download non riuscito: controlla la connessione e riprova';

  @override
  String get settingsOnDeviceNeedsIos26 => 'Richiede iOS 26';

  @override
  String get settingsOnDeviceUnavailable => 'Non disponibile su questo iPhone';

  @override
  String settingsOnDeviceUnsupported(String language) {
    return '$language non è disponibile su questo iPhone';
  }

  @override
  String get settingsOnDeviceNoPolish =>
      'Nessuna chiave Bailian: il testo resta com’è stato detto, senza rifinitura';

  @override
  String get settingsOnDeviceDownloadHint =>
      'Si scarica una volta e iOS lo conserva; anche la tastiera lo usa';

  @override
  String get recordOfflineOnDevice =>
      'Offline · su questo iPhone, senza rifinitura';

  @override
  String get settingsChineseOutputTitle => 'Output in cinese';

  @override
  String get settingsChineseOutputAsRecognized => 'Come riconosciuto';

  @override
  String get settingsChineseOutputSimplified => 'Cinese semplificato';

  @override
  String get settingsChineseOutputTaiwan => 'Cinese tradizionale (Taiwan)';

  @override
  String get settingsChineseOutputHongKong => 'Cinese tradizionale (Hong Kong)';

  @override
  String get settingsChineseOutputNote =>
      'Converte il testo cinese del riconoscimento e della post-elaborazione, nell’app e nella tastiera. Le altre lingue restano invariate.';

  @override
  String get providerImportTitle => 'Configura i servizi';

  @override
  String get providerImportIntro => 'Questo link modifica queste impostazioni:';

  @override
  String providerImportIntroFrom(String label) {
    return '$label configura queste impostazioni:';
  }

  @override
  String get providerImportKeyReplaced => 'Chiave API: sostituita';

  @override
  String get providerImportFailed =>
      'Importazione non riuscita. Le tue impostazioni non sono cambiate.';

  @override
  String get providerImportNotLoaded =>
      'Non è ancora possibile leggere le impostazioni. Sblocca l’iPhone e riapri il link.';

  @override
  String get providerImportNewer =>
      'Questo link richiede una versione più recente di Shinsoku.';

  @override
  String get providerImportInsecure =>
      'Questo link non è sicuro: gli indirizzi devono iniziare con https:// o wss://.';

  @override
  String get providerImportInvalid =>
      'Questo link di configurazione è danneggiato o incompleto.';

  @override
  String get settingsServer => 'Server';

  @override
  String get settingsServerReset => 'Ripristina predefinito';

  @override
  String get settingsPasteSetupLink => 'Incolla link di configurazione';

  @override
  String get settingsPasteSetupLinkSubtitle =>
      'Per un link da un’app di chat che non lo apre';

  @override
  String get providerPasteNone =>
      'Nessun link di configurazione negli appunti.';

  @override
  String get settingsServiceConfig => 'Configurazione del servizio';

  @override
  String get providerConfigsTitle => 'Configurazioni del servizio';

  @override
  String get providerConfigsIntro =>
      'Ogni configurazione conserva chiavi, server e modelli propri per il riconoscimento e la post-elaborazione. Toccane una per usarla; la usa anche la tastiera.';

  @override
  String get providerConfigDefaultName => 'La mia configurazione';

  @override
  String providerConfigOptions(String name) {
    return 'Opzioni di $name';
  }

  @override
  String get providerConfigRename => 'Rinomina';

  @override
  String get providerConfigRenameTitle => 'Rinomina configurazione';

  @override
  String get providerConfigNameLabel => 'Nome';

  @override
  String get providerConfigDeleteTitle => 'Eliminare la configurazione?';

  @override
  String providerConfigDeleteMessage(String name) {
    return '“$name” e le sue chiavi verranno rimosse da questo iPhone.';
  }

  @override
  String get providerConfigInUseNote =>
      'La configurazione in uso non può essere eliminata. Passa prima a un’altra.';

  @override
  String providerConfigSwitched(String name) {
    return 'Ora in uso: $name.';
  }

  @override
  String providerConfigSwitchFailed(String name) {
    return 'Impossibile cambiare. $name resta in uso.';
  }

  @override
  String get providerConfigSaveFailed => 'Impossibile salvare la modifica.';

  @override
  String get providerImportAddAndUse => 'Aggiungi e usa';

  @override
  String get providerImportAddOnly => 'Aggiungi soltanto';

  @override
  String get providerImportUpdate => 'Aggiorna';

  @override
  String providerImportAddsConfig(String name) {
    return 'Verrà aggiunta come nuova configurazione, “$name”. Le altre configurazioni mantengono le loro chiavi. Ciò che il link non imposta viene copiato da quella in uso.';
  }

  @override
  String providerImportUpdatesConfig(String name) {
    return 'Hai già “$name” da questa fonte. Aggiorna ne sostituisce le impostazioni e la attiva. Le altre configurazioni mantengono le loro chiavi.';
  }

  @override
  String providerImportAdded(String name) {
    return '$name aggiunta. Puoi attivarla in Configurazione del servizio.';
  }
}
