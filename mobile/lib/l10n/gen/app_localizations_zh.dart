// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get commonBack => '返回';

  @override
  String get commonCancel => '取消';

  @override
  String get commonSave => '保存';

  @override
  String get commonDelete => '删除';

  @override
  String get commonCopy => '复制';

  @override
  String get commonDone => '完成';

  @override
  String get commonClear => '清除';

  @override
  String get commonUndo => '撤销';

  @override
  String get commonOpenSettings => '打开设置';

  @override
  String get tabRecord => '录音';

  @override
  String get tabDrafts => '草稿';

  @override
  String get tabDesktop => '电脑';

  @override
  String get tabSettings => '设置';

  @override
  String get paneSwitcherLabel => '面板';

  @override
  String get recordPlaceholder => '轻点麦克风，开始说话。';

  @override
  String get recordListeningPlaceholder => '正在聆听…';

  @override
  String get recordProcessing => '正在处理…';

  @override
  String get recordTranscriptLabel => '文本';

  @override
  String get recordCopied => '已复制。可从键盘插入，或直接粘贴。';

  @override
  String get recordSavedInsert => '已保存。可从键盘插入。';

  @override
  String get recordResultCopied => '已复制。可粘贴到任何地方，或从键盘插入。';

  @override
  String get recordStopped => '录音已停止';

  @override
  String get recordHeardTextKept => '已识别的内容保留在这里和草稿中。';

  @override
  String get recordTryAgain => '重新录音';

  @override
  String get recordStatusReady => '可以录音';

  @override
  String get recordStatusListening => '正在聆听';

  @override
  String get recordStatusListeningDetail => '说完后轻点停止。';

  @override
  String get recordStatusTranscribing => '正在转写';

  @override
  String get recordTranscribed => '录音已转写';

  @override
  String get recordTranscribingDetail => '正在把录音上传到所选的服务。';

  @override
  String get recordFailed => '录音失败';

  @override
  String get recordMicOffLabel => '麦克风访问已关闭';

  @override
  String get recordMicOffDetail => '请在 iOS 设置中允许访问麦克风，然后再试一次。';

  @override
  String get recordRecorderNotReady => '已允许使用麦克风，但录音器尚未就绪。请再试一次。';

  @override
  String get recordKeyRequiredLabel => '需要设置服务';

  @override
  String get recordKeyRequiredDetail => '录音前请先保存 Bailian 或 Soniox 的 API 密钥。';

  @override
  String get recordProfileLabel => '模式';

  @override
  String get recordButtonStart => '开始录音';

  @override
  String get recordButtonStop => '停止录音';

  @override
  String get recordButtonUnavailable => '无法录音';

  @override
  String profileReasonLine(String name, String why) {
    return '$name · $why';
  }

  @override
  String get profileReasonManual => '由你选择';

  @override
  String get profileReasonAutomation => '由自动化设置';

  @override
  String get profileReasonDefault => '默认';

  @override
  String get draftsTitle => '草稿';

  @override
  String get draftsEmpty => '录音后，文本会显示在这里。';

  @override
  String get draftsToday => '今天';

  @override
  String get draftsYesterday => '昨天';

  @override
  String get draftsCopyDraft => '复制草稿';

  @override
  String get draftsDeleted => '草稿已删除';

  @override
  String get draftsCopied => '草稿已复制到剪贴板。';

  @override
  String get draftEditorTitle => '草稿';

  @override
  String draftEditorCaptured(String time, String profile) {
    return '$time · $profile';
  }

  @override
  String get settingsTitle => '设置';

  @override
  String get settingsSectionRecognition => '语音识别';

  @override
  String get settingsMicrophoneTitle => '麦克风访问';

  @override
  String get settingsMicrophoneAllowed => '已允许用于语音输入';

  @override
  String get settingsMicrophoneTapToAllow => '轻点以允许访问麦克风';

  @override
  String get settingsSpeechProvider => '语音识别服务';

  @override
  String get settingsPostProcessingTitle => '文本后处理';

  @override
  String settingsPostProcessingSubtitle(String model) {
    return '使用 $model 整理或翻译文本';
  }

  @override
  String get settingsCloudTitle => '云端处理';

  @override
  String get settingsCloudSaved => '服务凭证已保存';

  @override
  String get settingsCloudNotSaved => '正式转写前请先保存服务凭证';

  @override
  String get settingsLoading => '正在载入已保存的设置';

  @override
  String get settingsRealtimeModel => '实时模型';

  @override
  String get settingsRecognitionMode => '识别方式';

  @override
  String get settingsModeStreaming => '流式';

  @override
  String get settingsStreamingModel => '流式 ASR 模型';

  @override
  String get settingsBatchModel => 'Qwen-ASR 批量模型';

  @override
  String get settingsBaseUrl => 'OpenAI 兼容的 Base URL';

  @override
  String get settingsSectionPostProcessing => '后处理';

  @override
  String get settingsPolishProvider => '服务商';

  @override
  String get settingsPolishProviderCustom => '自定义（兼容 OpenAI）';

  @override
  String get settingsPolishProviderSheetTitle => '后处理服务商';

  @override
  String get settingsPolishSameKey => '与语音识别使用同一密钥';

  @override
  String get settingsPolishSameKeySubtitle => '使用上方的 Bailian API 密钥';

  @override
  String get settingsPolishModel => '模型';

  @override
  String get settingsPolishBrowse => '浏览模型';

  @override
  String get settingsPolishTest => '测试';

  @override
  String get settingsPolishTesting => '正在测试…';

  @override
  String settingsPolishTestOk(String model) {
    return '“$model”已回应。后处理可以使用。';
  }

  @override
  String get settingsPolishTestFailed => '测试失败';

  @override
  String get settingsPolishBaseInvalid => '请输入以 https:// 开头的地址';

  @override
  String get settingsPolishBaseInsecure => '未加密的 http 只能用于本地网络中的服务器。请使用 https。';

  @override
  String get settingsPolishBaseNoVersion => '地址中没有版本（如 /v1）。大多数服务商都需要。';

  @override
  String get settingsPolishBaseLocal => '本地服务器：可在 App 中使用。键盘无法连接，会按原话插入。';

  @override
  String settingsPolishCustomHost(String host) {
    return '你的密钥和听写文本会发送到 $host。';
  }

  @override
  String settingsPolishModelMissing(String model) {
    return '“$model”不在此服务商的列表中。请选择其他模型。';
  }

  @override
  String settingsPolishModelFlagged(String model) {
    return '最近一次听写时“$model”不可用。请选择其他模型。';
  }

  @override
  String get polishModelsTitle => '模型';

  @override
  String get polishModelsSearch => '搜索或输入模型 ID';

  @override
  String polishModelsUse(String id) {
    return '使用“$id”';
  }

  @override
  String get polishModelsShowAll => '显示全部模型';

  @override
  String polishModelsShowAllSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已隐藏 $count 个：语音、图像或嵌入模型',
    );
    return '$_temp0';
  }

  @override
  String get polishModelsRefresh => '刷新';

  @override
  String get polishModelsLoading => '正在加载模型…';

  @override
  String polishModelsListFrom(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString 的列表';
  }

  @override
  String get polishModelsEmpty => '没有匹配的模型。仍可使用你输入的 ID。';

  @override
  String get polishModelsErrKey => '服务商未接受该密钥。请检查后刷新。';

  @override
  String get polishModelsErrNoList => '此服务商没有模型列表。请输入模型 ID。';

  @override
  String get polishModelsErrTimeout => '加载模型列表超时。请重试。';

  @override
  String get polishModelsErrNetwork => '无法连接服务商。请检查网络连接。';

  @override
  String get polishModelsErrOther => '无法加载模型列表。请输入模型 ID 或重试。';

  @override
  String get polishModelsReasoning => '推理';

  @override
  String polishModelsContext(int k) {
    return '${k}K 上下文';
  }

  @override
  String get settingsRealtimeUrl => '实时 WebSocket URL';

  @override
  String settingsSaveFailed(String reason) {
    return '设置未保存。$reason';
  }

  @override
  String get settingsSectionProfiles => '模式';

  @override
  String get settingsAddProfile => '添加模式';

  @override
  String get settingsUseInApps => '在 App 中使用';

  @override
  String get settingsUseInAppsSubtitle => '打开 App 时切换模式';

  @override
  String get settingsFieldRules => '输入框规则';

  @override
  String get settingsFieldRulesSubtitle => '搜索、网址、电子邮件、消息';

  @override
  String get settingsSectionKeyboard => '键盘';

  @override
  String get settingsKeyboardSetup => '键盘设置';

  @override
  String get settingsKeyboardSetupSubtitle => '添加 Shinsoku 并允许完全访问';

  @override
  String get settingsRecordInKeyboard => '在键盘内录音';

  @override
  String get settingsRecordInKeyboardSubtitle => '关闭后，键盘会打开 Shinsoku 来录音。';

  @override
  String get settingsApiKey => 'API 密钥';

  @override
  String get settingsShowKey => '显示密钥';

  @override
  String get settingsHideKey => '隐藏密钥';

  @override
  String get keyboardSetupTitle => '键盘';

  @override
  String get keyboardSetupIntro => '在任何输入框中使用 Shinsoku。';

  @override
  String get keyboardStep1 => '打开“设置”›“通用”›“键盘”›“键盘”。';

  @override
  String get keyboardStep2 => '轻点“添加新键盘”，然后选择 Shinsoku。';

  @override
  String get keyboardStep3 => '轻点 Shinsoku，打开“允许完全访问”，键盘才能录音并插入你的文本。';

  @override
  String get keyboardFullAccessWhy =>
      '为什么需要“完全访问”？为了让你直接在键盘里语音输入，Shinsoku 使用你授予 App 的麦克风权限录音。只在你说话时，音频直接发送到你选择的语音识别服务，文字直接发送到你的 AI 服务（在这台 iPhone 上识别则不联网）。不会发送给 Potafree。没说完的内容会保留在这台 iPhone 上，直到你插入或放弃。在设置中关闭“在键盘内录音”后，键盘会改为打开 App 来录音。';

  @override
  String get useInAppsSummary =>
      '打开某个 App 时，Shinsoku 可以自动切换模式：“快捷指令”负责检测 App，Shinsoku 负责设置模式。';

  @override
  String get useInAppsWhenOpened => '打开 App 时';

  @override
  String get useInAppsWhenClosed => '关闭 App 时';

  @override
  String get useInAppsOpenStep1 => '在“快捷指令”中打开“自动化”，轻点“新建自动化”。';

  @override
  String get useInAppsOpenStep2 => '选择“App”，选取该 App，再选择“已打开”。打开“立即运行”。';

  @override
  String get useInAppsOpenStep3 => '添加操作“设置 Shinsoku 模式”，并选择该 App 要用的模式。';

  @override
  String get useInAppsCloseStep1 => '为同一个 App 再添加一个自动化，选择“已关闭”。打开“立即运行”。';

  @override
  String get useInAppsCloseStep2 =>
      '添加“设置 Shinsoku 模式”并选择你的默认模式，这样其他 App 会回到默认模式。';

  @override
  String get useInAppsKeyboardNote => '你也可以在键盘上轻点模式名称来切换。切换后会一直保持，直到自动化再次运行。';

  @override
  String get useInAppsReadyMade =>
      '每个模式在“快捷指令”App 中还有一个现成的操作，例如“将Shinsoku切换为聊天”。无需设置。';

  @override
  String get useInAppsIosNote => '“快捷指令”操作需要 iOS 16 或更高版本。';

  @override
  String get useInAppsOpenShortcuts => '打开“快捷指令”';

  @override
  String get fieldRulesTitle => '输入框规则';

  @override
  String get fieldRulesSummary =>
      '在特定类型的输入框中自动使用某个模式。仅在你没有在键盘上选择模式、也没有自动化设置模式时生效。';

  @override
  String get fieldRulesNone => '无';

  @override
  String get fieldKindSearch => '搜索';

  @override
  String get fieldKindUrl => '网址';

  @override
  String get fieldKindEmail => '电子邮件';

  @override
  String get fieldKindMessage => '消息';

  @override
  String get profileNewTitle => '新建模式';

  @override
  String get profileBlankTitle => '空白';

  @override
  String get profileBlankSubtitle => '从默认指令开始';

  @override
  String get profileTranslateTitle => '翻译成…';

  @override
  String get profileTranslateSubtitle => '语音输出为你选的语言';

  @override
  String profileTranslateToName(String language) {
    return '翻译→$language';
  }

  @override
  String profileTranslateToDescription(String language) {
    return '把语音翻译成$language';
  }

  @override
  String profileCopyName(String name) {
    return '$name 副本';
  }

  @override
  String get profileDuplicate => '复制模式';

  @override
  String get profileEditTitle => '编辑模式';

  @override
  String get profileNameLabel => '名称';

  @override
  String get profilePromptLabel => '后处理提示词';

  @override
  String get profilePromptHelper => '例如：把中文语音翻译成自然的英文。';

  @override
  String get profileAfterText => '文本之后';

  @override
  String get profileSuffixNothing => '无';

  @override
  String get profileSuffixSpace => '空格';

  @override
  String get profileSuffixNewLine => '换行';

  @override
  String get profileAutoCommit => '自动提交';

  @override
  String get profileAutoCommitSubtitle => '直接插入，不再确认';

  @override
  String get profileDelete => '删除模式';

  @override
  String profileDeleteConfirm(String name) {
    return '删除“$name”？';
  }

  @override
  String get profileKeepOne => '至少要保留一个模式';

  @override
  String get profileUntitled => '未命名';

  @override
  String get profileDefaultIntent => '整理这段转写文本，只返回最终文本。';

  @override
  String get profileDictationName => '听写';

  @override
  String get profileDictationIntent => '把口语整理成通顺的书面文字';

  @override
  String get profileChatName => '聊天';

  @override
  String get profileChatIntent => '让文字简洁、口语化';

  @override
  String get profileReviewName => '检查';

  @override
  String get profileReviewIntent => '保留文本，供手动检查';

  @override
  String get profileTranslationDescription => '把说的话翻译成英文';

  @override
  String get profileZhToEnName => '中→英';

  @override
  String get profileZhToEnIntent =>
      'Translate Chinese speech into natural English. Preserve the meaning, keep it concise, and return only the English text.';

  @override
  String get profileTranslateToEnName => '翻译→英';

  @override
  String get profileTranslateToEnIntent =>
      'Translate the speech into natural English, whatever language it is in. Preserve the meaning, keep it concise, and return only the English text.';

  @override
  String get profileJaToEnName => '日→英';

  @override
  String get profileJaToEnIntent =>
      'Translate Japanese speech into natural English. Preserve the meaning, keep it concise, and return only the English text.';

  @override
  String get profileKoToEnName => '韩→英';

  @override
  String get profileKoToEnIntent =>
      'Translate Korean speech into natural English. Preserve the meaning, keep it concise, and return only the English text.';

  @override
  String get profileDeToEnName => '德→英';

  @override
  String get profileDeToEnIntent =>
      'Translate German speech into natural English. Preserve the meaning, keep it concise, and return only the English text.';

  @override
  String get profileEsToEnName => '西→英';

  @override
  String get profileEsToEnIntent =>
      'Translate Spanish speech into natural English. Preserve the meaning, keep it concise, and return only the English text.';

  @override
  String get profileFrToEnName => '法→英';

  @override
  String get profileFrToEnIntent =>
      'Translate French speech into natural English. Preserve the meaning, keep it concise, and return only the English text.';

  @override
  String get profilePtToEnName => '葡→英';

  @override
  String get profilePtToEnIntent =>
      'Translate Portuguese speech into natural English. Preserve the meaning, keep it concise, and return only the English text.';

  @override
  String get profileItToEnName => '意→英';

  @override
  String get profileItToEnIntent =>
      'Translate Italian speech into natural English. Preserve the meaning, keep it concise, and return only the English text.';

  @override
  String get shellAlreadyRecording => 'Shinsoku 已在录音。';

  @override
  String shellPostProcessingEnabled(String profile) {
    return '已为“$profile”开启文本后处理。';
  }

  @override
  String shellPostProcessingNotSaved(String reason) {
    return '后处理设置未保存。$reason';
  }

  @override
  String shellClipboardFailed(String reason) {
    return '无法复制文本。$reason';
  }

  @override
  String get failureTimeout => '服务响应超时。请检查网络连接后再试一次。';

  @override
  String get failureNetwork => '无法连接到服务。请检查网络后再试一次。';

  @override
  String get failureConnectionLost => '连接已断开。请再试一次。';

  @override
  String get failureKeyMissing => '尚未保存 API 密钥。请在设置中添加。';

  @override
  String get failureKeyInvalid => '服务未接受你的 API 密钥。请在设置中检查。';

  @override
  String failureModelUnavailable(String model) {
    return '模型“$model”已不可用。请在设置中选择其他模型。';
  }

  @override
  String get failurePolishEndpointNotFound => '后处理服务器找不到这个地址。请在设置中检查基础 URL。';

  @override
  String get failureQuota => '服务提示额度已用完或请求过多。请检查你的账户。';

  @override
  String failureProviderMessage(String message) {
    return '服务回复：$message';
  }

  @override
  String get failureNothingHeard => '没有识别到语音。请再试一次。';

  @override
  String get failureRecording => '录音未能完成。请再试一次。';

  @override
  String get failureMicrophone => '麦克风不可用。请在设置中检查麦克风访问权限。';

  @override
  String get failureGeneric => '出了点问题。请再试一次。';

  @override
  String get nearbyTitle => '电脑麦克风';

  @override
  String get nearbySubtitle => '私密的本地连接';

  @override
  String get nearbySectionDesktop => '电脑';

  @override
  String get nearbyFindDesktops => '查找电脑';

  @override
  String get nearbyAddManually => '手动添加电脑';

  @override
  String get nearbyEndpointLabel => 'WSS 地址';

  @override
  String get nearbyCertificateLabel => '证书 SHA-256';

  @override
  String get nearbyAdd => '添加';

  @override
  String get nearbySectionTrust => '信任';

  @override
  String get nearbyTrustedDesktop => '已信任的电脑';

  @override
  String get nearbyCertificateFingerprint => '证书指纹';

  @override
  String get nearbyMatchesTitle => '与电脑设置中的一致';

  @override
  String get nearbyMatchesSubtitle => '请与电脑上“设置”中的指纹对照';

  @override
  String get nearbyPairingCodeLabel => '电脑上显示的配对码';

  @override
  String get nearbyDisconnect => '断开连接';

  @override
  String get nearbyConnect => '连接';

  @override
  String get nearbyPairAndConnect => '配对并连接';

  @override
  String get nearbyForget => '忘记此电脑';

  @override
  String get nearbySectionRemoteInput => '远程输入';

  @override
  String get nearbyProfileRow => '模式';

  @override
  String get nearbyProfileAutomatic => '由电脑自动选择';

  @override
  String get nearbyProfileSheetTitle => '电脑模式';

  @override
  String get nearbyStopAndTranscribe => '停止并转写';

  @override
  String get nearbyStartRemote => '开始远程听写';

  @override
  String get nearbyConnectToDictate => '连接电脑后即可向电脑听写';

  @override
  String nearbyConnectingTo(String name) {
    return '正在连接 $name';
  }

  @override
  String nearbyConnectedTo(String name) {
    return '已连接 $name';
  }

  @override
  String get nearbyStreaming => '正在传送麦克风音频';

  @override
  String nearbyStreamingGaps(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '正在传送，丢失 $countString 帧',
    );
    return '$_temp0';
  }

  @override
  String get nearbyRecordingSent => '录音已发送到电脑';

  @override
  String get nearbyNotConnected => '未连接';

  @override
  String get nearbyDisconnected => '电脑已断开连接';

  @override
  String get nearbySearching => '正在搜索本地网络';

  @override
  String get nearbyNoneFound => '未找到 Shinsoku 电脑';

  @override
  String nearbyDesktopsFound(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '找到 $countString 台电脑',
    );
    return '$_temp0';
  }

  @override
  String get nearbyTrustedSelected => '已选择信任的电脑';

  @override
  String get nearbyVerifyFingerprint => '请核对电脑的指纹';

  @override
  String get nearbyTrustRemoved => '已移除本机的信任';

  @override
  String get nearbyErrorPairingCodeRequired => '请输入电脑上显示的两位数配对码。';

  @override
  String get nearbyErrorFingerprintInvalid => '证书指纹无效。请输入全部 64 个十六进制字符。';

  @override
  String get nearbyErrorEndpointInvalid => '请输入有效的 wss:// 主机和端口。';

  @override
  String get nearbyErrorCertificateChanged => '电脑的证书已更改。请忘记此电脑后重新配对。';

  @override
  String get nearbyErrorCredentialMissing =>
      '电脑仍记得这台设备，但本机的凭证已丢失。请在电脑上撤销后重新配对。';

  @override
  String get nearbyErrorPairingUnavailable => '请先在电脑的设置中生成配对码，然后再连接。';

  @override
  String get nearbyErrorPairingExpired => '电脑上的配对码已过期。请生成一个新的。';

  @override
  String get nearbyErrorWrongCode => '配对码不正确。';

  @override
  String get nearbyErrorAttemptsExhausted => '配对尝试次数已用完。请在电脑上生成新的配对码。';

  @override
  String get nearbyErrorDesktopBusy => '电脑正在录音或处理音频。';

  @override
  String get nearbyErrorConnectFirst => '录音前请先连接电脑。';

  @override
  String get nearbyErrorTimeout => '电脑没有及时响应。';

  @override
  String get nearbyErrorConnectionLost => '与电脑的连接已断开。';

  @override
  String get nearbyErrorMicDenied => '需要麦克风访问权限。请在设置中允许。';

  @override
  String get nearbyErrorRecorderNotReady => '麦克风尚未就绪。请再试一次。';

  @override
  String get nearbyErrorMicStream => '麦克风意外停止。';

  @override
  String get nearbyErrorDiscovery => '无法搜索本地网络。请检查 Wi-Fi 后再试一次。';

  @override
  String get nearbyErrorUnexpectedResponse =>
      '电脑返回了意外的响应。请在两台设备上更新 Shinsoku 后再试一次。';

  @override
  String get nearbyErrorGeneric => '电脑连接出了点问题。';

  @override
  String get proName => 'Shinsoku Pro';

  @override
  String get proBadge => 'Pro';

  @override
  String get proFeatureProfilesTitle => '自定模式';

  @override
  String get proFeatureProfilesBody => '创建自己的模式，并编辑任何模式的提示词和设置。';

  @override
  String get proFeatureAutoTitle => '按 App 自动切换';

  @override
  String get proFeatureAutoBody => '输入框规则和“快捷指令”会为你正在输入的 App 选择模式。';

  @override
  String get proFeatureDesktopTitle => '电脑';

  @override
  String get proFeatureDesktopBody => '把这部 iPhone 用作电脑上 Shinsoku 的麦克风。';

  @override
  String get proNote => '一次性购买，支持家人共享。';

  @override
  String proBuyWithPrice(String price) {
    return '以 $price 解锁';
  }

  @override
  String get proBuy => '解锁 Shinsoku Pro';

  @override
  String get proPriceLoading => '正在载入价格…';

  @override
  String get proRestore => '恢复购买';

  @override
  String get proOwned => 'Shinsoku Pro 已解锁。谢谢你！';

  @override
  String get proStatusUnlocked => '已解锁';

  @override
  String get proSettingsSubtitle => '自定模式、按 App 切换、电脑';

  @override
  String get proNoticePending => '正在等待批准。购买获批后，Pro 会立即解锁。';

  @override
  String get proNoticeCancelled => '已取消购买，不会收取任何费用。';

  @override
  String get proNoticeFailed => '购买未完成。请再试一次。';

  @override
  String get proNoticeUnavailable => '目前无法使用 App Store。请稍后再试。';

  @override
  String get proNoticeRestored => '已恢复购买。Shinsoku Pro 已解锁。';

  @override
  String get proNoticeNothingToRestore => '此 Apple 账户没有 Shinsoku Pro 的购买记录。';

  @override
  String get proLockedProfileEditor =>
      '编辑模式需要 Shinsoku Pro。你仍可以在录音界面和键盘中选择这个模式。';

  @override
  String get proLockedFieldRules =>
      '输入框规则需要 Shinsoku Pro。你设置的规则会保留，解锁 Pro 后会再次生效。';

  @override
  String get proLockedUseInApps => '通过“快捷指令”切换模式需要 Shinsoku Pro。';

  @override
  String get proLockedDesktop =>
      '把这部 iPhone 用作 Mac 或 PC 上 Shinsoku 的无线麦克风：在这里说话，文字就会出现在电脑上。电脑功能属于 Shinsoku Pro。';

  @override
  String get proUnlockShort => '获取 Pro';

  @override
  String get recoveredTitle => '已恢复的听写';

  @override
  String recoveredMeta(String time, String duration) {
    return '$time · $duration';
  }

  @override
  String recoveredMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '另有 $count 条',
    );
    return '$_temp0';
  }

  @override
  String get recoveredBody => '键盘在转写完成前停止了。音频会保留在这台 iPhone 上，直到你插入或丢弃。';

  @override
  String get recoveredInsert => '插入';

  @override
  String get recoveredDiscard => '丢弃';

  @override
  String get recoveredTranscribing => '正在转写…';

  @override
  String get recoveredFailed => '转写失败。';

  @override
  String get recoveredTryAgain => '重试';

  @override
  String get recoveredInserted => '已加入草稿。可从键盘插入。';

  @override
  String get recoveredCopied => '已拷贝。';

  @override
  String get recoveredPartialInserted => '连接中断 · 部分内容已插入';

  @override
  String get recoveredPartialLatest => '连接中断 · 部分内容已是最近一次听写';

  @override
  String get recoveredAbout => '关于已恢复的听写';

  @override
  String recoveredRow(String duration) {
    return '已恢复的听写 · $duration';
  }

  @override
  String get settingsOnDeviceTitle => '在这台 iPhone 上';

  @override
  String settingsOnDeviceReady(String language) {
    return '无需 key · $language 已在这台 iPhone 上';
  }

  @override
  String settingsOnDeviceNeedsDownload(String language) {
    return '$language 需要下载一次';
  }

  @override
  String get settingsOnDeviceDownload => '下载';

  @override
  String settingsOnDeviceDownloading(String language, int percent) {
    return '正在下载 $language… $percent%';
  }

  @override
  String get settingsOnDeviceDownloadFailed => '下载失败 — 请检查网络后重试';

  @override
  String get settingsOnDeviceNeedsIos26 => '需要 iOS 26';

  @override
  String get settingsOnDeviceUnavailable => '这台 iPhone 不支持';

  @override
  String settingsOnDeviceUnsupported(String language) {
    return '这台 iPhone 不支持 $language';
  }

  @override
  String get settingsOnDeviceNoPolish => '没有百炼 key：保持原话，不做润色';

  @override
  String get settingsOnDeviceDownloadHint => '只需下载一次，由 iOS 保存；键盘也能使用';

  @override
  String get recordOfflineOnDevice => '离线 · 在这台 iPhone 上识别，不润色';

  @override
  String get settingsChineseOutputTitle => '中文输出';

  @override
  String get settingsChineseOutputAsRecognized => '按识别结果';

  @override
  String get settingsChineseOutputSimplified => '简体中文';

  @override
  String get settingsChineseOutputTaiwan => '繁体中文（台湾）';

  @override
  String get settingsChineseOutputHongKong => '繁体中文（香港）';

  @override
  String get settingsChineseOutputNote =>
      '在 App 和键盘中转换语音识别与后处理得到的中文文本。其他语言保持不变。';

  @override
  String get providerImportTitle => '设置服务';

  @override
  String get providerImportIntro => '此链接会更改以下设置：';

  @override
  String providerImportIntroFrom(String label) {
    return '“$label”会设置以下项目：';
  }

  @override
  String get providerImportKeyReplaced => 'API 密钥：已替换';

  @override
  String get providerImportFailed => '无法导入，设置未更改。';

  @override
  String get providerImportNotLoaded => '暂时无法读取设置。请解锁 iPhone 后再次打开链接。';

  @override
  String get providerImportNewer => '此链接需要更新版本的 Shinsoku。';

  @override
  String get providerImportInsecure => '此设置链接不安全：地址必须以 https:// 或 wss:// 开头。';

  @override
  String get providerImportInvalid => '此设置链接已损坏或不完整。';

  @override
  String get settingsServer => '服务器';

  @override
  String get settingsServerReset => '恢复默认';

  @override
  String get settingsPasteSetupLink => '粘贴设置链接';

  @override
  String get settingsPasteSetupLinkSubtitle => '用于聊天 App 里打不开的链接';

  @override
  String get providerPasteNone => '剪贴板里没有设置链接。';

  @override
  String get settingsServiceConfig => '服务配置';

  @override
  String get providerConfigsTitle => '服务配置';

  @override
  String get providerConfigsIntro =>
      '每个配置各自保存语音识别和后处理的 API 密钥、服务器和模型。轻点即可切换，键盘也会一起使用。';

  @override
  String get providerConfigDefaultName => '我的配置';

  @override
  String providerConfigOptions(String name) {
    return '“$name”的选项';
  }

  @override
  String get providerConfigRename => '重命名';

  @override
  String get providerConfigRenameTitle => '重命名配置';

  @override
  String get providerConfigNameLabel => '名称';

  @override
  String get providerConfigDeleteTitle => '删除配置？';

  @override
  String providerConfigDeleteMessage(String name) {
    return '“$name”及其 API 密钥将从这台 iPhone 上删除。';
  }

  @override
  String get providerConfigInUseNote => '无法删除正在使用的配置，请先切换到其他配置。';

  @override
  String providerConfigSwitched(String name) {
    return '正在使用“$name”。';
  }

  @override
  String providerConfigSwitchFailed(String name) {
    return '无法切换，仍在使用“$name”。';
  }

  @override
  String get providerConfigSaveFailed => '无法保存更改。';

  @override
  String get providerImportAddAndUse => '添加并使用';

  @override
  String get providerImportAddOnly => '仅添加';

  @override
  String get providerImportUpdate => '更新';

  @override
  String providerImportAddsConfig(String name) {
    return '将添加新配置“$name”。其他配置的密钥保持不变。链接未设置的项目会从当前配置复制。';
  }

  @override
  String providerImportUpdatesConfig(String name) {
    return '你已有来自此来源的“$name”。“更新”会替换它的设置并切换过去。其他配置的密钥保持不变。';
  }

  @override
  String providerImportAdded(String name) {
    return '已添加“$name”。可在“服务配置”中切换。';
  }
}

/// The translations for Chinese, using the Han script (`zh_Hans`).
class AppLocalizationsZhHans extends AppLocalizationsZh {
  AppLocalizationsZhHans() : super('zh_Hans');

  @override
  String get commonBack => '返回';

  @override
  String get commonCancel => '取消';

  @override
  String get commonSave => '保存';

  @override
  String get commonDelete => '删除';

  @override
  String get commonCopy => '复制';

  @override
  String get commonDone => '完成';

  @override
  String get commonClear => '清除';

  @override
  String get commonUndo => '撤销';

  @override
  String get commonOpenSettings => '打开设置';

  @override
  String get tabRecord => '录音';

  @override
  String get tabDrafts => '草稿';

  @override
  String get tabDesktop => '电脑';

  @override
  String get tabSettings => '设置';

  @override
  String get paneSwitcherLabel => '面板';

  @override
  String get recordPlaceholder => '轻点麦克风，开始说话。';

  @override
  String get recordListeningPlaceholder => '正在聆听…';

  @override
  String get recordProcessing => '正在处理…';

  @override
  String get recordTranscriptLabel => '文本';

  @override
  String get recordCopied => '已复制。可从键盘插入，或直接粘贴。';

  @override
  String get recordSavedInsert => '已保存。可从键盘插入。';

  @override
  String get recordResultCopied => '已复制。可粘贴到任何地方，或从键盘插入。';

  @override
  String get recordStopped => '录音已停止';

  @override
  String get recordHeardTextKept => '已识别的内容保留在这里和草稿中。';

  @override
  String get recordTryAgain => '重新录音';

  @override
  String get recordStatusReady => '可以录音';

  @override
  String get recordStatusListening => '正在聆听';

  @override
  String get recordStatusListeningDetail => '说完后轻点停止。';

  @override
  String get recordStatusTranscribing => '正在转写';

  @override
  String get recordTranscribed => '录音已转写';

  @override
  String get recordTranscribingDetail => '正在把录音上传到所选的服务。';

  @override
  String get recordFailed => '录音失败';

  @override
  String get recordMicOffLabel => '麦克风访问已关闭';

  @override
  String get recordMicOffDetail => '请在 iOS 设置中允许访问麦克风，然后再试一次。';

  @override
  String get recordRecorderNotReady => '已允许使用麦克风，但录音器尚未就绪。请再试一次。';

  @override
  String get recordKeyRequiredLabel => '需要设置服务';

  @override
  String get recordKeyRequiredDetail => '录音前请先保存 Bailian 或 Soniox 的 API 密钥。';

  @override
  String get recordProfileLabel => '模式';

  @override
  String get recordButtonStart => '开始录音';

  @override
  String get recordButtonStop => '停止录音';

  @override
  String get recordButtonUnavailable => '无法录音';

  @override
  String profileReasonLine(String name, String why) {
    return '$name · $why';
  }

  @override
  String get profileReasonManual => '由你选择';

  @override
  String get profileReasonAutomation => '由自动化设置';

  @override
  String get profileReasonDefault => '默认';

  @override
  String get draftsTitle => '草稿';

  @override
  String get draftsEmpty => '录音后，文本会显示在这里。';

  @override
  String get draftsToday => '今天';

  @override
  String get draftsYesterday => '昨天';

  @override
  String get draftsCopyDraft => '复制草稿';

  @override
  String get draftsDeleted => '草稿已删除';

  @override
  String get draftsCopied => '草稿已复制到剪贴板。';

  @override
  String get draftEditorTitle => '草稿';

  @override
  String draftEditorCaptured(String time, String profile) {
    return '$time · $profile';
  }

  @override
  String get settingsTitle => '设置';

  @override
  String get settingsSectionRecognition => '语音识别';

  @override
  String get settingsMicrophoneTitle => '麦克风访问';

  @override
  String get settingsMicrophoneAllowed => '已允许用于语音输入';

  @override
  String get settingsMicrophoneTapToAllow => '轻点以允许访问麦克风';

  @override
  String get settingsSpeechProvider => '语音识别服务';

  @override
  String get settingsPostProcessingTitle => '文本后处理';

  @override
  String settingsPostProcessingSubtitle(String model) {
    return '使用 $model 整理或翻译文本';
  }

  @override
  String get settingsCloudTitle => '云端处理';

  @override
  String get settingsCloudSaved => '服务凭证已保存';

  @override
  String get settingsCloudNotSaved => '正式转写前请先保存服务凭证';

  @override
  String get settingsLoading => '正在载入已保存的设置';

  @override
  String get settingsRealtimeModel => '实时模型';

  @override
  String get settingsRecognitionMode => '识别方式';

  @override
  String get settingsModeStreaming => '流式';

  @override
  String get settingsStreamingModel => '流式 ASR 模型';

  @override
  String get settingsBatchModel => 'Qwen-ASR 批量模型';

  @override
  String get settingsBaseUrl => 'OpenAI 兼容的 Base URL';

  @override
  String get settingsSectionPostProcessing => '后处理';

  @override
  String get settingsPolishProvider => '服务商';

  @override
  String get settingsPolishProviderCustom => '自定义（兼容 OpenAI）';

  @override
  String get settingsPolishProviderSheetTitle => '后处理服务商';

  @override
  String get settingsPolishSameKey => '与语音识别使用同一密钥';

  @override
  String get settingsPolishSameKeySubtitle => '使用上方的 Bailian API 密钥';

  @override
  String get settingsPolishModel => '模型';

  @override
  String get settingsPolishBrowse => '浏览模型';

  @override
  String get settingsPolishTest => '测试';

  @override
  String get settingsPolishTesting => '正在测试…';

  @override
  String settingsPolishTestOk(String model) {
    return '“$model”已回应。后处理可以使用。';
  }

  @override
  String get settingsPolishTestFailed => '测试失败';

  @override
  String get settingsPolishBaseInvalid => '请输入以 https:// 开头的地址';

  @override
  String get settingsPolishBaseInsecure => '未加密的 http 只能用于本地网络中的服务器。请使用 https。';

  @override
  String get settingsPolishBaseNoVersion => '地址中没有版本（如 /v1）。大多数服务商都需要。';

  @override
  String get settingsPolishBaseLocal => '本地服务器：可在 App 中使用。键盘无法连接，会按原话插入。';

  @override
  String settingsPolishCustomHost(String host) {
    return '你的密钥和听写文本会发送到 $host。';
  }

  @override
  String settingsPolishModelMissing(String model) {
    return '“$model”不在此服务商的列表中。请选择其他模型。';
  }

  @override
  String settingsPolishModelFlagged(String model) {
    return '最近一次听写时“$model”不可用。请选择其他模型。';
  }

  @override
  String get polishModelsTitle => '模型';

  @override
  String get polishModelsSearch => '搜索或输入模型 ID';

  @override
  String polishModelsUse(String id) {
    return '使用“$id”';
  }

  @override
  String get polishModelsShowAll => '显示全部模型';

  @override
  String polishModelsShowAllSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已隐藏 $count 个：语音、图像或嵌入模型',
    );
    return '$_temp0';
  }

  @override
  String get polishModelsRefresh => '刷新';

  @override
  String get polishModelsLoading => '正在加载模型…';

  @override
  String polishModelsListFrom(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString 的列表';
  }

  @override
  String get polishModelsEmpty => '没有匹配的模型。仍可使用你输入的 ID。';

  @override
  String get polishModelsErrKey => '服务商未接受该密钥。请检查后刷新。';

  @override
  String get polishModelsErrNoList => '此服务商没有模型列表。请输入模型 ID。';

  @override
  String get polishModelsErrTimeout => '加载模型列表超时。请重试。';

  @override
  String get polishModelsErrNetwork => '无法连接服务商。请检查网络连接。';

  @override
  String get polishModelsErrOther => '无法加载模型列表。请输入模型 ID 或重试。';

  @override
  String get polishModelsReasoning => '推理';

  @override
  String polishModelsContext(int k) {
    return '${k}K 上下文';
  }

  @override
  String get settingsRealtimeUrl => '实时 WebSocket URL';

  @override
  String settingsSaveFailed(String reason) {
    return '设置未保存。$reason';
  }

  @override
  String get settingsSectionProfiles => '模式';

  @override
  String get settingsAddProfile => '添加模式';

  @override
  String get settingsUseInApps => '在 App 中使用';

  @override
  String get settingsUseInAppsSubtitle => '打开 App 时切换模式';

  @override
  String get settingsFieldRules => '输入框规则';

  @override
  String get settingsFieldRulesSubtitle => '搜索、网址、电子邮件、消息';

  @override
  String get settingsSectionKeyboard => '键盘';

  @override
  String get settingsKeyboardSetup => '键盘设置';

  @override
  String get settingsKeyboardSetupSubtitle => '添加 Shinsoku 并允许完全访问';

  @override
  String get settingsRecordInKeyboard => '在键盘内录音';

  @override
  String get settingsRecordInKeyboardSubtitle => '关闭后，键盘会打开 Shinsoku 来录音。';

  @override
  String get settingsApiKey => 'API 密钥';

  @override
  String get settingsShowKey => '显示密钥';

  @override
  String get settingsHideKey => '隐藏密钥';

  @override
  String get keyboardSetupTitle => '键盘';

  @override
  String get keyboardSetupIntro => '在任何输入框中使用 Shinsoku。';

  @override
  String get keyboardStep1 => '打开“设置”›“通用”›“键盘”›“键盘”。';

  @override
  String get keyboardStep2 => '轻点“添加新键盘”，然后选择 Shinsoku。';

  @override
  String get keyboardStep3 => '轻点 Shinsoku，打开“允许完全访问”，键盘才能录音并插入你的文本。';

  @override
  String get keyboardFullAccessWhy =>
      '为什么需要“完全访问”？为了让你直接在键盘里语音输入，Shinsoku 使用你授予 App 的麦克风权限录音。只在你说话时，音频直接发送到你选择的语音识别服务，文字直接发送到你的 AI 服务（在这台 iPhone 上识别则不联网）。不会发送给 Potafree。没说完的内容会保留在这台 iPhone 上，直到你插入或放弃。在设置中关闭“在键盘内录音”后，键盘会改为打开 App 来录音。';

  @override
  String get useInAppsSummary =>
      '打开某个 App 时，Shinsoku 可以自动切换模式：“快捷指令”负责检测 App，Shinsoku 负责设置模式。';

  @override
  String get useInAppsWhenOpened => '打开 App 时';

  @override
  String get useInAppsWhenClosed => '关闭 App 时';

  @override
  String get useInAppsOpenStep1 => '在“快捷指令”中打开“自动化”，轻点“新建自动化”。';

  @override
  String get useInAppsOpenStep2 => '选择“App”，选取该 App，再选择“已打开”。打开“立即运行”。';

  @override
  String get useInAppsOpenStep3 => '添加操作“设置 Shinsoku 模式”，并选择该 App 要用的模式。';

  @override
  String get useInAppsCloseStep1 => '为同一个 App 再添加一个自动化，选择“已关闭”。打开“立即运行”。';

  @override
  String get useInAppsCloseStep2 =>
      '添加“设置 Shinsoku 模式”并选择你的默认模式，这样其他 App 会回到默认模式。';

  @override
  String get useInAppsKeyboardNote => '你也可以在键盘上轻点模式名称来切换。切换后会一直保持，直到自动化再次运行。';

  @override
  String get useInAppsReadyMade =>
      '每个模式在“快捷指令”App 中还有一个现成的操作，例如“将Shinsoku切换为聊天”。无需设置。';

  @override
  String get useInAppsIosNote => '“快捷指令”操作需要 iOS 16 或更高版本。';

  @override
  String get useInAppsOpenShortcuts => '打开“快捷指令”';

  @override
  String get fieldRulesTitle => '输入框规则';

  @override
  String get fieldRulesSummary =>
      '在特定类型的输入框中自动使用某个模式。仅在你没有在键盘上选择模式、也没有自动化设置模式时生效。';

  @override
  String get fieldRulesNone => '无';

  @override
  String get fieldKindSearch => '搜索';

  @override
  String get fieldKindUrl => '网址';

  @override
  String get fieldKindEmail => '电子邮件';

  @override
  String get fieldKindMessage => '消息';

  @override
  String get profileNewTitle => '新建模式';

  @override
  String get profileBlankTitle => '空白';

  @override
  String get profileBlankSubtitle => '从默认指令开始';

  @override
  String get profileTranslateTitle => '翻译成…';

  @override
  String get profileTranslateSubtitle => '语音输出为你选的语言';

  @override
  String profileTranslateToName(String language) {
    return '翻译→$language';
  }

  @override
  String profileTranslateToDescription(String language) {
    return '把语音翻译成$language';
  }

  @override
  String profileCopyName(String name) {
    return '$name 副本';
  }

  @override
  String get profileDuplicate => '复制模式';

  @override
  String get profileEditTitle => '编辑模式';

  @override
  String get profileNameLabel => '名称';

  @override
  String get profilePromptLabel => '后处理提示词';

  @override
  String get profilePromptHelper => '例如：把中文语音翻译成自然的英文。';

  @override
  String get profileAfterText => '文本之后';

  @override
  String get profileSuffixNothing => '无';

  @override
  String get profileSuffixSpace => '空格';

  @override
  String get profileSuffixNewLine => '换行';

  @override
  String get profileAutoCommit => '自动提交';

  @override
  String get profileAutoCommitSubtitle => '直接插入，不再确认';

  @override
  String get profileDelete => '删除模式';

  @override
  String profileDeleteConfirm(String name) {
    return '删除“$name”？';
  }

  @override
  String get profileKeepOne => '至少要保留一个模式';

  @override
  String get profileUntitled => '未命名';

  @override
  String get profileDefaultIntent => '整理这段转写文本，只返回最终文本。';

  @override
  String get profileDictationName => '听写';

  @override
  String get profileDictationIntent => '把口语整理成通顺的书面文字';

  @override
  String get profileChatName => '聊天';

  @override
  String get profileChatIntent => '让文字简洁、口语化';

  @override
  String get profileReviewName => '检查';

  @override
  String get profileReviewIntent => '保留文本，供手动检查';

  @override
  String get profileTranslationDescription => '把说的话翻译成英文';

  @override
  String get profileZhToEnName => '中→英';

  @override
  String get profileZhToEnIntent =>
      'Translate Chinese speech into natural English. Preserve the meaning, keep it concise, and return only the English text.';

  @override
  String get profileTranslateToEnName => '翻译→英';

  @override
  String get profileTranslateToEnIntent =>
      'Translate the speech into natural English, whatever language it is in. Preserve the meaning, keep it concise, and return only the English text.';

  @override
  String get profileJaToEnName => '日→英';

  @override
  String get profileJaToEnIntent =>
      'Translate Japanese speech into natural English. Preserve the meaning, keep it concise, and return only the English text.';

  @override
  String get profileKoToEnName => '韩→英';

  @override
  String get profileKoToEnIntent =>
      'Translate Korean speech into natural English. Preserve the meaning, keep it concise, and return only the English text.';

  @override
  String get profileDeToEnName => '德→英';

  @override
  String get profileDeToEnIntent =>
      'Translate German speech into natural English. Preserve the meaning, keep it concise, and return only the English text.';

  @override
  String get profileEsToEnName => '西→英';

  @override
  String get profileEsToEnIntent =>
      'Translate Spanish speech into natural English. Preserve the meaning, keep it concise, and return only the English text.';

  @override
  String get profileFrToEnName => '法→英';

  @override
  String get profileFrToEnIntent =>
      'Translate French speech into natural English. Preserve the meaning, keep it concise, and return only the English text.';

  @override
  String get profilePtToEnName => '葡→英';

  @override
  String get profilePtToEnIntent =>
      'Translate Portuguese speech into natural English. Preserve the meaning, keep it concise, and return only the English text.';

  @override
  String get profileItToEnName => '意→英';

  @override
  String get profileItToEnIntent =>
      'Translate Italian speech into natural English. Preserve the meaning, keep it concise, and return only the English text.';

  @override
  String get shellAlreadyRecording => 'Shinsoku 已在录音。';

  @override
  String shellPostProcessingEnabled(String profile) {
    return '已为“$profile”开启文本后处理。';
  }

  @override
  String shellPostProcessingNotSaved(String reason) {
    return '后处理设置未保存。$reason';
  }

  @override
  String shellClipboardFailed(String reason) {
    return '无法复制文本。$reason';
  }

  @override
  String get failureTimeout => '服务响应超时。请检查网络连接后再试一次。';

  @override
  String get failureNetwork => '无法连接到服务。请检查网络后再试一次。';

  @override
  String get failureConnectionLost => '连接已断开。请再试一次。';

  @override
  String get failureKeyMissing => '尚未保存 API 密钥。请在设置中添加。';

  @override
  String get failureKeyInvalid => '服务未接受你的 API 密钥。请在设置中检查。';

  @override
  String failureModelUnavailable(String model) {
    return '模型“$model”已不可用。请在设置中选择其他模型。';
  }

  @override
  String get failurePolishEndpointNotFound => '后处理服务器找不到这个地址。请在设置中检查基础 URL。';

  @override
  String get failureQuota => '服务提示额度已用完或请求过多。请检查你的账户。';

  @override
  String failureProviderMessage(String message) {
    return '服务回复：$message';
  }

  @override
  String get failureNothingHeard => '没有识别到语音。请再试一次。';

  @override
  String get failureRecording => '录音未能完成。请再试一次。';

  @override
  String get failureMicrophone => '麦克风不可用。请在设置中检查麦克风访问权限。';

  @override
  String get failureGeneric => '出了点问题。请再试一次。';

  @override
  String get nearbyTitle => '电脑麦克风';

  @override
  String get nearbySubtitle => '私密的本地连接';

  @override
  String get nearbySectionDesktop => '电脑';

  @override
  String get nearbyFindDesktops => '查找电脑';

  @override
  String get nearbyAddManually => '手动添加电脑';

  @override
  String get nearbyEndpointLabel => 'WSS 地址';

  @override
  String get nearbyCertificateLabel => '证书 SHA-256';

  @override
  String get nearbyAdd => '添加';

  @override
  String get nearbySectionTrust => '信任';

  @override
  String get nearbyTrustedDesktop => '已信任的电脑';

  @override
  String get nearbyCertificateFingerprint => '证书指纹';

  @override
  String get nearbyMatchesTitle => '与电脑设置中的一致';

  @override
  String get nearbyMatchesSubtitle => '请与电脑上“设置”中的指纹对照';

  @override
  String get nearbyPairingCodeLabel => '电脑上显示的配对码';

  @override
  String get nearbyDisconnect => '断开连接';

  @override
  String get nearbyConnect => '连接';

  @override
  String get nearbyPairAndConnect => '配对并连接';

  @override
  String get nearbyForget => '忘记此电脑';

  @override
  String get nearbySectionRemoteInput => '远程输入';

  @override
  String get nearbyProfileRow => '模式';

  @override
  String get nearbyProfileAutomatic => '由电脑自动选择';

  @override
  String get nearbyProfileSheetTitle => '电脑模式';

  @override
  String get nearbyStopAndTranscribe => '停止并转写';

  @override
  String get nearbyStartRemote => '开始远程听写';

  @override
  String get nearbyConnectToDictate => '连接电脑后即可向电脑听写';

  @override
  String nearbyConnectingTo(String name) {
    return '正在连接 $name';
  }

  @override
  String nearbyConnectedTo(String name) {
    return '已连接 $name';
  }

  @override
  String get nearbyStreaming => '正在传送麦克风音频';

  @override
  String nearbyStreamingGaps(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '正在传送，丢失 $countString 帧',
    );
    return '$_temp0';
  }

  @override
  String get nearbyRecordingSent => '录音已发送到电脑';

  @override
  String get nearbyNotConnected => '未连接';

  @override
  String get nearbyDisconnected => '电脑已断开连接';

  @override
  String get nearbySearching => '正在搜索本地网络';

  @override
  String get nearbyNoneFound => '未找到 Shinsoku 电脑';

  @override
  String nearbyDesktopsFound(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '找到 $countString 台电脑',
    );
    return '$_temp0';
  }

  @override
  String get nearbyTrustedSelected => '已选择信任的电脑';

  @override
  String get nearbyVerifyFingerprint => '请核对电脑的指纹';

  @override
  String get nearbyTrustRemoved => '已移除本机的信任';

  @override
  String get nearbyErrorPairingCodeRequired => '请输入电脑上显示的两位数配对码。';

  @override
  String get nearbyErrorFingerprintInvalid => '证书指纹无效。请输入全部 64 个十六进制字符。';

  @override
  String get nearbyErrorEndpointInvalid => '请输入有效的 wss:// 主机和端口。';

  @override
  String get nearbyErrorCertificateChanged => '电脑的证书已更改。请忘记此电脑后重新配对。';

  @override
  String get nearbyErrorCredentialMissing =>
      '电脑仍记得这台设备，但本机的凭证已丢失。请在电脑上撤销后重新配对。';

  @override
  String get nearbyErrorPairingUnavailable => '请先在电脑的设置中生成配对码，然后再连接。';

  @override
  String get nearbyErrorPairingExpired => '电脑上的配对码已过期。请生成一个新的。';

  @override
  String get nearbyErrorWrongCode => '配对码不正确。';

  @override
  String get nearbyErrorAttemptsExhausted => '配对尝试次数已用完。请在电脑上生成新的配对码。';

  @override
  String get nearbyErrorDesktopBusy => '电脑正在录音或处理音频。';

  @override
  String get nearbyErrorConnectFirst => '录音前请先连接电脑。';

  @override
  String get nearbyErrorTimeout => '电脑没有及时响应。';

  @override
  String get nearbyErrorConnectionLost => '与电脑的连接已断开。';

  @override
  String get nearbyErrorMicDenied => '需要麦克风访问权限。请在设置中允许。';

  @override
  String get nearbyErrorRecorderNotReady => '麦克风尚未就绪。请再试一次。';

  @override
  String get nearbyErrorMicStream => '麦克风意外停止。';

  @override
  String get nearbyErrorDiscovery => '无法搜索本地网络。请检查 Wi-Fi 后再试一次。';

  @override
  String get nearbyErrorUnexpectedResponse =>
      '电脑返回了意外的响应。请在两台设备上更新 Shinsoku 后再试一次。';

  @override
  String get nearbyErrorGeneric => '电脑连接出了点问题。';

  @override
  String get proName => 'Shinsoku Pro';

  @override
  String get proBadge => 'Pro';

  @override
  String get proFeatureProfilesTitle => '自定模式';

  @override
  String get proFeatureProfilesBody => '创建自己的模式，并编辑任何模式的提示词和设置。';

  @override
  String get proFeatureAutoTitle => '按 App 自动切换';

  @override
  String get proFeatureAutoBody => '输入框规则和“快捷指令”会为你正在输入的 App 选择模式。';

  @override
  String get proFeatureDesktopTitle => '电脑';

  @override
  String get proFeatureDesktopBody => '把这部 iPhone 用作电脑上 Shinsoku 的麦克风。';

  @override
  String get proNote => '一次性购买，支持家人共享。';

  @override
  String proBuyWithPrice(String price) {
    return '以 $price 解锁';
  }

  @override
  String get proBuy => '解锁 Shinsoku Pro';

  @override
  String get proPriceLoading => '正在载入价格…';

  @override
  String get proRestore => '恢复购买';

  @override
  String get proOwned => 'Shinsoku Pro 已解锁。谢谢你！';

  @override
  String get proStatusUnlocked => '已解锁';

  @override
  String get proSettingsSubtitle => '自定模式、按 App 切换、电脑';

  @override
  String get proNoticePending => '正在等待批准。购买获批后，Pro 会立即解锁。';

  @override
  String get proNoticeCancelled => '已取消购买，不会收取任何费用。';

  @override
  String get proNoticeFailed => '购买未完成。请再试一次。';

  @override
  String get proNoticeUnavailable => '目前无法使用 App Store。请稍后再试。';

  @override
  String get proNoticeRestored => '已恢复购买。Shinsoku Pro 已解锁。';

  @override
  String get proNoticeNothingToRestore => '此 Apple 账户没有 Shinsoku Pro 的购买记录。';

  @override
  String get proLockedProfileEditor =>
      '编辑模式需要 Shinsoku Pro。你仍可以在录音界面和键盘中选择这个模式。';

  @override
  String get proLockedFieldRules =>
      '输入框规则需要 Shinsoku Pro。你设置的规则会保留，解锁 Pro 后会再次生效。';

  @override
  String get proLockedUseInApps => '通过“快捷指令”切换模式需要 Shinsoku Pro。';

  @override
  String get proLockedDesktop =>
      '把这部 iPhone 用作 Mac 或 PC 上 Shinsoku 的无线麦克风：在这里说话，文字就会出现在电脑上。电脑功能属于 Shinsoku Pro。';

  @override
  String get proUnlockShort => '获取 Pro';

  @override
  String get recoveredTitle => '已恢复的听写';

  @override
  String recoveredMeta(String time, String duration) {
    return '$time · $duration';
  }

  @override
  String recoveredMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '另有 $count 条',
    );
    return '$_temp0';
  }

  @override
  String get recoveredBody => '键盘在转写完成前停止了。音频会保留在这台 iPhone 上，直到你插入或丢弃。';

  @override
  String get recoveredInsert => '插入';

  @override
  String get recoveredDiscard => '丢弃';

  @override
  String get recoveredTranscribing => '正在转写…';

  @override
  String get recoveredFailed => '转写失败。';

  @override
  String get recoveredTryAgain => '重试';

  @override
  String get recoveredInserted => '已加入草稿。可从键盘插入。';

  @override
  String get recoveredCopied => '已拷贝。';

  @override
  String get recoveredPartialInserted => '连接中断 · 部分内容已插入';

  @override
  String get recoveredPartialLatest => '连接中断 · 部分内容已是最近一次听写';

  @override
  String get recoveredAbout => '关于已恢复的听写';

  @override
  String recoveredRow(String duration) {
    return '已恢复的听写 · $duration';
  }

  @override
  String get settingsOnDeviceTitle => '在这台 iPhone 上';

  @override
  String settingsOnDeviceReady(String language) {
    return '无需 key · $language 已在这台 iPhone 上';
  }

  @override
  String settingsOnDeviceNeedsDownload(String language) {
    return '$language 需要下载一次';
  }

  @override
  String get settingsOnDeviceDownload => '下载';

  @override
  String settingsOnDeviceDownloading(String language, int percent) {
    return '正在下载 $language… $percent%';
  }

  @override
  String get settingsOnDeviceDownloadFailed => '下载失败 — 请检查网络后重试';

  @override
  String get settingsOnDeviceNeedsIos26 => '需要 iOS 26';

  @override
  String get settingsOnDeviceUnavailable => '这台 iPhone 不支持';

  @override
  String settingsOnDeviceUnsupported(String language) {
    return '这台 iPhone 不支持 $language';
  }

  @override
  String get settingsOnDeviceNoPolish => '没有百炼 key：保持原话，不做润色';

  @override
  String get settingsOnDeviceDownloadHint => '只需下载一次，由 iOS 保存；键盘也能使用';

  @override
  String get recordOfflineOnDevice => '离线 · 在这台 iPhone 上识别，不润色';

  @override
  String get settingsChineseOutputTitle => '中文输出';

  @override
  String get settingsChineseOutputAsRecognized => '按识别结果';

  @override
  String get settingsChineseOutputSimplified => '简体中文';

  @override
  String get settingsChineseOutputTaiwan => '繁体中文（台湾）';

  @override
  String get settingsChineseOutputHongKong => '繁体中文（香港）';

  @override
  String get settingsChineseOutputNote =>
      '在 App 和键盘中转换语音识别与后处理得到的中文文本。其他语言保持不变。';

  @override
  String get providerImportTitle => '设置服务';

  @override
  String get providerImportIntro => '此链接会更改以下设置：';

  @override
  String providerImportIntroFrom(String label) {
    return '“$label”会设置以下项目：';
  }

  @override
  String get providerImportKeyReplaced => 'API 密钥：已替换';

  @override
  String get providerImportFailed => '无法导入，设置未更改。';

  @override
  String get providerImportNotLoaded => '暂时无法读取设置。请解锁 iPhone 后再次打开链接。';

  @override
  String get providerImportNewer => '此链接需要更新版本的 Shinsoku。';

  @override
  String get providerImportInsecure => '此设置链接不安全：地址必须以 https:// 或 wss:// 开头。';

  @override
  String get providerImportInvalid => '此设置链接已损坏或不完整。';

  @override
  String get settingsServer => '服务器';

  @override
  String get settingsServerReset => '恢复默认';

  @override
  String get settingsPasteSetupLink => '粘贴设置链接';

  @override
  String get settingsPasteSetupLinkSubtitle => '用于聊天 App 里打不开的链接';

  @override
  String get providerPasteNone => '剪贴板里没有设置链接。';

  @override
  String get settingsServiceConfig => '服务配置';

  @override
  String get providerConfigsTitle => '服务配置';

  @override
  String get providerConfigsIntro =>
      '每个配置各自保存语音识别和后处理的 API 密钥、服务器和模型。轻点即可切换，键盘也会一起使用。';

  @override
  String get providerConfigDefaultName => '我的配置';

  @override
  String providerConfigOptions(String name) {
    return '“$name”的选项';
  }

  @override
  String get providerConfigRename => '重命名';

  @override
  String get providerConfigRenameTitle => '重命名配置';

  @override
  String get providerConfigNameLabel => '名称';

  @override
  String get providerConfigDeleteTitle => '删除配置？';

  @override
  String providerConfigDeleteMessage(String name) {
    return '“$name”及其 API 密钥将从这台 iPhone 上删除。';
  }

  @override
  String get providerConfigInUseNote => '无法删除正在使用的配置，请先切换到其他配置。';

  @override
  String providerConfigSwitched(String name) {
    return '正在使用“$name”。';
  }

  @override
  String providerConfigSwitchFailed(String name) {
    return '无法切换，仍在使用“$name”。';
  }

  @override
  String get providerConfigSaveFailed => '无法保存更改。';

  @override
  String get providerImportAddAndUse => '添加并使用';

  @override
  String get providerImportAddOnly => '仅添加';

  @override
  String get providerImportUpdate => '更新';

  @override
  String providerImportAddsConfig(String name) {
    return '将添加新配置“$name”。其他配置的密钥保持不变。链接未设置的项目会从当前配置复制。';
  }

  @override
  String providerImportUpdatesConfig(String name) {
    return '你已有来自此来源的“$name”。“更新”会替换它的设置并切换过去。其他配置的密钥保持不变。';
  }

  @override
  String providerImportAdded(String name) {
    return '已添加“$name”。可在“服务配置”中切换。';
  }
}

/// The translations for Chinese, using the Han script (`zh_Hant`).
class AppLocalizationsZhHant extends AppLocalizationsZh {
  AppLocalizationsZhHant() : super('zh_Hant');

  @override
  String get commonBack => '返回';

  @override
  String get commonCancel => '取消';

  @override
  String get commonSave => '儲存';

  @override
  String get commonDelete => '刪除';

  @override
  String get commonCopy => '拷貝';

  @override
  String get commonDone => '完成';

  @override
  String get commonClear => '清除';

  @override
  String get commonUndo => '還原';

  @override
  String get commonOpenSettings => '打開設定';

  @override
  String get tabRecord => '錄音';

  @override
  String get tabDrafts => '草稿';

  @override
  String get tabDesktop => '電腦';

  @override
  String get tabSettings => '設定';

  @override
  String get paneSwitcherLabel => '面板';

  @override
  String get recordPlaceholder => '點一下麥克風，開始說話。';

  @override
  String get recordListeningPlaceholder => '正在聆聽…';

  @override
  String get recordProcessing => '正在處理…';

  @override
  String get recordTranscriptLabel => '文字';

  @override
  String get recordCopied => '已拷貝。可從鍵盤插入，或直接貼上。';

  @override
  String get recordSavedInsert => '已儲存。可從鍵盤插入。';

  @override
  String get recordResultCopied => '已拷貝。可貼到任何地方，或從鍵盤插入。';

  @override
  String get recordStopped => '錄音已停止';

  @override
  String get recordHeardTextKept => '已辨識的內容會保留在這裡和草稿中。';

  @override
  String get recordTryAgain => '重新錄音';

  @override
  String get recordStatusReady => '可以錄音';

  @override
  String get recordStatusListening => '正在聆聽';

  @override
  String get recordStatusListeningDetail => '說完後點一下停止。';

  @override
  String get recordStatusTranscribing => '正在轉成文字';

  @override
  String get recordTranscribed => '錄音已轉成文字';

  @override
  String get recordTranscribingDetail => '正在將錄音上傳到所選的服務。';

  @override
  String get recordFailed => '錄音失敗';

  @override
  String get recordMicOffLabel => '麥克風取用已關閉';

  @override
  String get recordMicOffDetail => '請在 iOS 設定中允許取用麥克風，然後再試一次。';

  @override
  String get recordRecorderNotReady => '已允許使用麥克風，但錄音器尚未就緒。請再試一次。';

  @override
  String get recordKeyRequiredLabel => '需要設定服務';

  @override
  String get recordKeyRequiredDetail => '錄音前請先儲存 Bailian 或 Soniox 的 API 金鑰。';

  @override
  String get recordProfileLabel => '模式';

  @override
  String get recordButtonStart => '開始錄音';

  @override
  String get recordButtonStop => '停止錄音';

  @override
  String get recordButtonUnavailable => '無法錄音';

  @override
  String profileReasonLine(String name, String why) {
    return '$name · $why';
  }

  @override
  String get profileReasonManual => '由你選擇';

  @override
  String get profileReasonAutomation => '由自動化操作設定';

  @override
  String get profileReasonDefault => '預設';

  @override
  String get draftsTitle => '草稿';

  @override
  String get draftsEmpty => '錄音後，文字會顯示在這裡。';

  @override
  String get draftsToday => '今天';

  @override
  String get draftsYesterday => '昨天';

  @override
  String get draftsCopyDraft => '拷貝草稿';

  @override
  String get draftsDeleted => '草稿已刪除';

  @override
  String get draftsCopied => '草稿已拷貝到剪貼板。';

  @override
  String get draftEditorTitle => '草稿';

  @override
  String draftEditorCaptured(String time, String profile) {
    return '$time · $profile';
  }

  @override
  String get settingsTitle => '設定';

  @override
  String get settingsSectionRecognition => '語音辨識';

  @override
  String get settingsMicrophoneTitle => '麥克風取用';

  @override
  String get settingsMicrophoneAllowed => '已允許用於語音輸入';

  @override
  String get settingsMicrophoneTapToAllow => '點一下以允許取用麥克風';

  @override
  String get settingsSpeechProvider => '語音辨識服務';

  @override
  String get settingsPostProcessingTitle => '文字後處理';

  @override
  String settingsPostProcessingSubtitle(String model) {
    return '使用 $model 整理或翻譯文字';
  }

  @override
  String get settingsCloudTitle => '雲端處理';

  @override
  String get settingsCloudSaved => '服務憑證已儲存';

  @override
  String get settingsCloudNotSaved => '正式轉成文字前請先儲存服務憑證';

  @override
  String get settingsLoading => '正在載入已儲存的設定';

  @override
  String get settingsRealtimeModel => '即時模型';

  @override
  String get settingsRecognitionMode => '辨識方式';

  @override
  String get settingsModeStreaming => '串流';

  @override
  String get settingsStreamingModel => '串流 ASR 模型';

  @override
  String get settingsBatchModel => 'Qwen-ASR 批次模型';

  @override
  String get settingsBaseUrl => 'OpenAI 相容的 Base URL';

  @override
  String get settingsSectionPostProcessing => '後處理';

  @override
  String get settingsPolishProvider => '服務商';

  @override
  String get settingsPolishProviderCustom => '自訂（相容 OpenAI）';

  @override
  String get settingsPolishProviderSheetTitle => '後處理服務商';

  @override
  String get settingsPolishSameKey => '與語音辨識使用同一金鑰';

  @override
  String get settingsPolishSameKeySubtitle => '使用上方的 Bailian API 金鑰';

  @override
  String get settingsPolishModel => '模型';

  @override
  String get settingsPolishBrowse => '瀏覽模型';

  @override
  String get settingsPolishTest => '測試';

  @override
  String get settingsPolishTesting => '正在測試…';

  @override
  String settingsPolishTestOk(String model) {
    return '「$model」已回應。後處理可以使用。';
  }

  @override
  String get settingsPolishTestFailed => '測試失敗';

  @override
  String get settingsPolishBaseInvalid => '請輸入以 https:// 開頭的位址';

  @override
  String get settingsPolishBaseInsecure => '未加密的 http 只能用於區域網路中的伺服器。請使用 https。';

  @override
  String get settingsPolishBaseNoVersion => '位址中沒有版本（如 /v1）。大多數服務商都需要。';

  @override
  String get settingsPolishBaseLocal => '本地伺服器：可在 App 中使用。鍵盤無法連線，會按原話插入。';

  @override
  String settingsPolishCustomHost(String host) {
    return '你的金鑰和聽寫文字會傳送到 $host。';
  }

  @override
  String settingsPolishModelMissing(String model) {
    return '「$model」不在此服務商的列表中。請選擇其他模型。';
  }

  @override
  String settingsPolishModelFlagged(String model) {
    return '最近一次聽寫時「$model」無法使用。請選擇其他模型。';
  }

  @override
  String get polishModelsTitle => '模型';

  @override
  String get polishModelsSearch => '搜尋或輸入模型 ID';

  @override
  String polishModelsUse(String id) {
    return '使用「$id」';
  }

  @override
  String get polishModelsShowAll => '顯示全部模型';

  @override
  String polishModelsShowAllSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已隱藏 $count 個：語音、影像或嵌入模型',
    );
    return '$_temp0';
  }

  @override
  String get polishModelsRefresh => '重新整理';

  @override
  String get polishModelsLoading => '正在載入模型…';

  @override
  String polishModelsListFrom(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString 的列表';
  }

  @override
  String get polishModelsEmpty => '沒有符合的模型。仍可使用你輸入的 ID。';

  @override
  String get polishModelsErrKey => '服務商不接受此金鑰。請檢查後重新整理。';

  @override
  String get polishModelsErrNoList => '此服務商沒有模型列表。請輸入模型 ID。';

  @override
  String get polishModelsErrTimeout => '載入模型列表逾時。請再試一次。';

  @override
  String get polishModelsErrNetwork => '無法連線到服務商。請檢查網路連線。';

  @override
  String get polishModelsErrOther => '無法載入模型列表。請輸入模型 ID 或再試一次。';

  @override
  String get polishModelsReasoning => '推理';

  @override
  String polishModelsContext(int k) {
    return '${k}K 上下文';
  }

  @override
  String get settingsRealtimeUrl => '即時 WebSocket URL';

  @override
  String settingsSaveFailed(String reason) {
    return '設定未儲存。$reason';
  }

  @override
  String get settingsSectionProfiles => '模式';

  @override
  String get settingsAddProfile => '新增模式';

  @override
  String get settingsUseInApps => '在 App 中使用';

  @override
  String get settingsUseInAppsSubtitle => '打開 App 時切換模式';

  @override
  String get settingsFieldRules => '欄位規則';

  @override
  String get settingsFieldRulesSubtitle => '搜尋、網址、電子郵件、訊息';

  @override
  String get settingsSectionKeyboard => '鍵盤';

  @override
  String get settingsKeyboardSetup => '鍵盤設定';

  @override
  String get settingsKeyboardSetupSubtitle => '加入 Shinsoku 並允許完整取用';

  @override
  String get settingsRecordInKeyboard => '在鍵盤內錄音';

  @override
  String get settingsRecordInKeyboardSubtitle => '關閉後，鍵盤會打開 Shinsoku 來錄音。';

  @override
  String get settingsApiKey => 'API 金鑰';

  @override
  String get settingsShowKey => '顯示金鑰';

  @override
  String get settingsHideKey => '隱藏金鑰';

  @override
  String get keyboardSetupTitle => '鍵盤';

  @override
  String get keyboardSetupIntro => '在任何文字欄位中使用 Shinsoku。';

  @override
  String get keyboardStep1 => '打開「設定」›「一般」›「鍵盤」›「鍵盤」。';

  @override
  String get keyboardStep2 => '點一下「新增鍵盤」，然後選擇 Shinsoku。';

  @override
  String get keyboardStep3 => '點一下 Shinsoku，開啟「允許完整取用」，鍵盤才能錄音並插入你的文字。';

  @override
  String get keyboardFullAccessWhy =>
      '為什麼需要「完整取用」？為了讓你直接在鍵盤裡語音輸入，Shinsoku 使用你授予 App 的麥克風權限錄音。只在你說話時，音訊直接傳送到你選擇的語音辨識服務，文字直接傳送到你的 AI 服務（在這支 iPhone 上辨識則不連網）。不會傳送給 Potafree。沒說完的內容會保留在這支 iPhone 上，直到你插入或放棄。在設定中關閉「在鍵盤內錄音」後，鍵盤會改為開啟 App 來錄音。';

  @override
  String get useInAppsSummary =>
      '打開某個 App 時，Shinsoku 可以自動切換模式：「捷徑」負責偵測 App，Shinsoku 負責設定模式。';

  @override
  String get useInAppsWhenOpened => '打開 App 時';

  @override
  String get useInAppsWhenClosed => '關閉 App 時';

  @override
  String get useInAppsOpenStep1 => '在「捷徑」中打開「自動化操作」，點一下「新增自動化操作」。';

  @override
  String get useInAppsOpenStep2 => '選擇「App」，選取該 App，再選擇「已打開」。開啟「立即執行」。';

  @override
  String get useInAppsOpenStep3 => '加入動作「設定 Shinsoku 模式」，並選擇該 App 要用的模式。';

  @override
  String get useInAppsCloseStep1 => '為同一個 App 再加入一個自動化操作，選擇「已關閉」。開啟「立即執行」。';

  @override
  String get useInAppsCloseStep2 =>
      '加入「設定 Shinsoku 模式」並選擇你的預設模式，這樣其他 App 會回到預設模式。';

  @override
  String get useInAppsKeyboardNote =>
      '你也可以在鍵盤上點一下模式名稱來切換。切換後會一直保持，直到自動化操作再次執行。';

  @override
  String get useInAppsReadyMade =>
      '每個模式在「捷徑」App 中還有一個現成的動作，例如「將Shinsoku切換為聊天」。不需要設定。';

  @override
  String get useInAppsIosNote => '「捷徑」動作需要 iOS 16 或以上版本。';

  @override
  String get useInAppsOpenShortcuts => '打開「捷徑」';

  @override
  String get fieldRulesTitle => '欄位規則';

  @override
  String get fieldRulesSummary =>
      '在特定類型的欄位中自動使用某個模式。只在你沒有從鍵盤選擇模式、也沒有自動化操作設定模式時生效。';

  @override
  String get fieldRulesNone => '無';

  @override
  String get fieldKindSearch => '搜尋';

  @override
  String get fieldKindUrl => '網址';

  @override
  String get fieldKindEmail => '電子郵件';

  @override
  String get fieldKindMessage => '訊息';

  @override
  String get profileNewTitle => '新增模式';

  @override
  String get profileBlankTitle => '空白';

  @override
  String get profileBlankSubtitle => '從預設指令開始';

  @override
  String get profileTranslateTitle => '翻譯成…';

  @override
  String get profileTranslateSubtitle => '語音輸出為你選的語言';

  @override
  String profileTranslateToName(String language) {
    return '翻譯→$language';
  }

  @override
  String profileTranslateToDescription(String language) {
    return '把語音翻譯成$language';
  }

  @override
  String profileCopyName(String name) {
    return '$name 副本';
  }

  @override
  String get profileDuplicate => '複製模式';

  @override
  String get profileEditTitle => '編輯模式';

  @override
  String get profileNameLabel => '名稱';

  @override
  String get profilePromptLabel => '後處理提示詞';

  @override
  String get profilePromptHelper => '例如：將中文語音翻譯成自然的英文。';

  @override
  String get profileAfterText => '文字之後';

  @override
  String get profileSuffixNothing => '無';

  @override
  String get profileSuffixSpace => '空格';

  @override
  String get profileSuffixNewLine => '換行';

  @override
  String get profileAutoCommit => '自動送出';

  @override
  String get profileAutoCommitSubtitle => '直接插入，不再確認';

  @override
  String get profileDelete => '刪除模式';

  @override
  String profileDeleteConfirm(String name) {
    return '要刪除「$name」嗎？';
  }

  @override
  String get profileKeepOne => '至少要保留一個模式';

  @override
  String get profileUntitled => '未命名';

  @override
  String get profileDefaultIntent => '整理這段轉寫文字，只回傳最終文字。';

  @override
  String get profileDictationName => '聽寫';

  @override
  String get profileDictationIntent => '將口語整理成通順的書面文字';

  @override
  String get profileChatName => '聊天';

  @override
  String get profileChatIntent => '讓文字簡潔、口語化';

  @override
  String get profileReviewName => '檢查';

  @override
  String get profileReviewIntent => '保留文字，供手動檢查';

  @override
  String get profileTranslationDescription => '把說的話翻譯成英文';

  @override
  String get profileZhToEnName => '中→英';

  @override
  String get profileZhToEnIntent =>
      'Translate Chinese speech into natural English. Preserve the meaning, keep it concise, and return only the English text.';

  @override
  String get profileTranslateToEnName => '翻譯→英';

  @override
  String get profileTranslateToEnIntent =>
      'Translate the speech into natural English, whatever language it is in. Preserve the meaning, keep it concise, and return only the English text.';

  @override
  String get profileJaToEnName => '日→英';

  @override
  String get profileJaToEnIntent =>
      'Translate Japanese speech into natural English. Preserve the meaning, keep it concise, and return only the English text.';

  @override
  String get profileKoToEnName => '韓→英';

  @override
  String get profileKoToEnIntent =>
      'Translate Korean speech into natural English. Preserve the meaning, keep it concise, and return only the English text.';

  @override
  String get profileDeToEnName => '德→英';

  @override
  String get profileDeToEnIntent =>
      'Translate German speech into natural English. Preserve the meaning, keep it concise, and return only the English text.';

  @override
  String get profileEsToEnName => '西→英';

  @override
  String get profileEsToEnIntent =>
      'Translate Spanish speech into natural English. Preserve the meaning, keep it concise, and return only the English text.';

  @override
  String get profileFrToEnName => '法→英';

  @override
  String get profileFrToEnIntent =>
      'Translate French speech into natural English. Preserve the meaning, keep it concise, and return only the English text.';

  @override
  String get profilePtToEnName => '葡→英';

  @override
  String get profilePtToEnIntent =>
      'Translate Portuguese speech into natural English. Preserve the meaning, keep it concise, and return only the English text.';

  @override
  String get profileItToEnName => '義→英';

  @override
  String get profileItToEnIntent =>
      'Translate Italian speech into natural English. Preserve the meaning, keep it concise, and return only the English text.';

  @override
  String get shellAlreadyRecording => 'Shinsoku 已在錄音。';

  @override
  String shellPostProcessingEnabled(String profile) {
    return '已為「$profile」開啟文字後處理。';
  }

  @override
  String shellPostProcessingNotSaved(String reason) {
    return '後處理設定未儲存。$reason';
  }

  @override
  String shellClipboardFailed(String reason) {
    return '無法拷貝文字。$reason';
  }

  @override
  String get failureTimeout => '服務回應逾時。請檢查網路連線後再試一次。';

  @override
  String get failureNetwork => '無法連線到服務。請檢查網路後再試一次。';

  @override
  String get failureConnectionLost => '連線已中斷。請再試一次。';

  @override
  String get failureKeyMissing => '尚未儲存 API 金鑰。請在設定中新增。';

  @override
  String get failureKeyInvalid => '服務不接受你的 API 金鑰。請在設定中檢查。';

  @override
  String failureModelUnavailable(String model) {
    return '模型「$model」已無法使用。請在設定中選擇其他模型。';
  }

  @override
  String get failurePolishEndpointNotFound => '後處理伺服器找不到這個位址。請在設定中檢查基礎 URL。';

  @override
  String get failureQuota => '服務表示額度已用完或請求過多。請檢查你的帳號。';

  @override
  String failureProviderMessage(String message) {
    return '服務回覆：$message';
  }

  @override
  String get failureNothingHeard => '沒有辨識到語音。請再試一次。';

  @override
  String get failureRecording => '錄音未能完成。請再試一次。';

  @override
  String get failureMicrophone => '麥克風無法使用。請在設定中檢查麥克風取用權限。';

  @override
  String get failureGeneric => '發生問題。請再試一次。';

  @override
  String get nearbyTitle => '電腦麥克風';

  @override
  String get nearbySubtitle => '私密的區域網路連線';

  @override
  String get nearbySectionDesktop => '電腦';

  @override
  String get nearbyFindDesktops => '尋找電腦';

  @override
  String get nearbyAddManually => '手動加入電腦';

  @override
  String get nearbyEndpointLabel => 'WSS 位址';

  @override
  String get nearbyCertificateLabel => '憑證 SHA-256';

  @override
  String get nearbyAdd => '加入';

  @override
  String get nearbySectionTrust => '信任';

  @override
  String get nearbyTrustedDesktop => '已信任的電腦';

  @override
  String get nearbyCertificateFingerprint => '憑證指紋';

  @override
  String get nearbyMatchesTitle => '與電腦設定中的一致';

  @override
  String get nearbyMatchesSubtitle => '請與電腦上「設定」中的指紋對照';

  @override
  String get nearbyPairingCodeLabel => '電腦上顯示的配對碼';

  @override
  String get nearbyDisconnect => '中斷連線';

  @override
  String get nearbyConnect => '連線';

  @override
  String get nearbyPairAndConnect => '配對並連線';

  @override
  String get nearbyForget => '忘記這台電腦';

  @override
  String get nearbySectionRemoteInput => '遠端輸入';

  @override
  String get nearbyProfileRow => '模式';

  @override
  String get nearbyProfileAutomatic => '由電腦自動選擇';

  @override
  String get nearbyProfileSheetTitle => '電腦模式';

  @override
  String get nearbyStopAndTranscribe => '停止並轉成文字';

  @override
  String get nearbyStartRemote => '開始遠端聽寫';

  @override
  String get nearbyConnectToDictate => '連線電腦後即可向電腦聽寫';

  @override
  String nearbyConnectingTo(String name) {
    return '正在連線到 $name';
  }

  @override
  String nearbyConnectedTo(String name) {
    return '已連線到 $name';
  }

  @override
  String get nearbyStreaming => '正在傳送麥克風音訊';

  @override
  String nearbyStreamingGaps(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '正在傳送，遺失 $countString 個影格',
    );
    return '$_temp0';
  }

  @override
  String get nearbyRecordingSent => '錄音已傳送到電腦';

  @override
  String get nearbyNotConnected => '未連線';

  @override
  String get nearbyDisconnected => '電腦已中斷連線';

  @override
  String get nearbySearching => '正在搜尋區域網路';

  @override
  String get nearbyNoneFound => '找不到 Shinsoku 電腦';

  @override
  String nearbyDesktopsFound(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '找到 $countString 台電腦',
    );
    return '$_temp0';
  }

  @override
  String get nearbyTrustedSelected => '已選擇信任的電腦';

  @override
  String get nearbyVerifyFingerprint => '請核對電腦的指紋';

  @override
  String get nearbyTrustRemoved => '已移除本機的信任';

  @override
  String get nearbyErrorPairingCodeRequired => '請輸入電腦上顯示的兩位數配對碼。';

  @override
  String get nearbyErrorFingerprintInvalid => '憑證指紋無效。請輸入全部 64 個十六進位字元。';

  @override
  String get nearbyErrorEndpointInvalid => '請輸入有效的 wss:// 主機和連接埠。';

  @override
  String get nearbyErrorCertificateChanged => '電腦的憑證已變更。請忘記這台電腦後重新配對。';

  @override
  String get nearbyErrorCredentialMissing =>
      '電腦仍記得這部裝置，但本機的憑證已遺失。請在電腦上撤銷後重新配對。';

  @override
  String get nearbyErrorPairingUnavailable => '請先在電腦的設定中產生配對碼，然後再連線。';

  @override
  String get nearbyErrorPairingExpired => '電腦上的配對碼已過期。請產生新的配對碼。';

  @override
  String get nearbyErrorWrongCode => '配對碼不正確。';

  @override
  String get nearbyErrorAttemptsExhausted => '配對嘗試次數已用完。請在電腦上產生新的配對碼。';

  @override
  String get nearbyErrorDesktopBusy => '電腦正在錄音或處理音訊。';

  @override
  String get nearbyErrorConnectFirst => '錄音前請先連線電腦。';

  @override
  String get nearbyErrorTimeout => '電腦沒有及時回應。';

  @override
  String get nearbyErrorConnectionLost => '與電腦的連線已中斷。';

  @override
  String get nearbyErrorMicDenied => '需要麥克風取用權限。請在設定中允許。';

  @override
  String get nearbyErrorRecorderNotReady => '麥克風尚未就緒。請再試一次。';

  @override
  String get nearbyErrorMicStream => '麥克風意外停止。';

  @override
  String get nearbyErrorDiscovery => '無法搜尋區域網路。請檢查 Wi-Fi 後再試一次。';

  @override
  String get nearbyErrorUnexpectedResponse =>
      '電腦傳回了非預期的回應。請在兩部裝置上更新 Shinsoku 後再試一次。';

  @override
  String get nearbyErrorGeneric => '電腦連線發生問題。';

  @override
  String get proName => 'Shinsoku Pro';

  @override
  String get proBadge => 'Pro';

  @override
  String get proFeatureProfilesTitle => '自訂模式';

  @override
  String get proFeatureProfilesBody => '建立自己的模式，並編輯任何模式的提示詞和設定。';

  @override
  String get proFeatureAutoTitle => '依 App 自動切換';

  @override
  String get proFeatureAutoBody => '欄位規則和「捷徑」會為你正在輸入的 App 選擇模式。';

  @override
  String get proFeatureDesktopTitle => '電腦';

  @override
  String get proFeatureDesktopBody => '將這部 iPhone 當作電腦上 Shinsoku 的麥克風。';

  @override
  String get proNote => '一次性購買，支援家人共享。';

  @override
  String proBuyWithPrice(String price) {
    return '以 $price 解鎖';
  }

  @override
  String get proBuy => '解鎖 Shinsoku Pro';

  @override
  String get proPriceLoading => '正在載入價格…';

  @override
  String get proRestore => '恢復購買';

  @override
  String get proOwned => 'Shinsoku Pro 已解鎖。謝謝你！';

  @override
  String get proStatusUnlocked => '已解鎖';

  @override
  String get proSettingsSubtitle => '自訂模式、依 App 切換、電腦';

  @override
  String get proNoticePending => '正在等待核准。購買獲得核准後，Pro 就會立即解鎖。';

  @override
  String get proNoticeCancelled => '已取消購買，不會收取任何費用。';

  @override
  String get proNoticeFailed => '購買未完成。請再試一次。';

  @override
  String get proNoticeUnavailable => '目前無法使用 App Store。請稍後再試。';

  @override
  String get proNoticeRestored => '已恢復購買。Shinsoku Pro 已解鎖。';

  @override
  String get proNoticeNothingToRestore => '這個 Apple 帳號沒有 Shinsoku Pro 的購買紀錄。';

  @override
  String get proLockedProfileEditor =>
      '編輯模式需要 Shinsoku Pro。你仍可在錄音畫面和鍵盤中選擇這個模式。';

  @override
  String get proLockedFieldRules =>
      '欄位規則需要 Shinsoku Pro。你設定的規則會保留，解鎖 Pro 後會再次生效。';

  @override
  String get proLockedUseInApps => '從「捷徑」切換模式需要 Shinsoku Pro。';

  @override
  String get proLockedDesktop =>
      '將這部 iPhone 當作 Mac 或 PC 上 Shinsoku 的無線麥克風：在這裡說話，文字就會出現在電腦上。電腦功能屬於 Shinsoku Pro。';

  @override
  String get proUnlockShort => '取得 Pro';

  @override
  String get recoveredTitle => '已復原的聽寫';

  @override
  String recoveredMeta(String time, String duration) {
    return '$time · $duration';
  }

  @override
  String recoveredMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '另有 $count 則',
    );
    return '$_temp0';
  }

  @override
  String get recoveredBody => '鍵盤在轉寫完成前停止了。音訊會保留在這部 iPhone 上，直到你插入或捨棄。';

  @override
  String get recoveredInsert => '插入';

  @override
  String get recoveredDiscard => '捨棄';

  @override
  String get recoveredTranscribing => '正在轉寫…';

  @override
  String get recoveredFailed => '無法轉寫。';

  @override
  String get recoveredTryAgain => '再試一次';

  @override
  String get recoveredInserted => '已加入草稿。可從鍵盤插入。';

  @override
  String get recoveredCopied => '已拷貝。';

  @override
  String get recoveredPartialInserted => '連線中斷 · 部分內容已插入';

  @override
  String get recoveredPartialLatest => '連線中斷 · 部分內容已是最近一次聽寫';

  @override
  String get recoveredAbout => '關於已復原的聽寫';

  @override
  String recoveredRow(String duration) {
    return '已復原的聽寫 · $duration';
  }

  @override
  String get settingsOnDeviceTitle => '在這支 iPhone 上';

  @override
  String settingsOnDeviceReady(String language) {
    return '不需要 key · $language 已在這支 iPhone 上';
  }

  @override
  String settingsOnDeviceNeedsDownload(String language) {
    return '$language 需要下載一次';
  }

  @override
  String get settingsOnDeviceDownload => '下載';

  @override
  String settingsOnDeviceDownloading(String language, int percent) {
    return '正在下載 $language… $percent%';
  }

  @override
  String get settingsOnDeviceDownloadFailed => '下載失敗 — 請檢查網路後再試一次';

  @override
  String get settingsOnDeviceNeedsIos26 => '需要 iOS 26';

  @override
  String get settingsOnDeviceUnavailable => '這支 iPhone 不支援';

  @override
  String settingsOnDeviceUnsupported(String language) {
    return '這支 iPhone 不支援 $language';
  }

  @override
  String get settingsOnDeviceNoPolish => '沒有百煉 key：保持原話，不做潤飾';

  @override
  String get settingsOnDeviceDownloadHint => '只需下載一次，由 iOS 保存；鍵盤也能使用';

  @override
  String get recordOfflineOnDevice => '離線 · 在這支 iPhone 上辨識，不潤飾';

  @override
  String get settingsChineseOutputTitle => '中文輸出';

  @override
  String get settingsChineseOutputAsRecognized => '依辨識結果';

  @override
  String get settingsChineseOutputSimplified => '簡體中文';

  @override
  String get settingsChineseOutputTaiwan => '繁體中文（台灣）';

  @override
  String get settingsChineseOutputHongKong => '繁體中文（香港）';

  @override
  String get settingsChineseOutputNote =>
      '在 App 和鍵盤中轉換語音辨識與後處理得到的中文文字。其他語言保持不變。';

  @override
  String get providerImportTitle => '設定服務';

  @override
  String get providerImportIntro => '這個連結會變更以下設定：';

  @override
  String providerImportIntroFrom(String label) {
    return '「$label」會設定以下項目：';
  }

  @override
  String get providerImportKeyReplaced => 'API 金鑰：已取代';

  @override
  String get providerImportFailed => '無法匯入，設定未變更。';

  @override
  String get providerImportNotLoaded => '目前還無法讀取設定。請解鎖 iPhone 後再開啟一次連結。';

  @override
  String get providerImportNewer => '這個連結需要較新版本的 Shinsoku。';

  @override
  String get providerImportInsecure => '這個設定連結不安全：位址必須以 https:// 或 wss:// 開頭。';

  @override
  String get providerImportInvalid => '這個設定連結已損毀或不完整。';

  @override
  String get settingsServer => '伺服器';

  @override
  String get settingsServerReset => '還原為預設值';

  @override
  String get settingsPasteSetupLink => '貼上設定連結';

  @override
  String get settingsPasteSetupLinkSubtitle => '用於聊天 App 裡打不開的連結';

  @override
  String get providerPasteNone => '剪貼簿裡沒有設定連結。';

  @override
  String get settingsServiceConfig => '服務設定檔';

  @override
  String get providerConfigsTitle => '服務設定檔';

  @override
  String get providerConfigsIntro =>
      '每個設定檔各自保存語音辨識與後處理的 API 金鑰、伺服器和模型。點一下即可切換，鍵盤也會跟著使用。';

  @override
  String get providerConfigDefaultName => '我的設定檔';

  @override
  String providerConfigOptions(String name) {
    return '「$name」的選項';
  }

  @override
  String get providerConfigRename => '重新命名';

  @override
  String get providerConfigRenameTitle => '重新命名設定檔';

  @override
  String get providerConfigNameLabel => '名稱';

  @override
  String get providerConfigDeleteTitle => '要刪除設定檔嗎？';

  @override
  String providerConfigDeleteMessage(String name) {
    return '「$name」和它的 API 金鑰會從這台 iPhone 移除。';
  }

  @override
  String get providerConfigInUseNote => '無法刪除使用中的設定檔，請先切換到其他設定檔。';

  @override
  String providerConfigSwitched(String name) {
    return '現在使用「$name」。';
  }

  @override
  String providerConfigSwitchFailed(String name) {
    return '無法切換，仍在使用「$name」。';
  }

  @override
  String get providerConfigSaveFailed => '無法儲存變更。';

  @override
  String get providerImportAddAndUse => '新增並使用';

  @override
  String get providerImportAddOnly => '僅新增';

  @override
  String get providerImportUpdate => '更新';

  @override
  String providerImportAddsConfig(String name) {
    return '將新增設定檔「$name」。其他設定檔的金鑰不受影響。連結沒有指定的項目會從使用中的設定檔複製。';
  }

  @override
  String providerImportUpdatesConfig(String name) {
    return '你已經有來自此來源的「$name」。「更新」會取代它的設定並切換過去。其他設定檔的金鑰不受影響。';
  }

  @override
  String providerImportAdded(String name) {
    return '已新增「$name」。可在「服務設定檔」中切換。';
  }
}
