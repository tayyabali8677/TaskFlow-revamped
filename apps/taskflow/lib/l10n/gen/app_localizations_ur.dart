// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Urdu (`ur`).
class AppLocalizationsUr extends AppLocalizations {
  AppLocalizationsUr([String locale = 'ur']) : super(locale);

  @override
  String get appName => 'TaskFlow';

  @override
  String get destToday => 'آج';

  @override
  String get destInbox => 'ان باکس';

  @override
  String get destTasks => 'کام';

  @override
  String get destCalendar => 'کیلنڈر';

  @override
  String get destProjects => 'منصوبے';

  @override
  String get destHabits => 'عادات';

  @override
  String get destFocus => 'توجہ';

  @override
  String get destNotes => 'نوٹس';

  @override
  String get destFinance => 'مالیات';

  @override
  String get destAnalytics => 'تجزیہ';

  @override
  String get destAutomations => 'آٹومیشنز';

  @override
  String get destSettings => 'ترتیبات';

  @override
  String get navMore => 'مزید';

  @override
  String get navPrimaryLabel => 'مرکزی نیویگیشن';

  @override
  String get navCollapseSidebar => 'سائیڈ بار سمیٹیں';

  @override
  String get navExpandSidebar => 'سائیڈ بار کھولیں';

  @override
  String navInboxCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ان باکس میں $count کام',
      one: 'ان باکس میں $count کام',
    );
    return '$_temp0';
  }

  @override
  String get navMoreSheetTitle => 'مزید مقامات';

  @override
  String get shellSearchHint => 'کام، نوٹس، منصوبے تلاش کریں';

  @override
  String get shellSearchClear => 'تلاش صاف کریں';

  @override
  String get shellNewAction => 'نیا';

  @override
  String get shellCaptureTitle => 'فوری اضافہ';

  @override
  String get shellCaptureBody => 'فوری اندراج بعد کے مرحلے میں آئے گا۔';

  @override
  String get shellCaptureClose => 'بند کریں';

  @override
  String get todayTitle => 'آج';

  @override
  String todayDate(DateTime date) {
    final intl.DateFormat dateDateFormat =
        intl.DateFormat.MMMMEEEEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String get todayOverdue => 'تاخیر شدہ';

  @override
  String get todayDueToday => 'آج کی مقررہ تاریخ';

  @override
  String todayTaskCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کام',
      one: '$count کام',
    );
    return '$_temp0';
  }

  @override
  String todayDueOn(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'مقررہ تاریخ $dateString';
  }

  @override
  String get todayEmptyNewTitle => 'آپ کا دن یہاں سے شروع ہوتا ہے';

  @override
  String get todayEmptyNew =>
      'آج کی فہرست میں وہ کام آتے ہیں جو ابھی کرنے ہیں اور جو دیر سے چل رہے ہیں۔ اوپر کوئی کام شامل کریں تو وہ یہاں نظر آئے گا۔';

  @override
  String get todayEmptyNothingDueTitle => 'آج کوئی کام باقی نہیں';

  @override
  String get todayEmptyNothingDue =>
      'آج کسی کام کی مقررہ تاریخ نہیں اور کوئی تاخیر شدہ بھی نہیں۔ مقررہ تاریخ والے کام اسی دن یہاں نظر آتے ہیں۔';

  @override
  String get todayAllDoneTitle => 'آج کا سارا کام ہو گیا';

  @override
  String get todayAllDone => 'جو کچھ آج کرنا تھا وہ مکمل ہو چکا ہے۔';

  @override
  String get todayLoadErrorTitle => 'آج کی فہرست نہیں کھل سکی';

  @override
  String get todayLoadError =>
      'آپ کے کام محفوظ ہیں۔ دوبارہ کوشش کریں، اور اگر بار بار ہو تو TaskFlow دوبارہ چلائیں۔';

  @override
  String get todayRetry => 'دوبارہ کوشش کریں';

  @override
  String get todayQuickAddLabel => 'آج کے لیے کام شامل کریں';

  @override
  String get todayQuickAddHint => 'آج کے لیے کام شامل کریں';

  @override
  String get todayQuickAddButton => 'شامل کریں';

  @override
  String get todayQuickAddFailed => 'کام شامل نہیں ہو سکا۔';

  @override
  String get todayCompleteFailed => 'کام اپ ڈیٹ نہیں ہو سکا۔';

  @override
  String priorityLabel(String level) {
    return 'ترجیح: ⁨$level⁩';
  }

  @override
  String get priorityVeryHigh => 'بہت زیادہ';

  @override
  String get priorityHigh => 'زیادہ';

  @override
  String get priorityMedium => 'درمیانی';

  @override
  String get priorityLow => 'کم';

  @override
  String get priorityVeryLow => 'بہت کم';

  @override
  String get placeholderComingSoon => 'یہ حصہ بعد کے مرحلے میں آئے گا۔';

  @override
  String get settingsAboutTitle => 'تعارف';

  @override
  String settingsVersionRow(String version) {
    return 'ورژن ⁨$version⁩';
  }

  @override
  String get spikeNotifTitle => 'اطلاع کی جانچ';

  @override
  String get spikeNotifIntro =>
      'ان یاد دہانیوں کی ڈویلپر جانچ جو TaskFlow بند ہونے پر بھی بجتی ہیں۔ ایک مقرر کریں، پھر ایپ کو مکمل بند کر دیں۔';

  @override
  String get spikeRequestPermission => 'اجازت مانگیں';

  @override
  String get spikeFireIn10s => '10 سیکنڈ میں یاد دلائیں';

  @override
  String get spikeFireIn2m => '2 منٹ میں یاد دلائیں';

  @override
  String get spikeCancelAll => 'مقررہ یاد دہانیاں منسوخ کریں';

  @override
  String get spikeActionOpen => 'کھولیں';

  @override
  String get spikeActionDone => 'مکمل';

  @override
  String get spikeReminderTitle => 'TaskFlow کی آزمائشی یاد دہانی';

  @override
  String get spikeReminderBody =>
      'اگر آپ ایپ بند ہونے پر بھی یہ پڑھ سکتے ہیں تو شیڈولنگ ٹھیک کام کر رہی ہے۔';

  @override
  String spikePermissionResult(String result) {
    return 'اجازت: ⁨$result⁩';
  }

  @override
  String spikeScheduled(String time, int count) {
    return '⁨$time⁩ کے لیے مقرر ہو گئی۔ زیر انتظار: $count۔';
  }

  @override
  String spikeCancelled(int count) {
    return 'منسوخ ہو گئی۔ زیر انتظار: $count۔';
  }

  @override
  String spikeActivated(String location, String action) {
    return 'یاد دہانی سے کھلا: ⁨$location⁩، عمل: ⁨$action⁩';
  }

  @override
  String get spikeActionNone => 'کوئی نہیں';

  @override
  String spikeError(String message) {
    return 'ناکام: ⁨$message⁩';
  }

  @override
  String get bootstrapErrorTitle => 'TaskFlow شروع نہیں ہو سکا';

  @override
  String get bootstrapErrorBody =>
      'ڈیٹا بیس نہیں کھل سکا۔ کچھ بھی تبدیل نہیں ہوا۔ دوبارہ کوشش کریں، اور اگر بار بار ہو تو اپنا آلہ دوبارہ چلائیں۔';

  @override
  String get routeNotFoundTitle => 'صفحہ نہیں ملا';

  @override
  String get routeUnavailableTitle => 'یہ اب دستیاب نہیں';

  @override
  String get routeUnavailableBody =>
      'ہو سکتا ہے اسے حذف کر دیا گیا ہو، یا لنک پرانا ہو۔';

  @override
  String get routeUnavailableGoToTasks => 'کاموں پر جائیں';

  @override
  String get routeUnavailableGoToProjects => 'منصوبوں پر جائیں';

  @override
  String routeNotFoundBody(String location) {
    return '⁨$location⁩ پر کوئی صفحہ موجود نہیں۔';
  }

  @override
  String get commonClose => 'بند کریں';

  @override
  String get commonUnsavedTitle => 'تبدیلیاں رد کریں؟';

  @override
  String get commonUnsavedMessage =>
      'آپ کی تبدیلیاں محفوظ نہیں ہوئیں۔ ابھی چلے گئے تو وہ ضائع ہو جائیں گی۔';

  @override
  String get commonUnsavedDiscard => 'رد کریں';

  @override
  String get commonUnsavedKeepEditing => 'ترمیم جاری رکھیں';

  @override
  String get commonUnsavedSave => 'محفوظ کریں';

  @override
  String get commonLoading => 'لوڈ ہو رہا ہے';

  @override
  String get commonDismiss => 'ہٹائیں';

  @override
  String get commonBackToTasks => 'کاموں پر واپس جائیں';

  @override
  String get commonBackToProjects => 'منصوبوں پر واپس';

  @override
  String get errorGenericTitle => 'یہ سکرین لوڈ نہیں ہو سکی';

  @override
  String get errorGenericBody =>
      'آپ کا ڈیٹا محفوظ ہے۔ دوبارہ کوشش کریں، اور اگر بار بار ہو تو TaskFlow دوبارہ چلائیں۔';

  @override
  String get errorComponentTitle => 'یہ حصہ لوڈ نہیں ہو سکا';

  @override
  String get errorRetry => 'دوبارہ کوشش کریں';

  @override
  String get errorRetrying => 'دوبارہ کوشش ہو رہی ہے';

  @override
  String get errorGoBack => 'واپس جائیں';

  @override
  String get errorWriteFailed =>
      'وہ تبدیلی محفوظ نہیں ہو سکی۔ اسے پہلے جیسا کر دیا گیا۔';

  @override
  String get undoAction => 'واپس کریں';

  @override
  String get undoDone => 'واپس کر دیا گیا۔';

  @override
  String get undoChanged =>
      'اس کے بعد یہ چیز بدل چکی ہے، اس لیے واپسی چھوڑ دی گئی۔';

  @override
  String get undoExpired => 'اسے واپس کرنے کا وقت گزر چکا ہے۔';

  @override
  String get undoTagNameTaken =>
      'اس نام کا ٹیگ اب موجود ہے، اس لیے واپسی چھوڑ دی گئی۔';

  @override
  String get undoFailed => 'وہ تبدیلی واپس نہیں ہو سکی۔';

  @override
  String get recurrenceTitle => 'دہرائے جانے والے کام';

  @override
  String get remindersChannelName => 'یاد دہانیاں';

  @override
  String get remindersChannelDescription => 'کام اور عادت کی یاد دہانیاں';

  @override
  String get settingsAppearanceTitle => 'ظاہری شکل';

  @override
  String get settingsDataTitle => 'ڈیٹا اور بیک اپ';

  @override
  String get settingsDataRowTitle => 'بیک اپ اور امپورٹ';

  @override
  String get settingsDataRowBody =>
      'بیک اپ بنائیں، بحال کریں، اور پرانی ایپ سے ڈیٹا لائیں۔';

  @override
  String get settingsDataRowBackupFailed =>
      'آخری خودکار بیک اپ مکمل نہیں ہوا۔ تفصیل کے لیے کھولیں۔';

  @override
  String get dataBackupBackToSettings => 'ترتیبات پر واپس';

  @override
  String get dataBackupTitle => 'ڈیٹا اور بیک اپ';

  @override
  String get backupSectionTitle => 'بیک اپ';

  @override
  String backupLocation(String path) {
    return 'بیک اپ اس آلے میں ⁨$path⁩ میں رکھے جاتے ہیں۔';
  }

  @override
  String backupKeepNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'TaskFlow سب سے نئے $count بیک اپ رکھتا ہے۔',
      one: 'TaskFlow سب سے نیا بیک اپ رکھتا ہے۔',
    );
    return '$_temp0';
  }

  @override
  String backupLastBackup(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'آخری بیک اپ: $dateString';
  }

  @override
  String get backupNever => 'ابھی تک کوئی بیک اپ نہیں۔';

  @override
  String backupNoticeAge(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days دن',
      one: '1 دن',
    );
    return 'آخری بیک اپ $_temp0 پہلے ہوا۔';
  }

  @override
  String backupNoticeAgeLocal(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days دن',
      one: '1 دن',
    );
    return 'آخری بیک اپ $_temp0 پہلے ہوا۔ آپ کا ڈیٹا صرف اسی آلے پر ہے۔';
  }

  @override
  String get backupNoticeNeverLocal =>
      'ابھی تک کوئی بیک اپ نہیں۔ آپ کا ڈیٹا صرف اسی آلے پر ہے۔';

  @override
  String get backupNoticeLater => 'ابھی نہیں';

  @override
  String backupAutoLabel(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days دن',
      one: 'دن',
    );
    return 'ہر $_temp0 بعد خودکار بیک اپ بنائیں';
  }

  @override
  String backupAutoFailed(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString کا خودکار بیک اپ مکمل نہیں ہوا۔ TaskFlow کل دوبارہ کوشش کرے گا۔';
  }

  @override
  String get backupNowButton => 'ابھی بیک اپ بنائیں';

  @override
  String get backupExportButton => 'فائل میں ایکسپورٹ کریں';

  @override
  String get backupRestoreFileButton => 'فائل سے بحال کریں';

  @override
  String get backupBusyBackingUp => 'بیک اپ بن رہا ہے';

  @override
  String get backupBusyExporting => 'ایکسپورٹ تیار ہو رہی ہے';

  @override
  String get backupBusyRestoring => 'بحال ہو رہا ہے۔ ایپ بند نہ کریں۔';

  @override
  String get backupListTitle => 'اس آلے کے بیک اپ';

  @override
  String get backupEmptyTitle => 'ابھی تک کوئی بیک اپ نہیں';

  @override
  String get backupEmptyBody => 'پہلا بیک اپ بنانے کے لیے ابھی بیک اپ بنائیں۔';

  @override
  String backupEntryWhen(DateTime date, DateTime time) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return '$dateString، $timeString بجے';
  }

  @override
  String get backupVerified => 'تصدیق شدہ';

  @override
  String get backupDamaged => 'خراب';

  @override
  String get backupRestoreButton => 'بحال کریں';

  @override
  String get backupRestoreDamagedReason =>
      'یہ بیک اپ خراب ہے اور بحال نہیں ہو سکتا۔';

  @override
  String get backupLoadError => 'بیک اپ کی فہرست نہیں پڑھی جا سکی۔';

  @override
  String sizeBytes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count بائٹس',
      one: '1 بائٹ',
    );
    return '$_temp0';
  }

  @override
  String sizeKilobytes(String value) {
    return '⁨$value⁩ KB';
  }

  @override
  String sizeMegabytes(String value) {
    return '⁨$value⁩ MB';
  }

  @override
  String get noticeBackedUp => 'بیک اپ محفوظ ہو گیا۔';

  @override
  String get noticeBackupFailed =>
      'بیک اپ محفوظ نہیں ہو سکا۔ آپ کا ڈیٹا جوں کا توں ہے۔';

  @override
  String get noticeExported => 'بیک اپ ایکسپورٹ ہو گیا۔';

  @override
  String get noticeExportFailed =>
      'فائل محفوظ نہیں ہو سکی۔ کوئی اور جگہ چنیں اور دوبارہ کوشش کریں۔';

  @override
  String noticeRestored(int count, DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ریکارڈ',
      one: '1 ریکارڈ',
    );
    return '$dateString کے بیک اپ سے $_temp0 بحال ہو گئے۔';
  }

  @override
  String get noticeRestoreFailed =>
      'بحالی مکمل نہیں ہوئی۔ آپ کا ڈیٹا نہیں بدلا۔';

  @override
  String get noticeSafetyFailed =>
      'بحالی رک گئی: پہلے آپ کے موجودہ ڈیٹا کا بیک اپ نہیں بن سکا۔ آپ کا ڈیٹا نہیں بدلا۔';

  @override
  String get noticeOpenFailed => 'فائل نہیں کھل سکی۔';

  @override
  String get noticeFileTooLarge =>
      'یہ فائل TaskFlow کے بیک اپ کے لیے بہت بڑی ہے۔ کچھ نہیں بدلا۔';

  @override
  String get backupRejectCorrupt => 'یہ فائل خراب ہے اور پڑھی نہیں جا سکتی۔';

  @override
  String get backupRejectNotABackup => 'یہ TaskFlow کی بیک اپ فائل نہیں ہے۔';

  @override
  String get backupRejectNewer =>
      'یہ بیک اپ TaskFlow کے نئے ورژن نے بنایا تھا۔ اسے بحال کرنے کے لیے ایپ اپ ڈیٹ کریں۔';

  @override
  String get backupRejectChecksum =>
      'یہ بیک اپ سالمیت کی جانچ میں ناکام رہا۔ فائل خراب ہے یا اس میں ترمیم کی گئی ہے۔';

  @override
  String get backupRejectInconsistent =>
      'یہ بیک اپ TaskFlow کے اس ورژن سے میل نہیں کھاتا۔';

  @override
  String get backupRejectRejected => 'یہ بیک اپ لاگو نہیں ہو سکا۔';

  @override
  String backupRejectedNothingChanged(String reason) {
    return '⁨$reason⁩ کچھ نہیں بدلا۔';
  }

  @override
  String get restoreDialogTitle => 'اس آلے کا سارا ڈیٹا بدل دیں؟';

  @override
  String restoreDialogBody(DateTime date, int count) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ریکارڈ',
      one: '1 ریکارڈ',
    );
    return 'اس آلے پر TaskFlow کا سارا ڈیٹا $dateString کے بیک اپ سے بدل دیا جائے گا، جس میں $_temp0 ہیں۔ اس کے بعد آپ نے جو کچھ شامل یا تبدیل کیا ہے وہ ختم ہو جائے گا۔';
  }

  @override
  String get restoreDialogSafety =>
      'کچھ بھی بدلنے سے پہلے TaskFlow آپ کے موجودہ ڈیٹا کا بیک اپ خود بخود محفوظ کر لیتا ہے، تاکہ آپ واپس جا سکیں۔';

  @override
  String restoreDialogTypePrompt(String word) {
    return 'تصدیق کے لیے \"⁨$word⁩\" لکھیں';
  }

  @override
  String get restoreConfirmWord => 'restore';

  @override
  String get restoreDialogDisabledReason =>
      'یہ بٹن چالو کرنے کے لیے اوپر دیا گیا لفظ لکھیں۔';

  @override
  String get restoreDialogConfirm => 'سارا ڈیٹا بدل دیں';

  @override
  String get dialogCancel => 'منسوخ کریں';

  @override
  String get importSectionTitle => 'پرانے TaskFlow سے امپورٹ';

  @override
  String get importIntro =>
      'پرانی ایپ کی ایکسپورٹ کردہ فائل چنیں۔ کچھ بھی محفوظ ہونے سے پہلے آپ کو ٹھیک نظر آئے گا کہ کیا بدلے گا۔';

  @override
  String get importChooseButton => 'فائل چنیں';

  @override
  String get importPickerTitle => 'TaskFlow کی ایکسپورٹ چنیں';

  @override
  String get importReading => 'فائل پڑھی جا رہی ہے';

  @override
  String get importErrNotJson =>
      'یہ TaskFlow کی ایکسپورٹ نہیں ہے: اسے JSON کے طور پر نہیں پڑھا جا سکا۔';

  @override
  String get importErrNotGzip =>
      'یہ فائل دبائی ہوئی لگتی ہے مگر کھولی نہیں جا سکی۔ ہو سکتا ہے یہ خراب ہو۔';

  @override
  String get importErrNotAnObject =>
      'یہ TaskFlow کی ایکسپورٹ نہیں ہے: اس میں ڈیٹا آبجیکٹ نہیں ہے۔';

  @override
  String get importErrMissingVersion =>
      'اس فائل میں ایکسپورٹ کا ورژن نہیں ہے، اس لیے یہ TaskFlow کی ایکسپورٹ نہیں ہے۔';

  @override
  String get importErrUnsupportedVersion =>
      'اس ایکسپورٹ کا ورژن اس ایپ کے لیے ناقابل مطالعہ ہے۔ پرانی ایپ سے دوبارہ ایکسپورٹ کریں۔';

  @override
  String get importErrMissingTasks =>
      'اس فائل میں کاموں کا حصہ نہیں ہے، اس لیے یہ TaskFlow کی مکمل ایکسپورٹ نہیں ہے۔';

  @override
  String get importErrWrongCollectionType =>
      'اس فائل کے ایک حصے کی ساخت غلط ہے۔ ہو سکتا ہے فائل خراب ہو۔';

  @override
  String get importErrTooLarge =>
      'یہ فائل کسی بھی TaskFlow ایکسپورٹ سے کہیں بڑی ہے اور کھولی نہیں گئی۔';

  @override
  String get importErrUnknown => 'فائل نہیں کھل سکی۔';

  @override
  String get importErrNothingChanged => 'کچھ نہیں بدلا۔';

  @override
  String get importRunFailedTitle => 'امپورٹ شروع نہیں ہو سکی';

  @override
  String get importRunFailedBody =>
      'کچھ محفوظ نہیں ہوا۔ آپ کا ڈیٹا جوں کا توں ہے۔ دوبارہ کوشش کریں، اور اگر بار بار ہو تو TaskFlow دوبارہ چلائیں۔';

  @override
  String get importChooseAnother => 'دوسری فائل چنیں';

  @override
  String get importCheckingTitle => 'جانچ ہو رہی ہے کہ کیا بدلے گا';

  @override
  String get importCancel => 'منسوخ کریں';

  @override
  String get importPhasePlanning => 'ریکارڈ پڑھے جا رہے ہیں';

  @override
  String get importPhaseArchiving => 'فائل کی نقل رکھی جا رہی ہے';

  @override
  String get importPhaseWriting => 'ریکارڈ محفوظ ہو رہے ہیں';

  @override
  String get importPhaseReconciling => 'اکاؤنٹ کے بیلنس جانچے جا رہے ہیں';

  @override
  String get importPhaseCommitting => 'مکمل ہو رہا ہے';

  @override
  String importProgressCount(int done, int total) {
    return '$total میں سے $done';
  }

  @override
  String get importReviewTitle => 'امپورٹ کے لیے تیار';

  @override
  String importFileLine(String name, String size) {
    return '⁨$name⁩، ⁨$size⁩';
  }

  @override
  String importExportedOn(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'ایکسپورٹ کی تاریخ $dateString';
  }

  @override
  String importExportVersion(int version) {
    return 'ایکسپورٹ کا ورژن $version';
  }

  @override
  String importReadCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'فائل میں $count ریکارڈ',
      one: 'فائل میں 1 ریکارڈ',
    );
    return '$_temp0';
  }

  @override
  String importDeferred(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ریکارڈ ایسی خصوصیات سے تعلق رکھتے ہیں',
      one: '1 ریکارڈ ایسی خصوصیت سے تعلق رکھتا ہے',
    );
    return '$_temp0 جو بعد کے مرحلے میں آئیں گی۔ وہ آپ کی اصل فائل میں رہتے ہیں اور ابھی امپورٹ نہیں ہوتے۔';
  }

  @override
  String get importChangesTitle => 'کیا بدلے گا';

  @override
  String get importRecordsTitle => 'ریکارڈ';

  @override
  String importCountNew(int count) {
    return '$count نئے';
  }

  @override
  String importCountUpdated(int count) {
    return '$count اپ ڈیٹ';
  }

  @override
  String importCountUnchanged(int count) {
    return '$count بغیر تبدیلی';
  }

  @override
  String importCountSkipped(int count) {
    return '$count چھوڑے گئے';
  }

  @override
  String importWarningsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count انتباہات',
      one: '1 انتباہ',
      zero: 'کوئی انتباہ نہیں',
    );
    return '$_temp0';
  }

  @override
  String importWarningsMore(int count) {
    return 'اور $count مزید، محفوظ رپورٹ میں درج ہیں';
  }

  @override
  String importMissingFromFile(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'پہلے امپورٹ کیے گئے $count ریکارڈ اس فائل میں نہیں ہیں۔ وہ رکھے جائیں گے۔',
      one: 'پہلے امپورٹ کیا گیا 1 ریکارڈ اس فائل میں نہیں ہے۔ وہ رکھا جائے گا۔',
    );
    return '$_temp0';
  }

  @override
  String get importAllUnchangedTitle => 'سب کچھ پہلے ہی امپورٹ ہو چکا ہے';

  @override
  String importAllUnchangedBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تمام $count ریکارڈ',
      one: '1 ریکارڈ',
    );
    return 'اس فائل کے $_temp0 پہلے ہی TaskFlow میں موجود ہیں اور بدلے نہیں ہیں۔ امپورٹ کرنے کو کچھ نہیں۔';
  }

  @override
  String get importNothingNewTitle => 'امپورٹ کرنے کو کچھ نیا نہیں';

  @override
  String get importNothingNewBody =>
      'اس فائل کا ہر ریکارڈ پہلے ہی TaskFlow میں ہے، یا یہاں حذف یا تبدیل ہو چکا ہے اور اسے چھوڑ دیا گیا ہے۔';

  @override
  String get importConfirmButton => 'امپورٹ کریں';

  @override
  String get importDoneButton => 'مکمل';

  @override
  String get importConfirmTitle => 'TaskFlow میں امپورٹ کریں؟';

  @override
  String importConfirmBody(int created, int updated) {
    String _temp0 = intl.Intl.pluralLogic(
      created,
      locale: localeName,
      other: '$created نئے ریکارڈ',
      one: '1 نیا ریکارڈ',
    );
    String _temp1 = intl.Intl.pluralLogic(
      updated,
      locale: localeName,
      other: '$updated اپ ڈیٹ شدہ ریکارڈ',
      one: '1 اپ ڈیٹ شدہ ریکارڈ',
    );
    return '$_temp0 اور $_temp1 محفوظ ہوں گے۔ آپ کا موجودہ ڈیٹا برقرار رہے گا۔ کچھ غلط ہوا تو کچھ بھی محفوظ نہیں ہوگا۔';
  }

  @override
  String get importRunningTitle => 'امپورٹ ہو رہا ہے';

  @override
  String get importResultDoneTitle => 'امپورٹ مکمل ہو گیا';

  @override
  String get importResultDoneBody => 'آپ کا ڈیٹا محفوظ ہو گیا۔';

  @override
  String get importResultFailedTitle => 'امپورٹ ناکام رہا';

  @override
  String get importResultFailedBody =>
      'کچھ محفوظ نہیں ہوا۔ آپ کا ڈیٹا جوں کا توں ہے۔';

  @override
  String get importResultCancelledTitle => 'امپورٹ منسوخ ہو گیا';

  @override
  String get importResultCancelledBody =>
      'کچھ محفوظ نہیں ہوا۔ آپ کا ڈیٹا جوں کا توں ہے۔';

  @override
  String get importBlockedTitle => 'امپورٹ رک گیا: بیلنس میل نہیں کھاتے';

  @override
  String importBlockedBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count اکاؤنٹس کے بیلنس',
      one: '1 اکاؤنٹ کا بیلنس',
    );
    return '$_temp0 پرانی ایپ سے میل نہیں کھاتے۔ کچھ محفوظ نہیں ہوا۔';
  }

  @override
  String get importBlockedHelp =>
      'عموماً پرانی ایپ کا کوئی ریکارڈ ٹھیک ٹھیک امپورٹ نہیں ہو سکا ہوتا، مثلاً ایسی رقم جس میں پیسے کے بھی حصے ہوں۔ اسے بند کر کے پرانی ایپ میں درست کریں، یا اگر فرق سمجھتے ہیں تو پھر بھی امپورٹ کریں۔';

  @override
  String get importBlockedClose => 'بند کریں';

  @override
  String get importOverrideButton => 'پھر بھی امپورٹ کریں';

  @override
  String get importOverrideTitle => 'بیلنس میل نہ کھانے کے باوجود امپورٹ کریں؟';

  @override
  String get importOverrideBody =>
      'اس امپورٹ کے بعد جن بیلنسوں پر میل نہ کھانے کا نشان ہے وہ پرانی ایپ سے مختلف ہوں گے۔ وہ جیسے ہیں ویسے ہی محفوظ ہوں گے، اور رپورٹ میں لکھا جائے گا کہ یہ آپ نے خود چنا۔ یہ تجویز کردہ انتخاب نہیں ہے۔';

  @override
  String get importOverrideAck =>
      'میں سمجھتا ہوں کہ بیلنس پرانی ایپ سے میل نہیں کھائیں گے';

  @override
  String get importOverrideDisabledReason =>
      'یہ بٹن چالو کرنے کے لیے اوپر والا خانہ نشان زد کریں۔';

  @override
  String get importOverrideConfirm => 'پھر بھی امپورٹ کریں';

  @override
  String get reconTitle => 'اکاؤنٹ کے بیلنس';

  @override
  String reconAccountFallback(int number) {
    return 'اکاؤنٹ $number';
  }

  @override
  String get reconStatusMatch => 'پرانی ایپ سے میل کھاتا ہے';

  @override
  String get reconStatusDrift =>
      'میل کھاتا ہے، مگر پرانی ایپ کا محفوظ بیلنس غلط تھا';

  @override
  String get reconStatusMismatch => 'پرانی ایپ سے میل نہیں کھاتا';

  @override
  String get reconStatusMismatchRounding => 'میل نہیں کھاتا: گول کرنے کا فرق';

  @override
  String reconDetail(String tf, String old) {
    return 'TaskFlow میں ⁨$tf⁩۔ پرانی ایپ کے ریکارڈ کا مجموعہ ⁨$old⁩ بنتا ہے۔';
  }

  @override
  String reconDetailDrift(String tf, String stored, String old) {
    return 'TaskFlow میں ⁨$tf⁩۔ پرانی ایپ میں ⁨$stored⁩ دکھایا گیا تھا مگر اس کے اپنے ریکارڈ کا مجموعہ ⁨$old⁩ بنتا ہے۔';
  }

  @override
  String get reconUnknown => 'ایسی رقم جس کا حساب نہیں نکل سکا';

  @override
  String reconSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'اس اکاؤنٹ کے $count ریکارڈ امپورٹ نہیں ہو سکے۔',
      one: 'اس اکاؤنٹ کا 1 ریکارڈ امپورٹ نہیں ہو سکا۔',
    );
    return '$_temp0';
  }

  @override
  String get reportSaveJson => 'رپورٹ محفوظ کریں (JSON)';

  @override
  String get reportSaveText => 'رپورٹ محفوظ کریں (متن)';

  @override
  String get reportSavePickerTitle => 'امپورٹ رپورٹ محفوظ کریں';

  @override
  String get reportSaved => 'رپورٹ محفوظ ہو گئی۔';

  @override
  String get reportSaveFailed => 'رپورٹ محفوظ نہیں ہو سکی۔';

  @override
  String get tableAreas => 'شعبے';

  @override
  String get tableProjects => 'منصوبے';

  @override
  String get tableTasks => 'کام';

  @override
  String get tableSubtasks => 'ذیلی کام';

  @override
  String get tableTags => 'ٹیگ';

  @override
  String get tableTaskTags => 'ٹیگ کے رابطے';

  @override
  String get tableRecurrenceRules => 'دہرانے کے اصول';

  @override
  String get tableRecurrenceOverrides => 'دہرانے کے استثنا';

  @override
  String get tableHabits => 'عادات';

  @override
  String get tableHabitCompletions => 'عادت کی حاضریاں';

  @override
  String get tableHabitSkips => 'عادت کے ناغے';

  @override
  String get tableAccounts => 'اکاؤنٹس';

  @override
  String get tableFinanceCategories => 'مالی زمرے';

  @override
  String get tableTransactions => 'لین دین';

  @override
  String get tableTransfers => 'منتقلیاں';

  @override
  String get tasklistTitle => 'کام';

  @override
  String get tasklistTabsLabel => 'ذہین منظر';

  @override
  String get tasklistTabAll => 'سب';

  @override
  String get tasklistTabInbox => 'ان باکس';

  @override
  String get tasklistTabToday => 'آج';

  @override
  String get tasklistTabUpcoming => 'آنے والے';

  @override
  String get tasklistTabAnytime => 'کسی بھی وقت';

  @override
  String get tasklistTabSomeday => 'کسی دن';

  @override
  String get tasklistSearchHint => 'کام تلاش کریں';

  @override
  String get tasklistSearchLabel => 'اس منظر میں کام تلاش کریں';

  @override
  String get tasklistSearchClear => 'تلاش صاف کریں';

  @override
  String get tasklistFilterProject => 'منصوبہ';

  @override
  String get tasklistFilterTag => 'ٹیگ';

  @override
  String get tasklistFilterPriority => 'ترجیح';

  @override
  String get tasklistFilterStatus => 'حالت';

  @override
  String tasklistFilterProjectActive(String name) {
    return 'منصوبہ: ⁨$name⁩';
  }

  @override
  String tasklistFilterTagActive(String name) {
    return 'ٹیگ: ⁨$name⁩';
  }

  @override
  String tasklistFilterPriorityActive(String names) {
    return 'ترجیح: ⁨$names⁩';
  }

  @override
  String tasklistFilterStatusActive(String names) {
    return 'حالت: ⁨$names⁩';
  }

  @override
  String tasklistFilterRemove(String filter) {
    return '⁨$filter⁩ فلٹر ہٹائیں';
  }

  @override
  String get tasklistFilterClearAll => 'فلٹر صاف کریں';

  @override
  String get tasklistFilters => 'فلٹر';

  @override
  String tasklistFiltersCount(int count) {
    return 'فلٹر ($count)';
  }

  @override
  String get tasklistMoreMenu => 'کاموں کے مزید اختیارات';

  @override
  String get tasklistNoProject => 'کوئی منصوبہ نہیں';

  @override
  String get tasklistNoTag => 'کوئی ٹیگ نہیں';

  @override
  String get tasklistPickerSearch => 'تلاش';

  @override
  String get tasklistPickerSearchLabel => 'فہرست میں تلاش کریں';

  @override
  String get tasklistPickerNoResults => 'اس تلاش سے کچھ نہیں ملا۔';

  @override
  String get tasklistPickerEmpty => 'ابھی چننے کے لیے کچھ نہیں۔';

  @override
  String get tasklistPickerDone => 'مکمل';

  @override
  String get tasklistPickProjectLabel => 'منصوبہ چنیں';

  @override
  String get tasklistPickTag => 'ٹیگ چنیں';

  @override
  String get tasklistPickPriority => 'ترجیح چنیں';

  @override
  String get tasklistPickStatus => 'حالت چنیں';

  @override
  String get tasklistStatusCompleted => 'مکمل';

  @override
  String get tasklistStatusInProgress => 'جاری';

  @override
  String get tasklistStatusPending => 'زیر التوا';

  @override
  String get tasklistStatusNotStarted => 'شروع نہیں ہوا';

  @override
  String get tasklistStatusOnHold => 'روکا ہوا';

  @override
  String get tasklistStatusCancelled => 'منسوخ';

  @override
  String tasklistSortBy(String name) {
    return 'ترتیب: ⁨$name⁩';
  }

  @override
  String get tasklistSortMenu => 'ترتیب';

  @override
  String get tasklistSortManual => 'دستی';

  @override
  String get tasklistSortDue => 'مقررہ تاریخ';

  @override
  String get tasklistSortPriority => 'ترجیح';

  @override
  String get tasklistSortTitle => 'عنوان';

  @override
  String get tasklistSortEdited => 'حال میں ترمیم شدہ';

  @override
  String tasklistGroupBy(String name) {
    return 'گروپ: ⁨$name⁩';
  }

  @override
  String get tasklistGroupMenu => 'گروپ بندی';

  @override
  String get tasklistGroupNone => 'کوئی نہیں';

  @override
  String get tasklistGroupDue => 'مقررہ تاریخ';

  @override
  String get tasklistGroupProject => 'منصوبہ';

  @override
  String get tasklistGroupPriority => 'ترجیح';

  @override
  String get tasklistGroupTag => 'ٹیگ';

  @override
  String get tasklistGroupOverdue => 'تاخیر شدہ';

  @override
  String get tasklistGroupToday => 'آج';

  @override
  String get tasklistGroupTomorrow => 'کل';

  @override
  String get tasklistGroupThisWeek => 'اس ہفتے';

  @override
  String get tasklistGroupLater => 'بعد میں';

  @override
  String get tasklistGroupNoDate => 'تاریخ کے بغیر';

  @override
  String tasklistCollapseGroup(String name) {
    return '⁨$name⁩ سمیٹیں';
  }

  @override
  String tasklistExpandGroup(String name) {
    return '⁨$name⁩ کھولیں';
  }

  @override
  String get tasklistDensityCompact => 'تنگ قطاریں استعمال کریں';

  @override
  String get tasklistDensityComfortable => 'کھلی قطاریں استعمال کریں';

  @override
  String get tasklistAddLabel => 'کام شامل کریں';

  @override
  String get tasklistAddButton => 'شامل کریں';

  @override
  String get tasklistAddFailed => 'کام شامل نہیں ہو سکا۔';

  @override
  String get tasklistAddHint => 'اپنے ان باکس میں کام شامل کریں';

  @override
  String get tasklistAddHintToday => 'آج کے لیے کام شامل کریں';

  @override
  String get tasklistAddHintUpcoming => 'کل کے لیے کام شامل کریں';

  @override
  String get tasklistAddHintAnytime => 'بعد کے لیے کام شامل کریں';

  @override
  String get tasklistAddHintSomeday => 'کسی دن کے لیے کام شامل کریں';

  @override
  String get tasklistAddHintInbox => 'اپنے ان باکس میں کام شامل کریں';

  @override
  String get tasklistDueToday => 'آج';

  @override
  String get tasklistDueTomorrow => 'کل';

  @override
  String tasklistDueInDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count دن میں',
      one: '$count دن میں',
    );
    return '$_temp0';
  }

  @override
  String tasklistDueOverdue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count دن تاخیر',
      one: '$count دن تاخیر',
    );
    return '$_temp0';
  }

  @override
  String tasklistEstimateH(int hours) {
    return '$hours گھنٹے';
  }

  @override
  String tasklistEstimateM(int minutes) {
    return '$minutes منٹ';
  }

  @override
  String tasklistEstimateHM(int hours, int minutes) {
    return '$hours گھ $minutes منٹ';
  }

  @override
  String tasklistMoreTags(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count اور ٹیگ',
      one: '$count اور ٹیگ',
    );
    return '$_temp0';
  }

  @override
  String tasklistSubtasksDone(int done, int total) {
    return '$total میں سے $done ذیلی کام مکمل';
  }

  @override
  String get tasklistPinned => 'پن کیا ہوا';

  @override
  String get tasklistCompleted => 'مکمل';

  @override
  String tasklistCompleteLabel(String title) {
    return '⁨$title⁩ مکمل کریں';
  }

  @override
  String tasklistReopenLabel(String title) {
    return '⁨$title⁩ دوبارہ کھولیں';
  }

  @override
  String tasklistSelectLabel(String title) {
    return '⁨$title⁩ منتخب کریں';
  }

  @override
  String tasklistDragHandle(String title) {
    return '⁨$title⁩ کی ترتیب بدلنے کے لیے گھسیٹیں';
  }

  @override
  String get tasklistMore => 'مزید اعمال';

  @override
  String get tasklistRowMenu => 'کام کے اعمال';

  @override
  String get tasklistActionOpen => 'کھولیں';

  @override
  String get tasklistActionComplete => 'مکمل کریں';

  @override
  String get tasklistActionReopen => 'دوبارہ کھولیں';

  @override
  String get tasklistActionDue => 'مقررہ تاریخ لگائیں';

  @override
  String get tasklistActionPriority => 'ترجیح لگائیں';

  @override
  String get tasklistActionProject => 'منصوبے میں منتقل کریں';

  @override
  String get tasklistActionTag => 'ٹیگ لگائیں';

  @override
  String get tasklistActionPin => 'پن کریں';

  @override
  String get tasklistActionUnpin => 'پن ہٹائیں';

  @override
  String get tasklistActionSomeday => 'کسی دن میں ڈالیں';

  @override
  String get tasklistActionUnSomeday => 'کسی دن سے نکالیں';

  @override
  String get tasklistActionDuplicate => 'نقل بنائیں';

  @override
  String get tasklistActionMoveUp => 'اوپر کریں';

  @override
  String get tasklistActionMoveDown => 'نیچے کریں';

  @override
  String get tasklistActionSelect => 'منتخب کریں';

  @override
  String get tasklistActionDelete => 'حذف کریں';

  @override
  String get tasklistMoveUnavailable =>
      'اسی منصوبے میں ایسا کوئی کام نہیں جس سے آگے بڑھایا جا سکے۔';

  @override
  String get tasklistCompletedToast => 'کام مکمل ہو گیا۔';

  @override
  String get tasklistReopenedToast => 'کام دوبارہ کھل گیا۔';

  @override
  String get tasklistPinnedToast => 'کام پن ہو گیا۔';

  @override
  String get tasklistUnpinned => 'کام کا پن ہٹ گیا۔';

  @override
  String get tasklistDuplicated => 'کام کی نقل بن گئی۔';

  @override
  String tasklistDueSet(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کاموں کی مقررہ تاریخ اپ ڈیٹ ہو گئی۔',
      one: '$count کام کی مقررہ تاریخ اپ ڈیٹ ہو گئی۔',
    );
    return '$_temp0';
  }

  @override
  String tasklistPrioritySet(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کاموں کی ترجیح اپ ڈیٹ ہو گئی۔',
      one: '$count کام کی ترجیح اپ ڈیٹ ہو گئی۔',
    );
    return '$_temp0';
  }

  @override
  String tasklistProjectSet(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کاموں کا منصوبہ اپ ڈیٹ ہو گیا۔',
      one: '$count کام کا منصوبہ اپ ڈیٹ ہو گیا۔',
    );
    return '$_temp0';
  }

  @override
  String tasklistSomedaySet(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کام کسی دن میں منتقل ہو گئے۔',
      one: '$count کام کسی دن میں منتقل ہو گیا۔',
    );
    return '$_temp0';
  }

  @override
  String tasklistSomedayCleared(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کام کسی دن سے نکل گئے۔',
      one: '$count کام کسی دن سے نکل گیا۔',
    );
    return '$_temp0';
  }

  @override
  String tasklistBulkCompleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کام مکمل ہو گئے۔',
      one: '$count کام مکمل ہو گیا۔',
    );
    return '$_temp0';
  }

  @override
  String tasklistTagAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کاموں میں ٹیگ شامل ہو گیا۔',
      one: '$count کام میں ٹیگ شامل ہو گیا۔',
    );
    return '$_temp0';
  }

  @override
  String tasklistTagRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کاموں سے ٹیگ ہٹ گیا۔',
      one: '$count کام سے ٹیگ ہٹ گیا۔',
    );
    return '$_temp0';
  }

  @override
  String tasklistDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کام حذف ہو گئے۔',
      one: '$count کام حذف ہو گیا۔',
    );
    return '$_temp0';
  }

  @override
  String tasklistSelectedCount(int count) {
    return '$count منتخب';
  }

  @override
  String get tasklistSelectionClear => 'انتخاب صاف کریں';

  @override
  String get tasklistSelectMenu => 'منتخب کریں';

  @override
  String get tasklistSelectAll => 'نظر آنے والے سب منتخب کریں';

  @override
  String get tasklistSelectInvert => 'انتخاب الٹ دیں';

  @override
  String get tasklistSelectNone => 'کوئی منتخب نہ کریں';

  @override
  String get tasklistBulkMore => 'مزید اجتماعی اعمال';

  @override
  String get tasklistBulkComplete => 'مکمل کریں';

  @override
  String get tasklistBulkDue => 'مقررہ تاریخ';

  @override
  String get tasklistBulkPriority => 'ترجیح';

  @override
  String get tasklistBulkProject => 'منصوبہ';

  @override
  String get tasklistBulkAddTag => 'ٹیگ لگائیں';

  @override
  String get tasklistBulkRemoveTag => 'ٹیگ ہٹائیں';

  @override
  String get tasklistBulkSomeday => 'کسی دن';

  @override
  String get tasklistBulkDelete => 'حذف کریں';

  @override
  String tasklistBulkPartial(int updated, int total, int failed) {
    return '$total میں سے $updated اپ ڈیٹ ہوئے، $failed ناکام';
  }

  @override
  String get tasklistCancel => 'منسوخ کریں';

  @override
  String get tasklistDeleteConfirm => 'حذف کریں';

  @override
  String tasklistDeleteTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کام حذف کریں؟',
      one: 'یہ کام حذف کریں؟',
    );
    return '$_temp0';
  }

  @override
  String tasklistDeleteMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'یہ کام اور ان سے جڑی چیزیں حذف ہو جائیں گی۔ آپ تھوڑی دیر تک اسے واپس کر سکتے ہیں۔',
      one:
          'یہ کام اور اس سے جڑی چیزیں حذف ہو جائیں گی۔ آپ تھوڑی دیر تک اسے واپس کر سکتے ہیں۔',
    );
    return '$_temp0';
  }

  @override
  String get tasklistDeleteTasks => 'کام';

  @override
  String get tasklistDeleteSubtasks => 'ذیلی کام';

  @override
  String get tasklistDeleteTagLinks => 'ٹیگ کے رابطے';

  @override
  String get tasklistDeleteRules => 'دہرانے کے اصول';

  @override
  String tasklistFailTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کام نہیں بدلے',
      one: '1 کام نہیں بدلا',
    );
    return '$_temp0';
  }

  @override
  String get tasklistFailAllOrNothing =>
      'تبدیلی محفوظ نہیں ہو سکی، اس لیے کوئی بھی کام نہیں بدلا۔';

  @override
  String tasklistFailSummary(int updated, int total, int failed) {
    return '$total میں سے $updated اپ ڈیٹ ہوئے، $failed ناکام۔';
  }

  @override
  String tasklistFailRow(String title, String reason) {
    return '⁨$title⁩: ⁨$reason⁩';
  }

  @override
  String get tasklistFailNotFound => 'وہ اب موجود نہیں';

  @override
  String get tasklistFailProject => 'منصوبہ اب موجود نہیں';

  @override
  String get tasklistFailRolledBack => 'تبدیلی واپس لے لی گئی';

  @override
  String get tasklistFailUnknownTask => 'نامعلوم کام';

  @override
  String tasklistFailMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'اور $count مزید',
      one: 'اور 1 مزید',
    );
    return '$_temp0';
  }

  @override
  String get tasklistEmptyFirstTitle => 'ابھی تک کوئی کام نہیں';

  @override
  String get tasklistEmptyFirst =>
      'اوپر اپنا پہلا کام شامل کریں، یا Ctrl+N سے کام درج کریں۔';

  @override
  String get tasklistEmptyFirstTouch =>
      'اوپر اپنا پہلا کام شامل کریں، یا شامل کرنے کا بٹن دبائیں۔';

  @override
  String get tasklistEmptyFirstAction => 'کام درج کریں';

  @override
  String get tasklistEmptyNoResultsTitle => 'کوئی کام میل نہیں کھاتا';

  @override
  String get tasklistEmptyNoResults =>
      'اس منظر میں کوئی چیز تلاش اور فلٹر سے میل نہیں کھاتی۔';

  @override
  String tasklistEmptyHidden(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'آپ کے فلٹر نے $count کام چھپا رکھے ہیں۔',
      one: 'آپ کے فلٹر نے 1 کام چھپا رکھا ہے۔',
    );
    return '$_temp0';
  }

  @override
  String get tasklistEmptyTodayDoneTitle => 'آج کا سارا کام ہو گیا';

  @override
  String get tasklistEmptyTodayDone => 'جو کچھ کرنا تھا وہ مکمل ہو چکا ہے۔';

  @override
  String get tasklistEmptyTodayTitle => 'آج کوئی کام باقی نہیں';

  @override
  String get tasklistEmptyToday =>
      'آج کسی کام کی مقررہ تاریخ نہیں اور کوئی تاخیر شدہ بھی نہیں۔';

  @override
  String get tasklistEmptyInboxTitle => 'ان باکس خالی ہے';

  @override
  String get tasklistEmptyInbox =>
      'جو کام آپ بغیر تاریخ یا منصوبے کے شامل کرتے ہیں وہ یہاں آتے ہیں۔';

  @override
  String get tasklistEmptyUpcomingTitle => 'کچھ آنے والا نہیں';

  @override
  String get tasklistEmptyUpcoming =>
      'اگلے 30 دن میں مقررہ تاریخ والے کام یہاں نظر آتے ہیں۔';

  @override
  String get tasklistEmptyAnytimeTitle => 'بعد کے لیے کچھ نہیں';

  @override
  String get tasklistEmptyAnytime =>
      'جن کاموں کی قریبی آخری تاریخ نہیں وہ یہاں نظر آتے ہیں۔';

  @override
  String get tasklistEmptySomedayTitle => 'کچھ الگ نہیں رکھا';

  @override
  String get tasklistEmptySomeday =>
      'جو کام آپ کسی دن میں ڈالتے ہیں وہ بغیر دباؤ کے یہاں انتظار کرتے ہیں۔';

  @override
  String get tasklistEmptyAllTitle => 'کوئی کھلا کام نہیں';

  @override
  String get tasklistEmptyAll => 'آپ کا ہر کام مکمل ہو چکا ہے۔';

  @override
  String get tasklistDatePrevMonth => 'پچھلا مہینہ';

  @override
  String get tasklistDateNextMonth => 'اگلا مہینہ';

  @override
  String get tasklistDateToday => 'آج';

  @override
  String get tasklistDateTomorrow => 'کل';

  @override
  String get tasklistDateNextWeek => 'اگلا ہفتہ';

  @override
  String get tasklistDateWeekend => 'ہفتہ وار تعطیل';

  @override
  String get tasklistDateNone => 'تاریخ نہیں';

  @override
  String get tasklistDateHasTasks => 'کام موجود ہیں';

  @override
  String get tasklistDateTodayMarker => 'آج';

  @override
  String get tasklistDatePickerLabel => 'تاریخ چنیں';

  @override
  String tasklistSelectedOfVisible(int count, int visible) {
    return '$visible میں سے $count منتخب';
  }

  @override
  String tasklistUndoPartial(int reverted, int skipped, String titles) {
    return '$reverted واپس ہوئے، $skipped چھوڑے گئے: ⁨$titles⁩';
  }

  @override
  String tasklistUndoSkippedTitles(String titles, int count) {
    return '⁨$titles⁩ اور $count مزید';
  }

  @override
  String get legacyExportTitle => 'پرانی ایپ کے لیے ایکسپورٹ';

  @override
  String get legacyExportIntro =>
      'آپ کے کام، ذیلی کام، منصوبے، شعبے اور دہرائے جانے والے کام پرانی TaskFlow ویب ایپ کی شکل میں لکھتا ہے، تاکہ آپ انہیں وہاں کھول سکیں۔';

  @override
  String get legacyExportMergeWarning =>
      'پرانی ایپ میں \"ضم کریں\" (Merge) چنیں، \"بدل دیں\" (Replace) ہرگز نہیں۔ \"بدل دیں\" پرانی ایپ کا سب کچھ پہلے مٹا دیتا ہے، وہ ڈیٹا بھی جو اس فائل میں نہیں ہے (عادات، نوٹس، پیسوں کا حساب وغیرہ)۔';

  @override
  String get legacyExportLimits =>
      'ضم کرنا صرف اضافہ اور اپ ڈیٹ کرتا ہے۔ جو کچھ آپ نے یہاں حذف کیا وہ پرانی ایپ میں رہے گا۔ اختتامی تاریخ یا گنتی والے دہرائے جانے والے کام وہاں دہرائے جاتے رہیں گے، کیونکہ پرانی ایپ میں اختتامی شرط نہیں ہوتی۔';

  @override
  String get legacyExportButton => 'پرانی ایپ کے لیے ایکسپورٹ کریں';

  @override
  String get legacyExportGzipButton => 'دبا کر ایکسپورٹ کریں (.gz)';

  @override
  String get legacyExportWorking => 'ایکسپورٹ تیار ہو رہی ہے';

  @override
  String get legacyExportWorkingCaption =>
      'آپ کے کام پڑھے جا رہے ہیں۔ کچھ نہیں بدلا جاتا۔';

  @override
  String legacyExportSaved(
      int tasks, int subtasks, int repeating, int organisation) {
    return '$tasks کام، $subtasks ذیلی کام، $repeating دہرائے جانے والے کام اور $organisation منصوبے اور شعبے محفوظ ہوئے۔ فائل کو پرانی ایپ میں \"ضم کریں\" سے امپورٹ کریں۔';
  }

  @override
  String legacyExportEndConditions(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count دہرائے جانے والے کاموں کی اختتامی شرط ایسی ہے جو پرانی ایپ نہیں رکھ سکتی۔',
      one:
          '1 دہرائے جانے والے کام کی اختتامی شرط ایسی ہے جو پرانی ایپ نہیں رکھ سکتی۔',
    );
    return '$_temp0';
  }

  @override
  String get legacyExportFailed =>
      'ایکسپورٹ محفوظ نہیں ہو سکی۔ آپ کا ڈیٹا جوں کا توں ہے۔';

  @override
  String get legacyExportConfirmTitle => 'پرانی ایپ کے لیے ایکسپورٹ کریں؟';

  @override
  String get legacyExportConfirmBody =>
      'پرانی ایپ میں \"ضم کریں\" (Merge) چنیں، \"بدل دیں\" (Replace) ہرگز نہیں۔ \"بدل دیں\" پرانی ایپ کا وہ سب کچھ مٹا دیتا ہے جو اس فائل میں نہیں ہے (عادات، مالیات، نوٹس وغیرہ)۔';

  @override
  String get legacyExportConfirmFileName =>
      'یاد دہانی کے لیے فائل کے نام میں MERGE-ONLY لکھا ہوتا ہے۔';

  @override
  String legacyExportConfirmLast(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'پرانی ایپ کے لیے آخری ایکسپورٹ: $dateString۔';
  }

  @override
  String get legacyExportConfirmNever =>
      'آپ نے اس آلے سے ابھی تک پرانی ایپ کے لیے ایکسپورٹ نہیں کیا۔';

  @override
  String get legacyExportConfirmButton =>
      'ایکسپورٹ کریں، میں \"ضم کریں\" چنوں گا';

  @override
  String get legacyExportCancel => 'ایکسپورٹ منسوخ کریں';

  @override
  String legacyExportSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count قطاریں چھوڑ دی گئیں، کیونکہ وہ پرانی ایپ کے خانے مٹا دیتیں۔',
      one: '1 قطار چھوڑ دی گئی، کیونکہ وہ پرانی ایپ کے خانے مٹا دیتی۔',
    );
    return '$_temp0';
  }

  @override
  String get reminderNotificationBody => 'یاد دہانی';

  @override
  String get reminderActionDone => 'مکمل کریں';

  @override
  String get reminderActionSnooze => '10 منٹ ٹالیں';

  @override
  String get taskFormTitleNew => 'نیا کام';

  @override
  String get taskFormTitleEdit => 'کام میں ترمیم';

  @override
  String get taskFormGoneTitle => 'یہ کام اب یہاں نہیں ہے';

  @override
  String get taskFormGoneBody =>
      'ہو سکتا ہے اسے حذف کر دیا گیا ہو۔ کچھ نہیں بدلا۔';

  @override
  String get taskFormFieldTitle => 'عنوان';

  @override
  String get taskFormFieldNotes => 'نوٹس';

  @override
  String get taskFormFieldProject => 'منصوبہ';

  @override
  String get taskFormFieldTags => 'ٹیگ';

  @override
  String get taskFormFieldStatus => 'حالت';

  @override
  String get taskFormFieldPriority => 'ترجیح';

  @override
  String get taskFormFieldDueDate => 'مقررہ تاریخ';

  @override
  String get taskFormFieldDueTime => 'مقررہ وقت';

  @override
  String get taskFormFieldStartDate => 'آغاز کی تاریخ';

  @override
  String get taskFormFieldEstimate => 'اندازہ';

  @override
  String get taskFormFieldReminders => 'یاد دہانیاں';

  @override
  String get taskFormFieldRepeat => 'دہرائیں';

  @override
  String get taskFormFieldSubtasks => 'ذیلی کام';

  @override
  String get taskFormRequired => 'لازمی';

  @override
  String get taskFormTitleHint => 'کیا کرنا ہے؟';

  @override
  String get taskFormNotesHint => 'نوٹس شامل کریں';

  @override
  String get taskFormProjectHint => 'کوئی منصوبہ نہیں';

  @override
  String get taskFormTagsHint => 'ٹیگ شامل کریں';

  @override
  String get taskFormDateHint => 'تاریخ نہیں';

  @override
  String get taskFormTimeHint => 'وقت نہیں';

  @override
  String get taskFormEstimateHint => 'مثلاً 1h 30m';

  @override
  String get taskFormStatusNotStarted => 'شروع نہیں ہوا';

  @override
  String get taskFormStatusInProgress => 'جاری';

  @override
  String get taskFormStatusPending => 'زیر التوا';

  @override
  String get taskFormStatusOnHold => 'روکا ہوا';

  @override
  String get taskFormStatusCompleted => 'مکمل';

  @override
  String get taskFormStatusCancelled => 'منسوخ';

  @override
  String get taskFormErrTitleBlank => 'کام کا عنوان لکھیں۔';

  @override
  String taskFormErrTitleTooLong(int max) {
    return 'عنوان زیادہ سے زیادہ $max حروف کا ہو سکتا ہے۔';
  }

  @override
  String get taskFormErrDueBeforeStart =>
      'مقررہ تاریخ آغاز کی تاریخ سے پہلے ہے۔';

  @override
  String get taskFormErrEstimateTooLong =>
      'اندازہ زیادہ سے زیادہ 7 دن کا ہو سکتا ہے۔';

  @override
  String get taskFormErrEstimateInvalid => 'ایسا وقت لکھیں جیسے 45m یا 1h 30m۔';

  @override
  String taskFormErrSubtaskTooLong(int max) {
    return 'ذیلی کام کا عنوان زیادہ سے زیادہ $max حروف کا ہو سکتا ہے۔';
  }

  @override
  String get taskFormErrReminderNeedsDue =>
      'اس یاد دہانی کے لیے مقررہ تاریخ لگائیں۔';

  @override
  String get taskFormErrReminderIncomplete => 'تاریخ اور وقت چنیں۔';

  @override
  String get taskFormDueTimeNeedsDate => 'پہلے مقررہ تاریخ لگائیں۔';

  @override
  String get taskFormSave => 'محفوظ کریں';

  @override
  String get taskFormSaveAndAdd => 'محفوظ کریں اور ایک اور شامل کریں';

  @override
  String get taskFormCancel => 'منسوخ کریں';

  @override
  String get taskFormSaveDisabledTitle => 'محفوظ کرنے کے لیے عنوان لکھیں۔';

  @override
  String get taskFormSaveDisabledFix =>
      'محفوظ کرنے کے لیے نشان زد خانے درست کریں۔';

  @override
  String get taskFormSaveDisabledNoChange => 'محفوظ کرنے کو کوئی تبدیلی نہیں۔';

  @override
  String get taskFormToastCreated => 'کام شامل ہو گیا۔';

  @override
  String get taskFormToastUpdated => 'کام اپ ڈیٹ ہو گیا۔';

  @override
  String get taskFormToastDuplicated => 'کام کی نقل بن گئی۔';

  @override
  String get taskFormToastDeleted => 'کام حذف ہو گیا۔';

  @override
  String get taskFormSaveFailed =>
      'کام محفوظ نہیں ہو سکا۔ آپ کی ترمیم ابھی یہیں ہے۔';

  @override
  String get taskFormProjectGone =>
      'وہ منصوبہ اب موجود نہیں۔ کوئی اور چنیں؛ آپ کی ترمیم ابھی یہیں ہے۔';

  @override
  String get taskFormTagGone =>
      'آپ کا چنا ہوا ایک ٹیگ اب موجود نہیں۔ دوبارہ چنیں؛ آپ کی ترمیم ابھی یہیں ہے۔';

  @override
  String get taskFormTaskDeleted =>
      'یہ کام کہیں اور حذف ہو گیا، اس لیے محفوظ نہیں ہو سکا۔';

  @override
  String get taskFormDelete => 'کام حذف کریں';

  @override
  String get taskFormDeleteTitle => 'یہ کام حذف کریں؟';

  @override
  String taskFormDeleteMessage(String title) {
    return 'یہ “⁨$title⁩” اور اس سے جڑی چیزیں حذف کر دے گا۔';
  }

  @override
  String get taskFormDeleteTask => 'کام';

  @override
  String get taskFormDeleteSubtasks => 'ذیلی کام';

  @override
  String get taskFormDeleteTags => 'ٹیگ کے رابطے';

  @override
  String get taskFormDeleteReminders => 'یاد دہانیاں';

  @override
  String get taskFormDeleteRules => 'دہرانے کے اصول';

  @override
  String get taskFormDeleteOther => 'دیگر چیزیں';

  @override
  String get taskFormDeleteConfirm => 'حذف کریں';

  @override
  String get taskFormDeleteFailed => 'کام حذف نہیں ہو سکا۔';

  @override
  String get taskFormDuplicate => 'نقل بنائیں';

  @override
  String get taskFormDuplicateDisabled => 'پہلے اپنی تبدیلیاں محفوظ کریں۔';

  @override
  String get taskFormDuplicateFailed => 'کام کی نقل نہیں بن سکی۔';

  @override
  String get taskFormSubtaskHint => 'ذیلی کام شامل کریں';

  @override
  String get taskFormSubtaskAdd => 'شامل کریں';

  @override
  String get taskFormSubtaskTitle => 'ذیلی کام کا عنوان';

  @override
  String get taskFormSubtaskDone => 'مکمل';

  @override
  String get taskFormSubtaskRemove => 'ذیلی کام ہٹائیں';

  @override
  String get taskFormSubtaskUp => 'ذیلی کام اوپر کریں';

  @override
  String get taskFormSubtaskDown => 'ذیلی کام نیچے کریں';

  @override
  String get taskFormReminderAdd => 'یاد دہانی شامل کریں';

  @override
  String get taskFormReminderRemove => 'یاد دہانی ہٹائیں';

  @override
  String get taskFormReminderAtDue => 'مقررہ وقت پر';

  @override
  String get taskFormReminderBeforeDue => 'مقررہ وقت سے پہلے';

  @override
  String get taskFormReminderAbsolute => 'طے شدہ وقت پر';

  @override
  String get taskFormReminderMode => 'یاد دہانی کی قسم';

  @override
  String get taskFormReminderOffset => 'کتنی دیر پہلے';

  @override
  String get taskFormReminderDate => 'یاد دہانی کی تاریخ';

  @override
  String get taskFormReminderTime => 'یاد دہانی کا وقت';

  @override
  String taskFormOffsetMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count منٹ پہلے',
      one: '$count منٹ پہلے',
    );
    return '$_temp0';
  }

  @override
  String taskFormOffsetHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count گھنٹے پہلے',
      one: '$count گھنٹہ پہلے',
    );
    return '$_temp0';
  }

  @override
  String taskFormOffsetDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count دن پہلے',
      one: '$count دن پہلے',
    );
    return '$_temp0';
  }

  @override
  String get taskFormRepeatNone => 'دہرایا نہیں جاتا';

  @override
  String get taskFormRepeatPaused => 'رکا ہوا';

  @override
  String get taskFormRepeatEdit => 'دہرانا تبدیل کریں';

  @override
  String get taskFormRepeatDisabledNew =>
      'پہلے کام محفوظ کریں، پھر طے کریں کہ وہ کیسے دہرایا جائے۔';

  @override
  String get taskFormRepeatDisabledLater =>
      'یہاں سے دہرانے میں ترمیم دہرائے جانے والے کاموں کی اپ ڈیٹ کے ساتھ آئے گی۔';

  @override
  String get taskFormSomeday => 'کسی دن';

  @override
  String get taskFormPinned => 'پن کیا ہوا';

  @override
  String get taskFormMoreShow => 'مزید اختیارات';

  @override
  String get taskFormMoreHide => 'کم اختیارات';

  @override
  String get taskFormProjectSearch => 'منصوبے تلاش کریں';

  @override
  String get taskFormProjectNoResults => 'کوئی منصوبہ میل نہیں کھاتا۔';

  @override
  String get taskFormProjectEmpty =>
      'ابھی کوئی منصوبہ نہیں۔ نیا بنانے کے لیے نام لکھیں۔';

  @override
  String get taskFormProjectPicker => 'منصوبہ چنیں';

  @override
  String get taskFormProjectLoading => 'منصوبے لوڈ ہو رہے ہیں';

  @override
  String get taskFormProjectNone => 'کوئی منصوبہ نہیں';

  @override
  String taskFormProjectCreate(String name) {
    return 'منصوبہ “⁨$name⁩” بنائیں';
  }

  @override
  String get taskFormProjectCreateFailed => 'منصوبہ نہیں بن سکا۔';

  @override
  String taskFormProjectExists(String name) {
    return '“⁨$name⁩” نام کا منصوبہ پہلے سے موجود ہے۔';
  }

  @override
  String get taskFormTagSearch => 'ٹیگ تلاش کریں';

  @override
  String get taskFormTagNoResults => 'کوئی ٹیگ میل نہیں کھاتا۔';

  @override
  String get taskFormTagEmpty =>
      'ابھی کوئی ٹیگ نہیں۔ نیا بنانے کے لیے نام لکھیں۔';

  @override
  String get taskFormTagPicker => 'ٹیگ چنیں';

  @override
  String get taskFormTagLoading => 'ٹیگ لوڈ ہو رہے ہیں';

  @override
  String taskFormTagCreate(String name) {
    return 'ٹیگ “⁨$name⁩” بنائیں';
  }

  @override
  String get taskFormTagCreateFailed => 'ٹیگ نہیں بن سکا۔';

  @override
  String taskFormTagExists(String name) {
    return '“⁨$name⁩” نام کا ٹیگ پہلے سے موجود ہے۔';
  }

  @override
  String get taskFormPickerClose => 'بند کریں';

  @override
  String get taskFormPickerDone => 'مکمل';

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
  String get taskFormDatePrev => 'پچھلا مہینہ';

  @override
  String get taskFormDateNext => 'اگلا مہینہ';

  @override
  String get taskFormDateToday => 'آج';

  @override
  String get taskFormDateTomorrow => 'کل';

  @override
  String get taskFormDateNextWeek => 'اگلا ہفتہ';

  @override
  String get taskFormDateWeekend => 'اس ہفتہ وار تعطیل پر';

  @override
  String get taskFormDateClear => 'تاریخ نہیں';

  @override
  String get taskFormDateHasTasks => 'کام موجود ہیں';

  @override
  String get taskFormDateTodayMarker => 'آج';

  @override
  String get taskFormDatePicker => 'تاریخ چنیں';

  @override
  String get taskFormTimeEntry => 'وقت';

  @override
  String get taskFormTimeEntryHint => 'وقت لکھیں، مثلاً 9:30';

  @override
  String get taskFormTimeInvalid => 'یہ وقت نہیں ہے۔';

  @override
  String get taskFormTimeClear => 'وقت نہیں';

  @override
  String get taskFormTimePicker => 'وقت چنیں';

  @override
  String get taskFormConflictTitle => 'یہ کام کہیں اور تبدیل ہو گیا';

  @override
  String get taskFormConflictBody =>
      'آپ کے کھولنے کے بعد یہ بدل گیا۔ تازہ ورژن دیکھنے کے لیے دوبارہ لوڈ کریں (آپ کی ترمیم ختم ہو جائے گی)، یا اپنا ورژن اس کی جگہ محفوظ کریں۔';

  @override
  String get taskFormConflictReload => 'دوبارہ لوڈ کریں';

  @override
  String get taskFormConflictOverwrite => 'پھر بھی میرا محفوظ کریں';

  @override
  String get taskFormSomedayNote =>
      '\"کسی دن\" کے کام تاریخ ہونے پر بھی آج اور آنے والے میں نظر نہیں آتے۔';

  @override
  String get captureTitle => 'فوری اندراج';

  @override
  String get captureInputLabel => 'کام کا عنوان';

  @override
  String get captureInputHint => 'کیا کرنا ہے؟';

  @override
  String get captureAdd => 'کام شامل کریں';

  @override
  String get captureClose => 'بند کریں';

  @override
  String get captureMore => 'مزید اختیارات';

  @override
  String get captureKeys =>
      'Enter شامل کر کے اسے کھلا رکھتا ہے۔ Ctrl+Enter شامل کر کے بند کرتا ہے۔ Esc بند کرتا ہے۔';

  @override
  String get captureDueToday => 'آج';

  @override
  String get captureDueTomorrow => 'کل';

  @override
  String get captureDuePick => 'تاریخ چنیں';

  @override
  String get captureProject => 'منصوبہ';

  @override
  String get capturePriority => 'ترجیح';

  @override
  String get captureTags => 'ٹیگ';

  @override
  String get captureDestinationInbox => 'آپ کے ان باکس میں جائے گا';

  @override
  String captureDestinationProject(String name) {
    return '⁨$name⁩ میں جائے گا';
  }

  @override
  String get captureBlank => 'کام شامل کرنے کے لیے عنوان لکھیں۔';

  @override
  String captureAdded(String title) {
    return '“⁨$title⁩” شامل ہو گیا۔';
  }

  @override
  String get captureFailed =>
      'کام شامل نہیں ہو سکا۔ جو آپ نے لکھا تھا وہ ابھی یہیں ہے۔';

  @override
  String get captureSticky => 'منصوبہ اور ترجیح یاد رکھیں';

  @override
  String get projectsTitle => 'منصوبے';

  @override
  String get projectsAdd => 'منصوبہ شامل کریں';

  @override
  String get projectsAreasLink => 'شعبے';

  @override
  String get projectsTagsLink => 'ٹیگ';

  @override
  String get projectsCancel => 'منسوخ کریں';

  @override
  String get projectsSearchHint => 'منصوبے تلاش کریں';

  @override
  String get projectsSearchLabel => 'منصوبے تلاش کریں';

  @override
  String get projectsClearSearch => 'تلاش صاف کریں';

  @override
  String get projectsFilterStatusLabel => 'حالت کے مطابق چھانٹیں';

  @override
  String get projectsFilterAll => 'سب';

  @override
  String get projectsFilterAreaLabel => 'شعبے کے مطابق چھانٹیں';

  @override
  String get projectsFilterAllAreas => 'تمام شعبے';

  @override
  String get projectsAreaNone => 'کوئی شعبہ نہیں';

  @override
  String get projectsLayoutLabel => 'ترتیب';

  @override
  String get projectsLayoutCards => 'کارڈ';

  @override
  String get projectsLayoutList => 'فہرست';

  @override
  String get projectsStatusActive => 'فعال';

  @override
  String get projectsStatusPaused => 'رکا ہوا';

  @override
  String get projectsStatusCompleted => 'مکمل';

  @override
  String get projectsStatusArchived => 'آرکائیو شدہ';

  @override
  String projectsGroupToggle(String name) {
    return '⁨$name⁩ دکھائیں یا چھپائیں';
  }

  @override
  String projectsGroupCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count منصوبے',
      one: '$count منصوبہ',
    );
    return '$_temp0';
  }

  @override
  String projectsGroupAddProject(String name) {
    return '⁨$name⁩ میں منصوبہ شامل کریں';
  }

  @override
  String get projectsGroupEmpty => 'اس شعبے میں ابھی کوئی منصوبہ نہیں۔';

  @override
  String get projectsGroupEmptyFiltered =>
      'یہاں کوئی منصوبہ فلٹر سے میل نہیں کھاتا۔';

  @override
  String projectsCountOpen(int count) {
    return '$count کھلے';
  }

  @override
  String projectsCountDone(int count) {
    return '$count مکمل';
  }

  @override
  String projectsCountOverdue(int count) {
    return '$count تاخیر شدہ';
  }

  @override
  String get projectsCountsNone => 'ابھی کوئی کام نہیں';

  @override
  String get projectsEmptyTitle => 'ابھی کوئی منصوبہ نہیں';

  @override
  String get projectsEmptyBody =>
      'منصوبہ ایک مقصد ہے جس کے کام ہوتے ہیں۔ شعبے منصوبوں کو زندگی کے حصے کے مطابق جمع کرتے ہیں، جیسے کام یا گھر۔ منصوبے کا کوئی شعبہ نہ ہو، یہ بھی ہو سکتا ہے۔';

  @override
  String get projectsEmptySetUpAreas => 'شعبے بنائیں';

  @override
  String get projectsNoResultsTitle => 'کوئی منصوبہ میل نہیں کھاتا';

  @override
  String get projectsNoResultsBody => 'کوئی اور حالت، شعبہ یا تلاش آزمائیں۔';

  @override
  String get projectsNoResultsClear => 'فلٹر صاف کریں';

  @override
  String projectsMenuLabel(String name) {
    return '⁨$name⁩ کے اعمال';
  }

  @override
  String get projectsMenuEdit => 'ترمیم کریں';

  @override
  String get projectsMenuPause => 'روکیں';

  @override
  String get projectsMenuResume => 'جاری کریں';

  @override
  String get projectsMenuComplete => 'مکمل نشان زد کریں';

  @override
  String get projectsMenuReopen => 'دوبارہ کھولیں';

  @override
  String get projectsMenuArchive => 'آرکائیو کریں';

  @override
  String get projectsMenuRestore => 'بحال کریں';

  @override
  String get projectsMenuMoveToArea => 'شعبے میں منتقل کریں';

  @override
  String get projectsMenuDelete => 'منصوبہ حذف کریں';

  @override
  String projectsToastPaused(String name) {
    return '⁨$name⁩ روک دیا گیا۔';
  }

  @override
  String projectsToastResumed(String name) {
    return '⁨$name⁩ جاری کر دیا گیا۔';
  }

  @override
  String projectsToastCompleted(String name) {
    return '⁨$name⁩ مکمل نشان زد ہو گیا۔';
  }

  @override
  String projectsToastReopened(String name) {
    return '⁨$name⁩ دوبارہ کھل گیا۔';
  }

  @override
  String projectsToastArchived(String name) {
    return '⁨$name⁩ آرکائیو ہو گیا۔';
  }

  @override
  String projectsToastRestored(String name) {
    return '⁨$name⁩ بحال ہو گیا۔';
  }

  @override
  String projectsToastMovedNone(String name) {
    return '⁨$name⁩ اپنے شعبے سے نکال دیا گیا۔';
  }

  @override
  String projectsToastDeleted(String name) {
    return '⁨$name⁩ حذف ہو گیا۔';
  }

  @override
  String projectsToastMoved(String name, String area) {
    return '⁨$name⁩ کو ⁨$area⁩ میں منتقل کر دیا گیا۔';
  }

  @override
  String projectsDeleteTitle(String name) {
    return '⁨$name⁩ حذف کریں؟';
  }

  @override
  String get projectsDeleteMessage =>
      'یہ منصوبہ اور اس کی ہر چیز حذف ہو جائے گی۔ آپ چند منٹ تک اسے واپس کر سکتے ہیں۔';

  @override
  String get projectsDeleteMessageEmpty =>
      'اس منصوبے میں کوئی کام نہیں۔ آپ چند منٹ تک حذف واپس کر سکتے ہیں۔';

  @override
  String get projectsDeleteConfirm => 'منصوبہ حذف کریں';

  @override
  String get projectsDeleteTasks => 'حذف ہونے والے کام';

  @override
  String get projectsDeleteSubtasks => 'حذف ہونے والے ذیلی کام';

  @override
  String get projectsDeleteOther =>
      'حذف ہونے والی دیگر چیزیں (یاد دہانیاں، دہرانے کے اصول، ٹیگ کے رابطے)';

  @override
  String get projectsFormTitleNew => 'نیا منصوبہ';

  @override
  String get projectsFormTitleEdit => 'منصوبے میں ترمیم';

  @override
  String get projectsFormResize => 'پینل کا سائز بدلیں';

  @override
  String get projectsFormSave => 'محفوظ کریں';

  @override
  String get projectsFormCreate => 'منصوبہ بنائیں';

  @override
  String get projectsFieldName => 'نام';

  @override
  String get projectsFieldArea => 'شعبہ';

  @override
  String get projectsFieldColour => 'رنگ';

  @override
  String get projectsFieldIcon => 'آئیکن';

  @override
  String get projectsFieldDescription => 'تفصیل';

  @override
  String get projectsFieldStatus => 'حالت';

  @override
  String get projectsFieldOptional => 'اختیاری';

  @override
  String get projectsErrorNameRequired => 'منصوبے کا نام لکھیں۔';

  @override
  String projectsErrorNameTooLong(int max) {
    return 'زیادہ سے زیادہ $max حروف لکھیں۔';
  }

  @override
  String get projectsErrorAreaGone =>
      'وہ شعبہ حذف ہو چکا ہے۔ کوئی اور چنیں، یا کوئی شعبہ نہ رکھیں۔';

  @override
  String get projectsColourNone => 'مقرر نہیں';

  @override
  String get projectsColourCopper => 'تانبا';

  @override
  String get projectsColourBlue => 'نیلا';

  @override
  String get projectsColourGreen => 'سبز';

  @override
  String get projectsColourAmber => 'عنبری';

  @override
  String get projectsColourPurple => 'جامنی';

  @override
  String get projectsColourRed => 'سرخ';

  @override
  String get projectsColourSlate => 'سلیٹی';

  @override
  String get projectsColourOlive => 'زیتونی';

  @override
  String get projectsColourGrey => 'خاکستری';

  @override
  String get projectsColourNavy => 'گہرا نیلا';

  @override
  String get projectsIconNone => 'مقرر نہیں';

  @override
  String get projectsIconFolder => 'فولڈر';

  @override
  String get projectsIconTasks => 'کام';

  @override
  String get projectsIconCalendar => 'کیلنڈر';

  @override
  String get projectsIconFlag => 'جھنڈا';

  @override
  String get projectsIconStar => 'ستارہ';

  @override
  String get projectsIconLabel => 'لیبل';

  @override
  String get projectsIconCategory => 'زمرہ';

  @override
  String get projectsIconList => 'فہرست';

  @override
  String get projectsIconChecklist => 'چیک لسٹ';

  @override
  String get projectsIconNote => 'نوٹ';

  @override
  String get projectsIconBook => 'کتاب';

  @override
  String get projectsIconBolt => 'بجلی';

  @override
  String get projectsIconInsights => 'چارٹ';

  @override
  String get projectsIconRun => 'دوڑنا';

  @override
  String get projectsIconWalk => 'چلنا';

  @override
  String get projectsIconFire => 'شعلہ';

  @override
  String get projectsIconSavings => 'بچت';

  @override
  String get projectsIconWallet => 'بٹوہ';

  @override
  String get projectsDetailBack => 'منصوبوں پر واپس';

  @override
  String get projectsDetailEdit => 'منصوبے میں ترمیم';

  @override
  String get projectsDetailTasksHeading => 'کام';

  @override
  String get projectsDetailShowCompleted => 'مکمل شدہ دکھائیں';

  @override
  String get projectsDetailAddHint => 'اس منصوبے میں کام شامل کریں';

  @override
  String get projectsDetailAddLabel => 'اس منصوبے میں کام شامل کریں';

  @override
  String get projectsDetailAddButton => 'کام شامل کریں';

  @override
  String get projectsDetailAddFailed => 'کام شامل نہیں ہو سکا۔';

  @override
  String get projectsDetailEmptyTitle => 'اس منصوبے میں کوئی کام نہیں';

  @override
  String projectsDetailEmptyBody(String name) {
    return 'اوپر پہلا کام شامل کریں۔ وہ ⁨$name⁩ میں جائے گا۔';
  }

  @override
  String get projectsDetailEmptyAction => 'کام شامل کریں';

  @override
  String get projectsDetailAllDoneTitle => 'یہاں سب کچھ مکمل ہے';

  @override
  String get projectsDetailAllDoneBody =>
      'مکمل شدہ کام دوبارہ دیکھنے کے لیے \"مکمل شدہ دکھائیں\" چنیں۔';

  @override
  String projectsDetailCheckbox(String title) {
    return '⁨$title⁩ مکمل کریں';
  }

  @override
  String get projectsDueToday => 'آج';

  @override
  String get projectsDueTomorrow => 'کل';

  @override
  String get projectsStartersTitle => 'سانچے سے شروع کریں';

  @override
  String get projectsStartersBody =>
      'سنگ میل اور تاریخ والے کاموں کے ساتھ تیار منصوبہ۔ کچھ بھی بننے سے پہلے آپ نام اور شروع کی تاریخ چنتے ہیں۔';

  @override
  String get projectsStarterUse => 'استعمال کریں';

  @override
  String projectsStarterUseLabel(String name) {
    return '⁨$name⁩ سانچہ استعمال کریں';
  }

  @override
  String get projectsStartersAll => 'تمام سانچے دیکھیں';

  @override
  String get projectsStartersFromTemplate => 'اس کے بجائے سانچے سے شروع کریں';

  @override
  String get areasTitle => 'شعبے';

  @override
  String get areasBack => 'واپس';

  @override
  String get areasCancel => 'منسوخ کریں';

  @override
  String get areasAdd => 'شعبہ شامل کریں';

  @override
  String get areasIntro =>
      'شعبے آپ کی زندگی کے وہ حصے ہیں جن سے منصوبے تعلق رکھتے ہیں، جیسے کام یا گھر۔ منصوبے کا کوئی شعبہ نہ ہو، یہ بھی ہو سکتا ہے۔';

  @override
  String get areasEmptyTitle => 'ابھی کوئی شعبہ نہیں';

  @override
  String get areasEmptyBody =>
      'شعبہ ملتے جلتے منصوبوں کو جمع کرتا ہے، مثلاً کام، گھر یا صحت۔ آپ بغیر کسی شعبے کے بھی منصوبے رکھ سکتے ہیں۔';

  @override
  String get areasGoToAreas => 'شعبوں پر جائیں';

  @override
  String areasCountProjects(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count منصوبے',
      one: '$count منصوبہ',
    );
    return '$_temp0';
  }

  @override
  String areasCountOpenTasks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کھلے کام',
      one: '$count کھلا کام',
    );
    return '$_temp0';
  }

  @override
  String areasMenuLabel(String name) {
    return '⁨$name⁩ کے اعمال';
  }

  @override
  String get areasMenuEdit => 'ترمیم کریں';

  @override
  String get areasMenuShowProjects => 'منصوبوں میں دکھائیں';

  @override
  String get areasMenuMoveUp => 'اوپر کریں';

  @override
  String get areasMenuMoveDown => 'نیچے کریں';

  @override
  String get areasMenuDelete => 'شعبہ حذف کریں';

  @override
  String areasMoveUpLabel(String name) {
    return '⁨$name⁩ اوپر کریں';
  }

  @override
  String areasMoveDownLabel(String name) {
    return '⁨$name⁩ نیچے کریں';
  }

  @override
  String get areasMoveFirst => 'یہ پہلے ہی سب سے اوپر ہے۔';

  @override
  String get areasMoveLast => 'یہ پہلے ہی سب سے نیچے ہے۔';

  @override
  String areasDragHandle(String name) {
    return '⁨$name⁩ کی ترتیب بدلنے کے لیے گھسیٹیں';
  }

  @override
  String get areasFormTitleNew => 'نیا شعبہ';

  @override
  String get areasFormTitleEdit => 'شعبے میں ترمیم';

  @override
  String get areasFormCreate => 'شعبہ بنائیں';

  @override
  String get areasFormSave => 'محفوظ کریں';

  @override
  String get areasFieldName => 'نام';

  @override
  String get areasFieldColour => 'رنگ';

  @override
  String get areasFieldDescription => 'تفصیل';

  @override
  String get areasFieldOptional => 'اختیاری';

  @override
  String get areasErrorNameRequired => 'شعبے کا نام لکھیں۔';

  @override
  String areasErrorNameTooLong(int max) {
    return 'زیادہ سے زیادہ $max حروف لکھیں۔';
  }

  @override
  String areasDeleteTitle(String name) {
    return '⁨$name⁩ حذف کریں؟';
  }

  @override
  String get areasDeleteMessage =>
      'پہلے اس کے منصوبے \"کوئی شعبہ نہیں\" میں منتقل ہوں گے۔ صرف شعبہ حذف ہوگا: اس کے منصوبے اور ان کے کام رہیں گے۔';

  @override
  String get areasDeleteMessageEmpty =>
      'اس شعبے میں کوئی منصوبہ نہیں۔ صرف شعبہ حذف ہوگا۔';

  @override
  String get areasDeleteConfirm => 'منصوبے نکالیں اور شعبہ حذف کریں';

  @override
  String get areasDeleteConfirmEmpty => 'شعبہ حذف کریں';

  @override
  String get areasDeleteProjectsKept =>
      '\"کوئی شعبہ نہیں\" میں منتقل ہونے والے منصوبے';

  @override
  String get areasDeleteTasksKept => 'برقرار رہنے والے کھلے کام';

  @override
  String areasToastDeleted(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'اس کے $count منصوبے اب \"کوئی شعبہ نہیں\" میں ہیں۔',
      one: 'اس کا منصوبہ اب \"کوئی شعبہ نہیں\" میں ہے۔',
    );
    return '⁨$name⁩ حذف ہو گیا۔ $_temp0';
  }

  @override
  String areasToastDeletedEmpty(String name) {
    return '⁨$name⁩ حذف ہو گیا۔';
  }

  @override
  String get areasDetailAddProject => 'منصوبہ شامل کریں';

  @override
  String get areasDetailEdit => 'شعبے میں ترمیم';

  @override
  String get areasDetailEmptyTitle => 'اس شعبے میں کوئی منصوبہ نہیں';

  @override
  String get areasDetailEmptyBody =>
      'یہاں منصوبہ شامل کریں، یا کسی موجودہ منصوبے کو اس کے مینو سے یہاں لائیں۔';

  @override
  String get tagsTitle => 'ٹیگ';

  @override
  String get tagsBack => 'واپس';

  @override
  String get tagsCancel => 'منسوخ کریں';

  @override
  String get tagsAddHint => 'نئے ٹیگ کا نام';

  @override
  String get tagsAddLabel => 'نئے ٹیگ کا نام';

  @override
  String get tagsAddButton => 'ٹیگ شامل کریں';

  @override
  String tagsUseExisting(String name) {
    return 'اس کی جگہ \"⁨$name⁩\" رکھیں';
  }

  @override
  String get tagsSearchHint => 'ٹیگ تلاش کریں';

  @override
  String get tagsSearchLabel => 'ٹیگ تلاش کریں';

  @override
  String get tagsClearSearch => 'تلاش صاف کریں';

  @override
  String get tagsSortLabel => 'ٹیگ کی ترتیب';

  @override
  String get tagsSortName => 'نام';

  @override
  String get tagsSortUsage => 'سب سے زیادہ استعمال شدہ';

  @override
  String get tagsEmptyTitle => 'ابھی کوئی ٹیگ نہیں';

  @override
  String get tagsEmptyBody =>
      'ٹیگ منصوبوں سے ہٹ کر کاموں پر نشان لگاتے ہیں، جیسے کام کاج یا انتظار۔ اوپر ایک شامل کریں، پھر اسے کسی بھی کام پر لگائیں۔';

  @override
  String get tagsEmptyAction => 'ٹیگ شامل کریں';

  @override
  String get tagsNoResultsTitle => 'کوئی ٹیگ میل نہیں کھاتا';

  @override
  String get tagsNoResultsBody => 'کوئی اور تلاش آزمائیں۔';

  @override
  String get tagsNoResultsClear => 'تلاش صاف کریں';

  @override
  String tagsUsage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کام',
      one: '$count کام',
    );
    return '$_temp0';
  }

  @override
  String get tagsErrorNameRequired => 'ٹیگ کا نام لکھیں۔';

  @override
  String tagsErrorNameTooLong(int max) {
    return 'زیادہ سے زیادہ $max حروف لکھیں۔';
  }

  @override
  String tagsErrorTaken(String name) {
    return '\"⁨$name⁩\" نام کا ٹیگ پہلے سے موجود ہے۔';
  }

  @override
  String tagsErrorSimilar(String name) {
    return 'یہ موجودہ ٹیگ \"⁨$name⁩\" سے بہت ملتا جلتا ہے۔';
  }

  @override
  String tagsMenuLabel(String name) {
    return '⁨$name⁩ کے اعمال';
  }

  @override
  String get tagsMenuRename => 'نام بدلیں';

  @override
  String get tagsMenuColour => 'رنگ بدلیں';

  @override
  String get tagsMenuShowTasks => 'کام دکھائیں';

  @override
  String get tagsMenuMerge => 'دوسرے ٹیگ میں ضم کریں';

  @override
  String get tagsMenuDelete => 'ٹیگ حذف کریں';

  @override
  String get tagsColourLabel => 'ٹیگ کا رنگ';

  @override
  String tagsRenameLabel(String name) {
    return '⁨$name⁩ کا نام بدلیں';
  }

  @override
  String get tagsRenameSave => 'محفوظ کریں';

  @override
  String tagsMergeInstead(String name, String existing) {
    return 'اس کی جگہ \"⁨$name⁩\" کو \"⁨$existing⁩\" میں ضم کریں';
  }

  @override
  String tagsMergeTitle(String name) {
    return '⁨$name⁩ ضم کریں';
  }

  @override
  String tagsMergeMessage(String name) {
    return 'جس جس کام پر ⁨$name⁩ ٹیگ ہے اسے آپ کا چنا ہوا ٹیگ مل جائے گا، پھر ⁨$name⁩ ہٹا دیا جائے گا۔';
  }

  @override
  String get tagsMergeTargetLabel => 'یہ ٹیگ رکھیں';

  @override
  String get tagsMergeTargetHint => 'ٹیگ چنیں';

  @override
  String tagsMergeOption(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کام',
      one: '$count کام',
    );
    return '⁨$name⁩ ($_temp0)';
  }

  @override
  String get tagsMergeNoOthers => 'ضم کرنے کے لیے کوئی دوسرا ٹیگ نہیں۔';

  @override
  String tagsMergeGain(String name) {
    return 'وہ کام جنہیں ⁨$name⁩ ملے گا';
  }

  @override
  String tagsMergeAlready(String name) {
    return 'وہ کام جن پر ⁨$name⁩ پہلے سے ہے';
  }

  @override
  String tagsMergeRemoved(String name) {
    return 'ٹیگ ⁨$name⁩ ہٹایا جائے گا';
  }

  @override
  String get tagsMergeIrreversible => 'ضم کرنا واپس نہیں ہو سکتا۔';

  @override
  String get tagsMergeConfirm => 'ٹیگ ضم کریں';

  @override
  String get tagsMergeNeedTarget => 'پہلے چنیں کہ کون سا ٹیگ رکھنا ہے۔';

  @override
  String get tagsMergeBusy => 'ضم ہو رہا ہے';

  @override
  String get tagsMergeFailed => 'ضم ناکام رہا اور کچھ نہیں بدلا۔';

  @override
  String tagsToastMerged(String source, String target, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کاموں کو',
      one: '$count کام کو',
    );
    return '⁨$source⁩ کو ⁨$target⁩ میں ضم کر دیا گیا۔ $_temp0 ⁨$target⁩ مل گیا۔';
  }

  @override
  String tagsDeleteTitle(String name) {
    return '⁨$name⁩ حذف کریں؟';
  }

  @override
  String get tagsDeleteMessage => 'ٹیگ ہر کام سے ہٹ جائے گا۔ کام خود رہیں گے۔';

  @override
  String get tagsDeleteConfirm => 'ٹیگ حذف کریں';

  @override
  String get tagsDeleteTasks => 'وہ کام جن سے یہ ٹیگ ہٹے گا';

  @override
  String tagsToastDeleted(String name) {
    return '⁨$name⁩ حذف ہو گیا۔';
  }

  @override
  String get rruleFormTitle => 'دہرائیں';

  @override
  String get rruleFormTitleNew => 'نیا دہرایا جانے والا کام';

  @override
  String get rruleFormResize => 'پینل کا سائز بدلیں';

  @override
  String get rruleLoadFailed => 'دہرانے کی ترتیب لوڈ نہیں ہو سکی۔';

  @override
  String get rruleFieldTitle => 'کام';

  @override
  String get rruleTitleHint => 'کیا دہرایا جائے، مثلاً پودوں کو پانی دینا';

  @override
  String get rruleFieldFrequency => 'دہرانے کا انداز';

  @override
  String get rruleFreqDaily => 'ہر روز';

  @override
  String get rruleFreqWeekdays => 'ہر کام کے دن';

  @override
  String get rruleFreqWeekly => 'ہر ہفتے';

  @override
  String get rruleFreqBiweekly => 'ہر 2 ہفتے بعد';

  @override
  String get rruleFreqMonthly => 'ہر مہینے';

  @override
  String get rruleFreqLastDay => 'مہینے کا آخری دن';

  @override
  String get rruleFreqCustom => 'ہر N دن بعد';

  @override
  String get rruleFieldInterval => 'ہر';

  @override
  String get rruleIntervalUnit => 'دن';

  @override
  String get rruleIntervalHelp => 'ایک بار سے اگلی بار تک پورے دنوں کا وقفہ۔';

  @override
  String get rruleFieldStart => 'پہلی تاریخ';

  @override
  String get rruleDateHint => 'تاریخ چنیں';

  @override
  String get rruleFieldEnd => 'اختتام';

  @override
  String get rruleEndNever => 'کبھی نہیں';

  @override
  String get rruleEndOnDate => 'کسی تاریخ پر';

  @override
  String get rruleEndAfter => 'ایک گنتی کے بعد';

  @override
  String get rruleFieldEndDate => 'آخری تاریخ';

  @override
  String get rruleFieldCount => 'دہرانے کی تعداد';

  @override
  String get rruleCountUnit => 'بار';

  @override
  String get rruleFieldPriority => 'ترجیح';

  @override
  String get rruleActiveLabel => 'فعال';

  @override
  String get rruleActiveOn => 'نئے دن آپ کی فہرستوں میں نظر آتے ہیں۔';

  @override
  String get rruleActiveOff =>
      'رکا ہوا: دوبارہ چالو کرنے تک کوئی دن نظر نہیں آئے گا۔';

  @override
  String get rruleCancel => 'منسوخ کریں';

  @override
  String get rruleCreate => 'بنائیں';

  @override
  String get rruleSave => 'محفوظ کریں';

  @override
  String get rruleDeleteButton => 'کام اور پوری سیریز حذف کریں';

  @override
  String get rruleErrTitle => 'کام کا نام لکھیں۔';

  @override
  String get rruleErrInterval => 'دنوں کی پوری تعداد لکھیں، 1 یا زیادہ۔';

  @override
  String rruleErrIntervalLarge(int max) {
    return 'زیادہ سے زیادہ $max دن لکھیں۔';
  }

  @override
  String get rruleErrEndDateMissing => 'آخری تاریخ چنیں۔';

  @override
  String get rruleErrEndBeforeStart =>
      'آخری تاریخ پہلی تاریخ سے پہلے نہیں ہو سکتی۔';

  @override
  String get rruleErrCount => 'بار کی پوری تعداد لکھیں، 1 یا زیادہ۔';

  @override
  String rruleErrCountLarge(int max) {
    return 'زیادہ سے زیادہ $max بار لکھیں۔';
  }

  @override
  String get rruleBannerExists =>
      'یہ کام پہلے ہی دہرایا جاتا ہے۔ اسے بند کر کے دوبارہ کھولیں تاکہ موجودہ دہرانے میں ترمیم ہو سکے۔';

  @override
  String get rruleBannerGone =>
      'یہ دہرانا کہیں اور حذف ہو گیا، اس لیے کچھ محفوظ نہیں ہوا۔';

  @override
  String get rruleBannerTaskGone => 'یہ کام اب موجود نہیں۔';

  @override
  String get rrulePreviewTitle => 'پیش منظر';

  @override
  String get rrulePreviewToggle => 'پیش منظر دکھائیں یا چھپائیں';

  @override
  String get rrulePreviewInvalid =>
      'نشان زد خانے درست کریں تاکہ پتا چلے کہ یہ کب دہرایا جائے گا۔';

  @override
  String rruleSentence(String description) {
    return 'یہ اس طرح دہرایا جائے گا: ⁨$description⁩۔';
  }

  @override
  String get rruleNextDates => 'اگلی تاریخیں';

  @override
  String get rruleNoDates => 'آج سے کوئی تاریخ نہیں: دہرانا ختم ہو چکا ہے۔';

  @override
  String get rruleInToday => 'آج';

  @override
  String get rruleInTomorrow => 'کل';

  @override
  String rruleInDays(int count) {
    return '$count دن میں';
  }

  @override
  String rruleDaysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count دن پہلے',
      one: '$count دن پہلے',
    );
    return '$_temp0';
  }

  @override
  String rruleDateClamped(String date) {
    return '⁨$date⁩ (آخری دن)';
  }

  @override
  String rruleNoteShortMonth(int day) {
    return 'جن مہینوں میں $day دن سے کم ہوں ان میں اس کی جگہ آخری دن لیا جاتا ہے۔';
  }

  @override
  String rruleNoteShortMonthExample(int day, String date) {
    return 'جن مہینوں میں $day دن سے کم ہوں ان میں اس کی جگہ آخری دن لیا جاتا ہے، مثلاً ⁨$date⁩۔';
  }

  @override
  String get rruleNoteLastDay =>
      'ہر بار اپنے مہینے کے آخری دن آتی ہے، چاہے مہینہ کتنے ہی دن کا ہو۔';

  @override
  String rruleNoteWeekdayLater(String date) {
    return 'پہلی تاریخ ہفتہ وار تعطیل کی ہے، اس لیے پہلی بار ⁨$date⁩ کو ہوگی۔';
  }

  @override
  String get rruleNoteAlreadyEnded =>
      'یہ دہرانا آج سے پہلے ختم ہو جاتا ہے، اس لیے آپ کی فہرستوں میں نظر نہیں آئے گا۔';

  @override
  String get rruleNoteNeverEnds =>
      'اس کا کوئی اختتام نہیں، اس لیے یہ اس وقت تک چلتا رہے گا جب تک آپ اسے روک یا حذف نہ کریں۔';

  @override
  String get rruleEveryDay => 'ہر روز';

  @override
  String get rruleEveryWeekday => 'ہر کام کے دن';

  @override
  String get rruleEveryWeek => 'ہر ہفتے';

  @override
  String get rruleEveryTwoWeeks => 'ہر 2 ہفتے بعد';

  @override
  String rruleMonthlyOnDay(int day) {
    return 'ہر مہینے کی $day تاریخ کو';
  }

  @override
  String get rruleLastDay => 'ہر مہینے کا آخری دن';

  @override
  String rruleEveryNDays(int count) {
    return 'ہر $count دن بعد';
  }

  @override
  String rruleDescribeUntil(String summary, String date) {
    return '⁨$summary⁩، ⁨$date⁩ تک';
  }

  @override
  String rruleDescribeCount(String summary, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count بار',
      one: 'ایک بار',
    );
    return '⁨$summary⁩، $_temp0';
  }

  @override
  String rruleDeleteTitle(String title) {
    return '⁨$title⁩ حذف کریں؟';
  }

  @override
  String get rruleDeleteMessage =>
      'دہرایا جانے والا کام اور اس کا دہرانا حذف ہو جائیں گے، اور آپ نے جو بار مکمل کیں، چھوڑیں یا بدلیں وہ بھی ساتھ حذف ہوں گی۔ ہر بار الگ کام نہیں ہوتی، اس لیے تاریخچے کے طور پر کچھ نہیں رکھا جاتا۔ آپ چند منٹ تک اسے واپس کر سکتے ہیں۔';

  @override
  String get rruleDeleteConfirm => 'حذف کریں';

  @override
  String get rruleDeleteSeries => 'دہرایا جانے والا کام';

  @override
  String get rruleDeleteRules => 'دہرانے کے اصول';

  @override
  String get rruleDeleteChanged => 'مکمل، چھوڑی گئی یا بدلی ہوئی بار';

  @override
  String get rruleDeleteReminders => 'یاد دہانیاں';

  @override
  String get rruleDeleteSubtasks => 'ذیلی کام';

  @override
  String rruleToastDeleted(String title) {
    return '⁨$title⁩ حذف ہو گیا۔';
  }

  @override
  String rruleToastPaused(String title) {
    return '⁨$title⁩ روک دیا گیا۔';
  }

  @override
  String rruleToastResumed(String title) {
    return '⁨$title⁩ جاری کر دیا گیا۔';
  }

  @override
  String get rruleListNew => 'نیا دہرایا جانے والا کام';

  @override
  String get rruleListEmptyTitle => 'ابھی کچھ بھی نہیں دہرایا جاتا';

  @override
  String get rruleListEmpty =>
      'دہرایا جانے والا کام خود بخود واپس آتا ہے: ہر مہینے کی 1 تاریخ کو کرایہ دینا، یا ہر پیر کو پودوں کو پانی دینا۔ ہر بار جب یہ سامنے آئے تو آپ باقی کو بدلے بغیر اسے مکمل کر سکتے ہیں، چھوڑ سکتے ہیں یا آگے پیچھے کر سکتے ہیں۔';

  @override
  String rruleListNext(String date) {
    return 'اگلی: ⁨$date⁩';
  }

  @override
  String get rruleListNoNext => 'کوئی آنے والی تاریخ نہیں';

  @override
  String rruleListMovedFrom(String date) {
    return '⁨$date⁩ سے منتقل شدہ';
  }

  @override
  String get rruleListPaused => 'رکا ہوا';

  @override
  String get rruleListEnded => 'ختم';

  @override
  String rruleListChanged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count بار بدلی ہوئی',
      one: '$count بار بدلی ہوئی',
    );
    return '$_temp0';
  }

  @override
  String rruleListEditLabel(String title) {
    return '⁨$title⁩ کے دہرانے میں ترمیم کریں';
  }

  @override
  String rruleListActionsLabel(String title) {
    return '⁨$title⁩ کے اعمال';
  }

  @override
  String get rruleMenuEdit => 'دہرانے میں ترمیم';

  @override
  String get rruleMenuPause => 'روکیں';

  @override
  String get rruleMenuResume => 'جاری کریں';

  @override
  String get rruleMenuDelete => 'کام اور پوری سیریز حذف کریں';

  @override
  String get occSectionTitle => 'دہرائے جانے والے';

  @override
  String occCompleteLabel(String title) {
    return 'اس دن کے لیے ⁨$title⁩ مکمل کریں';
  }

  @override
  String occMenuLabel(String title) {
    return '⁨$title⁩ کے اعمال';
  }

  @override
  String occTagMoved(String date) {
    return '⁨$date⁩ سے منتقل شدہ';
  }

  @override
  String get occTagChanged => 'بدلا ہوا';

  @override
  String get occActionComplete => 'یہ والی مکمل کریں';

  @override
  String get occActionSkip => 'یہ والی چھوڑ دیں';

  @override
  String get occActionMove => 'دوسرے دن منتقل کریں';

  @override
  String get occActionPriority => 'اس کی ترجیح';

  @override
  String get occActionEdit => 'اس میں ترمیم کریں';

  @override
  String get occActionClear => 'دہرانے کی ترتیب پر واپس لائیں';

  @override
  String get occActionEditRepeat => 'دہرانے میں ترمیم';

  @override
  String get occActionMore => 'مزید';

  @override
  String occToastCompleted(String title) {
    return 'اس دن کے لیے ⁨$title⁩ مکمل ہو گیا۔';
  }

  @override
  String occToastSkipped(String title) {
    return 'اس دن کے لیے ⁨$title⁩ چھوڑ دیا گیا۔';
  }

  @override
  String occToastMoved(String title, String date) {
    return '⁨$title⁩ کو ⁨$date⁩ پر منتقل کر دیا گیا۔';
  }

  @override
  String occToastPriority(String title) {
    return 'اس دن کے لیے ⁨$title⁩ کی ترجیح بدل دی گئی۔';
  }

  @override
  String occToastEdited(String title) {
    return 'اس دن کے لیے ⁨$title⁩ بدل دیا گیا۔';
  }

  @override
  String occToastCleared(String title) {
    return '⁨$title⁩ دہرانے کی ترتیب پر واپس آ گیا۔';
  }

  @override
  String occToastSkippedOlder(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count پرانی باریں چھوڑ دی گئیں۔',
      one: '$count پرانی بار چھوڑ دی گئی۔',
    );
    return '$_temp0';
  }

  @override
  String get occRuleGone =>
      'یہ دہرایا جانے والا کام حذف ہو چکا ہے، اس لیے کچھ نہیں بدلا۔';

  @override
  String occOlderTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count پرانی باریں تاخیر کا شکار ہیں',
      one: '$count پرانی بار تاخیر کا شکار ہے',
    );
    return '$_temp0';
  }

  @override
  String occOlderBody(int days) {
    return 'یہ $days دن سے پرانی ہیں، اس لیے فہرست سے باہر رکھی گئی ہیں۔';
  }

  @override
  String get occOlderSkip => 'سب چھوڑ دیں';

  @override
  String occSheetTitle(String title) {
    return '⁨$title⁩';
  }

  @override
  String occSheetScheduled(String date) {
    return '⁨$date⁩ کے لیے مقرر';
  }

  @override
  String get occSheetDate => 'دن';

  @override
  String get occSheetPriority => 'ترجیح';

  @override
  String get occSheetNotes => 'نوٹ';

  @override
  String get occSheetOptional => 'اختیاری';

  @override
  String get occSheetHelp =>
      'یہ تبدیلیاں صرف اسی دن پر لاگو ہوتی ہیں۔ دہرایا جانے والا کام اور اس کے باقی دن جیسے ہیں ویسے رہتے ہیں۔';

  @override
  String get occSheetClear => 'واپس رکھیں';

  @override
  String get occSheetCancel => 'منسوخ کریں';

  @override
  String get occSheetSave => 'محفوظ کریں';

  @override
  String get occOlderShowAll => 'ہر ایک دکھائیں';

  @override
  String get occOlderHide => 'چھپائیں';

  @override
  String get occRulePaused =>
      'یہ دہرایا جانے والا کام رکا ہوا ہے، اس لیے کچھ نہیں بدلا۔';

  @override
  String get rstopMenu => 'دہرانا بند کریں، کام رکھیں';

  @override
  String get rstopHelp =>
      'کام اپنے نوٹس، ذیلی کام اور ٹیگ کے ساتھ رہتا ہے۔ صرف دہرانا اور الگ الگ دنوں کی تبدیلیاں ہٹ جاتی ہیں۔';

  @override
  String rstopTitle(String title) {
    return '⁨$title⁩ کا دہرانا بند کریں؟';
  }

  @override
  String rstopMessage(String title) {
    return '⁨$title⁩ پھر سے عام کام بن جاتا ہے اور آپ کی کاموں کی فہرستوں میں نظر آتا ہے۔ اس کے نوٹس، ذیلی کام اور ٹیگ رہتے ہیں۔ آپ چند منٹ تک اسے واپس کر سکتے ہیں۔';
  }

  @override
  String get rstopConfirm => 'دہرانا بند کریں';

  @override
  String get rstopRule => 'دہرانے کا اصول';

  @override
  String get rstopChanged => 'مکمل، چھوڑے گئے یا بدلے ہوئے دن جو ہٹ جائیں گے';

  @override
  String rstopToast(String title) {
    return '⁨$title⁩ اب نہیں دہرایا جاتا۔';
  }

  @override
  String get rstopNotice =>
      'یہ کام دہرایا جائے گا۔ یہ \"دہرائے جانے والے\" کی فہرست میں چلا جاتا ہے اور باریوں کی صورت میں نظر آتا ہے۔ اس کے نوٹس، ذیلی کام اور ٹیگ کام پر ہی رہتے ہیں۔';

  @override
  String get rstopOpenTask => 'کام کھولیں';

  @override
  String get inboxTitle => 'ان باکس';

  @override
  String inboxCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count چیزیں',
      one: '$count چیز',
    );
    return '$_temp0';
  }

  @override
  String get inboxSearchHint => 'ان باکس میں تلاش کریں';

  @override
  String get inboxSearchLabel => 'ان باکس میں تلاش کریں';

  @override
  String get inboxSearchClear => 'تلاش صاف کریں';

  @override
  String get inboxSortLabel => 'درج کرنے کے وقت کے مطابق ترتیب';

  @override
  String get inboxSortNewest => 'نئے پہلے';

  @override
  String get inboxSortOldest => 'پرانے پہلے';

  @override
  String get inboxAddHint => 'ان باکس میں شامل کریں';

  @override
  String get inboxZeroTitle => 'ان باکس خالی';

  @override
  String get inboxZero =>
      'جو کچھ آپ نے درج کیا اس کا ٹھکانہ بن چکا ہے۔ چھانٹنے کے لیے کچھ باقی نہیں۔';

  @override
  String get inboxFirstTitle => 'ابھی کچھ درج نہیں ہوا';

  @override
  String get inboxFirst =>
      'جو کچھ آپ بغیر تاریخ یا منصوبے کے شامل کرتے ہیں وہ یہاں آتا ہے، تاکہ آپ بعد میں اسے ترتیب دے سکیں۔';

  @override
  String get inboxFirstAction => 'کام درج کریں';

  @override
  String get inboxNoResultsTitle => 'کچھ نہیں ملا';

  @override
  String get inboxNoResults => 'ان باکس کا کوئی کام اس تلاش سے میل نہیں کھاتا۔';

  @override
  String inboxNoResultsTotal(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تلاش نے $count کام چھپا رکھے ہیں۔',
      one: 'تلاش نے $count کام چھپا رکھا ہے۔',
    );
    return '$_temp0';
  }

  @override
  String get inboxTriageTitle => 'اس کام کو ترتیب دیں';

  @override
  String get inboxTriageIdle => 'ترتیب دینے کے لیے کوئی کام چنیں۔';

  @override
  String inboxCapturedToday(DateTime time) {
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return 'آج $timeString بجے درج ہوا';
  }

  @override
  String inboxCapturedOn(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'درج ہوا $dateString';
  }

  @override
  String get inboxFieldProject => 'منصوبہ';

  @override
  String get inboxFieldDue => 'مقررہ تاریخ';

  @override
  String get inboxFieldPriority => 'ترجیح';

  @override
  String get inboxFieldTags => 'ٹیگ';

  @override
  String get inboxAssignProject => 'منصوبہ لگائیں';

  @override
  String get inboxDueToday => 'آج';

  @override
  String get inboxDueTomorrow => 'کل';

  @override
  String get inboxDuePick => 'تاریخ چنیں';

  @override
  String get inboxDueClear => 'تاریخ صاف کریں';

  @override
  String get inboxTag => 'ٹیگ لگائیں';

  @override
  String get inboxSomeday => 'کسی دن میں ڈالیں';

  @override
  String get inboxComplete => 'مکمل کریں';

  @override
  String get inboxOpen => 'تفصیل کھولیں';

  @override
  String get inboxDelete => 'حذف کریں';

  @override
  String get inboxKeysHint =>
      'کیز: T آج، M کل، D تاریخ چنیں، P منصوبہ، 1 تا 5 ترجیح، S کسی دن، C مکمل، J اور K آگے پیچھے۔';

  @override
  String get taskdetailBreadcrumb => 'کام';

  @override
  String taskdetailBreadcrumbIn(String project) {
    return 'کام / ⁨$project⁩';
  }

  @override
  String get taskdetailBack => 'کاموں پر واپس';

  @override
  String get taskdetailClose => 'کام بند کریں';

  @override
  String get taskdetailEdit => 'ترمیم';

  @override
  String get taskdetailMore => 'مزید اعمال';

  @override
  String get taskdetailDuplicate => 'کام کی نقل بنائیں';

  @override
  String get taskdetailDelete => 'کام حذف کریں';

  @override
  String get taskdetailTitleHint => 'کام کا عنوان';

  @override
  String get taskdetailFlags => 'اختیارات';

  @override
  String taskdetailDueAt(String date, String time) {
    return '⁨$date⁩، ⁨$time⁩ بجے';
  }

  @override
  String get taskdetailNoReminders =>
      'کوئی یاد دہانی نہیں۔ شامل کرنے کے لیے \"ترمیم\" استعمال کریں۔';

  @override
  String taskdetailReminderAt(String date, String time) {
    return '⁨$date⁩، ⁨$time⁩ بجے';
  }

  @override
  String taskdetailTagRemove(String name) {
    return 'ٹیگ ⁨$name⁩ ہٹائیں';
  }

  @override
  String get taskdetailSaveFailed =>
      'وہ تبدیلی محفوظ نہیں ہو سکی۔ اسے پہلے جیسا کر دیا گیا۔';

  @override
  String get taskdetailNotesSaved => 'محفوظ';

  @override
  String get taskdetailNotesUnsaved => 'غیر محفوظ تبدیلیاں';

  @override
  String get taskdetailNotesSaving => 'محفوظ ہو رہا ہے';

  @override
  String get taskdetailNotesFailed => 'نوٹس محفوظ نہیں ہو سکے';

  @override
  String get taskdetailChangedElsewhere =>
      'یہ کام کہیں اور تبدیل ہوا۔ آپ تازہ ترین ورژن دیکھ رہے ہیں۔';

  @override
  String get taskdetailConflictTitle => 'آپ کی ترمیم کے دوران یہ کام بدل گیا';

  @override
  String get taskdetailConflictMessage =>
      'آپ کا غیر محفوظ متن نئے ورژن پر محفوظ نہیں کیا گیا۔ اپنی ترمیم اس کے اوپر محفوظ کرنے کے لیے \"میری ترمیم رکھیں\" چنیں، یا تازہ ورژن لوڈ کر کے اپنی ترمیم چھوڑ دیں۔';

  @override
  String get taskdetailConflictKeep => 'میری ترمیم رکھیں';

  @override
  String get taskdetailConflictLatest => 'تازہ ترین لوڈ کریں';

  @override
  String get taskdetailUnsavedTitle => 'آپ کے نوٹس محفوظ نہیں ہو سکے';

  @override
  String get taskdetailUnsavedMessage =>
      'غیر محفوظ متن رد کریں، یا ترمیم جاری رکھ کر دوبارہ کوشش کریں۔';

  @override
  String get taskdetailActivity => 'سرگرمی';

  @override
  String taskdetailCreated(String when) {
    return 'بنایا گیا ⁨$when⁩';
  }

  @override
  String taskdetailEdited(String when) {
    return 'ترمیم ہوئی ⁨$when⁩';
  }

  @override
  String taskdetailCompleted(String when) {
    return 'مکمل ہوا ⁨$when⁩';
  }

  @override
  String get taskdetailSubtasks => 'ذیلی کام';

  @override
  String taskdetailSubtaskProgress(int done, int total) {
    return '$total میں سے $done مکمل';
  }

  @override
  String get taskdetailSubtasksError => 'ذیلی کام لوڈ نہیں ہو سکے۔';

  @override
  String get taskdetailSubtaskHint => 'ذیلی کام شامل کریں';

  @override
  String get taskdetailSubtaskAddLabel => 'نئے ذیلی کام کا عنوان';

  @override
  String get taskdetailSubtaskAdd => 'شامل کریں';

  @override
  String get taskdetailSubtaskTitleLabel => 'ذیلی کام کا عنوان';

  @override
  String taskdetailSubtaskComplete(String title) {
    return '⁨$title⁩ مکمل کریں';
  }

  @override
  String taskdetailSubtaskReopen(String title) {
    return '⁨$title⁩ دوبارہ کھولیں';
  }

  @override
  String taskdetailSubtaskMore(String title) {
    return '⁨$title⁩ کے اعمال';
  }

  @override
  String get taskdetailSubtaskMenu => 'ذیلی کام کے اعمال';

  @override
  String get taskdetailSubtaskUp => 'اوپر کریں';

  @override
  String get taskdetailSubtaskDown => 'نیچے کریں';

  @override
  String get taskdetailSubtaskMoveEdge => 'یہ پہلے ہی فہرست کے آخر میں ہے۔';

  @override
  String get taskdetailSubtaskDelete => 'ذیلی کام حذف کریں';

  @override
  String get taskdetailSubtaskFailed => 'ذیلی کام کی تبدیلی محفوظ نہیں ہو سکی۔';

  @override
  String get taskdetailResize => 'کام کے پینل کا سائز بدلیں';

  @override
  String get taskdetailDraftToast =>
      'نوٹس محفوظ نہیں ہوئے، بحال کرنے کے لیے ٹیپ کریں';

  @override
  String get taskdetailDraftConflictToast =>
      'کام کہیں اور بدل گیا، اس لیے آپ کا متن محفوظ نہیں ہوا۔ بحال کرنے کے لیے ٹیپ کریں۔';

  @override
  String get taskdetailDraftDeletedToast =>
      'کام حذف ہو گیا، اس لیے آپ کا متن محفوظ نہیں ہو سکا۔';

  @override
  String get taskdetailDraftRestore => 'بحال کریں';

  @override
  String get taskdetailDraftDiscard => 'رد کریں';

  @override
  String get taskdetailDraftCopy => 'متن کاپی کریں';

  @override
  String get taskdetailDraftCopied => 'کاپی ہو گیا';

  @override
  String get taskdetailDraftBanner =>
      'آپ کا پہلے کا ایک غیر محفوظ متن موجود ہے۔';

  @override
  String get taskdetailDeletedTitle => 'یہ کام حذف ہو گیا';

  @override
  String get taskdetailDeletedMessage =>
      'آپ کا متن محفوظ نہیں ہو سکا کیونکہ کام کہیں اور حذف ہو گیا۔ اسے رکھنے کے لیے کاپی کر لیں۔';

  @override
  String get notifsBack => 'ترتیبات پر واپس';

  @override
  String get notifsRemindersTitle => 'یاد دہانیاں';

  @override
  String get notifsRemindersIntro =>
      'وہ سب کچھ جو آپ کو اطلاع دینے کے لیے مقرر ہے، آپ کے مقامی وقت میں۔';

  @override
  String get notifsSettingsTitle => 'اطلاعات کی ترتیبات';

  @override
  String get notifsSettingsIntro =>
      'یاد دہانیاں اسی آلے پر مقرر ہوتی ہیں۔ یہ TaskFlow بند ہونے پر بھی آتی ہیں۔';

  @override
  String get notifsSectionTitle => 'اطلاعات';

  @override
  String get notifsRowSettingsTitle => 'اطلاعات کی ترتیبات';

  @override
  String get notifsRowSettingsBody =>
      'اجازت، خاموش اوقات اور یاد دہانی کا ڈیفالٹ وقت';

  @override
  String get notifsRowRemindersTitle => 'یاد دہانیاں';

  @override
  String get notifsRowRemindersBody =>
      'وہ سب کچھ جو آپ کو اطلاع دینے کے لیے مقرر ہے';

  @override
  String get notifsLoading => 'یاد دہانیاں لوڈ ہو رہی ہیں';

  @override
  String get notifsLoadError => 'یاد دہانیاں لوڈ نہیں ہو سکیں۔';

  @override
  String get notifsEmptyTitle => 'کوئی یاد دہانی مقرر نہیں';

  @override
  String get notifsEmptyBody =>
      'کسی کام میں یاد دہانی شامل کریں تو وہ یہاں نظر آئے گی۔';

  @override
  String get notifsSourceTask => 'کام';

  @override
  String get notifsRepeatOnce => 'ایک بار';

  @override
  String get notifsRepeatRepeating => 'دہرایا جانے والا کام';

  @override
  String get notifsRepeatSnoozed => 'ٹالی ہوئی';

  @override
  String notifsFireAt(DateTime date, String time) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString، ⁨$time⁩ بجے';
  }

  @override
  String get notifsStatusScheduled => 'مقرر';

  @override
  String get notifsStatusFailed => 'درج نہیں ہوئی';

  @override
  String get notifsErrPermissionDenied =>
      'اطلاعات کی اجازت نہیں ہے، اس لیے سسٹم کو یہ یاد دہانی نہیں دی گئی۔';

  @override
  String get notifsErrPastTime => 'وقت پہلے ہی گزر چکا تھا۔';

  @override
  String get notifsErrInvalidId =>
      'سسٹم نے اس یاد دہانی کی شناخت قبول نہیں کی۔';

  @override
  String get notifsErrIdCollision =>
      'کوئی اور یاد دہانی اسی سسٹم شناخت کو استعمال کرتی ہے۔';

  @override
  String get notifsErrPlatform => 'سسٹم نے یہ یاد دہانی قبول نہیں کی۔';

  @override
  String get notifsErrCancelFailed => 'سسٹم یہ یاد دہانی منسوخ نہیں کر سکا۔';

  @override
  String get notifsRetry => 'دوبارہ کوشش کریں';

  @override
  String get notifsChangeTime => 'وقت بدلیں';

  @override
  String get notifsCancelReminder => 'یاد دہانی منسوخ کریں';

  @override
  String get notifsCancelAll => 'سب منسوخ کریں';

  @override
  String get notifsTest => 'آزمائشی اطلاع بھیجیں';

  @override
  String get notifsTestTitle => 'TaskFlow کی آزمائش';

  @override
  String get notifsTestBody =>
      'اگر آپ یہ پڑھ سکتے ہیں تو یاد دہانیاں آپ تک پہنچتی ہیں۔';

  @override
  String get notifsTestSent => 'چند سیکنڈ میں ایک آزمائشی اطلاع آئے گی۔';

  @override
  String get notifsTestFailed =>
      'آزمائشی اطلاع مقرر نہیں ہو سکی۔ اوپر دیے گئے مسائل دیکھیں۔';

  @override
  String get notifsCancelTitle => 'یہ یاد دہانی منسوخ کریں؟';

  @override
  String notifsCancelMessage(String title) {
    return '⁨$title⁩ اس وقت آپ کو یاد نہیں دلائے گا۔ کام رہتا ہے۔';
  }

  @override
  String notifsCancelMessageRepeating(String title) {
    return 'صرف اس دن کی یاد دہانی منسوخ ہوگی۔ ⁨$title⁩ کے باقی دن آپ کو یاد دلاتے رہیں گے۔';
  }

  @override
  String get notifsCancelConfirm => 'یاد دہانی منسوخ کریں';

  @override
  String get notifsKeep => 'رکھیں';

  @override
  String get notifsCancelAllTitle => 'تمام یاد دہانیاں منسوخ کریں؟';

  @override
  String notifsCancelAllMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'یہ یہاں درج $count یاد دہانیاں منسوخ کر دے گا۔',
      one: 'یہ یہاں درج 1 یاد دہانی منسوخ کر دے گا۔',
    );
    return '$_temp0 آپ کے کام رہتے ہیں۔';
  }

  @override
  String get notifsCancelAllConfirm => 'سب منسوخ کریں';

  @override
  String get notifsCancelledToast => 'یاد دہانی منسوخ ہو گئی۔';

  @override
  String get notifsCancelledAllToast => 'تمام یاد دہانیاں منسوخ ہو گئیں۔';

  @override
  String get notifsPermDeniedTitle => 'اطلاعات بند ہیں';

  @override
  String get notifsPermDeniedAndroid =>
      'اینڈرائیڈ TaskFlow کی اطلاعات روک رہا ہے، اس لیے یاد دہانیاں ظاہر نہیں ہو سکتیں۔ دوبارہ یاد دہانیاں پانے کے لیے انہیں اجازت دیں۔';

  @override
  String get notifsPermDeniedWindows =>
      'TaskFlow کے لیے ونڈوز کی اطلاعات بند ہیں، اس لیے یاد دہانیاں ظاہر نہیں ہو سکتیں۔ انہیں ونڈوز کی ترتیبات میں چالو کریں۔';

  @override
  String get notifsAllow => 'اطلاعات کی اجازت دیں';

  @override
  String get notifsOpenSettings => 'سسٹم کی ترتیبات کھولیں';

  @override
  String get notifsRationaleTitle => 'یاد دہانیوں کو اطلاع دینے کی اجازت دیں؟';

  @override
  String get notifsRationaleBody =>
      'TaskFlow آپ کے سسٹم سے اجازت مانگتا ہے تاکہ یاد دہانی کا وقت آنے پر وہ ظاہر ہو سکے، چاہے ایپ بند ہو۔ کچھ بھی آپ کے آلے سے باہر نہیں جاتا۔';

  @override
  String get notifsRationaleContinue => 'جاری رکھیں';

  @override
  String get notifsRationaleCancel => 'ابھی نہیں';

  @override
  String get notifsExactTitle => 'یاد دہانیاں چند منٹ دیر سے آ سکتی ہیں';

  @override
  String get notifsExactBody =>
      'اینڈرائیڈ نے TaskFlow کو ٹھیک وقت کے الارم کی اجازت نہیں دی۔ یاد دہانیاں پھر بھی آتی ہیں، مگر ٹھیک اسی منٹ پر نہیں۔';

  @override
  String get notifsExactAction => 'ٹھیک وقت کے الارم کی اجازت دیں';

  @override
  String notifsFailedTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count یاد دہانیاں مقرر نہیں ہو سکیں',
      one: '1 یاد دہانی مقرر نہیں ہو سکی',
    );
    return '$_temp0';
  }

  @override
  String get notifsFailedBody =>
      'سسٹم نے انہیں قبول نہیں کیا۔ نیچے ہر ایک کی وجہ لکھی ہے۔';

  @override
  String get notifsBatteryTitle =>
      'کچھ فون بیٹری بچانے کے لیے یاد دہانیاں روک دیتے ہیں';

  @override
  String get notifsBatteryBody =>
      'اگر یاد دہانیاں دیر سے آئیں یا بالکل نہ آئیں تو TaskFlow کو بیٹری کی اصلاح سے الگ کر دیں۔';

  @override
  String get notifsBatteryAction => 'بیٹری کی ترتیبات کھولیں';

  @override
  String get notifsFocusTitle => '\"فوکس اسسٹ\" یاد دہانیاں روک سکتا ہے';

  @override
  String get notifsFocusBody =>
      'جب فوکس یا \"ڈسٹرب نہ کریں\" چالو ہو تو ونڈوز اطلاعات کو نظر سے دور رکھ سکتا ہے۔ وہ اطلاعاتی مرکز میں انتظار کرتی ہیں۔';

  @override
  String get notifsFocusAction => 'اطلاعات کی ترتیبات کھولیں';

  @override
  String get notifsManualAndroid =>
      'اینڈرائیڈ کی ترتیبات کھولیں، پھر ایپس، TaskFlow، اطلاعات۔';

  @override
  String get notifsManualAndroidBattery =>
      'اینڈرائیڈ کی ترتیبات کھولیں، پھر بیٹری، اور TaskFlow کو \"بلا پابندی\" پر رکھیں۔';

  @override
  String get notifsManualWindows =>
      'ونڈوز کی ترتیبات کھولیں، پھر سسٹم، اطلاعات، اور TaskFlow چالو کریں۔';

  @override
  String get notifsPermissionHeading => 'اجازت';

  @override
  String get notifsPermAllowed => 'اطلاعات کی اجازت ہے۔';

  @override
  String get notifsPermBlocked => 'اطلاعات بلاک ہیں۔';

  @override
  String get notifsTypesHeading => 'کن باتوں کی اطلاع دی جائے';

  @override
  String get notifsTypeTask => 'کام کی یاد دہانیاں';

  @override
  String get notifsTypeHabit => 'عادت کی یاد دہانیاں';

  @override
  String get notifsTypeStreak => 'سلسلہ ٹوٹنے کا خطرہ';

  @override
  String get notifsTypeTrigger => 'مقررہ محرکات';

  @override
  String get notifsTypeCelebration => 'جشن کی آوازیں';

  @override
  String get notifsArrivesHabits => 'عادات کے ساتھ آئے گا۔';

  @override
  String get notifsArrivesAutomations => 'آٹومیشنز کے ساتھ آئے گا۔';

  @override
  String get notifsArrivesProgression => 'ترقی کے نظام کے ساتھ آئے گا۔';

  @override
  String get notifsQuietHeading => 'خاموش اوقات';

  @override
  String get notifsQuietToggle => 'خاموش اوقات میں یاد دہانیاں روک رکھیں';

  @override
  String get notifsQuietHelp =>
      'جو یاد دہانی خاموش اوقات میں پڑے وہ ان کے ختم ہونے پر آتی ہے۔';

  @override
  String get notifsQuietFrom => 'خاموش اوقات کا آغاز';

  @override
  String get notifsQuietTo => 'خاموش اوقات کا اختتام';

  @override
  String get notifsQuietSame => 'آغاز اور اختتام کے وقت مختلف ہونے چاہییں۔';

  @override
  String get notifsDefaultHeading => 'ڈیفالٹ یاد دہانی';

  @override
  String get notifsDefaultHelp =>
      'جب آپ مقررہ تاریخ والے کام میں یاد دہانی شامل کریں تو یہ استعمال ہوتی ہے۔';

  @override
  String get notifsDefaultLabel => 'ڈیفالٹ یاد دہانی کا وقت';

  @override
  String get notifsDefaultAtDue => 'مقررہ وقت پر';

  @override
  String get notifsSeeReminders => 'مقررہ یاد دہانیاں دیکھیں';

  @override
  String get notifsEditTitle => 'یاد دہانی کا وقت بدلیں';

  @override
  String get notifsEditSave => 'محفوظ کریں';

  @override
  String get notifsEditCancel => 'منسوخ کریں';

  @override
  String get notifsEditRemove => 'یاد دہانی ہٹائیں';

  @override
  String get notifsEditIncomplete => 'تاریخ اور وقت چنیں۔';

  @override
  String get notifsEditSavedToast => 'یاد دہانی کا وقت بدل گیا۔';

  @override
  String get notifsEmptyAction => 'کاموں پر جائیں';

  @override
  String get paletteTitle => 'تلاش اور کمانڈز';

  @override
  String get paletteScreenTitle => 'تلاش';

  @override
  String get paletteBack => 'واپس';

  @override
  String get paletteInputHint => 'تلاش کریں یا کمانڈ لکھیں';

  @override
  String get paletteInputLabel => 'کام، منصوبے اور کمانڈز تلاش کریں';

  @override
  String get paletteClear => 'تلاش صاف کریں';

  @override
  String get paletteFilterLabel => 'نتائج کو قسم کے مطابق چھانٹیں';

  @override
  String get paletteFilterAll => 'سب';

  @override
  String get paletteKindTask => 'کام';

  @override
  String get paletteKindProject => 'منصوبے';

  @override
  String get paletteKindArea => 'شعبے';

  @override
  String get paletteKindTag => 'ٹیگ';

  @override
  String get paletteKindSetting => 'ترتیبات';

  @override
  String get paletteKindCommand => 'کمانڈز';

  @override
  String get paletteSuggested => 'تجویز کردہ کمانڈز';

  @override
  String get paletteRecentSearches => 'حالیہ تلاشیں';

  @override
  String get paletteRecentItems => 'حالیہ چیزیں';

  @override
  String get paletteClearRecents => 'سب صاف کریں';

  @override
  String get paletteSearching => 'تلاش ہو رہی ہے';

  @override
  String paletteGroupFailed(String group) {
    return '⁨$group⁩ میں تلاش نہیں ہو سکی۔ باقی نتائج یہیں ہیں۔';
  }

  @override
  String paletteNoResults(String query) {
    return '\"⁨$query⁩\" سے کچھ میل نہیں کھاتا۔';
  }

  @override
  String get paletteNoResultsHint =>
      'کم یا چھوٹے الفاظ آزمائیں، یا فلٹر \"سب\" پر کریں۔';

  @override
  String paletteCreateTask(String query) {
    return 'کام \"⁨$query⁩\" بنائیں';
  }

  @override
  String get paletteShowAll => 'مزید نتائج دکھائیں';

  @override
  String get paletteTip =>
      'حرکت کے لیے اوپر نیچے کے تیر، چننے کے لیے Enter، فلٹر کے لیے Tab اور بند کرنے کے لیے Esc استعمال کریں۔';

  @override
  String get paletteActionOpen => 'کھولیں';

  @override
  String get paletteActionComplete => 'مکمل کریں';

  @override
  String paletteCompleted(String title) {
    return '⁨$title⁩ مکمل ہو گیا۔';
  }

  @override
  String get paletteCompleteFailed => 'کام مکمل نہیں ہو سکا۔';

  @override
  String paletteTaskAdded(String title) {
    return '\"⁨$title⁩\" آپ کے ان باکس میں شامل ہو گیا۔';
  }

  @override
  String get paletteTitleTooLong =>
      'یہ عنوان کام کے لیے بہت لمبا ہے۔ اسے چھوٹا کر کے دوبارہ کوشش کریں۔';

  @override
  String get paletteTaskDone => 'مکمل';

  @override
  String paletteDueOn(String date) {
    return 'مقررہ تاریخ ⁨$date⁩';
  }

  @override
  String get paletteCmdCreateTask => 'کام بنائیں';

  @override
  String get paletteCmdCreateTaskHint => 'اپنے ان باکس میں کام شامل کریں';

  @override
  String get paletteCmdGoToday => 'آج پر جائیں';

  @override
  String get paletteCmdGoInbox => 'ان باکس پر جائیں';

  @override
  String get paletteCmdGoTasks => 'کاموں پر جائیں';

  @override
  String get paletteCmdGoCalendar => 'کیلنڈر پر جائیں';

  @override
  String get paletteCmdGoProjects => 'منصوبوں پر جائیں';

  @override
  String get paletteCmdGoSettings => 'ترتیبات پر جائیں';

  @override
  String get paletteCmdNavigation => 'نیویگیشن';

  @override
  String get paletteCmdToggleTheme => 'تھیم بدلیں';

  @override
  String get paletteCmdToggleThemeHint => 'ہلکی اور گہری کے درمیان';

  @override
  String get paletteCmdExport => 'ڈیٹا ایکسپورٹ کریں';

  @override
  String get paletteCmdExportHint =>
      'اپنے ڈیٹا کا بیک اپ بنائیں یا ایکسپورٹ کریں';

  @override
  String get paletteSettingBackupHint => 'بیک اپ، بحالی اور امپورٹ';

  @override
  String get paletteKindNote => 'نوٹس';

  @override
  String get paletteCmdGoNotes => 'نوٹس پر جائیں';

  @override
  String get paletteCmdGoReading => 'پڑھنے کی فہرست کھولیں';

  @override
  String get paletteCmdGoRoadmap => 'روڈ میپ کھولیں';

  @override
  String get paletteCmdGoDependencies => 'انحصار کا گراف کھولیں';

  @override
  String get paletteCmdGoWhiteboard => 'وائٹ بورڈ کھولیں';

  @override
  String get paletteCmdGoKnowledgeGraph => 'علمی گراف کھولیں';

  @override
  String get paletteCmdGoTemplates => 'سانچے کھولیں';

  @override
  String get syncSectionTitle => 'ہم آہنگی';

  @override
  String get syncRowTitle => 'آلات کے درمیان ہم آہنگی';

  @override
  String get syncRowBodyOff => 'اپنے پی سی اور فون پر اپنے کام ایک جیسے رکھیں';

  @override
  String get syncRowBodyOn => 'چالو';

  @override
  String get syncBack => 'ترتیبات پر واپس';

  @override
  String get syncTitle => 'ہم آہنگی';

  @override
  String get syncLoadFailed => 'ہم آہنگی کی ترتیبات لوڈ نہیں ہو سکیں۔';

  @override
  String get syncSetupIntro =>
      'ہم آہنگی آپ کے تمام آلات پر آپ کے کام ایک جیسے رکھتی ہے، بغیر کسی اکاؤنٹ یا سرور کے۔ آپ کا ڈیٹا صرف آپ کے اپنے آلات کے درمیان جاتا ہے اور ایک جوڑنے کے کوڈ سے خفیہ کیا جاتا ہے جو صرف آپ کے پاس ہے۔';

  @override
  String get syncSetupNameLabel => 'اس آلے کا نام';

  @override
  String get syncSetupNameHint => 'مثلاً ڈیسک کا پی سی';

  @override
  String get syncSetupHowTitle => 'آپ کے آلات کیسے جڑیں؟';

  @override
  String get syncSetupLanTitle => 'ایک ہی وائی فائی';

  @override
  String get syncSetupLanBody =>
      'ایک ہی نیٹ ورک کے آلات ایک دوسرے کو ڈھونڈ لیتے ہیں۔ ہم آہنگی کے لیے دونوں پر TaskFlow کھلا ہونا چاہیے۔';

  @override
  String get syncSetupFolderTitle => 'مشترکہ فولڈر';

  @override
  String get syncSetupFolderBody =>
      'ایسا فولڈر استعمال کریں جسے کوئی اور ٹول آپ کے پی سیز پر ایک جیسا رکھتا ہو، جیسے Syncthing یا OneDrive۔';

  @override
  String get syncSetupFolderAndroid =>
      'اینڈرائیڈ پر دستیاب نہیں۔ اپنے فون پر \"ایک ہی وائی فائی\" استعمال کریں۔';

  @override
  String get syncSetupFolderPick => 'فولڈر چنیں';

  @override
  String get syncSetupFolderDialog => 'مشترکہ ہم آہنگی فولڈر چنیں';

  @override
  String get syncSetupFolderNone => 'ابھی کوئی فولڈر نہیں چنا۔';

  @override
  String syncSetupFolderPicked(String path) {
    return 'فولڈر: ⁨$path⁩';
  }

  @override
  String get syncSetupCodeTitle => 'جوڑنے کا کوڈ';

  @override
  String get syncSetupNewTitle => 'نیا گروپ شروع کریں';

  @override
  String get syncSetupNewBody =>
      'یہ پہلا آلہ ہے۔ یہ ایک کوڈ بناتا ہے جو آپ باقی آلات پر لکھیں گے۔';

  @override
  String get syncSetupJoinTitle => 'کوڈ سے شامل ہوں';

  @override
  String get syncSetupJoinBody =>
      'کسی اور آلے پر پہلے سے کوڈ نظر آ رہا ہے۔ اسے یہاں لکھیں۔';

  @override
  String get syncSetupWarnCode =>
      'یہ کوڈ خفیہ رکھیں۔ جس کے پاس بھی یہ ہو وہ آپ کا ہم آہنگ شدہ ڈیٹا پڑھ سکتا ہے۔ آپ اسے بعد میں \"ہم آہنگی\" میں دوبارہ دیکھ سکتے ہیں۔';

  @override
  String get syncSetupCodeLabel => 'آپ کے دوسرے آلے کا کوڈ';

  @override
  String get syncSetupCodeHint => 'حروف اور ہندسے، مثلاً 0G4W2-...';

  @override
  String get syncSetupNeedFolder => 'پہلے فولڈر چنیں۔';

  @override
  String get syncSetupNeedCode => 'پہلے اپنے دوسرے آلے کا کوڈ لکھیں۔';

  @override
  String get syncSetupGo => 'ہم آہنگی چالو کریں';

  @override
  String get syncCodeInvalid =>
      'یہ کوڈ درست نہیں۔ اس میں 26 حروف اور ہندسے ہوتے ہیں؛ ڈیش اور خالی جگہ کوئی فرق نہیں ڈالتے۔';

  @override
  String get syncCodeCopy => 'کاپی کریں';

  @override
  String get syncCodePaste => 'پیسٹ کریں';

  @override
  String get syncCodeCopied => 'کوڈ کاپی ہو گیا۔';

  @override
  String get syncStatusIdle => 'ہم آہنگی کے لیے تیار۔';

  @override
  String get syncStatusRunning => 'ہم آہنگی ہو رہی ہے...';

  @override
  String get syncStatusUpToDate => 'تازہ ترین ہے۔';

  @override
  String get syncStatusPartial =>
      'ہم آہنگی ہو گئی، مگر کچھ آلات نے جواب نہیں دیا';

  @override
  String syncStatusPartialBody(String devices) {
    return 'جواب نہیں دے رہے: ⁨$devices⁩۔ انہیں دوبارہ آزمایا جائے گا۔';
  }

  @override
  String get syncStatusUnreachable => 'آپ کے دوسرے آلات تک رسائی نہیں ہو رہی';

  @override
  String get syncStatusUnreachableLan =>
      'یقینی بنائیں کہ دوسرے آلات چالو ہیں، ان پر TaskFlow کھلا ہے، اور وہ اسی وائی فائی نیٹ ورک پر ہیں۔ کچھ ضائع نہیں ہوتا؛ تبدیلیاں بھیجے جانے تک انتظار کرتی ہیں۔';

  @override
  String get syncStatusUnreachableFolder =>
      'یقینی بنائیں کہ فولڈر دستیاب ہے اور اسے ہم آہنگ کرنے والا ٹول چل رہا ہے۔ کچھ ضائع نہیں ہوتا؛ تبدیلیاں بھیجے جانے تک انتظار کرتی ہیں۔';

  @override
  String get syncStatusUpdate =>
      'ہم آہنگی کے لیے اس آلے پر TaskFlow اپ ڈیٹ کریں';

  @override
  String get syncStatusUpdateBody =>
      'کوئی اور آلہ نیا ورژن چلا رہا ہے۔ کچھ ضائع نہیں ہوتا؛ یہ آلہ اپ ڈیٹ ہونے تک انتظار کرتا ہے۔';

  @override
  String get syncStatusCatchingUp => 'آپ کے دوسرے آلات کے برابر آ رہا ہے';

  @override
  String get syncStatusCatchingUpBody =>
      'یہ آلہ بہت دیر دور رہا۔ کچھ بھی بھیجنے سے پہلے یہ تازہ نقل پڑھ رہا ہے، تاکہ پرانی حذف شدہ چیزیں واپس نہ آ جائیں۔';

  @override
  String get syncStatusFailed => 'ہم آہنگی کام نہیں کر سکی';

  @override
  String get syncStatusFailedBody =>
      '\"ابھی ہم آہنگ کریں\" دوبارہ آزمائیں۔ اگر بار بار ناکام ہو تو نیچے دیا گیا موازنے کا ڈیٹا کاپی کر کے رپورٹ کریں۔';

  @override
  String get syncNeverSynced => 'ابھی تک ہم آہنگ نہیں ہوا۔';

  @override
  String syncLastSync(DateTime date, DateTime time) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return 'آخری ہم آہنگی $dateString، $timeString بجے۔';
  }

  @override
  String get syncNow => 'ابھی ہم آہنگ کریں';

  @override
  String get syncNowRunning => 'ہم آہنگی پہلے ہی جاری ہے۔';

  @override
  String get syncClockTitle => 'گھڑی کا مسئلہ';

  @override
  String get syncClockBody =>
      'جس آلے کی گھڑی ایک دن سے زیادہ آگے ہو اس کی تبدیلیاں روک لی جاتی ہیں، تاکہ ایک غلط گھڑی باقیوں کو خراب نہ کرے۔ اس آلے کی تاریخ اور وقت درست کریں، پھر \"ابھی ہم آہنگ کریں\" دبائیں۔ انتظار کے دوران کچھ ضائع نہیں ہوتا۔';

  @override
  String get syncDevicesTitle => 'آلات';

  @override
  String get syncThisDevice => 'یہ آلہ';

  @override
  String get syncNameSave => 'نام محفوظ کریں';

  @override
  String get syncDeviceNone =>
      'ابھی کوئی اور آلہ نہیں۔ اپنے دوسرے آلے پر اسی جوڑنے کے کوڈ کے ساتھ ہم آہنگی کی ترتیب کریں۔';

  @override
  String syncDeviceSeen(DateTime date, DateTime time) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return 'آخری بار $dateString، $timeString بجے نظر آیا';
  }

  @override
  String get syncDeviceStale =>
      'بہت دیر سے نظر نہیں آیا۔ اگر اب استعمال نہیں کرتے تو اسے بھلا دیں۔';

  @override
  String get syncDeviceNewer => 'اس آلے سے نیا ورژن چلا رہا ہے۔';

  @override
  String get syncDeviceOlder => 'پرانا ورژن چلا رہا ہے۔ اسے اپ ڈیٹ چاہیے۔';

  @override
  String get syncDeviceForget => 'بھلا دیں';

  @override
  String syncForgetTitle(String name) {
    return '⁨$name⁩ کو بھلا دیں؟';
  }

  @override
  String get syncForgetBody =>
      'دوسرے آلات پرانے حذف شدہ ریکارڈ صاف کرنے سے پہلے اس کا انتظار کرنا چھوڑ دیتے ہیں۔ اگر یہ بہت دیر بعد واپس آیا تو پہلے تازہ نقل سے برابر آئے گا۔ اس آلے پر کچھ حذف نہیں ہوتا۔';

  @override
  String get syncPlatformWindows => 'ونڈوز پی سی';

  @override
  String get syncPlatformAndroid => 'اینڈرائیڈ فون';

  @override
  String get syncPlatformOther => 'آلہ';

  @override
  String get syncNearbyTitle => 'اس نیٹ ورک پر ملے';

  @override
  String get syncNearbyNone =>
      'ابھی کوئی آلہ نہیں ملا۔ دوسرے آلے پر TaskFlow کھولیں اور چند سیکنڈ انتظار کریں۔';

  @override
  String get syncAddressTitle => 'پتے سے آلہ شامل کریں';

  @override
  String get syncAddressBody =>
      'کچھ وائی فائی نیٹ ورک آلات کو ایک دوسرے کو ڈھونڈنے نہیں دیتے۔ دوسرے آلے پر دکھایا گیا پتہ لکھیں۔';

  @override
  String syncMyAddresses(String addresses) {
    return 'اس آلے تک اس پتے سے پہنچا جا سکتا ہے: ⁨$addresses⁩';
  }

  @override
  String get syncAddressLabel => 'پتہ';

  @override
  String get syncAddressHint => '192.168.1.20:47601';

  @override
  String get syncAddressAdd => 'شامل کریں';

  @override
  String get syncAddressRemove => 'ہٹائیں';

  @override
  String get syncAddressInvalid => 'یہ 192.168.1.20:47601 جیسا پتہ نہیں ہے۔';

  @override
  String get syncCodeTitle => 'جوڑنے کا کوڈ';

  @override
  String get syncCodeBody =>
      'یہ کوڈ اپنے دوسرے آلات پر لکھیں۔ جس کے پاس بھی یہ ہو وہ آپ کا ہم آہنگ شدہ ڈیٹا پڑھ سکتا ہے۔';

  @override
  String get syncCodeHidden => '*****-*****-*****-*****-*****-*';

  @override
  String get syncCodeShow => 'دکھائیں';

  @override
  String get syncCodeHide => 'چھپائیں';

  @override
  String get syncHealthTitle => 'صحت';

  @override
  String get syncHealthNothingWaiting => 'بھیجنے کے لیے کچھ منتظر نہیں۔';

  @override
  String syncHealthWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count تبدیلیاں بھیجے جانے کی منتظر ہیں۔',
      one: '$count تبدیلی بھیجے جانے کی منتظر ہے۔',
    );
    return '$_temp0';
  }

  @override
  String syncHealthDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count حذف شدہ چیزیں حفاظت کے لیے رکھی گئی ہیں۔',
      one: '$count حذف شدہ چیز حفاظت کے لیے رکھی گئی ہے۔',
    );
    return '$_temp0';
  }

  @override
  String syncHealthHeldBack(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'دوسرے آلات کی $count تبدیلیاں روکی گئی ہیں۔',
      one: 'دوسرے آلے کی $count تبدیلی روکی گئی ہے۔',
    );
    return '$_temp0';
  }

  @override
  String syncHealthReplaced(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'بدلے گئے نوٹ کے $count ورژن رکھے گئے ہیں۔',
      one: 'بدلے گئے نوٹ کا $count ورژن رکھا گیا ہے۔',
    );
    return '$_temp0';
  }

  @override
  String get syncHealthDailyNone => 'ابھی روزانہ جانچ نہیں ہوئی۔';

  @override
  String syncHealthDailyMatch(int matched, int total) {
    return 'آخری روزانہ جانچ: $total میں سے $matched آلات پر ڈیٹا ایک جیسا ہے۔';
  }

  @override
  String syncHealthDailyDiffer(int differing, int total) {
    return 'آخری روزانہ جانچ: $total میں سے $differing آلات پر ڈیٹا مختلف نظر آیا۔ یہ تاخیر کی وجہ سے ہو سکتا ہے؛ اگلی ہم آہنگی کے بعد دوبارہ دیکھیں۔';
  }

  @override
  String get syncCompareCopy => 'موازنے کا ڈیٹا کاپی کریں';

  @override
  String get syncCompareCopied => 'موازنے کا ڈیٹا کاپی ہو گیا۔';

  @override
  String get syncAttnTitle => 'توجہ درکار ہے';

  @override
  String get syncAttnNone => 'کسی چیز پر توجہ کی ضرورت نہیں۔';

  @override
  String syncAttnRejected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'دوسرے آلات کی $count فائلیں نہیں کھل سکیں۔',
      one: 'دوسرے آلے کی $count فائل نہیں کھل سکی۔',
    );
    return '$_temp0';
  }

  @override
  String get syncAttnRejectedWhy =>
      'عموماً آلات کے جوڑنے کے کوڈ مختلف ہوتے ہیں۔ دیکھیں کہ ہر آلہ ایک ہی کوڈ استعمال کر رہا ہے۔ کچھ بدلا یا حذف نہیں ہوا۔';

  @override
  String syncAttnIncomplete(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count فائلیں ابھی کاپی ہو رہی تھیں۔',
      one: '$count فائل ابھی کاپی ہو رہی تھی۔',
    );
    return '$_temp0';
  }

  @override
  String get syncAttnIncompleteWhy =>
      'فولڈر کو ہم آہنگ کرنے والا ٹول ابھی فارغ نہیں ہوا تھا۔ اگلی ہم آہنگی میں اسے دوبارہ پڑھا جائے گا۔';

  @override
  String syncAttnHeld(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count فائلیں مختلف ورژن کی وجہ سے روکی گئی ہیں۔',
      one: '$count فائل مختلف ورژن کی وجہ سے روکی گئی ہے۔',
    );
    return '$_temp0';
  }

  @override
  String get syncAttnHeldWhy =>
      'دوسرا آلہ TaskFlow کا مختلف ورژن چلا رہا ہے۔ تبدیلیاں رکھی جاتی ہیں اور دونوں کے ایک ورژن پر آتے ہی لاگو ہو جاتی ہیں۔';

  @override
  String syncAttnItem(String kind, String name) {
    return '⁨$kind⁩: ⁨$name⁩';
  }

  @override
  String get syncKindTask => 'کام';

  @override
  String get syncKindSubtask => 'ذیلی کام';

  @override
  String get syncKindProject => 'منصوبہ';

  @override
  String get syncKindArea => 'شعبہ';

  @override
  String get syncKindTag => 'ٹیگ';

  @override
  String get syncKindTaskTag => 'کام پر ٹیگ';

  @override
  String get syncKindRepeat => 'دہرانے کا اصول';

  @override
  String get syncKindRepeatException => 'دہرانے کا استثنا';

  @override
  String get syncKindReminder => 'یاد دہانی';

  @override
  String get syncKindOther => 'چیز';

  @override
  String get syncFieldNotes => 'نوٹس';

  @override
  String get syncFieldDescription => 'تفصیل';

  @override
  String get syncFieldOther => 'متن';

  @override
  String syncConflictBody(String field) {
    return 'دو آلات نے ایک ہی وقت میں ⁨$field⁩ بدلا۔ بعد والی تبدیلی دکھائی گئی ہے۔ یہ پہلے والا ورژن یہاں رکھا گیا ہے تاکہ آپ اسے واپس کاپی کر سکیں:';
  }

  @override
  String get syncConflictEmpty => '(خالی)';

  @override
  String get syncParkedClock =>
      'ایسے آلے نے بھیجا جس کی گھڑی ایک دن سے زیادہ آگے ہے۔ گھڑی درست ہونے تک روکا گیا ہے۔';

  @override
  String get syncParkedMissingParent =>
      'اس منصوبے یا کام کے انتظار میں جس سے یہ تعلق رکھتا ہے۔ وہ آتے ہی خود بخود لاگو ہو جائے گا۔';

  @override
  String get syncParkedAwaitingSurvivor =>
      'ایک نقل کے ساتھ ضم ہونے کے انتظار میں۔ یہ خود بخود لاگو ہو جائے گا۔';

  @override
  String get syncParkedQuarantine =>
      'ایسے آلے نے بھیجا جو بہت دیر دور رہا۔ روکا گیا ہے تاکہ حذف شدہ چیزیں واپس نہ آ جائیں۔';

  @override
  String get syncParkedConstraint =>
      'لاگو نہیں ہو سکا کیونکہ یہ اس آلے کی کسی چیز سے ٹکراتا ہے، مثلاً ایک ہی نام۔ اسے رکھا گیا ہے اور کچھ حذف نہیں ہوا۔';

  @override
  String get syncOffTitle => 'ہم آہنگی بند کریں';

  @override
  String get syncOffBody =>
      'اس آلے پر ہم آہنگی روک دیتا ہے اور جوڑنے کا کوڈ بھلا دیتا ہے۔ آپ کا ڈیٹا یہیں رہتا ہے۔ دوسرے آلات 83 دن تک اس کا انتظار کرتے رہتے ہیں؛ اسے روکنے کے لیے ان پر \"بھلا دیں\" استعمال کریں۔';

  @override
  String get syncOffButton => 'اس آلے پر ہم آہنگی بند کریں';

  @override
  String get syncOffConfirmTitle => 'ہم آہنگی بند کریں؟';

  @override
  String get syncOffConfirmBody =>
      'یہ آلہ ہم آہنگی روک دے گا اور جوڑنے کا کوڈ بھلا دے گا۔ دوبارہ ہم آہنگی کے لیے آپ کو کوڈ دوبارہ لکھنا ہوگا۔';

  @override
  String get syncOffConfirm => 'بند کریں';

  @override
  String get calToday => 'آج';

  @override
  String get calAddTask => 'کام شامل کریں';

  @override
  String get calPreviousWeek => 'پچھلا ہفتہ';

  @override
  String get calNextWeek => 'اگلا ہفتہ';

  @override
  String get calPreviousDays => 'پچھلے تین دن';

  @override
  String get calNextDays => 'اگلے تین دن';

  @override
  String get calPreviousDay => 'پچھلا دن';

  @override
  String get calNextDay => 'اگلا دن';

  @override
  String calRangeTitle(DateTime start, DateTime end) {
    final intl.DateFormat startDateFormat = intl.DateFormat.MMMd(localeName);
    final String startString = startDateFormat.format(start);
    final intl.DateFormat endDateFormat = intl.DateFormat.yMMMd(localeName);
    final String endString = endDateFormat.format(end);

    return '$startString تا $endString';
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
    return 'ہفتہ $week';
  }

  @override
  String get calFilterTasks => 'کام';

  @override
  String get calFilterRepeating => 'دہرائے جانے والے';

  @override
  String get calFilterFocus => 'توجہ کے سیشن';

  @override
  String get calMoreLabel => 'فلٹر اور مزید';

  @override
  String get calAllDay => 'سارا دن';

  @override
  String calAllDayMore(int count) {
    return '+$count مزید';
  }

  @override
  String get calFocusUntitled => 'توجہ کا سیشن';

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

    return '$startString تا $endString';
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
        'yes': '، آج',
        'other': '',
      },
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کام',
      one: '1 کام',
      zero: 'کچھ طے نہیں',
    );
    return '$dateString$_temp0، $_temp1';
  }

  @override
  String calDayTotals(int count, String time) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کام',
      one: '1 کام',
    );
    return '$_temp0، ⁨$time⁩';
  }

  @override
  String calBlockLabel(String kind, String title, String range) {
    String _temp0 = intl.Intl.selectLogic(
      kind,
      {
        'focus': 'توجہ کا سیشن، ⁨$title⁩، ⁨$range⁩',
        'repeat': '⁨$title⁩، دہرایا جانے والا، ⁨$range⁩',
        'done': '⁨$title⁩، مکمل، ⁨$range⁩',
        'other': '⁨$title⁩، ⁨$range⁩',
      },
    );
    return '$_temp0';
  }

  @override
  String calGridLabel(DateTime date) {
    final intl.DateFormat dateDateFormat =
        intl.DateFormat.MMMMEEEEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString سے وقت کا جدول';
  }

  @override
  String calSlotLabel(DateTime day, DateTime time) {
    final intl.DateFormat dayDateFormat = intl.DateFormat.EEEE(localeName);
    final String dayString = dayDateFormat.format(day);
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return '$dayString کو $timeString پر رکھیں';
  }

  @override
  String get calMoveEarlier => '15 منٹ پہلے کریں';

  @override
  String get calMoveLater => '15 منٹ بعد کریں';

  @override
  String get calMovePreviousDay => 'پچھلے دن میں منتقل کریں';

  @override
  String get calMoveNextDay => 'اگلے دن میں منتقل کریں';

  @override
  String get calLonger => '15 منٹ لمبا کریں';

  @override
  String get calShorter => '15 منٹ چھوٹا کریں';

  @override
  String get calStripLabel => 'اس ہفتے کے دن';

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
  String get calEmptyPointer =>
      'اس منظر میں کچھ طے نہیں۔ بلاک شامل کرنے کے لیے کسی دن پر گھسیٹیں۔';

  @override
  String get calEmptyTouch =>
      'اس منظر میں کچھ طے نہیں۔ بلاک شامل کرنے کے لیے کسی وقت پر ٹیپ کریں۔';

  @override
  String get calLoadErrorTitle => 'کیلنڈر لوڈ نہیں ہو سکا';

  @override
  String get calLoadError =>
      'آپ کے کام محفوظ ہیں۔ تھوڑی دیر بعد دوبارہ کوشش کریں۔';

  @override
  String get calRetry => 'دوبارہ کوشش کریں';

  @override
  String get calCreateTitle => 'نیا کام';

  @override
  String calCreateWhen(DateTime date, String range) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString، ⁨$range⁩';
  }

  @override
  String get calCreateLabel => 'کام کا عنوان';

  @override
  String get calCreateHint => 'یہ کیا ہے؟';

  @override
  String get calCreateAdd => 'شامل کریں';

  @override
  String get calCreateCancel => 'منسوخ کریں';

  @override
  String get calCreateNeedsTitle => 'پہلے عنوان لکھیں۔';

  @override
  String get calEditorStart => 'آغاز کا وقت';

  @override
  String get calEditorLength => 'دورانیہ';

  @override
  String get calEditorLengthInvalid => 'ایسا دورانیہ لکھیں جیسے 45m یا 1h 30m۔';

  @override
  String get calEditorInvalid =>
      'آغاز کا وقت اور ایسا دورانیہ لگائیں جو آدھی رات سے پہلے ختم ہو۔';

  @override
  String get calEditorSave => 'محفوظ کریں';

  @override
  String get calEditorOpen => 'کام کھولیں';

  @override
  String get calEditorComplete => 'مکمل نشان زد کریں';

  @override
  String get calEditorReopen => 'نامکمل نشان زد کریں';

  @override
  String get calEditorUnschedule => 'کیلنڈر سے ہٹائیں';

  @override
  String calToastScheduled(String title) {
    return '⁨$title⁩ مقرر ہو گیا۔';
  }

  @override
  String calToastMoved(String title) {
    return '⁨$title⁩ منتقل ہو گیا۔';
  }

  @override
  String calToastResized(String title) {
    return '⁨$title⁩ کا دورانیہ بدل گیا۔';
  }

  @override
  String calToastUpdated(String title) {
    return '⁨$title⁩ اپ ڈیٹ ہو گیا۔';
  }

  @override
  String calToastUnscheduled(String title) {
    return '⁨$title⁩ کیلنڈر سے ہٹا دیا گیا۔';
  }

  @override
  String calToastMovedToDay(String title) {
    return '⁨$title⁩ دوسرے دن میں منتقل ہو گیا۔';
  }

  @override
  String calToastAdded(String title) {
    return '⁨$title⁩ شامل ہو گیا۔';
  }

  @override
  String calToastDone(String title) {
    return '⁨$title⁩ مکمل نشان زد ہو گیا۔';
  }

  @override
  String calToastReopened(String title) {
    return '⁨$title⁩ نامکمل نشان زد ہو گیا۔';
  }

  @override
  String get calModeLabel => 'کیلنڈر کا منظر';

  @override
  String get calModeWeek => 'ہفتہ';

  @override
  String get calModeMonth => 'مہینہ';

  @override
  String calMonthTitle(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMM(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String get calPreviousMonth => 'پچھلا مہینہ';

  @override
  String get calNextMonth => 'اگلا مہینہ';

  @override
  String calMonthGridLabel(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMM(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString کا مہینہ';
  }

  @override
  String get calOverdue => 'تاخیر شدہ';

  @override
  String calMonthMore(int count) {
    return '+$count مزید';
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
        'yes': '، آج',
        'other': '',
      },
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کام',
      one: '1 کام',
      zero: 'کچھ طے نہیں',
    );
    String _temp2 = intl.Intl.selectLogic(
      density,
      {
        'none': '',
        'light': '، ہلکا بوجھ',
        'moderate': '، درمیانہ بوجھ',
        'heavy': '، بھاری بوجھ',
        'other': '، بہت بھاری بوجھ',
      },
    );
    String _temp3 = intl.Intl.selectLogic(
      overdue,
      {
        'yes': '، تاخیر شدہ',
        'other': '',
      },
    );
    return '$dateString$_temp0، $_temp1$_temp2$_temp3';
  }

  @override
  String get calMonthEmpty =>
      'اس مہینے کچھ طے نہیں۔ کام شامل کرنے کے لیے کوئی دن چنیں۔';

  @override
  String calMonthSummary(String summary) {
    return 'اس مہینے: ⁨$summary⁩';
  }

  @override
  String calDetailTitle(DateTime date) {
    final intl.DateFormat dateDateFormat =
        intl.DateFormat.MMMMEEEEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String get calDetailEmptyTitle => 'کچھ طے نہیں';

  @override
  String get calDetailEmpty => 'اس دن کچھ نہیں۔';

  @override
  String get calDetailAdd => 'کام شامل کریں';

  @override
  String get calDetailRepeats => 'دہرایا جاتا ہے';

  @override
  String get calDetailMove => 'دوسرے دن منتقل کریں';

  @override
  String calDetailMoveTo(String title) {
    return '⁨$title⁩ کو دوسرے دن منتقل کریں';
  }

  @override
  String get energyTitle => 'توانائی کے اوقات';

  @override
  String get energyBack => 'واپس';

  @override
  String get energyIntro =>
      'اپنے دن کے وہ حصے نشان زد کریں جن میں آپ کی توانائی زیادہ، اچھی یا کم ہوتی ہے۔ روزانہ منصوبہ انہیں آپ کے شیڈول کے پیچھے دکھاتا ہے۔';

  @override
  String get energyLevelPeak => 'بہترین توانائی';

  @override
  String get energyLevelGood => 'اچھی توانائی';

  @override
  String get energyLevelLow => 'کم توانائی';

  @override
  String get energyShortPeak => 'بہترین';

  @override
  String get energyShortGood => 'اچھی';

  @override
  String get energyShortLow => 'کم';

  @override
  String energyZoneSemantics(String level, String range) {
    return '⁨$level⁩، ⁨$range⁩';
  }

  @override
  String energyNow(String level, String range) {
    return 'ابھی: ⁨$level⁩، ⁨$range⁩';
  }

  @override
  String get energyNowNone => 'دن کے اس وقت کا کوئی حصہ مقرر نہیں۔';

  @override
  String get energyTimelineLabel => '24 گھنٹوں میں توانائی کے اوقات';

  @override
  String energyLevelField(String range) {
    return 'توانائی کی سطح، ⁨$range⁩';
  }

  @override
  String get energyStart => 'آغاز';

  @override
  String get energyEnd => 'اختتام';

  @override
  String energyFieldLabel(String field, String range) {
    return '⁨$field⁩، ⁨$range⁩';
  }

  @override
  String energyRemove(String range) {
    return 'وقفہ ⁨$range⁩ ہٹائیں';
  }

  @override
  String get energyAdd => 'وقفہ شامل کریں';

  @override
  String get energyAddFull =>
      'پورا دن شامل ہے۔ جگہ بنانے کے لیے کوئی وقفہ چھوٹا کریں۔';

  @override
  String get energyUseDefault => 'ڈیفالٹ پروفائل استعمال کریں';

  @override
  String get energyEmptyTitle => 'ابھی توانائی کے اوقات نہیں';

  @override
  String get energyEmptyBody =>
      'دن کے وہ حصے شامل کریں جن میں آپ بہترین کام کرتے ہیں، یا ایک مناسب ڈیفالٹ سے شروع کریں: صبح زیادہ، دوپہر کم، شام اچھی۔';

  @override
  String get energyProblemTitle => 'وہ تبدیلی نہیں ہوئی';

  @override
  String energyOverlap(
      String levelA, String rangeA, String levelB, String rangeB) {
    return 'وقفے ایک دوسرے پر چڑھ نہیں سکتے: ⁨$levelA⁩، ⁨$rangeA⁩ اور ⁨$levelB⁩، ⁨$rangeB⁩۔ کچھ نہیں بدلا۔';
  }

  @override
  String get energyInvalidRange => 'اختتام آغاز کے بعد ہونا چاہیے۔';

  @override
  String energyToastRemoved(String level, String range) {
    return '⁨$level⁩، ⁨$range⁩ ہٹا دیا گیا۔';
  }

  @override
  String get energyToastReset => 'ڈیفالٹ پروفائل پر واپس کر دیا گیا۔';

  @override
  String get energyLoadErrorTitle => 'توانائی کے اوقات لوڈ نہیں ہو سکے';

  @override
  String get energyLoadError =>
      'آپ کے وقفے محفوظ ہیں۔ تھوڑی دیر بعد دوبارہ کوشش کریں۔';

  @override
  String get energyRowTitle => 'توانائی کے اوقات';

  @override
  String get energyRowBody =>
      'جب آپ کی توانائی زیادہ یا کم ہو، دن کی منصوبہ بندی کے لیے';

  @override
  String get energySectionTitle => 'منصوبہ بندی';

  @override
  String get planTitle => 'روزانہ منصوبہ';

  @override
  String get planPickDay => 'دن چنیں';

  @override
  String get planNow => 'ابھی';

  @override
  String get planEnergyLink => 'توانائی کے اوقات';

  @override
  String get planFromCalendar => 'اس دن کی منصوبہ بندی کریں';

  @override
  String get planCapacityTitle => 'گنجائش';

  @override
  String planCapacityLine(String planned, String available) {
    return '⁨$available⁩ میں سے ⁨$planned⁩ طے';
  }

  @override
  String planCapacityWindow(String window) {
    return '⁨$window⁩';
  }

  @override
  String planCapacityBar(String planned, String available) {
    return '⁨$available⁩ میں سے ⁨$planned⁩ طے';
  }

  @override
  String planCapacityFree(String time) {
    return '⁨$time⁩ خالی';
  }

  @override
  String planCapacityOver(String time) {
    return '⁨$time⁩ زیادہ';
  }

  @override
  String get planOverCommittedTitle =>
      'آپ نے دن کی گنجائش سے زیادہ طے کر لیا ہے';

  @override
  String planOverCommitted(String planned, String available) {
    return '⁨$planned⁩ طے ہے اور کام کے دن میں ⁨$available⁩ ہیں۔ کچھ دوسرے دن منتقل کریں یا کوئی بلاک چھوٹا کریں۔';
  }

  @override
  String planDoubleBooked(String time) {
    return '⁨$time⁩ پر دوہری بکنگ ہے: بلاک ایک دوسرے پر چڑھتے ہیں۔';
  }

  @override
  String planPeakOver(String asked, String exists) {
    return 'بہترین توانائی کے اوقات میں ⁨$asked⁩ طے ہے، جبکہ ان کے صرف ⁨$exists⁩ موجود ہیں۔';
  }

  @override
  String get planUnscheduledTitle => 'غیر مقرر کام';

  @override
  String get planSheetHandle => 'غیر مقرر کاموں کی فہرست کا سائز بدلیں';

  @override
  String get planUnscheduledTabs => 'ترجیح کے مطابق چھانٹیں';

  @override
  String get planTabAll => 'سب';

  @override
  String get planTabHigh => 'زیادہ';

  @override
  String get planTabMedium => 'درمیانی';

  @override
  String get planTabLow => 'کم';

  @override
  String get planUnscheduledEmpty => 'اس دن کے لیے مقرر کرنے کو کچھ باقی نہیں۔';

  @override
  String get planTabEmpty => 'اس ترجیح میں کچھ نہیں۔';

  @override
  String planPlaceLabel(String title) {
    return '⁨$title⁩ کو دن میں رکھیں';
  }

  @override
  String get planNoEstimate => 'اندازہ نہیں';

  @override
  String planOpenCandidates(int count) {
    return 'غیر مقرر ($count)';
  }

  @override
  String planPlacing(String title) {
    return '⁨$title⁩ کے لیے وقت چنیں۔';
  }

  @override
  String get planPlacingCancel => 'منسوخ کریں';

  @override
  String get planEmptyPointer =>
      'ابھی کچھ مقرر نہیں۔ فہرست سے کوئی کام جدول پر گھسیٹیں، یا اسے چن کر وقت منتخب کریں۔';

  @override
  String get planEmptyTouch =>
      'ابھی کچھ مقرر نہیں۔ فہرست کھولیں، کوئی کام چنیں، پھر کسی وقت پر ٹیپ کریں۔';

  @override
  String get planBackToList => 'فہرست پر واپس';

  @override
  String get planLoadErrorTitle => 'منصوبہ لوڈ نہیں ہو سکا';

  @override
  String get planLoadError =>
      'آپ کے کام محفوظ ہیں۔ تھوڑی دیر بعد دوبارہ کوشش کریں۔';

  @override
  String get viewmodeLabel => 'منظر';

  @override
  String get viewmodeList => 'فہرست';

  @override
  String get viewmodeBoard => 'بورڈ';

  @override
  String get kanbanBoardLabel => 'حالت کے مطابق کاموں کا بورڈ';

  @override
  String get kanbanMovePrevious => 'پچھلے کالم میں منتقل کریں';

  @override
  String get kanbanMoveNext => 'اگلے کالم میں منتقل کریں';

  @override
  String get kanbanMoveUp => 'کالم میں اوپر کریں';

  @override
  String get kanbanMoveDown => 'کالم میں نیچے کریں';

  @override
  String get kanbanDropHere => 'یہاں چھوڑیں';

  @override
  String get kanbanEmptyOpen => 'ابھی یہاں کچھ نہیں۔';

  @override
  String get kanbanEmptyClosed => 'حال میں کچھ بند نہیں ہوا۔';

  @override
  String kanbanClosedNote(int days) {
    return '\"مکمل\" اور \"منسوخ\" میں پچھلے $days دن دکھائے جاتے ہیں۔';
  }

  @override
  String kanbanMovedTo(String title, String column) {
    return '⁨$title⁩ کو ⁨$column⁩ میں منتقل کر دیا گیا۔';
  }

  @override
  String get kanbanMoveStale =>
      'وہ کام کہیں اور بدل گیا، اس لیے منتقل نہیں ہوا۔ بورڈ اس کی موجودہ حالت دکھاتا ہے۔';

  @override
  String get kanbanMoveFailed => 'کام منتقل نہیں ہو سکا۔ وہ اپنی جگہ پر ہی ہے۔';

  @override
  String kanbanCardLabel(String title, String column) {
    return '⁨$title⁩، ⁨$column⁩';
  }

  @override
  String kanbanCardMenu(String title) {
    return '⁨$title⁩ کے اعمال';
  }

  @override
  String get kanbanMoveToColumn => 'کالم میں منتقل کریں';

  @override
  String get kanbanAddTask => 'کام شامل کریں';

  @override
  String kanbanAddLabel(String column) {
    return '⁨$column⁩ میں نیا کام';
  }

  @override
  String get kanbanAddHint => 'کام کا عنوان';

  @override
  String get kanbanAddCancel => 'کام شامل کرنا منسوخ کریں';

  @override
  String get tasktableViewName => 'جدول';

  @override
  String get tasktableLabel => 'کاموں کا جدول';

  @override
  String get tasktableColTask => 'کام';

  @override
  String get tasktableColProject => 'منصوبہ';

  @override
  String get tasktableColTags => 'ٹیگ';

  @override
  String get tasktableColPriority => 'ترجیح';

  @override
  String get tasktableColDue => 'مقررہ';

  @override
  String get tasktableColEstimate => 'اندازہ';

  @override
  String get tasktableColStatus => 'حالت';

  @override
  String get tasktableColSubtasks => 'ذیلی کام';

  @override
  String get tasktableSelectAll => 'تمام کام منتخب کریں';

  @override
  String tasktableHeaderAsc(String column) {
    return '⁨$column⁩، بڑھتی ترتیب میں';
  }

  @override
  String tasktableHeaderDesc(String column) {
    return '⁨$column⁩، گھٹتی ترتیب میں';
  }

  @override
  String get tasktableWiden => 'کالم چوڑا کریں';

  @override
  String get tasktableNarrow => 'کالم تنگ کریں';

  @override
  String tasktableEditStatus(String title) {
    return '⁨$title⁩ کی حالت';
  }

  @override
  String tasktableEditPriority(String title) {
    return '⁨$title⁩ کی ترجیح';
  }

  @override
  String tasktableEditEstimate(String title) {
    return '⁨$title⁩ کا اندازہ';
  }

  @override
  String get tasktableEstimateHint => 'مثلاً 45m یا 1h 30m';

  @override
  String get tasktableEstimateInvalid =>
      'ایسا دورانیہ لکھیں جیسے 45m یا 1h 30m۔';

  @override
  String tasktableStatusSet(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کاموں کی حالت اپ ڈیٹ ہو گئی۔',
      one: '$count کام کی حالت اپ ڈیٹ ہو گئی۔',
    );
    return '$_temp0';
  }

  @override
  String tasktableEstimateSet(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کاموں کا اندازہ اپ ڈیٹ ہو گیا۔',
      one: '$count کام کا اندازہ اپ ڈیٹ ہو گیا۔',
    );
    return '$_temp0';
  }

  @override
  String tasktableCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کام',
      one: '$count کام',
    );
    return '$_temp0';
  }

  @override
  String get tasktableTooNarrow =>
      'جدول کے لیے چوڑی کھڑکی چاہیے، اس لیے آپ کے کام فہرست کی صورت میں دکھائے گئے ہیں۔';

  @override
  String get capparseHeading => 'آپ کے متن میں ملا';

  @override
  String get capparseTeach =>
      'قدرتی انداز میں لکھیں: tomorrow at 4pm، p1 سے p5، +project، @tag، #category، ~30m، every weekday۔';

  @override
  String get capparseTypeDate => 'تاریخ';

  @override
  String get capparseTypeTime => 'وقت';

  @override
  String get capparseTypeEstimate => 'اندازہ';

  @override
  String get capparseTypePriority => 'ترجیح';

  @override
  String get capparseTypeProject => 'منصوبہ';

  @override
  String get capparseTypeTag => 'ٹیگ';

  @override
  String get capparseTypeCategory => 'زمرہ';

  @override
  String get capparseTypeRepeat => 'دہرانا';

  @override
  String get capparseStateDetected => 'ملا';

  @override
  String get capparseStateConfirmed => 'تصدیق شدہ';

  @override
  String get capparseStateRejected => 'متن ہی رہنے دیا';

  @override
  String get capparseStateChoose => 'آپ کے انتخاب کا منتظر';

  @override
  String get capparseHintDetected =>
      'تصدیق کے لیے Enter دبائیں، متن رہنے دینے کے لیے Delete۔';

  @override
  String get capparseHintConfirmed => 'متن رہنے دینے کے لیے Delete دبائیں۔';

  @override
  String get capparseHintRejected => 'دوبارہ استعمال کرنے کے لیے Enter دبائیں۔';

  @override
  String get capparseHintChoose => 'چننے کے لیے Enter دبائیں۔';

  @override
  String capparseChipSemantic(
      String type, String value, String state, String hint) {
    return '⁨$type⁩، ⁨$value⁩، ⁨$state⁩۔ ⁨$hint⁩';
  }

  @override
  String capparseRemove(String type) {
    return '⁨$type⁩ کو متن ہی رہنے دیں';
  }

  @override
  String capparseNewProject(String name) {
    return 'نیا منصوبہ ⁨$name⁩';
  }

  @override
  String capparseCreateProject(String name) {
    return 'منصوبہ ⁨$name⁩ بنائیں';
  }

  @override
  String capparseUseReading(String value) {
    return '⁨$value⁩ استعمال کریں';
  }

  @override
  String get capparseKeepText => 'متن رہنے دیں';

  @override
  String capparseChoiceMenu(String type) {
    return '⁨$type⁩ کے لیے چنیں';
  }

  @override
  String capparseDestinationNew(String name) {
    return 'نئے منصوبے ⁨$name⁩ میں جائے گا';
  }

  @override
  String get capparseNeedsTitle =>
      'اوپر ملی تفصیلات کے علاوہ یہ بھی لکھیں کہ کام کیا ہے۔';

  @override
  String capparseRepeatOffer(String frequency) {
    return 'اسے دہرائیں؟ ملا: ⁨$frequency⁩۔';
  }

  @override
  String get capparseRepeatAction => 'دہرانا مقرر کریں';

  @override
  String get habitsTitle => 'عادات';

  @override
  String get habitsAdd => 'عادت شامل کریں';

  @override
  String habitsSummaryToday(int done, int due) {
    return 'آج کی مقررہ عادات میں سے $done/$due مکمل';
  }

  @override
  String get habitsSummaryNoneDue => 'آج کوئی عادت مقررہ نہیں';

  @override
  String habitsSummaryStreaks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count فعال سلسلے',
      one: '1 فعال سلسلہ',
    );
    return '$_temp0';
  }

  @override
  String habitsSummaryArchived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count آرکائیو شدہ عادات',
      one: '1 آرکائیو شدہ عادت',
    );
    return '$_temp0';
  }

  @override
  String get habitsSummarySeparator => '،';

  @override
  String habitsShowArchived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count آرکائیو شدہ عادات دکھائیں',
      one: '1 آرکائیو شدہ عادت دکھائیں',
    );
    return '$_temp0';
  }

  @override
  String get habitsHideArchived => 'آرکائیو شدہ عادات چھپائیں';

  @override
  String get habitsUnarchive => 'فہرست میں واپس لائیں';

  @override
  String get habitsAllArchived =>
      'ہر عادت آرکائیو ہے۔ دوبارہ شمار کرنے کے لیے نیچے سے ایک بحال کریں۔';

  @override
  String get habitsColHabit => 'عادت';

  @override
  String get habitsColStreak => 'سلسلہ';

  @override
  String get habitsColBest => 'بہترین';

  @override
  String get habitsColRate => 'شرح';

  @override
  String habitsColDays(int days) {
    return 'پچھلے $days دن';
  }

  @override
  String habitsDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count دن',
      one: '1 دن',
    );
    return '$_temp0';
  }

  @override
  String habitsStreakDay(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'دن $count',
      one: 'دن $count',
      zero: 'پہلے دن کے لیے تیار',
    );
    return '$_temp0';
  }

  @override
  String habitsStreakLine(String current, String best) {
    return 'سلسلہ: ⁨$current⁩، بہترین ⁨$best⁩';
  }

  @override
  String habitsStreakLineRest(String current, String best) {
    return 'سلسلہ: ⁨$current⁩، بہترین ⁨$best⁩۔ آج مقررہ نہیں۔';
  }

  @override
  String habitsRateText(int percent) {
    return '$percent%';
  }

  @override
  String habitsRateSemantics(int percent, int days) {
    return 'پچھلے $days دنوں میں سے $percent فیصد دن مکمل کیے';
  }

  @override
  String habitsToggleLabel(String name) {
    return 'آج مکمل: ⁨$name⁩';
  }

  @override
  String get habitsAtRisk => 'خطرے میں';

  @override
  String habitsNudgeOne(String name, int day) {
    return '⁨$name⁩ آج مقررہ ہے۔ اسے مکمل کرنے سے اس کا سلسلہ دن $day تک پہنچ جائے گا۔';
  }

  @override
  String habitsNudgeMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'سلسلے والی $count عادات آج مقررہ ہیں۔',
      one: 'سلسلے والی 1 عادت آج مقررہ ہے۔',
    );
    return '$_temp0 انہیں مکمل کرنے سے سلسلے جاری رہیں گے۔';
  }

  @override
  String get habitsNudgeHide => 'آج کے لیے چھپائیں';

  @override
  String habitsChallengeBadge(int done, int target) {
    return 'چیلنج $done/$target';
  }

  @override
  String habitsStripLabel(String name, int days) {
    return '⁨$name⁩، پچھلے $days دن';
  }

  @override
  String habitsCellLabel(DateTime date, String state) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString، ⁨$state⁩';
  }

  @override
  String get habitsStateDone => 'مکمل';

  @override
  String get habitsStateSkipped => 'ناغہ';

  @override
  String get habitsStateMissed => 'رہ گیا';

  @override
  String get habitsStateNotScheduled => 'مقرر نہیں';

  @override
  String get habitsStateFuture => 'کرنا ہے';

  @override
  String habitsMenuLabel(String name) {
    return '⁨$name⁩ کے اعمال';
  }

  @override
  String get habitsMenuDay => 'کسی دن کا اندراج کریں یا ناغہ لگائیں';

  @override
  String get habitsMenuEdit => 'ترمیم کریں';

  @override
  String get habitsMenuMoveUp => 'اوپر کریں';

  @override
  String get habitsMenuMoveDown => 'نیچے کریں';

  @override
  String get habitsMenuArchive => 'آرکائیو کریں';

  @override
  String get habitsMenuDelete => 'حذف کریں';

  @override
  String get habitsCancel => 'منسوخ کریں';

  @override
  String get habitsClose => 'بند کریں';

  @override
  String get habitsRetry => 'دوبارہ کوشش کریں';

  @override
  String get habitsLoadErrorTitle => 'آپ کی عادات لوڈ نہیں ہو سکیں';

  @override
  String get habitsLoadError =>
      'کچھ ضائع نہیں ہوا۔ تھوڑی دیر بعد دوبارہ کوشش کریں۔';

  @override
  String get habitsEmptyTitle => 'اپنی دہرائی جانے والی عادات کا حساب رکھیں';

  @override
  String get habitsEmptyBody =>
      'عادت وہ چیز ہے جو آپ ہفتے کے چنے ہوئے دنوں میں کرتے ہیں۔ ہر دن اسے نشان زد کریں، اور اس کا سلسلہ اور شرح آپ کے کیے ہوئے دنوں سے نکالے جاتے ہیں۔';

  @override
  String get habitsStartersTitle => 'یا ان میں سے کسی سے شروع کریں';

  @override
  String habitsStarterAdd(String name) {
    return '⁨$name⁩ شامل کریں';
  }

  @override
  String get habitsStarterWater => 'پانی پینا';

  @override
  String get habitsStarterWalk => 'سیر کرنا';

  @override
  String get habitsStarterRead => 'مطالعہ کرنا';

  @override
  String get habitsStarterStretch => 'جسم کھینچنا';

  @override
  String get habitsStarterJournal => 'ڈائری لکھنا';

  @override
  String habitsDayTitle(String name) {
    return '⁨$name⁩ کے لیے دن کا اندراج کریں';
  }

  @override
  String get habitsDayDate => 'دن';

  @override
  String habitsDayState(String state) {
    return 'یہ دن: ⁨$state⁩';
  }

  @override
  String get habitsDayMarkDone => 'مکمل نشان زد کریں';

  @override
  String get habitsDayRemoveDone => 'تکمیل ہٹائیں';

  @override
  String get habitsDaySkip => 'یہ دن چھوڑیں';

  @override
  String get habitsDayUpdateSkip => 'ناغہ اپ ڈیٹ کریں';

  @override
  String get habitsDayRemoveSkip => 'ناغہ ہٹائیں';

  @override
  String get habitsSkipReason => 'وجہ';

  @override
  String get habitsSkipReasonHint => 'سفر، بیماری، آرام کا دن';

  @override
  String habitsToastDone(String name, DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '⁨$name⁩ کو $dateString پر مکمل نشان زد کیا';
  }

  @override
  String habitsToastRemoved(String name, DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString پر ⁨$name⁩ کی تکمیل ہٹا دی';
  }

  @override
  String habitsToastSkipped(String name, DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString پر ⁨$name⁩ چھوڑ دیا';
  }

  @override
  String habitsToastUnskipped(String name, DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString پر ⁨$name⁩ کا ناغہ ہٹا دیا';
  }

  @override
  String habitsToastArchived(String name) {
    return '⁨$name⁩ آرکائیو کر دیا';
  }

  @override
  String habitsToastUnarchived(String name) {
    return '⁨$name⁩ فہرست میں واپس آ گیا';
  }

  @override
  String habitsToastDeleted(String name) {
    return '⁨$name⁩ حذف کر دیا';
  }

  @override
  String habitsDeleteTitle(String name) {
    return '⁨$name⁩ حذف کریں؟';
  }

  @override
  String get habitsDeleteMessage =>
      'عادت اور اس کا ریکارڈ فہرست سے نکل جائیں گے۔ آپ چند منٹ تک اسے واپس کر سکتے ہیں۔';

  @override
  String get habitsDeleteConfirm => 'عادت حذف کریں';

  @override
  String get habitsDeleteCompletions => 'مکمل دن';

  @override
  String get habitsDeleteSkips => 'چھوڑے ہوئے دن';

  @override
  String get habitsDeleteChallenges => 'چیلنج';

  @override
  String get habitsFormTitleNew => 'نئی عادت';

  @override
  String get habitsFormTitleEdit => 'عادت میں ترمیم';

  @override
  String get habitsFormResize => 'عادت کے فارم کا سائز بدلیں';

  @override
  String get habitsFormCreate => 'عادت شامل کریں';

  @override
  String get habitsFormMoreShow => 'مزید اختیارات';

  @override
  String get habitsFormMoreHide => 'کم اختیارات';

  @override
  String get habitsFormSave => 'محفوظ کریں';

  @override
  String get habitsFieldName => 'نام';

  @override
  String get habitsFieldDescription => 'تفصیل';

  @override
  String get habitsFieldOptional => 'اختیاری';

  @override
  String get habitsFieldDays => 'ان دنوں میں دہرائیں';

  @override
  String get habitsFieldColour => 'رنگ';

  @override
  String get habitsFieldIcon => 'آئیکن';

  @override
  String get habitsFieldStart => 'آغاز کی تاریخ';

  @override
  String get habitsFieldReminder => 'یاد دہانی کا وقت';

  @override
  String get habitsReminderNone => 'کوئی یاد دہانی نہیں';

  @override
  String get habitsFieldShields => 'ڈھالیں';

  @override
  String get habitsShieldsHelp =>
      'ڈھال ایک چھوٹے ہوئے دن کو ڈھانپ لیتی ہے تاکہ سلسلہ نہ ٹوٹے۔';

  @override
  String get habitsFieldStack => 'اسے اس کے بعد کریں';

  @override
  String get habitsStackNone => 'اس سے پہلے کوئی عادت نہیں';

  @override
  String get habitsStackCycle =>
      'اس سے عادات ایک دوسرے کے پیچھے دائرے میں چل پڑیں گی۔';

  @override
  String get habitsErrorNameRequired => 'عادت کا نام لکھیں۔';

  @override
  String habitsErrorNameTooLong(int max) {
    return 'زیادہ سے زیادہ $max حروف لکھیں۔';
  }

  @override
  String get habitsErrorDaysRequired => 'کم از کم ایک دن چنیں۔';

  @override
  String get habitsMenuDetail => 'تفصیل کھولیں';

  @override
  String get habitsMenuChallenge => 'چیلنج شروع کریں';

  @override
  String get habitsRoutineLink => 'روزانہ معمول';

  @override
  String get habitdBack => 'تمام عادات';

  @override
  String get habitdEdit => 'ترمیم';

  @override
  String get habitdUnavailableAction => 'عادات پر جائیں';

  @override
  String get habitdRetry => 'دوبارہ کوشش کریں';

  @override
  String get habitdChartError => 'یہ حصہ نہیں بن سکا۔ آپ کا ڈیٹا محفوظ ہے۔';

  @override
  String get habitdFactStreak => 'موجودہ سلسلہ';

  @override
  String get habitdFactLongest => 'سب سے لمبا سلسلہ';

  @override
  String get habitdFactTotal => 'کل تکمیلیں';

  @override
  String get habitdFactRate => 'پچھلے 30 دن';

  @override
  String get habitdFactBestDay => 'بہترین دن';

  @override
  String get habitdFactShields => 'استعمال شدہ ڈھالیں';

  @override
  String get habitdFactNone => 'ابھی نہیں';

  @override
  String habitdBestDayValue(String day, int done, int eligible) {
    return '⁨$day⁩، $eligible میں سے $done';
  }

  @override
  String habitdShieldsValue(int used, int total) {
    return '$total میں سے $used';
  }

  @override
  String get habitdCalendarTitle => 'کیلنڈر';

  @override
  String get habitdYearPrev => 'پچھلا سال';

  @override
  String get habitdYearNext => 'اگلا سال';

  @override
  String get habitdPickDay => 'دن چنیں';

  @override
  String habitdHeatmapLabel(int year, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count دن مکمل',
      one: '1 دن مکمل',
    );
    return '$year: $_temp0';
  }

  @override
  String get habitdCalendarEmpty =>
      'اس عادت کا ابھی کوئی اندراج نہیں۔ فہرست میں اسے نشان زد کریں، یا کیلنڈر بھرنے کے لیے اوپر سے کوئی دن چنیں۔';

  @override
  String get habitdLegendDone => 'مکمل';

  @override
  String get habitdLegendSkipped => 'ناغہ';

  @override
  String get habitdLegendMissed => 'رہ گیا';

  @override
  String get habitdLegendNotScheduled => 'مقرر نہیں';

  @override
  String get habitdWeeklyTitle => 'ہفتہ وار';

  @override
  String get habitdMonthlyTitle => 'ماہانہ';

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

    return 'ہفتہ $dateString: $eligible میں سے $done دن';
  }

  @override
  String habitdBarWeekNone(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'ہفتہ $dateString: گننے کے لیے کوئی دن نہیں';
  }

  @override
  String habitdBarMonth(DateTime date, int done, int eligible) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMM(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString: $eligible میں سے $done دن';
  }

  @override
  String habitdBarMonthNone(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMM(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString: گننے کے لیے کوئی دن نہیں';
  }

  @override
  String get habitdSkipsTitle => 'چھوڑے ہوئے دن';

  @override
  String get habitdSkipsEmpty => 'کوئی دن نہیں چھوڑا گیا۔';

  @override
  String get habitdSkipNoReason => 'کوئی وجہ نہیں دی گئی';

  @override
  String get chalTitle => 'چیلنج';

  @override
  String get chalStart => 'چیلنج شروع کریں';

  @override
  String get chalEmpty =>
      'کوئی فعال چیلنج نہیں۔ دنوں کی ایک تعداد چنیں جس کا آپ عہد کرتے ہیں اور اپنی پیش رفت یہاں دیکھیں۔';

  @override
  String chalProgress(int done, int target) {
    return '$target میں سے $done دن';
  }

  @override
  String chalDaysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count دن باقی',
      one: '1 دن باقی',
    );
    return '$_temp0';
  }

  @override
  String chalDates(DateTime start, DateTime end) {
    final intl.DateFormat startDateFormat = intl.DateFormat.MMMd(localeName);
    final String startString = startDateFormat.format(start);
    final intl.DateFormat endDateFormat = intl.DateFormat.MMMd(localeName);
    final String endString = endDateFormat.format(end);

    return '$startString تا $endString';
  }

  @override
  String get chalDayGridLabel => 'چیلنج کے دن';

  @override
  String chalDayLabel(DateTime date, String state) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString، ⁨$state⁩';
  }

  @override
  String get chalAbandon => 'چیلنج ترک کریں';

  @override
  String chalAbandonTitle(String title) {
    return '⁨$title⁩ ترک کریں؟';
  }

  @override
  String get chalAbandonMessage =>
      'یہ آپ کے پچھلے چیلنجوں میں \"ترک شدہ\" کے طور پر چلا جاتا ہے۔ آپ کے مکمل کیے ہوئے دن برقرار رہتے ہیں۔';

  @override
  String get chalAbandonConfirm => 'ترک کریں';

  @override
  String chalToastAbandoned(String title) {
    return '⁨$title⁩ ترک کر دیا';
  }

  @override
  String get chalHistoryTitle => 'پچھلے چیلنج';

  @override
  String get chalStatusActive => 'فعال';

  @override
  String get chalStatusCompleted => 'مکمل';

  @override
  String get chalStatusFailed => 'ناکام';

  @override
  String get chalStatusAbandoned => 'ترک شدہ';

  @override
  String chalFormTitle(String habit) {
    return '⁨$habit⁩ کے لیے چیلنج شروع کریں';
  }

  @override
  String get chalFormResize => 'چیلنج کے فارم کا سائز بدلیں';

  @override
  String get chalFormCreate => 'چیلنج شروع کریں';

  @override
  String get chalFieldTitle => 'نام';

  @override
  String get chalFieldTarget => 'مکمل کرنے کے دن';

  @override
  String get chalFieldStart => 'آغاز';

  @override
  String get chalFieldEnd => 'اختتام';

  @override
  String chalDefaultTitle(int count) {
    return '$count دن کا چیلنج';
  }

  @override
  String get chalErrorTitle => 'چیلنج کا نام لکھیں۔';

  @override
  String get chalErrorTarget => '1 سے 366 کے درمیان دنوں کی تعداد لکھیں۔';

  @override
  String get chalErrorEnd => 'اختتام آغاز سے پہلے نہیں ہو سکتا۔';

  @override
  String get chalErrorWindow => 'مدت مکمل کرنے کے دنوں کی تعداد سے کم ہے۔';

  @override
  String get routineTitle => 'روزانہ معمول';

  @override
  String get routineAdd => 'چیز شامل کریں';

  @override
  String get routineHabitsLink => 'عادات';

  @override
  String get routineCancel => 'منسوخ کریں';

  @override
  String get routineRetry => 'دوبارہ کوشش کریں';

  @override
  String get routineLoadErrorTitle => 'آپ کا معمول لوڈ نہیں ہو سکا';

  @override
  String get routineLoadError =>
      'کچھ ضائع نہیں ہوا۔ تھوڑی دیر بعد دوبارہ کوشش کریں۔';

  @override
  String get routinePrevDay => 'پچھلا دن';

  @override
  String get routineNextDay => 'اگلا دن';

  @override
  String get routineToday => 'آج پر واپس';

  @override
  String routineDateLabel(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String routineSummary(int done, int total) {
    return '$total میں سے $done مکمل';
  }

  @override
  String get routineAllArchived =>
      'ہر چیز آرکائیو ہے۔ دوبارہ استعمال کے لیے نیچے سے ایک بحال کریں۔';

  @override
  String get routineColToday => 'آج';

  @override
  String get routineColItem => 'چیز';

  @override
  String get routineColStreak => 'سلسلہ';

  @override
  String routineColDays(int days) {
    return 'پچھلے $days دن';
  }

  @override
  String routineStreakDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'دن $count',
      one: 'دن $count',
      zero: 'پہلے دن کے لیے تیار',
    );
    return '$_temp0';
  }

  @override
  String routineTargetText(int count) {
    return 'روزانہ $count';
  }

  @override
  String routineCheckLabel(String name) {
    return 'مکمل: ⁨$name⁩';
  }

  @override
  String routineDecrease(String name) {
    return 'کم کریں: ⁨$name⁩';
  }

  @override
  String routineIncrease(String name) {
    return 'زیادہ کریں: ⁨$name⁩';
  }

  @override
  String routineValueText(int value, int target) {
    return '$target میں سے $value';
  }

  @override
  String routineValueEdit(String name, int value, int target) {
    return '⁨$name⁩ کی قدر لگائیں، ابھی $target میں سے $value';
  }

  @override
  String routineOver(int count) {
    return '$count زیادہ';
  }

  @override
  String routineHistoryCell(DateTime date, int value, int target) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString: $target میں سے $value';
  }

  @override
  String routineStripLabel(String name, int days) {
    return '⁨$name⁩، پچھلے $days دن';
  }

  @override
  String get routineHistoryShow => 'ریکارڈ دکھائیں';

  @override
  String get routineHistoryHide => 'ریکارڈ چھپائیں';

  @override
  String routineMenuLabel(String name) {
    return '⁨$name⁩ کے اعمال';
  }

  @override
  String get routineMenuSetValue => 'قدر لگائیں';

  @override
  String get routineMenuClear => 'یہ دن صاف کریں';

  @override
  String get routineMenuEdit => 'ترمیم کریں';

  @override
  String get routineMenuMoveUp => 'اوپر کریں';

  @override
  String get routineMenuMoveDown => 'نیچے کریں';

  @override
  String get routineMenuArchive => 'آرکائیو کریں';

  @override
  String get routineMenuDelete => 'حذف کریں';

  @override
  String routineShowArchived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count آرکائیو شدہ چیزیں دکھائیں',
      one: '1 آرکائیو شدہ چیز دکھائیں',
    );
    return '$_temp0';
  }

  @override
  String get routineHideArchived => 'آرکائیو شدہ چیزیں چھپائیں';

  @override
  String get routineUnarchive => 'فہرست میں واپس لائیں';

  @override
  String routineToastArchived(String name) {
    return '⁨$name⁩ آرکائیو کر دیا';
  }

  @override
  String routineToastUnarchived(String name) {
    return '⁨$name⁩ فہرست میں واپس آ گیا';
  }

  @override
  String routineToastDeleted(String name) {
    return '⁨$name⁩ حذف کر دیا';
  }

  @override
  String routineDeleteTitle(String name) {
    return '⁨$name⁩ حذف کریں؟';
  }

  @override
  String get routineDeleteMessage =>
      'یہ چیز اور اس کا سارا اندراج معمول سے نکل جائے گا۔ آپ چند منٹ تک اسے واپس کر سکتے ہیں۔';

  @override
  String get routineDeleteConfirm => 'چیز حذف کریں';

  @override
  String get routineDeleteLogs => 'درج شدہ دن';

  @override
  String get routineEmptyTitle => 'ہر دن کی مختصر چیک لسٹ';

  @override
  String get routineEmptyBody =>
      'معمول ان چھوٹی چیزوں کے لیے ہے جو آپ روز کرتے ہیں، جیسے وٹامن لینا یا آٹھ گلاس پانی پینا۔ عادت کے برعکس اس کا ہفتہ وار شیڈول اور ناغے نہیں ہوتے: ہر دن نئے سرے سے شروع ہوتا ہے۔ چنے ہوئے دنوں اور سلسلہ بچانے والی چیزوں کے لیے عادات استعمال کریں۔';

  @override
  String get routineEmptyAction => 'چیز شامل کریں';

  @override
  String get routineEmptyHabits => 'عادات پر جائیں';

  @override
  String get routineStartersTitle => 'یا ان میں سے کسی سے شروع کریں';

  @override
  String routineStarterAdd(String name) {
    return '⁨$name⁩ شامل کریں';
  }

  @override
  String get routineStarterWater => 'پانی پینا';

  @override
  String get routineStarterVitamins => 'وٹامن لینا';

  @override
  String get routineStarterStretch => 'جسم کھینچنا';

  @override
  String get routineFormTitleNew => 'معمول کی نئی چیز';

  @override
  String get routineFormTitleEdit => 'معمول کی چیز میں ترمیم';

  @override
  String get routineFormResize => 'معمول کی چیز کے فارم کا سائز بدلیں';

  @override
  String get routineFormCreate => 'چیز شامل کریں';

  @override
  String get routineFormSave => 'محفوظ کریں';

  @override
  String get routineFieldName => 'نام';

  @override
  String get routineFieldKind => 'قسم';

  @override
  String get routineKindCheck => 'نشان لگائیں';

  @override
  String get routineKindCounter => 'گنتی';

  @override
  String get routineFieldTarget => 'روزانہ کا ہدف';

  @override
  String get routineFieldIcon => 'آئیکن';

  @override
  String get routineFieldColour => 'رنگ';

  @override
  String get routineFieldOptional => 'اختیاری';

  @override
  String get routineErrorNameRequired => 'چیز کا نام لکھیں۔';

  @override
  String routineErrorNameTooLong(int max) {
    return 'زیادہ سے زیادہ $max حروف لکھیں۔';
  }

  @override
  String get routineErrorTarget => '1 سے 9999 تک پورا عدد لکھیں۔';

  @override
  String routineSetValueTitle(String name) {
    return '⁨$name⁩ لگائیں';
  }

  @override
  String routineSetValueHint(int target) {
    return 'ہدف روزانہ $target ہے۔';
  }

  @override
  String get routineSetValueField => 'قدر';

  @override
  String get routineSetValueSave => 'محفوظ کریں';

  @override
  String get routineErrorValue => 'پورا عدد لکھیں، 0 یا زیادہ۔';

  @override
  String get routineMiniTitle => 'معمول';

  @override
  String routineMiniCount(int done, int total) {
    return '$total میں سے $done';
  }

  @override
  String get routineMiniOpen => 'معمول کھولیں';

  @override
  String get fnotifyTitleShortBreak => 'مختصر وقفے کا وقت';

  @override
  String get fnotifyTitleLongBreak => 'لمبے وقفے کا وقت';

  @override
  String get fnotifyTitleBreakOver => 'وقفہ ختم';

  @override
  String get fnotifyBodyWork => 'آپ کا توجہ کا سیشن مکمل ہو گیا۔';

  @override
  String fnotifyBodyWorkTask(String task) {
    return 'آپ نے ⁨$task⁩ پر توجہ کا سیشن مکمل کر لیا۔';
  }

  @override
  String get fnotifyBodyBreakOver => 'اگلے توجہ کے سیشن کے لیے تیار ہیں؟';

  @override
  String get focusTitle => 'توجہ';

  @override
  String get focusHistory => 'ریکارڈ';

  @override
  String get focusSettings => 'ٹائمر کی ترتیبات';

  @override
  String get focusPhaseWork => 'توجہ';

  @override
  String get focusPhaseShortBreak => 'مختصر وقفہ';

  @override
  String get focusPhaseLongBreak => 'لمبا وقفہ';

  @override
  String get focusPhasePaused => 'رکا ہوا';

  @override
  String get focusPhaseFocusOver => 'توجہ کا وقت ختم';

  @override
  String get focusPhaseBreakOver => 'وقفہ ختم';

  @override
  String get focusPhaseReady => 'توجہ کے لیے تیار';

  @override
  String focusSemantics(String phase) {
    return '⁨$phase⁩';
  }

  @override
  String focusSemanticsTask(String phase, String task) {
    return '⁨$phase⁩، ⁨$task⁩ پر';
  }

  @override
  String get focusStart => 'توجہ شروع کریں';

  @override
  String get focusPause => 'روکیں';

  @override
  String get focusResume => 'جاری کریں';

  @override
  String get focusSkipToBreak => 'وقفے پر جائیں';

  @override
  String get focusSkipBreak => 'وقفہ چھوڑیں';

  @override
  String get focusStartBreak => 'وقفہ شروع کریں';

  @override
  String get focusStartNextFocus => 'توجہ شروع کریں';

  @override
  String get focusStop => 'بند کریں';

  @override
  String focusCycle(int n, int total) {
    return 'اس سیٹ میں $total میں سے $n واں توجہ کا سیشن';
  }

  @override
  String get focusTaskLabel => 'جس کام پر محنت کرنی ہے';

  @override
  String get focusTaskHint => 'کوئی کام نہیں (آزاد سیشن)';

  @override
  String get focusPickerSearch => 'کام تلاش کریں';

  @override
  String get focusPickerSearchLabel => 'کام تلاش کریں';

  @override
  String get focusPickerNoResults => 'کوئی کام میل نہیں کھاتا۔';

  @override
  String get focusPickerEmpty => 'آپ کا کوئی کھلا کام نہیں۔';

  @override
  String get focusPickerDone => 'مکمل';

  @override
  String get focusPickerClear => 'کوئی کام نہیں (آزاد سیشن)';

  @override
  String get focusRecoveredTitle => 'آپ کا ٹائمر بحال ہو گیا';

  @override
  String focusRecoveredBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ایپ بند ہونے کے دوران $count مراحل ختم ہوئے اور درج ہو گئے۔',
      one: 'ایپ بند ہونے کے دوران 1 مرحلہ ختم ہوا اور درج ہو گیا۔',
    );
    return '$_temp0';
  }

  @override
  String get focusReviewTitle => 'ایپ بند ہونے کے دوران بہت وقت گزر گیا';

  @override
  String focusReviewBody(int sessions, String away) {
    String _temp0 = intl.Intl.pluralLogic(
      sessions,
      locale: localeName,
      other:
          'تقریباً ⁨$away⁩ گزرے، جو $sessions توجہ کے سیشنوں کے لیے کافی ہیں۔',
      one: 'تقریباً ⁨$away⁩ گزرے، جو 1 توجہ کے سیشن کے لیے کافی ہیں۔',
    );
    return '$_temp0 کیا انہیں توجہ کا وقت شمار کریں؟';
  }

  @override
  String focusReviewCredit(int sessions) {
    String _temp0 = intl.Intl.pluralLogic(
      sessions,
      locale: localeName,
      other: '$sessions سیشن شمار کریں',
      one: '1 سیشن شمار کریں',
    );
    return '$_temp0';
  }

  @override
  String get focusReviewDiscard => 'بغیر شمار کیے ختم کریں';

  @override
  String focusSwitchBanner(String task) {
    return 'ایک سیشن چل رہا ہے۔ ⁨$task⁩ پر جائیں؟';
  }

  @override
  String get focusSwitchAction => 'جائیں';

  @override
  String get focusReplaceTitle => 'موجودہ سیشن بدل دیں؟';

  @override
  String focusReplaceMessage(String task) {
    return 'جو وقت لگ چکا وہ محفوظ ہے۔ ⁨$task⁩ پر نیا سیشن شروع ہوگا۔';
  }

  @override
  String get focusReplaceMessageFree =>
      'جو وقت لگ چکا وہ محفوظ ہے۔ نیا آزاد سیشن شروع ہوگا۔';

  @override
  String get focusReplaceConfirm => 'بدل دیں';

  @override
  String get focusReplaceCancel => 'موجودہ سیشن رکھیں';

  @override
  String get focusTodayTitle => 'آج';

  @override
  String get focusGoalLabel => 'روزانہ کا ہدف';

  @override
  String focusGoalFigure(String done, String goal) {
    return '⁨$goal⁩ میں سے ⁨$done⁩';
  }

  @override
  String get focusGoalMet => 'ہدف حاصل';

  @override
  String focusStreak(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'فوکس کا سلسلہ: دن $days',
      one: 'فوکس کا سلسلہ: دن $days',
      zero: 'فوکس کا سلسلہ: پہلے دن کے لیے تیار',
    );
    return '$_temp0';
  }

  @override
  String focusSessionsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count سیشن',
      one: '1 سیشن',
    );
    return '$_temp0';
  }

  @override
  String get focusTodaySessions => 'آج کے سیشن';

  @override
  String get focusTodayEmptyTitle => 'آج ابھی کوئی سیشن نہیں';

  @override
  String get focusTodayEmptyBody =>
      'اپنا پہلا سیشن درج کرنے کے لیے ٹائمر شروع کریں۔';

  @override
  String get focusSessionFree => 'آزاد سیشن';

  @override
  String get focusSessionStopped => 'جلدی روکا گیا';

  @override
  String focusSessionLine(String range, String length) {
    return '⁨$range⁩، ⁨$length⁩';
  }

  @override
  String focusSessionDelete(String title) {
    return 'سیشن ⁨$title⁩ حذف کریں';
  }

  @override
  String focusToastDeleted(String title) {
    return 'سیشن ⁨$title⁩ حذف کر دیا';
  }

  @override
  String get focusSettingsTitle => 'ٹائمر کی ترتیبات';

  @override
  String get focusSettingsPresets => 'پہلے سے طے شدہ';

  @override
  String get focusPresetClassic => 'کلاسک 25 / 5 / 15';

  @override
  String get focusPresetShort => 'مختصر 15 / 3 / 10';

  @override
  String get focusPresetDeep => 'گہرا 45 / 10 / 20';

  @override
  String get focusPresetLong => 'لمبا 90 / 20 / 30';

  @override
  String get focusSettingsWork => 'توجہ کا دورانیہ';

  @override
  String get focusSettingsShort => 'مختصر وقفہ';

  @override
  String get focusSettingsLong => 'لمبا وقفہ';

  @override
  String get focusSettingsEvery => 'کتنے سیشنوں کے بعد لمبا وقفہ';

  @override
  String get focusSettingsAuto => 'اگلا مرحلہ خود بخود شروع کریں';

  @override
  String get focusSettingsAutoHelp =>
      'بند ہو تو ٹائمر صفر پر اس وقت تک رکا رہتا ہے جب تک آپ جاری نہ کریں۔';

  @override
  String get focusSettingsGoal => 'روزانہ کا ہدف';

  @override
  String get focusSettingsInvalid =>
      '1 منٹ سے 4 گھنٹے کے درمیان دورانیہ لکھیں۔';

  @override
  String get focusSettingsNote => 'تبدیلیاں اگلے مرحلے سے لاگو ہوتی ہیں۔';

  @override
  String get focusSettingsSave => 'محفوظ کریں';

  @override
  String get focusLoadErrorTitle => 'ٹائمر لوڈ نہیں ہو سکا';

  @override
  String get focusLoadError =>
      'آپ کا سیشن محفوظ ہے۔ تھوڑی دیر بعد دوبارہ کوشش کریں۔';

  @override
  String get focusRetry => 'دوبارہ کوشش کریں';

  @override
  String get fhistTitle => 'توجہ کا ریکارڈ';

  @override
  String get fhistBack => 'توجہ پر واپس';

  @override
  String get fhistRangeLabel => 'مدت';

  @override
  String get fhistRange7 => '7 دن';

  @override
  String get fhistRange30 => '30 دن';

  @override
  String get fhistRange90 => '90 دن';

  @override
  String get fhistTotal => 'توجہ کا کل وقت';

  @override
  String get fhistBestDay => 'بہترین دن';

  @override
  String fhistBestDayValue(String time, DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString کو ⁨$time⁩';
  }

  @override
  String get fhistStreak => 'موجودہ سلسلہ';

  @override
  String get fhistByTask => 'کام کے مطابق';

  @override
  String get fhistFreeSessions => 'آزاد سیشن';

  @override
  String fhistDayHeading(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String fhistDayTotal(String time, String sessions) {
    return '⁨$sessions⁩ میں ⁨$time⁩';
  }

  @override
  String get fhistEmptyTitle => 'ابھی کوئی توجہ کا سیشن نہیں';

  @override
  String get fhistEmptyBody =>
      'آپ کے مکمل کیے ہوئے سیشن یہاں نظر آتے ہیں، نئے سب سے اوپر۔';

  @override
  String get fhistEmptyRangeTitle => 'اس مدت میں کچھ نہیں';

  @override
  String get fhistEmptyRangeBody => 'لمبی مدت آزمائیں۔';

  @override
  String get fhistLoadErrorTitle => 'ریکارڈ لوڈ نہیں ہو سکا';

  @override
  String get fhistLoadError =>
      'آپ کے سیشن محفوظ ہیں۔ تھوڑی دیر بعد دوبارہ کوشش کریں۔';

  @override
  String get fhistRetry => 'دوبارہ کوشش کریں';

  @override
  String get fminiRegion => 'توجہ کا ٹائمر';

  @override
  String get fminiOpen => 'توجہ کھولیں';

  @override
  String get fminiPause => 'توجہ روکیں';

  @override
  String get fminiResume => 'توجہ جاری کریں';

  @override
  String get fminiStop => 'توجہ بند کریں';

  @override
  String get fminiNext => 'اگلا مرحلہ شروع کریں';

  @override
  String get fminiRestored => 'سیشن بحال ہو گیا';

  @override
  String get fminiReview => 'اپنے توجہ کے وقت کا جائزہ لیں';

  @override
  String get wellTitle => 'صحت و تندرستی';

  @override
  String get wellHabitsLink => 'عادات';

  @override
  String get wellGoalsButton => 'روزانہ کے اہداف';

  @override
  String get wellRetry => 'دوبارہ کوشش کریں';

  @override
  String get wellCancel => 'منسوخ کریں';

  @override
  String get wellOptional => 'اختیاری';

  @override
  String get wellNone => 'ابھی کچھ نہیں';

  @override
  String get wellNothingChanged => 'کچھ نہیں بدلا۔';

  @override
  String get wellCardMood => 'مزاج';

  @override
  String get wellCardSleep => 'نیند';

  @override
  String get wellCardWater => 'پانی';

  @override
  String get wellCardSteps => 'قدم';

  @override
  String get wellCardGratitude => 'شکرگزاری';

  @override
  String wellCardErrorTitle(String card) {
    return '⁨$card⁩ لوڈ نہیں ہو سکا';
  }

  @override
  String get wellCardError =>
      'باقی کارڈ چل رہے ہیں۔ تھوڑی دیر بعد دوبارہ کوشش کریں۔';

  @override
  String wellTrendTitle(int days) {
    return 'پچھلے $days دن';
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
    return '$hours گھ $minutes من';
  }

  @override
  String wellDurationHours(int hours) {
    return '$hours گھ';
  }

  @override
  String wellDurationMinutes(int minutes) {
    return '$minutes من';
  }

  @override
  String get wellStatAverage => 'اوسط';

  @override
  String get wellStatDailyAverage => 'روزانہ اوسط';

  @override
  String get wellStatStreak => 'موجودہ سلسلہ';

  @override
  String get wellStatGoalStreak => 'لگاتار ہدف پورا کرنے والے دن';

  @override
  String wellStreakValue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count دن',
      one: '1 دن',
      zero: 'ابھی کوئی نہیں',
    );
    return '$_temp0';
  }

  @override
  String get wellPrevDay => 'پچھلا دن';

  @override
  String get wellNextDay => 'اگلا دن';

  @override
  String get wellToday => 'آج';

  @override
  String get wellGoalReached => 'ہدف حاصل';

  @override
  String get wellGoalsTitle => 'روزانہ کے اہداف';

  @override
  String get wellGoalsResize => 'روزانہ کے اہداف کی شیٹ کا سائز بدلیں';

  @override
  String get wellGoalsNote =>
      'اہداف اسی آلے پر رہتے ہیں اور آپ کے دوسرے آلات کے ساتھ شیئر نہیں ہوتے۔';

  @override
  String get wellGoalWater => 'پانی، روزانہ گلاس';

  @override
  String get wellGoalSteps => 'روزانہ قدم';

  @override
  String get wellGoalSleep => 'نیند، فی رات گھنٹے';

  @override
  String get wellGoalsSave => 'اہداف محفوظ کریں';

  @override
  String wellGoalsErrorNumber(int max) {
    return '1 سے $max تک پورا عدد لکھیں۔';
  }

  @override
  String get wellGoalsErrorSleep =>
      '1 منٹ سے 16 گھنٹے تک کے گھنٹے لکھیں، مثلاً 7.5۔';

  @override
  String wellWaterLabel(int count, int goal) {
    return '$goal میں سے $count گلاس';
  }

  @override
  String get wellWaterMore => 'ایک گلاس اور';

  @override
  String get wellWaterLess => 'ایک گلاس کم';

  @override
  String wellWaterChartLabel(int days, String average, int logged) {
    return 'پچھلے $days دنوں میں پانی: $logged درج شدہ دنوں میں روزانہ اوسطاً ⁨$average⁩ گلاس۔';
  }

  @override
  String wellWaterChartEmpty(int days) {
    return 'پچھلے $days دنوں میں پانی درج نہیں ہوا۔';
  }

  @override
  String wellStepsLabel(String count, String goal) {
    return '⁨$goal⁩ میں سے ⁨$count⁩ قدم';
  }

  @override
  String get wellStepsField => 'آج کے قدم';

  @override
  String get wellStepsHint => 'اپنے قدموں کی تعداد لکھیں';

  @override
  String get wellStepsSave => 'قدم محفوظ کریں';

  @override
  String get wellStepsError => 'قدموں کی پوری تعداد لکھیں، 0 یا زیادہ۔';

  @override
  String wellStepsChartLabel(int days, String average, int logged) {
    return 'پچھلے $days دنوں میں قدم: $logged درج شدہ دنوں میں روزانہ اوسطاً ⁨$average⁩۔';
  }

  @override
  String wellStepsChartEmpty(int days) {
    return 'پچھلے $days دنوں میں قدم درج نہیں ہوئے۔';
  }

  @override
  String get wellGratEmpty =>
      'آج کچھ نہیں لکھا۔ تین تک ایسی باتیں لکھیں جن پر آپ شکرگزار ہیں۔';

  @override
  String wellGratCount(int count, int slots) {
    return 'آج $slots میں سے $count لکھی گئیں';
  }

  @override
  String get wellGratWrite => 'آج کی شکرگزاری لکھیں';

  @override
  String get wellGratEdit => 'آج کی سطریں بدلیں';

  @override
  String wellGratSheetTitle(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString کی شکرگزاری';
  }

  @override
  String get wellGratResize => 'شکرگزاری کی شیٹ کا سائز بدلیں';

  @override
  String get wellGratErrorTitle => 'شکرگزاری لوڈ نہیں ہو سکی';

  @override
  String wellGratLine(int number) {
    return 'سطر $number';
  }

  @override
  String get wellGratHint => 'کوئی ایسی بات جس پر آپ شکرگزار ہیں';

  @override
  String get wellGratSave => 'سطریں محفوظ کریں';

  @override
  String wellGratChartLabel(int days, int total, int daysLogged) {
    return 'پچھلے $days دنوں میں شکرگزاری: $daysLogged دنوں میں $total سطریں۔';
  }

  @override
  String wellGratDaysValue(int logged, int days) {
    return '$days میں سے $logged';
  }

  @override
  String get wellGratStatDays => 'لکھے گئے دن';

  @override
  String get moodTitle => 'مزاج';

  @override
  String get moodOpen => 'مزاج کا ریکارڈ';

  @override
  String get moodLevelAwful => 'بہت برا';

  @override
  String get moodLevelBad => 'برا';

  @override
  String get moodLevelOkay => 'ٹھیک ٹھاک';

  @override
  String get moodLevelGood => 'اچھا';

  @override
  String get moodLevelGreat => 'بہت اچھا';

  @override
  String get moodSelectorLabel => 'آپ کیسا محسوس کرتے ہیں';

  @override
  String get moodPromptToday => 'آج آپ کیسا محسوس کر رہے ہیں؟';

  @override
  String moodPromptDate(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString کو آپ نے کیسا محسوس کیا؟';
  }

  @override
  String get moodNotLogged =>
      'ابھی درج نہیں ہوا۔ چنیں کہ آپ کیسا محسوس کرتے ہیں۔';

  @override
  String moodLoggedAs(String name) {
    return '⁨$name⁩ کے طور پر درج ہے۔ بدلنے کے لیے کوئی اور درجہ چنیں۔';
  }

  @override
  String get moodNoteField => 'نوٹ';

  @override
  String get moodNoteHint => 'نوٹ شامل کریں';

  @override
  String get moodChooseLevel => 'پہلے چنیں کہ آپ کیسا محسوس کرتے ہیں۔';

  @override
  String get moodNothingChanged => 'کچھ نہیں بدلا۔';

  @override
  String get moodLog => 'مزاج درج کریں';

  @override
  String get moodUpdate => 'مزاج اپ ڈیٹ کریں';

  @override
  String get moodRemove => 'اندراج ہٹائیں';

  @override
  String get moodToastUpdated => 'مزاج اپ ڈیٹ ہو گیا';

  @override
  String get moodToastRemoved => 'مزاج ہٹا دیا گیا';

  @override
  String get moodDateField => 'دن';

  @override
  String moodChartTitle(int days) {
    return 'مزاج، پچھلے $days دن';
  }

  @override
  String moodChartLabel(int days, String average, int logged) {
    return 'پچھلے $days دنوں میں مزاج: $logged درج شدہ دنوں میں اوسط 5 میں سے ⁨$average⁩۔';
  }

  @override
  String moodChartEmpty(int days) {
    return 'پچھلے $days دنوں میں مزاج درج نہیں ہوا۔';
  }

  @override
  String moodAverageValue(String value) {
    return '5 میں سے ⁨$value⁩';
  }

  @override
  String get moodHistoryTitle => 'اندراجات';

  @override
  String get moodHistoryEmpty =>
      'پچھلے 30 دنوں میں مزاج درج نہیں ہوا۔ شروع کرنے کے لیے اوپر آج کا درج کریں۔';

  @override
  String moodHistoryDate(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String moodHistoryRow(String date, String name) {
    return '⁨$date⁩، ⁨$name⁩';
  }

  @override
  String moodHistoryRowNote(String date, String name, String note) {
    return '⁨$date⁩، ⁨$name⁩۔ ⁨$note⁩';
  }

  @override
  String get sleepTitle => 'نیند';

  @override
  String get sleepOpen => 'نیند کا ریکارڈ';

  @override
  String get sleepPromptToday => 'پچھلی رات';

  @override
  String sleepPromptDate(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'وہ رات جو $dateString کو ختم ہوئی';
  }

  @override
  String get sleepNotLogged => 'پچھلی رات درج نہیں ہوئی۔';

  @override
  String sleepLoggedAs(String duration) {
    return 'درج: ⁨$duration⁩۔ بدلنے کے لیے اوقات تبدیل کریں۔';
  }

  @override
  String get sleepBedtime => 'سونے کا وقت';

  @override
  String get sleepWake => 'جاگنے کا وقت';

  @override
  String get sleepTimeHint => 'وقت چنیں';

  @override
  String sleepDuration(String duration) {
    return '⁨$duration⁩ سوئے';
  }

  @override
  String get sleepDurationUnknown =>
      'یہ دیکھنے کے لیے دونوں اوقات چنیں کہ آپ کتنا سوئے۔';

  @override
  String get sleepCrossesMidnight =>
      'رات آدھی رات سے آگے گئی: آپ اگلے دن جاگے۔';

  @override
  String get sleepSameTime =>
      'دو بار ایک ہی وقت ہو تو پورے 24 گھنٹے شمار ہوتے ہیں۔';

  @override
  String sleepGoalMet(String goal) {
    return '⁨$goal⁩ کا ہدف پورا ہوا۔';
  }

  @override
  String sleepGoalShort(String short, String goal) {
    return '⁨$goal⁩ کے ہدف سے ⁨$short⁩ کم۔';
  }

  @override
  String get sleepQualityField => 'معیار';

  @override
  String get sleepQualityHelp =>
      '1 خراب ہے، 5 بہترین۔ ہٹانے کے لیے دوبارہ وہی چنیں۔';

  @override
  String get sleepNotesField => 'نوٹس';

  @override
  String get sleepNotesHint => 'نیند کیسی رہی؟';

  @override
  String get sleepChooseTimes => 'پہلے سونے کا وقت اور جاگنے کا وقت چنیں۔';

  @override
  String get sleepNothingChanged => 'کچھ نہیں بدلا۔';

  @override
  String get sleepLog => 'نیند درج کریں';

  @override
  String get sleepUpdate => 'نیند اپ ڈیٹ کریں';

  @override
  String get sleepRemove => 'رات ہٹائیں';

  @override
  String get sleepToastUpdated => 'نیند اپ ڈیٹ ہو گئی';

  @override
  String get sleepToastRemoved => 'نیند ہٹا دی گئی';

  @override
  String get sleepDateField => 'جس دن رات ختم ہوئی';

  @override
  String sleepGoalButton(String duration) {
    return 'ہدف: ⁨$duration⁩';
  }

  @override
  String sleepChartTitle(int days) {
    return 'نیند، پچھلے $days دن';
  }

  @override
  String sleepChartLabel(int days, String average, int logged) {
    return 'پچھلے $days دنوں میں نیند: $logged درج شدہ راتوں میں اوسطاً ⁨$average⁩ فی رات۔';
  }

  @override
  String sleepChartEmpty(int days) {
    return 'پچھلے $days دنوں میں نیند درج نہیں ہوئی۔';
  }

  @override
  String get sleepStatAverage => 'اوسط رات';

  @override
  String get sleepStatConsistency => 'سونے کا وقت بدلتا ہے';

  @override
  String get sleepConsistencyNeedsTwo => '2 راتیں چاہییں';

  @override
  String get sleepHistoryTitle => 'راتیں';

  @override
  String get sleepHistoryEmpty =>
      'پچھلے 30 دنوں میں نیند درج نہیں ہوئی۔ شروع کرنے کے لیے اوپر پچھلی رات درج کریں۔';

  @override
  String sleepHistoryDate(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String sleepHistoryRow(String date, String duration) {
    return '⁨$date⁩، ⁨$duration⁩';
  }

  @override
  String sleepHistoryRowQuality(String date, String duration, int quality) {
    return '⁨$date⁩، ⁨$duration⁩، معیار 5 میں سے $quality';
  }

  @override
  String sleepHistoryTimes(String bed, String wake) {
    return '⁨$bed⁩ تا ⁨$wake⁩';
  }

  @override
  String get gratTitle => 'شکرگزاری';

  @override
  String get gratOpen => 'شکرگزاری کی ڈائری';

  @override
  String get gratDateField => 'دن';

  @override
  String get gratTodayTitle => 'آج';

  @override
  String gratDayTitle(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String get gratEmptyToday =>
      'آج ابھی کچھ نہیں لکھا۔ تین تک ایسی باتیں لکھیں جن پر آپ شکرگزار ہیں۔';

  @override
  String get gratEmptyDay =>
      'اس دن کچھ نہیں لکھا گیا۔ آپ اب سطریں شامل کر سکتے ہیں۔';

  @override
  String gratDayCount(int count, int slots) {
    return '$slots میں سے $count سطریں لکھی گئیں۔';
  }

  @override
  String gratFiguresTitle(int days) {
    return 'پچھلے $days دن';
  }

  @override
  String get gratFindTitle => 'اندراج تلاش کریں';

  @override
  String get gratSearchLabel => 'ڈائری میں تلاش کریں';

  @override
  String get gratSearchHint => 'اپنی سطروں میں تلاش کریں';

  @override
  String get gratSearchClear => 'تلاش صاف کریں';

  @override
  String gratSearchCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count سطریں ملیں',
      one: '1 سطر ملی',
    );
    return '$_temp0';
  }

  @override
  String gratSearchNone(String query) {
    return 'کوئی سطر \"⁨$query⁩\" پر مشتمل نہیں۔';
  }

  @override
  String get gratSearchErrorTitle => 'تلاش نہیں چل سکی';

  @override
  String get gratRandom => 'پچھلا کوئی بھی اندراج دکھائیں';

  @override
  String get gratRandomNone => 'ابھی پہلے کے کوئی اندراج نہیں۔';

  @override
  String gratEntryDate(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String gratEntryLabel(String date, String text) {
    return '⁨$date⁩: ⁨$text⁩۔ وہ دن کھولیں۔';
  }

  @override
  String get hydrTitle => 'پانی اور قدم';

  @override
  String get hydrOpen => 'پانی اور قدم';

  @override
  String get hydrOpenWater => 'پانی کا ریکارڈ';

  @override
  String get hydrOpenSteps => 'قدموں کا ریکارڈ';

  @override
  String get hydrDateField => 'دن';

  @override
  String get hydrGoals => 'اہداف لگائیں';

  @override
  String get wbrTitle => 'ہفتہ وار صحت کی رپورٹ';

  @override
  String get wbrOpen => 'ہفتہ وار رپورٹ';

  @override
  String get wbrPrevWeek => 'پچھلا ہفتہ';

  @override
  String get wbrNextWeek => 'اگلا ہفتہ';

  @override
  String get wbrThisWeek => 'اس ہفتے';

  @override
  String get wbrWeekField => 'ہفتہ';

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
  String get wbrLoadErrorTitle => 'رپورٹ لوڈ نہیں ہو سکی';

  @override
  String get wbrLoadError =>
      'آپ کے اندراجات محفوظ ہیں۔ تھوڑی دیر بعد دوبارہ کوشش کریں۔';

  @override
  String get wbrEmptyTitle => 'اس ہفتے کچھ درج نہیں ہوا';

  @override
  String get wbrEmptyBody =>
      'رپورٹ کے لیے کم از کم ایک اندراج چاہیے۔ کچھ بھی صفر کے طور پر نہیں دکھایا جاتا، کیونکہ بغیر اندراج والا ہفتہ برا ہفتہ نہیں ہوتا۔';

  @override
  String get wbrEmptyAction => 'صحت و تندرستی کھولیں';

  @override
  String get wbrMissingTitle => 'کیا کمی ہے';

  @override
  String get wbrMissingMood => 'مزاج: اس ہفتے کوئی اندراج نہیں۔';

  @override
  String get wbrMissingSleep => 'نیند: اس ہفتے کوئی رات درج نہیں۔';

  @override
  String get wbrMissingWater => 'پانی: اس ہفتے کوئی گلاس درج نہیں۔';

  @override
  String get wbrMissingSteps => 'قدم: اس ہفتے قدموں کی کوئی تعداد درج نہیں۔';

  @override
  String get wbrMissingGratitude => 'شکرگزاری: اس ہفتے کوئی سطر نہیں لکھی گئی۔';

  @override
  String get wbrMoodAverage => 'اوسط مزاج';

  @override
  String get wbrSleepAverage => 'اوسط رات';

  @override
  String get wbrSleepTotal => 'کل نیند';

  @override
  String get wbrCountsTitle => 'پانی اور قدم';

  @override
  String get wbrWaterAverage => 'درج شدہ دن میں پانی';

  @override
  String get wbrStepsAverage => 'درج شدہ دن میں قدم';

  @override
  String wbrGlasses(String value) {
    return '⁨$value⁩ گلاس';
  }

  @override
  String get wbrGratitudeLines => 'لکھی گئی سطریں';

  @override
  String get wbrLastWeek => 'پچھلا ہفتہ';

  @override
  String wbrLines(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count سطریں',
      one: '1 سطر',
    );
    return '$_temp0';
  }

  @override
  String wbrDaysLogged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count دن',
      one: '1 دن',
    );
    return '$_temp0';
  }

  @override
  String get wbrDaysLoggedLabel => 'درج شدہ دن';

  @override
  String wbrUp(String value) {
    return 'پچھلے ہفتے سے ⁨$value⁩ زیادہ';
  }

  @override
  String wbrDown(String value) {
    return 'پچھلے ہفتے سے ⁨$value⁩ کم';
  }

  @override
  String get wbrSame => 'پچھلے ہفتے کے برابر';

  @override
  String get wbrNoPrevious => 'پچھلے ہفتے کچھ درج نہیں تھا جس سے موازنہ ہو';

  @override
  String wbrFigureLabel(String label, String value, String comparison) {
    return '⁨$label⁩: ⁨$value⁩۔ ⁨$comparison⁩۔';
  }

  @override
  String get wbrBurnoutTitle => 'تھکن کا خطرہ، آج تک';

  @override
  String get wbrBurnoutName => 'تھکن کا خطرہ';

  @override
  String get wbrLevelLow => 'کم خطرہ';

  @override
  String get wbrLevelModerate => 'درمیانہ خطرہ';

  @override
  String get wbrLevelHigh => 'زیادہ خطرہ';

  @override
  String get wbrLevelCritical => 'نازک خطرہ';

  @override
  String get wbrAdviceLow => 'آپ متوازن حالت میں ہیں۔ یونہی رہیں۔';

  @override
  String get wbrAdviceModerate =>
      'کچھ دباؤ ہے۔ مختصر وقفے لیں اور تاخیر شدہ کام دیکھیں۔';

  @override
  String get wbrAdviceHigh =>
      'زیادہ دباؤ ہے۔ اپنا بوجھ کم کریں، زیادہ آرام کریں اور روز اپنا مزاج درج کریں۔';

  @override
  String get wbrAdviceCritical =>
      'بہت زیادہ دباؤ ہے۔ آرام کریں، کسی قابل اعتماد شخص سے بات کریں اور ذمہ داریاں کم کریں۔';

  @override
  String wbrRiskValue(int percent) {
    return '$percent% خطرہ';
  }

  @override
  String wbrBalance(int score) {
    return 'کام اور زندگی کا توازن: 10 میں سے $score';
  }

  @override
  String get wbrNotEnough => 'ابھی بتانے کے لیے کافی ڈیٹا نہیں۔';

  @override
  String get wbrNeedsMood => 'پچھلے 7 دنوں کے مزاج کے اندراجات۔';

  @override
  String get wbrNeedsSleep => 'پچھلے 7 دنوں کی نیند کے اندراجات۔';

  @override
  String get wbrNeedsFocus => 'پچھلے 14 دنوں کے توجہ کے سیشن۔';

  @override
  String get wbrFactorOverdue => 'تاخیر شدہ کام';

  @override
  String get wbrFactorMood => 'مزاج';

  @override
  String get wbrFactorSleep => 'نیند';

  @override
  String get wbrFactorFocus => 'توجہ کے دن';

  @override
  String get wbrNoData => 'ابھی کوئی ڈیٹا نہیں';

  @override
  String wbrDetailOverdue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کام مقررہ تاریخ سے آگے',
      one: '1 کام مقررہ تاریخ سے آگے',
      zero: 'کوئی کام مقررہ تاریخ سے آگے نہیں',
    );
    return '$_temp0';
  }

  @override
  String wbrDetailMood(String average) {
    return '5 میں سے اوسط ⁨$average⁩';
  }

  @override
  String wbrDetailSleep(String average) {
    return 'اوسطاً ⁨$average⁩ گھنٹے فی رات';
  }

  @override
  String wbrDetailFocus(int count) {
    return 'پچھلے 7 دنوں میں سے $count';
  }

  @override
  String get wbrScoreFine => 'ٹھیک';

  @override
  String get wbrScoreMild => 'ہلکا';

  @override
  String get wbrScoreStrained => 'دباؤ میں';

  @override
  String get wbrScorePoor => 'خراب';

  @override
  String wbrFactorRow(String name, String detail, String state) {
    return '⁨$name⁩: ⁨$detail⁩۔ ⁨$state⁩۔';
  }

  @override
  String wbrFactorNoData(String name) {
    return '⁨$name⁩: ابھی کوئی ڈیٹا نہیں، مجموعے میں شامل نہیں۔';
  }

  @override
  String get goalsTitle => 'اہداف';

  @override
  String get goalsAdd => 'ہدف شامل کریں';

  @override
  String get goalsCancel => 'منسوخ کریں';

  @override
  String get goalsRetry => 'دوبارہ کوشش کریں';

  @override
  String get goalsOptional => 'اختیاری';

  @override
  String goalsQuarterFirst(int year) {
    return '$year پہلی سہ ماہی';
  }

  @override
  String goalsQuarterSecond(int year) {
    return '$year دوسری سہ ماہی';
  }

  @override
  String goalsQuarterThird(int year) {
    return '$year تیسری سہ ماہی';
  }

  @override
  String goalsQuarterFourth(int year) {
    return '$year چوتھی سہ ماہی';
  }

  @override
  String get goalsQuarterField => 'سہ ماہی';

  @override
  String get goalsPrevQuarter => 'پچھلی سہ ماہی';

  @override
  String get goalsNextQuarter => 'اگلی سہ ماہی';

  @override
  String get goalsThisQuarter => 'اس سہ ماہی';

  @override
  String get goalsLoadErrorTitle => 'اہداف لوڈ نہیں ہو سکے';

  @override
  String get goalsLoadError =>
      'آپ کے اہداف محفوظ ہیں۔ تھوڑی دیر بعد دوبارہ کوشش کریں۔';

  @override
  String goalsEmptyTitle(String quarter) {
    return '⁨$quarter⁩ کے لیے ابھی کوئی ہدف نہیں';
  }

  @override
  String get goalsEmptyBody =>
      'ہدف وہ چیز ہے جو آپ اس سہ ماہی میں حاصل کرنا چاہتے ہیں۔ اسے دو یا تین کلیدی نتائج دیں، یعنی ایسے اعداد جو ناپے جا سکیں، جیسے پڑھی گئی کتابیں یا دوڑے گئے کلومیٹر۔ اس کی پیش رفت اس کے کلیدی نتائج کی اوسط ہوتی ہے، اور آپ اس کے لیے کام آنے والے کام، عادات اور منصوبے جوڑ سکتے ہیں۔';

  @override
  String get goalsEmptyAction => 'ہدف شامل کریں';

  @override
  String get goalsEmptyOthers => 'دوسری سہ ماہیوں میں اہداف ہیں:';

  @override
  String goalsGoToQuarter(String quarter, int count) {
    return '⁨$quarter⁩ ($count)';
  }

  @override
  String get goalsCheckInTitle => 'ہفتہ وار جائزہ';

  @override
  String get goalsCheckInMessage =>
      'اپنے کلیدی نتائج اپ ڈیٹ کریں تاکہ اس سہ ماہی کی پیش رفت درست رہے۔';

  @override
  String get goalsCheckInDone => 'اس ہفتے کا ہو گیا';

  @override
  String get goalsStatusActive => 'فعال';

  @override
  String get goalsStatusAchieved => 'حاصل';

  @override
  String get goalsStatusAbandoned => 'ترک شدہ';

  @override
  String get goalsNoKeyResults =>
      'ابھی کوئی کلیدی نتیجہ نہیں، اس لیے دکھانے کو پیش رفت نہیں۔';

  @override
  String get goalsNoKeyResultsHelp =>
      'اس ہدف کو ناپنے کے لیے کلیدی نتیجہ شامل کریں۔';

  @override
  String goalsProgressLabel(String goal) {
    return '⁨$goal⁩ کی پیش رفت';
  }

  @override
  String goalsPercent(int percent) {
    return '$percent%';
  }

  @override
  String get goalsNothingLinked => 'ابھی کچھ نہیں جوڑا';

  @override
  String get goalsNothingLinkedHelp =>
      'اس ہدف کے کام آنے والا کام، عادت یا منصوبہ جوڑیں۔';

  @override
  String get goalsListSeparator => '،';

  @override
  String goalsCountTasks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کام',
      one: '1 کام',
    );
    return '$_temp0';
  }

  @override
  String goalsCountHabits(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count عادات',
      one: '1 عادت',
    );
    return '$_temp0';
  }

  @override
  String goalsCountProjects(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count منصوبے',
      one: '1 منصوبہ',
    );
    return '$_temp0';
  }

  @override
  String goalsShowKeyResults(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کلیدی نتائج دکھائیں',
      one: '1 کلیدی نتیجہ دکھائیں',
    );
    return '$_temp0';
  }

  @override
  String get goalsHideKeyResults => 'کلیدی نتائج چھپائیں';

  @override
  String get goalsAddKeyResult => 'کلیدی نتیجہ شامل کریں';

  @override
  String get goalsKeyResultsTitle => 'کلیدی نتائج';

  @override
  String get goalsLinkedTitle => 'جڑا ہوا کام';

  @override
  String goalsOpenLabel(String goal) {
    return '⁨$goal⁩ کھولیں';
  }

  @override
  String goalsMenuLabel(String goal) {
    return '⁨$goal⁩ کے اعمال';
  }

  @override
  String get goalsMenuOpen => 'تفصیل کھولیں';

  @override
  String get goalsMenuEdit => 'ترمیم کریں';

  @override
  String get goalsMenuAddKeyResult => 'کلیدی نتیجہ شامل کریں';

  @override
  String get goalsMenuLink => 'کام، عادت یا منصوبہ جوڑیں';

  @override
  String get goalsMenuAchieved => 'حاصل نشان زد کریں';

  @override
  String get goalsMenuAbandon => 'ترک کریں';

  @override
  String get goalsMenuReopen => 'دوبارہ کھولیں';

  @override
  String get goalsMenuDuplicate => 'اگلی سہ ماہی میں نقل کریں';

  @override
  String get goalsMenuDelete => 'حذف کریں';

  @override
  String goalsKrValue(num current, num target) {
    final intl.NumberFormat currentNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String currentString = currentNumberFormat.format(current);
    final intl.NumberFormat targetNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String targetString = targetNumberFormat.format(target);

    return '$targetString میں سے $currentString';
  }

  @override
  String goalsKrValueUnit(num current, num target, String unit) {
    final intl.NumberFormat currentNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String currentString = currentNumberFormat.format(current);
    final intl.NumberFormat targetNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String targetString = targetNumberFormat.format(target);

    return '$targetString ⁨$unit⁩ میں سے $currentString';
  }

  @override
  String goalsKrEditValue(String title, String value) {
    return '⁨$title⁩: ⁨$value⁩۔ قدر بدلیں۔';
  }

  @override
  String goalsKrLessFor(String title) {
    return '⁨$title⁩ کم کریں';
  }

  @override
  String goalsKrMoreFor(String title) {
    return '⁨$title⁩ بڑھائیں';
  }

  @override
  String goalsKrProgressLabel(String title) {
    return '⁨$title⁩ کی پیش رفت';
  }

  @override
  String goalsKrMenuLabel(String title) {
    return '⁨$title⁩ کے اعمال';
  }

  @override
  String get goalsKrLess => 'قدر کم کریں';

  @override
  String get goalsKrMore => 'قدر بڑھائیں';

  @override
  String get goalsKrUpdate => 'قدر اپ ڈیٹ کریں';

  @override
  String goalsKrTargetLine(num target, String unit) {
    final intl.NumberFormat targetNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String targetString = targetNumberFormat.format(target);

    return 'ہدف: $targetString ⁨$unit⁩';
  }

  @override
  String get goalsFormTitleNew => 'نیا ہدف';

  @override
  String get goalsFormTitleEdit => 'ہدف میں ترمیم';

  @override
  String get goalsFormResize => 'ہدف کے فارم کا سائز بدلیں';

  @override
  String get goalsFormCreate => 'ہدف بنائیں';

  @override
  String get goalsFormMoreShow => 'مزید اختیارات';

  @override
  String get goalsFormMoreHide => 'کم اختیارات';

  @override
  String get goalsFormSave => 'محفوظ کریں';

  @override
  String get goalsFieldTitle => 'ہدف';

  @override
  String get goalsFieldDescription => 'تفصیل';

  @override
  String get goalsDescriptionHint => 'یہ ہدف کیوں اہم ہے';

  @override
  String get goalsFieldIcon => 'آئیکن';

  @override
  String get goalsFieldColour => 'رنگ';

  @override
  String get goalsErrorTitleRequired => 'ہدف کا عنوان لکھیں۔';

  @override
  String goalsErrorTooLong(int max) {
    return 'زیادہ سے زیادہ $max حروف لکھیں۔';
  }

  @override
  String get goalsErrorNumber => 'عدد لکھیں، 0 یا زیادہ۔';

  @override
  String get goalsErrorTarget => '0 سے زیادہ ہدف لکھیں۔';

  @override
  String get goalsKrFormTitleNew => 'نیا کلیدی نتیجہ';

  @override
  String get goalsKrFormTitleEdit => 'کلیدی نتیجے میں ترمیم';

  @override
  String get goalsKrFormResize => 'کلیدی نتیجے کی شیٹ کا سائز بدلیں';

  @override
  String get goalsKrAdd => 'کلیدی نتیجہ شامل کریں';

  @override
  String get goalsKrFieldTitle => 'کلیدی نتیجہ';

  @override
  String get goalsKrTitleHint => 'مثلاً مکمل کی گئی کتابیں';

  @override
  String get goalsKrFieldCurrent => 'موجودہ قدر';

  @override
  String get goalsKrFieldTarget => 'ہدف کی قدر';

  @override
  String get goalsKrFieldUnit => 'اکائی';

  @override
  String get goalsKrUnitHint => 'مثلاً کتابیں';

  @override
  String get goalsLinkTitle => 'اس ہدف سے جوڑیں';

  @override
  String get goalsLinkResize => 'جوڑنے کی شیٹ کا سائز بدلیں';

  @override
  String get goalsLinkType => 'کیا جوڑنا ہے';

  @override
  String get goalsLinkTask => 'کام';

  @override
  String get goalsLinkHabit => 'عادت';

  @override
  String get goalsLinkProject => 'منصوبہ';

  @override
  String get goalsLinkSearch => 'نام سے تلاش کریں';

  @override
  String get goalsLinkSearchClear => 'تلاش صاف کریں';

  @override
  String get goalsLinkTypeToSearch =>
      'کام ڈھونڈنے کے لیے اس کے عنوان کا کچھ حصہ لکھیں۔';

  @override
  String get goalsLinkNone =>
      'یہاں جوڑنے کو کچھ نہیں۔ جو کچھ میل کھاتا ہے وہ پہلے ہی جڑا ہوا ہے۔';

  @override
  String get goalsLinkErrorTitle => 'فہرست لوڈ نہیں ہو سکی';

  @override
  String get goalsLinkError => 'تھوڑی دیر بعد دوبارہ کوشش کریں۔';

  @override
  String goalsLinkAction(String name) {
    return '⁨$name⁩ جوڑیں';
  }

  @override
  String goalsUnlinkAction(String name) {
    return '⁨$name⁩ الگ کریں';
  }

  @override
  String goalsLinkDone(String name) {
    return '⁨$name⁩ (مکمل)';
  }

  @override
  String get goalsDetailTitle => 'ہدف';

  @override
  String get goalsDetailResize => 'ہدف کے پینل کا سائز بدلیں';

  @override
  String get goalsDetailErrorTitle => 'ہدف لوڈ نہیں ہو سکا';

  @override
  String get goalsDetailGone => 'یہ ہدف اب موجود نہیں۔';

  @override
  String goalsDeleteTitle(String goal) {
    return '⁨$goal⁩ حذف کریں؟';
  }

  @override
  String get goalsDeleteMessage =>
      'ہدف اور اس سے جڑی چیزیں ہٹا دی جاتی ہیں۔ آپ فوراً بعد اسے واپس کر سکتے ہیں۔';

  @override
  String get goalsDeleteConfirm => 'ہدف حذف کریں';

  @override
  String get goalsDeleteKeyResults => 'کلیدی نتائج';

  @override
  String get goalsDeleteLinks => 'روابط';

  @override
  String goalsToastAchieved(String goal) {
    return '⁨$goal⁩ حاصل نشان زد ہو گیا';
  }

  @override
  String goalsToastAbandoned(String goal) {
    return '⁨$goal⁩ ترک کر دیا گیا';
  }

  @override
  String goalsToastReopened(String goal) {
    return '⁨$goal⁩ دوبارہ کھل گیا';
  }

  @override
  String goalsToastDuplicated(String goal, String quarter) {
    return '⁨$goal⁩ کی ⁨$quarter⁩ میں نقل بن گئی';
  }

  @override
  String goalsToastDeleted(String goal) {
    return '⁨$goal⁩ حذف ہو گیا';
  }

  @override
  String goalsToastKeyResultDeleted(String title) {
    return '⁨$title⁩ حذف ہو گیا';
  }

  @override
  String goalsToastUnlinked(String name) {
    return '⁨$name⁩ الگ کر دیا گیا';
  }

  @override
  String get milesTitle => 'سنگ میل';

  @override
  String get milesAdd => 'سنگ میل شامل کریں';

  @override
  String get milesAllLink => 'تمام سنگ میل';

  @override
  String get milesCancel => 'منسوخ کریں';

  @override
  String get milesRetry => 'دوبارہ کوشش کریں';

  @override
  String get milesOptional => 'اختیاری';

  @override
  String get milesEmpty => 'اس منصوبے میں کوئی سنگ میل نہیں';

  @override
  String get milesLoadErrorTitle => 'سنگ میل لوڈ نہیں ہو سکے';

  @override
  String get milesLoadError =>
      'آپ کے سنگ میل محفوظ ہیں۔ تھوڑی دیر بعد دوبارہ کوشش کریں۔';

  @override
  String get milesStateUpcoming => 'آنے والا';

  @override
  String get milesStateInProgress => 'جاری';

  @override
  String get milesStateCompleted => 'مکمل';

  @override
  String get milesStateMissed => 'چھوٹ گیا';

  @override
  String get milesDueNone => 'مقررہ تاریخ نہیں';

  @override
  String milesDueToday(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'آج مقررہ ہے، $dateString';
  }

  @override
  String milesDueFuture(DateTime date, int days) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days دن میں',
      one: '1 دن میں',
    );
    return 'مقررہ تاریخ $dateString، $_temp0';
  }

  @override
  String milesDueOverdue(DateTime date, int days) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days دن تاخیر',
      one: '1 دن تاخیر',
    );
    return 'مقررہ تاریخ $dateString تھی، $_temp0';
  }

  @override
  String milesTimelineDate(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String milesTasksDone(int done, int total) {
    return '$total میں سے $done کام مکمل';
  }

  @override
  String get milesNoTasks => 'ابھی کوئی کام نہیں جڑا';

  @override
  String milesProgressLabel(String name) {
    return '⁨$name⁩ کے کاموں کی پیش رفت';
  }

  @override
  String milesCompleteLabel(String name) {
    return '⁨$name⁩ مکمل کریں';
  }

  @override
  String milesReopenLabel(String name) {
    return '⁨$name⁩ دوبارہ کھولیں';
  }

  @override
  String milesMenuLabel(String name) {
    return '⁨$name⁩ کے اعمال';
  }

  @override
  String get milesMenuEdit => 'ترمیم کریں';

  @override
  String get milesMenuTasks => 'کام جوڑیں';

  @override
  String get milesMenuMoveUp => 'اوپر کریں';

  @override
  String get milesMenuMoveDown => 'نیچے کریں';

  @override
  String get milesMenuDelete => 'حذف کریں';

  @override
  String get milesFormTitleNew => 'نیا سنگ میل';

  @override
  String get milesFormTitleEdit => 'سنگ میل میں ترمیم';

  @override
  String get milesFormResize => 'سنگ میل کے فارم کا سائز بدلیں';

  @override
  String get milesFormCreate => 'سنگ میل بنائیں';

  @override
  String get milesFormSave => 'محفوظ کریں';

  @override
  String get milesFieldName => 'نام';

  @override
  String get milesFieldDescription => 'تفصیل';

  @override
  String get milesFieldDue => 'مقررہ تاریخ';

  @override
  String get milesDueHint => 'تاریخ نہیں';

  @override
  String get milesErrorNameRequired => 'سنگ میل کا نام لکھیں۔';

  @override
  String milesErrorTooLong(int max) {
    return 'زیادہ سے زیادہ $max حروف لکھیں۔';
  }

  @override
  String milesTasksTitle(String name) {
    return '⁨$name⁩ کے کام';
  }

  @override
  String get milesTasksResize => 'کام کے پینل کا سائز بدلیں';

  @override
  String get milesTasksHelp =>
      'وہ کام جوڑیں جو اس سنگ میل کو مکمل کرتے ہیں۔ اس کی پیش رفت یہ ہے کہ ان میں سے کتنے مکمل ہیں۔';

  @override
  String get milesTasksEmpty =>
      'اس منصوبے میں ابھی جوڑنے کے لیے کوئی کام نہیں۔';

  @override
  String get milesTasksErrorTitle => 'کام لوڈ نہیں ہو سکے';

  @override
  String milesTaskElsewhere(String name) {
    return '⁨$name⁩ سے جڑا ہے';
  }

  @override
  String milesLinkTask(String title) {
    return '⁨$title⁩ جوڑیں';
  }

  @override
  String milesUnlinkTask(String title) {
    return '⁨$title⁩ الگ کریں';
  }

  @override
  String milesDeleteTitle(String name) {
    return '⁨$name⁩ حذف کریں؟';
  }

  @override
  String get milesDeleteMessage =>
      'سنگ میل ہٹا دیا جاتا ہے۔ اس کے کام رہتے ہیں اور اس سے الگ ہو جاتے ہیں۔ آپ فوراً بعد اسے واپس کر سکتے ہیں۔';

  @override
  String get milesDeleteConfirm => 'سنگ میل حذف کریں';

  @override
  String get milesDeleteTasks => 'جڑے ہوئے کام، جو رہیں گے اور الگ ہوں گے';

  @override
  String milesToastCompleted(String name) {
    return '⁨$name⁩ مکمل ہو گیا';
  }

  @override
  String milesToastReopened(String name) {
    return '⁨$name⁩ دوبارہ کھل گیا';
  }

  @override
  String milesToastDeleted(String name) {
    return '⁨$name⁩ حذف ہو گیا';
  }

  @override
  String get milesOverviewTitle => 'سنگ میل';

  @override
  String get milesProjectsLink => 'منصوبے';

  @override
  String get milesOverviewEmptyTitle => 'ابھی کوئی سنگ میل نہیں';

  @override
  String get milesOverviewEmptyBody =>
      'سنگ میل منصوبے کے اندر تاریخ والی ایک منزل ہے۔ کسی منصوبے کے صفحے سے ایک شامل کریں تو وہ باقیوں کے ساتھ یہاں نظر آئے گا۔';

  @override
  String get milesGroupMissed => 'چھوٹ گئے';

  @override
  String get milesGroupOpen => 'آنے والے';

  @override
  String get milesGroupCompleted => 'مکمل';

  @override
  String get reviewTitle => 'ہفتہ وار جائزہ';

  @override
  String get reviewSubtitle =>
      'رکیں۔ جائزہ لیں۔ آنے والے ہفتے کی منصوبہ بندی کریں۔';

  @override
  String get reviewOpenRituals => 'روزانہ کے معمولات';

  @override
  String get reviewPastShow => 'پچھلے جائزے';

  @override
  String get reviewPastHide => 'پچھلے جائزے چھپائیں';

  @override
  String get reviewPrevWeek => 'پچھلا ہفتہ';

  @override
  String get reviewNextWeek => 'اگلا ہفتہ';

  @override
  String get reviewThisWeek => 'اس ہفتے';

  @override
  String reviewWeekLabel(DateTime start, DateTime end) {
    final intl.DateFormat startDateFormat = intl.DateFormat.MMMd(localeName);
    final String startString = startDateFormat.format(start);
    final intl.DateFormat endDateFormat = intl.DateFormat.MMMd(localeName);
    final String endString = endDateFormat.format(end);

    return '$startString تا $endString';
  }

  @override
  String get reviewStatusDraft => 'مسودہ';

  @override
  String reviewStatusDone(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString کو مکمل ہوا';
  }

  @override
  String get reviewComplete => 'جائزہ مکمل کریں';

  @override
  String get reviewCompletedToast => 'جائزہ محفوظ ہو گیا۔';

  @override
  String get reviewDiscard => 'مسودہ رد کریں';

  @override
  String get reviewDiscardTitle => 'یہ مسودہ رد کریں؟';

  @override
  String get reviewDiscardBody =>
      'اس ہفتے کے جائزے کے لیے جو آپ نے لکھا وہ حذف ہو جائے گا۔ اوپر کا خلاصہ رہے گا۔';

  @override
  String get reviewDiscardConfirm => 'مسودہ رد کریں';

  @override
  String get reviewDiscardKeep => 'مسودہ رکھیں';

  @override
  String get reviewDraftPending => 'جلد محفوظ ہوگا';

  @override
  String get reviewDraftSaving => 'محفوظ ہو رہا ہے';

  @override
  String get reviewDraftSaved => 'محفوظ';

  @override
  String get reviewDraftFailed => 'ابھی محفوظ نہیں ہوا۔ آپ کا متن یہیں ہے۔';

  @override
  String get reviewDraftRetry => 'دوبارہ محفوظ کرنے کی کوشش کریں';

  @override
  String get reviewSectionError => 'یہ حصہ لوڈ نہیں ہو سکا';

  @override
  String get reviewSectionErrorBody =>
      'جائزے کا باقی حصہ متاثر نہیں ہوا۔ تھوڑی دیر بعد دوبارہ کوشش کریں۔';

  @override
  String get reviewSectionRetry => 'دوبارہ کوشش کریں';

  @override
  String get reviewRowError => 'اس ہفتے کے آپ کے نوٹس لوڈ نہیں ہو سکے';

  @override
  String get reviewNotTracked => 'شمار نہیں ہوتا';

  @override
  String reviewPercent(int percent) {
    return '$percent%';
  }

  @override
  String reviewChange(String direction, int value) {
    String _temp0 = intl.Intl.selectLogic(
      direction,
      {
        'up': 'پچھلے ہفتے سے $value% زیادہ',
        'down': 'پچھلے ہفتے سے $value% کم',
        'other': 'پچھلے ہفتے کے برابر',
      },
    );
    return '$_temp0';
  }

  @override
  String reviewChangePoints(String direction, int value) {
    String _temp0 = intl.Intl.pluralLogic(
      value,
      locale: localeName,
      other: '$value پوائنٹ',
      one: '1 پوائنٹ',
    );
    String _temp1 = intl.Intl.pluralLogic(
      value,
      locale: localeName,
      other: '$value پوائنٹ',
      one: '1 پوائنٹ',
    );
    String _temp2 = intl.Intl.selectLogic(
      direction,
      {
        'up': 'پچھلے ہفتے سے $_temp0 زیادہ',
        'down': 'پچھلے ہفتے سے $_temp1 کم',
        'other': 'پچھلے ہفتے کے برابر',
      },
    );
    return '$_temp2';
  }

  @override
  String get reviewGlanceTitle => 'ایک نظر میں ہفتہ';

  @override
  String get reviewGlanceCompleted => 'مکمل کیے گئے کام';

  @override
  String get reviewGlanceSlipped => 'اس ہفتے کے جو ابھی کھلے ہیں';

  @override
  String get reviewGlanceQuiet =>
      'پرسکون ہفتہ: کچھ مکمل نہیں ہوا اور اس ہفتے کی تاریخ والا کوئی کام کھلا نہیں۔';

  @override
  String get reviewHabitsFocusTitle => 'عادات اور توجہ';

  @override
  String get reviewHabitRate => 'عادات میں تسلسل';

  @override
  String reviewHabitDays(int done, int eligible) {
    return '$eligible میں سے $done دن';
  }

  @override
  String get reviewHabitNotStarted => 'ابھی کوئی عادت کا دن شمار نہیں ہوا۔';

  @override
  String get reviewNoHabits => 'ابھی کوئی عادت نہیں۔';

  @override
  String get reviewFocusTime => 'توجہ کا وقت';

  @override
  String get reviewWellnessTitle => 'مزاج اور نیند';

  @override
  String get reviewWellnessEmpty => 'اس ہفتے مزاج یا نیند درج نہیں ہوئی۔';

  @override
  String get reviewMoodAverage => 'اوسط مزاج';

  @override
  String reviewMoodValue(double value) {
    final intl.NumberFormat valueNumberFormat =
        intl.NumberFormat.decimalPatternDigits(
            locale: localeName, decimalDigits: 1);
    final String valueString = valueNumberFormat.format(value);

    return '5 میں سے $valueString';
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
        'up': 'پچھلے ہفتے سے $valueString زیادہ',
        'down': 'پچھلے ہفتے سے $valueString کم',
        'other': 'پچھلے ہفتے کے برابر',
      },
    );
    return '$_temp0';
  }

  @override
  String reviewDaysLogged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count دن درج',
      one: '1 دن درج',
    );
    return '$_temp0';
  }

  @override
  String get reviewSleepAverage => 'اوسط نیند';

  @override
  String reviewNightsLogged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count راتیں درج',
      one: '1 رات درج',
    );
    return '$_temp0';
  }

  @override
  String get reviewGoalsTitle => 'اس سہ ماہی کے اہداف';

  @override
  String get reviewGoalsEmpty => 'اس سہ ماہی کے لیے کوئی ہدف نہیں۔';

  @override
  String get reviewGoalAchieved => 'حاصل';

  @override
  String get reviewGoalNoKeyResults => 'ابھی کوئی کلیدی نتیجہ نہیں';

  @override
  String get reviewWinsTitle => 'کیا مکمل ہوا';

  @override
  String get reviewWinsSubtitle => 'اس ہفتے مکمل کیے گئے کام۔';

  @override
  String get reviewWinsEmpty => 'اس ہفتے کچھ مکمل نہیں ہوا۔';

  @override
  String reviewMore(int count) {
    return 'اور $count مزید';
  }

  @override
  String get reviewGapsTitle => 'کیا رہ گیا';

  @override
  String get reviewGapsSubtitle =>
      'اس ہفتے یا اس سے پہلے کی تاریخ والے کھلے کام۔';

  @override
  String get reviewGapsEmpty =>
      'کچھ نہیں رہا۔ اس ہفتے یا اس سے پہلے کی تاریخ والا ہر کام مکمل ہے۔';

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

    return 'چنے ہوئے کام $dateString پر منتقل ہوں گے۔';
  }

  @override
  String get reviewCarrySelectAll => 'سب منتخب کریں';

  @override
  String reviewCarryAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کام آگے بڑھائیں',
      one: '1 کام آگے بڑھائیں',
      zero: 'آگے بڑھائیں',
    );
    return '$_temp0';
  }

  @override
  String get reviewCarryDisabled => 'پہلے کم از کم ایک کام چنیں۔';

  @override
  String reviewCarryToast(int count, DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کام $dateString پر منتقل ہو گئے۔',
      one: '1 کام $dateString پر منتقل ہو گیا۔',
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
      other: '$moved کام $dateString پر منتقل ہو گئے۔',
      one: '1 کام $dateString پر منتقل ہو گیا۔',
    );
    String _temp1 = intl.Intl.pluralLogic(
      skipped,
      locale: localeName,
      other: '$skipped پہلے ہی بند تھے۔',
      one: '1 پہلے ہی بند تھا۔',
    );
    return '$_temp0 $_temp1';
  }

  @override
  String get reviewCarryNothing =>
      'وہ کام پہلے ہی بند تھے، اس لیے کچھ منتقل نہیں ہوا۔';

  @override
  String get reviewReflectionTitle => 'غور و فکر';

  @override
  String get reviewReflectionSubtitle =>
      'کیا اچھا رہا، کیا نہیں، اور آپ نے کیا سیکھا۔';

  @override
  String get reviewReflectionLabel => 'ہفتے پر غور و فکر';

  @override
  String get reviewReflectionHint => 'جتنا چاہیں لکھیں، کم یا زیادہ۔';

  @override
  String get reviewPrioritiesTitle => 'اگلے ہفتے کی ترجیحات';

  @override
  String get reviewPrioritiesSubtitle =>
      'تین تک ایسی چیزیں جو سب سے زیادہ اہم ہیں۔';

  @override
  String get reviewPrioritiesEmpty => 'ابھی کوئی ترجیح نہیں۔';

  @override
  String get reviewPrioritiesFull =>
      'تین ترجیحات کی حد ہے۔ نئی کے لیے ایک ہٹائیں۔';

  @override
  String get reviewPriorityField => 'نئی ترجیح';

  @override
  String get reviewPriorityHint => 'اگلے ہفتے سب سے اہم کیا ہے؟';

  @override
  String get reviewPriorityAdd => 'ترجیح شامل کریں';

  @override
  String get reviewPriorityPick => 'کاموں میں سے چنیں';

  @override
  String reviewPriorityRemove(String text) {
    return 'ترجیح ہٹائیں: ⁨$text⁩';
  }

  @override
  String get reviewPickTasksTitle => 'کام چنیں';

  @override
  String get reviewPickTasksEmpty =>
      'اگلے ہفتے تک کی تاریخ والا کوئی کھلا کام نہیں۔';

  @override
  String get reviewPastTitle => 'پچھلے جائزے';

  @override
  String get reviewPastEmpty => 'ابھی کوئی مکمل جائزہ نہیں۔';

  @override
  String get reviewPastOpen => 'کھولیں';

  @override
  String get ritualTitle => 'روزانہ کا معمول';

  @override
  String get ritualTagline => 'ایک پرسکون آغاز۔ ایک بامقصد دن۔';

  @override
  String get ritualSelectorLabel => 'معمول چنیں';

  @override
  String get ritualSegmentMorning => 'صبح';

  @override
  String get ritualSegmentEvening => 'شام';

  @override
  String get ritualSegmentWeekly => 'ہفتہ وار';

  @override
  String ritualSegmentDone(String name) {
    return '⁨$name⁩، مکمل';
  }

  @override
  String get ritualOpenReview => 'ہفتہ وار جائزہ کھولیں';

  @override
  String get ritualBack => 'واپس';

  @override
  String get ritualContinue => 'جاری رکھیں';

  @override
  String get ritualSkip => 'ابھی چھوڑیں';

  @override
  String get ritualClose => 'محفوظ کریں اور بند کریں';

  @override
  String get ritualDiscard => 'مسودہ رد کریں';

  @override
  String get ritualDiscardTitle => 'یہ مسودہ رد کریں؟';

  @override
  String get ritualDiscardBody =>
      'اس معمول میں جو آپ نے لکھا وہ حذف ہو جائے گا۔ جو کام آپ پہلے ہی منتقل کر چکے وہ اپنی جگہ رہیں گے۔';

  @override
  String get ritualDiscardConfirm => 'مسودہ رد کریں';

  @override
  String get ritualDiscardKeep => 'مسودہ رکھیں';

  @override
  String ritualStepOf(int current, int total) {
    return '$total میں سے مرحلہ $current';
  }

  @override
  String ritualRailStep(int number, String title) {
    return 'مرحلہ $number: ⁨$title⁩';
  }

  @override
  String get ritualStepDegraded =>
      'اس مرحلے کے کام لوڈ نہیں ہو سکے۔ آپ پھر بھی ہاتھ سے لکھ سکتے ہیں۔';

  @override
  String get ritualLoadErrorTitle => 'یہ معمول لوڈ نہیں ہو سکا';

  @override
  String get ritualLoadErrorBody =>
      'آپ کا لکھا ہوا کچھ ضائع نہیں ہوا۔ تھوڑی دیر بعد دوبارہ کوشش کریں۔';

  @override
  String get ritualRetry => 'دوبارہ کوشش کریں';

  @override
  String get ritualExplainerStart => 'شروع کریں';

  @override
  String get ritualDoneBody => 'مکمل۔ یہ آپ نے لکھا تھا۔';

  @override
  String get ritualEdit => 'جوابات میں ترمیم';

  @override
  String get ritualNothingYet => 'ابھی کچھ نہیں لکھا۔';

  @override
  String ritualMore(int count) {
    return 'اور $count مزید';
  }

  @override
  String ritualTasksGone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کام اب موجود نہیں',
      one: '1 کام اب موجود نہیں',
    );
    return '$_temp0';
  }

  @override
  String get ritualSelectAll => 'سب منتخب کریں';

  @override
  String get ritualMorningTitle => 'صبح کا معمول';

  @override
  String get ritualMorningSubtitle => 'نیت باندھیں۔ رفتار بنائیں۔';

  @override
  String get ritualMorningExplainer =>
      'دن کی مختصر منصوبہ بندی چار مراحل میں: کل کو پلٹ کر دیکھیں، تین سب سے اہم چیزیں چنیں، نیت کریں، اور شروع کریں۔ آپ کے جوابات ساتھ ساتھ محفوظ ہوتے ہیں، اس لیے آپ چھوڑ کر واپس آ سکتے ہیں۔';

  @override
  String get ritualMorningFinish => 'میرا دن شروع کریں';

  @override
  String get ritualMorningStep1 => 'کل';

  @override
  String get ritualMorningStep1Hint => 'کیا ہوا اور کیا رہ گیا۔';

  @override
  String get ritualMorningStep2 => 'اہم 3';

  @override
  String get ritualMorningStep2Hint => 'آج سب سے اہم کیا ہے؟';

  @override
  String get ritualMorningStep3 => 'نیت';

  @override
  String get ritualMorningStep3Hint => 'آپ آج کیسے پیش آنا چاہتے ہیں؟';

  @override
  String get ritualMorningStep4 => 'آغاز';

  @override
  String get ritualMorningStep4Hint => 'ایک نظر ڈالیں اور دن شروع کریں۔';

  @override
  String get ritualYesterdayEmpty => 'کل نہ کچھ مکمل ہوا اور نہ کچھ کھلا رہا۔';

  @override
  String ritualYesterdayDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کام مکمل ہوئے',
      one: '1 کام مکمل ہوا',
    );
    return '$_temp0';
  }

  @override
  String ritualYesterdayOpen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کام کھلے رہ گئے',
      one: '1 کام کھلا رہ گیا',
    );
    return '$_temp0';
  }

  @override
  String get ritualYesterdayNoteLabel => 'کل کے بارے میں ایک سطر';

  @override
  String get ritualYesterdayNoteHint =>
      'اختیاری۔ کوئی بات جو آج ساتھ لے جانے کے لائق ہو۔';

  @override
  String get ritualTopEmpty => 'ابھی کوئی کام نہیں چنا۔';

  @override
  String get ritualTopPick => 'کام چنیں';

  @override
  String get ritualTopNoCandidates =>
      'آج یا اس سے پہلے کی تاریخ والا کوئی کھلا کام نہیں۔ اس کی جگہ لکھیں کہ سب سے اہم کیا ہے۔';

  @override
  String ritualTopRemove(String title) {
    return 'اہم 3 سے ہٹائیں: ⁨$title⁩';
  }

  @override
  String get ritualTypedTopLabel => 'آج سب سے اہم کیا ہے';

  @override
  String get ritualTypedTopHint => 'تین تک چیزیں لکھیں۔';

  @override
  String get ritualIntentionLabel => 'دن کی نیت';

  @override
  String get ritualIntentionHint => 'آج میں...';

  @override
  String get ritualMorningSummaryTasks => 'آج کے اہم 3';

  @override
  String get ritualMorningSummaryTyped => 'فہرست میں یہ بھی';

  @override
  String get ritualMorningSummaryIntention => 'نیت';

  @override
  String get ritualMorningSummaryYesterday => 'کل کے بارے میں';

  @override
  String get ritualEveningTitle => 'شام کا معمول';

  @override
  String get ritualEveningSubtitle => 'دن کو وضاحت کے ساتھ ختم کریں۔';

  @override
  String get ritualEveningExplainer =>
      'چار مراحل میں مختصر جائزہ: بتائیں کیا اچھا رہا، طے کریں کہ نامکمل چیزوں کا کیا کرنا ہے، غور کریں، اور ختم کریں۔ آپ کے جوابات ساتھ ساتھ محفوظ ہوتے ہیں، اس لیے آپ چھوڑ کر واپس آ سکتے ہیں۔';

  @override
  String get ritualEveningFinish => 'دن ختم کریں';

  @override
  String get ritualEveningStep1 => 'کامیابیاں';

  @override
  String get ritualEveningStep1Hint => 'آج کیا اچھا رہا؟';

  @override
  String get ritualEveningStep2 => 'نامکمل';

  @override
  String get ritualEveningStep2Hint => 'سچ بتائیں اور طے کریں کہ آگے کیا ہوگا۔';

  @override
  String get ritualEveningStep3 => 'غور و فکر';

  @override
  String get ritualEveningStep3Hint => 'آج آپ نے کیا سیکھا؟';

  @override
  String get ritualEveningStep4 => 'مکمل';

  @override
  String get ritualEveningStep4Hint => 'ایک نظر ڈالیں اور دن بند کریں۔';

  @override
  String get ritualWinsEmpty => 'آج کوئی کام مکمل نہیں ہوا۔';

  @override
  String ritualWinsDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'آج $count کام مکمل ہوئے',
      one: 'آج 1 کام مکمل ہوا',
    );
    return '$_temp0';
  }

  @override
  String get ritualWinsLabel => 'آپ کی اپنی کامیابیاں';

  @override
  String get ritualWinsHint => 'اختیاری۔ جو بھی اچھا رہا، کام ہوا ہو یا نہیں۔';

  @override
  String get ritualUnfinishedEmpty => 'آج کے لیے کچھ کھلا نہیں رہا۔';

  @override
  String ritualMoveAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کام کل پر منتقل کریں',
      one: '1 کام کل پر منتقل کریں',
      zero: 'کل پر منتقل کریں',
    );
    return '$_temp0';
  }

  @override
  String get ritualMoveDisabled => 'پہلے کم از کم ایک کام چنیں۔';

  @override
  String ritualMovedToast(int count, DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کام $dateString پر منتقل ہو گئے۔',
      one: '1 کام $dateString پر منتقل ہو گیا۔',
    );
    return '$_temp0';
  }

  @override
  String ritualMovedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کام کل پر منتقل ہوئے',
      one: '1 کام کل پر منتقل ہوا',
    );
    return '$_temp0';
  }

  @override
  String get ritualLeftOverLabel => 'اور کچھ بچا ہو تو';

  @override
  String get ritualLeftOverHint => 'اختیاری۔ کل کے لیے ایک نوٹ۔';

  @override
  String get ritualReflectionLabel => 'دن پر غور و فکر';

  @override
  String get ritualReflectionHint => 'جتنا چاہیں لکھیں، کم یا زیادہ۔';

  @override
  String get ritualEveningSummaryMoved => 'کل پر منتقل';

  @override
  String get ritualEveningSummaryWins => 'کامیابیاں';

  @override
  String get ritualEveningSummaryLeftOver => 'بچا ہوا';

  @override
  String get ritualEveningSummaryReflection => 'غور و فکر';

  @override
  String get ritualWeeklyTitle => 'ہفتہ وار معمول';

  @override
  String get ritualWeeklySubtitle => 'ذرا دور سے دیکھیں۔ دوبارہ ترتیب دیں۔';

  @override
  String get ritualWeeklyExplainer =>
      'ہفتہ وار جائزہ پانچ مراحل میں: دیکھیں ہفتہ کیسا گزرا، جو رہ گیا اسے نمٹائیں، غور کریں، اگلے ہفتے کی ترجیحات چنیں، اور ختم کریں۔ یہ وہی جائزہ ہے جو ہفتہ وار جائزے کی اسکرین پر ہے، اس لیے آپ اسے وہاں بھی جاری رکھ سکتے ہیں۔';

  @override
  String get ritualWeeklyFinish => 'جائزہ ختم کریں';

  @override
  String get ritualWeeklyStep1 => 'خلاصہ';

  @override
  String get ritualWeeklyStep1Hint => 'ہفتہ کیسا گزرا۔';

  @override
  String get ritualWeeklyStep2 => 'باقی کام';

  @override
  String get ritualWeeklyStep2Hint => 'کیا رہ گیا اور کیا آگے بڑھانا ہے۔';

  @override
  String get ritualWeeklyStep3 => 'غور';

  @override
  String get ritualWeeklyStep3Hint => 'آپ نے کیا کیا اور کیا سیکھا۔';

  @override
  String get ritualWeeklyStep4 => 'ترجیحات';

  @override
  String get ritualWeeklyStep4Hint =>
      'اگلے ہفتے سب سے اہم کیا ہے، اور آپ کے اہداف۔';

  @override
  String get ritualWeeklyStep5 => 'مکمل';

  @override
  String get ritualWeeklyStep5Hint => 'ایک نظر ڈالیں اور جائزہ مکمل کریں۔';

  @override
  String get ritualWeeklyDoneBody => 'اس ہفتے کا جائزہ مکمل ہے۔';

  @override
  String get ritualWeeklyCarried => 'آگے بڑھائے گئے';

  @override
  String ritualWeeklyCarriedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کام اگلے ہفتے میں آگے بڑھائے گئے',
      one: '1 کام اگلے ہفتے میں آگے بڑھایا گیا',
    );
    return '$_temp0';
  }

  @override
  String get ritualTodayTitle => 'معمولات';

  @override
  String get ritualTodayMorning => 'صبح کا معمول شروع کریں';

  @override
  String get ritualTodayMorningResume => 'صبح کا معمول جاری کریں';

  @override
  String get ritualTodayMorningDone => 'صبح کا معمول مکمل';

  @override
  String get ritualTodayEvening => 'شام کا معمول شروع کریں';

  @override
  String get ritualTodayEveningResume => 'شام کا معمول جاری کریں';

  @override
  String get ritualTodayEveningDone => 'شام کا معمول مکمل';

  @override
  String get ritualTodayWeekly => 'ہفتہ وار جائزہ';

  @override
  String get ritualTodayWeeklyResume => 'ہفتہ وار جائزہ جاری کریں';

  @override
  String get ritualTodayWeeklyDone => 'ہفتہ وار جائزہ مکمل';

  @override
  String get fgsChannelName => 'توجہ کا سیشن';

  @override
  String get fgsChannelDescription =>
      'TaskFlow کے پس منظر میں ہونے پر چلتا ہوا توجہ کا ٹائمر دکھاتا ہے۔';

  @override
  String get fgsBodyFree => 'آزاد سیشن';

  @override
  String fgsTitlePaused(String phase) {
    return '⁨$phase⁩، رکا ہوا';
  }

  @override
  String fgsBodyPaused(String time) {
    return '⁨$time⁩ باقی';
  }

  @override
  String get fgsEnd => 'سیشن ختم کریں';

  @override
  String get notesTitle => 'نوٹس';

  @override
  String get notesNew => 'نیا نوٹ';

  @override
  String get notesReadingLink => 'پڑھنے کی فہرست';

  @override
  String notesCountTotal(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count نوٹس',
      one: '1 نوٹ',
    );
    return '$_temp0';
  }

  @override
  String get notesRetry => 'دوبارہ کوشش کریں';

  @override
  String get notesUntitled => 'بلا عنوان نوٹ';

  @override
  String get notesNoExcerpt => 'ابھی کوئی متن نہیں';

  @override
  String get notesSearchHint => 'نوٹس تلاش کریں';

  @override
  String get notesSearchLabel => 'عنوان اور متن سے نوٹس تلاش کریں';

  @override
  String get notesSearchClear => 'تلاش صاف کریں';

  @override
  String get notesTagFilterLabel => 'ٹیگ کے مطابق چھانٹیں';

  @override
  String get notesTagAll => 'تمام ٹیگ';

  @override
  String get notesSortLabel => 'نوٹس کی ترتیب';

  @override
  String get notesSortUpdated => 'آخری ترمیم';

  @override
  String get notesSortCreated => 'بنانے کی تاریخ';

  @override
  String get notesSortTitle => 'عنوان';

  @override
  String get notesLayoutGrid => 'کارڈ کی صورت میں دکھائیں';

  @override
  String get notesLayoutList => 'فہرست کی صورت میں دکھائیں';

  @override
  String get notesPlaceAll => 'تمام نوٹس';

  @override
  String get notesPlacePinned => 'پن کیے ہوئے';

  @override
  String get notesPlaceUnfiled => 'کوئی فولڈر نہیں';

  @override
  String get notesFoldersTitle => 'فولڈر';

  @override
  String get notesFoldersResize => 'فولڈر کے پینل کا سائز بدلیں';

  @override
  String get notesFoldersEmpty =>
      'ابھی کوئی فولڈر نہیں۔ جب تک آپ فولڈر نہ بنائیں نوٹس اوپری سطح پر رہتے ہیں۔';

  @override
  String get notesFoldersLoadError => 'فولڈر لوڈ نہیں ہو سکے۔';

  @override
  String get notesFolderNew => 'نیا فولڈر';

  @override
  String get notesFolderNewSub => 'نیا ذیلی فولڈر';

  @override
  String get notesFolderRename => 'نام یا رنگ بدلیں';

  @override
  String get notesFolderMove => 'فولڈر منتقل کریں';

  @override
  String get notesFolderMoveUp => 'اوپر کریں';

  @override
  String get notesFolderMoveDown => 'نیچے کریں';

  @override
  String get notesFolderDelete => 'فولڈر حذف کریں';

  @override
  String get notesFolderTopLevel => 'اوپری سطح';

  @override
  String get notesFolderCollapseAll => 'تمام فولڈر سمیٹیں';

  @override
  String get notesFolderExpandAll => 'تمام فولڈر کھولیں';

  @override
  String notesFolderExpand(String name) {
    return '⁨$name⁩ کھولیں';
  }

  @override
  String notesFolderCollapse(String name) {
    return '⁨$name⁩ سمیٹیں';
  }

  @override
  String notesFolderMenuLabel(String name) {
    return 'فولڈر ⁨$name⁩ کے اعمال';
  }

  @override
  String notesFolderCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count نوٹس',
      one: '1 نوٹ',
    );
    return '$_temp0';
  }

  @override
  String get notesFolderCycle =>
      'فولڈر اپنے اندر یا اپنے کسی ذیلی فولڈر کے اندر نہیں جا سکتا۔';

  @override
  String get notesFolderFormTitleNew => 'نیا فولڈر';

  @override
  String get notesFolderFormTitleEdit => 'فولڈر میں ترمیم';

  @override
  String notesFolderFormInside(String name) {
    return '⁨$name⁩ کے اندر';
  }

  @override
  String get notesFolderNameField => 'فولڈر کا نام';

  @override
  String get notesFolderNameRequired => 'فولڈر کا نام لکھیں۔';

  @override
  String notesFolderNameTooLong(int max) {
    return 'نام زیادہ سے زیادہ $max حروف کا رکھیں۔';
  }

  @override
  String get notesFolderColourField => 'رنگ';

  @override
  String get notesFolderCreate => 'فولڈر بنائیں';

  @override
  String get notesFormCancel => 'منسوخ کریں';

  @override
  String get notesFormSave => 'محفوظ کریں';

  @override
  String notesFolderDeleteTitle(String name) {
    return 'فولڈر ⁨$name⁩ حذف کریں؟';
  }

  @override
  String get notesFolderDeleteBody =>
      'صرف فولڈر حذف ہوگا۔ اس کے نوٹس اوپری سطح پر چلے جائیں گے اور ذیلی فولڈر ایک سطح اوپر آ جائیں گے۔ کوئی نوٹ حذف نہیں ہوتا۔';

  @override
  String get notesFolderDeleteNotesMoved => 'اوپری سطح پر منتقل ہونے والے نوٹس';

  @override
  String get notesFolderDeleteFoldersMoved =>
      'ایک سطح اوپر آنے والے ذیلی فولڈر';

  @override
  String get notesFolderDeleteConfirm => 'فولڈر حذف کریں';

  @override
  String get notesFolderDeleteKeep => 'فولڈر رکھیں';

  @override
  String notesFolderDeletedToast(String name) {
    return 'فولڈر ⁨$name⁩ حذف ہو گیا۔ اس کے نوٹس اوپری سطح پر ہیں۔';
  }

  @override
  String get notesPickerSearch => 'فولڈر تلاش کریں';

  @override
  String get notesPickerSearchLabel => 'نام سے فولڈر تلاش کریں';

  @override
  String get notesPickerNoResults => 'اس نام کا کوئی فولڈر نہیں۔';

  @override
  String get notesPickerEmpty => 'ابھی کوئی فولڈر نہیں۔';

  @override
  String get notesPickerDone => 'مکمل';

  @override
  String notesRowEdited(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'ترمیم $dateString';
  }

  @override
  String notesRowWords(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count الفاظ',
      one: '1 لفظ',
    );
    return '$_temp0';
  }

  @override
  String notesRowLinkedTasks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count جڑے ہوئے کام',
      one: '1 جڑا ہوا کام',
    );
    return '$_temp0';
  }

  @override
  String notesRowMoreTags(int count) {
    return '+$count';
  }

  @override
  String get notesPinnedMark => 'پن کیا ہوا';

  @override
  String notesMenuLabel(String name) {
    return '⁨$name⁩ کے اعمال';
  }

  @override
  String get notesActionOpen => 'کھولیں';

  @override
  String get notesActionPin => 'پن کریں';

  @override
  String get notesActionUnpin => 'پن ہٹائیں';

  @override
  String get notesActionDuplicate => 'نقل بنائیں';

  @override
  String get notesActionMove => 'فولڈر میں منتقل کریں';

  @override
  String get notesActionDelete => 'حذف کریں';

  @override
  String notesDuplicateTitle(String title) {
    return '⁨$title⁩ (نقل)';
  }

  @override
  String notesMovedToast(String folder) {
    return '⁨$folder⁩ میں منتقل ہو گیا۔';
  }

  @override
  String notesDeleteTitle(String title) {
    return '⁨$title⁩ حذف کریں؟';
  }

  @override
  String get notesDeleteBody =>
      'نوٹ اپنے محفوظ شدہ ورژن، ٹیگ اور کاموں کے رابطوں سمیت آپ کے نوٹس سے نکل جاتا ہے۔ آپ فوراً بعد اسے واپس کر سکتے ہیں۔';

  @override
  String get notesDeleteVersions => 'محفوظ شدہ ورژن';

  @override
  String get notesDeleteConfirm => 'نوٹ حذف کریں';

  @override
  String get notesDeleteKeep => 'نوٹ رکھیں';

  @override
  String get notesDeletedToast => 'نوٹ حذف ہو گیا۔';

  @override
  String get notesEmptyTitle => 'ابھی کوئی نوٹ نہیں';

  @override
  String get notesEmptyBody =>
      'نوٹس لمبی تحریر کے لیے ہیں: میٹنگ کے نوٹس، منصوبے، یاد رکھنے کی باتیں۔ ہر نوٹ اپنا محفوظ شدہ ریکارڈ رکھتا ہے۔';

  @override
  String get notesEmptyAction => 'اپنا پہلا نوٹ لکھیں';

  @override
  String get notesEmptyPlaceTitle => 'یہاں ابھی کچھ نہیں';

  @override
  String get notesEmptyPlaceBody =>
      'آپ کے نوٹس ہیں، مگر اس جگہ میں کوئی نہیں۔ کسی نوٹ کو اس کے مینو سے یہاں لائیں، یا نیا شروع کریں۔';

  @override
  String get notesEmptyPlaceAction => 'یہاں نیا نوٹ';

  @override
  String get notesEmptyPinnedTitle => 'کوئی پن کیا ہوا نوٹ نہیں';

  @override
  String get notesEmptyPinnedBody =>
      'نوٹ کو فہرست میں سب سے اوپر رکھنے کے لیے اس کے مینو سے پن کریں۔';

  @override
  String get notesNoResultsTitle => 'کوئی نوٹ میل نہیں کھاتا';

  @override
  String notesNoResultsQuery(String query) {
    return 'یہاں ⁨$query⁩ سے کچھ میل نہیں کھاتا۔';
  }

  @override
  String get notesNoResultsTag => 'یہاں کسی نوٹ پر وہ ٹیگ نہیں۔';

  @override
  String notesNoResultsTotal(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'فلٹر نے $count نوٹس چھپا رکھے ہیں',
      one: 'فلٹر نے 1 نوٹ چھپا رکھا ہے',
    );
    return '$_temp0';
  }

  @override
  String get notesClearFilters => 'تلاش اور ٹیگ صاف کریں';

  @override
  String get notesLoadErrorTitle => 'نوٹس لوڈ نہیں ہو سکے';

  @override
  String get notesLoadError => 'آپ کے نوٹس لوڈ نہیں ہوئے۔ کچھ ضائع نہیں ہوا۔';

  @override
  String get notesPaneEmpty => 'یہاں پڑھنے کے لیے کوئی نوٹ چنیں۔';

  @override
  String get notesPaneGone => 'یہ نوٹ اب موجود نہیں۔';

  @override
  String get neditTitleLabel => 'نوٹ کا عنوان';

  @override
  String get neditTitleHint => 'عنوان';

  @override
  String get neditBodyLabel => 'نوٹ کا متن';

  @override
  String get neditBodyHint => 'لکھنا شروع کریں';

  @override
  String get neditLoadErrorTitle => 'یہ نوٹ نہیں کھل سکا';

  @override
  String get neditLoadError => 'یہ نوٹ لوڈ نہیں ہوا۔ کچھ نہیں بدلا۔';

  @override
  String get neditChipSaving => 'محفوظ ہو رہا ہے';

  @override
  String get neditChipDirty => 'غیر محفوظ تبدیلیاں';

  @override
  String get neditChipSaved => 'محفوظ';

  @override
  String neditChipSavedAt(DateTime time) {
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return '$timeString پر محفوظ';
  }

  @override
  String get neditChipFailed => 'محفوظ نہیں ہوا۔ دوبارہ کوشش کریں';

  @override
  String get neditSaveFailed =>
      'آپ کی تازہ ترین تبدیلیاں محفوظ نہیں ہو سکیں۔ آپ کا متن یہیں ہے اور کچھ ضائع نہیں ہوا۔';

  @override
  String get neditSaveRejected =>
      'یہ نوٹ اب محفوظ نہیں ہو سکتا۔ آپ کا متن یہیں ہے؛ جانے سے پہلے اسے کاپی کر لیں۔';

  @override
  String get neditRetry => 'دوبارہ کوشش کریں';

  @override
  String get neditDeletedElsewhere =>
      'یہ نوٹ کسی دوسرے آلے پر حذف ہو گیا۔ آپ کا متن یہیں ہے۔';

  @override
  String get neditConflict =>
      'کسی دوسرے آلے نے اسی وقت یہ نوٹ بدل دیا۔ اس کا متن الگ رکھ لیا گیا ہے اور بحال ہو سکتا ہے۔';

  @override
  String get neditConflictOpen => 'محفوظ شدہ ورژن دیکھیں';

  @override
  String get neditLeaveTitle => 'یہ نوٹ محفوظ نہیں ہے';

  @override
  String get neditLeaveMessage =>
      'تازہ ترین تبدیلیاں محفوظ نہیں ہو سکیں۔ ابھی گئے تو وہ ضائع ہو جائیں گی، یا دوبارہ محفوظ کرنے کی کوشش کریں۔';

  @override
  String get neditLeaveDiscard => 'بغیر محفوظ کیے جائیں';

  @override
  String get neditToolbar => 'فارمیٹنگ';

  @override
  String get neditBold => 'موٹا';

  @override
  String get neditItalic => 'ترچھا';

  @override
  String get neditHeading1 => 'بڑی سرخی';

  @override
  String get neditHeading2 => 'چھوٹی سرخی';

  @override
  String get neditBullets => 'نقطوں والی فہرست';

  @override
  String get neditNumbers => 'نمبروں والی فہرست';

  @override
  String get neditChecklist => 'چیک لسٹ';

  @override
  String get neditQuote => 'اقتباس';

  @override
  String get neditCode => 'کوڈ بلاک';

  @override
  String get neditDivider => 'لکیر';

  @override
  String get neditLink => 'لنک';

  @override
  String get neditInsertNote => 'نوٹ جوڑیں';

  @override
  String get neditInsertTask => 'کام جوڑیں';

  @override
  String get neditUndo => 'لکھا ہوا واپس کریں';

  @override
  String get neditRedo => 'لکھا ہوا دوبارہ کریں';

  @override
  String get neditLinkTitle => 'لنک شامل کریں';

  @override
  String get neditLinkField => 'ویب پتہ';

  @override
  String get neditLinkApply => 'لنک لگائیں';

  @override
  String get neditLinkRemove => 'لنک ہٹائیں';

  @override
  String get neditPickerTitleNote => 'نوٹ جوڑیں';

  @override
  String get neditPickerTitleTask => 'کام جوڑیں';

  @override
  String get neditPickerSearch => 'عنوان سے تلاش کریں';

  @override
  String get neditPickerNone => 'کچھ نہیں ملا۔';

  @override
  String get neditPickerTypeTask => 'کام ڈھونڈنے کے لیے لکھیں۔';

  @override
  String get neditPickerError =>
      'فہرست لوڈ نہیں ہو سکی۔ تھوڑی دیر بعد دوبارہ کوشش کریں۔';

  @override
  String neditCardNote(String title) {
    return 'نوٹ: ⁨$title⁩';
  }

  @override
  String neditCardTask(String title) {
    return 'کام: ⁨$title⁩';
  }

  @override
  String get neditCardMissingNote => 'ایسا نوٹ جو اب موجود نہیں';

  @override
  String get neditCardMissingTask => 'ایسا کام جو اب موجود نہیں';

  @override
  String get neditAddTag => 'ٹیگ لگائیں';

  @override
  String neditRemoveTag(String name) {
    return 'ٹیگ ⁨$name⁩ ہٹائیں';
  }

  @override
  String get neditMenu => 'نوٹ کے اعمال';

  @override
  String get neditSaveVersion => 'ابھی ایک ورژن محفوظ کریں';

  @override
  String get neditVersionSaved => 'ورژن محفوظ ہو گیا۔';

  @override
  String get neditHistory => 'ورژن کا ریکارڈ';

  @override
  String get neditRelatedTitle => 'متعلقہ';

  @override
  String get neditRelatedResize => 'متعلقہ پینل کا سائز بدلیں';

  @override
  String get neditRelatedErrorTitle => 'متعلقہ چیزیں لوڈ نہیں ہو سکیں';

  @override
  String get neditRelatedError => 'یہ نوٹ جن سے جڑا ہے وہ لوڈ نہیں ہوئے۔';

  @override
  String get neditRelatedEmpty =>
      'اس نوٹ سے ابھی کچھ نہیں جڑا۔ ٹول بار سے کوئی نوٹ یا کام جوڑیں۔';

  @override
  String get neditBacklinks => 'جہاں ذکر ہے';

  @override
  String get neditOutgoing => 'جن سے جڑا ہے';

  @override
  String get neditLinkedTasks => 'جڑے ہوئے کام';

  @override
  String get neditBack => 'نوٹس پر واپس';

  @override
  String get nverTitle => 'ورژن کا ریکارڈ';

  @override
  String get nverResize => 'ورژن کے ریکارڈ کے پینل کا سائز بدلیں';

  @override
  String get nverErrorTitle => 'ورژن لوڈ نہیں ہو سکے';

  @override
  String get nverError => 'محفوظ شدہ ورژن لوڈ نہیں ہوئے۔ کچھ نہیں بدلا۔';

  @override
  String get nverEmptyTitle => 'ابھی کوئی محفوظ شدہ ورژن نہیں';

  @override
  String get nverEmptyBody =>
      'ورژن لکھتے وقت، آپ کے کہنے پر، اور بحالی سے پہلے محفوظ ہوتا ہے۔';

  @override
  String nverWhen(DateTime date, DateTime time) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return '$dateString، $timeString';
  }

  @override
  String get nverReasonAutosave => 'لکھتے وقت محفوظ ہوا';

  @override
  String get nverReasonManual => 'آپ نے محفوظ کیا';

  @override
  String get nverReasonPreRestore => 'بحالی سے پہلے رکھا گیا';

  @override
  String get nverReasonConflict => 'دوسرے آلے سے';

  @override
  String get nverReasonPending => 'دوسرے آلے سے، ابھی رکھا نہیں گیا';

  @override
  String get nverRestoreTitle => 'یہ ورژن بحال کریں؟';

  @override
  String get nverRestoreBody =>
      'نوٹ اسی متن پر واپس چلا جائے گا۔ اس وقت جو لکھا ہے وہ پہلے ایک ورژن کے طور پر محفوظ ہو گا، تاکہ آپ اس پر لوٹ سکیں۔';

  @override
  String get nverRestoreConfirm => 'ورژن بحال کریں';

  @override
  String get nverRestoreKeep => 'منسوخ کریں';

  @override
  String get nverRestoredToast => 'ورژن بحال ہو گیا۔ پچھلا متن ریکارڈ میں ہے۔';

  @override
  String get nverKeepAsVersion => 'ورژن کے طور پر رکھیں';

  @override
  String get nverRestore => 'بحال کریں';

  @override
  String get nverDelete => 'ورژن حذف کریں';

  @override
  String get nverDeletedToast => 'ورژن حذف ہو گیا۔';

  @override
  String get nverBack => 'فہرست پر واپس';

  @override
  String get nverCompareWith => 'اس سے موازنہ کریں';

  @override
  String get nverVsCurrent => 'موجودہ نوٹ';

  @override
  String get nverChanges => 'تبدیلیاں';

  @override
  String get nverNoBase => 'موازنے کے لیے کچھ نہیں۔';

  @override
  String get nverSame => 'کوئی فرق نہیں۔';

  @override
  String get nverText => 'اس ورژن کا متن';

  @override
  String get nverAdded => 'شامل';

  @override
  String get nverRemoved => 'ہٹایا گیا';

  @override
  String get readingTitle => 'پڑھنے کی فہرست';

  @override
  String get readingNew => 'چیز شامل کریں';

  @override
  String get readingQueueUnavailable => 'کل تعداد نہیں پڑھی جا سکی۔';

  @override
  String readingQueueOpen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'پڑھنے کے لیے $count چیزیں',
      one: 'پڑھنے کے لیے 1 چیز',
      zero: 'پڑھنے کو کچھ باقی نہیں',
    );
    return '$_temp0';
  }

  @override
  String readingQueueTime(String time) {
    return 'تقریباً ⁨$time⁩';
  }

  @override
  String readingQueueUnestimated(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کا اندازہ نہیں',
      one: '1 کا اندازہ نہیں',
    );
    return '$_temp0';
  }

  @override
  String readingMinutes(int count) {
    return '$count منٹ';
  }

  @override
  String readingHours(int count) {
    return '$count گھنٹے';
  }

  @override
  String readingHoursMinutes(int hours, int minutes) {
    return '$hours گھنٹے $minutes منٹ';
  }

  @override
  String get readingStatusToRead => 'پڑھنا ہے';

  @override
  String get readingStatusReading => 'پڑھ رہا ہوں';

  @override
  String get readingStatusRead => 'پڑھ لیا';

  @override
  String get readingStatusAbandoned => 'چھوڑ دیا';

  @override
  String get readingFilterAll => 'تمام چیزیں';

  @override
  String readingFilterStatus(String status, int count) {
    return '⁨$status⁩ $count';
  }

  @override
  String get readingFilterPriority => 'ترجیح کے مطابق چھانٹیں';

  @override
  String get readingPriorityAny => 'کوئی بھی ترجیح';

  @override
  String get readingFilterTag => 'ٹیگ کے مطابق چھانٹیں';

  @override
  String get readingSortLabel => 'چیزوں کی ترتیب';

  @override
  String get readingSortAdded => 'شامل کرنے کی تاریخ';

  @override
  String get readingSortTitle => 'عنوان';

  @override
  String get readingSortPriority => 'ترجیح';

  @override
  String get readingSortEstimate => 'پڑھنے کا وقت';

  @override
  String readingRated(int stars) {
    return '5 میں سے $stars درجہ';
  }

  @override
  String readingOpenLink(String title) {
    return '⁨$title⁩ کا لنک کھولیں';
  }

  @override
  String readingMenuLabel(String title) {
    return '⁨$title⁩ کے اعمال';
  }

  @override
  String get readingSwipeRead => 'پڑھا ہوا نشان زد کریں';

  @override
  String get readingSwipeDrop => 'چھوڑ دیں';

  @override
  String get readingActionEdit => 'ترمیم کریں';

  @override
  String get readingActionRead => 'پڑھا ہوا نشان زد کریں';

  @override
  String readingActionMoveTo(String status) {
    return '⁨$status⁩ میں منتقل کریں';
  }

  @override
  String get readingActionConvert => 'کام بنائیں';

  @override
  String get readingActionOpenTask => 'کام کھولیں';

  @override
  String get readingActionDelete => 'حذف کریں';

  @override
  String readingMovedToast(String status) {
    return '⁨$status⁩ میں منتقل ہو گیا۔';
  }

  @override
  String readingConvertedToast(String title) {
    return '⁨$title⁩ سے کام بن گیا۔';
  }

  @override
  String get readingConvertedAlready => 'اس چیز کا کام پہلے سے موجود ہے۔';

  @override
  String get readingOpenTask => 'کام کھولیں';

  @override
  String get readingDeletedToast => 'چیز حذف ہو گئی۔';

  @override
  String get readingLinkFailed => 'لنک نہیں کھل سکا۔';

  @override
  String readingRateTitle(String title) {
    return '⁨$title⁩ مکمل ہوا';
  }

  @override
  String get readingRateBody => 'چاہیں تو درجہ دیں۔ آپ اسے چھوڑ بھی سکتے ہیں۔';

  @override
  String get readingRateLabel => 'درجہ';

  @override
  String get readingRateNone => 'کوئی درجہ نہیں';

  @override
  String readingRateStars(int stars) {
    return '$stars';
  }

  @override
  String get readingRateSave => 'پڑھا ہوا نشان زد کریں';

  @override
  String get readingFormTitleNew => 'چیز شامل کریں';

  @override
  String get readingFormTitleEdit => 'چیز میں ترمیم';

  @override
  String get readingFormTitle => 'عنوان';

  @override
  String get readingFormTitleRequired => 'چیز کا عنوان لکھیں۔';

  @override
  String readingFormTitleTooLong(int max) {
    return 'عنوان زیادہ سے زیادہ $max حروف کا رکھیں۔';
  }

  @override
  String get readingFormUrl => 'لنک';

  @override
  String get readingFormOptional => 'اختیاری';

  @override
  String get readingFormEstimate => 'پڑھنے کے منٹ';

  @override
  String get readingFormEstimateInvalid =>
      'منٹ کی پوری تعداد لکھیں، یا خالی چھوڑ دیں۔';

  @override
  String get readingFormPriority => 'ترجیح';

  @override
  String get readingFormPriorityNone => 'کوئی ترجیح نہیں';

  @override
  String get readingFormNotes => 'نوٹس';

  @override
  String get readingFormAdd => 'چیز شامل کریں';

  @override
  String get readingUrlMissingScheme =>
      'اس لنک کے آگے https:// نہیں ہے۔ یہ جیسا لکھا ہے ویسا ہی محفوظ ہوگا۔';

  @override
  String get readingUrlUnsupported =>
      'اس قسم کا لنک یہاں سے نہیں کھل سکتا۔ یہ جیسا لکھا ہے ویسا ہی محفوظ ہوگا۔';

  @override
  String get readingUrlInvalid =>
      'یہ ویب پتے جیسا نہیں لگتا۔ یہ جیسا لکھا ہے ویسا ہی محفوظ ہوگا۔';

  @override
  String get readingUrlFix => 'https:// لگائیں';

  @override
  String get readingEmptyTitle => 'ابھی پڑھنے کو کچھ نہیں';

  @override
  String get readingEmptyBody =>
      'مضامین، لنک اور کتابیں یہاں رکھیں، پھر چنیں کہ اگلا کیا پڑھنا ہے۔';

  @override
  String get readingEmptyAction => 'اپنی پہلی چیز شامل کریں';

  @override
  String get readingNoResultsTitle => 'کوئی چیز میل نہیں کھاتی';

  @override
  String get readingNoResultsBody =>
      'کوئی چیز آپ کے چنے ہوئے فلٹر پر پوری نہیں اترتی۔';

  @override
  String readingNoResultsTotal(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'فلٹر نے $count چیزیں چھپا رکھی ہیں',
      one: 'فلٹر نے 1 چیز چھپا رکھی ہے',
    );
    return '$_temp0';
  }

  @override
  String get readingClearFilters => 'فلٹر صاف کریں';

  @override
  String get readingLoadErrorTitle => 'پڑھنے کی فہرست لوڈ نہیں ہو سکی';

  @override
  String get readingLoadError =>
      'آپ کی پڑھنے کی فہرست لوڈ نہیں ہوئی۔ کچھ ضائع نہیں ہوا۔';

  @override
  String get templatesTitle => 'سانچے';

  @override
  String get templatesNewTask => 'کام کا نیا سانچہ';

  @override
  String get templatesNewProject => 'منصوبے کا نیا سانچہ';

  @override
  String get templatesKindLabel => 'سانچے کی قسم';

  @override
  String get templatesKindTask => 'کام کے سانچے';

  @override
  String get templatesKindProject => 'منصوبے کے سانچے';

  @override
  String get templatesBuiltIn => 'پہلے سے موجود';

  @override
  String get templatesCustom => 'آپ کے سانچے';

  @override
  String get templatesBuiltInErrorTitle =>
      'پہلے سے موجود سانچے تیار نہیں ہو سکے';

  @override
  String get templatesBuiltInError => 'آپ کے اپنے سانچے متاثر نہیں ہوئے۔';

  @override
  String get templatesLoadErrorTitle => 'سانچے لوڈ نہیں ہو سکے';

  @override
  String get templatesLoadError =>
      'آپ کے سانچے لوڈ نہیں ہوئے۔ کچھ ضائع نہیں ہوا۔';

  @override
  String get templatesCustomEmptyTask =>
      'آپ نے ابھی تک کام کا کوئی سانچہ نہیں بنایا۔ کوئی پہلے سے موجود سانچہ نقل کریں، یا نیا شروع کریں۔';

  @override
  String get templatesCustomEmptyProject =>
      'آپ نے ابھی تک منصوبے کا کوئی سانچہ نہیں بنایا۔ کوئی پہلے سے موجود سانچہ نقل کریں، یا نیا شروع کریں۔';

  @override
  String templatesCountTask(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کام',
      one: '1 کام',
    );
    return '$_temp0';
  }

  @override
  String templatesCountProject(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count سنگ میل اور کام',
      one: '1 سنگ میل یا کام',
    );
    return '$_temp0';
  }

  @override
  String templatesMenuLabel(String name) {
    return '⁨$name⁩ کے اعمال';
  }

  @override
  String get templatesUse => 'سانچہ استعمال کریں';

  @override
  String get templatesDuplicate => 'نقل بنائیں';

  @override
  String get templatesEdit => 'ترمیم کریں';

  @override
  String get templatesDelete => 'حذف کریں';

  @override
  String get templatesShowItems => 'دکھائیں کہ یہ کیا بناتا ہے';

  @override
  String get templatesHideItems => 'فہرست چھپائیں';

  @override
  String get templatesItemsError => 'چیزیں پڑھی نہیں جا سکیں۔';

  @override
  String get templatesMilestoneMark => 'سنگ میل';

  @override
  String templatesDayOffset(int day) {
    String _temp0 = intl.Intl.pluralLogic(
      day,
      locale: localeName,
      other: '$day دن بعد',
      one: '1 دن بعد',
      zero: 'آغاز کی تاریخ پر',
    );
    return '$_temp0';
  }

  @override
  String get templatesOptional => 'اختیاری';

  @override
  String templatesCopyName(String name) {
    return '⁨$name⁩ (نقل)';
  }

  @override
  String templatesDeleteTitle(String name) {
    return '⁨$name⁩ حذف کریں؟';
  }

  @override
  String get templatesDeleteBody =>
      'سانچہ ہٹا دیا جاتا ہے۔ اس سے بنے ہوئے کام اور منصوبے جیسے ہیں ویسے رہتے ہیں۔ آپ فوراً بعد اسے واپس کر سکتے ہیں۔';

  @override
  String get templatesDeleteConfirm => 'سانچہ حذف کریں';

  @override
  String get templatesDeleteKeep => 'سانچہ رکھیں';

  @override
  String get templatesDeletedToast => 'سانچہ حذف ہو گیا۔';

  @override
  String templatesAppliedTasks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کام بن گئے۔',
      one: '1 کام بن گیا۔',
    );
    return '$_temp0';
  }

  @override
  String templatesAppliedProject(int milestones, int tasks) {
    String _temp0 = intl.Intl.pluralLogic(
      milestones,
      locale: localeName,
      other: '$milestones سنگ میل',
      one: '1 سنگ میل',
    );
    String _temp1 = intl.Intl.pluralLogic(
      tasks,
      locale: localeName,
      other: '$tasks کام',
      one: '1 کام',
    );
    return 'منصوبہ بن گیا جس میں $_temp0 اور $_temp1 ہیں۔';
  }

  @override
  String get templatesOpenProject => 'منصوبہ کھولیں';

  @override
  String templatesApplyTitle(String name) {
    return '⁨$name⁩ استعمال کریں';
  }

  @override
  String get templatesApplyBusy => 'بن رہا ہے';

  @override
  String get templatesApplyFailed =>
      'سانچہ لاگو نہیں ہوا، اس لیے کچھ شامل نہیں ہوا۔ دوبارہ کوشش کریں۔';

  @override
  String get templatesApplyProjectName => 'منصوبے کا نام';

  @override
  String get templatesApplyNameRequired => 'منصوبے کا نام لکھیں۔';

  @override
  String get templatesApplyStart => 'آغاز کی تاریخ';

  @override
  String get templatesApplyProject => 'کام کسی منصوبے میں شامل کریں';

  @override
  String get templatesApplyNoProject => 'کوئی منصوبہ نہیں';

  @override
  String get templatesApplyArea => 'شعبہ';

  @override
  String get templatesApplyNoArea => 'کوئی شعبہ نہیں';

  @override
  String templatesApplyPreviewTasks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کام بنیں گے۔',
      one: '1 کام بنے گا۔',
    );
    return '$_temp0';
  }

  @override
  String templatesApplyPreviewProject(int milestones, int tasks) {
    String _temp0 = intl.Intl.pluralLogic(
      milestones,
      locale: localeName,
      other: '$milestones سنگ میل',
      one: '1 سنگ میل',
    );
    String _temp1 = intl.Intl.pluralLogic(
      tasks,
      locale: localeName,
      other: '$tasks کام',
      one: '1 کام',
    );
    return 'ایک منصوبہ بنے گا جس میں $_temp0 اور $_temp1 ہوں گے۔';
  }

  @override
  String templatesApplyRange(String from, String to) {
    return 'تاریخیں ⁨$from⁩ سے ⁨$to⁩ تک چلتی ہیں۔';
  }

  @override
  String get templatesApplyConfirm => 'بنائیں';

  @override
  String get templatesEditorTitleNewTask => 'کام کا نیا سانچہ';

  @override
  String get templatesEditorTitleNewProject => 'منصوبے کا نیا سانچہ';

  @override
  String get templatesEditorTitleEdit => 'سانچے میں ترمیم';

  @override
  String get templatesEditorName => 'نام';

  @override
  String get templatesEditorNameRequired => 'سانچے کا نام لکھیں۔';

  @override
  String templatesEditorNameTooLong(int max) {
    return 'نام زیادہ سے زیادہ $max حروف کا رکھیں۔';
  }

  @override
  String get templatesEditorEmoji => 'ایموجی';

  @override
  String get templatesEditorDescription => 'تفصیل';

  @override
  String get templatesEditorItems => 'یہ کیا بناتا ہے';

  @override
  String get templatesEditorNeedItem => 'کم از کم ایک کام شامل کریں۔';

  @override
  String get templatesEditorItemTitleRequired => 'اس کا عنوان لکھیں۔';

  @override
  String get templatesEditorDayInvalid => 'دن پورا عدد ہونا چاہیے، 0 یا زیادہ۔';

  @override
  String get templatesEditorEstimateInvalid =>
      'اندازہ منٹ کی پوری تعداد ہونا چاہیے۔';

  @override
  String templatesEditorItemTitle(int n) {
    return 'کام $n کا عنوان';
  }

  @override
  String templatesEditorMilestoneTitle(int n) {
    return 'سنگ میل $n کا نام';
  }

  @override
  String get templatesEditorItemHint => 'کام کا عنوان';

  @override
  String get templatesEditorMilestoneHint => 'سنگ میل کا نام';

  @override
  String templatesEditorDay(int n) {
    return 'آغاز کی تاریخ کے بعد دن، چیز $n';
  }

  @override
  String get templatesEditorDayHint => 'دن';

  @override
  String templatesEditorPriority(int n) {
    return 'کام $n کی ترجیح';
  }

  @override
  String get templatesEditorPriorityNone => 'کوئی ترجیح نہیں';

  @override
  String templatesEditorEstimate(int n) {
    return 'کام $n کے منٹ';
  }

  @override
  String get templatesEditorEstimateHint => 'منٹ';

  @override
  String templatesEditorMoveUp(int n) {
    return 'چیز $n اوپر کریں';
  }

  @override
  String templatesEditorMoveDown(int n) {
    return 'چیز $n نیچے کریں';
  }

  @override
  String templatesEditorRemove(int n) {
    return 'چیز $n ہٹائیں';
  }

  @override
  String get templatesEditorAddTask => 'کام شامل کریں';

  @override
  String get templatesEditorAddMilestone => 'سنگ میل شامل کریں';

  @override
  String get finSectionOverview => 'مالیات';

  @override
  String get finSectionTransactions => 'لین دین';

  @override
  String get finSectionAccounts => 'اکاؤنٹس';

  @override
  String get finSectionTransfers => 'منتقلیاں';

  @override
  String get finSectionsLabel => 'مالیات کے حصے';

  @override
  String get finBackToOverview => 'مالیات پر واپس';

  @override
  String get finLoadErrorTitle => 'آپ کے اکاؤنٹس لوڈ نہیں ہو سکے';

  @override
  String get finLoadError => 'کچھ نہیں بدلا۔ دوبارہ کوشش کریں۔';

  @override
  String get finRetry => 'دوبارہ کوشش کریں';

  @override
  String get finBalanceUnavailable => 'بیلنس دستیاب نہیں';

  @override
  String get finOverviewEmptyTitle => 'اپنا پہلا اکاؤنٹ شامل کریں';

  @override
  String get finOverviewEmptyBody =>
      'ہر لین دین کسی اکاؤنٹ کا ہوتا ہے، جیسے نقد یا بینک اکاؤنٹ۔ پیسوں کا حساب شروع کرنے کے لیے ایک شامل کریں۔';

  @override
  String get finOverviewEmptyAction => 'اکاؤنٹ شامل کریں';

  @override
  String get finNetWorthTitle => 'خالص مالیت';

  @override
  String finNetWorthIn(String currency) {
    return '⁨$currency⁩ میں';
  }

  @override
  String get finAmountEmpty => 'رقم لکھیں۔';

  @override
  String get finAmountNotANumber =>
      'ہندسے اور زیادہ سے زیادہ ایک اعشاریہ نقطہ استعمال کریں۔';

  @override
  String finAmountTooManyDecimals(String currency, int places) {
    String _temp0 = intl.Intl.pluralLogic(
      places,
      locale: localeName,
      other: '$places اعشاری مقامات',
      one: '1 اعشاری مقام',
      zero: 'کوئی اعشاری مقام نہیں',
    );
    return '⁨$currency⁩ میں زیادہ سے زیادہ $_temp0 ہو سکتے ہیں۔';
  }

  @override
  String get finAmountBadGrouping => 'اس رقم میں کومے غلط جگہوں پر ہیں۔';

  @override
  String get finAmountTooLarge => 'یہ رقم بہت بڑی ہے۔';

  @override
  String get finAmountWrongCurrency => 'یہ رقم کسی اور کرنسی میں لکھی ہے۔';

  @override
  String get finAmountZero => 'رقم صفر سے زیادہ ہونی چاہیے۔';

  @override
  String get finAmountNegative => 'رقم منفی نہیں ہو سکتی۔';

  @override
  String get finRuleNotFound =>
      'وہ ریکارڈ اب موجود نہیں۔ فہرست تازہ کر دی گئی ہے۔';

  @override
  String get finRuleVoided =>
      'وہ ریکارڈ کالعدم ہو چکا ہے۔ اسے بدلنا ہو تو پہلے بحال کریں۔';

  @override
  String get finRuleSuperseded =>
      'وہ ریکارڈ اس کے بعد درست کیا جا چکا ہے۔ اس کی بجائے اس کا موجودہ ورژن کھولیں۔';

  @override
  String get finRuleReversalOfReversal =>
      'واپسی کی واپسی نہیں ہو سکتی۔ اس کی بجائے نیا لین دین درج کریں۔';

  @override
  String get finRuleAlreadyReversed =>
      'اس ریکارڈ کی واپسی پہلے ہی ہو چکی ہے۔ یہ صرف ایک بار واپس ہو سکتا ہے۔';

  @override
  String get finRuleHasLiveReversal =>
      'اس ریکارڈ کی واپسی موجود ہے۔ پہلے واپسی کو کالعدم کریں۔';

  @override
  String get finRuleReversalOrphan =>
      'جب تک جس ریکارڈ کی یہ واپسی ہے وہ کالعدم یا درست شدہ ہے، یہ واپسی بحال نہیں ہو سکتی۔';

  @override
  String get finRuleUnknownAccount => 'وہ اکاؤنٹ اب موجود نہیں۔';

  @override
  String get finRuleUnknownGoal => 'وہ بچت کا ہدف اب موجود نہیں۔';

  @override
  String get finRuleUnknownDebt => 'وہ قرض اب موجود نہیں۔';

  @override
  String get finRuleUnknownCategory => 'وہ زمرہ اب موجود نہیں۔';

  @override
  String get finRuleInvalid =>
      'یہ اندراج درست نہیں۔ رقم، تاریخ اور اکاؤنٹ دیکھیں۔';

  @override
  String get finRuleCurrencyMismatch => 'رقم اور اکاؤنٹ کی کرنسی مختلف ہے۔';

  @override
  String get finRuleNoChange =>
      'پیسوں پر اثر ڈالنے والی کوئی چیز نہیں بدلی، اس لیے کوئی درستی نہیں ہوئی۔';

  @override
  String get finRuleOverpayment => 'یہ ادائیگی باقی رقم سے زیادہ ہے۔';

  @override
  String get finRuleAccountInUse =>
      'اس اکاؤنٹ میں ریکارڈ ہیں، اس لیے اس کا ابتدائی بیلنس اور کرنسی نہیں بدل سکتی۔ ایڈجسٹمنٹ درج کرنے کے لیے حساب ملائیں۔';

  @override
  String get finRuleNotCurrent =>
      'وہ ریکارڈ درست یا کالعدم کیا جا چکا ہے۔ اس کے موجودہ ورژن میں ترمیم کریں۔';

  @override
  String get finRuleDeleteRestricted =>
      'ریکارڈ اب بھی اسے استعمال کرتے ہیں، اس لیے یہ حذف نہیں ہو سکتا۔ اس کی بجائے آرکائیو کریں۔';

  @override
  String get facctAdd => 'اکاؤنٹ شامل کریں';

  @override
  String get facctFormTitleNew => 'نیا اکاؤنٹ';

  @override
  String get facctFormTitleEdit => 'اکاؤنٹ میں ترمیم';

  @override
  String get facctFormResize => 'اکاؤنٹ کے فارم کا سائز بدلیں';

  @override
  String get facctFormSave => 'محفوظ کریں';

  @override
  String get facctFormCreate => 'اکاؤنٹ شامل کریں';

  @override
  String get facctCancel => 'منسوخ کریں';

  @override
  String get facctFieldName => 'نام';

  @override
  String get facctFieldKind => 'قسم';

  @override
  String get facctFieldCurrency => 'کرنسی';

  @override
  String get facctFieldOpening => 'ابتدائی بیلنس';

  @override
  String get facctFieldColour => 'رنگ';

  @override
  String get facctFieldOptional => 'اختیاری';

  @override
  String get facctNameRequired => 'اکاؤنٹ کا نام لکھیں۔';

  @override
  String get facctOpeningHelp =>
      'آپ کے پہلے اندراج سے پہلے اکاؤنٹ میں جو رقم تھی۔ اکاؤنٹ میں ریکارڈ آ جائیں تو اسے بدلا نہیں جا سکتا۔';

  @override
  String get facctOpeningLocked =>
      'مقفل: اس اکاؤنٹ میں ریکارڈ ہیں۔ اس کی رقم بدلنے کے لیے حساب ملائیں۔';

  @override
  String get facctCurrencyLocked =>
      'اکاؤنٹ میں ریکارڈ آ جائیں تو کرنسی نہیں بدل سکتی۔';

  @override
  String get facctKindCash => 'نقد';

  @override
  String get facctKindBank => 'بینک اکاؤنٹ';

  @override
  String get facctKindCard => 'کارڈ';

  @override
  String get facctKindWallet => 'ڈیجیٹل والیٹ';

  @override
  String get facctLoadErrorTitle => 'اکاؤنٹس لوڈ نہیں ہو سکے';

  @override
  String get facctLoadError => 'کچھ نہیں بدلا۔ دوبارہ کوشش کریں۔';

  @override
  String get facctRetry => 'دوبارہ کوشش کریں';

  @override
  String get facctEmptyTitle => 'ابھی کوئی اکاؤنٹ نہیں';

  @override
  String get facctEmptyBody =>
      'آپ جو کچھ درج کرتے ہیں وہ کسی اکاؤنٹ کا ہوتا ہے، جیسے نقد یا بینک اکاؤنٹ۔ شروع کرنے کے لیے ایک شامل کریں۔';

  @override
  String get facctEmptyAction => 'اکاؤنٹ شامل کریں';

  @override
  String facctTotalIn(String currency) {
    return '⁨$currency⁩ میں کل';
  }

  @override
  String facctActions(String name) {
    return '⁨$name⁩ کے اعمال';
  }

  @override
  String facctKindAndCurrency(String kind, String currency) {
    return '⁨$kind⁩ · ⁨$currency⁩';
  }

  @override
  String facctOpeningLine(String amount) {
    return 'ابتدائی ⁨$amount⁩';
  }

  @override
  String get facctNoRecords => 'ابھی کوئی ریکارڈ نہیں';

  @override
  String facctActivityLine(int count, DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ریکارڈ',
      one: '$count ریکارڈ',
    );
    return '$_temp0، آخری $dateString کو';
  }

  @override
  String get facctViewTransactions => 'لین دین دیکھیں';

  @override
  String get facctArchivedTitle => 'آرکائیو شدہ';

  @override
  String get facctMenuEdit => 'ترمیم کریں';

  @override
  String get facctMenuReconcile => 'حساب ملائیں';

  @override
  String get facctMenuMoveUp => 'اوپر کریں';

  @override
  String get facctMenuMoveDown => 'نیچے کریں';

  @override
  String get facctMenuArchive => 'آرکائیو کریں';

  @override
  String get facctMenuUnarchive => 'آرکائیو ہٹائیں';

  @override
  String get facctMenuDelete => 'حذف کریں';

  @override
  String facctToastArchived(String name) {
    return '⁨$name⁩ آرکائیو ہو گیا۔';
  }

  @override
  String facctToastDeleted(String name) {
    return '⁨$name⁩ حذف ہو گیا۔';
  }

  @override
  String facctToastAdjusted(String amount) {
    return '⁨$amount⁩ کی ایڈجسٹمنٹ درج ہو گئی۔';
  }

  @override
  String facctDeleteTitle(String name) {
    return '⁨$name⁩ حذف کریں؟';
  }

  @override
  String get facctDeleteBody =>
      'اس میں کوئی ریکارڈ نہیں، اس لیے کچھ ضائع نہیں ہوتا۔ آپ فوراً بعد اسے واپس کر سکتے ہیں۔';

  @override
  String get facctDeleteConfirm => 'اکاؤنٹ حذف کریں';

  @override
  String facctBlockedTitle(String name) {
    return '⁨$name⁩ میں ریکارڈ ہیں';
  }

  @override
  String facctBlockedBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ریکارڈ اس اکاؤنٹ کو استعمال کرتے ہیں',
      one: '1 ریکارڈ اس اکاؤنٹ کو استعمال کرتا ہے',
    );
    return '$_temp0۔ ریکارڈ والا اکاؤنٹ حذف نہیں ہو سکتا، کیونکہ اس کا ریکارڈ پڑھنے کے قابل رہنا چاہیے۔ اس کی بجائے آرکائیو کریں: یہ چننے کی فہرستوں سے نکل جاتا ہے اور اپنا ریکارڈ رکھتا ہے۔';
  }

  @override
  String get facctBlockedArchive => 'اس کی بجائے آرکائیو کریں';

  @override
  String facctReconcileTitle(String name) {
    return '⁨$name⁩ کا حساب ملائیں';
  }

  @override
  String get facctReconcileIntro =>
      'وہ بیلنس لکھیں جو آپ کا بینک یا والیٹ دکھاتا ہے۔ TaskFlow اسے آپ کے ریکارڈ کے مجموعے سے ملاتا ہے۔';

  @override
  String get facctReconcileComputed => 'ریکارڈ سے نکالا ہوا';

  @override
  String get facctReconcileField => 'بینک یا والیٹ کا دکھایا ہوا بیلنس';

  @override
  String get facctReconcileMatches => 'میل کھاتا ہے۔ درج کرنے کو کچھ نہیں۔';

  @override
  String facctReconcileLower(String amount) {
    return 'آپ کے ریکارڈ آپ کی بتائی رقم سے ⁨$amount⁩ کم ہیں۔';
  }

  @override
  String facctReconcileHigher(String amount) {
    return 'آپ کے ریکارڈ آپ کی بتائی رقم سے ⁨$amount⁩ زیادہ ہیں۔';
  }

  @override
  String get facctReconcileUnavailable =>
      'نکالا ہوا بیلنس دستیاب نہیں، اس لیے ملانے کو کچھ نہیں۔';

  @override
  String get facctReconcileReason => 'ایڈجسٹمنٹ کی وجہ';

  @override
  String get facctReconcileReasonDefault => 'بتائے گئے بیلنس سے ملایا گیا';

  @override
  String get facctReconcileReasonRequired => 'ایڈجسٹمنٹ کی وجہ لکھیں۔';

  @override
  String get facctReconcileRecord => 'ایڈجسٹمنٹ درج کریں';

  @override
  String get facctReconcileClose => 'بند کریں';

  @override
  String get fformTitleNew => 'نیا لین دین';

  @override
  String get fformTitleEdit => 'لین دین میں ترمیم';

  @override
  String get fformResize => 'لین دین کے فارم کا سائز بدلیں';

  @override
  String get fformKindLabel => 'قسم';

  @override
  String get fformKindExpense => 'خرچ';

  @override
  String get fformKindIncome => 'آمدنی';

  @override
  String get fformKindTransfer => 'منتقلی';

  @override
  String get fformTransferInEdit =>
      'لین دین کو منتقلی میں نہیں بدلا جا سکتا۔ اس کی بجائے منتقلی درج کریں۔';

  @override
  String fformFieldAmount(String currency) {
    return 'رقم (⁨$currency⁩)';
  }

  @override
  String get fformClearAmount => 'رقم صاف کریں';

  @override
  String get fformFieldAccount => 'اکاؤنٹ';

  @override
  String get fformAccountHint => 'اکاؤنٹ چنیں';

  @override
  String get fformAccountEmpty =>
      'ابھی کوئی اکاؤنٹ نہیں۔ اکاؤنٹس کے تحت ایک شامل کریں۔';

  @override
  String get fformAccountNeeded => 'اکاؤنٹ چنیں۔';

  @override
  String fformAccountOption(String name, String balance) {
    return '⁨$name⁩، ⁨$balance⁩';
  }

  @override
  String fformAccountOptionUnavailable(String name) {
    return '⁨$name⁩، بیلنس دستیاب نہیں';
  }

  @override
  String get fformFieldCategory => 'زمرہ';

  @override
  String get fformCategoryHint => 'زمرہ چنیں';

  @override
  String get fformCategoryEmpty => 'اس قسم کے لیے ابھی کوئی زمرہ نہیں۔';

  @override
  String get fformCategoryNeeded => 'زمرہ چنیں۔';

  @override
  String get fformFrequent => 'اکثر استعمال شدہ';

  @override
  String get fformFieldDate => 'تاریخ';

  @override
  String get fformFieldDescription => 'تفصیل';

  @override
  String get fformFieldOptional => 'اختیاری';

  @override
  String get fformReceipts => 'رسیدیں';

  @override
  String get fformReceiptAttach => 'رسید لگائیں';

  @override
  String fformReceiptStaged(String name) {
    return 'محفوظ کرنے پر ⁨$name⁩ لگ جائے گی۔';
  }

  @override
  String fformReceiptRemove(String name) {
    return '⁨$name⁩ ہٹائیں';
  }

  @override
  String fformReceiptCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count رسیدیں لگی ہیں',
      one: '1 رسید لگی ہے',
    );
    return '$_temp0';
  }

  @override
  String get fformReceiptTooLarge => 'وہ فائل 10 MB سے بڑی ہے۔';

  @override
  String get fformReceiptWrongType =>
      'تصویر (JPG، PNG، WebP یا HEIC) یا PDF لگائیں۔';

  @override
  String get fformReceiptFailed =>
      'لین دین محفوظ ہو گیا، مگر رسید نہیں لگ سکی۔';

  @override
  String get fformRecent => 'حالیہ میں سے استعمال کریں';

  @override
  String fformRecentItem(String label, String amount) {
    return '⁨$label⁩، ⁨$amount⁩';
  }

  @override
  String get fformRecentNoDescription => 'کوئی تفصیل نہیں';

  @override
  String get fformSave => 'محفوظ کریں';

  @override
  String get fformSaveAnother => 'محفوظ کریں اور ایک اور شامل کریں';

  @override
  String get fformCancel => 'منسوخ کریں';

  @override
  String get fformSavedAnother => 'محفوظ ہو گیا۔ اگلے کے لیے تیار۔';

  @override
  String get fformCorrectionBanner =>
      'محفوظ کرنے سے درستی بنتی ہے۔ اصل ریکارڈ میں رہتا ہے۔';

  @override
  String get fformPreviewNow => 'ابھی کا بیلنس';

  @override
  String get fformPreviewAfter => 'محفوظ کرنے کے بعد کا بیلنس';

  @override
  String get fformPreviewBelowZero =>
      'اس سے اکاؤنٹ صفر سے نیچے چلا جاتا ہے۔ آپ پھر بھی محفوظ کر سکتے ہیں۔';

  @override
  String get fformKeypadLabel => 'رقم کا کی پیڈ';

  @override
  String get fformKeypadDecimal => 'اعشاریہ نقطہ';

  @override
  String get fformKeypadDecimalOff =>
      'اعشاریہ نقطہ، یہ کرنسی استعمال نہیں کرتی';

  @override
  String get fformKeypadBackspace => 'بیک اسپیس، صاف کرنے کے لیے دبائے رکھیں';

  @override
  String get ftxAdd => 'لین دین شامل کریں';

  @override
  String get ftxAudit => 'آڈٹ منظر';

  @override
  String get ftxAuditEmptyBody =>
      'درست کیے گئے اور حذف شدہ لین دین یہاں وجہ اور وقت کے ساتھ نظر آتے ہیں۔';

  @override
  String get ftxAuditEmptyTitle => 'کچھ بھی درست یا حذف نہیں ہوا';

  @override
  String get ftxAuditErrorTitle => 'آڈٹ منظر لوڈ نہیں ہو سکا';

  @override
  String get ftxAuditHistory => 'ریکارڈ دکھائیں';

  @override
  String get ftxAuditIntro =>
      'یہ لین دین آپ کے بیلنس میں شمار نہیں ہوتے۔ انہیں رکھا گیا ہے تاکہ آپ دیکھ سکیں کہ کیا اور کب بدلا۔';

  @override
  String get ftxAuditResize => 'آڈٹ منظر کا سائز بدلیں';

  @override
  String get ftxAuditRestore => 'بحال کریں';

  @override
  String get ftxAuditTitle => 'آڈٹ منظر';

  @override
  String get ftxBulkClear => 'انتخاب صاف کریں';

  @override
  String get ftxBulkDelete => 'حذف کریں';

  @override
  String get ftxBulkMixedTypes =>
      'زمرہ بدلنے کے لیے صرف آمدنی یا صرف خرچ منتخب کریں۔';

  @override
  String get ftxBulkRecategorise => 'زمرہ بدلیں';

  @override
  String ftxBulkStopped(int done, int total, String reason) {
    return '$total میں سے $done حذف ہوئے۔ رک گیا: ⁨$reason⁩';
  }

  @override
  String get ftxCancel => 'منسوخ کریں';

  @override
  String get ftxColAccount => 'اکاؤنٹ';

  @override
  String get ftxColActions => 'اعمال';

  @override
  String get ftxColAmount => 'رقم';

  @override
  String get ftxColCategory => 'زمرہ';

  @override
  String get ftxColDate => 'تاریخ';

  @override
  String get ftxColDescription => 'تفصیل';

  @override
  String get ftxColRunning => 'جاری خالص رقم';

  @override
  String ftxCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count لین دین',
      one: '1 لین دین',
    );
    return '$_temp0';
  }

  @override
  String get ftxDeleteHasRefund =>
      'اس لین دین کی واپسی موجود ہے۔ پہلے واپسی حذف کریں۔';

  @override
  String get ftxEmptyBody =>
      'جو پیسے آپ خرچ کرتے یا وصول کرتے ہیں انہیں درج کریں۔ ہر اندراج ریکارڈ میں رہتا ہے، اس لیے غلطی ہمیشہ درست کی جا سکتی ہے۔';

  @override
  String get ftxEmptyNoAccountAction => 'اکاؤنٹ شامل کریں';

  @override
  String get ftxEmptyNoAccountBody =>
      'ہر لین دین کسی اکاؤنٹ کا ہوتا ہے۔ پہلے ایک شامل کریں۔';

  @override
  String get ftxEmptyNoAccountTitle => 'پہلے اکاؤنٹ شامل کریں';

  @override
  String get ftxEmptyTitle => 'ابھی کوئی لین دین نہیں';

  @override
  String get ftxFieldAccount => 'اکاؤنٹ';

  @override
  String get ftxFieldAmount => 'رقم';

  @override
  String get ftxFieldCategory => 'زمرہ';

  @override
  String get ftxFieldDate => 'تاریخ';

  @override
  String get ftxFieldDescription => 'تفصیل';

  @override
  String get ftxFieldType => 'قسم';

  @override
  String get ftxFilterAccount => 'اکاؤنٹ';

  @override
  String get ftxFilterAllAccounts => 'تمام اکاؤنٹس';

  @override
  String get ftxFilterAllCategories => 'تمام زمرے';

  @override
  String get ftxFilterAnyDate => 'کوئی بھی تاریخ';

  @override
  String get ftxFilterCategory => 'زمرہ';

  @override
  String get ftxFilterClear => 'فلٹر صاف کریں';

  @override
  String get ftxFilterCurrency => 'کرنسی';

  @override
  String get ftxFilterFrom => 'از';

  @override
  String get ftxFilterTo => 'تا';

  @override
  String get ftxFilterType => 'قسم';

  @override
  String get ftxFilterTypeAll => 'سب';

  @override
  String get ftxFilters => 'فلٹر';

  @override
  String get ftxFiltersOn => 'فلٹر (چالو)';

  @override
  String get ftxGroupBy => 'گروپ بندی';

  @override
  String get ftxGroupCategory => 'زمرہ';

  @override
  String get ftxGroupDay => 'دن';

  @override
  String get ftxGroupMonth => 'مہینہ';

  @override
  String get ftxGroupNone => 'گروپ بندی نہیں';

  @override
  String get ftxGroupWeek => 'ہفتہ';

  @override
  String ftxHeaderAsc(String column) {
    return '⁨$column⁩، بڑھتی ترتیب میں';
  }

  @override
  String ftxHeaderDesc(String column) {
    return '⁨$column⁩، گھٹتی ترتیب میں';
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
    return 'خالص ⁨$net⁩';
  }

  @override
  String get ftxHeadingUncategorised => 'بغیر زمرہ';

  @override
  String ftxHeadingWeek(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'ہفتہ $dateString';
  }

  @override
  String ftxHistoryChange(String field, String before, String after) {
    return '⁨$field⁩: ⁨$before⁩ سے ⁨$after⁩';
  }

  @override
  String get ftxHistoryChanged => 'کیا بدلا';

  @override
  String ftxHistoryCorrection(int n) {
    return 'درستی $n';
  }

  @override
  String get ftxHistoryCurrent => 'موجودہ ورژن';

  @override
  String get ftxHistoryErrorTitle => 'ریکارڈ لوڈ نہیں ہو سکا';

  @override
  String get ftxHistoryGone => 'یہ لین دین اب موجود نہیں۔';

  @override
  String ftxHistoryLine(String type, String account, String date) {
    return '⁨$account⁩ پر ⁨$type⁩، ⁨$date⁩';
  }

  @override
  String get ftxHistoryNotCounted =>
      'شمار نہیں ہوتا: یہ ایک ساتھ ہونے والی ترمیم میں ہار گیا';

  @override
  String get ftxHistoryOriginal => 'اصل';

  @override
  String ftxHistoryRefundOf(String summary) {
    return '⁨$summary⁩ کی واپسی';
  }

  @override
  String ftxHistoryRefundedBy(String summary) {
    return '⁨$summary⁩ سے واپس کیا گیا';
  }

  @override
  String get ftxHistoryReplaced => 'درستی سے بدل دیا گیا';

  @override
  String get ftxHistoryResize => 'ریکارڈ کا سائز بدلیں';

  @override
  String get ftxHistoryTitle => 'ریکارڈ';

  @override
  String get ftxHistoryVoided => 'حذف شدہ (کالعدم)';

  @override
  String get ftxLoadError => 'کچھ نہیں بدلا۔ دوبارہ کوشش کریں۔';

  @override
  String get ftxLoadErrorTitle => 'لین دین لوڈ نہیں ہو سکے';

  @override
  String get ftxMenuDelete => 'حذف کریں';

  @override
  String get ftxMenuDuplicate => 'نقل بنائیں';

  @override
  String get ftxMenuEdit => 'ترمیم کریں';

  @override
  String get ftxMenuHistory => 'ریکارڈ';

  @override
  String get ftxMenuReverse => 'الٹائیں (واپسی)';

  @override
  String get ftxNarrow => 'کالم تنگ کریں';

  @override
  String get ftxNoCategory => 'کوئی زمرہ نہیں';

  @override
  String get ftxNoDescription => 'کوئی تفصیل نہیں';

  @override
  String get ftxNoMatchBody => 'کوئی لین دین فلٹر سے میل نہیں کھاتا۔';

  @override
  String get ftxNoMatchTitle => 'کچھ میل نہیں کھاتا';

  @override
  String ftxNoMatchTotal(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'فلٹر نے $count لین دین چھپا رکھے ہیں',
      one: 'فلٹر نے 1 لین دین چھپا رکھا ہے',
    );
    return '$_temp0';
  }

  @override
  String get ftxOptional => 'اختیاری';

  @override
  String get ftxRecategoriseBody =>
      'صرف زمرہ بدلتا ہے۔ ریکارڈ میں کوئی اندراج نہیں بنتا۔';

  @override
  String get ftxRecategoriseConfirm => 'زمرہ بدلیں';

  @override
  String get ftxRecategoriseEmpty => 'کوئی زمرہ نہیں';

  @override
  String get ftxRecategoriseHint => 'زمرہ چنیں';

  @override
  String ftxRecategoriseTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count لین دین کا زمرہ بدلیں',
      one: '1 لین دین کا زمرہ بدلیں',
    );
    return '$_temp0';
  }

  @override
  String get ftxRetry => 'دوبارہ کوشش کریں';

  @override
  String get ftxReverseAlready => 'اس لین دین کی واپسی پہلے ہی ہو چکی ہے۔';

  @override
  String ftxReverseBody(String summary) {
    return '⁨$summary⁩\n\nیہ ایک واپسی درج کرتا ہے: نیچے دی گئی تاریخ پر الٹا اندراج۔ دونوں ریکارڈ میں ایک دوسرے سے جڑے رہتے ہیں اور آپس میں برابر ہو جاتے ہیں۔ اسے تب استعمال کریں جب پیسے واقعی واپس آئے ہوں۔ غلطی درست کرنے کے لیے اس کی بجائے \"ترمیم\" استعمال کریں۔';
  }

  @override
  String get ftxReverseConfirm => 'واپسی درج کریں';

  @override
  String get ftxReverseDate => 'واپسی کی تاریخ';

  @override
  String get ftxReverseNote => 'نوٹ';

  @override
  String get ftxReverseOfReversal => 'واپسی کی واپسی نہیں ہو سکتی۔';

  @override
  String get ftxReverseTitle => 'اس لین دین کو الٹائیں؟';

  @override
  String ftxRowActions(String name) {
    return '⁨$name⁩ کے اعمال';
  }

  @override
  String ftxRowMeta(String account, String category) {
    return '⁨$account⁩ · ⁨$category⁩';
  }

  @override
  String ftxRowSummary(String label, String amount) {
    return '⁨$label⁩، ⁨$amount⁩';
  }

  @override
  String get ftxSearchClear => 'تلاش صاف کریں';

  @override
  String get ftxSearchHint => 'تفصیلات میں تلاش کریں';

  @override
  String get ftxSearchLabel => 'لین دین تلاش کریں';

  @override
  String get ftxSelectAll => 'تمام لین دین منتخب کریں';

  @override
  String ftxSelectRow(String name) {
    return '⁨$name⁩ منتخب کریں';
  }

  @override
  String ftxSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count منتخب',
      one: '1 منتخب',
    );
    return '$_temp0';
  }

  @override
  String get ftxTableLabel => 'لین دین';

  @override
  String get ftxTagEdited => 'ترمیم شدہ';

  @override
  String get ftxTagEditedHint => 'اس لین دین کا ریکارڈ کھولتا ہے';

  @override
  String get ftxTagReceipt => 'رسید موجود ہے';

  @override
  String get ftxTagRefund => 'واپسی';

  @override
  String get ftxTagRefundHint =>
      'واپسی اور وہ لین دین کھولتا ہے جس کی یہ واپسی ہے';

  @override
  String get ftxTagRefunded => 'واپس کیا گیا';

  @override
  String get ftxTagRefundedHint => 'لین دین اور اس کی واپسی کھولتا ہے';

  @override
  String get ftxToastCorrected =>
      'درستی کے طور پر محفوظ ہو گیا۔ اصل ریکارڈ میں رہتا ہے۔';

  @override
  String get ftxToastEdited => 'تبدیلیاں محفوظ ہو گئیں۔';

  @override
  String ftxToastRecategorised(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count لین دین کا زمرہ بدل گیا',
      one: '1 لین دین کا زمرہ بدل گیا',
    );
    return '$_temp0۔';
  }

  @override
  String get ftxToastRestored => 'لین دین بحال ہو گیا۔';

  @override
  String get ftxToastReversed => 'واپسی درج ہو گئی۔';

  @override
  String get ftxToastSaved => 'لین دین محفوظ ہو گیا۔';

  @override
  String get ftxToastVoided => 'لین دین حذف ہو گیا۔ یہ ریکارڈ میں رکھا گیا ہے۔';

  @override
  String ftxToastVoidedMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count لین دین حذف ہوئے',
      one: '1 لین دین حذف ہوا',
    );
    return '$_temp0۔ یہ ریکارڈ میں رکھے گئے ہیں۔';
  }

  @override
  String get ftxTotalExpense => 'خرچ';

  @override
  String get ftxTotalIncome => 'آمدنی';

  @override
  String get ftxTotalNet => 'خالص';

  @override
  String get ftxTypeExpense => 'خرچ';

  @override
  String get ftxTypeIncome => 'آمدنی';

  @override
  String get ftxUndoVoidReason => 'درج کرنے کے فوراً بعد واپس کیا گیا';

  @override
  String ftxVoidBody(String summary) {
    return '⁨$summary⁩\n\nحذف کرنا اسے کالعدم کر دیتا ہے: یہ آپ کے بیلنس اور مجموعوں میں شمار ہونا بند ہو جاتا ہے، اور ریکارڈ میں رہتا ہے جہاں سے آپ اسے بحال کر سکتے ہیں۔';
  }

  @override
  String ftxVoidBodyMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count لین دین',
      one: '1 لین دین',
    );
    return 'حذف کرنا $_temp0 کالعدم کر دیتا ہے: یہ آپ کے بیلنس اور مجموعوں میں شمار ہونا بند ہو جاتے ہیں، اور ریکارڈ میں رہتے ہیں جہاں سے آپ انہیں بحال کر سکتے ہیں۔';
  }

  @override
  String get ftxVoidConfirm => 'حذف کریں';

  @override
  String get ftxVoidReason => 'وجہ';

  @override
  String ftxVoidReasonLine(String reason) {
    return 'وجہ: ⁨$reason⁩';
  }

  @override
  String get ftxVoidTitle => 'یہ لین دین حذف کریں؟';

  @override
  String ftxVoidTitleMany(int count) {
    return '$count لین دین حذف کریں؟';
  }

  @override
  String ftxVoidedOn(DateTime date, DateTime time) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return '$dateString کو $timeString بجے کالعدم ہوا';
  }

  @override
  String get ftxWiden => 'کالم چوڑا کریں';

  @override
  String get fxferAccountEmpty =>
      'ابھی کوئی اکاؤنٹ نہیں۔ اکاؤنٹس کے تحت ایک شامل کریں۔';

  @override
  String get fxferAccountHint => 'اکاؤنٹ چنیں';

  @override
  String fxferAccountOption(String name, String balance) {
    return '⁨$name⁩، ⁨$balance⁩';
  }

  @override
  String fxferAccountOptionUnavailable(String name) {
    return '⁨$name⁩، بیلنس دستیاب نہیں';
  }

  @override
  String get fxferAdd => 'منتقلی شامل کریں';

  @override
  String get fxferAudit => 'آڈٹ منظر';

  @override
  String get fxferAuditEmptyBody =>
      'درست کی گئی اور حذف شدہ منتقلیاں یہاں وجہ اور وقت کے ساتھ نظر آتی ہیں۔';

  @override
  String get fxferAuditEmptyTitle => 'کچھ بھی درست یا حذف نہیں ہوا';

  @override
  String get fxferAuditErrorTitle => 'آڈٹ منظر لوڈ نہیں ہو سکا';

  @override
  String get fxferAuditIntro =>
      'یہ منتقلیاں کوئی بیلنس نہیں ہلاتیں۔ انہیں رکھا گیا ہے تاکہ آپ دیکھ سکیں کہ کیا اور کب بدلا۔';

  @override
  String fxferAuditLine(String from, String to, String date) {
    return '⁨$from⁩ سے ⁨$to⁩، ⁨$date⁩';
  }

  @override
  String get fxferAuditNotCounted =>
      'شمار نہیں ہوتی: یہ ایک ساتھ ہونے والی ترمیم میں ہار گئی';

  @override
  String get fxferAuditReplaced => 'درستی سے بدل دی گئی';

  @override
  String get fxferAuditResize => 'آڈٹ منظر کا سائز بدلیں';

  @override
  String get fxferAuditRestore => 'بحال کریں';

  @override
  String get fxferAuditTitle => 'آڈٹ منظر';

  @override
  String get fxferAuditVoided => 'حذف شدہ (کالعدم)';

  @override
  String get fxferBelowZero =>
      'اس سے ماخذ اکاؤنٹ صفر سے نیچے چلا جاتا ہے۔ آپ پھر بھی محفوظ کر سکتے ہیں۔';

  @override
  String get fxferCancel => 'منسوخ کریں';

  @override
  String get fxferColActions => 'اعمال';

  @override
  String get fxferColAmount => 'رقم';

  @override
  String get fxferColDate => 'تاریخ';

  @override
  String get fxferColDescription => 'تفصیل';

  @override
  String get fxferColFee => 'فیس';

  @override
  String get fxferColFrom => 'از';

  @override
  String get fxferColTo => 'بنام';

  @override
  String get fxferDeleteHasReversal =>
      'اس منتقلی کی الٹ موجود ہے۔ پہلے الٹ حذف کریں۔';

  @override
  String get fxferEmptyBody =>
      'اپنے اکاؤنٹس کے درمیان پیسے منتقل کریں، اختیاری فیس کے ساتھ۔ ہر منتقلی ریکارڈ میں رہتی ہے۔';

  @override
  String get fxferEmptyNeedAction => 'اکاؤنٹ شامل کریں';

  @override
  String get fxferEmptyNeedBody =>
      'منتقلی دو اکاؤنٹس کے درمیان پیسے منتقل کرتی ہے۔';

  @override
  String get fxferEmptyNeedTitle => 'پہلے دوسرا اکاؤنٹ شامل کریں';

  @override
  String get fxferEmptyTitle => 'ابھی کوئی منتقلی نہیں';

  @override
  String get fxferFeeAccountHelp =>
      'فیس اس اکاؤنٹ سے کٹتی ہے۔ یہ پہنچنے والی رقم کا حصہ نہیں۔';

  @override
  String fxferFeeLine(String fee, String account) {
    return 'فیس ⁨$fee⁩، ⁨$account⁩ نے ادا کی';
  }

  @override
  String fxferFieldAmount(String currency) {
    return 'رقم (⁨$currency⁩)';
  }

  @override
  String get fxferFieldDate => 'تاریخ';

  @override
  String get fxferFieldDescription => 'تفصیل';

  @override
  String fxferFieldFee(String currency) {
    return 'فیس (⁨$currency⁩)';
  }

  @override
  String get fxferFieldFeeAccount => 'فیس ادا کرنے والا اکاؤنٹ';

  @override
  String get fxferFieldFrom => 'جس اکاؤنٹ سے';

  @override
  String get fxferFieldTo => 'جس اکاؤنٹ میں';

  @override
  String get fxferFilterAccount => 'اکاؤنٹ';

  @override
  String get fxferFilterAll => 'تمام اکاؤنٹس';

  @override
  String get fxferFilterAnyDate => 'کوئی بھی تاریخ';

  @override
  String get fxferFilterClear => 'فلٹر صاف کریں';

  @override
  String get fxferFilterFrom => 'از';

  @override
  String get fxferFilterTo => 'تا';

  @override
  String get fxferFormResize => 'منتقلی کے فارم کا سائز بدلیں';

  @override
  String get fxferFormTitleEdit => 'منتقلی میں ترمیم';

  @override
  String get fxferFormTitleNew => 'نئی منتقلی';

  @override
  String get fxferFromNeeded => 'وہ اکاؤنٹ چنیں جس سے پیسے نکلتے ہیں۔';

  @override
  String get fxferLoadError => 'کچھ نہیں بدلا۔ دوبارہ کوشش کریں۔';

  @override
  String get fxferLoadErrorTitle => 'منتقلیاں لوڈ نہیں ہو سکیں';

  @override
  String get fxferMenuDelete => 'حذف کریں';

  @override
  String get fxferMenuEdit => 'ترمیم کریں';

  @override
  String get fxferMenuReverse => 'الٹائیں (ناکام)';

  @override
  String get fxferNarrow => 'کالم تنگ کریں';

  @override
  String get fxferNeedTwo =>
      'منتقلی کے لیے دو اکاؤنٹس چاہییں۔ پہلے ایک اور اکاؤنٹ شامل کریں۔';

  @override
  String get fxferNoMatchBody => 'کوئی منتقلی فلٹر سے میل نہیں کھاتی۔';

  @override
  String get fxferNoMatchTitle => 'کچھ میل نہیں کھاتا';

  @override
  String fxferNoMatchTotal(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'فلٹر نے $count منتقلیاں چھپا رکھی ہیں',
      one: 'فلٹر نے 1 منتقلی چھپا رکھی ہے',
    );
    return '$_temp0';
  }

  @override
  String get fxferOptional => 'اختیاری';

  @override
  String get fxferRetry => 'دوبارہ کوشش کریں';

  @override
  String get fxferReverseAlready => 'اس منتقلی کو پہلے ہی الٹایا جا چکا ہے۔';

  @override
  String fxferReverseBody(String summary) {
    return '⁨$summary⁩\n\nیہ درج کرتا ہے کہ منتقلی ناکام ہو گئی: نیچے دی گئی تاریخ پر رقم ماخذ اکاؤنٹ میں واپس چلی جاتی ہے۔ دونوں ریکارڈ میں ایک دوسرے سے جڑے رہتے ہیں۔ فیس بینک کے پاس رہتی ہے۔ غلطی درست کرنے کے لیے اس کی بجائے \"ترمیم\" استعمال کریں۔';
  }

  @override
  String get fxferReverseConfirm => 'الٹ درج کریں';

  @override
  String get fxferReverseOfReversal => 'الٹ کو الٹایا نہیں جا سکتا۔';

  @override
  String get fxferReverseTitle => 'اس منتقلی کو الٹائیں؟';

  @override
  String fxferRoute(String from, String to) {
    return '⁨$from⁩ سے ⁨$to⁩';
  }

  @override
  String fxferRowActions(String name) {
    return '⁨$name⁩ کے اعمال';
  }

  @override
  String get fxferSameAccount => 'دو مختلف اکاؤنٹس چنیں۔';

  @override
  String get fxferSave => 'محفوظ کریں';

  @override
  String get fxferSelectAll => 'تمام منتقلیاں منتخب کریں';

  @override
  String fxferSelectRow(String name) {
    return '⁨$name⁩ منتخب کریں';
  }

  @override
  String get fxferSourceAfter => 'محفوظ کرنے کے بعد ماخذ کا بیلنس';

  @override
  String get fxferSourceNow => 'ماخذ کا ابھی کا بیلنس';

  @override
  String fxferSummary(String from, String to, String amount) {
    return '⁨$from⁩ سے ⁨$to⁩، ⁨$amount⁩';
  }

  @override
  String get fxferTableLabel => 'منتقلیاں';

  @override
  String get fxferTagBounced => 'الٹ';

  @override
  String get fxferTagEdited => 'ترمیم شدہ';

  @override
  String get fxferTagEditedHint => 'آڈٹ منظر کھولتا ہے';

  @override
  String get fxferTagReversed => 'الٹائی گئی';

  @override
  String get fxferToEmpty => 'کسی اور اکاؤنٹ میں یہ کرنسی نہیں۔';

  @override
  String get fxferToNeeded => 'وہ اکاؤنٹ چنیں جس میں پیسے جاتے ہیں۔';

  @override
  String fxferToastBelowZero(String account, String balance) {
    return '⁨$account⁩ اب صفر سے نیچے ہے: ⁨$balance⁩۔';
  }

  @override
  String get fxferToastCorrected =>
      'درستی کے طور پر محفوظ ہو گیا۔ اصل ریکارڈ میں رہتا ہے۔';

  @override
  String get fxferToastEdited => 'تفصیل محفوظ ہو گئی۔';

  @override
  String get fxferToastRestored => 'منتقلی بحال ہو گئی۔';

  @override
  String get fxferToastReversed => 'الٹ درج ہو گئی۔';

  @override
  String get fxferToastSaved => 'منتقلی محفوظ ہو گئی۔';

  @override
  String get fxferToastVoided =>
      'منتقلی حذف ہو گئی۔ یہ ریکارڈ میں رکھی گئی ہے۔';

  @override
  String fxferVoidBody(String summary) {
    return '⁨$summary⁩\n\nحذف کرنا اسے کالعدم کر دیتا ہے: یہ اکاؤنٹس کے درمیان پیسے ہلانا بند کر دیتی ہے، اور ریکارڈ میں رہتی ہے جہاں سے آپ اسے بحال کر سکتے ہیں۔';
  }

  @override
  String fxferVoidReasonLine(String reason) {
    return 'وجہ: ⁨$reason⁩';
  }

  @override
  String get fxferVoidTitle => 'یہ منتقلی حذف کریں؟';

  @override
  String fxferVoidedOn(DateTime date, DateTime time) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return '$dateString کو $timeString بجے کالعدم ہوئی';
  }

  @override
  String get fxferWiden => 'کالم چوڑا کریں';

  @override
  String fcomMonthName(DateTime month) {
    final intl.DateFormat monthDateFormat = intl.DateFormat.yMMMM(localeName);
    final String monthString = monthDateFormat.format(month);

    return '$monthString';
  }

  @override
  String get fcomMonthNext => 'اگلا مہینہ';

  @override
  String get fcomMonthPrevious => 'پچھلا مہینہ';

  @override
  String get fbudAdd => 'حد مقرر کریں';

  @override
  String get fbudAddNoCategory =>
      'اس مہینے ہر خرچ کے زمرے کی حد پہلے ہی مقرر ہے۔';

  @override
  String fbudBarSpoken(int percent) {
    return 'حد کا $percent فیصد استعمال ہو چکا';
  }

  @override
  String get fbudCancel => 'منسوخ کریں';

  @override
  String get fbudCategoryEmpty => 'چننے کے لیے کوئی خرچ کا زمرہ نہیں۔';

  @override
  String get fbudCategoryHint => 'زمرہ چنیں';

  @override
  String get fbudCategoryNeeded => 'زمرہ چنیں۔';

  @override
  String get fbudCopy => 'پچھلے مہینے کی حدیں نقل کریں';

  @override
  String fbudCopyBody(int count, String from, String to) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '⁨$from⁩ کی $count حدیں ⁨$to⁩ میں لکھ دی جائیں گی۔',
      one: '⁨$from⁩ کی ایک حد ⁨$to⁩ میں لکھ دی جائے گی۔',
    );
    return '$_temp0 جس زمرے کی ⁨$to⁩ میں اپنی حد پہلے سے ہو اسے جیسا ہے ویسا چھوڑ دیا جاتا ہے۔';
  }

  @override
  String get fbudCopyClose => 'بند کریں';

  @override
  String get fbudCopyConfirm => 'حدیں نقل کریں';

  @override
  String fbudCopyLine(String name, String limit) {
    return '⁨$name⁩: ⁨$limit⁩';
  }

  @override
  String fbudCopyMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'اور $count مزید',
      one: 'اور ایک مزید',
    );
    return '$_temp0';
  }

  @override
  String fbudCopyNothing(String from, String to) {
    return '⁨$from⁩ میں نقل کرنے کے لیے اپنی کوئی حد نہیں، یا ⁨$to⁩ میں ان میں سے ہر ایک کی اپنی حد پہلے سے ہے۔ پہلے مقرر کی گئی حد ⁨$to⁩ پر اب بھی لاگو ہے۔';
  }

  @override
  String fbudCopyTitle(String to) {
    return 'حدیں ⁨$to⁩ میں نقل کریں؟';
  }

  @override
  String get fbudCurrencyLabel => 'کرنسی';

  @override
  String fbudEditorApplies(String month) {
    return 'یہ حد ⁨$month⁩ اور اس کے بعد ہر مہینے پر لاگو ہوتی ہے جب تک آپ دوسری مقرر نہ کریں۔';
  }

  @override
  String fbudEditorInheritedNote(DateTime from, String month) {
    final intl.DateFormat fromDateFormat = intl.DateFormat.yMMMM(localeName);
    final String fromString = fromDateFormat.format(from);

    return '⁨$month⁩ وہ حد استعمال کرتا ہے جو $fromString کے لیے مقرر ہے۔ محفوظ کرنے سے صرف ⁨$month⁩ کی حد لکھی جاتی ہے؛ $fromString جیسا تھا ویسا رہتا ہے۔';
  }

  @override
  String get fbudEditorResize => 'پینل چوڑا کریں';

  @override
  String get fbudEditorTitleEdit => 'حد میں ترمیم';

  @override
  String get fbudEditorTitleNew => 'حد مقرر کریں';

  @override
  String get fbudEmptyBody =>
      'کوئی زمرہ چنیں اور وہ زیادہ سے زیادہ رقم جو آپ اس پر ہر مہینے خرچ کرنا چاہتے ہیں۔ نیچے آپ کے پچھلے تین مہینوں کے خرچ کی بنیاد پر حدیں ہیں۔';

  @override
  String get fbudEmptyBodyNoHistory =>
      'کوئی زمرہ چنیں اور وہ زیادہ سے زیادہ رقم جو آپ اس پر ہر مہینے خرچ کرنا چاہتے ہیں۔ ایک مہینے کا خرچ ہو جائے تو یہاں حدیں تجویز کی جاتی ہیں۔';

  @override
  String get fbudEmptyTitle => 'ابھی کوئی بجٹ نہیں';

  @override
  String get fbudFieldCategory => 'زمرہ';

  @override
  String fbudFieldLimit(String currency) {
    return 'ماہانہ حد (⁨$currency⁩)';
  }

  @override
  String get fbudFieldThreshold => 'مجھے خبردار کریں (فیصد پر)';

  @override
  String fbudGoalAmounts(String saved, String target) {
    return '⁨$target⁩ میں سے ⁨$saved⁩';
  }

  @override
  String fbudGoalBarSpoken(String name, int percent) {
    return '⁨$name⁩: $percent فیصد بچت';
  }

  @override
  String fbudGoalLine(String name, int percent) {
    return '⁨$name⁩، $percent فیصد';
  }

  @override
  String get fbudHistoryClose => 'بند کریں';

  @override
  String get fbudHistoryError => 'ریکارڈ پڑھا نہیں جا سکا۔';

  @override
  String fbudHistoryTitle(String name) {
    return '⁨$name⁩: پچھلے مہینے';
  }

  @override
  String fbudInheritedFrom(DateTime month) {
    final intl.DateFormat monthDateFormat = intl.DateFormat.yMMMM(localeName);
    final String monthString = monthDateFormat.format(month);

    return 'حد $monthString سے آگے آئی ہے';
  }

  @override
  String get fbudLoadError =>
      'بجٹ پڑھے نہیں جا سکے۔ غلط رقم دکھانے کی بجائے کچھ نہیں دکھایا گیا۔';

  @override
  String get fbudLoadErrorTitle => 'بجٹ لوڈ نہیں ہو سکے';

  @override
  String get fbudMenuEdit => 'حد میں ترمیم';

  @override
  String fbudMenuGoToOrigin(String origin) {
    return '⁨$origin⁩ پر جائیں';
  }

  @override
  String get fbudMenuHistory => 'ریکارڈ';

  @override
  String get fbudMenuRemove => 'حد ہٹائیں';

  @override
  String fbudNoneThisMonth(String month) {
    return '⁨$month⁩ پر ابھی کوئی حد لاگو نہیں۔ ایک مقرر کریں، یا پچھلے مہینے کی حدیں نقل کریں۔';
  }

  @override
  String fbudOverallLine(String state, int percent) {
    return '⁨$state⁩: کل حد کا $percent فیصد استعمال ہو چکا';
  }

  @override
  String fbudPercentAndAlert(int percent, int alert) {
    return '$percent فیصد استعمال ہو چکا۔ $alert فیصد پر خبردار کرتا ہے۔';
  }

  @override
  String fbudRemoveInherited(String origin) {
    return 'یہ حد ⁨$origin⁩ سے آتی ہے۔ اسے وہیں ہٹائیں۔';
  }

  @override
  String fbudRowActions(String name) {
    return '⁨$name⁩ کے اعمال';
  }

  @override
  String fbudRowSpoken(String name, String state, String amounts) {
    return '⁨$name⁩۔ ⁨$state⁩۔ ⁨$amounts⁩';
  }

  @override
  String get fbudSave => 'محفوظ کریں';

  @override
  String get fbudSavingsError => 'بچت کے اہداف پڑھے نہیں جا سکے۔';

  @override
  String get fbudSavingsNone => 'اس کرنسی میں کوئی کھلا بچت کا ہدف نہیں۔';

  @override
  String get fbudSavingsTitle => 'بچت کے اہداف';

  @override
  String fbudSetLimitFor(String name) {
    return '⁨$name⁩ کی حد مقرر کریں';
  }

  @override
  String fbudSpentLeft(String spent, String limit, String left) {
    return '⁨$limit⁩ میں سے ⁨$spent⁩ خرچ ہوئے۔ ⁨$left⁩ باقی۔';
  }

  @override
  String fbudSpentOnly(String spent) {
    return '⁨$spent⁩ خرچ ہوئے۔ کوئی حد نہیں۔';
  }

  @override
  String fbudSpentOver(String spent, String limit, String over) {
    return '⁨$limit⁩ میں سے ⁨$spent⁩ خرچ ہوئے۔ ⁨$over⁩ زیادہ۔';
  }

  @override
  String get fbudStateAt => 'حد پر';

  @override
  String get fbudStateNear => 'حد کے قریب';

  @override
  String get fbudStateNoLimit => 'کوئی حد مقرر نہیں';

  @override
  String get fbudStateNoSpend => 'ابھی کوئی خرچ نہیں';

  @override
  String get fbudStateOver => 'بجٹ سے زیادہ';

  @override
  String get fbudStateUnder => 'ٹھیک چل رہا ہے';

  @override
  String fbudSuggestLine(String name, String limit) {
    return '⁨$name⁩: ⁨$limit⁩ ماہانہ';
  }

  @override
  String get fbudSuggestTitle => 'آپ کے پچھلے تین مہینوں کی بنیاد پر تجویز';

  @override
  String fbudSuggestUse(String name) {
    return '⁨$name⁩ کے لیے استعمال کریں';
  }

  @override
  String fbudSummarySpoken(
      String month, String spent, String budgeted, String state) {
    return '⁨$month⁩: ⁨$budgeted⁩ میں سے ⁨$spent⁩ خرچ ہوئے۔ ⁨$state⁩۔';
  }

  @override
  String fbudSummaryTitle(String month) {
    return '⁨$month⁩ کا بجٹ';
  }

  @override
  String get fbudThresholdHelp =>
      'حد کا اتنا حصہ خرچ ہوتے ہی بجٹ انتباہ دکھاتا ہے۔ 1 سے 100۔';

  @override
  String get fbudThresholdInvalid => '1 سے 100 تک پورا عدد لکھیں۔';

  @override
  String get fbudTitle => 'بجٹ';

  @override
  String fbudToastCopied(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count حدیں نقل ہو گئیں۔',
      one: 'ایک حد نقل ہو گئی۔',
    );
    return '$_temp0';
  }

  @override
  String get fbudToastRemoved => 'حد ہٹا دی گئی۔';

  @override
  String get fbudToastSaved => 'حد محفوظ ہو گئی۔';

  @override
  String get fbudTotalBudgeted => 'بجٹ شدہ';

  @override
  String get fbudTotalOver => 'زیادہ';

  @override
  String get fbudTotalRemaining => 'باقی';

  @override
  String get fbudTotalSpent => 'خرچ شدہ';

  @override
  String get fbudUnbudgetedHint =>
      'ایسے زمروں کا خرچ جن کی اس مہینے کوئی حد نہیں۔';

  @override
  String get fbudUnbudgetedTitle => 'بغیر حد کا خرچ';

  @override
  String fbudUnbudgetedTotal(String amount) {
    return 'بغیر حد کا خرچ: ⁨$amount⁩';
  }

  @override
  String get fbudUncategorised => 'کوئی زمرہ نہیں';

  @override
  String get fbudUnknownCategory => 'نامعلوم زمرہ';

  @override
  String get fbudSavingsAll => 'تمام بچت کے اہداف';

  @override
  String get fsavAccountEmpty =>
      'ابھی کسی اکاؤنٹ میں یہ کرنسی نہیں۔ اکاؤنٹس کے تحت ایک شامل کریں۔';

  @override
  String get fsavAccountHelp =>
      'چنیں کہ پیسے کہاں سے آتے ہیں، یا کہاں واپس جاتے ہیں۔ اکاؤنٹ کے بغیر صرف ہدف بدلتا ہے۔';

  @override
  String fsavAccountOption(String name, String balance) {
    return '⁨$name⁩، ⁨$balance⁩';
  }

  @override
  String fsavAccountOptionUnavailable(String name) {
    return '⁨$name⁩، بیلنس دستیاب نہیں';
  }

  @override
  String get fsavAchievedBadge => 'حاصل نشان زد';

  @override
  String get fsavAdd => 'نیا ہدف';

  @override
  String get fsavArchivedBadge => 'آرکائیو شدہ';

  @override
  String fsavArchivedNote(String name) {
    return '⁨$name⁩ آرکائیو ہے۔ ریکارڈ پھر بھی اس کے مقابل محفوظ ہے۔';
  }

  @override
  String get fsavAuditEmpty => 'کچھ بھی درست یا کالعدم نہیں ہوا۔';

  @override
  String get fsavAuditHide => 'درست اور کالعدم ریکارڈ چھپائیں';

  @override
  String fsavAuditReason(String reason) {
    return 'وجہ: ⁨$reason⁩';
  }

  @override
  String get fsavAuditReplaced => 'درستی سے بدل دیا گیا';

  @override
  String fsavAuditShow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count درست یا کالعدم ریکارڈ دکھائیں',
      one: '1 درست یا کالعدم ریکارڈ دکھائیں',
      zero: 'درست اور کالعدم ریکارڈ دکھائیں',
    );
    return '$_temp0';
  }

  @override
  String get fsavAuditVoided => 'حذف شدہ (کالعدم)';

  @override
  String fsavBelowZero(String account, String balance) {
    return '⁨$account⁩ صفر سے نیچے ہو جائے گا: ⁨$balance⁩۔ آپ پھر بھی محفوظ کر سکتے ہیں۔';
  }

  @override
  String get fsavCancel => 'منسوخ کریں';

  @override
  String fsavCardActions(String name) {
    return '⁨$name⁩ کے اعمال';
  }

  @override
  String fsavCardSpoken(String name, int percent, String saved, String target) {
    return '⁨$name⁩: $percent فیصد، ⁨$target⁩ میں سے ⁨$saved⁩ بچت';
  }

  @override
  String fsavContribTitleAdd(String name) {
    return '⁨$name⁩ میں شامل کریں';
  }

  @override
  String get fsavContribTitleEdit => 'ریکارڈ میں ترمیم';

  @override
  String fsavContribTitleWithdraw(String name) {
    return '⁨$name⁩ سے نکالیں';
  }

  @override
  String get fsavContribute => 'حصہ ڈالیں';

  @override
  String get fsavCorrectionNote =>
      'رقم، اکاؤنٹ یا تاریخ بدلنے سے درستی محفوظ ہوتی ہے۔ اصل ریکارڈ میں رہتا ہے۔';

  @override
  String get fsavDateHint => 'تاریخ نہیں';

  @override
  String fsavDaysLeft(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days دن باقی',
      one: '1 دن باقی',
    );
    return '$_temp0';
  }

  @override
  String get fsavDeleteBody =>
      'جس ہدف کا کوئی ریکارڈ نہ ہو وہ ہٹا دیا جاتا ہے۔ ریکارڈ والا ہدف حذف نہیں ہو سکتا؛ اس کی بجائے آرکائیو کریں۔';

  @override
  String get fsavDeleteConfirm => 'ہدف حذف کریں';

  @override
  String fsavDeleteTitle(String name) {
    return '⁨$name⁩ حذف کریں؟';
  }

  @override
  String get fsavDueToday => 'آج مقررہ ہے';

  @override
  String get fsavEmptyBody =>
      'ہدف وہ رقم ہے جس کے لیے آپ بچت کر رہے ہیں۔ آپ جو پیسے ڈالتے ہیں وہ آپ کے چنے ہوئے اکاؤنٹ سے نکلتے ہیں، تاکہ دونوں ساتھ ساتھ رہیں۔';

  @override
  String get fsavEmptyTitle => 'ابھی کوئی بچت کا ہدف نہیں';

  @override
  String get fsavFieldAccount => 'اکاؤنٹ';

  @override
  String fsavFieldAmount(String currency) {
    return 'رقم (⁨$currency⁩)';
  }

  @override
  String get fsavFieldDate => 'تاریخ';

  @override
  String get fsavFieldEmoji => 'ایموجی';

  @override
  String get fsavFieldName => 'ہدف کا نام';

  @override
  String get fsavFieldNote => 'نوٹ';

  @override
  String fsavFieldTarget(String currency) {
    return 'ہدف کی رقم (⁨$currency⁩)';
  }

  @override
  String get fsavFilterAchieved => 'حاصل';

  @override
  String get fsavFilterAll => 'سب';

  @override
  String get fsavFilterArchived => 'آرکائیو شدہ';

  @override
  String get fsavFilterEmpty => 'اس منظر میں کوئی ہدف نہیں۔';

  @override
  String get fsavFilterLabel => 'اہداف دکھائیں';

  @override
  String get fsavFilterOpen => 'کھلے';

  @override
  String get fsavFormResize => 'پینل چوڑا کریں';

  @override
  String get fsavFormTitleEdit => 'ہدف میں ترمیم';

  @override
  String get fsavFormTitleNew => 'نیا ہدف';

  @override
  String fsavFromAccount(String name) {
    return 'اکاؤنٹ: ⁨$name⁩';
  }

  @override
  String get fsavHistoryEmpty => 'ابھی کوئی ریکارڈ نہیں۔';

  @override
  String get fsavHistoryError => 'ریکارڈ پڑھا نہیں جا سکا۔';

  @override
  String fsavHistorySummary(String saved, String target) {
    return '⁨$target⁩ میں سے ⁨$saved⁩ بچت';
  }

  @override
  String fsavHistoryTitle(String name) {
    return '⁨$name⁩ کا ریکارڈ';
  }

  @override
  String get fsavKindContribution => 'حصہ';

  @override
  String get fsavKindWithdrawal => 'رقم نکلوانا';

  @override
  String get fsavLoadError =>
      'اہداف پڑھے نہیں جا سکے۔ غلط رقم دکھانے کی بجائے کچھ نہیں دکھایا گیا۔';

  @override
  String get fsavLoadErrorTitle => 'بچت کے اہداف لوڈ نہیں ہو سکے';

  @override
  String get fsavMarkAchieved => 'حاصل نشان زد کریں';

  @override
  String get fsavMarkEdited => 'ترمیم شدہ';

  @override
  String get fsavMarkReversal => 'الٹ';

  @override
  String get fsavMarkReversed => 'الٹائی گئی';

  @override
  String get fsavMenuArchive => 'آرکائیو کریں';

  @override
  String get fsavMenuDelete => 'ہدف حذف کریں';

  @override
  String get fsavMenuDeleteRecord => 'حذف کریں';

  @override
  String get fsavMenuEdit => 'ترمیم کریں';

  @override
  String get fsavMenuHistory => 'ریکارڈ';

  @override
  String get fsavMenuMarkAchieved => 'حاصل نشان زد کریں';

  @override
  String get fsavMenuReopen => 'دوبارہ کھولیں';

  @override
  String get fsavMenuReverse => 'الٹائیں (ناکام)';

  @override
  String get fsavMenuUnarchive => 'آرکائیو ہٹائیں';

  @override
  String get fsavNameNeeded => 'ہدف کا نام لکھیں۔';

  @override
  String get fsavNoAccount => 'کوئی اکاؤنٹ نہیں';

  @override
  String get fsavNoAccountRecord => 'کوئی اکاؤنٹ نہیں بدلا';

  @override
  String get fsavOptional => 'اختیاری';

  @override
  String fsavOverWithdraw(String goal) {
    return 'یہ ⁨$goal⁩ میں موجود رقم سے زیادہ نکالتا ہے۔ یہ درج ہو جاتا ہے، اکاؤنٹ کو پوری رقم واپس ملتی ہے، اور ہدف صفر سے نیچے دکھایا جاتا ہے۔';
  }

  @override
  String fsavOverWithdrawnNote(String saved) {
    return 'بچت سے زیادہ نکالا گیا: ⁨$saved⁩۔';
  }

  @override
  String fsavOverdue(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days دن کی تاخیر',
      one: '1 دن کی تاخیر',
    );
    return '$_temp0';
  }

  @override
  String fsavPercentShort(int percent) {
    return '$percent%';
  }

  @override
  String fsavPreviewAccount(String account, String change, String after) {
    return '⁨$account⁩: ⁨$change⁩، بعد میں بیلنس ⁨$after⁩';
  }

  @override
  String get fsavPreviewEmpty => 'یہ دیکھنے کے لیے رقم لکھیں کہ کیا بدلتا ہے۔';

  @override
  String fsavPreviewGoal(String goal, String change, String after) {
    return '⁨$goal⁩: ⁨$change⁩، بعد میں بچت ⁨$after⁩';
  }

  @override
  String get fsavPreviewNoAccount =>
      'کوئی اکاؤنٹ نہیں چنا، اس لیے کوئی اکاؤنٹ نہیں بدلتا۔';

  @override
  String get fsavPreviewTitle => 'اس سے کیا بدلتا ہے';

  @override
  String get fsavPreviewUnavailable =>
      'اکاؤنٹ کا بیلنس پڑھا نہیں جا سکا، اس لیے اس پر اثر نہیں دکھایا گیا۔';

  @override
  String get fsavReachedNote => 'ہدف حاصل ہو گیا۔';

  @override
  String fsavRecordActions(String record) {
    return '⁨$record⁩ کے اعمال';
  }

  @override
  String get fsavRecordHasReversal =>
      'اس ریکارڈ کی الٹ موجود ہے۔ پہلے الٹ کو کالعدم کریں۔';

  @override
  String fsavRecordLine(String date, String kind, String amount) {
    return '⁨$date⁩، ⁨$kind⁩، ⁨$amount⁩';
  }

  @override
  String fsavRemaining(String amount) {
    return '⁨$amount⁩ باقی';
  }

  @override
  String fsavRequiredMonthly(String amount) {
    return 'وقت پر پہنچنے کے لیے ہر مہینے ⁨$amount⁩ بچائیں۔';
  }

  @override
  String get fsavRestore => 'بحال کریں';

  @override
  String get fsavReverseAlready => 'اس ریکارڈ کو پہلے ہی الٹایا جا چکا ہے۔';

  @override
  String fsavReverseBodyContribution(String amount, String goal) {
    return '⁨$goal⁩ میں جانے والے ⁨$amount⁩ واپس آ گئے (منتقلی ناکام ہوئی)۔ ایک جڑا ہوا الٹا ریکارڈ شامل ہوتا ہے؛ دونوں ریکارڈ میں رہتے ہیں اور اکاؤنٹ کو پیسے واپس مل جاتے ہیں۔';
  }

  @override
  String fsavReverseBodyWithdrawal(String amount, String goal) {
    return '⁨$goal⁩ سے نکلنے والے ⁨$amount⁩ پہنچے نہیں (منتقلی ناکام ہوئی)۔ ایک جڑا ہوا الٹا ریکارڈ شامل ہوتا ہے؛ دونوں ریکارڈ میں رہتے ہیں۔';
  }

  @override
  String get fsavReverseConfirm => 'الٹائیں';

  @override
  String get fsavReverseOfReversal =>
      'الٹ کو الٹایا نہیں جا سکتا۔ اس کی بجائے نیا حصہ درج کریں۔';

  @override
  String get fsavReverseTitle => 'اس ریکارڈ کو الٹائیں؟';

  @override
  String fsavRingSpoken(int percent) {
    return 'ہدف کا $percent فیصد بچ چکا';
  }

  @override
  String get fsavSave => 'محفوظ کریں';

  @override
  String fsavSavedOf(String saved, String target) {
    return '⁨$target⁩ میں سے ⁨$saved⁩';
  }

  @override
  String fsavTargetDate(String date) {
    return 'ہدف کی تاریخ ⁨$date⁩';
  }

  @override
  String get fsavTitle => 'بچت کے اہداف';

  @override
  String get fsavToastAchieved => 'حاصل نشان زد ہو گیا۔';

  @override
  String get fsavToastArchived => 'ہدف آرکائیو ہو گیا۔';

  @override
  String fsavToastBelowZero(String account, String balance) {
    return '⁨$account⁩ اب صفر سے نیچے ہے: ⁨$balance⁩۔';
  }

  @override
  String fsavToastBoth(
      String account, String accountChange, String goal, String goalChange) {
    return 'محفوظ ہو گیا۔ ⁨$account⁩ ⁨$accountChange⁩، ⁨$goal⁩ ⁨$goalChange⁩۔';
  }

  @override
  String get fsavToastCorrected =>
      'درستی کے طور پر محفوظ ہو گیا۔ اصل ریکارڈ میں رہتا ہے۔';

  @override
  String get fsavToastDeleted => 'ہدف حذف ہو گیا۔';

  @override
  String get fsavToastGoalCreated => 'ہدف بن گیا۔';

  @override
  String fsavToastGoalOnly(String goal, String goalChange) {
    return 'محفوظ ہو گیا۔ ⁨$goal⁩ ⁨$goalChange⁩۔ کوئی اکاؤنٹ نہیں بدلا۔';
  }

  @override
  String get fsavToastGoalSaved => 'ہدف محفوظ ہو گیا۔';

  @override
  String get fsavToastNoteSaved => 'نوٹ محفوظ ہو گیا۔';

  @override
  String get fsavToastReopened => 'ہدف دوبارہ کھل گیا۔';

  @override
  String get fsavToastRestored => 'ریکارڈ بحال ہو گیا۔';

  @override
  String get fsavToastReversed => 'الٹ درج ہو گئی۔';

  @override
  String get fsavToastUnarchived => 'ہدف کا آرکائیو ہٹ گیا۔';

  @override
  String get fsavToastVoided =>
      'ریکارڈ حذف ہو گیا۔ یہ تاریخچے میں رکھا گیا ہے۔';

  @override
  String get fsavUndoVoidReason => 'واپس کیا گیا';

  @override
  String fsavVoidBody(String amount, String goal) {
    return '⁨$goal⁩ کے لیے ⁨$amount⁩۔\n\nحذف کرنا ریکارڈ کو کالعدم کر دیتا ہے: یہ ہدف اور اکاؤنٹ میں شمار ہونا بند ہو جاتا ہے، اور ریکارڈ میں رہتا ہے جہاں سے آپ اسے بحال کر سکتے ہیں۔';
  }

  @override
  String get fsavVoidConfirm => 'حذف کریں';

  @override
  String get fsavVoidReason => 'وجہ';

  @override
  String get fsavVoidTitle => 'یہ ریکارڈ حذف کریں؟';

  @override
  String get fsavWithdraw => 'رقم نکالیں';

  @override
  String get fsavWithdrawNothing => 'ابھی نکالنے کے لیے کچھ بچایا نہیں گیا۔';

  @override
  String get fdebtAccountEmpty =>
      'ابھی کسی اکاؤنٹ میں یہ کرنسی نہیں۔ اکاؤنٹس کے تحت ایک شامل کریں۔';

  @override
  String get fdebtAccountHelpIn =>
      'وہ اکاؤنٹ چنیں جس میں پیسے آتے ہیں۔ اکاؤنٹ کے بغیر صرف قرض بدلتا ہے۔';

  @override
  String get fdebtAccountHelpOut =>
      'وہ اکاؤنٹ چنیں جس سے پیسے جاتے ہیں۔ اکاؤنٹ کے بغیر صرف قرض بدلتا ہے۔';

  @override
  String fdebtAccountOption(String name, String balance) {
    return '⁨$name⁩، ⁨$balance⁩';
  }

  @override
  String fdebtAccountOptionUnavailable(String name) {
    return '⁨$name⁩، بیلنس دستیاب نہیں';
  }

  @override
  String get fdebtAdd => 'نیا قرض';

  @override
  String get fdebtAuditEmpty => 'کچھ بھی درست یا کالعدم نہیں ہوا۔';

  @override
  String get fdebtAuditHide => 'درست اور کالعدم ادائیگیاں چھپائیں';

  @override
  String fdebtAuditLine(String date, String amount) {
    return '⁨$date⁩، ⁨$amount⁩';
  }

  @override
  String fdebtAuditReason(String reason) {
    return 'وجہ: ⁨$reason⁩';
  }

  @override
  String get fdebtAuditReplaced => 'درستی سے بدل دی گئی';

  @override
  String fdebtAuditShow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count درست یا کالعدم ادائیگیاں دکھائیں',
      one: '1 درست یا کالعدم ادائیگی دکھائیں',
      zero: 'درست اور کالعدم ادائیگیاں دکھائیں',
    );
    return '$_temp0';
  }

  @override
  String get fdebtAuditVoided => 'حذف شدہ (کالعدم)';

  @override
  String get fdebtBackToDebts => 'تمام قرض';

  @override
  String fdebtBarSpoken(int percent) {
    return '$percent فیصد ادا ہو چکا';
  }

  @override
  String fdebtBelowZero(String account, String balance) {
    return '⁨$account⁩ صفر سے نیچے ہو جائے گا: ⁨$balance⁩۔ آپ پھر بھی محفوظ کر سکتے ہیں۔';
  }

  @override
  String get fdebtBorrowedChoice => 'میں نے قرض لیا';

  @override
  String get fdebtCancel => 'منسوخ کریں';

  @override
  String fdebtCardActions(String name) {
    return '⁨$name⁩ کے اعمال';
  }

  @override
  String fdebtCardSpoken(String name, String original, String left) {
    return '⁨$name⁩: ⁨$original⁩، ⁨$left⁩ باقی';
  }

  @override
  String get fdebtColAccount => 'اکاؤنٹ';

  @override
  String get fdebtColAmount => 'رقم';

  @override
  String get fdebtColDate => 'تاریخ';

  @override
  String get fdebtColLeft => 'بعد میں باقی';

  @override
  String get fdebtColNote => 'نوٹ';

  @override
  String get fdebtCorrectionNote =>
      'رقم، اکاؤنٹ یا تاریخ بدلنے سے درستی محفوظ ہوتی ہے۔ اصل ریکارڈ میں رہتا ہے۔';

  @override
  String get fdebtCurrencyLabel => 'کرنسی';

  @override
  String get fdebtCurrencyLocked => 'قرض بن جانے کے بعد کرنسی نہیں بدل سکتی۔';

  @override
  String fdebtDateLine(String date) {
    return '⁨$date⁩ سے';
  }

  @override
  String get fdebtDeleteBlocked =>
      'جس قرض میں ادائیگیاں ہوں وہ حذف نہیں ہو سکتا۔ اس کی بجائے اسے ادا شدہ نشان زد کریں۔';

  @override
  String get fdebtDeleteBody =>
      'جس قرض میں کوئی ادائیگی نہ ہو وہ ہٹا دیا جاتا ہے۔ جس میں ادائیگیاں ہوں وہ حذف نہیں ہو سکتا؛ اس کی بجائے اسے ادا شدہ نشان زد کریں۔';

  @override
  String get fdebtDeleteConfirm => 'قرض حذف کریں';

  @override
  String fdebtDeleteTitle(String person) {
    return '⁨$person⁩ کے ساتھ قرض حذف کریں؟';
  }

  @override
  String get fdebtDirectionBorrowed => 'جو پیسے آپ نے قرض لیے';

  @override
  String get fdebtDirectionLent => 'جو پیسے آپ نے قرض دیے';

  @override
  String get fdebtDirectionLocked => 'قرض بن جانے کے بعد سمت نہیں بدل سکتی۔';

  @override
  String get fdebtEmptyBorrowed =>
      'کچھ قرض نہیں لیا۔ جب آپ پیسے قرض لیں تو قرض شامل کریں۔';

  @override
  String get fdebtEmptyHint =>
      'ابھی کوئی قرض نہیں۔ جب آپ پیسے قرض دیں یا لیں تو ایک شامل کریں؛ پھر ادائیگیاں باقی رقم کم کرتی ہیں۔';

  @override
  String get fdebtEmptyLent =>
      'کسی کو قرض نہیں دیا۔ جب آپ پیسے قرض دیں تو قرض شامل کریں۔';

  @override
  String get fdebtFieldAccountIn => 'جس اکاؤنٹ میں ادا ہوئی';

  @override
  String get fdebtFieldAccountOut => 'جس اکاؤنٹ سے ادا ہوئی';

  @override
  String fdebtFieldAmount(String currency) {
    return 'رقم (⁨$currency⁩)';
  }

  @override
  String get fdebtFieldDate => 'تاریخ';

  @override
  String get fdebtFieldDescription => 'کس لیے تھا';

  @override
  String get fdebtFieldDirection => 'سمت';

  @override
  String get fdebtFieldNote => 'نوٹ';

  @override
  String get fdebtFieldPersonBorrowed => 'جس سے قرض لیا';

  @override
  String get fdebtFieldPersonLent => 'جسے قرض دیا';

  @override
  String fdebtFieldRepayAmount(String currency) {
    return 'ادائیگی (⁨$currency⁩)';
  }

  @override
  String get fdebtFigureLeft => 'باقی';

  @override
  String get fdebtFigureOriginal => 'اصل';

  @override
  String get fdebtFigurePaid => 'ادا شدہ';

  @override
  String get fdebtFilterAll => 'سب';

  @override
  String get fdebtFilterLabel => 'قرض دکھائیں';

  @override
  String get fdebtFilterOpen => 'کھلے';

  @override
  String get fdebtFilterSettled => 'ادا شدہ';

  @override
  String get fdebtFormResize => 'پینل چوڑا کریں';

  @override
  String get fdebtFormTitleEdit => 'قرض میں ترمیم';

  @override
  String get fdebtFormTitleNew => 'نیا قرض';

  @override
  String get fdebtGoneBody =>
      'ہو سکتا ہے اسے کسی دوسرے آلے پر حذف کر دیا گیا ہو۔';

  @override
  String get fdebtGoneTitle => 'یہ قرض اب موجود نہیں';

  @override
  String get fdebtGroupBorrowed => 'جو پیسے آپ نے قرض لیے';

  @override
  String get fdebtGroupLent => 'جو پیسے آپ نے قرض دیے';

  @override
  String get fdebtLeft => 'باقی';

  @override
  String fdebtLeftAfter(String amount) {
    return 'اس کے بعد ⁨$amount⁩ باقی';
  }

  @override
  String get fdebtLentChoice => 'میں نے قرض دیا';

  @override
  String get fdebtLoadError =>
      'قرض پڑھے نہیں جا سکے۔ غلط رقم دکھانے کی بجائے کچھ نہیں دکھایا گیا۔';

  @override
  String get fdebtLoadErrorTitle => 'قرض لوڈ نہیں ہو سکے';

  @override
  String get fdebtMarkEdited => 'ترمیم شدہ';

  @override
  String get fdebtMarkReversal => 'الٹ';

  @override
  String get fdebtMarkReversed => 'الٹائی گئی';

  @override
  String get fdebtMenuDelete => 'قرض حذف کریں';

  @override
  String get fdebtMenuDeletePayment => 'حذف کریں';

  @override
  String get fdebtMenuEdit => 'ترمیم کریں';

  @override
  String get fdebtMenuEditPayment => 'ترمیم کریں';

  @override
  String get fdebtMenuReminder => 'یاد دہانی کا نوٹ کاپی کریں';

  @override
  String get fdebtMenuReopen => 'دوبارہ کھولیں';

  @override
  String get fdebtMenuReverse => 'الٹائیں (ناکام)';

  @override
  String get fdebtMenuSettle => 'ادا شدہ نشان زد کریں';

  @override
  String get fdebtNoAccount => 'کوئی اکاؤنٹ نہیں';

  @override
  String get fdebtNoAccountRecord => 'کوئی اکاؤنٹ نہیں بدلا';

  @override
  String get fdebtNoMoney =>
      'قرض شامل کرنے سے کوئی اکاؤنٹ نہیں ہلتا۔ صرف ادائیگی ہلا سکتی ہے۔';

  @override
  String get fdebtNoPerson => 'کوئی نام نہیں';

  @override
  String get fdebtNoneShownBorrowed =>
      'اس منظر سے کوئی لیا ہوا قرض میل نہیں کھاتا۔';

  @override
  String get fdebtNoneShownLent =>
      'اس منظر سے کوئی دیا ہوا قرض میل نہیں کھاتا۔';

  @override
  String fdebtOfOriginal(String amount) {
    return '⁨$amount⁩ میں سے';
  }

  @override
  String get fdebtOpen => 'کھلا';

  @override
  String get fdebtOptional => 'اختیاری';

  @override
  String get fdebtOriginalBelowPaid =>
      'رقم اس سے کم نہیں ہو سکتی جو پہلے ہی ادا ہو چکی ہے۔';

  @override
  String fdebtOverpaidNote(String amount) {
    return '⁨$amount⁩ زیادہ ادا ہوئے۔';
  }

  @override
  String get fdebtOverpayAllow => 'پھر بھی زائد ادائیگی کے طور پر درج کریں';

  @override
  String fdebtOverpayBlocked(String extra, String left) {
    return 'یہ باقی ⁨$left⁩ سے ⁨$extra⁩ زیادہ ہے۔ رقم کم کریں، یا اسے زائد ادائیگی کے طور پر درج کریں۔';
  }

  @override
  String fdebtPaidLine(int percent, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ادائیگیاں',
      one: '1 ادائیگی',
      zero: 'کوئی ادائیگی نہیں',
    );
    return '$percent فیصد ادا ہو چکا، $_temp0';
  }

  @override
  String fdebtPaymentSpoken(String date, String amount, String left) {
    return '⁨$date⁩: ⁨$amount⁩، بعد میں ⁨$left⁩ باقی';
  }

  @override
  String fdebtPreviewAccount(String account, String change, String after) {
    return '⁨$account⁩: ⁨$change⁩، بعد میں بیلنس ⁨$after⁩';
  }

  @override
  String get fdebtPreviewEmpty => 'یہ دیکھنے کے لیے رقم لکھیں کہ کیا بدلتا ہے۔';

  @override
  String get fdebtPreviewNoAccount =>
      'کوئی اکاؤنٹ نہیں چنا، اس لیے کوئی اکاؤنٹ نہیں بدلتا۔';

  @override
  String fdebtPreviewRemaining(String person, String before, String after) {
    return '⁨$person⁩: ابھی ⁨$before⁩ باقی، اس ادائیگی کے بعد ⁨$after⁩ باقی';
  }

  @override
  String get fdebtPreviewTitle => 'اس سے کیا بدلتا ہے';

  @override
  String get fdebtPreviewUnavailable =>
      'بیلنس پڑھے نہیں جا سکے، اس لیے اس ادائیگی کا اثر نہیں دکھایا گیا۔';

  @override
  String fdebtRecordActions(String record) {
    return '⁨$record⁩ کے اعمال';
  }

  @override
  String get fdebtRecordHasReversal =>
      'اس ادائیگی کی الٹ موجود ہے۔ پہلے الٹ کو کالعدم کریں۔';

  @override
  String get fdebtRecordPayment => 'ادائیگی درج کریں';

  @override
  String get fdebtReminderHint =>
      'یاد دہانی اسی آلے پر رکھا ہوا ایک نوٹ ہے۔ کسی کو کچھ نہیں بھیجا جاتا۔';

  @override
  String fdebtReminderText(String person, String amount, String date) {
    return '⁨$person⁩ کے لیے یاد دہانی: ⁨$date⁩ سے ⁨$amount⁩ اب بھی واجب الادا ہیں۔';
  }

  @override
  String get fdebtRepayTitleEdit => 'ادائیگی میں ترمیم';

  @override
  String get fdebtRepayTitleNew => 'ادائیگی درج کریں';

  @override
  String get fdebtRepaymentsEmpty => 'ابھی کوئی ادائیگی نہیں۔';

  @override
  String get fdebtRepaymentsError => 'ادائیگیاں پڑھی نہیں جا سکیں۔';

  @override
  String get fdebtRepaymentsTitle => 'ادائیگیاں';

  @override
  String get fdebtRestore => 'بحال کریں';

  @override
  String get fdebtReverseAlready => 'اس ادائیگی کو پہلے ہی الٹایا جا چکا ہے۔';

  @override
  String fdebtReverseBody(String amount) {
    return '⁨$amount⁩ ادا ہوئے اور پہنچے نہیں (ادائیگی ناکام ہوئی)۔ ایک جڑا ہوا الٹا ریکارڈ شامل ہوتا ہے؛ دونوں ریکارڈ میں رہتے ہیں اور قرض دوبارہ بڑھ جاتا ہے۔';
  }

  @override
  String get fdebtReverseConfirm => 'الٹائیں';

  @override
  String get fdebtReverseOfReversal =>
      'الٹ کو الٹایا نہیں جا سکتا۔ اس کی بجائے نئی ادائیگی درج کریں۔';

  @override
  String get fdebtReverseTitle => 'اس ادائیگی کو الٹائیں؟';

  @override
  String get fdebtSave => 'محفوظ کریں';

  @override
  String fdebtSettleBody(String left) {
    return '⁨$left⁩ اب بھی واجب الادا ہیں۔ ادا شدہ نشان زد کرنے سے اسے واجب الادا شمار کرنا بند ہو جاتا ہے۔ ادائیگیاں ریکارڈ میں رہتی ہیں۔';
  }

  @override
  String get fdebtSettleConfirm => 'ادا شدہ نشان زد کریں';

  @override
  String get fdebtSettleTitle => 'اس قرض کو ادا شدہ نشان زد کریں؟';

  @override
  String get fdebtSettled => 'ادا شدہ';

  @override
  String fdebtSettledForgiven(String left) {
    return '⁨$left⁩ باقی ہونے پر ادا شدہ نشان زد';
  }

  @override
  String get fdebtSortLabel => 'ترتیب';

  @override
  String get fdebtSortLargest => 'سب سے زیادہ باقی';

  @override
  String get fdebtSortNewest => 'نئے';

  @override
  String get fdebtSortOldest => 'پرانے';

  @override
  String get fdebtTitle => 'قرض';

  @override
  String fdebtToastBelowZero(String account, String balance) {
    return '⁨$account⁩ اب صفر سے نیچے ہے: ⁨$balance⁩۔';
  }

  @override
  String get fdebtToastCorrected =>
      'درستی کے طور پر محفوظ ہو گیا۔ اصل ریکارڈ میں رہتا ہے۔';

  @override
  String get fdebtToastCreated => 'قرض شامل ہو گیا۔';

  @override
  String get fdebtToastDeleted => 'قرض حذف ہو گیا۔';

  @override
  String get fdebtToastNoteSaved => 'نوٹ محفوظ ہو گیا۔';

  @override
  String fdebtToastPaid(String amount, String account, String change) {
    return '⁨$amount⁩ کی ادائیگی محفوظ ہو گئی۔ ⁨$account⁩ ⁨$change⁩۔';
  }

  @override
  String fdebtToastPaidNoAccount(String amount) {
    return '⁨$amount⁩ کی ادائیگی محفوظ ہو گئی۔ کوئی اکاؤنٹ نہیں بدلا۔';
  }

  @override
  String get fdebtToastReminderCopied => 'یاد دہانی کا نوٹ کاپی ہو گیا۔';

  @override
  String get fdebtToastReopened => 'قرض دوبارہ کھل گیا۔';

  @override
  String get fdebtToastRestored => 'ادائیگی بحال ہو گئی۔';

  @override
  String get fdebtToastReversed => 'الٹ درج ہو گئی۔';

  @override
  String get fdebtToastSaved => 'قرض محفوظ ہو گیا۔';

  @override
  String get fdebtToastSettled => 'ادا شدہ نشان زد ہو گیا۔';

  @override
  String get fdebtToastVoided =>
      'ادائیگی حذف ہو گئی۔ یہ ریکارڈ میں رکھی گئی ہے۔';

  @override
  String get fdebtTotalNet => 'خالص پوزیشن';

  @override
  String get fdebtTotalOwedToYou => 'آپ کے واجبات وصول طلب';

  @override
  String get fdebtTotalYouOwe => 'آپ پر واجب الادا';

  @override
  String fdebtTotalsSpoken(String owed, String owe, String net) {
    return 'آپ کے واجبات وصول طلب ⁨$owed⁩۔ آپ پر واجب الادا ⁨$owe⁩۔ خالص ⁨$net⁩۔';
  }

  @override
  String get fdebtUndoVoidReason => 'واپس کیا گیا';

  @override
  String fdebtVoidBody(String amount) {
    return '⁨$amount⁩۔\n\nحذف کرنا ادائیگی کو کالعدم کر دیتا ہے: یہ شمار ہونا بند ہو جاتی ہے، باقی رقم دوسری ادائیگیوں سے دوبارہ نکالی جاتی ہے، اور یہ ریکارڈ میں رہتی ہے جہاں سے آپ اسے بحال کر سکتے ہیں۔';
  }

  @override
  String get fdebtVoidConfirm => 'حذف کریں';

  @override
  String get fdebtVoidReason => 'وجہ';

  @override
  String get fdebtVoidTitle => 'یہ ادائیگی حذف کریں؟';

  @override
  String get frcptAdd => 'رسید شامل کریں';

  @override
  String get frcptAddPickTitle => 'تصویر یا PDF چنیں';

  @override
  String get frcptAllCategories => 'تمام زمرے';

  @override
  String get frcptCancel => 'منسوخ کریں';

  @override
  String get frcptChooseError => 'لین دین پڑھے نہیں جا سکے۔';

  @override
  String get frcptChooseNoMatch => 'اس تلاش سے کوئی لین دین میل نہیں کھاتا۔';

  @override
  String get frcptChooseNone => 'ابھی رسید لگانے کے لیے کوئی لین دین نہیں۔';

  @override
  String frcptChooseOption(String title, String date, String amount) {
    return '⁨$title⁩، ⁨$date⁩، ⁨$amount⁩';
  }

  @override
  String get frcptChooseSearch => 'لین دین تلاش کریں';

  @override
  String get frcptChooseTitle => 'کس لین دین سے لگائیں؟';

  @override
  String get frcptDamaged => 'فائل خراب';

  @override
  String get frcptDamagedHelp => 'محفوظ شدہ فائل وہ نہیں جو شامل کی گئی تھی۔';

  @override
  String get frcptEmptyBody =>
      'جو تصاویر اور PDF آپ لین دین کے ساتھ لگاتے ہیں وہ یہاں، اسی آلے پر رکھی جاتی ہیں۔ ایک شامل کریں، یا لین دین درج کرتے وقت لگائیں۔';

  @override
  String get frcptEmptyTitle => 'کوئی رسید محفوظ نہیں';

  @override
  String get frcptExport => 'تمام رسیدیں ایکسپورٹ کریں';

  @override
  String frcptExportFileName(DateTime date) {
    final intl.DateFormat dateDateFormat =
        intl.DateFormat('yyyy-MM-dd', localeName);
    final String dateString = dateDateFormat.format(date);

    return 'receipts-$dateString.zip';
  }

  @override
  String get frcptExportNone => 'ایکسپورٹ کرنے کے لیے رسید کی کوئی فائل نہیں۔';

  @override
  String get frcptExportTooBig =>
      'رسیدیں ایک فائل میں ایکسپورٹ کرنے کے لیے بہت بڑی ہیں۔ کچھ ہٹائیں، یا چھوٹا سیٹ ایکسپورٹ کریں۔';

  @override
  String get frcptExporting => 'ایکسپورٹ ہو رہی ہے...';

  @override
  String get frcptExportingReason => 'ایکسپورٹ پہلے ہی تیار ہو رہی ہے۔';

  @override
  String frcptFileLine(String size) {
    return 'فائل: ⁨$size⁩';
  }

  @override
  String get frcptFilterCategory => 'زمرہ';

  @override
  String get frcptFilterClear => 'فلٹر صاف کریں';

  @override
  String get frcptFilterFrom => 'تاریخ سے';

  @override
  String get frcptFilterTo => 'تاریخ تک';

  @override
  String get frcptLoadError => 'رسیدیں پڑھی نہیں جا سکیں۔';

  @override
  String get frcptLoadErrorTitle => 'رسیدیں لوڈ نہیں ہو سکیں';

  @override
  String get frcptMenuOpen => 'پورے سائز میں دیکھیں';

  @override
  String get frcptMissing => 'فائل غائب';

  @override
  String get frcptMissingHelp => 'رسید درج ہے مگر اس کی فائل اس آلے پر نہیں۔';

  @override
  String get frcptNoMatchBody => 'کوئی رسید تلاش اور فلٹر سے میل نہیں کھاتی۔';

  @override
  String get frcptNoMatchTitle => 'کوئی میل کھاتی رسید نہیں';

  @override
  String get frcptNoPreview => 'پیش منظر نہیں';

  @override
  String frcptOpen(String receipt) {
    return 'پورے سائز میں کھولیں: ⁨$receipt⁩';
  }

  @override
  String get frcptPanelResize => 'پینل چوڑا کریں';

  @override
  String get frcptPdf => 'PDF';

  @override
  String get frcptRemove => 'ہٹائیں';

  @override
  String frcptRemoveBody(String transaction) {
    return 'رسید ⁨$transaction⁩ سے ہٹا دی جاتی ہے۔ لین دین نہیں بدلتا۔';
  }

  @override
  String get frcptRemoveConfirm => 'رسید ہٹائیں';

  @override
  String get frcptRemoveTitle => 'یہ رسید ہٹائیں؟';

  @override
  String get frcptRepair => 'مرمت کریں';

  @override
  String get frcptRepairFailed =>
      'فائل شامل ہو گئی، مگر پھر بھی میل نہیں کھاتی۔';

  @override
  String get frcptRepairPickTitle => 'رسید کی اصل فائل چنیں';

  @override
  String get frcptRepairWrongFile =>
      'یہ وہی فائل نہیں ہے۔ اصل تصویر یا PDF چنیں۔';

  @override
  String get frcptSaveCopy => 'نقل محفوظ کریں';

  @override
  String get frcptSearch => 'رسیدیں تلاش کریں';

  @override
  String get frcptSearchClear => 'تلاش صاف کریں';

  @override
  String frcptSizeBytes(String value) {
    return '⁨$value⁩ بائٹس';
  }

  @override
  String frcptSizeGb(String value) {
    return '⁨$value⁩ GB';
  }

  @override
  String frcptSizeKb(String value) {
    return '⁨$value⁩ KB';
  }

  @override
  String frcptSizeMb(String value) {
    return '⁨$value⁩ MB';
  }

  @override
  String frcptStorage(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'رسید کی $count فائلیں، ⁨$size⁩ استعمال ہو رہا ہے',
      one: 'رسید کی 1 فائل، ⁨$size⁩ استعمال ہو رہا ہے',
      zero: 'رسید کی کوئی فائل نہیں',
    );
    return '$_temp0';
  }

  @override
  String get frcptStorageError => 'استعمال شدہ جگہ پڑھی نہیں جا سکی۔';

  @override
  String frcptTileActions(String title) {
    return '⁨$title⁩ کے اعمال';
  }

  @override
  String get frcptTileError => 'پڑھی نہیں جا سکی';

  @override
  String frcptTileSpoken(String title, String date, String amount) {
    return '⁨$title⁩، ⁨$date⁩، ⁨$amount⁩';
  }

  @override
  String get frcptTitle => 'رسیدیں';

  @override
  String get frcptToastAdded => 'رسید شامل ہو گئی۔';

  @override
  String get frcptToastCopied => 'نقل محفوظ ہو گئی۔';

  @override
  String frcptToastExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count رسیدیں ایکسپورٹ ہوئیں۔',
      one: '1 رسید ایکسپورٹ ہوئی۔',
    );
    return '$_temp0';
  }

  @override
  String frcptToastExportedSkipped(int count, int skipped) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count رسیدیں',
      one: '1 رسید',
    );
    String _temp1 = intl.Intl.pluralLogic(
      skipped,
      locale: localeName,
      other: '$skipped شامل نہیں ہو سکیں کیونکہ ان کی فائلیں غائب یا خراب ہیں۔',
      one: '1 شامل نہیں ہو سکی کیونکہ اس کی فائل غائب یا خراب ہے۔',
    );
    return '$_temp0 ایکسپورٹ ہوئیں۔ $_temp1';
  }

  @override
  String get frcptToastRemoved => 'رسید ہٹا دی گئی۔';

  @override
  String get frcptToastRepaired => 'فائل واپس آ گئی۔';

  @override
  String get frcptTooLarge =>
      'وہ فائل 10 MB سے بڑی ہے۔ چھوٹی تصویر یا PDF چنیں۔';

  @override
  String get frcptTransactionChanged =>
      'وہ لین دین درست یا حذف کیا جا چکا ہے۔ اس کا موجودہ ورژن چنیں۔';

  @override
  String frcptViewerCounter(int index, int total, String date) {
    return '$total میں سے $index، ⁨$date⁩';
  }

  @override
  String frcptViewerImage(String title) {
    return '⁨$title⁩ کی رسید';
  }

  @override
  String get frcptViewerNext => 'اگلی رسید';

  @override
  String get frcptViewerNoPreview =>
      'یہ فائل یہاں نہیں دکھائی جا سکتی۔ کسی اور ایپ میں کھولنے کے لیے نقل محفوظ کریں۔';

  @override
  String get frcptViewerPrevious => 'پچھلی رسید';

  @override
  String frcptViewerTitle(String title) {
    return 'رسید: ⁨$title⁩';
  }

  @override
  String get frcptWrongType => 'تصویر (JPEG، PNG، WebP، HEIC) یا PDF چنیں۔';

  @override
  String get fdashAddTransaction => 'لین دین شامل کریں';

  @override
  String get fdashAllAccounts => 'تمام اکاؤنٹس';

  @override
  String fdashBarsSpoken(String income, String expense) {
    return 'آمدنی ⁨$income⁩، خرچ ⁨$expense⁩';
  }

  @override
  String get fdashBudgetsClear => 'کسی بجٹ پر توجہ کی ضرورت نہیں۔';

  @override
  String fdashBudgetsMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'اور $count مزید',
      one: 'اور 1 مزید',
    );
    return '$_temp0';
  }

  @override
  String get fdashBudgetsNone =>
      'اس مہینے کا کوئی بجٹ نہیں۔ اپنی کارکردگی دیکھنے کے لیے حدیں مقرر کریں۔';

  @override
  String fdashBudgetsOverall(String state, String spent, String budgeted) {
    return '⁨$state⁩: ⁨$budgeted⁩ میں سے ⁨$spent⁩ خرچ ہوئے';
  }

  @override
  String get fdashBudgetsTitle => 'بجٹ';

  @override
  String get fdashBudgetsUnavailable => 'بجٹ کی حالت دستیاب نہیں۔';

  @override
  String fdashChangeLess(int percent) {
    return 'خرچ پچھلے مہینے سے $percent% کم ہے۔';
  }

  @override
  String fdashChangeMore(int percent) {
    return 'خرچ پچھلے مہینے سے $percent% زیادہ ہے۔';
  }

  @override
  String get fdashChangeNone => 'پچھلے مہینے کوئی خرچ نہیں جس سے موازنہ ہو۔';

  @override
  String get fdashChangeSame => 'خرچ پچھلے مہینے کے برابر ہے۔';

  @override
  String get fdashCurrencyLabel => 'کرنسی';

  @override
  String get fdashDebtsNone => 'اس کرنسی میں کوئی کھلا قرض نہیں۔';

  @override
  String fdashDebtsOpen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کھلے قرض',
      one: '1 کھلا قرض',
    );
    return '$_temp0';
  }

  @override
  String get fdashDebtsTitle => 'قرض';

  @override
  String get fdashDebtsUnavailable => 'قرض دستیاب نہیں۔';

  @override
  String fdashDismissAlert(String name) {
    return '⁨$name⁩ کا انتباہ ہٹائیں';
  }

  @override
  String fdashDonutSpoken(String list) {
    return 'زمرے کے مطابق خرچ: ⁨$list⁩۔';
  }

  @override
  String get fdashExpense => 'خرچ';

  @override
  String fdashGoalAmounts(String saved, String target) {
    return '⁨$target⁩ میں سے ⁨$saved⁩';
  }

  @override
  String fdashGoalBarSpoken(String name, int percent) {
    return '⁨$name⁩: $percent فیصد بچت';
  }

  @override
  String fdashGoalLine(String name, int percent) {
    return '⁨$name⁩، $percent فیصد';
  }

  @override
  String get fdashGoalsNone => 'کوئی کھلا بچت کا ہدف نہیں۔';

  @override
  String get fdashGoalsTitle => 'بچت کے اہداف';

  @override
  String get fdashGoalsUnavailable => 'بچت کے اہداف دستیاب نہیں۔';

  @override
  String get fdashIncome => 'آمدنی';

  @override
  String fdashMonthEmpty(String month) {
    return '⁨$month⁩ میں کوئی ریکارڈ نہیں۔';
  }

  @override
  String fdashMonthTitle(String month) {
    return '⁨$month⁩ کا خلاصہ';
  }

  @override
  String get fdashMonthUnavailable => 'اس مہینے کے مجموعے دستیاب نہیں۔';

  @override
  String fdashMoreGoals(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'اور $count مزید اہداف',
      one: 'اور 1 مزید ہدف',
    );
    return '$_temp0';
  }

  @override
  String get fdashNet => 'خالص';

  @override
  String get fdashOther => 'دیگر';

  @override
  String get fdashOwedToYou => 'آپ کے واجبات وصول طلب';

  @override
  String fdashPercent(int percent) {
    return '$percent%';
  }

  @override
  String fdashRate(int percent) {
    return 'آپ نے آمدنی کا $percent% بچایا۔';
  }

  @override
  String get fdashRateNone =>
      'اس مہینے کوئی آمدنی نہیں، اس لیے بچت کی کوئی شرح نہیں۔';

  @override
  String get fdashRecentNone => 'ابھی کوئی لین دین نہیں۔';

  @override
  String get fdashRecentTitle => 'حالیہ لین دین';

  @override
  String get fdashRecentUnavailable => 'حالیہ لین دین دستیاب نہیں۔';

  @override
  String fdashSliceSpoken(String name, int percent) {
    return '⁨$name⁩ $percent فیصد';
  }

  @override
  String get fdashSpendingNone => 'اس مہینے کوئی خرچ نہیں۔';

  @override
  String get fdashSpendingTitle => 'زمرے کے مطابق خرچ';

  @override
  String get fdashSpendingUnavailable => 'زمرے کے مطابق خرچ دستیاب نہیں۔';

  @override
  String get fdashUncategorised => 'کوئی زمرہ نہیں';

  @override
  String get fdashUnknownCategory => 'نامعلوم زمرہ';

  @override
  String get fdashViewBudgets => 'بجٹ دیکھیں';

  @override
  String get fdashViewDebts => 'قرض دیکھیں';

  @override
  String get fdashViewGoals => 'اہداف دیکھیں';

  @override
  String get fdashViewTransactions => 'تمام لین دین';

  @override
  String get fdashYouOwe => 'آپ پر واجب الادا';

  @override
  String get shubSearchLabel => 'ترتیبات تلاش کریں';

  @override
  String get shubSearchHint => 'ترتیبات تلاش کریں';

  @override
  String get shubSearchClear => 'تلاش صاف کریں';

  @override
  String shubNoMatchTitle(String query) {
    return '\"⁨$query⁩\" سے کوئی ترتیب میل نہیں کھاتی';
  }

  @override
  String get shubNoMatchBody =>
      'کوئی چھوٹا لفظ آزمائیں، جیسے تھیم، بیک اپ یا یاد دہانی۔';

  @override
  String get shubNoMatchClear => 'تمام ترتیبات دکھائیں';

  @override
  String get shubAppearanceRowTitle => 'تھیم، نمایاں رنگ اور متن کا سائز';

  @override
  String get shubKeywordsAppearance =>
      'ظاہری شکل تھیم گہرا ہلکا موڈ رنگ نمایاں رنگ متن کا سائز فونٹ کثافت ڈسپلے appearance theme dark light mode colour color accent text size font density display';

  @override
  String get shubKeywordsNotifications =>
      'اطلاعات انتباہ یاد دہانی خاموش اوقات اجازت notifications alerts reminders quiet hours permission';

  @override
  String get shubKeywordsEnergy =>
      'توانائی اوقات توجہ دن کا وقت منصوبہ ساز energy zones focus time of day planner';

  @override
  String get shubKeywordsSync =>
      'ہم آہنگی آلات جوڑیں فون کمپیوٹر sync devices pair phone computer';

  @override
  String get shubKeywordsData =>
      'ڈیٹا بیک اپ بحال امپورٹ ایکسپورٹ فائل data backup restore import export file';

  @override
  String get shubMoreTitle => 'مزید ترتیبات';

  @override
  String shubMoreBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مزید ترتیبات، جیسے ایکسپورٹ اور ڈیٹا بیس کی صحت',
      one: '1 مزید ترتیب، جیسے ایکسپورٹ اور ڈیٹا بیس کی صحت',
    );
    return '$_temp0';
  }

  @override
  String get shubMoreBodyOpen =>
      'نیچے دکھائی گئی ہیں۔ چھپانے کے لیے دوبارہ ٹیپ کریں۔';

  @override
  String get appearTitle => 'ظاہری شکل';

  @override
  String get appearBack => 'ترتیبات پر واپس';

  @override
  String get appearIntro =>
      'یہ انتخاب صرف اسی آلے پر لاگو ہوتے ہیں۔ تبدیلی فوراً نظر آتی ہے۔';

  @override
  String get appearLoading => 'آپ کی ظاہری شکل کی ترتیبات لوڈ ہو رہی ہیں';

  @override
  String get appearLoadFailedTitle =>
      'آپ کی محفوظ شدہ ظاہری شکل پڑھی نہیں جا سکی';

  @override
  String get appearLoadFailedBody =>
      'TaskFlow فی الحال ڈیفالٹ استعمال کر رہا ہے۔ آپ کا باقی ڈیٹا متاثر نہیں ہوا۔';

  @override
  String get appearRetry => 'دوبارہ کوشش کریں';

  @override
  String get appearThemeTitle => 'تھیم';

  @override
  String get appearThemeBody => 'ہلکی، گہری، یا اس آلے کی پیروی کریں۔';

  @override
  String get appearThemeLabel => 'تھیم';

  @override
  String get appearThemeLight => 'ہلکی';

  @override
  String get appearThemeDark => 'گہری';

  @override
  String get appearThemeSystem => 'سسٹم';

  @override
  String get appearDensityTitle => 'کثافت';

  @override
  String get appearDensityBody =>
      'کمپیوٹر پر قطاروں اور کنٹرولز کا فاصلہ۔ فون پر ٹچ کے ہدف پورے سائز کے رہتے ہیں۔ جو کاموں کی فہرست آپ نے خود ترتیب دی ہو وہ اپنی کثافت رکھتی ہے۔';

  @override
  String get appearDensityLabel => 'کثافت';

  @override
  String get appearDensityComfortable => 'کھلی';

  @override
  String get appearDensityCompact => 'تنگ';

  @override
  String get appearTextTitle => 'متن کا سائز';

  @override
  String get appearTextBody =>
      'آپ کے آلے کے پہلے سے استعمال ہونے والے متن کے سائز پر ایک ضرب۔';

  @override
  String get appearTextLabel => 'متن کا سائز';

  @override
  String appearTextPercent(int percent) {
    return '$percent%';
  }

  @override
  String get appearAccentTitle => 'نمایاں رنگ';

  @override
  String get appearAccentBody =>
      'بٹنوں، نمایاں چیزوں اور پیش رفت کے لیے استعمال ہوتا ہے۔ جہاں ضرورت ہو ہم اسے ایڈجسٹ کرتے ہیں تاکہ متن پڑھنے کے قابل رہے۔';

  @override
  String get appearAccentTeal => 'ٹیل';

  @override
  String get appearAccentCopper => 'تانبا';

  @override
  String get appearAccentNavy => 'گہرا نیلا';

  @override
  String get appearAccentBlue => 'نیلا';

  @override
  String get appearAccentGreen => 'سبز';

  @override
  String get appearAccentPurple => 'جامنی';

  @override
  String get appearAccentSlate => 'سلیٹی';

  @override
  String appearAccentSelected(String name) {
    return '⁨$name⁩، منتخب';
  }

  @override
  String get appearAccentCustomLabel => 'اپنی پسند کا رنگ (ہیکس)';

  @override
  String get appearAccentCustomHint => '#B8735A';

  @override
  String get appearAccentInvalid => 'چھ ہیکس ہندسے استعمال کریں، جیسے #B8735A۔';

  @override
  String appearAccentAdjusted(String hex) {
    return '⁨$hex⁩ پر ایڈجسٹ کیا گیا تاکہ اس پر متن پڑھنے کے قابل رہے۔';
  }

  @override
  String get appearPreviewTitle => 'پیش منظر';

  @override
  String get appearPreviewSemantic =>
      'موجودہ تھیم، متن کے سائز اور نمایاں رنگ کا پیش منظر';

  @override
  String get appearPreviewHeading => 'میرے کام';

  @override
  String get appearPreviewTask => 'ہفتے کی منصوبہ بندی کریں';

  @override
  String get appearPreviewPrimary => 'بنیادی';

  @override
  String get appearPreviewSecondary => 'ثانوی';

  @override
  String get appearReset => 'ڈیفالٹ پر واپس کریں';

  @override
  String get appearResetDone => 'ظاہری شکل ڈیفالٹ پر واپس آ گئی۔';

  @override
  String appearSummary(String theme, String density, int percent) {
    return 'تھیم: ⁨$theme⁩۔ کثافت: ⁨$density⁩۔ متن: $percent%۔';
  }

  @override
  String get appearPaletteTitle => 'رنگوں کا تھیم';

  @override
  String get appearPaletteBody =>
      'پوری ایپ کے رنگ اور فونٹ۔ روشن یا تاریک اور نمایاں رنگ اس کے اوپر لاگو ہوتے ہیں۔';

  @override
  String get appearPaletteLabel => 'رنگوں کا تھیم';

  @override
  String get appearPaletteGroupRecommended => 'تجویز کردہ';

  @override
  String get appearPaletteGroupCalm => 'پرسکون';

  @override
  String get appearPaletteGroupWarm => 'گرم';

  @override
  String get appearPaletteGroupMinimal => 'سادہ';

  @override
  String get appearPaletteGroupBold => 'نمایاں';

  @override
  String get appearPaletteGroupPrevious => 'پچھلے انداز';

  @override
  String get appearPaletteGroveLine =>
      'گرم کاغذ پر گہرا سبز، ایک نارنجی اشارے کے ساتھ۔';

  @override
  String get appearPaletteTidewaterLine =>
      'پودینے پر پرسکون ٹیل، اب تک بنایا گیا انداز۔';

  @override
  String get appearPaletteClassicLine => 'پہلا نیوی اور تانبے کا انداز۔';

  @override
  String get appearPaletteAlpineLedgerLine =>
      'ٹھنڈا سلیٹی اور برفانی نیلا، آج کے لیے زعفرانی نشان کے ساتھ۔';

  @override
  String get appearPaletteVelvetGraphiteLine =>
      'گریفائٹ اور آلوئی سرمئی، نرم اور شاندار، مرجانی رنگ کی جھلک کے ساتھ۔';

  @override
  String get appearPaletteEmberMossLine =>
      'گرم پتھر پر کائی جیسا سبز، ایک تانبے کے انگارے کے ساتھ۔';

  @override
  String get appearPaletteKilnLine =>
      'ریت پر پکی مٹی کا رنگ، مکمل کاموں کے لیے ہلکے سبز کے ساتھ۔';

  @override
  String get appearPaletteEtchLine =>
      'گرم گریفائٹ اور سیاہی، ایک انگارے جیسے نمایاں رنگ کے ساتھ۔';

  @override
  String get appearPaletteHeroLine =>
      'کمانڈ ڈیک کا گہرا نیلا اور شاہی نیلا، ایک فیروزی اشارے کے ساتھ۔';

  @override
  String appearPaletteRowLabel(String name, String character) {
    return '⁨$name⁩۔ ⁨$character⁩';
  }

  @override
  String get appearPaletteInUse => 'زیرِ استعمال';

  @override
  String get appearPaletteSampleTitle => 'آج';

  @override
  String get appearAccentThemeDefault => 'تھیم کا طے شدہ';

  @override
  String get kbdTitle => 'کی بورڈ شارٹ کٹ';

  @override
  String get kbdRowTitle => 'کی بورڈ شارٹ کٹ';

  @override
  String get kbdRowBody => 'ہر کی کمبی نیشن، تلاش کے قابل۔';

  @override
  String get kbdKeywords =>
      'کی بورڈ شارٹ کٹ کیز ہاٹ کیز keyboard shortcuts keys hotkeys keybindings';

  @override
  String get kbdSearchHint => 'شارٹ کٹ تلاش کریں';

  @override
  String get kbdSearchLabel => 'شارٹ کٹ تلاش کریں';

  @override
  String get kbdSearchClear => 'تلاش صاف کریں';

  @override
  String get kbdClose => 'بند کریں';

  @override
  String get kbdHardwareNote =>
      'شارٹ کٹ کے لیے اس آلے سے کی بورڈ جڑا ہونا چاہیے۔';

  @override
  String kbdNoMatchTitle(String query) {
    return '\"⁨$query⁩\" سے کوئی شارٹ کٹ میل نہیں کھاتا';
  }

  @override
  String get kbdNoMatchBody =>
      'کی کا نام یا کوئی عمل آزمائیں، جیسے undo یا search۔';

  @override
  String get kbdGroupGlobal => 'ہر جگہ';

  @override
  String get kbdGroupList => 'فہرستیں اور تفصیلات';

  @override
  String get kbdGroupEditor => 'فارم اور ایڈیٹر';

  @override
  String get kbdGroupTimer => 'ٹائمر';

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
  String get kbdKeySpace => 'Space';

  @override
  String kbdRowSemantic(String action, String keys) {
    return '⁨$action⁩: ⁨$keys⁩';
  }

  @override
  String get kbdDescPalette => 'تلاش اور کمانڈز کھولیں';

  @override
  String get kbdDescCapture => 'کام فوراً درج کریں';

  @override
  String get kbdDescUndo => 'آخری عمل واپس کریں';

  @override
  String get kbdDescShortcutsHelp => 'یہ فہرست دکھائیں';

  @override
  String get kbdDescEscape =>
      'کھلا ہوا پینل، ڈائیلاگ یا ایڈیٹر بند کریں، یا انتخاب صاف کریں';

  @override
  String get kbdDescListNext => 'اگلی قطار پر جائیں';

  @override
  String get kbdDescListPrevious => 'پچھلی قطار پر جائیں';

  @override
  String get kbdDescListExtend => 'حرکت کرتے ہوئے انتخاب بڑھائیں';

  @override
  String get kbdDescListFirst => 'پہلی قطار پر جائیں';

  @override
  String get kbdDescListLast => 'آخری قطار پر جائیں';

  @override
  String get kbdDescListToggle => 'قطار منتخب یا غیر منتخب کریں';

  @override
  String get kbdDescListSelectAll => 'ہر قطار منتخب کریں';

  @override
  String get kbdDescListReorder => 'قطار اوپر یا نیچے کریں';

  @override
  String get kbdDescListDelete => 'قطار یا انتخاب حذف کریں';

  @override
  String get kbdDescDetailEdit => 'کھلے ہوئے کام میں ترمیم کریں';

  @override
  String get kbdDescDetailComplete => 'کھلا ہوا کام مکمل کریں یا دوبارہ کھولیں';

  @override
  String get kbdDescDetailResize =>
      'کام کے پینل کا سائز بدلیں، جب اس کے کنارے پر فوکس ہو';

  @override
  String get kbdDescReceiptStep => 'پچھلی یا اگلی رسید دکھائیں';

  @override
  String get kbdDescGanttBar =>
      'ٹائم لائن کی پٹی پر: Alt اور بائیں یا دائیں اس کا پہلا دن ہلاتے ہیں، Shift اور بائیں یا دائیں اس کا آخری دن (صرف بائیں یا دائیں پوری پٹی کو ہلاتا ہے)';

  @override
  String get kbdDescWhiteboardUndo => 'وائٹ بورڈ: واپس کریں';

  @override
  String get kbdDescWhiteboardRedo => 'وائٹ بورڈ: دوبارہ کریں';

  @override
  String get kbdDescWhiteboardDuplicate => 'وائٹ بورڈ: انتخاب کی نقل بنائیں';

  @override
  String get kbdDescFormSave => 'فارم محفوظ کریں';

  @override
  String get kbdDescNoteLink => 'نوٹ میں لنک شامل کریں';

  @override
  String get kbdDescNoteSave => 'نوٹ کا ایک ورژن محفوظ کریں';

  @override
  String get kbdDescKeypadDigits => 'رقم کے کی پیڈ پر ہندسے لکھیں';

  @override
  String get kbdDescKeypadDecimal => 'اعشاریہ نقطہ لکھیں';

  @override
  String get kbdDescKeypadBackspace => 'آخری ہندسہ ہٹائیں';

  @override
  String get kbdDescKeypadClear => 'رقم صاف کریں';

  @override
  String get kbdDescPaletteMove => 'تلاش: نتائج میں حرکت کریں';

  @override
  String get kbdDescPaletteFilter => 'تلاش: نتیجے کی قسم بدلیں';

  @override
  String get kbdDescPaletteOpen => 'تلاش: منتخب نتیجہ کھولیں';

  @override
  String get kbdDescPaletteComplete => 'تلاش: منتخب کام مکمل کریں';

  @override
  String get kbdDescInboxToday => 'ان باکس: آج مقررہ';

  @override
  String get kbdDescInboxTomorrow => 'ان باکس: کل مقررہ';

  @override
  String get kbdDescInboxDate => 'ان باکس: مقررہ تاریخ چنیں';

  @override
  String get kbdDescInboxProject => 'ان باکس: منصوبہ چنیں';

  @override
  String get kbdDescInboxPriority =>
      'ان باکس: ترجیح لگائیں، 1 (سب سے زیادہ) سے 5 تک';

  @override
  String get kbdDescInboxSomeday => 'ان باکس: کسی دن میں ڈالیں';

  @override
  String get kbdDescInboxComplete => 'ان باکس: مکمل کریں';

  @override
  String get kbdDescInboxOpen => 'ان باکس: کام کھولیں';

  @override
  String get kbdDescInboxSort => 'ان باکس: قطار کے لیے ترتیب کا پینل کھولیں';

  @override
  String get kbdDescRitualStep => 'روزانہ کا معمول: پچھلا یا اگلا مرحلہ';

  @override
  String get helpTitle => 'مدد';

  @override
  String get helpRowTitle => 'مدد کے موضوعات';

  @override
  String get helpRowBody => 'TaskFlow کا ہر حصہ کیسے کام کرتا ہے۔';

  @override
  String get helpKeywords =>
      'مدد رہنما کیسے موضوعات دستی سوالات help guide how to topics manual faq';

  @override
  String get helpBack => 'ترتیبات پر واپس';

  @override
  String get helpBackToTopics => 'تمام موضوعات';

  @override
  String get helpSearchHint => 'مدد میں تلاش کریں';

  @override
  String get helpSearchLabel => 'مدد میں تلاش کریں';

  @override
  String get helpSearchClear => 'تلاش صاف کریں';

  @override
  String helpNoMatchTitle(String query) {
    return '\"⁨$query⁩\" سے کوئی مدد کا موضوع میل نہیں کھاتا';
  }

  @override
  String get helpNoMatchBody =>
      'ایک لفظ آزمائیں، جیسے بیک اپ، یاد دہانی یا عادت۔';

  @override
  String get helpNoMatchClear => 'تمام موضوعات دکھائیں';

  @override
  String get helpListLabel => 'مدد کے موضوعات';

  @override
  String helpOpenScreen(String screen) {
    return '⁨$screen⁩ کھولیں';
  }

  @override
  String helpVersionLine(String version, String build) {
    return 'ورژن ⁨$version⁩، بلڈ ⁨$build⁩';
  }

  @override
  String get helpVersionUnavailable => 'ورژن کی معلومات دستیاب نہیں۔';

  @override
  String get helpShortcutsTitle => 'کی بورڈ شارٹ کٹ';

  @override
  String get helpShortcutsBody =>
      'ہر وہ کی کمبی نیشن جسے ایپ سمجھتی ہے، اس جگہ کے مطابق گروپ کی ہوئی جہاں وہ کام کرتی ہے۔';

  @override
  String get helpShortcutsOpen => 'شارٹ کٹ دکھائیں';

  @override
  String get helpGroupStart => 'شروعات';

  @override
  String get helpGroupTasks => 'کام اور منصوبہ بندی';

  @override
  String get helpGroupLife => 'عادات، اہداف اور صحت';

  @override
  String get helpGroupNotes => 'نوٹس';

  @override
  String get helpGroupMoney => 'پیسے';

  @override
  String get helpGroupData => 'آپ کا ڈیٹا اور ترتیبات';

  @override
  String get helpTopicLocalTitle => 'آپ کا ڈیٹا کہاں رہتا ہے';

  @override
  String get helpTopicLocalBody =>
      'آپ جو کچھ لکھتے ہیں وہ اس آلے کے ایک ڈیٹا بیس میں محفوظ ہوتا ہے۔ TaskFlow انٹرنیٹ کے بغیر چلتا ہے، اور جب تک آپ خود ہم آہنگی چالو نہ کریں کچھ بھی کہیں نہیں بھیجا جاتا۔ ترتیبات سے بیک اپ بنا لیں تاکہ آلہ کھو جانے سے کام نہ کھوئے۔';

  @override
  String get helpTopicTodayTitle => 'آج';

  @override
  String get helpTopicTodayBody =>
      '\"آج\" میں وہ سب آتا ہے جو ابھی کرنا ہے، جو تاخیر شدہ ہے اور جو آپ نے دن کے لیے طے کیا۔ چیک باکس سے کام مکمل کریں، تفصیل دیکھنے کے لیے اسے کھولیں، اور دن گزرنے کے ساتھ فہرست کو چھوٹا ہونے دیں۔';

  @override
  String get helpTopicCaptureTitle => 'فوری اندراج';

  @override
  String get helpTopicCaptureBody =>
      'چند سیکنڈ میں کام شامل کرنے کے لیے Ctrl+N دبائیں، یا \"نیا\" بٹن استعمال کریں۔ عنوان لکھیں اور چاہیں تو تاریخ یا ترجیح جیسے الفاظ بھی؛ خانے کے نیچے کے چپس دکھاتے ہیں کہ کیا سمجھا گیا۔ منصوبے کے بغیر نئے کام ان باکس میں جاتے ہیں۔';

  @override
  String get helpTopicSearchTitle => 'تلاش اور کمانڈز';

  @override
  String get helpTopicSearchBody =>
      'کام، نوٹس اور منصوبے تلاش کرنے اور تھیم بدلنے یا اسکرین کھولنے جیسی کمانڈز چلانے کے لیے Ctrl+K دبائیں۔ فون پر نیچے کی پٹی میں تلاش کا بٹن استعمال کریں۔';

  @override
  String get helpTopicTasksTitle => 'کام: فہرست، بورڈ اور جدول';

  @override
  String get helpTopicTasksBody =>
      'کام فہرست کی صورت میں، حالت کے کالموں والے بورڈ کی صورت میں، یا ایسے جدول کی صورت میں دکھائے جا سکتے ہیں جس میں آپ وہیں ترمیم کر سکتے ہیں۔ فلٹر، ترتیب اور گروپ بندی اگلی بار کے لیے یاد رکھی جاتی ہے۔ کئی قطاریں چن کر انہیں اکٹھے بدلیں، اور رائے بدلے تو \"واپس کریں\" استعمال کریں۔';

  @override
  String get helpTopicProjectsTitle => 'منصوبے، شعبے اور ٹیگ';

  @override
  String get helpTopicProjectsBody =>
      'منصوبے ایک نتیجے سے تعلق رکھنے والے کاموں کو جمع کرتے ہیں؛ شعبے منصوبوں کو زندگی کے حصے کے مطابق جمع کرتے ہیں؛ ٹیگ دونوں کے آر پار چلتے ہیں۔ اس کے کام اور پیش رفت دیکھنے کے لیے منصوبہ کھولیں، اور ٹیگ کے صفحے سے ٹیگ سنبھالیں۔';

  @override
  String get helpTopicRepeatTitle => 'دہرائے جانے والے کام اور یاد دہانیاں';

  @override
  String get helpTopicRepeatBody =>
      'کام کو دہرانے کا اصول دیں تو ہر بار اپنے وقت پر نظر آتی ہے؛ اصول روکنے سے آپ کا موجودہ کام رہتا ہے۔ یاد دہانیاں آپ کے مقرر کردہ وقت پر بجتی ہیں، اور اطلاعات کی ترتیبات میں خاموش اوقات اور ڈیفالٹ وقفہ ہے۔';

  @override
  String get helpTopicCalendarTitle => 'کیلنڈر اور روزانہ منصوبہ';

  @override
  String get helpTopicCalendarBody =>
      'کیلنڈر آپ کے کام ہفتے یا مہینے کے حساب سے دکھاتا ہے۔ روزانہ منصوبہ دن کو وقت کے بلاکوں میں ترتیب دیتا ہے، اور توانائی کے اوقات منصوبہ ساز کو بتاتے ہیں کہ آپ کب بہترین توجہ سے کام کرتے ہیں۔';

  @override
  String get helpTopicFocusTitle => 'توجہ کا ٹائمر';

  @override
  String get helpTopicFocusBody =>
      'کسی کام پر توجہ کا سیشن شروع کریں، مرحلہ پورا کریں، اور وقفہ لیں۔ سیشن توجہ کے ریکارڈ میں محفوظ ہوتے ہیں، اور ایپ میں گھومتے وقت ایک چھوٹا ٹائمر نظر آتا رہتا ہے۔';

  @override
  String get helpTopicHabitsTitle => 'عادات اور معمول';

  @override
  String get helpTopicHabitsBody =>
      'عادات کو سلسلوں اور چیلنجوں کے ساتھ ٹریک کریں، اور روزانہ کا معمول ترتیب سے مکمل کریں۔ جس دن عادت پوری ہو اسے نشان زد کریں؛ چھوڑا ہوا دن ناغے کے طور پر درج ہوتا ہے، ناکامی کے طور پر نہیں۔';

  @override
  String get helpTopicWellnessTitle => 'صحت و تندرستی';

  @override
  String get helpTopicWellnessBody =>
      'اپنا مزاج، نیند، شکرگزاری، پانی اور قدم درج کریں، اور ہفتہ وار رپورٹ پڑھیں جو انہیں ساتھ ساتھ رکھتی ہے۔ اندراجات باقی سب کی طرح آپ کے آلے پر رہتے ہیں۔';

  @override
  String get helpTopicGoalsTitle => 'اہداف اور سنگ میل';

  @override
  String get helpTopicGoalsBody =>
      'اہداف میں وہ کلیدی نتائج ہوتے ہیں جنہیں ناپا جا سکے؛ سنگ میل راستے کی اہم تاریخیں ظاہر کرتے ہیں۔ ہفتہ وار جائزہ ہفتے کو پلٹ کر دیکھنے اور اگلا طے کرنے میں مدد دیتا ہے۔';

  @override
  String get helpTopicNotesTitle => 'نوٹس اور پڑھنے کی فہرست';

  @override
  String get helpTopicNotesBody =>
      'نوٹس کاموں اور ایک دوسرے سے جڑ سکتے ہیں، اور پرانے ورژن رکھتے ہیں جنہیں بحال کیا جا سکتا ہے۔ پڑھنے کی فہرست وہ مضامین اور کتابیں رکھتی ہے جو آپ پڑھنا چاہتے ہیں۔';

  @override
  String get helpTopicFinanceTitle => 'مالیات';

  @override
  String get helpTopicFinanceBody =>
      'اکاؤنٹس، لین دین اور منتقلیاں درج کریں، بجٹ مقرر کریں، اہداف کے لیے بچت کریں اور قرض کا حساب رکھیں۔ درج شدہ رقم خاموشی سے کبھی نہیں بدلی جاتی: آپ اسے درست کرتے ہیں، الٹاتے ہیں یا کالعدم کرتے ہیں، اور ریکارڈ دکھاتا ہے کہ کیا ہوا۔';

  @override
  String get helpTopicBackupTitle => 'بیک اپ اور ڈیٹا منتقل کرنا';

  @override
  String get helpTopicBackupBody =>
      'ابھی بیک اپ بنائیں، خودکار بیک اپ چالو کریں، اپنی چنی ہوئی جگہ پر نقل ایکسپورٹ کریں، اور یہ دیکھنے کے بعد بیک اپ سے بحال کریں کہ اس میں کیا ہے۔ بحال کرنے سے پہلے آپ کے موجودہ ڈیٹا کی حفاظتی نقل بنتی ہے۔';

  @override
  String get helpTopicSyncTitle => 'آلات کی ہم آہنگی';

  @override
  String get helpTopicSyncBody =>
      'اس آلے کو کسی اور آلے سے جوڑیں تاکہ دونوں پر ایک ہی ڈیٹا رہے۔ جوڑنا اور ہر آلے کی حالت \"ہم آہنگی\" کے صفحے پر ہے۔';

  @override
  String get helpTopicAppearanceTitle => 'ظاہری شکل';

  @override
  String get helpTopicAppearanceBody =>
      'ہلکی، گہری یا آلے کی ترتیب، کھلی یا تنگ جگہ، متن کا سائز اور نمایاں رنگ چنیں۔ یہ انتخاب صرف اسی آلے پر لاگو ہوتے ہیں۔';

  @override
  String get dbhTitle => 'ڈیٹا بیس کی صحت';

  @override
  String get dbhBack => 'ترتیبات پر واپس';

  @override
  String get dbhRowTitle => 'ڈیٹا بیس کی صحت';

  @override
  String get dbhRowBody => 'سائز، مواد اور خرابی کی جانچ';

  @override
  String get dbhKeywords =>
      'ڈیٹا بیس صحت سالمیت جانچ خرابی سکیڑنا سائز اسٹوریج قطاریں تشخیص database health integrity check damage vacuum compact size storage rows diagnostics';

  @override
  String get dbhIntro =>
      'اس فائل پر ایک نظر جس میں آپ کا ڈیٹا ہے۔ اس صفحے پر کوئی چیز آپ کے کام، نوٹس یا رقوم نہیں بدلتی۔';

  @override
  String get dbhHelpTitle => 'ڈیٹا بیس کی صحت';

  @override
  String get dbhHelpBody =>
      'ڈیٹا بیس کی صحت دکھاتی ہے کہ کتنا محفوظ ہے، فائل میں خرابی کی جانچ کرتی ہے اور، جب محفوظ ہو، اسے سکیڑتی ہے۔ اگر جانچ میں مسئلہ آئے تو پہلے بیک اپ بنائیں۔';

  @override
  String get dbhRetry => 'دوبارہ کوشش کریں';

  @override
  String get dbhOverviewTitle => 'یہ ڈیٹا بیس';

  @override
  String dbhSchemaLine(int version) {
    return 'ڈیٹا بیس کا ورژن $version';
  }

  @override
  String dbhSizeLine(String size) {
    return 'فائل کا سائز: ⁨$size⁩';
  }

  @override
  String get dbhSizeUnknown => 'فائل کا سائز: نامعلوم';

  @override
  String get dbhOverviewFailedTitle => 'ڈیٹا بیس کی تفصیل پڑھی نہیں جا سکی';

  @override
  String get dbhOverviewFailedBody =>
      'دوبارہ کوشش کریں۔ اگر بار بار ہو تو \"ڈیٹا اور بیک اپ\" سے اپنے ڈیٹا کا بیک اپ بنائیں۔';

  @override
  String get dbhContentsTitle => 'کیا محفوظ ہے';

  @override
  String get dbhContentsLoading => 'جو محفوظ ہے اسے گنا جا رہا ہے';

  @override
  String get dbhContentsEmpty => 'ابھی کچھ محفوظ نہیں۔';

  @override
  String dbhContentsRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count چیزیں',
      one: '1 چیز',
    );
    return '$_temp0';
  }

  @override
  String dbhContentsDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count حذف شدہ چیزیں ہم آہنگی کے لیے رکھی گئیں',
      one: '1 حذف شدہ چیز ہم آہنگی کے لیے رکھی گئی',
    );
    return '$_temp0';
  }

  @override
  String get dbhContentsFailedTitle => 'جو محفوظ ہے اسے گنا نہیں جا سکا';

  @override
  String get dbhContentsFailedBody =>
      'دوبارہ کوشش کریں۔ اس صفحے کا باقی حصہ پھر بھی چلتا ہے۔';

  @override
  String get dbhGroupTasks => 'کام';

  @override
  String get dbhGroupOrganise => 'منصوبے، شعبے اور اہداف';

  @override
  String get dbhGroupTime => 'توجہ اور منصوبہ بندی';

  @override
  String get dbhGroupHabits => 'عادات اور معمول';

  @override
  String get dbhGroupWellness => 'صحت و تندرستی';

  @override
  String get dbhGroupNotes => 'نوٹس اور مطالعہ';

  @override
  String get dbhGroupMoney => 'پیسے اور رسیدیں';

  @override
  String get dbhGroupSystem => 'ترتیبات اور ہم آہنگی کے ریکارڈ';

  @override
  String get dbhGroupOther => 'دیگر';

  @override
  String get dbhBackupTitle => 'بیک اپ';

  @override
  String get dbhBackupNow => 'ابھی بیک اپ بنائیں';

  @override
  String get dbhBackupBusy => 'بیک اپ بن رہا ہے';

  @override
  String get dbhBackupDone => 'بیک اپ بن گیا۔';

  @override
  String get dbhBackupFailed =>
      'بیک اپ نہیں بن سکا۔ دیکھیں کہ جگہ خالی ہے، پھر دوبارہ کوشش کریں۔';

  @override
  String get dbhBackupStatusFailedTitle =>
      'آخری بیک اپ کی حالت دیکھی نہیں جا سکی';

  @override
  String get dbhCheckTitle => 'خرابی کی جانچ';

  @override
  String get dbhCheckBody =>
      'پوری فائل میں خرابی اور ایسی چیزیں تلاش کرتا ہے جو کسی ایسی چیز کی طرف اشارہ کرتی ہیں جو اب موجود نہیں۔ بڑے ڈیٹا بیس پر کچھ وقت لگ سکتا ہے۔';

  @override
  String get dbhCheckRun => 'جانچ چلائیں';

  @override
  String get dbhCheckRunAgain => 'جانچ دوبارہ چلائیں';

  @override
  String dbhCheckRunning(int done, int total) {
    return 'جانچ ہو رہی ہے، $total میں سے مرحلہ $done';
  }

  @override
  String get dbhCheckBusyLabel => 'ڈیٹا بیس کی جانچ ہو رہی ہے';

  @override
  String get dbhCheckHealthy => 'کوئی مسئلہ نہیں ملا۔';

  @override
  String dbhCheckStructure(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'فائل میں $count مسائل ہیں۔',
      one: 'فائل میں 1 مسئلہ ہے۔',
    );
    return '$_temp0 ابھی اپنے ڈیٹا کا بیک اپ بنائیں، پھر TaskFlow دوبارہ چلائیں۔ اگر مسئلہ رہے تو بیک اپ سے بحال کریں۔';
  }

  @override
  String dbhCheckLinks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count چیزیں ایسی چیز کی طرف اشارہ کرتی ہیں جو اب موجود نہیں۔',
      one: '1 چیز ایسی چیز کی طرف اشارہ کرتی ہے جو اب موجود نہیں۔',
    );
    return '$_temp0';
  }

  @override
  String dbhCheckLinksIn(String groups) {
    return 'متاثرہ: ⁨$groups⁩';
  }

  @override
  String get dbhCheckLinksAdvice =>
      'TaskFlow چلتا رہتا ہے، مگر ہو سکتا ہے یہ چیزیں نظر نہ آئیں۔ ابھی اپنے ڈیٹا کا بیک اپ بنائیں۔';

  @override
  String get dbhCheckFailedTitle => 'جانچ مکمل نہیں ہو سکی';

  @override
  String get dbhCheckFailedBody =>
      'دوبارہ کوشش کریں۔ اگر بار بار ناکام ہو تو ہو سکتا ہے فائل خراب ہو، اس لیے اپنے ڈیٹا کا بیک اپ بنائیں۔';

  @override
  String get dbhCompactTitle => 'فائل سکیڑیں';

  @override
  String get dbhCompactBody =>
      'حذف شدہ چیزوں سے بچی ہوئی جگہ واپس دیتا ہے۔ آپ کا ڈیٹا نہیں بدلتا۔ یہ صرف اس جانچ کے بعد پیش کیا جاتا ہے جس میں کوئی مسئلہ نہ ملا ہو۔';

  @override
  String get dbhCompactRun => 'ابھی سکیڑیں';

  @override
  String get dbhCompactNeedsCheck => 'پہلے جانچ چلائیں۔';

  @override
  String get dbhCompactProblems =>
      'جب تک جانچ مسائل بتا رہی ہو یہ پیش نہیں کیا جاتا۔';

  @override
  String get dbhCompactBusy => 'بیک اپ، امپورٹ یا بحالی چل رہی ہے۔';

  @override
  String get dbhCompactConfirmTitle => 'ڈیٹا بیس سکیڑیں؟';

  @override
  String get dbhCompactConfirmBody =>
      'یہ ڈیٹا بیس کی فائل دوبارہ لکھتا ہے اور اسے فائل جتنی ہی خالی جگہ چاہیے۔ جب تک مکمل نہ ہو TaskFlow کھلا رکھیں۔';

  @override
  String get dbhCompactConfirm => 'سکیڑیں';

  @override
  String get dbhCompactCancel => 'منسوخ کریں';

  @override
  String get dbhCompactRunning => 'ڈیٹا بیس سکیڑا جا رہا ہے';

  @override
  String get dbhCompactDone => 'ڈیٹا بیس سکڑ گیا۔';

  @override
  String get dbhCompactFailed => 'ڈیٹا بیس نہیں سکڑ سکا۔ کچھ نہیں بدلا۔';

  @override
  String get aboutTitle => 'TaskFlow کے بارے میں';

  @override
  String get aboutBack => 'ترتیبات پر واپس';

  @override
  String get aboutRowTitle => 'TaskFlow کے بارے میں';

  @override
  String get aboutRowBody => 'ورژن، لائسنس اور تشخیص';

  @override
  String get aboutKeywords =>
      'تعارف ورژن بلڈ لائسنس کریڈٹ تشخیص اپ ڈیٹ پلیٹ فارم about version build licences licenses credits diagnostics updates platform';

  @override
  String get aboutVersion => 'ورژن';

  @override
  String get aboutBuild => 'بلڈ';

  @override
  String get aboutPlatform => 'پلیٹ فارم';

  @override
  String get aboutSchema => 'ڈیٹا بیس کا ورژن';

  @override
  String get aboutUnavailable => 'دستیاب نہیں';

  @override
  String get aboutOsWindows => 'Windows';

  @override
  String get aboutOsLinux => 'Linux';

  @override
  String get aboutOsMac => 'macOS';

  @override
  String get aboutOsAndroid => 'Android';

  @override
  String get aboutOsOther => 'دیگر';

  @override
  String get aboutLoadFailedTitle => 'ورژن کی تفصیل پڑھی نہیں جا سکی';

  @override
  String get aboutLoadFailedBody =>
      'دوبارہ کوشش کریں۔ اس صفحے کا باقی حصہ پھر بھی چلتا ہے۔';

  @override
  String get aboutRetry => 'دوبارہ کوشش کریں';

  @override
  String get aboutUpdatesTitle => 'اپ ڈیٹس';

  @override
  String get aboutUpdatesDesktop =>
      'Windows کے لیے TaskFlow اپنے انسٹالر پیکج سے انسٹال ہوتا ہے۔ جانچ ریلیز صفحے سے پوچھتی ہے کہ نیا ورژن ہے یا نہیں۔ جب تک آپ نہ چاہیں کچھ ڈاؤن لوڈ نہیں ہوتا۔';

  @override
  String get aboutUpdatesAndroid =>
      'Android کے لیے TaskFlow ایک APK فائل سے انسٹال ہوتا ہے۔ جانچ ریلیز صفحے سے پوچھتی ہے کہ نیا ورژن ہے یا نہیں۔ جب تک آپ نہ چاہیں کچھ ڈاؤن لوڈ نہیں ہوتا۔';

  @override
  String get aboutUpdatesCheck => 'اپ ڈیٹس کی جانچ کریں';

  @override
  String get aboutLicencesTitle => 'لائسنس';

  @override
  String get aboutLicencesBody =>
      'وہ اوپن سورس سافٹ ویئر اور فونٹ جن سے TaskFlow بنا ہے۔';

  @override
  String get aboutLicencesOpen => 'لائسنس دیکھیں';

  @override
  String get aboutCredits =>
      'فونٹ: Inter, Tinos, Newsreader, Figtree, Fraunces, Instrument Sans, Sora, Big Shoulders Display, Noto Naskh Arabic، SIL Open Font License 1.1 کے تحت۔';

  @override
  String get aboutDiagTitle => 'تشخیص';

  @override
  String get aboutDiagBody =>
      'ورژن، پلیٹ فارم اور ڈیٹا بیس کی تفصیل کاپی کرتا ہے تاکہ آپ مدد مانگتے وقت شیئر کر سکیں۔ اس میں آپ کے کام، نوٹس یا رقوم میں سے کچھ نہیں ہوتا۔';

  @override
  String get aboutDiagCopy => 'تشخیص کاپی کریں';

  @override
  String get aboutDiagCopied => 'تشخیص کاپی ہو گئی۔';

  @override
  String get aboutDiagFailed => 'تشخیص کاپی نہیں ہو سکی۔';

  @override
  String aboutDiagText(String version, String build, String platform,
      String schema, String size) {
    return 'TaskFlow ⁨$version⁩ (بلڈ ⁨$build⁩)\nپلیٹ فارم: ⁨$platform⁩\nڈیٹا بیس کا ورژن: ⁨$schema⁩\nڈیٹا بیس کا سائز: ⁨$size⁩';
  }

  @override
  String get sysstMigratingTitle => 'آپ کا ڈیٹا تیار ہو رہا ہے';

  @override
  String get sysstMigratingBody =>
      'TaskFlow آپ کا ڈیٹا اپ ڈیٹ کر رہا ہے۔ اس میں ایک منٹ لگ سکتا ہے۔ ایپ کھلی رکھیں۔';

  @override
  String get sysstMigratingLabel => 'ڈیٹا بیس کھل رہا ہے';

  @override
  String get sysstCorruptTitle => 'TaskFlow اپنا ڈیٹا بیس نہیں پڑھ سکتا';

  @override
  String get sysstCorruptBody =>
      'ڈیٹا بیس کی فائل خراب لگتی ہے۔ کچھ حذف نہیں ہوا۔ آپ اپنا ڈیٹا بیک اپ سے بحال کر سکتے ہیں، یا خالی ڈیٹا بیس سے شروع کر سکتے ہیں اور خراب فائل الگ رکھ سکتے ہیں۔';

  @override
  String sysstBackupsFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'بیک اپ فولڈر میں $count بیک اپ ملے۔',
      one: 'بیک اپ فولڈر میں 1 بیک اپ ملا۔',
      zero: 'بیک اپ فولڈر میں کوئی بیک اپ نہیں ملا۔',
    );
    return '$_temp0';
  }

  @override
  String get sysstBackupsUnknown => 'بیک اپ فولڈر پڑھا نہیں جا سکا۔';

  @override
  String get sysstRestoreAction => 'بیک اپ سے بحال کریں';

  @override
  String get sysstRestoreHint =>
      'خراب فائل کو الگ رکھتا ہے، پھر \"ڈیٹا اور بیک اپ\" کھولتا ہے تاکہ آپ بیک اپ چن سکیں۔';

  @override
  String get sysstFreshAction => 'خالی ڈیٹا بیس سے شروع کریں';

  @override
  String get sysstFreshConfirmTitle => 'خالی ڈیٹا بیس سے شروع کریں؟';

  @override
  String get sysstFreshConfirmBody =>
      'خراب فائل نئے ڈیٹا بیس کے ساتھ رکھی جاتی ہے، حذف نہیں ہوتی۔ جو کچھ بیک اپ میں نہیں وہ صرف اسی فائل میں رہتا ہے۔';

  @override
  String get sysstFreshConfirm => 'خالی شروع کریں';

  @override
  String get sysstCancel => 'منسوخ کریں';

  @override
  String get sysstRetry => 'دوبارہ کوشش کریں';

  @override
  String get sysstRecovering => 'خراب فائل الگ رکھی جا رہی ہے';

  @override
  String get sysstRecoverFailed =>
      'خراب فائل منتقل نہیں ہو سکی۔ TaskFlow کی کوئی اور نقل بند کریں اور دوبارہ کوشش کریں۔';

  @override
  String get sysstFullTitle => 'اس آلے میں اسٹوریج کی جگہ ختم ہو گئی ہے';

  @override
  String get sysstFullBody =>
      'جب تک کچھ جگہ خالی نہ ہو TaskFlow ڈیٹا کھول یا محفوظ نہیں کر سکتا۔ کچھ جگہ خالی کریں، پھر دوبارہ کوشش کریں۔';

  @override
  String get sysstFullBannerTitle => 'تبدیلیاں محفوظ نہیں ہو سکتیں';

  @override
  String get sysstFullBannerBody =>
      'اس آلے میں اسٹوریج کی جگہ ختم ہو گئی ہے، اس لیے TaskFlow ابھی کچھ محفوظ نہیں کر سکتا۔ کچھ جگہ خالی کریں، پھر دوبارہ جانچیں۔';

  @override
  String get sysstFullCheck => 'دوبارہ جانچیں';

  @override
  String get sysstFullStill =>
      'محفوظ کرنے کے لیے اب بھی جگہ نہیں۔ کچھ جگہ خالی کریں اور دوبارہ جانچیں۔';

  @override
  String get sysstFullOk => 'محفوظ کرنا دوبارہ چل رہا ہے۔';

  @override
  String get sysstFullHealth => 'ڈیٹا بیس کی صحت';

  @override
  String get exportTitle => 'اپنا ڈیٹا ایکسپورٹ کریں';

  @override
  String get exportIntro =>
      'اپنے ڈیٹا کی نقل فائل کی صورت میں محفوظ کریں۔ جب تک آپ محفوظ کرنے کی جگہ نہ چنیں کچھ بھی اس آلے سے باہر نہیں جاتا۔';

  @override
  String exportLast(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'آخری ایکسپورٹ: $dateString';
  }

  @override
  String get exportRowTitle => 'اپنا ڈیٹا ایکسپورٹ کریں';

  @override
  String get exportRowBody =>
      'JSON، کیلنڈر فائل یا اسپریڈ شیٹ کی صورت میں نقل محفوظ کریں';

  @override
  String get exportOverviewLoading =>
      'جانچ ہو رہی ہے کہ آپ کیا ایکسپورٹ کر سکتے ہیں';

  @override
  String get exportOverviewErrorTitle => 'آپ کا ڈیٹا جانچا نہیں جا سکا';

  @override
  String get exportOverviewErrorBody => 'کچھ نہیں بدلا۔ دوبارہ کوشش کریں۔';

  @override
  String get exportRetry => 'دوبارہ کوشش کریں';

  @override
  String get exportEmptyTitle => 'ابھی ایکسپورٹ کرنے کو کچھ نہیں';

  @override
  String get exportEmptyBody =>
      'کچھ کام، نوٹس یا ریکارڈ شامل کریں، پھر واپس آئیں۔';

  @override
  String get exportSectionEverything => 'سب کچھ';

  @override
  String get exportSectionCalendar => 'کیلنڈر';

  @override
  String get exportSectionSpreadsheets => 'اسپریڈ شیٹ';

  @override
  String get exportJsonTitle => 'آپ کا سارا ڈیٹا';

  @override
  String get exportJsonBody =>
      'ہر کام، منصوبہ، عادت، نوٹ اور پیسوں کا ریکارڈ ایک فائل میں، ایسی نقل کی صورت میں جو آپ رکھ سکیں۔ حذف شدہ چیزیں چھوڑ دی جاتی ہیں۔';

  @override
  String get exportJsonIncludeDeleted => 'حذف شدہ چیزیں شامل کریں';

  @override
  String get exportButtonJson => 'سارا ڈیٹا ایکسپورٹ کریں';

  @override
  String get exportIcsTitle => 'شیڈول';

  @override
  String get exportIcsBody =>
      'مقرر کردہ کام، وقت کے بلاک اور مقررہ تاریخیں کیلنڈر کے واقعات کی صورت میں، کسی بھی کیلنڈر ایپ کے لیے۔ اوقات مقامی گھڑی کے وقت کے طور پر لکھے جاتے ہیں، اس لیے آپ جہاں بھی کھولیں وہ اسی گھنٹے پر رہتے ہیں۔';

  @override
  String exportIcsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count واقعات',
      one: '1 واقعہ',
    );
    return '$_temp0';
  }

  @override
  String get exportIcsDueWord => 'مقررہ';

  @override
  String get exportButtonIcs => 'شیڈول ایکسپورٹ کریں';

  @override
  String get exportCsvIntro =>
      'ہر قسم کے ریکارڈ کی ایک فائل، اسپریڈ شیٹ میں کھولنے کے لیے۔ جو متن = + - یا @ سے شروع ہو وہ شروع میں اپاسٹروف کے ساتھ محفوظ ہوتا ہے تاکہ اسپریڈ شیٹ اسے متن کے طور پر دکھائے اور کبھی چلائے نہیں۔';

  @override
  String get exportCsvBom =>
      'بائٹ آرڈر مارک شامل کریں (ایکسل کو اعراب اور دوسری زبانوں کے حروف دکھانے میں مدد دیتا ہے)';

  @override
  String get exportCsvTasks => 'کام';

  @override
  String get exportCsvProjects => 'منصوبے';

  @override
  String get exportCsvHabits => 'عادات';

  @override
  String get exportCsvNotes => 'نوٹس';

  @override
  String get exportCsvTransactions => 'پیسوں کے ریکارڈ';

  @override
  String exportCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count چیزیں',
      one: '1 چیز',
    );
    return '$_temp0';
  }

  @override
  String exportButtonCsv(String name) {
    return '⁨$name⁩ ایکسپورٹ کریں';
  }

  @override
  String get exportBusyReason => 'کوئی اور ایکسپورٹ یا بیک اپ چل رہا ہے';

  @override
  String get exportNothingReason => 'ایکسپورٹ کرنے کو کچھ نہیں';

  @override
  String exportRunningTitle(String name) {
    return 'ایکسپورٹ ہو رہا ہے: ⁨$name⁩';
  }

  @override
  String get exportStarting => 'شروع ہو رہا ہے';

  @override
  String exportProgressCaption(int done, int total) {
    return '$total میں سے مرحلہ $done';
  }

  @override
  String get exportSavingCaption => 'فائل محفوظ کرنے کی جگہ چنیں';

  @override
  String get exportCancel => 'ایکسپورٹ منسوخ کریں';

  @override
  String exportSaved(String fileName, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count چیزیں',
      one: '1 چیز',
    );
    return '⁨$fileName⁩ محفوظ ہو گئی جس میں $_temp0 ہیں۔';
  }

  @override
  String get exportCancelledNotice =>
      'ایکسپورٹ منسوخ ہو گئی۔ کوئی فائل نہیں لکھی گئی۔';

  @override
  String get exportNothingNotice =>
      'ایکسپورٹ کرنے کو کچھ نہیں تھا، اس لیے کوئی فائل نہیں لکھی گئی۔';

  @override
  String get exportFailedNotice =>
      'ایکسپورٹ مکمل نہیں ہوئی اور کوئی فائل نہیں لکھی گئی۔ دوبارہ کوشش کریں۔';

  @override
  String onboardStepOf(int step, int total) {
    return '$total میں سے مرحلہ $step';
  }

  @override
  String onboardChoicesMade(int made, int total) {
    return '$total میں سے $made انتخاب کیے گئے';
  }

  @override
  String get onboardLookTitle => 'ایک انداز چنیں';

  @override
  String get onboardLookBody =>
      'انتخاب کرتے ہی TaskFlow بدل جاتا ہے۔ تمام تھیمز ترتیبات میں \"ظاہری شکل\" کے تحت ہیں۔';

  @override
  String get onboardSkip => 'سیٹ اپ چھوڑیں';

  @override
  String get onboardSkipTitle => 'سیٹ اپ چھوڑیں؟';

  @override
  String get onboardSkipBody =>
      'سب کچھ دکھایا جاتا رہے گا اور کچھ شامل نہیں ہوگا۔ آپ اسے کسی بھی وقت ترتیبات میں \"ماڈیول اور سیٹ اپ\" کے تحت بدل سکتے ہیں۔';

  @override
  String get onboardSkipConfirm => 'سیٹ اپ چھوڑیں';

  @override
  String get onboardBack => 'واپس';

  @override
  String get onboardNext => 'آگے';

  @override
  String get onboardFinish => 'ختم کریں';

  @override
  String get onboardWorking => 'سیٹ اپ ہو رہا ہے';

  @override
  String get onboardRestore => 'اس کی بجائے بیک اپ سے بحال کریں';

  @override
  String get onboardWelcomeTitle => 'TaskFlow میں خوش آمدید';

  @override
  String get onboardWelcomeBody =>
      'کام، وقت، عادات، نوٹس اور پیسے ایک ایپ میں، آپ کے آلات پر محفوظ۔ تین مختصر انتخاب اسے ترتیب دیتے ہیں؛ آپ انہیں بعد میں بدل سکتے ہیں۔';

  @override
  String get onboardFocusTitle => 'آپ اسے کس لیے استعمال کریں گے؟';

  @override
  String get onboardFocusWork => 'کام کاج';

  @override
  String get onboardFocusWorkHint => 'منصوبے، کیلنڈر، توجہ کے سیشن اور تجزیہ';

  @override
  String get onboardFocusPersonal => 'ذاتی';

  @override
  String get onboardFocusPersonalHint => 'عادات، نوٹس، پیسے اور کیلنڈر';

  @override
  String get onboardFocusStudy => 'پڑھائی';

  @override
  String get onboardFocusStudyHint => 'کیلنڈر، عادات، توجہ کے سیشن اور نوٹس';

  @override
  String get onboardModulesTitle => 'چنیں کیا دکھانا ہے';

  @override
  String get onboardModulesBody =>
      'مینو میں صرف TaskFlow کے وہی حصے دکھائیں جو آپ چاہتے ہیں۔ کسی حصے کو چھپانے سے کچھ حذف نہیں ہوتا۔';

  @override
  String get onboardModulesAlways =>
      'آج، کام اور ترتیبات ہمیشہ دکھائے جاتے ہیں۔';

  @override
  String get onboardModuleInbox => 'فوری اندراج اور ترتیب کے منتظر کام';

  @override
  String get onboardModuleCalendar =>
      'ہفتے اور مہینے کے منظر، روزانہ منصوبہ اور توانائی کے اوقات';

  @override
  String get onboardModuleProjects => 'منصوبے، شعبے، ٹیگ اور سنگ میل';

  @override
  String get onboardModuleHabits =>
      'عادات، روزانہ معمول، اہداف اور صحت و تندرستی';

  @override
  String get onboardModuleFocus => 'ٹائمر، توجہ کے سیشن اور ریکارڈ';

  @override
  String get onboardModuleNotes => 'نوٹس، فولڈر، سانچے اور پڑھنے کی فہرست';

  @override
  String get onboardModuleFinance => 'اکاؤنٹس، لین دین، بجٹ، بچت اور قرض';

  @override
  String get onboardModuleAnalytics => 'آپ کے کام، وقت اور عادات کے چارٹ';

  @override
  String get onboardModuleAutomations =>
      'ایسے اصول جو کچھ ہونے پر خود عمل کرتے ہیں';

  @override
  String get onboardReadyTitle => 'آپ تیار ہیں';

  @override
  String onboardReadySummary(int shown, int total) {
    return '$total میں سے $shown ماڈیول دکھائے گئے ہیں۔';
  }

  @override
  String get onboardReadyChangeLater =>
      'اسے کسی بھی وقت ترتیبات میں \"ماڈیول اور سیٹ اپ\" کے تحت بدلیں۔';

  @override
  String get onboardSampleTitle => 'نمونے کا ڈیٹا';

  @override
  String get onboardSampleBody =>
      'چند کاموں والا ایک چھوٹا نمونے کا منصوبہ شامل کریں تاکہ آپ گھوم پھر کر دیکھ سکیں۔ آپ اسے ایک بٹن سے ہٹا سکتے ہیں۔';

  @override
  String get onboardSampleToggle => 'نمونے کا ڈیٹا شامل کریں';

  @override
  String get onboardSampleProject => 'نمونہ: شروعات';

  @override
  String get onboardSampleTask1 =>
      'اس کام پر نشان لگائیں تاکہ دیکھیں مکمل کرنا کیسے کام کرتا ہے';

  @override
  String get onboardSampleTask2 => '\"نیا\" بٹن سے اپنا کوئی کام شامل کریں';

  @override
  String get onboardSampleTask3 => 'کام کی تفصیل دیکھنے کے لیے اسے کھولیں';

  @override
  String get onboardSampleTask4 => 'یہ زیادہ ترجیح کا ہے';

  @override
  String get onboardSampleTask5 => 'دیکھ لینے کے بعد نمونے کا ڈیٹا ہٹا دیں';

  @override
  String get onboardFailed =>
      'سیٹ اپ مکمل نہیں ہوا اور کچھ نہیں بدلا۔ دوبارہ کوشش کریں۔';

  @override
  String get onboardDemoBanner => 'آپ نمونے کا ڈیٹا دیکھ رہے ہیں۔';

  @override
  String get onboardDemoRemove => 'نمونے کا ڈیٹا ہٹائیں';

  @override
  String get onboardDemoDismiss => 'ہٹائیں';

  @override
  String get modulesSectionTitle => 'ماڈیول';

  @override
  String get modulesRowTitle => 'ماڈیول اور سیٹ اپ';

  @override
  String get modulesRowBody =>
      'ایپ کے حصے دکھائیں یا چھپائیں، نمونے کا ڈیٹا ہٹائیں، سیٹ اپ دوبارہ چلائیں';

  @override
  String get modulesTitle => 'ماڈیول اور سیٹ اپ';

  @override
  String get modulesIntro =>
      'چنیں کہ TaskFlow کے کون سے حصے مینو میں نظر آئیں۔';

  @override
  String get modulesDataSafe =>
      'ماڈیول چھپانے سے اس کا ڈیٹا کبھی حذف نہیں ہوتا۔ اسے دوبارہ دکھائیں تو سب کچھ موجود ہوگا۔';

  @override
  String get modulesLoading => 'آپ کا انتخاب لوڈ ہو رہا ہے';

  @override
  String get modulesErrorTitle => 'آپ کا انتخاب لوڈ نہیں ہو سکا';

  @override
  String get modulesErrorBody =>
      'سب کچھ دکھایا جاتا رہتا ہے۔ دوبارہ کوشش کریں۔';

  @override
  String get modulesRetry => 'دوبارہ کوشش کریں';

  @override
  String get modulesSaveFailed => 'وہ تبدیلی محفوظ نہیں ہو سکی۔ کچھ نہیں بدلا۔';

  @override
  String get modulesSampleTitle => 'نمونے کا ڈیٹا';

  @override
  String modulesSampleBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'آپ کی فہرستوں میں نمونے کے $count کام ہیں۔',
      one: 'آپ کی فہرستوں میں نمونے کا 1 کام ہے۔',
    );
    return '$_temp0';
  }

  @override
  String get modulesSampleRemoveButton => 'نمونے کا ڈیٹا ہٹائیں';

  @override
  String get modulesSampleRemoveTitle => 'نمونے کا ڈیٹا ہٹائیں؟';

  @override
  String get modulesSampleRemoveBody =>
      'صرف نمونے کے کام ہٹائے جاتے ہیں، اور نمونے کا منصوبہ اگر خالی ہو۔ جو کچھ آپ نے شامل کیا وہ رہتا ہے۔';

  @override
  String get modulesSampleRemoveConfirm => 'ہٹائیں';

  @override
  String modulesSampleRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'نمونے کے $count کام ہٹا دیے گئے۔',
      one: 'نمونے کا 1 کام ہٹا دیا گیا۔',
      zero: 'ہٹانے کے لیے نمونے کا کوئی کام نہیں بچا تھا۔',
    );
    return '$_temp0';
  }

  @override
  String get modulesSampleRemoveFailed => 'نمونے کا ڈیٹا ہٹایا نہیں جا سکا۔';

  @override
  String get modulesSetupTitle => 'سیٹ اپ';

  @override
  String get modulesSetupBody =>
      'پہلی بار کے انتخابات دوبارہ دیکھیں۔ کچھ حذف نہیں ہوتا۔';

  @override
  String get modulesSetupButton => 'سیٹ اپ دوبارہ چلائیں';

  @override
  String get rpgTitle => 'پیش رفت';

  @override
  String get rpgTabsLabel => 'پیش رفت کے حصے';

  @override
  String get rpgTabCharacter => 'کردار';

  @override
  String get rpgTabCards => 'کارڈ';

  @override
  String get rpgTabProgram => '66 دن کا ری سیٹ';

  @override
  String get rpgTabAchievements => 'کامیابیاں';

  @override
  String get rpgTabSeasons => 'سیزن';

  @override
  String get rpgTabRecords => 'ریکارڈ';

  @override
  String get rpgOpenFromHabits => 'پیش رفت';

  @override
  String get rpgLoadErrorTitle => 'آپ کی پیش رفت لوڈ نہیں ہو سکی';

  @override
  String get rpgLoadError => 'کچھ ضائع نہیں ہوا۔ دوبارہ کوشش کریں۔';

  @override
  String get rpgRetry => 'دوبارہ کوشش کریں';

  @override
  String get rpgLoading => 'آپ کی پیش رفت لوڈ ہو رہی ہے';

  @override
  String rpgLevel(int level) {
    return 'لیول $level';
  }

  @override
  String rpgXpInLevel(int current, int needed) {
    return 'اگلے لیول تک $needed XP میں سے $current';
  }

  @override
  String rpgTotalXp(int xp) {
    return 'کل $xp XP';
  }

  @override
  String rpgLevelBarLabel(int level) {
    return 'لیول $level میں پیش رفت';
  }

  @override
  String get rpgBeginningTitle => 'آپ کی کہانی یہاں سے شروع ہوتی ہے';

  @override
  String get rpgBeginningBody =>
      'آپ لیول 1 پر ہیں اور ابھی کوئی XP نہیں۔ کوئی کام مکمل کریں، عادت پر نشان لگائیں یا توجہ کا سیشن مکمل کریں تو وہ یہاں نظر آئے گا۔';

  @override
  String get rpgStatsHeading => 'صفات';

  @override
  String get rpgStatStrength => 'طاقت';

  @override
  String get rpgStatIntelligence => 'ذہانت';

  @override
  String get rpgStatDiscipline => 'نظم و ضبط';

  @override
  String get rpgStatWisdom => 'دانائی';

  @override
  String get rpgStatFocus => 'توجہ';

  @override
  String get rpgStatBlurbStrength => 'صحت، جسمانی فٹنس اور جسمانی عادات۔';

  @override
  String get rpgStatBlurbIntelligence => 'سیکھنا، مطالعہ اور ترقی۔';

  @override
  String get rpgStatBlurbDiscipline =>
      'مکمل کیے گئے کام، نبھائی گئی عادات اور پورا کیا گیا کام۔';

  @override
  String get rpgStatBlurbWisdom => 'منصوبہ بندی، پیسے اور غور و فکر۔';

  @override
  String get rpgStatBlurbFocus => 'گہرا کام اور توجہ کے سیشن۔';

  @override
  String rpgStatLevelXp(int level, int xp) {
    return 'لیول $level · $xp XP';
  }

  @override
  String rpgStatToNext(int current, int needed) {
    return 'اگلے لیول تک $needed XP میں سے $current';
  }

  @override
  String get rpgStatDetailHow => 'یہ کیسے ملتا ہے';

  @override
  String get rpgStatRulesFocus =>
      'ہر مکمل توجہ کا سیشن توجہ کے XP بڑھاتا ہے: ہر پانچ منٹ پر ایک پوائنٹ، کم از کم دو۔';

  @override
  String get rpgStatRulesDiscipline =>
      'ہر عادت کا نشان 3 اور ہر 66 دن کی حاضری 5 بڑھاتی ہے۔ مکمل کیا گیا کام 4 بڑھاتا ہے جب اس کا زمرہ باقی صفات میں سے کسی کا نہ ہو۔';

  @override
  String get rpgStatRulesOther =>
      'میل کھاتے زمرے کا مکمل کیا گیا کام اس صفت میں 4 XP بڑھاتا ہے۔';

  @override
  String get rpgStatClose => 'بند کریں';

  @override
  String get rpgHardHeading => 'سخت موڈ';

  @override
  String get rpgHardOffSummary =>
      'بند۔ اسے چالو کریں تو ہر اس دن ایک زندگی جاتی ہے جس میں کوئی کام، عادت یا توجہ کا سیشن مکمل نہ ہو۔';

  @override
  String get rpgHardOnSummary =>
      'چالو۔ جس دن کوئی کام، عادت یا توجہ کا سیشن مکمل نہ ہو اس دن ایک زندگی جاتی ہے۔';

  @override
  String rpgHardLives(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count زندگیاں باقی',
      one: '1 زندگی باقی',
    );
    return '$_temp0';
  }

  @override
  String rpgHardStreak(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'لگاتار $count صاف دن',
      one: 'لگاتار 1 صاف دن',
    );
    return '$_temp0';
  }

  @override
  String get rpgHardSwitch => 'سخت موڈ';

  @override
  String get rpgHardOnTitle => 'سخت موڈ چالو کریں؟';

  @override
  String rpgHardOnBody(int xp) {
    return 'کل سے ہر وہ دن جس میں کوئی کام، عادت یا توجہ کا سیشن مکمل نہ ہو ایک زندگی لیتا ہے۔ جب آپ کی 3 زندگیوں میں سے آخری ختم ہو جائے تو آپ کے $xp XP کم ہو جاتے ہیں اور زندگیاں پھر 3 ہو جاتی ہیں۔';
  }

  @override
  String get rpgHardOnConfirm => 'چالو کریں';

  @override
  String get rpgHardOffTitle => 'سخت موڈ بند کریں؟';

  @override
  String get rpgHardOffBody =>
      'زندگیاں اور صاف دنوں کا سلسلہ شمار ہونا بند ہو جاتا ہے۔ جو دن پہلے ہی جانچے جا چکے وہ جانچے ہوئے ہی رہتے ہیں۔';

  @override
  String get rpgHardOffConfirm => 'بند کریں';

  @override
  String get rpgHardCancel => 'منسوخ کریں';

  @override
  String get rpgHardFailed => 'سخت موڈ بدلا نہیں جا سکا۔ کچھ نہیں بدلا۔';

  @override
  String get rpgRecentHeading => 'حالیہ XP';

  @override
  String get rpgRecentEmpty =>
      'آپ کے کمائے ہوئے XP یہاں درج ہوتے ہیں، نئے سب سے اوپر۔';

  @override
  String get rpgHistoryOpen => 'XP کا ریکارڈ';

  @override
  String get rpgHistoryEmpty => 'ابھی کوئی XP نہیں۔';

  @override
  String rpgAwardRow(String what, int xp, String date) {
    return '⁨$what⁩، $xp XP، ⁨$date⁩';
  }

  @override
  String rpgXpGain(int xp) {
    return '+$xp XP';
  }

  @override
  String rpgXpLoss(int xp) {
    return '-$xp XP';
  }

  @override
  String get rpgKindTaskComplete => 'کام مکمل ہوا';

  @override
  String get rpgKindHabitComplete => 'عادت پر نشان لگا';

  @override
  String get rpgKindRoutineStep => 'معمول کا مرحلہ';

  @override
  String get rpgKindStreakDay => 'سلسلے کا دن';

  @override
  String get rpgKindStreak7 => '7 دن کا سلسلہ';

  @override
  String get rpgKindStreak30 => '30 دن کا سلسلہ';

  @override
  String get rpgKindStreak100 => '100 دن کا سلسلہ';

  @override
  String get rpgKindSprintComplete => 'اسپرنٹ مکمل ہوا';

  @override
  String get rpgKindGoalKrProgress => 'کلیدی نتیجے کی پیش رفت';

  @override
  String get rpgKindFocusSession => 'توجہ کا سیشن';

  @override
  String get rpgKindFocus1h => 'ایک گھنٹے کی توجہ';

  @override
  String get rpgKindDailyLogin => 'روزانہ لاگ ان';

  @override
  String get rpgKindWeeklyChallenge => 'ہفتہ وار چیلنج';

  @override
  String get rpgKindCombo5 => '5 کا کومبو';

  @override
  String get rpgKindCombo10 => '10 کا کومبو';

  @override
  String get rpgKindBadgeEarned => 'بیج ملا';

  @override
  String get rpgKindCardEarned => 'کارڈ ملا';

  @override
  String get rpgKindProgramCheckIn => '66 دن کے ری سیٹ کی حاضری';

  @override
  String get rpgKindHardModePenalty => 'سخت موڈ کا جرمانہ';

  @override
  String get rpgKindOther => 'انعام';

  @override
  String rpgSummaryCards(int owned, int total) {
    return '$total میں سے $owned کارڈ';
  }

  @override
  String rpgSummaryBadges(int owned, int total) {
    return '$total میں سے $owned بیج';
  }

  @override
  String rpgSummaryShields(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count سلسلہ بچانے والی ڈھالیں',
      one: '1 سلسلہ بچانے والی ڈھال',
    );
    return '$_temp0';
  }

  @override
  String rpgSummaryCombo(int count) {
    return 'آج کا کومبو: $count';
  }

  @override
  String rpgSeasonHeading(int number) {
    return 'سیزن $number';
  }

  @override
  String rpgSeasonLine(int xp, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days دن باقی',
      one: '1 دن باقی',
    );
    return '$xp XP، $_temp0';
  }

  @override
  String get rpgSeasonNone =>
      'آپ کا پہلا سیزن آپ کے پہلے XP کے ساتھ شروع ہوتا ہے۔';

  @override
  String get rpgSeeCards => 'کارڈ';

  @override
  String get rpgSeeBadges => 'کامیابیاں';

  @override
  String get rpgSeeProgram => '66 دن کا ری سیٹ';

  @override
  String get rpgSeeSeasons => 'سیزن';

  @override
  String get rpgCelebrationsHeading => 'جشن';

  @override
  String get rpgCelebrationsSwitch => 'جشن دکھائیں';

  @override
  String get rpgCelebrationsHelp =>
      'لیول بڑھنے یا بیج یا کارڈ ملنے پر ایک مختصر پیغام۔ صرف اسی آلے پر۔ XP دونوں صورتوں میں ملتے ہیں۔';

  @override
  String get rpgCelebrationsFailed => 'وہ ترتیب محفوظ نہیں ہو سکی۔';

  @override
  String get rcardHeading => 'مجموعہ';

  @override
  String rcardProgressLine(int owned, int total) {
    return '$total میں سے $owned کارڈ';
  }

  @override
  String get rcardRarityCommon => 'عام';

  @override
  String get rcardRarityRare => 'نایاب';

  @override
  String get rcardRarityEpic => 'ایپک';

  @override
  String get rcardRarityLegendary => 'افسانوی';

  @override
  String rcardRarityProgress(String rarity, int owned, int total) {
    return '⁨$rarity⁩: $total میں سے $owned';
  }

  @override
  String get rcardFilterAll => 'سب';

  @override
  String get rcardStateOwned => 'حاصل';

  @override
  String get rcardStateLocked => 'مقفل';

  @override
  String rcardEarnedOn(String date) {
    return '⁨$date⁩ کو ملا';
  }

  @override
  String rcardTileLabel(String name, String rarity, String state) {
    return '⁨$name⁩، ⁨$rarity⁩، ⁨$state⁩';
  }

  @override
  String get rcardHintHeading => 'اسے کیسے حاصل کریں';

  @override
  String get rcardNoMatchTitle => 'کوئی کارڈ میل نہیں کھاتا';

  @override
  String get rcardNoMatchBody => 'کوئی اور نایابی آزمائیں یا ہر کارڈ دکھائیں۔';

  @override
  String get rcardClearFilters => 'تمام کارڈ دکھائیں';

  @override
  String get rcardClose => 'بند کریں';

  @override
  String get rprogEmptyTitle => '66 دن میں عادت بنائیں';

  @override
  String get rprogEmptyBody =>
      'ایک چیز چنیں اور 66 دن تک روز حاضری لگائیں۔ ایک دن چھوٹ جانے سے یہ ختم نہیں ہوتا: دوبارہ کب شروع کرنا ہے یہ آپ طے کرتے ہیں۔';

  @override
  String get rprogStart => 'آج شروع کریں';

  @override
  String get rprogStartFailed => 'پروگرام شروع نہیں ہو سکا۔';

  @override
  String rprogDayOf(int day) {
    return '66 میں سے دن $day';
  }

  @override
  String rprogStatChecked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count دن کی حاضری لگی',
      one: '1 دن کی حاضری لگی',
    );
    return '$_temp0';
  }

  @override
  String rprogStatMissed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count دن چھوٹ گئے',
      one: '1 دن چھوٹ گیا',
    );
    return '$_temp0';
  }

  @override
  String rprogStatStreak(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count دن کا سلسلہ',
      one: '1 دن کا سلسلہ',
    );
    return '$_temp0';
  }

  @override
  String get rprogCheckIn => 'آج کی حاضری لگائیں';

  @override
  String get rprogCheckedToday => 'آج کی حاضری لگ گئی';

  @override
  String rprogCheckInTitle(int day) {
    return 'دن $day کی حاضری لگائیں';
  }

  @override
  String get rprogNoteLabel => 'نوٹ (اختیاری)';

  @override
  String get rprogNoteHint => 'آج کا دن کیسا رہا؟';

  @override
  String get rprogCheckInSave => 'حاضری لگائیں';

  @override
  String get rprogCancel => 'منسوخ کریں';

  @override
  String get rprogCheckInFailed => 'حاضری محفوظ نہیں ہو سکی۔';

  @override
  String rprogEnded(int count) {
    return '66 دن ختم ہو گئے: 66 میں سے $count کی حاضری لگی۔ جب چاہیں نیا پروگرام شروع کریں۔';
  }

  @override
  String get rprogCompleted => '66 دن کی حاضری لگ گئی۔ شاباش۔';

  @override
  String get rprogGridLabel => '66 دن';

  @override
  String rprogCellChecked(int day) {
    return 'دن $day، حاضری لگی';
  }

  @override
  String rprogCellMissed(int day) {
    return 'دن $day، چھوٹ گیا';
  }

  @override
  String rprogCellToday(int day) {
    return 'دن $day، آج، ابھی حاضری نہیں لگی';
  }

  @override
  String rprogCellFuture(int day) {
    return 'دن $day، ابھی نہیں';
  }

  @override
  String rprogNoteTitle(int day) {
    return 'دن $day کا نوٹ';
  }

  @override
  String get rprogNoteEmpty => 'اس دن کا کوئی نوٹ نہیں۔';

  @override
  String get rprogNoteSave => 'نوٹ محفوظ کریں';

  @override
  String get rprogNoteSaveFailed => 'نوٹ محفوظ نہیں ہو سکا۔';

  @override
  String rprogResetNudge(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'لگاتار $count دن چھوٹے۔',
      one: 'لگاتار 1 دن چھوٹا۔',
    );
    return '$_temp0 دن چھوٹنے سے پروگرام ختم نہیں ہوتا۔ اگر آپ صاف سلسلہ چاہتے ہیں تو دوبارہ شروع کر سکتے ہیں۔ کچھ خود بخود ری سیٹ نہیں ہوتا۔';
  }

  @override
  String get rprogReset => 'پروگرام ری سیٹ کریں';

  @override
  String get rprogResetTitle => '66 دن کا پروگرام ری سیٹ کریں؟';

  @override
  String rprogResetMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count حاضری والے دن',
      one: '1 حاضری والے دن',
    );
    return 'یہ پروگرام اور اس کے $_temp0 آرکائیو کر دیتا ہے۔ اسے واپس نہیں کیا جا سکتا۔ آپ کے کمائے ہوئے XP رہتے ہیں۔';
  }

  @override
  String get rprogResetPhrase => 'reset';

  @override
  String get rprogResetField => 'تصدیق کے لیے \"reset\" لکھیں';

  @override
  String get rprogResetDisabled => 'جاری رکھنے کے لیے لفظ لکھیں';

  @override
  String get rprogResetConfirm => 'ری سیٹ کریں';

  @override
  String get rprogResetFailed => 'پروگرام ری سیٹ نہیں ہو سکا۔';

  @override
  String get rprogHistoryHeading => 'پچھلے پروگرام';

  @override
  String rprogHistoryLine(String title, String date, int checked) {
    return '⁨$title⁩، آغاز ⁨$date⁩: 66 میں سے $checked دن';
  }

  @override
  String get rprogHistoryReset => 'ری سیٹ';

  @override
  String get rprogHistoryDone => 'مکمل';

  @override
  String get rprogHistoryEnded => 'ختم';

  @override
  String rbadgeSummary(int owned, int total, int percent) {
    return '$total میں سے $owned ملے، $percent% مکمل';
  }

  @override
  String rbadgeTierCount(String tier, int owned, int total) {
    return '⁨$tier⁩: $total میں سے $owned';
  }

  @override
  String get rbadgeTierBronze => 'کانسی';

  @override
  String get rbadgeTierSilver => 'چاندی';

  @override
  String get rbadgeTierGold => 'سونا';

  @override
  String get rbadgeTierDiamond => 'ہیرا';

  @override
  String get rbadgeFilterAll => 'سب';

  @override
  String get rbadgeStateEarned => 'ملا';

  @override
  String get rbadgeStateNotYet => 'ابھی نہیں';

  @override
  String rbadgeTileLabel(String name, String tier, String state) {
    return '⁨$name⁩، ⁨$tier⁩، ⁨$state⁩';
  }

  @override
  String rbadgeProgress(int current, int target) {
    return '$target میں سے $current';
  }

  @override
  String rbadgeEarnedOn(String date) {
    return '⁨$date⁩ کو ملا';
  }

  @override
  String get rbadgeCondition => 'اس کے لیے کیا چاہیے';

  @override
  String rbadgeNeeds(String description, int target) {
    return '⁨$description⁩ $target درکار ہیں۔';
  }

  @override
  String get rbadgeNoMatchTitle => 'کوئی بیج میل نہیں کھاتا';

  @override
  String get rbadgeNoMatchBody => 'کوئی اور درجہ آزمائیں یا ہر بیج دکھائیں۔';

  @override
  String get rbadgeClear => 'تمام بیج دکھائیں';

  @override
  String get rbadgeClose => 'بند کریں';

  @override
  String get rcelDismiss => 'ہٹائیں';

  @override
  String get rcelView => 'دیکھیں';

  @override
  String get rcelRegion => 'جشن';

  @override
  String rcelLevelUp(int level) {
    return 'لیول $level';
  }

  @override
  String rcelLevelUpBody(int level) {
    return 'آپ لیول $level پر پہنچ گئے۔';
  }

  @override
  String rcelBadge(String name) {
    return 'بیج ملا: ⁨$name⁩';
  }

  @override
  String get rcelBadgeUnknown => 'بیج ملا';

  @override
  String rcelCard(String name) {
    return 'کارڈ کھل گیا: ⁨$name⁩';
  }

  @override
  String get rcelCardUnknown => 'کارڈ کھل گیا';

  @override
  String get rcelProgram => '66 دن کا ری سیٹ مکمل';

  @override
  String get rcelProgramBody => '66 دن کی حاضری لگ گئی۔';

  @override
  String get rcelChallenge => 'ہفتہ وار چیلنج مکمل';

  @override
  String rcelStreak(int count) {
    return '$count دن کا سلسلہ';
  }

  @override
  String rcelCombo(int count) {
    return '$count کا کومبو';
  }

  @override
  String rcelXp(int amount) {
    return '+$amount XP';
  }

  @override
  String rcelSeasonEnded(int number, String rank) {
    return 'سیزن $number ختم ہوا: ⁨$rank⁩';
  }

  @override
  String get rseasonNoneTitle => 'ابھی کوئی سیزن نہیں';

  @override
  String get rseasonNoneBody =>
      'آپ کا پہلا 30 دن کا سیزن اسی دن شروع ہوتا ہے جب آپ اپنے پہلے XP کماتے ہیں۔';

  @override
  String rseasonRange(String start, String end) {
    return '⁨$start⁩ تا ⁨$end⁩';
  }

  @override
  String rseasonDaysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count دن باقی',
      one: '1 دن باقی',
    );
    return '$_temp0';
  }

  @override
  String rseasonXp(int xp) {
    return '$xp XP';
  }

  @override
  String rseasonTasks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کام مکمل ہوئے',
      one: '1 کام مکمل ہوا',
    );
    return '$_temp0';
  }

  @override
  String get rseasonFirst =>
      'یہ آپ کا پہلا سیزن ہے، اس لیے ابھی ہرانے کو کچھ نہیں۔ اب آپ جو بھی XP کمائیں گے وہ اگلے سیزن کا معیار بنے گا۔';

  @override
  String rseasonRival(int xp) {
    return 'آپ کا پہلے کا بہترین سیزن: $xp XP';
  }

  @override
  String rseasonGap(int xp) {
    return 'اسے ہرانے کے لیے $xp XP';
  }

  @override
  String get rseasonAhead => 'آپ اپنے پہلے کے بہترین سیزن سے آگے ہیں۔';

  @override
  String rseasonProjected(int xp, String rank) {
    return '$xp XP کی راہ پر، ⁨$rank⁩';
  }

  @override
  String get rseasonHistoryHeading => 'پچھلے سیزن';

  @override
  String rseasonRowLabel(int number, int xp, String rank) {
    return 'سیزن $number، $xp XP، ⁨$rank⁩';
  }

  @override
  String get rseasonClose => 'بند کریں';

  @override
  String rseasonRankEarned(String rank) {
    return 'حاصل کردہ درجہ: ⁨$rank⁩';
  }

  @override
  String get rseasonRankHelpOpen => 'درجے کیسے کام کرتے ہیں';

  @override
  String get rseasonRankHelpTitle => 'سیزن کے درجے';

  @override
  String get rseasonRankHelpBody =>
      'سیزن کا درجہ اس کے XP کا آپ کے پہلے کے بہترین سیزن سے موازنہ کرتا ہے۔';

  @override
  String rseasonRankBelow(String rank, int percent) {
    return '⁨$rank⁩: اس کے $percent% سے کم';
  }

  @override
  String rseasonRankFrom(String rank, int percent) {
    return '⁨$rank⁩: $percent% یا زیادہ';
  }

  @override
  String get rseasonRankFirstRule =>
      'پہلے سیزن کا موازنہ کسی سے نہیں ہو سکتا: کوئی بھی XP 120% شمار ہوتا ہے اور XP نہ ہوں تو 0%۔';

  @override
  String get rseasonRankBronze => 'کانسی';

  @override
  String get rseasonRankSilver => 'چاندی';

  @override
  String get rseasonRankGold => 'سونا';

  @override
  String get rseasonRankPlatinum => 'پلاٹینم';

  @override
  String get rseasonRankDiamond => 'ہیرا';

  @override
  String get rseasonRankLegend => 'لیجنڈ';

  @override
  String get rrecHeading => 'ذاتی ریکارڈ';

  @override
  String rrecNeeds(int min, int have) {
    return 'ریکارڈ $min دن بعد نظر آتے ہیں جن میں کام، توجہ کے سیشن یا عادات مکمل ہوئی ہوں۔ آپ کے $have ہیں۔';
  }

  @override
  String rrecDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count دن',
      one: '1 دن',
    );
    return '$_temp0';
  }

  @override
  String rrecTasksCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کام',
      one: '1 کام',
    );
    return '$_temp0';
  }

  @override
  String get rrecMostTasks => 'ایک دن میں سب سے زیادہ کام';

  @override
  String rrecOnDate(String what, String date) {
    return '⁨$date⁩ کو ⁨$what⁩';
  }

  @override
  String get rrecLongestRun => 'فعال دنوں کا سب سے لمبا سلسلہ';

  @override
  String get rrecFocusDay => 'ایک دن میں سب سے زیادہ توجہ';

  @override
  String get rrecFocusWeek => 'ایک ہفتے میں سب سے زیادہ توجہ';

  @override
  String rrecMinutesOn(int minutes, String date) {
    return '⁨$date⁩ کو $minutes منٹ';
  }

  @override
  String rrecMinutesWeek(int minutes, String date) {
    return '$minutes منٹ، ہفتہ ⁨$date⁩';
  }

  @override
  String get rrecWeekday => 'ہفتے کا سب سے کارآمد دن';

  @override
  String get rrecHour => 'سب سے کارآمد گھنٹہ';

  @override
  String rrecWithCount(String label, String tasks) {
    return '⁨$label⁩ (⁨$tasks⁩)';
  }

  @override
  String get rrecBestMonth => 'بہترین مہینہ';

  @override
  String get rrecWrappedHeading => 'سال کا جائزہ';

  @override
  String get rrecYearPicker => 'سال';

  @override
  String rrecWrappedNeeds(int min, int year, int have) {
    return 'آپ کے سال کے جائزے کے لیے $year میں کم از کم $min فعال دن چاہییں۔ آپ کے $have ہیں۔';
  }

  @override
  String get rrecWrappedNoHistory =>
      'ابھی کچھ درج نہیں۔ جب آپ کام مکمل کریں گے، توجہ کریں گے یا عادات پر نشان لگائیں گے تو آپ کے سال کا جائزہ یہاں نظر آئے گا۔';

  @override
  String rrecStoryActive(String span, int year) {
    return '$year میں ⁨$span⁩';
  }

  @override
  String get rrecStoryActiveLead => 'فعال دن';

  @override
  String rrecStoryTasks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کام مکمل ہوئے',
      one: '1 کام مکمل ہوا',
    );
    return '$_temp0';
  }

  @override
  String rrecStoryBestDay(String date, String tasks) {
    return 'بہترین دن: ⁨$date⁩، ⁨$tasks⁩';
  }

  @override
  String rrecStoryFocus(int minutes) {
    return '$minutes منٹ کی توجہ';
  }

  @override
  String rrecStoryHabits(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'عادت کے $count نشان',
      one: 'عادت کا 1 نشان',
    );
    return '$_temp0';
  }

  @override
  String rrecStoryXp(int xp) {
    return '$xp XP کمائے';
  }

  @override
  String rrecStoryLevels(int from, int to) {
    return 'لیول $from سے لیول $to';
  }

  @override
  String rrecStoryBadges(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count بیج ملے',
      one: '1 بیج ملا',
    );
    return '$_temp0';
  }

  @override
  String rrecStoryCards(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کارڈ کھلے',
      one: '1 کارڈ کھلا',
    );
    return '$_temp0';
  }

  @override
  String rrecStoryRun(String span) {
    return 'سب سے لمبا سلسلہ: ⁨$span⁩';
  }

  @override
  String rrecStoryMonth(String month) {
    return 'سب سے مصروف مہینہ: ⁨$month⁩';
  }

  @override
  String rrecStoryWeekday(String day) {
    return 'ہفتے کا سب سے مصروف دن: ⁨$day⁩';
  }

  @override
  String rrecPageLabel(int page, int total) {
    return '$total میں سے صفحہ $page';
  }

  @override
  String get rrecNext => 'آگے';

  @override
  String get rrecPrevious => 'پیچھے';

  @override
  String get rrecShare => 'تصویر کے طور پر محفوظ کریں';

  @override
  String get rrecShareTitle => 'اپنے سال کا جائزہ محفوظ کریں';

  @override
  String rrecShareName(int year) {
    return 'taskflow-$year.png';
  }

  @override
  String get rrecShareDone => 'تصویر محفوظ ہو گئی۔';

  @override
  String get rrecShareFailed => 'تصویر محفوظ نہیں ہو سکی۔';

  @override
  String get cfieldSectionTitle => 'کام';

  @override
  String get cfieldRowTitle => 'حسب ضرورت خانے';

  @override
  String get cfieldRowBody =>
      'اضافی خانے جو کاموں میں ہو سکتے ہیں: متن، اعداد، درجے، گھڑیاں، مقامات، بٹن';

  @override
  String get cfieldKeywords =>
      'حسب ضرورت خانے خصوصیات کالم صفات عالمی گھڑی مقام بٹن درجہ custom fields properties columns attributes world clock location button rating';

  @override
  String get cfieldTitle => 'حسب ضرورت خانے';

  @override
  String get cfieldBack => 'ترتیبات پر واپس';

  @override
  String get cfieldIntro =>
      'خانے ہر کام کی تفصیل میں نظر آتے ہیں۔ خانہ حذف کرنے سے اس کی قدریں تمام کاموں سے ہٹ جاتی ہیں۔';

  @override
  String get cfieldEmptyTitle => 'ابھی کوئی حسب ضرورت خانہ نہیں';

  @override
  String get cfieldEmptyBody =>
      'حسب ضرورت خانہ کاموں میں آپ کی اپنی تفصیل شامل کرتا ہے، جیسے گاہک کا نام، درجہ، کسی دوسرے شہر کا وقت یا کوئی بٹن جو کچھ کرتا ہو۔ ایک بنائیں اور وہ ہر کام میں نظر آئے گا۔';

  @override
  String get cfieldNew => 'نیا خانہ';

  @override
  String get cfieldNewTitle => 'نیا خانہ';

  @override
  String get cfieldEditTitle => 'خانے میں ترمیم';

  @override
  String get cfieldNameLabel => 'نام';

  @override
  String get cfieldTypeLabel => 'قسم';

  @override
  String get cfieldTypeFixed => 'خانہ بن جانے کے بعد قسم نہیں بدل سکتی۔';

  @override
  String get cfieldTypeText => 'متن';

  @override
  String get cfieldTypeNumber => 'عدد';

  @override
  String get cfieldTypeUrl => 'لنک';

  @override
  String get cfieldTypeCheckbox => 'چیک باکس';

  @override
  String get cfieldTypeSelect => 'انتخاب';

  @override
  String get cfieldTypeRating => 'درجہ';

  @override
  String get cfieldTypeDate => 'تاریخ';

  @override
  String get cfieldTypeWorldClock => 'عالمی گھڑی';

  @override
  String get cfieldTypeLocation => 'مقام';

  @override
  String get cfieldTypeButton => 'بٹن';

  @override
  String get cfieldTypeUnknown => 'نامعلوم قسم';

  @override
  String cfieldUsage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کاموں پر استعمال ہوا',
      one: '1 کام پر استعمال ہوا',
      zero: 'استعمال نہیں ہوا',
    );
    return '$_temp0';
  }

  @override
  String cfieldEditField(String name) {
    return '⁨$name⁩ میں ترمیم کریں';
  }

  @override
  String cfieldMoveUp(String name) {
    return '⁨$name⁩ اوپر کریں';
  }

  @override
  String cfieldMoveDown(String name) {
    return '⁨$name⁩ نیچے کریں';
  }

  @override
  String cfieldDeleteField(String name) {
    return '⁨$name⁩ حذف کریں';
  }

  @override
  String cfieldDeleteTitle(String name) {
    return '\"⁨$name⁩\" حذف کریں؟';
  }

  @override
  String get cfieldDeleteMessage =>
      'خانہ ہر کام سے غائب ہو جاتا ہے۔ آپ فوراً بعد اسے واپس کر سکتے ہیں۔';

  @override
  String get cfieldDeleteValues => 'ضائع ہونے والی قدریں';

  @override
  String get cfieldDeleteConfirm => 'خانہ حذف کریں';

  @override
  String get cfieldCancel => 'منسوخ کریں';

  @override
  String get cfieldSave => 'محفوظ کریں';

  @override
  String get cfieldSaving => 'خانہ محفوظ ہو رہا ہے';

  @override
  String get cfieldSaveFailed => 'خانہ محفوظ نہیں ہو سکا۔ کچھ نہیں بدلا۔';

  @override
  String cfieldDeleted(String name) {
    return '\"⁨$name⁩\" حذف ہو گیا';
  }

  @override
  String get cfieldErrorNameRequired => 'خانے کا نام لکھیں۔';

  @override
  String cfieldErrorNameTooLong(int max) {
    return 'زیادہ سے زیادہ $max حروف لکھیں۔';
  }

  @override
  String cfieldErrorNameTaken(String name) {
    return '\"⁨$name⁩\" نام کا خانہ پہلے سے موجود ہے۔';
  }

  @override
  String get cfieldOptionsLabel => 'انتخابات';

  @override
  String get cfieldOptionHint => 'انتخاب شامل کریں';

  @override
  String get cfieldOptionAdd => 'انتخاب شامل کریں';

  @override
  String cfieldRemoveOption(String option) {
    return '⁨$option⁩ ہٹائیں';
  }

  @override
  String get cfieldErrorOptionTaken => 'وہ انتخاب فہرست میں پہلے سے ہے۔';

  @override
  String get cfieldErrorOptionsRequired => 'کم از کم ایک انتخاب شامل کریں۔';

  @override
  String get cfieldButtonLabel => 'بٹن کا متن';

  @override
  String get cfieldButtonAction => 'دبانے پر';

  @override
  String get cfieldErrorButtonLabel => 'بٹن کے لیے کچھ متن لکھیں۔';

  @override
  String get cfieldActionComplete => 'کام مکمل کریں';

  @override
  String get cfieldActionNotify => 'یاد دہانی کا پیغام دکھائیں';

  @override
  String get cfieldActionLog => 'دبانے کی گنتی کریں';

  @override
  String get cfieldActionDuplicate => 'کام کی نقل بنائیں';

  @override
  String get cfieldShowOnCards => 'گیلری کارڈ پر دکھائیں';

  @override
  String get cfieldPanelTitle => 'حسب ضرورت خانے';

  @override
  String get cfieldPanelEmpty => 'اس کام میں ابھی کوئی حسب ضرورت خانہ نہیں۔';

  @override
  String get cfieldPanelManage => 'حسب ضرورت خانے سنبھالیں';

  @override
  String get cfieldValueFailed =>
      'وہ قدر محفوظ نہیں ہو سکی۔ اسے پہلے جیسا کر دیا گیا۔';

  @override
  String cfieldValueUnreadable(String type) {
    return 'محفوظ شدہ قدر ⁨$type⁩ خانے کے مطابق نہیں، اس لیے خالی دکھائی گئی ہے۔';
  }

  @override
  String get cfieldOptionsNone => 'کوئی انتخاب نہیں';

  @override
  String get cfieldSelectHint => 'ایک چنیں';

  @override
  String get cfieldErrorNumber => 'عدد لکھیں۔';

  @override
  String get cfieldErrorUrl => 'ویب پتہ لکھیں جیسے example.com۔';

  @override
  String get cfieldErrorDate => 'اصلی تاریخ لکھیں۔';

  @override
  String get cfieldErrorOption => 'انتخابات میں سے ایک چنیں۔';

  @override
  String get cfieldErrorRange => '1 سے 5 کا درجہ لکھیں۔';

  @override
  String get cfieldErrorShape => 'یہ قدر اس خانے کے لیے درست نہیں۔';

  @override
  String cfieldRatingStar(int stars, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      stars,
      locale: localeName,
      other: '$stars ستارے',
      one: '$stars ستارہ',
    );
    return '⁨$name⁩ کے لیے $_temp0';
  }

  @override
  String get cfieldLocationHint => 'پتہ یا جگہ کا نام';

  @override
  String get cfieldLatitude => 'عرض بلد';

  @override
  String get cfieldLongitude => 'طول بلد';

  @override
  String get cfieldErrorLocation => 'پتہ لکھیں، اور دونوں نقاط یا کوئی نہیں۔';

  @override
  String get cfieldOpenInMaps => 'نقشے میں کھولیں';

  @override
  String get cfieldOpenInMapsNone => 'پہلے کوئی مقام لکھیں۔';

  @override
  String get cfieldMapFailed => 'کوئی ایپ وہ جگہ نہیں کھول سکی۔';

  @override
  String cfieldButtonClicks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count بار دبایا گیا',
      one: 'ایک بار دبایا گیا',
      zero: 'ابھی دبایا نہیں گیا',
    );
    return '$_temp0';
  }

  @override
  String cfieldButtonBroken(String name) {
    return 'بٹن \"⁨$name⁩\" ترتیب شدہ نہیں۔ اسے ٹھیک کرنے کے لیے خانے میں ترمیم کریں۔';
  }

  @override
  String get cfieldButtonDoneComplete => 'کام مکمل ہو گیا۔';

  @override
  String get cfieldButtonDoneDuplicate => 'کام کی نقل بن گئی۔';

  @override
  String cfieldButtonDoneNotify(String label) {
    return '⁨$label⁩ دبایا گیا۔ اسے نہ بھولیں۔';
  }

  @override
  String get cfieldButtonDoneLog => 'دبانا گن لیا گیا۔';

  @override
  String get cfieldClockPick => 'شہر چنیں';

  @override
  String get cfieldClockClear => 'گھڑی ہٹائیں';

  @override
  String cfieldClockUnknown(String zone) {
    return 'ٹائم زون ⁨$zone⁩ اس آلے پر معلوم نہیں۔';
  }

  @override
  String cfieldClockNow(String city, String time, String day, String delta) {
    return '⁨$city⁩: ⁨$time⁩، ⁨$day⁩۔ ⁨$delta⁩';
  }

  @override
  String get cfieldClockSame => 'یہاں کے برابر وقت';

  @override
  String cfieldClockAhead(String amount) {
    return 'یہاں سے ⁨$amount⁩ آگے';
  }

  @override
  String cfieldClockBehind(String amount) {
    return 'یہاں سے ⁨$amount⁩ پیچھے';
  }

  @override
  String cfieldClockHours(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours گھنٹے',
      one: '$hours گھنٹہ',
    );
    return '$_temp0';
  }

  @override
  String cfieldClockMinutes(int minutes) {
    return '$minutes منٹ';
  }

  @override
  String cfieldClockHoursMinutes(int hours, int minutes) {
    return '$hours گھنٹے $minutes منٹ';
  }

  @override
  String get peopleRowTitle => 'لوگ';

  @override
  String get peopleRowBody => 'وہ لوگ جنہیں کام سونپے جا سکتے ہیں';

  @override
  String get peopleKeywords =>
      'لوگ ذمہ دار سونپنا مالک ٹیم اراکین اوتار people assignees assign owner team members avatar';

  @override
  String get peopleTitle => 'لوگ';

  @override
  String get peopleBack => 'ترتیبات پر واپس';

  @override
  String get peopleIntro =>
      'کام اس فہرست کے کسی شخص کو سونپے جا سکتے ہیں۔ کسی شخص کو حذف کرنے سے اس کے کام رہتے ہیں اور کسی کے سپرد نہیں رہتے۔';

  @override
  String get peopleEmptyTitle => 'ابھی کوئی شخص نہیں';

  @override
  String get peopleEmptyBody =>
      'ان لوگوں کو شامل کریں جنہیں آپ کام سونپتے ہیں، پھر کام کی تفصیل سے کوئی کام ان میں سے کسی کو دیں۔ آپ کاموں کی فہرست کو شخص کے مطابق چھانٹ سکتے ہیں۔';

  @override
  String get peopleAdd => 'شخص شامل کریں';

  @override
  String get peopleAddTitle => 'شخص شامل کریں';

  @override
  String get peopleEditTitle => 'شخص میں ترمیم';

  @override
  String get peopleNameLabel => 'نام';

  @override
  String get peopleAvatarLabel => 'اوتار';

  @override
  String get peopleAvatarHelp =>
      'ایک ایموجی یا چند حروف۔ اس کے نام کا پہلا حرف استعمال کرنے کے لیے خالی چھوڑیں۔';

  @override
  String get peopleOptional => 'اختیاری';

  @override
  String get peopleSave => 'محفوظ کریں';

  @override
  String get peopleCancel => 'منسوخ کریں';

  @override
  String get peopleSaving => 'محفوظ ہو رہا ہے';

  @override
  String get peopleSaveFailed => 'وہ محفوظ نہیں ہو سکا۔ کچھ نہیں بدلا۔';

  @override
  String peopleTaskCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کام',
      one: '1 کام',
      zero: 'کوئی کام نہیں',
    );
    return '$_temp0';
  }

  @override
  String peopleEdit(String name) {
    return '⁨$name⁩ میں ترمیم کریں';
  }

  @override
  String peopleDelete(String name) {
    return '⁨$name⁩ حذف کریں';
  }

  @override
  String peopleDeleteTitle(String name) {
    return '⁨$name⁩ حذف کریں؟';
  }

  @override
  String get peopleDeleteMessage =>
      'ان کے کام رہتے ہیں اور کسی کے سپرد نہیں رہتے۔ آپ فوراً بعد اسے واپس کر سکتے ہیں۔';

  @override
  String get peopleDeleteUnassigned => 'جو کام کسی کے سپرد نہیں رہیں گے';

  @override
  String get peopleDeleteConfirm => 'شخص حذف کریں';

  @override
  String peopleDeleted(String name) {
    return '⁨$name⁩ حذف ہو گیا';
  }

  @override
  String get peopleErrorNameRequired => 'شخص کا نام لکھیں۔';

  @override
  String peopleErrorNameTooLong(int max) {
    return 'زیادہ سے زیادہ $max حروف لکھیں۔';
  }

  @override
  String peopleErrorNameTaken(String name) {
    return '⁨$name⁩ فہرست میں پہلے سے ہے۔';
  }

  @override
  String get peoplePanelTitle => 'لوگ اور محنت';

  @override
  String get peopleAssigneeLabel => 'جس کے سپرد';

  @override
  String get peopleUnassignedOption => 'کوئی نہیں';

  @override
  String get peopleNone => 'چننے کو کچھ نہیں';

  @override
  String get peopleNewHint => 'شخص شامل کریں اور سونپیں';

  @override
  String get peopleNewAdd => 'شامل کریں';

  @override
  String get peopleManage => 'لوگوں کو سنبھالیں';

  @override
  String get peopleAssigned => 'کام سونپ دیا گیا۔';

  @override
  String get peopleUnassigned => 'کام کا سپرد ہونا ہٹا دیا گیا۔';

  @override
  String get peopleAssignFailed =>
      'وہ محفوظ نہیں ہو سکا۔ اسے پہلے جیسا کر دیا گیا۔';

  @override
  String get peoplePointsLabel => 'اسٹوری پوائنٹس';

  @override
  String get peoplePointsNone => 'اندازہ نہیں لگایا';

  @override
  String peoplePointsSet(int points) {
    return 'اسٹوری پوائنٹس $points پر لگا دیے گئے۔';
  }

  @override
  String get peoplePointsCleared => 'اسٹوری پوائنٹس صاف کر دیے گئے۔';

  @override
  String get peoplePointsFailed =>
      'اسٹوری پوائنٹس محفوظ نہیں ہو سکے۔ انہیں پہلے جیسا کر دیا گیا۔';

  @override
  String peopleVotesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ووٹ',
      one: '1 ووٹ',
      zero: 'کوئی ووٹ نہیں',
    );
    return '$_temp0';
  }

  @override
  String get peopleVoteAdd => 'اس کام کو ووٹ دیں';

  @override
  String get peopleVoteRemove => 'میرا ووٹ واپس لیں';

  @override
  String get peopleVoteAdded => 'ووٹ شامل ہو گیا۔';

  @override
  String get peopleVoteRemoved => 'ووٹ واپس لے لیا گیا۔';

  @override
  String get peopleVoteFailed =>
      'ووٹ محفوظ نہیں ہو سکا۔ اسے پہلے جیسا کر دیا گیا۔';

  @override
  String get peopleSortByVotes => 'سب سے زیادہ ووٹ پہلے';

  @override
  String get galleryViewName => 'گیلری';

  @override
  String get galleryFieldYes => 'ہاں';

  @override
  String galleryFieldRating(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ستارے',
      one: '$count ستارہ',
    );
    return '$_temp0';
  }

  @override
  String galleryFieldLine(String name, String value) {
    return '⁨$name⁩: ⁨$value⁩';
  }

  @override
  String get tfilesViewName => 'فائلیں';

  @override
  String get tfilesKindImage => 'تصاویر';

  @override
  String get tfilesKindDocument => 'دستاویزات';

  @override
  String get tfilesKindAudio => 'آڈیو';

  @override
  String get tfilesKindVideo => 'ویڈیو';

  @override
  String get tfilesKindOther => 'دیگر';

  @override
  String get tfilesEmptyTitle => 'کاموں پر فائلیں ابھی دستیاب نہیں';

  @override
  String get tfilesEmptyBody =>
      'یہ منظر آپ کے کاموں سے لگی فائلوں کی فہرست دکھائے گا۔ کام کے ساتھ فائل لگانا ابھی بنایا نہیں گیا، اس لیے دکھانے کو کچھ نہیں۔ آپ کے کام اور ان کا ڈیٹا متاثر نہیں ہوتے۔';

  @override
  String get tfilesNoResultsTitle => 'اس قسم کی کوئی فائل نہیں';

  @override
  String tfilesNoResults(String kind) {
    return 'کسی کام سے ⁨$kind⁩ نہیں لگی ہوئی۔';
  }

  @override
  String get tfilesClearFilter => 'تمام فائلیں دکھائیں';

  @override
  String tfilesFilterAll(int count) {
    return 'سب ($count)';
  }

  @override
  String tfilesFilterKind(String kind, int count) {
    return '⁨$kind⁩ ($count)';
  }

  @override
  String get tfilesPickOne => 'تفصیل دیکھنے کے لیے کوئی فائل چنیں۔';

  @override
  String tfilesRowLabel(String name, String task, String size) {
    return '⁨$name⁩، ⁨$task⁩ پر، ⁨$size⁩';
  }

  @override
  String get tfilesPendingBadge => 'ابھی یہاں نہیں';

  @override
  String get tfilesPendingBody =>
      'یہ فائل ابھی اس آلے پر نہیں پہنچی۔ ہم آہنگ ہوتے ہی یہاں نظر آئے گی۔';

  @override
  String get tfilesOpenTask => 'کام کھولیں';

  @override
  String get eisenLink => 'آئزن ہاور میٹرکس';

  @override
  String get eisenPaletteCommand => 'آئزن ہاور میٹرکس پر جائیں';

  @override
  String get eisenTitle => 'آئزن ہاور میٹرکس';

  @override
  String get eisenIntro =>
      'کھلے کام فوریت اور اہمیت کے مطابق ترتیب دیے گئے۔ ترجیح اہمیت طے کرتی ہے اور مقررہ تاریخ فوریت، اس لیے کام کو ہلانے سے ایک یا دونوں بدلتے ہیں۔';

  @override
  String get eisenDoNow => 'ابھی کریں';

  @override
  String get eisenDoNowHint => 'فوری اور اہم';

  @override
  String get eisenSchedule => 'وقت مقرر کریں';

  @override
  String get eisenScheduleHint => 'اہم، فوری نہیں';

  @override
  String get eisenDelegate => 'سونپ دیں';

  @override
  String get eisenDelegateHint => 'فوری، اہم نہیں';

  @override
  String get eisenEliminate => 'ختم کریں';

  @override
  String get eisenEliminateHint => 'نہ فوری نہ اہم';

  @override
  String get eisenProjectLabel => 'منصوبہ';

  @override
  String get eisenAllProjects => 'تمام منصوبے';

  @override
  String get eisenNoProjects => 'چننے کو کچھ نہیں';

  @override
  String get eisenRules => 'خانوں کے اصول';

  @override
  String get eisenEmptyTitle => 'ترتیب دینے کو کوئی کھلا کام نہیں';

  @override
  String get eisenEmptyBody =>
      'میٹرکس ان کاموں کو ترتیب دیتا ہے جو ابھی کرنے باقی ہیں۔ ترجیح اور مقررہ تاریخ کے ساتھ کام شامل کریں تو وہ کسی خانے میں آ جاتا ہے۔';

  @override
  String get eisenEmptyAction => 'کاموں پر جائیں';

  @override
  String get eisenQuadrantEmpty => 'یہاں کچھ نہیں۔';

  @override
  String eisenCountLabel(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کام',
      one: '1 کام',
      zero: 'کوئی کام نہیں',
    );
    return '⁨$name⁩، $_temp0';
  }

  @override
  String eisenTaskMenu(String title) {
    return '⁨$title⁩ کے اعمال';
  }

  @override
  String get eisenTaskMenuLabel => 'کام کے اعمال';

  @override
  String get eisenMoveTo => 'منتقل کریں';

  @override
  String eisenMovedTo(String title, String quadrant) {
    return '\"⁨$title⁩\" کو ⁨$quadrant⁩ میں منتقل کر دیا گیا۔';
  }

  @override
  String get eisenMoveFailed =>
      'وہ منتقلی محفوظ نہیں ہو سکی۔ کام اپنی جگہ واپس رکھ دیا گیا۔';

  @override
  String get eisenMoveStale =>
      'وہ کام کہیں اور بدل گیا، اس لیے منتقل نہیں ہوا۔ اسے دوبارہ دیکھیں۔';

  @override
  String get eisenRulesTitle => 'خانوں کے اصول';

  @override
  String get eisenRulesBody =>
      'چنیں کہ اہم اور فوری کسے مانا جائے۔ کام فوراً دوبارہ ترتیب پاتے ہیں۔';

  @override
  String get eisenImportantLabel => 'اس سے اہم';

  @override
  String eisenImportantOption(String priority) {
    return '⁨$priority⁩ اور اس سے اوپر';
  }

  @override
  String get eisenUrgentLabel => 'اتنے میں مقررہ ہو تو فوری';

  @override
  String eisenUrgentOption(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days دن',
      one: '1 دن',
      zero: 'آج یا تاخیر شدہ',
    );
    return '$_temp0';
  }

  @override
  String get eisenSave => 'محفوظ کریں';

  @override
  String get eisenCancel => 'منسوخ کریں';

  @override
  String get eisenSaving => 'محفوظ ہو رہا ہے';

  @override
  String get eisenRulesFailed => 'اصول محفوظ نہیں ہو سکے۔ کچھ نہیں بدلا۔';

  @override
  String get sprintLink => 'اسپرنٹ';

  @override
  String get sprintPaletteCommand => 'اسپرنٹ پر جائیں';

  @override
  String get sprintTitle => 'اسپرنٹ';

  @override
  String get sprintNew => 'نیا اسپرنٹ';

  @override
  String get sprintNewTitle => 'نیا اسپرنٹ';

  @override
  String get sprintEditTitle => 'اسپرنٹ میں ترمیم';

  @override
  String get sprintEmptyTitle => 'ابھی کوئی اسپرنٹ نہیں';

  @override
  String get sprintEmptyBody =>
      'اسپرنٹ وقت کا ایک مختصر مقررہ حصہ ہے، عموماً ایک یا دو ہفتے، جس میں مکمل کرنے کے لیے کاموں کا ایک چنا ہوا مجموعہ ہوتا ہے۔ ایک کی منصوبہ بندی کریں، اسے شروع کریں، اور برن ڈاؤن دیکھیں کہ آپ رفتار پر ہیں یا نہیں۔ ختم ہونے پر طے کریں کہ نامکمل چیزوں کا کیا ہوگا۔';

  @override
  String get sprintPickOne =>
      'اس کے کام اور اعداد دیکھنے کے لیے کوئی اسپرنٹ چنیں۔';

  @override
  String get sprintBackToList => 'تمام اسپرنٹ';

  @override
  String get sprintPhasesLabel => 'اسپرنٹ کا مرحلہ';

  @override
  String get sprintPhasePlanned => 'منصوبہ بندی';

  @override
  String get sprintPhaseActive => 'فعال';

  @override
  String get sprintPhaseCompleted => 'مکمل';

  @override
  String sprintTabLabel(String phase, int count) {
    return '⁨$phase⁩ ($count)';
  }

  @override
  String get sprintTabEmptyPlanned =>
      'کوئی اسپرنٹ منصوبہ بندی میں نہیں۔ کام چننا شروع کرنے کے لیے ایک بنائیں۔';

  @override
  String get sprintTabEmptyActive =>
      'کوئی اسپرنٹ چل نہیں رہا۔ منصوبہ بند میں سے ایک شروع کریں۔';

  @override
  String get sprintTabEmptyCompleted => 'ابھی کوئی اسپرنٹ ختم نہیں ہوا۔';

  @override
  String sprintDates(String start, String end) {
    return '⁨$start⁩ تا ⁨$end⁩';
  }

  @override
  String sprintTileNumbers(int done, int tasks, int donePoints, int points) {
    return '$tasks میں سے $done کام، $points میں سے $donePoints پوائنٹ';
  }

  @override
  String sprintStats(int done, int tasks, int donePoints, int points) {
    return '$tasks میں سے $done کام مکمل، $points میں سے $donePoints اسٹوری پوائنٹس مکمل۔';
  }

  @override
  String sprintDaysLeft(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days دن باقی',
      one: '1 دن باقی',
    );
    return '$_temp0';
  }

  @override
  String sprintOverdue(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days دن پہلے ختم ہوا',
      one: '1 دن پہلے ختم ہوا',
    );
    return '$_temp0';
  }

  @override
  String get sprintStart => 'اسپرنٹ شروع کریں';

  @override
  String get sprintComplete => 'اسپرنٹ مکمل کریں';

  @override
  String get sprintEdit => 'ترمیم';

  @override
  String get sprintDelete => 'حذف کریں';

  @override
  String get sprintCancel => 'منسوخ کریں';

  @override
  String get sprintSave => 'محفوظ کریں';

  @override
  String get sprintSaving => 'اسپرنٹ محفوظ ہو رہا ہے';

  @override
  String get sprintSaveFailed => 'اسپرنٹ محفوظ نہیں ہو سکا۔ کچھ نہیں بدلا۔';

  @override
  String get sprintWriteFailed =>
      'وہ تبدیلی محفوظ نہیں ہو سکی۔ اسے پہلے جیسا کر دیا گیا۔';

  @override
  String sprintStartBlocked(String name) {
    return 'صرف ایک اسپرنٹ فعال ہو سکتا ہے۔ پہلے \"⁨$name⁩\" مکمل کریں۔';
  }

  @override
  String get sprintStartNotPlanned =>
      'صرف وہ اسپرنٹ شروع ہو سکتا ہے جو منصوبہ بندی میں ہو۔';

  @override
  String sprintStarted(String name) {
    return '\"⁨$name⁩\" شروع ہو گیا۔';
  }

  @override
  String get sprintNameLabel => 'نام';

  @override
  String get sprintGoalLabel => 'ہدف';

  @override
  String get sprintOptional => 'اختیاری';

  @override
  String get sprintStartLabel => 'آغاز';

  @override
  String get sprintEndLabel => 'اختتام';

  @override
  String get sprintErrorNameRequired => 'اسپرنٹ کا نام لکھیں۔';

  @override
  String sprintErrorNameTooLong(int max) {
    return 'زیادہ سے زیادہ $max حروف لکھیں۔';
  }

  @override
  String get sprintErrorDatesRequired => 'آغاز اور اختتام کی تاریخ چنیں۔';

  @override
  String get sprintErrorEndBeforeStart =>
      'اسپرنٹ اپنے آغاز سے پہلے ختم نہیں ہو سکتا۔';

  @override
  String sprintCompleteTitle(String name) {
    return '\"⁨$name⁩\" مکمل کریں؟';
  }

  @override
  String get sprintCompleteAllDone => 'اس اسپرنٹ کا ہر کام مکمل ہے۔';

  @override
  String sprintCompleteUnfinished(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کام مکمل نہیں۔ ان کا کیا کیا جائے؟',
      one: '1 کام مکمل نہیں۔ اس کا کیا کیا جائے؟',
    );
    return '$_temp0';
  }

  @override
  String get sprintCarryLabel => 'نامکمل کام';

  @override
  String get sprintCarryNext => 'انہیں منصوبہ بند اسپرنٹ میں منتقل کریں';

  @override
  String get sprintCarryNoNext =>
      'انہیں منتقل کرنے کے لیے کوئی منصوبہ بند اسپرنٹ نہیں۔';

  @override
  String get sprintCarryTarget => 'جس میں منتقل کریں';

  @override
  String get sprintNoneToPick => 'کوئی منصوبہ بند اسپرنٹ نہیں';

  @override
  String get sprintCarryBacklog =>
      'انہیں اسپرنٹ سے نکال دیں (باقی کاموں کی فہرست میں واپس)';

  @override
  String get sprintCarryLeave => 'انہیں اسی اسپرنٹ میں نامکمل رہنے دیں';

  @override
  String get sprintCompleteConfirm => 'اسپرنٹ مکمل کریں';

  @override
  String get sprintCompleteFailed => 'اسپرنٹ مکمل نہیں ہو سکا۔ کچھ نہیں بدلا۔';

  @override
  String sprintCompleted(String name) {
    return '\"⁨$name⁩\" مکمل ہو گیا۔';
  }

  @override
  String sprintDeleteTitle(String name) {
    return '\"⁨$name⁩\" حذف کریں؟';
  }

  @override
  String get sprintDeleteMessage =>
      'کام رہتے ہیں؛ صرف اسپرنٹ اور اس کی فہرست جاتی ہے۔ آپ فوراً بعد اسے واپس کر سکتے ہیں۔';

  @override
  String get sprintDeleteMemberships => 'اسپرنٹ سے نکلنے والے کام';

  @override
  String get sprintDeleteConfirm => 'اسپرنٹ حذف کریں';

  @override
  String sprintDeleted(String name) {
    return '\"⁨$name⁩\" حذف ہو گیا۔';
  }

  @override
  String get sprintBurndownTitle => 'برن ڈاؤن';

  @override
  String get sprintVelocityTitle => 'رفتار';

  @override
  String get sprintTasksTitle => 'کام';

  @override
  String get sprintAddTasks => 'کام شامل کریں';

  @override
  String get sprintTasksEmpty =>
      'ابھی کوئی کام نہیں۔ اپنے کھلے کاموں میں سے کچھ شامل کریں۔';

  @override
  String sprintTasksAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کام شامل ہو گئے۔',
      one: '1 کام شامل ہو گیا۔',
    );
    return '$_temp0';
  }

  @override
  String sprintTaskRemoved(String title) {
    return '\"⁨$title⁩\" اسپرنٹ سے ہٹا دیا گیا۔';
  }

  @override
  String sprintRemoveTask(String title) {
    return '⁨$title⁩ اسپرنٹ سے ہٹائیں';
  }

  @override
  String sprintPointsFor(String title) {
    return '⁨$title⁩ کے اسٹوری پوائنٹس';
  }

  @override
  String sprintPointsOption(int points) {
    String _temp0 = intl.Intl.pluralLogic(
      points,
      locale: localeName,
      other: '$points پوائنٹ',
      one: '$points پوائنٹ',
    );
    return '$_temp0';
  }

  @override
  String get sprintVelocityEmpty =>
      'یہ دیکھنے کے لیے اسپرنٹ مکمل کریں کہ آپ ایک میں کتنا پورا کرتے ہیں۔';

  @override
  String sprintVelocityRow(String name, int done, int committed) {
    return '⁨$name⁩: $committed میں سے $done پوائنٹ';
  }

  @override
  String sprintVelocityAverage(String points) {
    return 'پچھلے تین اسپرنٹ کی اوسط: ⁨$points⁩ پوائنٹ۔';
  }

  @override
  String get sprintPickTitle => 'کام شامل کریں';

  @override
  String get sprintPickBody => 'وہ کھلے کام جو کسی اور اسپرنٹ میں نہیں۔';

  @override
  String get sprintPickSearch => 'کام تلاش کریں';

  @override
  String get sprintPickClear => 'تلاش صاف کریں';

  @override
  String get sprintPickEmpty => 'ہر کھلا کام پہلے ہی کسی اسپرنٹ میں ہے۔';

  @override
  String get sprintPickNoMatch => 'کوئی کام میل نہیں کھاتا۔';

  @override
  String sprintPickRow(String title, int points) {
    return '⁨$title⁩ ($points پوائنٹ)';
  }

  @override
  String sprintPickAdd(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کام شامل کریں',
      one: '1 کام شامل کریں',
      zero: 'شامل کریں',
    );
    return '$_temp0';
  }

  @override
  String get sprintUnitPoints => 'پوائنٹ';

  @override
  String get sprintUnitTasks => 'کام';

  @override
  String get sprintLegendActual => 'باقی';

  @override
  String get sprintLegendIdeal => 'مثالی رفتار';

  @override
  String get sprintChartNone => 'چارٹ بنانے کے لیے کوئی دن نہیں۔';

  @override
  String sprintChartNotStarted(int total, String unit) {
    return 'اسپرنٹ شروع نہیں ہوا۔ $total ⁨$unit⁩ کرنے ہیں۔';
  }

  @override
  String sprintChartSummary(int remaining, int total, String unit, int ideal) {
    return '$total ⁨$unit⁩ میں سے $remaining باقی ہیں؛ یکساں رفتار سے $ideal باقی رہتے۔';
  }

  @override
  String get ganttViewName => 'ٹائم لائن';

  @override
  String get ganttTitle => 'روڈ میپ';

  @override
  String get ganttProjectsLink => 'منصوبے';

  @override
  String get ganttScaleLabel => 'پیمانہ';

  @override
  String ganttScaleButton(String scale) {
    return 'پیمانہ: ⁨$scale⁩';
  }

  @override
  String get ganttScaleDay => 'دن';

  @override
  String get ganttScaleWeek => 'ہفتہ';

  @override
  String get ganttScaleMonth => 'مہینہ';

  @override
  String get ganttScaleQuarter => 'سہ ماہی';

  @override
  String ganttQuarter(int quarter) {
    return 'سہ ماہی $quarter';
  }

  @override
  String get ganttGroupBy => 'گروپ بندی';

  @override
  String ganttGroupButton(String group) {
    return 'گروپ: ⁨$group⁩';
  }

  @override
  String get ganttGroupNone => 'گروپ بندی نہیں';

  @override
  String get ganttGroupProject => 'منصوبہ';

  @override
  String get ganttGroupArea => 'شعبہ';

  @override
  String get ganttNoProject => 'کوئی منصوبہ نہیں';

  @override
  String get ganttNoArea => 'کوئی شعبہ نہیں';

  @override
  String get ganttCriticalPath => 'نازک راستہ دکھائیں';

  @override
  String get ganttLegend =>
      'پٹی کا رنگ حالت بتاتا ہے۔ بھرا ہوا حصہ پیش رفت بتاتا ہے۔ عمودی لکیر آج ہے۔';

  @override
  String get ganttArrowsFailed =>
      'انحصار کے تیر لوڈ نہیں ہو سکے۔ پٹیاں پھر بھی دکھائی گئی ہیں۔';

  @override
  String ganttCycleNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کام دائری انحصار کا حصہ ہیں۔',
      one: '1 کام دائری انحصار کا حصہ ہے۔',
    );
    return '$_temp0';
  }

  @override
  String get ganttEmptyTitle => 'دکھانے کے لیے تاریخ والے کام نہیں';

  @override
  String get ganttEmptyMessage =>
      'کام کو آغاز یا مقررہ تاریخ دیں تو وہ یہاں پٹی کی صورت میں نظر آتا ہے۔';

  @override
  String ganttSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count پٹیاں',
      one: '1 پٹی',
    );
    return '$_temp0';
  }

  @override
  String ganttBarLabel(String title, String start, String end) {
    return '⁨$title⁩، ⁨$start⁩ تا ⁨$end⁩';
  }

  @override
  String get ganttBarCritical => 'نازک راستے پر';

  @override
  String ganttGroupLabel(int count, String label) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کام',
      one: '1 کام',
    );
    return '⁨$label⁩، $_temp0';
  }

  @override
  String get ganttActionEarlier => 'ایک دن پہلے کریں';

  @override
  String get ganttActionLater => 'ایک دن بعد کریں';

  @override
  String get ganttActionLonger => 'ایک دن بعد ختم کریں';

  @override
  String get ganttActionShorter => 'ایک دن پہلے ختم کریں';

  @override
  String get ganttReschedule => 'نیا وقت مقرر کریں';

  @override
  String ganttRescheduleTitle(String title) {
    return '⁨$title⁩ کا نیا وقت مقرر کریں';
  }

  @override
  String get ganttFieldStart => 'آغاز';

  @override
  String get ganttFieldDue => 'مقررہ';

  @override
  String get ganttFieldDate => 'تاریخ';

  @override
  String get ganttRangeError =>
      'مقررہ تاریخ آغاز کی تاریخ سے پہلے نہیں ہو سکتی۔';

  @override
  String get ganttSave => 'تاریخیں محفوظ کریں';

  @override
  String get ganttOpenTask => 'کام کھولیں';

  @override
  String get ganttOpenDependencies => 'انحصار کا گراف';

  @override
  String ganttMoved(String title) {
    return '⁨$title⁩ کا نیا وقت مقرر ہو گیا';
  }

  @override
  String ganttMovedConflict(String title, String blocker) {
    return '⁨$title⁩ کا نیا وقت مقرر ہو گیا۔ اب یہ ⁨$blocker⁩ پر چڑھتا ہے، جس پر یہ منحصر ہے۔';
  }

  @override
  String ganttChangedElsewhere(String title) {
    return '⁨$title⁩ کہیں اور بدل گیا۔ کچھ منتقل نہیں ہوا۔';
  }

  @override
  String get cvsZoomIn => 'بڑا کریں';

  @override
  String get cvsZoomOut => 'چھوٹا کریں';

  @override
  String get cvsFit => 'سب کچھ اسکرین میں سمائیں';

  @override
  String get cvsPrevious => 'پچھلی چیز';

  @override
  String get cvsNext => 'اگلی چیز';

  @override
  String cvsZoomPercent(int percent) {
    return '$percent%';
  }

  @override
  String get cvsMinimap => 'مجموعی نقشہ۔ منظر ہلانے کے لیے ٹیپ کریں۔';

  @override
  String get cvsMoveLeft => 'بائیں ہلائیں';

  @override
  String get cvsMoveRight => 'دائیں ہلائیں';

  @override
  String get cvsMoveUp => 'اوپر ہلائیں';

  @override
  String get cvsMoveDown => 'نیچے ہلائیں';

  @override
  String get cvsGrow => 'بڑا کریں';

  @override
  String get cvsShrink => 'چھوٹا کریں';

  @override
  String get cvsOpen => 'کھولیں';

  @override
  String get cvsDelete => 'حذف کریں';

  @override
  String get cvsLoading => 'لوڈ ہو رہا ہے';

  @override
  String get cvsRetry => 'دوبارہ کوشش کریں';

  @override
  String get mmapViewName => 'مائنڈ میپ';

  @override
  String get mmapCanvasLabel => 'آپ کے کاموں کا مائنڈ میپ';

  @override
  String get mmapRoot => 'تمام کام';

  @override
  String get mmapNoProject => 'کوئی منصوبہ نہیں';

  @override
  String get mmapEmptyTitle => 'نقشے میں دکھانے کو کچھ نہیں';

  @override
  String get mmapEmptyMessage =>
      'جو کام آپ شامل کرتے ہیں وہ یہاں شاخوں کی صورت میں نظر آتے ہیں۔';

  @override
  String get mmapErrorTitle => 'مائنڈ میپ لوڈ نہیں ہوا';

  @override
  String mmapSummary(int nodes, int links) {
    String _temp0 = intl.Intl.pluralLogic(
      nodes,
      locale: localeName,
      other: '$nodes نوڈ',
      one: '1 نوڈ',
    );
    String _temp1 = intl.Intl.pluralLogic(
      links,
      locale: localeName,
      other: '$links لنک',
      one: '1 لنک',
    );
    return '$_temp0، $_temp1';
  }

  @override
  String mmapNodeRoot(String title) {
    return '⁨$title⁩، تمام کام';
  }

  @override
  String mmapNodeProject(String title) {
    return 'منصوبہ ⁨$title⁩';
  }

  @override
  String mmapNodeTask(String title) {
    return 'کام ⁨$title⁩';
  }

  @override
  String mmapNodeItem(String title) {
    return 'چیک لسٹ کی چیز ⁨$title⁩';
  }

  @override
  String mmapNodeItemDone(String title) {
    return 'چیک لسٹ کی چیز ⁨$title⁩، مکمل';
  }

  @override
  String mmapNodeExpanded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ذیلی نوڈ دکھائے گئے',
      one: '1 ذیلی نوڈ دکھایا گیا',
    );
    return '$_temp0';
  }

  @override
  String mmapNodeCollapsed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ذیلی نوڈ چھپائے گئے',
      one: '1 ذیلی نوڈ چھپایا گیا',
    );
    return '$_temp0';
  }

  @override
  String get mmapExpand => 'کھولیں';

  @override
  String get mmapCollapse => 'سمیٹیں';

  @override
  String get mmapAddChild => 'ذیلی نوڈ شامل کریں';

  @override
  String get mmapAddChildTitle => 'یہاں کام شامل کریں';

  @override
  String get mmapAddChildHint => 'کام کا نام';

  @override
  String get mmapCancel => 'منسوخ کریں';

  @override
  String get mmapClear => 'تلاش صاف کریں';

  @override
  String get mmapMoveTo => 'منتقل کریں…';

  @override
  String mmapMoveTitle(String title) {
    return '⁨$title⁩ کو اس کے نیچے منتقل کریں';
  }

  @override
  String get mmapMoveSearch => 'کام تلاش کریں';

  @override
  String get mmapMoveNone => 'کوئی بالائی نہیں (اوپری سطح)';

  @override
  String get mmapMoveNoMatch => 'کوئی کام میل نہیں کھاتا۔';

  @override
  String get mmapPickNodeFirst => 'پہلے کوئی نوڈ چنیں۔';

  @override
  String get mmapPickTaskFirst => 'پہلے کوئی کام چنیں۔';

  @override
  String mmapMoved(String title) {
    return '⁨$title⁩ منتقل ہو گیا';
  }

  @override
  String mmapCycleRefused(String title) {
    return '⁨$title⁩ وہاں نہیں جا سکتا: یہ اپنے ہی نیچے آ جائے گا۔';
  }

  @override
  String get mmapRelationsFailed =>
      'بالائی کاموں کے روابط لوڈ نہیں ہو سکے۔ کام ان کے بغیر دکھائے گئے ہیں۔';

  @override
  String get mmapSaveImage => 'تصویر کے طور پر محفوظ کریں';

  @override
  String get mmapSaveImageTitle => 'مائنڈ میپ کو تصویر کے طور پر محفوظ کریں';

  @override
  String get mmapImageName => 'mind-map.png';

  @override
  String get mmapImageSaved => 'تصویر محفوظ ہو گئی۔';

  @override
  String get mmapImageFailed => 'تصویر محفوظ نہیں ہو سکی۔';

  @override
  String get depgTitle => 'انحصار';

  @override
  String get depgProjectsLink => 'منصوبے';

  @override
  String depgProjectButton(String name) {
    return 'منصوبہ: ⁨$name⁩';
  }

  @override
  String get depgProjectMenu => 'منصوبہ چنیں';

  @override
  String get depgNoProject => 'کوئی منصوبہ نہیں';

  @override
  String get depgNoTasksTitle => 'یہاں کوئی کام نہیں';

  @override
  String get depgNoTasksMessage =>
      'اس منصوبے میں کام شامل کریں، پھر بتائیں کہ کون سے دوسروں کا انتظار کرتے ہیں۔';

  @override
  String get depgEmptyTitle => 'کوئی انحصار طے نہیں';

  @override
  String get depgEmptyMessage =>
      'انحصار کہتا ہے کہ ایک کام دوسرے کے مکمل ہونے سے پہلے شروع نہیں ہو سکتا۔ ترتیب اور نازک راستہ دیکھنے کے لیے ایک شامل کریں۔';

  @override
  String get depgAdd => 'انحصار شامل کریں';

  @override
  String get depgLinksFailed => 'انحصار کے روابط لوڈ نہیں ہو سکے۔';

  @override
  String get depgCycleTitle => 'دائری انحصار';

  @override
  String depgCycleMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'کاموں کے $count چکر ایک دوسرے کا انتظار کرتے ہیں، اس لیے کوئی ترتیب ممکن نہیں:',
      one:
          'کاموں کا 1 چکر ایک دوسرے کا انتظار کرتا ہے، اس لیے کوئی ترتیب ممکن نہیں:',
    );
    return '$_temp0';
  }

  @override
  String get depgCritical => 'نازک راستہ دکھائیں';

  @override
  String depgCriticalSummary(int count, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کام',
      one: '1 کام',
    );
    String _temp1 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days دن',
      one: '1 دن',
    );
    return 'سب سے لمبی زنجیر: $_temp0، $_temp1۔';
  }

  @override
  String get depgCanvasLabel => 'انحصار کا گراف';

  @override
  String get depgErrorTitle => 'گراف لوڈ نہیں ہوا';

  @override
  String depgSummary(int nodes, int links) {
    String _temp0 = intl.Intl.pluralLogic(
      nodes,
      locale: localeName,
      other: '$nodes کام',
      one: '1 کام',
    );
    String _temp1 = intl.Intl.pluralLogic(
      links,
      locale: localeName,
      other: '$links انحصار',
      one: '1 انحصار',
    );
    return '$_temp0، $_temp1';
  }

  @override
  String depgNodeLabel(String title, String status) {
    return '⁨$title⁩، ⁨$status⁩';
  }

  @override
  String depgNodeBlockedBy(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کاموں کا منتظر',
      one: '1 کام کا منتظر',
    );
    return '$_temp0';
  }

  @override
  String depgNodeBlocks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کاموں کو روکتا ہے',
      one: '1 کام کو روکتا ہے',
    );
    return '$_temp0';
  }

  @override
  String get depgNodeCyclic => 'دائری انحصار کا حصہ';

  @override
  String get depgNodeCritical => 'نازک راستے پر';

  @override
  String get depgStatusCompleted => 'مکمل';

  @override
  String get depgStatusInProgress => 'جاری';

  @override
  String get depgStatusPending => 'زیر التوا';

  @override
  String get depgStatusNotStarted => 'شروع نہیں ہوا';

  @override
  String get depgStatusOnHold => 'روکا ہوا';

  @override
  String get depgStatusCancelled => 'منسوخ';

  @override
  String get depgBlockedByHeading => 'جس کا انتظار ہے';

  @override
  String get depgBlocksHeading => 'جسے روکتا ہے';

  @override
  String get depgNone => 'کوئی نہیں';

  @override
  String depgRemoveLabel(String title) {
    return '⁨$title⁩ پر انحصار ہٹائیں';
  }

  @override
  String get depgOpenTask => 'کام کھولیں';

  @override
  String get depgPickBlocked => 'کون سا کام انتظار کرے؟';

  @override
  String depgPickBlocker(String title) {
    return '⁨$title⁩ کس کا انتظار کرتا ہے؟';
  }

  @override
  String get depgSearch => 'کام تلاش کریں';

  @override
  String get depgClearSearch => 'تلاش صاف کریں';

  @override
  String get depgNoMatch => 'کوئی کام میل نہیں کھاتا۔';

  @override
  String depgAdded(String blocked, String blocker) {
    return '⁨$blocked⁩ اب ⁨$blocker⁩ کا انتظار کرتا ہے۔';
  }

  @override
  String depgRemoved(String blocked, String blocker) {
    return '⁨$blocked⁩ اب ⁨$blocker⁩ کا انتظار نہیں کرتا۔';
  }

  @override
  String depgCycleRefused(String blocked, String blocker) {
    return '⁨$blocked⁩ ⁨$blocker⁩ کا انتظار نہیں کر سکتا: ⁨$blocker⁩ پہلے ہی اس کا انتظار کرتا ہے، براہ راست یا دوسرے کاموں کے ذریعے۔';
  }

  @override
  String get depgSameTask => 'کام اپنا ہی انتظار نہیں کر سکتا۔';

  @override
  String get depgRefused => 'وہ انحصار شامل نہیں ہو سکا۔';

  @override
  String get wbTitle => 'وائٹ بورڈ';

  @override
  String get wbUntitled => 'بلا عنوان بورڈ';

  @override
  String get wbBoardsLink => 'تمام بورڈ';

  @override
  String get wbNewBoard => 'نیا بورڈ';

  @override
  String get wbNewBoardTitle => 'نیا وائٹ بورڈ';

  @override
  String get wbBoardNameHint => 'بورڈ کا نام';

  @override
  String get wbCreate => 'بنائیں';

  @override
  String get wbCancel => 'منسوخ کریں';

  @override
  String get wbSave => 'محفوظ کریں';

  @override
  String wbEdited(String date) {
    return 'ترمیم ⁨$date⁩';
  }

  @override
  String get wbFirstTitle => 'ابھی کوئی وائٹ بورڈ نہیں';

  @override
  String get wbFirstMessage =>
      'وائٹ بورڈ میں نوٹس، شکلیں، ڈرائنگ اور آپ کے کاموں کی طرف اشارہ کرنے والے کارڈ ہوتے ہیں۔ کسی بات پر سوچنے کے لیے ایک بنائیں۔';

  @override
  String get wbGoneTitle => 'یہ بورڈ ختم ہو گیا ہے';

  @override
  String get wbGoneMessage =>
      'یہ حذف ہو گیا، شاید کسی دوسرے آلے پر۔ بورڈوں کی فہرست پر واپس جائیں۔';

  @override
  String get wbCanvasLabel => 'وائٹ بورڈ';

  @override
  String get wbEmptyTitle => 'خالی بورڈ';

  @override
  String get wbEmptyMessage =>
      'اوپر کے بٹنوں سے نوٹ، شکل یا کام کا کارڈ شامل کریں۔';

  @override
  String get wbErrorTitle => 'بورڈ لوڈ نہیں ہوا';

  @override
  String wbSummary(int elements, int links) {
    String _temp0 = intl.Intl.pluralLogic(
      elements,
      locale: localeName,
      other: '$elements عناصر',
      one: '1 عنصر',
    );
    String _temp1 = intl.Intl.pluralLogic(
      links,
      locale: localeName,
      other: '$links کنیکٹر',
      one: '1 کنیکٹر',
    );
    return '$_temp0، $_temp1';
  }

  @override
  String get wbKindSticky => 'نوٹ';

  @override
  String get wbKindText => 'متن';

  @override
  String get wbKindRectangle => 'مستطیل';

  @override
  String get wbKindRounded => 'گول کونوں والا ڈبہ';

  @override
  String get wbKindEllipse => 'بیضہ';

  @override
  String get wbKindDiamond => 'معین';

  @override
  String get wbKindFrame => 'فریم';

  @override
  String get wbKindStroke => 'ڈرائنگ';

  @override
  String get wbKindConnector => 'کنیکٹر';

  @override
  String get wbKindCard => 'کام کا کارڈ';

  @override
  String get wbAddNote => 'نوٹ شامل کریں';

  @override
  String get wbAddText => 'متن شامل کریں';

  @override
  String get wbAddShape => 'شکل شامل کریں';

  @override
  String get wbLinkTask => 'کام جوڑیں';

  @override
  String get wbConnect => 'اس سے جوڑیں…';

  @override
  String get wbPenOn => 'ڈرائنگ کریں';

  @override
  String get wbPenOff => 'ڈرائنگ بند کریں';

  @override
  String get wbColour => 'رنگ';

  @override
  String get wbToneNeutral => 'خاکستری';

  @override
  String get wbToneGreen => 'سبز';

  @override
  String get wbToneYellow => 'پیلا';

  @override
  String get wbToneBlue => 'نیلا';

  @override
  String get wbToneRed => 'سرخ';

  @override
  String get wbFront => 'سب سے آگے لائیں';

  @override
  String get wbBack => 'سب سے پیچھے بھیجیں';

  @override
  String get wbDuplicate => 'نقل بنائیں';

  @override
  String get wbDelete => 'حذف کریں';

  @override
  String get wbUndo => 'واپس کریں';

  @override
  String get wbRedo => 'دوبارہ کریں';

  @override
  String get wbPickFirst => 'پہلے بورڈ پر کوئی چیز منتخب کریں۔';

  @override
  String get wbSaveImage => 'تصویر کے طور پر محفوظ کریں';

  @override
  String get wbSaveImageTitle => 'وائٹ بورڈ کو تصویر کے طور پر محفوظ کریں';

  @override
  String get wbImageName => 'whiteboard.png';

  @override
  String get wbImageSaved => 'تصویر محفوظ ہو گئی۔';

  @override
  String get wbImageFailed => 'تصویر محفوظ نہیں ہو سکی۔';

  @override
  String get wbSaving => 'محفوظ ہو رہا ہے…';

  @override
  String get wbSaved => 'ابھی محفوظ ہوا';

  @override
  String get wbNotSaved => 'محفوظ نہیں ہوا۔ آپ کی تبدیلی یہیں رکھی ہے۔';

  @override
  String get wbRetry => 'دوبارہ کوشش کریں';

  @override
  String get wbSaveFailedToast => 'وہ تبدیلی محفوظ نہیں ہو سکی۔';

  @override
  String get wbChangedElsewhere =>
      'وہ پہلے کہیں اور بدل گیا تھا۔ آپ کی تبدیلی لاگو نہیں ہوئی۔';

  @override
  String get wbHistoryRefused =>
      'وہ قدم چھوڑ دیا گیا: چیز اس کے بعد بدل چکی ہے۔';

  @override
  String wbEditTitle(String kind) {
    return '⁨$kind⁩ میں ترمیم کریں';
  }

  @override
  String get wbTextHint => 'الفاظ';

  @override
  String wbConnectTitle(String from) {
    return '⁨$from⁩ کو اس سے جوڑیں';
  }

  @override
  String get wbConnectNone => 'بورڈ پر جوڑنے کے لیے اور کچھ نہیں۔';

  @override
  String get wbLinkTitle => 'کام جوڑیں';

  @override
  String get wbSearchTasks => 'کام تلاش کریں';

  @override
  String get wbClearSearch => 'تلاش صاف کریں';

  @override
  String get wbNoTask => 'کوئی کام میل نہیں کھاتا۔';

  @override
  String get wbTaskGone => 'کام نہیں ملا';

  @override
  String get wbMoveUndo => 'منتقل کریں';

  @override
  String get wbResizeUndo => 'سائز بدلیں';

  @override
  String get wbEditUndo => 'متن میں ترمیم';

  @override
  String get wbDuplicateUndo => 'نقل بنائیں';

  @override
  String get wbElementsList => 'عناصر کی فہرست';

  @override
  String get wbElementsListTitle => 'اس بورڈ کے عناصر';

  @override
  String get wbElementsListEmpty => 'اس بورڈ پر ابھی کوئی عنصر نہیں۔';

  @override
  String wbElementPlace(String name, String x, String y, String w, String h) {
    return '⁨$name⁩، مقام ⁨$x⁩، ⁨$y⁩، سائز ⁨$w⁩ × ⁨$h⁩';
  }

  @override
  String wbConnectorLine(String from, String to) {
    return '⁨$from⁩ سے ⁨$to⁩ تک کنیکٹر';
  }

  @override
  String get kgrTitle => 'علمی گراف';

  @override
  String get kgrNotesLink => 'نوٹس';

  @override
  String get kgrEmptyTitle => 'ابھی جوڑنے کے لیے کوئی نوٹ نہیں';

  @override
  String get kgrEmptyMessage =>
      'چند نوٹس لکھیں اور انہیں ایک دوسرے سے، ٹیگ سے یا کاموں سے جوڑیں۔ گراف انہی روابط سے خود بنتا ہے۔';

  @override
  String get kgrCanvasLabel => 'علمی گراف';

  @override
  String get kgrNothingTitle => 'دکھانے کو کچھ نہیں';

  @override
  String get kgrNothingMessage =>
      'نوٹس یا کام دوبارہ چالو کریں، یا سب کچھ دکھائیں۔';

  @override
  String get kgrErrorTitle => 'گراف لوڈ نہیں ہوا';

  @override
  String kgrSummary(int nodes, int links, int orphans) {
    String _temp0 = intl.Intl.pluralLogic(
      nodes,
      locale: localeName,
      other: '$nodes نوڈ',
      one: '1 نوڈ',
    );
    String _temp1 = intl.Intl.pluralLogic(
      links,
      locale: localeName,
      other: '$links لنک',
      one: '1 لنک',
    );
    String _temp2 = intl.Intl.pluralLogic(
      orphans,
      locale: localeName,
      other: '$orphans بغیر لنک',
      one: '1 بغیر لنک',
    );
    return '$_temp0، $_temp1، $_temp2';
  }

  @override
  String kgrNodeNote(int count, String title) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count لنک',
      one: '1 لنک',
    );
    return 'نوٹ ⁨$title⁩، $_temp0';
  }

  @override
  String kgrNodeTask(int count, String title) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count لنک',
      one: '1 لنک',
    );
    return 'کام ⁨$title⁩، $_temp0';
  }

  @override
  String get kgrSearchHint => 'نوٹ یا کام تلاش کریں';

  @override
  String get kgrSearchClear => 'تلاش صاف کریں';

  @override
  String get kgrFind => 'تلاش';

  @override
  String get kgrClusterBy => 'گروپ بندی';

  @override
  String kgrClusterButton(String cluster) {
    return 'گروپ: ⁨$cluster⁩';
  }

  @override
  String get kgrClusterNone => 'گروپ بندی نہیں';

  @override
  String get kgrClusterTag => 'ٹیگ';

  @override
  String get kgrClusterFolder => 'فولڈر';

  @override
  String get kgrShowNotes => 'نوٹس دکھائیں';

  @override
  String get kgrShowTasks => 'کام دکھائیں';

  @override
  String get kgrOpen => 'کھولیں';

  @override
  String get kgrNeighbours => 'ہمسائے دکھائیں';

  @override
  String get kgrShowAll => 'سب کچھ دکھائیں';

  @override
  String get kgrPickFirst => 'پہلے کوئی نوٹ یا کام منتخب کریں۔';

  @override
  String kgrLocalNote(int shown, int total) {
    return 'منتخب نوڈ کے آس پاس $total میں سے $shown نوڈ دکھائے جا رہے ہیں۔';
  }

  @override
  String get kgrLegend =>
      'لکیریں متن میں اور کاموں سے لنک، اور وہ نوٹس دکھاتی ہیں جو ٹیگ یا کام مشترک رکھتے ہیں۔ نوڈ گھسیٹنے سے فی الحال صرف وہی ہلتا ہے؛ گراف آپ کے ڈیٹا سے بنتا ہے۔';

  @override
  String get anlTitle => 'تجزیہ';

  @override
  String get anlSubtitle =>
      'آپ کے کاموں، عادات، توجہ کے وقت اور اہداف سے حاصل بصیرت۔';

  @override
  String get anlPeriodControl => 'مدت';

  @override
  String get anlPeriod7d => '7 دن';

  @override
  String get anlPeriod30d => '30 دن';

  @override
  String get anlPeriod90d => '90 دن';

  @override
  String get anlPeriod1y => '1 سال';

  @override
  String get anlPeriodCustom => 'حسب ضرورت';

  @override
  String anlRange(DateTime start, DateTime end) {
    final intl.DateFormat startDateFormat = intl.DateFormat.yMMMd(localeName);
    final String startString = startDateFormat.format(start);
    final intl.DateFormat endDateFormat = intl.DateFormat.yMMMd(localeName);
    final String endString = endDateFormat.format(end);

    return '$startString تا $endString';
  }

  @override
  String anlRangeShort(DateTime start, DateTime end) {
    final intl.DateFormat startDateFormat = intl.DateFormat.MMMd(localeName);
    final String startString = startDateFormat.format(start);
    final intl.DateFormat endDateFormat = intl.DateFormat.MMMd(localeName);
    final String endString = endDateFormat.format(end);

    return '$startString تا $endString';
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

    return 'ہفتہ $dateString';
  }

  @override
  String anlMonth(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMM(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String anlMinutes(int minutes) {
    return '$minutes منٹ';
  }

  @override
  String anlHoursMinutes(int hours, int minutes) {
    return '$hours گھنٹے $minutes منٹ';
  }

  @override
  String anlHour(int hour) {
    return '$hour:00';
  }

  @override
  String anlCountPercent(int count, int percent) {
    return '$count ($percent%)';
  }

  @override
  String get anlCustomTitle => 'حسب ضرورت مدت';

  @override
  String get anlCustomStart => 'از';

  @override
  String get anlCustomEnd => 'تا';

  @override
  String get anlCustomApply => 'لاگو کریں';

  @override
  String get anlCustomCancel => 'منسوخ کریں';

  @override
  String get anlCustomInvalid => 'اختتام کی تاریخ آغاز کی تاریخ سے پہلے ہے۔';

  @override
  String get anlChooseCharts => 'چارٹ چنیں';

  @override
  String get anlChooseTitle => 'دکھانے کے چارٹ';

  @override
  String get anlChooseBody =>
      'جن چارٹوں کی ضرورت نہیں انہیں بند کر دیں۔ یہ انتخاب اسی آلے پر رہتا ہے۔';

  @override
  String get anlChooseShowAll => 'سب دکھائیں';

  @override
  String get anlChooseDone => 'مکمل';

  @override
  String get anlAllHiddenTitle => 'ہر چارٹ چھپا ہوا ہے';

  @override
  String get anlAllHiddenBody =>
      'اپنا تجزیہ دیکھنے کے لیے چارٹ دوبارہ دکھائیں۔';

  @override
  String anlChartErrorTitle(String chart) {
    return '⁨$chart⁩ لوڈ نہیں ہو سکا';
  }

  @override
  String get anlChartErrorBody =>
      'باقی چارٹ متاثر نہیں ہوئے۔ دوبارہ کوشش کریں۔';

  @override
  String get anlNotEnoughTitle => 'ابھی کافی ڈیٹا نہیں';

  @override
  String anlNotEnoughNeeds(String needs) {
    return 'اس کے لیے ⁨$needs⁩ چاہیے۔';
  }

  @override
  String get anlShowNumbers => 'اعداد دکھائیں';

  @override
  String get anlHideNumbers => 'اعداد چھپائیں';

  @override
  String get anlScoreTitle => 'کارکردگی کا اسکور';

  @override
  String anlScoreValue(int score) {
    return '100 میں سے $score';
  }

  @override
  String anlScorePartCompletion(int percent) {
    return 'تکمیل $percent%';
  }

  @override
  String anlScorePartOnTime(int percent) {
    return 'وقت پر $percent%';
  }

  @override
  String anlScorePartFocus(int percent) {
    return 'توجہ کے دن $percent%';
  }

  @override
  String anlScoreUp(int points, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days دنوں',
      one: 'دن',
    );
    return 'پچھلے $_temp0 سے $points پوائنٹ زیادہ';
  }

  @override
  String anlScoreDown(int points, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days دنوں',
      one: 'دن',
    );
    return 'پچھلے $_temp0 سے $points پوائنٹ کم';
  }

  @override
  String anlScoreSame(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days دنوں',
      one: 'دن',
    );
    return 'پچھلے $_temp0 کے برابر';
  }

  @override
  String anlScoreNoBase(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days دنوں',
      one: 'دن',
    );
    return 'پچھلے $_temp0 کا کوئی اسکور نہیں جس سے موازنہ ہو';
  }

  @override
  String get anlNeedsScore =>
      'اس مدت میں بنائے یا مکمل کیے گئے کام، یا توجہ کے سیشن';

  @override
  String anlDeltaUp(int percent, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days دنوں',
      one: 'دن',
    );
    return 'پچھلے $_temp0 سے $percent% زیادہ';
  }

  @override
  String anlDeltaDown(int percent, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days دنوں',
      one: 'دن',
    );
    return 'پچھلے $_temp0 سے $percent% کم';
  }

  @override
  String anlDeltaSame(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days دنوں',
      one: 'دن',
    );
    return 'پچھلے $_temp0 کے برابر';
  }

  @override
  String anlDeltaNoBase(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days دنوں',
      one: 'دن',
    );
    return 'پچھلے $_temp0 کا کوئی ڈیٹا نہیں';
  }

  @override
  String get anlFigCompleted => 'مکمل کیے گئے کام';

  @override
  String get anlFigRate => 'تکمیل کی شرح';

  @override
  String get anlFigRateNeeds => 'اس مدت میں بنا ہوا ایک کام چاہیے';

  @override
  String get anlFigFocus => 'توجہ کا وقت';

  @override
  String get anlFigHabits => 'عادات میں تسلسل';

  @override
  String get anlFigHabitsNeeds => 'اسے دیکھنے کے لیے عادت کا ایک دن مقرر کریں';

  @override
  String get anlFigStreak => 'فعال سلسلہ';

  @override
  String get anlFigNone => 'ابھی نہیں';

  @override
  String anlFigDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days دن',
      one: '1 دن',
    );
    return '$_temp0';
  }

  @override
  String anlFigLongest(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days دن',
      one: '1 دن',
    );
    return 'سب سے لمبا $_temp0';
  }

  @override
  String get anlTrendTitle => 'بنائے اور مکمل کیے گئے کام';

  @override
  String get anlVelocityTitle => 'ہفتہ وار رفتار';

  @override
  String get anlVelocitySubtitle => 'فی ہفتہ مکمل کیے گئے کام، پچھلے 12 ہفتے';

  @override
  String get anlStatusTitle => 'حالت کے مطابق کام';

  @override
  String get anlPriorityTitle => 'ترجیح کے مطابق کام';

  @override
  String get anlTimePriorityTitle => 'ہر ترجیح پر وقت';

  @override
  String get anlTimePrioritySubtitle => 'فی کام صرف ہونے والا اوسط وقت';

  @override
  String get anlEstimatesTitle => 'اندازے بمقابلہ صرف شدہ وقت';

  @override
  String get anlHeatTitle => 'آپ کام کب مکمل کرتے ہیں';

  @override
  String get anlHeatSubtitle => 'ہفتے کے دن اور دن کے گھنٹے کے مطابق تکمیلیں';

  @override
  String get anlBurndownTitle => 'کھلے کام';

  @override
  String get anlBurndownSubtitle => 'ہر دن کے اختتام پر کھلے کام';

  @override
  String get anlTimeProjectTitle => 'ہر منصوبے پر وقت';

  @override
  String get anlTimeAreaTitle => 'ہر شعبے پر وقت';

  @override
  String get anlFocusTitle => 'توجہ کا وقت';

  @override
  String get anlHabitsTitle => 'عادات کی تکمیل';

  @override
  String get anlMoodTitle => 'مزاج اور کارکردگی';

  @override
  String get anlMoodSubtitle => 'مزاج کے اندراج والے ہر دن کا ایک نقطہ';

  @override
  String get anlGoalsTitle => 'اہداف کی پیش رفت';

  @override
  String anlMonthlyTitle(String month) {
    return 'ماہانہ رپورٹ: ⁨$month⁩';
  }

  @override
  String get anlMonthlyChooserName => 'ماہانہ رپورٹ';

  @override
  String get anlNeedsTrend =>
      'اس مدت کے کم از کم دو الگ حصوں میں بنائے یا مکمل کیے گئے کام';

  @override
  String get anlNeedsVelocity =>
      'پچھلے 12 ہفتوں میں کم از کم ایک مکمل کیا گیا کام';

  @override
  String get anlNeedsStatus =>
      'اس مدت میں بنایا گیا، مقررہ یا مکمل کیا گیا کم از کم ایک کام';

  @override
  String get anlNeedsPriority => 'اس مدت میں ترجیح والا کم از کم ایک کام';

  @override
  String get anlNeedsTimePriority => 'ترجیح والے کاموں پر درج شدہ وقت';

  @override
  String get anlNeedsEstimates =>
      'ایسے کام جن میں اندازہ اور درج شدہ وقت دونوں ہوں';

  @override
  String get anlNeedsHeat => 'دن کے وقت کے اندراج والے کم از کم 5 مکمل کام';

  @override
  String get anlNeedsBurndown => 'اس مدت میں کم از کم ایک کھلا کام';

  @override
  String get anlNeedsTimeProject =>
      'اس مدت کا درج شدہ وقت جو کسی منصوبے کو دیا گیا ہو';

  @override
  String get anlNeedsTimeArea =>
      'اس مدت کا درج شدہ وقت جو کسی شعبے کو دیا گیا ہو';

  @override
  String get anlNeedsFocus => 'اس مدت میں توجہ کا کم از کم ایک مکمل سیشن';

  @override
  String get anlNeedsHabits => 'اس مدت میں عادت کا کم از کم ایک مقررہ دن';

  @override
  String get anlNeedsMood =>
      'مزاج کے اندراج والے کم از کم 3 دن اور ساتھ توجہ کا وقت یا مکمل کیا گیا کام';

  @override
  String get anlNeedsGoals => 'شروع ہو چکی سہ ماہی میں کلیدی نتیجے والا ہدف';

  @override
  String anlNeedsMonthly(String month) {
    return '⁨$month⁩ میں کچھ سرگرمی';
  }

  @override
  String get anlLegendCreated => 'بنائے گئے';

  @override
  String get anlLegendCompleted => 'مکمل';

  @override
  String get anlLegendRemaining => 'کھلے کام';

  @override
  String get anlLegendIdeal => 'مثالی رفتار';

  @override
  String get anlLegendOver => 'اندازے سے زیادہ وقت لگا';

  @override
  String get anlLegendOnTrack => 'تقریباً اندازے کے مطابق';

  @override
  String get anlLegendUnder => 'اندازے سے جلدی';

  @override
  String get anlNoProject => 'کوئی منصوبہ نہیں';

  @override
  String get anlNoArea => 'کوئی شعبہ نہیں';

  @override
  String get anlHabitGone => 'حذف شدہ عادت';

  @override
  String anlTrendSummary(int created, int completed, int rate) {
    return '$created کام بنائے گئے اور $completed مکمل ہوئے۔ اس مدت میں بنائے گئے کاموں میں سے $rate% مکمل ہیں۔';
  }

  @override
  String anlTrendRow(int created, int completed) {
    return '$created بنائے، $completed مکمل';
  }

  @override
  String anlVelocitySummary(String average, int current) {
    return 'اوسطاً ⁨$average⁩ کام فی ہفتہ؛ اس ہفتے اب تک $current۔';
  }

  @override
  String anlStatusSummary(int total, String breakdown) {
    return '$total کام: ⁨$breakdown⁩۔';
  }

  @override
  String anlTimePriorityRow(String average, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کام',
      one: '1 کام',
    );
    return 'اوسطاً ⁨$average⁩، $_temp0';
  }

  @override
  String anlEstimatesSummary(
      int total, String estimated, String spent, int accuracy) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total کام',
      one: '1 کام',
    );
    return 'اندازے والے $_temp0: ⁨$estimated⁩ طے، ⁨$spent⁩ صرف، درستی $accuracy%۔';
  }

  @override
  String get anlEstimatesVariance => 'اندازے کے مقابلے میں صرف شدہ وقت';

  @override
  String get anlEstimatesNoVariance => 'بالکل اندازے کے مطابق';

  @override
  String anlEstimatesOver(String time) {
    return '⁨$time⁩ زیادہ';
  }

  @override
  String anlEstimatesUnder(String time) {
    return '⁨$time⁩ کم';
  }

  @override
  String anlHeatSummary(int total, String day, String hour) {
    return '$total کام مکمل ہوئے۔ سب سے زیادہ ⁨$day⁩ کو، تقریباً ⁨$hour⁩ بجے۔';
  }

  @override
  String anlBurndownSummary(int first, int last) {
    return 'اس مدت میں کھلے کام $first سے $last ہو گئے۔';
  }

  @override
  String anlBurndownRow(int remaining, int ideal) {
    return '$remaining کھلے، مثالی $ideal';
  }

  @override
  String anlFocusSummary(String total, int sessions, int days, String average) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days دنوں',
      one: '1 دن',
    );
    String _temp1 = intl.Intl.pluralLogic(
      sessions,
      locale: localeName,
      other: '$sessions سیشنوں',
      one: '1 سیشن',
    );
    return '$_temp0 میں $_temp1 کے دوران ⁨$total⁩ توجہ، فی سیشن ⁨$average⁩۔';
  }

  @override
  String get anlFocusTotal => 'توجہ کا کل وقت';

  @override
  String get anlFocusSessions => 'سیشن';

  @override
  String get anlFocusActiveDays => 'توجہ والے دن';

  @override
  String get anlFocusAverageDay => 'توجہ والے دن کا اوسط';

  @override
  String get anlFocusBestDay => 'بہترین دن';

  @override
  String get anlFocusBestWeekday => 'ہفتے کا بہترین دن';

  @override
  String anlHabitRow(int percent, int done, int eligible) {
    return '$percent% ($eligible میں سے $done)';
  }

  @override
  String anlHabitsSummary(int percent, int done, int eligible) {
    return 'عادت کے مقررہ دنوں میں سے $percent% مکمل: $eligible میں سے $done۔ چھوڑے ہوئے دن شمار نہیں ہوتے۔';
  }

  @override
  String get anlMoodStrongPositive =>
      'مزاج اور کارکردگی مل کر مضبوطی سے بڑھتے ہیں';

  @override
  String get anlMoodModeratePositive =>
      'مزاج اور کارکردگی عموماً مل کر بڑھتے ہیں';

  @override
  String get anlMoodWeak => 'مزاج اور کارکردگی میں کم تعلق نظر آتا ہے';

  @override
  String get anlMoodModerateNegative =>
      'کم مزاج والے دنوں میں کارکردگی عموماً زیادہ ہوتی ہے';

  @override
  String get anlMoodStrongNegative =>
      'کم مزاج والے دنوں میں کارکردگی واضح طور پر زیادہ ہوتی ہے';

  @override
  String anlMoodSummary(String strength, String r, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days دنوں',
      one: '1 دن',
    );
    return '⁨$strength⁩ (باہمی تعلق ⁨$r⁩) $_temp0 میں۔';
  }

  @override
  String anlMoodRow(int mood, int productivity, String focus, int tasks) {
    String _temp0 = intl.Intl.pluralLogic(
      tasks,
      locale: localeName,
      other: '$tasks کام',
      one: '1 کام',
    );
    return 'مزاج $mood، اسکور $productivity (⁨$focus⁩ توجہ، $_temp0)';
  }

  @override
  String get anlGoalOnTrack => 'ٹھیک چل رہا ہے';

  @override
  String get anlGoalBehind => 'پیچھے ہے';

  @override
  String anlGoalRow(int percent, String state) {
    return '$percent%، ⁨$state⁩';
  }

  @override
  String anlGoalDetail(int progress, int time, int projected, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days دن',
      one: '1 دن',
    );
    return '$progress% مکمل، $time% وقت استعمال ہوا، $projected% کی طرف گامزن، $_temp0 باقی';
  }

  @override
  String get anlMonthlyCreated => 'بنائے گئے کام';

  @override
  String get anlMonthlyCompleted => 'مکمل کیے گئے کام';

  @override
  String get anlMonthlyFocus => 'توجہ';

  @override
  String anlMonthlyFocusValue(String time, int sessions) {
    String _temp0 = intl.Intl.pluralLogic(
      sessions,
      locale: localeName,
      other: '$sessions سیشنوں',
      one: '1 سیشن',
    );
    return '$_temp0 میں ⁨$time⁩';
  }

  @override
  String get anlMonthlyMood => 'اوسط مزاج';

  @override
  String anlMonthlyMoodValue(String average, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days دنوں',
      one: '1 دن',
    );
    return '$_temp0 میں ⁨$average⁩';
  }

  @override
  String get anlMonthlyHabits => 'مکمل کی گئی عادات';

  @override
  String anlMonthlyCategory(String category) {
    return 'زمرہ: ⁨$category⁩';
  }

  @override
  String anlMonthlySummary(int completed, int created) {
    return '$completed کام مکمل ہوئے اور $created بنائے گئے۔';
  }

  @override
  String anlSpokenFigure(String label, String value) {
    return '⁨$label⁩: ⁨$value⁩';
  }

  @override
  String anlSpokenFigureNote(String label, String value, String note) {
    return '⁨$label⁩: ⁨$value⁩۔ ⁨$note⁩';
  }

  @override
  String anlSpokenScore(
      String title, String score, String parts, String compare) {
    return '⁨$title⁩: ⁨$score⁩۔ ⁨$parts⁩۔ ⁨$compare⁩';
  }

  @override
  String get anlActivityLink => 'سرگرمی کا ریکارڈ';

  @override
  String get anlPaletteCommand => 'تجزیہ';

  @override
  String get actlogTitle => 'سرگرمی کا ریکارڈ';

  @override
  String get actlogSubtitle =>
      'اس آلے پر آپ نے جو کچھ بنایا، مکمل کیا، بدلا، حذف کیا اور بحال کیا۔';

  @override
  String get actlogCreated => 'بنایا';

  @override
  String get actlogCompleted => 'مکمل کیا';

  @override
  String get actlogUpdated => 'اپ ڈیٹ کیا';

  @override
  String get actlogDeleted => 'حذف کیا';

  @override
  String get actlogRestored => 'بحال کیا';

  @override
  String get actlogTypeTask => 'کام';

  @override
  String get actlogTypeHabit => 'عادت';

  @override
  String get actlogTypeProject => 'منصوبہ';

  @override
  String get actlogTypeSprint => 'اسپرنٹ';

  @override
  String get actlogTypeOther => 'چیز';

  @override
  String get actlogRangeLabel => 'کتنا پیچھے';

  @override
  String get actlogRange7 => '7 دن';

  @override
  String get actlogRange30 => '30 دن';

  @override
  String get actlogRange90 => '90 دن';

  @override
  String get actlogRangeAll => 'سب';

  @override
  String get actlogSearchHint => 'نام سے تلاش کریں';

  @override
  String get actlogSearchClear => 'تلاش صاف کریں';

  @override
  String actlogChipCount(String label, int count) {
    return '⁨$label⁩ ($count)';
  }

  @override
  String actlogTotal(int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total اندراجات',
      one: '1 اندراج',
      zero: 'کوئی اندراج نہیں',
    );
    return '$_temp0';
  }

  @override
  String get actlogEmptyTitle => 'کوئی سرگرمی درج نہیں';

  @override
  String get actlogEmptyBody =>
      'جب آپ کوئی کام بنائیں، مکمل کریں، بدلیں یا حذف کریں تو یہاں ایک سطر آ جاتی ہے۔';

  @override
  String get actlogEmptyAction => 'کاموں پر جائیں';

  @override
  String get actlogNoMatchTitle => 'کوئی اندراج میل نہیں کھاتا';

  @override
  String get actlogNoMatchBody => 'مزید دیکھنے کے لیے فلٹر یا تلاش بدلیں۔';

  @override
  String get actlogClearFilters => 'فلٹر صاف کریں';

  @override
  String actlogTruncated(int limit) {
    return 'سب سے نئے $limit اندراجات دکھائے جا رہے ہیں۔ باقی دیکھنے کے لیے چھوٹی مدت چنیں۔';
  }

  @override
  String get actlogToday => 'آج';

  @override
  String get actlogYesterday => 'گزشتہ کل';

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
      other: '$count اندراجات',
      one: '1 اندراج',
    );
    return '$_temp0';
  }

  @override
  String actlogRow(String action, String type) {
    return '⁨$action⁩ · ⁨$type⁩';
  }

  @override
  String actlogTime(DateTime time) {
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return '$timeString';
  }

  @override
  String get actlogUntitled => 'بلا عنوان';

  @override
  String get actlogGone => 'اب موجود نہیں';

  @override
  String actlogSpoken(String action, String type, String name, String time) {
    return '⁨$action⁩ ⁨$type⁩ ⁨$name⁩، ⁨$time⁩';
  }

  @override
  String actlogSpokenGone(
      String action, String type, String name, String time) {
    return '⁨$action⁩ ⁨$type⁩ ⁨$name⁩، ⁨$time⁩۔ اب موجود نہیں۔';
  }

  @override
  String get actlogClearOld => 'پرانے اندراجات صاف کریں';

  @override
  String get actlogClearTitle => 'پرانے اندراجات صاف کریں';

  @override
  String get actlogClearBody =>
      'ریکارڈ سے اندراجات ہٹاتا ہے۔ جن کاموں، عادات اور منصوبوں کا ان میں ذکر ہے وہ نہیں چھیڑے جاتے۔ اسے واپس نہیں کیا جا سکتا۔';

  @override
  String get actlogClearAge => 'اس سے پرانے';

  @override
  String actlogClearDays(int days) {
    return '$days دن';
  }

  @override
  String actlogClearCount(int count, DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$dateString سے پہلے کے $count اندراجات ہٹا دیے جائیں گے۔',
      one: '$dateString سے پہلے کا 1 اندراج ہٹا دیا جائے گا۔',
      zero: '$dateString سے پرانا کچھ نہیں۔',
    );
    return '$_temp0';
  }

  @override
  String get actlogClearNothing => 'اتنے پرانے کوئی اندراج نہیں۔';

  @override
  String get actlogClearCancel => 'منسوخ کریں';

  @override
  String get actlogClearConfirm => 'اندراجات صاف کریں';

  @override
  String actlogCleared(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count اندراجات صاف ہو گئے۔',
      one: '1 اندراج صاف ہو گیا۔',
    );
    return '$_temp0';
  }

  @override
  String get actlogPaletteCommand => 'سرگرمی کا ریکارڈ';

  @override
  String get autoTitle => 'آٹومیشنز';

  @override
  String get autoSubtitle =>
      'ایسے اصول جو آپ کے لیے آپ کے کاموں پر عمل کرتے ہیں، اور وہ یاد دہانیاں جو شیڈول کے مطابق بجتی ہیں۔';

  @override
  String get autoPaletteCommand => 'آٹومیشنز';

  @override
  String get autoTabsLabel => 'آٹومیشن کے حصے';

  @override
  String get autoTabRules => 'اصول';

  @override
  String get autoTabScheduled => 'مقررہ';

  @override
  String get autoTabLogs => 'چلنے کا ریکارڈ';

  @override
  String get autoCancel => 'منسوخ کریں';

  @override
  String get autoSave => 'محفوظ کریں';

  @override
  String get autoSaving => 'محفوظ ہو رہا ہے';

  @override
  String get autoNoOptions => 'کوئی اختیار نہیں';

  @override
  String get autoUnnamed => 'بے نام اصول';

  @override
  String get autoSampleTask => 'نمونے کا کام';

  @override
  String get autoNotifyDefaultBody => 'ایک آٹومیشن کا اصول چلا۔';

  @override
  String get autoTrigStatus => 'کسی کام کی حالت بدلے';

  @override
  String get autoTrigDue => 'مقررہ تاریخ آئے';

  @override
  String get autoTrigDaysBefore => 'مقررہ تاریخ سے کچھ دن پہلے';

  @override
  String get autoTrigTime => 'دن کا کوئی وقت';

  @override
  String get autoTrigCompleted => 'کوئی کام مکمل ہو';

  @override
  String get autoTrigCreated => 'کوئی کام بنے';

  @override
  String get autoActKindPriority => 'ترجیح بدلیں';

  @override
  String get autoActKindStatus => 'حالت بدلیں';

  @override
  String get autoActKindTag => 'ٹیگ لگائیں';

  @override
  String get autoActKindNotify => 'اطلاع بھیجیں';

  @override
  String get autoActKindCreate => 'کام بنائیں';

  @override
  String get autoActKindSection => 'حصے میں منتقل کریں';

  @override
  String get autoActKindArchive => 'کام آرکائیو کریں';

  @override
  String get autoFieldPriority => 'ترجیح';

  @override
  String get autoFieldStatus => 'حالت';

  @override
  String get autoFieldCategory => 'زمرہ';

  @override
  String get autoFieldTags => 'ٹیگ';

  @override
  String get autoFieldDue => 'مقررہ تاریخ';

  @override
  String get autoFieldProject => 'منصوبہ';

  @override
  String get autoFieldSection => 'حصہ';

  @override
  String get autoFieldAssignee => 'سپرد شدہ شخص';

  @override
  String get autoOpIs => 'برابر ہو';

  @override
  String get autoOpIsNot => 'برابر نہ ہو';

  @override
  String get autoOpContains => 'شامل ہو';

  @override
  String get autoOpBefore => 'سے پہلے ہو';

  @override
  String get autoOpAfter => 'کے بعد ہو';

  @override
  String get autoOpEmpty => 'خالی ہو';

  @override
  String get autoOpNotEmpty => 'مقرر ہو';

  @override
  String get autoAnyStatus => 'کوئی بھی حالت';

  @override
  String get autoDaysEvery => 'ہر روز';

  @override
  String get autoDaysWeekdays => 'ہر کام کے دن';

  @override
  String get autoDaysWeekend => 'ہر ہفتہ وار تعطیل';

  @override
  String autoDaysList(String days) {
    return 'ہر ⁨$days⁩';
  }

  @override
  String get autoSumStatusAny => 'جب کسی کام کی حالت بدلے';

  @override
  String autoSumStatusFrom(String from) {
    return 'جب کسی کام کی حالت ⁨$from⁩ سے بدلے';
  }

  @override
  String autoSumStatusTo(String to) {
    return 'جب کسی کام کی حالت ⁨$to⁩ ہو جائے';
  }

  @override
  String autoSumStatusFromTo(String from, String to) {
    return 'جب کسی کام کی حالت ⁨$from⁩ سے ⁨$to⁩ ہو جائے';
  }

  @override
  String get autoSumDue => 'جب کسی کام کی مقررہ تاریخ آئے';

  @override
  String autoSumDaysBefore(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days دن',
      one: '1 دن',
    );
    return 'جب کسی کام کی مقررہ تاریخ میں $_temp0 رہ جائیں';
  }

  @override
  String autoSumTime(String days, String time) {
    return '⁨$days⁩ ⁨$time⁩ بجے';
  }

  @override
  String get autoSumCompleted => 'جب کوئی کام مکمل ہو';

  @override
  String get autoSumCreated => 'جب کوئی کام بنے';

  @override
  String autoCondIs(String field, String value) {
    return '⁨$field⁩ ⁨$value⁩ ہو';
  }

  @override
  String autoCondIsNot(String field, String value) {
    return '⁨$field⁩ ⁨$value⁩ نہ ہو';
  }

  @override
  String autoCondContains(String field, String value) {
    return '⁨$field⁩ میں ⁨$value⁩ شامل ہو';
  }

  @override
  String autoCondBefore(String field, String value) {
    return '⁨$field⁩ ⁨$value⁩ سے پہلے ہو';
  }

  @override
  String autoCondAfter(String field, String value) {
    return '⁨$field⁩ ⁨$value⁩ کے بعد ہو';
  }

  @override
  String autoCondEmpty(String field) {
    return '⁨$field⁩ خالی ہو';
  }

  @override
  String autoCondSet(String field) {
    return '⁨$field⁩ مقرر ہو';
  }

  @override
  String autoCondTagsInclude(String value) {
    return 'ٹیگ میں ⁨$value⁩ شامل ہو';
  }

  @override
  String get autoCondNoTags => 'کوئی ٹیگ نہ ہو';

  @override
  String get autoCondHasTags => 'ٹیگ موجود ہوں';

  @override
  String get autoValToday => 'آج';

  @override
  String autoValInDays(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n دن میں',
      one: '1 دن میں',
    );
    return '$_temp0';
  }

  @override
  String autoValDaysAgo(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n دن پہلے',
      one: '1 دن پہلے',
    );
    return '$_temp0';
  }

  @override
  String autoActPriority(String value) {
    return 'ترجیح ⁨$value⁩ پر لگا دیں';
  }

  @override
  String autoActStatus(String value) {
    return 'حالت ⁨$value⁩ پر لگا دیں';
  }

  @override
  String autoActTag(String tag) {
    return 'ٹیگ \"⁨$tag⁩\" لگا دیں';
  }

  @override
  String get autoActNotify => 'اطلاع بھیجیں';

  @override
  String autoActNotifyMessage(String message) {
    return '\"⁨$message⁩\" لکھی اطلاع بھیجیں';
  }

  @override
  String autoActCreate(String title) {
    return 'کام \"⁨$title⁩\" بنا دیں';
  }

  @override
  String autoActCreateDue(String title, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days دن',
      one: '1 دن',
    );
    return 'کام \"⁨$title⁩\" بنا دیں جس کی مقررہ تاریخ $_temp0 میں ہو';
  }

  @override
  String get autoActSection => 'اسے کسی حصے میں منتقل کریں';

  @override
  String get autoActArchive => 'اسے آرکائیو کریں';

  @override
  String get autoNoActionYet => '(ابھی کوئی عمل نہیں)';

  @override
  String autoSumRule(String trigger, String actions) {
    return '⁨$trigger⁩، تو ⁨$actions⁩۔';
  }

  @override
  String autoSumRuleIf(String trigger, String conditions, String actions) {
    return '⁨$trigger⁩، اگر ⁨$conditions⁩، تو ⁨$actions⁩۔';
  }

  @override
  String get autoAndJoin => ' اور';

  @override
  String autoJoinLast(String head, String last) {
    return '⁨$head⁩ اور ⁨$last⁩';
  }

  @override
  String get autoIssueNameEmpty => 'اصول کا نام لکھیں۔';

  @override
  String autoIssueNameLong(int max) {
    return 'نام $max حروف تک رکھیں۔';
  }

  @override
  String get autoIssueNoActions => 'کم از کم ایک عمل شامل کریں۔';

  @override
  String autoIssueTooManyActions(int max) {
    return 'ایک اصول میں زیادہ سے زیادہ $max عمل ہو سکتے ہیں۔';
  }

  @override
  String autoIssueTooManyConditions(int max) {
    return 'ایک اصول میں زیادہ سے زیادہ $max شرطیں ہو سکتی ہیں۔';
  }

  @override
  String get autoIssueDays => '1 سے 365 کے درمیان دنوں کی تعداد چنیں۔';

  @override
  String get autoIssueTime => 'دن کا کوئی وقت چنیں۔';

  @override
  String get autoIssueWeekday => 'ہفتے کے دن پیر سے اتوار تک ہیں۔';

  @override
  String get autoIssueSameStatus =>
      '\"سے\" اور \"تک\" ایک ہی حالت ہیں، اس لیے اس سے کچھ نہیں بدلے گا۔';

  @override
  String get autoIssueTimeNeedsTask =>
      'دن کے وقت کے ساتھ کوئی کام نہیں ہوتا، اس لیے یہ کسی کو بدل نہیں سکتا۔ \"کام بنائیں\" یا \"اطلاع بھیجیں\" استعمال کریں۔';

  @override
  String get autoIssueTimeConditions =>
      'دن کے وقت کے ساتھ جانچنے کو کوئی کام نہیں ہوتا، اس لیے اس کی شرطیں نہیں ہو سکتیں۔';

  @override
  String get autoIssueOpNotAllowed =>
      'ایک شرط ایسا موازنہ استعمال کرتی ہے جو اس کے خانے پر لاگو نہیں ہوتا۔';

  @override
  String get autoIssueValueMissing => 'شرط کے لیے قدر لکھیں۔';

  @override
  String get autoIssueValueInvalid =>
      'ایک شرط کی قدر اس کے خانے کے لیے درست نہیں۔';

  @override
  String get autoIssueActionParam =>
      'ایک عمل میں اس کی ضرورت کی چیز نہیں: ٹیگ یا عنوان۔';

  @override
  String get autoIssueDuplicate => 'ایک ہی عمل دو بار آیا ہے۔';

  @override
  String get autoIssueConflict =>
      'دو عمل ایک ہی خانے کو مختلف قدریں دیتے ہیں۔ آخری والا چلتا ہے۔';

  @override
  String get autoLoopSelfShort => 'یہ اصول خود کو چلا سکتا ہے۔';

  @override
  String get autoLoopCycleShort =>
      'یہ اصول دوسرے اصولوں کو چلا سکتا ہے جو اسے دوبارہ چلا دیتے ہیں۔';

  @override
  String get autoLoopTitle => 'یہ اصول چکر میں پڑ سکتا ہے';

  @override
  String autoLoopSelf(String name) {
    return '\"⁨$name⁩\" خود کو چلا سکتا ہے: اس کا عمل وہی واقعہ پیدا کرتا ہے جو اسے شروع کرتا ہے۔ یہ ایک بار چلتا ہے اور دوسری بار روک دیا جاتا ہے، مگر غالباً یہ وہ نہیں کرتا جو آپ چاہتے ہیں۔';
  }

  @override
  String autoLoopCycle(String names) {
    return 'یہ اصول ایک دوسرے کو دائرے میں چلا سکتے ہیں: ⁨$names⁩۔ ہر ایک ایک بار چلتا ہے اور زنجیر روک دی جاتی ہے، مگر نتیجہ اس پر منحصر ہے کہ کون پہلے چلتا ہے۔';
  }

  @override
  String get autoLoopAck =>
      'میں سمجھتا ہوں کہ یہ اصول خود کو چلا سکتا ہے اور پھر بھی اسے محفوظ کرنا چاہتا ہوں';

  @override
  String get autoNeedAck =>
      'محفوظ کرنے کے لیے نشان لگائیں کہ آپ چکر کی تنبیہ سمجھ گئے ہیں۔';

  @override
  String get autoSkipDisabled => 'اصول بند ہے۔';

  @override
  String get autoSkipConditions => 'کام شرطیں پوری نہیں کرتا۔';

  @override
  String get autoSkipDepth =>
      'روک دیا گیا: اصول پہلے ہی لگاتار تین بار ایک دوسرے کو چلا چکے تھے۔';

  @override
  String get autoSkipChain =>
      'روک دیا گیا: یہ اصول اس زنجیر میں پہلے ہی چل چکا تھا، جو چکر کی علامت ہے۔';

  @override
  String get autoSkipEvent => 'یہ اصول اس واقعے کے لیے پہلے ہی چل چکا ہے۔';

  @override
  String get autoSkipRuleRate =>
      'یہ اصول تھوڑے وقت میں بہت زیادہ بار چل چکا ہے۔';

  @override
  String get autoSkipRate => 'اصول تھوڑے وقت میں بہت زیادہ بار چل چکے ہیں۔';

  @override
  String get autoSkipNoTask => 'واقعے میں کوئی کام نہیں جس پر اصول عمل کرے۔';

  @override
  String get autoHealthUnknown => 'ابھی کوئی بار نہیں چلا';

  @override
  String get autoHealthHealthy => 'ٹھیک';

  @override
  String get autoHealthDegraded => 'حالیہ کچھ بار ناکام رہے';

  @override
  String get autoHealthFailing => 'ناکام ہو رہا ہے';

  @override
  String autoHealthLine(String health) {
    return 'صحت: ⁨$health⁩';
  }

  @override
  String get autoStatusSuccess => 'کامیاب';

  @override
  String get autoStatusFailed => 'ناکام';

  @override
  String get autoNewRule => 'نیا اصول';

  @override
  String get autoEmptyTitle => 'ابھی کوئی اصول نہیں';

  @override
  String get autoEmptyBody =>
      'اصول آپ کے کاموں میں کسی بات پر نظر رکھتا ہے اور اس پر کچھ کرتا ہے، تاکہ آپ کو نہ کرنا پڑے۔ مثلاً ہر مکمل کام پر ٹیگ لگانا، یا مقررہ تاریخ سے ایک دن پہلے کام کی ترجیح بڑھانا۔';

  @override
  String get autoEmptyExamples => 'کسی مثال سے شروع کریں';

  @override
  String autoRulesCounts(int active, int failures) {
    String _temp0 = intl.Intl.pluralLogic(
      active,
      locale: localeName,
      other: '$active اصول چالو',
      one: '1 اصول چالو',
    );
    String _temp1 = intl.Intl.pluralLogic(
      failures,
      locale: localeName,
      other: 'پچھلے 7 دنوں میں $failures ناکامیاں',
      one: 'پچھلے 7 دنوں میں 1 ناکامی',
      zero: 'پچھلے 7 دنوں میں کوئی ناکامی نہیں',
    );
    return '$_temp0، $_temp1';
  }

  @override
  String autoFailingTitle(String name) {
    return '\"⁨$name⁩\" بار بار ناکام ہو رہا ہے';
  }

  @override
  String get autoFailingBody =>
      'اس کے آخری تینوں بار ناکام رہے۔ وجہ دیکھنے کے لیے چلنے کا ریکارڈ دیکھیں، پھر اصول ٹھیک کریں یا بند کریں۔';

  @override
  String get autoViewLogs => 'ریکارڈ دیکھیں';

  @override
  String get autoColRule => 'اصول';

  @override
  String get autoColRuns => 'چلنا';

  @override
  String get autoColLastRun => 'آخری بار';

  @override
  String get autoColHealth => 'صحت';

  @override
  String get autoNeverRan => 'کبھی نہیں چلا';

  @override
  String autoLastRun(DateTime date, DateTime time, String status) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return '$dateString $timeString، ⁨$status⁩';
  }

  @override
  String autoRunsLine(int count, String last) {
    return 'چلنا: $count۔ آخری بار: ⁨$last⁩';
  }

  @override
  String autoTestRule(String name) {
    return '⁨$name⁩ کی آزمائش کریں';
  }

  @override
  String autoEditRule(String name) {
    return '⁨$name⁩ میں ترمیم کریں';
  }

  @override
  String autoDuplicateRule(String name) {
    return '⁨$name⁩ کی نقل بنائیں';
  }

  @override
  String autoMoveUp(String name) {
    return '⁨$name⁩ اوپر کریں';
  }

  @override
  String autoMoveDown(String name) {
    return '⁨$name⁩ نیچے کریں';
  }

  @override
  String autoLogsOf(String name) {
    return '⁨$name⁩ کے چلنے کا ریکارڈ';
  }

  @override
  String autoDeleteRule(String name) {
    return '⁨$name⁩ حذف کریں';
  }

  @override
  String autoDeleteTitle(String name) {
    return '\"⁨$name⁩\" حذف کریں؟';
  }

  @override
  String get autoDeleteBody =>
      'اصول چلنا بند کر دیتا ہے۔ اس کے چلنے کا ریکارڈ رہتا ہے۔ آپ تھوڑی دیر تک اسے واپس کر سکتے ہیں۔';

  @override
  String get autoDeleteConfirm => 'حذف کریں';

  @override
  String autoDeleted(String name) {
    return '\"⁨$name⁩\" حذف ہو گیا۔';
  }

  @override
  String autoDuplicated(String name) {
    return '\"⁨$name⁩\" کی نقل بن گئی۔ نقل آپ کے چالو کرنے تک بند رہتی ہے۔';
  }

  @override
  String get autoBuilderTitleNew => 'نیا اصول';

  @override
  String get autoBuilderTitleEdit => 'اصول میں ترمیم';

  @override
  String get autoBuilderSubtitle =>
      'چنیں کہ اصول کیا شروع کرتا ہے، کیا سچ ہونا چاہیے، اور کیا ہوتا ہے۔';

  @override
  String get autoBuilderGoneTitle => 'یہ اصول اب موجود نہیں';

  @override
  String get autoBuilderGoneBody => 'یہ حذف ہو گیا، ممکن ہے کسی دوسرے آلے پر۔';

  @override
  String get autoBuilderBack => 'آٹومیشنز پر واپس';

  @override
  String get autoName => 'اصول کا نام';

  @override
  String get autoNameHint => 'مثلاً: مکمل کاموں پر ٹیگ لگائیں';

  @override
  String get autoEnabled => 'چالو';

  @override
  String get autoSecTrigger => 'محرک';

  @override
  String get autoSecTriggerHint =>
      'چنیں کہ کون سا واقعہ اس اصول کو شروع کرتا ہے۔';

  @override
  String get autoSecConditions => 'شرطیں';

  @override
  String get autoSecConditionsHint => 'صرف تب چلائیں جب یہ سچ ہوں۔ اختیاری۔';

  @override
  String get autoSecActions => 'اعمال';

  @override
  String get autoSecActionsHint => 'چنیں کہ کیا ہوتا ہے۔';

  @override
  String get autoSecReview => 'جائزہ';

  @override
  String autoStepLabel(int step, int total, String name) {
    return '$total میں سے مرحلہ $step: ⁨$name⁩';
  }

  @override
  String get autoStepBack => 'واپس';

  @override
  String get autoStepNext => 'آگے';

  @override
  String get autoTriggerEvent => 'واقعہ';

  @override
  String get autoTrigFrom => 'اس حالت سے';

  @override
  String get autoTrigTo => 'اس حالت میں';

  @override
  String get autoTrigDays => 'مقررہ تاریخ سے پہلے کے دن';

  @override
  String get autoTrigAt => 'وقت';

  @override
  String get autoTrigOnDays => 'ان دنوں میں';

  @override
  String get autoTrigDaysHint => 'کوئی دن نہ چنا ہو تو مطلب ہر دن۔';

  @override
  String get autoTrigDueNote =>
      'اس دن چلتا ہے جب کسی کام کی مقررہ تاریخ آتی ہے، ان کاموں کے لیے جو ابھی کھلے ہیں۔';

  @override
  String get autoTrigCompletedNote =>
      'جب کوئی کام مکمل نشان زد ہو تو چلتا ہے، چاہے وہ کہیں بھی بنا ہو۔';

  @override
  String get autoTrigCreatedNote => 'جب اس آلے پر کوئی کام بنے تو چلتا ہے۔';

  @override
  String get autoCondNone =>
      'کوئی شرط نہیں: اصول ہر اس کام پر چلتا ہے جو محرک کو ملے۔';

  @override
  String get autoCondTimeNote =>
      'دن کے وقت کے ساتھ جانچنے کو کوئی کام نہیں ہوتا، اس لیے اس کی شرطیں نہیں ہو سکتیں۔';

  @override
  String get autoCondAdd => 'شرط شامل کریں';

  @override
  String get autoCondAnd => 'اور';

  @override
  String get autoCondField => 'خانہ';

  @override
  String get autoCondOperator => 'موازنہ';

  @override
  String get autoCondValue => 'قدر';

  @override
  String get autoCondRemove => 'یہ شرط ہٹائیں';

  @override
  String get autoChooseProject => 'منصوبہ چنیں';

  @override
  String get autoNoProjects => 'ابھی کوئی منصوبہ نہیں';

  @override
  String get autoValAheadOption => 'کچھ دن میں';

  @override
  String get autoValBehindOption => 'کچھ دن پہلے';

  @override
  String get autoValDateOption => 'کسی تاریخ پر';

  @override
  String get autoValDays => 'دنوں کی تعداد';

  @override
  String get autoActAdd => 'عمل شامل کریں';

  @override
  String get autoActKind => 'عمل';

  @override
  String get autoActRemove => 'یہ عمل ہٹائیں';

  @override
  String get autoActNoSections =>
      'حصے میں منتقل کرنا دستیاب نہیں: اس ورژن میں حصے نہیں ہیں۔';

  @override
  String get autoActNeedsTask =>
      'دن کے وقت کے ساتھ بدلنے کو کوئی کام نہیں ہوتا۔';

  @override
  String get autoParamPriority => 'ترجیح';

  @override
  String get autoParamStatus => 'حالت';

  @override
  String get autoParamTag => 'ٹیگ';

  @override
  String get autoParamMessage => 'پیغام';

  @override
  String get autoParamMessageHint => 'اطلاع میں کیا لکھا ہو';

  @override
  String get autoParamTitle => 'نئے کام کا عنوان';

  @override
  String get autoParamDueIn => 'کتنے دن میں مقررہ';

  @override
  String get autoParamDueInHint => 'مقررہ تاریخ نہ ہو تو خالی چھوڑیں۔';

  @override
  String get autoSummaryTitle => 'اصول کا خلاصہ';

  @override
  String get autoTestCardTitle => 'آزمائیں اور جانچیں';

  @override
  String get autoTestCardBody =>
      'دیکھیں کہ اصول کتنے کاموں پر عمل کرتا، اور نمونے کے واقعے پر کیا کرتا۔ کچھ نہیں بدلا جاتا۔';

  @override
  String autoPreviewCount(int matching, int considered) {
    String _temp0 = intl.Intl.pluralLogic(
      considered,
      locale: localeName,
      other: '$considered کام',
      one: '1 کام',
    );
    return '$_temp0 اس وقت محرک پر پورے اترتے ہیں؛ اصول $matching پر عمل کرتا۔';
  }

  @override
  String get autoPreviewTime =>
      'دن کے وقت کے ساتھ کوئی کام نہیں ہوتا، اس لیے گننے کو کچھ نہیں۔';

  @override
  String get autoTestButton => 'اصول کی آزمائش کریں';

  @override
  String get autoTestNeedsValid => 'پہلے اصول کے مسائل ٹھیک کریں۔';

  @override
  String autoSaved(String name) {
    return '\"⁨$name⁩\" محفوظ ہو گیا۔';
  }

  @override
  String get autoSaveFailed => 'اصول محفوظ نہیں ہو سکا۔';

  @override
  String get autoRecentRuns => 'حالیہ بار';

  @override
  String get autoRecentNone => 'یہ اصول ابھی تک نہیں چلا۔';

  @override
  String get autoTestTitle => 'آزمائش کا نتیجہ';

  @override
  String get autoTestClose => 'بند کریں';

  @override
  String autoTestEvent(String trigger, String title) {
    return 'آزمائشی واقعہ: ⁨$trigger⁩، کام \"⁨$title⁩\" کے لیے۔';
  }

  @override
  String autoTestEventTime(String trigger, String day) {
    return 'آزمائشی واقعہ: ⁨$trigger⁩⁨$day⁩۔';
  }

  @override
  String autoTestOnDay(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return ' $dateString کو';
  }

  @override
  String get autoTestSynthetic =>
      'آپ کا کوئی کام نہیں، اس لیے ایک گھڑا ہوا نمونے کا کام استعمال کیا گیا۔';

  @override
  String autoTestWouldRun(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'یہ واقعہ $count اعمال چلاتا۔',
      one: 'یہ واقعہ 1 عمل چلاتا۔',
    );
    return '$_temp0';
  }

  @override
  String get autoTestWouldNotRun => 'یہ اصول اس واقعے پر نہ چلتا۔';

  @override
  String get autoTestThisRule => 'یہ اصول';

  @override
  String get autoTestChanged => 'کام کو بدلتا';

  @override
  String get autoTestNoChange => 'بدلنے کو کچھ نہیں';

  @override
  String autoTestNotify(String text) {
    return 'اطلاع دیتا: ⁨$text⁩';
  }

  @override
  String get autoTestNotifyDefault => 'اطلاع دیتا';

  @override
  String autoTestCreated(String title) {
    return '\"⁨$title⁩\" بناتا';
  }

  @override
  String get autoTestAlreadyCreated => 'پہلے ہی بن چکا';

  @override
  String get autoTestLoopGuard =>
      'چکر روکنے کے لیے کچھ اصول روک دیے گئے: وہ اس زنجیر میں پہلے ہی چل چکے تھے۔';

  @override
  String get autoTestTruncated =>
      'آزمائش جلدی رک گئی کیونکہ اصولوں کی زنجیر بہت لمبی تھی۔';

  @override
  String get autoTestNothingWritten => 'کچھ بدلا یا بھیجا نہیں گیا۔';

  @override
  String get autoLogDryRun => 'آزمائشی بار';

  @override
  String get autoLogNothing => 'بدلنے کو کچھ نہیں۔';

  @override
  String get autoLogAlready => 'پہلے ہی بن چکا۔';

  @override
  String get autoLogArchived => 'کام آرکائیو ہو گیا۔';

  @override
  String get autoLogNotifyOff =>
      'TaskFlow کے لیے اطلاعات بند ہیں، اس لیے اطلاع دکھائی نہیں گئی۔';

  @override
  String get autoLogNoSections => 'حصے میں منتقل کرنا اس ورژن میں دستیاب نہیں۔';

  @override
  String autoLogNotified(String text) {
    return 'اطلاع دی: ⁨$text⁩';
  }

  @override
  String autoLogTagged(String tag) {
    return 'ٹیگ \"⁨$tag⁩\" لگایا۔';
  }

  @override
  String autoLogCreated(String title) {
    return 'کام \"⁨$title⁩\" بنایا۔';
  }

  @override
  String autoLogPriority(String value) {
    return 'ترجیح ⁨$value⁩ پر لگائی۔';
  }

  @override
  String autoLogStatus(String value) {
    return 'حالت ⁨$value⁩ پر لگائی۔';
  }

  @override
  String get autoLogFailed => 'عمل چل نہیں سکا۔';

  @override
  String get autoPrimaryTitle => 'مقررہ محرکات اور وقت کے اصول کہاں چلتے ہیں';

  @override
  String get autoPrimaryToggle => 'انہیں اس آلے پر چلائیں';

  @override
  String get autoPrimaryOn =>
      'یہ آٹومیشن کا آلہ ہے: TaskFlow کھلا ہو تو یہ وقت والے اصول، مقررہ تاریخیں اور مقررہ محرکات چلاتا ہے۔ آپ کے آلات میں سے صرف ایک کو ایسا ہونا چاہیے۔';

  @override
  String get autoPrimaryOff =>
      'کوئی اور آلہ وقت والے اصول اور مقررہ محرکات چلاتا ہے۔ وہ یہاں نہیں چلیں گے۔';

  @override
  String get autoOpenOnlyNote =>
      'یہ تبھی چلتے ہیں جب اس آلے پر TaskFlow کھلا ہو۔';

  @override
  String get autoNotifyOffTitle => 'اطلاعات بند ہیں';

  @override
  String get autoNotifyOffBody =>
      'جب تک TaskFlow کے لیے اطلاعات کی اجازت نہ ہو، محرکات اور اطلاع کے اعمال کچھ دکھا نہیں سکتے۔';

  @override
  String get autoNotifyOffAction => 'اطلاعات کی ترتیبات';

  @override
  String get autoSchedNew => 'نیا مقررہ محرک';

  @override
  String get autoSchedEmptyTitle => 'کوئی مقررہ محرک نہیں';

  @override
  String get autoSchedEmptyBody =>
      'مقررہ محرک آپ کے چنے ہوئے وقت پر، روز یا آپ کے چنے ہوئے دنوں میں، پیغام دکھاتا ہے۔ مثلاً کام کے دنوں میں شام 17:00 بجے جائزے کی یاد دہانی۔';

  @override
  String autoSchedWhen(String frequency, String time) {
    return '⁨$frequency⁩ ⁨$time⁩ بجے';
  }

  @override
  String get autoSchedNeverFired => 'اس آلے پر ابھی نہیں چلا';

  @override
  String autoSchedLastFired(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'اس آلے پر آخری بار چلا: $dateString';
  }

  @override
  String get autoSchedNotHere =>
      'اس آلے پر نہیں چلتا: کوئی اور آلہ مقررہ محرکات چلاتا ہے۔';

  @override
  String get autoSchedNoPermission =>
      'اپنا پیغام دکھا نہیں سکتا: TaskFlow کے لیے اطلاعات بند ہیں۔';

  @override
  String autoSchedTest(String name) {
    return '⁨$name⁩ کو ابھی آزمائیں';
  }

  @override
  String autoSchedEdit(String name) {
    return '⁨$name⁩ میں ترمیم کریں';
  }

  @override
  String autoSchedDelete(String name) {
    return '⁨$name⁩ حذف کریں';
  }

  @override
  String autoSchedDeleteTitle(String name) {
    return '\"⁨$name⁩\" حذف کریں؟';
  }

  @override
  String get autoSchedDeleteBody =>
      'یہ چلنا بند کر دیتا ہے۔ آپ تھوڑی دیر تک اسے واپس کر سکتے ہیں۔';

  @override
  String autoSchedDeleted(String name) {
    return '\"⁨$name⁩\" حذف ہو گیا۔';
  }

  @override
  String get autoSchedTested => 'آزمائشی اطلاع بھیج دی گئی۔';

  @override
  String get autoSchedTestFailed => 'اطلاع بھیجی نہیں جا سکی۔';

  @override
  String get autoSchedFormNew => 'نیا مقررہ محرک';

  @override
  String get autoSchedFormEdit => 'مقررہ محرک میں ترمیم';

  @override
  String get autoSchedTime => 'وقت';

  @override
  String get autoSchedFrequency => 'دہرانا';

  @override
  String get autoSchedChosen => 'چنے ہوئے دنوں میں';

  @override
  String get autoSchedMessage => 'پیغام';

  @override
  String get autoSchedMessageHint => 'اطلاع میں کیا لکھا ہو';

  @override
  String get autoSchedNameRequired => 'محرک کا نام لکھیں۔';

  @override
  String get autoSchedDaysRequired => 'کم از کم ایک دن چنیں۔';

  @override
  String get autoLogsRule => 'اصول';

  @override
  String get autoLogsAllRules => 'تمام اصول';

  @override
  String get autoLogsStatus => 'نتیجہ';

  @override
  String get autoLogsAll => 'سب';

  @override
  String get autoLogsClear => 'پرانے اندراجات صاف کریں';

  @override
  String get autoLogsExport => 'ریکارڈ ایکسپورٹ کریں';

  @override
  String get autoLogsExportName => 'automation-log.csv';

  @override
  String get autoLogsExportNothing => 'ایکسپورٹ کرنے کو کچھ نہیں۔';

  @override
  String autoLogsExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count اندراجات ایکسپورٹ ہوئے۔',
      one: '1 اندراج ایکسپورٹ ہوا۔',
    );
    return '$_temp0';
  }

  @override
  String get autoLogsExportFailed => 'ریکارڈ ایکسپورٹ نہیں ہو سکا۔';

  @override
  String get autoLogsEmptyTitle => 'ابھی کوئی آٹومیشن نہیں چلی';

  @override
  String get autoLogsEmptyBody =>
      'جب کوئی اصول چلتا ہے تو اس نے جو کیا وہ یہاں درج ہوتا ہے۔';

  @override
  String get autoLogsNoMatchTitle => 'کوئی اندراج میل نہیں کھاتا';

  @override
  String get autoLogsNoMatchBody => 'مزید دیکھنے کے لیے اصول یا نتیجہ بدلیں۔';

  @override
  String get autoLogsClearFilters => 'فلٹر صاف کریں';

  @override
  String autoLogsTruncated(int shown, int total) {
    return '$total میں سے سب سے نئے $shown اندراجات دکھائے جا رہے ہیں۔ کم دیکھنے کے لیے کوئی اصول چنیں۔';
  }

  @override
  String autoLogTask(String title) {
    return 'کام: ⁨$title⁩';
  }

  @override
  String get autoLogTaskGone => 'کام اب موجود نہیں';

  @override
  String autoLogTime(DateTime date, DateTime time) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return '$dateString $timeString';
  }

  @override
  String get autoLogsClearTitle => 'پرانے اندراجات صاف کریں';

  @override
  String get autoLogsClearBody =>
      'چلنے کے ریکارڈ سے پرانے اندراجات ہٹاتا ہے۔ پچھلا ہفتہ ہمیشہ رکھا جاتا ہے، کیونکہ اصول دوبارہ چلنے سے بچنے کے لیے حالیہ ریکارڈ پڑھتے ہیں۔ اسے واپس نہیں کیا جا سکتا۔';

  @override
  String get autoLogsClearAge => 'اس سے پرانے';

  @override
  String autoLogsClearDays(int days) {
    return '$days دن';
  }

  @override
  String autoLogsClearCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count اندراجات ہٹا دیے جائیں گے۔',
      one: '1 اندراج ہٹا دیا جائے گا۔',
      zero: 'کوئی اندراج اتنا پرانا نہیں۔',
    );
    return '$_temp0';
  }

  @override
  String get autoLogsClearNothing => 'اتنے پرانے کوئی اندراج نہیں۔';

  @override
  String get autoLogsClearConfirm => 'اندراجات صاف کریں';

  @override
  String autoLogsCleared(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count اندراجات صاف ہو گئے۔',
      one: '1 اندراج صاف ہو گیا۔',
    );
    return '$_temp0';
  }

  @override
  String get autoCsvTime => 'وقت';

  @override
  String get autoCsvRule => 'اصول';

  @override
  String get autoCsvStatus => 'نتیجہ';

  @override
  String get autoCsvMessage => 'کیا ہوا';

  @override
  String get autoCsvTask => 'کام کی شناخت';

  @override
  String get autoTplTagDoneTitle => 'مکمل کاموں پر ٹیگ لگائیں';

  @override
  String get autoTplTagDoneBody => 'جب کوئی کام مکمل ہو تو اس پر ٹیگ لگائیں۔';

  @override
  String get autoTplTagDoneTag => 'مکمل';

  @override
  String get autoTplDueTitle => 'ایک دن پہلے ترجیح بڑھائیں';

  @override
  String get autoTplDueBody =>
      'کام کی مقررہ تاریخ سے ایک دن پہلے اسے بہت زیادہ ترجیح والا بنائیں۔';

  @override
  String get autoTplReviewTitle => 'جائزے کی یاد دہانی';

  @override
  String get autoTplReviewBody =>
      'کام کے دنوں میں شام 17:00 بجے مجھے دن کا جائزہ لینے کی یاد دلائیں۔';

  @override
  String get autoTplReviewMessage => 'اپنے دن کا جائزہ لیں';

  @override
  String get autoTplFollowTitle => 'تکمیل کے بعد فالو اپ';

  @override
  String get autoTplFollowBody =>
      'جب کوئی کام مکمل ہو تو ایک ہفتے کی مقررہ تاریخ والا فالو اپ کام بنائیں۔';

  @override
  String get autoTplFollowTask => 'فالو اپ';

  @override
  String get dashwCustomise => 'اپنی مرضی کا بنائیں';

  @override
  String get dashwDone => 'مکمل';

  @override
  String get dashwEditHint =>
      '\"آج\" پر ویجٹ ترتیب دیں۔ چھپائے گئے ویجٹ یہاں رہتے ہیں تاکہ آپ انہیں دوبارہ دکھا سکیں۔';

  @override
  String get dashwNothingTitle => 'ہر ویجٹ چھپا ہوا ہے';

  @override
  String get dashwNothingBody =>
      'انہیں دوبارہ دکھانے یا نیا شامل کرنے کے لیے \"اپنی مرضی کا بنائیں\" چنیں۔';

  @override
  String get dashwAdd => 'ویجٹ شامل کریں';

  @override
  String get dashwAddTitle => 'ویجٹ شامل کریں';

  @override
  String dashwAddNamed(String name) {
    return '⁨$name⁩ شامل کریں';
  }

  @override
  String get dashwPanelClose => 'بند کریں';

  @override
  String get dashwPanelResize => 'پینل کا سائز بدلیں';

  @override
  String get dashwKindQuickAdd => 'فوری اضافہ';

  @override
  String get dashwKindRoutine => 'معمول';

  @override
  String get dashwKindTasks => 'مقررہ کام';

  @override
  String get dashwKindRituals => 'روزانہ کے معمولات';

  @override
  String get dashwKindNumber => 'عدد';

  @override
  String get dashwKindProgress => 'پیش رفت';

  @override
  String get dashwKindCountdown => 'الٹی گنتی';

  @override
  String get dashwKindNote => 'نوٹ';

  @override
  String get dashwKindUrl => 'لنک';

  @override
  String get dashwKindFocus => 'آج کی توجہ';

  @override
  String get dashwDescQuickAdd =>
      'ایک خانہ جو آج کی مقررہ تاریخ والا کام شامل کرتا ہے۔';

  @override
  String get dashwDescRoutine => 'آج کے معمول کی چیزیں ان کے نشانات کے ساتھ۔';

  @override
  String get dashwDescTasks =>
      'تاخیر شدہ کام، آج مقررہ کام اور دہرائے جانے والے کام۔';

  @override
  String get dashwDescRituals => 'صبح، شام اور ہفتہ وار معمولات کے لنک۔';

  @override
  String get dashwDescNumber =>
      'ایک عدد: کھلے، تاخیر شدہ، آج مقررہ یا آج مکمل۔';

  @override
  String get dashwDescProgress =>
      'آج کا کتنا کام مکمل ہوا، پٹی یا دائرے کی صورت میں۔';

  @override
  String get dashwDescCountdown => 'آپ کی چنی ہوئی تاریخ تک باقی دن۔';

  @override
  String get dashwDescNote => 'ایک مختصر نوٹ جو \"آج\" پر رہتا ہے۔';

  @override
  String get dashwDescUrl => 'ایک لنک کارڈ جو ایپ سے باہر ویب پتہ کھولتا ہے۔';

  @override
  String get dashwDescFocus => 'آج اب تک توجہ کے منٹ، آپ کے ہدف کے مقابلے میں۔';

  @override
  String dashwMoveUp(String name) {
    return '⁨$name⁩ اوپر کریں';
  }

  @override
  String dashwMoveDown(String name) {
    return '⁨$name⁩ نیچے کریں';
  }

  @override
  String dashwConfigure(String name) {
    return '⁨$name⁩ کی ترتیبات';
  }

  @override
  String dashwSizeOf(String name) {
    return '⁨$name⁩ کا سائز';
  }

  @override
  String get dashwSizeSmall => 'چھوٹا';

  @override
  String get dashwSizeMedium => 'درمیانہ';

  @override
  String get dashwSizeLarge => 'بڑا';

  @override
  String get dashwHide => 'چھپائیں';

  @override
  String get dashwShow => 'دکھائیں';

  @override
  String get dashwRemove => 'ہٹائیں';

  @override
  String dashwHiddenRow(String name) {
    return '⁨$name⁩ (چھپا ہوا)';
  }

  @override
  String get dashwHidden => 'ویجٹ چھپا دیا گیا۔';

  @override
  String get dashwShown => 'ویجٹ دکھا دیا گیا۔';

  @override
  String get dashwMoved => 'ویجٹ منتقل ہو گیا۔';

  @override
  String get dashwResized => 'سائز بدل گیا۔';

  @override
  String get dashwSaved => 'ویجٹ کی ترتیبات محفوظ ہو گئیں۔';

  @override
  String get dashwAdded => 'ویجٹ شامل ہو گیا۔';

  @override
  String get dashwRemoved => 'ویجٹ ہٹا دیا گیا۔';

  @override
  String get dashwWriteFailed =>
      'وہ تبدیلی محفوظ نہیں ہو سکی۔ اسے پہلے جیسا کر دیا گیا۔';

  @override
  String dashwRemoveTitle(String name) {
    return '⁨$name⁩ ہٹائیں؟';
  }

  @override
  String get dashwRemoveMessage =>
      'ویجٹ آپ کے تمام آلات پر \"آج\" سے ہٹ جاتا ہے۔ آپ چند سیکنڈ تک اسے واپس کر سکتے ہیں۔';

  @override
  String get dashwRemoveConfirm => 'ویجٹ ہٹائیں';

  @override
  String get dashwCancel => 'منسوخ کریں';

  @override
  String get dashwSave => 'محفوظ کریں';

  @override
  String get dashwAddConfirm => 'شامل کریں';

  @override
  String dashwConfigTitle(String name) {
    return 'ترتیبات: ⁨$name⁩';
  }

  @override
  String dashwConfigAddTitle(String name) {
    return '⁨$name⁩ شامل کریں';
  }

  @override
  String get dashwFieldTitle => 'عنوان';

  @override
  String get dashwOptional => 'اختیاری';

  @override
  String get dashwFieldSource => 'گنتی';

  @override
  String get dashwSourceOpen => 'کھلے کام (تاخیر شدہ اور آج مقررہ)';

  @override
  String get dashwSourceOverdue => 'تاخیر شدہ کام';

  @override
  String get dashwSourceDue => 'آج مقررہ';

  @override
  String get dashwSourceDone => 'آج مکمل';

  @override
  String get dashwFieldStyle => 'انداز';

  @override
  String get dashwStyleBar => 'پٹی';

  @override
  String get dashwStyleRing => 'دائرہ';

  @override
  String get dashwFieldDate => 'تاریخ';

  @override
  String get dashwDateHint => 'تاریخ چنیں';

  @override
  String get dashwFieldText => 'متن';

  @override
  String get dashwFieldUrl => 'ویب پتہ';

  @override
  String get dashwErrTitle => 'الٹی گنتی کا عنوان لکھیں۔';

  @override
  String dashwErrTitleLong(int max) {
    return 'عنوان زیادہ سے زیادہ $max حروف کا رکھیں۔';
  }

  @override
  String get dashwErrDate => 'وہ تاریخ چنیں جس تک گنتی کرنی ہے۔';

  @override
  String get dashwErrText => 'نوٹ کے لیے کچھ لکھیں۔';

  @override
  String dashwErrTextLong(int max) {
    return 'نوٹ زیادہ سے زیادہ $max حروف کا رکھیں۔';
  }

  @override
  String get dashwErrUrl => 'ایسا ویب پتہ لکھیں جو http یا https سے شروع ہو۔';

  @override
  String get dashwNumberOpen => 'کھلے کام';

  @override
  String get dashwNumberOverdue => 'تاخیر شدہ';

  @override
  String get dashwNumberDue => 'آج مقررہ';

  @override
  String get dashwNumberDone => 'آج مکمل';

  @override
  String dashwNumberSemantics(int count, String caption) {
    return '$count ⁨$caption⁩';
  }

  @override
  String get dashwProgressTitle => 'آج کی پیش رفت';

  @override
  String dashwProgressSummary(int done, int total) {
    return '$total میں سے $done مکمل';
  }

  @override
  String dashwProgressSemantics(int percent, String summary) {
    return '$percent فیصد۔ ⁨$summary⁩';
  }

  @override
  String get dashwProgressNone => 'آج کوئی کام مقررہ نہیں۔';

  @override
  String get dashwCountdownToday => 'آج';

  @override
  String dashwCountdownDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'دن باقی',
      one: 'دن باقی',
    );
    return '$_temp0';
  }

  @override
  String dashwCountdownPast(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'دن پہلے',
      one: 'دن پہلے',
    );
    return '$_temp0';
  }

  @override
  String get dashwCountdownUnset => 'ویجٹ کی ترتیبات میں تاریخ چنیں۔';

  @override
  String get dashwNoteEmpty => 'ویجٹ کی ترتیبات میں نوٹ لکھیں۔';

  @override
  String get dashwUrlOpen => 'لنک کھولیں';

  @override
  String get dashwUrlInvalid => 'یہ پتہ کھل نہیں سکتا۔ ویجٹ کی ترتیبات دیکھیں۔';

  @override
  String get dashwUrlFailed => 'لنک نہیں کھل سکا۔';

  @override
  String dashwFocusMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'منٹ توجہ',
      one: 'منٹ توجہ',
    );
    return '$_temp0';
  }

  @override
  String dashwFocusOfGoal(int goal) {
    return 'منٹ، $goal منٹ کے ہدف میں سے';
  }

  @override
  String get dashwKindSummary => 'آج ایک نظر میں';

  @override
  String get dashwKindSchedule => 'شیڈول';

  @override
  String get dashwKindFocusTimer => 'توجہ ٹائمر';

  @override
  String get dashwKindCalendar => 'مہینہ';

  @override
  String get dashwKindHabits => 'عادتیں';

  @override
  String get dashwKindProjects => 'پروجیکٹس';

  @override
  String get dashwKindMoney => 'اس مہینے کا پیسہ';

  @override
  String get dashwKindLevel => 'لیول اور XP';

  @override
  String get dashwDescSummary =>
      'دن کا ایک اہم عدد، اس کا پیش رفت دائرہ اور چند خاموش گنتیاں۔';

  @override
  String get dashwDescSchedule =>
      'آج کے وقت والے کام، منصوبہ بند بلاک اور توجہ کے سیشن، ابھی کی لکیر کے ساتھ۔';

  @override
  String get dashwDescFocusTimer => 'آج سے توجہ کا سیشن شروع یا روکیں۔';

  @override
  String get dashwDescCalendar =>
      'یہ مہینہ، ہر اس دن پر نشان کے ساتھ جس میں کچھ واجب ہے۔';

  @override
  String get dashwDescHabits =>
      'آج کی عادتیں، ہر ایک اپنے پچھلے سات دنوں کے ساتھ۔';

  @override
  String get dashwDescProjects =>
      'فعال پروجیکٹس اور ہر ایک کا کتنا حصہ مکمل ہے۔';

  @override
  String get dashwDescMoney =>
      'اس مہینے کی آمدنی، خرچ، خالص رقم اور استعمال شدہ بجٹ۔';

  @override
  String get dashwDescLevel =>
      'آپ کا لیول اور XP، چھوٹا اور خاموش۔ صرف تب دکھتا ہے جب آپ اسے شامل کریں۔';

  @override
  String get tdashLayoutLabel => 'آج کا ترتیب';

  @override
  String tdashLayoutButton(String name) {
    return 'ترتیب: ⁨$name⁩';
  }

  @override
  String get tdashLayoutSimple => 'سادہ';

  @override
  String get tdashLayoutBalanced => 'متوازن';

  @override
  String get tdashLayoutFull => 'مکمل ڈیش بورڈ';

  @override
  String get tdashLayoutCustom => 'اپنی مرضی کا';

  @override
  String get tdashLayoutSimpleBody =>
      'صرف کام: دن کا عدد، فوری اضافہ اور آپ کی فہرست۔';

  @override
  String get tdashLayoutBalancedBody =>
      'کام اور چند سائیڈ پینل: شیڈول، توجہ اور عادتیں۔';

  @override
  String get tdashLayoutFullBody => 'ہر پینل: پروجیکٹس، مہینہ، پیسہ اور مزید۔';

  @override
  String get tdashLayoutCustomBody => 'حسب ضرورت سے آپ کی اپنی ترتیب۔';

  @override
  String get tdashLayoutSettingsBody =>
      'آج کتنا دکھائے۔ کوئی پہلے سے طے شدہ ترتیب آزمانے سے آپ کی اپنی ترتیب محفوظ رہتی ہے۔';

  @override
  String tdashLayoutPresetNote(String name) {
    return '⁨$name⁩ ترتیب دکھائی جا رہی ہے۔ آپ کی اپنی ترتیب محفوظ ہے۔';
  }

  @override
  String get tdashLayoutBackToCustom => 'اپنی ترتیب پر واپس';

  @override
  String get tdashLayoutFailed => 'ترتیب محفوظ نہیں ہو سکی۔ کچھ نہیں بدلا۔';

  @override
  String tdashEditPresetNote(String name) {
    return 'آج ⁨$name⁩ ترتیب دکھا رہا ہے۔ یہاں ترتیب دینے سے آپ کی اپنی ترتیب بدلتی ہے، اور آج اسی پر آ جاتا ہے۔';
  }

  @override
  String tdashLeadLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'کام آج باقی',
      one: 'کام آج باقی',
    );
    return '$_temp0';
  }

  @override
  String get tdashLeadAllDone => 'آج کا ہر واجب کام ہو گیا';

  @override
  String get tdashLeadClear => 'آج کچھ واجب نہیں';

  @override
  String tdashLeadNext(DateTime time, String title) {
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return 'اگلا: $timeString، ⁨$title⁩';
  }

  @override
  String tdashLeadSemantics(int count, String caption) {
    return '$count ⁨$caption⁩';
  }

  @override
  String tdashRingLabel(int done, int total) {
    return 'آج $total میں سے $done مکمل';
  }

  @override
  String get tdashChipsLabel => 'آج کی گنتیاں';

  @override
  String tdashChipOverdue(int count) {
    return '$count تاخیر سے';
  }

  @override
  String tdashChipDone(int count) {
    return '$count مکمل';
  }

  @override
  String tdashChipFocus(int minutes) {
    return '$minutes منٹ توجہ';
  }

  @override
  String tdashChipPlanned(int count) {
    return '$count منصوبہ بند';
  }

  @override
  String get tdashLeadUnavailable => 'دن کے اعداد ابھی دستیاب نہیں۔';

  @override
  String get tdashPanelOpen => 'کھولیں';

  @override
  String tdashOpenNamed(String name) {
    return '⁨$name⁩ کھولیں';
  }

  @override
  String get tdashScheduleTitle => 'آج کا شیڈول';

  @override
  String get tdashScheduleEmpty => 'آج کسی مقررہ وقت پر کچھ منصوبہ بند نہیں۔';

  @override
  String get tdashSchedulePlan => 'دن کی منصوبہ بندی کریں';

  @override
  String tdashScheduleDueAt(DateTime time) {
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return '$timeString پر واجب';
  }

  @override
  String tdashScheduleNow(DateTime time) {
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return 'ابھی، $timeString';
  }

  @override
  String get tdashScheduleDoneWord => 'مکمل';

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
  String get tdashFocusTitle => 'توجہ';

  @override
  String get tdashHabitsEmpty => 'آج کوئی عادت واجب نہیں۔';

  @override
  String get tdashHabitsNone => 'عادت شامل کریں تاکہ یہ ہر روز یہاں دکھے۔';

  @override
  String tdashHabitsMore(int count) {
    return '+$count مزید';
  }

  @override
  String get tdashProjectsEmpty => 'کسی فعال پروجیکٹ میں کھلے کام نہیں۔';

  @override
  String tdashProjectLine(int done, int total) {
    return '$total میں سے $done';
  }

  @override
  String tdashProjectSemantics(String name, int done, int total, int percent) {
    return '⁨$name⁩: $total میں سے $done کام مکمل، $percent فیصد';
  }

  @override
  String get tdashMoneyIncome => 'آمدنی';

  @override
  String get tdashMoneySpent => 'خرچ';

  @override
  String get tdashMoneyNet => 'خالص';

  @override
  String tdashMoneyBudget(String spent, String budgeted, int percent) {
    return '⁨$budgeted⁩ کے بجٹ میں سے ⁨$spent⁩ خرچ، $percent% استعمال ہوا';
  }

  @override
  String get tdashMoneyNoBudget => 'اس مہینے کوئی بجٹ مقرر نہیں۔';

  @override
  String get tdashMoneyEmpty => 'اس مہینے ابھی کچھ درج نہیں۔';

  @override
  String tdashLevelSemantics(String level, String xp) {
    return '⁨$level⁩۔ ⁨$xp⁩';
  }

  @override
  String get tdashScheduleFocusStart => 'فوکس';

  @override
  String tdashScheduleFocusStartLabel(String title) {
    return '⁨$title⁩ پر فوکس شروع کریں';
  }

  @override
  String tdashScheduleFocusUntil(DateTime time) {
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return '$timeString تک فوکس';
  }

  @override
  String get tdashScheduleFocusPaused => 'فوکس رکا ہوا ہے';

  @override
  String tdashCalendarGridLabel(String day) {
    return 'اس مہینے کے دن۔ منتخب دن: ⁨$day⁩';
  }

  @override
  String get tdashCalendarOpenDay =>
      'منتخب دن کیلنڈر میں کھولتا ہے۔ تیر والی کلیدیں دوسرا دن چنتی ہیں۔';

  @override
  String get studentTitle => 'طالب علم موڈ';

  @override
  String get studentLink => 'طالب علم موڈ';

  @override
  String get studentPaletteCommand => 'طالب علم موڈ کھولیں';

  @override
  String get studentCancel => 'منسوخ کریں';

  @override
  String get studentSave => 'محفوظ کریں';

  @override
  String get studentSaving => 'محفوظ ہو رہا ہے';

  @override
  String get studentSaveFailed => 'وہ محفوظ نہیں ہو سکا۔ کچھ نہیں بدلا۔';

  @override
  String get studentOptional => 'اختیاری';

  @override
  String get studentNone => 'کوئی نہیں';

  @override
  String get studentSetupTitle => 'طالب علم موڈ ابھی ترتیب نہیں دیا گیا';

  @override
  String get studentSetupMessage =>
      'اسائنمنٹس، امتحانات اور پڑھائی کا وقت ایک جگہ رکھنے، اور اپنا GPA اور متوقع گریڈ دیکھنے کے لیے اپنے مضامین شامل کریں۔';

  @override
  String get studentSetupAction => 'اپنا پہلا مضمون شامل کریں';

  @override
  String get studentStudyLog => 'پڑھائی کا وقت درج کریں';

  @override
  String get studentAddSubject => 'مضمون شامل کریں';

  @override
  String get studentAddAssignment => 'اسائنمنٹ شامل کریں';

  @override
  String get studentAddExam => 'امتحان شامل کریں';

  @override
  String get studentGpaTitle => 'GPA';

  @override
  String get studentGpaCurrent => 'موجودہ GPA';

  @override
  String get studentGpaNone =>
      'ابھی کوئی گریڈ نہیں۔ اپنا GPA دیکھنے کے لیے کسی مضمون کا حتمی گریڈ لگائیں۔';

  @override
  String studentGpaSemantics(String gpa, String max) {
    return 'موجودہ GPA ⁨$max⁩ میں سے ⁨$gpa⁩';
  }

  @override
  String get studentGpaProjected => 'متوقع GPA';

  @override
  String get studentCreditsCompleted => 'مکمل کیے گئے کریڈٹ';

  @override
  String get studentNextExam => 'اگلا امتحان';

  @override
  String get studentExamToday => 'آج';

  @override
  String studentExamInDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days دن میں',
      one: '1 دن میں',
    );
    return '$_temp0';
  }

  @override
  String studentExamDaysAgo(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days دن پہلے',
      one: '1 دن پہلے',
    );
    return '$_temp0';
  }

  @override
  String get studentTrendTitle => 'سمسٹر کے مطابق GPA';

  @override
  String get studentTrendEmpty =>
      'اپنے GPA کی حرکت دیکھنے کے لیے مضامین کو سمسٹر اور حتمی گریڈ دیں۔';

  @override
  String studentTrendValue(String semester, String cumulative) {
    return '⁨$semester⁩ (مجموعی ⁨$cumulative⁩)';
  }

  @override
  String get studentSubjectsTitle => 'مضامین';

  @override
  String get studentShowArchived => 'آرکائیو شدہ دکھائیں';

  @override
  String get studentSubjectsEmpty => 'دکھانے کے لیے کوئی مضمون نہیں۔';

  @override
  String studentCreditsLine(String credits) {
    return '⁨$credits⁩ کریڈٹ';
  }

  @override
  String get studentArchivedNote => 'آرکائیو شدہ';

  @override
  String studentGradeSemantics(String letter, String percent) {
    return 'گریڈ ⁨$letter⁩، ⁨$percent⁩';
  }

  @override
  String studentUpcomingCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count آنے والی اسائنمنٹس',
      one: '1 آنے والی اسائنمنٹ',
    );
    return '$_temp0';
  }

  @override
  String get studentNoOverdue => 'کوئی تاخیر شدہ چیز نہیں';

  @override
  String studentOverdueCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count تاخیر شدہ',
      one: '1 تاخیر شدہ',
    );
    return '$_temp0';
  }

  @override
  String studentStudiedTotal(String time) {
    return '⁨$time⁩ پڑھائی کی';
  }

  @override
  String get studentEdit => 'ترمیم';

  @override
  String get studentArchive => 'آرکائیو کریں';

  @override
  String get studentUnarchive => 'دوبارہ دکھائیں';

  @override
  String get studentDelete => 'حذف کریں';

  @override
  String get studentAssignmentsTitle => 'اسائنمنٹس';

  @override
  String get studentFilterAll => 'سب';

  @override
  String get studentFilterOverdue => 'تاخیر شدہ';

  @override
  String get studentFilterUpcoming => 'آنے والی';

  @override
  String studentFilterLabel(String name, int count) {
    return '⁨$name⁩ $count';
  }

  @override
  String get studentAllSubjects => 'تمام مضامین';

  @override
  String get studentFieldSubject => 'مضمون';

  @override
  String get studentAssignmentsEmpty =>
      'ابھی کوئی اسائنمنٹ نہیں۔ یہ دیکھنے کے لیے کہ کیا مقررہ ہے، پہلی شامل کریں۔';

  @override
  String get studentAssignmentsNone =>
      'کوئی اسائنمنٹ اس فلٹر سے میل نہیں کھاتی۔';

  @override
  String get studentUnknownSubject => 'نامعلوم مضمون';

  @override
  String studentDueOn(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'مقررہ تاریخ $dateString';
  }

  @override
  String studentScoreOf(String percent) {
    return 'اسکور ⁨$percent⁩';
  }

  @override
  String studentWeightOf(String percent) {
    return 'وزن ⁨$percent⁩';
  }

  @override
  String get studentCreateTask => 'کام بنائیں';

  @override
  String get studentOpenTask => 'کام کھولیں';

  @override
  String get studentStandingDone => 'مکمل';

  @override
  String studentDaysOverdue(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days دن تاخیر',
      one: '1 دن تاخیر',
    );
    return '$_temp0';
  }

  @override
  String get studentDueToday => 'آج مقررہ ہے';

  @override
  String studentDaysLeft(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days دن باقی',
      one: '1 دن باقی',
    );
    return '$_temp0';
  }

  @override
  String get studentNoDueDate => 'مقررہ تاریخ نہیں';

  @override
  String get studentExamsTitle => 'امتحانات';

  @override
  String get studentExamsEmpty =>
      'ابھی کوئی امتحان نہیں۔ اس کی الٹی گنتی کے لیے ایک شامل کریں۔';

  @override
  String studentExamLine(String subject, String title) {
    return '⁨$subject⁩: ⁨$title⁩';
  }

  @override
  String get studentStudyTitle => 'پڑھائی کا وقت';

  @override
  String get studentStudyEmpty =>
      'ابھی پڑھائی کا کوئی وقت درج نہیں۔ ہیٹ میپ شروع کرنے کے لیے ایک سیشن درج کریں۔';

  @override
  String studentHeatmapSemantics(int weeks, String time) {
    return 'پچھلے $weeks ہفتوں کا پڑھائی کا ہیٹ میپ، کل ⁨$time⁩';
  }

  @override
  String studentMinutesShort(int minutes) {
    return '$minutes منٹ';
  }

  @override
  String studentHoursShort(int hours) {
    return '$hours گھنٹے';
  }

  @override
  String studentHoursMinutesShort(int hours, int minutes) {
    return '$hours گھنٹے $minutes منٹ';
  }

  @override
  String get studentTypeHomework => 'ہوم ورک';

  @override
  String get studentTypeQuiz => 'کوئز';

  @override
  String get studentTypeExam => 'امتحان';

  @override
  String get studentTypeProject => 'منصوبہ';

  @override
  String get studentTypeLab => 'لیب';

  @override
  String get studentSubjectNewTitle => 'نیا مضمون';

  @override
  String get studentSubjectEditTitle => 'مضمون میں ترمیم';

  @override
  String get studentAssignmentNewTitle => 'نئی اسائنمنٹ';

  @override
  String get studentAssignmentEditTitle => 'اسائنمنٹ میں ترمیم';

  @override
  String get studentExamNewTitle => 'نیا امتحان';

  @override
  String get studentExamEditTitle => 'امتحان میں ترمیم';

  @override
  String get studentFieldName => 'نام';

  @override
  String get studentFieldTeacher => 'استاد';

  @override
  String get studentFieldCredits => 'کریڈٹ';

  @override
  String get studentFieldSemester => 'سمسٹر';

  @override
  String get studentFieldGrade => 'حتمی گریڈ';

  @override
  String get studentFieldTarget => 'ہدف کا گریڈ';

  @override
  String get studentNoGrade => 'گریڈ نہیں لگا';

  @override
  String get studentFieldTitle => 'عنوان';

  @override
  String get studentFieldType => 'قسم';

  @override
  String get studentFieldDue => 'مقررہ تاریخ';

  @override
  String get studentFieldWeight => 'وزن، کورس کا فیصد';

  @override
  String get studentFieldScore => 'اسکور، فیصد';

  @override
  String get studentFieldExamDate => 'امتحان کی تاریخ';

  @override
  String get studentFieldMinutes => 'پڑھائی کے منٹ';

  @override
  String get studentFieldStudyDate => 'تاریخ';

  @override
  String get studentDateHint => 'تاریخ چنیں';

  @override
  String get studentNoSubjects => 'پہلے مضمون شامل کریں۔';

  @override
  String get studentChooseSubject => 'مضمون چنیں';

  @override
  String get studentErrNameRequired => 'مضمون کا نام لکھیں۔';

  @override
  String studentErrNameLong(int max) {
    return 'زیادہ سے زیادہ $max حروف رکھیں۔';
  }

  @override
  String get studentErrCredits =>
      'کریڈٹ ایسے عدد کی صورت میں لکھیں جس میں زیادہ سے زیادہ ایک اعشاریہ ہو، جیسے 3 یا 3.5۔';

  @override
  String get studentErrSubject => 'مضمون چنیں۔';

  @override
  String get studentErrTitleRequired => 'اسائنمنٹ کا عنوان لکھیں۔';

  @override
  String get studentErrWeight => '0 سے 100 تک وزن لکھیں۔';

  @override
  String get studentErrGrade => 'اسکور عدد کی صورت میں لکھیں، جیسے 87 یا 87.5۔';

  @override
  String get studentErrExamDate => 'امتحان کی تاریخ چنیں۔';

  @override
  String get studentErrMinutes => '1 سے 1440 تک پورے منٹ لکھیں۔';

  @override
  String get studentErrStudyDate => 'وہ تاریخ چنیں جس دن آپ نے پڑھائی کی۔';

  @override
  String get studentWriteFailed =>
      'وہ تبدیلی محفوظ نہیں ہو سکی۔ اسے پہلے جیسا کر دیا گیا۔';

  @override
  String studentAssignmentDeleted(String title) {
    return '\"⁨$title⁩\" حذف ہو گئی۔';
  }

  @override
  String studentExamDeleted(String name) {
    return 'امتحان \"⁨$name⁩\" حذف ہو گیا۔';
  }

  @override
  String studentSubjectArchived(String name) {
    return '\"⁨$name⁩\" آرکائیو ہو گیا۔';
  }

  @override
  String studentSubjectUnarchived(String name) {
    return '\"⁨$name⁩\" واپس آ گیا۔';
  }

  @override
  String studentSubjectDeleteTitle(String name) {
    return '⁨$name⁩ حذف کریں؟';
  }

  @override
  String get studentSubjectDeleteMessage =>
      'جس مضمون میں کوئی اسائنمنٹ، امتحان یا پڑھائی کا وقت نہ ہو وہ حذف ہو جاتا ہے۔ اگر ان میں سے کچھ ہو تو آپ کو اس کی بجائے آرکائیو کرنے کی پیشکش ہوگی۔';

  @override
  String get studentSubjectDeleteConfirm => 'مضمون حذف کریں';

  @override
  String studentSubjectBlockedTitle(String name) {
    return '⁨$name⁩ میں کام ہے';
  }

  @override
  String get studentSubjectBlockedMessage =>
      'اسائنمنٹس، امتحانات یا پڑھائی کا وقت اس مضمون سے تعلق رکھتے ہیں، اس لیے یہ حذف نہیں ہو سکتا۔ اسے چھپانے اور اس کا ریکارڈ رکھنے کے لیے آرکائیو کریں۔';

  @override
  String studentSubjectDeleted(String name) {
    return '\"⁨$name⁩\" حذف ہو گیا۔';
  }

  @override
  String studentStudyLogged(int minutes, String subject) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '⁨$subject⁩ کے لیے $minutes منٹ درج ہوئے۔',
      one: '⁨$subject⁩ کے لیے 1 منٹ درج ہوا۔',
    );
    return '$_temp0';
  }

  @override
  String get fsoundTitle => 'توجہ کی آواز';

  @override
  String get fsoundSubtitle => 'گہری توجہ کے لیے ماحول کی آواز۔';

  @override
  String get fsoundLink => 'آواز';

  @override
  String get fsoundPaletteCommand => 'توجہ کی آواز کھولیں';

  @override
  String get fsoundUnavailableTitle => 'اس بلڈ پر آواز دستیاب نہیں';

  @override
  String get fsoundUnavailableBody =>
      'آپ پھر بھی یہاں اپنی آوازیں چن سکتے ہیں اور وہ یاد رکھی جاتی ہیں۔ آپ کا توجہ کا ٹائمر معمول کے مطابق چلتا ہے۔';

  @override
  String get fsoundProblemTitle => 'آواز چل نہیں سکی';

  @override
  String get fsoundProblemBody =>
      'آپ کا توجہ کا ٹائمر متاثر نہیں ہوا۔ دوبارہ کوشش کریں، یا کوئی اور آواز چنیں۔';

  @override
  String get fsoundDismiss => 'ہٹائیں';

  @override
  String get fsoundNowPlaying => 'آواز';

  @override
  String get fsoundNothing => 'کچھ منتخب نہیں';

  @override
  String fsoundMix(String first, String second) {
    return '⁨$first⁩ اور ⁨$second⁩';
  }

  @override
  String get fsoundPlay => 'چلائیں';

  @override
  String get fsoundStop => 'روکیں';

  @override
  String get fsoundPlayNothing => 'پہلے کوئی آواز چنیں۔';

  @override
  String get fsoundPlayUnavailable => 'اس بلڈ پر آواز دستیاب نہیں۔';

  @override
  String fsoundTimerLeft(String time) {
    return 'نیند کے ٹائمر پر ⁨$time⁩ باقی';
  }

  @override
  String get fsoundTimerEnded => 'نیند کے ٹائمر نے آواز بند کر دی۔';

  @override
  String get fsoundVolumeAmbient => 'ماحول کی آواز کا والیوم';

  @override
  String get fsoundVolumeBinaural => 'بائی نورل کا والیوم';

  @override
  String fsoundVolumeValue(int percent) {
    return '$percent فیصد';
  }

  @override
  String get fsoundAmbientTitle => 'ماحول کی آوازیں';

  @override
  String get fsoundAmbientHint =>
      'توجہ کے لیے کوئی آواز چنیں۔ بند کرنے کے لیے اسے دوبارہ چنیں۔';

  @override
  String get fsoundRain => 'بارش';

  @override
  String get fsoundCafe => 'کیفے';

  @override
  String get fsoundForest => 'جنگل';

  @override
  String get fsoundBrown => 'براؤن نوائز';

  @override
  String get fsoundWhite => 'وائٹ نوائز';

  @override
  String get fsoundOcean => 'سمندر';

  @override
  String get fsoundBinauralTitle => 'بائی نورل توجہ (اختیاری)';

  @override
  String get fsoundBinauralIntro =>
      'دو قدرے مختلف آوازیں، ہر کان میں ایک۔ اختیاری، اور طبی علاج نہیں۔';

  @override
  String get fsoundHeadphones =>
      'اسٹیریو ہیڈ فون استعمال کریں۔ بائی نورل آوازیں اسپیکر سے کام نہیں کرتیں۔';

  @override
  String get fsoundBinauralOff => 'بند';

  @override
  String get fsoundPresetDeepFocus => 'گہری توجہ';

  @override
  String get fsoundPresetFlowState => 'بہاؤ کی کیفیت';

  @override
  String get fsoundPresetCalmFocus => 'پرسکون توجہ';

  @override
  String get fsoundPresetDeepRelax => 'گہرا آرام';

  @override
  String get fsoundPresetDeepSleep => 'گہری نیند';

  @override
  String get fsoundNoteDeepFocus => 'بیٹا لہریں، 14 Hz۔ سرگرم سوچ۔';

  @override
  String get fsoundNoteFlowState => 'گاما لہریں، 40 Hz۔ بہترین کارکردگی۔';

  @override
  String get fsoundNoteCalmFocus => 'الفا لہریں، 8 Hz۔ پرسکون توجہ۔';

  @override
  String get fsoundNoteDeepRelax => 'تھیٹا لہریں، 5 Hz۔ مراقبہ۔';

  @override
  String get fsoundNoteDeepSleep => 'ڈیلٹا لہریں، 2 Hz۔ نیند۔';

  @override
  String fsoundPresetLabel(String name, String note) {
    return '⁨$name⁩۔ ⁨$note⁩';
  }

  @override
  String get fsoundTimerTitle => 'نیند کا ٹائمر اور ڈیفالٹ';

  @override
  String get fsoundTimerLabel => 'اتنی دیر بعد آواز بند کریں';

  @override
  String get fsoundTimerOff => 'بند';

  @override
  String fsoundTimerMinutes(int minutes) {
    return '$minutes منٹ';
  }

  @override
  String get fsoundSaveDefault => 'میرے ڈیفالٹ کے طور پر محفوظ کریں';

  @override
  String get fsoundUseDefault => 'میرا ڈیفالٹ استعمال کریں';

  @override
  String get fsoundNoDefault => 'پہلے ڈیفالٹ محفوظ کریں۔';

  @override
  String get cateditRowTitle => 'زمرے';

  @override
  String get cateditRowBody =>
      'اپنے کاموں کے زمروں کا نام بدلیں یا انہیں ضم کریں';

  @override
  String get cateditKeywords =>
      'زمرے زمرہ لیبل نام بدلیں ضم ترجیحات حالتیں categories category labels rename merge priorities statuses';

  @override
  String get cateditTitle => 'زمرے';

  @override
  String get cateditBack => 'ترتیبات پر واپس';

  @override
  String get cateditListTitle => 'استعمال میں زمرے';

  @override
  String get cateditListBody =>
      'زمرہ کام پر لگا ہوا لیبل ہے۔ یہاں کسی کا نام بدلیں یا اسے ضم کریں تو وہ ہر کام بدل جاتا ہے جس پر وہ ہے۔';

  @override
  String get cateditEmpty =>
      'ابھی کسی کام کا زمرہ نہیں۔ فوری اندراج میں کسی کام کے ساتھ #work لکھیں تو وہ یہاں نظر آئے گا۔';

  @override
  String cateditUsage(int total, int open) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total کام',
      one: '1 کام',
    );
    return '$_temp0، $open کھلے';
  }

  @override
  String get cateditRename => 'نام بدلیں';

  @override
  String get cateditRemove => 'ہٹائیں';

  @override
  String get cateditCancel => 'منسوخ کریں';

  @override
  String get cateditSave => 'محفوظ کریں';

  @override
  String get cateditNameLabel => 'نام';

  @override
  String cateditRenameTitle(String name) {
    return '⁨$name⁩ کا نام بدلیں';
  }

  @override
  String cateditRenameCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کام بدلتے ہیں۔',
      one: '1 کام بدلتا ہے۔',
    );
    return '$_temp0';
  }

  @override
  String cateditMergeNote(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کاموں',
      one: '1 کام',
    );
    return '⁨$name⁩ پہلے سے $_temp0 کے ساتھ موجود ہے۔ یہ کام اس میں شامل ہو جائیں گے۔';
  }

  @override
  String get cateditErrorRequired => 'زمرے کا نام لکھیں۔';

  @override
  String cateditErrorTooLong(int max) {
    return 'زیادہ سے زیادہ $max حروف رکھیں۔';
  }

  @override
  String cateditRemoveTitle(String name) {
    return '⁨$name⁩ ہٹائیں؟';
  }

  @override
  String cateditRemoveMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کاموں کا یہ زمرہ ہے۔',
      one: '1 کام کا یہ زمرہ ہے۔',
    );
    return '$_temp0 کام رہتے ہیں؛ صرف زمرہ بدلتا ہے۔';
  }

  @override
  String get cateditMoveTo => 'ان کاموں کو منتقل کریں';

  @override
  String get cateditNoCategory => 'کوئی زمرہ نہیں';

  @override
  String get cateditNoCategoryNote =>
      'جن کاموں کا کوئی زمرہ اور کوئی منصوبہ نہ ہو وہ ان باکس میں واپس چلے جاتے ہیں۔';

  @override
  String get cateditRemoveConfirm => 'زمرہ ہٹائیں';

  @override
  String get cateditMergeConfirm => 'کام منتقل کریں';

  @override
  String cateditRenamed(String from, String to, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کاموں پر ⁨$from⁩ کا نام بدل کر ⁨$to⁩ کر دیا گیا۔',
      one: '1 کام پر ⁨$from⁩ کا نام بدل کر ⁨$to⁩ کر دیا گیا۔',
    );
    return '$_temp0';
  }

  @override
  String cateditRemoved(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کاموں سے ⁨$name⁩ ہٹا دیا گیا۔',
      one: '1 کام سے ⁨$name⁩ ہٹا دیا گیا۔',
    );
    return '$_temp0';
  }

  @override
  String cateditMerged(String from, String to, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کام ⁨$from⁩ سے ⁨$to⁩ میں منتقل ہو گئے۔',
      one: '1 کام ⁨$from⁩ سے ⁨$to⁩ میں منتقل ہو گیا۔',
    );
    return '$_temp0';
  }

  @override
  String get cateditWriteFailed =>
      'وہ تبدیلی محفوظ نہیں ہو سکی۔ کچھ نہیں بدلا۔';

  @override
  String get cateditFixedTitle => 'ترجیحات اور حالتیں';

  @override
  String get cateditFixedBody =>
      'یہ پہلے سے بنی ہوئی ہیں اور ہر کام کے لیے ایک جیسی۔';

  @override
  String get cateditPriorities => 'ترجیحات';

  @override
  String get cateditStatuses => 'حالتیں';

  @override
  String get cateditFixedNote =>
      'حسب ضرورت حالتیں اور ترجیحات کا نام بدلنا اس ورژن کا حصہ نہیں۔';

  @override
  String get blockerTitle => 'توجہ بھٹکانے والی چیزوں کا بلاکر';

  @override
  String get blockerSubtitle =>
      'توجہ کے سیشن کے دوران چنی ہوئی ایپس اور سائٹس کو راستے سے ہٹا رکھیں۔';

  @override
  String get blockerLink => 'توجہ بھٹکانے والی چیزوں کا بلاکر';

  @override
  String get blockerCapTitle => 'یہ بلڈ کیا بلاک کر سکتا ہے';

  @override
  String get blockerCapNone =>
      'کچھ نہیں۔ یہ بلڈ ایپس یا ویب سائٹس بلاک نہیں کر سکتا۔';

  @override
  String get blockerCapNoneBody =>
      'آپ کی فہرست محفوظ رہتی ہے، اور نیچے والا فوکس لاک کام کرتا رہتا ہے۔ Android پر ایپ بلاکنگ آن کی جا سکتی ہے؛ اس آلے پر کچھ بلاک نہیں ہو سکتا۔';

  @override
  String get blockerCapAppsOnly =>
      'آپ کی چنی ہوئی ایپس، جب فوکس سیشن چل رہا ہو۔ ویب سائٹس بلاک نہیں ہو سکتیں۔';

  @override
  String get blockerCapSitesOnly =>
      'اس آلے کی ویب سائٹس۔ ایپس بلاک نہیں ہو سکتیں۔';

  @override
  String get blockerCapBoth => 'اس آلے کی ایپس اور ویب سائٹس۔';

  @override
  String get blockerPermTitle => 'اجازتیں درکار ہیں';

  @override
  String get blockerPermBody =>
      'جب تک سسٹم کی ترتیبات میں یہ اجازتیں نہ دی جائیں بلاک کرنا شروع نہیں ہو سکتا۔';

  @override
  String get blockerPermUsageAccess => 'استعمال تک رسائی';

  @override
  String get blockerPermUsageAccessWhy =>
      'TaskFlow کو دیکھنے دیتا ہے کہ کون سی ایپ کھلی ہے۔';

  @override
  String get blockerPermAccessibility => 'ایکسیسبلٹی';

  @override
  String get blockerPermAccessibilityWhy =>
      'TaskFlow کو ایپ کھلتے ہی اسے پہچاننے دیتا ہے۔';

  @override
  String get blockerPermDrawOverApps => 'دوسری ایپس کے اوپر دکھانا';

  @override
  String get blockerPermDrawOverAppsWhy =>
      'TaskFlow کو بلاک شدہ ایپ پر ایک نوٹس اور واپسی کا بٹن دکھانے دیتا ہے۔';

  @override
  String blockerPermOpen(String name) {
    return '⁨$name⁩ کی ترتیبات کھولیں';
  }

  @override
  String blockerPermOpenFailed(String name) {
    return 'ترتیبات کا صفحہ نہیں کھل سکا۔ سسٹم کی ترتیبات کھولیں اور ⁨$name⁩ تلاش کریں۔';
  }

  @override
  String get blockerPermRecheck => 'دوبارہ جانچیں';

  @override
  String get blockerStatusTitle => 'حالت';

  @override
  String get blockerSwitchLabel => 'توجہ کے سیشن کے دوران بلاک کریں';

  @override
  String get blockerSwitchUnavailable => 'اس بلڈ میں بلاک کرنا دستیاب نہیں۔';

  @override
  String get blockerStatusUnavailable =>
      'بلاک نہیں کر رہا۔ یہ بلڈ بلاک نہیں کر سکتا۔';

  @override
  String get blockerStatusOff => 'بند۔';

  @override
  String get blockerStatusWaiting =>
      'چالو۔ بلاک کرنا آپ کے اگلے توجہ کے سیشن کے ساتھ شروع ہوگا۔';

  @override
  String get blockerStatusNoItems =>
      'چالو، مگر فہرست میں بلاک کرنے کو ابھی کچھ نہیں۔';

  @override
  String get blockerStatusNeedsPermission =>
      'چالو، مگر کسی اجازت کے انتظار میں۔';

  @override
  String get blockerStatusBlocking => 'اب بلاک کر رہا ہے۔';

  @override
  String blockerStatusPaused(String time) {
    return '⁨$time⁩ تک رکا ہوا۔';
  }

  @override
  String get blockerStatusOnce => 'اگلی بلاک شدہ چیز کو گزرنے دیا جائے گا۔';

  @override
  String get blockerSessionRunning => 'توجہ کا سیشن چل رہا ہے۔';

  @override
  String get blockerSessionNone => 'کوئی توجہ کا سیشن نہیں چل رہا۔';

  @override
  String get blockerStrictLabel => 'سخت موڈ';

  @override
  String get blockerStrictHelp =>
      'سیشن کے دوران فہرست بدلی نہیں جا سکتی اور بلاک کرنا روکا نہیں جا سکتا۔ یہ صرف اسی اسکرین کو مقفل کرتا ہے۔ یہ آپ کو ایپ بند کرنے یا سسٹم کی ترتیبات بدلنے سے نہیں روکتا۔';

  @override
  String get blockerStrictUnavailable =>
      'سخت موڈ کو بلاک کرنا چاہیے، جو یہ بلڈ نہیں کر سکتا۔';

  @override
  String get blockerStrictLocked =>
      'سخت موڈ چالو ہے۔ سیشن ختم ہونے تک فہرست مقفل ہے۔';

  @override
  String get blockerStrictOffLocked =>
      'سیشن کے دوران سخت موڈ بند نہیں ہو سکتا۔';

  @override
  String get blockerLockTitle => 'توجہ کا لاک';

  @override
  String get blockerLockBody =>
      'چلتے ہوئے توجہ کے سیشن سے واپس جا کر یا ونڈو بند کر کے نکلنے پر پہلے پوچھا جاتا ہے۔ یہ ہر بلڈ پر کام کرتا ہے۔';

  @override
  String get blockerLockToggle => 'توجہ کے سیشن سے نکلنے سے پہلے پوچھیں';

  @override
  String get blockerLockDialogTitle => 'اپنا توجہ کا سیشن چھوڑیں؟';

  @override
  String get blockerLockDialogBody =>
      'سیشن ابھی چل رہا ہے۔ ابھی نکلنے سے آپ کی توجہ ٹوٹ جاتی ہے۔';

  @override
  String get blockerLockStay => 'رکیں';

  @override
  String get blockerLockLeave => 'پھر بھی چھوڑیں';

  @override
  String get blockerListTitle => 'بلاک کی فہرست';

  @override
  String get blockerListIntro =>
      'توجہ کے سیشن کے دوران دور رکھنے کی ایپس اور سائٹس۔ اجازت والی چیز کو گزرنے دیا جاتا ہے چاہے بلاک کی کوئی چیز اس سے میل کھائے۔';

  @override
  String get blockerKindApp => 'ایپ';

  @override
  String get blockerKindSite => 'ویب سائٹ';

  @override
  String get blockerModeBlock => 'بلاک کریں';

  @override
  String get blockerModeAllow => 'اجازت دیں';

  @override
  String get blockerAddLabel => 'ایپ یا ویب سائٹ';

  @override
  String get blockerAddHintApp => 'پروگرام یا پیکج کا نام، جیسے chrome';

  @override
  String get blockerAddHintSite => 'کوئی سائٹ، جیسے youtube.com';

  @override
  String get blockerAddButton => 'شامل کریں';

  @override
  String get blockerAddEmpty => 'پہلے کوئی ایپ یا سائٹ لکھیں۔';

  @override
  String get blockerAddInvalid => 'یہ درست ایپ کا نام یا سائٹ نہیں۔';

  @override
  String get blockerAddDuplicate => 'یہ چیز فہرست میں پہلے سے ہے۔';

  @override
  String get blockerListEmpty =>
      'ابھی فہرست میں کچھ نہیں۔ اوپر کوئی ایپ یا سائٹ شامل کریں۔';

  @override
  String get blockerListAppsHeading => 'ایپس';

  @override
  String get blockerListSitesHeading => 'ویب سائٹس';

  @override
  String blockerItemAllowed(String pattern) {
    return '⁨$pattern⁩ (اجازت شدہ)';
  }

  @override
  String blockerItemRemove(String pattern) {
    return '⁨$pattern⁩ ہٹائیں';
  }

  @override
  String get blockerOverrideTitle => 'کچھ گزرنے دیں';

  @override
  String get blockerOverrideBody =>
      'تھوڑی دیر کے لیے بلاک کرنا روکیں، یا ایک بلاک شدہ چیز کو گزرنے دیں۔ ہر استعمال درج ہوتا ہے۔';

  @override
  String get blockerOverride5 => '5 منٹ روکیں';

  @override
  String get blockerOverride15 => '15 منٹ روکیں';

  @override
  String get blockerOverrideOnce => 'ایک بار اجازت دیں';

  @override
  String get blockerOverrideNeedsBlocking =>
      'صرف تب دستیاب جب توجہ کے سیشن میں بلاک کیا جا رہا ہو۔';

  @override
  String get blockerOverrideStrict => 'سخت موڈ میں دستیاب نہیں۔';

  @override
  String get blockerLogTitle => 'رعایت کا ریکارڈ';

  @override
  String get blockerLogEmpty => 'ابھی کوئی رعایت نہیں۔';

  @override
  String blockerLogLine(String when, String choice) {
    return '⁨$when⁩: ⁨$choice⁩';
  }

  @override
  String get blockerChoice5 => '5 منٹ روکا';

  @override
  String get blockerChoice15 => '15 منٹ روکا';

  @override
  String get blockerChoiceOnce => 'ایک بار کھولا';

  @override
  String get blockerSaveFailed => 'وہ تبدیلی محفوظ نہیں ہو سکی۔ کچھ نہیں بدلا۔';

  @override
  String get blockerStartFailed =>
      'بلاک کرنا شروع نہیں ہو سکا۔ آپ کا توجہ کا سیشن متاثر نہیں ہوا۔';

  @override
  String get blockerDismiss => 'ہٹائیں';

  @override
  String get voiceMic => 'بولیں';

  @override
  String get voiceTitle => 'آواز سے اندراج';

  @override
  String get voiceIdleBody =>
      'اپنا کام بول کر بتائیں۔ آپ کو متن نظر آئے گا اور استعمال سے پہلے اسے بدل سکیں گے۔';

  @override
  String get voiceStart => 'شروع کریں';

  @override
  String get voiceAskingTitle => 'مائیکروفون کی اجازت کا انتظار';

  @override
  String get voiceAskingBody =>
      'اپنے سسٹم کے سوال کا جواب دیں۔ جب تک آپ اجازت نہ دیں کچھ ریکارڈ نہیں ہوتا۔';

  @override
  String get voiceListening => 'سن رہا ہے';

  @override
  String get voiceLevelLabel => 'ان پٹ کی سطح';

  @override
  String voiceElapsed(String time) {
    return 'اب تک ⁨$time⁩';
  }

  @override
  String get voiceHeardSoFar => 'اب تک جو سنا';

  @override
  String get voiceStop => 'روکیں';

  @override
  String get voiceCancel => 'منسوخ کریں';

  @override
  String get voiceTranscribing => 'لکھ رہا ہے';

  @override
  String get voiceProgressLabel => 'پیش رفت';

  @override
  String get voiceReviewTitle => 'متن دیکھیں';

  @override
  String get voiceReviewLabel => 'آپ نے کیا کہا';

  @override
  String get voiceReviewHint =>
      'جو غلط ہو اسے بدلیں۔ جب تک آپ کام شامل نہ کریں کچھ محفوظ نہیں ہوتا۔';

  @override
  String voiceParsed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count تفصیلات ملیں۔ متن استعمال کرنے پر یہ چپس کی صورت میں نظر آئیں گی۔',
      one: '1 تفصیل ملی۔ متن استعمال کرنے پر یہ چپ کی صورت میں نظر آئے گی۔',
    );
    return '$_temp0';
  }

  @override
  String get voiceUse => 'یہ متن استعمال کریں';

  @override
  String get voiceUseBlank => 'پہلے کچھ لکھیں یا بولیں۔';

  @override
  String get voiceDiscard => 'رد کریں';

  @override
  String get voiceAgain => 'دوبارہ بولیں';

  @override
  String get voiceNoSpeechTitle => 'کچھ سنائی نہیں دیا';

  @override
  String get voiceNoSpeechBody =>
      'کوئی آواز پکڑی نہیں گئی۔ مائیکروفون دیکھیں اور دوبارہ کوشش کریں۔';

  @override
  String get voiceTryAgain => 'دوبارہ کوشش کریں';

  @override
  String get voiceTypeInstead => 'اس کی بجائے لکھیں';

  @override
  String get voiceDeniedTitle => 'مائیکروفون بند ہے';

  @override
  String get voiceDeniedBody =>
      'مائیکروفون کی اجازت کے بغیر TaskFlow آپ کو سن نہیں سکتا۔';

  @override
  String get voiceDeniedBlockedBody =>
      'مائیکروفون کی رسائی ہمیشہ کے لیے مسترد کر دی گئی۔ اسے سسٹم کی ترتیبات میں چالو کریں، پھر دوبارہ کوشش کریں۔';

  @override
  String get voiceOpenSettings => 'سسٹم کی ترتیبات کھولیں';

  @override
  String get voiceAskAgain => 'دوبارہ پوچھیں';

  @override
  String get voiceOpenSettingsFailed =>
      'ترتیبات کا صفحہ نہیں کھل سکا۔ سسٹم کی ترتیبات کھولیں اور TaskFlow کے لیے مائیکروفون کی اجازت دیں۔';

  @override
  String get voiceUnavailableTitle => 'آواز سے اندراج دستیاب نہیں';

  @override
  String get voiceUnavailableNotInBuild =>
      'TaskFlow کے اس بلڈ میں آواز پہچاننے کی سہولت نہیں۔ لکھنا معمول کے مطابق چلتا ہے۔';

  @override
  String get voiceUnavailableNoRecognizer =>
      'اس آلے پر آواز پہچاننے کے لیے کچھ نہیں۔ لکھنا معمول کے مطابق چلتا ہے۔';

  @override
  String get voiceUnavailableNoMic =>
      'اس آلے میں مائیکروفون نہیں۔ لکھنا معمول کے مطابق چلتا ہے۔';

  @override
  String get voiceUnavailableFailed =>
      'آواز پہچاننا کام کرنا چھوڑ گیا۔ لکھنا معمول کے مطابق چلتا ہے۔';

  @override
  String get printSection => 'پرنٹ اور شیئر';

  @override
  String get printIntro =>
      'پرنٹ کرنے یا بھیجنے کی دستاویزات۔ یہ اس آلے پر، اس وقت ایپ میں موجود چیزوں سے بنتی ہیں۔';

  @override
  String get printFontNote =>
      'PDF فائلوں میں لاطینی، عربی اور اردو متن بنتا ہے۔ چینی، جاپانی، کوریائی اور دوسری تحریریں PDF میں ? کی صورت میں نظر آتی ہیں۔ اسٹینڈ اپ کے متن میں ہر حرف رہتا ہے۔';

  @override
  String get printTasksTitle => 'کاموں کی فہرست (PDF)';

  @override
  String get printTasksBody =>
      'ہر کھلا کام، منصوبے کے مطابق گروپ کیا ہوا، مقررہ تاریخوں کے ساتھ۔';

  @override
  String get printWeekTitle => 'ہفتہ وار پرنٹ پلانر (PDF)';

  @override
  String get printWeekBody =>
      'یہ ہفتہ، پیر سے شروع: دن اور وقت کے مطابق کام، اور آپ کی عادات کے لیے ایک پٹی۔ آڑا پرنٹ ہوتا ہے۔';

  @override
  String get printDashboardTitle => 'ڈیش بورڈ (PDF)';

  @override
  String get printDashboardBody => 'آج کے اعداد اور کام ایک صفحے پر۔';

  @override
  String get printStandupTitle => 'اسٹینڈ اپ (متن)';

  @override
  String get printStandupBody =>
      'کل جو ہوا، آج جو کرنا ہے اور رکاوٹیں، ایسے متن کی صورت میں جو آپ چیٹ میں پیسٹ کر سکیں۔';

  @override
  String get printButtonPdf => 'PDF محفوظ کریں';

  @override
  String get printButtonText => 'متن کی فائل محفوظ کریں';

  @override
  String get printButtonCopy => 'متن کاپی کریں';

  @override
  String get printCopied => 'اسٹینڈ اپ کلپ بورڈ میں کاپی ہو گیا۔';

  @override
  String printScriptWarning(String scripts) {
    return 'حد کے ساتھ محفوظ ہوا: ⁨$scripts⁩ بن نہیں سکیں اور PDF میں ? کی صورت میں نظر آتی ہیں۔';
  }

  @override
  String get printScriptArabic => 'عربی اور اردو متن';

  @override
  String get printScriptCjk => 'چینی، جاپانی اور کوریائی متن';

  @override
  String get printScriptOther => 'دوسری تحریروں کا متن';

  @override
  String get printLblTasks => 'کام';

  @override
  String get printLblWeek => 'ہفتہ وار پلانر';

  @override
  String get printLblDashboard => 'ڈیش بورڈ';

  @override
  String get printLblStandup => 'اسٹینڈ اپ';

  @override
  String get printLblGenerated => 'تیار کیا گیا';

  @override
  String get printLblWeekOf => 'ہفتہ';

  @override
  String get printLblInbox => 'ان باکس';

  @override
  String get printLblTask => 'کام';

  @override
  String get printLblDue => 'مقررہ';

  @override
  String get printLblPriority => 'ترجیح';

  @override
  String get printLblStatus => 'حالت';

  @override
  String get printLblTime => 'وقت';

  @override
  String get printLblHabits => 'عادات';

  @override
  String get printLblNothing => 'کچھ نہیں';

  @override
  String get printLblOpenTasks => 'کھلے کام';

  @override
  String get printLblDueToday => 'آج مقررہ';

  @override
  String get printLblOverdue => 'تاخیر شدہ';

  @override
  String get printLblCompletedToday => 'آج مکمل';

  @override
  String get printLblFocusMinutes => 'توجہ کے منٹ';

  @override
  String get printLblHabitsDone => 'مکمل عادات';

  @override
  String get printLblToday => 'آج';

  @override
  String get printLblDoneYesterday => 'کل مکمل ہوا';

  @override
  String get printLblDoingToday => 'آج کر رہا ہوں';

  @override
  String get printLblBlockers => 'رکاوٹیں';

  @override
  String get printLblNone => 'کوئی نہیں';

  @override
  String get printLblDoneMark => 'x';

  @override
  String get langHubTitle => 'زبان اور اعداد کی شکل';

  @override
  String langHubBody(String language, String numbers) {
    return 'زبان: ⁨$language⁩۔ اعداد: ⁨$numbers⁩۔';
  }

  @override
  String get langKeywords =>
      'زبان ترجمہ انگریزی اردو چینی عربی ہسپانوی اعداد کی شکل ہندسے اعشاریہ language locale number format digits';

  @override
  String get langTitle => 'ایپ کی زبان';

  @override
  String get langBody =>
      'وہ زبان منتخب کریں جس میں TaskFlow دکھایا جائے۔ تبدیلی فوراً نظر آتی ہے۔';

  @override
  String get langLabel => 'ایپ کی زبان';

  @override
  String get langSheetTitle => 'زبان منتخب کریں';

  @override
  String get langEmpty => 'کوئی زبان دستیاب نہیں۔';

  @override
  String get langSystem => 'سسٹم کی پیروی کریں';

  @override
  String langSystemNamed(String language) {
    return 'سسٹم کی پیروی کریں (⁨$language⁩)';
  }

  @override
  String get langNumTitle => 'اعداد کی شکل';

  @override
  String get langNumBody =>
      'آج، طالب علم موڈ اور رقوم میں اعداد کیسے لکھے جائیں۔';

  @override
  String get langNumLabel => 'اعداد کی شکل';

  @override
  String get langNumWestern => 'مغربی ہندسے (1,234.56)';

  @override
  String get langNumNative => 'عربی-ہندی ہندسے (۱٬۲۳۴٫۵۶)';

  @override
  String get langNumShortWestern => 'مغربی ہندسے';

  @override
  String get langNumShortNative => 'عربی-ہندی ہندسے';

  @override
  String get langNumNote =>
      'عربی-ہندی ہندسے عربی اور اردو میں لاگو ہوتے ہیں۔ دوسری زبانیں مغربی ہندسے ہی رکھتی ہیں۔';

  @override
  String get logbookTitle => 'مکمل کاموں کا لاگ';

  @override
  String get logbookIntro =>
      'آپ کے مکمل کیے ہوئے کام، تازہ ترین پہلے، اس دن کے حساب سے گروپ کیے گئے جب آپ نے انہیں مکمل کیا۔';

  @override
  String get logbookBack => 'کاموں پر واپس جائیں';

  @override
  String get logbookToday => 'آج';

  @override
  String get logbookYesterday => 'گزشتہ کل';

  @override
  String logbookDayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کام',
      one: '$count کام',
    );
    return '$_temp0';
  }

  @override
  String logbookDoneAt(String time) {
    return 'مکمل کیا گیا: ⁨$time⁩';
  }

  @override
  String logbookDoneAtIn(String time, String project) {
    return 'مکمل کیا گیا: ⁨$time⁩، منصوبہ: ⁨$project⁩';
  }

  @override
  String logbookRowLabel(String title, String detail) {
    return 'کھولیں ⁨$title⁩۔ ⁨$detail⁩';
  }

  @override
  String get logbookEmptyTitle => 'ابھی تک کوئی کام مکمل نہیں ہوا';

  @override
  String get logbookEmptyBody =>
      'جو کام آپ مکمل کریں گے وہ یہاں تازہ ترین پہلے نظر آئیں گے، تاکہ آپ پیچھے مڑ کر دیکھ سکیں کہ کیا مکمل ہوا۔';

  @override
  String get logbookEmptyAction => 'کاموں پر جائیں';

  @override
  String get logbookLoadMore => 'پرانے کام دکھائیں';

  @override
  String get logbookPaletteCommand => 'مکمل کاموں کے لاگ پر جائیں';

  @override
  String get dnoteTitle => 'آج کا نوٹ';

  @override
  String get dnoteLink => 'آج کا نوٹ';

  @override
  String get dnoteCreatedToast => 'آج کا نوٹ بنا دیا گیا۔';

  @override
  String get dnoteErrorTitle => 'آج کا نوٹ نہیں کھل سکا';

  @override
  String get dnoteError => 'کچھ تبدیل نہیں ہوا۔ دوبارہ کوشش کریں۔';

  @override
  String get dnoteRetry => 'دوبارہ کوشش کریں';

  @override
  String get dnotePaletteCommand => 'آج کا نوٹ کھولیں';

  @override
  String get sviewTitle => 'محفوظ شدہ منظر';

  @override
  String get sviewEmptyTitle => 'ابھی کوئی محفوظ منظر نہیں';

  @override
  String get sviewEmptyBody =>
      'موجودہ منظر، فلٹر، ترتیب اور گروپ بندی کو نام سے محفوظ کریں اور ایک ٹیپ سے واپس لائیں۔ منظر اسی آلے پر رہتے ہیں۔';

  @override
  String get sviewSaveCurrent => 'موجودہ منظر محفوظ کریں';

  @override
  String get sviewSaveTitle => 'یہ منظر محفوظ کریں';

  @override
  String get sviewSaveBody =>
      'موجودہ منظر کا انداز، فلٹر، ترتیب اور گروپ بندی محفوظ رکھتا ہے۔';

  @override
  String get sviewNameField => 'منظر کا نام';

  @override
  String get sviewSaveConfirm => 'محفوظ کریں';

  @override
  String get sviewRenameTitle => 'منظر کا نام بدلیں';

  @override
  String get sviewRenameConfirm => 'نام بدلیں';

  @override
  String get sviewCancel => 'منسوخ کریں';

  @override
  String get sviewNameRequired => 'منظر کو کوئی نام دیں۔';

  @override
  String sviewNameTooLong(int max) {
    return '$max حروف یا اس سے کم استعمال کریں۔';
  }

  @override
  String get sviewNameTaken => 'اس نام کا منظر پہلے سے موجود ہے۔';

  @override
  String sviewFull(int max) {
    return 'آپ زیادہ سے زیادہ $max محفوظ منظر رکھ سکتے ہیں۔ نیا محفوظ کرنے کے لیے ایک حذف کریں۔';
  }

  @override
  String sviewSavedToast(String name) {
    return 'منظر «⁨$name⁩» محفوظ ہو گیا۔';
  }

  @override
  String sviewDeletedToast(String name) {
    return 'منظر «⁨$name⁩» حذف ہو گیا۔';
  }

  @override
  String sviewApplyLabel(String name, String summary) {
    return 'منظر ⁨$name⁩ لاگو کریں۔ ⁨$summary⁩';
  }

  @override
  String sviewMoreLabel(String name) {
    return 'منظر ⁨$name⁩ کے اعمال';
  }

  @override
  String get sviewRename => 'نام بدلیں';

  @override
  String get sviewDelete => 'حذف کریں';

  @override
  String get sviewProjectGone => 'منصوبہ: حذف شدہ';

  @override
  String get sviewTagGone => 'ٹیگ: حذف شدہ';

  @override
  String sviewSummaryText(String text) {
    return 'متن: ⁨$text⁩';
  }

  @override
  String sviewAppliedMissingProject(String name) {
    return '«⁨$name⁩» لاگو ہو گیا۔ اس کا منصوبہ اب موجود نہیں، اس لیے وہ فلٹر چھوڑ دیا گیا۔';
  }

  @override
  String sviewAppliedMissingTag(String name) {
    return '«⁨$name⁩» لاگو ہو گیا۔ اس کا ٹیگ اب موجود نہیں، اس لیے وہ فلٹر چھوڑ دیا گیا۔';
  }

  @override
  String sviewAppliedMissingBoth(String name) {
    return '«⁨$name⁩» لاگو ہو گیا۔ اس کا منصوبہ اور ٹیگ اب موجود نہیں، اس لیے وہ فلٹر چھوڑ دیے گئے۔';
  }

  @override
  String get sviewLoadErrorTitle => 'محفوظ منظر لوڈ نہیں ہو سکے';

  @override
  String get sviewLoadError => 'آپ کے کام متاثر نہیں ہوئے۔ دوبارہ کوشش کریں۔';

  @override
  String get sviewRetry => 'دوبارہ کوشش کریں';

  @override
  String get sviewPaletteCommand => 'محفوظ شدہ منظر کھولیں';

  @override
  String get schedTitle => 'شیڈول';

  @override
  String get schedBack => 'کاموں پر واپس جائیں';

  @override
  String schedIntro(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'اگلے $days دنوں',
      one: 'اگلے دن',
    );
    return '$_temp0 میں آپ کے دہرائے جانے والے کام۔';
  }

  @override
  String get schedEmptyNoRulesTitle => 'ابھی کوئی دہرایا جانے والا کام نہیں';

  @override
  String get schedEmptyNoRules =>
      'کسی کام کو دہرائے جانے والا بنائیں تو اس کی آنے والی تاریخیں یہاں دن بہ دن نظر آئیں گی۔';

  @override
  String get schedEmptyWindowTitle => 'کچھ شیڈول نہیں';

  @override
  String schedEmptyWindow(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'اگلے $days دنوں',
      one: 'اگلے دن',
    );
    return '$_temp0 میں کوئی دہرایا جانے والا کام نہیں۔ روکے گئے اور ختم شدہ کام شامل نہیں۔';
  }

  @override
  String get schedToday => 'آج';

  @override
  String get schedTomorrow => 'آئندہ کل';

  @override
  String schedDayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کام',
      one: '$count کام',
    );
    return '$_temp0';
  }

  @override
  String get schedPaletteCommand => 'شیڈول پر جائیں';

  @override
  String get heatTitle => 'سالانہ ہیٹ میپ';

  @override
  String get heatSubtitle =>
      'مکمل کیے گئے کام، نشان زد عادتیں یا توجہ کے منٹ، ہر دن کے لیے ایک خانہ۔';

  @override
  String get heatOpen => 'سال کا منظر';

  @override
  String get heatBack => 'کیلنڈر پر واپس';

  @override
  String get heatPaletteCommand => 'سالانہ ہیٹ میپ کھولیں';

  @override
  String get heatYearLabel => 'سال';

  @override
  String get heatPreviousYear => 'پچھلا سال';

  @override
  String get heatNextYear => 'اگلا سال';

  @override
  String get heatThisYear => 'اس سال';

  @override
  String get heatMetricLabel => 'کیا گننا ہے';

  @override
  String get heatMetricAll => 'کام اور عادتیں';

  @override
  String get heatMetricTasks => 'کام';

  @override
  String get heatMetricHabits => 'عادتیں';

  @override
  String get heatTotal => 'مکمل';

  @override
  String get heatCurrentStreak => 'موجودہ سلسلہ';

  @override
  String get heatLongestStreak => 'سب سے لمبا سلسلہ';

  @override
  String get heatBestDay => 'بہترین دن';

  @override
  String get heatActiveDays => 'وہ دن جن میں کچھ مکمل ہوا';

  @override
  String get heatNone => 'ابھی کوئی نہیں';

  @override
  String heatDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count دن',
      one: '$count دن',
    );
    return '$_temp0';
  }

  @override
  String heatCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count تکمیلات',
      one: '$count تکمیل',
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
      other: '$count تکمیلات',
      one: '$count تکمیل',
    );
    return '$dateString، $_temp0';
  }

  @override
  String heatDayLabel(DateTime date, int count) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count تکمیلات',
      one: '$count تکمیل',
      zero: 'کچھ مکمل نہیں ہوا',
    );
    return '$dateString: $_temp0';
  }

  @override
  String heatDayBreakdown(int tasks, int habits) {
    String _temp0 = intl.Intl.pluralLogic(
      tasks,
      locale: localeName,
      other: '$tasks کام',
      one: '$tasks کام',
    );
    String _temp1 = intl.Intl.pluralLogic(
      habits,
      locale: localeName,
      other: 'عادتوں کے $habits دن',
      one: 'عادت کا $habits دن',
    );
    return '$_temp0، $_temp1';
  }

  @override
  String get heatSelectHint =>
      'یہ دیکھنے کے لیے کہ کیا مکمل ہوا، کوئی دن چنیں۔ کی بورڈ سے تیر کی کلیدیں استعمال کریں۔';

  @override
  String heatGridLabel(String year, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count تکمیلات',
      one: '$count تکمیل',
    );
    return 'سال ⁨$year⁩ کا ہیٹ میپ: $_temp0';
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
  String get heatLegendLess => 'کم';

  @override
  String get heatLegendMore => 'زیادہ';

  @override
  String get heatShowTable => 'جدول کی صورت میں دکھائیں';

  @override
  String get heatShowGrid => 'خانوں کی صورت میں دکھائیں';

  @override
  String get heatTableCaption => 'مہینے کے لحاظ سے تکمیلات';

  @override
  String get heatTableMonth => 'مہینہ';

  @override
  String get heatTableTasks => 'کام';

  @override
  String get heatTableHabits => 'عادتیں';

  @override
  String get heatTableTotal => 'کل';

  @override
  String heatEmptyTitle(String year) {
    return '⁨$year⁩ میں کچھ مکمل نہیں ہوا';
  }

  @override
  String get heatEmptyBody =>
      'کوئی کام مکمل کریں یا کوئی عادت نشان زد کریں تو اس کا دن یہاں بھر جائے گا۔';

  @override
  String get heatErrorTitle => 'ہیٹ میپ لوڈ نہیں ہو سکا';

  @override
  String get heatErrorBody =>
      'آپ کے کام اور عادتیں محفوظ ہیں۔ دوبارہ کوشش کریں۔';

  @override
  String get heatPeriodLabel => 'مدت';

  @override
  String get heatPeriodLast12 => 'پچھلے 12 مہینے';

  @override
  String get heatPeriodYear => 'سال چنیں';

  @override
  String heatRangeLabel(DateTime from, DateTime to) {
    final intl.DateFormat fromDateFormat = intl.DateFormat.yMMM(localeName);
    final String fromString = fromDateFormat.format(from);
    final intl.DateFormat toDateFormat = intl.DateFormat.yMMM(localeName);
    final String toString = toDateFormat.format(to);

    return '$fromString سے $toString تک';
  }

  @override
  String get heatMetricFocus => 'توجہ کے منٹ';

  @override
  String get heatFocusTotal => 'توجہ کا وقت';

  @override
  String heatMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count منٹ',
      one: '$count منٹ',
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
      other: '$count منٹ',
      one: '$count منٹ',
    );
    return '$dateString، $_temp0';
  }

  @override
  String heatFocusDayLabel(DateTime date, int count) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'توجہ کے $count منٹ',
      one: 'توجہ کا $count منٹ',
      zero: 'توجہ کا کوئی وقت نہیں',
    );
    return '$dateString: $_temp0';
  }

  @override
  String get heatFocusActiveDays => 'وہ دن جن میں توجہ کا وقت تھا';

  @override
  String heatFocusGridLabel(String period, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count منٹ',
      one: '$count منٹ',
    );
    return '⁨$period⁩ کا توجہ ہیٹ میپ: $_temp0';
  }

  @override
  String get heatTableCaptionFocus => 'مہینے کے لحاظ سے توجہ کے منٹ';

  @override
  String get heatEmptyRange => 'پچھلے 12 مہینوں میں کچھ مکمل نہیں ہوا';

  @override
  String heatFocusEmptyTitle(String year) {
    return '⁨$year⁩ میں توجہ کا کوئی وقت نہیں';
  }

  @override
  String get heatFocusEmptyRange => 'پچھلے 12 مہینوں میں توجہ کا کوئی وقت نہیں';

  @override
  String get heatFocusEmptyBody =>
      'توجہ کا کوئی سیشن مکمل کریں تو اس کا دن یہاں بھر جائے گا۔';

  @override
  String get stmtTitle => 'اسٹیٹمنٹس';

  @override
  String get stmtPaletteCommand => 'ماہانہ اسٹیٹمنٹس کھولیں';

  @override
  String get stmtOpenForAccount => 'اسٹیٹمنٹ';

  @override
  String get stmtAccountLabel => 'اکاؤنٹ';

  @override
  String get stmtThisMonth => 'اس مہینے';

  @override
  String get stmtOpening => 'ابتدائی بیلنس';

  @override
  String get stmtClosing => 'اختتامی بیلنس';

  @override
  String get stmtMoneyIn => 'آمد';

  @override
  String get stmtMoneyOut => 'اخراج';

  @override
  String get stmtLinesTitle => 'اس مہینے کے اندراجات';

  @override
  String get stmtColDate => 'تاریخ';

  @override
  String get stmtColDescription => 'تفصیل';

  @override
  String get stmtColCategory => 'زمرہ';

  @override
  String get stmtColChange => 'تبدیلی';

  @override
  String get stmtColBalance => 'بیلنس';

  @override
  String stmtDate(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String stmtDateAndCategory(String date, String category) {
    return '⁨$date⁩، ⁨$category⁩';
  }

  @override
  String stmtRowLabel(
      String date, String description, String change, String balance) {
    return '⁨$date⁩، ⁨$description⁩، تبدیلی ⁨$change⁩، بیلنس ⁨$balance⁩';
  }

  @override
  String stmtBalanceRowLabel(String date, String description, String balance) {
    return '⁨$date⁩، ⁨$description⁩، بیلنس ⁨$balance⁩';
  }

  @override
  String get stmtUncategorised => 'بغیر زمرہ';

  @override
  String get stmtKindTransfer => 'منتقلی';

  @override
  String get stmtKindContribution => 'بچت میں حصہ';

  @override
  String get stmtKindRepayment => 'قرض کی ادائیگی';

  @override
  String get stmtEdited => 'ترمیم شدہ';

  @override
  String get stmtReversal => 'الٹا اندراج';

  @override
  String get stmtByCategory => 'زمرے کے لحاظ سے اخراجات';

  @override
  String stmtLeftOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count منسوخ یا تبدیل شدہ اندراجات اس اسٹیٹمنٹ میں شامل نہیں۔',
      one: '$count منسوخ یا تبدیل شدہ اندراج اس اسٹیٹمنٹ میں شامل نہیں۔',
    );
    return '$_temp0';
  }

  @override
  String get stmtAuditLink => 'آڈٹ منظر کھولیں';

  @override
  String get stmtEmptyTitle => 'اس مہینے کوئی لین دین نہیں';

  @override
  String get stmtEmptyBody =>
      'اکاؤنٹ میں کوئی سرگرمی نہیں ہوئی۔ ابتدائی اور اختتامی بیلنس برابر ہیں۔';

  @override
  String get stmtNoAccountsTitle => 'ابھی کوئی اکاؤنٹ نہیں';

  @override
  String get stmtNoAccountsBody =>
      'اکاؤنٹ شامل کریں تو اس کے مہینے یہاں اسٹیٹمنٹ کی صورت میں نظر آئیں گے۔';

  @override
  String get stmtNoAccountsAction => 'اکاؤنٹ شامل کریں';

  @override
  String get stmtErrorTitle => 'اسٹیٹمنٹ دستیاب نہیں';

  @override
  String get stmtErrorBody =>
      'کھاتہ پڑھا نہیں جا سکا، اس لیے کوئی بیلنس نہیں دکھایا جا رہا۔ آپ کے ریکارڈ جوں کے توں ہیں۔';

  @override
  String get stmtExportPdf => 'PDF برآمد کریں';

  @override
  String get stmtExportCsv => 'CSV برآمد کریں';

  @override
  String get stmtExportSection => 'ماہانہ اسٹیٹمنٹ';

  @override
  String get stmtExportPdfTitle => 'ماہانہ اسٹیٹمنٹ (PDF)';

  @override
  String get stmtExportCsvTitle => 'ماہانہ اسٹیٹمنٹ (CSV)';

  @override
  String stmtExportBody(String account, String month) {
    return '⁨$account⁩، ⁨$month⁩۔ اکاؤنٹ اور مہینہ اسٹیٹمنٹس اسکرین پر چنیں۔';
  }

  @override
  String get stmtExportNoAccount => 'اسٹیٹمنٹ چھاپنے کے لیے اکاؤنٹ شامل کریں۔';

  @override
  String get stmtExportChange => 'اکاؤنٹ اور مہینہ چنیں';

  @override
  String get stmtPrintTitle => 'اسٹیٹمنٹ';

  @override
  String get stmtPrintPeriod => 'مدت';

  @override
  String get stmtBasisLabel => 'بنیاد';

  @override
  String get stmtBasisCurrent => 'درستی کے بعد';

  @override
  String get stmtBasisRecorded => 'جیسا درج ہوا';

  @override
  String get stmtBasisCurrentNote =>
      'درستی کے بعد کے بیلنس: اس کے بعد کی گئی ہر درستی اور منسوخی لاگو ہے، اس لیے اختتامی بیلنس آج کے حساب سے مہینے کے آخر کا بیلنس ہے۔';

  @override
  String stmtBasisRecordedNote(String month) {
    return '⁨$month⁩ کے آخر میں جیسا درج تھا ویسے بیلنس: بعد میں درج کی گئی قطاریں شامل نہیں، اور بعد میں درست یا منسوخ کی گئی قطاریں نشان کے ساتھ ویسی ہی دکھائی گئی ہیں جیسی تھیں۔';
  }

  @override
  String get stmtCorrectedLater => 'بعد میں درست کی گئی';

  @override
  String get stmtVoidedLater => 'بعد میں منسوخ کی گئی';

  @override
  String stmtEnteredLater(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'اس مہینے کی $count قطاریں اس کے ختم ہونے کے بعد درج ہوئیں اور اس اسٹیٹمنٹ میں نہیں ہیں۔',
      one:
          'اس مہینے کی $count قطار اس کے ختم ہونے کے بعد درج ہوئی اور اس اسٹیٹمنٹ میں نہیں ہے۔',
    );
    return '$_temp0';
  }

  @override
  String stmtCompareTitle(String month) {
    return '⁨$month⁩ کے مقابلے میں';
  }

  @override
  String stmtCompareRow(String amount, String previous, String change) {
    return '⁨$amount⁩، مقابلے میں ⁨$previous⁩ (⁨$change⁩)';
  }

  @override
  String get stmtCompareCategories => 'زمرے کے لحاظ سے خرچ، دونوں مہینے';

  @override
  String get stmtPrintBasisCurrent =>
      'بنیاد: درستی کے بعد۔ بعد کی ہر درستی اور منسوخی لاگو ہے۔';

  @override
  String get stmtPrintBasisRecorded =>
      'بنیاد: مہینے کے آخر میں جیسا درج تھا۔ بعد میں درج قطاریں شامل نہیں؛ بعد کی درستیاں اور منسوخیاں لاگو نہیں اور نشان زد ہیں۔';

  @override
  String get stmtPrintComparison => 'پچھلے مہینے کے مقابلے میں';

  @override
  String get stmtPrintDifference => 'فرق';

  @override
  String get fanlTitle => 'رجحانات';

  @override
  String get fanlSubtitle =>
      'آپ کی رقم وقت کے ساتھ کیسے بدلی۔ ہر چارٹ کے اعداد ایک ٹیپ کی دوری پر ہیں۔';

  @override
  String get fanlPaletteCommand => 'مالیاتی رجحانات کھولیں';

  @override
  String get fanlPeriodLabel => 'مدت';

  @override
  String fanlPeriodMonths(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مہینے',
      one: '$count مہینہ',
    );
    return '$_temp0';
  }

  @override
  String get fanlPeriodAll => 'تمام وقت';

  @override
  String get fanlNoAccountsTitle => 'ابھی کوئی اکاؤنٹ نہیں';

  @override
  String get fanlNoAccountsBody =>
      'اکاؤنٹ اور کچھ لین دین شامل کریں تو دیکھ سکیں گے کہ آپ کی رقم کیسے چلتی ہے۔';

  @override
  String get fanlNoAccountsAction => 'اکاؤنٹ شامل کریں';

  @override
  String fanlMonthShort(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMM(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String get fanlUncategorised => 'بغیر زمرہ';

  @override
  String get fanlNetWorthTitle => 'مجموعی مالیت وقت کے ساتھ';

  @override
  String get fanlNetWorthSubtitle => 'آپ کے پاس جو کچھ ہے، ہر مہینے کے آخر میں';

  @override
  String get fanlNeedsNetWorth =>
      'کم از کم ایک اکاؤنٹ اور موازنے کے لیے دو مہینے';

  @override
  String fanlNetWorthSummary(String first, String firstMonth, String last,
      String lastMonth, String change) {
    return 'مجموعی مالیت ⁨$firstMonth⁩ میں ⁨$first⁩ تھی اور ⁨$lastMonth⁩ میں ⁨$last⁩ ہو گئی، یعنی ⁨$change⁩ کی تبدیلی۔';
  }

  @override
  String get fanlCashFlowTitle => 'ماہانہ آمدنی اور اخراجات';

  @override
  String get fanlCashFlowSubtitle => 'ہر مہینے کتنا آیا اور کتنا گیا';

  @override
  String get fanlNeedsCashFlow => 'اس مدت میں کم از کم ایک آمدنی یا خرچ';

  @override
  String get fanlLegendIncome => 'آمدنی';

  @override
  String get fanlLegendExpense => 'اخراجات';

  @override
  String fanlCashFlowSummary(String income, String expense, String net) {
    return 'اس مدت میں آمدنی ⁨$income⁩، اخراجات ⁨$expense⁩، خالص ⁨$net⁩۔';
  }

  @override
  String fanlCashFlowRow(String income, String expense, String net) {
    return 'آمدنی ⁨$income⁩، اخراجات ⁨$expense⁩، خالص ⁨$net⁩';
  }

  @override
  String get fanlCategoriesTitle => 'سب سے زیادہ خرچ والے زمرے';

  @override
  String get fanlCategoriesSubtitle => 'اس مدت کے خالص خرچ کے لحاظ سے';

  @override
  String get fanlNeedsCategories => 'اس مدت میں کم از کم ایک خرچ';

  @override
  String fanlShare(int percent) {
    return '$percent%';
  }

  @override
  String fanlCategoryValue(String amount, String share) {
    return '⁨$amount⁩ (⁨$share⁩)';
  }

  @override
  String fanlCategoriesSummary(String category, String amount, String share) {
    return '⁨$category⁩ سب سے آگے ہے: ⁨$amount⁩، یعنی کل خرچ کا ⁨$share⁩۔';
  }

  @override
  String get fanlTrendTitle => 'مہینے کے لحاظ سے زمرے کا خرچ';

  @override
  String get fanlTrendSubtitle => 'تین سب سے بڑے زمرے، مہینہ بہ مہینہ';

  @override
  String get fanlNeedsTrend => 'کم از کم دو مہینوں میں خرچ';

  @override
  String fanlTrendSummary(String category, String first, String last) {
    return 'تین سب سے بڑے زمروں کا ماہانہ خرچ، ⁨$category⁩ سب سے آگے، ⁨$first⁩ سے ⁨$last⁩ تک۔';
  }

  @override
  String get fanlSavingsTitle => 'بچت کی شرح';

  @override
  String get fanlSavingsSubtitle => 'خرچ کے بعد آمدنی کا وہ حصہ جو آپ نے بچایا';

  @override
  String get fanlNeedsSavings => 'اس مدت میں کچھ آمدنی';

  @override
  String fanlSavingsSummary(String rate, String income, String expense) {
    return 'اس مدت میں آپ نے اپنی آمدنی کا ⁨$rate⁩ بچایا: آمدنی ⁨$income⁩، خرچ ⁨$expense⁩۔';
  }

  @override
  String fanlSavingsRow(String rate, String income, String expense) {
    return '⁨$rate⁩ (آمدنی ⁨$income⁩، خرچ ⁨$expense⁩)';
  }

  @override
  String get fanlSavingsNoIncome => 'کوئی آمدنی نہیں، اس لیے کوئی شرح نہیں';

  @override
  String get fanlProjectionTitle => 'اس مہینے اب تک';

  @override
  String get fanlProjectionSubtitle =>
      'اب تک کی رفتار سے خرچ کہاں تک جا رہا ہے';

  @override
  String get fanlNeedsProjection =>
      'اس مہینے میں خرچ اور اس کے کم از کم دو دن گزر چکے ہوں';

  @override
  String fanlProjectionEstimate(String amount, String month) {
    return '⁨$month⁩ کے آخر تک تقریباً ⁨$amount⁩';
  }

  @override
  String fanlProjectionBasis(String spent, String elapsed, String total) {
    return '⁨$total⁩ میں سے ⁨$elapsed⁩ دنوں میں ⁨$spent⁩ خرچ کی بنیاد پر، ہر دن اسی رفتار سے۔ گول کیا گیا، کیونکہ چند دنوں کا خرچ صرف ایک اندازہ ہے۔';
  }

  @override
  String fanlProjectionTooEarly(String spent) {
    return 'اب تک ⁨$spent⁩ خرچ ہوئے۔ اندازے کے لیے دوسرے دن کے بعد دیکھیں۔';
  }

  @override
  String get fanlProjectionRowSpent => 'اب تک خرچ';

  @override
  String get fanlProjectionRowDays => 'گزرے ہوئے دن';

  @override
  String fanlProjectionRowDaysValue(String elapsed, String total) {
    return '⁨$total⁩ میں سے ⁨$elapsed⁩';
  }

  @override
  String get fanlProjectionRowEstimate => 'اسی رفتار سے مہینے کا اختتام (گول)';

  @override
  String get fanlPayeesTitle => 'سب سے زیادہ ادائیگیاں کن کو';

  @override
  String get fanlPayeesSubtitle => 'پیسہ کہاں گیا، ہر خرچ کی تفصیل کے لحاظ سے';

  @override
  String get fanlNeedsPayees => 'اس مدت میں تفصیل والا کم از کم ایک خرچ';

  @override
  String fanlPayeeValue(String amount, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ادائیگیاں',
      one: '$count ادائیگی',
    );
    return '⁨$amount⁩، $_temp0';
  }

  @override
  String fanlPayeesSummary(String payee, String amount) {
    return '⁨$payee⁩ سب سے آگے ہے: ⁨$amount⁩۔';
  }

  @override
  String get fanlPatternTitle => 'ہفتے کے دن کے لحاظ سے خرچ';

  @override
  String get fanlPatternSubtitle => 'ہفتے کے ہر دن کا اوسط خرچ، آج تک';

  @override
  String fanlPatternSummary(DateTime weekday, String amount) {
    final intl.DateFormat weekdayDateFormat = intl.DateFormat.EEEE(localeName);
    final String weekdayString = weekdayDateFormat.format(weekday);

    return '⁨$amount⁩ روزانہ کے ساتھ $weekdayString کا اوسط خرچ سب سے زیادہ ہے۔';
  }

  @override
  String fanlPatternRow(String average, String total, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days دنوں',
      one: '$days دن',
    );
    return 'روزانہ ⁨$average⁩، $_temp0 میں ⁨$total⁩';
  }

  @override
  String get fanlCompareTitle => 'مہینہ بمقابلہ مہینہ';

  @override
  String get fanlCompareSubtitle =>
      'ایک مہینے کا خرچ پچھلے مہینے کے مقابلے میں، زمرے کے لحاظ سے';

  @override
  String get fanlCompareMonthLabel => 'موازنے کا مہینہ';

  @override
  String get fanlNeedsCompare => 'اس مہینے یا پچھلے مہینے میں خرچ';

  @override
  String fanlCompareSummary(String after, String spendAfter, String before,
      String spendBefore, String change) {
    return '⁨$after⁩ میں خرچ ⁨$spendAfter⁩ رہا، جبکہ ⁨$before⁩ میں ⁨$spendBefore⁩: ⁨$change⁩۔';
  }

  @override
  String fanlCompareMore(String amount, String percent) {
    return '⁨$amount⁩ زیادہ (⁨$percent⁩)';
  }

  @override
  String fanlCompareLess(String amount, String percent) {
    return '⁨$amount⁩ کم (⁨$percent⁩)';
  }

  @override
  String fanlCompareMoreNoBase(String amount) {
    return '⁨$amount⁩ زیادہ، پچھلے مہینے کچھ نہیں تھا';
  }

  @override
  String get fanlCompareSame => 'برابر';

  @override
  String fanlCompareRow(String before, String after) {
    return '⁨$before⁩ پھر ⁨$after⁩';
  }

  @override
  String fanlCompareNotOver(String month) {
    return '⁨$month⁩ ابھی ختم نہیں ہوا، اس لیے اس میں پچھلے مہینے سے کم دن ہیں۔';
  }

  @override
  String fanlDrillButton(String category) {
    return '⁨$category⁩ کے لین دین دیکھیں';
  }

  @override
  String get fanlExportCsv => 'CSV برآمد کریں';

  @override
  String get fanlExportTitle => 'رجحانات کو CSV کے طور پر محفوظ کریں';

  @override
  String get wkstTitle => 'ہفتے کا پہلا دن';

  @override
  String get wkstBody =>
      'کیلنڈر کے ہفتے اور مہینے، سالانہ ہیٹ میپ اور ہفتے کے دنوں کے چارٹ اسی دن سے شروع ہوتے ہیں۔';

  @override
  String wkstLanguage(DateTime day) {
    final intl.DateFormat dayDateFormat = intl.DateFormat.EEEE(localeName);
    final String dayString = dayDateFormat.format(day);

    return 'زبان کے مطابق ($dayString)';
  }

  @override
  String wkstDay(DateTime day) {
    final intl.DateFormat dayDateFormat = intl.DateFormat.EEEE(localeName);
    final String dayString = dayDateFormat.format(day);

    return '$dayString';
  }

  @override
  String get tourWelcomeTitle => 'TaskFlow میں خوش آمدید';

  @override
  String get tourWelcomeBody =>
      'ایک مختصر جائزہ کہ چیزیں کہاں ہیں۔ تقریباً ایک منٹ لگتا ہے، اور آپ کسی بھی قدم پر رک سکتے ہیں۔';

  @override
  String get tourNavTitle => 'ہر چیز کی اپنی جگہ ہے';

  @override
  String get tourNavBodyDesktop =>
      'سائیڈ بار میں آج، کام اور ہر وہ ماڈیول ہے جو آپ نے چنا۔ ترتیبات میں چھپائے گئے ماڈیول نظر نہیں آتے۔';

  @override
  String get tourNavBodyAndroid =>
      'نیچے کی بار میں آج، کام، کیلنڈر اور فوکس ہیں۔ مزید باقی سب کچھ کھولتا ہے۔';

  @override
  String get tourCaptureTitle => 'کچھ بھی جلدی شامل کریں';

  @override
  String get tourCaptureBodyDesktop =>
      'نیا فوری اندراج کھولتا ہے۔ تاریخ یا ٹیگ کے ساتھ کام لکھیں، جیسے \"کل سام کو فون #گھر\"۔ Ctrl+N کہیں سے بھی کام کرتا ہے۔';

  @override
  String get tourCaptureBodyAndroid =>
      'شامل کرنے کا بٹن فوری اندراج کھولتا ہے۔ تاریخ یا ٹیگ کے ساتھ کام لکھیں، جیسے \"کل سام کو فون #گھر\"۔';

  @override
  String get tourSearchTitle => 'تلاش کریں اور پہنچیں';

  @override
  String get tourSearchBodyDesktop =>
      'تلاش کام، نوٹس اور اسکرینیں ڈھونڈتی ہے، اور کمانڈز چلاتی ہے۔ Ctrl+K اسے کہیں سے بھی کھولتا ہے۔';

  @override
  String get tourSearchBodyAndroid =>
      'تلاش کام، نوٹس اور اسکرینیں ڈھونڈتی ہے، اور کمانڈز چلاتی ہے۔';

  @override
  String get tourFocusTitle => 'ایک کام پر توجہ دیں';

  @override
  String get tourFocusBody =>
      'فوکس سامنے والے کام کے لیے ٹائمر چلاتا ہے اور آپ کے سیشنز کا ریکارڈ رکھتا ہے۔';

  @override
  String get tourReplayTitle => 'یہ تھا تعارفی دورہ';

  @override
  String get tourReplayBody =>
      'آپ اسے کسی بھی وقت ترتیبات، مدد سے دوبارہ دیکھ سکتے ہیں۔';

  @override
  String get tourOfferLabel => 'رہنما دورے کی پیشکش';

  @override
  String get tourOfferTitle => 'نئے ہیں؟';

  @override
  String get tourOfferBody =>
      'ایک منٹ کا دورہ کریں کہ چیزیں کہاں ہیں۔ آپ کسی بھی قدم پر رک سکتے ہیں۔';

  @override
  String get tourOfferStart => 'دورہ شروع کریں';

  @override
  String get tourOfferLater => 'ابھی نہیں';

  @override
  String get tourBubbleLabel => 'رہنما دورہ';

  @override
  String tourStepCount(int current, int total) {
    return 'قدم $current از $total';
  }

  @override
  String get tourNotOnScreen =>
      'یہ حصہ ابھی اسکرین پر نہیں ہے، اس لیے نمایاں نہیں کیا گیا۔';

  @override
  String get tourNext => 'اگلا';

  @override
  String get tourBack => 'پیچھے';

  @override
  String get tourDone => 'مکمل';

  @override
  String get tourSkip => 'دورہ چھوڑیں';

  @override
  String get tourHelpStart => 'رہنما دورہ کریں';

  @override
  String get tourPaletteCommand => 'رہنما دورہ کریں';

  @override
  String get updChecking => 'نیا ورژن تلاش ہو رہا ہے…';

  @override
  String updUpToDate(String version, String build) {
    return 'آپ کے پاس تازہ ترین ورژن ہے، ⁨$version⁩ (بلڈ ⁨$build⁩)۔';
  }

  @override
  String get updOffline =>
      'ریلیز صفحے تک رسائی نہیں ہو سکی۔ اپنا کنکشن دیکھیں اور دوبارہ کوشش کریں۔';

  @override
  String get updBadData =>
      'ریلیز صفحے نے جواب دیا، لیکن ایسی ورژن معلومات نہیں جو TaskFlow پڑھ سکے۔ کچھ نہیں بدلا۔';

  @override
  String updServerError(int status) {
    return 'ریلیز صفحے نے خرابی کے ساتھ جواب دیا ($status)۔ بعد میں کوشش کریں۔';
  }

  @override
  String get updNoVersion =>
      'انسٹال شدہ ورژن پڑھا نہیں جا سکا، اس لیے موازنہ نہیں ہو سکا۔';

  @override
  String updAvailable(String version) {
    return 'TaskFlow ⁨$version⁩ دستیاب ہے';
  }

  @override
  String updPublished(String date) {
    return 'جاری ہوا ⁨$date⁩';
  }

  @override
  String get updNotesTitle => 'کیا بدلا';

  @override
  String get updNoNotes => 'اس ریلیز کے کوئی نوٹس نہیں۔';

  @override
  String get updNoAsset =>
      'اس ریلیز میں اس آلے کے لیے فائل نہیں۔ ریلیز صفحہ دیکھیں۔';

  @override
  String updSize(String size) {
    return 'ڈاؤن لوڈ کا حجم: ⁨$size⁩';
  }

  @override
  String updChecksum(String hash) {
    return 'SHA-256: ⁨$hash⁩';
  }

  @override
  String get updHowAndroid =>
      '\"اپ ڈیٹ حاصل کریں\" فائل آپ کے براؤزر میں کھولتا ہے۔ ڈاؤن لوڈ ہونے پر اسے کھولیں، Android انسٹال کرنے سے پہلے پوچھے گا۔ اگر یقین کرنا چاہیں کہ فائل درست ہے تو اوپر والا SHA-256 ملائیں۔';

  @override
  String get updHowDesktop =>
      '\"اپ ڈیٹ حاصل کریں\" انسٹالر آپ کے براؤزر میں کھولتا ہے۔ ڈاؤن لوڈ ہونے پر اسے چلائیں؛ آپ کا ڈیٹا اپنی جگہ رہتا ہے۔ اگر یقین کرنا چاہیں کہ فائل درست ہے تو اوپر والا SHA-256 ملائیں۔';

  @override
  String get updGet => 'اپ ڈیٹ حاصل کریں';

  @override
  String get updOpenPage => 'ریلیز صفحہ کھولیں';

  @override
  String get updOpenFailed => 'براؤزر نہیں کھل سکا۔ کچھ ڈاؤن لوڈ نہیں ہوا۔';

  @override
  String updLastChecked(String when) {
    return 'آخری جانچ: ⁨$when⁩';
  }

  @override
  String get updAutoLabel => 'ہفتے میں ایک بار اپ ڈیٹ دیکھیں';

  @override
  String get updPrivacy =>
      'جانچ صرف ریلیز صفحے سے ایک چھوٹی ورژن فائل ڈاؤن لوڈ کرتی ہے۔ آپ، اس آلے یا آپ کے ڈیٹا کے بارے میں کچھ نہیں بھیجا جاتا۔ ہفتہ وار جانچ بند رہتی ہے جب تک آپ اسے آن نہ کریں۔';

  @override
  String updToast(String version) {
    return 'TaskFlow ⁨$version⁩ دستیاب ہے۔';
  }

  @override
  String get updToastAction => 'دیکھیں';

  @override
  String get updPaletteCommand => 'اپ ڈیٹ دیکھیں';

  @override
  String get vmodelTitle => 'آواز سے اندراج';

  @override
  String get vmodelBack => 'ترتیبات پر واپس';

  @override
  String get vmodelRowTitle => 'آواز سے اندراج';

  @override
  String get vmodelRowBody =>
      'فوری اندراج میں کام بول کر لکھیں، اسی آلے پر پہچانے جاتے ہیں';

  @override
  String get vmodelKeywords =>
      'آواز بولنا مائیکروفون املا ماڈل ڈاؤن لوڈ آف لائن';

  @override
  String get vmodelUnsupportedTitle => 'اس آلے پر دستیاب نہیں';

  @override
  String get vmodelUnsupportedBody =>
      'اس بلڈ میں آواز سے اندراج صرف Android پر کام کرتا ہے۔ ٹائپ کرنا ہمیشہ کی طرح کام کرتا ہے۔';

  @override
  String get vmodelSwitchTitle => 'آواز سے اندراج';

  @override
  String get vmodelSwitchBody =>
      'جب تک آپ آن نہ کریں بند رہتا ہے۔ آن ہونے پر فوری اندراج میں بولیں سنتا ہے، اور استعمال سے پہلے آپ متن دیکھتے ہیں۔';

  @override
  String get vmodelSwitchLabel => 'آواز سے اندراج استعمال کریں';

  @override
  String get vmodelSaveFailed => 'یہ تبدیلی محفوظ نہیں ہو سکی۔ کچھ نہیں بدلا۔';

  @override
  String get vmodelNeedsModel =>
      'آواز سے اندراج آن ہے، لیکن پہلے نیچے والا اسپیچ ماڈل چاہیے۔';

  @override
  String get vmodelModelTitle => 'اسپیچ ماڈل';

  @override
  String vmodelModelBody(String size) {
    return 'آواز اسی آلے پر ⁨$size⁩ کے ایک ماڈل سے پہچانی جاتی ہے۔ یہ ایپ کا حصہ نہیں: آپ کے کہنے پر ایک بار Hugging Face سے (یا رسائی نہ ہو تو اس کے مرر سے) ڈاؤن لوڈ ہوتا ہے، اور استعمال سے پہلے جانچا جاتا ہے۔';
  }

  @override
  String get vmodelStatusChecking => 'ماڈل دیکھا جا رہا ہے…';

  @override
  String get vmodelStatusMissing => 'ڈاؤن لوڈ نہیں ہوا۔';

  @override
  String vmodelStatusDownloading(String received, String total) {
    return 'ڈاؤن لوڈ ہو رہا ہے: ⁨$total⁩ میں سے ⁨$received⁩';
  }

  @override
  String vmodelStatusInstalled(String size) {
    return 'ڈاؤن لوڈ اور جانچ مکمل (⁨$size⁩)۔ آواز سے اندراج کنکشن کے بغیر کام کرتا ہے۔';
  }

  @override
  String get vmodelFailedOffline =>
      'ڈاؤن لوڈ ماڈل کے سرور تک نہیں پہنچ سکا۔ کچھ محفوظ نہیں ہوا۔ اپنا کنکشن دیکھیں اور دوبارہ کوشش کریں۔';

  @override
  String get vmodelFailedChecksum =>
      'ڈاؤن لوڈ شدہ فائل توقع کے مطابق نہیں تھی، اس لیے ہٹا دی گئی۔ دوبارہ کوشش کریں۔';

  @override
  String get vmodelFailedStorage =>
      'ماڈل اس آلے پر محفوظ نہیں ہو سکا۔ کچھ جگہ خالی کریں اور دوبارہ کوشش کریں۔';

  @override
  String get vmodelFailedCancelled =>
      'ڈاؤن لوڈ منسوخ ہو گیا۔ کچھ محفوظ نہیں ہوا۔';

  @override
  String get vmodelProgressLabel => 'ڈاؤن لوڈ کی پیش رفت';

  @override
  String vmodelDownload(String size) {
    return 'ماڈل ڈاؤن لوڈ کریں (⁨$size⁩)';
  }

  @override
  String get vmodelCancel => 'ڈاؤن لوڈ منسوخ کریں';

  @override
  String get vmodelDelete => 'ماڈل حذف کریں';

  @override
  String get vmodelConsentTitle => 'اسپیچ ماڈل ڈاؤن لوڈ کریں؟';

  @override
  String get vmodelConsentConfirm => 'ڈاؤن لوڈ کریں';

  @override
  String get vmodelConsentCancel => 'ابھی نہیں';

  @override
  String get vmodelDeleteTitle => 'اسپیچ ماڈل حذف کریں؟';

  @override
  String get vmodelDeleteBody =>
      'ماڈل دوبارہ ڈاؤن لوڈ کرنے تک آواز سے اندراج کام نہیں کرے گا۔ آپ کے کاموں پر کوئی اثر نہیں۔';

  @override
  String get vmodelDeleteConfirm => 'حذف کریں';

  @override
  String get vmodelPrivacyTitle => 'آپ کی آواز کا کیا ہوتا ہے';

  @override
  String get vmodelPrivacyBody =>
      'آڈیو اسی آلے پر متن میں بدلی جاتی ہے اور پھر چھوڑ دی جاتی ہے۔ یہ کبھی محفوظ نہیں ہوتی، کہیں نہیں بھیجی جاتی، اور پس منظر میں کبھی کچھ ریکارڈ نہیں ہوتا۔ صرف وہ الفاظ رکھے جاتے ہیں جو آپ قبول کریں، کام کے متن کے طور پر۔';

  @override
  String get vmodelPanelOff =>
      'آواز سے اندراج بند ہے۔ اسے ترتیبات، آواز سے اندراج میں آن کریں۔ ٹائپ کرنا ہمیشہ کی طرح کام کرتا ہے۔';

  @override
  String get vmodelPanelNoModel =>
      'آواز سے اندراج کو اسپیچ ماڈل چاہیے، جو ابھی ڈاؤن لوڈ نہیں ہوا۔ ٹائپ کرنا ہمیشہ کی طرح کام کرتا ہے۔';

  @override
  String get vmodelPanelOpenSettings => 'آواز کی ترتیبات کھولیں';

  @override
  String get vmodelPaletteCommand => 'آواز سے اندراج کی ترتیبات';

  @override
  String get vmodelLanguageTitle => 'وہ زبان جو آپ بولتے ہیں';

  @override
  String get vmodelLanguageBody =>
      'ہر زبان کا اپنا اسپیچ ماڈل ہے، جو آپ کے کہنے پر الگ سے ڈاؤن لوڈ ہوتا ہے۔';

  @override
  String vmodelLanguageAuto(String language) {
    return 'ایپ کی طرح: ⁨$language⁩';
  }

  @override
  String vmodelLanguageAutoFallback(String language) {
    return 'ایپ کی طرح: ⁨$language⁩ کا کوئی اسپیچ ماڈل نہیں، اس لیے انگریزی استعمال ہوتی ہے';
  }

  @override
  String vmodelLanguageNone(String language) {
    return '⁨$language⁩ کے لیے کوئی اسپیچ ماڈل نہیں: sherpa-onnx، جو آف لائن انجن TaskFlow استعمال کرتا ہے، ابھی اس کا کوئی اسٹریمنگ ماڈل شائع نہیں کرتا۔ بولنے کے لیے دوسری زبان چنیں، یا ٹائپ کریں۔';
  }

  @override
  String get vmodelLanguageLocked =>
      'دوسری زبان چننے سے پہلے ڈاؤن لوڈ مکمل یا منسوخ کریں۔';

  @override
  String vmodelUnderstandsOne(String language) {
    return 'یہ ماڈل ⁨$language⁩ سمجھتا ہے۔';
  }

  @override
  String get vmodelUnderstandsMulti =>
      'یہ ماڈل عربی، چینی، انگریزی، انڈونیشیائی، جاپانی، روسی، تھائی اور ویتنامی سمجھتا ہے۔ یہ بڑا ہے کیونکہ اس میں یہ سب شامل ہیں۔';

  @override
  String vmodelConsentFor(
      String language, String size, String host, String mirror) {
    return 'TaskFlow ⁨$language⁩ کا اسپیچ ماڈل، ⁨$size⁩، ⁨$host⁩ سے ڈاؤن لوڈ کرے گا (یا ⁨$mirror⁩ سے اگر وہاں رسائی نہ ہو)۔ اگر ڈیٹا محدود ہو تو Wi-Fi استعمال کریں۔ اس کے بعد بولی اسی آلے پر پہچانی جاتی ہے: آڈیو کبھی آلے سے باہر نہیں جاتا اور کبھی محفوظ نہیں ہوتا۔ مائیکروفون صرف تب مانگا جاتا ہے جب آپ بولیں دبائیں۔';
  }

  @override
  String get appblockLimitsTitle => 'ایپ بلاکنگ کیا کر سکتی ہے اور کیا نہیں';

  @override
  String get appblockLimitsDoes =>
      'فوکس سیشن کے دوران TaskFlow تقریباً ہر سیکنڈ دیکھتا ہے کہ کون سی ایپ کھلی ہے۔ اگر وہ آپ کی فہرست میں ہو تو ایک نوٹس اسے ڈھانپ دیتا ہے، TaskFlow پر واپسی کے بٹن کے ساتھ۔';

  @override
  String get appblockLimitsDelay =>
      'نوٹس آنے سے پہلے بلاک شدہ ایپ ایک لمحے کے لیے نظر آ سکتی ہے۔';

  @override
  String get appblockLimitsProcess =>
      'یہ تب تک کام کرتا ہے جب تک TaskFlow چل رہا ہو، جسے فوکس ٹائمر چلائے رکھتا ہے۔ اگر Android، TaskFlow کو بند کر دے تو بلاکنگ رک جاتی ہے۔';

  @override
  String get appblockLimitsSites =>
      'کسی بھی براؤزر میں ویب سائٹس بلاک نہیں ہوتیں۔';

  @override
  String get appblockLimitsEscape =>
      'یہ ایک یاد دہانی ہے، تالا نہیں: آپ ہمیشہ سیشن ختم کر سکتے ہیں، استثنا استعمال کر سکتے ہیں، یا سسٹم ترتیبات میں اجازتیں واپس لے سکتے ہیں۔';

  @override
  String get appblockChoose => 'ایپس چنیں';

  @override
  String get appblockPickerTitle => 'بلاک کرنے کے لیے ایپس چنیں';

  @override
  String get appblockPickerBody =>
      'جو ایپس آپ آن کریں وہ فوکس سیشن کے دوران، اور اگر آپ نے شیڈول بنایا ہو تو اس کے دوران بھی، بلاک ہوتی ہیں، جب تک بلاک کرنا آن ہو۔';

  @override
  String get appblockPickerSearch => 'ایپس تلاش کریں';

  @override
  String get appblockPickerClear => 'تلاش صاف کریں';

  @override
  String get appblockPickerLoading => 'ایپس لوڈ ہو رہی ہیں';

  @override
  String get appblockPickerFailed =>
      'اس آلے کی ایپس کی فہرست نہیں بن سکی۔ آپ اب بھی فہرست میں پیکج کا نام لکھ سکتے ہیں۔';

  @override
  String get appblockPickerNoMatch => 'اس تلاش سے کوئی ایپ نہیں ملتی۔';

  @override
  String appblockPickerRow(String label, String package) {
    return '⁨$label⁩ (⁨$package⁩)';
  }

  @override
  String get appblockPickerDone => 'مکمل';

  @override
  String get appblockScreenTitle => 'فی الحال بلاک ہے';

  @override
  String get appblockScreenBody =>
      'یہ ایپ ابھی آپ کی بلاک فہرست میں ہے۔ TaskFlow پر واپس جائیں، یا وہاں سے استثنا کے ساتھ اسے کھولیں۔';

  @override
  String get appblockScreenBack => 'TaskFlow پر واپس';

  @override
  String get appblockScheduleTitle => 'شیڈول کے مطابق بلاک کریں';

  @override
  String get appblockScheduleBody =>
      'ان دنوں اور گھنٹوں میں بھی اپنی فہرست کی ایپس بلاک کریں، فوکس سیشن کے بغیر۔ اوپر بلاک کرنا آن ہونا چاہیے۔';

  @override
  String get appblockScheduleToggle => 'شیڈول استعمال کریں';

  @override
  String get appblockScheduleDays => 'دن';

  @override
  String get appblockScheduleFrom => 'از';

  @override
  String get appblockScheduleUntil => 'تک';

  @override
  String get appblockScheduleOvernight =>
      'اختتام کا وقت آغاز سے پہلے ہے، اس لیے ہر وقفہ آدھی رات کے بعد اگلے دن تک چلتا ہے۔';

  @override
  String get appblockScheduleNoDays => 'کم از کم ایک دن چنیں۔';

  @override
  String get appblockScheduleSame =>
      'آغاز اور اختتام کا وقت ایک ہی ہے، اس لیے شیڈول کچھ بلاک نہیں کرتا۔';

  @override
  String appblockScheduleNow(DateTime time) {
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return 'شیڈول ابھی چل رہا ہے، $timeString تک۔';
  }

  @override
  String appblockScheduleNext(String when) {
    return 'اگلا شیڈول شدہ بلاک: ⁨$when⁩۔';
  }

  @override
  String get appblockScheduleLimit =>
      'شیڈول کے مطابق بلاک کرنا صرف اس وقت کام کرتا ہے جب TaskFlow چل رہا ہو۔ فوکس سیشن کے باہر اسے چلتا رکھنے والا کچھ نہیں، اس لیے Android اسے بند کر سکتا ہے، اور پھر جب تک آپ TaskFlow دوبارہ نہ کھولیں کچھ بلاک نہیں ہوتا۔';

  @override
  String get appblockScheduleLocked =>
      'سخت موڈ بلاک کے دوران شیڈول کو بند رکھتا ہے۔';
}
