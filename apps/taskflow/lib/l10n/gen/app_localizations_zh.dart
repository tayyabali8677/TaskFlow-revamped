// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get appName => 'TaskFlow';

  @override
  String get destToday => '今天';

  @override
  String get destInbox => '收件箱';

  @override
  String get destTasks => '任务';

  @override
  String get destCalendar => '日历';

  @override
  String get destProjects => '项目';

  @override
  String get destHabits => '习惯';

  @override
  String get destFocus => '专注';

  @override
  String get destNotes => '笔记';

  @override
  String get destFinance => '财务';

  @override
  String get destAnalytics => '分析';

  @override
  String get destAutomations => '自动化';

  @override
  String get destSettings => '设置';

  @override
  String get navMore => '更多';

  @override
  String get navPrimaryLabel => '主导航';

  @override
  String get navCollapseSidebar => '收起侧边栏';

  @override
  String get navExpandSidebar => '展开侧边栏';

  @override
  String navInboxCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '收件箱中有 $count 个任务',
    );
    return '$_temp0';
  }

  @override
  String get navMoreSheetTitle => '更多入口';

  @override
  String get shellSearchHint => '搜索任务、笔记、项目';

  @override
  String get shellSearchClear => '清除搜索';

  @override
  String get shellNewAction => '新建';

  @override
  String get shellCaptureTitle => '快速添加';

  @override
  String get shellCaptureBody => '快速捕捉功能将在后续阶段推出。';

  @override
  String get shellCaptureClose => '关闭';

  @override
  String get todayTitle => '今天';

  @override
  String todayDate(DateTime date) {
    final intl.DateFormat dateDateFormat =
        intl.DateFormat.MMMMEEEEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String get todayOverdue => '已逾期';

  @override
  String get todayDueToday => '今天到期';

  @override
  String todayTaskCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个任务',
    );
    return '$_temp0';
  }

  @override
  String todayDueOn(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '截止 $dateString';
  }

  @override
  String get todayEmptyNewTitle => '你的一天从这里开始';

  @override
  String get todayEmptyNew => '“今天”会列出现在到期和已经逾期的任务。在上方添加任务，它就会出现在这里。';

  @override
  String get todayEmptyNothingDueTitle => '今天没有到期的任务';

  @override
  String get todayEmptyNothingDue => '今天没有到期的任务，也没有逾期的任务。设有截止日期的任务会在当天显示在这里。';

  @override
  String get todayAllDoneTitle => '今天的任务全部完成';

  @override
  String get todayAllDone => '到期的任务都已完成。';

  @override
  String get todayLoadErrorTitle => '无法加载“今天”';

  @override
  String get todayLoadError => '你的任务是安全的。请重试；如果问题持续出现，请重启 TaskFlow。';

  @override
  String get todayRetry => '重试';

  @override
  String get todayQuickAddLabel => '添加今天到期的任务';

  @override
  String get todayQuickAddHint => '添加今天到期的任务';

  @override
  String get todayQuickAddButton => '添加';

  @override
  String get todayQuickAddFailed => '无法添加任务。';

  @override
  String get todayCompleteFailed => '无法更新任务。';

  @override
  String priorityLabel(String level) {
    return '优先级：$level';
  }

  @override
  String get priorityVeryHigh => '最高';

  @override
  String get priorityHigh => '高';

  @override
  String get priorityMedium => '中';

  @override
  String get priorityLow => '低';

  @override
  String get priorityVeryLow => '最低';

  @override
  String get placeholderComingSoon => '此区域将在后续阶段推出。';

  @override
  String get settingsAboutTitle => '关于';

  @override
  String settingsVersionRow(String version) {
    return '版本 $version';
  }

  @override
  String get spikeNotifTitle => '通知检查';

  @override
  String get spikeNotifIntro =>
      '用于检查 TaskFlow 关闭时提醒是否会触发的开发者功能。先设置一个提醒，然后完全关闭应用。';

  @override
  String get spikeRequestPermission => '请求权限';

  @override
  String get spikeFireIn10s => '10 秒后提醒我';

  @override
  String get spikeFireIn2m => '2 分钟后提醒我';

  @override
  String get spikeCancelAll => '取消已安排的提醒';

  @override
  String get spikeActionOpen => '打开';

  @override
  String get spikeActionDone => '完成';

  @override
  String get spikeReminderTitle => 'TaskFlow 测试提醒';

  @override
  String get spikeReminderBody => '如果应用关闭时你能看到这条消息，说明提醒调度正常。';

  @override
  String spikePermissionResult(String result) {
    return '权限：$result';
  }

  @override
  String spikeScheduled(String time, int count) {
    return '已安排在 $time。待触发：$count。';
  }

  @override
  String spikeCancelled(int count) {
    return '已取消。待触发：$count。';
  }

  @override
  String spikeActivated(String location, String action) {
    return '从提醒打开：$location，操作：$action';
  }

  @override
  String get spikeActionNone => '无';

  @override
  String spikeError(String message) {
    return '失败：$message';
  }

  @override
  String get bootstrapErrorTitle => 'TaskFlow 无法启动';

  @override
  String get bootstrapErrorBody => '无法打开数据库，未做任何更改。请重试；如果问题持续出现，请重启设备。';

  @override
  String get routeNotFoundTitle => '找不到页面';

  @override
  String get routeUnavailableTitle => '此内容已不可用';

  @override
  String get routeUnavailableBody => '它可能已被删除，或链接已过期。';

  @override
  String get routeUnavailableGoToTasks => '前往任务';

  @override
  String get routeUnavailableGoToProjects => '前往项目';

  @override
  String routeNotFoundBody(String location) {
    return '$location 处没有页面。';
  }

  @override
  String get commonClose => '关闭';

  @override
  String get commonUnsavedTitle => '放弃更改？';

  @override
  String get commonUnsavedMessage => '你有尚未保存的更改。现在离开，这些更改将丢失。';

  @override
  String get commonUnsavedDiscard => '放弃';

  @override
  String get commonUnsavedKeepEditing => '继续编辑';

  @override
  String get commonUnsavedSave => '保存';

  @override
  String get commonLoading => '加载中';

  @override
  String get commonDismiss => '关闭';

  @override
  String get commonBackToTasks => '返回任务';

  @override
  String get commonBackToProjects => '返回项目';

  @override
  String get errorGenericTitle => '无法加载此页面';

  @override
  String get errorGenericBody => '你的数据是安全的。请重试；如果问题持续出现，请重启 TaskFlow。';

  @override
  String get errorComponentTitle => '此部分无法加载';

  @override
  String get errorRetry => '重试';

  @override
  String get errorRetrying => '正在重试';

  @override
  String get errorGoBack => '返回';

  @override
  String get errorWriteFailed => '无法保存该更改，已恢复原状。';

  @override
  String get undoAction => '撤销';

  @override
  String get undoDone => '已撤销。';

  @override
  String get undoChanged => '该项目之后已被修改，因此跳过了撤销。';

  @override
  String get undoExpired => '已无法撤销。';

  @override
  String get undoTagNameTaken => '现在已存在同名标签，因此跳过了撤销。';

  @override
  String get undoFailed => '无法撤销该更改。';

  @override
  String get recurrenceTitle => '重复任务';

  @override
  String get remindersChannelName => '提醒';

  @override
  String get remindersChannelDescription => '任务和习惯提醒';

  @override
  String get settingsAppearanceTitle => '外观';

  @override
  String get settingsDataTitle => '数据与备份';

  @override
  String get settingsDataRowTitle => '备份与导入';

  @override
  String get settingsDataRowBody => '备份、恢复，并从旧版应用导入数据。';

  @override
  String get settingsDataRowBackupFailed => '上次自动备份未完成。打开查看详情。';

  @override
  String get dataBackupBackToSettings => '返回设置';

  @override
  String get dataBackupTitle => '数据与备份';

  @override
  String get backupSectionTitle => '备份';

  @override
  String backupLocation(String path) {
    return '备份保存在本设备的 $path 中。';
  }

  @override
  String backupKeepNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'TaskFlow 保留最新的 $count 份备份。',
    );
    return '$_temp0';
  }

  @override
  String backupLastBackup(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '上次备份：$dateString';
  }

  @override
  String get backupNever => '尚无备份。';

  @override
  String backupNoticeAge(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days 天',
    );
    return '上次备份是在 $_temp0前。';
  }

  @override
  String backupNoticeAgeLocal(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days 天',
    );
    return '上次备份是在 $_temp0前。你的数据只在这台设备上。';
  }

  @override
  String get backupNoticeNeverLocal => '尚无备份。你的数据只在这台设备上。';

  @override
  String get backupNoticeLater => '以后再说';

  @override
  String backupAutoLabel(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days 天',
    );
    return '每 $_temp0自动备份';
  }

  @override
  String backupAutoFailed(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString 的自动备份未完成。TaskFlow 明天会再试一次。';
  }

  @override
  String get backupNowButton => '立即备份';

  @override
  String get backupExportButton => '导出到文件';

  @override
  String get backupRestoreFileButton => '从文件恢复';

  @override
  String get backupBusyBackingUp => '正在备份';

  @override
  String get backupBusyExporting => '正在准备导出';

  @override
  String get backupBusyRestoring => '正在恢复。请勿关闭应用。';

  @override
  String get backupListTitle => '本设备上的备份';

  @override
  String get backupEmptyTitle => '尚无备份';

  @override
  String get backupEmptyBody => '立即备份即可创建第一份备份。';

  @override
  String backupEntryWhen(DateTime date, DateTime time) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return '$dateString $timeString';
  }

  @override
  String get backupVerified => '已验证';

  @override
  String get backupDamaged => '已损坏';

  @override
  String get backupRestoreButton => '恢复';

  @override
  String get backupRestoreDamagedReason => '此备份已损坏，无法恢复。';

  @override
  String get backupLoadError => '无法读取备份列表。';

  @override
  String sizeBytes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 字节',
    );
    return '$_temp0';
  }

  @override
  String sizeKilobytes(String value) {
    return '$value KB';
  }

  @override
  String sizeMegabytes(String value) {
    return '$value MB';
  }

  @override
  String get noticeBackedUp => '备份已保存。';

  @override
  String get noticeBackupFailed => '无法保存备份。你的数据未改变。';

  @override
  String get noticeExported => '备份已导出。';

  @override
  String get noticeExportFailed => '无法保存文件。请选择其他位置后重试。';

  @override
  String noticeRestored(int count, DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 条记录',
    );
    return '已从 $dateString 的备份中恢复 $_temp0。';
  }

  @override
  String get noticeRestoreFailed => '恢复未完成。你的数据未被更改。';

  @override
  String get noticeSafetyFailed => '恢复已停止：无法先为当前数据创建备份。你的数据未被更改。';

  @override
  String get noticeOpenFailed => '无法打开该文件。';

  @override
  String get noticeFileTooLarge => '该文件太大，不可能是 TaskFlow 备份。未做任何更改。';

  @override
  String get backupRejectCorrupt => '此文件已损坏，无法读取。';

  @override
  String get backupRejectNotABackup => '这不是 TaskFlow 备份文件。';

  @override
  String get backupRejectNewer => '此备份由更新版本的 TaskFlow 创建。请更新应用后再恢复。';

  @override
  String get backupRejectChecksum => '此备份未通过完整性校验。文件已损坏或被修改过。';

  @override
  String get backupRejectInconsistent => '此备份与当前版本的 TaskFlow 不兼容。';

  @override
  String get backupRejectRejected => '无法应用此备份。';

  @override
  String backupRejectedNothingChanged(String reason) {
    return '$reason未做任何更改。';
  }

  @override
  String get restoreDialogTitle => '替换本设备上的所有数据？';

  @override
  String restoreDialogBody(DateTime date, int count) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 条记录',
    );
    return '本设备上 TaskFlow 中的所有内容都将替换为 $dateString 的备份，其中包含 $_temp0。此后你添加或更改的内容都将丢失。';
  }

  @override
  String get restoreDialogSafety =>
      '在替换任何内容之前，TaskFlow 会自动保存一份当前数据的备份，以便你可以回退。';

  @override
  String restoreDialogTypePrompt(String word) {
    return '输入“$word”以确认';
  }

  @override
  String get restoreConfirmWord => '恢复';

  @override
  String get restoreDialogDisabledReason => '输入上方的文字后才能启用此按钮。';

  @override
  String get restoreDialogConfirm => '替换所有数据';

  @override
  String get dialogCancel => '取消';

  @override
  String get importSectionTitle => '从旧版 TaskFlow 导入';

  @override
  String get importIntro => '选择旧版应用的导出文件。保存之前，你会清楚看到将发生哪些更改。';

  @override
  String get importChooseButton => '选择文件';

  @override
  String get importPickerTitle => '选择 TaskFlow 导出文件';

  @override
  String get importReading => '正在读取文件';

  @override
  String get importErrNotJson => '此文件不是 TaskFlow 导出文件：无法按 JSON 读取。';

  @override
  String get importErrNotGzip => '此文件看起来是压缩文件，但无法解压。它可能已损坏。';

  @override
  String get importErrNotAnObject => '此文件不是 TaskFlow 导出文件：其中没有数据对象。';

  @override
  String get importErrMissingVersion => '此文件没有导出版本号，因此不是 TaskFlow 导出文件。';

  @override
  String get importErrUnsupportedVersion => '此导出文件的版本无法被本应用读取。请从旧版应用重新导出。';

  @override
  String get importErrMissingTasks => '此文件没有任务部分，因此不是完整的 TaskFlow 导出文件。';

  @override
  String get importErrWrongCollectionType => '此文件中有一部分结构不正确。文件可能已损坏。';

  @override
  String get importErrTooLarge => '此文件远大于任何 TaskFlow 导出文件，因此未打开。';

  @override
  String get importErrUnknown => '无法打开该文件。';

  @override
  String get importErrNothingChanged => '未做任何更改。';

  @override
  String get importRunFailedTitle => '无法开始导入';

  @override
  String get importRunFailedBody =>
      '未保存任何内容，你的数据未改变。请重试；如果问题持续出现，请重启 TaskFlow。';

  @override
  String get importChooseAnother => '选择其他文件';

  @override
  String get importCheckingTitle => '正在检查将发生的更改';

  @override
  String get importCancel => '取消';

  @override
  String get importPhasePlanning => '正在读取记录';

  @override
  String get importPhaseArchiving => '正在保留文件副本';

  @override
  String get importPhaseWriting => '正在保存记录';

  @override
  String get importPhaseReconciling => '正在核对账户余额';

  @override
  String get importPhaseCommitting => '正在完成';

  @override
  String importProgressCount(int done, int total) {
    return '$done / $total';
  }

  @override
  String get importReviewTitle => '可以导入';

  @override
  String importFileLine(String name, String size) {
    return '$name，$size';
  }

  @override
  String importExportedOn(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '导出于 $dateString';
  }

  @override
  String importExportVersion(int version) {
    return '导出版本 $version';
  }

  @override
  String importReadCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '文件中有 $count 条记录',
    );
    return '$_temp0';
  }

  @override
  String importDeferred(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '有 $count 条记录',
    );
    return '$_temp0属于后续阶段推出的功能。它们保留在你的原始文件中，暂不导入。';
  }

  @override
  String get importChangesTitle => '将发生的更改';

  @override
  String get importRecordsTitle => '记录';

  @override
  String importCountNew(int count) {
    return '新增 $count';
  }

  @override
  String importCountUpdated(int count) {
    return '更新 $count';
  }

  @override
  String importCountUnchanged(int count) {
    return '未变 $count';
  }

  @override
  String importCountSkipped(int count) {
    return '跳过 $count';
  }

  @override
  String importWarningsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 条警告',
      zero: '无警告',
    );
    return '$_temp0';
  }

  @override
  String importWarningsMore(int count) {
    return '另有 $count 条，详见已保存的报告';
  }

  @override
  String importMissingFromFile(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '之前导入的 $count 条记录不在此文件中，将予以保留。',
    );
    return '$_temp0';
  }

  @override
  String get importAllUnchangedTitle => '所有内容都已导入';

  @override
  String importAllUnchangedBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '此文件中的 $count 条记录',
    );
    return '$_temp0都已在 TaskFlow 中且未变化，没有可导入的内容。';
  }

  @override
  String get importNothingNewTitle => '没有可导入的新内容';

  @override
  String get importNothingNewBody =>
      '此文件中的每条记录都已在 TaskFlow 中，或已在这里被删除或修改，因此不会处理。';

  @override
  String get importConfirmButton => '导入';

  @override
  String get importDoneButton => '完成';

  @override
  String get importConfirmTitle => '导入到 TaskFlow？';

  @override
  String importConfirmBody(int created, int updated) {
    String _temp0 = intl.Intl.pluralLogic(
      created,
      locale: localeName,
      other: '$created 条新记录',
    );
    String _temp1 = intl.Intl.pluralLogic(
      updated,
      locale: localeName,
      other: '$updated 条更新的记录',
    );
    return '将保存 $_temp0和 $_temp1。你现有的数据会保留。如果出现任何问题，则不会保存任何内容。';
  }

  @override
  String get importRunningTitle => '正在导入';

  @override
  String get importResultDoneTitle => '导入完成';

  @override
  String get importResultDoneBody => '你的数据已保存。';

  @override
  String get importResultFailedTitle => '导入失败';

  @override
  String get importResultFailedBody => '未保存任何内容，你的数据未改变。';

  @override
  String get importResultCancelledTitle => '导入已取消';

  @override
  String get importResultCancelledBody => '未保存任何内容，你的数据未改变。';

  @override
  String get importBlockedTitle => '导入已停止：余额不一致';

  @override
  String importBlockedBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '有 $count 个账户的余额',
    );
    return '$_temp0与旧版应用不一致。未保存任何内容。';
  }

  @override
  String get importBlockedHelp =>
      '通常是因为旧版应用中的某条记录无法被精确导入，例如金额带有不足一分的小数。请关闭此窗口并在旧版应用中修正；如果你了解其中的差异，也可以继续导入。';

  @override
  String get importBlockedClose => '关闭';

  @override
  String get importOverrideButton => '仍然导入';

  @override
  String get importOverrideTitle => '余额不一致，仍要导入？';

  @override
  String get importOverrideBody =>
      '导入后，标记为不一致的余额将与旧版应用不同。它们会按现状保存，报告中会记录这是你的选择。不建议这样做。';

  @override
  String get importOverrideAck => '我了解余额将与旧版应用不一致';

  @override
  String get importOverrideDisabledReason => '勾选上方的复选框后才能启用此按钮。';

  @override
  String get importOverrideConfirm => '仍然导入';

  @override
  String get reconTitle => '账户余额';

  @override
  String reconAccountFallback(int number) {
    return '账户 $number';
  }

  @override
  String get reconStatusMatch => '与旧版应用一致';

  @override
  String get reconStatusDrift => '一致，但旧版应用保存的余额有误';

  @override
  String get reconStatusMismatch => '与旧版应用不一致';

  @override
  String get reconStatusMismatchRounding => '不一致：存在舍入差异';

  @override
  String reconDetail(String tf, String old) {
    return 'TaskFlow 为 $tf。旧版应用的记录合计为 $old。';
  }

  @override
  String reconDetailDrift(String tf, String stored, String old) {
    return 'TaskFlow 为 $tf。旧版应用显示为 $stored，但其自身记录合计为 $old。';
  }

  @override
  String get reconUnknown => '无法计算的金额';

  @override
  String reconSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '此账户有 $count 条记录无法导入。',
    );
    return '$_temp0';
  }

  @override
  String get reportSaveJson => '保存报告（JSON）';

  @override
  String get reportSaveText => '保存报告（文本）';

  @override
  String get reportSavePickerTitle => '保存导入报告';

  @override
  String get reportSaved => '报告已保存。';

  @override
  String get reportSaveFailed => '无法保存报告。';

  @override
  String get tableAreas => '领域';

  @override
  String get tableProjects => '项目';

  @override
  String get tableTasks => '任务';

  @override
  String get tableSubtasks => '子任务';

  @override
  String get tableTags => '标签';

  @override
  String get tableTaskTags => '标签关联';

  @override
  String get tableRecurrenceRules => '重复规则';

  @override
  String get tableRecurrenceOverrides => '重复例外';

  @override
  String get tableHabits => '习惯';

  @override
  String get tableHabitCompletions => '习惯打卡';

  @override
  String get tableHabitSkips => '习惯跳过';

  @override
  String get tableAccounts => '账户';

  @override
  String get tableFinanceCategories => '财务分类';

  @override
  String get tableTransactions => '交易';

  @override
  String get tableTransfers => '转账';

  @override
  String get tasklistTitle => '任务';

  @override
  String get tasklistTabsLabel => '智能视图';

  @override
  String get tasklistTabAll => '全部';

  @override
  String get tasklistTabInbox => '收件箱';

  @override
  String get tasklistTabToday => '今天';

  @override
  String get tasklistTabUpcoming => '即将到来';

  @override
  String get tasklistTabAnytime => '随时';

  @override
  String get tasklistTabSomeday => '将来';

  @override
  String get tasklistSearchHint => '搜索任务';

  @override
  String get tasklistSearchLabel => '在此视图中搜索任务';

  @override
  String get tasklistSearchClear => '清除搜索';

  @override
  String get tasklistFilterProject => '项目';

  @override
  String get tasklistFilterTag => '标签';

  @override
  String get tasklistFilterPriority => '优先级';

  @override
  String get tasklistFilterStatus => '状态';

  @override
  String tasklistFilterProjectActive(String name) {
    return '项目：$name';
  }

  @override
  String tasklistFilterTagActive(String name) {
    return '标签：$name';
  }

  @override
  String tasklistFilterPriorityActive(String names) {
    return '优先级：$names';
  }

  @override
  String tasklistFilterStatusActive(String names) {
    return '状态：$names';
  }

  @override
  String tasklistFilterRemove(String filter) {
    return '移除“$filter”筛选';
  }

  @override
  String get tasklistFilterClearAll => '清除筛选';

  @override
  String get tasklistFilters => '筛选';

  @override
  String tasklistFiltersCount(int count) {
    return '筛选（$count）';
  }

  @override
  String get tasklistMoreMenu => '更多任务选项';

  @override
  String get tasklistNoProject => '无项目';

  @override
  String get tasklistNoTag => '无标签';

  @override
  String get tasklistPickerSearch => '搜索';

  @override
  String get tasklistPickerSearchLabel => '搜索列表';

  @override
  String get tasklistPickerNoResults => '没有匹配的结果。';

  @override
  String get tasklistPickerEmpty => '暂时没有可选项。';

  @override
  String get tasklistPickerDone => '完成';

  @override
  String get tasklistPickProjectLabel => '选择项目';

  @override
  String get tasklistPickTag => '选择标签';

  @override
  String get tasklistPickPriority => '选择优先级';

  @override
  String get tasklistPickStatus => '选择状态';

  @override
  String get tasklistStatusCompleted => '已完成';

  @override
  String get tasklistStatusInProgress => '进行中';

  @override
  String get tasklistStatusPending => '待处理';

  @override
  String get tasklistStatusNotStarted => '未开始';

  @override
  String get tasklistStatusOnHold => '搁置';

  @override
  String get tasklistStatusCancelled => '已取消';

  @override
  String tasklistSortBy(String name) {
    return '排序：$name';
  }

  @override
  String get tasklistSortMenu => '排序方式';

  @override
  String get tasklistSortManual => '手动';

  @override
  String get tasklistSortDue => '截止日期';

  @override
  String get tasklistSortPriority => '优先级';

  @override
  String get tasklistSortTitle => '标题';

  @override
  String get tasklistSortEdited => '最近编辑';

  @override
  String tasklistGroupBy(String name) {
    return '分组：$name';
  }

  @override
  String get tasklistGroupMenu => '分组方式';

  @override
  String get tasklistGroupNone => '无';

  @override
  String get tasklistGroupDue => '截止日期';

  @override
  String get tasklistGroupProject => '项目';

  @override
  String get tasklistGroupPriority => '优先级';

  @override
  String get tasklistGroupTag => '标签';

  @override
  String get tasklistGroupOverdue => '已逾期';

  @override
  String get tasklistGroupToday => '今天';

  @override
  String get tasklistGroupTomorrow => '明天';

  @override
  String get tasklistGroupThisWeek => '本周';

  @override
  String get tasklistGroupLater => '以后';

  @override
  String get tasklistGroupNoDate => '无日期';

  @override
  String tasklistCollapseGroup(String name) {
    return '折叠 $name';
  }

  @override
  String tasklistExpandGroup(String name) {
    return '展开 $name';
  }

  @override
  String get tasklistDensityCompact => '使用紧凑行距';

  @override
  String get tasklistDensityComfortable => '使用舒适行距';

  @override
  String get tasklistAddLabel => '添加任务';

  @override
  String get tasklistAddButton => '添加';

  @override
  String get tasklistAddFailed => '无法添加任务。';

  @override
  String get tasklistAddHint => '添加任务到收件箱';

  @override
  String get tasklistAddHintToday => '添加今天到期的任务';

  @override
  String get tasklistAddHintUpcoming => '添加明天到期的任务';

  @override
  String get tasklistAddHintAnytime => '添加以后做的任务';

  @override
  String get tasklistAddHintSomeday => '添加将来再做的任务';

  @override
  String get tasklistAddHintInbox => '添加任务到收件箱';

  @override
  String get tasklistDueToday => '今天';

  @override
  String get tasklistDueTomorrow => '明天';

  @override
  String tasklistDueInDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 天后',
    );
    return '$_temp0';
  }

  @override
  String tasklistDueOverdue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已逾期 $count 天',
    );
    return '$_temp0';
  }

  @override
  String tasklistEstimateH(int hours) {
    return '$hours 小时';
  }

  @override
  String tasklistEstimateM(int minutes) {
    return '$minutes 分钟';
  }

  @override
  String tasklistEstimateHM(int hours, int minutes) {
    return '$hours 小时 $minutes 分钟';
  }

  @override
  String tasklistMoreTags(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '另有 $count 个标签',
    );
    return '$_temp0';
  }

  @override
  String tasklistSubtasksDone(int done, int total) {
    return '已完成 $done/$total 个子任务';
  }

  @override
  String get tasklistPinned => '已置顶';

  @override
  String get tasklistCompleted => '已完成';

  @override
  String tasklistCompleteLabel(String title) {
    return '完成 $title';
  }

  @override
  String tasklistReopenLabel(String title) {
    return '重新打开 $title';
  }

  @override
  String tasklistSelectLabel(String title) {
    return '选择 $title';
  }

  @override
  String tasklistDragHandle(String title) {
    return '拖动以重新排序 $title';
  }

  @override
  String get tasklistMore => '更多操作';

  @override
  String get tasklistRowMenu => '任务操作';

  @override
  String get tasklistActionOpen => '打开';

  @override
  String get tasklistActionComplete => '完成';

  @override
  String get tasklistActionReopen => '重新打开';

  @override
  String get tasklistActionDue => '设置截止日期';

  @override
  String get tasklistActionPriority => '设置优先级';

  @override
  String get tasklistActionProject => '移到项目';

  @override
  String get tasklistActionTag => '添加标签';

  @override
  String get tasklistActionPin => '置顶';

  @override
  String get tasklistActionUnpin => '取消置顶';

  @override
  String get tasklistActionSomeday => '移到“将来”';

  @override
  String get tasklistActionUnSomeday => '移出“将来”';

  @override
  String get tasklistActionDuplicate => '复制';

  @override
  String get tasklistActionMoveUp => '上移';

  @override
  String get tasklistActionMoveDown => '下移';

  @override
  String get tasklistActionSelect => '选择';

  @override
  String get tasklistActionDelete => '删除';

  @override
  String get tasklistMoveUnavailable => '同一项目中没有可以越过的任务。';

  @override
  String get tasklistCompletedToast => '任务已完成。';

  @override
  String get tasklistReopenedToast => '任务已重新打开。';

  @override
  String get tasklistPinnedToast => '任务已置顶。';

  @override
  String get tasklistUnpinned => '已取消置顶。';

  @override
  String get tasklistDuplicated => '任务已复制。';

  @override
  String tasklistDueSet(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已更新 $count 个任务的截止日期。',
    );
    return '$_temp0';
  }

  @override
  String tasklistPrioritySet(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已更新 $count 个任务的优先级。',
    );
    return '$_temp0';
  }

  @override
  String tasklistProjectSet(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已更新 $count 个任务的项目。',
    );
    return '$_temp0';
  }

  @override
  String tasklistSomedaySet(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已将 $count 个任务移到“将来”。',
    );
    return '$_temp0';
  }

  @override
  String tasklistSomedayCleared(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已将 $count 个任务移出“将来”。',
    );
    return '$_temp0';
  }

  @override
  String tasklistBulkCompleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已完成 $count 个任务。',
    );
    return '$_temp0';
  }

  @override
  String tasklistTagAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已为 $count 个任务添加标签。',
    );
    return '$_temp0';
  }

  @override
  String tasklistTagRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已为 $count 个任务移除标签。',
    );
    return '$_temp0';
  }

  @override
  String tasklistDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已删除 $count 个任务。',
    );
    return '$_temp0';
  }

  @override
  String tasklistSelectedCount(int count) {
    return '已选择 $count 项';
  }

  @override
  String get tasklistSelectionClear => '清除选择';

  @override
  String get tasklistSelectMenu => '选择';

  @override
  String get tasklistSelectAll => '选择所有已显示项';

  @override
  String get tasklistSelectInvert => '反选';

  @override
  String get tasklistSelectNone => '全部不选';

  @override
  String get tasklistBulkMore => '更多批量操作';

  @override
  String get tasklistBulkComplete => '完成';

  @override
  String get tasklistBulkDue => '截止日期';

  @override
  String get tasklistBulkPriority => '优先级';

  @override
  String get tasklistBulkProject => '项目';

  @override
  String get tasklistBulkAddTag => '添加标签';

  @override
  String get tasklistBulkRemoveTag => '移除标签';

  @override
  String get tasklistBulkSomeday => '将来';

  @override
  String get tasklistBulkDelete => '删除';

  @override
  String tasklistBulkPartial(int updated, int total, int failed) {
    return '已更新 $updated/$total，失败 $failed';
  }

  @override
  String get tasklistCancel => '取消';

  @override
  String get tasklistDeleteConfirm => '删除';

  @override
  String tasklistDeleteTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '删除 $count 个任务？',
    );
    return '$_temp0';
  }

  @override
  String tasklistDeleteMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '这些任务及其相关内容将被删除。短时间内你可以撤销。',
    );
    return '$_temp0';
  }

  @override
  String get tasklistDeleteTasks => '任务';

  @override
  String get tasklistDeleteSubtasks => '子任务';

  @override
  String get tasklistDeleteTagLinks => '标签关联';

  @override
  String get tasklistDeleteRules => '重复规则';

  @override
  String tasklistFailTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个任务未更改',
    );
    return '$_temp0';
  }

  @override
  String get tasklistFailAllOrNothing => '无法保存更改，因此所有任务都未更改。';

  @override
  String tasklistFailSummary(int updated, int total, int failed) {
    return '已更新 $updated/$total，失败 $failed。';
  }

  @override
  String tasklistFailRow(String title, String reason) {
    return '$title：$reason';
  }

  @override
  String get tasklistFailNotFound => '它已不存在';

  @override
  String get tasklistFailProject => '项目已不存在';

  @override
  String get tasklistFailRolledBack => '更改已回滚';

  @override
  String get tasklistFailUnknownTask => '未知任务';

  @override
  String tasklistFailMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '另有 $count 个',
    );
    return '$_temp0';
  }

  @override
  String get tasklistEmptyFirstTitle => '还没有任务';

  @override
  String get tasklistEmptyFirst => '在上方添加你的第一个任务，或按 Ctrl+N 快速捕捉。';

  @override
  String get tasklistEmptyFirstTouch => '在上方添加你的第一个任务，或点按捕捉按钮。';

  @override
  String get tasklistEmptyFirstAction => '捕捉任务';

  @override
  String get tasklistEmptyNoResultsTitle => '没有匹配的任务';

  @override
  String get tasklistEmptyNoResults => '此视图中没有符合搜索和筛选条件的内容。';

  @override
  String tasklistEmptyHidden(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '有 $count 个任务被你的筛选条件隐藏。',
    );
    return '$_temp0';
  }

  @override
  String get tasklistEmptyTodayDoneTitle => '今天的任务全部完成';

  @override
  String get tasklistEmptyTodayDone => '到期的任务都已完成。';

  @override
  String get tasklistEmptyTodayTitle => '今天没有到期的任务';

  @override
  String get tasklistEmptyToday => '今天没有到期的任务，也没有逾期的任务。';

  @override
  String get tasklistEmptyInboxTitle => '收件箱已清空';

  @override
  String get tasklistEmptyInbox => '你添加的没有日期或项目的任务会出现在这里。';

  @override
  String get tasklistEmptyUpcomingTitle => '没有即将到来的任务';

  @override
  String get tasklistEmptyUpcoming => '未来 30 天内到期的任务会出现在这里。';

  @override
  String get tasklistEmptyAnytimeTitle => '没有以后要做的任务';

  @override
  String get tasklistEmptyAnytime => '没有临近截止日期的任务会出现在这里。';

  @override
  String get tasklistEmptySomedayTitle => '没有搁置的任务';

  @override
  String get tasklistEmptySomeday => '移到“将来”的任务会在这里静静等候，没有压力。';

  @override
  String get tasklistEmptyAllTitle => '没有未完成的任务';

  @override
  String get tasklistEmptyAll => '你的所有任务都已完成。';

  @override
  String get tasklistDatePrevMonth => '上个月';

  @override
  String get tasklistDateNextMonth => '下个月';

  @override
  String get tasklistDateToday => '今天';

  @override
  String get tasklistDateTomorrow => '明天';

  @override
  String get tasklistDateNextWeek => '下周';

  @override
  String get tasklistDateWeekend => '周末';

  @override
  String get tasklistDateNone => '无日期';

  @override
  String get tasklistDateHasTasks => '有任务';

  @override
  String get tasklistDateTodayMarker => '今天';

  @override
  String get tasklistDatePickerLabel => '选择日期';

  @override
  String tasklistSelectedOfVisible(int count, int visible) {
    return '已选择 $count 项，共显示 $visible 项';
  }

  @override
  String tasklistUndoPartial(int reverted, int skipped, String titles) {
    return '已还原 $reverted 项，跳过 $skipped 项：$titles';
  }

  @override
  String tasklistUndoSkippedTitles(String titles, int count) {
    return '$titles，以及另外 $count 项';
  }

  @override
  String get legacyExportTitle => '导出到旧版应用';

  @override
  String get legacyExportIntro =>
      '将你的任务、子任务、项目、领域和重复任务按旧版 TaskFlow 网页应用的格式写出，以便在旧版中打开。';

  @override
  String get legacyExportMergeWarning =>
      '在旧版应用中请选择“合并”，千万不要选“替换”。“替换”会先删除旧版应用中的所有内容，包括此文件不含的数据（习惯、笔记、财务等）。';

  @override
  String get legacyExportLimits =>
      '“合并”只会新增和更新。你在这里删除的内容仍会保留在旧版应用中。带有结束日期或次数的重复任务在旧版中会一直重复，因为旧版应用没有结束条件。';

  @override
  String get legacyExportButton => '导出到旧版应用';

  @override
  String get legacyExportGzipButton => '导出为压缩文件（.gz）';

  @override
  String get legacyExportWorking => '正在准备导出';

  @override
  String get legacyExportWorkingCaption => '正在读取你的任务。不会做任何更改。';

  @override
  String legacyExportSaved(
      int tasks, int subtasks, int repeating, int organisation) {
    return '已保存 $tasks 个任务、$subtasks 个子任务、$repeating 个重复任务，以及 $organisation 个项目和领域。请在旧版应用中用“合并”导入此文件。';
  }

  @override
  String legacyExportEndConditions(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '有 $count 个重复任务的结束条件无法保留在旧版应用中。',
    );
    return '$_temp0';
  }

  @override
  String get legacyExportFailed => '无法保存导出文件。你的数据未改变。';

  @override
  String get legacyExportConfirmTitle => '导出到旧版应用？';

  @override
  String get legacyExportConfirmBody =>
      '在旧版应用中请选择“合并”，千万不要选“替换”。“替换”会删除旧版应用中此文件不含的所有内容（习惯、财务、笔记等）。';

  @override
  String get legacyExportConfirmFileName => '文件名中包含 MERGE-ONLY 作为提醒。';

  @override
  String legacyExportConfirmLast(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '上次导出到旧版应用：$dateString。';
  }

  @override
  String get legacyExportConfirmNever => '你尚未在本设备上导出到旧版应用。';

  @override
  String get legacyExportConfirmButton => '导出，我会选择“合并”';

  @override
  String get legacyExportCancel => '取消导出';

  @override
  String legacyExportSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已跳过 $count 行，因为它们会覆盖旧版应用中的字段。',
    );
    return '$_temp0';
  }

  @override
  String get reminderNotificationBody => '提醒';

  @override
  String get reminderActionDone => '标记完成';

  @override
  String get reminderActionSnooze => '推迟 10 分钟';

  @override
  String get taskFormTitleNew => '新建任务';

  @override
  String get taskFormTitleEdit => '编辑任务';

  @override
  String get taskFormGoneTitle => '此任务已不存在';

  @override
  String get taskFormGoneBody => '它可能已被删除。未做任何更改。';

  @override
  String get taskFormFieldTitle => '标题';

  @override
  String get taskFormFieldNotes => '笔记';

  @override
  String get taskFormFieldProject => '项目';

  @override
  String get taskFormFieldTags => '标签';

  @override
  String get taskFormFieldStatus => '状态';

  @override
  String get taskFormFieldPriority => '优先级';

  @override
  String get taskFormFieldDueDate => '截止日期';

  @override
  String get taskFormFieldDueTime => '截止时间';

  @override
  String get taskFormFieldStartDate => '开始日期';

  @override
  String get taskFormFieldEstimate => '预计时长';

  @override
  String get taskFormFieldReminders => '提醒';

  @override
  String get taskFormFieldRepeat => '重复';

  @override
  String get taskFormFieldSubtasks => '子任务';

  @override
  String get taskFormRequired => '必填';

  @override
  String get taskFormTitleHint => '要做什么？';

  @override
  String get taskFormNotesHint => '添加笔记';

  @override
  String get taskFormProjectHint => '无项目';

  @override
  String get taskFormTagsHint => '添加标签';

  @override
  String get taskFormDateHint => '无日期';

  @override
  String get taskFormTimeHint => '无时间';

  @override
  String get taskFormEstimateHint => '例如 1h 30m';

  @override
  String get taskFormStatusNotStarted => '未开始';

  @override
  String get taskFormStatusInProgress => '进行中';

  @override
  String get taskFormStatusPending => '待处理';

  @override
  String get taskFormStatusOnHold => '搁置';

  @override
  String get taskFormStatusCompleted => '已完成';

  @override
  String get taskFormStatusCancelled => '已取消';

  @override
  String get taskFormErrTitleBlank => '请为任务填写标题。';

  @override
  String taskFormErrTitleTooLong(int max) {
    return '标题最多 $max 个字符。';
  }

  @override
  String get taskFormErrDueBeforeStart => '截止日期早于开始日期。';

  @override
  String get taskFormErrEstimateTooLong => '预计时长最长 7 天。';

  @override
  String get taskFormErrEstimateInvalid => '请输入如 45m 或 1h 30m 的时间。';

  @override
  String taskFormErrSubtaskTooLong(int max) {
    return '子任务标题最多 $max 个字符。';
  }

  @override
  String get taskFormErrReminderNeedsDue => '请为此提醒设置截止日期。';

  @override
  String get taskFormErrReminderIncomplete => '请选择日期和时间。';

  @override
  String get taskFormDueTimeNeedsDate => '请先设置截止日期。';

  @override
  String get taskFormSave => '保存';

  @override
  String get taskFormSaveAndAdd => '保存并继续添加';

  @override
  String get taskFormCancel => '取消';

  @override
  String get taskFormSaveDisabledTitle => '添加标题后才能保存。';

  @override
  String get taskFormSaveDisabledFix => '请修正高亮的字段后再保存。';

  @override
  String get taskFormSaveDisabledNoChange => '没有需要保存的更改。';

  @override
  String get taskFormToastCreated => '任务已添加。';

  @override
  String get taskFormToastUpdated => '任务已更新。';

  @override
  String get taskFormToastDuplicated => '任务已复制。';

  @override
  String get taskFormToastDeleted => '任务已删除。';

  @override
  String get taskFormSaveFailed => '无法保存任务。你的修改仍保留在这里。';

  @override
  String get taskFormProjectGone => '该项目已不存在。请重新选择；你的修改仍保留在这里。';

  @override
  String get taskFormTagGone => '你选择的某个标签已不存在。请重新选择；你的修改仍保留在这里。';

  @override
  String get taskFormTaskDeleted => '此任务已在别处被删除，因此无法保存。';

  @override
  String get taskFormDelete => '删除任务';

  @override
  String get taskFormDeleteTitle => '删除此任务？';

  @override
  String taskFormDeleteMessage(String title) {
    return '这将删除“$title”及其相关内容。';
  }

  @override
  String get taskFormDeleteTask => '任务';

  @override
  String get taskFormDeleteSubtasks => '子任务';

  @override
  String get taskFormDeleteTags => '标签关联';

  @override
  String get taskFormDeleteReminders => '提醒';

  @override
  String get taskFormDeleteRules => '重复规则';

  @override
  String get taskFormDeleteOther => '其他项目';

  @override
  String get taskFormDeleteConfirm => '删除';

  @override
  String get taskFormDeleteFailed => '无法删除任务。';

  @override
  String get taskFormDuplicate => '复制';

  @override
  String get taskFormDuplicateDisabled => '请先保存你的更改。';

  @override
  String get taskFormDuplicateFailed => '无法复制任务。';

  @override
  String get taskFormSubtaskHint => '添加子任务';

  @override
  String get taskFormSubtaskAdd => '添加';

  @override
  String get taskFormSubtaskTitle => '子任务标题';

  @override
  String get taskFormSubtaskDone => '完成';

  @override
  String get taskFormSubtaskRemove => '移除子任务';

  @override
  String get taskFormSubtaskUp => '上移子任务';

  @override
  String get taskFormSubtaskDown => '下移子任务';

  @override
  String get taskFormReminderAdd => '添加提醒';

  @override
  String get taskFormReminderRemove => '移除提醒';

  @override
  String get taskFormReminderAtDue => '到期时';

  @override
  String get taskFormReminderBeforeDue => '到期前';

  @override
  String get taskFormReminderAbsolute => '指定时间';

  @override
  String get taskFormReminderMode => '提醒类型';

  @override
  String get taskFormReminderOffset => '提前多久';

  @override
  String get taskFormReminderDate => '提醒日期';

  @override
  String get taskFormReminderTime => '提醒时间';

  @override
  String taskFormOffsetMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '提前 $count 分钟',
    );
    return '$_temp0';
  }

  @override
  String taskFormOffsetHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '提前 $count 小时',
    );
    return '$_temp0';
  }

  @override
  String taskFormOffsetDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '提前 $count 天',
    );
    return '$_temp0';
  }

  @override
  String get taskFormRepeatNone => '不重复';

  @override
  String get taskFormRepeatPaused => '已暂停';

  @override
  String get taskFormRepeatEdit => '编辑重复';

  @override
  String get taskFormRepeatDisabledNew => '请先保存任务，再设置重复方式。';

  @override
  String get taskFormRepeatDisabledLater => '在此处编辑重复规则的功能将随重复任务更新一并推出。';

  @override
  String get taskFormSomeday => '将来';

  @override
  String get taskFormPinned => '已置顶';

  @override
  String get taskFormMoreShow => '更多选项';

  @override
  String get taskFormMoreHide => '收起选项';

  @override
  String get taskFormProjectSearch => '搜索项目';

  @override
  String get taskFormProjectNoResults => '没有匹配的项目。';

  @override
  String get taskFormProjectEmpty => '还没有项目。输入名称即可创建。';

  @override
  String get taskFormProjectPicker => '选择项目';

  @override
  String get taskFormProjectLoading => '正在加载项目';

  @override
  String get taskFormProjectNone => '无项目';

  @override
  String taskFormProjectCreate(String name) {
    return '创建项目“$name”';
  }

  @override
  String get taskFormProjectCreateFailed => '无法创建项目。';

  @override
  String taskFormProjectExists(String name) {
    return '已存在名为“$name”的项目。';
  }

  @override
  String get taskFormTagSearch => '搜索标签';

  @override
  String get taskFormTagNoResults => '没有匹配的标签。';

  @override
  String get taskFormTagEmpty => '还没有标签。输入名称即可创建。';

  @override
  String get taskFormTagPicker => '选择标签';

  @override
  String get taskFormTagLoading => '正在加载标签';

  @override
  String taskFormTagCreate(String name) {
    return '创建标签“$name”';
  }

  @override
  String get taskFormTagCreateFailed => '无法创建标签。';

  @override
  String taskFormTagExists(String name) {
    return '已存在名为“$name”的标签。';
  }

  @override
  String get taskFormPickerClose => '关闭';

  @override
  String get taskFormPickerDone => '完成';

  @override
  String taskFormMonthTitle(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMM(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String taskFormDayName(DateTime date) {
    final intl.DateFormat dateDateFormat =
        intl.DateFormat.yMMMMEEEEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String taskFormDateValue(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String get taskFormDatePrev => '上个月';

  @override
  String get taskFormDateNext => '下个月';

  @override
  String get taskFormDateToday => '今天';

  @override
  String get taskFormDateTomorrow => '明天';

  @override
  String get taskFormDateNextWeek => '下周';

  @override
  String get taskFormDateWeekend => '本周末';

  @override
  String get taskFormDateClear => '无日期';

  @override
  String get taskFormDateHasTasks => '有任务';

  @override
  String get taskFormDateTodayMarker => '今天';

  @override
  String get taskFormDatePicker => '选择日期';

  @override
  String get taskFormTimeEntry => '时间';

  @override
  String get taskFormTimeEntryHint => '输入时间，例如 9:30';

  @override
  String get taskFormTimeInvalid => '这不是有效的时间。';

  @override
  String get taskFormTimeClear => '无时间';

  @override
  String get taskFormTimePicker => '选择时间';

  @override
  String get taskFormConflictTitle => '此任务已在别处被修改';

  @override
  String get taskFormConflictBody =>
      '你打开后它又发生了变化。你可以重新加载以查看最新版本（会丢弃你的修改），也可以用你的版本覆盖保存。';

  @override
  String get taskFormConflictReload => '重新加载';

  @override
  String get taskFormConflictOverwrite => '仍然保存我的版本';

  @override
  String get taskFormSomedayNote => '“将来”任务即使设有日期，也不会出现在“今天”和“即将到来”中。';

  @override
  String get captureTitle => '快速捕捉';

  @override
  String get captureInputLabel => '任务标题';

  @override
  String get captureInputHint => '要做什么？';

  @override
  String get captureAdd => '添加任务';

  @override
  String get captureClose => '关闭';

  @override
  String get captureMore => '更多选项';

  @override
  String get captureKeys => '按 Enter 添加并保持打开；按 Ctrl+Enter 添加并关闭；按 Esc 关闭。';

  @override
  String get captureDueToday => '今天';

  @override
  String get captureDueTomorrow => '明天';

  @override
  String get captureDuePick => '选择日期';

  @override
  String get captureProject => '项目';

  @override
  String get capturePriority => '优先级';

  @override
  String get captureTags => '标签';

  @override
  String get captureDestinationInbox => '将放入你的收件箱';

  @override
  String captureDestinationProject(String name) {
    return '将放入 $name';
  }

  @override
  String get captureBlank => '请输入标题以添加任务。';

  @override
  String captureAdded(String title) {
    return '已添加“$title”。';
  }

  @override
  String get captureFailed => '无法添加任务。你输入的内容仍保留在这里。';

  @override
  String get captureSticky => '记住项目和优先级';

  @override
  String get projectsTitle => '项目';

  @override
  String get projectsAdd => '添加项目';

  @override
  String get projectsAreasLink => '领域';

  @override
  String get projectsTagsLink => '标签';

  @override
  String get projectsCancel => '取消';

  @override
  String get projectsSearchHint => '搜索项目';

  @override
  String get projectsSearchLabel => '搜索项目';

  @override
  String get projectsClearSearch => '清除搜索';

  @override
  String get projectsFilterStatusLabel => '按状态筛选';

  @override
  String get projectsFilterAll => '全部';

  @override
  String get projectsFilterAreaLabel => '按领域筛选';

  @override
  String get projectsFilterAllAreas => '所有领域';

  @override
  String get projectsAreaNone => '无领域';

  @override
  String get projectsLayoutLabel => '布局';

  @override
  String get projectsLayoutCards => '卡片';

  @override
  String get projectsLayoutList => '列表';

  @override
  String get projectsStatusActive => '进行中';

  @override
  String get projectsStatusPaused => '已暂停';

  @override
  String get projectsStatusCompleted => '已完成';

  @override
  String get projectsStatusArchived => '已归档';

  @override
  String projectsGroupToggle(String name) {
    return '显示或隐藏 $name';
  }

  @override
  String projectsGroupCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个项目',
    );
    return '$_temp0';
  }

  @override
  String projectsGroupAddProject(String name) {
    return '添加项目到 $name';
  }

  @override
  String get projectsGroupEmpty => '此领域还没有项目。';

  @override
  String get projectsGroupEmptyFiltered => '这里没有符合筛选条件的项目。';

  @override
  String projectsCountOpen(int count) {
    return '$count 项未完成';
  }

  @override
  String projectsCountDone(int count) {
    return '$count 项已完成';
  }

  @override
  String projectsCountOverdue(int count) {
    return '$count 项已逾期';
  }

  @override
  String get projectsCountsNone => '还没有任务';

  @override
  String get projectsEmptyTitle => '还没有项目';

  @override
  String get projectsEmptyBody =>
      '项目是带有任务的目标。领域按生活的不同方面（如工作或家庭）对项目分组。项目也可以不属于任何领域。';

  @override
  String get projectsEmptySetUpAreas => '设置领域';

  @override
  String get projectsNoResultsTitle => '没有匹配的项目';

  @override
  String get projectsNoResultsBody => '试试其他状态、领域或搜索词。';

  @override
  String get projectsNoResultsClear => '清除筛选';

  @override
  String projectsMenuLabel(String name) {
    return '$name 的操作';
  }

  @override
  String get projectsMenuEdit => '编辑';

  @override
  String get projectsMenuPause => '暂停';

  @override
  String get projectsMenuResume => '继续';

  @override
  String get projectsMenuComplete => '标记为已完成';

  @override
  String get projectsMenuReopen => '重新打开';

  @override
  String get projectsMenuArchive => '归档';

  @override
  String get projectsMenuRestore => '恢复';

  @override
  String get projectsMenuMoveToArea => '移到领域';

  @override
  String get projectsMenuDelete => '删除项目';

  @override
  String projectsToastPaused(String name) {
    return '已暂停 $name。';
  }

  @override
  String projectsToastResumed(String name) {
    return '已继续 $name。';
  }

  @override
  String projectsToastCompleted(String name) {
    return '已将 $name 标记为已完成。';
  }

  @override
  String projectsToastReopened(String name) {
    return '已重新打开 $name。';
  }

  @override
  String projectsToastArchived(String name) {
    return '已归档 $name。';
  }

  @override
  String projectsToastRestored(String name) {
    return '已恢复 $name。';
  }

  @override
  String projectsToastMovedNone(String name) {
    return '已将 $name 移出其领域。';
  }

  @override
  String projectsToastDeleted(String name) {
    return '已删除 $name。';
  }

  @override
  String projectsToastMoved(String name, String area) {
    return '已将 $name 移到 $area。';
  }

  @override
  String projectsDeleteTitle(String name) {
    return '删除 $name？';
  }

  @override
  String get projectsDeleteMessage => '这将删除该项目及其中的所有内容。几分钟内你可以撤销。';

  @override
  String get projectsDeleteMessageEmpty => '此项目没有任务。几分钟内你可以撤销删除。';

  @override
  String get projectsDeleteConfirm => '删除项目';

  @override
  String get projectsDeleteTasks => '已删除的任务';

  @override
  String get projectsDeleteSubtasks => '已删除的子任务';

  @override
  String get projectsDeleteOther => '已删除的其他项目（提醒、重复规则、标签关联）';

  @override
  String get projectsFormTitleNew => '新建项目';

  @override
  String get projectsFormTitleEdit => '编辑项目';

  @override
  String get projectsFormResize => '调整面板大小';

  @override
  String get projectsFormSave => '保存';

  @override
  String get projectsFormCreate => '创建项目';

  @override
  String get projectsFieldName => '名称';

  @override
  String get projectsFieldArea => '领域';

  @override
  String get projectsFieldColour => '颜色';

  @override
  String get projectsFieldIcon => '图标';

  @override
  String get projectsFieldDescription => '描述';

  @override
  String get projectsFieldStatus => '状态';

  @override
  String get projectsFieldOptional => '可选';

  @override
  String get projectsErrorNameRequired => '请为项目填写名称。';

  @override
  String projectsErrorNameTooLong(int max) {
    return '最多 $max 个字符。';
  }

  @override
  String get projectsErrorAreaGone => '该领域已被删除。请重新选择，或选择无领域。';

  @override
  String get projectsColourNone => '未设置';

  @override
  String get projectsColourCopper => '铜色';

  @override
  String get projectsColourBlue => '蓝色';

  @override
  String get projectsColourGreen => '绿色';

  @override
  String get projectsColourAmber => '琥珀色';

  @override
  String get projectsColourPurple => '紫色';

  @override
  String get projectsColourRed => '红色';

  @override
  String get projectsColourSlate => '石板灰';

  @override
  String get projectsColourOlive => '橄榄绿';

  @override
  String get projectsColourGrey => '灰色';

  @override
  String get projectsColourNavy => '藏青色';

  @override
  String get projectsIconNone => '未设置';

  @override
  String get projectsIconFolder => '文件夹';

  @override
  String get projectsIconTasks => '任务';

  @override
  String get projectsIconCalendar => '日历';

  @override
  String get projectsIconFlag => '旗帜';

  @override
  String get projectsIconStar => '星标';

  @override
  String get projectsIconLabel => '标签';

  @override
  String get projectsIconCategory => '分类';

  @override
  String get projectsIconList => '列表';

  @override
  String get projectsIconChecklist => '清单';

  @override
  String get projectsIconNote => '笔记';

  @override
  String get projectsIconBook => '书本';

  @override
  String get projectsIconBolt => '闪电';

  @override
  String get projectsIconInsights => '图表';

  @override
  String get projectsIconRun => '跑步';

  @override
  String get projectsIconWalk => '步行';

  @override
  String get projectsIconFire => '火焰';

  @override
  String get projectsIconSavings => '储蓄';

  @override
  String get projectsIconWallet => '钱包';

  @override
  String get projectsDetailBack => '返回项目';

  @override
  String get projectsDetailEdit => '编辑项目';

  @override
  String get projectsDetailTasksHeading => '任务';

  @override
  String get projectsDetailShowCompleted => '显示已完成';

  @override
  String get projectsDetailAddHint => '添加任务到此项目';

  @override
  String get projectsDetailAddLabel => '添加任务到此项目';

  @override
  String get projectsDetailAddButton => '添加任务';

  @override
  String get projectsDetailAddFailed => '无法添加任务。';

  @override
  String get projectsDetailEmptyTitle => '此项目中没有任务';

  @override
  String projectsDetailEmptyBody(String name) {
    return '在上方添加第一个任务，它会放入 $name。';
  }

  @override
  String get projectsDetailEmptyAction => '添加任务';

  @override
  String get projectsDetailAllDoneTitle => '这里的任务全部完成';

  @override
  String get projectsDetailAllDoneBody => '显示已完成的任务即可再次查看。';

  @override
  String projectsDetailCheckbox(String title) {
    return '完成 $title';
  }

  @override
  String get projectsDueToday => '今天';

  @override
  String get projectsDueTomorrow => '明天';

  @override
  String get projectsStartersTitle => '从模板开始';

  @override
  String get projectsStartersBody => '包含里程碑和带日期任务的现成计划。在创建任何内容之前，由你选择名称和开始日期。';

  @override
  String get projectsStarterUse => '使用';

  @override
  String projectsStarterUseLabel(String name) {
    return '使用模板：$name';
  }

  @override
  String get projectsStartersAll => '查看全部模板';

  @override
  String get projectsStartersFromTemplate => '改为从模板开始';

  @override
  String get areasTitle => '领域';

  @override
  String get areasBack => '返回';

  @override
  String get areasCancel => '取消';

  @override
  String get areasAdd => '添加领域';

  @override
  String get areasIntro => '领域是项目所属的生活方面，例如工作或家庭。项目也可以不属于任何领域。';

  @override
  String get areasEmptyTitle => '还没有领域';

  @override
  String get areasEmptyBody => '领域用于把相关项目归为一组，例如工作、家庭或健康。你也可以不使用任何领域来管理项目。';

  @override
  String get areasGoToAreas => '前往领域';

  @override
  String areasCountProjects(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个项目',
    );
    return '$_temp0';
  }

  @override
  String areasCountOpenTasks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个未完成任务',
    );
    return '$_temp0';
  }

  @override
  String areasMenuLabel(String name) {
    return '$name 的操作';
  }

  @override
  String get areasMenuEdit => '编辑';

  @override
  String get areasMenuShowProjects => '在项目中显示';

  @override
  String get areasMenuMoveUp => '上移';

  @override
  String get areasMenuMoveDown => '下移';

  @override
  String get areasMenuDelete => '删除领域';

  @override
  String areasMoveUpLabel(String name) {
    return '上移 $name';
  }

  @override
  String areasMoveDownLabel(String name) {
    return '下移 $name';
  }

  @override
  String get areasMoveFirst => '它已经在最前面了。';

  @override
  String get areasMoveLast => '它已经在最后面了。';

  @override
  String areasDragHandle(String name) {
    return '拖动以重新排序 $name';
  }

  @override
  String get areasFormTitleNew => '新建领域';

  @override
  String get areasFormTitleEdit => '编辑领域';

  @override
  String get areasFormCreate => '创建领域';

  @override
  String get areasFormSave => '保存';

  @override
  String get areasFieldName => '名称';

  @override
  String get areasFieldColour => '颜色';

  @override
  String get areasFieldDescription => '描述';

  @override
  String get areasFieldOptional => '可选';

  @override
  String get areasErrorNameRequired => '请为领域填写名称。';

  @override
  String areasErrorNameTooLong(int max) {
    return '最多 $max 个字符。';
  }

  @override
  String areasDeleteTitle(String name) {
    return '删除 $name？';
  }

  @override
  String get areasDeleteMessage => '其中的项目会先移出，放入“无领域”。只会删除这个领域：其中的项目及其任务都会保留。';

  @override
  String get areasDeleteMessageEmpty => '此领域没有项目。只会删除这个领域。';

  @override
  String get areasDeleteConfirm => '移出项目并删除领域';

  @override
  String get areasDeleteConfirmEmpty => '删除领域';

  @override
  String get areasDeleteProjectsKept => '移到“无领域”的项目';

  @override
  String get areasDeleteTasksKept => '保留的未完成任务';

  @override
  String areasToastDeleted(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '其中的 $count 个项目现已归入“无领域”。',
    );
    return '已删除 $name。$_temp0';
  }

  @override
  String areasToastDeletedEmpty(String name) {
    return '已删除 $name。';
  }

  @override
  String get areasDetailAddProject => '添加项目';

  @override
  String get areasDetailEdit => '编辑领域';

  @override
  String get areasDetailEmptyTitle => '此领域中没有项目';

  @override
  String get areasDetailEmptyBody => '在这里添加项目，或通过菜单移入已有项目。';

  @override
  String get tagsTitle => '标签';

  @override
  String get tagsBack => '返回';

  @override
  String get tagsCancel => '取消';

  @override
  String get tagsAddHint => '新标签名称';

  @override
  String get tagsAddLabel => '新标签名称';

  @override
  String get tagsAddButton => '添加标签';

  @override
  String tagsUseExisting(String name) {
    return '改为保留“$name”';
  }

  @override
  String get tagsSearchHint => '搜索标签';

  @override
  String get tagsSearchLabel => '搜索标签';

  @override
  String get tagsClearSearch => '清除搜索';

  @override
  String get tagsSortLabel => '标签排序';

  @override
  String get tagsSortName => '名称';

  @override
  String get tagsSortUsage => '使用最多';

  @override
  String get tagsEmptyTitle => '还没有标签';

  @override
  String get tagsEmptyBody => '标签可跨项目标记任务，例如“跑腿”或“等待中”。在上方添加一个，然后用在任何任务上。';

  @override
  String get tagsEmptyAction => '添加标签';

  @override
  String get tagsNoResultsTitle => '没有匹配的标签';

  @override
  String get tagsNoResultsBody => '试试其他搜索词。';

  @override
  String get tagsNoResultsClear => '清除搜索';

  @override
  String tagsUsage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个任务',
    );
    return '$_temp0';
  }

  @override
  String get tagsErrorNameRequired => '请为标签填写名称。';

  @override
  String tagsErrorNameTooLong(int max) {
    return '最多 $max 个字符。';
  }

  @override
  String tagsErrorTaken(String name) {
    return '已存在名为“$name”的标签。';
  }

  @override
  String tagsErrorSimilar(String name) {
    return '这与已有标签“$name”太接近。';
  }

  @override
  String tagsMenuLabel(String name) {
    return '$name 的操作';
  }

  @override
  String get tagsMenuRename => '重命名';

  @override
  String get tagsMenuColour => '更改颜色';

  @override
  String get tagsMenuShowTasks => '显示任务';

  @override
  String get tagsMenuMerge => '合并到其他标签';

  @override
  String get tagsMenuDelete => '删除标签';

  @override
  String get tagsColourLabel => '标签颜色';

  @override
  String tagsRenameLabel(String name) {
    return '重命名 $name';
  }

  @override
  String get tagsRenameSave => '保存';

  @override
  String tagsMergeInstead(String name, String existing) {
    return '改为将“$name”合并到“$existing”';
  }

  @override
  String tagsMergeTitle(String name) {
    return '合并 $name';
  }

  @override
  String tagsMergeMessage(String name) {
    return '所有带有 $name 标签的任务都会获得你选择的标签，然后 $name 会被移除。';
  }

  @override
  String get tagsMergeTargetLabel => '保留此标签';

  @override
  String get tagsMergeTargetHint => '选择标签';

  @override
  String tagsMergeOption(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个任务',
    );
    return '$name（$_temp0）';
  }

  @override
  String get tagsMergeNoOthers => '没有其他标签可供合并。';

  @override
  String tagsMergeGain(String name) {
    return '将获得 $name 的任务';
  }

  @override
  String tagsMergeAlready(String name) {
    return '已有 $name 的任务';
  }

  @override
  String tagsMergeRemoved(String name) {
    return '将移除标签 $name';
  }

  @override
  String get tagsMergeIrreversible => '合并后无法撤销。';

  @override
  String get tagsMergeConfirm => '合并标签';

  @override
  String get tagsMergeNeedTarget => '请先选择要保留的标签。';

  @override
  String get tagsMergeBusy => '正在合并';

  @override
  String get tagsMergeFailed => '合并失败，未做任何更改。';

  @override
  String tagsToastMerged(String source, String target, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个任务',
    );
    return '已将 $source 合并到 $target。$_temp0获得了 $target。';
  }

  @override
  String tagsDeleteTitle(String name) {
    return '删除 $name？';
  }

  @override
  String get tagsDeleteMessage => '该标签会从所有任务中移除，任务本身会保留。';

  @override
  String get tagsDeleteConfirm => '删除标签';

  @override
  String get tagsDeleteTasks => '将失去此标签的任务';

  @override
  String tagsToastDeleted(String name) {
    return '已删除 $name。';
  }

  @override
  String get rruleFormTitle => '重复';

  @override
  String get rruleFormTitleNew => '新建重复任务';

  @override
  String get rruleFormResize => '调整面板大小';

  @override
  String get rruleLoadFailed => '无法加载重复设置。';

  @override
  String get rruleFieldTitle => '任务';

  @override
  String get rruleTitleHint => '重复的内容，例如“给植物浇水”';

  @override
  String get rruleFieldFrequency => '重复频率';

  @override
  String get rruleFreqDaily => '每天';

  @override
  String get rruleFreqWeekdays => '每个工作日';

  @override
  String get rruleFreqWeekly => '每周';

  @override
  String get rruleFreqBiweekly => '每 2 周';

  @override
  String get rruleFreqMonthly => '每月';

  @override
  String get rruleFreqLastDay => '每月最后一天';

  @override
  String get rruleFreqCustom => '每 N 天';

  @override
  String get rruleFieldInterval => '重复间隔';

  @override
  String get rruleIntervalUnit => '天';

  @override
  String get rruleIntervalHelp => '从一次到下一次之间相隔的整天数。';

  @override
  String get rruleFieldStart => '首个日期';

  @override
  String get rruleDateHint => '选择日期';

  @override
  String get rruleFieldEnd => '结束';

  @override
  String get rruleEndNever => '永不';

  @override
  String get rruleEndOnDate => '在某个日期';

  @override
  String get rruleEndAfter => '在若干次之后';

  @override
  String get rruleFieldEndDate => '最后日期';

  @override
  String get rruleFieldCount => '重复次数';

  @override
  String get rruleCountUnit => '次';

  @override
  String get rruleFieldPriority => '优先级';

  @override
  String get rruleActiveLabel => '启用';

  @override
  String get rruleActiveOn => '新的重复项会出现在你的列表中。';

  @override
  String get rruleActiveOff => '已暂停：重新开启之前不会出现任何重复项。';

  @override
  String get rruleCancel => '取消';

  @override
  String get rruleCreate => '创建';

  @override
  String get rruleSave => '保存';

  @override
  String get rruleDeleteButton => '删除任务及系列';

  @override
  String get rruleErrTitle => '请为任务填写名称。';

  @override
  String get rruleErrInterval => '请输入大于等于 1 的整数天数。';

  @override
  String rruleErrIntervalLarge(int max) {
    return '最多 $max 天。';
  }

  @override
  String get rruleErrEndDateMissing => '请选择最后日期。';

  @override
  String get rruleErrEndBeforeStart => '最后日期不能早于首个日期。';

  @override
  String get rruleErrCount => '请输入大于等于 1 的整数次数。';

  @override
  String rruleErrCountLarge(int max) {
    return '最多 $max 次。';
  }

  @override
  String get rruleBannerExists => '此任务已设置重复。请关闭后重新打开，以编辑现有的重复设置。';

  @override
  String get rruleBannerGone => '此重复设置已在别处被删除，因此未保存任何内容。';

  @override
  String get rruleBannerTaskGone => '此任务已不存在。';

  @override
  String get rrulePreviewTitle => '预览';

  @override
  String get rrulePreviewToggle => '显示或隐藏预览';

  @override
  String get rrulePreviewInvalid => '请修正标记的字段，以查看重复时间。';

  @override
  String rruleSentence(String description) {
    return '将按以下规律重复：$description。';
  }

  @override
  String get rruleNextDates => '接下来的日期';

  @override
  String get rruleNoDates => '从今天起没有日期了：重复已结束。';

  @override
  String get rruleInToday => '今天';

  @override
  String get rruleInTomorrow => '明天';

  @override
  String rruleInDays(int count) {
    return '$count 天后';
  }

  @override
  String rruleDaysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 天前',
    );
    return '$_temp0';
  }

  @override
  String rruleDateClamped(String date) {
    return '$date（最后一天）';
  }

  @override
  String rruleNoteShortMonth(int day) {
    return '不足 $day 天的月份改用该月最后一天。';
  }

  @override
  String rruleNoteShortMonthExample(int day, String date) {
    return '不足 $day 天的月份改用该月最后一天，例如 $date。';
  }

  @override
  String get rruleNoteLastDay => '每次都落在当月最后一天，无论该月有多少天。';

  @override
  String rruleNoteWeekdayLater(String date) {
    return '首个日期是周末，因此第一次重复在 $date。';
  }

  @override
  String get rruleNoteAlreadyEnded => '此重复在今天之前就已结束，因此不会出现在你的列表中。';

  @override
  String get rruleNoteNeverEnds => '它没有结束日期，会一直重复，直到你暂停或删除它。';

  @override
  String get rruleEveryDay => '每天';

  @override
  String get rruleEveryWeekday => '每个工作日';

  @override
  String get rruleEveryWeek => '每周';

  @override
  String get rruleEveryTwoWeeks => '每 2 周';

  @override
  String rruleMonthlyOnDay(int day) {
    return '每月 $day 日';
  }

  @override
  String get rruleLastDay => '每月最后一天';

  @override
  String rruleEveryNDays(int count) {
    return '每 $count 天';
  }

  @override
  String rruleDescribeUntil(String summary, String date) {
    return '$summary，直到 $date';
  }

  @override
  String rruleDescribeCount(String summary, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 次',
    );
    return '$summary，共 $_temp0';
  }

  @override
  String rruleDeleteTitle(String title) {
    return '删除 $title？';
  }

  @override
  String get rruleDeleteMessage =>
      '该重复任务及其重复设置会被删除，你已完成、跳过或更改过的每个重复项也会一并删除。重复项不是独立的任务，因此不会作为历史保留。几分钟内你可以撤销。';

  @override
  String get rruleDeleteConfirm => '删除';

  @override
  String get rruleDeleteSeries => '重复任务';

  @override
  String get rruleDeleteRules => '重复规则';

  @override
  String get rruleDeleteChanged => '已完成、跳过或更改过的重复项';

  @override
  String get rruleDeleteReminders => '提醒';

  @override
  String get rruleDeleteSubtasks => '子任务';

  @override
  String rruleToastDeleted(String title) {
    return '已删除 $title。';
  }

  @override
  String rruleToastPaused(String title) {
    return '已暂停 $title。';
  }

  @override
  String rruleToastResumed(String title) {
    return '已继续 $title。';
  }

  @override
  String get rruleListNew => '新建重复任务';

  @override
  String get rruleListEmptyTitle => '还没有重复任务';

  @override
  String get rruleListEmpty =>
      '重复任务会自动再次出现：例如“每月 1 日交房租”或“每周一给植物浇水”。每次出现时，你都可以完成、跳过或改期，而不影响其他日期。';

  @override
  String rruleListNext(String date) {
    return '下次：$date';
  }

  @override
  String get rruleListNoNext => '没有即将到来的日期';

  @override
  String rruleListMovedFrom(String date) {
    return '由 $date 改期';
  }

  @override
  String get rruleListPaused => '已暂停';

  @override
  String get rruleListEnded => '已结束';

  @override
  String rruleListChanged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 次重复被更改',
    );
    return '$_temp0';
  }

  @override
  String rruleListEditLabel(String title) {
    return '编辑 $title 的重复设置';
  }

  @override
  String rruleListActionsLabel(String title) {
    return '$title 的操作';
  }

  @override
  String get rruleMenuEdit => '编辑重复';

  @override
  String get rruleMenuPause => '暂停';

  @override
  String get rruleMenuResume => '继续';

  @override
  String get rruleMenuDelete => '删除任务及系列';

  @override
  String get occSectionTitle => '重复';

  @override
  String occCompleteLabel(String title) {
    return '完成 $title 的当天任务';
  }

  @override
  String occMenuLabel(String title) {
    return '$title 的操作';
  }

  @override
  String occTagMoved(String date) {
    return '由 $date 改期';
  }

  @override
  String get occTagChanged => '已更改';

  @override
  String get occActionComplete => '完成这一次';

  @override
  String get occActionSkip => '跳过这一次';

  @override
  String get occActionMove => '改到其他日期';

  @override
  String get occActionPriority => '设置这一次的优先级';

  @override
  String get occActionEdit => '编辑这一次';

  @override
  String get occActionClear => '恢复为重复设置';

  @override
  String get occActionEditRepeat => '编辑重复';

  @override
  String get occActionMore => '更多';

  @override
  String occToastCompleted(String title) {
    return '已完成当天的 $title。';
  }

  @override
  String occToastSkipped(String title) {
    return '已跳过当天的 $title。';
  }

  @override
  String occToastMoved(String title, String date) {
    return '已将 $title 改到 $date。';
  }

  @override
  String occToastPriority(String title) {
    return '已更改当天 $title 的优先级。';
  }

  @override
  String occToastEdited(String title) {
    return '已更改当天的 $title。';
  }

  @override
  String occToastCleared(String title) {
    return '已将 $title 恢复为重复设置。';
  }

  @override
  String occToastSkippedOlder(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已跳过 $count 次较早的重复。',
    );
    return '$_temp0';
  }

  @override
  String get occRuleGone => '此重复任务已被删除，因此未做任何更改。';

  @override
  String occOlderTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '有 $count 次较早的重复已逾期',
    );
    return '$_temp0';
  }

  @override
  String occOlderBody(int days) {
    return '已超过 $days 天，因此不显示在列表中。';
  }

  @override
  String get occOlderSkip => '全部跳过';

  @override
  String occSheetTitle(String title) {
    return '$title';
  }

  @override
  String occSheetScheduled(String date) {
    return '安排在 $date';
  }

  @override
  String get occSheetDate => '日期';

  @override
  String get occSheetPriority => '优先级';

  @override
  String get occSheetNotes => '备注';

  @override
  String get occSheetOptional => '可选';

  @override
  String get occSheetHelp => '这些更改只适用于这一天。重复任务及其他日期保持不变。';

  @override
  String get occSheetClear => '恢复';

  @override
  String get occSheetCancel => '取消';

  @override
  String get occSheetSave => '保存';

  @override
  String get occOlderShowAll => '逐个显示';

  @override
  String get occOlderHide => '隐藏';

  @override
  String get occRulePaused => '此重复任务已暂停，因此未做任何更改。';

  @override
  String get rstopMenu => '停止重复，保留任务';

  @override
  String get rstopHelp => '任务会保留，包括笔记、子任务和标签。只会移除重复设置以及对单日的更改。';

  @override
  String rstopTitle(String title) {
    return '停止重复 $title？';
  }

  @override
  String rstopMessage(String title) {
    return '$title 将变回普通任务，并显示在你的任务列表中。它的笔记、子任务和标签都会保留。几分钟内你可以撤销。';
  }

  @override
  String get rstopConfirm => '停止重复';

  @override
  String get rstopRule => '重复规则';

  @override
  String get rstopChanged => '将被移除的已完成、已跳过或已更改的日期';

  @override
  String rstopToast(String title) {
    return '$title 不再重复。';
  }

  @override
  String get rstopNotice => '此任务将会重复。它会移到“重复”列表并以重复项显示。它的笔记、子任务和标签仍留在任务上。';

  @override
  String get rstopOpenTask => '打开任务';

  @override
  String get inboxTitle => '收件箱';

  @override
  String inboxCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 项',
    );
    return '$_temp0';
  }

  @override
  String get inboxSearchHint => '搜索收件箱';

  @override
  String get inboxSearchLabel => '搜索收件箱';

  @override
  String get inboxSearchClear => '清除搜索';

  @override
  String get inboxSortLabel => '按捕捉时间排序';

  @override
  String get inboxSortNewest => '最新在前';

  @override
  String get inboxSortOldest => '最早在前';

  @override
  String get inboxAddHint => '添加到收件箱';

  @override
  String get inboxZeroTitle => '收件箱清零';

  @override
  String get inboxZero => '你捕捉的所有内容都有了归宿。没有等待整理的内容。';

  @override
  String get inboxFirstTitle => '还没有捕捉任何内容';

  @override
  String get inboxFirst => '你添加的没有日期或项目的内容会出现在这里，以便日后整理。';

  @override
  String get inboxFirstAction => '捕捉任务';

  @override
  String get inboxNoResultsTitle => '没有匹配的结果';

  @override
  String get inboxNoResults => '收件箱中没有符合该搜索的任务。';

  @override
  String inboxNoResultsTotal(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '有 $count 个任务被搜索隐藏。',
    );
    return '$_temp0';
  }

  @override
  String get inboxTriageTitle => '整理此任务';

  @override
  String get inboxTriageIdle => '选择一个任务进行整理。';

  @override
  String inboxCapturedToday(DateTime time) {
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return '今天 $timeString 捕捉';
  }

  @override
  String inboxCapturedOn(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '捕捉于 $dateString';
  }

  @override
  String get inboxFieldProject => '项目';

  @override
  String get inboxFieldDue => '截止';

  @override
  String get inboxFieldPriority => '优先级';

  @override
  String get inboxFieldTags => '标签';

  @override
  String get inboxAssignProject => '分配项目';

  @override
  String get inboxDueToday => '今天';

  @override
  String get inboxDueTomorrow => '明天';

  @override
  String get inboxDuePick => '选择日期';

  @override
  String get inboxDueClear => '清除日期';

  @override
  String get inboxTag => '添加标签';

  @override
  String get inboxSomeday => '移到“将来”';

  @override
  String get inboxComplete => '完成';

  @override
  String get inboxOpen => '打开详情';

  @override
  String get inboxDelete => '删除';

  @override
  String get inboxKeysHint =>
      '快捷键：T 今天，M 明天，D 选择日期，P 项目，1 至 5 优先级，S 将来，C 完成，J 和 K 移动。';

  @override
  String get taskdetailBreadcrumb => '任务';

  @override
  String taskdetailBreadcrumbIn(String project) {
    return '任务 / $project';
  }

  @override
  String get taskdetailBack => '返回任务';

  @override
  String get taskdetailClose => '关闭任务';

  @override
  String get taskdetailEdit => '编辑';

  @override
  String get taskdetailMore => '更多操作';

  @override
  String get taskdetailDuplicate => '复制任务';

  @override
  String get taskdetailDelete => '删除任务';

  @override
  String get taskdetailTitleHint => '任务标题';

  @override
  String get taskdetailFlags => '选项';

  @override
  String taskdetailDueAt(String date, String time) {
    return '$date $time';
  }

  @override
  String get taskdetailNoReminders => '没有提醒。点击“编辑”即可添加。';

  @override
  String taskdetailReminderAt(String date, String time) {
    return '$date $time';
  }

  @override
  String taskdetailTagRemove(String name) {
    return '移除标签 $name';
  }

  @override
  String get taskdetailSaveFailed => '无法保存该更改，已恢复原状。';

  @override
  String get taskdetailNotesSaved => '已保存';

  @override
  String get taskdetailNotesUnsaved => '有未保存的更改';

  @override
  String get taskdetailNotesSaving => '正在保存';

  @override
  String get taskdetailNotesFailed => '无法保存笔记';

  @override
  String get taskdetailChangedElsewhere => '此任务已在别处被修改。你看到的是最新版本。';

  @override
  String get taskdetailConflictTitle => '编辑期间此任务发生了变化';

  @override
  String get taskdetailConflictMessage =>
      '你未保存的文字尚未覆盖新版本。选择“保留我的修改”可将其保存在新版本之上，或加载最新版本并丢弃它们。';

  @override
  String get taskdetailConflictKeep => '保留我的修改';

  @override
  String get taskdetailConflictLatest => '加载最新版本';

  @override
  String get taskdetailUnsavedTitle => '无法保存你的笔记';

  @override
  String get taskdetailUnsavedMessage => '放弃未保存的文字，或继续编辑并重试。';

  @override
  String get taskdetailActivity => '动态';

  @override
  String taskdetailCreated(String when) {
    return '创建于 $when';
  }

  @override
  String taskdetailEdited(String when) {
    return '编辑于 $when';
  }

  @override
  String taskdetailCompleted(String when) {
    return '完成于 $when';
  }

  @override
  String get taskdetailSubtasks => '子任务';

  @override
  String taskdetailSubtaskProgress(int done, int total) {
    return '已完成 $done/$total';
  }

  @override
  String get taskdetailSubtasksError => '无法加载子任务。';

  @override
  String get taskdetailSubtaskHint => '添加子任务';

  @override
  String get taskdetailSubtaskAddLabel => '新子任务标题';

  @override
  String get taskdetailSubtaskAdd => '添加';

  @override
  String get taskdetailSubtaskTitleLabel => '子任务标题';

  @override
  String taskdetailSubtaskComplete(String title) {
    return '完成 $title';
  }

  @override
  String taskdetailSubtaskReopen(String title) {
    return '重新打开 $title';
  }

  @override
  String taskdetailSubtaskMore(String title) {
    return '$title 的操作';
  }

  @override
  String get taskdetailSubtaskMenu => '子任务操作';

  @override
  String get taskdetailSubtaskUp => '上移';

  @override
  String get taskdetailSubtaskDown => '下移';

  @override
  String get taskdetailSubtaskMoveEdge => '它已经在列表末尾了。';

  @override
  String get taskdetailSubtaskDelete => '删除子任务';

  @override
  String get taskdetailSubtaskFailed => '无法保存子任务的更改。';

  @override
  String get taskdetailResize => '调整任务面板大小';

  @override
  String get taskdetailDraftToast => '笔记未保存，点击恢复';

  @override
  String get taskdetailDraftConflictToast => '任务在别处发生了变化，因此你的文字未保存。点击恢复。';

  @override
  String get taskdetailDraftDeletedToast => '任务已被删除，因此无法保存你的文字。';

  @override
  String get taskdetailDraftRestore => '恢复';

  @override
  String get taskdetailDraftDiscard => '放弃';

  @override
  String get taskdetailDraftCopy => '复制文字';

  @override
  String get taskdetailDraftCopied => '已复制';

  @override
  String get taskdetailDraftBanner => '你有之前未保存的文字。';

  @override
  String get taskdetailDeletedTitle => '此任务已被删除';

  @override
  String get taskdetailDeletedMessage => '任务已在别处被删除，因此无法保存你的文字。请复制以保留。';

  @override
  String get notifsBack => '返回设置';

  @override
  String get notifsRemindersTitle => '提醒';

  @override
  String get notifsRemindersIntro => '所有已安排的通知，按你的本地时间显示。';

  @override
  String get notifsSettingsTitle => '通知设置';

  @override
  String get notifsSettingsIntro => '提醒安排在本设备上。即使 TaskFlow 已关闭，它们也会送达。';

  @override
  String get notifsSectionTitle => '通知';

  @override
  String get notifsRowSettingsTitle => '通知设置';

  @override
  String get notifsRowSettingsBody => '权限、免打扰时段和默认提醒时间';

  @override
  String get notifsRowRemindersTitle => '提醒';

  @override
  String get notifsRowRemindersBody => '所有已安排的通知';

  @override
  String get notifsLoading => '正在加载提醒';

  @override
  String get notifsLoadError => '无法加载提醒。';

  @override
  String get notifsEmptyTitle => '没有已安排的提醒';

  @override
  String get notifsEmptyBody => '为任务添加提醒后，会显示在这里。';

  @override
  String get notifsSourceTask => '任务';

  @override
  String get notifsRepeatOnce => '一次';

  @override
  String get notifsRepeatRepeating => '重复任务';

  @override
  String get notifsRepeatSnoozed => '已延后';

  @override
  String notifsFireAt(DateTime date, String time) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString $time';
  }

  @override
  String get notifsStatusScheduled => '已安排';

  @override
  String get notifsStatusFailed => '未注册';

  @override
  String get notifsErrPermissionDenied => '系统不允许通知，因此未向系统提交此提醒。';

  @override
  String get notifsErrPastTime => '该时间已经过去。';

  @override
  String get notifsErrInvalidId => '系统拒绝了此提醒的 ID。';

  @override
  String get notifsErrIdCollision => '另一个提醒使用了相同的系统 ID。';

  @override
  String get notifsErrPlatform => '系统未接受此提醒。';

  @override
  String get notifsErrCancelFailed => '系统无法取消此提醒。';

  @override
  String get notifsRetry => '重试';

  @override
  String get notifsChangeTime => '更改时间';

  @override
  String get notifsCancelReminder => '取消提醒';

  @override
  String get notifsCancelAll => '全部取消';

  @override
  String get notifsTest => '发送测试通知';

  @override
  String get notifsTestTitle => 'TaskFlow 测试';

  @override
  String get notifsTestBody => '如果你能看到这条消息，说明提醒可以送达。';

  @override
  String get notifsTestSent => '几秒后会收到一条测试通知。';

  @override
  String get notifsTestFailed => '无法安排测试通知。请查看上方的问题。';

  @override
  String get notifsCancelTitle => '取消此提醒？';

  @override
  String notifsCancelMessage(String title) {
    return '$title 将不会在此时间提醒你。任务会保留。';
  }

  @override
  String notifsCancelMessageRepeating(String title) {
    return '只会取消这一天的提醒。$title 的其他日期仍会提醒你。';
  }

  @override
  String get notifsCancelConfirm => '取消提醒';

  @override
  String get notifsKeep => '保留';

  @override
  String get notifsCancelAllTitle => '取消所有提醒？';

  @override
  String notifsCancelAllMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '这将取消此处列出的 $count 个提醒。',
    );
    return '$_temp0你的任务会保留。';
  }

  @override
  String get notifsCancelAllConfirm => '全部取消';

  @override
  String get notifsCancelledToast => '提醒已取消。';

  @override
  String get notifsCancelledAllToast => '所有提醒已取消。';

  @override
  String get notifsPermDeniedTitle => '通知已关闭';

  @override
  String get notifsPermDeniedAndroid =>
      'Android 正在屏蔽 TaskFlow 的通知，因此提醒无法显示。请允许通知以重新接收提醒。';

  @override
  String get notifsPermDeniedWindows =>
      'Windows 已关闭 TaskFlow 的通知，因此提醒无法显示。请在 Windows 设置中开启。';

  @override
  String get notifsAllow => '允许通知';

  @override
  String get notifsOpenSettings => '打开系统设置';

  @override
  String get notifsRationaleTitle => '允许提醒向你发送通知？';

  @override
  String get notifsRationaleBody =>
      'TaskFlow 会向系统申请权限，以便提醒在时间到达时显示，即使应用已关闭。任何内容都不会离开你的设备。';

  @override
  String get notifsRationaleContinue => '继续';

  @override
  String get notifsRationaleCancel => '暂不';

  @override
  String get notifsExactTitle => '提醒可能会晚几分钟送达';

  @override
  String get notifsExactBody => 'Android 未允许 TaskFlow 使用精确闹钟。提醒仍会触发，但不一定准点。';

  @override
  String get notifsExactAction => '允许精确闹钟';

  @override
  String notifsFailedTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '有 $count 个提醒无法设置',
    );
    return '$_temp0';
  }

  @override
  String get notifsFailedBody => '系统未接受它们。每一项下方都说明了原因。';

  @override
  String get notifsBatteryTitle => '部分手机会为省电而停止提醒';

  @override
  String get notifsBatteryBody => '如果提醒延迟送达或根本收不到，请将 TaskFlow 排除在电池优化之外。';

  @override
  String get notifsBatteryAction => '打开电池设置';

  @override
  String get notifsFocusTitle => '专注助手可能会拦截提醒';

  @override
  String get notifsFocusBody => '开启“专注”或“勿扰”时，Windows 可能不显示通知，它们会留在通知中心等候。';

  @override
  String get notifsFocusAction => '打开通知设置';

  @override
  String get notifsManualAndroid => '打开 Android 设置，然后依次进入“应用”、“TaskFlow”、“通知”。';

  @override
  String get notifsManualAndroidBattery =>
      '打开 Android 设置，然后进入“电池”，将 TaskFlow 设为“不受限制”。';

  @override
  String get notifsManualWindows =>
      '打开 Windows 设置，然后依次进入“系统”、“通知”，开启 TaskFlow。';

  @override
  String get notifsPermissionHeading => '权限';

  @override
  String get notifsPermAllowed => '通知已允许。';

  @override
  String get notifsPermBlocked => '通知已被禁止。';

  @override
  String get notifsTypesHeading => '通知内容';

  @override
  String get notifsTypeTask => '任务提醒';

  @override
  String get notifsTypeHabit => '习惯提醒';

  @override
  String get notifsTypeStreak => '连续天数有中断风险';

  @override
  String get notifsTypeTrigger => '定时触发器';

  @override
  String get notifsTypeCelebration => '庆祝音效';

  @override
  String get notifsArrivesHabits => '将随“习惯”功能推出。';

  @override
  String get notifsArrivesAutomations => '将随“自动化”功能推出。';

  @override
  String get notifsArrivesProgression => '将随“成长”功能推出。';

  @override
  String get notifsQuietHeading => '免打扰时段';

  @override
  String get notifsQuietToggle => '免打扰时段内暂缓提醒';

  @override
  String get notifsQuietHelp => '落在免打扰时段内的提醒会在时段结束时送达。';

  @override
  String get notifsQuietFrom => '免打扰开始时间';

  @override
  String get notifsQuietTo => '免打扰结束时间';

  @override
  String get notifsQuietSame => '开始和结束时间不能相同。';

  @override
  String get notifsDefaultHeading => '默认提醒';

  @override
  String get notifsDefaultHelp => '在为设有截止日期的任务添加提醒时使用。';

  @override
  String get notifsDefaultLabel => '默认提醒时间';

  @override
  String get notifsDefaultAtDue => '到期时';

  @override
  String get notifsSeeReminders => '查看已安排的提醒';

  @override
  String get notifsEditTitle => '更改提醒时间';

  @override
  String get notifsEditSave => '保存';

  @override
  String get notifsEditCancel => '取消';

  @override
  String get notifsEditRemove => '移除提醒';

  @override
  String get notifsEditIncomplete => '请选择日期和时间。';

  @override
  String get notifsEditSavedToast => '提醒时间已更改。';

  @override
  String get notifsEmptyAction => '前往任务';

  @override
  String get paletteTitle => '搜索和命令';

  @override
  String get paletteScreenTitle => '搜索';

  @override
  String get paletteBack => '返回';

  @override
  String get paletteInputHint => '搜索或输入命令';

  @override
  String get paletteInputLabel => '搜索任务、项目和命令';

  @override
  String get paletteClear => '清除搜索';

  @override
  String get paletteFilterLabel => '按类型筛选结果';

  @override
  String get paletteFilterAll => '全部';

  @override
  String get paletteKindTask => '任务';

  @override
  String get paletteKindProject => '项目';

  @override
  String get paletteKindArea => '领域';

  @override
  String get paletteKindTag => '标签';

  @override
  String get paletteKindSetting => '设置';

  @override
  String get paletteKindCommand => '命令';

  @override
  String get paletteSuggested => '推荐命令';

  @override
  String get paletteRecentSearches => '最近搜索';

  @override
  String get paletteRecentItems => '最近项目';

  @override
  String get paletteClearRecents => '全部清除';

  @override
  String get paletteSearching => '正在搜索';

  @override
  String paletteGroupFailed(String group) {
    return '无法搜索“$group”。其他结果仍然显示。';
  }

  @override
  String paletteNoResults(String query) {
    return '没有与“$query”匹配的内容。';
  }

  @override
  String get paletteNoResultsHint => '试试更少或更短的词，或将筛选设为“全部”。';

  @override
  String paletteCreateTask(String query) {
    return '创建任务“$query”';
  }

  @override
  String get paletteShowAll => '显示更多结果';

  @override
  String get paletteTip => '使用上下方向键移动，Enter 选择，Tab 筛选，Esc 关闭。';

  @override
  String get paletteActionOpen => '打开';

  @override
  String get paletteActionComplete => '完成';

  @override
  String paletteCompleted(String title) {
    return '$title 已完成。';
  }

  @override
  String get paletteCompleteFailed => '无法完成该任务。';

  @override
  String paletteTaskAdded(String title) {
    return '已将“$title”添加到你的收件箱。';
  }

  @override
  String get paletteTitleTooLong => '标题太长，不能作为任务。请缩短后重试。';

  @override
  String get paletteTaskDone => '完成';

  @override
  String paletteDueOn(String date) {
    return '截止 $date';
  }

  @override
  String get paletteCmdCreateTask => '创建任务';

  @override
  String get paletteCmdCreateTaskHint => '添加任务到你的收件箱';

  @override
  String get paletteCmdGoToday => '前往“今天”';

  @override
  String get paletteCmdGoInbox => '前往“收件箱”';

  @override
  String get paletteCmdGoTasks => '前往“任务”';

  @override
  String get paletteCmdGoCalendar => '前往“日历”';

  @override
  String get paletteCmdGoProjects => '前往“项目”';

  @override
  String get paletteCmdGoSettings => '前往“设置”';

  @override
  String get paletteCmdNavigation => '导航';

  @override
  String get paletteCmdToggleTheme => '切换主题';

  @override
  String get paletteCmdToggleThemeHint => '在浅色与深色之间切换';

  @override
  String get paletteCmdExport => '导出数据';

  @override
  String get paletteCmdExportHint => '备份或导出你的数据';

  @override
  String get paletteSettingBackupHint => '备份、恢复和导入';

  @override
  String get paletteKindNote => '笔记';

  @override
  String get paletteCmdGoNotes => '前往“笔记”';

  @override
  String get paletteCmdGoReading => '打开阅读清单';

  @override
  String get paletteCmdGoRoadmap => '打开路线图';

  @override
  String get paletteCmdGoDependencies => '打开依赖关系图';

  @override
  String get paletteCmdGoWhiteboard => '打开白板';

  @override
  String get paletteCmdGoKnowledgeGraph => '打开知识图谱';

  @override
  String get paletteCmdGoTemplates => '打开模板';

  @override
  String get syncSectionTitle => '同步';

  @override
  String get syncRowTitle => '设备间同步';

  @override
  String get syncRowBodyOff => '让你的电脑和手机上的任务保持一致';

  @override
  String get syncRowBodyOn => '已开启';

  @override
  String get syncBack => '返回设置';

  @override
  String get syncTitle => '同步';

  @override
  String get syncLoadFailed => '无法加载同步设置。';

  @override
  String get syncSetupIntro =>
      '同步让你所有设备上的任务保持一致，无需任何账户或服务器。你的数据只在你自己的设备之间传输，并用只有你持有的配对码加密。';

  @override
  String get syncSetupNameLabel => '此设备的名称';

  @override
  String get syncSetupNameHint => '例如：台式电脑';

  @override
  String get syncSetupHowTitle => '你的设备要如何连接？';

  @override
  String get syncSetupLanTitle => '同一 Wi-Fi';

  @override
  String get syncSetupLanBody => '同一网络中的设备会互相发现。两台设备都需要打开 TaskFlow 才能同步。';

  @override
  String get syncSetupFolderTitle => '共享文件夹';

  @override
  String get syncSetupFolderBody =>
      '使用由其他工具（如 Syncthing 或 OneDrive）在你的电脑间保持一致的文件夹。';

  @override
  String get syncSetupFolderAndroid => 'Android 上不可用。请在手机上使用“同一 Wi-Fi”。';

  @override
  String get syncSetupFolderPick => '选择文件夹';

  @override
  String get syncSetupFolderDialog => '选择共享同步文件夹';

  @override
  String get syncSetupFolderNone => '尚未选择文件夹。';

  @override
  String syncSetupFolderPicked(String path) {
    return '文件夹：$path';
  }

  @override
  String get syncSetupCodeTitle => '配对码';

  @override
  String get syncSetupNewTitle => '创建新的同步组';

  @override
  String get syncSetupNewBody => '这是第一台设备。它会生成一个配对码，供你在其他设备上输入。';

  @override
  String get syncSetupJoinTitle => '使用配对码加入';

  @override
  String get syncSetupJoinBody => '另一台设备已显示配对码。请在此输入。';

  @override
  String get syncSetupWarnCode =>
      '请妥善保管此配对码。任何持有它的人都可以读取你同步的数据。之后你可以在“同步”中再次显示它。';

  @override
  String get syncSetupCodeLabel => '来自你另一台设备的配对码';

  @override
  String get syncSetupCodeHint => '由字母和数字组成，例如 0G4W2-...';

  @override
  String get syncSetupNeedFolder => '请先选择文件夹。';

  @override
  String get syncSetupNeedCode => '请先输入来自另一台设备的配对码。';

  @override
  String get syncSetupGo => '开启同步';

  @override
  String get syncCodeInvalid => '该配对码无效。配对码由 26 个字母和数字组成，短横线和空格不影响。';

  @override
  String get syncCodeCopy => '复制';

  @override
  String get syncCodePaste => '粘贴';

  @override
  String get syncCodeCopied => '配对码已复制。';

  @override
  String get syncStatusIdle => '可以同步。';

  @override
  String get syncStatusRunning => '正在同步...';

  @override
  String get syncStatusUpToDate => '已是最新。';

  @override
  String get syncStatusPartial => '已同步，但部分设备没有响应';

  @override
  String syncStatusPartialBody(String devices) {
    return '没有响应：$devices。稍后会再次尝试。';
  }

  @override
  String get syncStatusUnreachable => '无法连接到你的其他设备';

  @override
  String get syncStatusUnreachableLan =>
      '请确认其他设备已开机、已打开 TaskFlow，并连接在同一 Wi-Fi 网络。不会丢失任何内容，更改会等到可以发送时再发送。';

  @override
  String get syncStatusUnreachableFolder =>
      '请确认该文件夹可用，且负责同步它的工具正在运行。不会丢失任何内容，更改会等到可以发送时再发送。';

  @override
  String get syncStatusUpdate => '请更新此设备上的 TaskFlow 以同步';

  @override
  String get syncStatusUpdateBody => '另一台设备运行的是更新版本。不会丢失任何内容，此设备会等到更新后再同步。';

  @override
  String get syncStatusCatchingUp => '正在与你的其他设备对齐';

  @override
  String get syncStatusCatchingUpBody =>
      '此设备已离线很长时间。它在发送任何内容之前会先读取一份最新副本，以免已删除的旧内容重新出现。';

  @override
  String get syncStatusFailed => '同步未成功';

  @override
  String get syncStatusFailedBody => '请再次点击“立即同步”。如果仍然失败，请复制下方的对比数据并反馈。';

  @override
  String get syncNeverSynced => '尚未同步。';

  @override
  String syncLastSync(DateTime date, DateTime time) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return '上次同步：$dateString $timeString。';
  }

  @override
  String get syncNow => '立即同步';

  @override
  String get syncNowRunning => '同步正在进行中。';

  @override
  String get syncClockTitle => '时钟问题';

  @override
  String get syncClockBody =>
      '来自时钟快了一天以上的设备的更改会被暂缓处理，以免一个错误的时钟干扰其他设备。请校正该设备的日期和时间，然后点击“立即同步”。等待期间不会丢失任何内容。';

  @override
  String get syncDevicesTitle => '设备';

  @override
  String get syncThisDevice => '此设备';

  @override
  String get syncNameSave => '保存名称';

  @override
  String get syncDeviceNone => '还没有其他设备。请在你的另一台设备上用相同的配对码设置同步。';

  @override
  String syncDeviceSeen(DateTime date, DateTime time) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return '上次在线：$dateString $timeString';
  }

  @override
  String get syncDeviceStale => '很久没有出现。如果不再使用，可以将其移除。';

  @override
  String get syncDeviceNewer => '运行的版本比此设备更新。';

  @override
  String get syncDeviceOlder => '运行的版本较旧。它需要更新。';

  @override
  String get syncDeviceForget => '移除';

  @override
  String syncForgetTitle(String name) {
    return '移除 $name？';
  }

  @override
  String get syncForgetBody =>
      '其他设备在清理旧的删除记录之前将不再等待它。如果它隔了很久才回来，会先从最新副本追赶同步。此设备上的内容不会被删除。';

  @override
  String get syncPlatformWindows => 'Windows 电脑';

  @override
  String get syncPlatformAndroid => 'Android 手机';

  @override
  String get syncPlatformOther => '设备';

  @override
  String get syncNearbyTitle => '在此网络中发现';

  @override
  String get syncNearbyNone => '尚未发现任何设备。请在另一台设备上打开 TaskFlow，并等待几秒钟。';

  @override
  String get syncAddressTitle => '按地址添加设备';

  @override
  String get syncAddressBody => '有些 Wi-Fi 网络会阻止设备互相发现。请输入另一台设备上显示的地址。';

  @override
  String syncMyAddresses(String addresses) {
    return '可通过以下地址访问此设备：$addresses';
  }

  @override
  String get syncAddressLabel => '地址';

  @override
  String get syncAddressHint => '192.168.1.20:47601';

  @override
  String get syncAddressAdd => '添加';

  @override
  String get syncAddressRemove => '移除';

  @override
  String get syncAddressInvalid => '这不是类似 192.168.1.20:47601 的地址。';

  @override
  String get syncCodeTitle => '配对码';

  @override
  String get syncCodeBody => '请在你的其他设备上输入此配对码。任何持有它的人都可以读取你同步的数据。';

  @override
  String get syncCodeHidden => '*****-*****-*****-*****-*****-*';

  @override
  String get syncCodeShow => '显示';

  @override
  String get syncCodeHide => '隐藏';

  @override
  String get syncHealthTitle => '健康状况';

  @override
  String get syncHealthNothingWaiting => '没有等待发送的内容。';

  @override
  String syncHealthWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '有 $count 项更改等待发送。',
    );
    return '$_temp0';
  }

  @override
  String syncHealthDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '出于安全考虑保留了 $count 个已删除的项目。',
    );
    return '$_temp0';
  }

  @override
  String syncHealthHeldBack(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '暂缓处理来自其他设备的 $count 项更改。',
    );
    return '$_temp0';
  }

  @override
  String syncHealthReplaced(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '保留了 $count 个被替换的笔记版本。',
    );
    return '$_temp0';
  }

  @override
  String get syncHealthDailyNone => '尚无每日核对记录。';

  @override
  String syncHealthDailyMatch(int matched, int total) {
    return '上次每日核对：$total 台设备中有 $matched 台数据一致。';
  }

  @override
  String syncHealthDailyDiffer(int differing, int total) {
    return '上次每日核对：$total 台设备中有 $differing 台数据不一致。这可能只是延迟；请在下次同步后再看一次。';
  }

  @override
  String get syncCompareCopy => '复制对比数据';

  @override
  String get syncCompareCopied => '对比数据已复制。';

  @override
  String get syncAttnTitle => '需要留意';

  @override
  String get syncAttnNone => '没有需要你关注的内容。';

  @override
  String syncAttnRejected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '来自其他设备的 $count 个文件无法打开。',
    );
    return '$_temp0';
  }

  @override
  String get syncAttnRejectedWhy =>
      '通常是各设备的配对码不同。请检查每台设备使用的是否为同一个配对码。没有任何内容被更改或删除。';

  @override
  String syncAttnIncomplete(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '有 $count 个文件仍在复制中。',
    );
    return '$_temp0';
  }

  @override
  String get syncAttnIncompleteWhy => '负责同步该文件夹的工具尚未完成。下次同步时会再次读取。';

  @override
  String syncAttnHeld(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '有 $count 个文件因版本不同而被保留。',
    );
    return '$_temp0';
  }

  @override
  String get syncAttnHeldWhy =>
      '另一台设备运行的 TaskFlow 版本不同。这些更改会被保留，待两台设备版本一致后再应用。';

  @override
  String syncAttnItem(String kind, String name) {
    return '$kind：$name';
  }

  @override
  String get syncKindTask => '任务';

  @override
  String get syncKindSubtask => '子任务';

  @override
  String get syncKindProject => '项目';

  @override
  String get syncKindArea => '领域';

  @override
  String get syncKindTag => '标签';

  @override
  String get syncKindTaskTag => '任务上的标签';

  @override
  String get syncKindRepeat => '重复规则';

  @override
  String get syncKindRepeatException => '重复例外';

  @override
  String get syncKindReminder => '提醒';

  @override
  String get syncKindOther => '项目';

  @override
  String get syncFieldNotes => '笔记';

  @override
  String get syncFieldDescription => '描述';

  @override
  String get syncFieldOther => '文字';

  @override
  String syncConflictBody(String field) {
    return '两台设备同时更改了$field。当前显示的是较晚的更改。这个较早的版本保留在此，你可以将其复制回去：';
  }

  @override
  String get syncConflictEmpty => '（空）';

  @override
  String get syncParkedClock => '由时钟快了一天以上的设备发送。在其时钟校正之前暂缓处理。';

  @override
  String get syncParkedMissingParent => '正在等待它所属的项目或任务。等对方到达后会自动应用。';

  @override
  String get syncParkedAwaitingSurvivor => '正在等待与重复项合并。会自动应用。';

  @override
  String get syncParkedQuarantine => '由离线很久的设备发送。已暂缓处理，以免已删除的内容重新出现。';

  @override
  String get syncParkedConstraint =>
      '因与此设备上的内容冲突（例如名称相同）而无法应用。它已被保留，没有任何内容被删除。';

  @override
  String get syncOffTitle => '关闭同步';

  @override
  String get syncOffBody =>
      '停止此设备上的同步并忘记配对码。你的数据会保留在这里。其他设备最多会继续等待此设备 83 天；在它们上使用“移除”即可停止等待。';

  @override
  String get syncOffButton => '关闭此设备上的同步';

  @override
  String get syncOffConfirmTitle => '关闭同步？';

  @override
  String get syncOffConfirmBody => '此设备将停止同步并忘记配对码。要再次同步，需要重新输入配对码。';

  @override
  String get syncOffConfirm => '关闭';

  @override
  String get calToday => '今天';

  @override
  String get calAddTask => '添加任务';

  @override
  String get calPreviousWeek => '上一周';

  @override
  String get calNextWeek => '下一周';

  @override
  String get calPreviousDays => '前三天';

  @override
  String get calNextDays => '后三天';

  @override
  String get calPreviousDay => '前一天';

  @override
  String get calNextDay => '后一天';

  @override
  String calRangeTitle(DateTime start, DateTime end) {
    final intl.DateFormat startDateFormat = intl.DateFormat.MMMd(localeName);
    final String startString = startDateFormat.format(start);
    final intl.DateFormat endDateFormat = intl.DateFormat.yMMMd(localeName);
    final String endString = endDateFormat.format(end);

    return '$startString 至 $endString';
  }

  @override
  String calDayTitle(DateTime date) {
    final intl.DateFormat dateDateFormat =
        intl.DateFormat.yMMMMEEEEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String calWeekNumber(int week) {
    return '第 $week 周';
  }

  @override
  String get calFilterTasks => '任务';

  @override
  String get calFilterRepeating => '重复';

  @override
  String get calFilterFocus => '专注时段';

  @override
  String get calMoreLabel => '筛选和更多';

  @override
  String get calAllDay => '全天';

  @override
  String calAllDayMore(int count) {
    return '另有 $count 项';
  }

  @override
  String get calFocusUntitled => '专注时段';

  @override
  String calTime(DateTime time) {
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return '$timeString';
  }

  @override
  String calHour(DateTime time) {
    final intl.DateFormat timeDateFormat = intl.DateFormat.j(localeName);
    final String timeString = timeDateFormat.format(time);

    return '$timeString';
  }

  @override
  String calTimeRange(DateTime start, DateTime end) {
    final intl.DateFormat startDateFormat = intl.DateFormat.jm(localeName);
    final String startString = startDateFormat.format(start);
    final intl.DateFormat endDateFormat = intl.DateFormat.jm(localeName);
    final String endString = endDateFormat.format(end);

    return '$startString 至 $endString';
  }

  @override
  String calDayLabel(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat('E d', localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String calDaySemantics(DateTime date, String isToday, int count) {
    final intl.DateFormat dateDateFormat =
        intl.DateFormat.MMMMEEEEd(localeName);
    final String dateString = dateDateFormat.format(date);

    String _temp0 = intl.Intl.selectLogic(
      isToday,
      {
        'yes': '，今天',
        'other': '',
      },
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个任务',
      zero: '没有安排',
    );
    return '$dateString$_temp0，$_temp1';
  }

  @override
  String calDayTotals(int count, String time) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个任务',
    );
    return '$_temp0，$time';
  }

  @override
  String calBlockLabel(String kind, String title, String range) {
    String _temp0 = intl.Intl.selectLogic(
      kind,
      {
        'focus': '专注时段，$title，$range',
        'repeat': '$title，重复，$range',
        'done': '$title，已完成，$range',
        'other': '$title，$range',
      },
    );
    return '$_temp0';
  }

  @override
  String calGridLabel(DateTime date) {
    final intl.DateFormat dateDateFormat =
        intl.DateFormat.MMMMEEEEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '自 $dateString 起的时间网格';
  }

  @override
  String calSlotLabel(DateTime day, DateTime time) {
    final intl.DateFormat dayDateFormat = intl.DateFormat.EEEE(localeName);
    final String dayString = dayDateFormat.format(day);
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return '放置在 $dayString $timeString';
  }

  @override
  String get calMoveEarlier => '提前 15 分钟';

  @override
  String get calMoveLater => '推迟 15 分钟';

  @override
  String get calMovePreviousDay => '移到前一天';

  @override
  String get calMoveNextDay => '移到后一天';

  @override
  String get calLonger => '延长 15 分钟';

  @override
  String get calShorter => '缩短 15 分钟';

  @override
  String get calStripLabel => '本周的每一天';

  @override
  String calStripWeekday(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.E(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String calStripDay(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.d(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String get calEmptyPointer => '此视图中没有安排。在某一天上拖动即可添加时间块。';

  @override
  String get calEmptyTouch => '此视图中没有安排。点击某个时间即可添加时间块。';

  @override
  String get calLoadErrorTitle => '无法加载日历';

  @override
  String get calLoadError => '你的任务是安全的。请稍后重试。';

  @override
  String get calRetry => '重试';

  @override
  String get calCreateTitle => '新建任务';

  @override
  String calCreateWhen(DateTime date, String range) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString，$range';
  }

  @override
  String get calCreateLabel => '任务标题';

  @override
  String get calCreateHint => '这是什么？';

  @override
  String get calCreateAdd => '添加';

  @override
  String get calCreateCancel => '取消';

  @override
  String get calCreateNeedsTitle => '请先输入标题。';

  @override
  String get calEditorStart => '开始于';

  @override
  String get calEditorLength => '时长';

  @override
  String get calEditorLengthInvalid => '请输入如 45m 或 1h 30m 的时长。';

  @override
  String get calEditorInvalid => '请设置在午夜之前结束的开始时间和时长。';

  @override
  String get calEditorSave => '保存';

  @override
  String get calEditorOpen => '打开任务';

  @override
  String get calEditorComplete => '标记完成';

  @override
  String get calEditorReopen => '标记未完成';

  @override
  String get calEditorUnschedule => '从日历中移除';

  @override
  String calToastScheduled(String title) {
    return '已安排 $title。';
  }

  @override
  String calToastMoved(String title) {
    return '已移动 $title。';
  }

  @override
  String calToastResized(String title) {
    return '已更改 $title 的时长。';
  }

  @override
  String calToastUpdated(String title) {
    return '已更新 $title。';
  }

  @override
  String calToastUnscheduled(String title) {
    return '已将 $title 从日历中移除。';
  }

  @override
  String calToastMovedToDay(String title) {
    return '已将 $title 移到另一天。';
  }

  @override
  String calToastAdded(String title) {
    return '已添加 $title。';
  }

  @override
  String calToastDone(String title) {
    return '已将 $title 标记为完成。';
  }

  @override
  String calToastReopened(String title) {
    return '已将 $title 标记为未完成。';
  }

  @override
  String get calModeLabel => '日历视图';

  @override
  String get calModeWeek => '周';

  @override
  String get calModeMonth => '月';

  @override
  String calMonthTitle(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMM(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String get calPreviousMonth => '上个月';

  @override
  String get calNextMonth => '下个月';

  @override
  String calMonthGridLabel(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMM(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString所在月份';
  }

  @override
  String get calOverdue => '已逾期';

  @override
  String calMonthMore(int count) {
    return '另有 $count 项';
  }

  @override
  String calMonthCellLabel(DateTime date, String isToday, int count,
      String density, String overdue) {
    final intl.DateFormat dateDateFormat =
        intl.DateFormat.MMMMEEEEd(localeName);
    final String dateString = dateDateFormat.format(date);

    String _temp0 = intl.Intl.selectLogic(
      isToday,
      {
        'yes': '，今天',
        'other': '',
      },
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个任务',
      zero: '没有安排',
    );
    String _temp2 = intl.Intl.selectLogic(
      density,
      {
        'none': '',
        'light': '，负荷较轻',
        'moderate': '，负荷适中',
        'heavy': '，负荷较重',
        'other': '，负荷很重',
      },
    );
    String _temp3 = intl.Intl.selectLogic(
      overdue,
      {
        'yes': '，有逾期',
        'other': '',
      },
    );
    return '$dateString$_temp0，$_temp1$_temp2$_temp3';
  }

  @override
  String get calMonthEmpty => '本月没有安排。选择某一天即可添加任务。';

  @override
  String calMonthSummary(String summary) {
    return '本月：$summary';
  }

  @override
  String calDetailTitle(DateTime date) {
    final intl.DateFormat dateDateFormat =
        intl.DateFormat.MMMMEEEEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String get calDetailEmptyTitle => '没有安排';

  @override
  String get calDetailEmpty => '这一天没有内容。';

  @override
  String get calDetailAdd => '添加任务';

  @override
  String get calDetailRepeats => '重复';

  @override
  String get calDetailMove => '改到其他日期';

  @override
  String calDetailMoveTo(String title) {
    return '将 $title 改到其他日期';
  }

  @override
  String get energyTitle => '精力时段';

  @override
  String get energyBack => '返回';

  @override
  String get energyIntro => '标出一天中你精力充沛、良好或较低的时段。每日计划会将它们显示在日程背后。';

  @override
  String get energyLevelPeak => '精力高峰';

  @override
  String get energyLevelGood => '精力良好';

  @override
  String get energyLevelLow => '精力较低';

  @override
  String get energyShortPeak => '高峰';

  @override
  String get energyShortGood => '良好';

  @override
  String get energyShortLow => '较低';

  @override
  String energyZoneSemantics(String level, String range) {
    return '$level，$range';
  }

  @override
  String energyNow(String level, String range) {
    return '现在：$level，$range';
  }

  @override
  String get energyNowNone => '没有时段覆盖当前时间。';

  @override
  String get energyTimelineLabel => '24 小时精力时段';

  @override
  String energyLevelField(String range) {
    return '精力水平，$range';
  }

  @override
  String get energyStart => '开始';

  @override
  String get energyEnd => '结束';

  @override
  String energyFieldLabel(String field, String range) {
    return '$field，$range';
  }

  @override
  String energyRemove(String range) {
    return '移除时段 $range';
  }

  @override
  String get energyAdd => '添加时段';

  @override
  String get energyAddFull => '全天都已覆盖。请缩短某个时段以腾出空间。';

  @override
  String get energyUseDefault => '使用默认配置';

  @override
  String get energyEmptyTitle => '还没有精力时段';

  @override
  String get energyEmptyBody => '添加你工作效率最高的时段，或从合理的默认设置开始：上午高、下午低、晚上良好。';

  @override
  String get energyProblemTitle => '未做该更改';

  @override
  String energyOverlap(
      String levelA, String rangeA, String levelB, String rangeB) {
    return '时段不能重叠：$levelA，$rangeA 与 $levelB，$rangeB。未做任何更改。';
  }

  @override
  String get energyInvalidRange => '结束时间必须晚于开始时间。';

  @override
  String energyToastRemoved(String level, String range) {
    return '已移除 $level，$range。';
  }

  @override
  String get energyToastReset => '已重置为默认配置。';

  @override
  String get energyLoadErrorTitle => '无法加载精力时段';

  @override
  String get energyLoadError => '你的时段是安全的。请稍后重试。';

  @override
  String get energyRowTitle => '精力时段';

  @override
  String get energyRowBody => '你精力高低的时段，用于规划一天';

  @override
  String get energySectionTitle => '规划';

  @override
  String get planTitle => '每日计划';

  @override
  String get planPickDay => '选择日期';

  @override
  String get planNow => '现在';

  @override
  String get planEnergyLink => '精力时段';

  @override
  String get planFromCalendar => '规划这一天';

  @override
  String get planCapacityTitle => '容量';

  @override
  String planCapacityLine(String planned, String available) {
    return '已规划 $planned，可用 $available';
  }

  @override
  String planCapacityWindow(String window) {
    return '$window';
  }

  @override
  String planCapacityBar(String planned, String available) {
    return '已规划 $planned，可用 $available';
  }

  @override
  String planCapacityFree(String time) {
    return '空闲 $time';
  }

  @override
  String planCapacityOver(String time) {
    return '超出 $time';
  }

  @override
  String get planOverCommittedTitle => '你规划的内容超出了一天的容量';

  @override
  String planOverCommitted(String planned, String available) {
    return '已规划 $planned，而工作日只有 $available。请将某些内容移到其他日期，或缩短某个时间块。';
  }

  @override
  String planDoubleBooked(String time) {
    return '$time 时间冲突：时间块重叠。';
  }

  @override
  String planPeakOver(String asked, String exists) {
    return '高峰精力时段内规划了 $asked，但这类时段只有 $exists。';
  }

  @override
  String get planUnscheduledTitle => '未安排的任务';

  @override
  String get planSheetHandle => '调整未安排任务列表的大小';

  @override
  String get planUnscheduledTabs => '按优先级筛选';

  @override
  String get planTabAll => '全部';

  @override
  String get planTabHigh => '高';

  @override
  String get planTabMedium => '中';

  @override
  String get planTabLow => '低';

  @override
  String get planUnscheduledEmpty => '这一天没有需要安排的内容了。';

  @override
  String get planTabEmpty => '此优先级下没有内容。';

  @override
  String planPlaceLabel(String title) {
    return '将 $title 放到这一天';
  }

  @override
  String get planNoEstimate => '无预计时长';

  @override
  String planOpenCandidates(int count) {
    return '未安排（$count）';
  }

  @override
  String planPlacing(String title) {
    return '请为 $title 选择时间。';
  }

  @override
  String get planPlacingCancel => '取消';

  @override
  String get planEmptyPointer => '还没有安排任何内容。将列表中的任务拖到网格上，或选中任务后选择时间。';

  @override
  String get planEmptyTouch => '还没有安排任何内容。打开列表，选择任务，然后点击一个时间。';

  @override
  String get planBackToList => '返回列表';

  @override
  String get planLoadErrorTitle => '无法加载计划';

  @override
  String get planLoadError => '你的任务是安全的。请稍后重试。';

  @override
  String get viewmodeLabel => '视图';

  @override
  String get viewmodeList => '列表';

  @override
  String get viewmodeBoard => '看板';

  @override
  String get kanbanBoardLabel => '按状态分列的任务看板';

  @override
  String get kanbanMovePrevious => '移到上一列';

  @override
  String get kanbanMoveNext => '移到下一列';

  @override
  String get kanbanMoveUp => '在列中上移';

  @override
  String get kanbanMoveDown => '在列中下移';

  @override
  String get kanbanDropHere => '拖放到此处';

  @override
  String get kanbanEmptyOpen => '这里还没有内容。';

  @override
  String get kanbanEmptyClosed => '最近没有已关闭的任务。';

  @override
  String kanbanClosedNote(int days) {
    return '“已完成”和“已取消”显示最近 $days 天的内容。';
  }

  @override
  String kanbanMovedTo(String title, String column) {
    return '已将 $title 移到 $column。';
  }

  @override
  String get kanbanMoveStale => '该任务在别处发生了变化，因此未移动。看板显示的是它现在的状态。';

  @override
  String get kanbanMoveFailed => '无法移动该任务，它仍在原处。';

  @override
  String kanbanCardLabel(String title, String column) {
    return '$title，$column';
  }

  @override
  String kanbanCardMenu(String title) {
    return '$title 的操作';
  }

  @override
  String get kanbanMoveToColumn => '移到列';

  @override
  String get kanbanAddTask => '添加任务';

  @override
  String kanbanAddLabel(String column) {
    return '在 $column 中新建任务';
  }

  @override
  String get kanbanAddHint => '任务标题';

  @override
  String get kanbanAddCancel => '取消添加任务';

  @override
  String get tasktableViewName => '表格';

  @override
  String get tasktableLabel => '任务表格';

  @override
  String get tasktableColTask => '任务';

  @override
  String get tasktableColProject => '项目';

  @override
  String get tasktableColTags => '标签';

  @override
  String get tasktableColPriority => '优先级';

  @override
  String get tasktableColDue => '截止';

  @override
  String get tasktableColEstimate => '预计';

  @override
  String get tasktableColStatus => '状态';

  @override
  String get tasktableColSubtasks => '子任务';

  @override
  String get tasktableSelectAll => '选择所有任务';

  @override
  String tasktableHeaderAsc(String column) {
    return '$column，升序排列';
  }

  @override
  String tasktableHeaderDesc(String column) {
    return '$column，降序排列';
  }

  @override
  String get tasktableWiden => '加宽此列';

  @override
  String get tasktableNarrow => '收窄此列';

  @override
  String tasktableEditStatus(String title) {
    return '$title 的状态';
  }

  @override
  String tasktableEditPriority(String title) {
    return '$title 的优先级';
  }

  @override
  String tasktableEditEstimate(String title) {
    return '$title 的预计时长';
  }

  @override
  String get tasktableEstimateHint => '例如 45m 或 1h 30m';

  @override
  String get tasktableEstimateInvalid => '请输入如 45m 或 1h 30m 的时长。';

  @override
  String tasktableStatusSet(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已更新 $count 个任务的状态。',
    );
    return '$_temp0';
  }

  @override
  String tasktableEstimateSet(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已更新 $count 个任务的预计时长。',
    );
    return '$_temp0';
  }

  @override
  String tasktableCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个任务',
    );
    return '$_temp0';
  }

  @override
  String get tasktableTooNarrow => '表格需要更宽的窗口，因此任务以列表形式显示。';

  @override
  String get capparseHeading => '在你的文字中识别到';

  @override
  String get capparseTeach =>
      '自然输入即可，例如：tomorrow at 4pm、p1 至 p5、+项目、@标签、#分类、~30m、every weekday。';

  @override
  String get capparseTypeDate => '日期';

  @override
  String get capparseTypeTime => '时间';

  @override
  String get capparseTypeEstimate => '预计时长';

  @override
  String get capparseTypePriority => '优先级';

  @override
  String get capparseTypeProject => '项目';

  @override
  String get capparseTypeTag => '标签';

  @override
  String get capparseTypeCategory => '分类';

  @override
  String get capparseTypeRepeat => '重复';

  @override
  String get capparseStateDetected => '已识别';

  @override
  String get capparseStateConfirmed => '已确认';

  @override
  String get capparseStateRejected => '保留为文字';

  @override
  String get capparseStateChoose => '需要你选择';

  @override
  String get capparseHintDetected => '按 Enter 确认，按 Delete 保留为文字。';

  @override
  String get capparseHintConfirmed => '按 Delete 保留为文字。';

  @override
  String get capparseHintRejected => '按 Enter 重新使用。';

  @override
  String get capparseHintChoose => '按 Enter 进行选择。';

  @override
  String capparseChipSemantic(
      String type, String value, String state, String hint) {
    return '$type，$value，$state。$hint';
  }

  @override
  String capparseRemove(String type) {
    return '将$type保留为文字';
  }

  @override
  String capparseNewProject(String name) {
    return '新项目 $name';
  }

  @override
  String capparseCreateProject(String name) {
    return '创建项目 $name';
  }

  @override
  String capparseUseReading(String value) {
    return '使用 $value';
  }

  @override
  String get capparseKeepText => '保留为文字';

  @override
  String capparseChoiceMenu(String type) {
    return '选择$type';
  }

  @override
  String capparseDestinationNew(String name) {
    return '将放入新项目 $name';
  }

  @override
  String get capparseNeedsTitle => '除了上面识别到的详细信息，请补充任务本身是什么。';

  @override
  String capparseRepeatOffer(String frequency) {
    return '要设为重复吗？识别到：$frequency。';
  }

  @override
  String get capparseRepeatAction => '设置重复';

  @override
  String get habitsTitle => '习惯';

  @override
  String get habitsAdd => '添加习惯';

  @override
  String habitsSummaryToday(int done, int due) {
    return '今天到期的 $due 项中已完成 $done 项';
  }

  @override
  String get habitsSummaryNoneDue => '今天没有到期的项目';

  @override
  String habitsSummaryStreaks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个进行中的连续记录',
    );
    return '$_temp0';
  }

  @override
  String habitsSummaryArchived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个已归档的习惯',
    );
    return '$_temp0';
  }

  @override
  String get habitsSummarySeparator => '，';

  @override
  String habitsShowArchived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '显示 $count 个已归档的习惯',
    );
    return '$_temp0';
  }

  @override
  String get habitsHideArchived => '隐藏已归档的习惯';

  @override
  String get habitsUnarchive => '恢复到列表';

  @override
  String get habitsAllArchived => '所有习惯都已归档。在下方恢复一个即可再次追踪。';

  @override
  String get habitsColHabit => '习惯';

  @override
  String get habitsColStreak => '连续天数';

  @override
  String get habitsColBest => '最佳';

  @override
  String get habitsColRate => '完成率';

  @override
  String habitsColDays(int days) {
    return '最近 $days 天';
  }

  @override
  String habitsDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 天',
    );
    return '$_temp0';
  }

  @override
  String habitsStreakDay(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '第 $count 天',
      zero: '准备开始第 1 天',
    );
    return '$_temp0';
  }

  @override
  String habitsStreakLine(String current, String best) {
    return '连续：$current，最佳 $best';
  }

  @override
  String habitsStreakLineRest(String current, String best) {
    return '连续：$current，最佳 $best。今天无需完成。';
  }

  @override
  String habitsRateText(int percent) {
    return '$percent%';
  }

  @override
  String habitsRateSemantics(int percent, int days) {
    return '最近 $days 天的完成率为 $percent%';
  }

  @override
  String habitsToggleLabel(String name) {
    return '今天已完成：$name';
  }

  @override
  String get habitsAtRisk => '有中断风险';

  @override
  String habitsNudgeOne(String name, int day) {
    return '$name 今天要完成。完成后它的连续天数将到第 $day 天。';
  }

  @override
  String habitsNudgeMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '今天有 $count 个正在连续的习惯要完成。',
    );
    return '$_temp0完成它们，连续就会继续。';
  }

  @override
  String get habitsNudgeHide => '今天不再显示';

  @override
  String habitsChallengeBadge(int done, int target) {
    return '挑战 $done/$target';
  }

  @override
  String habitsStripLabel(String name, int days) {
    return '$name，最近 $days 天';
  }

  @override
  String habitsCellLabel(DateTime date, String state) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString，$state';
  }

  @override
  String get habitsStateDone => '已完成';

  @override
  String get habitsStateSkipped => '已跳过';

  @override
  String get habitsStateMissed => '已错过';

  @override
  String get habitsStateNotScheduled => '未安排';

  @override
  String get habitsStateFuture => '待完成';

  @override
  String habitsMenuLabel(String name) {
    return '$name 的操作';
  }

  @override
  String get habitsMenuDay => '记录或跳过某一天';

  @override
  String get habitsMenuEdit => '编辑';

  @override
  String get habitsMenuMoveUp => '上移';

  @override
  String get habitsMenuMoveDown => '下移';

  @override
  String get habitsMenuArchive => '归档';

  @override
  String get habitsMenuDelete => '删除';

  @override
  String get habitsCancel => '取消';

  @override
  String get habitsClose => '关闭';

  @override
  String get habitsRetry => '重试';

  @override
  String get habitsLoadErrorTitle => '无法加载你的习惯';

  @override
  String get habitsLoadError => '没有丢失任何内容。请稍后重试。';

  @override
  String get habitsEmptyTitle => '记录你重复做的习惯';

  @override
  String get habitsEmptyBody => '习惯是你在每周选定的日子里做的事。每天打卡，连续天数和完成率会根据你完成的日子自动计算。';

  @override
  String get habitsStartersTitle => '或从下面选一个开始';

  @override
  String habitsStarterAdd(String name) {
    return '添加 $name';
  }

  @override
  String get habitsStarterWater => '喝水';

  @override
  String get habitsStarterWalk => '散步';

  @override
  String get habitsStarterRead => '阅读';

  @override
  String get habitsStarterStretch => '拉伸';

  @override
  String get habitsStarterJournal => '写日记';

  @override
  String habitsDayTitle(String name) {
    return '为 $name 记录一天';
  }

  @override
  String get habitsDayDate => '日期';

  @override
  String habitsDayState(String state) {
    return '这一天：$state';
  }

  @override
  String get habitsDayMarkDone => '标记完成';

  @override
  String get habitsDayRemoveDone => '取消完成';

  @override
  String get habitsDaySkip => '跳过这一天';

  @override
  String get habitsDayUpdateSkip => '更新跳过';

  @override
  String get habitsDayRemoveSkip => '取消跳过';

  @override
  String get habitsSkipReason => '原因';

  @override
  String get habitsSkipReasonHint => '出差、生病、休息日';

  @override
  String habitsToastDone(String name, DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '已将 $name 在 $dateString 标记为完成';
  }

  @override
  String habitsToastRemoved(String name, DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '已取消 $name 在 $dateString 的完成记录';
  }

  @override
  String habitsToastSkipped(String name, DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '已跳过 $name（$dateString）';
  }

  @override
  String habitsToastUnskipped(String name, DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '已取消 $name 在 $dateString 的跳过';
  }

  @override
  String habitsToastArchived(String name) {
    return '已归档 $name';
  }

  @override
  String habitsToastUnarchived(String name) {
    return '$name 已回到列表';
  }

  @override
  String habitsToastDeleted(String name) {
    return '已删除 $name';
  }

  @override
  String habitsDeleteTitle(String name) {
    return '删除 $name？';
  }

  @override
  String get habitsDeleteMessage => '该习惯及其历史记录将从列表中移除。几分钟内你可以撤销。';

  @override
  String get habitsDeleteConfirm => '删除习惯';

  @override
  String get habitsDeleteCompletions => '已完成的日子';

  @override
  String get habitsDeleteSkips => '已跳过的日子';

  @override
  String get habitsDeleteChallenges => '挑战';

  @override
  String get habitsFormTitleNew => '新建习惯';

  @override
  String get habitsFormTitleEdit => '编辑习惯';

  @override
  String get habitsFormResize => '调整习惯表单大小';

  @override
  String get habitsFormCreate => '添加习惯';

  @override
  String get habitsFormMoreShow => '更多选项';

  @override
  String get habitsFormMoreHide => '收起选项';

  @override
  String get habitsFormSave => '保存';

  @override
  String get habitsFieldName => '名称';

  @override
  String get habitsFieldDescription => '描述';

  @override
  String get habitsFieldOptional => '可选';

  @override
  String get habitsFieldDays => '重复日';

  @override
  String get habitsFieldColour => '颜色';

  @override
  String get habitsFieldIcon => '图标';

  @override
  String get habitsFieldStart => '开始日期';

  @override
  String get habitsFieldReminder => '提醒时间';

  @override
  String get habitsReminderNone => '无提醒';

  @override
  String get habitsFieldShields => '保护盾';

  @override
  String get habitsShieldsHelp => '一面保护盾可以抵消一天的漏做，使连续天数不中断。';

  @override
  String get habitsFieldStack => '在此之后做';

  @override
  String get habitsStackNone => '前面没有习惯';

  @override
  String get habitsStackCycle => '这会让习惯首尾相接形成循环。';

  @override
  String get habitsErrorNameRequired => '请为习惯填写名称。';

  @override
  String habitsErrorNameTooLong(int max) {
    return '最多 $max 个字符。';
  }

  @override
  String get habitsErrorDaysRequired => '请至少选择一天。';

  @override
  String get habitsMenuDetail => '打开详情';

  @override
  String get habitsMenuChallenge => '开始挑战';

  @override
  String get habitsRoutineLink => '每日例程';

  @override
  String get habitdBack => '所有习惯';

  @override
  String get habitdEdit => '编辑';

  @override
  String get habitdUnavailableAction => '前往习惯';

  @override
  String get habitdRetry => '重试';

  @override
  String get habitdChartError => '此部分无法绘制。你的数据是安全的。';

  @override
  String get habitdFactStreak => '当前连续天数';

  @override
  String get habitdFactLongest => '最长连续天数';

  @override
  String get habitdFactTotal => '累计完成次数';

  @override
  String get habitdFactRate => '最近 30 天';

  @override
  String get habitdFactBestDay => '最佳星期';

  @override
  String get habitdFactShields => '已使用的保护盾';

  @override
  String get habitdFactNone => '暂无';

  @override
  String habitdBestDayValue(String day, int done, int eligible) {
    return '$day，$eligible 次中完成 $done 次';
  }

  @override
  String habitdShieldsValue(int used, int total) {
    return '$used/$total';
  }

  @override
  String get habitdCalendarTitle => '日历';

  @override
  String get habitdYearPrev => '上一年';

  @override
  String get habitdYearNext => '下一年';

  @override
  String get habitdPickDay => '选择日期';

  @override
  String habitdHeatmapLabel(int year, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '完成 $count 天',
    );
    return '$year：$_temp0';
  }

  @override
  String get habitdCalendarEmpty => '此习惯还没有任何记录。请在列表中打卡，或在上方选择一天来填充日历。';

  @override
  String get habitdLegendDone => '已完成';

  @override
  String get habitdLegendSkipped => '已跳过';

  @override
  String get habitdLegendMissed => '已错过';

  @override
  String get habitdLegendNotScheduled => '未安排';

  @override
  String get habitdWeeklyTitle => '按周';

  @override
  String get habitdMonthlyTitle => '按月';

  @override
  String habitdWeekShort(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String habitdMonthShort(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMM(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String habitdBarWeek(DateTime date, int done, int eligible) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString 起的一周：$eligible 天中完成 $done 天';
  }

  @override
  String habitdBarWeekNone(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString 起的一周：没有需要计算的天数';
  }

  @override
  String habitdBarMonth(DateTime date, int done, int eligible) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMM(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString：$eligible 天中完成 $done 天';
  }

  @override
  String habitdBarMonthNone(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMM(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString：没有需要计算的天数';
  }

  @override
  String get habitdSkipsTitle => '已跳过的日子';

  @override
  String get habitdSkipsEmpty => '没有跳过的日子。';

  @override
  String get habitdSkipNoReason => '未填写原因';

  @override
  String get chalTitle => '挑战';

  @override
  String get chalStart => '开始挑战';

  @override
  String get chalEmpty => '没有进行中的挑战。选择要坚持的天数，并在这里跟踪进度。';

  @override
  String chalProgress(int done, int target) {
    return '$done/$target 天';
  }

  @override
  String chalDaysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '还剩 $count 天',
    );
    return '$_temp0';
  }

  @override
  String chalDates(DateTime start, DateTime end) {
    final intl.DateFormat startDateFormat = intl.DateFormat.MMMd(localeName);
    final String startString = startDateFormat.format(start);
    final intl.DateFormat endDateFormat = intl.DateFormat.MMMd(localeName);
    final String endString = endDateFormat.format(end);

    return '$startString 至 $endString';
  }

  @override
  String get chalDayGridLabel => '挑战的每一天';

  @override
  String chalDayLabel(DateTime date, String state) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString，$state';
  }

  @override
  String get chalAbandon => '放弃挑战';

  @override
  String chalAbandonTitle(String title) {
    return '放弃 $title？';
  }

  @override
  String get chalAbandonMessage => '它会作为“已放弃”移到你过往的挑战中。你已完成的日子会保留。';

  @override
  String get chalAbandonConfirm => '放弃';

  @override
  String chalToastAbandoned(String title) {
    return '已放弃 $title';
  }

  @override
  String get chalHistoryTitle => '过往挑战';

  @override
  String get chalStatusActive => '进行中';

  @override
  String get chalStatusCompleted => '已完成';

  @override
  String get chalStatusFailed => '未完成';

  @override
  String get chalStatusAbandoned => '已放弃';

  @override
  String chalFormTitle(String habit) {
    return '为 $habit 开始挑战';
  }

  @override
  String get chalFormResize => '调整挑战表单大小';

  @override
  String get chalFormCreate => '开始挑战';

  @override
  String get chalFieldTitle => '名称';

  @override
  String get chalFieldTarget => '需完成的天数';

  @override
  String get chalFieldStart => '开始';

  @override
  String get chalFieldEnd => '结束';

  @override
  String chalDefaultTitle(int count) {
    return '$count 天挑战';
  }

  @override
  String get chalErrorTitle => '请为挑战填写名称。';

  @override
  String get chalErrorTarget => '请输入 1 到 366 之间的天数。';

  @override
  String get chalErrorEnd => '结束日期不能早于开始日期。';

  @override
  String get chalErrorWindow => '时间范围短于需完成的天数。';

  @override
  String get routineTitle => '每日例程';

  @override
  String get routineAdd => '添加项目';

  @override
  String get routineHabitsLink => '习惯';

  @override
  String get routineCancel => '取消';

  @override
  String get routineRetry => '重试';

  @override
  String get routineLoadErrorTitle => '无法加载你的例程';

  @override
  String get routineLoadError => '没有丢失任何内容。请稍后重试。';

  @override
  String get routinePrevDay => '前一天';

  @override
  String get routineNextDay => '后一天';

  @override
  String get routineToday => '回到今天';

  @override
  String routineDateLabel(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String routineSummary(int done, int total) {
    return '已完成 $done/$total';
  }

  @override
  String get routineAllArchived => '所有项目都已归档。在下方恢复一个即可再次使用。';

  @override
  String get routineColToday => '今天';

  @override
  String get routineColItem => '项目';

  @override
  String get routineColStreak => '连续天数';

  @override
  String routineColDays(int days) {
    return '最近 $days 天';
  }

  @override
  String routineStreakDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '第 $count 天',
      zero: '准备开始第 1 天',
    );
    return '$_temp0';
  }

  @override
  String routineTargetText(int count) {
    return '每天 $count';
  }

  @override
  String routineCheckLabel(String name) {
    return '已完成：$name';
  }

  @override
  String routineDecrease(String name) {
    return '减少：$name';
  }

  @override
  String routineIncrease(String name) {
    return '增加：$name';
  }

  @override
  String routineValueText(int value, int target) {
    return '$value/$target';
  }

  @override
  String routineValueEdit(String name, int value, int target) {
    return '设置 $name 的数值，当前为 $value/$target';
  }

  @override
  String routineOver(int count) {
    return '超出 $count';
  }

  @override
  String routineHistoryCell(DateTime date, int value, int target) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString：$value/$target';
  }

  @override
  String routineStripLabel(String name, int days) {
    return '$name，最近 $days 天';
  }

  @override
  String get routineHistoryShow => '显示历史';

  @override
  String get routineHistoryHide => '隐藏历史';

  @override
  String routineMenuLabel(String name) {
    return '$name 的操作';
  }

  @override
  String get routineMenuSetValue => '设置数值';

  @override
  String get routineMenuClear => '清除这一天';

  @override
  String get routineMenuEdit => '编辑';

  @override
  String get routineMenuMoveUp => '上移';

  @override
  String get routineMenuMoveDown => '下移';

  @override
  String get routineMenuArchive => '归档';

  @override
  String get routineMenuDelete => '删除';

  @override
  String routineShowArchived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '显示 $count 个已归档的项目',
    );
    return '$_temp0';
  }

  @override
  String get routineHideArchived => '隐藏已归档的项目';

  @override
  String get routineUnarchive => '恢复到列表';

  @override
  String routineToastArchived(String name) {
    return '已归档 $name';
  }

  @override
  String routineToastUnarchived(String name) {
    return '$name 已回到列表';
  }

  @override
  String routineToastDeleted(String name) {
    return '已删除 $name';
  }

  @override
  String routineDeleteTitle(String name) {
    return '删除 $name？';
  }

  @override
  String get routineDeleteMessage => '该项目及其所有记录将从例程中移除。几分钟内你可以撤销。';

  @override
  String get routineDeleteConfirm => '删除项目';

  @override
  String get routineDeleteLogs => '已记录的日子';

  @override
  String get routineEmptyTitle => '每天的简短清单';

  @override
  String get routineEmptyBody =>
      '例程用于记录你每天都做的小事，比如吃维生素或喝八杯水。与习惯不同，它没有每周计划，也没有跳过的日子：每一天都重新开始。如需在选定的日子做事并启用连续天数保护，请使用“习惯”。';

  @override
  String get routineEmptyAction => '添加项目';

  @override
  String get routineEmptyHabits => '前往习惯';

  @override
  String get routineStartersTitle => '或从下面选一个开始';

  @override
  String routineStarterAdd(String name) {
    return '添加 $name';
  }

  @override
  String get routineStarterWater => '喝水';

  @override
  String get routineStarterVitamins => '吃维生素';

  @override
  String get routineStarterStretch => '拉伸';

  @override
  String get routineFormTitleNew => '新建例程项目';

  @override
  String get routineFormTitleEdit => '编辑例程项目';

  @override
  String get routineFormResize => '调整例程项目表单大小';

  @override
  String get routineFormCreate => '添加项目';

  @override
  String get routineFormSave => '保存';

  @override
  String get routineFieldName => '名称';

  @override
  String get routineFieldKind => '类型';

  @override
  String get routineKindCheck => '打钩';

  @override
  String get routineKindCounter => '计数器';

  @override
  String get routineFieldTarget => '每日目标';

  @override
  String get routineFieldIcon => '图标';

  @override
  String get routineFieldColour => '颜色';

  @override
  String get routineFieldOptional => '可选';

  @override
  String get routineErrorNameRequired => '请为项目填写名称。';

  @override
  String routineErrorNameTooLong(int max) {
    return '最多 $max 个字符。';
  }

  @override
  String get routineErrorTarget => '请输入 1 到 9999 之间的整数。';

  @override
  String routineSetValueTitle(String name) {
    return '设置 $name';
  }

  @override
  String routineSetValueHint(int target) {
    return '目标是每天 $target。';
  }

  @override
  String get routineSetValueField => '数值';

  @override
  String get routineSetValueSave => '保存';

  @override
  String get routineErrorValue => '请输入大于等于 0 的整数。';

  @override
  String get routineMiniTitle => '例程';

  @override
  String routineMiniCount(int done, int total) {
    return '$done/$total';
  }

  @override
  String get routineMiniOpen => '打开例程';

  @override
  String get fnotifyTitleShortBreak => '该短暂休息了';

  @override
  String get fnotifyTitleLongBreak => '该长时间休息了';

  @override
  String get fnotifyTitleBreakOver => '休息结束';

  @override
  String get fnotifyBodyWork => '你的专注时段已完成。';

  @override
  String fnotifyBodyWorkTask(String task) {
    return '你已完成在 $task 上的专注时段。';
  }

  @override
  String get fnotifyBodyBreakOver => '准备好开始下一个专注时段了吗？';

  @override
  String get focusTitle => '专注';

  @override
  String get focusHistory => '历史';

  @override
  String get focusSettings => '计时器设置';

  @override
  String get focusPhaseWork => '专注';

  @override
  String get focusPhaseShortBreak => '短休息';

  @override
  String get focusPhaseLongBreak => '长休息';

  @override
  String get focusPhasePaused => '已暂停';

  @override
  String get focusPhaseFocusOver => '专注时间到';

  @override
  String get focusPhaseBreakOver => '休息结束';

  @override
  String get focusPhaseReady => '准备专注';

  @override
  String focusSemantics(String phase) {
    return '$phase';
  }

  @override
  String focusSemanticsTask(String phase, String task) {
    return '$phase，任务：$task';
  }

  @override
  String get focusStart => '开始专注';

  @override
  String get focusPause => '暂停';

  @override
  String get focusResume => '继续';

  @override
  String get focusSkipToBreak => '跳到休息';

  @override
  String get focusSkipBreak => '跳过休息';

  @override
  String get focusStartBreak => '开始休息';

  @override
  String get focusStartNextFocus => '开始专注';

  @override
  String get focusStop => '停止';

  @override
  String focusCycle(int n, int total) {
    return '本组第 $n/$total 个专注时段';
  }

  @override
  String get focusTaskLabel => '要处理的任务';

  @override
  String get focusTaskHint => '无任务（自由时段）';

  @override
  String get focusPickerSearch => '搜索任务';

  @override
  String get focusPickerSearchLabel => '搜索任务';

  @override
  String get focusPickerNoResults => '没有匹配的任务。';

  @override
  String get focusPickerEmpty => '你没有未完成的任务。';

  @override
  String get focusPickerDone => '完成';

  @override
  String get focusPickerClear => '无任务（自由时段）';

  @override
  String get focusRecoveredTitle => '你的计时器已恢复';

  @override
  String focusRecoveredBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '应用关闭期间，有 $count 个阶段已结束并已记录。',
    );
    return '$_temp0';
  }

  @override
  String get focusReviewTitle => '应用关闭期间过去了很长时间';

  @override
  String focusReviewBody(int sessions, String away) {
    String _temp0 = intl.Intl.pluralLogic(
      sessions,
      locale: localeName,
      other: '大约过去了 $away，足够完成 $sessions 个专注时段。',
    );
    return '$_temp0要将它们计入专注时间吗？';
  }

  @override
  String focusReviewCredit(int sessions) {
    String _temp0 = intl.Intl.pluralLogic(
      sessions,
      locale: localeName,
      other: '计入 $sessions 个时段',
    );
    return '$_temp0';
  }

  @override
  String get focusReviewDiscard => '结束且不计入';

  @override
  String focusSwitchBanner(String task) {
    return '有一个时段正在进行。切换到 $task？';
  }

  @override
  String get focusSwitchAction => '切换';

  @override
  String get focusReplaceTitle => '替换当前时段？';

  @override
  String focusReplaceMessage(String task) {
    return '已工作的时间会被保存。将开始一个关于 $task 的新时段。';
  }

  @override
  String get focusReplaceMessageFree => '已工作的时间会被保存。将开始一个新的自由时段。';

  @override
  String get focusReplaceConfirm => '替换';

  @override
  String get focusReplaceCancel => '保留当前时段';

  @override
  String get focusTodayTitle => '今天';

  @override
  String get focusGoalLabel => '每日目标';

  @override
  String focusGoalFigure(String done, String goal) {
    return '$done/$goal';
  }

  @override
  String get focusGoalMet => '已达成目标';

  @override
  String focusStreak(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '专注连续：第 $days 天',
      zero: '专注连续：准备开始第 1 天',
    );
    return '$_temp0';
  }

  @override
  String focusSessionsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个时段',
    );
    return '$_temp0';
  }

  @override
  String get focusTodaySessions => '今天的时段';

  @override
  String get focusTodayEmptyTitle => '今天还没有时段';

  @override
  String get focusTodayEmptyBody => '启动计时器，记录你的第一个时段。';

  @override
  String get focusSessionFree => '自由时段';

  @override
  String get focusSessionStopped => '提前停止';

  @override
  String focusSessionLine(String range, String length) {
    return '$range，$length';
  }

  @override
  String focusSessionDelete(String title) {
    return '删除时段 $title';
  }

  @override
  String focusToastDeleted(String title) {
    return '已删除时段 $title';
  }

  @override
  String get focusSettingsTitle => '计时器设置';

  @override
  String get focusSettingsPresets => '预设';

  @override
  String get focusPresetClassic => '经典 25 / 5 / 15';

  @override
  String get focusPresetShort => '短 15 / 3 / 10';

  @override
  String get focusPresetDeep => '深度 45 / 10 / 20';

  @override
  String get focusPresetLong => '长 90 / 20 / 30';

  @override
  String get focusSettingsWork => '专注时长';

  @override
  String get focusSettingsShort => '短休息';

  @override
  String get focusSettingsLong => '长休息';

  @override
  String get focusSettingsEvery => '每隔几个时段进行一次长休息';

  @override
  String get focusSettingsAuto => '自动开始下一阶段';

  @override
  String get focusSettingsAutoHelp => '关闭时，计时器会停在零点，等你继续。';

  @override
  String get focusSettingsGoal => '每日目标';

  @override
  String get focusSettingsInvalid => '请输入 1 分钟到 4 小时之间的时长。';

  @override
  String get focusSettingsNote => '更改将在下一阶段生效。';

  @override
  String get focusSettingsSave => '保存';

  @override
  String get focusLoadErrorTitle => '无法加载计时器';

  @override
  String get focusLoadError => '你的时段是安全的。请稍后重试。';

  @override
  String get focusRetry => '重试';

  @override
  String get fhistTitle => '专注历史';

  @override
  String get fhistBack => '返回专注';

  @override
  String get fhistRangeLabel => '范围';

  @override
  String get fhistRange7 => '7 天';

  @override
  String get fhistRange30 => '30 天';

  @override
  String get fhistRange90 => '90 天';

  @override
  String get fhistTotal => '专注总时长';

  @override
  String get fhistBestDay => '最佳一天';

  @override
  String fhistBestDayValue(String time, DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString，$time';
  }

  @override
  String get fhistStreak => '当前连续天数';

  @override
  String get fhistByTask => '按任务';

  @override
  String get fhistFreeSessions => '自由时段';

  @override
  String fhistDayHeading(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String fhistDayTotal(String time, String sessions) {
    return '$time，$sessions';
  }

  @override
  String get fhistEmptyTitle => '还没有专注时段';

  @override
  String get fhistEmptyBody => '你完成的时段会显示在这里，最新的在前。';

  @override
  String get fhistEmptyRangeTitle => '此范围内没有内容';

  @override
  String get fhistEmptyRangeBody => '试试更长的范围。';

  @override
  String get fhistLoadErrorTitle => '无法加载历史记录';

  @override
  String get fhistLoadError => '你的时段是安全的。请稍后重试。';

  @override
  String get fhistRetry => '重试';

  @override
  String get fminiRegion => '专注计时器';

  @override
  String get fminiOpen => '打开专注';

  @override
  String get fminiPause => '暂停专注';

  @override
  String get fminiResume => '继续专注';

  @override
  String get fminiStop => '停止专注';

  @override
  String get fminiNext => '开始下一阶段';

  @override
  String get fminiRestored => '时段已恢复';

  @override
  String get fminiReview => '查看你的专注时间';

  @override
  String get wellTitle => '健康';

  @override
  String get wellHabitsLink => '习惯';

  @override
  String get wellGoalsButton => '每日目标';

  @override
  String get wellRetry => '重试';

  @override
  String get wellCancel => '取消';

  @override
  String get wellOptional => '可选';

  @override
  String get wellNone => '暂无';

  @override
  String get wellNothingChanged => '没有任何更改。';

  @override
  String get wellCardMood => '心情';

  @override
  String get wellCardSleep => '睡眠';

  @override
  String get wellCardWater => '饮水';

  @override
  String get wellCardSteps => '步数';

  @override
  String get wellCardGratitude => '感恩';

  @override
  String wellCardErrorTitle(String card) {
    return '无法加载$card';
  }

  @override
  String get wellCardError => '其他卡片仍可使用。请稍后重试。';

  @override
  String wellTrendTitle(int days) {
    return '最近 $days 天';
  }

  @override
  String wellChartDate(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String wellNumber(int value) {
    final intl.NumberFormat valueNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String valueString = valueNumberFormat.format(value);

    return '$valueString';
  }

  @override
  String wellCount(int count, int max) {
    return '$count/$max';
  }

  @override
  String wellDurationHm(int hours, int minutes) {
    return '$hours 小时 $minutes 分钟';
  }

  @override
  String wellDurationHours(int hours) {
    return '$hours 小时';
  }

  @override
  String wellDurationMinutes(int minutes) {
    return '$minutes 分钟';
  }

  @override
  String get wellStatAverage => '平均';

  @override
  String get wellStatDailyAverage => '日均';

  @override
  String get wellStatStreak => '当前连续天数';

  @override
  String get wellStatGoalStreak => '连续达标天数';

  @override
  String wellStreakValue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 天',
      zero: '暂无',
    );
    return '$_temp0';
  }

  @override
  String get wellPrevDay => '前一天';

  @override
  String get wellNextDay => '后一天';

  @override
  String get wellToday => '今天';

  @override
  String get wellGoalReached => '已达成目标';

  @override
  String get wellGoalsTitle => '每日目标';

  @override
  String get wellGoalsResize => '调整每日目标面板大小';

  @override
  String get wellGoalsNote => '目标保存在此设备上，不会与你的其他设备共享。';

  @override
  String get wellGoalWater => '饮水，每天几杯';

  @override
  String get wellGoalSteps => '每天步数';

  @override
  String get wellGoalSleep => '睡眠，每晚几小时';

  @override
  String get wellGoalsSave => '保存目标';

  @override
  String wellGoalsErrorNumber(int max) {
    return '请输入 1 到 $max 之间的整数。';
  }

  @override
  String get wellGoalsErrorSleep => '请输入 1 分钟到 16 小时之间的小时数，例如 7.5。';

  @override
  String wellWaterLabel(int count, int goal) {
    return '$count/$goal 杯';
  }

  @override
  String get wellWaterMore => '多一杯';

  @override
  String get wellWaterLess => '少一杯';

  @override
  String wellWaterChartLabel(int days, String average, int logged) {
    return '最近 $days 天的饮水：在 $logged 个有记录的日子里平均每天 $average 杯。';
  }

  @override
  String wellWaterChartEmpty(int days) {
    return '最近 $days 天没有饮水记录。';
  }

  @override
  String wellStepsLabel(String count, String goal) {
    return '$count/$goal 步';
  }

  @override
  String get wellStepsField => '今天的步数';

  @override
  String get wellStepsHint => '输入你的步数';

  @override
  String get wellStepsSave => '保存步数';

  @override
  String get wellStepsError => '请输入大于等于 0 的整数步数。';

  @override
  String wellStepsChartLabel(int days, String average, int logged) {
    return '最近 $days 天的步数：在 $logged 个有记录的日子里平均每天 $average 步。';
  }

  @override
  String wellStepsChartEmpty(int days) {
    return '最近 $days 天没有步数记录。';
  }

  @override
  String get wellGratEmpty => '今天还没有写下任何内容。最多记下三件让你高兴的事。';

  @override
  String wellGratCount(int count, int slots) {
    return '今天已写 $count/$slots 条';
  }

  @override
  String get wellGratWrite => '写下今天的感恩';

  @override
  String get wellGratEdit => '编辑今天的内容';

  @override
  String wellGratSheetTitle(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString 的感恩';
  }

  @override
  String get wellGratResize => '调整感恩面板大小';

  @override
  String get wellGratErrorTitle => '无法加载感恩记录';

  @override
  String wellGratLine(int number) {
    return '第 $number 行';
  }

  @override
  String get wellGratHint => '让你高兴的一件事';

  @override
  String get wellGratSave => '保存';

  @override
  String wellGratChartLabel(int days, int total, int daysLogged) {
    return '最近 $days 天的感恩：$daysLogged 天共 $total 条。';
  }

  @override
  String wellGratDaysValue(int logged, int days) {
    return '$logged/$days';
  }

  @override
  String get wellGratStatDays => '已写天数';

  @override
  String get moodTitle => '心情';

  @override
  String get moodOpen => '心情历史';

  @override
  String get moodLevelAwful => '糟透了';

  @override
  String get moodLevelBad => '不好';

  @override
  String get moodLevelOkay => '一般';

  @override
  String get moodLevelGood => '良好';

  @override
  String get moodLevelGreat => '很棒';

  @override
  String get moodSelectorLabel => '你的感受';

  @override
  String get moodPromptToday => '你今天心情如何？';

  @override
  String moodPromptDate(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '你在 $dateString 心情如何？';
  }

  @override
  String get moodNotLogged => '尚未记录。请选择你的感受。';

  @override
  String moodLoggedAs(String name) {
    return '已记录为“$name”。选择其他等级即可更改。';
  }

  @override
  String get moodNoteField => '备注';

  @override
  String get moodNoteHint => '添加备注';

  @override
  String get moodChooseLevel => '请先选择你的感受。';

  @override
  String get moodNothingChanged => '没有任何更改。';

  @override
  String get moodLog => '记录心情';

  @override
  String get moodUpdate => '更新心情';

  @override
  String get moodRemove => '删除记录';

  @override
  String get moodToastUpdated => '心情已更新';

  @override
  String get moodToastRemoved => '心情已删除';

  @override
  String get moodDateField => '日期';

  @override
  String moodChartTitle(int days) {
    return '心情，最近 $days 天';
  }

  @override
  String moodChartLabel(int days, String average, int logged) {
    return '最近 $days 天的心情：在 $logged 个有记录的日子里平均为 $average（满分 5）。';
  }

  @override
  String moodChartEmpty(int days) {
    return '最近 $days 天没有心情记录。';
  }

  @override
  String moodAverageValue(String value) {
    return '$value/5';
  }

  @override
  String get moodHistoryTitle => '记录';

  @override
  String get moodHistoryEmpty => '最近 30 天没有心情记录。在上方记录今天的心情即可开始。';

  @override
  String moodHistoryDate(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String moodHistoryRow(String date, String name) {
    return '$date，$name';
  }

  @override
  String moodHistoryRowNote(String date, String name, String note) {
    return '$date，$name。$note';
  }

  @override
  String get sleepTitle => '睡眠';

  @override
  String get sleepOpen => '睡眠历史';

  @override
  String get sleepPromptToday => '昨晚';

  @override
  String sleepPromptDate(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '截至 $dateString 的夜晚';
  }

  @override
  String get sleepNotLogged => '昨晚的睡眠尚未记录。';

  @override
  String sleepLoggedAs(String duration) {
    return '已记录：$duration。更改时间即可编辑。';
  }

  @override
  String get sleepBedtime => '就寝时间';

  @override
  String get sleepWake => '起床时间';

  @override
  String get sleepTimeHint => '选择时间';

  @override
  String sleepDuration(String duration) {
    return '睡了 $duration';
  }

  @override
  String get sleepDurationUnknown => '选择两个时间即可查看你睡了多久。';

  @override
  String get sleepCrossesMidnight => '这一夜跨过了午夜：你在第二天醒来。';

  @override
  String get sleepSameTime => '两个相同的时间按整整 24 小时计算。';

  @override
  String sleepGoalMet(String goal) {
    return '已达成 $goal 的目标。';
  }

  @override
  String sleepGoalShort(String short, String goal) {
    return '比 $goal 的目标少 $short。';
  }

  @override
  String get sleepQualityField => '质量';

  @override
  String get sleepQualityHelp => '1 表示很差，5 表示极好。再次选择同一项即可清除。';

  @override
  String get sleepNotesField => '备注';

  @override
  String get sleepNotesHint => '你睡得怎么样？';

  @override
  String get sleepChooseTimes => '请先选择就寝时间和起床时间。';

  @override
  String get sleepNothingChanged => '没有任何更改。';

  @override
  String get sleepLog => '记录睡眠';

  @override
  String get sleepUpdate => '更新睡眠';

  @override
  String get sleepRemove => '删除这一夜';

  @override
  String get sleepToastUpdated => '睡眠已更新';

  @override
  String get sleepToastRemoved => '睡眠已删除';

  @override
  String get sleepDateField => '结束于';

  @override
  String sleepGoalButton(String duration) {
    return '目标：$duration';
  }

  @override
  String sleepChartTitle(int days) {
    return '睡眠，最近 $days 天';
  }

  @override
  String sleepChartLabel(int days, String average, int logged) {
    return '最近 $days 天的睡眠：在 $logged 个有记录的夜晚里平均每晚 $average。';
  }

  @override
  String sleepChartEmpty(int days) {
    return '最近 $days 天没有睡眠记录。';
  }

  @override
  String get sleepStatAverage => '平均每晚';

  @override
  String get sleepStatConsistency => '就寝时间波动';

  @override
  String get sleepConsistencyNeedsTwo => '需要 2 个夜晚的记录';

  @override
  String get sleepHistoryTitle => '夜晚';

  @override
  String get sleepHistoryEmpty => '最近 30 天没有睡眠记录。在上方记录昨晚的睡眠即可开始。';

  @override
  String sleepHistoryDate(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String sleepHistoryRow(String date, String duration) {
    return '$date，$duration';
  }

  @override
  String sleepHistoryRowQuality(String date, String duration, int quality) {
    return '$date，$duration，质量 $quality（满分 5）';
  }

  @override
  String sleepHistoryTimes(String bed, String wake) {
    return '$bed 至 $wake';
  }

  @override
  String get gratTitle => '感恩';

  @override
  String get gratOpen => '感恩日记';

  @override
  String get gratDateField => '日期';

  @override
  String get gratTodayTitle => '今天';

  @override
  String gratDayTitle(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String get gratEmptyToday => '今天还没有写下任何内容。最多记下三件让你高兴的事。';

  @override
  String get gratEmptyDay => '这一天没有写下任何内容。你现在可以补充。';

  @override
  String gratDayCount(int count, int slots) {
    return '已写 $count/$slots 条。';
  }

  @override
  String gratFiguresTitle(int days) {
    return '最近 $days 天';
  }

  @override
  String get gratFindTitle => '查找记录';

  @override
  String get gratSearchLabel => '搜索日记';

  @override
  String get gratSearchHint => '搜索你写下的内容';

  @override
  String get gratSearchClear => '清除搜索';

  @override
  String gratSearchCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '找到 $count 条',
    );
    return '$_temp0';
  }

  @override
  String gratSearchNone(String query) {
    return '没有包含“$query”的内容。';
  }

  @override
  String get gratSearchErrorTitle => '无法执行搜索';

  @override
  String get gratRandom => '随机显示一条过往记录';

  @override
  String get gratRandomNone => '还没有更早的记录。';

  @override
  String gratEntryDate(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String gratEntryLabel(String date, String text) {
    return '$date：$text。打开当天。';
  }

  @override
  String get hydrTitle => '饮水和步数';

  @override
  String get hydrOpen => '饮水和步数';

  @override
  String get hydrOpenWater => '饮水历史';

  @override
  String get hydrOpenSteps => '步数历史';

  @override
  String get hydrDateField => '日期';

  @override
  String get hydrGoals => '设置目标';

  @override
  String get wbrTitle => '每周健康报告';

  @override
  String get wbrOpen => '每周报告';

  @override
  String get wbrPrevWeek => '上一周';

  @override
  String get wbrNextWeek => '下一周';

  @override
  String get wbrThisWeek => '本周';

  @override
  String get wbrWeekField => '周';

  @override
  String wbrWeekLabel(DateTime start, DateTime end) {
    final intl.DateFormat startDateFormat = intl.DateFormat.MMMd(localeName);
    final String startString = startDateFormat.format(start);
    final intl.DateFormat endDateFormat = intl.DateFormat.yMMMd(localeName);
    final String endString = endDateFormat.format(end);

    return '$startString – $endString';
  }

  @override
  String wbrWeekLabelThisYear(DateTime start, DateTime end) {
    final intl.DateFormat startDateFormat = intl.DateFormat.MMMd(localeName);
    final String startString = startDateFormat.format(start);
    final intl.DateFormat endDateFormat = intl.DateFormat.MMMd(localeName);
    final String endString = endDateFormat.format(end);

    return '$startString – $endString';
  }

  @override
  String get wbrLoadErrorTitle => '无法加载报告';

  @override
  String get wbrLoadError => '你的记录是安全的。请稍后重试。';

  @override
  String get wbrEmptyTitle => '本周没有任何记录';

  @override
  String get wbrEmptyBody => '报告至少需要一条记录。没有记录的内容不会显示为零，因为没有记录的一周并不是糟糕的一周。';

  @override
  String get wbrEmptyAction => '打开健康';

  @override
  String get wbrMissingTitle => '缺少的内容';

  @override
  String get wbrMissingMood => '心情：本周没有记录。';

  @override
  String get wbrMissingSleep => '睡眠：本周没有记录夜晚。';

  @override
  String get wbrMissingWater => '饮水：本周没有记录杯数。';

  @override
  String get wbrMissingSteps => '步数：本周没有记录步数。';

  @override
  String get wbrMissingGratitude => '感恩：本周没有写下内容。';

  @override
  String get wbrMoodAverage => '平均心情';

  @override
  String get wbrSleepAverage => '平均每晚';

  @override
  String get wbrSleepTotal => '睡眠总时长';

  @override
  String get wbrCountsTitle => '饮水和步数';

  @override
  String get wbrWaterAverage => '每个有记录的日子的饮水量';

  @override
  String get wbrStepsAverage => '每个有记录的日子的步数';

  @override
  String wbrGlasses(String value) {
    return '$value 杯';
  }

  @override
  String get wbrGratitudeLines => '已写条数';

  @override
  String get wbrLastWeek => '上周';

  @override
  String wbrLines(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 条',
    );
    return '$_temp0';
  }

  @override
  String wbrDaysLogged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 天',
    );
    return '$_temp0';
  }

  @override
  String get wbrDaysLoggedLabel => '有记录的天数';

  @override
  String wbrUp(String value) {
    return '比上周增加 $value';
  }

  @override
  String wbrDown(String value) {
    return '比上周减少 $value';
  }

  @override
  String get wbrSame => '与上周相同';

  @override
  String get wbrNoPrevious => '上周没有记录，无法比较';

  @override
  String wbrFigureLabel(String label, String value, String comparison) {
    return '$label：$value。$comparison。';
  }

  @override
  String get wbrBurnoutTitle => '截至今天的倦怠风险';

  @override
  String get wbrBurnoutName => '倦怠风险';

  @override
  String get wbrLevelLow => '低风险';

  @override
  String get wbrLevelModerate => '中等风险';

  @override
  String get wbrLevelHigh => '高风险';

  @override
  String get wbrLevelCritical => '极高风险';

  @override
  String get wbrAdviceLow => '你的状态很平衡，继续保持。';

  @override
  String get wbrAdviceModerate => '有些压力。请短暂休息，并看看逾期的任务。';

  @override
  String get wbrAdviceHigh => '压力较大。请减轻负担、多休息，并每天记录心情。';

  @override
  String get wbrAdviceCritical => '压力非常大。请休息，与你信任的人聊聊，并减少承诺。';

  @override
  String wbrRiskValue(int percent) {
    return '风险 $percent%';
  }

  @override
  String wbrBalance(int score) {
    return '工作与生活平衡：$score/10';
  }

  @override
  String get wbrNotEnough => '数据不足，暂时无法判断。';

  @override
  String get wbrNeedsMood => '最近 7 天的心情记录。';

  @override
  String get wbrNeedsSleep => '最近 7 天的睡眠记录。';

  @override
  String get wbrNeedsFocus => '最近 14 天的专注时段。';

  @override
  String get wbrFactorOverdue => '逾期任务';

  @override
  String get wbrFactorMood => '心情';

  @override
  String get wbrFactorSleep => '睡眠';

  @override
  String get wbrFactorFocus => '专注天数';

  @override
  String get wbrNoData => '暂无数据';

  @override
  String wbrDetailOverdue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个任务已逾期',
      zero: '没有逾期任务',
    );
    return '$_temp0';
  }

  @override
  String wbrDetailMood(String average) {
    return '平均 $average（满分 5）';
  }

  @override
  String wbrDetailSleep(String average) {
    return '平均每晚 $average 小时';
  }

  @override
  String wbrDetailFocus(int count) {
    return '最近 7 天中有 $count 天';
  }

  @override
  String get wbrScoreFine => '良好';

  @override
  String get wbrScoreMild => '轻微';

  @override
  String get wbrScoreStrained => '紧张';

  @override
  String get wbrScorePoor => '较差';

  @override
  String wbrFactorRow(String name, String detail, String state) {
    return '$name：$detail。$state。';
  }

  @override
  String wbrFactorNoData(String name) {
    return '$name：暂无数据，未计入总分。';
  }

  @override
  String get goalsTitle => '目标';

  @override
  String get goalsAdd => '添加目标';

  @override
  String get goalsCancel => '取消';

  @override
  String get goalsRetry => '重试';

  @override
  String get goalsOptional => '可选';

  @override
  String goalsQuarterFirst(int year) {
    return '$year 年第一季度';
  }

  @override
  String goalsQuarterSecond(int year) {
    return '$year 年第二季度';
  }

  @override
  String goalsQuarterThird(int year) {
    return '$year 年第三季度';
  }

  @override
  String goalsQuarterFourth(int year) {
    return '$year 年第四季度';
  }

  @override
  String get goalsQuarterField => '季度';

  @override
  String get goalsPrevQuarter => '上一季度';

  @override
  String get goalsNextQuarter => '下一季度';

  @override
  String get goalsThisQuarter => '本季度';

  @override
  String get goalsLoadErrorTitle => '无法加载目标';

  @override
  String get goalsLoadError => '你的目标是安全的。请稍后重试。';

  @override
  String goalsEmptyTitle(String quarter) {
    return '$quarter还没有目标';
  }

  @override
  String get goalsEmptyBody =>
      '目标是你希望在本季度达成的事。为它设置两三个关键结果，也就是可以衡量的数字，例如读完的书数或跑步的公里数。目标的进度是其关键结果的平均值，你还可以关联为它服务的任务、习惯和项目。';

  @override
  String get goalsEmptyAction => '添加目标';

  @override
  String get goalsEmptyOthers => '其他季度有目标：';

  @override
  String goalsGoToQuarter(String quarter, int count) {
    return '$quarter（$count）';
  }

  @override
  String get goalsCheckInTitle => '每周回顾';

  @override
  String get goalsCheckInMessage => '更新你的关键结果，让本季度的进度保持真实。';

  @override
  String get goalsCheckInDone => '本周已完成';

  @override
  String get goalsStatusActive => '进行中';

  @override
  String get goalsStatusAchieved => '已达成';

  @override
  String get goalsStatusAbandoned => '已放弃';

  @override
  String get goalsNoKeyResults => '还没有关键结果，因此没有进度可显示。';

  @override
  String get goalsNoKeyResultsHelp => '添加关键结果来衡量此目标。';

  @override
  String goalsProgressLabel(String goal) {
    return '$goal 的进度';
  }

  @override
  String goalsPercent(int percent) {
    return '$percent%';
  }

  @override
  String get goalsNothingLinked => '尚未关联任何内容';

  @override
  String get goalsNothingLinkedHelp => '关联为此目标服务的任务、习惯或项目。';

  @override
  String get goalsListSeparator => '，';

  @override
  String goalsCountTasks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个任务',
    );
    return '$_temp0';
  }

  @override
  String goalsCountHabits(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个习惯',
    );
    return '$_temp0';
  }

  @override
  String goalsCountProjects(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个项目',
    );
    return '$_temp0';
  }

  @override
  String goalsShowKeyResults(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '显示 $count 个关键结果',
    );
    return '$_temp0';
  }

  @override
  String get goalsHideKeyResults => '隐藏关键结果';

  @override
  String get goalsAddKeyResult => '添加关键结果';

  @override
  String get goalsKeyResultsTitle => '关键结果';

  @override
  String get goalsLinkedTitle => '关联的工作';

  @override
  String goalsOpenLabel(String goal) {
    return '打开 $goal';
  }

  @override
  String goalsMenuLabel(String goal) {
    return '$goal 的操作';
  }

  @override
  String get goalsMenuOpen => '打开详情';

  @override
  String get goalsMenuEdit => '编辑';

  @override
  String get goalsMenuAddKeyResult => '添加关键结果';

  @override
  String get goalsMenuLink => '关联任务、习惯或项目';

  @override
  String get goalsMenuAchieved => '标记为已达成';

  @override
  String get goalsMenuAbandon => '放弃';

  @override
  String get goalsMenuReopen => '重新打开';

  @override
  String get goalsMenuDuplicate => '复制到下一季度';

  @override
  String get goalsMenuDelete => '删除';

  @override
  String goalsKrValue(num current, num target) {
    final intl.NumberFormat currentNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String currentString = currentNumberFormat.format(current);
    final intl.NumberFormat targetNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String targetString = targetNumberFormat.format(target);

    return '$currentString/$targetString';
  }

  @override
  String goalsKrValueUnit(num current, num target, String unit) {
    final intl.NumberFormat currentNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String currentString = currentNumberFormat.format(current);
    final intl.NumberFormat targetNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String targetString = targetNumberFormat.format(target);

    return '$currentString/$targetString $unit';
  }

  @override
  String goalsKrEditValue(String title, String value) {
    return '$title：$value。更改数值。';
  }

  @override
  String goalsKrLessFor(String title) {
    return '调低 $title';
  }

  @override
  String goalsKrMoreFor(String title) {
    return '调高 $title';
  }

  @override
  String goalsKrProgressLabel(String title) {
    return '$title 的进度';
  }

  @override
  String goalsKrMenuLabel(String title) {
    return '$title 的操作';
  }

  @override
  String get goalsKrLess => '调低数值';

  @override
  String get goalsKrMore => '调高数值';

  @override
  String get goalsKrUpdate => '更新数值';

  @override
  String goalsKrTargetLine(num target, String unit) {
    final intl.NumberFormat targetNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String targetString = targetNumberFormat.format(target);

    return '目标：$targetString $unit';
  }

  @override
  String get goalsFormTitleNew => '新建目标';

  @override
  String get goalsFormTitleEdit => '编辑目标';

  @override
  String get goalsFormResize => '调整目标表单大小';

  @override
  String get goalsFormCreate => '创建目标';

  @override
  String get goalsFormMoreShow => '更多选项';

  @override
  String get goalsFormMoreHide => '收起选项';

  @override
  String get goalsFormSave => '保存';

  @override
  String get goalsFieldTitle => '目标';

  @override
  String get goalsFieldDescription => '描述';

  @override
  String get goalsDescriptionHint => '这个目标为什么重要';

  @override
  String get goalsFieldIcon => '图标';

  @override
  String get goalsFieldColour => '颜色';

  @override
  String get goalsErrorTitleRequired => '请为目标填写标题。';

  @override
  String goalsErrorTooLong(int max) {
    return '最多 $max 个字符。';
  }

  @override
  String get goalsErrorNumber => '请输入大于等于 0 的数字。';

  @override
  String get goalsErrorTarget => '请输入大于 0 的目标值。';

  @override
  String get goalsKrFormTitleNew => '新建关键结果';

  @override
  String get goalsKrFormTitleEdit => '编辑关键结果';

  @override
  String get goalsKrFormResize => '调整关键结果面板大小';

  @override
  String get goalsKrAdd => '添加关键结果';

  @override
  String get goalsKrFieldTitle => '关键结果';

  @override
  String get goalsKrTitleHint => '例如：读完的书';

  @override
  String get goalsKrFieldCurrent => '当前值';

  @override
  String get goalsKrFieldTarget => '目标值';

  @override
  String get goalsKrFieldUnit => '单位';

  @override
  String get goalsKrUnitHint => '例如：本';

  @override
  String get goalsLinkTitle => '关联到此目标';

  @override
  String get goalsLinkResize => '调整关联面板大小';

  @override
  String get goalsLinkType => '要关联什么';

  @override
  String get goalsLinkTask => '任务';

  @override
  String get goalsLinkHabit => '习惯';

  @override
  String get goalsLinkProject => '项目';

  @override
  String get goalsLinkSearch => '按名称搜索';

  @override
  String get goalsLinkSearchClear => '清除搜索';

  @override
  String get goalsLinkTypeToSearch => '输入任务标题的一部分即可找到它。';

  @override
  String get goalsLinkNone => '这里没有可关联的内容。所有匹配的内容都已关联。';

  @override
  String get goalsLinkErrorTitle => '无法加载列表';

  @override
  String get goalsLinkError => '请稍后重试。';

  @override
  String goalsLinkAction(String name) {
    return '关联 $name';
  }

  @override
  String goalsUnlinkAction(String name) {
    return '取消关联 $name';
  }

  @override
  String goalsLinkDone(String name) {
    return '$name（已完成）';
  }

  @override
  String get goalsDetailTitle => '目标';

  @override
  String get goalsDetailResize => '调整目标面板大小';

  @override
  String get goalsDetailErrorTitle => '无法加载目标';

  @override
  String get goalsDetailGone => '此目标已不存在。';

  @override
  String goalsDeleteTitle(String goal) {
    return '删除 $goal？';
  }

  @override
  String get goalsDeleteMessage => '该目标及其相关内容将被移除。删除后你可以立即撤销。';

  @override
  String get goalsDeleteConfirm => '删除目标';

  @override
  String get goalsDeleteKeyResults => '关键结果';

  @override
  String get goalsDeleteLinks => '关联';

  @override
  String goalsToastAchieved(String goal) {
    return '$goal 已标记为达成';
  }

  @override
  String goalsToastAbandoned(String goal) {
    return '$goal 已放弃';
  }

  @override
  String goalsToastReopened(String goal) {
    return '$goal 已重新打开';
  }

  @override
  String goalsToastDuplicated(String goal, String quarter) {
    return '$goal 已复制到 $quarter';
  }

  @override
  String goalsToastDeleted(String goal) {
    return '$goal 已删除';
  }

  @override
  String goalsToastKeyResultDeleted(String title) {
    return '$title 已删除';
  }

  @override
  String goalsToastUnlinked(String name) {
    return '$name 已取消关联';
  }

  @override
  String get milesTitle => '里程碑';

  @override
  String get milesAdd => '添加里程碑';

  @override
  String get milesAllLink => '所有里程碑';

  @override
  String get milesCancel => '取消';

  @override
  String get milesRetry => '重试';

  @override
  String get milesOptional => '可选';

  @override
  String get milesEmpty => '此项目中没有里程碑';

  @override
  String get milesLoadErrorTitle => '无法加载里程碑';

  @override
  String get milesLoadError => '你的里程碑是安全的。请稍后重试。';

  @override
  String get milesStateUpcoming => '即将到来';

  @override
  String get milesStateInProgress => '进行中';

  @override
  String get milesStateCompleted => '已完成';

  @override
  String get milesStateMissed => '已错过';

  @override
  String get milesDueNone => '无截止日期';

  @override
  String milesDueToday(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '今天到期，$dateString';
  }

  @override
  String milesDueFuture(DateTime date, int days) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '还有 $days 天',
    );
    return '截止 $dateString，$_temp0';
  }

  @override
  String milesDueOverdue(DateTime date, int days) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '已逾期 $days 天',
    );
    return '原定 $dateString 到期，$_temp0';
  }

  @override
  String milesTimelineDate(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String milesTasksDone(int done, int total) {
    return '已完成 $done/$total 个任务';
  }

  @override
  String get milesNoTasks => '尚未关联任务';

  @override
  String milesProgressLabel(String name) {
    return '$name 的任务进度';
  }

  @override
  String milesCompleteLabel(String name) {
    return '完成 $name';
  }

  @override
  String milesReopenLabel(String name) {
    return '重新打开 $name';
  }

  @override
  String milesMenuLabel(String name) {
    return '$name 的操作';
  }

  @override
  String get milesMenuEdit => '编辑';

  @override
  String get milesMenuTasks => '关联任务';

  @override
  String get milesMenuMoveUp => '上移';

  @override
  String get milesMenuMoveDown => '下移';

  @override
  String get milesMenuDelete => '删除';

  @override
  String get milesFormTitleNew => '新建里程碑';

  @override
  String get milesFormTitleEdit => '编辑里程碑';

  @override
  String get milesFormResize => '调整里程碑表单大小';

  @override
  String get milesFormCreate => '创建里程碑';

  @override
  String get milesFormSave => '保存';

  @override
  String get milesFieldName => '名称';

  @override
  String get milesFieldDescription => '描述';

  @override
  String get milesFieldDue => '截止日期';

  @override
  String get milesDueHint => '无日期';

  @override
  String get milesErrorNameRequired => '请为里程碑填写名称。';

  @override
  String milesErrorTooLong(int max) {
    return '最多 $max 个字符。';
  }

  @override
  String milesTasksTitle(String name) {
    return '$name 的任务';
  }

  @override
  String get milesTasksResize => '调整任务面板大小';

  @override
  String get milesTasksHelp => '关联完成此里程碑所需的任务。里程碑的进度就是其中已完成的任务占比。';

  @override
  String get milesTasksEmpty => '此项目还没有可关联的任务。';

  @override
  String get milesTasksErrorTitle => '无法加载任务';

  @override
  String milesTaskElsewhere(String name) {
    return '已关联到 $name';
  }

  @override
  String milesLinkTask(String title) {
    return '关联 $title';
  }

  @override
  String milesUnlinkTask(String title) {
    return '取消关联 $title';
  }

  @override
  String milesDeleteTitle(String name) {
    return '删除 $name？';
  }

  @override
  String get milesDeleteMessage => '该里程碑将被移除，其任务会保留并取消关联。删除后你可以立即撤销。';

  @override
  String get milesDeleteConfirm => '删除里程碑';

  @override
  String get milesDeleteTasks => '已关联的任务，将保留并取消关联';

  @override
  String milesToastCompleted(String name) {
    return '$name 已完成';
  }

  @override
  String milesToastReopened(String name) {
    return '$name 已重新打开';
  }

  @override
  String milesToastDeleted(String name) {
    return '$name 已删除';
  }

  @override
  String get milesOverviewTitle => '里程碑';

  @override
  String get milesProjectsLink => '项目';

  @override
  String get milesOverviewEmptyTitle => '还没有里程碑';

  @override
  String get milesOverviewEmptyBody =>
      '里程碑是项目中带日期的检查点。在项目页面添加后，它会与其他里程碑一起显示在这里。';

  @override
  String get milesGroupMissed => '已错过';

  @override
  String get milesGroupOpen => '即将到来';

  @override
  String get milesGroupCompleted => '已完成';

  @override
  String get reviewTitle => '每周回顾';

  @override
  String get reviewSubtitle => '停一停，盘点一下，规划下一周。';

  @override
  String get reviewOpenRituals => '每日仪式';

  @override
  String get reviewPastShow => '过往回顾';

  @override
  String get reviewPastHide => '隐藏过往回顾';

  @override
  String get reviewPrevWeek => '上一周';

  @override
  String get reviewNextWeek => '下一周';

  @override
  String get reviewThisWeek => '本周';

  @override
  String reviewWeekLabel(DateTime start, DateTime end) {
    final intl.DateFormat startDateFormat = intl.DateFormat.MMMd(localeName);
    final String startString = startDateFormat.format(start);
    final intl.DateFormat endDateFormat = intl.DateFormat.MMMd(localeName);
    final String endString = endDateFormat.format(end);

    return '$startString 至 $endString';
  }

  @override
  String get reviewStatusDraft => '草稿';

  @override
  String reviewStatusDone(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '已于 $dateString 完成';
  }

  @override
  String get reviewComplete => '完成回顾';

  @override
  String get reviewCompletedToast => '回顾已保存。';

  @override
  String get reviewDiscard => '放弃草稿';

  @override
  String get reviewDiscardTitle => '放弃此草稿？';

  @override
  String get reviewDiscardBody => '这将删除你为本周回顾写下的内容。上方的摘要会保留。';

  @override
  String get reviewDiscardConfirm => '放弃草稿';

  @override
  String get reviewDiscardKeep => '保留草稿';

  @override
  String get reviewDraftPending => '即将保存';

  @override
  String get reviewDraftSaving => '正在保存';

  @override
  String get reviewDraftSaved => '已保存';

  @override
  String get reviewDraftFailed => '尚未保存。你的文字仍在这里。';

  @override
  String get reviewDraftRetry => '重试保存';

  @override
  String get reviewSectionError => '无法加载此部分';

  @override
  String get reviewSectionErrorBody => '回顾的其余部分不受影响。请稍后重试。';

  @override
  String get reviewSectionRetry => '重试';

  @override
  String get reviewRowError => '无法加载你本周的笔记';

  @override
  String get reviewNotTracked => '未追踪';

  @override
  String reviewPercent(int percent) {
    return '$percent%';
  }

  @override
  String reviewChange(String direction, int value) {
    String _temp0 = intl.Intl.selectLogic(
      direction,
      {
        'up': '比上周增长 $value%',
        'down': '比上周下降 $value%',
        'other': '与上周持平',
      },
    );
    return '$_temp0';
  }

  @override
  String reviewChangePoints(String direction, int value) {
    String _temp0 = intl.Intl.pluralLogic(
      value,
      locale: localeName,
      other: '$value 个百分点',
    );
    String _temp1 = intl.Intl.pluralLogic(
      value,
      locale: localeName,
      other: '$value 个百分点',
    );
    String _temp2 = intl.Intl.selectLogic(
      direction,
      {
        'up': '比上周增加 $_temp0',
        'down': '比上周减少 $_temp1',
        'other': '与上周持平',
      },
    );
    return '$_temp2';
  }

  @override
  String get reviewGlanceTitle => '本周概览';

  @override
  String get reviewGlanceCompleted => '已完成的任务';

  @override
  String get reviewGlanceSlipped => '本周仍未完成';

  @override
  String get reviewGlanceQuiet => '平静的一周：没有完成任何任务，本周内到期的任务也都已完成。';

  @override
  String get reviewHabitsFocusTitle => '习惯与专注';

  @override
  String get reviewHabitRate => '习惯坚持率';

  @override
  String reviewHabitDays(int done, int eligible) {
    return '$done/$eligible 天';
  }

  @override
  String get reviewHabitNotStarted => '还没有计入任何习惯日。';

  @override
  String get reviewNoHabits => '还没有习惯。';

  @override
  String get reviewFocusTime => '专注时间';

  @override
  String get reviewWellnessTitle => '心情与睡眠';

  @override
  String get reviewWellnessEmpty => '本周没有记录心情或睡眠。';

  @override
  String get reviewMoodAverage => '平均心情';

  @override
  String reviewMoodValue(double value) {
    final intl.NumberFormat valueNumberFormat =
        intl.NumberFormat.decimalPatternDigits(
            locale: localeName, decimalDigits: 1);
    final String valueString = valueNumberFormat.format(value);

    return '$valueString/5';
  }

  @override
  String reviewMoodChange(String direction, double value) {
    final intl.NumberFormat valueNumberFormat =
        intl.NumberFormat.decimalPatternDigits(
            locale: localeName, decimalDigits: 1);
    final String valueString = valueNumberFormat.format(value);

    String _temp0 = intl.Intl.selectLogic(
      direction,
      {
        'up': '比上周增加 $valueString',
        'down': '比上周减少 $valueString',
        'other': '与上周持平',
      },
    );
    return '$_temp0';
  }

  @override
  String reviewDaysLogged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '记录了 $count 天',
    );
    return '$_temp0';
  }

  @override
  String get reviewSleepAverage => '平均睡眠';

  @override
  String reviewNightsLogged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '记录了 $count 晚',
    );
    return '$_temp0';
  }

  @override
  String get reviewGoalsTitle => '本季度目标';

  @override
  String get reviewGoalsEmpty => '本季度没有设置目标。';

  @override
  String get reviewGoalAchieved => '已达成';

  @override
  String get reviewGoalNoKeyResults => '还没有关键结果';

  @override
  String get reviewWinsTitle => '完成了什么';

  @override
  String get reviewWinsSubtitle => '本周完成的任务。';

  @override
  String get reviewWinsEmpty => '本周没有完成任何任务。';

  @override
  String reviewMore(int count) {
    return '另有 $count 项';
  }

  @override
  String get reviewGapsTitle => '哪些没完成';

  @override
  String get reviewGapsSubtitle => '本周或更早到期的未完成任务。';

  @override
  String get reviewGapsEmpty => '没有遗漏。本周及更早到期的任务都已完成。';

  @override
  String reviewTaskDate(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String reviewCarryHint(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '所选任务将移到 $dateString。';
  }

  @override
  String get reviewCarrySelectAll => '全选';

  @override
  String reviewCarryAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '顺延 $count 个任务',
      zero: '顺延',
    );
    return '$_temp0';
  }

  @override
  String get reviewCarryDisabled => '请先至少选择一个任务。';

  @override
  String reviewCarryToast(int count, DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已将 $count 个任务移到 $dateString。',
    );
    return '$_temp0';
  }

  @override
  String reviewCarryToastSkipped(int moved, DateTime date, int skipped) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    String _temp0 = intl.Intl.pluralLogic(
      moved,
      locale: localeName,
      other: '已将 $moved 个任务移到 $dateString。',
    );
    String _temp1 = intl.Intl.pluralLogic(
      skipped,
      locale: localeName,
      other: '其中 $skipped 个已关闭。',
    );
    return '$_temp0$_temp1';
  }

  @override
  String get reviewCarryNothing => '这些任务已经关闭，因此没有移动。';

  @override
  String get reviewReflectionTitle => '反思';

  @override
  String get reviewReflectionSubtitle => '哪些做得好，哪些不好，你学到了什么。';

  @override
  String get reviewReflectionLabel => '本周反思';

  @override
  String get reviewReflectionHint => '想写多少都可以。';

  @override
  String get reviewPrioritiesTitle => '下周的重点';

  @override
  String get reviewPrioritiesSubtitle => '最多三件最重要的事。';

  @override
  String get reviewPrioritiesEmpty => '还没有重点。';

  @override
  String get reviewPrioritiesFull => '重点最多三个。请先移除一个再添加。';

  @override
  String get reviewPriorityField => '新重点';

  @override
  String get reviewPriorityHint => '下周最重要的是什么？';

  @override
  String get reviewPriorityAdd => '添加重点';

  @override
  String get reviewPriorityPick => '从任务中选择';

  @override
  String reviewPriorityRemove(String text) {
    return '移除重点：$text';
  }

  @override
  String get reviewPickTasksTitle => '选择任务';

  @override
  String get reviewPickTasksEmpty => '没有截至下周到期的未完成任务。';

  @override
  String get reviewPastTitle => '过往回顾';

  @override
  String get reviewPastEmpty => '还没有已完成的回顾。';

  @override
  String get reviewPastOpen => '打开';

  @override
  String get ritualTitle => '每日仪式';

  @override
  String get ritualTagline => '更从容的开始，更有意识的一天。';

  @override
  String get ritualSelectorLabel => '选择仪式';

  @override
  String get ritualSegmentMorning => '晨间';

  @override
  String get ritualSegmentEvening => '晚间';

  @override
  String get ritualSegmentWeekly => '每周';

  @override
  String ritualSegmentDone(String name) {
    return '$name，已完成';
  }

  @override
  String get ritualOpenReview => '打开每周回顾';

  @override
  String get ritualBack => '返回';

  @override
  String get ritualContinue => '继续';

  @override
  String get ritualSkip => '暂时跳过';

  @override
  String get ritualClose => '保存并关闭';

  @override
  String get ritualDiscard => '放弃草稿';

  @override
  String get ritualDiscardTitle => '放弃此草稿？';

  @override
  String get ritualDiscardBody => '这将删除你在此仪式中写下的内容。你已移动的任务保持原位。';

  @override
  String get ritualDiscardConfirm => '放弃草稿';

  @override
  String get ritualDiscardKeep => '保留草稿';

  @override
  String ritualStepOf(int current, int total) {
    return '第 $current/$total 步';
  }

  @override
  String ritualRailStep(int number, String title) {
    return '第 $number 步：$title';
  }

  @override
  String get ritualStepDegraded => '此步骤无法加载任务。你仍然可以手动填写。';

  @override
  String get ritualLoadErrorTitle => '无法加载此仪式';

  @override
  String get ritualLoadErrorBody => '你写下的内容不会丢失。请稍后重试。';

  @override
  String get ritualRetry => '重试';

  @override
  String get ritualExplainerStart => '开始';

  @override
  String get ritualDoneBody => '完成。这是你写下的内容。';

  @override
  String get ritualEdit => '编辑答案';

  @override
  String get ritualNothingYet => '还没有写下任何内容。';

  @override
  String ritualMore(int count) {
    return '另有 $count 项';
  }

  @override
  String ritualTasksGone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '有 $count 个任务已不存在',
    );
    return '$_temp0';
  }

  @override
  String get ritualSelectAll => '全选';

  @override
  String get ritualMorningTitle => '晨间仪式';

  @override
  String get ritualMorningSubtitle => '设定意图，建立动力。';

  @override
  String get ritualMorningExplainer =>
      '分四步为一天做个简短计划：回顾昨天，选出最重要的三件事，设定意图，然后开始。你的答案会随时保存，可以离开后再回来。';

  @override
  String get ritualMorningFinish => '开始我的一天';

  @override
  String get ritualMorningStep1 => '昨天';

  @override
  String get ritualMorningStep1Hint => '完成了什么，还剩下什么。';

  @override
  String get ritualMorningStep2 => '前三项';

  @override
  String get ritualMorningStep2Hint => '今天最重要的是什么？';

  @override
  String get ritualMorningStep3 => '意图';

  @override
  String get ritualMorningStep3Hint => '你希望以怎样的状态度过今天？';

  @override
  String get ritualMorningStep4 => '开始';

  @override
  String get ritualMorningStep4Hint => '看一遍，然后开始这一天。';

  @override
  String get ritualYesterdayEmpty => '昨天没有完成任务，也没有遗留任务。';

  @override
  String ritualYesterdayDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已完成 $count 个任务',
    );
    return '$_temp0';
  }

  @override
  String ritualYesterdayOpen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '遗留 $count 个任务',
    );
    return '$_temp0';
  }

  @override
  String get ritualYesterdayNoteLabel => '关于昨天的一句话';

  @override
  String get ritualYesterdayNoteHint => '可选。任何值得带到今天的事。';

  @override
  String get ritualTopEmpty => '还没有选择任务。';

  @override
  String get ritualTopPick => '选择任务';

  @override
  String get ritualTopNoCandidates => '没有今天或更早到期的未完成任务。请改为写下最重要的事。';

  @override
  String ritualTopRemove(String title) {
    return '从前三项中移除：$title';
  }

  @override
  String get ritualTypedTopLabel => '今天最重要的事';

  @override
  String get ritualTypedTopHint => '最多写三件事。';

  @override
  String get ritualIntentionLabel => '今天的意图';

  @override
  String get ritualIntentionHint => '今天我要……';

  @override
  String get ritualMorningSummaryTasks => '今天的前三项';

  @override
  String get ritualMorningSummaryTyped => '清单上的其他内容';

  @override
  String get ritualMorningSummaryIntention => '意图';

  @override
  String get ritualMorningSummaryYesterday => '关于昨天';

  @override
  String get ritualEveningTitle => '晚间仪式';

  @override
  String get ritualEveningSubtitle => '清晰地结束这一天。';

  @override
  String get ritualEveningExplainer =>
      '分四步简短回顾：说出做得好的事，决定如何处理未完成的事，反思，然后结束。你的答案会随时保存，可以离开后再回来。';

  @override
  String get ritualEveningFinish => '结束这一天';

  @override
  String get ritualEveningStep1 => '收获';

  @override
  String get ritualEveningStep1Hint => '今天哪些事做得好？';

  @override
  String get ritualEveningStep2 => '未完成';

  @override
  String get ritualEveningStep2Hint => '诚实面对，并决定接下来怎么办。';

  @override
  String get ritualEveningStep3 => '反思';

  @override
  String get ritualEveningStep3Hint => '今天你学到了什么？';

  @override
  String get ritualEveningStep4 => '完成';

  @override
  String get ritualEveningStep4Hint => '看一遍，然后结束这一天。';

  @override
  String get ritualWinsEmpty => '今天没有完成任何任务。';

  @override
  String ritualWinsDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '今天完成了 $count 个任务',
    );
    return '$_temp0';
  }

  @override
  String get ritualWinsLabel => '你自己的收获';

  @override
  String get ritualWinsHint => '可选。任何做得好的事，无论是否完成。';

  @override
  String get ritualUnfinishedEmpty => '今天没有遗留的任务。';

  @override
  String ritualMoveAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '将 $count 个任务移到明天',
      zero: '移到明天',
    );
    return '$_temp0';
  }

  @override
  String get ritualMoveDisabled => '请先至少选择一个任务。';

  @override
  String ritualMovedToast(int count, DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已将 $count 个任务移到 $dateString。',
    );
    return '$_temp0';
  }

  @override
  String ritualMovedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已将 $count 个任务移到明天',
    );
    return '$_temp0';
  }

  @override
  String get ritualLeftOverLabel => '其他遗留的事项';

  @override
  String get ritualLeftOverHint => '可选。给明天的一句话。';

  @override
  String get ritualReflectionLabel => '今天的反思';

  @override
  String get ritualReflectionHint => '想写多少都可以。';

  @override
  String get ritualEveningSummaryMoved => '已移到明天';

  @override
  String get ritualEveningSummaryWins => '收获';

  @override
  String get ritualEveningSummaryLeftOver => '遗留';

  @override
  String get ritualEveningSummaryReflection => '反思';

  @override
  String get ritualWeeklyTitle => '每周仪式';

  @override
  String get ritualWeeklySubtitle => '拉远视角，重新校准。';

  @override
  String get ritualWeeklyExplainer =>
      '分五步完成每周回顾：看看这一周过得如何，处理没完成的事，反思，选出下周的重点，然后结束。它与“每周回顾”页面是同一个回顾，你可以在那里继续。';

  @override
  String get ritualWeeklyFinish => '完成回顾';

  @override
  String get ritualWeeklyStep1 => '摘要';

  @override
  String get ritualWeeklyStep1Hint => '这一周过得如何。';

  @override
  String get ritualWeeklyStep2 => '待办积压';

  @override
  String get ritualWeeklyStep2Hint => '哪些没完成，以及哪些要顺延。';

  @override
  String get ritualWeeklyStep3 => '反思';

  @override
  String get ritualWeeklyStep3Hint => '你做了什么，学到了什么。';

  @override
  String get ritualWeeklyStep4 => '重点';

  @override
  String get ritualWeeklyStep4Hint => '下周最重要的事，以及你的目标。';

  @override
  String get ritualWeeklyStep5 => '完成';

  @override
  String get ritualWeeklyStep5Hint => '看一遍，然后完成回顾。';

  @override
  String get ritualWeeklyDoneBody => '本周的回顾已完成。';

  @override
  String get ritualWeeklyCarried => '已顺延';

  @override
  String ritualWeeklyCarriedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已将 $count 个任务顺延到下周',
    );
    return '$_temp0';
  }

  @override
  String get ritualTodayTitle => '仪式';

  @override
  String get ritualTodayMorning => '开始晨间仪式';

  @override
  String get ritualTodayMorningResume => '继续晨间仪式';

  @override
  String get ritualTodayMorningDone => '晨间仪式已完成';

  @override
  String get ritualTodayEvening => '开始晚间仪式';

  @override
  String get ritualTodayEveningResume => '继续晚间仪式';

  @override
  String get ritualTodayEveningDone => '晚间仪式已完成';

  @override
  String get ritualTodayWeekly => '每周回顾';

  @override
  String get ritualTodayWeeklyResume => '继续每周回顾';

  @override
  String get ritualTodayWeeklyDone => '每周回顾已完成';

  @override
  String get fgsChannelName => '专注时段';

  @override
  String get fgsChannelDescription => 'TaskFlow 在后台运行时显示进行中的专注计时器。';

  @override
  String get fgsBodyFree => '自由时段';

  @override
  String fgsTitlePaused(String phase) {
    return '$phase，已暂停';
  }

  @override
  String fgsBodyPaused(String time) {
    return '剩余 $time';
  }

  @override
  String get fgsEnd => '结束时段';

  @override
  String get notesTitle => '笔记';

  @override
  String get notesNew => '新建笔记';

  @override
  String get notesReadingLink => '阅读清单';

  @override
  String notesCountTotal(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 篇笔记',
    );
    return '$_temp0';
  }

  @override
  String get notesRetry => '重试';

  @override
  String get notesUntitled => '无标题笔记';

  @override
  String get notesNoExcerpt => '暂无文字';

  @override
  String get notesSearchHint => '搜索笔记';

  @override
  String get notesSearchLabel => '按标题和正文搜索笔记';

  @override
  String get notesSearchClear => '清除搜索';

  @override
  String get notesTagFilterLabel => '按标签筛选';

  @override
  String get notesTagAll => '所有标签';

  @override
  String get notesSortLabel => '笔记排序';

  @override
  String get notesSortUpdated => '最后编辑';

  @override
  String get notesSortCreated => '创建日期';

  @override
  String get notesSortTitle => '标题';

  @override
  String get notesLayoutGrid => '以卡片显示';

  @override
  String get notesLayoutList => '以列表显示';

  @override
  String get notesPlaceAll => '所有笔记';

  @override
  String get notesPlacePinned => '已置顶';

  @override
  String get notesPlaceUnfiled => '无文件夹';

  @override
  String get notesFoldersTitle => '文件夹';

  @override
  String get notesFoldersResize => '调整文件夹面板大小';

  @override
  String get notesFoldersEmpty => '还没有文件夹。在创建文件夹之前，笔记都放在顶层。';

  @override
  String get notesFoldersLoadError => '无法加载文件夹。';

  @override
  String get notesFolderNew => '新建文件夹';

  @override
  String get notesFolderNewSub => '新建子文件夹';

  @override
  String get notesFolderRename => '重命名或更改颜色';

  @override
  String get notesFolderMove => '移动文件夹';

  @override
  String get notesFolderMoveUp => '上移';

  @override
  String get notesFolderMoveDown => '下移';

  @override
  String get notesFolderDelete => '删除文件夹';

  @override
  String get notesFolderTopLevel => '顶层';

  @override
  String get notesFolderCollapseAll => '折叠所有文件夹';

  @override
  String get notesFolderExpandAll => '展开所有文件夹';

  @override
  String notesFolderExpand(String name) {
    return '展开 $name';
  }

  @override
  String notesFolderCollapse(String name) {
    return '折叠 $name';
  }

  @override
  String notesFolderMenuLabel(String name) {
    return '文件夹 $name 的操作';
  }

  @override
  String notesFolderCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 篇笔记',
    );
    return '$_temp0';
  }

  @override
  String get notesFolderCycle => '文件夹不能放入它自身或它自己的子文件夹中。';

  @override
  String get notesFolderFormTitleNew => '新建文件夹';

  @override
  String get notesFolderFormTitleEdit => '编辑文件夹';

  @override
  String notesFolderFormInside(String name) {
    return '位于 $name 内';
  }

  @override
  String get notesFolderNameField => '文件夹名称';

  @override
  String get notesFolderNameRequired => '请为文件夹填写名称。';

  @override
  String notesFolderNameTooLong(int max) {
    return '名称最多 $max 个字符。';
  }

  @override
  String get notesFolderColourField => '颜色';

  @override
  String get notesFolderCreate => '创建文件夹';

  @override
  String get notesFormCancel => '取消';

  @override
  String get notesFormSave => '保存';

  @override
  String notesFolderDeleteTitle(String name) {
    return '删除文件夹“$name”？';
  }

  @override
  String get notesFolderDeleteBody => '只会删除文件夹。其中的笔记会移到顶层，子文件夹会上移一级。不会删除任何笔记。';

  @override
  String get notesFolderDeleteNotesMoved => '移到顶层的笔记';

  @override
  String get notesFolderDeleteFoldersMoved => '上移一级的子文件夹';

  @override
  String get notesFolderDeleteConfirm => '删除文件夹';

  @override
  String get notesFolderDeleteKeep => '保留文件夹';

  @override
  String notesFolderDeletedToast(String name) {
    return '已删除文件夹 $name。其中的笔记已移到顶层。';
  }

  @override
  String get notesPickerSearch => '搜索文件夹';

  @override
  String get notesPickerSearchLabel => '按名称搜索文件夹';

  @override
  String get notesPickerNoResults => '没有叫这个名字的文件夹。';

  @override
  String get notesPickerEmpty => '还没有文件夹。';

  @override
  String get notesPickerDone => '完成';

  @override
  String notesRowEdited(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '编辑于 $dateString';
  }

  @override
  String notesRowWords(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个词',
    );
    return '$_temp0';
  }

  @override
  String notesRowLinkedTasks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个关联任务',
    );
    return '$_temp0';
  }

  @override
  String notesRowMoreTags(int count) {
    return '+$count';
  }

  @override
  String get notesPinnedMark => '已置顶';

  @override
  String notesMenuLabel(String name) {
    return '$name 的操作';
  }

  @override
  String get notesActionOpen => '打开';

  @override
  String get notesActionPin => '置顶';

  @override
  String get notesActionUnpin => '取消置顶';

  @override
  String get notesActionDuplicate => '复制';

  @override
  String get notesActionMove => '移到文件夹';

  @override
  String get notesActionDelete => '删除';

  @override
  String notesDuplicateTitle(String title) {
    return '$title（副本）';
  }

  @override
  String notesMovedToast(String folder) {
    return '已移到 $folder。';
  }

  @override
  String notesDeleteTitle(String title) {
    return '删除 $title？';
  }

  @override
  String get notesDeleteBody => '该笔记及其已保存的版本、标签和任务关联都会从你的笔记中移除。删除后你可以立即撤销。';

  @override
  String get notesDeleteVersions => '已保存的版本';

  @override
  String get notesDeleteConfirm => '删除笔记';

  @override
  String get notesDeleteKeep => '保留笔记';

  @override
  String get notesDeletedToast => '笔记已删除。';

  @override
  String get notesEmptyTitle => '还没有笔记';

  @override
  String get notesEmptyBody => '笔记用于记录较长的内容：会议记录、计划、值得记住的事。每篇笔记都有自己保存的历史记录。';

  @override
  String get notesEmptyAction => '写下你的第一篇笔记';

  @override
  String get notesEmptyPlaceTitle => '这里还没有内容';

  @override
  String get notesEmptyPlaceBody => '你有笔记，但这里没有。可以通过笔记菜单把笔记移到这里，或新建一篇。';

  @override
  String get notesEmptyPlaceAction => '在这里新建笔记';

  @override
  String get notesEmptyPinnedTitle => '没有置顶的笔记';

  @override
  String get notesEmptyPinnedBody => '通过笔记菜单置顶，可让它保持在列表顶部。';

  @override
  String get notesNoResultsTitle => '没有匹配的笔记';

  @override
  String notesNoResultsQuery(String query) {
    return '这里没有与 $query 匹配的内容。';
  }

  @override
  String get notesNoResultsTag => '这里没有带有该标签的笔记。';

  @override
  String notesNoResultsTotal(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '有 $count 篇笔记被筛选条件隐藏',
    );
    return '$_temp0';
  }

  @override
  String get notesClearFilters => '清除搜索和标签';

  @override
  String get notesLoadErrorTitle => '无法加载笔记';

  @override
  String get notesLoadError => '你的笔记未能加载。没有丢失任何内容。';

  @override
  String get notesPaneEmpty => '选择一篇笔记即可在这里阅读。';

  @override
  String get notesPaneGone => '此笔记已不存在。';

  @override
  String get neditTitleLabel => '笔记标题';

  @override
  String get neditTitleHint => '标题';

  @override
  String get neditBodyLabel => '笔记正文';

  @override
  String get neditBodyHint => '开始写作';

  @override
  String get neditLoadErrorTitle => '无法打开此笔记';

  @override
  String get neditLoadError => '这条笔记未能加载。未做任何更改。';

  @override
  String get neditChipSaving => '正在保存';

  @override
  String get neditChipDirty => '有未保存的更改';

  @override
  String get neditChipSaved => '已保存';

  @override
  String neditChipSavedAt(DateTime time) {
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return '已保存 $timeString';
  }

  @override
  String get neditChipFailed => '未保存。请重试';

  @override
  String get neditSaveFailed => '无法保存你的最新更改。你的文字仍在这里，没有丢失。';

  @override
  String get neditSaveRejected => '此笔记已无法保存。你的文字仍在这里；离开前请先复制。';

  @override
  String get neditRetry => '重试';

  @override
  String get neditDeletedElsewhere => '此笔记已在另一台设备上被删除。你的文字仍在这里。';

  @override
  String get neditConflict => '另一台设备同时更改了此笔记。它的文字已另行保留，可以恢复。';

  @override
  String get neditConflictOpen => '查看已保存的版本';

  @override
  String get neditLeaveTitle => '此笔记尚未保存';

  @override
  String get neditLeaveMessage => '无法保存最新更改。现在离开会丢失它们，或再试一次保存。';

  @override
  String get neditLeaveDiscard => '不保存并离开';

  @override
  String get neditToolbar => '格式';

  @override
  String get neditBold => '加粗';

  @override
  String get neditItalic => '斜体';

  @override
  String get neditHeading1 => '大标题';

  @override
  String get neditHeading2 => '小标题';

  @override
  String get neditBullets => '项目符号列表';

  @override
  String get neditNumbers => '编号列表';

  @override
  String get neditChecklist => '清单';

  @override
  String get neditQuote => '引用';

  @override
  String get neditCode => '代码块';

  @override
  String get neditDivider => '分隔线';

  @override
  String get neditLink => '链接';

  @override
  String get neditInsertNote => '链接到笔记';

  @override
  String get neditInsertTask => '链接到任务';

  @override
  String get neditUndo => '撤销输入';

  @override
  String get neditRedo => '重做输入';

  @override
  String get neditLinkTitle => '添加链接';

  @override
  String get neditLinkField => '网址';

  @override
  String get neditLinkApply => '应用链接';

  @override
  String get neditLinkRemove => '移除链接';

  @override
  String get neditPickerTitleNote => '链接到笔记';

  @override
  String get neditPickerTitleTask => '链接到任务';

  @override
  String get neditPickerSearch => '按标题搜索';

  @override
  String get neditPickerNone => '没有找到内容。';

  @override
  String get neditPickerTypeTask => '输入文字以查找任务。';

  @override
  String get neditPickerError => '无法加载列表。请稍后重试。';

  @override
  String neditCardNote(String title) {
    return '笔记：$title';
  }

  @override
  String neditCardTask(String title) {
    return '任务：$title';
  }

  @override
  String get neditCardMissingNote => '一篇已不存在的笔记';

  @override
  String get neditCardMissingTask => '一个已不存在的任务';

  @override
  String get neditAddTag => '添加标签';

  @override
  String neditRemoveTag(String name) {
    return '移除标签 $name';
  }

  @override
  String get neditMenu => '笔记操作';

  @override
  String get neditSaveVersion => '立即保存一个版本';

  @override
  String get neditVersionSaved => '版本已保存。';

  @override
  String get neditHistory => '版本历史';

  @override
  String get neditRelatedTitle => '相关内容';

  @override
  String get neditRelatedResize => '调整相关内容面板大小';

  @override
  String get neditRelatedErrorTitle => '无法加载相关内容';

  @override
  String get neditRelatedError => '这条笔记的关联内容未能加载。';

  @override
  String get neditRelatedEmpty => '此笔记还没有关联任何内容。可通过工具栏关联笔记或任务。';

  @override
  String get neditBacklinks => '被提及于';

  @override
  String get neditOutgoing => '链接到';

  @override
  String get neditLinkedTasks => '关联的任务';

  @override
  String get neditBack => '返回笔记';

  @override
  String get nverTitle => '版本历史';

  @override
  String get nverResize => '调整版本历史面板大小';

  @override
  String get nverErrorTitle => '无法加载版本';

  @override
  String get nverError => '已保存的版本未能加载。未做任何更改。';

  @override
  String get nverEmptyTitle => '还没有已保存的版本';

  @override
  String get nverEmptyBody => '版本会在你写作时、你手动要求时以及恢复之前保存。';

  @override
  String nverWhen(DateTime date, DateTime time) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return '$dateString，$timeString';
  }

  @override
  String get nverReasonAutosave => '写作时保存';

  @override
  String get nverReasonManual => '由你保存';

  @override
  String get nverReasonPreRestore => '恢复前保留';

  @override
  String get nverReasonConflict => '来自另一台设备';

  @override
  String get nverReasonPending => '来自另一台设备，尚未保留';

  @override
  String get nverRestoreTitle => '恢复此版本？';

  @override
  String get nverRestoreBody => '笔记将回到此文字。它现在的内容会先保存为一个版本，以便你可以回来。';

  @override
  String get nverRestoreConfirm => '恢复版本';

  @override
  String get nverRestoreKeep => '取消';

  @override
  String get nverRestoredToast => '版本已恢复。之前的文字在历史记录中。';

  @override
  String get nverKeepAsVersion => '保留为一个版本';

  @override
  String get nverRestore => '恢复';

  @override
  String get nverDelete => '删除版本';

  @override
  String get nverDeletedToast => '版本已删除。';

  @override
  String get nverBack => '返回列表';

  @override
  String get nverCompareWith => '对比';

  @override
  String get nverVsCurrent => '当前笔记';

  @override
  String get nverChanges => '更改';

  @override
  String get nverNoBase => '没有可对比的内容。';

  @override
  String get nverSame => '没有差异。';

  @override
  String get nverText => '此版本的文字';

  @override
  String get nverAdded => '新增';

  @override
  String get nverRemoved => '删除';

  @override
  String get readingTitle => '阅读清单';

  @override
  String get readingNew => '添加条目';

  @override
  String get readingQueueUnavailable => '无法读取汇总数据。';

  @override
  String readingQueueOpen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 项待读',
      zero: '没有待读内容',
    );
    return '$_temp0';
  }

  @override
  String readingQueueTime(String time) {
    return '约 $time';
  }

  @override
  String readingQueueUnestimated(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 项没有预计时长',
    );
    return '$_temp0';
  }

  @override
  String readingMinutes(int count) {
    return '$count 分钟';
  }

  @override
  String readingHours(int count) {
    return '$count 小时';
  }

  @override
  String readingHoursMinutes(int hours, int minutes) {
    return '$hours 小时 $minutes 分钟';
  }

  @override
  String get readingStatusToRead => '待读';

  @override
  String get readingStatusReading => '在读';

  @override
  String get readingStatusRead => '已读';

  @override
  String get readingStatusAbandoned => '已放弃';

  @override
  String get readingFilterAll => '所有条目';

  @override
  String readingFilterStatus(String status, int count) {
    return '$status $count';
  }

  @override
  String get readingFilterPriority => '按优先级筛选';

  @override
  String get readingPriorityAny => '任意优先级';

  @override
  String get readingFilterTag => '按标签筛选';

  @override
  String get readingSortLabel => '条目排序';

  @override
  String get readingSortAdded => '添加日期';

  @override
  String get readingSortTitle => '标题';

  @override
  String get readingSortPriority => '优先级';

  @override
  String get readingSortEstimate => '阅读时间';

  @override
  String readingRated(int stars) {
    return '评分 $stars（满分 5）';
  }

  @override
  String readingOpenLink(String title) {
    return '打开 $title 的链接';
  }

  @override
  String readingMenuLabel(String title) {
    return '$title 的操作';
  }

  @override
  String get readingSwipeRead => '标记为已读';

  @override
  String get readingSwipeDrop => '放弃';

  @override
  String get readingActionEdit => '编辑';

  @override
  String get readingActionRead => '标记为已读';

  @override
  String readingActionMoveTo(String status) {
    return '移到“$status”';
  }

  @override
  String get readingActionConvert => '转为任务';

  @override
  String get readingActionOpenTask => '打开任务';

  @override
  String get readingActionDelete => '删除';

  @override
  String readingMovedToast(String status) {
    return '已移到“$status”。';
  }

  @override
  String readingConvertedToast(String title) {
    return '已根据 $title 创建任务。';
  }

  @override
  String get readingConvertedAlready => '此条目已有对应的任务。';

  @override
  String get readingOpenTask => '打开任务';

  @override
  String get readingDeletedToast => '条目已删除。';

  @override
  String get readingLinkFailed => '无法打开该链接。';

  @override
  String readingRateTitle(String title) {
    return '已读完 $title';
  }

  @override
  String get readingRateBody => '如果愿意，可以添加评分，也可以跳过。';

  @override
  String get readingRateLabel => '评分';

  @override
  String get readingRateNone => '无评分';

  @override
  String readingRateStars(int stars) {
    return '$stars';
  }

  @override
  String get readingRateSave => '标记为已读';

  @override
  String get readingFormTitleNew => '添加条目';

  @override
  String get readingFormTitleEdit => '编辑条目';

  @override
  String get readingFormTitle => '标题';

  @override
  String get readingFormTitleRequired => '请为条目填写标题。';

  @override
  String readingFormTitleTooLong(int max) {
    return '标题最多 $max 个字符。';
  }

  @override
  String get readingFormUrl => '链接';

  @override
  String get readingFormOptional => '可选';

  @override
  String get readingFormEstimate => '阅读所需分钟数';

  @override
  String get readingFormEstimateInvalid => '请输入整数分钟数，或留空。';

  @override
  String get readingFormPriority => '优先级';

  @override
  String get readingFormPriorityNone => '无优先级';

  @override
  String get readingFormNotes => '笔记';

  @override
  String get readingFormAdd => '添加条目';

  @override
  String get readingUrlMissingScheme => '此链接前面没有 https://。将按输入内容保存。';

  @override
  String get readingUrlUnsupported => '此类链接无法从这里打开。将按输入内容保存。';

  @override
  String get readingUrlInvalid => '这看起来不像网址。将按输入内容保存。';

  @override
  String get readingUrlFix => '添加 https://';

  @override
  String get readingEmptyTitle => '还没有要读的内容';

  @override
  String get readingEmptyBody => '在这里保存文章、链接和书籍，然后挑选接下来要读的内容。';

  @override
  String get readingEmptyAction => '添加你的第一个条目';

  @override
  String get readingNoResultsTitle => '没有匹配的条目';

  @override
  String get readingNoResultsBody => '没有条目符合你选择的筛选条件。';

  @override
  String readingNoResultsTotal(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '有 $count 个条目被筛选条件隐藏',
    );
    return '$_temp0';
  }

  @override
  String get readingClearFilters => '清除筛选';

  @override
  String get readingLoadErrorTitle => '无法加载阅读清单';

  @override
  String get readingLoadError => '你的阅读清单未能加载。没有丢失任何内容。';

  @override
  String get templatesTitle => '模板';

  @override
  String get templatesNewTask => '新建任务模板';

  @override
  String get templatesNewProject => '新建项目模板';

  @override
  String get templatesKindLabel => '模板类型';

  @override
  String get templatesKindTask => '任务模板';

  @override
  String get templatesKindProject => '项目模板';

  @override
  String get templatesBuiltIn => '内置';

  @override
  String get templatesCustom => '你的模板';

  @override
  String get templatesBuiltInErrorTitle => '无法设置内置模板';

  @override
  String get templatesBuiltInError => '你自己的模板不受影响。';

  @override
  String get templatesLoadErrorTitle => '无法加载模板';

  @override
  String get templatesLoadError => '你的模板未能加载。没有丢失任何内容。';

  @override
  String get templatesCustomEmptyTask => '你还没有创建任务模板。可以复制一个内置模板，或新建一个。';

  @override
  String get templatesCustomEmptyProject => '你还没有创建项目模板。可以复制一个内置模板，或新建一个。';

  @override
  String templatesCountTask(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个任务',
    );
    return '$_temp0';
  }

  @override
  String templatesCountProject(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个里程碑和任务',
    );
    return '$_temp0';
  }

  @override
  String templatesMenuLabel(String name) {
    return '$name 的操作';
  }

  @override
  String get templatesUse => '使用模板';

  @override
  String get templatesDuplicate => '创建副本';

  @override
  String get templatesEdit => '编辑';

  @override
  String get templatesDelete => '删除';

  @override
  String get templatesShowItems => '显示它会创建的内容';

  @override
  String get templatesHideItems => '隐藏列表';

  @override
  String get templatesItemsError => '无法读取这些条目。';

  @override
  String get templatesMilestoneMark => '里程碑';

  @override
  String templatesDayOffset(int day) {
    String _temp0 = intl.Intl.pluralLogic(
      day,
      locale: localeName,
      other: '$day 天后',
      zero: '开始当天',
    );
    return '$_temp0';
  }

  @override
  String get templatesOptional => '可选';

  @override
  String templatesCopyName(String name) {
    return '$name（副本）';
  }

  @override
  String templatesDeleteTitle(String name) {
    return '删除 $name？';
  }

  @override
  String get templatesDeleteBody => '该模板将被移除。已根据它创建的任务和项目保持不变。删除后你可以立即撤销。';

  @override
  String get templatesDeleteConfirm => '删除模板';

  @override
  String get templatesDeleteKeep => '保留模板';

  @override
  String get templatesDeletedToast => '模板已删除。';

  @override
  String templatesAppliedTasks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已创建 $count 个任务。',
    );
    return '$_temp0';
  }

  @override
  String templatesAppliedProject(int milestones, int tasks) {
    String _temp0 = intl.Intl.pluralLogic(
      milestones,
      locale: localeName,
      other: '$milestones 个里程碑',
    );
    String _temp1 = intl.Intl.pluralLogic(
      tasks,
      locale: localeName,
      other: '$tasks 个任务',
    );
    return '已创建项目，包含 $_temp0和 $_temp1。';
  }

  @override
  String get templatesOpenProject => '打开项目';

  @override
  String templatesApplyTitle(String name) {
    return '使用 $name';
  }

  @override
  String get templatesApplyBusy => '正在创建';

  @override
  String get templatesApplyFailed => '模板未能应用，因此没有添加任何内容。请重试。';

  @override
  String get templatesApplyProjectName => '项目名称';

  @override
  String get templatesApplyNameRequired => '请为项目填写名称。';

  @override
  String get templatesApplyStart => '开始日期';

  @override
  String get templatesApplyProject => '将任务添加到项目';

  @override
  String get templatesApplyNoProject => '无项目';

  @override
  String get templatesApplyArea => '领域';

  @override
  String get templatesApplyNoArea => '无领域';

  @override
  String templatesApplyPreviewTasks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '将创建 $count 个任务。',
    );
    return '$_temp0';
  }

  @override
  String templatesApplyPreviewProject(int milestones, int tasks) {
    String _temp0 = intl.Intl.pluralLogic(
      milestones,
      locale: localeName,
      other: '$milestones 个里程碑',
    );
    String _temp1 = intl.Intl.pluralLogic(
      tasks,
      locale: localeName,
      other: '$tasks 个任务',
    );
    return '将创建一个项目，包含 $_temp0和 $_temp1。';
  }

  @override
  String templatesApplyRange(String from, String to) {
    return '日期范围为 $from 至 $to。';
  }

  @override
  String get templatesApplyConfirm => '创建';

  @override
  String get templatesEditorTitleNewTask => '新建任务模板';

  @override
  String get templatesEditorTitleNewProject => '新建项目模板';

  @override
  String get templatesEditorTitleEdit => '编辑模板';

  @override
  String get templatesEditorName => '名称';

  @override
  String get templatesEditorNameRequired => '请为模板填写名称。';

  @override
  String templatesEditorNameTooLong(int max) {
    return '名称最多 $max 个字符。';
  }

  @override
  String get templatesEditorEmoji => '表情符号';

  @override
  String get templatesEditorDescription => '描述';

  @override
  String get templatesEditorItems => '它会创建的内容';

  @override
  String get templatesEditorNeedItem => '请至少添加一个任务。';

  @override
  String get templatesEditorItemTitleRequired => '请为此项填写标题。';

  @override
  String get templatesEditorDayInvalid => '天数必须是大于等于 0 的整数。';

  @override
  String get templatesEditorEstimateInvalid => '预计时长必须是整数分钟数。';

  @override
  String templatesEditorItemTitle(int n) {
    return '任务 $n 的标题';
  }

  @override
  String templatesEditorMilestoneTitle(int n) {
    return '里程碑 $n 的名称';
  }

  @override
  String get templatesEditorItemHint => '任务标题';

  @override
  String get templatesEditorMilestoneHint => '里程碑名称';

  @override
  String templatesEditorDay(int n) {
    return '条目 $n 在开始日期之后的天数';
  }

  @override
  String get templatesEditorDayHint => '天数';

  @override
  String templatesEditorPriority(int n) {
    return '任务 $n 的优先级';
  }

  @override
  String get templatesEditorPriorityNone => '无优先级';

  @override
  String templatesEditorEstimate(int n) {
    return '任务 $n 的分钟数';
  }

  @override
  String get templatesEditorEstimateHint => '分钟';

  @override
  String templatesEditorMoveUp(int n) {
    return '上移条目 $n';
  }

  @override
  String templatesEditorMoveDown(int n) {
    return '下移条目 $n';
  }

  @override
  String templatesEditorRemove(int n) {
    return '移除条目 $n';
  }

  @override
  String get templatesEditorAddTask => '添加任务';

  @override
  String get templatesEditorAddMilestone => '添加里程碑';

  @override
  String get finSectionOverview => '财务';

  @override
  String get finSectionTransactions => '交易';

  @override
  String get finSectionAccounts => '账户';

  @override
  String get finSectionTransfers => '转账';

  @override
  String get finSectionsLabel => '财务分区';

  @override
  String get finBackToOverview => '返回财务';

  @override
  String get finLoadErrorTitle => '无法加载你的账户';

  @override
  String get finLoadError => '未做任何更改。请重试。';

  @override
  String get finRetry => '重试';

  @override
  String get finBalanceUnavailable => '余额不可用';

  @override
  String get finOverviewEmptyTitle => '添加你的第一个账户';

  @override
  String get finOverviewEmptyBody => '每笔交易都属于一个账户，例如现金或银行账户。添加一个账户即可开始记账。';

  @override
  String get finOverviewEmptyAction => '添加账户';

  @override
  String get finNetWorthTitle => '净资产';

  @override
  String finNetWorthIn(String currency) {
    return '以$currency计';
  }

  @override
  String get finAmountEmpty => '请输入金额。';

  @override
  String get finAmountNotANumber => '请使用数字，且最多一个小数点。';

  @override
  String finAmountTooManyDecimals(String currency, int places) {
    String _temp0 = intl.Intl.pluralLogic(
      places,
      locale: localeName,
      other: '保留 $places 位小数',
      zero: '不含小数位',
    );
    return '$currency 最多$_temp0。';
  }

  @override
  String get finAmountBadGrouping => '金额中逗号的位置不正确。';

  @override
  String get finAmountTooLarge => '金额过大。';

  @override
  String get finAmountWrongCurrency => '该金额使用的币种不同。';

  @override
  String get finAmountZero => '金额必须大于零。';

  @override
  String get finAmountNegative => '金额不能为负数。';

  @override
  String get finRuleNotFound => '该记录已不存在。列表已刷新。';

  @override
  String get finRuleVoided => '该记录已作废。如需更改，请先恢复它。';

  @override
  String get finRuleSuperseded => '该记录此后已被更正。请改为打开它的当前版本。';

  @override
  String get finRuleReversalOfReversal => '退款不能再被退款。请改为记录一笔新交易。';

  @override
  String get finRuleAlreadyReversed => '该记录已有退款。每笔记录只能退款一次。';

  @override
  String get finRuleHasLiveReversal => '该记录有一笔退款。请先作废该退款。';

  @override
  String get finRuleReversalOrphan => '在被退款的记录处于作废或已更正状态时，无法恢复该退款。';

  @override
  String get finRuleUnknownAccount => '该账户已不存在。';

  @override
  String get finRuleUnknownGoal => '该储蓄目标已不存在。';

  @override
  String get finRuleUnknownDebt => '该债务已不存在。';

  @override
  String get finRuleUnknownCategory => '该分类已不存在。';

  @override
  String get finRuleInvalid => '该条目无效。请检查金额、日期和账户。';

  @override
  String get finRuleCurrencyMismatch => '金额与账户使用的币种不同。';

  @override
  String get finRuleNoChange => '没有影响资金的更改，因此未做更正。';

  @override
  String get finRuleOverpayment => '该付款超过了剩余应付金额。';

  @override
  String get finRuleAccountInUse => '此账户已有记录，因此无法更改其期初余额和币种。请对账以记录一笔调整。';

  @override
  String get finRuleNotCurrent => '该记录已被更正或作废。请编辑它的当前版本。';

  @override
  String get finRuleDeleteRestricted => '仍有记录在使用它，因此无法删除。请改为归档。';

  @override
  String get facctAdd => '添加账户';

  @override
  String get facctFormTitleNew => '新建账户';

  @override
  String get facctFormTitleEdit => '编辑账户';

  @override
  String get facctFormResize => '调整账户表单大小';

  @override
  String get facctFormSave => '保存';

  @override
  String get facctFormCreate => '添加账户';

  @override
  String get facctCancel => '取消';

  @override
  String get facctFieldName => '名称';

  @override
  String get facctFieldKind => '类型';

  @override
  String get facctFieldCurrency => '币种';

  @override
  String get facctFieldOpening => '期初余额';

  @override
  String get facctFieldColour => '颜色';

  @override
  String get facctFieldOptional => '可选';

  @override
  String get facctNameRequired => '请为账户填写名称。';

  @override
  String get facctOpeningHelp => '账户在你第一条记录之前的余额。账户一旦有了记录就无法更改。';

  @override
  String get facctOpeningLocked => '已锁定：此账户有记录。要更改账户余额，请对账。';

  @override
  String get facctCurrencyLocked => '账户一旦有了记录，币种就无法更改。';

  @override
  String get facctKindCash => '现金';

  @override
  String get facctKindBank => '银行账户';

  @override
  String get facctKindCard => '银行卡';

  @override
  String get facctKindWallet => '电子钱包';

  @override
  String get facctLoadErrorTitle => '无法加载账户';

  @override
  String get facctLoadError => '未做任何更改。请重试。';

  @override
  String get facctRetry => '重试';

  @override
  String get facctEmptyTitle => '还没有账户';

  @override
  String get facctEmptyBody => '你记录的所有内容都属于某个账户，例如现金或银行账户。添加一个即可开始。';

  @override
  String get facctEmptyAction => '添加账户';

  @override
  String facctTotalIn(String currency) {
    return '$currency合计';
  }

  @override
  String facctActions(String name) {
    return '$name 的操作';
  }

  @override
  String facctKindAndCurrency(String kind, String currency) {
    return '$kind · $currency';
  }

  @override
  String facctOpeningLine(String amount) {
    return '期初 $amount';
  }

  @override
  String get facctNoRecords => '还没有记录';

  @override
  String facctActivityLine(int count, DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 条记录',
    );
    return '$_temp0，最近一条在 $dateString';
  }

  @override
  String get facctViewTransactions => '查看交易';

  @override
  String get facctArchivedTitle => '已归档';

  @override
  String get facctMenuEdit => '编辑';

  @override
  String get facctMenuReconcile => '对账';

  @override
  String get facctMenuMoveUp => '上移';

  @override
  String get facctMenuMoveDown => '下移';

  @override
  String get facctMenuArchive => '归档';

  @override
  String get facctMenuUnarchive => '取消归档';

  @override
  String get facctMenuDelete => '删除';

  @override
  String facctToastArchived(String name) {
    return '$name 已归档。';
  }

  @override
  String facctToastDeleted(String name) {
    return '$name 已删除。';
  }

  @override
  String facctToastAdjusted(String amount) {
    return '已记录 $amount 的调整。';
  }

  @override
  String facctDeleteTitle(String name) {
    return '删除 $name？';
  }

  @override
  String get facctDeleteBody => '它没有记录，因此不会丢失任何内容。删除后你可以立即撤销。';

  @override
  String get facctDeleteConfirm => '删除账户';

  @override
  String facctBlockedTitle(String name) {
    return '$name 有记录';
  }

  @override
  String facctBlockedBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '有 $count 条记录使用此账户',
    );
    return '$_temp0。有记录的账户无法删除，因为其历史记录必须保持可读。请改为归档：它会从选择列表中消失，但保留历史记录。';
  }

  @override
  String get facctBlockedArchive => '改为归档';

  @override
  String facctReconcileTitle(String name) {
    return '对账 $name';
  }

  @override
  String get facctReconcileIntro => '输入你的银行或钱包显示的余额。TaskFlow 会将它与你的记录合计进行对比。';

  @override
  String get facctReconcileComputed => '根据记录计算';

  @override
  String get facctReconcileField => '银行或钱包显示的余额';

  @override
  String get facctReconcileMatches => '一致。无需记录。';

  @override
  String facctReconcileLower(String amount) {
    return '你的记录比你所填的少 $amount。';
  }

  @override
  String facctReconcileHigher(String amount) {
    return '你的记录比你所填的多 $amount。';
  }

  @override
  String get facctReconcileUnavailable => '无法得到计算余额，因此没有可对比的内容。';

  @override
  String get facctReconcileReason => '调整原因';

  @override
  String get facctReconcileReasonDefault => '已与所填余额对账';

  @override
  String get facctReconcileReasonRequired => '请填写调整原因。';

  @override
  String get facctReconcileRecord => '记录调整';

  @override
  String get facctReconcileClose => '关闭';

  @override
  String get fformTitleNew => '新建交易';

  @override
  String get fformTitleEdit => '编辑交易';

  @override
  String get fformResize => '调整交易表单大小';

  @override
  String get fformKindLabel => '类型';

  @override
  String get fformKindExpense => '支出';

  @override
  String get fformKindIncome => '收入';

  @override
  String get fformKindTransfer => '转账';

  @override
  String get fformTransferInEdit => '交易无法转为转账。请改为记录一笔转账。';

  @override
  String fformFieldAmount(String currency) {
    return '金额（$currency）';
  }

  @override
  String get fformClearAmount => '清除金额';

  @override
  String get fformFieldAccount => '账户';

  @override
  String get fformAccountHint => '选择账户';

  @override
  String get fformAccountEmpty => '还没有账户。请在“账户”下添加。';

  @override
  String get fformAccountNeeded => '请选择账户。';

  @override
  String fformAccountOption(String name, String balance) {
    return '$name，$balance';
  }

  @override
  String fformAccountOptionUnavailable(String name) {
    return '$name，余额不可用';
  }

  @override
  String get fformFieldCategory => '分类';

  @override
  String get fformCategoryHint => '选择分类';

  @override
  String get fformCategoryEmpty => '此类型还没有分类。';

  @override
  String get fformCategoryNeeded => '请选择分类。';

  @override
  String get fformFrequent => '常用';

  @override
  String get fformFieldDate => '日期';

  @override
  String get fformFieldDescription => '描述';

  @override
  String get fformFieldOptional => '可选';

  @override
  String get fformReceipts => '收据';

  @override
  String get fformReceiptAttach => '附加收据';

  @override
  String fformReceiptStaged(String name) {
    return '保存时将附加 $name。';
  }

  @override
  String fformReceiptRemove(String name) {
    return '移除 $name';
  }

  @override
  String fformReceiptCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已附加 $count 张收据',
    );
    return '$_temp0';
  }

  @override
  String get fformReceiptTooLarge => '该文件超过 10 MB。';

  @override
  String get fformReceiptWrongType => '请附加照片（JPG、PNG、WebP 或 HEIC）或 PDF。';

  @override
  String get fformReceiptFailed => '交易已保存，但无法附加收据。';

  @override
  String get fformRecent => '使用最近的一条';

  @override
  String fformRecentItem(String label, String amount) {
    return '$label，$amount';
  }

  @override
  String get fformRecentNoDescription => '无描述';

  @override
  String get fformSave => '保存';

  @override
  String get fformSaveAnother => '保存并继续添加';

  @override
  String get fformCancel => '取消';

  @override
  String get fformSavedAnother => '已保存。可以录入下一笔。';

  @override
  String get fformCorrectionBanner => '保存将创建一条更正记录。原记录会保留在历史中。';

  @override
  String get fformPreviewNow => '当前余额';

  @override
  String get fformPreviewAfter => '保存后的余额';

  @override
  String get fformPreviewBelowZero => '这会使账户余额低于零。你仍然可以保存。';

  @override
  String get fformKeypadLabel => '金额键盘';

  @override
  String get fformKeypadDecimal => '小数点';

  @override
  String get fformKeypadDecimalOff => '小数点，此币种不使用';

  @override
  String get fformKeypadBackspace => '退格，长按清除';

  @override
  String get ftxAdd => '添加交易';

  @override
  String get ftxAudit => '审计视图';

  @override
  String get ftxAuditEmptyBody => '已更正和已删除的交易会显示在这里，并附有原因和时间。';

  @override
  String get ftxAuditEmptyTitle => '没有已更正或已删除的内容';

  @override
  String get ftxAuditErrorTitle => '无法加载审计视图';

  @override
  String get ftxAuditHistory => '显示历史';

  @override
  String get ftxAuditIntro => '这些交易不计入你的余额。保留它们是为了让你看到更改了什么以及何时更改。';

  @override
  String get ftxAuditResize => '调整审计视图大小';

  @override
  String get ftxAuditRestore => '恢复';

  @override
  String get ftxAuditTitle => '审计视图';

  @override
  String get ftxBulkClear => '清除选择';

  @override
  String get ftxBulkDelete => '删除';

  @override
  String get ftxBulkMixedTypes => '只选择收入或只选择支出，才能更改分类。';

  @override
  String get ftxBulkRecategorise => '更改分类';

  @override
  String ftxBulkStopped(int done, int total, String reason) {
    return '已删除 $done/$total。已停止：$reason';
  }

  @override
  String get ftxCancel => '取消';

  @override
  String get ftxColAccount => '账户';

  @override
  String get ftxColActions => '操作';

  @override
  String get ftxColAmount => '金额';

  @override
  String get ftxColCategory => '分类';

  @override
  String get ftxColDate => '日期';

  @override
  String get ftxColDescription => '描述';

  @override
  String get ftxColRunning => '累计净额';

  @override
  String ftxCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 笔交易',
    );
    return '$_temp0';
  }

  @override
  String get ftxDeleteHasRefund => '此交易有一笔退款。请先删除该退款。';

  @override
  String get ftxEmptyBody => '记录你花出或收到的钱。每条记录都会保留在历史中，因此错误总是可以更正。';

  @override
  String get ftxEmptyNoAccountAction => '添加账户';

  @override
  String get ftxEmptyNoAccountBody => '每笔交易都属于一个账户。请先添加一个。';

  @override
  String get ftxEmptyNoAccountTitle => '请先添加账户';

  @override
  String get ftxEmptyTitle => '还没有交易';

  @override
  String get ftxFieldAccount => '账户';

  @override
  String get ftxFieldAmount => '金额';

  @override
  String get ftxFieldCategory => '分类';

  @override
  String get ftxFieldDate => '日期';

  @override
  String get ftxFieldDescription => '描述';

  @override
  String get ftxFieldType => '类型';

  @override
  String get ftxFilterAccount => '账户';

  @override
  String get ftxFilterAllAccounts => '所有账户';

  @override
  String get ftxFilterAllCategories => '所有分类';

  @override
  String get ftxFilterAnyDate => '任意日期';

  @override
  String get ftxFilterCategory => '分类';

  @override
  String get ftxFilterClear => '清除筛选';

  @override
  String get ftxFilterCurrency => '币种';

  @override
  String get ftxFilterFrom => '从';

  @override
  String get ftxFilterTo => '到';

  @override
  String get ftxFilterType => '类型';

  @override
  String get ftxFilterTypeAll => '全部';

  @override
  String get ftxFilters => '筛选';

  @override
  String get ftxFiltersOn => '筛选（已启用）';

  @override
  String get ftxGroupBy => '分组方式';

  @override
  String get ftxGroupCategory => '分类';

  @override
  String get ftxGroupDay => '按日';

  @override
  String get ftxGroupMonth => '按月';

  @override
  String get ftxGroupNone => '不分组';

  @override
  String get ftxGroupWeek => '按周';

  @override
  String ftxHeaderAsc(String column) {
    return '$column，升序排列';
  }

  @override
  String ftxHeaderDesc(String column) {
    return '$column，降序排列';
  }

  @override
  String ftxHeadingDay(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String ftxHeadingMonth(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMM(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String ftxHeadingNet(String net) {
    return '净额 $net';
  }

  @override
  String get ftxHeadingUncategorised => '未分类';

  @override
  String ftxHeadingWeek(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString 起的一周';
  }

  @override
  String ftxHistoryChange(String field, String before, String after) {
    return '$field：$before 改为 $after';
  }

  @override
  String get ftxHistoryChanged => '更改内容';

  @override
  String ftxHistoryCorrection(int n) {
    return '更正 $n';
  }

  @override
  String get ftxHistoryCurrent => '当前版本';

  @override
  String get ftxHistoryErrorTitle => '无法加载历史记录';

  @override
  String get ftxHistoryGone => '此交易已不存在。';

  @override
  String ftxHistoryLine(String type, String account, String date) {
    return '$account 的$type，$date';
  }

  @override
  String get ftxHistoryNotCounted => '不计入：它在并发编辑中落败';

  @override
  String get ftxHistoryOriginal => '原记录';

  @override
  String ftxHistoryRefundOf(String summary) {
    return '$summary 的退款';
  }

  @override
  String ftxHistoryRefundedBy(String summary) {
    return '已由 $summary 退款';
  }

  @override
  String get ftxHistoryReplaced => '已被更正记录替换';

  @override
  String get ftxHistoryResize => '调整历史记录大小';

  @override
  String get ftxHistoryTitle => '历史';

  @override
  String get ftxHistoryVoided => '已删除（作废）';

  @override
  String get ftxLoadError => '未做任何更改。请重试。';

  @override
  String get ftxLoadErrorTitle => '无法加载交易';

  @override
  String get ftxMenuDelete => '删除';

  @override
  String get ftxMenuDuplicate => '复制';

  @override
  String get ftxMenuEdit => '编辑';

  @override
  String get ftxMenuHistory => '历史';

  @override
  String get ftxMenuReverse => '冲销（退款）';

  @override
  String get ftxNarrow => '收窄此列';

  @override
  String get ftxNoCategory => '无分类';

  @override
  String get ftxNoDescription => '无描述';

  @override
  String get ftxNoMatchBody => '没有符合筛选条件的交易。';

  @override
  String get ftxNoMatchTitle => '没有匹配的内容';

  @override
  String ftxNoMatchTotal(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '有 $count 笔交易被筛选条件隐藏',
    );
    return '$_temp0';
  }

  @override
  String get ftxOptional => '可选';

  @override
  String get ftxRecategoriseBody => '只会更改分类，不会生成历史记录。';

  @override
  String get ftxRecategoriseConfirm => '更改分类';

  @override
  String get ftxRecategoriseEmpty => '没有分类';

  @override
  String get ftxRecategoriseHint => '选择分类';

  @override
  String ftxRecategoriseTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: ' $count 笔交易',
    );
    return '更改$_temp0的分类';
  }

  @override
  String get ftxRetry => '重试';

  @override
  String get ftxReverseAlready => '此交易已退款。';

  @override
  String ftxReverseBody(String summary) {
    return '$summary\n\n这将记录一笔退款：在下方日期生成一条相反的记录。两条记录都保留在历史中并相互关联、相互抵消。仅在钱确实退回时使用。如需修正错误，请改用“编辑”。';
  }

  @override
  String get ftxReverseConfirm => '记录退款';

  @override
  String get ftxReverseDate => '退款日期';

  @override
  String get ftxReverseNote => '备注';

  @override
  String get ftxReverseOfReversal => '退款不能再被退款。';

  @override
  String get ftxReverseTitle => '冲销此交易？';

  @override
  String ftxRowActions(String name) {
    return '$name 的操作';
  }

  @override
  String ftxRowMeta(String account, String category) {
    return '$account · $category';
  }

  @override
  String ftxRowSummary(String label, String amount) {
    return '$label，$amount';
  }

  @override
  String get ftxSearchClear => '清除搜索';

  @override
  String get ftxSearchHint => '搜索描述';

  @override
  String get ftxSearchLabel => '搜索交易';

  @override
  String get ftxSelectAll => '选择所有交易';

  @override
  String ftxSelectRow(String name) {
    return '选择 $name';
  }

  @override
  String ftxSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已选择 $count 项',
    );
    return '$_temp0';
  }

  @override
  String get ftxTableLabel => '交易';

  @override
  String get ftxTagEdited => '已编辑';

  @override
  String get ftxTagEditedHint => '打开此交易的历史记录';

  @override
  String get ftxTagReceipt => '有收据';

  @override
  String get ftxTagRefund => '退款';

  @override
  String get ftxTagRefundHint => '打开该退款及其所退款的交易';

  @override
  String get ftxTagRefunded => '已退款';

  @override
  String get ftxTagRefundedHint => '打开该交易及其退款';

  @override
  String get ftxToastCorrected => '已保存为更正。原记录保留在历史中。';

  @override
  String get ftxToastEdited => '更改已保存。';

  @override
  String ftxToastRecategorised(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: ' $count 笔交易',
    );
    return '已更改$_temp0的分类。';
  }

  @override
  String get ftxToastRestored => '交易已恢复。';

  @override
  String get ftxToastReversed => '退款已记录。';

  @override
  String get ftxToastSaved => '交易已保存。';

  @override
  String get ftxToastVoided => '交易已删除。它保留在历史中。';

  @override
  String ftxToastVoidedMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已删除 $count 笔交易',
    );
    return '$_temp0。它们保留在历史中。';
  }

  @override
  String get ftxTotalExpense => '支出';

  @override
  String get ftxTotalIncome => '收入';

  @override
  String get ftxTotalNet => '净额';

  @override
  String get ftxTypeExpense => '支出';

  @override
  String get ftxTypeIncome => '收入';

  @override
  String get ftxUndoVoidReason => '录入后立即撤销';

  @override
  String ftxVoidBody(String summary) {
    return '$summary\n\n删除即作废：它将不再计入你的余额和合计，但会保留在历史中，你可以恢复它。';
  }

  @override
  String ftxVoidBodyMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: ' $count 笔交易',
    );
    return '删除即作废$_temp0：它们将不再计入你的余额和合计，但会保留在历史中，你可以恢复它们。';
  }

  @override
  String get ftxVoidConfirm => '删除';

  @override
  String get ftxVoidReason => '原因';

  @override
  String ftxVoidReasonLine(String reason) {
    return '原因：$reason';
  }

  @override
  String get ftxVoidTitle => '删除此交易？';

  @override
  String ftxVoidTitleMany(int count) {
    return '删除 $count 笔交易？';
  }

  @override
  String ftxVoidedOn(DateTime date, DateTime time) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return '于 $dateString $timeString 作废';
  }

  @override
  String get ftxWiden => '加宽此列';

  @override
  String get fxferAccountEmpty => '还没有账户。请在“账户”下添加。';

  @override
  String get fxferAccountHint => '选择账户';

  @override
  String fxferAccountOption(String name, String balance) {
    return '$name，$balance';
  }

  @override
  String fxferAccountOptionUnavailable(String name) {
    return '$name，余额不可用';
  }

  @override
  String get fxferAdd => '添加转账';

  @override
  String get fxferAudit => '审计视图';

  @override
  String get fxferAuditEmptyBody => '已更正和已删除的转账会显示在这里，并附有原因和时间。';

  @override
  String get fxferAuditEmptyTitle => '没有已更正或已删除的内容';

  @override
  String get fxferAuditErrorTitle => '无法加载审计视图';

  @override
  String get fxferAuditIntro => '这些转账不会移动任何余额。保留它们是为了让你看到更改了什么以及何时更改。';

  @override
  String fxferAuditLine(String from, String to, String date) {
    return '$from 到 $to，$date';
  }

  @override
  String get fxferAuditNotCounted => '不计入：它在并发编辑中落败';

  @override
  String get fxferAuditReplaced => '已被更正记录替换';

  @override
  String get fxferAuditResize => '调整审计视图大小';

  @override
  String get fxferAuditRestore => '恢复';

  @override
  String get fxferAuditTitle => '审计视图';

  @override
  String get fxferAuditVoided => '已删除（作废）';

  @override
  String get fxferBelowZero => '这会使转出账户余额低于零。你仍然可以保存。';

  @override
  String get fxferCancel => '取消';

  @override
  String get fxferColActions => '操作';

  @override
  String get fxferColAmount => '金额';

  @override
  String get fxferColDate => '日期';

  @override
  String get fxferColDescription => '描述';

  @override
  String get fxferColFee => '手续费';

  @override
  String get fxferColFrom => '转出';

  @override
  String get fxferColTo => '转入';

  @override
  String get fxferDeleteHasReversal => '此转账有一笔冲销。请先删除该冲销。';

  @override
  String get fxferEmptyBody => '在你的账户之间转移资金，可附带手续费。每笔转账都会保留在历史中。';

  @override
  String get fxferEmptyNeedAction => '添加账户';

  @override
  String get fxferEmptyNeedBody => '转账是在两个账户之间转移资金。';

  @override
  String get fxferEmptyNeedTitle => '请先添加第二个账户';

  @override
  String get fxferEmptyTitle => '还没有转账';

  @override
  String get fxferFeeAccountHelp => '手续费从此账户扣除，不计入到账金额。';

  @override
  String fxferFeeLine(String fee, String account) {
    return '手续费 $fee，由 $account 支付';
  }

  @override
  String fxferFieldAmount(String currency) {
    return '金额（$currency）';
  }

  @override
  String get fxferFieldDate => '日期';

  @override
  String get fxferFieldDescription => '描述';

  @override
  String fxferFieldFee(String currency) {
    return '手续费（$currency）';
  }

  @override
  String get fxferFieldFeeAccount => '支付手续费的账户';

  @override
  String get fxferFieldFrom => '转出账户';

  @override
  String get fxferFieldTo => '转入账户';

  @override
  String get fxferFilterAccount => '账户';

  @override
  String get fxferFilterAll => '所有账户';

  @override
  String get fxferFilterAnyDate => '任意日期';

  @override
  String get fxferFilterClear => '清除筛选';

  @override
  String get fxferFilterFrom => '从';

  @override
  String get fxferFilterTo => '到';

  @override
  String get fxferFormResize => '调整转账表单大小';

  @override
  String get fxferFormTitleEdit => '编辑转账';

  @override
  String get fxferFormTitleNew => '新建转账';

  @override
  String get fxferFromNeeded => '请选择转出资金的账户。';

  @override
  String get fxferLoadError => '未做任何更改。请重试。';

  @override
  String get fxferLoadErrorTitle => '无法加载转账';

  @override
  String get fxferMenuDelete => '删除';

  @override
  String get fxferMenuEdit => '编辑';

  @override
  String get fxferMenuReverse => '冲销（退回）';

  @override
  String get fxferNarrow => '收窄此列';

  @override
  String get fxferNeedTwo => '转账需要两个账户。请先添加另一个账户。';

  @override
  String get fxferNoMatchBody => '没有符合筛选条件的转账。';

  @override
  String get fxferNoMatchTitle => '没有匹配的内容';

  @override
  String fxferNoMatchTotal(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '有 $count 笔转账被筛选条件隐藏',
    );
    return '$_temp0';
  }

  @override
  String get fxferOptional => '可选';

  @override
  String get fxferRetry => '重试';

  @override
  String get fxferReverseAlready => '此转账已被冲销。';

  @override
  String fxferReverseBody(String summary) {
    return '$summary\n\n这将记录该转账被退回：金额在下方日期退回转出账户。两条记录都保留在历史中并相互关联。手续费不退。如需修正错误，请改用“编辑”。';
  }

  @override
  String get fxferReverseConfirm => '记录冲销';

  @override
  String get fxferReverseOfReversal => '冲销不能再被冲销。';

  @override
  String get fxferReverseTitle => '冲销此转账？';

  @override
  String fxferRoute(String from, String to) {
    return '$from 到 $to';
  }

  @override
  String fxferRowActions(String name) {
    return '$name 的操作';
  }

  @override
  String get fxferSameAccount => '请选择两个不同的账户。';

  @override
  String get fxferSave => '保存';

  @override
  String get fxferSelectAll => '选择所有转账';

  @override
  String fxferSelectRow(String name) {
    return '选择 $name';
  }

  @override
  String get fxferSourceAfter => '保存后转出账户的余额';

  @override
  String get fxferSourceNow => '转出账户当前余额';

  @override
  String fxferSummary(String from, String to, String amount) {
    return '$from 到 $to，$amount';
  }

  @override
  String get fxferTableLabel => '转账';

  @override
  String get fxferTagBounced => '冲销';

  @override
  String get fxferTagEdited => '已编辑';

  @override
  String get fxferTagEditedHint => '打开审计视图';

  @override
  String get fxferTagReversed => '已冲销';

  @override
  String get fxferToEmpty => '没有其他账户使用此币种。';

  @override
  String get fxferToNeeded => '请选择资金转入的账户。';

  @override
  String fxferToastBelowZero(String account, String balance) {
    return '$account 现已低于零：$balance。';
  }

  @override
  String get fxferToastCorrected => '已保存为更正。原记录保留在历史中。';

  @override
  String get fxferToastEdited => '描述已保存。';

  @override
  String get fxferToastRestored => '转账已恢复。';

  @override
  String get fxferToastReversed => '冲销已记录。';

  @override
  String get fxferToastSaved => '转账已保存。';

  @override
  String get fxferToastVoided => '转账已删除。它保留在历史中。';

  @override
  String fxferVoidBody(String summary) {
    return '$summary\n\n删除即作废：它将不再在账户之间转移资金，但会保留在历史中，你可以恢复它。';
  }

  @override
  String fxferVoidReasonLine(String reason) {
    return '原因：$reason';
  }

  @override
  String get fxferVoidTitle => '删除此转账？';

  @override
  String fxferVoidedOn(DateTime date, DateTime time) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return '于 $dateString $timeString 作废';
  }

  @override
  String get fxferWiden => '加宽此列';

  @override
  String fcomMonthName(DateTime month) {
    final intl.DateFormat monthDateFormat = intl.DateFormat.yMMMM(localeName);
    final String monthString = monthDateFormat.format(month);

    return '$monthString';
  }

  @override
  String get fcomMonthNext => '下个月';

  @override
  String get fcomMonthPrevious => '上个月';

  @override
  String get fbudAdd => '设置限额';

  @override
  String get fbudAddNoCategory => '本月每个支出分类都已设置限额。';

  @override
  String fbudBarSpoken(int percent) {
    return '已用限额的 $percent%';
  }

  @override
  String get fbudCancel => '取消';

  @override
  String get fbudCategoryEmpty => '没有可选的支出分类。';

  @override
  String get fbudCategoryHint => '选择分类';

  @override
  String get fbudCategoryNeeded => '请选择分类。';

  @override
  String get fbudCopy => '复制上月限额';

  @override
  String fbudCopyBody(int count, String from, String to) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: ' $count 项限额',
    );
    return '将把 $from 的$_temp0写入 $to。$to 中已有自己限额的分类保持不变。';
  }

  @override
  String get fbudCopyClose => '关闭';

  @override
  String get fbudCopyConfirm => '复制限额';

  @override
  String fbudCopyLine(String name, String limit) {
    return '$name：$limit';
  }

  @override
  String fbudCopyMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '另有 $count 项',
    );
    return '$_temp0';
  }

  @override
  String fbudCopyNothing(String from, String to) {
    return '$from 没有自己的限额可复制，或者 $to 已为每一项设置了自己的限额。更早设置的限额仍适用于 $to。';
  }

  @override
  String fbudCopyTitle(String to) {
    return '将限额复制到 $to？';
  }

  @override
  String get fbudCurrencyLabel => '币种';

  @override
  String fbudEditorApplies(String month) {
    return '此限额适用于 $month 以及之后的每个月，直到你设置新的限额。';
  }

  @override
  String fbudEditorInheritedNote(DateTime from, String month) {
    final intl.DateFormat fromDateFormat = intl.DateFormat.yMMMM(localeName);
    final String fromString = fromDateFormat.format(from);

    return '$month 使用的是为 $fromString 设置的限额。保存只会为 $month 写入限额；$fromString 保持不变。';
  }

  @override
  String get fbudEditorResize => '加宽面板';

  @override
  String get fbudEditorTitleEdit => '编辑限额';

  @override
  String get fbudEditorTitleNew => '设置限额';

  @override
  String get fbudEmptyBody => '选择一个分类，并设定你每月在其中最多想花多少。下面是根据你最近三个月支出得出的限额建议。';

  @override
  String get fbudEmptyBodyNoHistory =>
      '选择一个分类，并设定你每月在其中最多想花多少。有了一个月的支出记录后，这里会给出限额建议。';

  @override
  String get fbudEmptyTitle => '还没有预算';

  @override
  String get fbudFieldCategory => '分类';

  @override
  String fbudFieldLimit(String currency) {
    return '每月限额（$currency）';
  }

  @override
  String get fbudFieldThreshold => '在此比例提醒我（百分比）';

  @override
  String fbudGoalAmounts(String saved, String target) {
    return '$saved/$target';
  }

  @override
  String fbudGoalBarSpoken(String name, int percent) {
    return '$name：已存 $percent%';
  }

  @override
  String fbudGoalLine(String name, int percent) {
    return '$name，$percent%';
  }

  @override
  String get fbudHistoryClose => '关闭';

  @override
  String get fbudHistoryError => '无法读取历史记录。';

  @override
  String fbudHistoryTitle(String name) {
    return '$name：最近几个月';
  }

  @override
  String fbudInheritedFrom(DateTime month) {
    final intl.DateFormat monthDateFormat = intl.DateFormat.yMMMM(localeName);
    final String monthString = monthDateFormat.format(month);

    return '限额沿用自 $monthString';
  }

  @override
  String get fbudLoadError => '无法读取预算。宁可不显示，也不显示错误的数字。';

  @override
  String get fbudLoadErrorTitle => '无法加载预算';

  @override
  String get fbudMenuEdit => '编辑限额';

  @override
  String fbudMenuGoToOrigin(String origin) {
    return '前往 $origin';
  }

  @override
  String get fbudMenuHistory => '历史';

  @override
  String get fbudMenuRemove => '移除限额';

  @override
  String fbudNoneThisMonth(String month) {
    return '$month 尚未适用任何限额。请设置一项，或复制上月的限额。';
  }

  @override
  String fbudOverallLine(String state, int percent) {
    return '$state：已用总限额的 $percent%';
  }

  @override
  String fbudPercentAndAlert(int percent, int alert) {
    return '已用 $percent%。在 $alert% 时提醒。';
  }

  @override
  String fbudRemoveInherited(String origin) {
    return '此限额来自 $origin。请在那里移除。';
  }

  @override
  String fbudRowActions(String name) {
    return '$name 的操作';
  }

  @override
  String fbudRowSpoken(String name, String state, String amounts) {
    return '$name。$state。$amounts';
  }

  @override
  String get fbudSave => '保存';

  @override
  String get fbudSavingsError => '无法读取储蓄目标。';

  @override
  String get fbudSavingsNone => '此币种没有未完成的储蓄目标。';

  @override
  String get fbudSavingsTitle => '储蓄目标';

  @override
  String fbudSetLimitFor(String name) {
    return '为 $name 设置限额';
  }

  @override
  String fbudSpentLeft(String spent, String limit, String left) {
    return '已花 $spent，限额 $limit。还剩 $left。';
  }

  @override
  String fbudSpentOnly(String spent) {
    return '已花 $spent。无限额。';
  }

  @override
  String fbudSpentOver(String spent, String limit, String over) {
    return '已花 $spent，限额 $limit。超出 $over。';
  }

  @override
  String get fbudStateAt => '已达限额';

  @override
  String get fbudStateNear => '接近限额';

  @override
  String get fbudStateNoLimit => '未设置限额';

  @override
  String get fbudStateNoSpend => '尚无支出';

  @override
  String get fbudStateOver => '超出预算';

  @override
  String get fbudStateUnder => '正常';

  @override
  String fbudSuggestLine(String name, String limit) {
    return '$name：每月 $limit';
  }

  @override
  String get fbudSuggestTitle => '根据你最近三个月的情况建议';

  @override
  String fbudSuggestUse(String name) {
    return '用于 $name';
  }

  @override
  String fbudSummarySpoken(
      String month, String spent, String budgeted, String state) {
    return '$month：已花 $spent，预算 $budgeted。$state。';
  }

  @override
  String fbudSummaryTitle(String month) {
    return '$month 的预算';
  }

  @override
  String get fbudThresholdHelp => '当支出达到限额的这一比例时，预算会显示提醒。范围 1 到 100。';

  @override
  String get fbudThresholdInvalid => '请输入 1 到 100 之间的整数。';

  @override
  String get fbudTitle => '预算';

  @override
  String fbudToastCopied(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已复制 $count 项限额。',
    );
    return '$_temp0';
  }

  @override
  String get fbudToastRemoved => '限额已移除。';

  @override
  String get fbudToastSaved => '限额已保存。';

  @override
  String get fbudTotalBudgeted => '预算';

  @override
  String get fbudTotalOver => '超出';

  @override
  String get fbudTotalRemaining => '剩余';

  @override
  String get fbudTotalSpent => '已花';

  @override
  String get fbudUnbudgetedHint => '本月没有限额的分类下的支出。';

  @override
  String get fbudUnbudgetedTitle => '无限额的支出';

  @override
  String fbudUnbudgetedTotal(String amount) {
    return '无限额的支出：$amount';
  }

  @override
  String get fbudUncategorised => '无分类';

  @override
  String get fbudUnknownCategory => '未知分类';

  @override
  String get fbudSavingsAll => '所有储蓄目标';

  @override
  String get fsavAccountEmpty => '还没有账户使用此币种。请在“账户”下添加。';

  @override
  String get fsavAccountHelp => '选择资金的来源或退回的去向。不选账户则只更改目标。';

  @override
  String fsavAccountOption(String name, String balance) {
    return '$name，$balance';
  }

  @override
  String fsavAccountOptionUnavailable(String name) {
    return '$name，余额不可用';
  }

  @override
  String get fsavAchievedBadge => '已标记为达成';

  @override
  String get fsavAdd => '新建目标';

  @override
  String get fsavArchivedBadge => '已归档';

  @override
  String fsavArchivedNote(String name) {
    return '$name 已归档。该记录仍保存在它名下。';
  }

  @override
  String get fsavAuditEmpty => '没有已更正或已作废的内容。';

  @override
  String get fsavAuditHide => '隐藏已更正和已作废的记录';

  @override
  String fsavAuditReason(String reason) {
    return '原因：$reason';
  }

  @override
  String get fsavAuditReplaced => '已被更正记录替换';

  @override
  String fsavAuditShow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '显示 $count 条已更正或已作废的记录',
      zero: '显示已更正和已作废的记录',
    );
    return '$_temp0';
  }

  @override
  String get fsavAuditVoided => '已删除（作废）';

  @override
  String fsavBelowZero(String account, String balance) {
    return '$account 将低于零：$balance。你仍然可以保存。';
  }

  @override
  String get fsavCancel => '取消';

  @override
  String fsavCardActions(String name) {
    return '$name 的操作';
  }

  @override
  String fsavCardSpoken(String name, int percent, String saved, String target) {
    return '$name：$percent%，目标 $target，已存 $saved';
  }

  @override
  String fsavContribTitleAdd(String name) {
    return '存入 $name';
  }

  @override
  String get fsavContribTitleEdit => '编辑记录';

  @override
  String fsavContribTitleWithdraw(String name) {
    return '从 $name 取出';
  }

  @override
  String get fsavContribute => '存入';

  @override
  String get fsavCorrectionNote => '更改金额、账户或日期会保存为一条更正记录。原记录保留在历史中。';

  @override
  String get fsavDateHint => '无日期';

  @override
  String fsavDaysLeft(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '还剩 $days 天',
    );
    return '$_temp0';
  }

  @override
  String get fsavDeleteBody => '没有记录的目标会被直接移除。有记录的目标无法删除，请改为归档。';

  @override
  String get fsavDeleteConfirm => '删除目标';

  @override
  String fsavDeleteTitle(String name) {
    return '删除 $name？';
  }

  @override
  String get fsavDueToday => '今天到期';

  @override
  String get fsavEmptyBody => '目标是你正在为之储蓄的一笔金额。你存入的钱来自你选择的账户，因此两者保持同步。';

  @override
  String get fsavEmptyTitle => '还没有储蓄目标';

  @override
  String get fsavFieldAccount => '账户';

  @override
  String fsavFieldAmount(String currency) {
    return '金额（$currency）';
  }

  @override
  String get fsavFieldDate => '日期';

  @override
  String get fsavFieldEmoji => '表情符号';

  @override
  String get fsavFieldName => '目标名称';

  @override
  String get fsavFieldNote => '备注';

  @override
  String fsavFieldTarget(String currency) {
    return '目标金额（$currency）';
  }

  @override
  String get fsavFilterAchieved => '已达成';

  @override
  String get fsavFilterAll => '全部';

  @override
  String get fsavFilterArchived => '已归档';

  @override
  String get fsavFilterEmpty => '此视图中没有目标。';

  @override
  String get fsavFilterLabel => '显示目标';

  @override
  String get fsavFilterOpen => '进行中';

  @override
  String get fsavFormResize => '加宽面板';

  @override
  String get fsavFormTitleEdit => '编辑目标';

  @override
  String get fsavFormTitleNew => '新建目标';

  @override
  String fsavFromAccount(String name) {
    return '账户：$name';
  }

  @override
  String get fsavHistoryEmpty => '还没有记录。';

  @override
  String get fsavHistoryError => '无法读取历史记录。';

  @override
  String fsavHistorySummary(String saved, String target) {
    return '已存 $saved，目标 $target';
  }

  @override
  String fsavHistoryTitle(String name) {
    return '$name 的历史';
  }

  @override
  String get fsavKindContribution => '存入';

  @override
  String get fsavKindWithdrawal => '取出';

  @override
  String get fsavLoadError => '无法读取目标。宁可不显示，也不显示错误的数字。';

  @override
  String get fsavLoadErrorTitle => '无法加载储蓄目标';

  @override
  String get fsavMarkAchieved => '标记为达成';

  @override
  String get fsavMarkEdited => '已编辑';

  @override
  String get fsavMarkReversal => '冲销';

  @override
  String get fsavMarkReversed => '已冲销';

  @override
  String get fsavMenuArchive => '归档';

  @override
  String get fsavMenuDelete => '删除目标';

  @override
  String get fsavMenuDeleteRecord => '删除';

  @override
  String get fsavMenuEdit => '编辑';

  @override
  String get fsavMenuHistory => '历史';

  @override
  String get fsavMenuMarkAchieved => '标记为达成';

  @override
  String get fsavMenuReopen => '重新打开';

  @override
  String get fsavMenuReverse => '冲销（退回）';

  @override
  String get fsavMenuUnarchive => '取消归档';

  @override
  String get fsavNameNeeded => '请为目标填写名称。';

  @override
  String get fsavNoAccount => '无账户';

  @override
  String get fsavNoAccountRecord => '没有更改任何账户';

  @override
  String get fsavOptional => '可选';

  @override
  String fsavOverWithdraw(String goal) {
    return '此次取出的金额超过了 $goal 的余额。它会被记录，账户会收回全部金额，目标会显示为负数。';
  }

  @override
  String fsavOverWithdrawnNote(String saved) {
    return '取出的金额多于已存的金额：$saved。';
  }

  @override
  String fsavOverdue(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '已逾期 $days 天',
    );
    return '$_temp0';
  }

  @override
  String fsavPercentShort(int percent) {
    return '$percent%';
  }

  @override
  String fsavPreviewAccount(String account, String change, String after) {
    return '$account：$change，之后余额 $after';
  }

  @override
  String get fsavPreviewEmpty => '输入金额即可查看有何变化。';

  @override
  String fsavPreviewGoal(String goal, String change, String after) {
    return '$goal：$change，之后已存 $after';
  }

  @override
  String get fsavPreviewNoAccount => '未指定账户，因此不会更改任何账户。';

  @override
  String get fsavPreviewTitle => '这会带来哪些变化';

  @override
  String get fsavPreviewUnavailable => '无法读取账户余额，因此不显示对它的影响。';

  @override
  String get fsavReachedNote => '已达到目标。';

  @override
  String fsavRecordActions(String record) {
    return '$record 的操作';
  }

  @override
  String get fsavRecordHasReversal => '此记录有一笔冲销。请先作废该冲销。';

  @override
  String fsavRecordLine(String date, String kind, String amount) {
    return '$date，$kind，$amount';
  }

  @override
  String fsavRemaining(String amount) {
    return '还差 $amount';
  }

  @override
  String fsavRequiredMonthly(String amount) {
    return '每月存 $amount，即可按时达成。';
  }

  @override
  String get fsavRestore => '恢复';

  @override
  String get fsavReverseAlready => '此记录已被冲销。';

  @override
  String fsavReverseBodyContribution(String amount, String goal) {
    return '存入 $goal 的 $amount 已退回（转账被退回）。会添加一条关联的相反记录；两条都保留在历史中，账户会收回这笔钱。';
  }

  @override
  String fsavReverseBodyWithdrawal(String amount, String goal) {
    return '从 $goal 取出的 $amount 未到账（转账被退回）。会添加一条关联的相反记录；两条都保留在历史中。';
  }

  @override
  String get fsavReverseConfirm => '冲销';

  @override
  String get fsavReverseOfReversal => '冲销不能再被冲销。请改为记录一笔新的存入。';

  @override
  String get fsavReverseTitle => '冲销此记录？';

  @override
  String fsavRingSpoken(int percent) {
    return '已存目标的 $percent%';
  }

  @override
  String get fsavSave => '保存';

  @override
  String fsavSavedOf(String saved, String target) {
    return '$saved/$target';
  }

  @override
  String fsavTargetDate(String date) {
    return '目标日期 $date';
  }

  @override
  String get fsavTitle => '储蓄目标';

  @override
  String get fsavToastAchieved => '已标记为达成。';

  @override
  String get fsavToastArchived => '目标已归档。';

  @override
  String fsavToastBelowZero(String account, String balance) {
    return '$account 现已低于零：$balance。';
  }

  @override
  String fsavToastBoth(
      String account, String accountChange, String goal, String goalChange) {
    return '已保存。$account $accountChange，$goal $goalChange。';
  }

  @override
  String get fsavToastCorrected => '已保存为更正。原记录保留在历史中。';

  @override
  String get fsavToastDeleted => '目标已删除。';

  @override
  String get fsavToastGoalCreated => '目标已创建。';

  @override
  String fsavToastGoalOnly(String goal, String goalChange) {
    return '已保存。$goal $goalChange。没有更改任何账户。';
  }

  @override
  String get fsavToastGoalSaved => '目标已保存。';

  @override
  String get fsavToastNoteSaved => '备注已保存。';

  @override
  String get fsavToastReopened => '目标已重新打开。';

  @override
  String get fsavToastRestored => '记录已恢复。';

  @override
  String get fsavToastReversed => '冲销已记录。';

  @override
  String get fsavToastUnarchived => '目标已取消归档。';

  @override
  String get fsavToastVoided => '记录已删除。它保留在历史中。';

  @override
  String get fsavUndoVoidReason => '已撤销';

  @override
  String fsavVoidBody(String amount, String goal) {
    return '$goal 的 $amount。\n\n删除即作废该记录：它将不再计入目标和账户，但会保留在历史中，你可以恢复它。';
  }

  @override
  String get fsavVoidConfirm => '删除';

  @override
  String get fsavVoidReason => '原因';

  @override
  String get fsavVoidTitle => '删除此记录？';

  @override
  String get fsavWithdraw => '取出';

  @override
  String get fsavWithdrawNothing => '还没有可取出的存款。';

  @override
  String get fdebtAccountEmpty => '还没有账户使用此币种。请在“账户”下添加。';

  @override
  String get fdebtAccountHelpIn => '选择资金转入的账户。不选账户则只更改债务。';

  @override
  String get fdebtAccountHelpOut => '选择资金转出的账户。不选账户则只更改债务。';

  @override
  String fdebtAccountOption(String name, String balance) {
    return '$name，$balance';
  }

  @override
  String fdebtAccountOptionUnavailable(String name) {
    return '$name，余额不可用';
  }

  @override
  String get fdebtAdd => '新建债务';

  @override
  String get fdebtAuditEmpty => '没有已更正或已作废的内容。';

  @override
  String get fdebtAuditHide => '隐藏已更正和已作废的还款';

  @override
  String fdebtAuditLine(String date, String amount) {
    return '$date，$amount';
  }

  @override
  String fdebtAuditReason(String reason) {
    return '原因：$reason';
  }

  @override
  String get fdebtAuditReplaced => '已被更正记录替换';

  @override
  String fdebtAuditShow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '显示 $count 笔已更正或已作废的还款',
      zero: '显示已更正和已作废的还款',
    );
    return '$_temp0';
  }

  @override
  String get fdebtAuditVoided => '已删除（作废）';

  @override
  String get fdebtBackToDebts => '所有债务';

  @override
  String fdebtBarSpoken(int percent) {
    return '已还 $percent%';
  }

  @override
  String fdebtBelowZero(String account, String balance) {
    return '$account 将低于零：$balance。你仍然可以保存。';
  }

  @override
  String get fdebtBorrowedChoice => '我借入';

  @override
  String get fdebtCancel => '取消';

  @override
  String fdebtCardActions(String name) {
    return '$name 的操作';
  }

  @override
  String fdebtCardSpoken(String name, String original, String left) {
    return '$name：$original，剩余 $left';
  }

  @override
  String get fdebtColAccount => '账户';

  @override
  String get fdebtColAmount => '金额';

  @override
  String get fdebtColDate => '日期';

  @override
  String get fdebtColLeft => '还后剩余';

  @override
  String get fdebtColNote => '备注';

  @override
  String get fdebtCorrectionNote => '更改金额、账户或日期会保存为一条更正记录。原记录保留在历史中。';

  @override
  String get fdebtCurrencyLabel => '币种';

  @override
  String get fdebtCurrencyLocked => '债务一旦创建，币种就无法更改。';

  @override
  String fdebtDateLine(String date) {
    return '自 $date 起';
  }

  @override
  String get fdebtDeleteBlocked => '有还款记录的债务无法删除。请改为标记为已结清。';

  @override
  String get fdebtDeleteBody => '没有还款记录的债务会被直接移除。有还款记录的债务无法删除，请改为标记为已结清。';

  @override
  String get fdebtDeleteConfirm => '删除债务';

  @override
  String fdebtDeleteTitle(String person) {
    return '删除与 $person 的债务？';
  }

  @override
  String get fdebtDirectionBorrowed => '你借入的钱';

  @override
  String get fdebtDirectionLent => '你借出的钱';

  @override
  String get fdebtDirectionLocked => '债务一旦创建，方向就无法更改。';

  @override
  String get fdebtEmptyBorrowed => '没有借入的钱。借钱时请添加一笔债务。';

  @override
  String get fdebtEmptyHint => '还没有债务。在你借出或借入钱时添加一笔；之后的还款会减少剩余金额。';

  @override
  String get fdebtEmptyLent => '没有借出的钱。借出钱时请添加一笔债务。';

  @override
  String get fdebtFieldAccountIn => '还款转入账户';

  @override
  String get fdebtFieldAccountOut => '还款转出账户';

  @override
  String fdebtFieldAmount(String currency) {
    return '金额（$currency）';
  }

  @override
  String get fdebtFieldDate => '日期';

  @override
  String get fdebtFieldDescription => '用途';

  @override
  String get fdebtFieldDirection => '方向';

  @override
  String get fdebtFieldNote => '备注';

  @override
  String get fdebtFieldPersonBorrowed => '借自';

  @override
  String get fdebtFieldPersonLent => '借给';

  @override
  String fdebtFieldRepayAmount(String currency) {
    return '还款（$currency）';
  }

  @override
  String get fdebtFigureLeft => '剩余';

  @override
  String get fdebtFigureOriginal => '原额';

  @override
  String get fdebtFigurePaid => '已还';

  @override
  String get fdebtFilterAll => '全部';

  @override
  String get fdebtFilterLabel => '显示债务';

  @override
  String get fdebtFilterOpen => '未结清';

  @override
  String get fdebtFilterSettled => '已结清';

  @override
  String get fdebtFormResize => '加宽面板';

  @override
  String get fdebtFormTitleEdit => '编辑债务';

  @override
  String get fdebtFormTitleNew => '新建债务';

  @override
  String get fdebtGoneBody => '它可能已在另一台设备上被删除。';

  @override
  String get fdebtGoneTitle => '此债务已不存在';

  @override
  String get fdebtGroupBorrowed => '你借入的钱';

  @override
  String get fdebtGroupLent => '你借出的钱';

  @override
  String get fdebtLeft => '剩余';

  @override
  String fdebtLeftAfter(String amount) {
    return '此次之后剩余 $amount';
  }

  @override
  String get fdebtLentChoice => '我借出';

  @override
  String get fdebtLoadError => '无法读取债务。宁可不显示，也不显示错误的数字。';

  @override
  String get fdebtLoadErrorTitle => '无法加载债务';

  @override
  String get fdebtMarkEdited => '已编辑';

  @override
  String get fdebtMarkReversal => '冲销';

  @override
  String get fdebtMarkReversed => '已冲销';

  @override
  String get fdebtMenuDelete => '删除债务';

  @override
  String get fdebtMenuDeletePayment => '删除';

  @override
  String get fdebtMenuEdit => '编辑';

  @override
  String get fdebtMenuEditPayment => '编辑';

  @override
  String get fdebtMenuReminder => '复制提醒备注';

  @override
  String get fdebtMenuReopen => '重新打开';

  @override
  String get fdebtMenuReverse => '冲销（退回）';

  @override
  String get fdebtMenuSettle => '标记为已结清';

  @override
  String get fdebtNoAccount => '无账户';

  @override
  String get fdebtNoAccountRecord => '没有更改任何账户';

  @override
  String get fdebtNoMoney => '添加债务不会移动任何账户的资金，只有还款才会。';

  @override
  String get fdebtNoPerson => '无姓名';

  @override
  String get fdebtNoneShownBorrowed => '没有符合此视图的借入债务。';

  @override
  String get fdebtNoneShownLent => '没有符合此视图的借出债务。';

  @override
  String fdebtOfOriginal(String amount) {
    return '共 $amount';
  }

  @override
  String get fdebtOpen => '未结清';

  @override
  String get fdebtOptional => '可选';

  @override
  String get fdebtOriginalBelowPaid => '金额不能低于已还的金额。';

  @override
  String fdebtOverpaidNote(String amount) {
    return '多还了 $amount。';
  }

  @override
  String get fdebtOverpayAllow => '仍然记录为多还';

  @override
  String fdebtOverpayBlocked(String extra, String left) {
    return '这比剩余的 $left 多出 $extra。请降低金额，或记录为多还。';
  }

  @override
  String fdebtPaidLine(int percent, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 笔还款',
      zero: '没有还款',
    );
    return '已还 $percent%，$_temp0';
  }

  @override
  String fdebtPaymentSpoken(String date, String amount, String left) {
    return '$date：$amount，还后剩余 $left';
  }

  @override
  String fdebtPreviewAccount(String account, String change, String after) {
    return '$account：$change，之后余额 $after';
  }

  @override
  String get fdebtPreviewEmpty => '输入金额即可查看有何变化。';

  @override
  String get fdebtPreviewNoAccount => '未指定账户，因此不会更改任何账户。';

  @override
  String fdebtPreviewRemaining(String person, String before, String after) {
    return '$person：现在剩余 $before，此笔还款后剩余 $after';
  }

  @override
  String get fdebtPreviewTitle => '这会带来哪些变化';

  @override
  String get fdebtPreviewUnavailable => '无法读取余额，因此不显示此笔还款的影响。';

  @override
  String fdebtRecordActions(String record) {
    return '$record 的操作';
  }

  @override
  String get fdebtRecordHasReversal => '此还款有一笔冲销。请先作废该冲销。';

  @override
  String get fdebtRecordPayment => '记录还款';

  @override
  String get fdebtReminderHint => '提醒是保存在本设备上的备注，不会发送给任何人。';

  @override
  String fdebtReminderText(String person, String amount, String date) {
    return '给 $person 的提醒：自 $date 起仍欠 $amount。';
  }

  @override
  String get fdebtRepayTitleEdit => '编辑还款';

  @override
  String get fdebtRepayTitleNew => '记录还款';

  @override
  String get fdebtRepaymentsEmpty => '还没有还款记录。';

  @override
  String get fdebtRepaymentsError => '无法读取还款记录。';

  @override
  String get fdebtRepaymentsTitle => '还款';

  @override
  String get fdebtRestore => '恢复';

  @override
  String get fdebtReverseAlready => '此还款已被冲销。';

  @override
  String fdebtReverseBody(String amount) {
    return '已还的 $amount 未到账（还款被退回）。会添加一条关联的相反记录；两条都保留在历史中，债务会恢复增加。';
  }

  @override
  String get fdebtReverseConfirm => '冲销';

  @override
  String get fdebtReverseOfReversal => '冲销不能再被冲销。请改为记录一笔新的还款。';

  @override
  String get fdebtReverseTitle => '冲销此还款？';

  @override
  String get fdebtSave => '保存';

  @override
  String fdebtSettleBody(String left) {
    return '仍欠 $left。标记为已结清后，将不再把它计为欠款。还款记录保留在历史中。';
  }

  @override
  String get fdebtSettleConfirm => '标记为已结清';

  @override
  String get fdebtSettleTitle => '将此债务标记为已结清？';

  @override
  String get fdebtSettled => '已结清';

  @override
  String fdebtSettledForgiven(String left) {
    return '已标记为结清，剩余 $left';
  }

  @override
  String get fdebtSortLabel => '排序方式';

  @override
  String get fdebtSortLargest => '剩余最多';

  @override
  String get fdebtSortNewest => '最新';

  @override
  String get fdebtSortOldest => '最早';

  @override
  String get fdebtTitle => '债务';

  @override
  String fdebtToastBelowZero(String account, String balance) {
    return '$account 现已低于零：$balance。';
  }

  @override
  String get fdebtToastCorrected => '已保存为更正。原记录保留在历史中。';

  @override
  String get fdebtToastCreated => '债务已添加。';

  @override
  String get fdebtToastDeleted => '债务已删除。';

  @override
  String get fdebtToastNoteSaved => '备注已保存。';

  @override
  String fdebtToastPaid(String amount, String account, String change) {
    return '已保存 $amount 的还款。$account $change。';
  }

  @override
  String fdebtToastPaidNoAccount(String amount) {
    return '已保存 $amount 的还款。没有更改任何账户。';
  }

  @override
  String get fdebtToastReminderCopied => '提醒备注已复制。';

  @override
  String get fdebtToastReopened => '债务已重新打开。';

  @override
  String get fdebtToastRestored => '还款已恢复。';

  @override
  String get fdebtToastReversed => '冲销已记录。';

  @override
  String get fdebtToastSaved => '债务已保存。';

  @override
  String get fdebtToastSettled => '已标记为结清。';

  @override
  String get fdebtToastVoided => '还款已删除。它保留在历史中。';

  @override
  String get fdebtTotalNet => '净头寸';

  @override
  String get fdebtTotalOwedToYou => '应收款';

  @override
  String get fdebtTotalYouOwe => '你欠的';

  @override
  String fdebtTotalsSpoken(String owed, String owe, String net) {
    return '应收 $owed。你欠 $owe。净额 $net。';
  }

  @override
  String get fdebtUndoVoidReason => '已撤销';

  @override
  String fdebtVoidBody(String amount) {
    return '$amount。\n\n删除即作废该还款：它将不再计入，剩余金额会根据其他还款重新计算，并且它会保留在历史中，你可以恢复它。';
  }

  @override
  String get fdebtVoidConfirm => '删除';

  @override
  String get fdebtVoidReason => '原因';

  @override
  String get fdebtVoidTitle => '删除此还款？';

  @override
  String get frcptAdd => '添加收据';

  @override
  String get frcptAddPickTitle => '选择照片或 PDF';

  @override
  String get frcptAllCategories => '所有分类';

  @override
  String get frcptCancel => '取消';

  @override
  String get frcptChooseError => '无法读取交易。';

  @override
  String get frcptChooseNoMatch => '没有与该搜索匹配的交易。';

  @override
  String get frcptChooseNone => '还没有可附加收据的交易。';

  @override
  String frcptChooseOption(String title, String date, String amount) {
    return '$title，$date，$amount';
  }

  @override
  String get frcptChooseSearch => '搜索交易';

  @override
  String get frcptChooseTitle => '附加到哪笔交易？';

  @override
  String get frcptDamaged => '文件已损坏';

  @override
  String get frcptDamagedHelp => '存储的文件与添加时的文件不一致。';

  @override
  String get frcptEmptyBody => '你附加到交易上的照片和 PDF 保存在这里，即本设备上。添加一个，或在记录交易时附加。';

  @override
  String get frcptEmptyTitle => '没有保存的收据';

  @override
  String get frcptExport => '导出所有收据';

  @override
  String frcptExportFileName(DateTime date) {
    final intl.DateFormat dateDateFormat =
        intl.DateFormat('yyyy-MM-dd', localeName);
    final String dateString = dateDateFormat.format(date);

    return 'receipts-$dateString.zip';
  }

  @override
  String get frcptExportNone => '没有可导出的收据文件。';

  @override
  String get frcptExportTooBig => '收据太大，无法导出到一个文件中。请删除一些，或导出较小的一组。';

  @override
  String get frcptExporting => '正在导出...';

  @override
  String get frcptExportingReason => '已有导出正在准备中。';

  @override
  String frcptFileLine(String size) {
    return '文件：$size';
  }

  @override
  String get frcptFilterCategory => '分类';

  @override
  String get frcptFilterClear => '清除筛选';

  @override
  String get frcptFilterFrom => '起始日期';

  @override
  String get frcptFilterTo => '截止日期';

  @override
  String get frcptLoadError => '无法读取收据。';

  @override
  String get frcptLoadErrorTitle => '无法加载收据';

  @override
  String get frcptMenuOpen => '查看原尺寸';

  @override
  String get frcptMissing => '文件缺失';

  @override
  String get frcptMissingHelp => '收据已记录，但其文件不在此设备上。';

  @override
  String get frcptNoMatchBody => '没有符合搜索和筛选条件的收据。';

  @override
  String get frcptNoMatchTitle => '没有匹配的收据';

  @override
  String get frcptNoPreview => '无预览';

  @override
  String frcptOpen(String receipt) {
    return '打开原尺寸：$receipt';
  }

  @override
  String get frcptPanelResize => '加宽面板';

  @override
  String get frcptPdf => 'PDF';

  @override
  String get frcptRemove => '移除';

  @override
  String frcptRemoveBody(String transaction) {
    return '该收据将从 $transaction 中移除。交易本身不会更改。';
  }

  @override
  String get frcptRemoveConfirm => '移除收据';

  @override
  String get frcptRemoveTitle => '移除此收据？';

  @override
  String get frcptRepair => '修复';

  @override
  String get frcptRepairFailed => '文件已添加，但仍不匹配。';

  @override
  String get frcptRepairPickTitle => '选择原始收据文件';

  @override
  String get frcptRepairWrongFile => '这不是同一个文件。请选择原始照片或 PDF。';

  @override
  String get frcptSaveCopy => '保存副本';

  @override
  String get frcptSearch => '搜索收据';

  @override
  String get frcptSearchClear => '清除搜索';

  @override
  String frcptSizeBytes(String value) {
    return '$value 字节';
  }

  @override
  String frcptSizeGb(String value) {
    return '$value GB';
  }

  @override
  String frcptSizeKb(String value) {
    return '$value KB';
  }

  @override
  String frcptSizeMb(String value) {
    return '$value MB';
  }

  @override
  String frcptStorage(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个收据文件，占用 $size',
      zero: '没有收据文件',
    );
    return '$_temp0';
  }

  @override
  String get frcptStorageError => '无法读取已用存储空间。';

  @override
  String frcptTileActions(String title) {
    return '$title 的操作';
  }

  @override
  String get frcptTileError => '无法读取';

  @override
  String frcptTileSpoken(String title, String date, String amount) {
    return '$title，$date，$amount';
  }

  @override
  String get frcptTitle => '收据';

  @override
  String get frcptToastAdded => '收据已添加。';

  @override
  String get frcptToastCopied => '副本已保存。';

  @override
  String frcptToastExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已导出 $count 张收据。',
    );
    return '$_temp0';
  }

  @override
  String frcptToastExportedSkipped(int count, int skipped) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: ' $count 张收据',
    );
    String _temp1 = intl.Intl.pluralLogic(
      skipped,
      locale: localeName,
      other: '有 $skipped 张因文件缺失或损坏而无法包含。',
    );
    return '已导出$_temp0。$_temp1';
  }

  @override
  String get frcptToastRemoved => '收据已移除。';

  @override
  String get frcptToastRepaired => '文件已恢复。';

  @override
  String get frcptTooLarge => '该文件超过 10 MB。请选择更小的照片或 PDF。';

  @override
  String get frcptTransactionChanged => '该交易已被更正或删除。请选择它的当前版本。';

  @override
  String frcptViewerCounter(int index, int total, String date) {
    return '$index/$total，$date';
  }

  @override
  String frcptViewerImage(String title) {
    return '$title 的收据';
  }

  @override
  String get frcptViewerNext => '下一张收据';

  @override
  String get frcptViewerNoPreview => '此文件无法在这里显示。请保存副本，用其他应用打开。';

  @override
  String get frcptViewerPrevious => '上一张收据';

  @override
  String frcptViewerTitle(String title) {
    return '收据：$title';
  }

  @override
  String get frcptWrongType => '请选择照片（JPEG、PNG、WebP、HEIC）或 PDF。';

  @override
  String get fdashAddTransaction => '添加交易';

  @override
  String get fdashAllAccounts => '所有账户';

  @override
  String fdashBarsSpoken(String income, String expense) {
    return '收入 $income，支出 $expense';
  }

  @override
  String get fdashBudgetsClear => '没有需要关注的预算。';

  @override
  String fdashBudgetsMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '另有 $count 项',
    );
    return '$_temp0';
  }

  @override
  String get fdashBudgetsNone => '本月没有预算。设置限额即可了解你的情况。';

  @override
  String fdashBudgetsOverall(String state, String spent, String budgeted) {
    return '$state：已花 $spent，预算 $budgeted';
  }

  @override
  String get fdashBudgetsTitle => '预算';

  @override
  String get fdashBudgetsUnavailable => '预算状态不可用。';

  @override
  String fdashChangeLess(int percent) {
    return '支出比上月减少 $percent%。';
  }

  @override
  String fdashChangeMore(int percent) {
    return '支出比上月增加 $percent%。';
  }

  @override
  String get fdashChangeNone => '上月没有支出，无法比较。';

  @override
  String get fdashChangeSame => '支出与上月持平。';

  @override
  String get fdashCurrencyLabel => '币种';

  @override
  String get fdashDebtsNone => '此币种没有未结清的债务。';

  @override
  String fdashDebtsOpen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 笔未结清债务',
    );
    return '$_temp0';
  }

  @override
  String get fdashDebtsTitle => '债务';

  @override
  String get fdashDebtsUnavailable => '债务不可用。';

  @override
  String fdashDismissAlert(String name) {
    return '关闭 $name 的提醒';
  }

  @override
  String fdashDonutSpoken(String list) {
    return '按分类的支出：$list。';
  }

  @override
  String get fdashExpense => '已花';

  @override
  String fdashGoalAmounts(String saved, String target) {
    return '$saved/$target';
  }

  @override
  String fdashGoalBarSpoken(String name, int percent) {
    return '$name：已存 $percent%';
  }

  @override
  String fdashGoalLine(String name, int percent) {
    return '$name，$percent%';
  }

  @override
  String get fdashGoalsNone => '没有进行中的储蓄目标。';

  @override
  String get fdashGoalsTitle => '储蓄目标';

  @override
  String get fdashGoalsUnavailable => '储蓄目标不可用。';

  @override
  String get fdashIncome => '收入';

  @override
  String fdashMonthEmpty(String month) {
    return '$month 没有记录。';
  }

  @override
  String fdashMonthTitle(String month) {
    return '$month汇总';
  }

  @override
  String get fdashMonthUnavailable => '本月的合计不可用。';

  @override
  String fdashMoreGoals(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '另有 $count 个目标',
    );
    return '$_temp0';
  }

  @override
  String get fdashNet => '净额';

  @override
  String get fdashOther => '其他';

  @override
  String get fdashOwedToYou => '应收款';

  @override
  String fdashPercent(int percent) {
    return '$percent%';
  }

  @override
  String fdashRate(int percent) {
    return '你存下了收入的 $percent%。';
  }

  @override
  String get fdashRateNone => '本月没有收入，因此没有储蓄率。';

  @override
  String get fdashRecentNone => '还没有交易。';

  @override
  String get fdashRecentTitle => '最近的交易';

  @override
  String get fdashRecentUnavailable => '最近的交易不可用。';

  @override
  String fdashSliceSpoken(String name, int percent) {
    return '$name $percent%';
  }

  @override
  String get fdashSpendingNone => '本月没有支出。';

  @override
  String get fdashSpendingTitle => '按分类的支出';

  @override
  String get fdashSpendingUnavailable => '按分类的支出不可用。';

  @override
  String get fdashUncategorised => '无分类';

  @override
  String get fdashUnknownCategory => '未知分类';

  @override
  String get fdashViewBudgets => '查看预算';

  @override
  String get fdashViewDebts => '查看债务';

  @override
  String get fdashViewGoals => '查看目标';

  @override
  String get fdashViewTransactions => '所有交易';

  @override
  String get fdashYouOwe => '你欠的';

  @override
  String get shubSearchLabel => '搜索设置';

  @override
  String get shubSearchHint => '搜索设置';

  @override
  String get shubSearchClear => '清除搜索';

  @override
  String shubNoMatchTitle(String query) {
    return '没有与“$query”匹配的设置';
  }

  @override
  String get shubNoMatchBody => '试试更短的词，例如“主题”“备份”或“提醒”。';

  @override
  String get shubNoMatchClear => '显示所有设置';

  @override
  String get shubAppearanceRowTitle => '主题、强调色和文字大小';

  @override
  String get shubKeywordsAppearance =>
      '外观 主题 深色 浅色 模式 颜色 强调色 文字 大小 字体 密度 显示 appearance theme dark light';

  @override
  String get shubKeywordsNotifications =>
      '通知 提醒 免打扰 权限 notifications alerts reminders quiet hours';

  @override
  String get shubKeywordsEnergy =>
      '精力 精力时段 专注 时间段 计划 energy zones focus planner';

  @override
  String get shubKeywordsSync => '同步 设备 配对 手机 电脑 sync devices pair phone';

  @override
  String get shubKeywordsData =>
      '数据 备份 恢复 导入 导出 文件 data backup restore import export file';

  @override
  String get shubMoreTitle => '更多设置';

  @override
  String shubMoreBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '另有 $count 项设置，例如导出和数据库健康状况',
    );
    return '$_temp0';
  }

  @override
  String get shubMoreBodyOpen => '显示在下方。再次点按可隐藏。';

  @override
  String get appearTitle => '外观';

  @override
  String get appearBack => '返回设置';

  @override
  String get appearIntro => '这些选择仅适用于此设备。更改会立即生效。';

  @override
  String get appearLoading => '正在加载你的外观设置';

  @override
  String get appearLoadFailedTitle => '无法读取你保存的外观设置';

  @override
  String get appearLoadFailedBody => 'TaskFlow 暂时使用默认设置。你的其他数据不受影响。';

  @override
  String get appearRetry => '重试';

  @override
  String get appearThemeTitle => '主题';

  @override
  String get appearThemeBody => '浅色、深色，或跟随此设备。';

  @override
  String get appearThemeLabel => '主题';

  @override
  String get appearThemeLight => '浅色';

  @override
  String get appearThemeDark => '深色';

  @override
  String get appearThemeSystem => '跟随系统';

  @override
  String get appearDensityTitle => '密度';

  @override
  String get appearDensityBody => '电脑上行与控件的间距。手机保留全尺寸触控区域。你自己设置过的任务列表保留它自己的密度。';

  @override
  String get appearDensityLabel => '密度';

  @override
  String get appearDensityComfortable => '舒适';

  @override
  String get appearDensityCompact => '紧凑';

  @override
  String get appearTextTitle => '文字大小';

  @override
  String get appearTextBody => '在你的设备现有文字大小基础上的倍数。';

  @override
  String get appearTextLabel => '文字大小';

  @override
  String appearTextPercent(int percent) {
    return '$percent%';
  }

  @override
  String get appearAccentTitle => '强调色';

  @override
  String get appearAccentBody => '用于按钮、高亮和进度。必要时我们会调整它，让文字保持清晰可读。';

  @override
  String get appearAccentTeal => '青绿色';

  @override
  String get appearAccentCopper => '铜色';

  @override
  String get appearAccentNavy => '藏青色';

  @override
  String get appearAccentBlue => '蓝色';

  @override
  String get appearAccentGreen => '绿色';

  @override
  String get appearAccentPurple => '紫色';

  @override
  String get appearAccentSlate => '石板灰';

  @override
  String appearAccentSelected(String name) {
    return '$name，已选择';
  }

  @override
  String get appearAccentCustomLabel => '自定义颜色（十六进制）';

  @override
  String get appearAccentCustomHint => '#B8735A';

  @override
  String get appearAccentInvalid => '请使用六位十六进制数字，例如 #B8735A。';

  @override
  String appearAccentAdjusted(String hex) {
    return '已调整为 $hex，以确保其上的文字清晰可读。';
  }

  @override
  String get appearPreviewTitle => '预览';

  @override
  String get appearPreviewSemantic => '当前主题、文字大小和强调色的预览';

  @override
  String get appearPreviewHeading => '我的任务';

  @override
  String get appearPreviewTask => '规划本周';

  @override
  String get appearPreviewPrimary => '主要';

  @override
  String get appearPreviewSecondary => '次要';

  @override
  String get appearReset => '恢复默认设置';

  @override
  String get appearResetDone => '外观已恢复为默认设置。';

  @override
  String appearSummary(String theme, String density, int percent) {
    return '主题：$theme。密度：$density。文字：$percent%。';
  }

  @override
  String get appearPaletteTitle => '配色主题';

  @override
  String get appearPaletteBody => '整个应用的颜色和字体。浅色或深色模式和强调色在其上生效。';

  @override
  String get appearPaletteLabel => '配色主题';

  @override
  String get appearPaletteGroupRecommended => '推荐';

  @override
  String get appearPaletteGroupCalm => '沉静';

  @override
  String get appearPaletteGroupWarm => '温暖';

  @override
  String get appearPaletteGroupMinimal => '极简';

  @override
  String get appearPaletteGroupBold => '醒目';

  @override
  String get appearPaletteGroupPrevious => '以前的外观';

  @override
  String get appearPaletteGroveLine => '暖色纸面上的常青绿，只有一处橘色提示。';

  @override
  String get appearPaletteTidewaterLine => '薄荷底上的沉静青绿，目前一直使用的外观。';

  @override
  String get appearPaletteClassicLine => '最初的藏青与铜色外观。';

  @override
  String get appearPaletteAlpineLedgerLine => '冷调石板灰与冰川蓝，用藏红花色标出今天。';

  @override
  String get appearPaletteVelvetGraphiteLine => '石墨与梅灰，柔和高级，点缀珊瑚色。';

  @override
  String get appearPaletteEmberMossLine => '暖石上的苔藓绿，只有一抹铜色余烬。';

  @override
  String get appearPaletteKilnLine => '沙色上的陶土红，用鼠尾草绿表示已完成。';

  @override
  String get appearPaletteEtchLine => '暖石墨与墨色，只有一种余烬强调色。';

  @override
  String get appearPaletteHeroLine => '指挥台海军蓝与宝蓝，配一抹青色信号。';

  @override
  String appearPaletteRowLabel(String name, String character) {
    return '$name。$character';
  }

  @override
  String get appearPaletteInUse => '使用中';

  @override
  String get appearPaletteSampleTitle => '今天';

  @override
  String get appearAccentThemeDefault => '主题默认';

  @override
  String get kbdTitle => '键盘快捷键';

  @override
  String get kbdRowTitle => '键盘快捷键';

  @override
  String get kbdRowBody => '所有按键组合，可搜索。';

  @override
  String get kbdKeywords =>
      '键盘 快捷键 按键 热键 keyboard shortcuts keys hotkeys keybindings';

  @override
  String get kbdSearchHint => '搜索快捷键';

  @override
  String get kbdSearchLabel => '搜索快捷键';

  @override
  String get kbdSearchClear => '清除搜索';

  @override
  String get kbdClose => '关闭';

  @override
  String get kbdHardwareNote => '快捷键需要此设备连接键盘。';

  @override
  String kbdNoMatchTitle(String query) {
    return '没有与“$query”匹配的快捷键';
  }

  @override
  String get kbdNoMatchBody => '试试按键名称或操作，例如“撤销”或“搜索”。';

  @override
  String get kbdGroupGlobal => '全局';

  @override
  String get kbdGroupList => '列表和详情';

  @override
  String get kbdGroupEditor => '表单和编辑器';

  @override
  String get kbdGroupTimer => '计时器';

  @override
  String get kbdKeyCtrl => 'Ctrl';

  @override
  String get kbdKeyCmd => 'Cmd';

  @override
  String get kbdKeyShift => 'Shift';

  @override
  String get kbdKeyAlt => 'Alt';

  @override
  String get kbdKeyEnter => 'Enter';

  @override
  String get kbdKeyEsc => 'Esc';

  @override
  String get kbdKeyDelete => 'Delete';

  @override
  String get kbdKeyBackspace => 'Backspace';

  @override
  String get kbdKeyHome => 'Home';

  @override
  String get kbdKeyEnd => 'End';

  @override
  String get kbdKeySpace => '空格';

  @override
  String kbdRowSemantic(String action, String keys) {
    return '$action：$keys';
  }

  @override
  String get kbdDescPalette => '打开搜索和命令';

  @override
  String get kbdDescCapture => '快速捕捉任务';

  @override
  String get kbdDescUndo => '撤销上一步操作';

  @override
  String get kbdDescShortcutsHelp => '显示此列表';

  @override
  String get kbdDescEscape => '关闭打开的面板、对话框或编辑器，或清除选择';

  @override
  String get kbdDescListNext => '移到下一行';

  @override
  String get kbdDescListPrevious => '移到上一行';

  @override
  String get kbdDescListExtend => '移动时扩展选择';

  @override
  String get kbdDescListFirst => '跳到第一行';

  @override
  String get kbdDescListLast => '跳到最后一行';

  @override
  String get kbdDescListToggle => '选择或取消选择该行';

  @override
  String get kbdDescListSelectAll => '选择所有行';

  @override
  String get kbdDescListReorder => '上移或下移该行';

  @override
  String get kbdDescListDelete => '删除该行或所选内容';

  @override
  String get kbdDescDetailEdit => '编辑打开的任务';

  @override
  String get kbdDescDetailComplete => '完成或重新打开打开的任务';

  @override
  String get kbdDescDetailResize => '当边缘获得焦点时，调整任务面板大小';

  @override
  String get kbdDescReceiptStep => '显示上一张或下一张收据';

  @override
  String get kbdDescGanttBar =>
      '在时间线条上：Alt 加左或右方向键移动其第一天，Shift 加左或右方向键移动其最后一天（仅按左或右方向键则移动整条）';

  @override
  String get kbdDescWhiteboardUndo => '白板：撤销';

  @override
  String get kbdDescWhiteboardRedo => '白板：重做';

  @override
  String get kbdDescWhiteboardDuplicate => '白板：复制所选内容';

  @override
  String get kbdDescFormSave => '保存表单';

  @override
  String get kbdDescNoteLink => '在笔记中添加链接';

  @override
  String get kbdDescNoteSave => '保存笔记的一个版本';

  @override
  String get kbdDescKeypadDigits => '在金额键盘上输入数字';

  @override
  String get kbdDescKeypadDecimal => '输入小数点';

  @override
  String get kbdDescKeypadBackspace => '删除最后一位数字';

  @override
  String get kbdDescKeypadClear => '清除金额';

  @override
  String get kbdDescPaletteMove => '搜索：在结果中移动';

  @override
  String get kbdDescPaletteFilter => '搜索：切换结果类型';

  @override
  String get kbdDescPaletteOpen => '搜索：打开所选结果';

  @override
  String get kbdDescPaletteComplete => '搜索：完成所选任务';

  @override
  String get kbdDescInboxToday => '收件箱：今天到期';

  @override
  String get kbdDescInboxTomorrow => '收件箱：明天到期';

  @override
  String get kbdDescInboxDate => '收件箱：选择截止日期';

  @override
  String get kbdDescInboxProject => '收件箱：选择项目';

  @override
  String get kbdDescInboxPriority => '收件箱：设置优先级，从 1（最高）到 5';

  @override
  String get kbdDescInboxSomeday => '收件箱：移到“将来”';

  @override
  String get kbdDescInboxComplete => '收件箱：完成';

  @override
  String get kbdDescInboxOpen => '收件箱：打开任务';

  @override
  String get kbdDescInboxSort => '收件箱：打开该行的排序面板';

  @override
  String get kbdDescRitualStep => '每日仪式：上一步或下一步';

  @override
  String get helpTitle => '帮助';

  @override
  String get helpRowTitle => '帮助主题';

  @override
  String get helpRowBody => 'TaskFlow 各部分的工作方式。';

  @override
  String get helpKeywords =>
      '帮助 指南 如何 主题 手册 常见问题 help guide how to topics manual faq';

  @override
  String get helpBack => '返回设置';

  @override
  String get helpBackToTopics => '所有主题';

  @override
  String get helpSearchHint => '搜索帮助';

  @override
  String get helpSearchLabel => '搜索帮助';

  @override
  String get helpSearchClear => '清除搜索';

  @override
  String helpNoMatchTitle(String query) {
    return '没有与“$query”匹配的帮助主题';
  }

  @override
  String get helpNoMatchBody => '试试一个词，例如“备份”“提醒”或“习惯”。';

  @override
  String get helpNoMatchClear => '显示所有主题';

  @override
  String get helpListLabel => '帮助主题';

  @override
  String helpOpenScreen(String screen) {
    return '打开 $screen';
  }

  @override
  String helpVersionLine(String version, String build) {
    return '版本 $version，构建 $build';
  }

  @override
  String get helpVersionUnavailable => '无法获取版本信息。';

  @override
  String get helpShortcutsTitle => '键盘快捷键';

  @override
  String get helpShortcutsBody => '应用支持的所有按键组合，按生效位置分组。';

  @override
  String get helpShortcutsOpen => '显示快捷键';

  @override
  String get helpGroupStart => '入门';

  @override
  String get helpGroupTasks => '任务与计划';

  @override
  String get helpGroupLife => '习惯、目标与健康';

  @override
  String get helpGroupNotes => '笔记';

  @override
  String get helpGroupMoney => '财务';

  @override
  String get helpGroupData => '你的数据与设置';

  @override
  String get helpTopicLocalTitle => '你的数据存放在哪里';

  @override
  String get helpTopicLocalBody =>
      '你输入的所有内容都存储在本设备的数据库中。TaskFlow 无需联网即可使用，除非你自己开启同步，否则不会向任何地方发送内容。请在“设置”中备份，这样设备丢失也不会丢失你的工作成果。';

  @override
  String get helpTopicTodayTitle => '今天';

  @override
  String get helpTopicTodayBody =>
      '“今天”汇集现在到期的、已逾期的以及你为当天计划的内容。通过复选框完成任务，打开任务查看详情，随着一天推进，列表会逐渐缩短。';

  @override
  String get helpTopicCaptureTitle => '快速捕捉';

  @override
  String get helpTopicCaptureBody =>
      '按 Ctrl+N 或使用“新建”按钮，几秒钟内即可添加任务。输入标题，也可以加上日期或优先级之类的词；输入框下方的标签会显示识别到的内容。没有项目的新任务会放入收件箱。';

  @override
  String get helpTopicSearchTitle => '搜索和命令';

  @override
  String get helpTopicSearchBody =>
      '按 Ctrl+K 可搜索任务、笔记和项目，并运行切换主题或打开某个页面等命令。在手机上，请使用底部栏中的搜索按钮。';

  @override
  String get helpTopicTasksTitle => '任务：列表、看板和表格';

  @override
  String get helpTopicTasksBody =>
      '任务可以显示为列表、按状态分列的看板，或可直接编辑的表格。筛选、排序和分组会被记住，供下次使用。选择多行可一起更改，改变主意时可以使用“撤销”。';

  @override
  String get helpTopicProjectsTitle => '项目、领域和标签';

  @override
  String get helpTopicProjectsBody =>
      '项目把属于同一个成果的任务归为一组；领域按生活的不同方面对项目分组；标签则横跨两者。打开项目可查看其任务和进度，在“标签”页面管理标签。';

  @override
  String get helpTopicRepeatTitle => '重复任务和提醒';

  @override
  String get helpTopicRepeatBody =>
      '为任务设置重复规则后，每次重复会在到期时出现；停止规则会保留你已有的任务。提醒会在你设定的时间触发，免打扰时段和默认提前量在通知设置中。';

  @override
  String get helpTopicCalendarTitle => '日历和每日计划';

  @override
  String get helpTopicCalendarBody =>
      '日历按周或按月显示你的任务。每日计划把一天排成时间块，精力时段则告诉规划器你何时最适合做需要专注的工作。';

  @override
  String get helpTopicFocusTitle => '专注计时器';

  @override
  String get helpTopicFocusBody =>
      '为某个任务开始一个专注时段，完成这一阶段，然后休息。时段会保存到专注历史中，你在应用中切换页面时，一个小计时器会一直可见。';

  @override
  String get helpTopicHabitsTitle => '习惯和例程';

  @override
  String get helpTopicHabitsBody =>
      '用连续天数和挑战来追踪习惯，并按顺序完成每日例程。每天完成习惯后打钩；跳过的日子会记为跳过，而不是失败。';

  @override
  String get helpTopicWellnessTitle => '健康';

  @override
  String get helpTopicWellnessBody =>
      '记录你的心情、睡眠、感恩、饮水和步数，并阅读将它们并列呈现的每周报告。记录与其他内容一样保存在你的设备上。';

  @override
  String get helpTopicGoalsTitle => '目标和里程碑';

  @override
  String get helpTopicGoalsBody =>
      '目标包含可衡量的关键结果；里程碑标记路上重要的日期。每周回顾帮助你回看这一周，并选择接下来的事。';

  @override
  String get helpTopicNotesTitle => '笔记和阅读清单';

  @override
  String get helpTopicNotesBody => '笔记可以关联任务和其他笔记，并保留可恢复的早期版本。阅读清单保存你想读的文章和书籍。';

  @override
  String get helpTopicFinanceTitle => '财务';

  @override
  String get helpTopicFinanceBody =>
      '记录账户、交易和转账，设置预算，为目标储蓄，并追踪债务。已记录的金额不会被悄悄修改：你可以更正、冲销或作废它，历史记录会显示发生了什么。';

  @override
  String get helpTopicBackupTitle => '备份和迁移数据';

  @override
  String get helpTopicBackupBody =>
      '可以立即备份、开启自动备份、导出副本到你选择的位置，并在检查内容后从备份恢复。恢复时会先为你当前的数据创建一份安全副本。';

  @override
  String get helpTopicSyncTitle => '设备同步';

  @override
  String get helpTopicSyncBody => '将此设备与另一台设备配对，使两者保持相同的数据。配对以及各设备的状态在“同步”页面。';

  @override
  String get helpTopicAppearanceTitle => '外观';

  @override
  String get helpTopicAppearanceBody =>
      '选择浅色、深色或跟随设备设置，舒适或紧凑的间距，文字大小和强调色。这些选择仅适用于此设备。';

  @override
  String get dbhTitle => '数据库健康';

  @override
  String get dbhBack => '返回设置';

  @override
  String get dbhRowTitle => '数据库健康';

  @override
  String get dbhRowBody => '大小、内容和损坏检查';

  @override
  String get dbhKeywords =>
      '数据库 健康 完整性 检查 损坏 压缩 大小 存储 行 诊断 database health integrity check damage vacuum compact size storage rows diagnostics';

  @override
  String get dbhIntro => '查看保存你数据的文件。此页面上的任何操作都不会更改你的任务、笔记或金额。';

  @override
  String get dbhHelpTitle => '数据库健康';

  @override
  String get dbhHelpBody =>
      '数据库健康会显示存储了多少内容、检查文件是否损坏，并在安全时对其进行压缩。如果检查报告了问题，请先备份。';

  @override
  String get dbhRetry => '重试';

  @override
  String get dbhOverviewTitle => '此数据库';

  @override
  String dbhSchemaLine(int version) {
    return '数据库版本 $version';
  }

  @override
  String dbhSizeLine(String size) {
    return '文件大小：$size';
  }

  @override
  String get dbhSizeUnknown => '文件大小：未知';

  @override
  String get dbhOverviewFailedTitle => '无法读取数据库详情';

  @override
  String get dbhOverviewFailedBody => '请重试。如果问题持续出现，请在“数据与备份”中备份你的数据。';

  @override
  String get dbhContentsTitle => '存储的内容';

  @override
  String get dbhContentsLoading => '正在统计存储的内容';

  @override
  String get dbhContentsEmpty => '还没有存储任何内容。';

  @override
  String dbhContentsRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 项',
    );
    return '$_temp0';
  }

  @override
  String dbhContentsDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '为同步保留了 $count 个已删除的项目',
    );
    return '$_temp0';
  }

  @override
  String get dbhContentsFailedTitle => '无法统计存储的内容';

  @override
  String get dbhContentsFailedBody => '请重试。此页面的其余部分仍可使用。';

  @override
  String get dbhGroupTasks => '任务';

  @override
  String get dbhGroupOrganise => '项目、领域和目标';

  @override
  String get dbhGroupTime => '专注和规划';

  @override
  String get dbhGroupHabits => '习惯和例程';

  @override
  String get dbhGroupWellness => '健康';

  @override
  String get dbhGroupNotes => '笔记和阅读';

  @override
  String get dbhGroupMoney => '财务和收据';

  @override
  String get dbhGroupSystem => '设置和同步记录';

  @override
  String get dbhGroupOther => '其他';

  @override
  String get dbhBackupTitle => '备份';

  @override
  String get dbhBackupNow => '立即备份';

  @override
  String get dbhBackupBusy => '正在备份';

  @override
  String get dbhBackupDone => '备份已完成。';

  @override
  String get dbhBackupFailed => '无法完成备份。请确认有可用空间，然后重试。';

  @override
  String get dbhBackupStatusFailedTitle => '无法查询上次备份';

  @override
  String get dbhCheckTitle => '检查损坏';

  @override
  String get dbhCheckBody => '检查整个文件是否有损坏，以及是否有指向已不存在内容的项目。数据库较大时可能需要一些时间。';

  @override
  String get dbhCheckRun => '运行检查';

  @override
  String get dbhCheckRunAgain => '再次运行检查';

  @override
  String dbhCheckRunning(int done, int total) {
    return '正在检查，第 $done/$total 步';
  }

  @override
  String get dbhCheckBusyLabel => '正在检查数据库';

  @override
  String get dbhCheckHealthy => '未发现问题。';

  @override
  String dbhCheckStructure(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '文件有 $count 个问题。',
    );
    return '$_temp0请立即备份你的数据，然后重启 TaskFlow。如果问题依旧，请从备份中恢复。';
  }

  @override
  String dbhCheckLinks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '有 $count 个项目指向已不存在的内容。',
    );
    return '$_temp0';
  }

  @override
  String dbhCheckLinksIn(String groups) {
    return '受影响：$groups';
  }

  @override
  String get dbhCheckLinksAdvice => 'TaskFlow 仍可继续使用，但这些项目可能不会显示。请立即备份你的数据。';

  @override
  String get dbhCheckFailedTitle => '检查未能完成';

  @override
  String get dbhCheckFailedBody => '请重试。如果持续失败，文件可能已损坏，请备份你的数据。';

  @override
  String get dbhCompactTitle => '压缩文件';

  @override
  String get dbhCompactBody => '回收已删除项目留下的空间。你的数据不会改变。只有在检查未发现问题后才会提供此功能。';

  @override
  String get dbhCompactRun => '立即压缩';

  @override
  String get dbhCompactNeedsCheck => '请先运行检查。';

  @override
  String get dbhCompactProblems => '检查报告有问题时不提供。';

  @override
  String get dbhCompactBusy => '正在进行备份、导入或恢复。';

  @override
  String get dbhCompactConfirmTitle => '压缩数据库？';

  @override
  String get dbhCompactConfirmBody =>
      '这会重写数据库文件，并需要与文件本身大小相当的可用空间。在完成之前请保持 TaskFlow 打开。';

  @override
  String get dbhCompactConfirm => '压缩';

  @override
  String get dbhCompactCancel => '取消';

  @override
  String get dbhCompactRunning => '正在压缩数据库';

  @override
  String get dbhCompactDone => '数据库已压缩。';

  @override
  String get dbhCompactFailed => '无法压缩数据库。未做任何更改。';

  @override
  String get aboutTitle => '关于 TaskFlow';

  @override
  String get aboutBack => '返回设置';

  @override
  String get aboutRowTitle => '关于 TaskFlow';

  @override
  String get aboutRowBody => '版本、许可证和诊断信息';

  @override
  String get aboutKeywords =>
      '关于 版本 构建 许可证 致谢 诊断 更新 平台 about version build licences licenses credits diagnostics updates platform';

  @override
  String get aboutVersion => '版本';

  @override
  String get aboutBuild => '构建';

  @override
  String get aboutPlatform => '平台';

  @override
  String get aboutSchema => '数据库版本';

  @override
  String get aboutUnavailable => '不可用';

  @override
  String get aboutOsWindows => 'Windows';

  @override
  String get aboutOsLinux => 'Linux';

  @override
  String get aboutOsMac => 'macOS';

  @override
  String get aboutOsAndroid => 'Android';

  @override
  String get aboutOsOther => '其他';

  @override
  String get aboutLoadFailedTitle => '无法读取版本详情';

  @override
  String get aboutLoadFailedBody => '请重试。此页面的其余部分仍可使用。';

  @override
  String get aboutRetry => '重试';

  @override
  String get aboutUpdatesTitle => '更新';

  @override
  String get aboutUpdatesDesktop =>
      'Windows 版 TaskFlow 通过安装包安装。检查会询问发布页面是否有更新的版本。除非你选择，否则不会下载任何内容。';

  @override
  String get aboutUpdatesAndroid =>
      'Android 版 TaskFlow 通过 APK 文件安装。检查会询问发布页面是否有更新的版本。除非你选择，否则不会下载任何内容。';

  @override
  String get aboutUpdatesCheck => '检查更新';

  @override
  String get aboutLicencesTitle => '许可证';

  @override
  String get aboutLicencesBody => '构建 TaskFlow 所用的开源软件和字体。';

  @override
  String get aboutLicencesOpen => '查看许可证';

  @override
  String get aboutCredits =>
      '字体：Inter, Tinos, Newsreader, Figtree, Fraunces, Instrument Sans, Sora, Big Shoulders Display, Noto Naskh Arabic，采用 SIL 开放字体许可证 1.1。';

  @override
  String get aboutDiagTitle => '诊断信息';

  @override
  String get aboutDiagBody => '复制版本、平台和数据库详情，便于你在求助时分享。其中不包含你的任何任务、笔记或金额。';

  @override
  String get aboutDiagCopy => '复制诊断信息';

  @override
  String get aboutDiagCopied => '诊断信息已复制。';

  @override
  String get aboutDiagFailed => '无法复制诊断信息。';

  @override
  String aboutDiagText(String version, String build, String platform,
      String schema, String size) {
    return 'TaskFlow $version（构建 $build）\n平台：$platform\n数据库版本：$schema\n数据库大小：$size';
  }

  @override
  String get sysstMigratingTitle => '正在准备你的数据';

  @override
  String get sysstMigratingBody => 'TaskFlow 正在更新你的数据。这可能需要一分钟。请保持应用打开。';

  @override
  String get sysstMigratingLabel => '正在打开数据库';

  @override
  String get sysstCorruptTitle => 'TaskFlow 无法读取其数据库';

  @override
  String get sysstCorruptBody =>
      '数据库文件似乎已损坏。没有任何内容被删除。你可以从备份中恢复数据，或使用空数据库重新开始，并将损坏的文件另行保留。';

  @override
  String sysstBackupsFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '在备份文件夹中找到 $count 份备份。',
      zero: '在备份文件夹中没有找到备份。',
    );
    return '$_temp0';
  }

  @override
  String get sysstBackupsUnknown => '无法读取备份文件夹。';

  @override
  String get sysstRestoreAction => '从备份恢复';

  @override
  String get sysstRestoreHint => '先将损坏的文件另行保留，然后打开“数据与备份”，以便你选择备份。';

  @override
  String get sysstFreshAction => '使用空数据库重新开始';

  @override
  String get sysstFreshConfirmTitle => '使用空数据库重新开始？';

  @override
  String get sysstFreshConfirmBody =>
      '损坏的文件会保留在新数据库旁边，不会被删除。任何不在备份中的内容只会留在该文件里。';

  @override
  String get sysstFreshConfirm => '重新开始';

  @override
  String get sysstCancel => '取消';

  @override
  String get sysstRetry => '重试';

  @override
  String get sysstRecovering => '正在另行保留损坏的文件';

  @override
  String get sysstRecoverFailed => '无法移动损坏的文件。请关闭 TaskFlow 的其他副本后重试。';

  @override
  String get sysstFullTitle => '此设备存储空间已满';

  @override
  String get sysstFullBody => '在释放一些空间之前，TaskFlow 无法打开或保存数据。请释放一些空间，然后重试。';

  @override
  String get sysstFullBannerTitle => '无法保存更改';

  @override
  String get sysstFullBannerBody =>
      '此设备存储空间已满，因此 TaskFlow 目前无法保存任何内容。请释放一些空间，然后再次检查。';

  @override
  String get sysstFullCheck => '再次检查';

  @override
  String get sysstFullStill => '仍然没有可保存的空间。请释放一些空间后再检查。';

  @override
  String get sysstFullOk => '已可正常保存。';

  @override
  String get sysstFullHealth => '数据库健康';

  @override
  String get exportTitle => '导出你的数据';

  @override
  String get exportIntro => '将你的数据副本保存为文件。除非你选择保存位置，否则任何内容都不会离开此设备。';

  @override
  String exportLast(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '上次导出：$dateString';
  }

  @override
  String get exportRowTitle => '导出你的数据';

  @override
  String get exportRowBody => '保存为 JSON、日历文件或电子表格副本';

  @override
  String get exportOverviewLoading => '正在检查你可以导出的内容';

  @override
  String get exportOverviewErrorTitle => '无法检查你的数据';

  @override
  String get exportOverviewErrorBody => '未做任何更改。请重试。';

  @override
  String get exportRetry => '重试';

  @override
  String get exportEmptyTitle => '还没有可导出的内容';

  @override
  String get exportEmptyBody => '添加一些任务、笔记或记录后再回来。';

  @override
  String get exportSectionEverything => '全部内容';

  @override
  String get exportSectionCalendar => '日历';

  @override
  String get exportSectionSpreadsheets => '电子表格';

  @override
  String get exportJsonTitle => '你的所有数据';

  @override
  String get exportJsonBody =>
      '每个任务、项目、习惯、笔记和财务记录合并在一个文件中，作为你可以保存的副本。已删除的项目不包含在内。';

  @override
  String get exportJsonIncludeDeleted => '包含已删除的项目';

  @override
  String get exportButtonJson => '导出所有数据';

  @override
  String get exportIcsTitle => '日程';

  @override
  String get exportIcsBody =>
      '将已安排的任务、时间块和截止日期导出为日历事件，适用于任何日历应用。时间按本地时钟时间写入，因此无论在哪里打开，都保持在同一时刻。';

  @override
  String exportIcsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个事件',
    );
    return '$_temp0';
  }

  @override
  String get exportIcsDueWord => '截止';

  @override
  String get exportButtonIcs => '导出日程';

  @override
  String get exportCsvIntro =>
      '每种记录一个文件，可在电子表格中打开。以 = + - 或 @ 开头的文字会在前面加一个撇号保存，使电子表格将其显示为文本，绝不会执行。';

  @override
  String get exportCsvBom => '添加字节顺序标记（有助于 Excel 正确显示重音符号和其他文字）';

  @override
  String get exportCsvTasks => '任务';

  @override
  String get exportCsvProjects => '项目';

  @override
  String get exportCsvHabits => '习惯';

  @override
  String get exportCsvNotes => '笔记';

  @override
  String get exportCsvTransactions => '财务记录';

  @override
  String exportCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 项',
    );
    return '$_temp0';
  }

  @override
  String exportButtonCsv(String name) {
    return '导出$name';
  }

  @override
  String get exportBusyReason => '另一项导出或备份正在进行';

  @override
  String get exportNothingReason => '没有可导出的内容';

  @override
  String exportRunningTitle(String name) {
    return '正在导出：$name';
  }

  @override
  String get exportStarting => '正在开始';

  @override
  String exportProgressCaption(int done, int total) {
    return '第 $done/$total 步';
  }

  @override
  String get exportSavingCaption => '选择文件的保存位置';

  @override
  String get exportCancel => '取消导出';

  @override
  String exportSaved(String fileName, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: ' $count 项',
    );
    return '已保存 $fileName，包含$_temp0。';
  }

  @override
  String get exportCancelledNotice => '导出已取消。未写入任何文件。';

  @override
  String get exportNothingNotice => '没有可导出的内容，因此未写入任何文件。';

  @override
  String get exportFailedNotice => '导出未完成，未写入任何文件。请重试。';

  @override
  String onboardStepOf(int step, int total) {
    return '第 $step/$total 步';
  }

  @override
  String onboardChoicesMade(int made, int total) {
    return '已做出 $made/$total 项选择';
  }

  @override
  String get onboardLookTitle => '选择外观';

  @override
  String get onboardLookBody => '一选择，TaskFlow 就会立即改变。所有主题都在“设置”的“外观”中。';

  @override
  String get onboardSkip => '跳过设置';

  @override
  String get onboardSkipTitle => '跳过设置？';

  @override
  String get onboardSkipBody => '所有内容都会保持显示，也不会添加任何内容。你可以随时在“设置”的“模块与设置向导”中更改。';

  @override
  String get onboardSkipConfirm => '跳过设置';

  @override
  String get onboardBack => '返回';

  @override
  String get onboardNext => '下一步';

  @override
  String get onboardFinish => '完成';

  @override
  String get onboardWorking => '正在设置';

  @override
  String get onboardRestore => '改为从备份恢复';

  @override
  String get onboardWelcomeTitle => '欢迎使用 TaskFlow';

  @override
  String get onboardWelcomeBody =>
      '任务、时间、习惯、笔记和财务都在一个应用里，保存在你的设备上。三个简单的选择即可完成设置；之后都可以更改。';

  @override
  String get onboardFocusTitle => '你打算用它做什么？';

  @override
  String get onboardFocusWork => '工作';

  @override
  String get onboardFocusWorkHint => '项目、日历、专注时段和分析';

  @override
  String get onboardFocusPersonal => '个人';

  @override
  String get onboardFocusPersonalHint => '习惯、笔记、财务和日历';

  @override
  String get onboardFocusStudy => '学习';

  @override
  String get onboardFocusStudyHint => '日历、习惯、专注时段和笔记';

  @override
  String get onboardModulesTitle => '选择要显示的内容';

  @override
  String get onboardModulesBody => '只在菜单中显示你想要的 TaskFlow 部分。隐藏某个部分不会删除任何内容。';

  @override
  String get onboardModulesAlways => '“今天”“任务”和“设置”始终显示。';

  @override
  String get onboardModuleInbox => '快速捕捉和等待整理的任务';

  @override
  String get onboardModuleCalendar => '周视图和月视图、每日计划和精力时段';

  @override
  String get onboardModuleProjects => '项目、领域、标签和里程碑';

  @override
  String get onboardModuleHabits => '习惯、每日例程、目标和健康';

  @override
  String get onboardModuleFocus => '计时器、专注时段和历史';

  @override
  String get onboardModuleNotes => '笔记、文件夹、模板和阅读清单';

  @override
  String get onboardModuleFinance => '账户、交易、预算、储蓄和债务';

  @override
  String get onboardModuleAnalytics => '任务、时间和习惯的图表';

  @override
  String get onboardModuleAutomations => '在某事发生时执行的规则';

  @override
  String get onboardReadyTitle => '准备就绪';

  @override
  String onboardReadySummary(int shown, int total) {
    return '共 $total 个模块，显示 $shown 个。';
  }

  @override
  String get onboardReadyChangeLater => '你可以随时在“设置”的“模块与设置向导”中更改。';

  @override
  String get onboardSampleTitle => '示例数据';

  @override
  String get onboardSampleBody => '添加一个包含几个任务的小型示例项目，方便你四处看看。一个按钮即可将其移除。';

  @override
  String get onboardSampleToggle => '添加示例数据';

  @override
  String get onboardSampleProject => '示例：快速入门';

  @override
  String get onboardSampleTask1 => '勾选此任务，看看完成任务是怎么回事';

  @override
  String get onboardSampleTask2 => '用“新建”按钮添加一个你自己的任务';

  @override
  String get onboardSampleTask3 => '打开一个任务查看它的详情';

  @override
  String get onboardSampleTask4 => '这个任务是高优先级';

  @override
  String get onboardSampleTask5 => '看完之后，移除示例数据';

  @override
  String get onboardFailed => '设置未完成，未做任何更改。请重试。';

  @override
  String get onboardDemoBanner => '你正在查看示例数据。';

  @override
  String get onboardDemoRemove => '移除示例数据';

  @override
  String get onboardDemoDismiss => '关闭';

  @override
  String get modulesSectionTitle => '模块';

  @override
  String get modulesRowTitle => '模块与设置向导';

  @override
  String get modulesRowBody => '显示或隐藏应用的各个部分、移除示例数据、重新运行设置向导';

  @override
  String get modulesTitle => '模块与设置向导';

  @override
  String get modulesIntro => '选择 TaskFlow 的哪些部分显示在菜单中。';

  @override
  String get modulesDataSafe => '隐藏模块不会删除其数据。重新显示后，一切都还在。';

  @override
  String get modulesLoading => '正在加载你的选择';

  @override
  String get modulesErrorTitle => '无法加载你的选择';

  @override
  String get modulesErrorBody => '所有内容都保持显示。请重试。';

  @override
  String get modulesRetry => '重试';

  @override
  String get modulesSaveFailed => '无法保存该更改。未做任何更改。';

  @override
  String get modulesSampleTitle => '示例数据';

  @override
  String modulesSampleBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '你的列表中有 $count 个示例任务。',
    );
    return '$_temp0';
  }

  @override
  String get modulesSampleRemoveButton => '移除示例数据';

  @override
  String get modulesSampleRemoveTitle => '移除示例数据？';

  @override
  String get modulesSampleRemoveBody => '只会移除示例任务，以及为空的示例项目。你添加的内容都会保留。';

  @override
  String get modulesSampleRemoveConfirm => '移除';

  @override
  String modulesSampleRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已移除 $count 个示例任务。',
      zero: '没有剩余的示例任务可移除。',
    );
    return '$_temp0';
  }

  @override
  String get modulesSampleRemoveFailed => '无法移除示例数据。';

  @override
  String get modulesSetupTitle => '设置向导';

  @override
  String get modulesSetupBody => '重新走一遍首次运行时的选择。不会删除任何内容。';

  @override
  String get modulesSetupButton => '重新运行设置向导';

  @override
  String get rpgTitle => '成长';

  @override
  String get rpgTabsLabel => '成长分区';

  @override
  String get rpgTabCharacter => '角色';

  @override
  String get rpgTabCards => '卡牌';

  @override
  String get rpgTabProgram => '66 天重置';

  @override
  String get rpgTabAchievements => '成就';

  @override
  String get rpgTabSeasons => '赛季';

  @override
  String get rpgTabRecords => '记录';

  @override
  String get rpgOpenFromHabits => '成长';

  @override
  String get rpgLoadErrorTitle => '无法加载你的成长数据';

  @override
  String get rpgLoadError => '没有丢失任何内容。请重试。';

  @override
  String get rpgRetry => '重试';

  @override
  String get rpgLoading => '正在加载你的成长数据';

  @override
  String rpgLevel(int level) {
    return '$level 级';
  }

  @override
  String rpgXpInLevel(int current, int needed) {
    return '距下一级还差 $needed 经验值，已获得 $current';
  }

  @override
  String rpgTotalXp(int xp) {
    return '共 $xp 经验值';
  }

  @override
  String rpgLevelBarLabel(int level) {
    return '$level 级的进度';
  }

  @override
  String get rpgBeginningTitle => '你的故事从这里开始';

  @override
  String get rpgBeginningBody =>
      '你现在是 1 级，还没有经验值。完成一个任务、勾选一个习惯或完成一个专注时段，经验就会显示在这里。';

  @override
  String get rpgStatsHeading => '属性';

  @override
  String get rpgStatStrength => '力量';

  @override
  String get rpgStatIntelligence => '智力';

  @override
  String get rpgStatDiscipline => '自律';

  @override
  String get rpgStatWisdom => '智慧';

  @override
  String get rpgStatFocus => '专注';

  @override
  String get rpgStatBlurbStrength => '健康、健身和身体相关的习惯。';

  @override
  String get rpgStatBlurbIntelligence => '学习、阅读和成长。';

  @override
  String get rpgStatBlurbDiscipline => '完成的任务、坚持的习惯和交付的工作。';

  @override
  String get rpgStatBlurbWisdom => '规划、理财和反思。';

  @override
  String get rpgStatBlurbFocus => '深度工作和专注时段。';

  @override
  String rpgStatLevelXp(int level, int xp) {
    return '$level 级 · $xp 经验值';
  }

  @override
  String rpgStatToNext(int current, int needed) {
    return '距下一级还差 $needed 经验值，已获得 $current';
  }

  @override
  String get rpgStatDetailHow => '如何获得';

  @override
  String get rpgStatRulesFocus => '每个完成的专注时段都会增加专注经验值：每五分钟 1 点，至少 2 点。';

  @override
  String get rpgStatRulesDiscipline =>
      '每次习惯打卡增加 3 点，每次 66 天打卡增加 5 点。完成的任务如果其分类不属于其他属性，则增加 4 点。';

  @override
  String get rpgStatRulesOther => '在对应分类中完成的任务会为此属性增加 4 点经验值。';

  @override
  String get rpgStatClose => '关闭';

  @override
  String get rpgHardHeading => '困难模式';

  @override
  String get rpgHardOffSummary => '已关闭。开启后，每天没有完成任务、习惯或专注时段就会失去一条生命。';

  @override
  String get rpgHardOnSummary => '已开启。某一天没有完成任务、习惯或专注时段，就会失去一条生命。';

  @override
  String rpgHardLives(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '还剩 $count 条生命',
    );
    return '$_temp0';
  }

  @override
  String rpgHardStreak(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '连续 $count 天无失误',
    );
    return '$_temp0';
  }

  @override
  String get rpgHardSwitch => '困难模式';

  @override
  String get rpgHardOnTitle => '开启困难模式？';

  @override
  String rpgHardOnBody(int xp) {
    return '从明天起，每天没有完成任务、习惯或专注时段就会失去一条生命。当 3 条生命全部用完时，你会失去 $xp 经验值，生命重置为 3 条。';
  }

  @override
  String get rpgHardOnConfirm => '开启';

  @override
  String get rpgHardOffTitle => '关闭困难模式？';

  @override
  String get rpgHardOffBody => '生命和无失误连续天数将停止计算。已经判定的日子保持不变。';

  @override
  String get rpgHardOffConfirm => '关闭';

  @override
  String get rpgHardCancel => '取消';

  @override
  String get rpgHardFailed => '无法更改困难模式。未做任何更改。';

  @override
  String get rpgRecentHeading => '最近的经验值';

  @override
  String get rpgRecentEmpty => '你获得的经验值会列在这里，最新的在前。';

  @override
  String get rpgHistoryOpen => '经验值历史';

  @override
  String get rpgHistoryEmpty => '还没有经验值。';

  @override
  String rpgAwardRow(String what, int xp, String date) {
    return '$what，$xp 经验值，$date';
  }

  @override
  String rpgXpGain(int xp) {
    return '+$xp 经验值';
  }

  @override
  String rpgXpLoss(int xp) {
    return '-$xp 经验值';
  }

  @override
  String get rpgKindTaskComplete => '完成任务';

  @override
  String get rpgKindHabitComplete => '习惯打卡';

  @override
  String get rpgKindRoutineStep => '例程步骤';

  @override
  String get rpgKindStreakDay => '连续天数';

  @override
  String get rpgKindStreak7 => '连续 7 天';

  @override
  String get rpgKindStreak30 => '连续 30 天';

  @override
  String get rpgKindStreak100 => '连续 100 天';

  @override
  String get rpgKindSprintComplete => '完成冲刺';

  @override
  String get rpgKindGoalKrProgress => '关键结果进度';

  @override
  String get rpgKindFocusSession => '专注时段';

  @override
  String get rpgKindFocus1h => '一小时专注';

  @override
  String get rpgKindDailyLogin => '每日登录';

  @override
  String get rpgKindWeeklyChallenge => '每周挑战';

  @override
  String get rpgKindCombo5 => '5 连击';

  @override
  String get rpgKindCombo10 => '10 连击';

  @override
  String get rpgKindBadgeEarned => '获得徽章';

  @override
  String get rpgKindCardEarned => '获得卡牌';

  @override
  String get rpgKindProgramCheckIn => '66 天重置打卡';

  @override
  String get rpgKindHardModePenalty => '困难模式惩罚';

  @override
  String get rpgKindOther => '奖励';

  @override
  String rpgSummaryCards(int owned, int total) {
    return '已拥有 $owned/$total 张卡牌';
  }

  @override
  String rpgSummaryBadges(int owned, int total) {
    return '已获得 $owned/$total 枚徽章';
  }

  @override
  String rpgSummaryShields(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个连续天数保护盾',
    );
    return '$_temp0';
  }

  @override
  String rpgSummaryCombo(int count) {
    return '今日连击：$count';
  }

  @override
  String rpgSeasonHeading(int number) {
    return '第 $number 赛季';
  }

  @override
  String rpgSeasonLine(int xp, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '还剩 $days 天',
    );
    return '$xp 经验值，$_temp0';
  }

  @override
  String get rpgSeasonNone => '你的第一个赛季从你的第一点经验值开始。';

  @override
  String get rpgSeeCards => '卡牌';

  @override
  String get rpgSeeBadges => '成就';

  @override
  String get rpgSeeProgram => '66 天重置';

  @override
  String get rpgSeeSeasons => '赛季';

  @override
  String get rpgCelebrationsHeading => '庆祝';

  @override
  String get rpgCelebrationsSwitch => '显示庆祝';

  @override
  String get rpgCelebrationsHelp =>
      '升级、获得徽章或卡牌时显示一条简短消息。仅限此设备。无论是否开启，你都会获得经验值。';

  @override
  String get rpgCelebrationsFailed => '无法保存该设置。';

  @override
  String get rcardHeading => '收藏';

  @override
  String rcardProgressLine(int owned, int total) {
    return '已拥有 $owned/$total 张卡牌';
  }

  @override
  String get rcardRarityCommon => '普通';

  @override
  String get rcardRarityRare => '稀有';

  @override
  String get rcardRarityEpic => '史诗';

  @override
  String get rcardRarityLegendary => '传说';

  @override
  String rcardRarityProgress(String rarity, int owned, int total) {
    return '$rarity：$owned/$total';
  }

  @override
  String get rcardFilterAll => '全部';

  @override
  String get rcardStateOwned => '已拥有';

  @override
  String get rcardStateLocked => '未解锁';

  @override
  String rcardEarnedOn(String date) {
    return '获得于 $date';
  }

  @override
  String rcardTileLabel(String name, String rarity, String state) {
    return '$name，$rarity，$state';
  }

  @override
  String get rcardHintHeading => '如何获得';

  @override
  String get rcardNoMatchTitle => '没有匹配的卡牌';

  @override
  String get rcardNoMatchBody => '试试其他稀有度，或显示全部卡牌。';

  @override
  String get rcardClearFilters => '显示所有卡牌';

  @override
  String get rcardClose => '关闭';

  @override
  String get rprogEmptyTitle => '66 天养成一个习惯';

  @override
  String get rprogEmptyBody => '选一件事，连续 66 天每天打卡。漏掉一天并不会结束计划：由你决定何时重新开始。';

  @override
  String get rprogStart => '今天开始';

  @override
  String get rprogStartFailed => '无法开始该计划。';

  @override
  String rprogDayOf(int day) {
    return '第 $day/66 天';
  }

  @override
  String rprogStatChecked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已打卡 $count 天',
    );
    return '$_temp0';
  }

  @override
  String rprogStatMissed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '漏掉 $count 天',
    );
    return '$_temp0';
  }

  @override
  String rprogStatStreak(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '连续 $count 天',
    );
    return '$_temp0';
  }

  @override
  String get rprogCheckIn => '今天打卡';

  @override
  String get rprogCheckedToday => '今天已打卡';

  @override
  String rprogCheckInTitle(int day) {
    return '为第 $day 天打卡';
  }

  @override
  String get rprogNoteLabel => '备注（可选）';

  @override
  String get rprogNoteHint => '今天过得怎么样？';

  @override
  String get rprogCheckInSave => '打卡';

  @override
  String get rprogCancel => '取消';

  @override
  String get rprogCheckInFailed => '无法保存打卡。';

  @override
  String rprogEnded(int count) {
    return '66 天已结束：66 天中打卡 $count 天。你可以随时开始新的计划。';
  }

  @override
  String get rprogCompleted => '66 天全部打卡完成。做得好。';

  @override
  String get rprogGridLabel => '66 天';

  @override
  String rprogCellChecked(int day) {
    return '第 $day 天，已打卡';
  }

  @override
  String rprogCellMissed(int day) {
    return '第 $day 天，已漏掉';
  }

  @override
  String rprogCellToday(int day) {
    return '第 $day 天，今天，尚未打卡';
  }

  @override
  String rprogCellFuture(int day) {
    return '第 $day 天，尚未到来';
  }

  @override
  String rprogNoteTitle(int day) {
    return '第 $day 天的备注';
  }

  @override
  String get rprogNoteEmpty => '这一天没有备注。';

  @override
  String get rprogNoteSave => '保存备注';

  @override
  String get rprogNoteSaveFailed => '无法保存备注。';

  @override
  String rprogResetNudge(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '连续漏掉 $count 天。',
    );
    return '$_temp0漏掉几天并不会结束计划。如果你想要一次完整的记录，可以重新开始。不会自动重置。';
  }

  @override
  String get rprogReset => '重置计划';

  @override
  String get rprogResetTitle => '重置 66 天计划？';

  @override
  String rprogResetMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: ' $count 个已打卡的日子',
    );
    return '这会将该计划及其$_temp0归档。此操作无法撤销。你已获得的经验值会保留。';
  }

  @override
  String get rprogResetPhrase => '重置';

  @override
  String get rprogResetField => '输入“重置”以确认';

  @override
  String get rprogResetDisabled => '请输入该词以继续';

  @override
  String get rprogResetConfirm => '重置';

  @override
  String get rprogResetFailed => '无法重置该计划。';

  @override
  String get rprogHistoryHeading => '过往计划';

  @override
  String rprogHistoryLine(String title, String date, int checked) {
    return '$title，开始于 $date：66 天中完成 $checked 天';
  }

  @override
  String get rprogHistoryReset => '重置';

  @override
  String get rprogHistoryDone => '已完成';

  @override
  String get rprogHistoryEnded => '已结束';

  @override
  String rbadgeSummary(int owned, int total, int percent) {
    return '已获得 $owned/$total，完成 $percent%';
  }

  @override
  String rbadgeTierCount(String tier, int owned, int total) {
    return '$tier：$owned/$total';
  }

  @override
  String get rbadgeTierBronze => '青铜';

  @override
  String get rbadgeTierSilver => '白银';

  @override
  String get rbadgeTierGold => '黄金';

  @override
  String get rbadgeTierDiamond => '钻石';

  @override
  String get rbadgeFilterAll => '全部';

  @override
  String get rbadgeStateEarned => '已获得';

  @override
  String get rbadgeStateNotYet => '尚未获得';

  @override
  String rbadgeTileLabel(String name, String tier, String state) {
    return '$name，$tier，$state';
  }

  @override
  String rbadgeProgress(int current, int target) {
    return '$current/$target';
  }

  @override
  String rbadgeEarnedOn(String date) {
    return '获得于 $date';
  }

  @override
  String get rbadgeCondition => '获得条件';

  @override
  String rbadgeNeeds(String description, int target) {
    return '$description需要 $target。';
  }

  @override
  String get rbadgeNoMatchTitle => '没有匹配的徽章';

  @override
  String get rbadgeNoMatchBody => '试试其他等级，或显示全部徽章。';

  @override
  String get rbadgeClear => '显示所有徽章';

  @override
  String get rbadgeClose => '关闭';

  @override
  String get rcelDismiss => '关闭';

  @override
  String get rcelView => '查看';

  @override
  String get rcelRegion => '庆祝';

  @override
  String rcelLevelUp(int level) {
    return '$level 级';
  }

  @override
  String rcelLevelUpBody(int level) {
    return '你达到了 $level 级。';
  }

  @override
  String rcelBadge(String name) {
    return '获得徽章：$name';
  }

  @override
  String get rcelBadgeUnknown => '获得徽章';

  @override
  String rcelCard(String name) {
    return '解锁卡牌：$name';
  }

  @override
  String get rcelCardUnknown => '解锁卡牌';

  @override
  String get rcelProgram => '66 天重置已完成';

  @override
  String get rcelProgramBody => '66 天全部打卡完成。';

  @override
  String get rcelChallenge => '每周挑战已完成';

  @override
  String rcelStreak(int count) {
    return '连续 $count 天';
  }

  @override
  String rcelCombo(int count) {
    return '$count 连击';
  }

  @override
  String rcelXp(int amount) {
    return '+$amount 经验值';
  }

  @override
  String rcelSeasonEnded(int number, String rank) {
    return '第 $number 赛季已结束：$rank';
  }

  @override
  String get rseasonNoneTitle => '还没有赛季';

  @override
  String get rseasonNoneBody => '你的第一个 30 天赛季从你获得第一点经验值的那天开始。';

  @override
  String rseasonRange(String start, String end) {
    return '$start 至 $end';
  }

  @override
  String rseasonDaysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '还剩 $count 天',
    );
    return '$_temp0';
  }

  @override
  String rseasonXp(int xp) {
    return '$xp 经验值';
  }

  @override
  String rseasonTasks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '完成 $count 个任务',
    );
    return '$_temp0';
  }

  @override
  String get rseasonFirst => '这是你的第一个赛季，暂时没有可超越的对象。你现在获得的每一点经验值都会为下一个赛季设定标杆。';

  @override
  String rseasonRival(int xp) {
    return '你此前的最佳赛季：$xp 经验值';
  }

  @override
  String rseasonGap(int xp) {
    return '再获得 $xp 经验值即可超越';
  }

  @override
  String get rseasonAhead => '你已领先于此前的最佳赛季。';

  @override
  String rseasonProjected(int xp, String rank) {
    return '按当前进度可达 $xp 经验值，$rank';
  }

  @override
  String get rseasonHistoryHeading => '过往赛季';

  @override
  String rseasonRowLabel(int number, int xp, String rank) {
    return '第 $number 赛季，$xp 经验值，$rank';
  }

  @override
  String get rseasonClose => '关闭';

  @override
  String rseasonRankEarned(String rank) {
    return '获得段位：$rank';
  }

  @override
  String get rseasonRankHelpOpen => '段位规则';

  @override
  String get rseasonRankHelpTitle => '赛季段位';

  @override
  String get rseasonRankHelpBody => '赛季的段位通过将其经验值与你此前的最佳赛季比较得出。';

  @override
  String rseasonRankBelow(String rank, int percent) {
    return '$rank：低于其 $percent%';
  }

  @override
  String rseasonRankFrom(String rank, int percent) {
    return '$rank：达到 $percent% 或以上';
  }

  @override
  String get rseasonRankFirstRule =>
      '第一个赛季没有可比较的对象：任何经验值都按 120% 计算，没有经验值则按 0% 计算。';

  @override
  String get rseasonRankBronze => '青铜';

  @override
  String get rseasonRankSilver => '白银';

  @override
  String get rseasonRankGold => '黄金';

  @override
  String get rseasonRankPlatinum => '铂金';

  @override
  String get rseasonRankDiamond => '钻石';

  @override
  String get rseasonRankLegend => '传奇';

  @override
  String get rrecHeading => '个人纪录';

  @override
  String rrecNeeds(int min, int have) {
    return '在有 $min 天完成任务、专注时段或习惯后才会出现纪录。你目前有 $have 天。';
  }

  @override
  String rrecDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 天',
    );
    return '$_temp0';
  }

  @override
  String rrecTasksCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个任务',
    );
    return '$_temp0';
  }

  @override
  String get rrecMostTasks => '单日完成任务最多';

  @override
  String rrecOnDate(String what, String date) {
    return '$what，$date';
  }

  @override
  String get rrecLongestRun => '连续活跃天数最长';

  @override
  String get rrecFocusDay => '单日专注最多';

  @override
  String get rrecFocusWeek => '单周专注最多';

  @override
  String rrecMinutesOn(int minutes, String date) {
    return '$date $minutes 分钟';
  }

  @override
  String rrecMinutesWeek(int minutes, String date) {
    return '$date 起的一周 $minutes 分钟';
  }

  @override
  String get rrecWeekday => '一周中效率最高的一天';

  @override
  String get rrecHour => '效率最高的时段';

  @override
  String rrecWithCount(String label, String tasks) {
    return '$label（$tasks）';
  }

  @override
  String get rrecBestMonth => '最佳月份';

  @override
  String get rrecWrappedHeading => '年度回顾';

  @override
  String get rrecYearPicker => '年份';

  @override
  String rrecWrappedNeeds(int min, int year, int have) {
    return '你的年度回顾在 $year 年需要至少 $min 个活跃天数。你目前有 $have 天。';
  }

  @override
  String get rrecWrappedNoHistory => '还没有任何记录。当你完成任务、专注或习惯打卡后，你的年度回顾会显示在这里。';

  @override
  String rrecStoryActive(String span, int year) {
    return '$year 年中的$span';
  }

  @override
  String get rrecStoryActiveLead => '活跃天数';

  @override
  String rrecStoryTasks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '完成 $count 个任务',
    );
    return '$_temp0';
  }

  @override
  String rrecStoryBestDay(String date, String tasks) {
    return '最佳一天：$date，$tasks';
  }

  @override
  String rrecStoryFocus(int minutes) {
    return '专注 $minutes 分钟';
  }

  @override
  String rrecStoryHabits(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '习惯打卡 $count 次',
    );
    return '$_temp0';
  }

  @override
  String rrecStoryXp(int xp) {
    return '获得 $xp 经验值';
  }

  @override
  String rrecStoryLevels(int from, int to) {
    return '从 $from 级到 $to 级';
  }

  @override
  String rrecStoryBadges(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '获得 $count 枚徽章',
    );
    return '$_temp0';
  }

  @override
  String rrecStoryCards(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '解锁 $count 张卡牌',
    );
    return '$_temp0';
  }

  @override
  String rrecStoryRun(String span) {
    return '最长连续：$span';
  }

  @override
  String rrecStoryMonth(String month) {
    return '最忙的月份：$month';
  }

  @override
  String rrecStoryWeekday(String day) {
    return '一周中最忙的一天：$day';
  }

  @override
  String rrecPageLabel(int page, int total) {
    return '第 $page/$total 页';
  }

  @override
  String get rrecNext => '下一页';

  @override
  String get rrecPrevious => '上一页';

  @override
  String get rrecShare => '保存为图片';

  @override
  String get rrecShareTitle => '保存你的年度回顾';

  @override
  String rrecShareName(int year) {
    return 'taskflow-$year.png';
  }

  @override
  String get rrecShareDone => '图片已保存。';

  @override
  String get rrecShareFailed => '无法保存图片。';

  @override
  String get cfieldSectionTitle => '任务';

  @override
  String get cfieldRowTitle => '自定义字段';

  @override
  String get cfieldRowBody => '任务可以携带的额外字段：文本、数字、评分、时钟、地点、按钮';

  @override
  String get cfieldKeywords =>
      '自定义字段 属性 列 世界时钟 地点 按钮 评分 custom fields properties columns attributes world clock location button rating';

  @override
  String get cfieldTitle => '自定义字段';

  @override
  String get cfieldBack => '返回设置';

  @override
  String get cfieldIntro => '字段会显示在每个任务的详情中。删除字段会从所有任务中移除它的值。';

  @override
  String get cfieldEmptyTitle => '还没有自定义字段';

  @override
  String get cfieldEmptyBody =>
      '自定义字段可为任务添加你自己的详细信息，例如客户名称、评分、另一座城市的时间，或一个能执行操作的按钮。创建后它会显示在每个任务中。';

  @override
  String get cfieldNew => '新建字段';

  @override
  String get cfieldNewTitle => '新建字段';

  @override
  String get cfieldEditTitle => '编辑字段';

  @override
  String get cfieldNameLabel => '名称';

  @override
  String get cfieldTypeLabel => '类型';

  @override
  String get cfieldTypeFixed => '字段创建后无法更改类型。';

  @override
  String get cfieldTypeText => '文本';

  @override
  String get cfieldTypeNumber => '数字';

  @override
  String get cfieldTypeUrl => '链接';

  @override
  String get cfieldTypeCheckbox => '复选框';

  @override
  String get cfieldTypeSelect => '选项';

  @override
  String get cfieldTypeRating => '评分';

  @override
  String get cfieldTypeDate => '日期';

  @override
  String get cfieldTypeWorldClock => '世界时钟';

  @override
  String get cfieldTypeLocation => '位置';

  @override
  String get cfieldTypeButton => '按钮';

  @override
  String get cfieldTypeUnknown => '未知类型';

  @override
  String cfieldUsage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已用于 $count 个任务',
      zero: '未使用',
    );
    return '$_temp0';
  }

  @override
  String cfieldEditField(String name) {
    return '编辑 $name';
  }

  @override
  String cfieldMoveUp(String name) {
    return '上移 $name';
  }

  @override
  String cfieldMoveDown(String name) {
    return '下移 $name';
  }

  @override
  String cfieldDeleteField(String name) {
    return '删除 $name';
  }

  @override
  String cfieldDeleteTitle(String name) {
    return '删除“$name”？';
  }

  @override
  String get cfieldDeleteMessage => '该字段会从每个任务中消失。删除后你可以立即撤销。';

  @override
  String get cfieldDeleteValues => '将丢失的值';

  @override
  String get cfieldDeleteConfirm => '删除字段';

  @override
  String get cfieldCancel => '取消';

  @override
  String get cfieldSave => '保存';

  @override
  String get cfieldSaving => '正在保存字段';

  @override
  String get cfieldSaveFailed => '无法保存字段。未做任何更改。';

  @override
  String cfieldDeleted(String name) {
    return '已删除“$name”';
  }

  @override
  String get cfieldErrorNameRequired => '请为字段填写名称。';

  @override
  String cfieldErrorNameTooLong(int max) {
    return '最多 $max 个字符。';
  }

  @override
  String cfieldErrorNameTaken(String name) {
    return '已存在名为“$name”的字段。';
  }

  @override
  String get cfieldOptionsLabel => '选项';

  @override
  String get cfieldOptionHint => '添加选项';

  @override
  String get cfieldOptionAdd => '添加选项';

  @override
  String cfieldRemoveOption(String option) {
    return '移除 $option';
  }

  @override
  String get cfieldErrorOptionTaken => '该选项已在列表中。';

  @override
  String get cfieldErrorOptionsRequired => '请至少添加一个选项。';

  @override
  String get cfieldButtonLabel => '按钮文字';

  @override
  String get cfieldButtonAction => '按下时';

  @override
  String get cfieldErrorButtonLabel => '请为按钮填写文字。';

  @override
  String get cfieldActionComplete => '完成任务';

  @override
  String get cfieldActionNotify => '显示提醒消息';

  @override
  String get cfieldActionLog => '统计按下次数';

  @override
  String get cfieldActionDuplicate => '复制任务';

  @override
  String get cfieldShowOnCards => '在画廊卡片上显示';

  @override
  String get cfieldPanelTitle => '自定义字段';

  @override
  String get cfieldPanelEmpty => '此任务还没有自定义字段。';

  @override
  String get cfieldPanelManage => '管理自定义字段';

  @override
  String get cfieldValueFailed => '无法保存该值，已恢复原状。';

  @override
  String cfieldValueUnreadable(String type) {
    return '保存的值不符合$type字段，因此显示为空。';
  }

  @override
  String get cfieldOptionsNone => '没有选项';

  @override
  String get cfieldSelectHint => '请选择一项';

  @override
  String get cfieldErrorNumber => '请输入数字。';

  @override
  String get cfieldErrorUrl => '请输入网址，例如 example.com。';

  @override
  String get cfieldErrorDate => '请输入真实的日期。';

  @override
  String get cfieldErrorOption => '请选择其中一个选项。';

  @override
  String get cfieldErrorRange => '请使用 1 到 5 的评分。';

  @override
  String get cfieldErrorShape => '该值对此字段无效。';

  @override
  String cfieldRatingStar(int stars, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      stars,
      locale: localeName,
      other: '$stars 星',
    );
    return '$name：$_temp0';
  }

  @override
  String get cfieldLocationHint => '地址或地点名称';

  @override
  String get cfieldLatitude => '纬度';

  @override
  String get cfieldLongitude => '经度';

  @override
  String get cfieldErrorLocation => '请输入地址，并同时输入两个坐标或都不输入。';

  @override
  String get cfieldOpenInMaps => '在地图中打开';

  @override
  String get cfieldOpenInMapsNone => '请先输入位置。';

  @override
  String get cfieldMapFailed => '没有应用能打开该地点。';

  @override
  String cfieldButtonClicks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已按 $count 次',
      zero: '尚未按过',
    );
    return '$_temp0';
  }

  @override
  String cfieldButtonBroken(String name) {
    return '按钮“$name”尚未设置。请编辑字段来修复。';
  }

  @override
  String get cfieldButtonDoneComplete => '任务已完成。';

  @override
  String get cfieldButtonDoneDuplicate => '任务已复制。';

  @override
  String cfieldButtonDoneNotify(String label) {
    return '已按下“$label”。别忘了这一项。';
  }

  @override
  String get cfieldButtonDoneLog => '已统计按下次数。';

  @override
  String get cfieldClockPick => '选择城市';

  @override
  String get cfieldClockClear => '移除时钟';

  @override
  String cfieldClockUnknown(String zone) {
    return '此设备不识别时区 $zone。';
  }

  @override
  String cfieldClockNow(String city, String time, String day, String delta) {
    return '$city：$time，$day。$delta';
  }

  @override
  String get cfieldClockSame => '与此处时间相同';

  @override
  String cfieldClockAhead(String amount) {
    return '比此处快 $amount';
  }

  @override
  String cfieldClockBehind(String amount) {
    return '比此处慢 $amount';
  }

  @override
  String cfieldClockHours(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours 小时',
    );
    return '$_temp0';
  }

  @override
  String cfieldClockMinutes(int minutes) {
    return '$minutes 分钟';
  }

  @override
  String cfieldClockHoursMinutes(int hours, int minutes) {
    return '$hours 小时 $minutes 分钟';
  }

  @override
  String get peopleRowTitle => '人员';

  @override
  String get peopleRowBody => '可以分配任务的人员';

  @override
  String get peopleKeywords =>
      '人员 负责人 分配 所有者 团队 成员 头像 people assignees assign owner team members avatar';

  @override
  String get peopleTitle => '人员';

  @override
  String get peopleBack => '返回设置';

  @override
  String get peopleIntro => '可以从此列表中把任务分配给某人。删除某人会保留其任务，并使其变为未分配。';

  @override
  String get peopleEmptyTitle => '还没有人员';

  @override
  String get peopleEmptyBody => '添加你交办工作的对象，然后在任务详情中把任务分配给其中一位。你可以按人员筛选任务列表。';

  @override
  String get peopleAdd => '添加人员';

  @override
  String get peopleAddTitle => '添加人员';

  @override
  String get peopleEditTitle => '编辑人员';

  @override
  String get peopleNameLabel => '姓名';

  @override
  String get peopleAvatarLabel => '头像';

  @override
  String get peopleAvatarHelp => '一个表情符号或几个字母。留空则使用其首字。';

  @override
  String get peopleOptional => '可选';

  @override
  String get peopleSave => '保存';

  @override
  String get peopleCancel => '取消';

  @override
  String get peopleSaving => '正在保存';

  @override
  String get peopleSaveFailed => '无法保存。未做任何更改。';

  @override
  String peopleTaskCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个任务',
      zero: '无任务',
    );
    return '$_temp0';
  }

  @override
  String peopleEdit(String name) {
    return '编辑 $name';
  }

  @override
  String peopleDelete(String name) {
    return '删除 $name';
  }

  @override
  String peopleDeleteTitle(String name) {
    return '删除 $name？';
  }

  @override
  String get peopleDeleteMessage => '其任务会保留并变为未分配。删除后你可以立即撤销。';

  @override
  String get peopleDeleteUnassigned => '变为未分配的任务';

  @override
  String get peopleDeleteConfirm => '删除人员';

  @override
  String peopleDeleted(String name) {
    return '已删除 $name';
  }

  @override
  String get peopleErrorNameRequired => '请为人员填写姓名。';

  @override
  String peopleErrorNameTooLong(int max) {
    return '最多 $max 个字符。';
  }

  @override
  String peopleErrorNameTaken(String name) {
    return '$name 已在列表中。';
  }

  @override
  String get peoplePanelTitle => '人员与工作量';

  @override
  String get peopleAssigneeLabel => '分配给';

  @override
  String get peopleUnassignedOption => '无人';

  @override
  String get peopleNone => '没有可选项';

  @override
  String get peopleNewHint => '添加人员并分配';

  @override
  String get peopleNewAdd => '添加';

  @override
  String get peopleManage => '管理人员';

  @override
  String get peopleAssigned => '任务已分配。';

  @override
  String get peopleUnassigned => '任务已取消分配。';

  @override
  String get peopleAssignFailed => '无法保存，已恢复原状。';

  @override
  String get peoplePointsLabel => '故事点';

  @override
  String get peoplePointsNone => '未估算';

  @override
  String peoplePointsSet(int points) {
    return '故事点已设为 $points。';
  }

  @override
  String get peoplePointsCleared => '故事点已清除。';

  @override
  String get peoplePointsFailed => '无法保存故事点，已恢复原状。';

  @override
  String peopleVotesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 票',
      zero: '无投票',
    );
    return '$_temp0';
  }

  @override
  String get peopleVoteAdd => '为此任务投票';

  @override
  String get peopleVoteRemove => '撤回我的投票';

  @override
  String get peopleVoteAdded => '已投票。';

  @override
  String get peopleVoteRemoved => '已撤回投票。';

  @override
  String get peopleVoteFailed => '无法保存投票，已恢复原状。';

  @override
  String get peopleSortByVotes => '票数最多的在前';

  @override
  String get galleryViewName => '画廊';

  @override
  String get galleryFieldYes => '是';

  @override
  String galleryFieldRating(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 星',
    );
    return '$_temp0';
  }

  @override
  String galleryFieldLine(String name, String value) {
    return '$name：$value';
  }

  @override
  String get tfilesViewName => '文件';

  @override
  String get tfilesKindImage => '图片';

  @override
  String get tfilesKindDocument => '文档';

  @override
  String get tfilesKindAudio => '音频';

  @override
  String get tfilesKindVideo => '视频';

  @override
  String get tfilesKindOther => '其他';

  @override
  String get tfilesEmptyTitle => '任务文件功能暂不可用';

  @override
  String get tfilesEmptyBody =>
      '此视图将列出附加到你任务上的文件。为任务附加文件的功能尚未构建，因此没有可显示的内容。你的任务及其数据不受影响。';

  @override
  String get tfilesNoResultsTitle => '没有此类型的文件';

  @override
  String tfilesNoResults(String kind) {
    return '没有任何任务附加了$kind。';
  }

  @override
  String get tfilesClearFilter => '显示所有文件';

  @override
  String tfilesFilterAll(int count) {
    return '全部（$count）';
  }

  @override
  String tfilesFilterKind(String kind, int count) {
    return '$kind（$count）';
  }

  @override
  String get tfilesPickOne => '选择一个文件即可查看其详情。';

  @override
  String tfilesRowLabel(String name, String task, String size) {
    return '$name，所属任务 $task，$size';
  }

  @override
  String get tfilesPendingBadge => '尚未到达';

  @override
  String get tfilesPendingBody => '此文件尚未到达本设备。同步完成后会显示在这里。';

  @override
  String get tfilesOpenTask => '打开任务';

  @override
  String get eisenLink => '艾森豪威尔矩阵';

  @override
  String get eisenPaletteCommand => '前往艾森豪威尔矩阵';

  @override
  String get eisenTitle => '艾森豪威尔矩阵';

  @override
  String get eisenIntro =>
      '按紧急程度和重要程度对未完成的任务分类。优先级决定重要程度，截止日期决定紧急程度，因此移动任务会改变其中一项或两项。';

  @override
  String get eisenDoNow => '立即做';

  @override
  String get eisenDoNowHint => '紧急且重要';

  @override
  String get eisenSchedule => '计划安排';

  @override
  String get eisenScheduleHint => '重要但不紧急';

  @override
  String get eisenDelegate => '委派';

  @override
  String get eisenDelegateHint => '紧急但不重要';

  @override
  String get eisenEliminate => '舍弃';

  @override
  String get eisenEliminateHint => '既不紧急也不重要';

  @override
  String get eisenProjectLabel => '项目';

  @override
  String get eisenAllProjects => '所有项目';

  @override
  String get eisenNoProjects => '没有可选项';

  @override
  String get eisenRules => '象限规则';

  @override
  String get eisenEmptyTitle => '没有需要分类的未完成任务';

  @override
  String get eisenEmptyBody => '矩阵会对你尚未完成的任务分类。添加带有优先级和截止日期的任务，它就会落入某个象限。';

  @override
  String get eisenEmptyAction => '前往任务';

  @override
  String get eisenQuadrantEmpty => '这里没有内容。';

  @override
  String eisenCountLabel(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个任务',
      zero: '没有任务',
    );
    return '$name，$_temp0';
  }

  @override
  String eisenTaskMenu(String title) {
    return '$title 的操作';
  }

  @override
  String get eisenTaskMenuLabel => '任务操作';

  @override
  String get eisenMoveTo => '移到';

  @override
  String eisenMovedTo(String title, String quadrant) {
    return '已将“$title”移到$quadrant。';
  }

  @override
  String get eisenMoveFailed => '无法保存该移动，任务已恢复原状。';

  @override
  String get eisenMoveStale => '该任务在别处发生了变化，因此未移动。请重新查看。';

  @override
  String get eisenRulesTitle => '象限规则';

  @override
  String get eisenRulesBody => '选择什么算重要、什么算紧急。任务会立即重新分类。';

  @override
  String get eisenImportantLabel => '从此级别起算重要';

  @override
  String eisenImportantOption(String priority) {
    return '$priority及以上';
  }

  @override
  String get eisenUrgentLabel => '在此时间内到期算紧急';

  @override
  String eisenUrgentOption(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days 天',
      zero: '今天或已逾期',
    );
    return '$_temp0';
  }

  @override
  String get eisenSave => '保存';

  @override
  String get eisenCancel => '取消';

  @override
  String get eisenSaving => '正在保存';

  @override
  String get eisenRulesFailed => '无法保存规则。未做任何更改。';

  @override
  String get sprintLink => '冲刺';

  @override
  String get sprintPaletteCommand => '前往冲刺';

  @override
  String get sprintTitle => '冲刺';

  @override
  String get sprintNew => '新建冲刺';

  @override
  String get sprintNewTitle => '新建冲刺';

  @override
  String get sprintEditTitle => '编辑冲刺';

  @override
  String get sprintEmptyTitle => '还没有冲刺';

  @override
  String get sprintEmptyBody =>
      '冲刺是一段短暂而固定的时间，通常为一到两周，期间有一组选定的任务需要完成。规划一个冲刺，启动它，并通过燃尽图查看进度是否正常。冲刺结束时，决定未完成的任务如何处理。';

  @override
  String get sprintPickOne => '选择一个冲刺即可查看其任务和数据。';

  @override
  String get sprintBackToList => '所有冲刺';

  @override
  String get sprintPhasesLabel => '冲刺阶段';

  @override
  String get sprintPhasePlanned => '规划中';

  @override
  String get sprintPhaseActive => '进行中';

  @override
  String get sprintPhaseCompleted => '已完成';

  @override
  String sprintTabLabel(String phase, int count) {
    return '$phase（$count）';
  }

  @override
  String get sprintTabEmptyPlanned => '没有正在规划的冲刺。创建一个即可开始选择任务。';

  @override
  String get sprintTabEmptyActive => '没有正在进行的冲刺。请启动一个已规划的冲刺。';

  @override
  String get sprintTabEmptyCompleted => '还没有已结束的冲刺。';

  @override
  String sprintDates(String start, String end) {
    return '$start 至 $end';
  }

  @override
  String sprintTileNumbers(int done, int tasks, int donePoints, int points) {
    return '$tasks 个任务中完成 $done 个，$points 点中完成 $donePoints 点';
  }

  @override
  String sprintStats(int done, int tasks, int donePoints, int points) {
    return '$tasks 个任务中已完成 $done 个，$points 个故事点中已完成 $donePoints 个。';
  }

  @override
  String sprintDaysLeft(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '还剩 $days 天',
    );
    return '$_temp0';
  }

  @override
  String sprintOverdue(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '已结束 $days 天',
    );
    return '$_temp0';
  }

  @override
  String get sprintStart => '启动冲刺';

  @override
  String get sprintComplete => '完成冲刺';

  @override
  String get sprintEdit => '编辑';

  @override
  String get sprintDelete => '删除';

  @override
  String get sprintCancel => '取消';

  @override
  String get sprintSave => '保存';

  @override
  String get sprintSaving => '正在保存冲刺';

  @override
  String get sprintSaveFailed => '无法保存冲刺。未做任何更改。';

  @override
  String get sprintWriteFailed => '无法保存该更改，已恢复原状。';

  @override
  String sprintStartBlocked(String name) {
    return '同一时间只能有一个进行中的冲刺。请先完成“$name”。';
  }

  @override
  String get sprintStartNotPlanned => '只有规划中的冲刺才能启动。';

  @override
  String sprintStarted(String name) {
    return '“$name”已启动。';
  }

  @override
  String get sprintNameLabel => '名称';

  @override
  String get sprintGoalLabel => '目标';

  @override
  String get sprintOptional => '可选';

  @override
  String get sprintStartLabel => '开始';

  @override
  String get sprintEndLabel => '结束';

  @override
  String get sprintErrorNameRequired => '请为冲刺填写名称。';

  @override
  String sprintErrorNameTooLong(int max) {
    return '最多 $max 个字符。';
  }

  @override
  String get sprintErrorDatesRequired => '请选择开始和结束日期。';

  @override
  String get sprintErrorEndBeforeStart => '冲刺不能在开始之前结束。';

  @override
  String sprintCompleteTitle(String name) {
    return '完成“$name”？';
  }

  @override
  String get sprintCompleteAllDone => '此冲刺中的每个任务都已完成。';

  @override
  String sprintCompleteUnfinished(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '有 $count 个任务未完成。要如何处理？',
    );
    return '$_temp0';
  }

  @override
  String get sprintCarryLabel => '未完成的任务';

  @override
  String get sprintCarryNext => '移到一个已规划的冲刺';

  @override
  String get sprintCarryNoNext => '没有可移入的已规划冲刺。';

  @override
  String get sprintCarryTarget => '移到';

  @override
  String get sprintNoneToPick => '没有已规划的冲刺';

  @override
  String get sprintCarryBacklog => '从冲刺中移出（回到待办池）';

  @override
  String get sprintCarryLeave => '保留在此冲刺中，保持未完成';

  @override
  String get sprintCompleteConfirm => '完成冲刺';

  @override
  String get sprintCompleteFailed => '无法完成冲刺。未做任何更改。';

  @override
  String sprintCompleted(String name) {
    return '“$name”已完成。';
  }

  @override
  String sprintDeleteTitle(String name) {
    return '删除“$name”？';
  }

  @override
  String get sprintDeleteMessage => '任务会保留；只会删除冲刺及其列表。删除后你可以立即撤销。';

  @override
  String get sprintDeleteMemberships => '从冲刺中移出的任务';

  @override
  String get sprintDeleteConfirm => '删除冲刺';

  @override
  String sprintDeleted(String name) {
    return '已删除“$name”。';
  }

  @override
  String get sprintBurndownTitle => '燃尽图';

  @override
  String get sprintVelocityTitle => '速率';

  @override
  String get sprintTasksTitle => '任务';

  @override
  String get sprintAddTasks => '添加任务';

  @override
  String get sprintTasksEmpty => '还没有任务。从你未完成的任务中添加一些。';

  @override
  String sprintTasksAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已添加 $count 个任务。',
    );
    return '$_temp0';
  }

  @override
  String sprintTaskRemoved(String title) {
    return '已将“$title”从冲刺中移除。';
  }

  @override
  String sprintRemoveTask(String title) {
    return '将 $title 从冲刺中移除';
  }

  @override
  String sprintPointsFor(String title) {
    return '$title 的故事点';
  }

  @override
  String sprintPointsOption(int points) {
    String _temp0 = intl.Intl.pluralLogic(
      points,
      locale: localeName,
      other: '$points 点',
    );
    return '$_temp0';
  }

  @override
  String get sprintVelocityEmpty => '完成一个冲刺，即可看到你在一个冲刺中能交付多少。';

  @override
  String sprintVelocityRow(String name, int done, int committed) {
    return '$name：$committed 点中完成 $done 点';
  }

  @override
  String sprintVelocityAverage(String points) {
    return '最近三个冲刺的平均值：$points 点。';
  }

  @override
  String get sprintPickTitle => '添加任务';

  @override
  String get sprintPickBody => '不在其他冲刺中的未完成任务。';

  @override
  String get sprintPickSearch => '搜索任务';

  @override
  String get sprintPickClear => '清除搜索';

  @override
  String get sprintPickEmpty => '每个未完成的任务都已在某个冲刺中。';

  @override
  String get sprintPickNoMatch => '没有匹配的任务。';

  @override
  String sprintPickRow(String title, int points) {
    return '$title（$points 点）';
  }

  @override
  String sprintPickAdd(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '添加 $count 个任务',
      zero: '添加',
    );
    return '$_temp0';
  }

  @override
  String get sprintUnitPoints => '点';

  @override
  String get sprintUnitTasks => '个任务';

  @override
  String get sprintLegendActual => '剩余';

  @override
  String get sprintLegendIdeal => '理想进度';

  @override
  String get sprintChartNone => '没有可绘制的日期。';

  @override
  String sprintChartNotStarted(int total, String unit) {
    return '冲刺尚未开始。待完成 $total $unit。';
  }

  @override
  String sprintChartSummary(int remaining, int total, String unit, int ideal) {
    return '$total $unit中还剩 $remaining；匀速推进时应剩 $ideal。';
  }

  @override
  String get ganttViewName => '时间线';

  @override
  String get ganttTitle => '路线图';

  @override
  String get ganttProjectsLink => '项目';

  @override
  String get ganttScaleLabel => '刻度';

  @override
  String ganttScaleButton(String scale) {
    return '刻度：$scale';
  }

  @override
  String get ganttScaleDay => '日';

  @override
  String get ganttScaleWeek => '周';

  @override
  String get ganttScaleMonth => '月';

  @override
  String get ganttScaleQuarter => '季度';

  @override
  String ganttQuarter(int quarter) {
    return 'Q$quarter';
  }

  @override
  String get ganttGroupBy => '分组方式';

  @override
  String ganttGroupButton(String group) {
    return '分组：$group';
  }

  @override
  String get ganttGroupNone => '不分组';

  @override
  String get ganttGroupProject => '项目';

  @override
  String get ganttGroupArea => '领域';

  @override
  String get ganttNoProject => '无项目';

  @override
  String get ganttNoArea => '无领域';

  @override
  String get ganttCriticalPath => '显示关键路径';

  @override
  String get ganttLegend => '条的颜色表示状态，填充部分表示进度，竖线表示今天。';

  @override
  String get ganttArrowsFailed => '无法加载依赖关系箭头。条形图仍然显示。';

  @override
  String ganttCycleNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '有 $count 个任务属于循环依赖。',
    );
    return '$_temp0';
  }

  @override
  String get ganttEmptyTitle => '没有带日期的任务可绘制';

  @override
  String get ganttEmptyMessage => '为任务设置开始或截止日期，它就会以条形显示在这里。';

  @override
  String ganttSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个条',
    );
    return '$_temp0';
  }

  @override
  String ganttBarLabel(String title, String start, String end) {
    return '$title，$start 至 $end';
  }

  @override
  String get ganttBarCritical => '在关键路径上';

  @override
  String ganttGroupLabel(int count, String label) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个任务',
    );
    return '$label，$_temp0';
  }

  @override
  String get ganttActionEarlier => '提前一天';

  @override
  String get ganttActionLater => '推迟一天';

  @override
  String get ganttActionLonger => '延后一天结束';

  @override
  String get ganttActionShorter => '提前一天结束';

  @override
  String get ganttReschedule => '改期';

  @override
  String ganttRescheduleTitle(String title) {
    return '为 $title 改期';
  }

  @override
  String get ganttFieldStart => '开始';

  @override
  String get ganttFieldDue => '截止';

  @override
  String get ganttFieldDate => '日期';

  @override
  String get ganttRangeError => '截止日期不能早于开始日期。';

  @override
  String get ganttSave => '保存日期';

  @override
  String get ganttOpenTask => '打开任务';

  @override
  String get ganttOpenDependencies => '依赖关系图';

  @override
  String ganttMoved(String title) {
    return '已为 $title 改期';
  }

  @override
  String ganttMovedConflict(String title, String blocker) {
    return '已为 $title 改期。它现在与其所依赖的 $blocker 重叠。';
  }

  @override
  String ganttChangedElsewhere(String title) {
    return '$title 在别处被更改。未移动任何内容。';
  }

  @override
  String get cvsZoomIn => '放大';

  @override
  String get cvsZoomOut => '缩小';

  @override
  String get cvsFit => '适应屏幕';

  @override
  String get cvsPrevious => '上一项';

  @override
  String get cvsNext => '下一项';

  @override
  String cvsZoomPercent(int percent) {
    return '$percent%';
  }

  @override
  String get cvsMinimap => '概览地图。点击以移动视图。';

  @override
  String get cvsMoveLeft => '向左移动';

  @override
  String get cvsMoveRight => '向右移动';

  @override
  String get cvsMoveUp => '向上移动';

  @override
  String get cvsMoveDown => '向下移动';

  @override
  String get cvsGrow => '放大';

  @override
  String get cvsShrink => '缩小';

  @override
  String get cvsOpen => '打开';

  @override
  String get cvsDelete => '删除';

  @override
  String get cvsLoading => '加载中';

  @override
  String get cvsRetry => '重试';

  @override
  String get mmapViewName => '思维导图';

  @override
  String get mmapCanvasLabel => '你的任务的思维导图';

  @override
  String get mmapRoot => '所有任务';

  @override
  String get mmapNoProject => '无项目';

  @override
  String get mmapEmptyTitle => '没有可绘制的内容';

  @override
  String get mmapEmptyMessage => '你添加的任务会作为分支显示在这里。';

  @override
  String get mmapErrorTitle => '思维导图未能加载';

  @override
  String mmapSummary(int nodes, int links) {
    String _temp0 = intl.Intl.pluralLogic(
      nodes,
      locale: localeName,
      other: '$nodes 个节点',
    );
    String _temp1 = intl.Intl.pluralLogic(
      links,
      locale: localeName,
      other: '$links 条连线',
    );
    return '$_temp0，$_temp1';
  }

  @override
  String mmapNodeRoot(String title) {
    return '$title，所有任务';
  }

  @override
  String mmapNodeProject(String title) {
    return '项目 $title';
  }

  @override
  String mmapNodeTask(String title) {
    return '任务 $title';
  }

  @override
  String mmapNodeItem(String title) {
    return '清单项 $title';
  }

  @override
  String mmapNodeItemDone(String title) {
    return '清单项 $title，已完成';
  }

  @override
  String mmapNodeExpanded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '显示 $count 个子项',
    );
    return '$_temp0';
  }

  @override
  String mmapNodeCollapsed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '隐藏 $count 个子项',
    );
    return '$_temp0';
  }

  @override
  String get mmapExpand => '展开';

  @override
  String get mmapCollapse => '折叠';

  @override
  String get mmapAddChild => '添加子项';

  @override
  String get mmapAddChildTitle => '在此添加任务';

  @override
  String get mmapAddChildHint => '任务名称';

  @override
  String get mmapCancel => '取消';

  @override
  String get mmapClear => '清除搜索';

  @override
  String get mmapMoveTo => '移到…';

  @override
  String mmapMoveTitle(String title) {
    return '将 $title 移到下方';
  }

  @override
  String get mmapMoveSearch => '搜索任务';

  @override
  String get mmapMoveNone => '无父级（顶层）';

  @override
  String get mmapMoveNoMatch => '没有匹配的任务。';

  @override
  String get mmapPickNodeFirst => '请先选择一个节点。';

  @override
  String get mmapPickTaskFirst => '请先选择一个任务。';

  @override
  String mmapMoved(String title) {
    return '已移动 $title';
  }

  @override
  String mmapCycleRefused(String title) {
    return '$title 不能放到那里：它会位于自己之下。';
  }

  @override
  String get mmapRelationsFailed => '无法加载父级关联。任务将不带关联显示。';

  @override
  String get mmapSaveImage => '保存为图片';

  @override
  String get mmapSaveImageTitle => '将思维导图保存为图片';

  @override
  String get mmapImageName => 'mind-map.png';

  @override
  String get mmapImageSaved => '图片已保存。';

  @override
  String get mmapImageFailed => '无法保存图片。';

  @override
  String get depgTitle => '依赖关系';

  @override
  String get depgProjectsLink => '项目';

  @override
  String depgProjectButton(String name) {
    return '项目：$name';
  }

  @override
  String get depgProjectMenu => '选择项目';

  @override
  String get depgNoProject => '无项目';

  @override
  String get depgNoTasksTitle => '这里没有任务';

  @override
  String get depgNoTasksMessage => '向此项目添加任务，然后指明哪些任务要等待其他任务。';

  @override
  String get depgEmptyTitle => '尚未定义依赖关系';

  @override
  String get depgEmptyMessage => '依赖关系表示一个任务必须等另一个任务完成后才能开始。添加一个即可查看顺序和关键路径。';

  @override
  String get depgAdd => '添加依赖关系';

  @override
  String get depgLinksFailed => '无法加载依赖关系链接。';

  @override
  String get depgCycleTitle => '循环依赖';

  @override
  String depgCycleMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '有 $count 组任务互相等待，因此无法确定顺序：',
    );
    return '$_temp0';
  }

  @override
  String get depgCritical => '显示关键路径';

  @override
  String depgCriticalSummary(int count, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个任务',
    );
    String _temp1 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days 天',
    );
    return '最长链：$_temp0，$_temp1。';
  }

  @override
  String get depgCanvasLabel => '依赖关系图';

  @override
  String get depgErrorTitle => '图未能加载';

  @override
  String depgSummary(int nodes, int links) {
    String _temp0 = intl.Intl.pluralLogic(
      nodes,
      locale: localeName,
      other: '$nodes 个任务',
    );
    String _temp1 = intl.Intl.pluralLogic(
      links,
      locale: localeName,
      other: '$links 条依赖关系',
    );
    return '$_temp0，$_temp1';
  }

  @override
  String depgNodeLabel(String title, String status) {
    return '$title，$status';
  }

  @override
  String depgNodeBlockedBy(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '等待 $count 个任务',
    );
    return '$_temp0';
  }

  @override
  String depgNodeBlocks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '阻塞 $count 个任务',
    );
    return '$_temp0';
  }

  @override
  String get depgNodeCyclic => '属于循环依赖';

  @override
  String get depgNodeCritical => '在关键路径上';

  @override
  String get depgStatusCompleted => '已完成';

  @override
  String get depgStatusInProgress => '进行中';

  @override
  String get depgStatusPending => '待处理';

  @override
  String get depgStatusNotStarted => '未开始';

  @override
  String get depgStatusOnHold => '搁置';

  @override
  String get depgStatusCancelled => '已取消';

  @override
  String get depgBlockedByHeading => '等待';

  @override
  String get depgBlocksHeading => '阻塞';

  @override
  String get depgNone => '无';

  @override
  String depgRemoveLabel(String title) {
    return '移除对 $title 的依赖';
  }

  @override
  String get depgOpenTask => '打开任务';

  @override
  String get depgPickBlocked => '哪个任务需要等待？';

  @override
  String depgPickBlocker(String title) {
    return '$title 要等待什么？';
  }

  @override
  String get depgSearch => '搜索任务';

  @override
  String get depgClearSearch => '清除搜索';

  @override
  String get depgNoMatch => '没有匹配的任务。';

  @override
  String depgAdded(String blocked, String blocker) {
    return '$blocked 现在等待 $blocker。';
  }

  @override
  String depgRemoved(String blocked, String blocker) {
    return '$blocked 不再等待 $blocker。';
  }

  @override
  String depgCycleRefused(String blocked, String blocker) {
    return '$blocked 不能等待 $blocker：$blocker 已经（直接或通过其他任务）在等待它。';
  }

  @override
  String get depgSameTask => '任务不能等待自己。';

  @override
  String get depgRefused => '无法添加该依赖关系。';

  @override
  String get wbTitle => '白板';

  @override
  String get wbUntitled => '无标题白板';

  @override
  String get wbBoardsLink => '所有白板';

  @override
  String get wbNewBoard => '新建白板';

  @override
  String get wbNewBoardTitle => '新建白板';

  @override
  String get wbBoardNameHint => '白板名称';

  @override
  String get wbCreate => '创建';

  @override
  String get wbCancel => '取消';

  @override
  String get wbSave => '保存';

  @override
  String wbEdited(String date) {
    return '编辑于 $date';
  }

  @override
  String get wbFirstTitle => '还没有白板';

  @override
  String get wbFirstMessage => '白板可以容纳便签、形状、绘图和指向你任务的卡片。创建一个，把事情想清楚。';

  @override
  String get wbGoneTitle => '此白板已不存在';

  @override
  String get wbGoneMessage => '它已被删除，可能是在另一台设备上。请返回白板列表。';

  @override
  String get wbCanvasLabel => '白板';

  @override
  String get wbEmptyTitle => '空白板';

  @override
  String get wbEmptyMessage => '用上方的按钮添加便签、形状或任务卡片。';

  @override
  String get wbErrorTitle => '白板未能加载';

  @override
  String wbSummary(int elements, int links) {
    String _temp0 = intl.Intl.pluralLogic(
      elements,
      locale: localeName,
      other: '$elements 个元素',
    );
    String _temp1 = intl.Intl.pluralLogic(
      links,
      locale: localeName,
      other: '$links 条连线',
    );
    return '$_temp0，$_temp1';
  }

  @override
  String get wbKindSticky => '便签';

  @override
  String get wbKindText => '文字';

  @override
  String get wbKindRectangle => '矩形';

  @override
  String get wbKindRounded => '圆角框';

  @override
  String get wbKindEllipse => '椭圆';

  @override
  String get wbKindDiamond => '菱形';

  @override
  String get wbKindFrame => '框架';

  @override
  String get wbKindStroke => '绘图';

  @override
  String get wbKindConnector => '连线';

  @override
  String get wbKindCard => '任务卡片';

  @override
  String get wbAddNote => '添加便签';

  @override
  String get wbAddText => '添加文字';

  @override
  String get wbAddShape => '添加形状';

  @override
  String get wbLinkTask => '关联任务';

  @override
  String get wbConnect => '连接到…';

  @override
  String get wbPenOn => '绘制';

  @override
  String get wbPenOff => '停止绘制';

  @override
  String get wbColour => '颜色';

  @override
  String get wbToneNeutral => '灰色';

  @override
  String get wbToneGreen => '绿色';

  @override
  String get wbToneYellow => '黄色';

  @override
  String get wbToneBlue => '蓝色';

  @override
  String get wbToneRed => '红色';

  @override
  String get wbFront => '置于顶层';

  @override
  String get wbBack => '置于底层';

  @override
  String get wbDuplicate => '复制';

  @override
  String get wbDelete => '删除';

  @override
  String get wbUndo => '撤销';

  @override
  String get wbRedo => '重做';

  @override
  String get wbPickFirst => '请先在白板上选择一个对象。';

  @override
  String get wbSaveImage => '保存为图片';

  @override
  String get wbSaveImageTitle => '将白板保存为图片';

  @override
  String get wbImageName => 'whiteboard.png';

  @override
  String get wbImageSaved => '图片已保存。';

  @override
  String get wbImageFailed => '无法保存图片。';

  @override
  String get wbSaving => '正在保存…';

  @override
  String get wbSaved => '刚刚已保存';

  @override
  String get wbNotSaved => '未保存。你的更改保留在这里。';

  @override
  String get wbRetry => '重试';

  @override
  String get wbSaveFailedToast => '无法保存该更改。';

  @override
  String get wbChangedElsewhere => '该内容已先在别处被更改。你的更改未被应用。';

  @override
  String get wbHistoryRefused => '已跳过该步骤：此项目之后已被更改。';

  @override
  String wbEditTitle(String kind) {
    return '编辑$kind';
  }

  @override
  String get wbTextHint => '文字内容';

  @override
  String wbConnectTitle(String from) {
    return '将 $from 连接到';
  }

  @override
  String get wbConnectNone => '白板上没有其他可连接的内容。';

  @override
  String get wbLinkTitle => '关联任务';

  @override
  String get wbSearchTasks => '搜索任务';

  @override
  String get wbClearSearch => '清除搜索';

  @override
  String get wbNoTask => '没有匹配的任务。';

  @override
  String get wbTaskGone => '找不到任务';

  @override
  String get wbMoveUndo => '移动';

  @override
  String get wbResizeUndo => '调整大小';

  @override
  String get wbEditUndo => '编辑文字';

  @override
  String get wbDuplicateUndo => '复制';

  @override
  String get wbElementsList => '元素列表';

  @override
  String get wbElementsListTitle => '此白板上的元素';

  @override
  String get wbElementsListEmpty => '此白板上还没有元素。';

  @override
  String wbElementPlace(String name, String x, String y, String w, String h) {
    return '$name，位置 $x、$y，大小 $w × $h';
  }

  @override
  String wbConnectorLine(String from, String to) {
    return '从 $from 到 $to 的连接线';
  }

  @override
  String get kgrTitle => '知识图谱';

  @override
  String get kgrNotesLink => '笔记';

  @override
  String get kgrEmptyTitle => '还没有可连接的笔记';

  @override
  String get kgrEmptyMessage => '写几篇笔记，并将它们相互链接，或链接到标签或任务。图谱会根据这些链接自动绘制。';

  @override
  String get kgrCanvasLabel => '知识图谱';

  @override
  String get kgrNothingTitle => '没有可显示的内容';

  @override
  String get kgrNothingMessage => '请重新开启笔记或任务，或显示全部内容。';

  @override
  String get kgrErrorTitle => '图谱未能加载';

  @override
  String kgrSummary(int nodes, int links, int orphans) {
    String _temp0 = intl.Intl.pluralLogic(
      nodes,
      locale: localeName,
      other: '$nodes 个节点',
    );
    String _temp1 = intl.Intl.pluralLogic(
      links,
      locale: localeName,
      other: '$links 条链接',
    );
    String _temp2 = intl.Intl.pluralLogic(
      orphans,
      locale: localeName,
      other: '$orphans 个无链接',
    );
    return '$_temp0，$_temp1，$_temp2';
  }

  @override
  String kgrNodeNote(int count, String title) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 条链接',
    );
    return '笔记 $title，$_temp0';
  }

  @override
  String kgrNodeTask(int count, String title) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 条链接',
    );
    return '任务 $title，$_temp0';
  }

  @override
  String get kgrSearchHint => '查找笔记或任务';

  @override
  String get kgrSearchClear => '清除搜索';

  @override
  String get kgrFind => '查找';

  @override
  String get kgrClusterBy => '分组方式';

  @override
  String kgrClusterButton(String cluster) {
    return '分组：$cluster';
  }

  @override
  String get kgrClusterNone => '不分组';

  @override
  String get kgrClusterTag => '标签';

  @override
  String get kgrClusterFolder => '文件夹';

  @override
  String get kgrShowNotes => '显示笔记';

  @override
  String get kgrShowTasks => '显示任务';

  @override
  String get kgrOpen => '打开';

  @override
  String get kgrNeighbours => '显示相邻节点';

  @override
  String get kgrShowAll => '显示全部';

  @override
  String get kgrPickFirst => '请先选择一篇笔记或一个任务。';

  @override
  String kgrLocalNote(int shown, int total) {
    return '显示所选节点周围 $total 个节点中的 $shown 个。';
  }

  @override
  String get kgrLegend =>
      '线条表示文字中的链接、指向任务的链接，以及共用同一标签或任务的笔记。目前拖动节点只会移动它；图谱由你的数据绘制。';

  @override
  String get anlTitle => '分析';

  @override
  String get anlSubtitle => '来自你的任务、习惯、专注时间和目标的洞察。';

  @override
  String get anlPeriodControl => '时间范围';

  @override
  String get anlPeriod7d => '7 天';

  @override
  String get anlPeriod30d => '30 天';

  @override
  String get anlPeriod90d => '90 天';

  @override
  String get anlPeriod1y => '1 年';

  @override
  String get anlPeriodCustom => '自定义';

  @override
  String anlRange(DateTime start, DateTime end) {
    final intl.DateFormat startDateFormat = intl.DateFormat.yMMMd(localeName);
    final String startString = startDateFormat.format(start);
    final intl.DateFormat endDateFormat = intl.DateFormat.yMMMd(localeName);
    final String endString = endDateFormat.format(end);

    return '$startString 至 $endString';
  }

  @override
  String anlRangeShort(DateTime start, DateTime end) {
    final intl.DateFormat startDateFormat = intl.DateFormat.MMMd(localeName);
    final String startString = startDateFormat.format(start);
    final intl.DateFormat endDateFormat = intl.DateFormat.MMMd(localeName);
    final String endString = endDateFormat.format(end);

    return '$startString 至 $endString';
  }

  @override
  String anlDate(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String anlWeekOf(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString 起的一周';
  }

  @override
  String anlMonth(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMM(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String anlMinutes(int minutes) {
    return '$minutes 分钟';
  }

  @override
  String anlHoursMinutes(int hours, int minutes) {
    return '$hours 小时 $minutes 分钟';
  }

  @override
  String anlHour(int hour) {
    return '$hour:00';
  }

  @override
  String anlCountPercent(int count, int percent) {
    return '$count（$percent%）';
  }

  @override
  String get anlCustomTitle => '自定义时间范围';

  @override
  String get anlCustomStart => '从';

  @override
  String get anlCustomEnd => '到';

  @override
  String get anlCustomApply => '应用';

  @override
  String get anlCustomCancel => '取消';

  @override
  String get anlCustomInvalid => '结束日期早于开始日期。';

  @override
  String get anlChooseCharts => '选择图表';

  @override
  String get anlChooseTitle => '要显示的图表';

  @override
  String get anlChooseBody => '关闭你不需要的图表。该选择保存在此设备上。';

  @override
  String get anlChooseShowAll => '全部显示';

  @override
  String get anlChooseDone => '完成';

  @override
  String get anlAllHiddenTitle => '所有图表都已隐藏';

  @override
  String get anlAllHiddenBody => '重新显示图表即可查看你的分析。';

  @override
  String anlChartErrorTitle(String chart) {
    return '无法加载$chart';
  }

  @override
  String get anlChartErrorBody => '其他图表不受影响。请重试。';

  @override
  String get anlNotEnoughTitle => '数据尚不足';

  @override
  String anlNotEnoughNeeds(String needs) {
    return '这需要$needs。';
  }

  @override
  String get anlShowNumbers => '显示数字';

  @override
  String get anlHideNumbers => '隐藏数字';

  @override
  String get anlScoreTitle => '效率评分';

  @override
  String anlScoreValue(int score) {
    return '满分 100，得 $score 分';
  }

  @override
  String anlScorePartCompletion(int percent) {
    return '完成率 $percent%';
  }

  @override
  String anlScorePartOnTime(int percent) {
    return '按时率 $percent%';
  }

  @override
  String anlScorePartFocus(int percent) {
    return '专注天数 $percent%';
  }

  @override
  String anlScoreUp(int points, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days 天',
    );
    return '比前 $_temp0上升 $points 分';
  }

  @override
  String anlScoreDown(int points, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days 天',
    );
    return '比前 $_temp0下降 $points 分';
  }

  @override
  String anlScoreSame(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days 天',
    );
    return '与前 $_temp0相同';
  }

  @override
  String anlScoreNoBase(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days 天',
    );
    return '前 $_temp0没有评分可比较';
  }

  @override
  String get anlNeedsScore => '本期创建或完成的任务，或专注时段';

  @override
  String anlDeltaUp(int percent, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days 天',
    );
    return '比前 $_temp0上升 $percent%';
  }

  @override
  String anlDeltaDown(int percent, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days 天',
    );
    return '比前 $_temp0下降 $percent%';
  }

  @override
  String anlDeltaSame(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days 天',
    );
    return '与前 $_temp0相同';
  }

  @override
  String anlDeltaNoBase(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days 天',
    );
    return '前 $_temp0没有数据';
  }

  @override
  String get anlFigCompleted => '已完成的任务';

  @override
  String get anlFigRate => '完成率';

  @override
  String get anlFigRateNeeds => '需要本期内创建过任务';

  @override
  String get anlFigFocus => '专注时间';

  @override
  String get anlFigHabits => '习惯坚持率';

  @override
  String get anlFigHabitsNeeds => '安排一个习惯日即可查看';

  @override
  String get anlFigStreak => '当前连续天数';

  @override
  String get anlFigNone => '暂无';

  @override
  String anlFigDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days 天',
    );
    return '$_temp0';
  }

  @override
  String anlFigLongest(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days 天',
    );
    return '最长 $_temp0';
  }

  @override
  String get anlTrendTitle => '已创建和已完成的任务';

  @override
  String get anlVelocityTitle => '每周速率';

  @override
  String get anlVelocitySubtitle => '每周完成的任务数，最近 12 周';

  @override
  String get anlStatusTitle => '按状态的任务';

  @override
  String get anlPriorityTitle => '按优先级的任务';

  @override
  String get anlTimePriorityTitle => '各优先级的耗时';

  @override
  String get anlTimePrioritySubtitle => '每个任务的平均耗时';

  @override
  String get anlEstimatesTitle => '预计时长与实际耗时';

  @override
  String get anlHeatTitle => '你在何时完成任务';

  @override
  String get anlHeatSubtitle => '按星期和一天中的小时统计完成数';

  @override
  String get anlBurndownTitle => '未完成的任务';

  @override
  String get anlBurndownSubtitle => '每天结束时未完成的任务数';

  @override
  String get anlTimeProjectTitle => '各项目的耗时';

  @override
  String get anlTimeAreaTitle => '各领域的耗时';

  @override
  String get anlFocusTitle => '专注时间';

  @override
  String get anlHabitsTitle => '习惯完成情况';

  @override
  String get anlMoodTitle => '心情与效率';

  @override
  String get anlMoodSubtitle => '每个有心情记录的日子一个点';

  @override
  String get anlGoalsTitle => '目标进度';

  @override
  String anlMonthlyTitle(String month) {
    return '月度报告：$month';
  }

  @override
  String get anlMonthlyChooserName => '月度报告';

  @override
  String get anlNeedsTrend => '在本期至少两个不同的部分中创建或完成了任务';

  @override
  String get anlNeedsVelocity => '最近 12 周内至少完成一个任务';

  @override
  String get anlNeedsStatus => '本期内至少创建、到期或完成一个任务';

  @override
  String get anlNeedsPriority => '本期内至少有一个带优先级的任务';

  @override
  String get anlNeedsTimePriority => '为带优先级的任务记录的时间';

  @override
  String get anlNeedsEstimates => '同时有预计时长和记录时间的任务';

  @override
  String get anlNeedsHeat => '至少 5 个有记录时间点的已完成任务';

  @override
  String get anlNeedsBurndown => '本期内至少有一个未完成任务';

  @override
  String get anlNeedsTimeProject => '本期内分配给项目的记录时间';

  @override
  String get anlNeedsTimeArea => '本期内分配给领域的记录时间';

  @override
  String get anlNeedsFocus => '本期内至少完成一个专注时段';

  @override
  String get anlNeedsHabits => '本期内至少有一个有安排的习惯日';

  @override
  String get anlNeedsMood => '至少 3 天有心情记录，且有专注时间或已完成任务';

  @override
  String get anlNeedsGoals => '已开始的季度中带关键结果的目标';

  @override
  String anlNeedsMonthly(String month) {
    return '$month 有一些活动';
  }

  @override
  String get anlLegendCreated => '已创建';

  @override
  String get anlLegendCompleted => '已完成';

  @override
  String get anlLegendRemaining => '未完成的任务';

  @override
  String get anlLegendIdeal => '理想进度';

  @override
  String get anlLegendOver => '比预计耗时更长';

  @override
  String get anlLegendOnTrack => '与预计大致相当';

  @override
  String get anlLegendUnder => '比预计更快';

  @override
  String get anlNoProject => '无项目';

  @override
  String get anlNoArea => '无领域';

  @override
  String get anlHabitGone => '一个已删除的习惯';

  @override
  String anlTrendSummary(int created, int completed, int rate) {
    return '创建了 $created 个任务，完成了 $completed 个。本期创建的任务中，$rate% 已完成。';
  }

  @override
  String anlTrendRow(int created, int completed) {
    return '创建 $created，完成 $completed';
  }

  @override
  String anlVelocitySummary(String average, int current) {
    return '平均每周 $average 个任务；本周目前 $current 个。';
  }

  @override
  String anlStatusSummary(int total, String breakdown) {
    return '$total 个任务：$breakdown。';
  }

  @override
  String anlTimePriorityRow(String average, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个任务',
    );
    return '平均 $average，$_temp0';
  }

  @override
  String anlEstimatesSummary(
      int total, String estimated, String spent, int accuracy) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total 个任务',
    );
    return '$_temp0有预计时长：计划 $estimated，实际 $spent，准确度 $accuracy%。';
  }

  @override
  String get anlEstimatesVariance => '实际耗时与预计的差异';

  @override
  String get anlEstimatesNoVariance => '与预计完全一致';

  @override
  String anlEstimatesOver(String time) {
    return '超出 $time';
  }

  @override
  String anlEstimatesUnder(String time) {
    return '少 $time';
  }

  @override
  String anlHeatSummary(int total, String day, String hour) {
    return '共完成 $total 个任务。$day 最多，集中在 $hour 前后。';
  }

  @override
  String anlBurndownSummary(int first, int last) {
    return '在此期间，未完成任务数从 $first 变为 $last。';
  }

  @override
  String anlBurndownRow(int remaining, int ideal) {
    return '未完成 $remaining，理想值 $ideal';
  }

  @override
  String anlFocusSummary(String total, int sessions, int days, String average) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days 天',
    );
    String _temp1 = intl.Intl.pluralLogic(
      sessions,
      locale: localeName,
      other: '$sessions 个时段',
    );
    return '$_temp0内专注 $total，共 $_temp1，平均每个时段 $average。';
  }

  @override
  String get anlFocusTotal => '专注总时长';

  @override
  String get anlFocusSessions => '时段';

  @override
  String get anlFocusActiveDays => '专注天数';

  @override
  String get anlFocusAverageDay => '有专注当天的平均值';

  @override
  String get anlFocusBestDay => '最佳一天';

  @override
  String get anlFocusBestWeekday => '最佳星期';

  @override
  String anlHabitRow(int percent, int done, int eligible) {
    return '$percent%（$eligible 中完成 $done）';
  }

  @override
  String anlHabitsSummary(int percent, int done, int eligible) {
    return '已完成有安排的习惯日的 $percent%：$eligible 中完成 $done。跳过的日子不计入。';
  }

  @override
  String get anlMoodStrongPositive => '心情与效率同步显著上升';

  @override
  String get anlMoodModeratePositive => '心情与效率倾向于同步上升';

  @override
  String get anlMoodWeak => '心情与效率关联不大';

  @override
  String get anlMoodModerateNegative => '心情较低的日子效率往往更高';

  @override
  String get anlMoodStrongNegative => '心情较低的日子效率明显更高';

  @override
  String anlMoodSummary(String strength, String r, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days 天',
    );
    return '$strength（相关系数 $r），基于 $_temp0。';
  }

  @override
  String anlMoodRow(int mood, int productivity, String focus, int tasks) {
    String _temp0 = intl.Intl.pluralLogic(
      tasks,
      locale: localeName,
      other: '$tasks 个任务',
    );
    return '心情 $mood，得分 $productivity（专注 $focus，$_temp0）';
  }

  @override
  String get anlGoalOnTrack => '进度正常';

  @override
  String get anlGoalBehind => '落后';

  @override
  String anlGoalRow(int percent, String state) {
    return '$percent%，$state';
  }

  @override
  String anlGoalDetail(int progress, int time, int projected, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days 天',
    );
    return '已完成 $progress%，已用时间 $time%，预计达到 $projected%，还剩 $_temp0';
  }

  @override
  String get anlMonthlyCreated => '创建的任务';

  @override
  String get anlMonthlyCompleted => '完成的任务';

  @override
  String get anlMonthlyFocus => '专注';

  @override
  String anlMonthlyFocusValue(String time, int sessions) {
    String _temp0 = intl.Intl.pluralLogic(
      sessions,
      locale: localeName,
      other: '$sessions 个时段',
    );
    return '$time，$_temp0';
  }

  @override
  String get anlMonthlyMood => '平均心情';

  @override
  String anlMonthlyMoodValue(String average, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days 天',
    );
    return '$_temp0平均 $average';
  }

  @override
  String get anlMonthlyHabits => '完成的习惯';

  @override
  String anlMonthlyCategory(String category) {
    return '分类：$category';
  }

  @override
  String anlMonthlySummary(int completed, int created) {
    return '完成了 $completed 个任务，创建了 $created 个。';
  }

  @override
  String anlSpokenFigure(String label, String value) {
    return '$label：$value';
  }

  @override
  String anlSpokenFigureNote(String label, String value, String note) {
    return '$label：$value。$note';
  }

  @override
  String anlSpokenScore(
      String title, String score, String parts, String compare) {
    return '$title：$score。$parts。$compare';
  }

  @override
  String get anlActivityLink => '活动日志';

  @override
  String get anlPaletteCommand => '分析';

  @override
  String get actlogTitle => '活动日志';

  @override
  String get actlogSubtitle => '你在此设备上创建、完成、更改、删除和恢复的内容。';

  @override
  String get actlogCreated => '创建';

  @override
  String get actlogCompleted => '完成';

  @override
  String get actlogUpdated => '更新';

  @override
  String get actlogDeleted => '删除';

  @override
  String get actlogRestored => '恢复';

  @override
  String get actlogTypeTask => '任务';

  @override
  String get actlogTypeHabit => '习惯';

  @override
  String get actlogTypeProject => '项目';

  @override
  String get actlogTypeSprint => '冲刺';

  @override
  String get actlogTypeOther => '项目';

  @override
  String get actlogRangeLabel => '回溯范围';

  @override
  String get actlogRange7 => '7 天';

  @override
  String get actlogRange30 => '30 天';

  @override
  String get actlogRange90 => '90 天';

  @override
  String get actlogRangeAll => '全部';

  @override
  String get actlogSearchHint => '按名称搜索';

  @override
  String get actlogSearchClear => '清除搜索';

  @override
  String actlogChipCount(String label, int count) {
    return '$label（$count）';
  }

  @override
  String actlogTotal(int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total 条记录',
      zero: '没有记录',
    );
    return '$_temp0';
  }

  @override
  String get actlogEmptyTitle => '没有记录到活动';

  @override
  String get actlogEmptyBody => '当你创建、完成、更改或删除任务时，这里会出现一行记录。';

  @override
  String get actlogEmptyAction => '前往任务';

  @override
  String get actlogNoMatchTitle => '没有匹配的记录';

  @override
  String get actlogNoMatchBody => '更改筛选条件或搜索词以查看更多。';

  @override
  String get actlogClearFilters => '清除筛选';

  @override
  String actlogTruncated(int limit) {
    return '显示最新的 $limit 条记录。请选择更短的范围以查看其余内容。';
  }

  @override
  String get actlogToday => '今天';

  @override
  String get actlogYesterday => '昨天';

  @override
  String actlogDay(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String actlogDayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 条记录',
    );
    return '$_temp0';
  }

  @override
  String actlogRow(String action, String type) {
    return '$action · $type';
  }

  @override
  String actlogTime(DateTime time) {
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return '$timeString';
  }

  @override
  String get actlogUntitled => '无标题';

  @override
  String get actlogGone => '已不存在';

  @override
  String actlogSpoken(String action, String type, String name, String time) {
    return '$action$type $name，$time';
  }

  @override
  String actlogSpokenGone(
      String action, String type, String name, String time) {
    return '$action$type $name，$time。已不存在。';
  }

  @override
  String get actlogClearOld => '清除旧记录';

  @override
  String get actlogClearTitle => '清除旧记录';

  @override
  String get actlogClearBody => '从日志中移除记录。它们提到的任务、习惯和项目不受影响。此操作无法撤销。';

  @override
  String get actlogClearAge => '早于';

  @override
  String actlogClearDays(int days) {
    return '$days 天';
  }

  @override
  String actlogClearCount(int count, DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '将移除 $dateString 之前的 $count 条记录。',
      zero: '没有早于 $dateString 的记录。',
    );
    return '$_temp0';
  }

  @override
  String get actlogClearNothing => '没有那么早的记录。';

  @override
  String get actlogClearCancel => '取消';

  @override
  String get actlogClearConfirm => '清除记录';

  @override
  String actlogCleared(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已清除 $count 条记录。',
    );
    return '$_temp0';
  }

  @override
  String get actlogPaletteCommand => '活动日志';

  @override
  String get autoTitle => '自动化';

  @override
  String get autoSubtitle => '代你处理任务的规则，以及按计划触发的提醒。';

  @override
  String get autoPaletteCommand => '自动化';

  @override
  String get autoTabsLabel => '自动化分区';

  @override
  String get autoTabRules => '规则';

  @override
  String get autoTabScheduled => '定时';

  @override
  String get autoTabLogs => '运行日志';

  @override
  String get autoCancel => '取消';

  @override
  String get autoSave => '保存';

  @override
  String get autoSaving => '正在保存';

  @override
  String get autoNoOptions => '无选项';

  @override
  String get autoUnnamed => '未命名规则';

  @override
  String get autoSampleTask => '示例任务';

  @override
  String get autoNotifyDefaultBody => '一条自动化规则已运行。';

  @override
  String get autoTrigStatus => '任务状态发生变化';

  @override
  String get autoTrigDue => '到达截止日期';

  @override
  String get autoTrigDaysBefore => '截止日期前几天';

  @override
  String get autoTrigTime => '每天的某个时间';

  @override
  String get autoTrigCompleted => '任务完成';

  @override
  String get autoTrigCreated => '任务创建';

  @override
  String get autoActKindPriority => '更改优先级';

  @override
  String get autoActKindStatus => '更改状态';

  @override
  String get autoActKindTag => '添加标签';

  @override
  String get autoActKindNotify => '发送通知';

  @override
  String get autoActKindCreate => '创建任务';

  @override
  String get autoActKindSection => '移到某个分区';

  @override
  String get autoActKindArchive => '归档任务';

  @override
  String get autoFieldPriority => '优先级';

  @override
  String get autoFieldStatus => '状态';

  @override
  String get autoFieldCategory => '分类';

  @override
  String get autoFieldTags => '标签';

  @override
  String get autoFieldDue => '截止日期';

  @override
  String get autoFieldProject => '项目';

  @override
  String get autoFieldSection => '分区';

  @override
  String get autoFieldAssignee => '负责人';

  @override
  String get autoOpIs => '是';

  @override
  String get autoOpIsNot => '不是';

  @override
  String get autoOpContains => '包含';

  @override
  String get autoOpBefore => '早于';

  @override
  String get autoOpAfter => '晚于';

  @override
  String get autoOpEmpty => '为空';

  @override
  String get autoOpNotEmpty => '已设置';

  @override
  String get autoAnyStatus => '任意状态';

  @override
  String get autoDaysEvery => '每天';

  @override
  String get autoDaysWeekdays => '每个工作日';

  @override
  String get autoDaysWeekend => '每个周末';

  @override
  String autoDaysList(String days) {
    return '每 $days';
  }

  @override
  String get autoSumStatusAny => '当任务状态变化时';

  @override
  String autoSumStatusFrom(String from) {
    return '当任务状态从 $from 变化时';
  }

  @override
  String autoSumStatusTo(String to) {
    return '当任务状态变为 $to 时';
  }

  @override
  String autoSumStatusFromTo(String from, String to) {
    return '当任务状态从 $from 变为 $to 时';
  }

  @override
  String get autoSumDue => '当任务到达截止日期时';

  @override
  String autoSumDaysBefore(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days 天',
    );
    return '当任务在 $_temp0后到期时';
  }

  @override
  String autoSumTime(String days, String time) {
    return '$days $time';
  }

  @override
  String get autoSumCompleted => '当任务完成时';

  @override
  String get autoSumCreated => '当任务创建时';

  @override
  String autoCondIs(String field, String value) {
    return '$field为$value';
  }

  @override
  String autoCondIsNot(String field, String value) {
    return '$field不是$value';
  }

  @override
  String autoCondContains(String field, String value) {
    return '$field包含$value';
  }

  @override
  String autoCondBefore(String field, String value) {
    return '$field早于$value';
  }

  @override
  String autoCondAfter(String field, String value) {
    return '$field晚于$value';
  }

  @override
  String autoCondEmpty(String field) {
    return '$field为空';
  }

  @override
  String autoCondSet(String field) {
    return '$field已设置';
  }

  @override
  String autoCondTagsInclude(String value) {
    return '标签包含$value';
  }

  @override
  String get autoCondNoTags => '没有标签';

  @override
  String get autoCondHasTags => '有标签';

  @override
  String get autoValToday => '今天';

  @override
  String autoValInDays(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n 天后',
    );
    return '$_temp0';
  }

  @override
  String autoValDaysAgo(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n 天前',
    );
    return '$_temp0';
  }

  @override
  String autoActPriority(String value) {
    return '将优先级设为$value';
  }

  @override
  String autoActStatus(String value) {
    return '将状态设为$value';
  }

  @override
  String autoActTag(String tag) {
    return '添加标签“$tag”';
  }

  @override
  String get autoActNotify => '发送通知';

  @override
  String autoActNotifyMessage(String message) {
    return '发送内容为“$message”的通知';
  }

  @override
  String autoActCreate(String title) {
    return '创建任务“$title”';
  }

  @override
  String autoActCreateDue(String title, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days 天',
    );
    return '创建任务“$title”，$_temp0后到期';
  }

  @override
  String get autoActSection => '将其移到某个分区';

  @override
  String get autoActArchive => '将其归档';

  @override
  String get autoNoActionYet => '（尚无操作）';

  @override
  String autoSumRule(String trigger, String actions) {
    return '$trigger，则$actions。';
  }

  @override
  String autoSumRuleIf(String trigger, String conditions, String actions) {
    return '$trigger，如果$conditions，则$actions。';
  }

  @override
  String get autoAndJoin => '，并';

  @override
  String autoJoinLast(String head, String last) {
    return '$head，并$last';
  }

  @override
  String get autoIssueNameEmpty => '请为规则填写名称。';

  @override
  String autoIssueNameLong(int max) {
    return '名称最多 $max 个字符。';
  }

  @override
  String get autoIssueNoActions => '请至少添加一个操作。';

  @override
  String autoIssueTooManyActions(int max) {
    return '一条规则最多可有 $max 个操作。';
  }

  @override
  String autoIssueTooManyConditions(int max) {
    return '一条规则最多可有 $max 个条件。';
  }

  @override
  String get autoIssueDays => '请选择 1 到 365 之间的天数。';

  @override
  String get autoIssueTime => '请选择一天中的时间。';

  @override
  String get autoIssueWeekday => '星期范围为周一至周日。';

  @override
  String get autoIssueSameStatus => '起始状态和目标状态相同，因此永远不会变化。';

  @override
  String get autoIssueTimeNeedsTask =>
      '“每天的某个时间”没有对应的任务，因此无法更改任务。请使用“创建任务”或“发送通知”。';

  @override
  String get autoIssueTimeConditions => '“每天的某个时间”没有可检查的任务，因此不能设置条件。';

  @override
  String get autoIssueOpNotAllowed => '某个条件使用了不适用于其字段的比较方式。';

  @override
  String get autoIssueValueMissing => '请为条件输入一个值。';

  @override
  String get autoIssueValueInvalid => '某个条件的值对其字段无效。';

  @override
  String get autoIssueActionParam => '某个操作缺少所需内容：标签或标题。';

  @override
  String get autoIssueDuplicate => '同一个操作出现了两次。';

  @override
  String get autoIssueConflict => '两个操作把同一字段设为不同的值。以最后一个为准。';

  @override
  String get autoLoopSelfShort => '此规则可能触发它自己。';

  @override
  String get autoLoopCycleShort => '此规则可能触发其他规则，而这些规则又会再次触发它。';

  @override
  String get autoLoopTitle => '此规则可能形成循环';

  @override
  String autoLoopSelf(String name) {
    return '“$name”可能触发它自己：它的操作会引发启动它的事件。它会运行一次，第二次会被停止，但它很可能并不符合你的本意。';
  }

  @override
  String autoLoopCycle(String names) {
    return '这些规则可能互相触发形成循环：$names。每条规则只运行一次，链条随后被停止，但结果取决于哪一条先运行。';
  }

  @override
  String get autoLoopAck => '我了解此规则可能触发它自己，仍要保存';

  @override
  String get autoNeedAck => '请勾选“我了解循环警告”后再保存。';

  @override
  String get autoSkipDisabled => '该规则已关闭。';

  @override
  String get autoSkipConditions => '该任务不满足条件。';

  @override
  String get autoSkipDepth => '已停止：规则已连续三次互相触发。';

  @override
  String get autoSkipChain => '已停止：此规则已在这条链中运行过，这正是循环的特征。';

  @override
  String get autoSkipEvent => '此规则已针对该事件运行过。';

  @override
  String get autoSkipRuleRate => '此规则在短时间内运行过于频繁。';

  @override
  String get autoSkipRate => '规则在短时间内运行过于频繁。';

  @override
  String get autoSkipNoTask => '该事件没有可供规则处理的任务。';

  @override
  String get autoHealthUnknown => '尚未运行';

  @override
  String get autoHealthHealthy => '正常';

  @override
  String get autoHealthDegraded => '最近有部分运行失败';

  @override
  String get autoHealthFailing => '失败';

  @override
  String autoHealthLine(String health) {
    return '状态：$health';
  }

  @override
  String get autoStatusSuccess => '成功';

  @override
  String get autoStatusFailed => '失败';

  @override
  String get autoNewRule => '新建规则';

  @override
  String get autoEmptyTitle => '还没有规则';

  @override
  String get autoEmptyBody =>
      '规则会留意你任务中的某些情况并自动处理，省去你的操作。例如，为每个已完成的任务打上标签，或在任务到期前一天提高它的优先级。';

  @override
  String get autoEmptyExamples => '从示例开始';

  @override
  String autoRulesCounts(int active, int failures) {
    String _temp0 = intl.Intl.pluralLogic(
      active,
      locale: localeName,
      other: '$active 条规则已开启',
    );
    String _temp1 = intl.Intl.pluralLogic(
      failures,
      locale: localeName,
      other: '最近 7 天有 $failures 次失败',
      zero: '最近 7 天无失败',
    );
    return '$_temp0，$_temp1';
  }

  @override
  String autoFailingTitle(String name) {
    return '“$name”持续失败';
  }

  @override
  String get autoFailingBody => '它最近三次运行都失败了。请查看运行日志了解原因，然后修复或关闭该规则。';

  @override
  String get autoViewLogs => '查看日志';

  @override
  String get autoColRule => '规则';

  @override
  String get autoColRuns => '运行次数';

  @override
  String get autoColLastRun => '上次运行';

  @override
  String get autoColHealth => '状态';

  @override
  String get autoNeverRan => '从未运行';

  @override
  String autoLastRun(DateTime date, DateTime time, String status) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return '$dateString $timeString，$status';
  }

  @override
  String autoRunsLine(int count, String last) {
    return '运行次数：$count。上次运行：$last';
  }

  @override
  String autoTestRule(String name) {
    return '测试 $name';
  }

  @override
  String autoEditRule(String name) {
    return '编辑 $name';
  }

  @override
  String autoDuplicateRule(String name) {
    return '复制 $name';
  }

  @override
  String autoMoveUp(String name) {
    return '上移 $name';
  }

  @override
  String autoMoveDown(String name) {
    return '下移 $name';
  }

  @override
  String autoLogsOf(String name) {
    return '$name 的运行日志';
  }

  @override
  String autoDeleteRule(String name) {
    return '删除 $name';
  }

  @override
  String autoDeleteTitle(String name) {
    return '删除“$name”？';
  }

  @override
  String get autoDeleteBody => '该规则将停止运行。它的运行日志会保留。短时间内你可以撤销。';

  @override
  String get autoDeleteConfirm => '删除';

  @override
  String autoDeleted(String name) {
    return '已删除“$name”。';
  }

  @override
  String autoDuplicated(String name) {
    return '已复制“$name”。副本在你开启之前处于关闭状态。';
  }

  @override
  String get autoBuilderTitleNew => '新建规则';

  @override
  String get autoBuilderTitleEdit => '编辑规则';

  @override
  String get autoBuilderSubtitle => '选择什么启动规则、什么必须成立，以及会发生什么。';

  @override
  String get autoBuilderGoneTitle => '此规则已不存在';

  @override
  String get autoBuilderGoneBody => '它已被删除，可能是在另一台设备上。';

  @override
  String get autoBuilderBack => '返回自动化';

  @override
  String get autoName => '规则名称';

  @override
  String get autoNameHint => '例如：为已完成的任务打标签';

  @override
  String get autoEnabled => '已启用';

  @override
  String get autoSecTrigger => '触发器';

  @override
  String get autoSecTriggerHint => '选择由什么事件启动此规则。';

  @override
  String get autoSecConditions => '条件';

  @override
  String get autoSecConditionsHint => '仅在这些条件成立时运行。可选。';

  @override
  String get autoSecActions => '操作';

  @override
  String get autoSecActionsHint => '选择会发生什么。';

  @override
  String get autoSecReview => '检查';

  @override
  String autoStepLabel(int step, int total, String name) {
    return '第 $step/$total 步：$name';
  }

  @override
  String get autoStepBack => '返回';

  @override
  String get autoStepNext => '下一步';

  @override
  String get autoTriggerEvent => '事件';

  @override
  String get autoTrigFrom => '起始状态';

  @override
  String get autoTrigTo => '目标状态';

  @override
  String get autoTrigDays => '截止日期前的天数';

  @override
  String get autoTrigAt => '时间';

  @override
  String get autoTrigOnDays => '在这些日子';

  @override
  String get autoTrigDaysHint => '不选日期表示每天。';

  @override
  String get autoTrigDueNote => '在任务截止日期当天运行，仅针对仍未完成的任务。';

  @override
  String get autoTrigCompletedNote => '在任务被标记为完成时运行，无论它在哪里创建。';

  @override
  String get autoTrigCreatedNote => '在此设备上创建任务时运行。';

  @override
  String get autoCondNone => '没有条件：规则会对触发器找到的每个任务运行。';

  @override
  String get autoCondTimeNote => '“每天的某个时间”没有可检查的任务，因此不能设置条件。';

  @override
  String get autoCondAdd => '添加条件';

  @override
  String get autoCondAnd => '且';

  @override
  String get autoCondField => '字段';

  @override
  String get autoCondOperator => '比较方式';

  @override
  String get autoCondValue => '值';

  @override
  String get autoCondRemove => '移除此条件';

  @override
  String get autoChooseProject => '选择项目';

  @override
  String get autoNoProjects => '还没有项目';

  @override
  String get autoValAheadOption => '几天后';

  @override
  String get autoValBehindOption => '几天前';

  @override
  String get autoValDateOption => '在某个日期';

  @override
  String get autoValDays => '天数';

  @override
  String get autoActAdd => '添加操作';

  @override
  String get autoActKind => '操作';

  @override
  String get autoActRemove => '移除此操作';

  @override
  String get autoActNoSections => '无法移到分区：此版本没有分区。';

  @override
  String get autoActNeedsTask => '“每天的某个时间”没有可更改的任务。';

  @override
  String get autoParamPriority => '优先级';

  @override
  String get autoParamStatus => '状态';

  @override
  String get autoParamTag => '标签';

  @override
  String get autoParamMessage => '消息';

  @override
  String get autoParamMessageHint => '通知的内容';

  @override
  String get autoParamTitle => '新任务的标题';

  @override
  String get autoParamDueIn => '几天后到期';

  @override
  String get autoParamDueInHint => '留空表示无截止日期。';

  @override
  String get autoSummaryTitle => '规则摘要';

  @override
  String get autoTestCardTitle => '测试和验证';

  @override
  String get autoTestCardBody => '查看规则会处理多少个任务，以及它对一个示例事件会做什么。不会更改任何内容。';

  @override
  String autoPreviewCount(int matching, int considered) {
    String _temp0 = intl.Intl.pluralLogic(
      considered,
      locale: localeName,
      other: ' $considered 个任务',
    );
    return '目前有$_temp0符合触发器；规则会处理其中的 $matching 个。';
  }

  @override
  String get autoPreviewTime => '“每天的某个时间”没有任务，因此没有可统计的内容。';

  @override
  String get autoTestButton => '测试规则';

  @override
  String get autoTestNeedsValid => '请先修复规则中的问题。';

  @override
  String autoSaved(String name) {
    return '已保存“$name”。';
  }

  @override
  String get autoSaveFailed => '无法保存规则。';

  @override
  String get autoRecentRuns => '最近运行';

  @override
  String get autoRecentNone => '此规则尚未运行。';

  @override
  String get autoTestTitle => '测试结果';

  @override
  String get autoTestClose => '关闭';

  @override
  String autoTestEvent(String trigger, String title) {
    return '测试事件：$trigger，针对任务“$title”。';
  }

  @override
  String autoTestEventTime(String trigger, String day) {
    return '测试事件：$trigger$day。';
  }

  @override
  String autoTestOnDay(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '（$dateString）';
  }

  @override
  String get autoTestSynthetic => '你没有任务，因此使用了一个虚构的示例任务。';

  @override
  String autoTestWouldRun(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '此事件将运行 $count 个操作。',
    );
    return '$_temp0';
  }

  @override
  String get autoTestWouldNotRun => '此规则不会因该事件而运行。';

  @override
  String get autoTestThisRule => '此规则';

  @override
  String get autoTestChanged => '将更改任务';

  @override
  String get autoTestNoChange => '无需更改';

  @override
  String autoTestNotify(String text) {
    return '将通知：$text';
  }

  @override
  String get autoTestNotifyDefault => '将通知';

  @override
  String autoTestCreated(String title) {
    return '将创建“$title”';
  }

  @override
  String get autoTestAlreadyCreated => '已创建过';

  @override
  String get autoTestLoopGuard => '部分规则已被停止以防止循环：它们已在这条链中运行过。';

  @override
  String get autoTestTruncated => '测试提前停止，因为规则链太长。';

  @override
  String get autoTestNothingWritten => '没有任何内容被更改或发送。';

  @override
  String get autoLogDryRun => '测试运行';

  @override
  String get autoLogNothing => '无需更改。';

  @override
  String get autoLogAlready => '已创建过。';

  @override
  String get autoLogArchived => '已归档任务。';

  @override
  String get autoLogNotifyOff => 'TaskFlow 的通知已关闭，因此未显示通知。';

  @override
  String get autoLogNoSections => '此版本不支持移到分区。';

  @override
  String autoLogNotified(String text) {
    return '已通知：$text';
  }

  @override
  String autoLogTagged(String tag) {
    return '已添加标签“$tag”。';
  }

  @override
  String autoLogCreated(String title) {
    return '已创建任务“$title”。';
  }

  @override
  String autoLogPriority(String value) {
    return '优先级已设为$value。';
  }

  @override
  String autoLogStatus(String value) {
    return '状态已设为$value。';
  }

  @override
  String get autoLogFailed => '无法运行该操作。';

  @override
  String get autoPrimaryTitle => '定时触发器和定时规则的运行位置';

  @override
  String get autoPrimaryToggle => '在此设备上运行';

  @override
  String get autoPrimaryOn =>
      '这是自动化设备：TaskFlow 打开期间，它会运行带时间的规则、到期日规则和定时触发器。你的设备中只应有一台这样做。';

  @override
  String get autoPrimaryOff => '另一台设备运行带时间的规则和定时触发器。它们不会在这里触发。';

  @override
  String get autoOpenOnlyNote => '它们只在该设备上打开 TaskFlow 时才会触发。';

  @override
  String get autoNotifyOffTitle => '通知已关闭';

  @override
  String get autoNotifyOffBody => '在允许 TaskFlow 发送通知之前，触发器和通知操作无法显示任何内容。';

  @override
  String get autoNotifyOffAction => '通知设置';

  @override
  String get autoSchedNew => '新建定时触发器';

  @override
  String get autoSchedEmptyTitle => '没有定时触发器';

  @override
  String get autoSchedEmptyBody =>
      '定时触发器会在你选择的时间显示一条消息，可以每天或在你选定的日子触发。例如，工作日 17:00 的回顾提醒。';

  @override
  String autoSchedWhen(String frequency, String time) {
    return '$frequency $time';
  }

  @override
  String get autoSchedNeverFired => '尚未在此设备上触发';

  @override
  String autoSchedLastFired(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '上次在此设备上触发：$dateString';
  }

  @override
  String get autoSchedNotHere => '不会在此设备上触发：由另一台设备运行定时触发器。';

  @override
  String get autoSchedNoPermission => '无法显示其消息：TaskFlow 的通知已关闭。';

  @override
  String autoSchedTest(String name) {
    return '立即测试 $name';
  }

  @override
  String autoSchedEdit(String name) {
    return '编辑 $name';
  }

  @override
  String autoSchedDelete(String name) {
    return '删除 $name';
  }

  @override
  String autoSchedDeleteTitle(String name) {
    return '删除“$name”？';
  }

  @override
  String get autoSchedDeleteBody => '它将停止触发。短时间内你可以撤销。';

  @override
  String autoSchedDeleted(String name) {
    return '已删除“$name”。';
  }

  @override
  String get autoSchedTested => '测试通知已发送。';

  @override
  String get autoSchedTestFailed => '无法发送通知。';

  @override
  String get autoSchedFormNew => '新建定时触发器';

  @override
  String get autoSchedFormEdit => '编辑定时触发器';

  @override
  String get autoSchedTime => '时间';

  @override
  String get autoSchedFrequency => '重复';

  @override
  String get autoSchedChosen => '在选定的日子';

  @override
  String get autoSchedMessage => '消息';

  @override
  String get autoSchedMessageHint => '通知的内容';

  @override
  String get autoSchedNameRequired => '请为触发器填写名称。';

  @override
  String get autoSchedDaysRequired => '请至少选择一天。';

  @override
  String get autoLogsRule => '规则';

  @override
  String get autoLogsAllRules => '所有规则';

  @override
  String get autoLogsStatus => '结果';

  @override
  String get autoLogsAll => '全部';

  @override
  String get autoLogsClear => '清除旧记录';

  @override
  String get autoLogsExport => '导出日志';

  @override
  String get autoLogsExportName => 'automation-log.csv';

  @override
  String get autoLogsExportNothing => '没有可导出的内容。';

  @override
  String autoLogsExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已导出 $count 条记录。',
    );
    return '$_temp0';
  }

  @override
  String get autoLogsExportFailed => '无法导出日志。';

  @override
  String get autoLogsEmptyTitle => '还没有自动化运行过';

  @override
  String get autoLogsEmptyBody => '规则运行时，它所做的事会列在这里。';

  @override
  String get autoLogsNoMatchTitle => '没有匹配的记录';

  @override
  String get autoLogsNoMatchBody => '更改规则或结果以查看更多。';

  @override
  String get autoLogsClearFilters => '清除筛选';

  @override
  String autoLogsTruncated(int shown, int total) {
    return '显示最新的 $shown/$total 条记录。选择一条规则可减少显示数量。';
  }

  @override
  String autoLogTask(String title) {
    return '任务：$title';
  }

  @override
  String get autoLogTaskGone => '该任务已不存在';

  @override
  String autoLogTime(DateTime date, DateTime time) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return '$dateString $timeString';
  }

  @override
  String get autoLogsClearTitle => '清除旧记录';

  @override
  String get autoLogsClearBody =>
      '从运行日志中移除较早的记录。最近一周的记录始终保留，因为规则会读取最近的运行记录以避免重复运行。此操作无法撤销。';

  @override
  String get autoLogsClearAge => '早于';

  @override
  String autoLogsClearDays(int days) {
    return '$days 天';
  }

  @override
  String autoLogsClearCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '将移除 $count 条记录。',
      zero: '没有那么早的记录。',
    );
    return '$_temp0';
  }

  @override
  String get autoLogsClearNothing => '没有那么早的记录。';

  @override
  String get autoLogsClearConfirm => '清除记录';

  @override
  String autoLogsCleared(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已清除 $count 条记录。',
    );
    return '$_temp0';
  }

  @override
  String get autoCsvTime => '时间';

  @override
  String get autoCsvRule => '规则';

  @override
  String get autoCsvStatus => '结果';

  @override
  String get autoCsvMessage => '发生了什么';

  @override
  String get autoCsvTask => '任务 ID';

  @override
  String get autoTplTagDoneTitle => '为已完成的任务打标签';

  @override
  String get autoTplTagDoneBody => '当任务完成时，为它添加一个标签。';

  @override
  String get autoTplTagDoneTag => '已完成';

  @override
  String get autoTplDueTitle => '前一天提高优先级';

  @override
  String get autoTplDueBody => '任务到期前一天，将其设为最高优先级。';

  @override
  String get autoTplReviewTitle => '回顾提醒';

  @override
  String get autoTplReviewBody => '工作日 17:00，提醒我回顾这一天。';

  @override
  String get autoTplReviewMessage => '回顾你的一天';

  @override
  String get autoTplFollowTitle => '完成后跟进';

  @override
  String get autoTplFollowBody => '当任务完成时，创建一个一周后到期的跟进任务。';

  @override
  String get autoTplFollowTask => '跟进';

  @override
  String get dashwCustomise => '自定义';

  @override
  String get dashwDone => '完成';

  @override
  String get dashwEditHint => '整理“今天”页面上的小组件。隐藏的小组件会保留在这里，方便你再次显示。';

  @override
  String get dashwNothingTitle => '所有小组件都已隐藏';

  @override
  String get dashwNothingBody => '选择“自定义”可重新显示它们或添加新的。';

  @override
  String get dashwAdd => '添加小组件';

  @override
  String get dashwAddTitle => '添加小组件';

  @override
  String dashwAddNamed(String name) {
    return '添加 $name';
  }

  @override
  String get dashwPanelClose => '关闭';

  @override
  String get dashwPanelResize => '调整面板大小';

  @override
  String get dashwKindQuickAdd => '快速添加';

  @override
  String get dashwKindRoutine => '例程';

  @override
  String get dashwKindTasks => '到期任务';

  @override
  String get dashwKindRituals => '每日仪式';

  @override
  String get dashwKindNumber => '数字';

  @override
  String get dashwKindProgress => '进度';

  @override
  String get dashwKindCountdown => '倒计时';

  @override
  String get dashwKindNote => '笔记';

  @override
  String get dashwKindUrl => '链接';

  @override
  String get dashwKindFocus => '今日专注';

  @override
  String get dashwDescQuickAdd => '一个输入框，用于添加今天到期的任务。';

  @override
  String get dashwDescRoutine => '今天的例程项目及其打钩状态。';

  @override
  String get dashwDescTasks => '逾期任务、今天到期的任务和重复任务。';

  @override
  String get dashwDescRituals => '晨间、晚间和每周仪式的链接。';

  @override
  String get dashwDescNumber => '一个数字：未完成、已逾期、今天到期或今天完成。';

  @override
  String get dashwDescProgress => '今天的工作完成了多少，以条形或环形显示。';

  @override
  String get dashwDescCountdown => '距离你选定日期还剩的天数。';

  @override
  String get dashwDescNote => '一条留在“今天”页面上的简短笔记。';

  @override
  String get dashwDescUrl => '一张链接卡片，可在应用外打开网址。';

  @override
  String get dashwDescFocus => '今天到目前为止的专注分钟数，与你的目标对比。';

  @override
  String dashwMoveUp(String name) {
    return '上移 $name';
  }

  @override
  String dashwMoveDown(String name) {
    return '下移 $name';
  }

  @override
  String dashwConfigure(String name) {
    return '$name 的设置';
  }

  @override
  String dashwSizeOf(String name) {
    return '$name 的大小';
  }

  @override
  String get dashwSizeSmall => '小';

  @override
  String get dashwSizeMedium => '中';

  @override
  String get dashwSizeLarge => '大';

  @override
  String get dashwHide => '隐藏';

  @override
  String get dashwShow => '显示';

  @override
  String get dashwRemove => '移除';

  @override
  String dashwHiddenRow(String name) {
    return '$name（已隐藏）';
  }

  @override
  String get dashwHidden => '小组件已隐藏。';

  @override
  String get dashwShown => '小组件已显示。';

  @override
  String get dashwMoved => '小组件已移动。';

  @override
  String get dashwResized => '大小已更改。';

  @override
  String get dashwSaved => '小组件设置已保存。';

  @override
  String get dashwAdded => '小组件已添加。';

  @override
  String get dashwRemoved => '小组件已移除。';

  @override
  String get dashwWriteFailed => '无法保存该更改，已恢复原状。';

  @override
  String dashwRemoveTitle(String name) {
    return '移除 $name？';
  }

  @override
  String get dashwRemoveMessage => '该小组件将从你所有设备的“今天”页面上移除。几秒钟内你可以撤销。';

  @override
  String get dashwRemoveConfirm => '移除小组件';

  @override
  String get dashwCancel => '取消';

  @override
  String get dashwSave => '保存';

  @override
  String get dashwAddConfirm => '添加';

  @override
  String dashwConfigTitle(String name) {
    return '设置：$name';
  }

  @override
  String dashwConfigAddTitle(String name) {
    return '添加 $name';
  }

  @override
  String get dashwFieldTitle => '标题';

  @override
  String get dashwOptional => '可选';

  @override
  String get dashwFieldSource => '统计内容';

  @override
  String get dashwSourceOpen => '未完成的任务（已逾期和今天到期）';

  @override
  String get dashwSourceOverdue => '已逾期的任务';

  @override
  String get dashwSourceDue => '今天到期';

  @override
  String get dashwSourceDone => '今天完成';

  @override
  String get dashwFieldStyle => '样式';

  @override
  String get dashwStyleBar => '条形';

  @override
  String get dashwStyleRing => '环形';

  @override
  String get dashwFieldDate => '日期';

  @override
  String get dashwDateHint => '选择日期';

  @override
  String get dashwFieldText => '文字';

  @override
  String get dashwFieldUrl => '网址';

  @override
  String get dashwErrTitle => '请为倒计时填写标题。';

  @override
  String dashwErrTitleLong(int max) {
    return '标题最多 $max 个字符。';
  }

  @override
  String get dashwErrDate => '请选择要倒数到的日期。';

  @override
  String get dashwErrText => '请为笔记写点内容。';

  @override
  String dashwErrTextLong(int max) {
    return '笔记最多 $max 个字符。';
  }

  @override
  String get dashwErrUrl => '请输入以 http 或 https 开头的网址。';

  @override
  String get dashwNumberOpen => '未完成的任务';

  @override
  String get dashwNumberOverdue => '已逾期';

  @override
  String get dashwNumberDue => '今天到期';

  @override
  String get dashwNumberDone => '今天完成';

  @override
  String dashwNumberSemantics(int count, String caption) {
    return '$count $caption';
  }

  @override
  String get dashwProgressTitle => '今天的进度';

  @override
  String dashwProgressSummary(int done, int total) {
    return '已完成 $done/$total';
  }

  @override
  String dashwProgressSemantics(int percent, String summary) {
    return '$percent%。$summary';
  }

  @override
  String get dashwProgressNone => '今天没有到期的任务。';

  @override
  String get dashwCountdownToday => '今天';

  @override
  String dashwCountdownDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '天后',
    );
    return '$_temp0';
  }

  @override
  String dashwCountdownPast(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '天前',
    );
    return '$_temp0';
  }

  @override
  String get dashwCountdownUnset => '请在小组件设置中选择日期。';

  @override
  String get dashwNoteEmpty => '请在小组件设置中写一条笔记。';

  @override
  String get dashwUrlOpen => '打开链接';

  @override
  String get dashwUrlInvalid => '无法打开此地址。请检查小组件设置。';

  @override
  String get dashwUrlFailed => '无法打开该链接。';

  @override
  String dashwFocusMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '分钟专注',
    );
    return '$_temp0';
  }

  @override
  String dashwFocusOfGoal(int goal) {
    return '分钟，目标 $goal 分钟';
  }

  @override
  String get dashwKindSummary => '今日概览';

  @override
  String get dashwKindSchedule => '日程';

  @override
  String get dashwKindFocusTimer => '专注计时器';

  @override
  String get dashwKindCalendar => '月历';

  @override
  String get dashwKindHabits => '习惯';

  @override
  String get dashwKindProjects => '项目';

  @override
  String get dashwKindMoney => '本月收支';

  @override
  String get dashwKindLevel => '等级和经验值';

  @override
  String get dashwDescSummary => '当天的关键数字、进度环和几个简洁的计数。';

  @override
  String get dashwDescSchedule => '今天有时间的任务、计划时间块和专注时段，并标出当前时间。';

  @override
  String get dashwDescFocusTimer => '在今日页开始或暂停专注时段。';

  @override
  String get dashwDescCalendar => '本月日历，有待办的日子带标记。';

  @override
  String get dashwDescHabits => '今天的习惯，各附最近七天的记录。';

  @override
  String get dashwDescProjects => '进行中的项目及各自的完成度。';

  @override
  String get dashwDescMoney => '本月收入、支出、结余和预算使用情况。';

  @override
  String get dashwDescLevel => '你的等级和经验值，小而低调。只有添加后才显示。';

  @override
  String get tdashLayoutLabel => '今日布局';

  @override
  String tdashLayoutButton(String name) {
    return '布局：$name';
  }

  @override
  String get tdashLayoutSimple => '简洁';

  @override
  String get tdashLayoutBalanced => '均衡';

  @override
  String get tdashLayoutFull => '完整仪表板';

  @override
  String get tdashLayoutCustom => '自定义';

  @override
  String get tdashLayoutSimpleBody => '只看任务：当天数字、快速添加和任务列表。';

  @override
  String get tdashLayoutBalancedBody => '任务加几个侧边面板：日程、专注和习惯。';

  @override
  String get tdashLayoutFullBody => '所有面板：项目、月历、收支等。';

  @override
  String get tdashLayoutCustomBody => '你在“自定义”中的布置。';

  @override
  String get tdashLayoutSettingsBody => '今日页显示多少内容。试用预设不会覆盖你的自定义布局。';

  @override
  String tdashLayoutPresetNote(String name) {
    return '正在显示“$name”布局。你的自定义布局已保留。';
  }

  @override
  String get tdashLayoutBackToCustom => '返回自定义';

  @override
  String get tdashLayoutFailed => '无法保存布局。未做任何更改。';

  @override
  String tdashEditPresetNote(String name) {
    return '今日页正在显示“$name”布局。在此处调整会修改你的自定义布局，今日页随后切换到它。';
  }

  @override
  String tdashLeadLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '项今天待完成',
    );
    return '$_temp0';
  }

  @override
  String get tdashLeadAllDone => '今天到期的事项已全部完成';

  @override
  String get tdashLeadClear => '今天没有到期任务';

  @override
  String tdashLeadNext(DateTime time, String title) {
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return '下一项：$timeString，$title';
  }

  @override
  String tdashLeadSemantics(int count, String caption) {
    return '$count $caption';
  }

  @override
  String tdashRingLabel(int done, int total) {
    return '今天已完成 $done/$total';
  }

  @override
  String get tdashChipsLabel => '今日计数';

  @override
  String tdashChipOverdue(int count) {
    return '$count 项逾期';
  }

  @override
  String tdashChipDone(int count) {
    return '$count 项已完成';
  }

  @override
  String tdashChipFocus(int minutes) {
    return '专注 $minutes 分钟';
  }

  @override
  String tdashChipPlanned(int count) {
    return '$count 项已安排';
  }

  @override
  String get tdashLeadUnavailable => '暂时无法显示今天的数字。';

  @override
  String get tdashPanelOpen => '打开';

  @override
  String tdashOpenNamed(String name) {
    return '打开$name';
  }

  @override
  String get tdashScheduleTitle => '今日日程';

  @override
  String get tdashScheduleEmpty => '今天没有安排在固定时间的事项。';

  @override
  String get tdashSchedulePlan => '规划今天';

  @override
  String tdashScheduleDueAt(DateTime time) {
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return '$timeString 到期';
  }

  @override
  String tdashScheduleNow(DateTime time) {
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return '现在 $timeString';
  }

  @override
  String get tdashScheduleDoneWord => '已完成';

  @override
  String tdashCalendarMonth(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMM(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String tdashCalendarWeekday(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat('EEEEE', localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String get tdashFocusTitle => '专注';

  @override
  String get tdashHabitsEmpty => '今天没有要做的习惯。';

  @override
  String get tdashHabitsNone => '添加一个习惯，每天都会在这里显示。';

  @override
  String tdashHabitsMore(int count) {
    return '还有 $count 项';
  }

  @override
  String get tdashProjectsEmpty => '没有进行中的项目有未完成任务。';

  @override
  String tdashProjectLine(int done, int total) {
    return '$done/$total';
  }

  @override
  String tdashProjectSemantics(String name, int done, int total, int percent) {
    return '$name：已完成 $done/$total 项任务，$percent%';
  }

  @override
  String get tdashMoneyIncome => '收入';

  @override
  String get tdashMoneySpent => '支出';

  @override
  String get tdashMoneyNet => '结余';

  @override
  String tdashMoneyBudget(String spent, String budgeted, int percent) {
    return '预算 $budgeted，已用 $spent，占 $percent%';
  }

  @override
  String get tdashMoneyNoBudget => '本月未设置预算。';

  @override
  String get tdashMoneyEmpty => '本月尚无记录。';

  @override
  String tdashLevelSemantics(String level, String xp) {
    return '$level。$xp';
  }

  @override
  String get tdashScheduleFocusStart => '专注';

  @override
  String tdashScheduleFocusStartLabel(String title) {
    return '开始专注：$title';
  }

  @override
  String tdashScheduleFocusUntil(DateTime time) {
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return '专注至 $timeString';
  }

  @override
  String get tdashScheduleFocusPaused => '专注已暂停';

  @override
  String tdashCalendarGridLabel(String day) {
    return '本月的日期。已选日期：$day';
  }

  @override
  String get tdashCalendarOpenDay => '在日历中打开所选日期。用方向键选择其他日期。';

  @override
  String get studentTitle => '学生模式';

  @override
  String get studentLink => '学生模式';

  @override
  String get studentPaletteCommand => '打开学生模式';

  @override
  String get studentCancel => '取消';

  @override
  String get studentSave => '保存';

  @override
  String get studentSaving => '正在保存';

  @override
  String get studentSaveFailed => '无法保存。未做任何更改。';

  @override
  String get studentOptional => '可选';

  @override
  String get studentNone => '无';

  @override
  String get studentSetupTitle => '学生模式尚未设置';

  @override
  String get studentSetupMessage => '添加你的科目，把作业、考试和学习时间集中在一处，并查看你的绩点和预计成绩。';

  @override
  String get studentSetupAction => '添加你的第一个科目';

  @override
  String get studentStudyLog => '记录学习时间';

  @override
  String get studentAddSubject => '添加科目';

  @override
  String get studentAddAssignment => '添加作业';

  @override
  String get studentAddExam => '添加考试';

  @override
  String get studentGpaTitle => '绩点';

  @override
  String get studentGpaCurrent => '当前绩点';

  @override
  String get studentGpaNone => '还没有成绩。设置某个科目的期末成绩即可查看你的绩点。';

  @override
  String studentGpaSemantics(String gpa, String max) {
    return '当前绩点 $gpa，满分 $max';
  }

  @override
  String get studentGpaProjected => '预计绩点';

  @override
  String get studentCreditsCompleted => '已修学分';

  @override
  String get studentNextExam => '下一场考试';

  @override
  String get studentExamToday => '今天';

  @override
  String studentExamInDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days 天后',
    );
    return '$_temp0';
  }

  @override
  String studentExamDaysAgo(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days 天前',
    );
    return '$_temp0';
  }

  @override
  String get studentTrendTitle => '各学期绩点';

  @override
  String get studentTrendEmpty => '为科目设置学期和期末成绩，即可查看你的绩点如何变化。';

  @override
  String studentTrendValue(String semester, String cumulative) {
    return '$semester（累计 $cumulative）';
  }

  @override
  String get studentSubjectsTitle => '科目';

  @override
  String get studentShowArchived => '显示已归档';

  @override
  String get studentSubjectsEmpty => '没有可显示的科目。';

  @override
  String studentCreditsLine(String credits) {
    return '$credits 学分';
  }

  @override
  String get studentArchivedNote => '已归档';

  @override
  String studentGradeSemantics(String letter, String percent) {
    return '成绩 $letter，$percent';
  }

  @override
  String studentUpcomingCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 项即将到期的作业',
    );
    return '$_temp0';
  }

  @override
  String get studentNoOverdue => '没有逾期项目';

  @override
  String studentOverdueCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 项已逾期',
    );
    return '$_temp0';
  }

  @override
  String studentStudiedTotal(String time) {
    return '已学习 $time';
  }

  @override
  String get studentEdit => '编辑';

  @override
  String get studentArchive => '归档';

  @override
  String get studentUnarchive => '重新显示';

  @override
  String get studentDelete => '删除';

  @override
  String get studentAssignmentsTitle => '作业';

  @override
  String get studentFilterAll => '全部';

  @override
  String get studentFilterOverdue => '已逾期';

  @override
  String get studentFilterUpcoming => '即将到来';

  @override
  String studentFilterLabel(String name, int count) {
    return '$name $count';
  }

  @override
  String get studentAllSubjects => '所有科目';

  @override
  String get studentFieldSubject => '科目';

  @override
  String get studentAssignmentsEmpty => '还没有作业。添加第一项即可查看有什么到期。';

  @override
  String get studentAssignmentsNone => '没有符合此筛选条件的作业。';

  @override
  String get studentUnknownSubject => '未知科目';

  @override
  String studentDueOn(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '截止 $dateString';
  }

  @override
  String studentScoreOf(String percent) {
    return '得分 $percent';
  }

  @override
  String studentWeightOf(String percent) {
    return '权重 $percent';
  }

  @override
  String get studentCreateTask => '创建任务';

  @override
  String get studentOpenTask => '打开任务';

  @override
  String get studentStandingDone => '完成';

  @override
  String studentDaysOverdue(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '已逾期 $days 天',
    );
    return '$_temp0';
  }

  @override
  String get studentDueToday => '今天到期';

  @override
  String studentDaysLeft(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '还剩 $days 天',
    );
    return '$_temp0';
  }

  @override
  String get studentNoDueDate => '无截止日期';

  @override
  String get studentExamsTitle => '考试';

  @override
  String get studentExamsEmpty => '还没有考试。添加一场即可倒计时。';

  @override
  String studentExamLine(String subject, String title) {
    return '$subject：$title';
  }

  @override
  String get studentStudyTitle => '学习时间';

  @override
  String get studentStudyEmpty => '还没有记录学习时间。记录一次学习即可开始生成热力图。';

  @override
  String studentHeatmapSemantics(int weeks, String time) {
    return '最近 $weeks 周的学习热力图，共 $time';
  }

  @override
  String studentMinutesShort(int minutes) {
    return '$minutes 分钟';
  }

  @override
  String studentHoursShort(int hours) {
    return '$hours 小时';
  }

  @override
  String studentHoursMinutesShort(int hours, int minutes) {
    return '$hours 小时 $minutes 分钟';
  }

  @override
  String get studentTypeHomework => '课后作业';

  @override
  String get studentTypeQuiz => '小测验';

  @override
  String get studentTypeExam => '考试';

  @override
  String get studentTypeProject => '项目';

  @override
  String get studentTypeLab => '实验';

  @override
  String get studentSubjectNewTitle => '新建科目';

  @override
  String get studentSubjectEditTitle => '编辑科目';

  @override
  String get studentAssignmentNewTitle => '新建作业';

  @override
  String get studentAssignmentEditTitle => '编辑作业';

  @override
  String get studentExamNewTitle => '新建考试';

  @override
  String get studentExamEditTitle => '编辑考试';

  @override
  String get studentFieldName => '名称';

  @override
  String get studentFieldTeacher => '教师';

  @override
  String get studentFieldCredits => '学分';

  @override
  String get studentFieldSemester => '学期';

  @override
  String get studentFieldGrade => '期末成绩';

  @override
  String get studentFieldTarget => '目标成绩';

  @override
  String get studentNoGrade => '未评分';

  @override
  String get studentFieldTitle => '标题';

  @override
  String get studentFieldType => '类型';

  @override
  String get studentFieldDue => '截止日期';

  @override
  String get studentFieldWeight => '权重，占课程的百分比';

  @override
  String get studentFieldScore => '得分，百分比';

  @override
  String get studentFieldExamDate => '考试日期';

  @override
  String get studentFieldMinutes => '学习分钟数';

  @override
  String get studentFieldStudyDate => '日期';

  @override
  String get studentDateHint => '选择日期';

  @override
  String get studentNoSubjects => '请先添加科目。';

  @override
  String get studentChooseSubject => '选择科目';

  @override
  String get studentErrNameRequired => '请为科目填写名称。';

  @override
  String studentErrNameLong(int max) {
    return '最多 $max 个字符。';
  }

  @override
  String get studentErrCredits => '请输入学分，数字最多保留一位小数，例如 3 或 3.5。';

  @override
  String get studentErrSubject => '请选择科目。';

  @override
  String get studentErrTitleRequired => '请为作业填写标题。';

  @override
  String get studentErrWeight => '请输入 0 到 100 之间的权重。';

  @override
  String get studentErrGrade => '请输入数字形式的得分，例如 87 或 87.5。';

  @override
  String get studentErrExamDate => '请选择考试日期。';

  @override
  String get studentErrMinutes => '请输入 1 到 1440 之间的整数分钟数。';

  @override
  String get studentErrStudyDate => '请选择你学习的日期。';

  @override
  String get studentWriteFailed => '无法保存该更改，已恢复原状。';

  @override
  String studentAssignmentDeleted(String title) {
    return '已删除“$title”。';
  }

  @override
  String studentExamDeleted(String name) {
    return '已删除考试“$name”。';
  }

  @override
  String studentSubjectArchived(String name) {
    return '“$name”已归档。';
  }

  @override
  String studentSubjectUnarchived(String name) {
    return '“$name”已恢复。';
  }

  @override
  String studentSubjectDeleteTitle(String name) {
    return '删除 $name？';
  }

  @override
  String get studentSubjectDeleteMessage =>
      '没有作业、考试或学习时间的科目会被删除。如果有，系统会建议你改为归档。';

  @override
  String get studentSubjectDeleteConfirm => '删除科目';

  @override
  String studentSubjectBlockedTitle(String name) {
    return '$name 中有内容';
  }

  @override
  String get studentSubjectBlockedMessage =>
      '作业、考试或学习时间属于此科目，因此无法删除。归档可将其隐藏并保留历史记录。';

  @override
  String studentSubjectDeleted(String name) {
    return '已删除“$name”。';
  }

  @override
  String studentStudyLogged(int minutes, String subject) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '已为 $subject 记录 $minutes 分钟。',
    );
    return '$_temp0';
  }

  @override
  String get fsoundTitle => '专注音效';

  @override
  String get fsoundSubtitle => '帮助你更深入专注的环境音。';

  @override
  String get fsoundLink => '音效';

  @override
  String get fsoundPaletteCommand => '打开专注音效';

  @override
  String get fsoundUnavailableTitle => '此版本不支持音效';

  @override
  String get fsoundUnavailableBody => '你仍然可以在这里选择音效，它们会被记住。你的专注计时器照常工作。';

  @override
  String get fsoundProblemTitle => '无法播放声音';

  @override
  String get fsoundProblemBody => '你的专注计时器不受影响。请重试，或选择其他声音。';

  @override
  String get fsoundDismiss => '关闭';

  @override
  String get fsoundNowPlaying => '音效';

  @override
  String get fsoundNothing => '未选择';

  @override
  String fsoundMix(String first, String second) {
    return '$first和$second';
  }

  @override
  String get fsoundPlay => '播放';

  @override
  String get fsoundStop => '停止';

  @override
  String get fsoundPlayNothing => '请先选择一种声音。';

  @override
  String get fsoundPlayUnavailable => '此版本不支持音效。';

  @override
  String fsoundTimerLeft(String time) {
    return '睡眠定时器还剩 $time';
  }

  @override
  String get fsoundTimerEnded => '睡眠定时器已停止声音。';

  @override
  String get fsoundVolumeAmbient => '环境音音量';

  @override
  String get fsoundVolumeBinaural => '双耳节拍音量';

  @override
  String fsoundVolumeValue(int percent) {
    return '$percent%';
  }

  @override
  String get fsoundAmbientTitle => '环境音';

  @override
  String get fsoundAmbientHint => '选择一种声音来专注。再次选择即可关闭。';

  @override
  String get fsoundRain => '雨声';

  @override
  String get fsoundCafe => '咖啡馆';

  @override
  String get fsoundForest => '森林';

  @override
  String get fsoundBrown => '棕色噪声';

  @override
  String get fsoundWhite => '白噪声';

  @override
  String get fsoundOcean => '海洋';

  @override
  String get fsoundBinauralTitle => '双耳节拍专注（可选）';

  @override
  String get fsoundBinauralIntro => '两个略有不同的音调，分别送入左右耳。可选，并非医疗手段。';

  @override
  String get fsoundHeadphones => '请使用立体声耳机。双耳节拍通过扬声器播放无效。';

  @override
  String get fsoundBinauralOff => '关闭';

  @override
  String get fsoundPresetDeepFocus => '深度专注';

  @override
  String get fsoundPresetFlowState => '心流状态';

  @override
  String get fsoundPresetCalmFocus => '平静专注';

  @override
  String get fsoundPresetDeepRelax => '深度放松';

  @override
  String get fsoundPresetDeepSleep => '深度睡眠';

  @override
  String get fsoundNoteDeepFocus => 'β 波，14 Hz。积极思考。';

  @override
  String get fsoundNoteFlowState => 'γ 波，40 Hz。巅峰表现。';

  @override
  String get fsoundNoteCalmFocus => 'α 波，8 Hz。放松的专注。';

  @override
  String get fsoundNoteDeepRelax => 'θ 波，5 Hz。冥想。';

  @override
  String get fsoundNoteDeepSleep => 'δ 波，2 Hz。睡眠。';

  @override
  String fsoundPresetLabel(String name, String note) {
    return '$name。$note';
  }

  @override
  String get fsoundTimerTitle => '睡眠定时器和默认设置';

  @override
  String get fsoundTimerLabel => '多久后停止声音';

  @override
  String get fsoundTimerOff => '关闭';

  @override
  String fsoundTimerMinutes(int minutes) {
    return '$minutes 分钟';
  }

  @override
  String get fsoundSaveDefault => '保存为我的默认设置';

  @override
  String get fsoundUseDefault => '使用我的默认设置';

  @override
  String get fsoundNoDefault => '请先保存一个默认设置。';

  @override
  String get cateditRowTitle => '分类';

  @override
  String get cateditRowBody => '重命名或合并任务上的分类';

  @override
  String get cateditKeywords =>
      '分类 类别 标签 重命名 合并 优先级 状态 categories category labels rename merge priorities statuses';

  @override
  String get cateditTitle => '分类';

  @override
  String get cateditBack => '返回设置';

  @override
  String get cateditListTitle => '正在使用的分类';

  @override
  String get cateditListBody => '分类是任务上的标签。在这里重命名或合并分类，所有带有该分类的任务都会随之更改。';

  @override
  String get cateditEmpty => '还没有任务设有分类。在快速捕捉中为任务添加 #工作，它就会出现在这里。';

  @override
  String cateditUsage(int total, int open) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total 个任务',
    );
    return '$_temp0，$open 个未完成';
  }

  @override
  String get cateditRename => '重命名';

  @override
  String get cateditRemove => '移除';

  @override
  String get cateditCancel => '取消';

  @override
  String get cateditSave => '保存';

  @override
  String get cateditNameLabel => '名称';

  @override
  String cateditRenameTitle(String name) {
    return '重命名 $name';
  }

  @override
  String cateditRenameCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '将更改 $count 个任务。',
    );
    return '$_temp0';
  }

  @override
  String cateditMergeNote(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: ' $count 个任务',
    );
    return '$name 已存在，有$_temp0。这些任务将并入其中。';
  }

  @override
  String get cateditErrorRequired => '请为分类填写名称。';

  @override
  String cateditErrorTooLong(int max) {
    return '最多 $max 个字符。';
  }

  @override
  String cateditRemoveTitle(String name) {
    return '移除 $name？';
  }

  @override
  String cateditRemoveMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '有 $count 个任务带有此分类。',
    );
    return '$_temp0任务会保留，只更改分类。';
  }

  @override
  String get cateditMoveTo => '将这些任务移到';

  @override
  String get cateditNoCategory => '无分类';

  @override
  String get cateditNoCategoryNote => '既没有分类也没有项目的任务会回到收件箱。';

  @override
  String get cateditRemoveConfirm => '移除分类';

  @override
  String get cateditMergeConfirm => '移动任务';

  @override
  String cateditRenamed(String from, String to, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已在 $count 个任务上将 $from 重命名为 $to。',
    );
    return '$_temp0';
  }

  @override
  String cateditRemoved(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已从 $count 个任务中移除 $name。',
    );
    return '$_temp0';
  }

  @override
  String cateditMerged(String from, String to, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已将 $count 个任务从 $from 移到 $to。',
    );
    return '$_temp0';
  }

  @override
  String get cateditWriteFailed => '无法保存该更改。未做任何更改。';

  @override
  String get cateditFixedTitle => '优先级和状态';

  @override
  String get cateditFixedBody => '这些是内置的，对每个任务都相同。';

  @override
  String get cateditPriorities => '优先级';

  @override
  String get cateditStatuses => '状态';

  @override
  String get cateditFixedNote => '自定义状态和重命名优先级不属于此版本。';

  @override
  String get blockerTitle => '分心拦截';

  @override
  String get blockerSubtitle => '在专注时段内，让选定的应用和网站不来打扰你。';

  @override
  String get blockerLink => '分心拦截';

  @override
  String get blockerCapTitle => '此版本可以拦截的内容';

  @override
  String get blockerCapNone => '无。此版本无法拦截应用或网站。';

  @override
  String get blockerCapNoneBody =>
      '你的列表会保留，下方的专注锁仍然有效。在 Android 上可以开启应用屏蔽；在本设备上无法屏蔽任何内容。';

  @override
  String get blockerCapAppsOnly => '你选择的应用，在专注时段进行期间。无法屏蔽网站。';

  @override
  String get blockerCapSitesOnly => '此设备上的网站。无法拦截应用。';

  @override
  String get blockerCapBoth => '此设备上的应用和网站。';

  @override
  String get blockerPermTitle => '需要的权限';

  @override
  String get blockerPermBody => '在系统设置中允许这些权限之前，拦截无法启动。';

  @override
  String get blockerPermUsageAccess => '使用情况访问权限';

  @override
  String get blockerPermUsageAccessWhy => '让 TaskFlow 能看到当前打开的是哪个应用。';

  @override
  String get blockerPermAccessibility => '无障碍';

  @override
  String get blockerPermAccessibilityWhy => '让 TaskFlow 在应用打开的瞬间就能发现它。';

  @override
  String get blockerPermDrawOverApps => '显示在其他应用上层';

  @override
  String get blockerPermDrawOverAppsWhy => '让 TaskFlow 用一条提示和返回按钮覆盖被屏蔽的应用。';

  @override
  String blockerPermOpen(String name) {
    return '打开 $name 的设置';
  }

  @override
  String blockerPermOpenFailed(String name) {
    return '无法打开设置页面。请打开系统设置并查找 $name。';
  }

  @override
  String get blockerPermRecheck => '重新检查';

  @override
  String get blockerStatusTitle => '状态';

  @override
  String get blockerSwitchLabel => '专注时段内拦截';

  @override
  String get blockerSwitchUnavailable => '此版本不支持拦截。';

  @override
  String get blockerStatusUnavailable => '未在拦截。此版本无法拦截。';

  @override
  String get blockerStatusOff => '已关闭。';

  @override
  String get blockerStatusWaiting => '已开启。拦截将在你下一个专注时段开始。';

  @override
  String get blockerStatusNoItems => '已开启，但列表中还没有要拦截的内容。';

  @override
  String get blockerStatusNeedsPermission => '已开启，但正在等待权限。';

  @override
  String get blockerStatusBlocking => '正在拦截。';

  @override
  String blockerStatusPaused(String time) {
    return '已暂停，至 $time。';
  }

  @override
  String get blockerStatusOnce => '下一个被拦截的项目将被放行。';

  @override
  String get blockerSessionRunning => '有一个专注时段正在进行。';

  @override
  String get blockerSessionNone => '没有正在进行的专注时段。';

  @override
  String get blockerStrictLabel => '严格模式';

  @override
  String get blockerStrictHelp =>
      '在时段内，列表无法更改，拦截也无法暂停。这只会锁定此界面，并不能阻止你关闭应用或更改系统设置。';

  @override
  String get blockerStrictUnavailable => '严格模式需要拦截功能，而此版本无法拦截。';

  @override
  String get blockerStrictLocked => '严格模式已开启。列表在时段结束前被锁定。';

  @override
  String get blockerStrictOffLocked => '时段内无法关闭严格模式。';

  @override
  String get blockerLockTitle => '专注锁定';

  @override
  String get blockerLockBody => '在专注时段进行中，通过返回或关闭窗口离开时会先询问。此功能在所有版本中均可使用。';

  @override
  String get blockerLockToggle => '离开专注时段前先询问';

  @override
  String get blockerLockDialogTitle => '离开你的专注时段？';

  @override
  String get blockerLockDialogBody => '时段仍在进行。现在离开会打断你的专注。';

  @override
  String get blockerLockStay => '留下';

  @override
  String get blockerLockLeave => '仍然离开';

  @override
  String get blockerListTitle => '拦截名单';

  @override
  String get blockerListIntro => '在专注时段内要避开的应用和网站。即使有拦截条目与之匹配，被允许的条目也会被放行。';

  @override
  String get blockerKindApp => '应用';

  @override
  String get blockerKindSite => '网站';

  @override
  String get blockerModeBlock => '拦截';

  @override
  String get blockerModeAllow => '允许';

  @override
  String get blockerAddLabel => '应用或网站';

  @override
  String get blockerAddHintApp => '程序名称或包名，例如 chrome';

  @override
  String get blockerAddHintSite => '网站，例如 youtube.com';

  @override
  String get blockerAddButton => '添加';

  @override
  String get blockerAddEmpty => '请先输入应用或网站。';

  @override
  String get blockerAddInvalid => '这不是有效的应用名称或网站。';

  @override
  String get blockerAddDuplicate => '该条目已在列表中。';

  @override
  String get blockerListEmpty => '列表中还没有内容。请在上方添加应用或网站。';

  @override
  String get blockerListAppsHeading => '应用';

  @override
  String get blockerListSitesHeading => '网站';

  @override
  String blockerItemAllowed(String pattern) {
    return '$pattern（允许）';
  }

  @override
  String blockerItemRemove(String pattern) {
    return '移除 $pattern';
  }

  @override
  String get blockerOverrideTitle => '放行某项内容';

  @override
  String get blockerOverrideBody => '短时间暂停拦截，或放行一个被拦截的项目。每次使用都会被记录。';

  @override
  String get blockerOverride5 => '暂停 5 分钟';

  @override
  String get blockerOverride15 => '暂停 15 分钟';

  @override
  String get blockerOverrideOnce => '允许一次';

  @override
  String get blockerOverrideNeedsBlocking => '仅在专注时段正在拦截时可用。';

  @override
  String get blockerOverrideStrict => '严格模式下不可用。';

  @override
  String get blockerLogTitle => '放行记录';

  @override
  String get blockerLogEmpty => '还没有放行记录。';

  @override
  String blockerLogLine(String when, String choice) {
    return '$when：$choice';
  }

  @override
  String get blockerChoice5 => '暂停了 5 分钟';

  @override
  String get blockerChoice15 => '暂停了 15 分钟';

  @override
  String get blockerChoiceOnce => '解锁了一次';

  @override
  String get blockerSaveFailed => '无法保存该更改。未做任何更改。';

  @override
  String get blockerStartFailed => '无法开始拦截。你的专注时段不受影响。';

  @override
  String get blockerDismiss => '关闭';

  @override
  String get voiceMic => '说话';

  @override
  String get voiceTitle => '语音输入';

  @override
  String get voiceIdleBody => '大声说出你的任务。你会看到文字，并可在使用前修改。';

  @override
  String get voiceStart => '开始';

  @override
  String get voiceAskingTitle => '正在等待麦克风权限';

  @override
  String get voiceAskingBody => '请回答系统提出的问题。在你允许之前不会录制任何内容。';

  @override
  String get voiceListening => '正在聆听';

  @override
  String get voiceLevelLabel => '输入音量';

  @override
  String voiceElapsed(String time) {
    return '已用时 $time';
  }

  @override
  String get voiceHeardSoFar => '目前听到的内容';

  @override
  String get voiceStop => '停止';

  @override
  String get voiceCancel => '取消';

  @override
  String get voiceTranscribing => '正在转写';

  @override
  String get voiceProgressLabel => '进度';

  @override
  String get voiceReviewTitle => '检查文字';

  @override
  String get voiceReviewLabel => '你说的内容';

  @override
  String get voiceReviewHint => '请修改有误的地方。在你添加任务之前不会保存任何内容。';

  @override
  String voiceParsed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '识别到 $count 项详细信息。使用该文字后，它们会显示为标签。',
    );
    return '$_temp0';
  }

  @override
  String get voiceUse => '使用此文字';

  @override
  String get voiceUseBlank => '请先输入或说些内容。';

  @override
  String get voiceDiscard => '放弃';

  @override
  String get voiceAgain => '重新说';

  @override
  String get voiceNoSpeechTitle => '没有听到内容';

  @override
  String get voiceNoSpeechBody => '没有检测到语音。请检查麦克风后重试。';

  @override
  String get voiceTryAgain => '重试';

  @override
  String get voiceTypeInstead => '改为输入';

  @override
  String get voiceDeniedTitle => '麦克风已关闭';

  @override
  String get voiceDeniedBody => '没有麦克风权限，TaskFlow 无法听到你的声音。';

  @override
  String get voiceDeniedBlockedBody => '麦克风访问已被永久拒绝。请在系统设置中开启，然后重试。';

  @override
  String get voiceOpenSettings => '打开系统设置';

  @override
  String get voiceAskAgain => '再次询问';

  @override
  String get voiceOpenSettingsFailed => '无法打开设置页面。请打开系统设置，并允许 TaskFlow 使用麦克风。';

  @override
  String get voiceUnavailableTitle => '语音输入不可用';

  @override
  String get voiceUnavailableNotInBuild => '此版本的 TaskFlow 没有语音识别功能。输入功能照常可用。';

  @override
  String get voiceUnavailableNoRecognizer => '此设备没有可用于识别语音的组件。输入功能照常可用。';

  @override
  String get voiceUnavailableNoMic => '此设备没有麦克风。输入功能照常可用。';

  @override
  String get voiceUnavailableFailed => '语音识别已停止工作。输入功能照常可用。';

  @override
  String get printSection => '打印和分享';

  @override
  String get printIntro => '可打印或发送的文档。它们根据应用当前保存的内容在此设备上生成。';

  @override
  String get printFontNote =>
      'PDF 文件可以绘制拉丁文、阿拉伯文和乌尔都文。中文、日文、韩文和其他文字在 PDF 中会显示为 ?。站会文本会保留所有字符。';

  @override
  String get printTasksTitle => '任务清单（PDF）';

  @override
  String get printTasksBody => '所有未完成的任务，按项目分组，附带截止日期。';

  @override
  String get printWeekTitle => '每周打印计划表（PDF）';

  @override
  String get printWeekBody => '本周，周一在前：按日期和时间排列的任务，以及习惯栏。横向打印。';

  @override
  String get printDashboardTitle => '仪表盘（PDF）';

  @override
  String get printDashboardBody => '今天的数据和任务汇总在一页上。';

  @override
  String get printStandupTitle => '站会（文本）';

  @override
  String get printStandupBody => '昨天完成的、今天要做的以及阻碍事项，以可粘贴到聊天中的文本呈现。';

  @override
  String get printButtonPdf => '保存 PDF';

  @override
  String get printButtonText => '保存文本文件';

  @override
  String get printButtonCopy => '复制文本';

  @override
  String get printCopied => '站会内容已复制到剪贴板。';

  @override
  String printScriptWarning(String scripts) {
    return '保存时有限制：$scripts无法绘制，在 PDF 中显示为 ?。';
  }

  @override
  String get printScriptArabic => '阿拉伯文和乌尔都文文字';

  @override
  String get printScriptCjk => '中文、日文和韩文文字';

  @override
  String get printScriptOther => '其他文字';

  @override
  String get printLblTasks => 'Tasks';

  @override
  String get printLblWeek => 'Weekly planner';

  @override
  String get printLblDashboard => 'Dashboard';

  @override
  String get printLblStandup => 'Standup';

  @override
  String get printLblGenerated => 'Generated';

  @override
  String get printLblWeekOf => 'Week of';

  @override
  String get printLblInbox => 'Inbox';

  @override
  String get printLblTask => 'Task';

  @override
  String get printLblDue => 'Due';

  @override
  String get printLblPriority => 'Priority';

  @override
  String get printLblStatus => 'Status';

  @override
  String get printLblTime => 'Time';

  @override
  String get printLblHabits => 'Habits';

  @override
  String get printLblNothing => 'Nothing';

  @override
  String get printLblOpenTasks => 'Open tasks';

  @override
  String get printLblDueToday => 'Due today';

  @override
  String get printLblOverdue => 'Overdue';

  @override
  String get printLblCompletedToday => 'Completed today';

  @override
  String get printLblFocusMinutes => 'Focus minutes';

  @override
  String get printLblHabitsDone => 'Habits done';

  @override
  String get printLblToday => 'Today';

  @override
  String get printLblDoneYesterday => 'Done yesterday';

  @override
  String get printLblDoingToday => 'Doing today';

  @override
  String get printLblBlockers => 'Blockers';

  @override
  String get printLblNone => 'None';

  @override
  String get printLblDoneMark => 'x';

  @override
  String get langHubTitle => '语言和数字格式';

  @override
  String langHubBody(String language, String numbers) {
    return '语言：$language。数字：$numbers。';
  }

  @override
  String get langKeywords =>
      '语言 本地化 翻译 英语 乌尔都语 中文 阿拉伯语 西班牙语 数字格式 数字 阿拉伯数字 小数 分隔符 language locale number format digits';

  @override
  String get langTitle => '应用语言';

  @override
  String get langBody => '选择 TaskFlow 的显示语言。更改会立即生效。';

  @override
  String get langLabel => '应用语言';

  @override
  String get langSheetTitle => '选择语言';

  @override
  String get langEmpty => '没有可用的语言。';

  @override
  String get langSystem => '跟随系统';

  @override
  String langSystemNamed(String language) {
    return '跟随系统（$language）';
  }

  @override
  String get langNumTitle => '数字格式';

  @override
  String get langNumBody => '“今天”页、学生模式和金额中数字的写法。';

  @override
  String get langNumLabel => '数字格式';

  @override
  String get langNumWestern => '西方数字（1,234.56）';

  @override
  String get langNumNative => '阿拉伯-印度数字（١٬٢٣٤٫٥٦）';

  @override
  String get langNumShortWestern => '西方数字';

  @override
  String get langNumShortNative => '阿拉伯-印度数字';

  @override
  String get langNumNote => '阿拉伯-印度数字仅用于阿拉伯语和乌尔都语，其他语言仍使用西方数字。';

  @override
  String get logbookTitle => '完成日志';

  @override
  String get logbookIntro => '你已完成的任务，按完成日期分组，最新的在前。';

  @override
  String get logbookBack => '返回任务';

  @override
  String get logbookToday => '今天';

  @override
  String get logbookYesterday => '昨天';

  @override
  String logbookDayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个任务',
    );
    return '$_temp0';
  }

  @override
  String logbookDoneAt(String time) {
    return '完成于 $time';
  }

  @override
  String logbookDoneAtIn(String time, String project) {
    return '$time 完成，所属项目：$project';
  }

  @override
  String logbookRowLabel(String title, String detail) {
    return '打开 $title。$detail';
  }

  @override
  String get logbookEmptyTitle => '还没有完成的任务';

  @override
  String get logbookEmptyBody => '你完成的任务会显示在这里，最新的在前，方便回顾你完成了什么。';

  @override
  String get logbookEmptyAction => '前往任务';

  @override
  String get logbookLoadMore => '显示更早的任务';

  @override
  String get logbookPaletteCommand => '前往完成日志';

  @override
  String get dnoteTitle => '今日笔记';

  @override
  String get dnoteLink => '今日笔记';

  @override
  String get dnoteCreatedToast => '已创建今日笔记。';

  @override
  String get dnoteErrorTitle => '无法打开今日笔记';

  @override
  String get dnoteError => '没有任何更改。请重试。';

  @override
  String get dnoteRetry => '重试';

  @override
  String get dnotePaletteCommand => '打开今日笔记';

  @override
  String get sviewTitle => '已保存的视图';

  @override
  String get sviewEmptyTitle => '还没有已保存的视图';

  @override
  String get sviewEmptyBody => '把当前的视图、筛选、排序和分组存成一个名称，之后一键恢复。视图只保存在这台设备上。';

  @override
  String get sviewSaveCurrent => '保存当前视图';

  @override
  String get sviewSaveTitle => '保存此视图';

  @override
  String get sviewSaveBody => '保留当前的视图模式、筛选、排序和分组。';

  @override
  String get sviewNameField => '视图名称';

  @override
  String get sviewSaveConfirm => '保存';

  @override
  String get sviewRenameTitle => '重命名视图';

  @override
  String get sviewRenameConfirm => '重命名';

  @override
  String get sviewCancel => '取消';

  @override
  String get sviewNameRequired => '请为视图输入名称。';

  @override
  String sviewNameTooLong(int max) {
    return '最多 $max 个字符。';
  }

  @override
  String get sviewNameTaken => '已有同名视图。';

  @override
  String sviewFull(int max) {
    return '最多可保存 $max 个视图。删除一个后才能再保存。';
  }

  @override
  String sviewSavedToast(String name) {
    return '已保存视图“$name”。';
  }

  @override
  String sviewDeletedToast(String name) {
    return '已删除视图“$name”。';
  }

  @override
  String sviewApplyLabel(String name, String summary) {
    return '应用视图 $name。$summary';
  }

  @override
  String sviewMoreLabel(String name) {
    return '视图 $name 的操作';
  }

  @override
  String get sviewRename => '重命名';

  @override
  String get sviewDelete => '删除';

  @override
  String get sviewProjectGone => '项目：已删除';

  @override
  String get sviewTagGone => '标签：已删除';

  @override
  String sviewSummaryText(String text) {
    return '文字：$text';
  }

  @override
  String sviewAppliedMissingProject(String name) {
    return '已应用“$name”。它所用的项目已不存在，因此未使用该筛选。';
  }

  @override
  String sviewAppliedMissingTag(String name) {
    return '已应用“$name”。它所用的标签已不存在，因此未使用该筛选。';
  }

  @override
  String sviewAppliedMissingBoth(String name) {
    return '已应用“$name”。它所用的项目和标签已不存在，因此未使用这些筛选。';
  }

  @override
  String get sviewLoadErrorTitle => '无法加载已保存的视图';

  @override
  String get sviewLoadError => '你的任务不受影响。请重试。';

  @override
  String get sviewRetry => '重试';

  @override
  String get sviewPaletteCommand => '打开已保存的视图';

  @override
  String get schedTitle => '日程';

  @override
  String get schedBack => '返回任务';

  @override
  String schedIntro(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '接下来 $days 天里重复任务的安排。',
    );
    return '$_temp0';
  }

  @override
  String get schedEmptyNoRulesTitle => '还没有重复任务';

  @override
  String get schedEmptyNoRules => '让一个任务重复，它即将到来的日期会按天显示在这里。';

  @override
  String get schedEmptyWindowTitle => '没有安排';

  @override
  String schedEmptyWindow(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '接下来 $days 天没有重复任务。已暂停和已结束的不会列出。',
    );
    return '$_temp0';
  }

  @override
  String get schedToday => '今天';

  @override
  String get schedTomorrow => '明天';

  @override
  String schedDayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个任务',
    );
    return '$_temp0';
  }

  @override
  String get schedPaletteCommand => '前往日程';

  @override
  String get heatTitle => '年度热力图';

  @override
  String get heatSubtitle => '已完成的任务、已打卡的习惯或专注分钟数，每天一个方格。';

  @override
  String get heatOpen => '年度视图';

  @override
  String get heatBack => '返回日历';

  @override
  String get heatPaletteCommand => '打开年度热力图';

  @override
  String get heatYearLabel => '年份';

  @override
  String get heatPreviousYear => '上一年';

  @override
  String get heatNextYear => '下一年';

  @override
  String get heatThisYear => '今年';

  @override
  String get heatMetricLabel => '统计内容';

  @override
  String get heatMetricAll => '任务和习惯';

  @override
  String get heatMetricTasks => '任务';

  @override
  String get heatMetricHabits => '习惯';

  @override
  String get heatTotal => '已完成';

  @override
  String get heatCurrentStreak => '当前连续天数';

  @override
  String get heatLongestStreak => '最长连续天数';

  @override
  String get heatBestDay => '最佳一天';

  @override
  String get heatActiveDays => '有完成记录的天数';

  @override
  String get heatNone => '暂无';

  @override
  String heatDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 天',
    );
    return '$_temp0';
  }

  @override
  String heatCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '完成 $count 项',
    );
    return '$_temp0';
  }

  @override
  String heatBestDayValue(DateTime date, int count) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '完成 $count 项',
    );
    return '$dateString，$_temp0';
  }

  @override
  String heatDayLabel(DateTime date, int count) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '完成 $count 项',
      zero: '没有完成任何事项',
    );
    return '$dateString：$_temp0';
  }

  @override
  String heatDayBreakdown(int tasks, int habits) {
    String _temp0 = intl.Intl.pluralLogic(
      tasks,
      locale: localeName,
      other: '$tasks 个任务',
    );
    String _temp1 = intl.Intl.pluralLogic(
      habits,
      locale: localeName,
      other: '$habits 个习惯打卡日',
    );
    return '$_temp0，$_temp1';
  }

  @override
  String get heatSelectHint => '选择一天查看完成了什么。使用键盘时，可用方向键。';

  @override
  String heatGridLabel(String year, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '完成 $count 项',
    );
    return '$year 年热力图：$_temp0';
  }

  @override
  String heatMonthShort(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMM(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String heatMonthLong(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMM(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String get heatLegendLess => '少';

  @override
  String get heatLegendMore => '多';

  @override
  String get heatShowTable => '以表格显示';

  @override
  String get heatShowGrid => '以方格显示';

  @override
  String get heatTableCaption => '按月份统计的完成数';

  @override
  String get heatTableMonth => '月份';

  @override
  String get heatTableTasks => '任务';

  @override
  String get heatTableHabits => '习惯';

  @override
  String get heatTableTotal => '合计';

  @override
  String heatEmptyTitle(String year) {
    return '$year 年没有完成记录';
  }

  @override
  String get heatEmptyBody => '完成一个任务或为习惯打卡，对应的日期就会在这里变色。';

  @override
  String get heatErrorTitle => '无法加载热力图';

  @override
  String get heatErrorBody => '你的任务和习惯是安全的，请重试。';

  @override
  String get heatPeriodLabel => '时间范围';

  @override
  String get heatPeriodLast12 => '最近 12 个月';

  @override
  String get heatPeriodYear => '选择年份';

  @override
  String heatRangeLabel(DateTime from, DateTime to) {
    final intl.DateFormat fromDateFormat = intl.DateFormat.yMMM(localeName);
    final String fromString = fromDateFormat.format(from);
    final intl.DateFormat toDateFormat = intl.DateFormat.yMMM(localeName);
    final String toString = toDateFormat.format(to);

    return '$fromString 至 $toString';
  }

  @override
  String get heatMetricFocus => '专注分钟';

  @override
  String get heatFocusTotal => '专注时长';

  @override
  String heatMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 分钟',
    );
    return '$_temp0';
  }

  @override
  String heatBestDayMinutes(DateTime date, int count) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 分钟',
    );
    return '$dateString，$_temp0';
  }

  @override
  String heatFocusDayLabel(DateTime date, int count) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '专注 $count 分钟',
      zero: '没有专注时间',
    );
    return '$dateString：$_temp0';
  }

  @override
  String get heatFocusActiveDays => '有专注时间的天数';

  @override
  String heatFocusGridLabel(String period, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 分钟',
    );
    return '$period 专注热力图：$_temp0';
  }

  @override
  String get heatTableCaptionFocus => '按月份统计的专注分钟';

  @override
  String get heatEmptyRange => '最近 12 个月没有完成记录';

  @override
  String heatFocusEmptyTitle(String year) {
    return '$year 年没有专注时间';
  }

  @override
  String get heatFocusEmptyRange => '最近 12 个月没有专注时间';

  @override
  String get heatFocusEmptyBody => '完成一次专注，对应的日期就会在这里变色。';

  @override
  String get stmtTitle => '对账单';

  @override
  String get stmtPaletteCommand => '打开月度对账单';

  @override
  String get stmtOpenForAccount => '对账单';

  @override
  String get stmtAccountLabel => '账户';

  @override
  String get stmtThisMonth => '本月';

  @override
  String get stmtOpening => '期初余额';

  @override
  String get stmtClosing => '期末余额';

  @override
  String get stmtMoneyIn => '收入';

  @override
  String get stmtMoneyOut => '支出';

  @override
  String get stmtLinesTitle => '本月明细';

  @override
  String get stmtColDate => '日期';

  @override
  String get stmtColDescription => '说明';

  @override
  String get stmtColCategory => '类别';

  @override
  String get stmtColChange => '变动';

  @override
  String get stmtColBalance => '余额';

  @override
  String stmtDate(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String stmtDateAndCategory(String date, String category) {
    return '$date，$category';
  }

  @override
  String stmtRowLabel(
      String date, String description, String change, String balance) {
    return '$date，$description，变动 $change，余额 $balance';
  }

  @override
  String stmtBalanceRowLabel(String date, String description, String balance) {
    return '$date，$description，余额 $balance';
  }

  @override
  String get stmtUncategorised => '未分类';

  @override
  String get stmtKindTransfer => '转账';

  @override
  String get stmtKindContribution => '储蓄存入';

  @override
  String get stmtKindRepayment => '债务还款';

  @override
  String get stmtEdited => '已修改';

  @override
  String get stmtReversal => '冲正';

  @override
  String get stmtByCategory => '按类别的支出';

  @override
  String stmtLeftOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '有 $count 条已作废或已被替换的记录不在此对账单中。',
    );
    return '$_temp0';
  }

  @override
  String get stmtAuditLink => '打开审计视图';

  @override
  String get stmtEmptyTitle => '本月没有交易';

  @override
  String get stmtEmptyBody => '该账户没有任何活动，期初和期末余额相同。';

  @override
  String get stmtNoAccountsTitle => '还没有账户';

  @override
  String get stmtNoAccountsBody => '添加账户后，它的每个月份会在这里显示为对账单。';

  @override
  String get stmtNoAccountsAction => '添加账户';

  @override
  String get stmtErrorTitle => '对账单不可用';

  @override
  String get stmtErrorBody => '无法读取账本，因此不显示任何余额。你的记录没有变化。';

  @override
  String get stmtExportPdf => '导出 PDF';

  @override
  String get stmtExportCsv => '导出 CSV';

  @override
  String get stmtExportSection => '月度对账单';

  @override
  String get stmtExportPdfTitle => '月度对账单（PDF）';

  @override
  String get stmtExportCsvTitle => '月度对账单（CSV）';

  @override
  String stmtExportBody(String account, String month) {
    return '$account，$month。请在“对账单”页面选择账户和月份。';
  }

  @override
  String get stmtExportNoAccount => '添加账户后才能打印对账单。';

  @override
  String get stmtExportChange => '选择账户和月份';

  @override
  String get stmtPrintTitle => '对账单';

  @override
  String get stmtPrintPeriod => '期间';

  @override
  String get stmtBasisLabel => '口径';

  @override
  String get stmtBasisCurrent => '按更正后';

  @override
  String get stmtBasisRecorded => '按记录时';

  @override
  String get stmtBasisCurrentNote =>
      '按更正后的余额：之后所做的每次更正和作废都已计入，因此期末余额就是今天看来该账户在月底的余额。';

  @override
  String stmtBasisRecordedNote(String month) {
    return '按 $month 月底记录时的余额：之后才录入的行不包括在内，之后更正或作废的行按原样显示并加标记。';
  }

  @override
  String get stmtCorrectedLater => '后来已更正';

  @override
  String get stmtVoidedLater => '后来已作废';

  @override
  String stmtEnteredLater(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '本月有 $count 行是在月份结束后才录入的，不在此对账单中。',
    );
    return '$_temp0';
  }

  @override
  String stmtCompareTitle(String month) {
    return '与 $month 对比';
  }

  @override
  String stmtCompareRow(String amount, String previous, String change) {
    return '$amount，上月 $previous（$change）';
  }

  @override
  String get stmtCompareCategories => '两个月的分类支出';

  @override
  String get stmtPrintBasisCurrent => '口径：按更正后。之后的每次更正和作废都已计入。';

  @override
  String get stmtPrintBasisRecorded =>
      '口径：按月底记录时。之后录入的行不包括在内；之后的更正和作废不计入，并加标记。';

  @override
  String get stmtPrintComparison => '与上月对比';

  @override
  String get stmtPrintDifference => '差额';

  @override
  String get fanlTitle => '趋势';

  @override
  String get fanlSubtitle => '你的资金随时间的变化。每张图表的数字都只需轻点一下即可查看。';

  @override
  String get fanlPaletteCommand => '打开财务趋势';

  @override
  String get fanlPeriodLabel => '时间范围';

  @override
  String fanlPeriodMonths(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个月',
    );
    return '$_temp0';
  }

  @override
  String get fanlPeriodAll => '全部时间';

  @override
  String get fanlNoAccountsTitle => '还没有账户';

  @override
  String get fanlNoAccountsBody => '添加账户和几笔交易，就能看到资金如何变化。';

  @override
  String get fanlNoAccountsAction => '添加账户';

  @override
  String fanlMonthShort(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMM(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String get fanlUncategorised => '未分类';

  @override
  String get fanlNetWorthTitle => '净资产变化';

  @override
  String get fanlNetWorthSubtitle => '每个月末你拥有的全部资产';

  @override
  String get fanlNeedsNetWorth => '至少一个账户和两个可比较的月份';

  @override
  String fanlNetWorthSummary(String first, String firstMonth, String last,
      String lastMonth, String change) {
    return '净资产从 $firstMonth 的 $first 变为 $lastMonth 的 $last，变化 $change。';
  }

  @override
  String get fanlCashFlowTitle => '按月收入与支出';

  @override
  String get fanlCashFlowSubtitle => '每个月的收入和支出';

  @override
  String get fanlNeedsCashFlow => '此期间至少有一笔收入或支出';

  @override
  String get fanlLegendIncome => '收入';

  @override
  String get fanlLegendExpense => '支出';

  @override
  String fanlCashFlowSummary(String income, String expense, String net) {
    return '此期间收入 $income，支出 $expense，净额 $net。';
  }

  @override
  String fanlCashFlowRow(String income, String expense, String net) {
    return '收入 $income，支出 $expense，净额 $net';
  }

  @override
  String get fanlCategoriesTitle => '支出最多的类别';

  @override
  String get fanlCategoriesSubtitle => '按此期间的净支出排序';

  @override
  String get fanlNeedsCategories => '此期间至少有一笔支出';

  @override
  String fanlShare(int percent) {
    return '$percent%';
  }

  @override
  String fanlCategoryValue(String amount, String share) {
    return '$amount（$share）';
  }

  @override
  String fanlCategoriesSummary(String category, String amount, String share) {
    return '$category 最高，为 $amount，占全部支出的 $share。';
  }

  @override
  String get fanlTrendTitle => '各类别按月支出';

  @override
  String get fanlTrendSubtitle => '三个最大的类别，逐月显示';

  @override
  String get fanlNeedsTrend => '至少两个月有支出';

  @override
  String fanlTrendSummary(String category, String first, String last) {
    return '三个最大类别的每月支出，$category 居首，从 $first 到 $last。';
  }

  @override
  String get fanlSavingsTitle => '储蓄率';

  @override
  String get fanlSavingsSubtitle => '支出之后留下的收入占比';

  @override
  String get fanlNeedsSavings => '此期间内有收入';

  @override
  String fanlSavingsSummary(String rate, String income, String expense) {
    return '此期间你留下了收入的 $rate：收入 $income，支出 $expense。';
  }

  @override
  String fanlSavingsRow(String rate, String income, String expense) {
    return '$rate（收入 $income，支出 $expense）';
  }

  @override
  String get fanlSavingsNoIncome => '没有收入，无法计算';

  @override
  String get fanlProjectionTitle => '本月至今';

  @override
  String get fanlProjectionSubtitle => '按目前的速度，支出将走向哪里';

  @override
  String get fanlNeedsProjection => '本月有支出，且至少已过两天';

  @override
  String fanlProjectionEstimate(String amount, String month) {
    return '到 $month 底约 $amount';
  }

  @override
  String fanlProjectionBasis(String spent, String elapsed, String total) {
    return '依据 $total 天中前 $elapsed 天支出的 $spent，按每天相同的速度推算。已取整，因为几天的支出只能作为参考。';
  }

  @override
  String fanlProjectionTooEarly(String spent) {
    return '目前已支出 $spent。第二天之后再来看预测。';
  }

  @override
  String get fanlProjectionRowSpent => '至今支出';

  @override
  String get fanlProjectionRowDays => '已过天数';

  @override
  String fanlProjectionRowDaysValue(String elapsed, String total) {
    return '$total 天中的 $elapsed 天';
  }

  @override
  String get fanlProjectionRowEstimate => '按此速度的月底支出（取整）';

  @override
  String get fanlPayeesTitle => '主要收款方';

  @override
  String get fanlPayeesSubtitle => '钱花到了哪里，按每笔支出的说明归类';

  @override
  String get fanlNeedsPayees => '此期间内至少有一笔带说明的支出';

  @override
  String fanlPayeeValue(String amount, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 笔',
    );
    return '$amount，$_temp0';
  }

  @override
  String fanlPayeesSummary(String payee, String amount) {
    return '$payee 最多，共 $amount。';
  }

  @override
  String get fanlPatternTitle => '按星期统计的支出';

  @override
  String get fanlPatternSubtitle => '截至今天，一周中每天的平均支出';

  @override
  String fanlPatternSummary(DateTime weekday, String amount) {
    final intl.DateFormat weekdayDateFormat = intl.DateFormat.EEEE(localeName);
    final String weekdayString = weekdayDateFormat.format(weekday);

    return '$weekdayString的平均支出最高，每天 $amount。';
  }

  @override
  String fanlPatternRow(String average, String total, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days 天',
    );
    return '每天 $average，$_temp0共 $total';
  }

  @override
  String get fanlCompareTitle => '月度对比';

  @override
  String get fanlCompareSubtitle => '某月与上月的支出对比，按类别';

  @override
  String get fanlCompareMonthLabel => '对比月份';

  @override
  String get fanlNeedsCompare => '本月或上月有支出';

  @override
  String fanlCompareSummary(String after, String spendAfter, String before,
      String spendBefore, String change) {
    return '$after 支出 $spendAfter，$before 为 $spendBefore：$change。';
  }

  @override
  String fanlCompareMore(String amount, String percent) {
    return '多 $amount（$percent）';
  }

  @override
  String fanlCompareLess(String amount, String percent) {
    return '少 $amount（$percent）';
  }

  @override
  String fanlCompareMoreNoBase(String amount) {
    return '多 $amount，上月为零';
  }

  @override
  String get fanlCompareSame => '持平';

  @override
  String fanlCompareRow(String before, String after) {
    return '$before，之后 $after';
  }

  @override
  String fanlCompareNotOver(String month) {
    return '$month 尚未结束，天数比上月少。';
  }

  @override
  String fanlDrillButton(String category) {
    return '查看 $category 的交易';
  }

  @override
  String get fanlExportCsv => '导出 CSV';

  @override
  String get fanlExportTitle => '将趋势保存为 CSV';

  @override
  String get wkstTitle => '每周第一天';

  @override
  String get wkstBody => '日历的周视图和月视图、年度热力图以及按星期的图表都从这一天开始。';

  @override
  String wkstLanguage(DateTime day) {
    final intl.DateFormat dayDateFormat = intl.DateFormat.EEEE(localeName);
    final String dayString = dayDateFormat.format(day);

    return '跟随语言（$dayString）';
  }

  @override
  String wkstDay(DateTime day) {
    final intl.DateFormat dayDateFormat = intl.DateFormat.EEEE(localeName);
    final String dayString = dayDateFormat.format(day);

    return '$dayString';
  }

  @override
  String get tourWelcomeTitle => '欢迎使用 TaskFlow';

  @override
  String get tourWelcomeBody => '简单看看各项功能在哪里。大约一分钟，任何一步都可以停止。';

  @override
  String get tourNavTitle => '一切各有其位';

  @override
  String get tourNavBodyDesktop => '侧边栏包含“今天”“任务”以及你选择的每个模块。在设置中隐藏的模块不会显示。';

  @override
  String get tourNavBodyAndroid => '底部栏包含“今天”“任务”“日历”和“专注”。“更多”可打开其余全部内容。';

  @override
  String get tourCaptureTitle => '快速添加任何内容';

  @override
  String get tourCaptureBodyDesktop =>
      '“新建”会打开快速记录。输入带日期或标签的任务，例如“明天给 Sam 打电话 #家”。在任何地方都可以按 Ctrl+N。';

  @override
  String get tourCaptureBodyAndroid =>
      '添加按钮会打开快速记录。输入带日期或标签的任务，例如“明天给 Sam 打电话 #家”。';

  @override
  String get tourSearchTitle => '查找并跳转';

  @override
  String get tourSearchBodyDesktop =>
      '搜索可以查找任务、笔记和页面，也能执行命令。在任何地方按 Ctrl+K 即可打开。';

  @override
  String get tourSearchBodyAndroid => '搜索可以查找任务、笔记和页面，也能执行命令。';

  @override
  String get tourFocusTitle => '专注于一件事';

  @override
  String get tourFocusBody => '“专注”会为眼前的任务计时，并记录你的专注时段。';

  @override
  String get tourReplayTitle => '导览到此结束';

  @override
  String get tourReplayBody => '你可以随时在“设置”的“帮助”中再看一次。';

  @override
  String get tourOfferLabel => '导览邀请';

  @override
  String get tourOfferTitle => '第一次使用？';

  @override
  String get tourOfferBody => '用一分钟看看各项功能在哪里。任何一步都可以停止。';

  @override
  String get tourOfferStart => '开始导览';

  @override
  String get tourOfferLater => '以后再说';

  @override
  String get tourBubbleLabel => '导览';

  @override
  String tourStepCount(int current, int total) {
    return '第 $current 步，共 $total 步';
  }

  @override
  String get tourNotOnScreen => '这一部分目前不在屏幕上，因此没有高亮显示。';

  @override
  String get tourNext => '下一步';

  @override
  String get tourBack => '上一步';

  @override
  String get tourDone => '完成';

  @override
  String get tourSkip => '跳过导览';

  @override
  String get tourHelpStart => '开始导览';

  @override
  String get tourPaletteCommand => '开始导览';

  @override
  String get updChecking => '正在检查新版本…';

  @override
  String updUpToDate(String version, String build) {
    return '你使用的是最新版本 $version（构建 $build）。';
  }

  @override
  String get updOffline => '无法连接发布页面。请检查网络连接后重试。';

  @override
  String get updBadData => '发布页面有响应，但返回的不是 TaskFlow 能读取的版本信息。没有做任何更改。';

  @override
  String updServerError(int status) {
    return '发布页面返回错误（$status）。请稍后再试。';
  }

  @override
  String get updNoVersion => '无法读取已安装的版本，因此无法比较。';

  @override
  String updAvailable(String version) {
    return 'TaskFlow $version 已发布';
  }

  @override
  String updPublished(String date) {
    return '发布于 $date';
  }

  @override
  String get updNotesTitle => '更新内容';

  @override
  String get updNoNotes => '此版本没有更新说明。';

  @override
  String get updNoAsset => '此版本没有适用于本设备的文件。请查看发布页面。';

  @override
  String updSize(String size) {
    return '下载大小：$size';
  }

  @override
  String updChecksum(String hash) {
    return 'SHA-256：$hash';
  }

  @override
  String get updHowAndroid =>
      '“获取更新”会在浏览器中打开该文件。下载完成后打开它，Android 会在安装前询问你。如需确认文件无误，请对比上面的 SHA-256。';

  @override
  String get updHowDesktop =>
      '“获取更新”会在浏览器中打开安装程序。下载完成后运行它，你的数据会保留原处。如需确认文件无误，请对比上面的 SHA-256。';

  @override
  String get updGet => '获取更新';

  @override
  String get updOpenPage => '打开发布页面';

  @override
  String get updOpenFailed => '无法打开浏览器。没有下载任何内容。';

  @override
  String updLastChecked(String when) {
    return '上次检查：$when';
  }

  @override
  String get updAutoLabel => '每周检查一次更新';

  @override
  String get updPrivacy =>
      '检查只会从发布页面下载一个很小的版本文件。不会发送任何关于你、本设备或你的数据的信息。每周检查默认关闭，除非你开启。';

  @override
  String updToast(String version) {
    return 'TaskFlow $version 已发布。';
  }

  @override
  String get updToastAction => '查看';

  @override
  String get updPaletteCommand => '检查更新';

  @override
  String get vmodelTitle => '语音输入';

  @override
  String get vmodelBack => '返回设置';

  @override
  String get vmodelRowTitle => '语音输入';

  @override
  String get vmodelRowBody => '在快速记录中说出任务，在本设备上识别';

  @override
  String get vmodelKeywords => '语音 说话 麦克风 听写 模型 下载 离线';

  @override
  String get vmodelUnsupportedTitle => '本设备不可用';

  @override
  String get vmodelUnsupportedBody => '在此版本中，语音输入仅适用于 Android。打字输入照常可用。';

  @override
  String get vmodelSwitchTitle => '语音输入';

  @override
  String get vmodelSwitchBody =>
      '默认关闭，需要你手动开启。开启后，快速记录中的“说话”会开始聆听，你可以在使用前检查文字。';

  @override
  String get vmodelSwitchLabel => '使用语音输入';

  @override
  String get vmodelSaveFailed => '无法保存此更改。没有做任何更改。';

  @override
  String get vmodelNeedsModel => '语音输入已开启，但需要先下载下方的语音模型。';

  @override
  String get vmodelModelTitle => '语音模型';

  @override
  String vmodelModelBody(String size) {
    return '语音由一个 $size 的模型在本设备上识别。它不包含在应用中：只有在你要求时才会从 Hugging Face（无法访问时使用其镜像）下载一次，并在使用前进行校验。';
  }

  @override
  String get vmodelStatusChecking => '正在检查模型…';

  @override
  String get vmodelStatusMissing => '尚未下载。';

  @override
  String vmodelStatusDownloading(String received, String total) {
    return '正在下载：$received / $total';
  }

  @override
  String vmodelStatusInstalled(String size) {
    return '已下载并校验（$size）。语音输入无需联网即可使用。';
  }

  @override
  String get vmodelFailedOffline => '下载无法连接模型服务器。没有保留任何文件。请检查网络连接后重试。';

  @override
  String get vmodelFailedChecksum => '下载的文件与预期不符，已被丢弃。请重试。';

  @override
  String get vmodelFailedStorage => '无法在本设备上存储模型。请释放一些空间后重试。';

  @override
  String get vmodelFailedCancelled => '下载已取消。没有保留任何文件。';

  @override
  String get vmodelProgressLabel => '下载进度';

  @override
  String vmodelDownload(String size) {
    return '下载模型（$size）';
  }

  @override
  String get vmodelCancel => '取消下载';

  @override
  String get vmodelDelete => '删除模型';

  @override
  String get vmodelConsentTitle => '下载语音模型？';

  @override
  String get vmodelConsentConfirm => '下载';

  @override
  String get vmodelConsentCancel => '暂不';

  @override
  String get vmodelDeleteTitle => '删除语音模型？';

  @override
  String get vmodelDeleteBody => '在你重新下载模型之前，语音输入将无法使用。你的任务不受影响。';

  @override
  String get vmodelDeleteConfirm => '删除';

  @override
  String get vmodelPrivacyTitle => '你的语音如何处理';

  @override
  String get vmodelPrivacyBody =>
      '音频在本设备上转成文字后即被丢弃。它不会被保存，不会被发送到任何地方，也不会在后台录音。只会保留你确认的文字，作为任务内容。';

  @override
  String get vmodelPanelOff => '语音输入已关闭。请在“设置”的“语音输入”中开启。打字输入照常可用。';

  @override
  String get vmodelPanelNoModel => '语音输入需要语音模型，但尚未下载。打字输入照常可用。';

  @override
  String get vmodelPanelOpenSettings => '打开语音设置';

  @override
  String get vmodelPaletteCommand => '语音输入设置';

  @override
  String get vmodelLanguageTitle => '你说的语言';

  @override
  String get vmodelLanguageBody => '每种语言都有自己的语音模型，在你需要时单独下载。';

  @override
  String vmodelLanguageAuto(String language) {
    return '与应用相同：$language';
  }

  @override
  String vmodelLanguageAutoFallback(String language) {
    return '与应用相同：$language 没有语音模型，因此使用英语';
  }

  @override
  String vmodelLanguageNone(String language) {
    return '$language 没有语音模型：TaskFlow 使用的离线引擎 sherpa-onnx 目前还没有发布该语言的流式模型。请选择另一种说话语言，或直接输入。';
  }

  @override
  String get vmodelLanguageLocked => '请先完成或取消下载，再选择其他语言。';

  @override
  String vmodelUnderstandsOne(String language) {
    return '此模型可识别$language。';
  }

  @override
  String get vmodelUnderstandsMulti =>
      '此模型可识别阿拉伯语、中文、英语、印度尼西亚语、日语、俄语、泰语和越南语。它很大，因为包含了所有这些语言。';

  @override
  String vmodelConsentFor(
      String language, String size, String host, String mirror) {
    return 'TaskFlow 将从 $host 下载$language语音模型（$size）；如果无法访问，则从 $mirror 下载。如果流量有限，请使用 Wi-Fi。之后语音会在本设备上识别：音频从不离开设备，也从不保存。只有在你按下“说话”时才会请求麦克风权限。';
  }

  @override
  String get appblockLimitsTitle => '应用屏蔽能做什么、不能做什么';

  @override
  String get appblockLimitsDoes =>
      '专注时段进行期间，TaskFlow 大约每秒检查一次当前打开的应用。如果它在你的列表中，会有一条提示覆盖它，并提供返回 TaskFlow 的按钮。';

  @override
  String get appblockLimitsDelay => '被屏蔽的应用可能会在提示出现前短暂显示。';

  @override
  String get appblockLimitsProcess =>
      '它只在 TaskFlow 运行时有效，专注计时器会让它保持运行。如果 Android 关闭了 TaskFlow，屏蔽就会停止。';

  @override
  String get appblockLimitsSites => '任何浏览器中的网站都不会被屏蔽。';

  @override
  String get appblockLimitsEscape =>
      '这只是提醒，而不是锁定：你随时可以结束专注时段、使用临时放行，或在系统设置中收回权限。';

  @override
  String get appblockChoose => '选择应用';

  @override
  String get appblockPickerTitle => '选择要屏蔽的应用';

  @override
  String get appblockPickerBody =>
      '你打开的应用会在专注时段内被屏蔽；如果设置了屏蔽时间表，在时间表内也会被屏蔽（屏蔽开关打开时）。';

  @override
  String get appblockPickerSearch => '搜索应用';

  @override
  String get appblockPickerClear => '清除搜索';

  @override
  String get appblockPickerLoading => '正在加载应用';

  @override
  String get appblockPickerFailed => '无法列出本设备上的应用。你仍可以在列表中输入包名。';

  @override
  String get appblockPickerNoMatch => '没有匹配的应用。';

  @override
  String appblockPickerRow(String label, String package) {
    return '$label（$package）';
  }

  @override
  String get appblockPickerDone => '完成';

  @override
  String get appblockScreenTitle => '暂时被屏蔽';

  @override
  String get appblockScreenBody => '此应用目前在你的屏蔽列表中。返回 TaskFlow，或在那里使用临时放行打开它。';

  @override
  String get appblockScreenBack => '返回 TaskFlow';

  @override
  String get appblockScheduleTitle => '按时间表屏蔽';

  @override
  String get appblockScheduleBody => '在这些日期和时段也屏蔽列表中的应用，无需专注时段。上方的屏蔽开关必须打开。';

  @override
  String get appblockScheduleToggle => '使用时间表';

  @override
  String get appblockScheduleDays => '日期';

  @override
  String get appblockScheduleFrom => '开始';

  @override
  String get appblockScheduleUntil => '结束';

  @override
  String get appblockScheduleOvernight => '结束时间早于开始时间，因此每个时段会跨过午夜持续到第二天。';

  @override
  String get appblockScheduleNoDays => '请至少选择一天。';

  @override
  String get appblockScheduleSame => '开始和结束时间相同，因此时间表不会屏蔽任何内容。';

  @override
  String appblockScheduleNow(DateTime time) {
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return '时间表正在生效，直到 $timeString。';
  }

  @override
  String appblockScheduleNext(String when) {
    return '下次按时间表屏蔽：$when。';
  }

  @override
  String get appblockScheduleLimit =>
      '按时间表屏蔽仅在 TaskFlow 运行时有效。在专注时段之外，没有任何机制让它保持运行，因此 Android 可能会关闭它，之后在你再次打开 TaskFlow 之前不会屏蔽任何内容。';

  @override
  String get appblockScheduleLocked => '时间表生效期间，严格模式会锁定它。';
}
