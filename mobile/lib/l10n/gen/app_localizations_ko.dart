// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Korean (`ko`).
class AppLocalizationsKo extends AppLocalizations {
  AppLocalizationsKo([String locale = 'ko']) : super(locale);

  @override
  String get commonBack => '뒤로';

  @override
  String get commonCancel => '취소';

  @override
  String get commonSave => '저장';

  @override
  String get commonDelete => '삭제';

  @override
  String get commonCopy => '복사';

  @override
  String get commonDone => '완료';

  @override
  String get commonClear => '지우기';

  @override
  String get commonUndo => '실행 취소';

  @override
  String get commonOpenSettings => '설정 열기';

  @override
  String get tabRecord => '녹음';

  @override
  String get tabDrafts => '초안';

  @override
  String get tabDesktop => '데스크톱';

  @override
  String get tabSettings => '설정';

  @override
  String get paneSwitcherLabel => '패널';

  @override
  String get recordPlaceholder => '마이크를 탭하고 말해 보세요.';

  @override
  String get recordListeningPlaceholder => '듣는 중…';

  @override
  String get recordProcessing => '처리 중…';

  @override
  String get recordTranscriptLabel => '텍스트';

  @override
  String get recordCopied => '복사했어요. 키보드에서 삽입하거나 붙여넣으세요.';

  @override
  String get recordSavedInsert => '저장했어요. 키보드에서 삽입하세요.';

  @override
  String get recordResultCopied => '복사했어요. 어디에나 붙여넣거나 키보드에서 삽입하세요.';

  @override
  String get recordStopped => '녹음이 중지됨';

  @override
  String get recordHeardTextKept => '인식된 내용은 여기와 초안에 남아 있어요.';

  @override
  String get recordTryAgain => '다시 녹음';

  @override
  String get recordStatusReady => '녹음 준비됨';

  @override
  String get recordStatusListening => '듣는 중';

  @override
  String get recordStatusListeningDetail => '다 말했으면 중지를 탭하세요.';

  @override
  String get recordStatusTranscribing => '텍스트로 변환 중';

  @override
  String get recordTranscribed => '녹음을 텍스트로 변환함';

  @override
  String get recordTranscribingDetail => '녹음한 오디오를 선택한 서비스로 업로드하는 중이에요.';

  @override
  String get recordFailed => '녹음 실패';

  @override
  String get recordMicOffLabel => '마이크 접근이 꺼져 있음';

  @override
  String get recordMicOffDetail => 'iOS 설정에서 마이크 접근을 허용한 다음 다시 녹음해 보세요.';

  @override
  String get recordRecorderNotReady =>
      '마이크 권한은 허용되었지만 녹음기가 준비되지 않았어요. 다시 시도하세요.';

  @override
  String get recordKeyRequiredLabel => '서비스 설정 필요';

  @override
  String get recordKeyRequiredDetail =>
      '녹음하기 전에 Bailian 또는 Soniox API 키를 저장하세요.';

  @override
  String get recordProfileLabel => '프로필';

  @override
  String get recordButtonStart => '녹음 시작';

  @override
  String get recordButtonStop => '녹음 중지';

  @override
  String get recordButtonUnavailable => '녹음할 수 없음';

  @override
  String profileReasonLine(String name, String why) {
    return '$name · $why';
  }

  @override
  String get profileReasonManual => '직접 선택함';

  @override
  String get profileReasonAutomation => '자동화로 설정됨';

  @override
  String get profileReasonDefault => '기본값';

  @override
  String get draftsTitle => '초안';

  @override
  String get draftsEmpty => '녹음하면 텍스트가 여기에 표시돼요.';

  @override
  String get draftsToday => '오늘';

  @override
  String get draftsYesterday => '어제';

  @override
  String get draftsCopyDraft => '초안 복사';

  @override
  String get draftsDeleted => '초안을 삭제함';

  @override
  String get draftsCopied => '초안을 클립보드에 복사했어요.';

  @override
  String get draftEditorTitle => '초안';

  @override
  String draftEditorCaptured(String time, String profile) {
    return '$time · $profile';
  }

  @override
  String get settingsTitle => '설정';

  @override
  String get settingsSectionRecognition => '음성 인식';

  @override
  String get settingsMicrophoneTitle => '마이크 접근';

  @override
  String get settingsMicrophoneAllowed => '음성 입력에 허용됨';

  @override
  String get settingsMicrophoneTapToAllow => '탭하여 마이크 접근 허용';

  @override
  String get settingsSpeechProvider => '음성 인식 서비스';

  @override
  String get settingsPostProcessingTitle => '텍스트 후처리';

  @override
  String settingsPostProcessingSubtitle(String model) {
    return '$model(으)로 다듬거나 번역';
  }

  @override
  String get settingsCloudTitle => '클라우드 처리';

  @override
  String get settingsCloudSaved => '서비스 인증 정보가 저장됨';

  @override
  String get settingsCloudNotSaved => '실제로 변환하기 전에 인증 정보를 저장하세요';

  @override
  String get settingsLoading => '저장된 설정을 불러오는 중';

  @override
  String get settingsRealtimeModel => '실시간 모델';

  @override
  String get settingsRecognitionMode => '인식 방식';

  @override
  String get settingsModeStreaming => '스트리밍';

  @override
  String get settingsStreamingModel => '스트리밍 ASR 모델';

  @override
  String get settingsBatchModel => 'Qwen-ASR 일괄 모델';

  @override
  String get settingsBaseUrl => 'OpenAI 호환 기본 URL';

  @override
  String get settingsSectionPostProcessing => '후처리';

  @override
  String get settingsPolishProvider => '서비스';

  @override
  String get settingsPolishProviderCustom => '사용자 지정(OpenAI 호환)';

  @override
  String get settingsPolishProviderSheetTitle => '후처리 서비스';

  @override
  String get settingsPolishSameKey => '음성 인식과 같은 키';

  @override
  String get settingsPolishSameKeySubtitle => '위의 Bailian API 키를 사용해요';

  @override
  String get settingsPolishModel => '모델';

  @override
  String get settingsPolishBrowse => '모델 둘러보기';

  @override
  String get settingsPolishTest => '테스트';

  @override
  String get settingsPolishTesting => '테스트하는 중…';

  @override
  String settingsPolishTestOk(String model) {
    return '\'$model\'이(가) 응답했어요. 후처리가 작동해요.';
  }

  @override
  String get settingsPolishTestFailed => '테스트 실패';

  @override
  String get settingsPolishBaseInvalid => 'https://로 시작하는 주소를 입력하세요';

  @override
  String get settingsPolishBaseInsecure =>
      '암호화되지 않은 http는 로컬 네트워크의 서버에서만 작동해요. https를 사용하세요.';

  @override
  String get settingsPolishBaseNoVersion =>
      '주소에 버전(/v1 등)이 없어요. 대부분의 서비스에 필요해요.';

  @override
  String get settingsPolishBaseLocal =>
      '로컬 서버: 앱에서는 작동해요. 키보드에서는 연결할 수 없어 말한 그대로 삽입해요.';

  @override
  String settingsPolishCustomHost(String host) {
    return '키와 받아쓴 텍스트는 $host(으)로 전송돼요.';
  }

  @override
  String settingsPolishModelMissing(String model) {
    return '\'$model\'이(가) 이 서비스의 목록에 없어요. 다른 모델을 선택하세요.';
  }

  @override
  String settingsPolishModelFlagged(String model) {
    return '최근 받아쓰기에서 \'$model\'을(를) 사용할 수 없었어요. 다른 모델을 선택하세요.';
  }

  @override
  String get polishModelsTitle => '모델';

  @override
  String get polishModelsSearch => '검색하거나 모델 ID 입력';

  @override
  String polishModelsUse(String id) {
    return '\'$id\' 사용';
  }

  @override
  String get polishModelsShowAll => '모든 모델 보기';

  @override
  String polishModelsShowAllSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count개 숨김: 음성, 이미지, 임베딩',
    );
    return '$_temp0';
  }

  @override
  String get polishModelsRefresh => '새로 고침';

  @override
  String get polishModelsLoading => '모델을 불러오는 중…';

  @override
  String polishModelsListFrom(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString 기준 목록';
  }

  @override
  String get polishModelsEmpty => '일치하는 모델이 없어요. 입력한 ID는 그대로 사용할 수 있어요.';

  @override
  String get polishModelsErrKey => '서비스가 키를 받아들이지 않았어요. 확인한 뒤 새로 고침하세요.';

  @override
  String get polishModelsErrNoList => '이 서비스에는 모델 목록이 없어요. 모델 ID를 입력하세요.';

  @override
  String get polishModelsErrTimeout => '모델 목록을 불러오는 데 너무 오래 걸렸어요. 다시 시도하세요.';

  @override
  String get polishModelsErrNetwork => '서비스에 연결할 수 없어요. 연결을 확인하세요.';

  @override
  String get polishModelsErrOther => '모델 목록을 불러오지 못했어요. 모델 ID를 입력하거나 다시 시도하세요.';

  @override
  String get polishModelsReasoning => '추론';

  @override
  String polishModelsContext(int k) {
    return '컨텍스트 ${k}K';
  }

  @override
  String get settingsRealtimeUrl => '실시간 WebSocket URL';

  @override
  String settingsSaveFailed(String reason) {
    return '설정을 저장하지 못했어요. $reason';
  }

  @override
  String get settingsSectionProfiles => '프로필';

  @override
  String get settingsAddProfile => '프로필 추가';

  @override
  String get settingsUseInApps => '앱에서 사용';

  @override
  String get settingsUseInAppsSubtitle => '앱을 열면 프로필 전환';

  @override
  String get settingsFieldRules => '입력란 규칙';

  @override
  String get settingsFieldRulesSubtitle => '검색, 웹 주소, 이메일, 메시지';

  @override
  String get settingsSectionKeyboard => '키보드';

  @override
  String get settingsKeyboardSetup => '키보드 설정';

  @override
  String get settingsKeyboardSetupSubtitle => 'Shinsoku 추가 및 전체 접근 허용';

  @override
  String get settingsRecordInKeyboard => '키보드에서 녹음';

  @override
  String get settingsRecordInKeyboardSubtitle => '끄면 키보드가 Shinsoku를 열어 녹음합니다.';

  @override
  String get settingsApiKey => 'API 키';

  @override
  String get settingsShowKey => '키 보기';

  @override
  String get settingsHideKey => '키 숨기기';

  @override
  String get keyboardSetupTitle => '키보드';

  @override
  String get keyboardSetupIntro => '모든 입력란에서 Shinsoku를 사용하세요.';

  @override
  String get keyboardStep1 => '설정 › 일반 › 키보드 › 키보드를 여세요.';

  @override
  String get keyboardStep2 => '\'새로운 키보드 추가\'를 탭하고 Shinsoku를 선택하세요.';

  @override
  String get keyboardStep3 =>
      'Shinsoku를 탭하고 \'전체 접근 허용\'을 켜세요. 그래야 키보드가 녹음하고 텍스트를 삽입할 수 있어요.';

  @override
  String get keyboardFullAccessWhy =>
      '왜 전체 접근이 필요한가요? 키보드에서 바로 음성 입력할 수 있도록, Shinsoku는 앱에 허용한 마이크 권한으로 녹음해요. 말하는 동안에만 오디오는 선택한 음성 인식 서비스로, 텍스트는 AI 서비스로 바로 전송돼요(이 iPhone에서 인식하면 네트워크를 쓰지 않아요). Potafree로는 아무것도 가지 않아요. 끝내지 못한 음성 입력은 삽입하거나 버릴 때까지 이 iPhone에 남아요. 설정에서 \'키보드에서 녹음\'을 끄면 키보드가 앱을 열어 녹음해요.';

  @override
  String get useInAppsSummary =>
      '앱을 열 때 Shinsoku가 알아서 프로필을 전환할 수 있어요. 단축어가 앱을 감지하고, Shinsoku가 프로필을 설정해요.';

  @override
  String get useInAppsWhenOpened => '앱을 열 때';

  @override
  String get useInAppsWhenClosed => '앱을 닫을 때';

  @override
  String get useInAppsOpenStep1 => '단축어에서 \'자동화\'를 열고 \'새로운 자동화\'를 탭하세요.';

  @override
  String get useInAppsOpenStep2 =>
      '\'앱\'을 선택하고 앱을 고른 다음 \'열림\'을 선택하세요. \'즉시 실행\'을 켜세요.';

  @override
  String get useInAppsOpenStep3 =>
      '\'Shinsoku 프로필 설정\' 동작을 추가하고 그 앱에서 쓸 프로필을 선택하세요.';

  @override
  String get useInAppsCloseStep1 =>
      '같은 앱에 두 번째 자동화를 추가하고 \'닫힘\'을 선택하세요. \'즉시 실행\'을 켜세요.';

  @override
  String get useInAppsCloseStep2 =>
      '\'Shinsoku 프로필 설정\'을 추가하고 기본 프로필을 선택하면 다른 앱에서는 기본 프로필로 돌아가요.';

  @override
  String get useInAppsKeyboardNote =>
      '키보드에서 프로필 이름을 탭해 전환할 수도 있어요. 자동화가 다시 실행될 때까지 유지돼요.';

  @override
  String get useInAppsReadyMade =>
      '각 프로필에는 단축어 앱에서 바로 쓸 수 있는 동작도 있어요(예: \'Shinsoku에서 채팅 프로필로 전환\'). 따로 설정할 필요가 없어요.';

  @override
  String get useInAppsIosNote => '단축어 동작을 사용하려면 iOS 16 이상이 필요해요.';

  @override
  String get useInAppsOpenShortcuts => '단축어 열기';

  @override
  String get fieldRulesTitle => '입력란 규칙';

  @override
  String get fieldRulesSummary =>
      '특정 종류의 입력란에서 자동으로 프로필을 사용해요. 키보드에서 프로필을 고르지 않았고 자동화로 설정된 프로필도 없을 때만 적용돼요.';

  @override
  String get fieldRulesNone => '없음';

  @override
  String get fieldKindSearch => '검색';

  @override
  String get fieldKindUrl => '웹 주소';

  @override
  String get fieldKindEmail => '이메일';

  @override
  String get fieldKindMessage => '메시지';

  @override
  String get profileNewTitle => '새로운 프로필';

  @override
  String get profileBlankTitle => '빈 프로필';

  @override
  String get profileBlankSubtitle => '기본 지시문으로 시작';

  @override
  String get profileTranslateTitle => '번역할 언어…';

  @override
  String get profileTranslateSubtitle => '고른 언어로 텍스트가 나옵니다';

  @override
  String profileTranslateToName(String language) {
    return '$language로 번역';
  }

  @override
  String profileTranslateToDescription(String language) {
    return '음성을 $language로 번역';
  }

  @override
  String profileCopyName(String name) {
    return '$name 복사본';
  }

  @override
  String get profileDuplicate => '프로필 복제';

  @override
  String get profileEditTitle => '프로필 편집';

  @override
  String get profileNameLabel => '이름';

  @override
  String get profilePromptLabel => '후처리 프롬프트';

  @override
  String get profilePromptHelper => '예: 한국어 음성을 자연스러운 영어로 번역해 줘.';

  @override
  String get profileAfterText => '텍스트 뒤에';

  @override
  String get profileSuffixNothing => '없음';

  @override
  String get profileSuffixSpace => '공백';

  @override
  String get profileSuffixNewLine => '줄바꿈';

  @override
  String get profileAutoCommit => '자동 입력';

  @override
  String get profileAutoCommitSubtitle => '확인 없이 바로 삽입';

  @override
  String get profileDelete => '프로필 삭제';

  @override
  String profileDeleteConfirm(String name) {
    return '\'$name\' 프로필을 삭제할까요?';
  }

  @override
  String get profileKeepOne => '프로필이 하나 이상 있어야 해요';

  @override
  String get profileUntitled => '제목 없음';

  @override
  String get profileDefaultIntent => '받아쓴 텍스트를 다듬어 줘. 최종 텍스트만 돌려줘.';

  @override
  String get profileDictationName => '받아쓰기';

  @override
  String get profileDictationIntent => '말한 내용을 자연스러운 글로 다듬기';

  @override
  String get profileChatName => '채팅';

  @override
  String get profileChatIntent => '간결하고 대화체로 만들기';

  @override
  String get profileReviewName => '검토';

  @override
  String get profileReviewIntent => '직접 검토하도록 텍스트를 보류';

  @override
  String get profileTranslationDescription => '말한 내용을 영어로 번역';

  @override
  String get profileZhToEnName => '중→영';

  @override
  String get profileZhToEnIntent =>
      'Translate Chinese speech into natural English. Preserve the meaning, keep it concise, and return only the English text.';

  @override
  String get profileTranslateToEnName => '번역→영';

  @override
  String get profileTranslateToEnIntent =>
      'Translate the speech into natural English, whatever language it is in. Preserve the meaning, keep it concise, and return only the English text.';

  @override
  String get profileJaToEnName => '일→영';

  @override
  String get profileJaToEnIntent =>
      'Translate Japanese speech into natural English. Preserve the meaning, keep it concise, and return only the English text.';

  @override
  String get profileKoToEnName => '한→영';

  @override
  String get profileKoToEnIntent =>
      'Translate Korean speech into natural English. Preserve the meaning, keep it concise, and return only the English text.';

  @override
  String get profileDeToEnName => '독→영';

  @override
  String get profileDeToEnIntent =>
      'Translate German speech into natural English. Preserve the meaning, keep it concise, and return only the English text.';

  @override
  String get profileEsToEnName => '스→영';

  @override
  String get profileEsToEnIntent =>
      'Translate Spanish speech into natural English. Preserve the meaning, keep it concise, and return only the English text.';

  @override
  String get profileFrToEnName => '프→영';

  @override
  String get profileFrToEnIntent =>
      'Translate French speech into natural English. Preserve the meaning, keep it concise, and return only the English text.';

  @override
  String get profilePtToEnName => '포→영';

  @override
  String get profilePtToEnIntent =>
      'Translate Portuguese speech into natural English. Preserve the meaning, keep it concise, and return only the English text.';

  @override
  String get profileItToEnName => '이→영';

  @override
  String get profileItToEnIntent =>
      'Translate Italian speech into natural English. Preserve the meaning, keep it concise, and return only the English text.';

  @override
  String get shellAlreadyRecording => 'Shinsoku가 이미 녹음 중이에요.';

  @override
  String shellPostProcessingEnabled(String profile) {
    return '\'$profile\' 프로필의 텍스트 후처리를 켰어요.';
  }

  @override
  String shellPostProcessingNotSaved(String reason) {
    return '후처리 설정을 저장하지 못했어요. $reason';
  }

  @override
  String shellClipboardFailed(String reason) {
    return '텍스트를 복사하지 못했어요. $reason';
  }

  @override
  String get failureTimeout => '서비스 응답이 너무 오래 걸려요. 연결을 확인하고 다시 시도하세요.';

  @override
  String get failureNetwork => '서비스에 연결할 수 없어요. 네트워크를 확인하고 다시 시도하세요.';

  @override
  String get failureConnectionLost => '연결이 끊겼어요. 다시 시도하세요.';

  @override
  String get failureKeyMissing => '저장된 API 키가 없어요. 설정에서 추가하세요.';

  @override
  String get failureKeyInvalid => '서비스가 API 키를 받아들이지 않았어요. 설정에서 확인하세요.';

  @override
  String failureModelUnavailable(String model) {
    return '모델 \'$model\'을(를) 더 이상 사용할 수 없어요. 설정에서 다른 모델을 선택하세요.';
  }

  @override
  String get failurePolishEndpointNotFound =>
      '후처리 서버에서 이 주소를 찾지 못했어요. 설정에서 기본 URL을 확인하세요.';

  @override
  String get failureQuota => '사용량이 남아 있지 않거나 요청이 너무 많다고 해요. 계정을 확인하세요.';

  @override
  String failureProviderMessage(String message) {
    return '서비스 응답: $message';
  }

  @override
  String get failureNothingHeard => '인식된 음성이 없어요. 다시 시도하세요.';

  @override
  String get failureRecording => '녹음을 완료하지 못했어요. 다시 시도하세요.';

  @override
  String get failureMicrophone => '마이크를 사용할 수 없어요. 설정에서 마이크 접근을 확인하세요.';

  @override
  String get failureGeneric => '문제가 발생했어요. 다시 시도하세요.';

  @override
  String get nearbyTitle => '데스크톱 마이크';

  @override
  String get nearbySubtitle => '비공개 로컬 연결';

  @override
  String get nearbySectionDesktop => '데스크톱';

  @override
  String get nearbyFindDesktops => '데스크톱 찾기';

  @override
  String get nearbyAddManually => '데스크톱 직접 추가';

  @override
  String get nearbyEndpointLabel => 'WSS 엔드포인트';

  @override
  String get nearbyCertificateLabel => '인증서 SHA-256';

  @override
  String get nearbyAdd => '추가';

  @override
  String get nearbySectionTrust => '신뢰';

  @override
  String get nearbyTrustedDesktop => '신뢰하는 데스크톱';

  @override
  String get nearbyCertificateFingerprint => '인증서 지문';

  @override
  String get nearbyMatchesTitle => '데스크톱 설정과 일치함';

  @override
  String get nearbyMatchesSubtitle => '데스크톱의 설정 화면과 비교하세요';

  @override
  String get nearbyPairingCodeLabel => '데스크톱에 표시된 페어링 코드';

  @override
  String get nearbyDisconnect => '연결 해제';

  @override
  String get nearbyConnect => '연결';

  @override
  String get nearbyPairAndConnect => '페어링 후 연결';

  @override
  String get nearbyForget => '데스크톱 지우기';

  @override
  String get nearbySectionRemoteInput => '원격 입력';

  @override
  String get nearbyProfileRow => '프로필';

  @override
  String get nearbyProfileAutomatic => '데스크톱에서 자동';

  @override
  String get nearbyProfileSheetTitle => '데스크톱 프로필';

  @override
  String get nearbyStopAndTranscribe => '중지하고 텍스트로 변환';

  @override
  String get nearbyStartRemote => '원격 받아쓰기 시작';

  @override
  String get nearbyConnectToDictate => '데스크톱에 연결하면 받아쓰기할 수 있어요';

  @override
  String nearbyConnectingTo(String name) {
    return '$name에 연결 중';
  }

  @override
  String nearbyConnectedTo(String name) {
    return '$name에 연결됨';
  }

  @override
  String get nearbyStreaming => '마이크 오디오 전송 중';

  @override
  String nearbyStreamingGaps(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '전송 중, $countString개 프레임 누락',
    );
    return '$_temp0';
  }

  @override
  String get nearbyRecordingSent => '녹음을 데스크톱으로 보냄';

  @override
  String get nearbyNotConnected => '연결 안 됨';

  @override
  String get nearbyDisconnected => '데스크톱 연결이 끊김';

  @override
  String get nearbySearching => '로컬 네트워크 검색 중';

  @override
  String get nearbyNoneFound => 'Shinsoku 데스크톱을 찾지 못함';

  @override
  String nearbyDesktopsFound(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '데스크톱 $countString대를 찾음',
    );
    return '$_temp0';
  }

  @override
  String get nearbyTrustedSelected => '신뢰하는 데스크톱을 선택함';

  @override
  String get nearbyVerifyFingerprint => '데스크톱 지문을 확인하세요';

  @override
  String get nearbyTrustRemoved => '이 기기의 신뢰를 제거함';

  @override
  String get nearbyErrorPairingCodeRequired => '데스크톱에 표시된 두 자리 코드를 입력하세요.';

  @override
  String get nearbyErrorFingerprintInvalid =>
      '인증서 지문이 올바르지 않아요. 16진수 64자를 모두 입력하세요.';

  @override
  String get nearbyErrorEndpointInvalid => '올바른 wss:// 호스트와 포트를 입력하세요.';

  @override
  String get nearbyErrorCertificateChanged =>
      '데스크톱 인증서가 바뀌었어요. 데스크톱을 지우고 다시 페어링하세요.';

  @override
  String get nearbyErrorCredentialMissing =>
      '데스크톱은 이 기기를 기억하지만 이 기기의 인증 정보가 없어요. 데스크톱에서 취소한 다음 다시 페어링하세요.';

  @override
  String get nearbyErrorPairingUnavailable =>
      '데스크톱 설정에서 페어링 코드를 만든 다음 다시 연결하세요.';

  @override
  String get nearbyErrorPairingExpired => '데스크톱 페어링 코드가 만료되었어요. 새로 만드세요.';

  @override
  String get nearbyErrorWrongCode => '페어링 코드가 올바르지 않아요.';

  @override
  String get nearbyErrorAttemptsExhausted =>
      '페어링 시도 횟수를 모두 사용했어요. 데스크톱에서 새 코드를 만드세요.';

  @override
  String get nearbyErrorDesktopBusy => '데스크톱이 이미 녹음하거나 오디오를 처리하는 중이에요.';

  @override
  String get nearbyErrorConnectFirst => '녹음하기 전에 데스크톱에 연결하세요.';

  @override
  String get nearbyErrorTimeout => '데스크톱이 제때 응답하지 않았어요.';

  @override
  String get nearbyErrorConnectionLost => '데스크톱과의 연결이 끊겼어요.';

  @override
  String get nearbyErrorMicDenied => '마이크 접근이 필요해요. 설정에서 허용하세요.';

  @override
  String get nearbyErrorRecorderNotReady => '마이크가 준비되지 않았어요. 다시 시도하세요.';

  @override
  String get nearbyErrorMicStream => '마이크가 예기치 않게 중지되었어요.';

  @override
  String get nearbyErrorDiscovery =>
      '로컬 네트워크를 검색하지 못했어요. Wi-Fi를 확인하고 다시 시도하세요.';

  @override
  String get nearbyErrorUnexpectedResponse =>
      '데스크톱이 예상치 못한 응답을 보냈어요. 두 기기 모두 Shinsoku를 업데이트하고 다시 시도하세요.';

  @override
  String get nearbyErrorGeneric => '데스크톱 연결에 문제가 발생했어요.';

  @override
  String get proName => 'Shinsoku Pro';

  @override
  String get proBadge => 'Pro';

  @override
  String get proFeatureProfilesTitle => '사용자 프로필';

  @override
  String get proFeatureProfilesBody =>
      '나만의 프로필을 만들고 모든 프로필의 프롬프트와 설정을 편집할 수 있어요.';

  @override
  String get proFeatureAutoTitle => '앱별 자동 전환';

  @override
  String get proFeatureAutoBody => '입력란 규칙과 단축어가 입력 중인 앱에 맞는 프로필을 골라요.';

  @override
  String get proFeatureDesktopTitle => '데스크톱';

  @override
  String get proFeatureDesktopBody =>
      '이 iPhone을 컴퓨터에서 쓰는 Shinsoku의 마이크로 사용하세요.';

  @override
  String get proNote => '한 번만 구입하면 돼요. 가족 공유가 포함돼요.';

  @override
  String proBuyWithPrice(String price) {
    return '$price에 잠금 해제';
  }

  @override
  String get proBuy => 'Shinsoku Pro 잠금 해제';

  @override
  String get proPriceLoading => '가격 불러오는 중…';

  @override
  String get proRestore => '구입 항목 복원';

  @override
  String get proOwned => 'Shinsoku Pro가 잠금 해제되었어요. 감사합니다!';

  @override
  String get proStatusUnlocked => '잠금 해제됨';

  @override
  String get proSettingsSubtitle => '사용자 프로필, 앱별 전환, 데스크톱';

  @override
  String get proNoticePending => '승인을 기다리는 중이에요. 구입이 승인되면 바로 Pro가 잠금 해제돼요.';

  @override
  String get proNoticeCancelled => '구입을 취소했어요. 결제된 금액은 없어요.';

  @override
  String get proNoticeFailed => '구입을 완료하지 못했어요. 다시 시도하세요.';

  @override
  String get proNoticeUnavailable => '지금은 App Store를 사용할 수 없어요. 나중에 다시 시도하세요.';

  @override
  String get proNoticeRestored => '구입 항목을 복원했어요. Shinsoku Pro가 잠금 해제되었어요.';

  @override
  String get proNoticeNothingToRestore =>
      '이 Apple 계정에서 Shinsoku Pro를 구입한 기록을 찾지 못했어요.';

  @override
  String get proLockedProfileEditor =>
      '프로필을 편집하려면 Shinsoku Pro가 필요해요. 녹음 화면과 키보드에서 이 프로필을 계속 선택할 수 있어요.';

  @override
  String get proLockedFieldRules =>
      '입력란 규칙을 사용하려면 Shinsoku Pro가 필요해요. 설정한 규칙은 유지되며 Pro를 잠금 해제하면 다시 적용돼요.';

  @override
  String get proLockedUseInApps => '단축어에서 프로필을 전환하려면 Shinsoku Pro가 필요해요.';

  @override
  String get proLockedDesktop =>
      '이 iPhone을 Mac이나 PC에서 쓰는 Shinsoku의 무선 마이크로 사용하세요. 여기서 말하면 텍스트가 컴퓨터에 입력돼요. 데스크톱은 Shinsoku Pro 기능이에요.';

  @override
  String get proUnlockShort => 'Pro 받기';

  @override
  String get recoveredTitle => '복구된 받아쓰기';

  @override
  String recoveredMeta(String time, String duration) {
    return '$time · $duration';
  }

  @override
  String recoveredMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '외 $count개',
    );
    return '$_temp0';
  }

  @override
  String get recoveredBody =>
      '받아쓰기가 끝나기 전에 키보드가 종료되었습니다. 삽입하거나 삭제할 때까지 오디오는 이 iPhone에 보관됩니다.';

  @override
  String get recoveredInsert => '삽입';

  @override
  String get recoveredDiscard => '삭제';

  @override
  String get recoveredTranscribing => '받아쓰는 중…';

  @override
  String get recoveredFailed => '받아쓰지 못했습니다.';

  @override
  String get recoveredTryAgain => '다시 시도';

  @override
  String get recoveredInserted => '임시 저장에 추가했습니다. 키보드에서 삽입하세요.';

  @override
  String get recoveredCopied => '복사했습니다.';

  @override
  String get recoveredPartialInserted => '연결 끊김 · 일부는 이미 삽입됨';

  @override
  String get recoveredPartialLatest => '연결 끊김 · 일부는 이미 최근 받아쓰기임';

  @override
  String get recoveredAbout => '복구된 받아쓰기 정보';

  @override
  String recoveredRow(String duration) {
    return '복구된 받아쓰기 · $duration';
  }

  @override
  String get settingsOnDeviceTitle => '이 iPhone에서';

  @override
  String settingsOnDeviceReady(String language) {
    return '키 필요 없음 · $language이(가) 이 iPhone에 있음';
  }

  @override
  String settingsOnDeviceNeedsDownload(String language) {
    return '$language은(는) 한 번 다운로드해야 합니다';
  }

  @override
  String get settingsOnDeviceDownload => '다운로드';

  @override
  String settingsOnDeviceDownloading(String language, int percent) {
    return '$language 다운로드 중… $percent%';
  }

  @override
  String get settingsOnDeviceDownloadFailed => '다운로드 실패 — 연결을 확인하고 다시 시도하세요';

  @override
  String get settingsOnDeviceNeedsIos26 => 'iOS 26 필요';

  @override
  String get settingsOnDeviceUnavailable => '이 iPhone에서는 사용할 수 없음';

  @override
  String settingsOnDeviceUnsupported(String language) {
    return '이 iPhone에서는 $language을(를) 사용할 수 없음';
  }

  @override
  String get settingsOnDeviceNoPolish => 'Bailian 키 없음: 다듬지 않고 말한 그대로 입력됩니다';

  @override
  String get settingsOnDeviceDownloadHint =>
      '한 번만 다운로드하면 iOS가 보관하며 키보드에서도 사용됩니다';

  @override
  String get recordOfflineOnDevice => '오프라인 · 이 iPhone에서 인식, 다듬기 없음';

  @override
  String get settingsChineseOutputTitle => '중국어 출력';

  @override
  String get settingsChineseOutputAsRecognized => '인식된 그대로';

  @override
  String get settingsChineseOutputSimplified => '중국어 간체';

  @override
  String get settingsChineseOutputTaiwan => '중국어 번체(대만)';

  @override
  String get settingsChineseOutputHongKong => '중국어 번체(홍콩)';

  @override
  String get settingsChineseOutputNote =>
      '음성 인식과 후처리의 중국어 텍스트를 앱과 키보드에서 변환합니다. 다른 언어는 바뀌지 않습니다.';

  @override
  String get providerImportTitle => '서비스 설정';

  @override
  String get providerImportIntro => '이 링크는 다음 설정을 변경해요:';

  @override
  String providerImportIntroFrom(String label) {
    return '$label에서 다음 설정을 적용해요:';
  }

  @override
  String get providerImportKeyReplaced => 'API 키: 교체됨';

  @override
  String get providerImportFailed => '가져오지 못했어요. 설정은 바뀌지 않았어요.';

  @override
  String get providerImportNotLoaded =>
      '아직 설정을 읽을 수 없어요. iPhone 잠금을 해제하고 링크를 다시 열어 주세요.';

  @override
  String get providerImportNewer => '이 링크를 열려면 최신 버전의 Shinsoku가 필요해요.';

  @override
  String get providerImportInsecure =>
      '이 설정 링크는 안전하지 않아요. 주소는 https:// 또는 wss://로 시작해야 해요.';

  @override
  String get providerImportInvalid => '이 설정 링크가 손상되었거나 불완전해요.';

  @override
  String get settingsServer => '서버';

  @override
  String get settingsServerReset => '기본값으로 재설정';

  @override
  String get settingsPasteSetupLink => '설정 링크 붙여넣기';

  @override
  String get settingsPasteSetupLinkSubtitle => '채팅 앱에서 열리지 않는 링크용';

  @override
  String get providerPasteNone => '클립보드에 설정 링크가 없어요.';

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
