// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appName => 'TaskFlow';

  @override
  String get destToday => 'اليوم';

  @override
  String get destInbox => 'صندوق الوارد';

  @override
  String get destTasks => 'المهام';

  @override
  String get destCalendar => 'التقويم';

  @override
  String get destProjects => 'المشاريع';

  @override
  String get destHabits => 'العادات';

  @override
  String get destFocus => 'التركيز';

  @override
  String get destNotes => 'الملاحظات';

  @override
  String get destFinance => 'المالية';

  @override
  String get destAnalytics => 'التحليلات';

  @override
  String get destAutomations => 'الأتمتة';

  @override
  String get destSettings => 'الإعدادات';

  @override
  String get navMore => 'المزيد';

  @override
  String get navPrimaryLabel => 'التنقل الرئيسي';

  @override
  String get navCollapseSidebar => 'طيّ الشريط الجانبي';

  @override
  String get navExpandSidebar => 'توسيع الشريط الجانبي';

  @override
  String navInboxCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مهمة في صندوق الوارد',
      many: '$count مهمة في صندوق الوارد',
      few: '$count مهام في صندوق الوارد',
      two: 'مهمتان في صندوق الوارد',
      one: 'مهمة واحدة في صندوق الوارد',
    );
    return '$_temp0';
  }

  @override
  String get navMoreSheetTitle => 'وجهات أخرى';

  @override
  String get shellSearchHint => 'ابحث في المهام والملاحظات والمشاريع';

  @override
  String get shellSearchClear => 'مسح البحث';

  @override
  String get shellNewAction => 'جديد';

  @override
  String get shellCaptureTitle => 'إضافة سريعة';

  @override
  String get shellCaptureBody => 'ستتوفر الإضافة السريعة في مرحلة لاحقة.';

  @override
  String get shellCaptureClose => 'إغلاق';

  @override
  String get todayTitle => 'اليوم';

  @override
  String todayDate(DateTime date) {
    final intl.DateFormat dateDateFormat =
        intl.DateFormat.MMMMEEEEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String get todayOverdue => 'متأخرة';

  @override
  String get todayDueToday => 'مستحقة اليوم';

  @override
  String todayTaskCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مهمة',
      many: '$count مهمة',
      few: '$count مهام',
      two: 'مهمتان',
      one: 'مهمة واحدة',
    );
    return '$_temp0';
  }

  @override
  String todayDueOn(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'مستحقة في $dateString';
  }

  @override
  String get todayEmptyNewTitle => 'يومك يبدأ من هنا';

  @override
  String get todayEmptyNew =>
      'تعرض صفحة اليوم ما يحين موعده الآن وما تأخّر. أضف مهمة في الأعلى وستظهر هنا.';

  @override
  String get todayEmptyNothingDueTitle => 'لا شيء مستحق اليوم';

  @override
  String get todayEmptyNothingDue =>
      'لا توجد مهمة مستحقة اليوم ولا مهام متأخرة. تظهر المهام ذات تاريخ الاستحقاق هنا في يومها.';

  @override
  String get todayAllDoneTitle => 'أنجزت كل شيء اليوم';

  @override
  String get todayAllDone => 'اكتملت كل المهام التي كان موعدها اليوم.';

  @override
  String get todayLoadErrorTitle => 'تعذّر تحميل صفحة اليوم';

  @override
  String get todayLoadError =>
      'مهامك بأمان. حاول مرة أخرى، وإذا تكرر الأمر فأعد تشغيل TaskFlow.';

  @override
  String get todayRetry => 'حاول مرة أخرى';

  @override
  String get todayQuickAddLabel => 'أضف مهمة مستحقة اليوم';

  @override
  String get todayQuickAddHint => 'أضف مهمة مستحقة اليوم';

  @override
  String get todayQuickAddButton => 'إضافة';

  @override
  String get todayQuickAddFailed => 'تعذّرت إضافة المهمة.';

  @override
  String get todayCompleteFailed => 'تعذّر تحديث المهمة.';

  @override
  String priorityLabel(String level) {
    return 'الأولوية: ⁨$level⁩';
  }

  @override
  String get priorityVeryHigh => 'عالية جدًا';

  @override
  String get priorityHigh => 'عالية';

  @override
  String get priorityMedium => 'متوسطة';

  @override
  String get priorityLow => 'منخفضة';

  @override
  String get priorityVeryLow => 'منخفضة جدًا';

  @override
  String get placeholderComingSoon => 'ستتوفر هذه المنطقة في مرحلة لاحقة.';

  @override
  String get settingsAboutTitle => 'حول التطبيق';

  @override
  String settingsVersionRow(String version) {
    return 'الإصدار ⁨$version⁩';
  }

  @override
  String get spikeNotifTitle => 'فحص الإشعارات';

  @override
  String get spikeNotifIntro =>
      'فحص للمطورين لتذكيرات تعمل أثناء إغلاق TaskFlow. جدول تذكيرًا ثم أغلق التطبيق تمامًا.';

  @override
  String get spikeRequestPermission => 'طلب الإذن';

  @override
  String get spikeFireIn10s => 'ذكّرني بعد 10 ثوانٍ';

  @override
  String get spikeFireIn2m => 'ذكّرني بعد دقيقتين';

  @override
  String get spikeCancelAll => 'إلغاء التذكيرات المجدولة';

  @override
  String get spikeActionOpen => 'فتح';

  @override
  String get spikeActionDone => 'تم';

  @override
  String get spikeReminderTitle => 'تذكير تجريبي من TaskFlow';

  @override
  String get spikeReminderBody =>
      'إذا كنت تقرأ هذا والتطبيق مغلق، فالجدولة تعمل.';

  @override
  String spikePermissionResult(String result) {
    return 'الإذن: ⁨$result⁩';
  }

  @override
  String spikeScheduled(String time, int count) {
    return 'تمت الجدولة في ⁨$time⁩. قيد الانتظار: $count.';
  }

  @override
  String spikeCancelled(int count) {
    return 'تم الإلغاء. قيد الانتظار: $count.';
  }

  @override
  String spikeActivated(String location, String action) {
    return 'فُتح من تذكير: ⁨$location⁩، الإجراء: ⁨$action⁩';
  }

  @override
  String get spikeActionNone => 'لا شيء';

  @override
  String spikeError(String message) {
    return 'فشل: ⁨$message⁩';
  }

  @override
  String get bootstrapErrorTitle => 'تعذّر تشغيل TaskFlow';

  @override
  String get bootstrapErrorBody =>
      'تعذّر فتح قاعدة البيانات. لم يتغير شيء. حاول مرة أخرى، وإذا تكرر الأمر فأعد تشغيل جهازك.';

  @override
  String get routeNotFoundTitle => 'الصفحة غير موجودة';

  @override
  String get routeUnavailableTitle => 'لم يعد هذا متاحًا';

  @override
  String get routeUnavailableBody => 'ربما حُذف، أو أن الرابط قديم.';

  @override
  String get routeUnavailableGoToTasks => 'الذهاب إلى المهام';

  @override
  String get routeUnavailableGoToProjects => 'الذهاب إلى المشاريع';

  @override
  String routeNotFoundBody(String location) {
    return 'لا توجد صفحة في ⁨$location⁩.';
  }

  @override
  String get commonClose => 'إغلاق';

  @override
  String get commonUnsavedTitle => 'تجاهل تغييراتك؟';

  @override
  String get commonUnsavedMessage =>
      'لديك تغييرات غير محفوظة. إذا غادرت الآن فستُفقد.';

  @override
  String get commonUnsavedDiscard => 'تجاهل';

  @override
  String get commonUnsavedKeepEditing => 'متابعة التعديل';

  @override
  String get commonUnsavedSave => 'حفظ';

  @override
  String get commonLoading => 'جارٍ التحميل';

  @override
  String get commonDismiss => 'إخفاء';

  @override
  String get commonBackToTasks => 'العودة إلى المهام';

  @override
  String get commonBackToProjects => 'الرجوع إلى المشاريع';

  @override
  String get errorGenericTitle => 'تعذّر تحميل هذه الشاشة';

  @override
  String get errorGenericBody =>
      'بياناتك بأمان. حاول مرة أخرى، وإذا تكرر الأمر فأعد تشغيل TaskFlow.';

  @override
  String get errorComponentTitle => 'تعذّر تحميل هذا الجزء';

  @override
  String get errorRetry => 'حاول مرة أخرى';

  @override
  String get errorRetrying => 'تجري المحاولة مرة أخرى';

  @override
  String get errorGoBack => 'رجوع';

  @override
  String get errorWriteFailed => 'تعذّر حفظ هذا التغيير، وتمت إعادته كما كان.';

  @override
  String get undoAction => 'تراجع';

  @override
  String get undoDone => 'تم التراجع.';

  @override
  String get undoChanged => 'تغيّر هذا العنصر بعد ذلك، لذا تم تخطي التراجع.';

  @override
  String get undoExpired => 'فات أوان التراجع عن ذلك.';

  @override
  String get undoTagNameTaken =>
      'يوجد الآن وسم بهذا الاسم، لذا تم تخطي التراجع.';

  @override
  String get undoFailed => 'تعذّر التراجع عن هذا التغيير.';

  @override
  String get recurrenceTitle => 'المهام المتكررة';

  @override
  String get remindersChannelName => 'التذكيرات';

  @override
  String get remindersChannelDescription => 'تذكيرات المهام والعادات';

  @override
  String get settingsAppearanceTitle => 'المظهر';

  @override
  String get settingsDataTitle => 'البيانات والنسخ الاحتياطي';

  @override
  String get settingsDataRowTitle => 'النسخ الاحتياطي والاستيراد';

  @override
  String get settingsDataRowBody =>
      'انسخ احتياطيًا، واستعد، وأحضر البيانات من التطبيق القديم.';

  @override
  String get settingsDataRowBackupFailed =>
      'لم يكتمل آخر نسخ احتياطي تلقائي. افتح لرؤية التفاصيل.';

  @override
  String get dataBackupBackToSettings => 'الرجوع إلى الإعدادات';

  @override
  String get dataBackupTitle => 'البيانات والنسخ الاحتياطي';

  @override
  String get backupSectionTitle => 'النسخ الاحتياطية';

  @override
  String backupLocation(String path) {
    return 'تُحفظ النسخ الاحتياطية على هذا الجهاز في ⁨$path⁩.';
  }

  @override
  String backupKeepNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'يحتفظ TaskFlow بأحدث $count نسخة احتياطية.',
      many: 'يحتفظ TaskFlow بأحدث $count نسخة احتياطية.',
      few: 'يحتفظ TaskFlow بأحدث $count نسخ احتياطية.',
      two: 'يحتفظ TaskFlow بأحدث نسختين احتياطيتين.',
      one: 'يحتفظ TaskFlow بأحدث نسخة احتياطية.',
    );
    return '$_temp0';
  }

  @override
  String backupLastBackup(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'آخر نسخة احتياطية: $dateString';
  }

  @override
  String get backupNever => 'لا توجد نسخة احتياطية بعد.';

  @override
  String backupNoticeAge(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days يوم',
      many: '$days يومًا',
      few: '$days أيام',
      two: 'يومين',
      one: 'يوم واحد',
    );
    return 'آخر نسخة احتياطية قبل $_temp0.';
  }

  @override
  String backupNoticeAgeLocal(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days يوم',
      many: '$days يومًا',
      few: '$days أيام',
      two: 'يومين',
      one: 'يوم واحد',
    );
    return 'آخر نسخة احتياطية قبل $_temp0. بياناتك موجودة على هذا الجهاز فقط.';
  }

  @override
  String get backupNoticeNeverLocal =>
      'لا توجد نسخة احتياطية بعد. بياناتك موجودة على هذا الجهاز فقط.';

  @override
  String get backupNoticeLater => 'ليس الآن';

  @override
  String backupAutoLabel(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'كل $days يوم',
      many: 'كل $days يومًا',
      few: 'كل $days أيام',
      two: 'كل يومين',
      one: 'كل يوم',
    );
    return 'نسخ احتياطي تلقائي $_temp0';
  }

  @override
  String backupAutoFailed(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'لم يكتمل النسخ الاحتياطي التلقائي في $dateString. سيحاول TaskFlow مرة أخرى غدًا.';
  }

  @override
  String get backupNowButton => 'انسخ احتياطيًا الآن';

  @override
  String get backupExportButton => 'تصدير إلى ملف';

  @override
  String get backupRestoreFileButton => 'استعادة من ملف';

  @override
  String get backupBusyBackingUp => 'جارٍ النسخ الاحتياطي';

  @override
  String get backupBusyExporting => 'جارٍ تجهيز التصدير';

  @override
  String get backupBusyRestoring => 'جارٍ الاستعادة. لا تغلق التطبيق.';

  @override
  String get backupListTitle => 'النسخ الاحتياطية على هذا الجهاز';

  @override
  String get backupEmptyTitle => 'لا توجد نسخ احتياطية بعد';

  @override
  String get backupEmptyBody => 'انسخ احتياطيًا الآن لإنشاء أول نسخة.';

  @override
  String backupEntryWhen(DateTime date, DateTime time) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return '$dateString في $timeString';
  }

  @override
  String get backupVerified => 'تم التحقق';

  @override
  String get backupDamaged => 'تالفة';

  @override
  String get backupRestoreButton => 'استعادة';

  @override
  String get backupRestoreDamagedReason =>
      'هذه النسخة الاحتياطية تالفة ولا يمكن استعادتها.';

  @override
  String get backupLoadError => 'تعذّرت قراءة قائمة النسخ الاحتياطية.';

  @override
  String sizeBytes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count بايت',
      many: '$count بايتًا',
      few: '$count بايتات',
      two: 'بايتان',
      one: 'بايت واحد',
    );
    return '$_temp0';
  }

  @override
  String sizeKilobytes(String value) {
    return '⁨$value⁩ ك.ب';
  }

  @override
  String sizeMegabytes(String value) {
    return '⁨$value⁩ م.ب';
  }

  @override
  String get noticeBackedUp => 'تم حفظ النسخة الاحتياطية.';

  @override
  String get noticeBackupFailed =>
      'تعذّر حفظ النسخة الاحتياطية. بياناتك لم تتغير.';

  @override
  String get noticeExported => 'تم تصدير النسخة الاحتياطية.';

  @override
  String get noticeExportFailed =>
      'تعذّر حفظ الملف. اختر موقعًا آخر وحاول مرة أخرى.';

  @override
  String noticeRestored(int count, DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count سجل',
      many: '$count سجلًا',
      few: '$count سجلات',
      two: 'سجلين',
      one: 'سجل واحد',
    );
    return 'تمت استعادة $_temp0 من النسخة الاحتياطية بتاريخ $dateString.';
  }

  @override
  String get noticeRestoreFailed => 'لم تكتمل الاستعادة. لم تتغير بياناتك.';

  @override
  String get noticeSafetyFailed =>
      'توقفت الاستعادة: تعذّر أخذ نسخة احتياطية من بياناتك الحالية أولًا. لم تتغير بياناتك.';

  @override
  String get noticeOpenFailed => 'تعذّر فتح الملف.';

  @override
  String get noticeFileTooLarge =>
      'هذا الملف كبير جدًا ليكون نسخة احتياطية من TaskFlow. لم يتغير شيء.';

  @override
  String get backupRejectCorrupt => 'هذا الملف تالف ولا يمكن قراءته.';

  @override
  String get backupRejectNotABackup => 'هذا ليس ملف نسخة احتياطية من TaskFlow.';

  @override
  String get backupRejectNewer =>
      'أُنشئت هذه النسخة الاحتياطية بإصدار أحدث من TaskFlow. حدّث التطبيق لاستعادتها.';

  @override
  String get backupRejectChecksum =>
      'فشلت هذه النسخة الاحتياطية في فحص السلامة. الملف تالف أو جرى تعديله.';

  @override
  String get backupRejectInconsistent =>
      'هذه النسخة الاحتياطية لا تناسب هذا الإصدار من TaskFlow.';

  @override
  String get backupRejectRejected => 'تعذّر تطبيق هذه النسخة الاحتياطية.';

  @override
  String backupRejectedNothingChanged(String reason) {
    return '⁨$reason⁩ لم يتغير شيء.';
  }

  @override
  String get restoreDialogTitle => 'استبدال كل البيانات على هذا الجهاز؟';

  @override
  String restoreDialogBody(DateTime date, int count) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count سجل',
      many: '$count سجلًا',
      few: '$count سجلات',
      two: 'سجلين',
      one: 'سجل واحد',
    );
    return 'سيُستبدل كل ما في TaskFlow على هذا الجهاز بالنسخة الاحتياطية بتاريخ $dateString، وتحتوي على $_temp0. وسيختفي كل ما أضفته أو غيّرته منذ ذلك الوقت.';
  }

  @override
  String get restoreDialogSafety =>
      'قبل استبدال أي شيء، يحفظ TaskFlow تلقائيًا نسخة احتياطية من بياناتك الحالية، حتى تتمكن من العودة.';

  @override
  String restoreDialogTypePrompt(String word) {
    return 'اكتب \"⁨$word⁩\" للتأكيد';
  }

  @override
  String get restoreConfirmWord => 'استعادة';

  @override
  String get restoreDialogDisabledReason =>
      'اكتب الكلمة أعلاه لتفعيل هذا الزر.';

  @override
  String get restoreDialogConfirm => 'استبدال كل البيانات';

  @override
  String get dialogCancel => 'إلغاء';

  @override
  String get importSectionTitle => 'الاستيراد من TaskFlow القديم';

  @override
  String get importIntro =>
      'اختر ملف التصدير من التطبيق القديم. سترى بالضبط ما سيتغير قبل حفظ أي شيء.';

  @override
  String get importChooseButton => 'اختيار ملف';

  @override
  String get importPickerTitle => 'اختر ملف تصدير من TaskFlow';

  @override
  String get importReading => 'جارٍ قراءة الملف';

  @override
  String get importErrNotJson =>
      'هذا الملف ليس تصديرًا من TaskFlow: تعذّرت قراءته بصيغة JSON.';

  @override
  String get importErrNotGzip =>
      'يبدو هذا الملف مضغوطًا لكن تعذّر فك ضغطه. قد يكون تالفًا.';

  @override
  String get importErrNotAnObject =>
      'هذا الملف ليس تصديرًا من TaskFlow: لا يحتوي على كائن بيانات.';

  @override
  String get importErrMissingVersion =>
      'ليس لهذا الملف إصدار تصدير، لذا فهو ليس تصديرًا من TaskFlow.';

  @override
  String get importErrUnsupportedVersion =>
      'لهذا التصدير إصدار لا يستطيع هذا التطبيق قراءته. صدّر مرة أخرى من التطبيق القديم.';

  @override
  String get importErrMissingTasks =>
      'ليس في هذا الملف قسم للمهام، لذا فهو ليس تصديرًا كاملًا من TaskFlow.';

  @override
  String get importErrWrongCollectionType =>
      'أحد أقسام هذا الملف له شكل خاطئ. قد يكون الملف تالفًا.';

  @override
  String get importErrTooLarge =>
      'هذا الملف أكبر بكثير من أي تصدير من TaskFlow ولم يُفتح.';

  @override
  String get importErrUnknown => 'تعذّر فتح الملف.';

  @override
  String get importErrNothingChanged => 'لم يتغير شيء.';

  @override
  String get importRunFailedTitle => 'تعذّر بدء الاستيراد';

  @override
  String get importRunFailedBody =>
      'لم يُحفظ شيء. بياناتك لم تتغير. حاول مرة أخرى، وإذا تكرر الأمر فأعد تشغيل TaskFlow.';

  @override
  String get importChooseAnother => 'اختيار ملف آخر';

  @override
  String get importCheckingTitle => 'جارٍ فحص ما سيتغير';

  @override
  String get importCancel => 'إلغاء';

  @override
  String get importPhasePlanning => 'جارٍ قراءة السجلات';

  @override
  String get importPhaseArchiving => 'جارٍ حفظ نسخة من الملف';

  @override
  String get importPhaseWriting => 'جارٍ حفظ السجلات';

  @override
  String get importPhaseReconciling => 'جارٍ فحص أرصدة الحسابات';

  @override
  String get importPhaseCommitting => 'جارٍ الإنهاء';

  @override
  String importProgressCount(int done, int total) {
    return '$done من $total';
  }

  @override
  String get importReviewTitle => 'جاهز للاستيراد';

  @override
  String importFileLine(String name, String size) {
    return '⁨$name⁩، ⁨$size⁩';
  }

  @override
  String importExportedOn(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'تاريخ التصدير: $dateString';
  }

  @override
  String importExportVersion(int version) {
    return 'إصدار التصدير $version';
  }

  @override
  String importReadCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count سجل في الملف',
      many: '$count سجلًا في الملف',
      few: '$count سجلات في الملف',
      two: 'سجلان في الملف',
      one: 'سجل واحد في الملف',
    );
    return '$_temp0';
  }

  @override
  String importDeferred(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count سجل تخص',
      many: '$count سجلًا تخص',
      few: '$count سجلات تخص',
      two: 'سجلان يخصان',
      one: 'سجل واحد يخص',
    );
    return '$_temp0 ميزات ستتوفر في مرحلة لاحقة. تبقى في ملفك الأصلي ولا تُستورد الآن.';
  }

  @override
  String get importChangesTitle => 'ما الذي سيتغير';

  @override
  String get importRecordsTitle => 'السجلات';

  @override
  String importCountNew(int count) {
    return '$count جديد';
  }

  @override
  String importCountUpdated(int count) {
    return '$count محدّث';
  }

  @override
  String importCountUnchanged(int count) {
    return '$count دون تغيير';
  }

  @override
  String importCountSkipped(int count) {
    return '$count متخطّى';
  }

  @override
  String importWarningsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count تحذير',
      many: '$count تحذيرًا',
      few: '$count تحذيرات',
      two: 'تحذيران',
      one: 'تحذير واحد',
      zero: 'لا توجد تحذيرات',
    );
    return '$_temp0';
  }

  @override
  String importWarningsMore(int count) {
    return 'و$count أخرى، مذكورة في التقرير المحفوظ';
  }

  @override
  String importMissingFromFile(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count سجل مستورد سابقًا غير موجود في هذا الملف. وهي محفوظة.',
      many: '$count سجلًا مستوردًا سابقًا غير موجود في هذا الملف. وهي محفوظة.',
      few: '$count سجلات مستوردة سابقًا غير موجودة في هذا الملف. وهي محفوظة.',
      two: 'سجلان مستوردان سابقًا غير موجودين في هذا الملف. وهما محفوظان.',
      one: 'سجل واحد مستورد سابقًا غير موجود في هذا الملف. وهو محفوظ.',
    );
    return '$_temp0';
  }

  @override
  String get importAllUnchangedTitle => 'كل شيء مستورد بالفعل';

  @override
  String importAllUnchangedBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'كل السجلات الـ$count',
      many: 'كل السجلات الـ$count',
      few: 'كل السجلات الـ$count',
      two: 'السجلان',
      one: 'السجل الواحد',
    );
    return '$_temp0 في هذا الملف موجود بالفعل في TaskFlow ولم يتغير. لا يوجد ما يُستورد.';
  }

  @override
  String get importNothingNewTitle => 'لا جديد للاستيراد';

  @override
  String get importNothingNewBody =>
      'كل سجل في هذا الملف موجود بالفعل في TaskFlow، أو حُذف أو عُدّل هنا ويُترك كما هو.';

  @override
  String get importConfirmButton => 'استيراد';

  @override
  String get importDoneButton => 'تم';

  @override
  String get importConfirmTitle => 'الاستيراد إلى TaskFlow؟';

  @override
  String importConfirmBody(int created, int updated) {
    String _temp0 = intl.Intl.pluralLogic(
      created,
      locale: localeName,
      other: '$created سجل جديد',
      many: '$created سجلًا جديدًا',
      few: '$created سجلات جديدة',
      two: 'سجلان جديدان',
      one: 'سجل جديد واحد',
    );
    String _temp1 = intl.Intl.pluralLogic(
      updated,
      locale: localeName,
      other: '$updated سجل محدّث',
      many: '$updated سجلًا محدّثًا',
      few: '$updated سجلات محدّثة',
      two: 'سجلان محدّثان',
      one: 'سجل محدّث واحد',
    );
    return 'سيُحفظ $_temp0 و$_temp1. تبقى بياناتك الحالية. وإذا حدث أي خطأ فلن يُحفظ شيء.';
  }

  @override
  String get importRunningTitle => 'جارٍ الاستيراد';

  @override
  String get importResultDoneTitle => 'اكتمل الاستيراد';

  @override
  String get importResultDoneBody => 'تم حفظ بياناتك.';

  @override
  String get importResultFailedTitle => 'فشل الاستيراد';

  @override
  String get importResultFailedBody => 'لم يُحفظ شيء. بياناتك لم تتغير.';

  @override
  String get importResultCancelledTitle => 'أُلغي الاستيراد';

  @override
  String get importResultCancelledBody => 'لم يُحفظ شيء. بياناتك لم تتغير.';

  @override
  String get importBlockedTitle => 'توقف الاستيراد: الأرصدة غير متطابقة';

  @override
  String importBlockedBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'هناك $count حساب أرصدتها لا تطابق',
      many: 'هناك $count حسابًا أرصدتها لا تطابق',
      few: 'هناك $count حسابات أرصدتها لا تطابق',
      two: 'هناك حسابان رصيداهما لا يطابقان',
      one: 'هناك حساب واحد رصيده لا يطابق',
    );
    return '$_temp0 التطبيق القديم. لم يُحفظ شيء.';
  }

  @override
  String get importBlockedHelp =>
      'السبب المعتاد أن سجلًا في التطبيق القديم تعذّر استيراده بدقة، مثل مبلغ فيه كسور من السنت. أغلق هذه النافذة وأصلح ذلك في التطبيق القديم، أو استورد على أي حال إن كنت تفهم الفرق.';

  @override
  String get importBlockedClose => 'إغلاق';

  @override
  String get importOverrideButton => 'استيراد على أي حال';

  @override
  String get importOverrideTitle => 'الاستيراد رغم عدم تطابق الأرصدة؟';

  @override
  String get importOverrideBody =>
      'بعد هذا الاستيراد ستختلف الأرصدة المعلّمة بعدم التطابق عن التطبيق القديم. ستُحفظ كما هي، وسيسجّل التقرير أنك اخترت ذلك. هذا ليس الخيار الموصى به.';

  @override
  String get importOverrideAck => 'أفهم أن الأرصدة لن تطابق التطبيق القديم';

  @override
  String get importOverrideDisabledReason =>
      'ضع علامة في المربع أعلاه لتفعيل هذا الزر.';

  @override
  String get importOverrideConfirm => 'استيراد على أي حال';

  @override
  String get reconTitle => 'أرصدة الحسابات';

  @override
  String reconAccountFallback(int number) {
    return 'الحساب $number';
  }

  @override
  String get reconStatusMatch => 'يطابق التطبيق القديم';

  @override
  String get reconStatusDrift =>
      'يطابق، لكن الرصيد المحفوظ في التطبيق القديم كان خاطئًا';

  @override
  String get reconStatusMismatch => 'لا يطابق التطبيق القديم';

  @override
  String get reconStatusMismatchRounding => 'لا يطابق: فرق في التقريب';

  @override
  String reconDetail(String tf, String old) {
    return 'TaskFlow: ⁨$tf⁩. مجموع سجلات التطبيق القديم: ⁨$old⁩.';
  }

  @override
  String reconDetailDrift(String tf, String stored, String old) {
    return 'TaskFlow: ⁨$tf⁩. أظهر التطبيق القديم ⁨$stored⁩ لكن مجموع سجلاته هو ⁨$old⁩.';
  }

  @override
  String get reconUnknown => 'مبلغ تعذّر حسابه';

  @override
  String reconSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تعذّر استيراد $count سجل لهذا الحساب.',
      many: 'تعذّر استيراد $count سجلًا لهذا الحساب.',
      few: 'تعذّر استيراد $count سجلات لهذا الحساب.',
      two: 'تعذّر استيراد سجلين لهذا الحساب.',
      one: 'تعذّر استيراد سجل واحد لهذا الحساب.',
    );
    return '$_temp0';
  }

  @override
  String get reportSaveJson => 'حفظ التقرير (JSON)';

  @override
  String get reportSaveText => 'حفظ التقرير (نص)';

  @override
  String get reportSavePickerTitle => 'حفظ تقرير الاستيراد';

  @override
  String get reportSaved => 'تم حفظ التقرير.';

  @override
  String get reportSaveFailed => 'تعذّر حفظ التقرير.';

  @override
  String get tableAreas => 'المجالات';

  @override
  String get tableProjects => 'المشاريع';

  @override
  String get tableTasks => 'المهام';

  @override
  String get tableSubtasks => 'المهام الفرعية';

  @override
  String get tableTags => 'الوسوم';

  @override
  String get tableTaskTags => 'روابط الوسوم';

  @override
  String get tableRecurrenceRules => 'قواعد التكرار';

  @override
  String get tableRecurrenceOverrides => 'استثناءات التكرار';

  @override
  String get tableHabits => 'العادات';

  @override
  String get tableHabitCompletions => 'تسجيلات العادات';

  @override
  String get tableHabitSkips => 'العادات المتخطّاة';

  @override
  String get tableAccounts => 'الحسابات';

  @override
  String get tableFinanceCategories => 'فئات المالية';

  @override
  String get tableTransactions => 'المعاملات';

  @override
  String get tableTransfers => 'التحويلات';

  @override
  String get tasklistTitle => 'المهام';

  @override
  String get tasklistTabsLabel => 'العروض الذكية';

  @override
  String get tasklistTabAll => 'الكل';

  @override
  String get tasklistTabInbox => 'صندوق الوارد';

  @override
  String get tasklistTabToday => 'اليوم';

  @override
  String get tasklistTabUpcoming => 'القادمة';

  @override
  String get tasklistTabAnytime => 'في أي وقت';

  @override
  String get tasklistTabSomeday => 'يومًا ما';

  @override
  String get tasklistSearchHint => 'ابحث في المهام';

  @override
  String get tasklistSearchLabel => 'ابحث في المهام ضمن هذا العرض';

  @override
  String get tasklistSearchClear => 'مسح البحث';

  @override
  String get tasklistFilterProject => 'المشروع';

  @override
  String get tasklistFilterTag => 'الوسم';

  @override
  String get tasklistFilterPriority => 'الأولوية';

  @override
  String get tasklistFilterStatus => 'الحالة';

  @override
  String tasklistFilterProjectActive(String name) {
    return 'المشروع: ⁨$name⁩';
  }

  @override
  String tasklistFilterTagActive(String name) {
    return 'الوسم: ⁨$name⁩';
  }

  @override
  String tasklistFilterPriorityActive(String names) {
    return 'الأولوية: ⁨$names⁩';
  }

  @override
  String tasklistFilterStatusActive(String names) {
    return 'الحالة: ⁨$names⁩';
  }

  @override
  String tasklistFilterRemove(String filter) {
    return 'إزالة عامل التصفية ⁨$filter⁩';
  }

  @override
  String get tasklistFilterClearAll => 'مسح عوامل التصفية';

  @override
  String get tasklistFilters => 'عوامل التصفية';

  @override
  String tasklistFiltersCount(int count) {
    return 'عوامل التصفية ($count)';
  }

  @override
  String get tasklistMoreMenu => 'المزيد من خيارات المهام';

  @override
  String get tasklistNoProject => 'بلا مشروع';

  @override
  String get tasklistNoTag => 'بلا وسم';

  @override
  String get tasklistPickerSearch => 'بحث';

  @override
  String get tasklistPickerSearchLabel => 'ابحث في القائمة';

  @override
  String get tasklistPickerNoResults => 'لا شيء يطابق هذا البحث.';

  @override
  String get tasklistPickerEmpty => 'لا يوجد شيء للاختيار بعد.';

  @override
  String get tasklistPickerDone => 'تم';

  @override
  String get tasklistPickProjectLabel => 'اختر مشروعًا';

  @override
  String get tasklistPickTag => 'اختر وسمًا';

  @override
  String get tasklistPickPriority => 'اختر أولوية';

  @override
  String get tasklistPickStatus => 'اختر حالة';

  @override
  String get tasklistStatusCompleted => 'مكتملة';

  @override
  String get tasklistStatusInProgress => 'قيد التنفيذ';

  @override
  String get tasklistStatusPending => 'قيد الانتظار';

  @override
  String get tasklistStatusNotStarted => 'لم تبدأ';

  @override
  String get tasklistStatusOnHold => 'معلّقة';

  @override
  String get tasklistStatusCancelled => 'ملغاة';

  @override
  String tasklistSortBy(String name) {
    return 'الترتيب: ⁨$name⁩';
  }

  @override
  String get tasklistSortMenu => 'ترتيب الفرز';

  @override
  String get tasklistSortManual => 'يدوي';

  @override
  String get tasklistSortDue => 'تاريخ الاستحقاق';

  @override
  String get tasklistSortPriority => 'الأولوية';

  @override
  String get tasklistSortTitle => 'العنوان';

  @override
  String get tasklistSortEdited => 'آخر تعديل';

  @override
  String tasklistGroupBy(String name) {
    return 'التجميع: ⁨$name⁩';
  }

  @override
  String get tasklistGroupMenu => 'التجميع';

  @override
  String get tasklistGroupNone => 'بلا تجميع';

  @override
  String get tasklistGroupDue => 'تاريخ الاستحقاق';

  @override
  String get tasklistGroupProject => 'المشروع';

  @override
  String get tasklistGroupPriority => 'الأولوية';

  @override
  String get tasklistGroupTag => 'الوسم';

  @override
  String get tasklistGroupOverdue => 'متأخرة';

  @override
  String get tasklistGroupToday => 'اليوم';

  @override
  String get tasklistGroupTomorrow => 'غدًا';

  @override
  String get tasklistGroupThisWeek => 'هذا الأسبوع';

  @override
  String get tasklistGroupLater => 'لاحقًا';

  @override
  String get tasklistGroupNoDate => 'بلا تاريخ';

  @override
  String tasklistCollapseGroup(String name) {
    return 'طيّ ⁨$name⁩';
  }

  @override
  String tasklistExpandGroup(String name) {
    return 'توسيع ⁨$name⁩';
  }

  @override
  String get tasklistDensityCompact => 'استخدام صفوف مضغوطة';

  @override
  String get tasklistDensityComfortable => 'استخدام صفوف مريحة';

  @override
  String get tasklistAddLabel => 'أضف مهمة';

  @override
  String get tasklistAddButton => 'إضافة';

  @override
  String get tasklistAddFailed => 'تعذّرت إضافة المهمة.';

  @override
  String get tasklistAddHint => 'أضف مهمة إلى صندوق الوارد';

  @override
  String get tasklistAddHintToday => 'أضف مهمة مستحقة اليوم';

  @override
  String get tasklistAddHintUpcoming => 'أضف مهمة مستحقة غدًا';

  @override
  String get tasklistAddHintAnytime => 'أضف مهمة للوقت المناسب لاحقًا';

  @override
  String get tasklistAddHintSomeday => 'أضف مهمة ليومٍ ما';

  @override
  String get tasklistAddHintInbox => 'أضف مهمة إلى صندوق الوارد';

  @override
  String get tasklistDueToday => 'اليوم';

  @override
  String get tasklistDueTomorrow => 'غدًا';

  @override
  String tasklistDueInDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'بعد $count يوم',
      many: 'بعد $count يومًا',
      few: 'بعد $count أيام',
      two: 'بعد يومين',
      one: 'بعد يوم',
    );
    return '$_temp0';
  }

  @override
  String tasklistDueOverdue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'متأخرة $count يوم',
      many: 'متأخرة $count يومًا',
      few: 'متأخرة $count أيام',
      two: 'متأخرة يومين',
      one: 'متأخرة يومًا واحدًا',
    );
    return '$_temp0';
  }

  @override
  String tasklistEstimateH(int hours) {
    return '$hours س';
  }

  @override
  String tasklistEstimateM(int minutes) {
    return '$minutes د';
  }

  @override
  String tasklistEstimateHM(int hours, int minutes) {
    return '$hours س $minutes د';
  }

  @override
  String tasklistMoreTags(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count وسم آخر',
      many: '$count وسمًا آخر',
      few: '$count وسوم أخرى',
      two: 'وسمان آخران',
      one: 'وسم آخر',
    );
    return '$_temp0';
  }

  @override
  String tasklistSubtasksDone(int done, int total) {
    return 'اكتملت $done من $total مهام فرعية';
  }

  @override
  String get tasklistPinned => 'مثبّتة';

  @override
  String get tasklistCompleted => 'مكتملة';

  @override
  String tasklistCompleteLabel(String title) {
    return 'إكمال ⁨$title⁩';
  }

  @override
  String tasklistReopenLabel(String title) {
    return 'إعادة فتح ⁨$title⁩';
  }

  @override
  String tasklistSelectLabel(String title) {
    return 'تحديد ⁨$title⁩';
  }

  @override
  String tasklistDragHandle(String title) {
    return 'اسحب لإعادة ترتيب ⁨$title⁩';
  }

  @override
  String get tasklistMore => 'المزيد من الإجراءات';

  @override
  String get tasklistRowMenu => 'إجراءات المهمة';

  @override
  String get tasklistActionOpen => 'فتح';

  @override
  String get tasklistActionComplete => 'إكمال';

  @override
  String get tasklistActionReopen => 'إعادة فتح';

  @override
  String get tasklistActionDue => 'تحديد تاريخ الاستحقاق';

  @override
  String get tasklistActionPriority => 'تحديد الأولوية';

  @override
  String get tasklistActionProject => 'نقل إلى مشروع';

  @override
  String get tasklistActionTag => 'إضافة وسم';

  @override
  String get tasklistActionPin => 'تثبيت';

  @override
  String get tasklistActionUnpin => 'إلغاء التثبيت';

  @override
  String get tasklistActionSomeday => 'نقل إلى «يومًا ما»';

  @override
  String get tasklistActionUnSomeday => 'إخراج من «يومًا ما»';

  @override
  String get tasklistActionDuplicate => 'تكرار';

  @override
  String get tasklistActionMoveUp => 'نقل لأعلى';

  @override
  String get tasklistActionMoveDown => 'نقل لأسفل';

  @override
  String get tasklistActionSelect => 'تحديد';

  @override
  String get tasklistActionDelete => 'حذف';

  @override
  String get tasklistMoveUnavailable =>
      'لا توجد مهمة في المشروع نفسه لتجاوزها.';

  @override
  String get tasklistCompletedToast => 'اكتملت المهمة.';

  @override
  String get tasklistReopenedToast => 'أُعيد فتح المهمة.';

  @override
  String get tasklistPinnedToast => 'تم تثبيت المهمة.';

  @override
  String get tasklistUnpinned => 'أُلغي تثبيت المهمة.';

  @override
  String get tasklistDuplicated => 'تم تكرار المهمة.';

  @override
  String tasklistDueSet(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تم تحديث تاريخ الاستحقاق لـ$count مهمة.',
      many: 'تم تحديث تاريخ الاستحقاق لـ$count مهمة.',
      few: 'تم تحديث تاريخ الاستحقاق لـ$count مهام.',
      two: 'تم تحديث تاريخ الاستحقاق لمهمتين.',
      one: 'تم تحديث تاريخ الاستحقاق لمهمة واحدة.',
    );
    return '$_temp0';
  }

  @override
  String tasklistPrioritySet(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تم تحديث الأولوية لـ$count مهمة.',
      many: 'تم تحديث الأولوية لـ$count مهمة.',
      few: 'تم تحديث الأولوية لـ$count مهام.',
      two: 'تم تحديث الأولوية لمهمتين.',
      one: 'تم تحديث الأولوية لمهمة واحدة.',
    );
    return '$_temp0';
  }

  @override
  String tasklistProjectSet(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تم تحديث المشروع لـ$count مهمة.',
      many: 'تم تحديث المشروع لـ$count مهمة.',
      few: 'تم تحديث المشروع لـ$count مهام.',
      two: 'تم تحديث المشروع لمهمتين.',
      one: 'تم تحديث المشروع لمهمة واحدة.',
    );
    return '$_temp0';
  }

  @override
  String tasklistSomedaySet(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'نُقلت $count مهمة إلى «يومًا ما».',
      many: 'نُقلت $count مهمة إلى «يومًا ما».',
      few: 'نُقلت $count مهام إلى «يومًا ما».',
      two: 'نُقلت مهمتان إلى «يومًا ما».',
      one: 'نُقلت مهمة واحدة إلى «يومًا ما».',
    );
    return '$_temp0';
  }

  @override
  String tasklistSomedayCleared(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'أُخرجت $count مهمة من «يومًا ما».',
      many: 'أُخرجت $count مهمة من «يومًا ما».',
      few: 'أُخرجت $count مهام من «يومًا ما».',
      two: 'أُخرجت مهمتان من «يومًا ما».',
      one: 'أُخرجت مهمة واحدة من «يومًا ما».',
    );
    return '$_temp0';
  }

  @override
  String tasklistBulkCompleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'اكتملت $count مهمة.',
      many: 'اكتملت $count مهمة.',
      few: 'اكتملت $count مهام.',
      two: 'اكتملت مهمتان.',
      one: 'اكتملت مهمة واحدة.',
    );
    return '$_temp0';
  }

  @override
  String tasklistTagAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'أُضيف الوسم إلى $count مهمة.',
      many: 'أُضيف الوسم إلى $count مهمة.',
      few: 'أُضيف الوسم إلى $count مهام.',
      two: 'أُضيف الوسم إلى مهمتين.',
      one: 'أُضيف الوسم إلى مهمة واحدة.',
    );
    return '$_temp0';
  }

  @override
  String tasklistTagRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'أُزيل الوسم من $count مهمة.',
      many: 'أُزيل الوسم من $count مهمة.',
      few: 'أُزيل الوسم من $count مهام.',
      two: 'أُزيل الوسم من مهمتين.',
      one: 'أُزيل الوسم من مهمة واحدة.',
    );
    return '$_temp0';
  }

  @override
  String tasklistDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'حُذفت $count مهمة.',
      many: 'حُذفت $count مهمة.',
      few: 'حُذفت $count مهام.',
      two: 'حُذفت مهمتان.',
      one: 'حُذفت مهمة واحدة.',
    );
    return '$_temp0';
  }

  @override
  String tasklistSelectedCount(int count) {
    return 'تم تحديد $count';
  }

  @override
  String get tasklistSelectionClear => 'مسح التحديد';

  @override
  String get tasklistSelectMenu => 'تحديد';

  @override
  String get tasklistSelectAll => 'تحديد كل المعروض';

  @override
  String get tasklistSelectInvert => 'عكس التحديد';

  @override
  String get tasklistSelectNone => 'إلغاء التحديد';

  @override
  String get tasklistBulkMore => 'المزيد من الإجراءات الجماعية';

  @override
  String get tasklistBulkComplete => 'إكمال';

  @override
  String get tasklistBulkDue => 'تاريخ الاستحقاق';

  @override
  String get tasklistBulkPriority => 'الأولوية';

  @override
  String get tasklistBulkProject => 'المشروع';

  @override
  String get tasklistBulkAddTag => 'إضافة وسم';

  @override
  String get tasklistBulkRemoveTag => 'إزالة وسم';

  @override
  String get tasklistBulkSomeday => 'يومًا ما';

  @override
  String get tasklistBulkDelete => 'حذف';

  @override
  String tasklistBulkPartial(int updated, int total, int failed) {
    return 'تم تحديث $updated من $total، وفشل $failed';
  }

  @override
  String get tasklistCancel => 'إلغاء';

  @override
  String get tasklistDeleteConfirm => 'حذف';

  @override
  String tasklistDeleteTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'حذف $count مهمة؟',
      many: 'حذف $count مهمة؟',
      few: 'حذف $count مهام؟',
      two: 'حذف هاتين المهمتين؟',
      one: 'حذف هذه المهمة؟',
    );
    return '$_temp0';
  }

  @override
  String tasklistDeleteMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ستُحذف هذه المهام وما يتبعها. يمكنك التراجع عن ذلك لوقت قصير.',
      many: 'ستُحذف هذه المهام وما يتبعها. يمكنك التراجع عن ذلك لوقت قصير.',
      few: 'ستُحذف هذه المهام وما يتبعها. يمكنك التراجع عن ذلك لوقت قصير.',
      two: 'ستُحذف المهمتان وما يتبعهما. يمكنك التراجع عن ذلك لوقت قصير.',
      one: 'ستُحذف المهمة وما يتبعها. يمكنك التراجع عن ذلك لوقت قصير.',
    );
    return '$_temp0';
  }

  @override
  String get tasklistDeleteTasks => 'المهام';

  @override
  String get tasklistDeleteSubtasks => 'المهام الفرعية';

  @override
  String get tasklistDeleteTagLinks => 'روابط الوسوم';

  @override
  String get tasklistDeleteRules => 'قواعد التكرار';

  @override
  String tasklistFailTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'لم تتغير $count مهمة',
      many: 'لم تتغير $count مهمة',
      few: 'لم تتغير $count مهام',
      two: 'لم تتغير مهمتان',
      one: 'لم تتغير مهمة واحدة',
    );
    return '$_temp0';
  }

  @override
  String get tasklistFailAllOrNothing =>
      'تعذّر حفظ التغيير، لذا لم تتغير أي مهمة.';

  @override
  String tasklistFailSummary(int updated, int total, int failed) {
    return 'تم تحديث $updated من $total، وفشل $failed.';
  }

  @override
  String tasklistFailRow(String title, String reason) {
    return '⁨$title⁩: ⁨$reason⁩';
  }

  @override
  String get tasklistFailNotFound => 'لم تعد موجودة';

  @override
  String get tasklistFailProject => 'لم يعد المشروع موجودًا';

  @override
  String get tasklistFailRolledBack => 'تمت إعادة التغيير كما كان';

  @override
  String get tasklistFailUnknownTask => 'مهمة غير معروفة';

  @override
  String tasklistFailMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'و$count أخرى',
      many: 'و$count أخرى',
      few: 'و$count أخرى',
      two: 'واثنتان أخريان',
      one: 'وواحدة أخرى',
    );
    return '$_temp0';
  }

  @override
  String get tasklistEmptyFirstTitle => 'لا توجد مهام بعد';

  @override
  String get tasklistEmptyFirst =>
      'أضف مهمتك الأولى في الأعلى، أو أنشئ واحدة بالضغط على Ctrl+N.';

  @override
  String get tasklistEmptyFirstTouch =>
      'أضف مهمتك الأولى في الأعلى، أو اضغط زر الإضافة لإنشاء واحدة.';

  @override
  String get tasklistEmptyFirstAction => 'إضافة مهمة';

  @override
  String get tasklistEmptyNoResultsTitle => 'لا توجد مهام مطابقة';

  @override
  String get tasklistEmptyNoResults =>
      'لا شيء في هذا العرض يطابق البحث وعوامل التصفية.';

  @override
  String tasklistEmptyHidden(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مهمة مخفية بسبب عوامل التصفية.',
      many: '$count مهمة مخفية بسبب عوامل التصفية.',
      few: '$count مهام مخفية بسبب عوامل التصفية.',
      two: 'مهمتان مخفيتان بسبب عوامل التصفية.',
      one: 'مهمة واحدة مخفية بسبب عوامل التصفية.',
    );
    return '$_temp0';
  }

  @override
  String get tasklistEmptyTodayDoneTitle => 'أنجزت كل شيء اليوم';

  @override
  String get tasklistEmptyTodayDone =>
      'اكتملت كل المهام التي كان موعدها اليوم.';

  @override
  String get tasklistEmptyTodayTitle => 'لا شيء مستحق اليوم';

  @override
  String get tasklistEmptyToday => 'لا توجد مهمة مستحقة اليوم ولا مهام متأخرة.';

  @override
  String get tasklistEmptyInboxTitle => 'صندوق الوارد فارغ';

  @override
  String get tasklistEmptyInbox =>
      'المهام التي تضيفها دون تاريخ أو مشروع تظهر هنا.';

  @override
  String get tasklistEmptyUpcomingTitle => 'لا شيء قادم';

  @override
  String get tasklistEmptyUpcoming =>
      'تظهر هنا المهام المستحقة خلال الثلاثين يومًا القادمة.';

  @override
  String get tasklistEmptyAnytimeTitle => 'لا شيء مؤجل';

  @override
  String get tasklistEmptyAnytime =>
      'تظهر هنا المهام التي ليس لها موعد نهائي قريب.';

  @override
  String get tasklistEmptySomedayTitle => 'لا شيء مؤجل لأجل غير مسمى';

  @override
  String get tasklistEmptySomeday =>
      'المهام التي تنقلها إلى «يومًا ما» تنتظر هنا دون ضغط.';

  @override
  String get tasklistEmptyAllTitle => 'لا توجد مهام مفتوحة';

  @override
  String get tasklistEmptyAll => 'كل مهامك مكتملة.';

  @override
  String get tasklistDatePrevMonth => 'الشهر السابق';

  @override
  String get tasklistDateNextMonth => 'الشهر التالي';

  @override
  String get tasklistDateToday => 'اليوم';

  @override
  String get tasklistDateTomorrow => 'غدًا';

  @override
  String get tasklistDateNextWeek => 'الأسبوع القادم';

  @override
  String get tasklistDateWeekend => 'عطلة نهاية الأسبوع';

  @override
  String get tasklistDateNone => 'بلا تاريخ';

  @override
  String get tasklistDateHasTasks => 'فيه مهام';

  @override
  String get tasklistDateTodayMarker => 'اليوم';

  @override
  String get tasklistDatePickerLabel => 'اختر تاريخًا';

  @override
  String tasklistSelectedOfVisible(int count, int visible) {
    return 'تم تحديد $count من $visible معروضة';
  }

  @override
  String tasklistUndoPartial(int reverted, int skipped, String titles) {
    return 'تمت إعادة $reverted، وتخطي $skipped: ⁨$titles⁩';
  }

  @override
  String tasklistUndoSkippedTitles(String titles, int count) {
    return '⁨$titles⁩ و$count أخرى';
  }

  @override
  String get legacyExportTitle => 'التصدير للتطبيق القديم';

  @override
  String get legacyExportIntro =>
      'يكتب مهامك ومهامك الفرعية ومشاريعك ومجالاتك ومهامك المتكررة بصيغة تطبيق TaskFlow القديم على الويب، لتتمكن من فتحها هناك.';

  @override
  String get legacyExportMergeWarning =>
      'في التطبيق القديم اختر «دمج» وليس «استبدال» أبدًا. الاستبدال يحذف كل شيء في التطبيق القديم أولًا، بما في ذلك البيانات التي لا يحتويها هذا الملف (العادات والملاحظات والمال وغيرها).';

  @override
  String get legacyExportLimits =>
      'الدمج يضيف ويحدّث فقط. أي شيء حذفته هنا يبقى في التطبيق القديم. المهام المتكررة التي لها تاريخ انتهاء أو عدد محدد تستمر في التكرار هناك، لأن التطبيق القديم ليس فيه شرط للانتهاء.';

  @override
  String get legacyExportButton => 'التصدير للتطبيق القديم';

  @override
  String get legacyExportGzipButton => 'تصدير مضغوط (.gz)';

  @override
  String get legacyExportWorking => 'جارٍ تجهيز التصدير';

  @override
  String get legacyExportWorkingCaption => 'جارٍ قراءة مهامك. لا يتغير شيء.';

  @override
  String legacyExportSaved(
      int tasks, int subtasks, int repeating, int organisation) {
    return 'تم حفظ $tasks مهمة، و$subtasks مهمة فرعية، و$repeating مهمة متكررة، و$organisation من المشاريع والمجالات. استورد الملف في التطبيق القديم بخيار «دمج».';
  }

  @override
  String legacyExportEndConditions(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'لـ$count مهمة متكررة شرط انتهاء لا يستطيع التطبيق القديم الاحتفاظ به.',
      many:
          'لـ$count مهمة متكررة شرط انتهاء لا يستطيع التطبيق القديم الاحتفاظ به.',
      few:
          'لـ$count مهام متكررة شرط انتهاء لا يستطيع التطبيق القديم الاحتفاظ به.',
      two: 'لمهمتين متكررتين شرط انتهاء لا يستطيع التطبيق القديم الاحتفاظ به.',
      one:
          'لمهمة متكررة واحدة شرط انتهاء لا يستطيع التطبيق القديم الاحتفاظ به.',
    );
    return '$_temp0';
  }

  @override
  String get legacyExportFailed => 'تعذّر حفظ التصدير. بياناتك لم تتغير.';

  @override
  String get legacyExportConfirmTitle => 'التصدير للتطبيق القديم؟';

  @override
  String get legacyExportConfirmBody =>
      'في التطبيق القديم اختر «دمج» وليس «استبدال» أبدًا. الاستبدال يحذف كل ما في التطبيق القديم مما لا يحتويه هذا الملف (العادات والمالية والملاحظات وغيرها).';

  @override
  String get legacyExportConfirmFileName =>
      'يحتوي اسم الملف على MERGE-ONLY للتذكير.';

  @override
  String legacyExportConfirmLast(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'آخر تصدير للتطبيق القديم: $dateString.';
  }

  @override
  String get legacyExportConfirmNever =>
      'لم تصدّر للتطبيق القديم من هذا الجهاز بعد.';

  @override
  String get legacyExportConfirmButton => 'تصدير، وسأختار «دمج»';

  @override
  String get legacyExportCancel => 'إلغاء التصدير';

  @override
  String legacyExportSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تم تخطي $count صف لأنها ستستبدل حقولًا في التطبيق القديم.',
      many: 'تم تخطي $count صفًا لأنها ستستبدل حقولًا في التطبيق القديم.',
      few: 'تم تخطي $count صفوف لأنها ستستبدل حقولًا في التطبيق القديم.',
      two: 'تم تخطي صفين لأنهما سيستبدلان حقولًا في التطبيق القديم.',
      one: 'تم تخطي صف واحد لأنه سيستبدل حقولًا في التطبيق القديم.',
    );
    return '$_temp0';
  }

  @override
  String get reminderNotificationBody => 'تذكير';

  @override
  String get reminderActionDone => 'تحديد كمنجزة';

  @override
  String get reminderActionSnooze => 'غفوة 10 دقائق';

  @override
  String get taskFormTitleNew => 'مهمة جديدة';

  @override
  String get taskFormTitleEdit => 'تعديل المهمة';

  @override
  String get taskFormGoneTitle => 'هذه المهمة لم تعد هنا';

  @override
  String get taskFormGoneBody => 'ربما حُذفت. لم يتغير شيء.';

  @override
  String get taskFormFieldTitle => 'العنوان';

  @override
  String get taskFormFieldNotes => 'الملاحظات';

  @override
  String get taskFormFieldProject => 'المشروع';

  @override
  String get taskFormFieldTags => 'الوسوم';

  @override
  String get taskFormFieldStatus => 'الحالة';

  @override
  String get taskFormFieldPriority => 'الأولوية';

  @override
  String get taskFormFieldDueDate => 'تاريخ الاستحقاق';

  @override
  String get taskFormFieldDueTime => 'وقت الاستحقاق';

  @override
  String get taskFormFieldStartDate => 'تاريخ البدء';

  @override
  String get taskFormFieldEstimate => 'التقدير';

  @override
  String get taskFormFieldReminders => 'التذكيرات';

  @override
  String get taskFormFieldRepeat => 'التكرار';

  @override
  String get taskFormFieldSubtasks => 'المهام الفرعية';

  @override
  String get taskFormRequired => 'مطلوب';

  @override
  String get taskFormTitleHint => 'ما الذي يجب إنجازه؟';

  @override
  String get taskFormNotesHint => 'أضف ملاحظات';

  @override
  String get taskFormProjectHint => 'بلا مشروع';

  @override
  String get taskFormTagsHint => 'أضف وسومًا';

  @override
  String get taskFormDateHint => 'بلا تاريخ';

  @override
  String get taskFormTimeHint => 'بلا وقت';

  @override
  String get taskFormEstimateHint => 'مثال: 1h 30m';

  @override
  String get taskFormStatusNotStarted => 'لم تبدأ';

  @override
  String get taskFormStatusInProgress => 'قيد التنفيذ';

  @override
  String get taskFormStatusPending => 'قيد الانتظار';

  @override
  String get taskFormStatusOnHold => 'معلّقة';

  @override
  String get taskFormStatusCompleted => 'مكتملة';

  @override
  String get taskFormStatusCancelled => 'ملغاة';

  @override
  String get taskFormErrTitleBlank => 'أعطِ المهمة عنوانًا.';

  @override
  String taskFormErrTitleTooLong(int max) {
    return 'يمكن أن تصل العناوين إلى $max حرفًا.';
  }

  @override
  String get taskFormErrDueBeforeStart => 'تاريخ الاستحقاق قبل تاريخ البدء.';

  @override
  String get taskFormErrEstimateTooLong => 'يمكن أن يصل التقدير إلى 7 أيام.';

  @override
  String get taskFormErrEstimateInvalid => 'أدخل وقتًا مثل 45m أو 1h 30m.';

  @override
  String taskFormErrSubtaskTooLong(int max) {
    return 'يمكن أن تصل عناوين المهام الفرعية إلى $max حرفًا.';
  }

  @override
  String get taskFormErrReminderNeedsDue => 'حدّد تاريخ استحقاق لهذا التذكير.';

  @override
  String get taskFormErrReminderIncomplete => 'اختر تاريخًا ووقتًا.';

  @override
  String get taskFormDueTimeNeedsDate => 'حدّد تاريخ الاستحقاق أولًا.';

  @override
  String get taskFormSave => 'حفظ';

  @override
  String get taskFormSaveAndAdd => 'حفظ وإضافة أخرى';

  @override
  String get taskFormCancel => 'إلغاء';

  @override
  String get taskFormSaveDisabledTitle => 'أضف عنوانًا للحفظ.';

  @override
  String get taskFormSaveDisabledFix => 'أصلح الحقول المظللة للحفظ.';

  @override
  String get taskFormSaveDisabledNoChange => 'لا توجد تغييرات لحفظها.';

  @override
  String get taskFormToastCreated => 'تمت إضافة المهمة.';

  @override
  String get taskFormToastUpdated => 'تم تحديث المهمة.';

  @override
  String get taskFormToastDuplicated => 'تم تكرار المهمة.';

  @override
  String get taskFormToastDeleted => 'تم حذف المهمة.';

  @override
  String get taskFormSaveFailed => 'تعذّر حفظ المهمة. تعديلاتك ما زالت هنا.';

  @override
  String get taskFormProjectGone =>
      'هذا المشروع لم يعد موجودًا. اختر مشروعًا آخر؛ تعديلاتك ما زالت هنا.';

  @override
  String get taskFormTagGone =>
      'وسم اخترته لم يعد موجودًا. اختر مرة أخرى؛ تعديلاتك ما زالت هنا.';

  @override
  String get taskFormTaskDeleted =>
      'حُذفت هذه المهمة من مكان آخر، لذا تعذّر حفظها.';

  @override
  String get taskFormDelete => 'حذف المهمة';

  @override
  String get taskFormDeleteTitle => 'حذف هذه المهمة؟';

  @override
  String taskFormDeleteMessage(String title) {
    return 'سيحذف هذا «⁨$title⁩» وما يتبعها.';
  }

  @override
  String get taskFormDeleteTask => 'المهمة';

  @override
  String get taskFormDeleteSubtasks => 'المهام الفرعية';

  @override
  String get taskFormDeleteTags => 'روابط الوسوم';

  @override
  String get taskFormDeleteReminders => 'التذكيرات';

  @override
  String get taskFormDeleteRules => 'قواعد التكرار';

  @override
  String get taskFormDeleteOther => 'عناصر أخرى';

  @override
  String get taskFormDeleteConfirm => 'حذف';

  @override
  String get taskFormDeleteFailed => 'تعذّر حذف المهمة.';

  @override
  String get taskFormDuplicate => 'تكرار';

  @override
  String get taskFormDuplicateDisabled => 'احفظ تغييراتك أولًا.';

  @override
  String get taskFormDuplicateFailed => 'تعذّر تكرار المهمة.';

  @override
  String get taskFormSubtaskHint => 'أضف مهمة فرعية';

  @override
  String get taskFormSubtaskAdd => 'إضافة';

  @override
  String get taskFormSubtaskTitle => 'عنوان المهمة الفرعية';

  @override
  String get taskFormSubtaskDone => 'تمت';

  @override
  String get taskFormSubtaskRemove => 'إزالة المهمة الفرعية';

  @override
  String get taskFormSubtaskUp => 'نقل المهمة الفرعية لأعلى';

  @override
  String get taskFormSubtaskDown => 'نقل المهمة الفرعية لأسفل';

  @override
  String get taskFormReminderAdd => 'إضافة تذكير';

  @override
  String get taskFormReminderRemove => 'إزالة التذكير';

  @override
  String get taskFormReminderAtDue => 'وقت الاستحقاق';

  @override
  String get taskFormReminderBeforeDue => 'قبل الاستحقاق';

  @override
  String get taskFormReminderAbsolute => 'في وقت محدد';

  @override
  String get taskFormReminderMode => 'نوع التذكير';

  @override
  String get taskFormReminderOffset => 'قبل كم من الوقت';

  @override
  String get taskFormReminderDate => 'تاريخ التذكير';

  @override
  String get taskFormReminderTime => 'وقت التذكير';

  @override
  String taskFormOffsetMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'قبل $count دقيقة',
      many: 'قبل $count دقيقة',
      few: 'قبل $count دقائق',
      two: 'قبل دقيقتين',
      one: 'قبل دقيقة',
    );
    return '$_temp0';
  }

  @override
  String taskFormOffsetHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'قبل $count ساعة',
      many: 'قبل $count ساعة',
      few: 'قبل $count ساعات',
      two: 'قبل ساعتين',
      one: 'قبل ساعة',
    );
    return '$_temp0';
  }

  @override
  String taskFormOffsetDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'قبل $count يوم',
      many: 'قبل $count يومًا',
      few: 'قبل $count أيام',
      two: 'قبل يومين',
      one: 'قبل يوم',
    );
    return '$_temp0';
  }

  @override
  String get taskFormRepeatNone => 'لا تتكرر';

  @override
  String get taskFormRepeatPaused => 'متوقفة مؤقتًا';

  @override
  String get taskFormRepeatEdit => 'تعديل التكرار';

  @override
  String get taskFormRepeatDisabledNew =>
      'احفظ المهمة أولًا ثم حدّد كيف تتكرر.';

  @override
  String get taskFormRepeatDisabledLater =>
      'تعديل التكرار من هنا سيتوفر مع تحديث المهام المتكررة.';

  @override
  String get taskFormSomeday => 'يومًا ما';

  @override
  String get taskFormPinned => 'مثبّتة';

  @override
  String get taskFormMoreShow => 'خيارات أكثر';

  @override
  String get taskFormMoreHide => 'خيارات أقل';

  @override
  String get taskFormProjectSearch => 'ابحث في المشاريع';

  @override
  String get taskFormProjectNoResults => 'لا توجد مشاريع مطابقة.';

  @override
  String get taskFormProjectEmpty =>
      'لا توجد مشاريع بعد. اكتب اسمًا لإنشاء واحد.';

  @override
  String get taskFormProjectPicker => 'اختر مشروعًا';

  @override
  String get taskFormProjectLoading => 'جارٍ تحميل المشاريع';

  @override
  String get taskFormProjectNone => 'بلا مشروع';

  @override
  String taskFormProjectCreate(String name) {
    return 'إنشاء المشروع «⁨$name⁩»';
  }

  @override
  String get taskFormProjectCreateFailed => 'تعذّر إنشاء المشروع.';

  @override
  String taskFormProjectExists(String name) {
    return 'يوجد بالفعل مشروع باسم «⁨$name⁩».';
  }

  @override
  String get taskFormTagSearch => 'ابحث في الوسوم';

  @override
  String get taskFormTagNoResults => 'لا توجد وسوم مطابقة.';

  @override
  String get taskFormTagEmpty => 'لا توجد وسوم بعد. اكتب اسمًا لإنشاء واحد.';

  @override
  String get taskFormTagPicker => 'اختر وسومًا';

  @override
  String get taskFormTagLoading => 'جارٍ تحميل الوسوم';

  @override
  String taskFormTagCreate(String name) {
    return 'إنشاء الوسم «⁨$name⁩»';
  }

  @override
  String get taskFormTagCreateFailed => 'تعذّر إنشاء الوسم.';

  @override
  String taskFormTagExists(String name) {
    return 'يوجد بالفعل وسم باسم «⁨$name⁩».';
  }

  @override
  String get taskFormPickerClose => 'إغلاق';

  @override
  String get taskFormPickerDone => 'تم';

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
  String get taskFormDatePrev => 'الشهر السابق';

  @override
  String get taskFormDateNext => 'الشهر التالي';

  @override
  String get taskFormDateToday => 'اليوم';

  @override
  String get taskFormDateTomorrow => 'غدًا';

  @override
  String get taskFormDateNextWeek => 'الأسبوع القادم';

  @override
  String get taskFormDateWeekend => 'عطلة نهاية الأسبوع هذه';

  @override
  String get taskFormDateClear => 'بلا تاريخ';

  @override
  String get taskFormDateHasTasks => 'فيه مهام';

  @override
  String get taskFormDateTodayMarker => 'اليوم';

  @override
  String get taskFormDatePicker => 'اختر تاريخًا';

  @override
  String get taskFormTimeEntry => 'الوقت';

  @override
  String get taskFormTimeEntryHint => 'اكتب وقتًا، مثل 9:30';

  @override
  String get taskFormTimeInvalid => 'هذا ليس وقتًا صحيحًا.';

  @override
  String get taskFormTimeClear => 'بلا وقت';

  @override
  String get taskFormTimePicker => 'اختر وقتًا';

  @override
  String get taskFormConflictTitle => 'تغيّرت هذه المهمة من مكان آخر';

  @override
  String get taskFormConflictBody =>
      'تغيّرت بعد أن فتحتها. أعد التحميل لرؤية أحدث نسخة وتجاهل تعديلاتك، أو احفظ نسختك فوقها.';

  @override
  String get taskFormConflictReload => 'إعادة التحميل';

  @override
  String get taskFormConflictOverwrite => 'احفظ نسختي على أي حال';

  @override
  String get taskFormSomedayNote =>
      'مهام «يومًا ما» لا تظهر في اليوم والقادمة، حتى لو كان لها تاريخ.';

  @override
  String get captureTitle => 'إضافة سريعة';

  @override
  String get captureInputLabel => 'عنوان المهمة';

  @override
  String get captureInputHint => 'ما الذي يجب إنجازه؟';

  @override
  String get captureAdd => 'إضافة مهمة';

  @override
  String get captureClose => 'إغلاق';

  @override
  String get captureMore => 'خيارات أكثر';

  @override
  String get captureKeys =>
      'Enter يضيف ويُبقي هذه النافذة مفتوحة. Ctrl+Enter يضيف ويغلقها. Esc يغلقها.';

  @override
  String get captureDueToday => 'اليوم';

  @override
  String get captureDueTomorrow => 'غدًا';

  @override
  String get captureDuePick => 'اختر تاريخًا';

  @override
  String get captureProject => 'المشروع';

  @override
  String get capturePriority => 'الأولوية';

  @override
  String get captureTags => 'الوسوم';

  @override
  String get captureDestinationInbox => 'تذهب إلى صندوق الوارد';

  @override
  String captureDestinationProject(String name) {
    return 'تذهب إلى ⁨$name⁩';
  }

  @override
  String get captureBlank => 'اكتب عنوانًا لإضافة المهمة.';

  @override
  String captureAdded(String title) {
    return 'تمت إضافة «⁨$title⁩».';
  }

  @override
  String get captureFailed => 'تعذّرت إضافة المهمة. ما كتبته ما زال هنا.';

  @override
  String get captureSticky => 'تذكّر المشروع والأولوية';

  @override
  String get projectsTitle => 'المشاريع';

  @override
  String get projectsAdd => 'إضافة مشروع';

  @override
  String get projectsAreasLink => 'المجالات';

  @override
  String get projectsTagsLink => 'الوسوم';

  @override
  String get projectsCancel => 'إلغاء';

  @override
  String get projectsSearchHint => 'ابحث في المشاريع';

  @override
  String get projectsSearchLabel => 'ابحث في المشاريع';

  @override
  String get projectsClearSearch => 'مسح البحث';

  @override
  String get projectsFilterStatusLabel => 'التصفية حسب الحالة';

  @override
  String get projectsFilterAll => 'الكل';

  @override
  String get projectsFilterAreaLabel => 'التصفية حسب المجال';

  @override
  String get projectsFilterAllAreas => 'كل المجالات';

  @override
  String get projectsAreaNone => 'بلا مجال';

  @override
  String get projectsLayoutLabel => 'التخطيط';

  @override
  String get projectsLayoutCards => 'بطاقات';

  @override
  String get projectsLayoutList => 'قائمة';

  @override
  String get projectsStatusActive => 'نشط';

  @override
  String get projectsStatusPaused => 'متوقف مؤقتًا';

  @override
  String get projectsStatusCompleted => 'مكتمل';

  @override
  String get projectsStatusArchived => 'مؤرشف';

  @override
  String projectsGroupToggle(String name) {
    return 'إظهار ⁨$name⁩ أو إخفاؤه';
  }

  @override
  String projectsGroupCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مشروع',
      many: '$count مشروعًا',
      few: '$count مشاريع',
      two: 'مشروعان',
      one: 'مشروع واحد',
    );
    return '$_temp0';
  }

  @override
  String projectsGroupAddProject(String name) {
    return 'أضف مشروعًا إلى ⁨$name⁩';
  }

  @override
  String get projectsGroupEmpty => 'لا توجد مشاريع في هذا المجال بعد.';

  @override
  String get projectsGroupEmptyFiltered =>
      'لا توجد هنا مشاريع تطابق عامل التصفية.';

  @override
  String projectsCountOpen(int count) {
    return '$count مفتوحة';
  }

  @override
  String projectsCountDone(int count) {
    return '$count مكتملة';
  }

  @override
  String projectsCountOverdue(int count) {
    return '$count متأخرة';
  }

  @override
  String get projectsCountsNone => 'لا توجد مهام بعد';

  @override
  String get projectsEmptyTitle => 'لا توجد مشاريع بعد';

  @override
  String get projectsEmptyBody =>
      'المشروع هدف له مهام. تجمع المجالات المشاريع حسب جانب من حياتك، مثل العمل أو المنزل. ويمكن أن يكون للمشروع بلا مجال أيضًا.';

  @override
  String get projectsEmptySetUpAreas => 'إعداد المجالات';

  @override
  String get projectsNoResultsTitle => 'لا توجد مشاريع مطابقة';

  @override
  String get projectsNoResultsBody => 'جرّب حالة أو مجالًا أو بحثًا آخر.';

  @override
  String get projectsNoResultsClear => 'مسح عوامل التصفية';

  @override
  String projectsMenuLabel(String name) {
    return 'إجراءات ⁨$name⁩';
  }

  @override
  String get projectsMenuEdit => 'تعديل';

  @override
  String get projectsMenuPause => 'إيقاف مؤقت';

  @override
  String get projectsMenuResume => 'استئناف';

  @override
  String get projectsMenuComplete => 'تحديد كمكتمل';

  @override
  String get projectsMenuReopen => 'إعادة فتح';

  @override
  String get projectsMenuArchive => 'أرشفة';

  @override
  String get projectsMenuRestore => 'استعادة';

  @override
  String get projectsMenuMoveToArea => 'نقل إلى مجال';

  @override
  String get projectsMenuDelete => 'حذف المشروع';

  @override
  String projectsToastPaused(String name) {
    return 'تم إيقاف ⁨$name⁩ مؤقتًا.';
  }

  @override
  String projectsToastResumed(String name) {
    return 'تم استئناف ⁨$name⁩.';
  }

  @override
  String projectsToastCompleted(String name) {
    return 'تم تحديد ⁨$name⁩ كمكتمل.';
  }

  @override
  String projectsToastReopened(String name) {
    return 'أُعيد فتح ⁨$name⁩.';
  }

  @override
  String projectsToastArchived(String name) {
    return 'تمت أرشفة ⁨$name⁩.';
  }

  @override
  String projectsToastRestored(String name) {
    return 'تمت استعادة ⁨$name⁩.';
  }

  @override
  String projectsToastMovedNone(String name) {
    return 'نُقل ⁨$name⁩ خارج مجاله.';
  }

  @override
  String projectsToastDeleted(String name) {
    return 'تم حذف ⁨$name⁩.';
  }

  @override
  String projectsToastMoved(String name, String area) {
    return 'نُقل ⁨$name⁩ إلى ⁨$area⁩.';
  }

  @override
  String projectsDeleteTitle(String name) {
    return 'حذف ⁨$name⁩؟';
  }

  @override
  String get projectsDeleteMessage =>
      'سيحذف هذا المشروع وكل ما فيه. يمكنك التراجع عن ذلك لبضع دقائق.';

  @override
  String get projectsDeleteMessageEmpty =>
      'ليس لهذا المشروع مهام. يمكنك التراجع عن الحذف لبضع دقائق.';

  @override
  String get projectsDeleteConfirm => 'حذف المشروع';

  @override
  String get projectsDeleteTasks => 'المهام المحذوفة';

  @override
  String get projectsDeleteSubtasks => 'المهام الفرعية المحذوفة';

  @override
  String get projectsDeleteOther =>
      'عناصر أخرى محذوفة (التذكيرات وقواعد التكرار وروابط الوسوم)';

  @override
  String get projectsFormTitleNew => 'مشروع جديد';

  @override
  String get projectsFormTitleEdit => 'تعديل المشروع';

  @override
  String get projectsFormResize => 'تغيير حجم اللوحة';

  @override
  String get projectsFormSave => 'حفظ';

  @override
  String get projectsFormCreate => 'إنشاء المشروع';

  @override
  String get projectsFieldName => 'الاسم';

  @override
  String get projectsFieldArea => 'المجال';

  @override
  String get projectsFieldColour => 'اللون';

  @override
  String get projectsFieldIcon => 'الأيقونة';

  @override
  String get projectsFieldDescription => 'الوصف';

  @override
  String get projectsFieldStatus => 'الحالة';

  @override
  String get projectsFieldOptional => 'اختياري';

  @override
  String get projectsErrorNameRequired => 'أعطِ المشروع اسمًا.';

  @override
  String projectsErrorNameTooLong(int max) {
    return 'استخدم $max حرفًا أو أقل.';
  }

  @override
  String get projectsErrorAreaGone =>
      'حُذف هذا المجال. اختر مجالًا آخر أو بلا مجال.';

  @override
  String get projectsColourNone => 'غير محدد';

  @override
  String get projectsColourCopper => 'نحاسي';

  @override
  String get projectsColourBlue => 'أزرق';

  @override
  String get projectsColourGreen => 'أخضر';

  @override
  String get projectsColourAmber => 'كهرماني';

  @override
  String get projectsColourPurple => 'بنفسجي';

  @override
  String get projectsColourRed => 'أحمر';

  @override
  String get projectsColourSlate => 'أردوازي';

  @override
  String get projectsColourOlive => 'زيتوني';

  @override
  String get projectsColourGrey => 'رمادي';

  @override
  String get projectsColourNavy => 'كحلي';

  @override
  String get projectsIconNone => 'غير محدد';

  @override
  String get projectsIconFolder => 'مجلد';

  @override
  String get projectsIconTasks => 'مهام';

  @override
  String get projectsIconCalendar => 'تقويم';

  @override
  String get projectsIconFlag => 'علم';

  @override
  String get projectsIconStar => 'نجمة';

  @override
  String get projectsIconLabel => 'ملصق';

  @override
  String get projectsIconCategory => 'فئة';

  @override
  String get projectsIconList => 'قائمة';

  @override
  String get projectsIconChecklist => 'قائمة تحقق';

  @override
  String get projectsIconNote => 'ملاحظة';

  @override
  String get projectsIconBook => 'كتاب';

  @override
  String get projectsIconBolt => 'برق';

  @override
  String get projectsIconInsights => 'مخطط';

  @override
  String get projectsIconRun => 'جري';

  @override
  String get projectsIconWalk => 'مشي';

  @override
  String get projectsIconFire => 'لهب';

  @override
  String get projectsIconSavings => 'مدخرات';

  @override
  String get projectsIconWallet => 'محفظة';

  @override
  String get projectsDetailBack => 'الرجوع إلى المشاريع';

  @override
  String get projectsDetailEdit => 'تعديل المشروع';

  @override
  String get projectsDetailTasksHeading => 'المهام';

  @override
  String get projectsDetailShowCompleted => 'إظهار المكتملة';

  @override
  String get projectsDetailAddHint => 'أضف مهمة إلى هذا المشروع';

  @override
  String get projectsDetailAddLabel => 'أضف مهمة إلى هذا المشروع';

  @override
  String get projectsDetailAddButton => 'إضافة مهمة';

  @override
  String get projectsDetailAddFailed => 'تعذّرت إضافة المهمة.';

  @override
  String get projectsDetailEmptyTitle => 'لا توجد مهام في هذا المشروع';

  @override
  String projectsDetailEmptyBody(String name) {
    return 'أضف المهمة الأولى في الأعلى. ستذهب إلى ⁨$name⁩.';
  }

  @override
  String get projectsDetailEmptyAction => 'إضافة مهمة';

  @override
  String get projectsDetailAllDoneTitle => 'كل شيء هنا منجز';

  @override
  String get projectsDetailAllDoneBody =>
      'أظهر المهام المكتملة لرؤيتها مرة أخرى.';

  @override
  String projectsDetailCheckbox(String title) {
    return 'إكمال ⁨$title⁩';
  }

  @override
  String get projectsDueToday => 'اليوم';

  @override
  String get projectsDueTomorrow => 'غدًا';

  @override
  String get projectsStartersTitle => 'البدء من قالب';

  @override
  String get projectsStartersBody =>
      'خطة جاهزة بمراحل ومهام مؤرخة. تختار الاسم وتاريخ البدء قبل إنشاء أي شيء.';

  @override
  String get projectsStarterUse => 'استخدام';

  @override
  String projectsStarterUseLabel(String name) {
    return 'استخدام قالب ⁨$name⁩';
  }

  @override
  String get projectsStartersAll => 'عرض كل القوالب';

  @override
  String get projectsStartersFromTemplate => 'البدء من قالب بدلاً من ذلك';

  @override
  String get areasTitle => 'المجالات';

  @override
  String get areasBack => 'رجوع';

  @override
  String get areasCancel => 'إلغاء';

  @override
  String get areasAdd => 'إضافة مجال';

  @override
  String get areasIntro =>
      'المجالات هي جوانب حياتك التي تنتمي إليها المشاريع، مثل العمل أو المنزل. ويمكن أن يكون للمشروع بلا مجال أيضًا.';

  @override
  String get areasEmptyTitle => 'لا توجد مجالات بعد';

  @override
  String get areasEmptyBody =>
      'يجمع المجال المشاريع المتصلة ببعضها، مثل العمل أو المنزل أو الصحة. ويمكنك أيضًا إبقاء المشاريع بلا أي مجال.';

  @override
  String get areasGoToAreas => 'الذهاب إلى المجالات';

  @override
  String areasCountProjects(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مشروع',
      many: '$count مشروعًا',
      few: '$count مشاريع',
      two: 'مشروعان',
      one: 'مشروع واحد',
    );
    return '$_temp0';
  }

  @override
  String areasCountOpenTasks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مهمة مفتوحة',
      many: '$count مهمة مفتوحة',
      few: '$count مهام مفتوحة',
      two: 'مهمتان مفتوحتان',
      one: 'مهمة مفتوحة واحدة',
    );
    return '$_temp0';
  }

  @override
  String areasMenuLabel(String name) {
    return 'إجراءات ⁨$name⁩';
  }

  @override
  String get areasMenuEdit => 'تعديل';

  @override
  String get areasMenuShowProjects => 'إظهار في المشاريع';

  @override
  String get areasMenuMoveUp => 'نقل لأعلى';

  @override
  String get areasMenuMoveDown => 'نقل لأسفل';

  @override
  String get areasMenuDelete => 'حذف المجال';

  @override
  String areasMoveUpLabel(String name) {
    return 'نقل ⁨$name⁩ لأعلى';
  }

  @override
  String areasMoveDownLabel(String name) {
    return 'نقل ⁨$name⁩ لأسفل';
  }

  @override
  String get areasMoveFirst => 'هو الأول بالفعل.';

  @override
  String get areasMoveLast => 'هو الأخير بالفعل.';

  @override
  String areasDragHandle(String name) {
    return 'اسحب لإعادة ترتيب ⁨$name⁩';
  }

  @override
  String get areasFormTitleNew => 'مجال جديد';

  @override
  String get areasFormTitleEdit => 'تعديل المجال';

  @override
  String get areasFormCreate => 'إنشاء المجال';

  @override
  String get areasFormSave => 'حفظ';

  @override
  String get areasFieldName => 'الاسم';

  @override
  String get areasFieldColour => 'اللون';

  @override
  String get areasFieldDescription => 'الوصف';

  @override
  String get areasFieldOptional => 'اختياري';

  @override
  String get areasErrorNameRequired => 'أعطِ المجال اسمًا.';

  @override
  String areasErrorNameTooLong(int max) {
    return 'استخدم $max حرفًا أو أقل.';
  }

  @override
  String areasDeleteTitle(String name) {
    return 'حذف ⁨$name⁩؟';
  }

  @override
  String get areasDeleteMessage =>
      'تُنقل مشاريعه أولًا إلى «بلا مجال». يُحذف المجال فقط: مشاريعه ومهامها تبقى.';

  @override
  String get areasDeleteMessageEmpty =>
      'ليس لهذا المجال مشاريع. يُحذف المجال فقط.';

  @override
  String get areasDeleteConfirm => 'نقل المشاريع وحذف المجال';

  @override
  String get areasDeleteConfirmEmpty => 'حذف المجال';

  @override
  String get areasDeleteProjectsKept => 'مشاريع نُقلت إلى «بلا مجال»';

  @override
  String get areasDeleteTasksKept => 'مهام مفتوحة باقية';

  @override
  String areasToastDeleted(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'مشاريعه الـ$count الآن في «بلا مجال».',
      many: 'مشاريعه الـ$count الآن في «بلا مجال».',
      few: 'مشاريعه الـ$count الآن في «بلا مجال».',
      two: 'مشروعاه الآن في «بلا مجال».',
      one: 'مشروعه الآن في «بلا مجال».',
    );
    return 'تم حذف ⁨$name⁩. $_temp0';
  }

  @override
  String areasToastDeletedEmpty(String name) {
    return 'تم حذف ⁨$name⁩.';
  }

  @override
  String get areasDetailAddProject => 'إضافة مشروع';

  @override
  String get areasDetailEdit => 'تعديل المجال';

  @override
  String get areasDetailEmptyTitle => 'لا توجد مشاريع في هذا المجال';

  @override
  String get areasDetailEmptyBody =>
      'أضف مشروعًا هنا، أو انقل مشروعًا موجودًا من قائمته.';

  @override
  String get tagsTitle => 'الوسوم';

  @override
  String get tagsBack => 'رجوع';

  @override
  String get tagsCancel => 'إلغاء';

  @override
  String get tagsAddHint => 'اسم الوسم الجديد';

  @override
  String get tagsAddLabel => 'اسم الوسم الجديد';

  @override
  String get tagsAddButton => 'إضافة وسم';

  @override
  String tagsUseExisting(String name) {
    return 'الإبقاء على \"⁨$name⁩\" بدلًا منه';
  }

  @override
  String get tagsSearchHint => 'ابحث في الوسوم';

  @override
  String get tagsSearchLabel => 'ابحث في الوسوم';

  @override
  String get tagsClearSearch => 'مسح البحث';

  @override
  String get tagsSortLabel => 'ترتيب الوسوم';

  @override
  String get tagsSortName => 'الاسم';

  @override
  String get tagsSortUsage => 'الأكثر استخدامًا';

  @override
  String get tagsEmptyTitle => 'لا توجد وسوم بعد';

  @override
  String get tagsEmptyBody =>
      'تعلّم الوسوم المهام عبر المشاريع، مثل «مشوار» أو «بانتظار». أضف وسمًا في الأعلى ثم ضعه على أي مهمة.';

  @override
  String get tagsEmptyAction => 'إضافة وسم';

  @override
  String get tagsNoResultsTitle => 'لا توجد وسوم مطابقة';

  @override
  String get tagsNoResultsBody => 'جرّب بحثًا مختلفًا.';

  @override
  String get tagsNoResultsClear => 'مسح البحث';

  @override
  String tagsUsage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مهمة',
      many: '$count مهمة',
      few: '$count مهام',
      two: 'مهمتان',
      one: 'مهمة واحدة',
    );
    return '$_temp0';
  }

  @override
  String get tagsErrorNameRequired => 'أعطِ الوسم اسمًا.';

  @override
  String tagsErrorNameTooLong(int max) {
    return 'استخدم $max حرفًا أو أقل.';
  }

  @override
  String tagsErrorTaken(String name) {
    return 'يوجد بالفعل وسم باسم \"⁨$name⁩\".';
  }

  @override
  String tagsErrorSimilar(String name) {
    return 'هذا قريب جدًا من الوسم الموجود \"⁨$name⁩\".';
  }

  @override
  String tagsMenuLabel(String name) {
    return 'إجراءات ⁨$name⁩';
  }

  @override
  String get tagsMenuRename => 'إعادة تسمية';

  @override
  String get tagsMenuColour => 'تغيير اللون';

  @override
  String get tagsMenuShowTasks => 'إظهار المهام';

  @override
  String get tagsMenuMerge => 'دمج في وسم آخر';

  @override
  String get tagsMenuDelete => 'حذف الوسم';

  @override
  String get tagsColourLabel => 'لون الوسم';

  @override
  String tagsRenameLabel(String name) {
    return 'إعادة تسمية ⁨$name⁩';
  }

  @override
  String get tagsRenameSave => 'حفظ';

  @override
  String tagsMergeInstead(String name, String existing) {
    return 'دمج \"⁨$name⁩\" في \"⁨$existing⁩\" بدلًا من ذلك';
  }

  @override
  String tagsMergeTitle(String name) {
    return 'دمج ⁨$name⁩';
  }

  @override
  String tagsMergeMessage(String name) {
    return 'كل مهمة موسومة بـ⁨$name⁩ تحصل على الوسم الذي تختاره، ثم يُزال ⁨$name⁩.';
  }

  @override
  String get tagsMergeTargetLabel => 'الإبقاء على هذا الوسم';

  @override
  String get tagsMergeTargetHint => 'اختر وسمًا';

  @override
  String tagsMergeOption(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مهمة',
      many: '$count مهمة',
      few: '$count مهام',
      two: 'مهمتان',
      one: 'مهمة واحدة',
    );
    return '⁨$name⁩ ($_temp0)';
  }

  @override
  String get tagsMergeNoOthers => 'لا يوجد وسم آخر للدمج فيه.';

  @override
  String tagsMergeGain(String name) {
    return 'مهام ستحصل على ⁨$name⁩';
  }

  @override
  String tagsMergeAlready(String name) {
    return 'مهام لها ⁨$name⁩ بالفعل';
  }

  @override
  String tagsMergeRemoved(String name) {
    return 'سيُزال الوسم ⁨$name⁩';
  }

  @override
  String get tagsMergeIrreversible => 'لا يمكن التراجع عن الدمج.';

  @override
  String get tagsMergeConfirm => 'دمج الوسوم';

  @override
  String get tagsMergeNeedTarget => 'اختر أولًا أي وسم تُبقي عليه.';

  @override
  String get tagsMergeBusy => 'جارٍ الدمج';

  @override
  String get tagsMergeFailed => 'فشل الدمج ولم يتغير شيء.';

  @override
  String tagsToastMerged(String source, String target, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'حصلت $count مهمة على',
      many: 'حصلت $count مهمة على',
      few: 'حصلت $count مهام على',
      two: 'حصلت مهمتان على',
      one: 'حصلت مهمة واحدة على',
    );
    return 'تم دمج ⁨$source⁩ في ⁨$target⁩. $_temp0 ⁨$target⁩.';
  }

  @override
  String tagsDeleteTitle(String name) {
    return 'حذف ⁨$name⁩؟';
  }

  @override
  String get tagsDeleteMessage =>
      'يُزال الوسم من كل مهمة. أما المهام نفسها فتبقى.';

  @override
  String get tagsDeleteConfirm => 'حذف الوسم';

  @override
  String get tagsDeleteTasks => 'مهام ستفقد هذا الوسم';

  @override
  String tagsToastDeleted(String name) {
    return 'تم حذف ⁨$name⁩.';
  }

  @override
  String get rruleFormTitle => 'التكرار';

  @override
  String get rruleFormTitleNew => 'مهمة متكررة جديدة';

  @override
  String get rruleFormResize => 'تغيير حجم اللوحة';

  @override
  String get rruleLoadFailed => 'تعذّر تحميل التكرار.';

  @override
  String get rruleFieldTitle => 'المهمة';

  @override
  String get rruleTitleHint => 'ما الذي يتكرر، مثل سقي النباتات';

  @override
  String get rruleFieldFrequency => 'يتكرر';

  @override
  String get rruleFreqDaily => 'كل يوم';

  @override
  String get rruleFreqWeekdays => 'كل يوم عمل';

  @override
  String get rruleFreqWeekly => 'كل أسبوع';

  @override
  String get rruleFreqBiweekly => 'كل أسبوعين';

  @override
  String get rruleFreqMonthly => 'كل شهر';

  @override
  String get rruleFreqLastDay => 'آخر يوم في الشهر';

  @override
  String get rruleFreqCustom => 'كل عدد من الأيام';

  @override
  String get rruleFieldInterval => 'يتكرر كل';

  @override
  String get rruleIntervalUnit => 'أيام';

  @override
  String get rruleIntervalHelp => 'عدد الأيام الكاملة بين مرة والتي تليها.';

  @override
  String get rruleFieldStart => 'أول تاريخ';

  @override
  String get rruleDateHint => 'اختر تاريخًا';

  @override
  String get rruleFieldEnd => 'ينتهي';

  @override
  String get rruleEndNever => 'أبدًا';

  @override
  String get rruleEndOnDate => 'في تاريخ';

  @override
  String get rruleEndAfter => 'بعد عدد معين';

  @override
  String get rruleFieldEndDate => 'آخر تاريخ';

  @override
  String get rruleFieldCount => 'عدد مرات الحدوث';

  @override
  String get rruleCountUnit => 'مرات';

  @override
  String get rruleFieldPriority => 'الأولوية';

  @override
  String get rruleActiveLabel => 'نشط';

  @override
  String get rruleActiveOn => 'تظهر المرات الجديدة في قوائمك.';

  @override
  String get rruleActiveOff => 'متوقف مؤقتًا: لا تظهر أي مرات حتى تعيد تشغيله.';

  @override
  String get rruleCancel => 'إلغاء';

  @override
  String get rruleCreate => 'إنشاء';

  @override
  String get rruleSave => 'حفظ';

  @override
  String get rruleDeleteButton => 'حذف المهمة والسلسلة';

  @override
  String get rruleErrTitle => 'أعطِ المهمة اسمًا.';

  @override
  String get rruleErrInterval => 'أدخل عددًا صحيحًا من الأيام، 1 أو أكثر.';

  @override
  String rruleErrIntervalLarge(int max) {
    return 'استخدم $max يومًا أو أقل.';
  }

  @override
  String get rruleErrEndDateMissing => 'اختر آخر تاريخ.';

  @override
  String get rruleErrEndBeforeStart => 'لا يمكن أن يسبق آخر تاريخ أول تاريخ.';

  @override
  String get rruleErrCount => 'أدخل عددًا صحيحًا من المرات، 1 أو أكثر.';

  @override
  String rruleErrCountLarge(int max) {
    return 'استخدم $max مرة أو أقل.';
  }

  @override
  String get rruleBannerExists =>
      'هذه المهمة تتكرر بالفعل. أغلق هذه النافذة وافتحها مرة أخرى لتعديل التكرار الموجود.';

  @override
  String get rruleBannerGone =>
      'حُذف هذا التكرار من مكان آخر، لذا لم يُحفظ شيء.';

  @override
  String get rruleBannerTaskGone => 'هذه المهمة لم تعد موجودة.';

  @override
  String get rrulePreviewTitle => 'معاينة';

  @override
  String get rrulePreviewToggle => 'إظهار المعاينة أو إخفاؤها';

  @override
  String get rrulePreviewInvalid => 'أصلح الحقول المعلّمة لترى متى يتكرر.';

  @override
  String rruleSentence(String description) {
    return 'سيتكرر هذا: ⁨$description⁩.';
  }

  @override
  String get rruleNextDates => 'التواريخ القادمة';

  @override
  String get rruleNoDates => 'لا توجد تواريخ من اليوم: انتهى التكرار بالفعل.';

  @override
  String get rruleInToday => 'اليوم';

  @override
  String get rruleInTomorrow => 'غدًا';

  @override
  String rruleInDays(int count) {
    return 'بعد $count من الأيام';
  }

  @override
  String rruleDaysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'قبل $count يوم',
      many: 'قبل $count يومًا',
      few: 'قبل $count أيام',
      two: 'قبل يومين',
      one: 'قبل يوم',
    );
    return '$_temp0';
  }

  @override
  String rruleDateClamped(String date) {
    return '⁨$date⁩ (آخر يوم)';
  }

  @override
  String rruleNoteShortMonth(int day) {
    return 'الأشهر التي فيها أقل من $day يومًا تستخدم آخر يوم فيها بدلًا من ذلك.';
  }

  @override
  String rruleNoteShortMonthExample(int day, String date) {
    return 'الأشهر التي فيها أقل من $day يومًا تستخدم آخر يوم فيها بدلًا من ذلك، مثل ⁨$date⁩.';
  }

  @override
  String get rruleNoteLastDay =>
      'تقع كل مرة في آخر يوم من شهرها، مهما كان طوله.';

  @override
  String rruleNoteWeekdayLater(String date) {
    return 'أول تاريخ هو عطلة نهاية أسبوع، لذا فأول مرة هي ⁨$date⁩.';
  }

  @override
  String get rruleNoteAlreadyEnded =>
      'ينتهي هذا التكرار قبل اليوم، لذا لن يظهر في قوائمك.';

  @override
  String get rruleNoteNeverEnds =>
      'ليس له نهاية، لذا يستمر حتى توقفه مؤقتًا أو تحذفه.';

  @override
  String get rruleEveryDay => 'كل يوم';

  @override
  String get rruleEveryWeekday => 'كل يوم عمل';

  @override
  String get rruleEveryWeek => 'كل أسبوع';

  @override
  String get rruleEveryTwoWeeks => 'كل أسبوعين';

  @override
  String rruleMonthlyOnDay(int day) {
    return 'كل شهر في اليوم $day';
  }

  @override
  String get rruleLastDay => 'آخر يوم من كل شهر';

  @override
  String rruleEveryNDays(int count) {
    return 'كل $count من الأيام';
  }

  @override
  String rruleDescribeUntil(String summary, String date) {
    return '⁨$summary⁩، حتى ⁨$date⁩';
  }

  @override
  String rruleDescribeCount(String summary, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مرة',
      many: '$count مرة',
      few: '$count مرات',
      two: 'مرتين',
      one: 'مرة واحدة',
    );
    return '⁨$summary⁩، $_temp0';
  }

  @override
  String rruleDeleteTitle(String title) {
    return 'حذف ⁨$title⁩؟';
  }

  @override
  String get rruleDeleteMessage =>
      'تُحذف المهمة المتكررة وتكرارها، وتُحذف معها كل مرة أكملتها أو تخطيتها أو غيّرتها. المرات ليست مهامَّ مستقلة، لذا لا يُحفظ شيء كسجل. يمكنك التراجع عن ذلك لبضع دقائق.';

  @override
  String get rruleDeleteConfirm => 'حذف';

  @override
  String get rruleDeleteSeries => 'المهمة المتكررة';

  @override
  String get rruleDeleteRules => 'قواعد التكرار';

  @override
  String get rruleDeleteChanged => 'المرات المكتملة أو المتخطّاة أو المعدّلة';

  @override
  String get rruleDeleteReminders => 'التذكيرات';

  @override
  String get rruleDeleteSubtasks => 'المهام الفرعية';

  @override
  String rruleToastDeleted(String title) {
    return 'تم حذف ⁨$title⁩.';
  }

  @override
  String rruleToastPaused(String title) {
    return 'تم إيقاف ⁨$title⁩ مؤقتًا.';
  }

  @override
  String rruleToastResumed(String title) {
    return 'تم استئناف ⁨$title⁩.';
  }

  @override
  String get rruleListNew => 'مهمة متكررة جديدة';

  @override
  String get rruleListEmptyTitle => 'لا شيء يتكرر بعد';

  @override
  String get rruleListEmpty =>
      'المهمة المتكررة تعود من تلقاء نفسها: دفع الإيجار كل شهر في اليوم الأول، أو سقي النباتات كل اثنين. وفي كل مرة تظهر يمكنك إكمالها أو تخطيها أو نقلها دون تغيير الباقي.';

  @override
  String rruleListNext(String date) {
    return 'التالي: ⁨$date⁩';
  }

  @override
  String get rruleListNoNext => 'لا يوجد تاريخ قادم';

  @override
  String rruleListMovedFrom(String date) {
    return 'نُقلت من ⁨$date⁩';
  }

  @override
  String get rruleListPaused => 'متوقفة مؤقتًا';

  @override
  String get rruleListEnded => 'منتهية';

  @override
  String rruleListChanged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'عُدّلت $count مرة',
      many: 'عُدّلت $count مرة',
      few: 'عُدّلت $count مرات',
      two: 'عُدّلت مرتان',
      one: 'عُدّلت مرة واحدة',
    );
    return '$_temp0';
  }

  @override
  String rruleListEditLabel(String title) {
    return 'تعديل تكرار ⁨$title⁩';
  }

  @override
  String rruleListActionsLabel(String title) {
    return 'إجراءات ⁨$title⁩';
  }

  @override
  String get rruleMenuEdit => 'تعديل التكرار';

  @override
  String get rruleMenuPause => 'إيقاف مؤقت';

  @override
  String get rruleMenuResume => 'استئناف';

  @override
  String get rruleMenuDelete => 'حذف المهمة والسلسلة';

  @override
  String get occSectionTitle => 'المتكررة';

  @override
  String occCompleteLabel(String title) {
    return 'إكمال ⁨$title⁩ لهذا اليوم';
  }

  @override
  String occMenuLabel(String title) {
    return 'إجراءات ⁨$title⁩';
  }

  @override
  String occTagMoved(String date) {
    return 'نُقلت من ⁨$date⁩';
  }

  @override
  String get occTagChanged => 'معدّلة';

  @override
  String get occActionComplete => 'إكمال هذه المرة';

  @override
  String get occActionSkip => 'تخطي هذه المرة';

  @override
  String get occActionMove => 'نقل إلى يوم آخر';

  @override
  String get occActionPriority => 'أولوية هذه المرة';

  @override
  String get occActionEdit => 'تعديل هذه المرة';

  @override
  String get occActionClear => 'إعادتها إلى التكرار';

  @override
  String get occActionEditRepeat => 'تعديل التكرار';

  @override
  String get occActionMore => 'المزيد';

  @override
  String occToastCompleted(String title) {
    return 'اكتملت ⁨$title⁩ لهذا اليوم.';
  }

  @override
  String occToastSkipped(String title) {
    return 'تم تخطي ⁨$title⁩ لهذا اليوم.';
  }

  @override
  String occToastMoved(String title, String date) {
    return 'نُقلت ⁨$title⁩ إلى ⁨$date⁩.';
  }

  @override
  String occToastPriority(String title) {
    return 'تم تغيير أولوية ⁨$title⁩ لهذا اليوم.';
  }

  @override
  String occToastEdited(String title) {
    return 'تم تعديل ⁨$title⁩ لهذا اليوم.';
  }

  @override
  String occToastCleared(String title) {
    return 'أُعيدت ⁨$title⁩ إلى التكرار.';
  }

  @override
  String occToastSkippedOlder(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تم تخطي $count مرة سابقة.',
      many: 'تم تخطي $count مرة سابقة.',
      few: 'تم تخطي $count مرات سابقة.',
      two: 'تم تخطي مرتين سابقتين.',
      one: 'تم تخطي مرة سابقة واحدة.',
    );
    return '$_temp0';
  }

  @override
  String get occRuleGone => 'حُذفت هذه المهمة المتكررة، لذا لم يتغير شيء.';

  @override
  String occOlderTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مرة سابقة متأخرة',
      many: '$count مرة سابقة متأخرة',
      few: '$count مرات سابقة متأخرة',
      two: 'مرتان سابقتان متأخرتان',
      one: 'مرة سابقة واحدة متأخرة',
    );
    return '$_temp0';
  }

  @override
  String occOlderBody(int days) {
    return 'أقدم من $days يومًا، لذا أُبقيت خارج القائمة.';
  }

  @override
  String get occOlderSkip => 'تخطيها كلها';

  @override
  String occSheetTitle(String title) {
    return '⁨$title⁩';
  }

  @override
  String occSheetScheduled(String date) {
    return 'مجدولة في ⁨$date⁩';
  }

  @override
  String get occSheetDate => 'اليوم';

  @override
  String get occSheetPriority => 'الأولوية';

  @override
  String get occSheetNotes => 'ملاحظة';

  @override
  String get occSheetOptional => 'اختياري';

  @override
  String get occSheetHelp =>
      'تنطبق هذه التغييرات على هذا اليوم فقط. تبقى المهمة المتكررة وأيامها الأخرى كما هي.';

  @override
  String get occSheetClear => 'إعادة';

  @override
  String get occSheetCancel => 'إلغاء';

  @override
  String get occSheetSave => 'حفظ';

  @override
  String get occOlderShowAll => 'إظهار كل واحدة';

  @override
  String get occOlderHide => 'إخفاؤها';

  @override
  String get occRulePaused =>
      'هذه المهمة المتكررة متوقفة مؤقتًا، لذا لم يتغير شيء.';

  @override
  String get rstopMenu => 'إيقاف التكرار مع إبقاء المهمة';

  @override
  String get rstopHelp =>
      'تبقى المهمة مع ملاحظاتها ومهامها الفرعية ووسومها. يُزال التكرار والتغييرات على الأيام المفردة فقط.';

  @override
  String rstopTitle(String title) {
    return 'إيقاف تكرار ⁨$title⁩؟';
  }

  @override
  String rstopMessage(String title) {
    return 'تصبح ⁨$title⁩ مهمة عادية مرة أخرى وتظهر في قوائم مهامك. تبقى ملاحظاتها ومهامها الفرعية ووسومها. يمكنك التراجع عن ذلك لبضع دقائق.';
  }

  @override
  String get rstopConfirm => 'إيقاف التكرار';

  @override
  String get rstopRule => 'قاعدة التكرار';

  @override
  String get rstopChanged => 'أيام مكتملة أو متخطّاة أو معدّلة ستُزال';

  @override
  String rstopToast(String title) {
    return 'لم تعد ⁨$title⁩ تتكرر.';
  }

  @override
  String get rstopNotice =>
      'ستتكرر هذه المهمة. تنتقل إلى قائمة المتكررة وتظهر على شكل مرات. تبقى ملاحظاتها ومهامها الفرعية ووسومها مع المهمة.';

  @override
  String get rstopOpenTask => 'فتح المهمة';

  @override
  String get inboxTitle => 'صندوق الوارد';

  @override
  String inboxCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count عنصر',
      many: '$count عنصرًا',
      few: '$count عناصر',
      two: 'عنصران',
      one: 'عنصر واحد',
    );
    return '$_temp0';
  }

  @override
  String get inboxSearchHint => 'ابحث في صندوق الوارد';

  @override
  String get inboxSearchLabel => 'ابحث في صندوق الوارد';

  @override
  String get inboxSearchClear => 'مسح البحث';

  @override
  String get inboxSortLabel => 'الترتيب حسب وقت الالتقاط';

  @override
  String get inboxSortNewest => 'الأحدث أولًا';

  @override
  String get inboxSortOldest => 'الأقدم أولًا';

  @override
  String get inboxAddHint => 'أضف إلى صندوق الوارد';

  @override
  String get inboxZeroTitle => 'صندوق وارد فارغ';

  @override
  String get inboxZero => 'كل ما التقطته له مكان. لا شيء ينتظر الفرز.';

  @override
  String get inboxFirstTitle => 'لم يُلتقط شيء بعد';

  @override
  String get inboxFirst =>
      'أي شيء تضيفه دون تاريخ أو مشروع يصل إلى هنا، لتفرزه لاحقًا.';

  @override
  String get inboxFirstAction => 'التقاط مهمة';

  @override
  String get inboxNoResultsTitle => 'لا توجد نتائج';

  @override
  String get inboxNoResults => 'لا توجد مهمة في صندوق الوارد تطابق هذا البحث.';

  @override
  String inboxNoResultsTotal(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مهمة مخفية بسبب البحث.',
      many: '$count مهمة مخفية بسبب البحث.',
      few: '$count مهام مخفية بسبب البحث.',
      two: 'مهمتان مخفيتان بسبب البحث.',
      one: 'مهمة واحدة مخفية بسبب البحث.',
    );
    return '$_temp0';
  }

  @override
  String get inboxTriageTitle => 'فرز هذه المهمة';

  @override
  String get inboxTriageIdle => 'اختر مهمة لفرزها.';

  @override
  String inboxCapturedToday(DateTime time) {
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return 'التُقطت اليوم في $timeString';
  }

  @override
  String inboxCapturedOn(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'التُقطت في $dateString';
  }

  @override
  String get inboxFieldProject => 'المشروع';

  @override
  String get inboxFieldDue => 'الاستحقاق';

  @override
  String get inboxFieldPriority => 'الأولوية';

  @override
  String get inboxFieldTags => 'الوسوم';

  @override
  String get inboxAssignProject => 'تعيين مشروع';

  @override
  String get inboxDueToday => 'اليوم';

  @override
  String get inboxDueTomorrow => 'غدًا';

  @override
  String get inboxDuePick => 'اختر تاريخًا';

  @override
  String get inboxDueClear => 'مسح التاريخ';

  @override
  String get inboxTag => 'إضافة وسم';

  @override
  String get inboxSomeday => 'نقل إلى «يومًا ما»';

  @override
  String get inboxComplete => 'إكمال';

  @override
  String get inboxOpen => 'فتح التفاصيل';

  @override
  String get inboxDelete => 'حذف';

  @override
  String get inboxKeysHint =>
      'المفاتيح: T اليوم، M غدًا، D اختيار تاريخ، P المشروع، من 1 إلى 5 الأولوية، S يومًا ما، C إكمال، J وK للتنقل.';

  @override
  String get taskdetailBreadcrumb => 'المهام';

  @override
  String taskdetailBreadcrumbIn(String project) {
    return 'المهام / ⁨$project⁩';
  }

  @override
  String get taskdetailBack => 'الرجوع إلى المهام';

  @override
  String get taskdetailClose => 'إغلاق المهمة';

  @override
  String get taskdetailEdit => 'تعديل';

  @override
  String get taskdetailMore => 'المزيد من الإجراءات';

  @override
  String get taskdetailDuplicate => 'تكرار المهمة';

  @override
  String get taskdetailDelete => 'حذف المهمة';

  @override
  String get taskdetailTitleHint => 'عنوان المهمة';

  @override
  String get taskdetailFlags => 'خيارات';

  @override
  String taskdetailDueAt(String date, String time) {
    return '⁨$date⁩ في ⁨$time⁩';
  }

  @override
  String get taskdetailNoReminders =>
      'لا توجد تذكيرات. استخدم «تعديل» لإضافة تذكير.';

  @override
  String taskdetailReminderAt(String date, String time) {
    return '⁨$date⁩ في ⁨$time⁩';
  }

  @override
  String taskdetailTagRemove(String name) {
    return 'إزالة الوسم ⁨$name⁩';
  }

  @override
  String get taskdetailSaveFailed =>
      'تعذّر حفظ هذا التغيير، وتمت إعادته كما كان.';

  @override
  String get taskdetailNotesSaved => 'تم الحفظ';

  @override
  String get taskdetailNotesUnsaved => 'تغييرات غير محفوظة';

  @override
  String get taskdetailNotesSaving => 'جارٍ الحفظ';

  @override
  String get taskdetailNotesFailed => 'تعذّر حفظ الملاحظات';

  @override
  String get taskdetailChangedElsewhere =>
      'تغيّرت هذه المهمة من مكان آخر. أنت ترى أحدث نسخة.';

  @override
  String get taskdetailConflictTitle => 'تغيّرت هذه المهمة أثناء تعديلك';

  @override
  String get taskdetailConflictMessage =>
      'لم يُحفظ نصك غير المحفوظ فوق النسخة الجديدة. احتفظ بتعديلاتك لحفظها فوقها، أو حمّل أحدث نسخة وتجاهلها.';

  @override
  String get taskdetailConflictKeep => 'الاحتفاظ بتعديلاتي';

  @override
  String get taskdetailConflictLatest => 'تحميل الأحدث';

  @override
  String get taskdetailUnsavedTitle => 'تعذّر حفظ ملاحظاتك';

  @override
  String get taskdetailUnsavedMessage =>
      'تجاهل النص غير المحفوظ، أو تابع التعديل وحاول مرة أخرى.';

  @override
  String get taskdetailActivity => 'النشاط';

  @override
  String taskdetailCreated(String when) {
    return 'أُنشئت ⁨$when⁩';
  }

  @override
  String taskdetailEdited(String when) {
    return 'عُدّلت ⁨$when⁩';
  }

  @override
  String taskdetailCompleted(String when) {
    return 'اكتملت ⁨$when⁩';
  }

  @override
  String get taskdetailSubtasks => 'المهام الفرعية';

  @override
  String taskdetailSubtaskProgress(int done, int total) {
    return 'اكتمل $done من $total';
  }

  @override
  String get taskdetailSubtasksError => 'تعذّر تحميل المهام الفرعية.';

  @override
  String get taskdetailSubtaskHint => 'أضف مهمة فرعية';

  @override
  String get taskdetailSubtaskAddLabel => 'عنوان المهمة الفرعية الجديدة';

  @override
  String get taskdetailSubtaskAdd => 'إضافة';

  @override
  String get taskdetailSubtaskTitleLabel => 'عنوان المهمة الفرعية';

  @override
  String taskdetailSubtaskComplete(String title) {
    return 'إكمال ⁨$title⁩';
  }

  @override
  String taskdetailSubtaskReopen(String title) {
    return 'إعادة فتح ⁨$title⁩';
  }

  @override
  String taskdetailSubtaskMore(String title) {
    return 'إجراءات ⁨$title⁩';
  }

  @override
  String get taskdetailSubtaskMenu => 'إجراءات المهمة الفرعية';

  @override
  String get taskdetailSubtaskUp => 'نقل لأعلى';

  @override
  String get taskdetailSubtaskDown => 'نقل لأسفل';

  @override
  String get taskdetailSubtaskMoveEdge => 'هي في نهاية القائمة بالفعل.';

  @override
  String get taskdetailSubtaskDelete => 'حذف المهمة الفرعية';

  @override
  String get taskdetailSubtaskFailed => 'تعذّر حفظ تغيير المهمة الفرعية.';

  @override
  String get taskdetailResize => 'تغيير حجم لوحة المهمة';

  @override
  String get taskdetailDraftToast => 'لم تُحفظ الملاحظات، المس للاستعادة';

  @override
  String get taskdetailDraftConflictToast =>
      'تغيّرت المهمة من مكان آخر، لذا لم يُحفظ نصك. المس للاستعادة.';

  @override
  String get taskdetailDraftDeletedToast => 'حُذفت المهمة، لذا تعذّر حفظ نصك.';

  @override
  String get taskdetailDraftRestore => 'استعادة';

  @override
  String get taskdetailDraftDiscard => 'تجاهل';

  @override
  String get taskdetailDraftCopy => 'نسخ النص';

  @override
  String get taskdetailDraftCopied => 'تم النسخ';

  @override
  String get taskdetailDraftBanner => 'لديك نص غير محفوظ من وقت سابق.';

  @override
  String get taskdetailDeletedTitle => 'حُذفت هذه المهمة';

  @override
  String get taskdetailDeletedMessage =>
      'تعذّر حفظ نصك لأن المهمة حُذفت من مكان آخر. انسخه لتحتفظ به.';

  @override
  String get notifsBack => 'الرجوع إلى الإعدادات';

  @override
  String get notifsRemindersTitle => 'التذكيرات';

  @override
  String get notifsRemindersIntro => 'كل ما هو مجدول لتنبيهك، بتوقيتك المحلي.';

  @override
  String get notifsSettingsTitle => 'إعدادات الإشعارات';

  @override
  String get notifsSettingsIntro =>
      'تُجدول التذكيرات على هذا الجهاز. وتصلك حتى عندما يكون TaskFlow مغلقًا.';

  @override
  String get notifsSectionTitle => 'الإشعارات';

  @override
  String get notifsRowSettingsTitle => 'إعدادات الإشعارات';

  @override
  String get notifsRowSettingsBody =>
      'الإذن وساعات الهدوء ووقت التذكير الافتراضي';

  @override
  String get notifsRowRemindersTitle => 'التذكيرات';

  @override
  String get notifsRowRemindersBody => 'كل ما هو مجدول لتنبيهك';

  @override
  String get notifsLoading => 'جارٍ تحميل التذكيرات';

  @override
  String get notifsLoadError => 'تعذّر تحميل التذكيرات.';

  @override
  String get notifsEmptyTitle => 'لا توجد تذكيرات مجدولة';

  @override
  String get notifsEmptyBody => 'أضف تذكيرًا إلى مهمة وسيظهر هنا.';

  @override
  String get notifsSourceTask => 'مهمة';

  @override
  String get notifsRepeatOnce => 'مرة واحدة';

  @override
  String get notifsRepeatRepeating => 'مهمة متكررة';

  @override
  String get notifsRepeatSnoozed => 'مؤجّل';

  @override
  String notifsFireAt(DateTime date, String time) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString في ⁨$time⁩';
  }

  @override
  String get notifsStatusScheduled => 'مجدول';

  @override
  String get notifsStatusFailed => 'غير مسجّل';

  @override
  String get notifsErrPermissionDenied =>
      'الإشعارات غير مسموح بها، لذا لم يُعطَ النظام هذا التذكير.';

  @override
  String get notifsErrPastTime => 'كان الوقت قد مضى بالفعل.';

  @override
  String get notifsErrInvalidId => 'رفض النظام معرّف هذا التذكير.';

  @override
  String get notifsErrIdCollision => 'تذكير آخر يستخدم معرّف النظام نفسه.';

  @override
  String get notifsErrPlatform => 'لم يقبل النظام هذا التذكير.';

  @override
  String get notifsErrCancelFailed => 'تعذّر على النظام إلغاء هذا التذكير.';

  @override
  String get notifsRetry => 'حاول مرة أخرى';

  @override
  String get notifsChangeTime => 'تغيير الوقت';

  @override
  String get notifsCancelReminder => 'إلغاء التذكير';

  @override
  String get notifsCancelAll => 'إلغاء الكل';

  @override
  String get notifsTest => 'إرسال إشعار تجريبي';

  @override
  String get notifsTestTitle => 'اختبار TaskFlow';

  @override
  String get notifsTestBody => 'إذا كنت تقرأ هذا، فالتذكيرات تصلك.';

  @override
  String get notifsTestSent => 'سيصل إشعار تجريبي خلال بضع ثوانٍ.';

  @override
  String get notifsTestFailed =>
      'تعذّرت جدولة الإشعار التجريبي. راجع المشكلات أعلاه.';

  @override
  String get notifsCancelTitle => 'إلغاء هذا التذكير؟';

  @override
  String notifsCancelMessage(String title) {
    return 'لن تذكّرك ⁨$title⁩ في هذا الوقت. وتبقى المهمة.';
  }

  @override
  String notifsCancelMessageRepeating(String title) {
    return 'يُلغى تذكير هذا اليوم فقط. تظل الأيام الأخرى من ⁨$title⁩ تذكّرك.';
  }

  @override
  String get notifsCancelConfirm => 'إلغاء التذكير';

  @override
  String get notifsKeep => 'الإبقاء عليه';

  @override
  String get notifsCancelAllTitle => 'إلغاء كل التذكيرات؟';

  @override
  String notifsCancelAllMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'يُلغي هذا التذكيرات الـ$count المدرجة هنا.',
      many: 'يُلغي هذا التذكيرات الـ$count المدرجة هنا.',
      few: 'يُلغي هذا التذكيرات الـ$count المدرجة هنا.',
      two: 'يُلغي هذا التذكيرين المدرجين هنا.',
      one: 'يُلغي هذا التذكير الواحد المدرج هنا.',
    );
    return '$_temp0 وتبقى مهامك.';
  }

  @override
  String get notifsCancelAllConfirm => 'إلغاء الكل';

  @override
  String get notifsCancelledToast => 'تم إلغاء التذكير.';

  @override
  String get notifsCancelledAllToast => 'تم إلغاء كل التذكيرات.';

  @override
  String get notifsPermDeniedTitle => 'الإشعارات متوقفة';

  @override
  String get notifsPermDeniedAndroid =>
      'يحجب Android إشعارات TaskFlow، لذا لا يمكن ظهور التذكيرات. اسمح بها لتستعيد التذكيرات.';

  @override
  String get notifsPermDeniedWindows =>
      'إشعارات Windows متوقفة لتطبيق TaskFlow، لذا لا يمكن ظهور التذكيرات. شغّلها من إعدادات Windows.';

  @override
  String get notifsAllow => 'السماح بالإشعارات';

  @override
  String get notifsOpenSettings => 'فتح إعدادات النظام';

  @override
  String get notifsRationaleTitle => 'السماح للتذكيرات بتنبيهك؟';

  @override
  String get notifsRationaleBody =>
      'يطلب TaskFlow إذنًا من نظامك ليظهر التذكير عند موعده، حتى والتطبيق مغلق. لا يغادر شيء جهازك.';

  @override
  String get notifsRationaleContinue => 'متابعة';

  @override
  String get notifsRationaleCancel => 'ليس الآن';

  @override
  String get notifsExactTitle => 'قد تصل التذكيرات متأخرة بضع دقائق';

  @override
  String get notifsExactBody =>
      'لم يسمح Android بالمنبهات الدقيقة لتطبيق TaskFlow. ما زالت التذكيرات تعمل، لكن ليس في الدقيقة المحددة.';

  @override
  String get notifsExactAction => 'السماح بالمنبهات الدقيقة';

  @override
  String notifsFailedTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تعذّر ضبط $count تذكير',
      many: 'تعذّر ضبط $count تذكيرًا',
      few: 'تعذّر ضبط $count تذكيرات',
      two: 'تعذّر ضبط تذكيرين',
      one: 'تعذّر ضبط تذكير واحد',
    );
    return '$_temp0';
  }

  @override
  String get notifsFailedBody => 'لم يقبلها النظام. يوضح كل تذكير أدناه السبب.';

  @override
  String get notifsBatteryTitle => 'بعض الهواتف توقف التذكيرات لتوفير البطارية';

  @override
  String get notifsBatteryBody =>
      'إذا وصلت التذكيرات متأخرة أو لم تصل، فاستثنِ TaskFlow من تحسين البطارية.';

  @override
  String get notifsBatteryAction => 'فتح إعدادات البطارية';

  @override
  String get notifsFocusTitle => 'قد تحجب ميزة مساعد التركيز التذكيرات';

  @override
  String get notifsFocusBody =>
      'عندما يكون التركيز أو عدم الإزعاج مفعّلًا، قد يُبقي Windows الإشعارات بعيدًا عن الأنظار. وتنتظر في مركز الإشعارات.';

  @override
  String get notifsFocusAction => 'فتح إعدادات الإشعارات';

  @override
  String get notifsManualAndroid =>
      'افتح إعدادات Android، ثم التطبيقات، ثم TaskFlow، ثم الإشعارات.';

  @override
  String get notifsManualAndroidBattery =>
      'افتح إعدادات Android، ثم البطارية، واضبط TaskFlow على «غير مقيّد».';

  @override
  String get notifsManualWindows =>
      'افتح إعدادات Windows، ثم النظام، ثم الإشعارات، وشغّل TaskFlow.';

  @override
  String get notifsPermissionHeading => 'الإذن';

  @override
  String get notifsPermAllowed => 'الإشعارات مسموح بها.';

  @override
  String get notifsPermBlocked => 'الإشعارات محظورة.';

  @override
  String get notifsTypesHeading => 'ما الذي يُنبَّه إليه';

  @override
  String get notifsTypeTask => 'تذكيرات المهام';

  @override
  String get notifsTypeHabit => 'تذكيرات العادات';

  @override
  String get notifsTypeStreak => 'سلسلة معرّضة للانقطاع';

  @override
  String get notifsTypeTrigger => 'المشغّلات المجدولة';

  @override
  String get notifsTypeCelebration => 'أصوات الاحتفال';

  @override
  String get notifsArrivesHabits => 'تصل مع العادات.';

  @override
  String get notifsArrivesAutomations => 'تصل مع الأتمتة.';

  @override
  String get notifsArrivesProgression => 'تصل مع التقدّم.';

  @override
  String get notifsQuietHeading => 'ساعات الهدوء';

  @override
  String get notifsQuietToggle => 'إيقاف التذكيرات خلال ساعات الهدوء';

  @override
  String get notifsQuietHelp =>
      'التذكير الذي يقع داخل ساعات الهدوء يصل عند انتهائها.';

  @override
  String get notifsQuietFrom => 'بداية ساعات الهدوء';

  @override
  String get notifsQuietTo => 'نهاية ساعات الهدوء';

  @override
  String get notifsQuietSame => 'يجب أن يختلف وقت البداية عن وقت النهاية.';

  @override
  String get notifsDefaultHeading => 'التذكير الافتراضي';

  @override
  String get notifsDefaultHelp =>
      'يُستخدم عند إضافة تذكير إلى مهمة لها تاريخ استحقاق.';

  @override
  String get notifsDefaultLabel => 'وقت التذكير الافتراضي';

  @override
  String get notifsDefaultAtDue => 'وقت الاستحقاق';

  @override
  String get notifsSeeReminders => 'عرض التذكيرات المجدولة';

  @override
  String get notifsEditTitle => 'تغيير وقت التذكير';

  @override
  String get notifsEditSave => 'حفظ';

  @override
  String get notifsEditCancel => 'إلغاء';

  @override
  String get notifsEditRemove => 'إزالة التذكير';

  @override
  String get notifsEditIncomplete => 'اختر تاريخًا ووقتًا.';

  @override
  String get notifsEditSavedToast => 'تم تغيير وقت التذكير.';

  @override
  String get notifsEmptyAction => 'الذهاب إلى المهام';

  @override
  String get paletteTitle => 'البحث والأوامر';

  @override
  String get paletteScreenTitle => 'البحث';

  @override
  String get paletteBack => 'رجوع';

  @override
  String get paletteInputHint => 'ابحث أو اكتب أمرًا';

  @override
  String get paletteInputLabel => 'ابحث في المهام والمشاريع والأوامر';

  @override
  String get paletteClear => 'مسح البحث';

  @override
  String get paletteFilterLabel => 'تصفية النتائج حسب النوع';

  @override
  String get paletteFilterAll => 'الكل';

  @override
  String get paletteKindTask => 'المهام';

  @override
  String get paletteKindProject => 'المشاريع';

  @override
  String get paletteKindArea => 'المجالات';

  @override
  String get paletteKindTag => 'الوسوم';

  @override
  String get paletteKindSetting => 'الإعدادات';

  @override
  String get paletteKindCommand => 'الأوامر';

  @override
  String get paletteSuggested => 'أوامر مقترحة';

  @override
  String get paletteRecentSearches => 'عمليات البحث الأخيرة';

  @override
  String get paletteRecentItems => 'العناصر الأخيرة';

  @override
  String get paletteClearRecents => 'مسح الكل';

  @override
  String get paletteSearching => 'جارٍ البحث';

  @override
  String paletteGroupFailed(String group) {
    return 'تعذّر البحث في ⁨$group⁩. النتائج الأخرى ما زالت هنا.';
  }

  @override
  String paletteNoResults(String query) {
    return 'لا شيء يطابق \"⁨$query⁩\".';
  }

  @override
  String get paletteNoResultsHint =>
      'جرّب كلمات أقل أو أقصر، أو اضبط عامل التصفية على «الكل».';

  @override
  String paletteCreateTask(String query) {
    return 'إنشاء المهمة \"⁨$query⁩\"';
  }

  @override
  String get paletteShowAll => 'عرض المزيد من النتائج';

  @override
  String get paletteTip =>
      'استخدم مفتاحي السهم لأعلى ولأسفل للتنقل، وEnter للاختيار، وTab للتصفية، وEsc للإغلاق.';

  @override
  String get paletteActionOpen => 'فتح';

  @override
  String get paletteActionComplete => 'إكمال';

  @override
  String paletteCompleted(String title) {
    return 'اكتملت ⁨$title⁩.';
  }

  @override
  String get paletteCompleteFailed => 'تعذّر إكمال المهمة.';

  @override
  String paletteTaskAdded(String title) {
    return 'تمت إضافة \"⁨$title⁩\" إلى صندوق الوارد.';
  }

  @override
  String get paletteTitleTooLong =>
      'هذا العنوان أطول من أن يكون عنوان مهمة. اختصره وحاول مرة أخرى.';

  @override
  String get paletteTaskDone => 'تم';

  @override
  String paletteDueOn(String date) {
    return 'مستحقة في ⁨$date⁩';
  }

  @override
  String get paletteCmdCreateTask => 'إنشاء مهمة';

  @override
  String get paletteCmdCreateTaskHint => 'أضف مهمة إلى صندوق الوارد';

  @override
  String get paletteCmdGoToday => 'الذهاب إلى اليوم';

  @override
  String get paletteCmdGoInbox => 'الذهاب إلى صندوق الوارد';

  @override
  String get paletteCmdGoTasks => 'الذهاب إلى المهام';

  @override
  String get paletteCmdGoCalendar => 'الذهاب إلى التقويم';

  @override
  String get paletteCmdGoProjects => 'الذهاب إلى المشاريع';

  @override
  String get paletteCmdGoSettings => 'الذهاب إلى الإعدادات';

  @override
  String get paletteCmdNavigation => 'التنقل';

  @override
  String get paletteCmdToggleTheme => 'تبديل السمة';

  @override
  String get paletteCmdToggleThemeHint => 'بين الفاتح والداكن';

  @override
  String get paletteCmdExport => 'تصدير البيانات';

  @override
  String get paletteCmdExportHint => 'انسخ بياناتك احتياطيًا أو صدّرها';

  @override
  String get paletteSettingBackupHint =>
      'النسخ الاحتياطي والاستعادة والاستيراد';

  @override
  String get paletteKindNote => 'الملاحظات';

  @override
  String get paletteCmdGoNotes => 'الذهاب إلى الملاحظات';

  @override
  String get paletteCmdGoReading => 'فتح قائمة القراءة';

  @override
  String get paletteCmdGoRoadmap => 'فتح خارطة الطريق';

  @override
  String get paletteCmdGoDependencies => 'فتح مخطط التبعيات';

  @override
  String get paletteCmdGoWhiteboard => 'فتح السبّورة';

  @override
  String get paletteCmdGoKnowledgeGraph => 'فتح مخطط المعرفة';

  @override
  String get paletteCmdGoTemplates => 'فتح القوالب';

  @override
  String get syncSectionTitle => 'المزامنة';

  @override
  String get syncRowTitle => 'المزامنة بين الأجهزة';

  @override
  String get syncRowBodyOff => 'أبقِ مهامك متطابقة على حاسوبك وهاتفك';

  @override
  String get syncRowBodyOn => 'مفعّلة';

  @override
  String get syncBack => 'الرجوع إلى الإعدادات';

  @override
  String get syncTitle => 'المزامنة';

  @override
  String get syncLoadFailed => 'تعذّر تحميل إعدادات المزامنة.';

  @override
  String get syncSetupIntro =>
      'تُبقي المزامنة مهامك متطابقة على كل أجهزتك، دون أي حساب أو خادم. تنتقل بياناتك بين أجهزتك أنت فقط، وهي مشفّرة برمز اقتران لا يملكه غيرك.';

  @override
  String get syncSetupNameLabel => 'اسم هذا الجهاز';

  @override
  String get syncSetupNameHint => 'مثال: حاسوب المكتب';

  @override
  String get syncSetupHowTitle => 'كيف تريد ربط أجهزتك؟';

  @override
  String get syncSetupLanTitle => 'شبكة Wi-Fi نفسها';

  @override
  String get syncSetupLanBody =>
      'تجد الأجهزة على الشبكة نفسها بعضها بعضًا. يجب أن يكون TaskFlow مفتوحًا على كليهما للمزامنة.';

  @override
  String get syncSetupFolderTitle => 'مجلد مشترك';

  @override
  String get syncSetupFolderBody =>
      'استخدم مجلدًا تُبقيه أداة أخرى متطابقًا على أجهزتك، مثل Syncthing أو OneDrive.';

  @override
  String get syncSetupFolderAndroid =>
      'غير متاح على Android. استخدم شبكة Wi-Fi نفسها على هاتفك.';

  @override
  String get syncSetupFolderPick => 'اختيار مجلد';

  @override
  String get syncSetupFolderDialog => 'اختر مجلد المزامنة المشترك';

  @override
  String get syncSetupFolderNone => 'لم يُختر مجلد بعد.';

  @override
  String syncSetupFolderPicked(String path) {
    return 'المجلد: ⁨$path⁩';
  }

  @override
  String get syncSetupCodeTitle => 'رمز الاقتران';

  @override
  String get syncSetupNewTitle => 'بدء مجموعة جديدة';

  @override
  String get syncSetupNewBody =>
      'هذا هو الجهاز الأول. ينشئ رمزًا تدخله على الأجهزة الأخرى.';

  @override
  String get syncSetupJoinTitle => 'الانضمام برمز';

  @override
  String get syncSetupJoinBody => 'يعرض جهاز آخر رمزًا بالفعل. أدخله هنا.';

  @override
  String get syncSetupWarnCode =>
      'أبقِ هذا الرمز سريًا. كل من يملكه يستطيع قراءة بياناتك المزامَنة. يمكنك عرضه مرة أخرى لاحقًا في المزامنة.';

  @override
  String get syncSetupCodeLabel => 'الرمز من جهازك الآخر';

  @override
  String get syncSetupCodeHint => 'أحرف وأرقام، مثل 0G4W2-...';

  @override
  String get syncSetupNeedFolder => 'اختر مجلدًا أولًا.';

  @override
  String get syncSetupNeedCode => 'أدخل الرمز من جهازك الآخر أولًا.';

  @override
  String get syncSetupGo => 'تشغيل المزامنة';

  @override
  String get syncCodeInvalid =>
      'هذا الرمز غير صالح. يتكون من 26 حرفًا ورقمًا؛ والشرطات والمسافات لا تهم.';

  @override
  String get syncCodeCopy => 'نسخ';

  @override
  String get syncCodePaste => 'لصق';

  @override
  String get syncCodeCopied => 'تم نسخ الرمز.';

  @override
  String get syncStatusIdle => 'جاهز للمزامنة.';

  @override
  String get syncStatusRunning => 'جارٍ المزامنة...';

  @override
  String get syncStatusUpToDate => 'محدّث.';

  @override
  String get syncStatusPartial => 'تمت المزامنة، لكن بعض الأجهزة لم تستجب';

  @override
  String syncStatusPartialBody(String devices) {
    return 'لا تستجيب: ⁨$devices⁩. ستُعاد المحاولة معها.';
  }

  @override
  String get syncStatusUnreachable => 'تعذّر الوصول إلى أجهزتك الأخرى';

  @override
  String get syncStatusUnreachableLan =>
      'تأكد من أن الأجهزة الأخرى تعمل، وأن TaskFlow مفتوح عليها، وأنها على شبكة Wi-Fi نفسها. لا شيء يضيع؛ تنتظر التغييرات حتى يمكن إرسالها.';

  @override
  String get syncStatusUnreachableFolder =>
      'تأكد من أن المجلد متاح وأن الأداة التي تزامنه تعمل. لا شيء يضيع؛ تنتظر التغييرات حتى يمكن إرسالها.';

  @override
  String get syncStatusUpdate => 'حدّث TaskFlow على هذا الجهاز للمزامنة';

  @override
  String get syncStatusUpdateBody =>
      'يعمل جهاز آخر بإصدار أحدث. لا شيء يضيع؛ ينتظر هذا الجهاز حتى يُحدَّث.';

  @override
  String get syncStatusCatchingUp => 'جارٍ اللحاق بأجهزتك الأخرى';

  @override
  String get syncStatusCatchingUpBody =>
      'غاب هذا الجهاز وقتًا طويلًا. يقرأ نسخة جديدة قبل أن يرسل أي شيء، حتى لا تعود العناصر المحذوفة قديمًا.';

  @override
  String get syncStatusFailed => 'لم تعمل المزامنة';

  @override
  String get syncStatusFailedBody =>
      'جرّب «مزامنة الآن» مرة أخرى. إذا استمر الفشل، فانسخ بيانات المقارنة أدناه وأبلغ عنها.';

  @override
  String get syncNeverSynced => 'لم تتم المزامنة بعد.';

  @override
  String syncLastSync(DateTime date, DateTime time) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return 'آخر مزامنة $dateString في $timeString.';
  }

  @override
  String get syncNow => 'مزامنة الآن';

  @override
  String get syncNowRunning => 'المزامنة تعمل بالفعل.';

  @override
  String get syncClockTitle => 'مشكلة في الساعة';

  @override
  String get syncClockBody =>
      'التغييرات القادمة من جهاز تتقدم ساعته أكثر من يوم تُحجز، حتى لا تُربك ساعة خاطئة واحدة بقية الأجهزة. صحّح التاريخ والوقت على ذلك الجهاز ثم اضغط «مزامنة الآن». لا شيء يضيع أثناء الانتظار.';

  @override
  String get syncDevicesTitle => 'الأجهزة';

  @override
  String get syncThisDevice => 'هذا الجهاز';

  @override
  String get syncNameSave => 'حفظ الاسم';

  @override
  String get syncDeviceNone =>
      'لا يوجد جهاز آخر بعد. أعدّ المزامنة على جهازك الآخر بالرمز نفسه.';

  @override
  String syncDeviceSeen(DateTime date, DateTime time) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return 'شوهد آخر مرة $dateString في $timeString';
  }

  @override
  String get syncDeviceStale =>
      'لم يُشاهد منذ وقت طويل. انسَه إذا لم تعد تستخدمه.';

  @override
  String get syncDeviceNewer => 'يعمل بإصدار أحدث من هذا الجهاز.';

  @override
  String get syncDeviceOlder => 'يعمل بإصدار أقدم. يحتاج إلى تحديث.';

  @override
  String get syncDeviceForget => 'نسيان';

  @override
  String syncForgetTitle(String name) {
    return 'نسيان ⁨$name⁩؟';
  }

  @override
  String get syncForgetBody =>
      'تتوقف الأجهزة الأخرى عن انتظاره قبل أن تنظّف عمليات الحذف القديمة. وإذا عاد بعد وقت طويل فسيلحق أولًا من نسخة جديدة. لا يُحذف شيء على هذا الجهاز.';

  @override
  String get syncPlatformWindows => 'حاسوب Windows';

  @override
  String get syncPlatformAndroid => 'هاتف Android';

  @override
  String get syncPlatformOther => 'جهاز';

  @override
  String get syncNearbyTitle => 'وُجد على هذه الشبكة';

  @override
  String get syncNearbyNone =>
      'لم يُعثر على جهاز بعد. افتح TaskFlow على الجهاز الآخر وانتظر بضع ثوانٍ.';

  @override
  String get syncAddressTitle => 'إضافة جهاز بالعنوان';

  @override
  String get syncAddressBody =>
      'بعض شبكات Wi-Fi تمنع الأجهزة من العثور على بعضها. اكتب العنوان الظاهر على الجهاز الآخر.';

  @override
  String syncMyAddresses(String addresses) {
    return 'يمكن الوصول إلى هذا الجهاز على: ⁨$addresses⁩';
  }

  @override
  String get syncAddressLabel => 'العنوان';

  @override
  String get syncAddressHint => '192.168.1.20:47601';

  @override
  String get syncAddressAdd => 'إضافة';

  @override
  String get syncAddressRemove => 'إزالة';

  @override
  String get syncAddressInvalid => 'هذا ليس عنوانًا مثل 192.168.1.20:47601.';

  @override
  String get syncCodeTitle => 'رمز الاقتران';

  @override
  String get syncCodeBody =>
      'أدخل هذا الرمز على أجهزتك الأخرى. كل من يملكه يستطيع قراءة بياناتك المزامَنة.';

  @override
  String get syncCodeHidden => '*****-*****-*****-*****-*****-*';

  @override
  String get syncCodeShow => 'إظهار';

  @override
  String get syncCodeHide => 'إخفاء';

  @override
  String get syncHealthTitle => 'الحالة';

  @override
  String get syncHealthNothingWaiting => 'لا شيء ينتظر الإرسال.';

  @override
  String syncHealthWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count تغيير ينتظر الإرسال.',
      many: '$count تغييرًا ينتظر الإرسال.',
      few: '$count تغييرات تنتظر الإرسال.',
      two: 'تغييران ينتظران الإرسال.',
      one: 'تغيير واحد ينتظر الإرسال.',
    );
    return '$_temp0';
  }

  @override
  String syncHealthDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count عنصر محذوف محفوظة للأمان.',
      many: '$count عنصرًا محذوفًا محفوظة للأمان.',
      few: '$count عناصر محذوفة محفوظة للأمان.',
      two: 'عنصران محذوفان محفوظان للأمان.',
      one: 'عنصر محذوف واحد محفوظ للأمان.',
    );
    return '$_temp0';
  }

  @override
  String syncHealthHeldBack(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count تغيير من أجهزة أخرى محجوزة.',
      many: '$count تغييرًا من أجهزة أخرى محجوزة.',
      few: '$count تغييرات من أجهزة أخرى محجوزة.',
      two: 'تغييران من جهاز آخر محجوزان.',
      one: 'تغيير واحد من جهاز آخر محجوز.',
    );
    return '$_temp0';
  }

  @override
  String syncHealthReplaced(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count نسخة مستبدلة من الملاحظات محفوظة.',
      many: '$count نسخة مستبدلة من الملاحظات محفوظة.',
      few: '$count نسخ مستبدلة من الملاحظات محفوظة.',
      two: 'نسختان مستبدلتان من ملاحظة محفوظتان.',
      one: 'نسخة واحدة مستبدلة من ملاحظة محفوظة.',
    );
    return '$_temp0';
  }

  @override
  String get syncHealthDailyNone => 'لا يوجد فحص يومي بعد.';

  @override
  String syncHealthDailyMatch(int matched, int total) {
    return 'آخر فحص يومي: تعرض $matched من $total أجهزة البيانات نفسها.';
  }

  @override
  String syncHealthDailyDiffer(int differing, int total) {
    return 'آخر فحص يومي: عرضت $differing من $total أجهزة بيانات مختلفة. قد يكون ذلك تأخيرًا؛ انظر مرة أخرى بعد المزامنة التالية.';
  }

  @override
  String get syncCompareCopy => 'نسخ بيانات المقارنة';

  @override
  String get syncCompareCopied => 'تم نسخ بيانات المقارنة.';

  @override
  String get syncAttnTitle => 'يحتاج إلى نظرة';

  @override
  String get syncAttnNone => 'لا شيء يحتاج إلى انتباهك.';

  @override
  String syncAttnRejected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تعذّر فتح $count ملف من أجهزة أخرى.',
      many: 'تعذّر فتح $count ملفًا من أجهزة أخرى.',
      few: 'تعذّر فتح $count ملفات من أجهزة أخرى.',
      two: 'تعذّر فتح ملفين من جهاز آخر.',
      one: 'تعذّر فتح ملف واحد من جهاز آخر.',
    );
    return '$_temp0';
  }

  @override
  String get syncAttnRejectedWhy =>
      'السبب المعتاد أن رمز الاقتران يختلف بين الأجهزة. تأكد أن كل جهاز يستخدم الرمز نفسه. لم يتغير شيء ولم يُحذف شيء.';

  @override
  String syncAttnIncomplete(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'كان $count ملف ما زال قيد النسخ.',
      many: 'كان $count ملفًا ما زال قيد النسخ.',
      few: 'كانت $count ملفات ما زالت قيد النسخ.',
      two: 'كان ملفان ما زالا قيد النسخ.',
      one: 'كان ملف واحد ما زال قيد النسخ.',
    );
    return '$_temp0';
  }

  @override
  String get syncAttnIncompleteWhy =>
      'لم تنتهِ الأداة التي تزامن المجلد. يُقرأ مرة أخرى في المزامنة التالية.';

  @override
  String syncAttnHeld(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ملف محفوظ لإصدار مختلف.',
      many: '$count ملفًا محفوظًا لإصدار مختلف.',
      few: '$count ملفات محفوظة لإصدار مختلف.',
      two: 'ملفان محفوظان لإصدار مختلف.',
      one: 'ملف واحد محفوظ لإصدار مختلف.',
    );
    return '$_temp0';
  }

  @override
  String get syncAttnHeldWhy =>
      'يعمل جهاز آخر بإصدار مختلف من TaskFlow. تُحفظ التغييرات وتُطبّق حين يصبح الجهازان على الإصدار نفسه.';

  @override
  String syncAttnItem(String kind, String name) {
    return '⁨$kind⁩: ⁨$name⁩';
  }

  @override
  String get syncKindTask => 'مهمة';

  @override
  String get syncKindSubtask => 'مهمة فرعية';

  @override
  String get syncKindProject => 'مشروع';

  @override
  String get syncKindArea => 'مجال';

  @override
  String get syncKindTag => 'وسم';

  @override
  String get syncKindTaskTag => 'وسم على مهمة';

  @override
  String get syncKindRepeat => 'قاعدة تكرار';

  @override
  String get syncKindRepeatException => 'استثناء تكرار';

  @override
  String get syncKindReminder => 'تذكير';

  @override
  String get syncKindOther => 'عنصر';

  @override
  String get syncFieldNotes => 'الملاحظات';

  @override
  String get syncFieldDescription => 'الوصف';

  @override
  String get syncFieldOther => 'النص';

  @override
  String syncConflictBody(String field) {
    return 'غيّر جهازان ⁨$field⁩ في الوقت نفسه. يُعرض التغيير الأحدث. وتُحفظ هذه النسخة الأقدم هنا لتتمكن من نسخها مرة أخرى:';
  }

  @override
  String get syncConflictEmpty => '(فارغ)';

  @override
  String get syncParkedClock =>
      'أرسلها جهاز تتقدم ساعته أكثر من يوم. محجوزة حتى تُصحَّح ساعته.';

  @override
  String get syncParkedMissingParent =>
      'تنتظر المشروع أو المهمة التي تنتمي إليها. تُطبَّق تلقائيًا عند وصولها.';

  @override
  String get syncParkedAwaitingSurvivor =>
      'تنتظر الدمج مع نسخة مكررة. تُطبَّق تلقائيًا.';

  @override
  String get syncParkedQuarantine =>
      'أرسلها جهاز غاب وقتًا طويلًا. محجوزة حتى لا تعود العناصر المحذوفة.';

  @override
  String get syncParkedConstraint =>
      'تعذّر تطبيقها لأنها تتعارض مع شيء على هذا الجهاز، مثل الاسم نفسه. هي محفوظة ولم يُحذف شيء.';

  @override
  String get syncOffTitle => 'إيقاف المزامنة';

  @override
  String get syncOffBody =>
      'يوقف المزامنة على هذا الجهاز وينسى رمز الاقتران. تبقى بياناتك هنا. تظل الأجهزة الأخرى تنتظر هذا الجهاز حتى 83 يومًا؛ استخدم «نسيان» عليها لإيقاف ذلك.';

  @override
  String get syncOffButton => 'إيقاف المزامنة على هذا الجهاز';

  @override
  String get syncOffConfirmTitle => 'إيقاف المزامنة؟';

  @override
  String get syncOffConfirmBody =>
      'يتوقف هذا الجهاز عن المزامنة وينسى رمز الاقتران. ولتزامن مرة أخرى ستدخل الرمز من جديد.';

  @override
  String get syncOffConfirm => 'إيقاف';

  @override
  String get calToday => 'اليوم';

  @override
  String get calAddTask => 'إضافة مهمة';

  @override
  String get calPreviousWeek => 'الأسبوع السابق';

  @override
  String get calNextWeek => 'الأسبوع التالي';

  @override
  String get calPreviousDays => 'الأيام الثلاثة السابقة';

  @override
  String get calNextDays => 'الأيام الثلاثة التالية';

  @override
  String get calPreviousDay => 'اليوم السابق';

  @override
  String get calNextDay => 'اليوم التالي';

  @override
  String calRangeTitle(DateTime start, DateTime end) {
    final intl.DateFormat startDateFormat = intl.DateFormat.MMMd(localeName);
    final String startString = startDateFormat.format(start);
    final intl.DateFormat endDateFormat = intl.DateFormat.yMMMd(localeName);
    final String endString = endDateFormat.format(end);

    return 'من $startString إلى $endString';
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
    return 'الأسبوع $week';
  }

  @override
  String get calFilterTasks => 'المهام';

  @override
  String get calFilterRepeating => 'المتكررة';

  @override
  String get calFilterFocus => 'جلسات التركيز';

  @override
  String get calMoreLabel => 'عوامل التصفية والمزيد';

  @override
  String get calAllDay => 'طوال اليوم';

  @override
  String calAllDayMore(int count) {
    return '+$count أخرى';
  }

  @override
  String get calFocusUntitled => 'جلسة تركيز';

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

    return 'من $startString إلى $endString';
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
        'yes': '، اليوم',
        'other': '',
      },
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مهمة',
      many: '$count مهمة',
      few: '$count مهام',
      two: 'مهمتان',
      one: 'مهمة واحدة',
      zero: 'لا شيء مخطط',
    );
    return '$dateString$_temp0، $_temp1';
  }

  @override
  String calDayTotals(int count, String time) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مهمة',
      many: '$count مهمة',
      few: '$count مهام',
      two: 'مهمتان',
      one: 'مهمة واحدة',
    );
    return '$_temp0، ⁨$time⁩';
  }

  @override
  String calBlockLabel(String kind, String title, String range) {
    String _temp0 = intl.Intl.selectLogic(
      kind,
      {
        'focus': 'جلسة تركيز، ⁨$title⁩، ⁨$range⁩',
        'repeat': '⁨$title⁩، متكررة، ⁨$range⁩',
        'done': '⁨$title⁩، منجزة، ⁨$range⁩',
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

    return 'شبكة الوقت من $dateString';
  }

  @override
  String calSlotLabel(DateTime day, DateTime time) {
    final intl.DateFormat dayDateFormat = intl.DateFormat.EEEE(localeName);
    final String dayString = dayDateFormat.format(day);
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return 'وضع في $dayString عند $timeString';
  }

  @override
  String get calMoveEarlier => 'تقديم 15 دقيقة';

  @override
  String get calMoveLater => 'تأخير 15 دقيقة';

  @override
  String get calMovePreviousDay => 'نقل إلى اليوم السابق';

  @override
  String get calMoveNextDay => 'نقل إلى اليوم التالي';

  @override
  String get calLonger => 'إطالة 15 دقيقة';

  @override
  String get calShorter => 'تقصير 15 دقيقة';

  @override
  String get calStripLabel => 'أيام هذا الأسبوع';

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
      'لا شيء مخطط في هذا العرض. اسحب عبر يوم لإضافة كتلة.';

  @override
  String get calEmptyTouch =>
      'لا شيء مخطط في هذا العرض. المس وقتًا لإضافة كتلة.';

  @override
  String get calLoadErrorTitle => 'تعذّر تحميل التقويم';

  @override
  String get calLoadError => 'مهامك بأمان. حاول مرة أخرى بعد قليل.';

  @override
  String get calRetry => 'حاول مرة أخرى';

  @override
  String get calCreateTitle => 'مهمة جديدة';

  @override
  String calCreateWhen(DateTime date, String range) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString، ⁨$range⁩';
  }

  @override
  String get calCreateLabel => 'عنوان المهمة';

  @override
  String get calCreateHint => 'ما هي؟';

  @override
  String get calCreateAdd => 'إضافة';

  @override
  String get calCreateCancel => 'إلغاء';

  @override
  String get calCreateNeedsTitle => 'اكتب عنوانًا أولًا.';

  @override
  String get calEditorStart => 'تبدأ في';

  @override
  String get calEditorLength => 'المدة';

  @override
  String get calEditorLengthInvalid => 'أدخل مدة مثل 45m أو 1h 30m.';

  @override
  String get calEditorInvalid => 'حدّد وقت بدء ومدة تنتهي قبل منتصف الليل.';

  @override
  String get calEditorSave => 'حفظ';

  @override
  String get calEditorOpen => 'فتح المهمة';

  @override
  String get calEditorComplete => 'تحديد كمنجزة';

  @override
  String get calEditorReopen => 'تحديد كغير منجزة';

  @override
  String get calEditorUnschedule => 'إزالة من التقويم';

  @override
  String calToastScheduled(String title) {
    return 'تمت جدولة ⁨$title⁩.';
  }

  @override
  String calToastMoved(String title) {
    return 'نُقلت ⁨$title⁩.';
  }

  @override
  String calToastResized(String title) {
    return 'تم تغيير مدة ⁨$title⁩.';
  }

  @override
  String calToastUpdated(String title) {
    return 'تم تحديث ⁨$title⁩.';
  }

  @override
  String calToastUnscheduled(String title) {
    return 'أُزيلت ⁨$title⁩ من التقويم.';
  }

  @override
  String calToastMovedToDay(String title) {
    return 'نُقلت ⁨$title⁩ إلى يوم آخر.';
  }

  @override
  String calToastAdded(String title) {
    return 'تمت إضافة ⁨$title⁩.';
  }

  @override
  String calToastDone(String title) {
    return 'تم تحديد ⁨$title⁩ كمنجزة.';
  }

  @override
  String calToastReopened(String title) {
    return 'تم تحديد ⁨$title⁩ كغير منجزة.';
  }

  @override
  String get calModeLabel => 'عرض التقويم';

  @override
  String get calModeWeek => 'أسبوع';

  @override
  String get calModeMonth => 'شهر';

  @override
  String calMonthTitle(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMM(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String get calPreviousMonth => 'الشهر السابق';

  @override
  String get calNextMonth => 'الشهر التالي';

  @override
  String calMonthGridLabel(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMM(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'شهر $dateString';
  }

  @override
  String get calOverdue => 'متأخرة';

  @override
  String calMonthMore(int count) {
    return '+$count أخرى';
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
        'yes': '، اليوم',
        'other': '',
      },
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مهمة',
      many: '$count مهمة',
      few: '$count مهام',
      two: 'مهمتان',
      one: 'مهمة واحدة',
      zero: 'لا شيء مخطط',
    );
    String _temp2 = intl.Intl.selectLogic(
      density,
      {
        'none': '',
        'light': '، حمل خفيف',
        'moderate': '، حمل متوسط',
        'heavy': '، حمل ثقيل',
        'other': '، حمل ثقيل جدًا',
      },
    );
    String _temp3 = intl.Intl.selectLogic(
      overdue,
      {
        'yes': '، متأخرة',
        'other': '',
      },
    );
    return '$dateString$_temp0، $_temp1$_temp2$_temp3';
  }

  @override
  String get calMonthEmpty => 'لا شيء مخطط هذا الشهر. اختر يومًا لإضافة مهمة.';

  @override
  String calMonthSummary(String summary) {
    return 'هذا الشهر: ⁨$summary⁩';
  }

  @override
  String calDetailTitle(DateTime date) {
    final intl.DateFormat dateDateFormat =
        intl.DateFormat.MMMMEEEEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String get calDetailEmptyTitle => 'لا شيء مخطط';

  @override
  String get calDetailEmpty => 'لا شيء في هذا اليوم.';

  @override
  String get calDetailAdd => 'إضافة مهمة';

  @override
  String get calDetailRepeats => 'تتكرر';

  @override
  String get calDetailMove => 'نقل إلى يوم آخر';

  @override
  String calDetailMoveTo(String title) {
    return 'نقل ⁨$title⁩ إلى يوم آخر';
  }

  @override
  String get energyTitle => 'مناطق الطاقة';

  @override
  String get energyBack => 'رجوع';

  @override
  String get energyIntro =>
      'حدّد فترات يومك التي تكون فيها طاقتك عالية أو جيدة أو منخفضة. تعرضها الخطة اليومية خلف جدولك.';

  @override
  String get energyLevelPeak => 'طاقة في الذروة';

  @override
  String get energyLevelGood => 'طاقة جيدة';

  @override
  String get energyLevelLow => 'طاقة منخفضة';

  @override
  String get energyShortPeak => 'ذروة';

  @override
  String get energyShortGood => 'جيدة';

  @override
  String get energyShortLow => 'منخفضة';

  @override
  String energyZoneSemantics(String level, String range) {
    return '⁨$level⁩، ⁨$range⁩';
  }

  @override
  String energyNow(String level, String range) {
    return 'الآن: ⁨$level⁩، ⁨$range⁩';
  }

  @override
  String get energyNowNone => 'لا توجد منطقة تغطي هذا الوقت من اليوم.';

  @override
  String get energyTimelineLabel => 'مناطق الطاقة على مدى 24 ساعة';

  @override
  String energyLevelField(String range) {
    return 'مستوى الطاقة، ⁨$range⁩';
  }

  @override
  String get energyStart => 'تبدأ';

  @override
  String get energyEnd => 'تنتهي';

  @override
  String energyFieldLabel(String field, String range) {
    return '⁨$field⁩، ⁨$range⁩';
  }

  @override
  String energyRemove(String range) {
    return 'إزالة المنطقة ⁨$range⁩';
  }

  @override
  String get energyAdd => 'إضافة منطقة';

  @override
  String get energyAddFull => 'اليوم كله مغطى. قصّر منطقة لإفساح مجال.';

  @override
  String get energyUseDefault => 'استخدام الملف الافتراضي';

  @override
  String get energyEmptyTitle => 'لا توجد مناطق طاقة بعد';

  @override
  String get energyEmptyBody =>
      'أضف فترات اليوم التي تنجز فيها أفضل عملك، أو ابدأ من ملف افتراضي معقول: عالية في الصباح، ومنخفضة بعد الظهر، وجيدة في المساء.';

  @override
  String get energyProblemTitle => 'لم يتم هذا التغيير';

  @override
  String energyOverlap(
      String levelA, String rangeA, String levelB, String rangeB) {
    return 'لا يمكن أن تتداخل المناطق: ⁨$levelA⁩، ⁨$rangeA⁩ و⁨$levelB⁩، ⁨$rangeB⁩. لم يتغير شيء.';
  }

  @override
  String get energyInvalidRange => 'يجب أن تأتي النهاية بعد البداية.';

  @override
  String energyToastRemoved(String level, String range) {
    return 'أُزيلت ⁨$level⁩، ⁨$range⁩.';
  }

  @override
  String get energyToastReset => 'تمت العودة إلى الملف الافتراضي.';

  @override
  String get energyLoadErrorTitle => 'تعذّر تحميل مناطق الطاقة';

  @override
  String get energyLoadError => 'مناطقك بأمان. حاول مرة أخرى بعد قليل.';

  @override
  String get energyRowTitle => 'مناطق الطاقة';

  @override
  String get energyRowBody => 'متى تكون طاقتك عالية أو منخفضة، لتخطيط اليوم';

  @override
  String get energySectionTitle => 'التخطيط';

  @override
  String get planTitle => 'الخطة اليومية';

  @override
  String get planPickDay => 'اختر يومًا';

  @override
  String get planNow => 'الآن';

  @override
  String get planEnergyLink => 'مناطق الطاقة';

  @override
  String get planFromCalendar => 'تخطيط هذا اليوم';

  @override
  String get planCapacityTitle => 'السعة';

  @override
  String planCapacityLine(String planned, String available) {
    return 'مخطط ⁨$planned⁩ من ⁨$available⁩';
  }

  @override
  String planCapacityWindow(String window) {
    return '⁨$window⁩';
  }

  @override
  String planCapacityBar(String planned, String available) {
    return '⁨$planned⁩ مخطط من ⁨$available⁩';
  }

  @override
  String planCapacityFree(String time) {
    return '⁨$time⁩ متاح';
  }

  @override
  String planCapacityOver(String time) {
    return 'زيادة ⁨$time⁩';
  }

  @override
  String get planOverCommittedTitle => 'خططت لأكثر مما يتسع له اليوم';

  @override
  String planOverCommitted(String planned, String available) {
    return 'المخطط ⁨$planned⁩ ويوم العمل فيه ⁨$available⁩. انقل شيئًا إلى يوم آخر أو قصّر كتلة.';
  }

  @override
  String planDoubleBooked(String time) {
    return '⁨$time⁩ محجوز مرتين: الكتل متداخلة.';
  }

  @override
  String planPeakOver(String asked, String exists) {
    return '⁨$asked⁩ مخطط في ساعات ذروة الطاقة، والمتاح منها ⁨$exists⁩ فقط.';
  }

  @override
  String get planUnscheduledTitle => 'المهام غير المجدولة';

  @override
  String get planSheetHandle => 'تغيير حجم قائمة المهام غير المجدولة';

  @override
  String get planUnscheduledTabs => 'التصفية حسب الأولوية';

  @override
  String get planTabAll => 'الكل';

  @override
  String get planTabHigh => 'عالية';

  @override
  String get planTabMedium => 'متوسطة';

  @override
  String get planTabLow => 'منخفضة';

  @override
  String get planUnscheduledEmpty => 'لم يتبقَّ ما يُجدول لهذا اليوم.';

  @override
  String get planTabEmpty => 'لا شيء في هذه الأولوية.';

  @override
  String planPlaceLabel(String title) {
    return 'وضع ⁨$title⁩ في اليوم';
  }

  @override
  String get planNoEstimate => 'بلا تقدير';

  @override
  String planOpenCandidates(int count) {
    return 'غير مجدولة ($count)';
  }

  @override
  String planPlacing(String title) {
    return 'اختر وقتًا لـ⁨$title⁩.';
  }

  @override
  String get planPlacingCancel => 'إلغاء';

  @override
  String get planEmptyPointer =>
      'لم تُجدول أي مهمة بعد. اسحب مهمة من القائمة إلى الشبكة، أو حدّدها واختر وقتًا.';

  @override
  String get planEmptyTouch =>
      'لم تُجدول أي مهمة بعد. افتح القائمة واختر مهمة ثم المس وقتًا.';

  @override
  String get planBackToList => 'الرجوع إلى القائمة';

  @override
  String get planLoadErrorTitle => 'تعذّر تحميل الخطة';

  @override
  String get planLoadError => 'مهامك بأمان. حاول مرة أخرى بعد قليل.';

  @override
  String get viewmodeLabel => 'العرض';

  @override
  String get viewmodeList => 'قائمة';

  @override
  String get viewmodeBoard => 'لوحة';

  @override
  String get kanbanBoardLabel => 'لوحة المهام حسب الحالة';

  @override
  String get kanbanMovePrevious => 'نقل إلى العمود السابق';

  @override
  String get kanbanMoveNext => 'نقل إلى العمود التالي';

  @override
  String get kanbanMoveUp => 'نقل لأعلى في العمود';

  @override
  String get kanbanMoveDown => 'نقل لأسفل في العمود';

  @override
  String get kanbanDropHere => 'أفلت هنا';

  @override
  String get kanbanEmptyOpen => 'لا شيء هنا بعد.';

  @override
  String get kanbanEmptyClosed => 'لم يُغلق شيء مؤخرًا.';

  @override
  String kanbanClosedNote(int days) {
    return 'تعرض «المنجزة» و«الملغاة» آخر $days يومًا.';
  }

  @override
  String kanbanMovedTo(String title, String column) {
    return 'نُقلت ⁨$title⁩ إلى ⁨$column⁩.';
  }

  @override
  String get kanbanMoveStale =>
      'تغيّرت هذه المهمة في مكان آخر، لذا لم تُنقل. تعرض اللوحة حالتها الآن.';

  @override
  String get kanbanMoveFailed => 'تعذّر نقل المهمة. بقيت حيث كانت.';

  @override
  String kanbanCardLabel(String title, String column) {
    return '⁨$title⁩، ⁨$column⁩';
  }

  @override
  String kanbanCardMenu(String title) {
    return 'إجراءات ⁨$title⁩';
  }

  @override
  String get kanbanMoveToColumn => 'نقل إلى عمود';

  @override
  String get kanbanAddTask => 'إضافة مهمة';

  @override
  String kanbanAddLabel(String column) {
    return 'مهمة جديدة في ⁨$column⁩';
  }

  @override
  String get kanbanAddHint => 'عنوان المهمة';

  @override
  String get kanbanAddCancel => 'إلغاء إضافة مهمة';

  @override
  String get tasktableViewName => 'جدول';

  @override
  String get tasktableLabel => 'جدول المهام';

  @override
  String get tasktableColTask => 'المهمة';

  @override
  String get tasktableColProject => 'المشروع';

  @override
  String get tasktableColTags => 'الوسوم';

  @override
  String get tasktableColPriority => 'الأولوية';

  @override
  String get tasktableColDue => 'الاستحقاق';

  @override
  String get tasktableColEstimate => 'التقدير';

  @override
  String get tasktableColStatus => 'الحالة';

  @override
  String get tasktableColSubtasks => 'المهام الفرعية';

  @override
  String get tasktableSelectAll => 'تحديد كل المهام';

  @override
  String tasktableHeaderAsc(String column) {
    return '⁨$column⁩، مرتب تصاعديًا';
  }

  @override
  String tasktableHeaderDesc(String column) {
    return '⁨$column⁩، مرتب تنازليًا';
  }

  @override
  String get tasktableWiden => 'توسيع العمود';

  @override
  String get tasktableNarrow => 'تضييق العمود';

  @override
  String tasktableEditStatus(String title) {
    return 'حالة ⁨$title⁩';
  }

  @override
  String tasktableEditPriority(String title) {
    return 'أولوية ⁨$title⁩';
  }

  @override
  String tasktableEditEstimate(String title) {
    return 'تقدير ⁨$title⁩';
  }

  @override
  String get tasktableEstimateHint => 'مثال: 45m أو 1h 30m';

  @override
  String get tasktableEstimateInvalid => 'أدخل مدة مثل 45m أو 1h 30m.';

  @override
  String tasktableStatusSet(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تم تحديث الحالة لـ$count مهمة.',
      many: 'تم تحديث الحالة لـ$count مهمة.',
      few: 'تم تحديث الحالة لـ$count مهام.',
      two: 'تم تحديث الحالة لمهمتين.',
      one: 'تم تحديث الحالة لمهمة واحدة.',
    );
    return '$_temp0';
  }

  @override
  String tasktableEstimateSet(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تم تحديث التقدير لـ$count مهمة.',
      many: 'تم تحديث التقدير لـ$count مهمة.',
      few: 'تم تحديث التقدير لـ$count مهام.',
      two: 'تم تحديث التقدير لمهمتين.',
      one: 'تم تحديث التقدير لمهمة واحدة.',
    );
    return '$_temp0';
  }

  @override
  String tasktableCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مهمة',
      many: '$count مهمة',
      few: '$count مهام',
      two: 'مهمتان',
      one: 'مهمة واحدة',
    );
    return '$_temp0';
  }

  @override
  String get tasktableTooNarrow =>
      'يحتاج الجدول إلى نافذة أوسع، لذا تُعرض مهامك كقائمة.';

  @override
  String get capparseHeading => 'ما وُجد في نصك';

  @override
  String get capparseTeach =>
      'اكتب بشكل طبيعي (يفهم التحليل الإنجليزية): tomorrow at 4pm, p1 to p5, +project, @tag, #category, ~30m, every weekday.';

  @override
  String get capparseTypeDate => 'التاريخ';

  @override
  String get capparseTypeTime => 'الوقت';

  @override
  String get capparseTypeEstimate => 'التقدير';

  @override
  String get capparseTypePriority => 'الأولوية';

  @override
  String get capparseTypeProject => 'المشروع';

  @override
  String get capparseTypeTag => 'الوسم';

  @override
  String get capparseTypeCategory => 'الفئة';

  @override
  String get capparseTypeRepeat => 'التكرار';

  @override
  String get capparseStateDetected => 'وُجد';

  @override
  String get capparseStateConfirmed => 'مؤكَّد';

  @override
  String get capparseStateRejected => 'تُرك كنص';

  @override
  String get capparseStateChoose => 'يحتاج إلى اختيارك';

  @override
  String get capparseHintDetected => 'اضغط Enter للتأكيد، وDelete لتركه كنص.';

  @override
  String get capparseHintConfirmed => 'اضغط Delete لتركه كنص.';

  @override
  String get capparseHintRejected => 'اضغط Enter لاستخدامه مرة أخرى.';

  @override
  String get capparseHintChoose => 'اضغط Enter للاختيار.';

  @override
  String capparseChipSemantic(
      String type, String value, String state, String hint) {
    return '⁨$type⁩، ⁨$value⁩، ⁨$state⁩. ⁨$hint⁩';
  }

  @override
  String capparseRemove(String type) {
    return 'ترك ⁨$type⁩ كنص';
  }

  @override
  String capparseNewProject(String name) {
    return 'مشروع جديد ⁨$name⁩';
  }

  @override
  String capparseCreateProject(String name) {
    return 'إنشاء المشروع ⁨$name⁩';
  }

  @override
  String capparseUseReading(String value) {
    return 'استخدام ⁨$value⁩';
  }

  @override
  String get capparseKeepText => 'الإبقاء كنص';

  @override
  String capparseChoiceMenu(String type) {
    return 'اختر لـ⁨$type⁩';
  }

  @override
  String capparseDestinationNew(String name) {
    return 'تذهب إلى مشروع جديد، ⁨$name⁩';
  }

  @override
  String get capparseNeedsTitle =>
      'أضف ما هي المهمة، إلى جانب التفاصيل التي وُجدت أعلاه.';

  @override
  String capparseRepeatOffer(String frequency) {
    return 'هل تريدها أن تتكرر؟ وُجد: ⁨$frequency⁩.';
  }

  @override
  String get capparseRepeatAction => 'إعداد التكرار';

  @override
  String get habitsTitle => 'العادات';

  @override
  String get habitsAdd => 'إضافة عادة';

  @override
  String habitsSummaryToday(int done, int due) {
    return 'أُنجز $done من $due مستحقة اليوم';
  }

  @override
  String get habitsSummaryNoneDue => 'لا شيء مستحق اليوم';

  @override
  String habitsSummaryStreaks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count سلسلة نشطة',
      many: '$count سلسلة نشطة',
      few: '$count سلاسل نشطة',
      two: 'سلسلتان نشطتان',
      one: 'سلسلة نشطة واحدة',
    );
    return '$_temp0';
  }

  @override
  String habitsSummaryArchived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count عادة مؤرشفة',
      many: '$count عادة مؤرشفة',
      few: '$count عادات مؤرشفة',
      two: 'عادتان مؤرشفتان',
      one: 'عادة مؤرشفة واحدة',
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
      other: 'إظهار $count عادة مؤرشفة',
      many: 'إظهار $count عادة مؤرشفة',
      few: 'إظهار $count عادات مؤرشفة',
      two: 'إظهار عادتين مؤرشفتين',
      one: 'إظهار عادة مؤرشفة واحدة',
    );
    return '$_temp0';
  }

  @override
  String get habitsHideArchived => 'إخفاء العادات المؤرشفة';

  @override
  String get habitsUnarchive => 'إعادة إلى القائمة';

  @override
  String get habitsAllArchived =>
      'كل العادات مؤرشفة. استعد واحدة أدناه لتتبّعها من جديد.';

  @override
  String get habitsColHabit => 'العادة';

  @override
  String get habitsColStreak => 'السلسلة';

  @override
  String get habitsColBest => 'الأفضل';

  @override
  String get habitsColRate => 'المعدل';

  @override
  String habitsColDays(int days) {
    return 'آخر $days يومًا';
  }

  @override
  String habitsDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count يوم',
      many: '$count يومًا',
      few: '$count أيام',
      two: 'يومان',
      one: 'يوم واحد',
    );
    return '$_temp0';
  }

  @override
  String habitsStreakDay(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'اليوم $count',
      many: 'اليوم $count',
      few: 'اليوم $count',
      two: 'اليوم $count',
      one: 'اليوم $count',
      zero: 'جاهز لليوم الأول',
    );
    return '$_temp0';
  }

  @override
  String habitsStreakLine(String current, String best) {
    return 'السلسلة: ⁨$current⁩، الأفضل ⁨$best⁩';
  }

  @override
  String habitsStreakLineRest(String current, String best) {
    return 'السلسلة: ⁨$current⁩، الأفضل ⁨$best⁩. غير مستحقة اليوم.';
  }

  @override
  String habitsRateText(int percent) {
    return '$percent%';
  }

  @override
  String habitsRateSemantics(int percent, int days) {
    return 'أُنجزت في $percent بالمئة من الأيام خلال آخر $days يومًا';
  }

  @override
  String habitsToggleLabel(String name) {
    return 'أُنجزت اليوم: ⁨$name⁩';
  }

  @override
  String get habitsAtRisk => 'معرّضة للانقطاع';

  @override
  String habitsNudgeOne(String name, int day) {
    return '⁨$name⁩ مستحقة اليوم. إتمامها يجعلها اليوم $day من سلسلتها.';
  }

  @override
  String habitsNudgeMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count عادة لها سلاسل مستحقة اليوم.',
      many: '$count عادة لها سلاسل مستحقة اليوم.',
      few: '$count عادات لها سلاسل مستحقة اليوم.',
      two: 'عادتان لهما سلسلة مستحقتان اليوم.',
      one: 'عادة واحدة لها سلسلة مستحقة اليوم.',
    );
    return '$_temp0 إتمامها يُبقي السلاسل مستمرة.';
  }

  @override
  String get habitsNudgeHide => 'إخفاء لليوم';

  @override
  String habitsChallengeBadge(int done, int target) {
    return 'التحدي $done من $target';
  }

  @override
  String habitsStripLabel(String name, int days) {
    return '⁨$name⁩، آخر $days يومًا';
  }

  @override
  String habitsCellLabel(DateTime date, String state) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString، ⁨$state⁩';
  }

  @override
  String get habitsStateDone => 'منجزة';

  @override
  String get habitsStateSkipped => 'متخطّاة';

  @override
  String get habitsStateMissed => 'فائتة';

  @override
  String get habitsStateNotScheduled => 'غير مجدولة';

  @override
  String get habitsStateFuture => 'للإنجاز';

  @override
  String habitsMenuLabel(String name) {
    return 'إجراءات ⁨$name⁩';
  }

  @override
  String get habitsMenuDay => 'تسجيل يوم أو تخطيه';

  @override
  String get habitsMenuEdit => 'تعديل';

  @override
  String get habitsMenuMoveUp => 'نقل لأعلى';

  @override
  String get habitsMenuMoveDown => 'نقل لأسفل';

  @override
  String get habitsMenuArchive => 'أرشفة';

  @override
  String get habitsMenuDelete => 'حذف';

  @override
  String get habitsCancel => 'إلغاء';

  @override
  String get habitsClose => 'إغلاق';

  @override
  String get habitsRetry => 'حاول مرة أخرى';

  @override
  String get habitsLoadErrorTitle => 'تعذّر تحميل عاداتك';

  @override
  String get habitsLoadError => 'لم يضع شيء. حاول مرة أخرى بعد قليل.';

  @override
  String get habitsEmptyTitle => 'تتبّع العادات التي تكررها';

  @override
  String get habitsEmptyBody =>
      'العادة شيء تفعله في أيام تختارها من الأسبوع. علّمها كل يوم، وتُحسب سلسلتها ومعدلها من الأيام التي أنجزتها فيها.';

  @override
  String get habitsStartersTitle => 'أو ابدأ بإحدى هذه';

  @override
  String habitsStarterAdd(String name) {
    return 'إضافة ⁨$name⁩';
  }

  @override
  String get habitsStarterWater => 'شرب الماء';

  @override
  String get habitsStarterWalk => 'المشي';

  @override
  String get habitsStarterRead => 'القراءة';

  @override
  String get habitsStarterStretch => 'التمدد';

  @override
  String get habitsStarterJournal => 'الكتابة في يوميات';

  @override
  String habitsDayTitle(String name) {
    return 'تسجيل يوم لـ⁨$name⁩';
  }

  @override
  String get habitsDayDate => 'اليوم';

  @override
  String habitsDayState(String state) {
    return 'هذا اليوم: ⁨$state⁩';
  }

  @override
  String get habitsDayMarkDone => 'تحديد كمنجزة';

  @override
  String get habitsDayRemoveDone => 'إزالة الإنجاز';

  @override
  String get habitsDaySkip => 'تخطي هذا اليوم';

  @override
  String get habitsDayUpdateSkip => 'تحديث التخطي';

  @override
  String get habitsDayRemoveSkip => 'إزالة التخطي';

  @override
  String get habitsSkipReason => 'السبب';

  @override
  String get habitsSkipReasonHint => 'سفر، مرض، يوم راحة';

  @override
  String habitsToastDone(String name, DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'تم تحديد ⁨$name⁩ كمنجزة في $dateString';
  }

  @override
  String habitsToastRemoved(String name, DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'أُزيل إنجاز ⁨$name⁩ في $dateString';
  }

  @override
  String habitsToastSkipped(String name, DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'تم تخطي ⁨$name⁩ في $dateString';
  }

  @override
  String habitsToastUnskipped(String name, DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'أُزيل تخطي ⁨$name⁩ في $dateString';
  }

  @override
  String habitsToastArchived(String name) {
    return 'تمت أرشفة ⁨$name⁩';
  }

  @override
  String habitsToastUnarchived(String name) {
    return 'عادت ⁨$name⁩ إلى القائمة';
  }

  @override
  String habitsToastDeleted(String name) {
    return 'تم حذف ⁨$name⁩';
  }

  @override
  String habitsDeleteTitle(String name) {
    return 'حذف ⁨$name⁩؟';
  }

  @override
  String get habitsDeleteMessage =>
      'تغادر العادة وسجلها القائمة. يمكنك التراجع عن ذلك لبضع دقائق.';

  @override
  String get habitsDeleteConfirm => 'حذف العادة';

  @override
  String get habitsDeleteCompletions => 'أيام الإنجاز';

  @override
  String get habitsDeleteSkips => 'الأيام المتخطّاة';

  @override
  String get habitsDeleteChallenges => 'التحديات';

  @override
  String get habitsFormTitleNew => 'عادة جديدة';

  @override
  String get habitsFormTitleEdit => 'تعديل العادة';

  @override
  String get habitsFormResize => 'تغيير حجم نموذج العادة';

  @override
  String get habitsFormCreate => 'إضافة عادة';

  @override
  String get habitsFormMoreShow => 'خيارات أكثر';

  @override
  String get habitsFormMoreHide => 'خيارات أقل';

  @override
  String get habitsFormSave => 'حفظ';

  @override
  String get habitsFieldName => 'الاسم';

  @override
  String get habitsFieldDescription => 'الوصف';

  @override
  String get habitsFieldOptional => 'اختياري';

  @override
  String get habitsFieldDays => 'تتكرر في';

  @override
  String get habitsFieldColour => 'اللون';

  @override
  String get habitsFieldIcon => 'الأيقونة';

  @override
  String get habitsFieldStart => 'تاريخ البدء';

  @override
  String get habitsFieldReminder => 'وقت التذكير';

  @override
  String get habitsReminderNone => 'بلا تذكير';

  @override
  String get habitsFieldShields => 'الدروع';

  @override
  String get habitsShieldsHelp =>
      'يغطي الدرع يومًا فائتًا واحدًا حتى لا تنقطع السلسلة.';

  @override
  String get habitsFieldStack => 'افعلها بعد';

  @override
  String get habitsStackNone => 'لا عادة قبلها';

  @override
  String get habitsStackCycle => 'سيجعل هذا العادات تتبع بعضها في دائرة.';

  @override
  String get habitsErrorNameRequired => 'أعطِ العادة اسمًا.';

  @override
  String habitsErrorNameTooLong(int max) {
    return 'استخدم $max حرفًا أو أقل.';
  }

  @override
  String get habitsErrorDaysRequired => 'اختر يومًا واحدًا على الأقل.';

  @override
  String get habitsMenuDetail => 'فتح التفاصيل';

  @override
  String get habitsMenuChallenge => 'بدء تحدٍّ';

  @override
  String get habitsRoutineLink => 'الروتين اليومي';

  @override
  String get habitdBack => 'كل العادات';

  @override
  String get habitdEdit => 'تعديل';

  @override
  String get habitdUnavailableAction => 'الذهاب إلى العادات';

  @override
  String get habitdRetry => 'حاول مرة أخرى';

  @override
  String get habitdChartError => 'تعذّر رسم هذا القسم. بياناتك بأمان.';

  @override
  String get habitdFactStreak => 'السلسلة الحالية';

  @override
  String get habitdFactLongest => 'أطول سلسلة';

  @override
  String get habitdFactTotal => 'إجمالي مرات الإنجاز';

  @override
  String get habitdFactRate => 'آخر 30 يومًا';

  @override
  String get habitdFactBestDay => 'أفضل يوم في الأسبوع';

  @override
  String get habitdFactShields => 'الدروع المستخدمة';

  @override
  String get habitdFactNone => 'ليس بعد';

  @override
  String habitdBestDayValue(String day, int done, int eligible) {
    return '⁨$day⁩، $done من $eligible';
  }

  @override
  String habitdShieldsValue(int used, int total) {
    return '$used من $total';
  }

  @override
  String get habitdCalendarTitle => 'التقويم';

  @override
  String get habitdYearPrev => 'السنة السابقة';

  @override
  String get habitdYearNext => 'السنة التالية';

  @override
  String get habitdPickDay => 'اختر يومًا';

  @override
  String habitdHeatmapLabel(int year, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count يوم منجز',
      many: '$count يومًا منجزًا',
      few: '$count أيام منجزة',
      two: 'يومان منجزان',
      one: 'يوم واحد منجز',
    );
    return '$year: $_temp0';
  }

  @override
  String get habitdCalendarEmpty =>
      'لم يُسجَّل شيء لهذه العادة بعد. علّمها في القائمة، أو اختر يومًا أعلاه لتملأ التقويم.';

  @override
  String get habitdLegendDone => 'منجزة';

  @override
  String get habitdLegendSkipped => 'متخطّاة';

  @override
  String get habitdLegendMissed => 'فائتة';

  @override
  String get habitdLegendNotScheduled => 'غير مجدولة';

  @override
  String get habitdWeeklyTitle => 'حسب الأسبوع';

  @override
  String get habitdMonthlyTitle => 'حسب الشهر';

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

    return 'أسبوع $dateString: $done من $eligible أيام';
  }

  @override
  String habitdBarWeekNone(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'أسبوع $dateString: لا أيام للعدّ';
  }

  @override
  String habitdBarMonth(DateTime date, int done, int eligible) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMM(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString: $done من $eligible أيام';
  }

  @override
  String habitdBarMonthNone(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMM(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString: لا أيام للعدّ';
  }

  @override
  String get habitdSkipsTitle => 'الأيام المتخطّاة';

  @override
  String get habitdSkipsEmpty => 'لم يُتخطَّ أي يوم.';

  @override
  String get habitdSkipNoReason => 'لم يُذكر سبب';

  @override
  String get chalTitle => 'التحديات';

  @override
  String get chalStart => 'بدء تحدٍّ';

  @override
  String get chalEmpty =>
      'لا يوجد تحدٍّ نشط. اختر عدد أيام تلتزم بها وتابع تقدمك هنا.';

  @override
  String chalProgress(int done, int target) {
    return '$done من $target يومًا';
  }

  @override
  String chalDaysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'بقي $count يوم',
      many: 'بقي $count يومًا',
      few: 'بقيت $count أيام',
      two: 'بقي يومان',
      one: 'بقي يوم واحد',
    );
    return '$_temp0';
  }

  @override
  String chalDates(DateTime start, DateTime end) {
    final intl.DateFormat startDateFormat = intl.DateFormat.MMMd(localeName);
    final String startString = startDateFormat.format(start);
    final intl.DateFormat endDateFormat = intl.DateFormat.MMMd(localeName);
    final String endString = endDateFormat.format(end);

    return 'من $startString إلى $endString';
  }

  @override
  String get chalDayGridLabel => 'أيام التحدي';

  @override
  String chalDayLabel(DateTime date, String state) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString، ⁨$state⁩';
  }

  @override
  String get chalAbandon => 'التخلي عن التحدي';

  @override
  String chalAbandonTitle(String title) {
    return 'التخلي عن ⁨$title⁩؟';
  }

  @override
  String get chalAbandonMessage =>
      'ينتقل إلى تحدياتك السابقة بحالة «متخلّى عنه». تبقى الأيام التي أنجزتها.';

  @override
  String get chalAbandonConfirm => 'التخلي';

  @override
  String chalToastAbandoned(String title) {
    return 'تم التخلي عن ⁨$title⁩';
  }

  @override
  String get chalHistoryTitle => 'التحديات السابقة';

  @override
  String get chalStatusActive => 'نشط';

  @override
  String get chalStatusCompleted => 'مكتمل';

  @override
  String get chalStatusFailed => 'فاشل';

  @override
  String get chalStatusAbandoned => 'متخلّى عنه';

  @override
  String chalFormTitle(String habit) {
    return 'بدء تحدٍّ لـ⁨$habit⁩';
  }

  @override
  String get chalFormResize => 'تغيير حجم نموذج التحدي';

  @override
  String get chalFormCreate => 'بدء التحدي';

  @override
  String get chalFieldTitle => 'الاسم';

  @override
  String get chalFieldTarget => 'عدد الأيام للإنجاز';

  @override
  String get chalFieldStart => 'يبدأ';

  @override
  String get chalFieldEnd => 'ينتهي';

  @override
  String chalDefaultTitle(int count) {
    return 'تحدّي $count من الأيام';
  }

  @override
  String get chalErrorTitle => 'أعطِ التحدي اسمًا.';

  @override
  String get chalErrorTarget => 'أدخل عدد أيام من 1 إلى 366.';

  @override
  String get chalErrorEnd => 'لا يمكن أن تسبق النهاية البداية.';

  @override
  String get chalErrorWindow => 'الفترة أقصر من عدد الأيام المطلوب إنجازها.';

  @override
  String get routineTitle => 'الروتين اليومي';

  @override
  String get routineAdd => 'إضافة عنصر';

  @override
  String get routineHabitsLink => 'العادات';

  @override
  String get routineCancel => 'إلغاء';

  @override
  String get routineRetry => 'حاول مرة أخرى';

  @override
  String get routineLoadErrorTitle => 'تعذّر تحميل روتينك';

  @override
  String get routineLoadError => 'لم يضع شيء. حاول مرة أخرى بعد قليل.';

  @override
  String get routinePrevDay => 'اليوم السابق';

  @override
  String get routineNextDay => 'اليوم التالي';

  @override
  String get routineToday => 'العودة إلى اليوم';

  @override
  String routineDateLabel(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String routineSummary(int done, int total) {
    return 'أُنجز $done من $total';
  }

  @override
  String get routineAllArchived =>
      'كل العناصر مؤرشفة. استعد واحدًا أدناه لتستخدمه مرة أخرى.';

  @override
  String get routineColToday => 'اليوم';

  @override
  String get routineColItem => 'العنصر';

  @override
  String get routineColStreak => 'السلسلة';

  @override
  String routineColDays(int days) {
    return 'آخر $days يومًا';
  }

  @override
  String routineStreakDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'اليوم $count',
      many: 'اليوم $count',
      few: 'اليوم $count',
      two: 'اليوم $count',
      one: 'اليوم $count',
      zero: 'جاهز لليوم الأول',
    );
    return '$_temp0';
  }

  @override
  String routineTargetText(int count) {
    return '$count في اليوم';
  }

  @override
  String routineCheckLabel(String name) {
    return 'تم: ⁨$name⁩';
  }

  @override
  String routineDecrease(String name) {
    return 'أقل: ⁨$name⁩';
  }

  @override
  String routineIncrease(String name) {
    return 'أكثر: ⁨$name⁩';
  }

  @override
  String routineValueText(int value, int target) {
    return '$value من $target';
  }

  @override
  String routineValueEdit(String name, int value, int target) {
    return 'تحديد قيمة ⁨$name⁩، وهي الآن $value من $target';
  }

  @override
  String routineOver(int count) {
    return 'زيادة $count';
  }

  @override
  String routineHistoryCell(DateTime date, int value, int target) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString: $value من $target';
  }

  @override
  String routineStripLabel(String name, int days) {
    return '⁨$name⁩، آخر $days يومًا';
  }

  @override
  String get routineHistoryShow => 'إظهار السجل';

  @override
  String get routineHistoryHide => 'إخفاء السجل';

  @override
  String routineMenuLabel(String name) {
    return 'إجراءات ⁨$name⁩';
  }

  @override
  String get routineMenuSetValue => 'تحديد القيمة';

  @override
  String get routineMenuClear => 'مسح هذا اليوم';

  @override
  String get routineMenuEdit => 'تعديل';

  @override
  String get routineMenuMoveUp => 'نقل لأعلى';

  @override
  String get routineMenuMoveDown => 'نقل لأسفل';

  @override
  String get routineMenuArchive => 'أرشفة';

  @override
  String get routineMenuDelete => 'حذف';

  @override
  String routineShowArchived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'إظهار $count عنصر مؤرشف',
      many: 'إظهار $count عنصرًا مؤرشفًا',
      few: 'إظهار $count عناصر مؤرشفة',
      two: 'إظهار عنصرين مؤرشفين',
      one: 'إظهار عنصر مؤرشف واحد',
    );
    return '$_temp0';
  }

  @override
  String get routineHideArchived => 'إخفاء العناصر المؤرشفة';

  @override
  String get routineUnarchive => 'إعادة إلى القائمة';

  @override
  String routineToastArchived(String name) {
    return 'تمت أرشفة ⁨$name⁩';
  }

  @override
  String routineToastUnarchived(String name) {
    return 'عاد ⁨$name⁩ إلى القائمة';
  }

  @override
  String routineToastDeleted(String name) {
    return 'تم حذف ⁨$name⁩';
  }

  @override
  String routineDeleteTitle(String name) {
    return 'حذف ⁨$name⁩؟';
  }

  @override
  String get routineDeleteMessage =>
      'يغادر العنصر وكل ما سُجّل له الروتين. يمكنك التراجع عن ذلك لبضع دقائق.';

  @override
  String get routineDeleteConfirm => 'حذف العنصر';

  @override
  String get routineDeleteLogs => 'الأيام المسجّلة';

  @override
  String get routineEmptyTitle => 'قائمة قصيرة لكل يوم';

  @override
  String get routineEmptyBody =>
      'الروتين للأمور الصغيرة التي تفعلها كل يوم، مثل تناول الفيتامينات أو شرب ثمانية أكواب من الماء. وعلى عكس العادة، ليس له جدول أسبوعي ولا أيام متخطّاة: يبدأ كل يوم من جديد. وللأمور في أيام تختارها مع حماية للسلسلة، استخدم العادات.';

  @override
  String get routineEmptyAction => 'إضافة عنصر';

  @override
  String get routineEmptyHabits => 'الذهاب إلى العادات';

  @override
  String get routineStartersTitle => 'أو ابدأ بإحدى هذه';

  @override
  String routineStarterAdd(String name) {
    return 'إضافة ⁨$name⁩';
  }

  @override
  String get routineStarterWater => 'شرب الماء';

  @override
  String get routineStarterVitamins => 'تناول الفيتامينات';

  @override
  String get routineStarterStretch => 'التمدد';

  @override
  String get routineFormTitleNew => 'عنصر روتين جديد';

  @override
  String get routineFormTitleEdit => 'تعديل عنصر الروتين';

  @override
  String get routineFormResize => 'تغيير حجم نموذج عنصر الروتين';

  @override
  String get routineFormCreate => 'إضافة عنصر';

  @override
  String get routineFormSave => 'حفظ';

  @override
  String get routineFieldName => 'الاسم';

  @override
  String get routineFieldKind => 'النوع';

  @override
  String get routineKindCheck => 'تأشير';

  @override
  String get routineKindCounter => 'عدّاد';

  @override
  String get routineFieldTarget => 'الهدف في اليوم';

  @override
  String get routineFieldIcon => 'الأيقونة';

  @override
  String get routineFieldColour => 'اللون';

  @override
  String get routineFieldOptional => 'اختياري';

  @override
  String get routineErrorNameRequired => 'أعطِ العنصر اسمًا.';

  @override
  String routineErrorNameTooLong(int max) {
    return 'استخدم $max حرفًا أو أقل.';
  }

  @override
  String get routineErrorTarget => 'أدخل عددًا صحيحًا من 1 إلى 9999.';

  @override
  String routineSetValueTitle(String name) {
    return 'تحديد ⁨$name⁩';
  }

  @override
  String routineSetValueHint(int target) {
    return 'الهدف هو $target في اليوم.';
  }

  @override
  String get routineSetValueField => 'القيمة';

  @override
  String get routineSetValueSave => 'حفظ';

  @override
  String get routineErrorValue => 'أدخل عددًا صحيحًا، 0 أو أكثر.';

  @override
  String get routineMiniTitle => 'الروتين';

  @override
  String routineMiniCount(int done, int total) {
    return '$done من $total';
  }

  @override
  String get routineMiniOpen => 'فتح الروتين';

  @override
  String get fnotifyTitleShortBreak => 'حان وقت استراحة قصيرة';

  @override
  String get fnotifyTitleLongBreak => 'حان وقت استراحة طويلة';

  @override
  String get fnotifyTitleBreakOver => 'انتهت الاستراحة';

  @override
  String get fnotifyBodyWork => 'انتهت جلسة التركيز.';

  @override
  String fnotifyBodyWorkTask(String task) {
    return 'أنهيت جلسة تركيز على ⁨$task⁩.';
  }

  @override
  String get fnotifyBodyBreakOver => 'هل أنت مستعد لجلسة التركيز التالية؟';

  @override
  String get focusTitle => 'التركيز';

  @override
  String get focusHistory => 'السجل';

  @override
  String get focusSettings => 'إعدادات المؤقت';

  @override
  String get focusPhaseWork => 'تركيز';

  @override
  String get focusPhaseShortBreak => 'استراحة قصيرة';

  @override
  String get focusPhaseLongBreak => 'استراحة طويلة';

  @override
  String get focusPhasePaused => 'متوقف مؤقتًا';

  @override
  String get focusPhaseFocusOver => 'انتهى وقت التركيز';

  @override
  String get focusPhaseBreakOver => 'انتهت الاستراحة';

  @override
  String get focusPhaseReady => 'جاهز للتركيز';

  @override
  String focusSemantics(String phase) {
    return '⁨$phase⁩';
  }

  @override
  String focusSemanticsTask(String phase, String task) {
    return '⁨$phase⁩، على ⁨$task⁩';
  }

  @override
  String get focusStart => 'بدء التركيز';

  @override
  String get focusPause => 'إيقاف مؤقت';

  @override
  String get focusResume => 'استئناف';

  @override
  String get focusSkipToBreak => 'التخطي إلى الاستراحة';

  @override
  String get focusSkipBreak => 'تخطي الاستراحة';

  @override
  String get focusStartBreak => 'بدء الاستراحة';

  @override
  String get focusStartNextFocus => 'بدء التركيز';

  @override
  String get focusStop => 'إيقاف';

  @override
  String focusCycle(int n, int total) {
    return 'جلسة التركيز $n من $total في هذه المجموعة';
  }

  @override
  String get focusTaskLabel => 'المهمة المراد العمل عليها';

  @override
  String get focusTaskHint => 'بلا مهمة (جلسة حرة)';

  @override
  String get focusPickerSearch => 'ابحث في المهام';

  @override
  String get focusPickerSearchLabel => 'ابحث في المهام';

  @override
  String get focusPickerNoResults => 'لا توجد مهمة مطابقة.';

  @override
  String get focusPickerEmpty => 'ليست لديك مهام مفتوحة.';

  @override
  String get focusPickerDone => 'تم';

  @override
  String get focusPickerClear => 'بلا مهمة (جلسة حرة)';

  @override
  String get focusRecoveredTitle => 'تمت استعادة مؤقتك';

  @override
  String focusRecoveredBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'أثناء إغلاق التطبيق، انتهت $count مرحلة وسُجّلت.',
      many: 'أثناء إغلاق التطبيق، انتهت $count مرحلة وسُجّلت.',
      few: 'أثناء إغلاق التطبيق، انتهت $count مراحل وسُجّلت.',
      two: 'أثناء إغلاق التطبيق، انتهت مرحلتان وسُجّلتا.',
      one: 'أثناء إغلاق التطبيق، انتهت مرحلة واحدة وسُجّلت.',
    );
    return '$_temp0';
  }

  @override
  String get focusReviewTitle => 'مضى وقت طويل أثناء إغلاق التطبيق';

  @override
  String focusReviewBody(int sessions, String away) {
    String _temp0 = intl.Intl.pluralLogic(
      sessions,
      locale: localeName,
      other: 'مضى نحو ⁨$away⁩، وهو يكفي لـ$sessions جلسة تركيز.',
      many: 'مضى نحو ⁨$away⁩، وهو يكفي لـ$sessions جلسة تركيز.',
      few: 'مضى نحو ⁨$away⁩، وهو يكفي لـ$sessions جلسات تركيز.',
      two: 'مضى نحو ⁨$away⁩، وهو يكفي لجلستي تركيز.',
      one: 'مضى نحو ⁨$away⁩، وهو يكفي لجلسة تركيز واحدة.',
    );
    return '$_temp0 هل تحتسبها وقت تركيز؟';
  }

  @override
  String focusReviewCredit(int sessions) {
    String _temp0 = intl.Intl.pluralLogic(
      sessions,
      locale: localeName,
      other: 'احتساب $sessions جلسة',
      many: 'احتساب $sessions جلسة',
      few: 'احتساب $sessions جلسات',
      two: 'احتساب جلستين',
      one: 'احتساب جلسة واحدة',
    );
    return '$_temp0';
  }

  @override
  String get focusReviewDiscard => 'الإنهاء دون احتساب';

  @override
  String focusSwitchBanner(String task) {
    return 'توجد جلسة جارية. هل تنتقل إلى ⁨$task⁩؟';
  }

  @override
  String get focusSwitchAction => 'انتقال';

  @override
  String get focusReplaceTitle => 'استبدال الجلسة الحالية؟';

  @override
  String focusReplaceMessage(String task) {
    return 'يُحفظ الوقت الذي عملته بالفعل. وتبدأ جلسة جديدة على ⁨$task⁩.';
  }

  @override
  String get focusReplaceMessageFree =>
      'يُحفظ الوقت الذي عملته بالفعل. وتبدأ جلسة حرة جديدة.';

  @override
  String get focusReplaceConfirm => 'استبدال';

  @override
  String get focusReplaceCancel => 'الإبقاء على الجلسة الحالية';

  @override
  String get focusTodayTitle => 'اليوم';

  @override
  String get focusGoalLabel => 'الهدف اليومي';

  @override
  String focusGoalFigure(String done, String goal) {
    return '⁨$done⁩ من ⁨$goal⁩';
  }

  @override
  String get focusGoalMet => 'تحقق الهدف';

  @override
  String focusStreak(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'سلسلة التركيز: اليوم $days',
      many: 'سلسلة التركيز: اليوم $days',
      few: 'سلسلة التركيز: اليوم $days',
      two: 'سلسلة التركيز: اليوم $days',
      one: 'سلسلة التركيز: اليوم $days',
      zero: 'سلسلة التركيز: جاهزة لليوم الأول',
    );
    return '$_temp0';
  }

  @override
  String focusSessionsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count جلسة',
      many: '$count جلسة',
      few: '$count جلسات',
      two: 'جلستان',
      one: 'جلسة واحدة',
    );
    return '$_temp0';
  }

  @override
  String get focusTodaySessions => 'جلسات اليوم';

  @override
  String get focusTodayEmptyTitle => 'لا جلسات اليوم بعد';

  @override
  String get focusTodayEmptyBody => 'شغّل المؤقت لتسجيل أول جلسة.';

  @override
  String get focusSessionFree => 'جلسة حرة';

  @override
  String get focusSessionStopped => 'أُوقفت مبكرًا';

  @override
  String focusSessionLine(String range, String length) {
    return '⁨$range⁩، ⁨$length⁩';
  }

  @override
  String focusSessionDelete(String title) {
    return 'حذف الجلسة ⁨$title⁩';
  }

  @override
  String focusToastDeleted(String title) {
    return 'تم حذف الجلسة ⁨$title⁩';
  }

  @override
  String get focusSettingsTitle => 'إعدادات المؤقت';

  @override
  String get focusSettingsPresets => 'إعدادات جاهزة';

  @override
  String get focusPresetClassic => 'كلاسيكي 25 / 5 / 15';

  @override
  String get focusPresetShort => 'قصير 15 / 3 / 10';

  @override
  String get focusPresetDeep => 'عميق 45 / 10 / 20';

  @override
  String get focusPresetLong => 'طويل 90 / 20 / 30';

  @override
  String get focusSettingsWork => 'مدة التركيز';

  @override
  String get focusSettingsShort => 'استراحة قصيرة';

  @override
  String get focusSettingsLong => 'استراحة طويلة';

  @override
  String get focusSettingsEvery => 'استراحة طويلة بعد كم جلسة';

  @override
  String get focusSettingsAuto => 'بدء المرحلة التالية تلقائيًا';

  @override
  String get focusSettingsAutoHelp =>
      'عند الإيقاف، ينتظر المؤقت عند الصفر حتى تتابع.';

  @override
  String get focusSettingsGoal => 'الهدف اليومي';

  @override
  String get focusSettingsInvalid => 'أدخل مدة بين دقيقة واحدة و4 ساعات.';

  @override
  String get focusSettingsNote => 'تسري التغييرات على المرحلة التالية.';

  @override
  String get focusSettingsSave => 'حفظ';

  @override
  String get focusLoadErrorTitle => 'تعذّر تحميل المؤقت';

  @override
  String get focusLoadError => 'جلستك بأمان. حاول مرة أخرى بعد قليل.';

  @override
  String get focusRetry => 'حاول مرة أخرى';

  @override
  String get fhistTitle => 'سجل التركيز';

  @override
  String get fhistBack => 'الرجوع إلى التركيز';

  @override
  String get fhistRangeLabel => 'النطاق';

  @override
  String get fhistRange7 => '7 أيام';

  @override
  String get fhistRange30 => '30 يومًا';

  @override
  String get fhistRange90 => '90 يومًا';

  @override
  String get fhistTotal => 'إجمالي وقت التركيز';

  @override
  String get fhistBestDay => 'أفضل يوم';

  @override
  String fhistBestDayValue(String time, DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '⁨$time⁩ في $dateString';
  }

  @override
  String get fhistStreak => 'السلسلة الحالية';

  @override
  String get fhistByTask => 'حسب المهمة';

  @override
  String get fhistFreeSessions => 'الجلسات الحرة';

  @override
  String fhistDayHeading(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String fhistDayTotal(String time, String sessions) {
    return '⁨$time⁩ في ⁨$sessions⁩';
  }

  @override
  String get fhistEmptyTitle => 'لا جلسات تركيز بعد';

  @override
  String get fhistEmptyBody => 'تظهر هنا الجلسات التي تنهيها، الأحدث أولًا.';

  @override
  String get fhistEmptyRangeTitle => 'لا شيء في هذا النطاق';

  @override
  String get fhistEmptyRangeBody => 'جرّب نطاقًا أطول.';

  @override
  String get fhistLoadErrorTitle => 'تعذّر تحميل السجل';

  @override
  String get fhistLoadError => 'جلساتك بأمان. حاول مرة أخرى بعد قليل.';

  @override
  String get fhistRetry => 'حاول مرة أخرى';

  @override
  String get fminiRegion => 'مؤقت التركيز';

  @override
  String get fminiOpen => 'فتح التركيز';

  @override
  String get fminiPause => 'إيقاف التركيز مؤقتًا';

  @override
  String get fminiResume => 'استئناف التركيز';

  @override
  String get fminiStop => 'إيقاف التركيز';

  @override
  String get fminiNext => 'بدء المرحلة التالية';

  @override
  String get fminiRestored => 'تمت استعادة الجلسة';

  @override
  String get fminiReview => 'راجع وقت تركيزك';

  @override
  String get wellTitle => 'العافية';

  @override
  String get wellHabitsLink => 'العادات';

  @override
  String get wellGoalsButton => 'الأهداف اليومية';

  @override
  String get wellRetry => 'حاول مرة أخرى';

  @override
  String get wellCancel => 'إلغاء';

  @override
  String get wellOptional => 'اختياري';

  @override
  String get wellNone => 'لا شيء بعد';

  @override
  String get wellNothingChanged => 'لم يتغير شيء.';

  @override
  String get wellCardMood => 'المزاج';

  @override
  String get wellCardSleep => 'النوم';

  @override
  String get wellCardWater => 'الماء';

  @override
  String get wellCardSteps => 'الخطوات';

  @override
  String get wellCardGratitude => 'الامتنان';

  @override
  String wellCardErrorTitle(String card) {
    return 'تعذّر تحميل ⁨$card⁩';
  }

  @override
  String get wellCardError =>
      'البطاقات الأخرى ما زالت تعمل. حاول مرة أخرى بعد قليل.';

  @override
  String wellTrendTitle(int days) {
    return 'آخر $days يومًا';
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
    return '$hours س $minutes د';
  }

  @override
  String wellDurationHours(int hours) {
    return '$hours س';
  }

  @override
  String wellDurationMinutes(int minutes) {
    return '$minutes د';
  }

  @override
  String get wellStatAverage => 'المتوسط';

  @override
  String get wellStatDailyAverage => 'المتوسط اليومي';

  @override
  String get wellStatStreak => 'السلسلة الحالية';

  @override
  String get wellStatGoalStreak => 'أيام متتالية بلوغًا للهدف';

  @override
  String wellStreakValue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count يوم',
      many: '$count يومًا',
      few: '$count أيام',
      two: 'يومان',
      one: 'يوم واحد',
      zero: 'لا شيء بعد',
    );
    return '$_temp0';
  }

  @override
  String get wellPrevDay => 'اليوم السابق';

  @override
  String get wellNextDay => 'اليوم التالي';

  @override
  String get wellToday => 'اليوم';

  @override
  String get wellGoalReached => 'تحقق الهدف';

  @override
  String get wellGoalsTitle => 'الأهداف اليومية';

  @override
  String get wellGoalsResize => 'تغيير حجم ورقة الأهداف اليومية';

  @override
  String get wellGoalsNote =>
      'تُحفظ الأهداف على هذا الجهاز ولا تُشارك مع أجهزتك الأخرى.';

  @override
  String get wellGoalWater => 'الماء، أكواب في اليوم';

  @override
  String get wellGoalSteps => 'الخطوات في اليوم';

  @override
  String get wellGoalSleep => 'النوم، ساعات في الليلة';

  @override
  String get wellGoalsSave => 'حفظ الأهداف';

  @override
  String wellGoalsErrorNumber(int max) {
    return 'أدخل عددًا صحيحًا من 1 إلى $max.';
  }

  @override
  String get wellGoalsErrorSleep =>
      'أدخل ساعات من دقيقة واحدة إلى 16 ساعة، مثل 7.5.';

  @override
  String wellWaterLabel(int count, int goal) {
    return '$count من $goal أكواب';
  }

  @override
  String get wellWaterMore => 'كوب آخر';

  @override
  String get wellWaterLess => 'كوب أقل';

  @override
  String wellWaterChartLabel(int days, String average, int logged) {
    return 'الماء خلال آخر $days يومًا: ⁨$average⁩ أكواب في اليوم في $logged أيام مسجّلة.';
  }

  @override
  String wellWaterChartEmpty(int days) {
    return 'لم يُسجَّل ماء خلال آخر $days يومًا.';
  }

  @override
  String wellStepsLabel(String count, String goal) {
    return '⁨$count⁩ من ⁨$goal⁩ خطوة';
  }

  @override
  String get wellStepsField => 'خطوات اليوم';

  @override
  String get wellStepsHint => 'اكتب عدد خطواتك';

  @override
  String get wellStepsSave => 'حفظ الخطوات';

  @override
  String get wellStepsError => 'أدخل عددًا صحيحًا من الخطوات، 0 أو أكثر.';

  @override
  String wellStepsChartLabel(int days, String average, int logged) {
    return 'الخطوات خلال آخر $days يومًا: ⁨$average⁩ في اليوم في $logged أيام مسجّلة.';
  }

  @override
  String wellStepsChartEmpty(int days) {
    return 'لم تُسجَّل خطوات خلال آخر $days يومًا.';
  }

  @override
  String get wellGratEmpty =>
      'لم يُكتب شيء اليوم. دوّن حتى ثلاثة أشياء أنت ممتن لها.';

  @override
  String wellGratCount(int count, int slots) {
    return 'كُتب $count من $slots اليوم';
  }

  @override
  String get wellGratWrite => 'اكتب امتنان اليوم';

  @override
  String get wellGratEdit => 'عدّل أسطر اليوم';

  @override
  String wellGratSheetTitle(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'الامتنان ليوم $dateString';
  }

  @override
  String get wellGratResize => 'تغيير حجم ورقة الامتنان';

  @override
  String get wellGratErrorTitle => 'تعذّر تحميل الامتنان';

  @override
  String wellGratLine(int number) {
    return 'السطر $number';
  }

  @override
  String get wellGratHint => 'شيء أنت ممتن له';

  @override
  String get wellGratSave => 'حفظ الأسطر';

  @override
  String wellGratChartLabel(int days, int total, int daysLogged) {
    return 'الامتنان خلال آخر $days يومًا: $total أسطر في $daysLogged أيام.';
  }

  @override
  String wellGratDaysValue(int logged, int days) {
    return '$logged من $days';
  }

  @override
  String get wellGratStatDays => 'أيام الكتابة';

  @override
  String get moodTitle => 'المزاج';

  @override
  String get moodOpen => 'سجل المزاج';

  @override
  String get moodLevelAwful => 'سيئ جدًا';

  @override
  String get moodLevelBad => 'سيئ';

  @override
  String get moodLevelOkay => 'مقبول';

  @override
  String get moodLevelGood => 'جيد';

  @override
  String get moodLevelGreat => 'رائع';

  @override
  String get moodSelectorLabel => 'كيف تشعر';

  @override
  String get moodPromptToday => 'كيف تشعر اليوم؟';

  @override
  String moodPromptDate(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'كيف كان شعورك في $dateString؟';
  }

  @override
  String get moodNotLogged => 'لم يُسجَّل بعد. اختر كيف تشعر.';

  @override
  String moodLoggedAs(String name) {
    return 'سُجّل كـ⁨$name⁩. اختر مستوى آخر لتغييره.';
  }

  @override
  String get moodNoteField => 'ملاحظة';

  @override
  String get moodNoteHint => 'أضف ملاحظة';

  @override
  String get moodChooseLevel => 'اختر كيف تشعر أولًا.';

  @override
  String get moodNothingChanged => 'لم يتغير شيء.';

  @override
  String get moodLog => 'تسجيل المزاج';

  @override
  String get moodUpdate => 'تحديث المزاج';

  @override
  String get moodRemove => 'إزالة الإدخال';

  @override
  String get moodToastUpdated => 'تم تحديث المزاج';

  @override
  String get moodToastRemoved => 'تمت إزالة المزاج';

  @override
  String get moodDateField => 'اليوم';

  @override
  String moodChartTitle(int days) {
    return 'المزاج، آخر $days يومًا';
  }

  @override
  String moodChartLabel(int days, String average, int logged) {
    return 'المزاج خلال آخر $days يومًا: المتوسط ⁨$average⁩ من 5 في $logged أيام مسجّلة.';
  }

  @override
  String moodChartEmpty(int days) {
    return 'لم يُسجَّل مزاج خلال آخر $days يومًا.';
  }

  @override
  String moodAverageValue(String value) {
    return '⁨$value⁩ من 5';
  }

  @override
  String get moodHistoryTitle => 'الإدخالات';

  @override
  String get moodHistoryEmpty =>
      'لم يُسجَّل مزاج خلال آخر 30 يومًا. سجّل مزاج اليوم أعلاه لتبدأ.';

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
    return '⁨$date⁩، ⁨$name⁩. ⁨$note⁩';
  }

  @override
  String get sleepTitle => 'النوم';

  @override
  String get sleepOpen => 'سجل النوم';

  @override
  String get sleepPromptToday => 'الليلة الماضية';

  @override
  String sleepPromptDate(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'الليلة التي انتهت في $dateString';
  }

  @override
  String get sleepNotLogged => 'لم تُسجَّل الليلة الماضية بعد.';

  @override
  String sleepLoggedAs(String duration) {
    return 'سُجّل: ⁨$duration⁩. غيّر الأوقات لتعديله.';
  }

  @override
  String get sleepBedtime => 'وقت النوم';

  @override
  String get sleepWake => 'وقت الاستيقاظ';

  @override
  String get sleepTimeHint => 'اختر وقتًا';

  @override
  String sleepDuration(String duration) {
    return 'نمتَ ⁨$duration⁩';
  }

  @override
  String get sleepDurationUnknown => 'اختر الوقتين لترى كم نمت.';

  @override
  String get sleepCrossesMidnight =>
      'تجاوزت الليلة منتصف الليل: استيقظت في اليوم التالي.';

  @override
  String get sleepSameTime => 'الوقت نفسه مرتين يُحسب 24 ساعة كاملة.';

  @override
  String sleepGoalMet(String goal) {
    return 'تحقق هدف ⁨$goal⁩.';
  }

  @override
  String sleepGoalShort(String short, String goal) {
    return 'أقل بمقدار ⁨$short⁩ من هدف ⁨$goal⁩.';
  }

  @override
  String get sleepQualityField => 'الجودة';

  @override
  String get sleepQualityHelp => '1 ضعيفة و5 ممتازة. اخترها مرة أخرى لمسحها.';

  @override
  String get sleepNotesField => 'الملاحظات';

  @override
  String get sleepNotesHint => 'كيف كان نومك؟';

  @override
  String get sleepChooseTimes => 'اختر وقت النوم ووقت الاستيقاظ أولًا.';

  @override
  String get sleepNothingChanged => 'لم يتغير شيء.';

  @override
  String get sleepLog => 'تسجيل النوم';

  @override
  String get sleepUpdate => 'تحديث النوم';

  @override
  String get sleepRemove => 'إزالة الليلة';

  @override
  String get sleepToastUpdated => 'تم تحديث النوم';

  @override
  String get sleepToastRemoved => 'تمت إزالة النوم';

  @override
  String get sleepDateField => 'الليلة المنتهية في';

  @override
  String sleepGoalButton(String duration) {
    return 'الهدف: ⁨$duration⁩';
  }

  @override
  String sleepChartTitle(int days) {
    return 'النوم، آخر $days يومًا';
  }

  @override
  String sleepChartLabel(int days, String average, int logged) {
    return 'النوم خلال آخر $days يومًا: ⁨$average⁩ في الليلة في $logged ليالٍ مسجّلة.';
  }

  @override
  String sleepChartEmpty(int days) {
    return 'لم يُسجَّل نوم خلال آخر $days يومًا.';
  }

  @override
  String get sleepStatAverage => 'متوسط الليلة';

  @override
  String get sleepStatConsistency => 'يتفاوت وقت النوم بمقدار';

  @override
  String get sleepConsistencyNeedsTwo => 'يحتاج إلى ليلتين';

  @override
  String get sleepHistoryTitle => 'الليالي';

  @override
  String get sleepHistoryEmpty =>
      'لم يُسجَّل نوم خلال آخر 30 يومًا. سجّل الليلة الماضية أعلاه لتبدأ.';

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
    return '⁨$date⁩، ⁨$duration⁩، الجودة $quality من 5';
  }

  @override
  String sleepHistoryTimes(String bed, String wake) {
    return 'من ⁨$bed⁩ إلى ⁨$wake⁩';
  }

  @override
  String get gratTitle => 'الامتنان';

  @override
  String get gratOpen => 'يوميات الامتنان';

  @override
  String get gratDateField => 'اليوم';

  @override
  String get gratTodayTitle => 'اليوم';

  @override
  String gratDayTitle(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String get gratEmptyToday =>
      'لم يُكتب شيء اليوم بعد. دوّن حتى ثلاثة أشياء أنت ممتن لها.';

  @override
  String get gratEmptyDay =>
      'لم يُكتب شيء في هذا اليوم. يمكنك إضافة أسطر الآن.';

  @override
  String gratDayCount(int count, int slots) {
    return 'كُتب $count من $slots أسطر.';
  }

  @override
  String gratFiguresTitle(int days) {
    return 'آخر $days يومًا';
  }

  @override
  String get gratFindTitle => 'البحث عن إدخال';

  @override
  String get gratSearchLabel => 'البحث في اليوميات';

  @override
  String get gratSearchHint => 'ابحث في أسطرك';

  @override
  String get gratSearchClear => 'مسح البحث';

  @override
  String gratSearchCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'عُثر على $count سطر',
      many: 'عُثر على $count سطرًا',
      few: 'عُثر على $count أسطر',
      two: 'عُثر على سطرين',
      one: 'عُثر على سطر واحد',
    );
    return '$_temp0';
  }

  @override
  String gratSearchNone(String query) {
    return 'لا يحتوي أي سطر على \"⁨$query⁩\".';
  }

  @override
  String get gratSearchErrorTitle => 'تعذّر تشغيل البحث';

  @override
  String get gratRandom => 'إظهار إدخال سابق عشوائي';

  @override
  String get gratRandomNone => 'لا توجد إدخالات سابقة بعد.';

  @override
  String gratEntryDate(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String gratEntryLabel(String date, String text) {
    return '⁨$date⁩: ⁨$text⁩. افتح ذلك اليوم.';
  }

  @override
  String get hydrTitle => 'الماء والخطوات';

  @override
  String get hydrOpen => 'الماء والخطوات';

  @override
  String get hydrOpenWater => 'سجل الماء';

  @override
  String get hydrOpenSteps => 'سجل الخطوات';

  @override
  String get hydrDateField => 'اليوم';

  @override
  String get hydrGoals => 'تحديد الأهداف';

  @override
  String get wbrTitle => 'تقرير العافية الأسبوعي';

  @override
  String get wbrOpen => 'التقرير الأسبوعي';

  @override
  String get wbrPrevWeek => 'الأسبوع السابق';

  @override
  String get wbrNextWeek => 'الأسبوع التالي';

  @override
  String get wbrThisWeek => 'هذا الأسبوع';

  @override
  String get wbrWeekField => 'الأسبوع';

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
  String get wbrLoadErrorTitle => 'تعذّر تحميل التقرير';

  @override
  String get wbrLoadError => 'سجلاتك بأمان. حاول مرة أخرى بعد قليل.';

  @override
  String get wbrEmptyTitle => 'لم يُسجَّل شيء هذا الأسبوع';

  @override
  String get wbrEmptyBody =>
      'يحتاج التقرير إلى سجل واحد على الأقل. لا يُعرض شيء كصفر، لأن أسبوعًا غير مسجّل ليس أسبوعًا سيئًا.';

  @override
  String get wbrEmptyAction => 'فتح العافية';

  @override
  String get wbrMissingTitle => 'ما الناقص';

  @override
  String get wbrMissingMood => 'المزاج: لا إدخالات هذا الأسبوع.';

  @override
  String get wbrMissingSleep => 'النوم: لا ليالٍ مسجّلة هذا الأسبوع.';

  @override
  String get wbrMissingWater => 'الماء: لا أكواب مسجّلة هذا الأسبوع.';

  @override
  String get wbrMissingSteps => 'الخطوات: لا أعداد خطوات مسجّلة هذا الأسبوع.';

  @override
  String get wbrMissingGratitude => 'الامتنان: لا أسطر مكتوبة هذا الأسبوع.';

  @override
  String get wbrMoodAverage => 'متوسط المزاج';

  @override
  String get wbrSleepAverage => 'متوسط الليلة';

  @override
  String get wbrSleepTotal => 'إجمالي النوم';

  @override
  String get wbrCountsTitle => 'الماء والخطوات';

  @override
  String get wbrWaterAverage => 'الماء لكل يوم مسجّل';

  @override
  String get wbrStepsAverage => 'الخطوات لكل يوم مسجّل';

  @override
  String wbrGlasses(String value) {
    return '⁨$value⁩ أكواب';
  }

  @override
  String get wbrGratitudeLines => 'الأسطر المكتوبة';

  @override
  String get wbrLastWeek => 'الأسبوع الماضي';

  @override
  String wbrLines(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count سطر',
      many: '$count سطرًا',
      few: '$count أسطر',
      two: 'سطران',
      one: 'سطر واحد',
    );
    return '$_temp0';
  }

  @override
  String wbrDaysLogged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count يوم',
      many: '$count يومًا',
      few: '$count أيام',
      two: 'يومان',
      one: 'يوم واحد',
    );
    return '$_temp0';
  }

  @override
  String get wbrDaysLoggedLabel => 'الأيام المسجّلة';

  @override
  String wbrUp(String value) {
    return 'أعلى بمقدار ⁨$value⁩ من الأسبوع الماضي';
  }

  @override
  String wbrDown(String value) {
    return 'أقل بمقدار ⁨$value⁩ من الأسبوع الماضي';
  }

  @override
  String get wbrSame => 'مثل الأسبوع الماضي';

  @override
  String get wbrNoPrevious => 'لم يُسجَّل شيء الأسبوع الماضي للمقارنة';

  @override
  String wbrFigureLabel(String label, String value, String comparison) {
    return '⁨$label⁩: ⁨$value⁩. ⁨$comparison⁩.';
  }

  @override
  String get wbrBurnoutTitle => 'خطر الإرهاق، حتى اليوم';

  @override
  String get wbrBurnoutName => 'خطر الإرهاق';

  @override
  String get wbrLevelLow => 'خطر منخفض';

  @override
  String get wbrLevelModerate => 'خطر متوسط';

  @override
  String get wbrLevelHigh => 'خطر مرتفع';

  @override
  String get wbrLevelCritical => 'خطر حرج';

  @override
  String get wbrAdviceLow => 'أنت في حالة متوازنة. واصل ذلك.';

  @override
  String get wbrAdviceModerate =>
      'بعض الضغط. خذ استراحات قصيرة وانظر في المهام المتأخرة.';

  @override
  String get wbrAdviceHigh =>
      'ضغط مرتفع. خفّف حملك، وارتح أكثر، وسجّل مزاجك كل يوم.';

  @override
  String get wbrAdviceCritical =>
      'ضغط مرتفع جدًا. ارتح، وتحدث إلى شخص تثق به، وقلّل التزاماتك.';

  @override
  String wbrRiskValue(int percent) {
    return 'خطر $percent%';
  }

  @override
  String wbrBalance(int score) {
    return 'التوازن بين العمل والحياة: $score من 10';
  }

  @override
  String get wbrNotEnough => 'لا توجد بيانات كافية للحكم بعد.';

  @override
  String get wbrNeedsMood => 'إدخالات المزاج من آخر 7 أيام.';

  @override
  String get wbrNeedsSleep => 'سجلات النوم من آخر 7 أيام.';

  @override
  String get wbrNeedsFocus => 'جلسات التركيز من آخر 14 يومًا.';

  @override
  String get wbrFactorOverdue => 'المهام المتأخرة';

  @override
  String get wbrFactorMood => 'المزاج';

  @override
  String get wbrFactorSleep => 'النوم';

  @override
  String get wbrFactorFocus => 'أيام التركيز';

  @override
  String get wbrNoData => 'لا بيانات بعد';

  @override
  String wbrDetailOverdue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مهمة متأخرة',
      many: '$count مهمة متأخرة',
      few: '$count مهام متأخرة',
      two: 'مهمتان متأخرتان',
      one: 'مهمة واحدة متأخرة',
      zero: 'لا مهام متأخرة',
    );
    return '$_temp0';
  }

  @override
  String wbrDetailMood(String average) {
    return 'المتوسط ⁨$average⁩ من 5';
  }

  @override
  String wbrDetailSleep(String average) {
    return 'المتوسط ⁨$average⁩ ساعات في الليلة';
  }

  @override
  String wbrDetailFocus(int count) {
    return '$count من آخر 7 أيام';
  }

  @override
  String get wbrScoreFine => 'جيد';

  @override
  String get wbrScoreMild => 'خفيف';

  @override
  String get wbrScoreStrained => 'مجهد';

  @override
  String get wbrScorePoor => 'ضعيف';

  @override
  String wbrFactorRow(String name, String detail, String state) {
    return '⁨$name⁩: ⁨$detail⁩. ⁨$state⁩.';
  }

  @override
  String wbrFactorNoData(String name) {
    return '⁨$name⁩: لا بيانات بعد، مستبعد من المجموع.';
  }

  @override
  String get goalsTitle => 'الأهداف';

  @override
  String get goalsAdd => 'إضافة هدف';

  @override
  String get goalsCancel => 'إلغاء';

  @override
  String get goalsRetry => 'حاول مرة أخرى';

  @override
  String get goalsOptional => 'اختياري';

  @override
  String goalsQuarterFirst(int year) {
    return '$year الربع الأول';
  }

  @override
  String goalsQuarterSecond(int year) {
    return '$year الربع الثاني';
  }

  @override
  String goalsQuarterThird(int year) {
    return '$year الربع الثالث';
  }

  @override
  String goalsQuarterFourth(int year) {
    return '$year الربع الرابع';
  }

  @override
  String get goalsQuarterField => 'الربع';

  @override
  String get goalsPrevQuarter => 'الربع السابق';

  @override
  String get goalsNextQuarter => 'الربع التالي';

  @override
  String get goalsThisQuarter => 'هذا الربع';

  @override
  String get goalsLoadErrorTitle => 'تعذّر تحميل الأهداف';

  @override
  String get goalsLoadError => 'أهدافك بأمان. حاول مرة أخرى بعد قليل.';

  @override
  String goalsEmptyTitle(String quarter) {
    return 'لا أهداف لـ⁨$quarter⁩ بعد';
  }

  @override
  String get goalsEmptyBody =>
      'الهدف شيء تريد بلوغه في هذا الربع. أعطه نتيجتين أو ثلاث نتائج رئيسية، وهي أرقام يمكنك قياسها، مثل الكتب المقروءة أو الكيلومترات المقطوعة. وتقدمه هو متوسط نتائجه الرئيسية، ويمكنك ربط المهام والعادات والمشاريع التي تخدمه.';

  @override
  String get goalsEmptyAction => 'إضافة هدف';

  @override
  String get goalsEmptyOthers => 'أرباع أخرى فيها أهداف:';

  @override
  String goalsGoToQuarter(String quarter, int count) {
    return '⁨$quarter⁩ ($count)';
  }

  @override
  String get goalsCheckInTitle => 'المراجعة الأسبوعية';

  @override
  String get goalsCheckInMessage =>
      'حدّث نتائجك الرئيسية ليبقى تقدم هذا الربع صادقًا.';

  @override
  String get goalsCheckInDone => 'تمت لهذا الأسبوع';

  @override
  String get goalsStatusActive => 'نشط';

  @override
  String get goalsStatusAchieved => 'محقَّق';

  @override
  String get goalsStatusAbandoned => 'متخلّى عنه';

  @override
  String get goalsNoKeyResults => 'لا نتائج رئيسية بعد، فلا يوجد تقدم لعرضه.';

  @override
  String get goalsNoKeyResultsHelp => 'أضف نتيجة رئيسية لقياس هذا الهدف.';

  @override
  String goalsProgressLabel(String goal) {
    return 'تقدم ⁨$goal⁩';
  }

  @override
  String goalsPercent(int percent) {
    return '$percent%';
  }

  @override
  String get goalsNothingLinked => 'لا شيء مرتبط بعد';

  @override
  String get goalsNothingLinkedHelp =>
      'اربط مهمة أو عادة أو مشروعًا يخدم هذا الهدف.';

  @override
  String get goalsListSeparator => '،';

  @override
  String goalsCountTasks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مهمة',
      many: '$count مهمة',
      few: '$count مهام',
      two: 'مهمتان',
      one: 'مهمة واحدة',
    );
    return '$_temp0';
  }

  @override
  String goalsCountHabits(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count عادة',
      many: '$count عادة',
      few: '$count عادات',
      two: 'عادتان',
      one: 'عادة واحدة',
    );
    return '$_temp0';
  }

  @override
  String goalsCountProjects(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مشروع',
      many: '$count مشروعًا',
      few: '$count مشاريع',
      two: 'مشروعان',
      one: 'مشروع واحد',
    );
    return '$_temp0';
  }

  @override
  String goalsShowKeyResults(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'إظهار $count نتيجة رئيسية',
      many: 'إظهار $count نتيجة رئيسية',
      few: 'إظهار $count نتائج رئيسية',
      two: 'إظهار نتيجتين رئيسيتين',
      one: 'إظهار نتيجة رئيسية واحدة',
    );
    return '$_temp0';
  }

  @override
  String get goalsHideKeyResults => 'إخفاء النتائج الرئيسية';

  @override
  String get goalsAddKeyResult => 'إضافة نتيجة رئيسية';

  @override
  String get goalsKeyResultsTitle => 'النتائج الرئيسية';

  @override
  String get goalsLinkedTitle => 'العمل المرتبط';

  @override
  String goalsOpenLabel(String goal) {
    return 'فتح ⁨$goal⁩';
  }

  @override
  String goalsMenuLabel(String goal) {
    return 'إجراءات ⁨$goal⁩';
  }

  @override
  String get goalsMenuOpen => 'فتح التفاصيل';

  @override
  String get goalsMenuEdit => 'تعديل';

  @override
  String get goalsMenuAddKeyResult => 'إضافة نتيجة رئيسية';

  @override
  String get goalsMenuLink => 'ربط مهمة أو عادة أو مشروع';

  @override
  String get goalsMenuAchieved => 'تحديد كمحقَّق';

  @override
  String get goalsMenuAbandon => 'التخلي';

  @override
  String get goalsMenuReopen => 'إعادة فتح';

  @override
  String get goalsMenuDuplicate => 'نسخ إلى الربع التالي';

  @override
  String get goalsMenuDelete => 'حذف';

  @override
  String goalsKrValue(num current, num target) {
    final intl.NumberFormat currentNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String currentString = currentNumberFormat.format(current);
    final intl.NumberFormat targetNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String targetString = targetNumberFormat.format(target);

    return '$currentString من $targetString';
  }

  @override
  String goalsKrValueUnit(num current, num target, String unit) {
    final intl.NumberFormat currentNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String currentString = currentNumberFormat.format(current);
    final intl.NumberFormat targetNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String targetString = targetNumberFormat.format(target);

    return '$currentString من $targetString ⁨$unit⁩';
  }

  @override
  String goalsKrEditValue(String title, String value) {
    return '⁨$title⁩: ⁨$value⁩. غيّر القيمة.';
  }

  @override
  String goalsKrLessFor(String title) {
    return 'خفض ⁨$title⁩';
  }

  @override
  String goalsKrMoreFor(String title) {
    return 'رفع ⁨$title⁩';
  }

  @override
  String goalsKrProgressLabel(String title) {
    return 'تقدم ⁨$title⁩';
  }

  @override
  String goalsKrMenuLabel(String title) {
    return 'إجراءات ⁨$title⁩';
  }

  @override
  String get goalsKrLess => 'خفض القيمة';

  @override
  String get goalsKrMore => 'رفع القيمة';

  @override
  String get goalsKrUpdate => 'تحديث القيمة';

  @override
  String goalsKrTargetLine(num target, String unit) {
    final intl.NumberFormat targetNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String targetString = targetNumberFormat.format(target);

    return 'الهدف: $targetString ⁨$unit⁩';
  }

  @override
  String get goalsFormTitleNew => 'هدف جديد';

  @override
  String get goalsFormTitleEdit => 'تعديل الهدف';

  @override
  String get goalsFormResize => 'تغيير حجم نموذج الهدف';

  @override
  String get goalsFormCreate => 'إنشاء الهدف';

  @override
  String get goalsFormMoreShow => 'خيارات أكثر';

  @override
  String get goalsFormMoreHide => 'خيارات أقل';

  @override
  String get goalsFormSave => 'حفظ';

  @override
  String get goalsFieldTitle => 'الهدف';

  @override
  String get goalsFieldDescription => 'الوصف';

  @override
  String get goalsDescriptionHint => 'لماذا يهمّ هذا الهدف';

  @override
  String get goalsFieldIcon => 'الأيقونة';

  @override
  String get goalsFieldColour => 'اللون';

  @override
  String get goalsErrorTitleRequired => 'أعطِ الهدف عنوانًا.';

  @override
  String goalsErrorTooLong(int max) {
    return 'استخدم $max حرفًا أو أقل.';
  }

  @override
  String get goalsErrorNumber => 'أدخل رقمًا، 0 أو أكثر.';

  @override
  String get goalsErrorTarget => 'أدخل هدفًا أكبر من 0.';

  @override
  String get goalsKrFormTitleNew => 'نتيجة رئيسية جديدة';

  @override
  String get goalsKrFormTitleEdit => 'تعديل النتيجة الرئيسية';

  @override
  String get goalsKrFormResize => 'تغيير حجم ورقة النتيجة الرئيسية';

  @override
  String get goalsKrAdd => 'إضافة نتيجة رئيسية';

  @override
  String get goalsKrFieldTitle => 'النتيجة الرئيسية';

  @override
  String get goalsKrTitleHint => 'مثال: كتب أنهيتها';

  @override
  String get goalsKrFieldCurrent => 'القيمة الحالية';

  @override
  String get goalsKrFieldTarget => 'القيمة المستهدفة';

  @override
  String get goalsKrFieldUnit => 'الوحدة';

  @override
  String get goalsKrUnitHint => 'مثال: كتب';

  @override
  String get goalsLinkTitle => 'الربط بهذا الهدف';

  @override
  String get goalsLinkResize => 'تغيير حجم ورقة الربط';

  @override
  String get goalsLinkType => 'ما الذي تربطه';

  @override
  String get goalsLinkTask => 'مهمة';

  @override
  String get goalsLinkHabit => 'عادة';

  @override
  String get goalsLinkProject => 'مشروع';

  @override
  String get goalsLinkSearch => 'ابحث بالاسم';

  @override
  String get goalsLinkSearchClear => 'مسح البحث';

  @override
  String get goalsLinkTypeToSearch =>
      'اكتب جزءًا من عنوان المهمة للعثور عليها.';

  @override
  String get goalsLinkNone => 'لا شيء للربط هنا. كل ما يطابق مرتبط بالفعل.';

  @override
  String get goalsLinkErrorTitle => 'تعذّر تحميل القائمة';

  @override
  String get goalsLinkError => 'حاول مرة أخرى بعد قليل.';

  @override
  String goalsLinkAction(String name) {
    return 'ربط ⁨$name⁩';
  }

  @override
  String goalsUnlinkAction(String name) {
    return 'إلغاء ربط ⁨$name⁩';
  }

  @override
  String goalsLinkDone(String name) {
    return '⁨$name⁩ (منجزة)';
  }

  @override
  String get goalsDetailTitle => 'الهدف';

  @override
  String get goalsDetailResize => 'تغيير حجم لوحة الهدف';

  @override
  String get goalsDetailErrorTitle => 'تعذّر تحميل الهدف';

  @override
  String get goalsDetailGone => 'هذا الهدف لم يعد موجودًا.';

  @override
  String goalsDeleteTitle(String goal) {
    return 'حذف ⁨$goal⁩؟';
  }

  @override
  String get goalsDeleteMessage =>
      'يُزال الهدف وما يتبعه. يمكنك التراجع عن ذلك فور الحذف.';

  @override
  String get goalsDeleteConfirm => 'حذف الهدف';

  @override
  String get goalsDeleteKeyResults => 'النتائج الرئيسية';

  @override
  String get goalsDeleteLinks => 'الروابط';

  @override
  String goalsToastAchieved(String goal) {
    return 'تم تحديد ⁨$goal⁩ كمحقَّق';
  }

  @override
  String goalsToastAbandoned(String goal) {
    return 'تم التخلي عن ⁨$goal⁩';
  }

  @override
  String goalsToastReopened(String goal) {
    return 'أُعيد فتح ⁨$goal⁩';
  }

  @override
  String goalsToastDuplicated(String goal, String quarter) {
    return 'نُسخ ⁨$goal⁩ إلى ⁨$quarter⁩';
  }

  @override
  String goalsToastDeleted(String goal) {
    return 'تم حذف ⁨$goal⁩';
  }

  @override
  String goalsToastKeyResultDeleted(String title) {
    return 'تم حذف ⁨$title⁩';
  }

  @override
  String goalsToastUnlinked(String name) {
    return 'أُلغي ربط ⁨$name⁩';
  }

  @override
  String get milesTitle => 'المعالم';

  @override
  String get milesAdd => 'إضافة معلم';

  @override
  String get milesAllLink => 'كل المعالم';

  @override
  String get milesCancel => 'إلغاء';

  @override
  String get milesRetry => 'حاول مرة أخرى';

  @override
  String get milesOptional => 'اختياري';

  @override
  String get milesEmpty => 'لا توجد معالم في هذا المشروع';

  @override
  String get milesLoadErrorTitle => 'تعذّر تحميل المعالم';

  @override
  String get milesLoadError => 'معالمك بأمان. حاول مرة أخرى بعد قليل.';

  @override
  String get milesStateUpcoming => 'قادم';

  @override
  String get milesStateInProgress => 'قيد التنفيذ';

  @override
  String get milesStateCompleted => 'مكتمل';

  @override
  String get milesStateMissed => 'فائت';

  @override
  String get milesDueNone => 'بلا تاريخ استحقاق';

  @override
  String milesDueToday(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'مستحق اليوم، $dateString';
  }

  @override
  String milesDueFuture(DateTime date, int days) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'بعد $days يوم',
      many: 'بعد $days يومًا',
      few: 'بعد $days أيام',
      two: 'بعد يومين',
      one: 'بعد يوم',
    );
    return 'مستحق $dateString، $_temp0';
  }

  @override
  String milesDueOverdue(DateTime date, int days) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'متأخر $days يوم',
      many: 'متأخر $days يومًا',
      few: 'متأخر $days أيام',
      two: 'متأخر يومين',
      one: 'متأخر يومًا واحدًا',
    );
    return 'كان مستحقًا $dateString، $_temp0';
  }

  @override
  String milesTimelineDate(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String milesTasksDone(int done, int total) {
    return 'اكتملت $done من $total مهام';
  }

  @override
  String get milesNoTasks => 'لا مهام مرتبطة بعد';

  @override
  String milesProgressLabel(String name) {
    return 'تقدم مهام ⁨$name⁩';
  }

  @override
  String milesCompleteLabel(String name) {
    return 'إكمال ⁨$name⁩';
  }

  @override
  String milesReopenLabel(String name) {
    return 'إعادة فتح ⁨$name⁩';
  }

  @override
  String milesMenuLabel(String name) {
    return 'إجراءات ⁨$name⁩';
  }

  @override
  String get milesMenuEdit => 'تعديل';

  @override
  String get milesMenuTasks => 'ربط المهام';

  @override
  String get milesMenuMoveUp => 'نقل لأعلى';

  @override
  String get milesMenuMoveDown => 'نقل لأسفل';

  @override
  String get milesMenuDelete => 'حذف';

  @override
  String get milesFormTitleNew => 'معلم جديد';

  @override
  String get milesFormTitleEdit => 'تعديل المعلم';

  @override
  String get milesFormResize => 'تغيير حجم نموذج المعلم';

  @override
  String get milesFormCreate => 'إنشاء المعلم';

  @override
  String get milesFormSave => 'حفظ';

  @override
  String get milesFieldName => 'الاسم';

  @override
  String get milesFieldDescription => 'الوصف';

  @override
  String get milesFieldDue => 'تاريخ الاستحقاق';

  @override
  String get milesDueHint => 'بلا تاريخ';

  @override
  String get milesErrorNameRequired => 'أعطِ المعلم اسمًا.';

  @override
  String milesErrorTooLong(int max) {
    return 'استخدم $max حرفًا أو أقل.';
  }

  @override
  String milesTasksTitle(String name) {
    return 'مهام ⁨$name⁩';
  }

  @override
  String get milesTasksResize => 'تغيير حجم لوحة المهام';

  @override
  String get milesTasksHelp =>
      'اربط المهام التي تُنهي هذا المعلم. تقدمه هو عدد ما اكتمل منها.';

  @override
  String get milesTasksEmpty => 'ليس لهذا المشروع مهام للربط بعد.';

  @override
  String get milesTasksErrorTitle => 'تعذّر تحميل المهام';

  @override
  String milesTaskElsewhere(String name) {
    return 'مرتبطة بـ⁨$name⁩';
  }

  @override
  String milesLinkTask(String title) {
    return 'ربط ⁨$title⁩';
  }

  @override
  String milesUnlinkTask(String title) {
    return 'إلغاء ربط ⁨$title⁩';
  }

  @override
  String milesDeleteTitle(String name) {
    return 'حذف ⁨$name⁩؟';
  }

  @override
  String get milesDeleteMessage =>
      'يُزال المعلم. تبقى مهامه ويُلغى ربطها به. يمكنك التراجع عن ذلك فور الحذف.';

  @override
  String get milesDeleteConfirm => 'حذف المعلم';

  @override
  String get milesDeleteTasks => 'المهام المرتبطة، تبقى ويُلغى ربطها';

  @override
  String milesToastCompleted(String name) {
    return 'اكتمل ⁨$name⁩';
  }

  @override
  String milesToastReopened(String name) {
    return 'أُعيد فتح ⁨$name⁩';
  }

  @override
  String milesToastDeleted(String name) {
    return 'تم حذف ⁨$name⁩';
  }

  @override
  String get milesOverviewTitle => 'المعالم';

  @override
  String get milesProjectsLink => 'المشاريع';

  @override
  String get milesOverviewEmptyTitle => 'لا معالم بعد';

  @override
  String get milesOverviewEmptyBody =>
      'المعلم نقطة تفتيش بتاريخ داخل مشروع. أضف واحدًا من صفحة مشروع وسيظهر هنا مع غيره.';

  @override
  String get milesGroupMissed => 'فائتة';

  @override
  String get milesGroupOpen => 'القادمة';

  @override
  String get milesGroupCompleted => 'المكتملة';

  @override
  String get reviewTitle => 'المراجعة الأسبوعية';

  @override
  String get reviewSubtitle => 'توقّف. قيّم ما أنجزت. خطّط للأسبوع القادم.';

  @override
  String get reviewOpenRituals => 'الطقوس اليومية';

  @override
  String get reviewPastShow => 'المراجعات السابقة';

  @override
  String get reviewPastHide => 'إخفاء المراجعات السابقة';

  @override
  String get reviewPrevWeek => 'الأسبوع السابق';

  @override
  String get reviewNextWeek => 'الأسبوع التالي';

  @override
  String get reviewThisWeek => 'هذا الأسبوع';

  @override
  String reviewWeekLabel(DateTime start, DateTime end) {
    final intl.DateFormat startDateFormat = intl.DateFormat.MMMd(localeName);
    final String startString = startDateFormat.format(start);
    final intl.DateFormat endDateFormat = intl.DateFormat.MMMd(localeName);
    final String endString = endDateFormat.format(end);

    return 'من $startString إلى $endString';
  }

  @override
  String get reviewStatusDraft => 'مسودة';

  @override
  String reviewStatusDone(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'اكتملت في $dateString';
  }

  @override
  String get reviewComplete => 'إكمال المراجعة';

  @override
  String get reviewCompletedToast => 'تم حفظ المراجعة.';

  @override
  String get reviewDiscard => 'تجاهل المسودة';

  @override
  String get reviewDiscardTitle => 'تجاهل هذه المسودة؟';

  @override
  String get reviewDiscardBody =>
      'يحذف هذا ما كتبته لمراجعة هذا الأسبوع. يبقى الملخص أعلاه.';

  @override
  String get reviewDiscardConfirm => 'تجاهل المسودة';

  @override
  String get reviewDiscardKeep => 'الإبقاء على المسودة';

  @override
  String get reviewDraftPending => 'سيُحفظ قريبًا';

  @override
  String get reviewDraftSaving => 'جارٍ الحفظ';

  @override
  String get reviewDraftSaved => 'تم الحفظ';

  @override
  String get reviewDraftFailed => 'لم يُحفظ بعد. نصك ما زال هنا.';

  @override
  String get reviewDraftRetry => 'حاول الحفظ مرة أخرى';

  @override
  String get reviewSectionError => 'تعذّر تحميل هذا القسم';

  @override
  String get reviewSectionErrorBody =>
      'بقية المراجعة لا تتأثر. حاول مرة أخرى بعد قليل.';

  @override
  String get reviewSectionRetry => 'حاول مرة أخرى';

  @override
  String get reviewRowError => 'تعذّر تحميل ملاحظاتك لهذا الأسبوع';

  @override
  String get reviewNotTracked => 'غير متتبَّع';

  @override
  String reviewPercent(int percent) {
    return '$percent%';
  }

  @override
  String reviewChange(String direction, int value) {
    String _temp0 = intl.Intl.selectLogic(
      direction,
      {
        'up': 'أعلى بنسبة $value% من الأسبوع الماضي',
        'down': 'أقل بنسبة $value% من الأسبوع الماضي',
        'other': 'مثل الأسبوع الماضي',
      },
    );
    return '$_temp0';
  }

  @override
  String reviewChangePoints(String direction, int value) {
    String _temp0 = intl.Intl.pluralLogic(
      value,
      locale: localeName,
      other: '$value نقطة',
      many: '$value نقطة',
      few: '$value نقاط',
      two: 'نقطتين',
      one: 'نقطة',
    );
    String _temp1 = intl.Intl.pluralLogic(
      value,
      locale: localeName,
      other: '$value نقطة',
      many: '$value نقطة',
      few: '$value نقاط',
      two: 'نقطتين',
      one: 'نقطة',
    );
    String _temp2 = intl.Intl.selectLogic(
      direction,
      {
        'up': 'أعلى بمقدار $_temp0 من الأسبوع الماضي',
        'down': 'أقل بمقدار $_temp1 من الأسبوع الماضي',
        'other': 'مثل الأسبوع الماضي',
      },
    );
    return '$_temp2';
  }

  @override
  String get reviewGlanceTitle => 'الأسبوع في لمحة';

  @override
  String get reviewGlanceCompleted => 'المهام المكتملة';

  @override
  String get reviewGlanceSlipped => 'ما زال مفتوحًا من هذا الأسبوع';

  @override
  String get reviewGlanceQuiet =>
      'أسبوع هادئ: لم تكتمل أي مهمة ولم تبقَ مفتوحة أي مهمة بتاريخ هذا الأسبوع.';

  @override
  String get reviewHabitsFocusTitle => 'العادات والتركيز';

  @override
  String get reviewHabitRate => 'انتظام العادات';

  @override
  String reviewHabitDays(int done, int eligible) {
    return '$done من $eligible أيام';
  }

  @override
  String get reviewHabitNotStarted => 'لم يُحتسب أي يوم عادة بعد.';

  @override
  String get reviewNoHabits => 'لا عادات بعد.';

  @override
  String get reviewFocusTime => 'وقت التركيز';

  @override
  String get reviewWellnessTitle => 'المزاج والنوم';

  @override
  String get reviewWellnessEmpty => 'لم يُسجَّل مزاج أو نوم هذا الأسبوع.';

  @override
  String get reviewMoodAverage => 'متوسط المزاج';

  @override
  String reviewMoodValue(double value) {
    final intl.NumberFormat valueNumberFormat =
        intl.NumberFormat.decimalPatternDigits(
            locale: localeName, decimalDigits: 1);
    final String valueString = valueNumberFormat.format(value);

    return '$valueString من 5';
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
        'up': 'أعلى بمقدار $valueString من الأسبوع الماضي',
        'down': 'أقل بمقدار $valueString من الأسبوع الماضي',
        'other': 'مثل الأسبوع الماضي',
      },
    );
    return '$_temp0';
  }

  @override
  String reviewDaysLogged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'سُجّل $count يوم',
      many: 'سُجّل $count يومًا',
      few: 'سُجّلت $count أيام',
      two: 'سُجّل يومان',
      one: 'سُجّل يوم واحد',
    );
    return '$_temp0';
  }

  @override
  String get reviewSleepAverage => 'متوسط النوم';

  @override
  String reviewNightsLogged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'سُجّلت $count ليلة',
      many: 'سُجّلت $count ليلة',
      few: 'سُجّلت $count ليالٍ',
      two: 'سُجّلت ليلتان',
      one: 'سُجّلت ليلة واحدة',
    );
    return '$_temp0';
  }

  @override
  String get reviewGoalsTitle => 'أهداف هذا الربع';

  @override
  String get reviewGoalsEmpty => 'لم تُحدَّد أهداف لهذا الربع.';

  @override
  String get reviewGoalAchieved => 'محقَّق';

  @override
  String get reviewGoalNoKeyResults => 'لا نتائج رئيسية بعد';

  @override
  String get reviewWinsTitle => 'ما أُنجز';

  @override
  String get reviewWinsSubtitle => 'المهام المكتملة هذا الأسبوع.';

  @override
  String get reviewWinsEmpty => 'لم تكتمل أي مهمة هذا الأسبوع.';

  @override
  String reviewMore(int count) {
    return 'و$count أخرى';
  }

  @override
  String get reviewGapsTitle => 'ما تأخّر';

  @override
  String get reviewGapsSubtitle =>
      'المهام المفتوحة بتاريخ هذا الأسبوع أو قبله.';

  @override
  String get reviewGapsEmpty =>
      'لم يتأخر شيء. كل مهمة بتاريخ هذا الأسبوع أو قبله منجزة.';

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

    return 'تُنقل المهام المختارة إلى $dateString.';
  }

  @override
  String get reviewCarrySelectAll => 'تحديد الكل';

  @override
  String reviewCarryAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ترحيل $count مهمة',
      many: 'ترحيل $count مهمة',
      few: 'ترحيل $count مهام',
      two: 'ترحيل مهمتين',
      one: 'ترحيل مهمة واحدة',
      zero: 'ترحيل',
    );
    return '$_temp0';
  }

  @override
  String get reviewCarryDisabled => 'اختر مهمة واحدة على الأقل أولًا.';

  @override
  String reviewCarryToast(int count, DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'نُقلت $count مهمة إلى $dateString.',
      many: 'نُقلت $count مهمة إلى $dateString.',
      few: 'نُقلت $count مهام إلى $dateString.',
      two: 'نُقلت مهمتان إلى $dateString.',
      one: 'نُقلت مهمة واحدة إلى $dateString.',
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
      other: 'نُقلت $moved مهمة إلى $dateString.',
      many: 'نُقلت $moved مهمة إلى $dateString.',
      few: 'نُقلت $moved مهام إلى $dateString.',
      two: 'نُقلت مهمتان إلى $dateString.',
      one: 'نُقلت مهمة واحدة إلى $dateString.',
    );
    String _temp1 = intl.Intl.pluralLogic(
      skipped,
      locale: localeName,
      other: 'كانت $skipped مغلقة بالفعل.',
      many: 'كانت $skipped مغلقة بالفعل.',
      few: 'كانت $skipped مغلقة بالفعل.',
      two: 'كانت اثنتان مغلقتين بالفعل.',
      one: 'كانت واحدة مغلقة بالفعل.',
    );
    return '$_temp0 $_temp1';
  }

  @override
  String get reviewCarryNothing =>
      'كانت تلك المهام مغلقة بالفعل، لذا لم يُنقل شيء.';

  @override
  String get reviewReflectionTitle => 'التأمل';

  @override
  String get reviewReflectionSubtitle =>
      'ما سار جيدًا، وما لم يسر، وما تعلمته.';

  @override
  String get reviewReflectionLabel => 'تأمل في الأسبوع';

  @override
  String get reviewReflectionHint => 'اكتب قدر ما تشاء.';

  @override
  String get reviewPrioritiesTitle => 'أولويات الأسبوع القادم';

  @override
  String get reviewPrioritiesSubtitle => 'حتى ثلاثة أشياء هي الأهم.';

  @override
  String get reviewPrioritiesEmpty => 'لا أولويات بعد.';

  @override
  String get reviewPrioritiesFull =>
      'ثلاث أولويات هي الحد الأقصى. أزل واحدة لإضافة أخرى.';

  @override
  String get reviewPriorityField => 'أولوية جديدة';

  @override
  String get reviewPriorityHint => 'ما الأهم في الأسبوع القادم؟';

  @override
  String get reviewPriorityAdd => 'إضافة أولوية';

  @override
  String get reviewPriorityPick => 'اختيار من المهام';

  @override
  String reviewPriorityRemove(String text) {
    return 'إزالة الأولوية: ⁨$text⁩';
  }

  @override
  String get reviewPickTasksTitle => 'اختيار المهام';

  @override
  String get reviewPickTasksEmpty =>
      'لا توجد مهام مفتوحة بتاريخ حتى الأسبوع القادم.';

  @override
  String get reviewPastTitle => 'المراجعات السابقة';

  @override
  String get reviewPastEmpty => 'لا مراجعات مكتملة بعد.';

  @override
  String get reviewPastOpen => 'فتح';

  @override
  String get ritualTitle => 'الطقس اليومي';

  @override
  String get ritualTagline => 'بداية أهدأ. يوم أكثر قصدًا.';

  @override
  String get ritualSelectorLabel => 'اختر طقسًا';

  @override
  String get ritualSegmentMorning => 'الصباح';

  @override
  String get ritualSegmentEvening => 'المساء';

  @override
  String get ritualSegmentWeekly => 'الأسبوعي';

  @override
  String ritualSegmentDone(String name) {
    return '⁨$name⁩، تم';
  }

  @override
  String get ritualOpenReview => 'فتح المراجعة الأسبوعية';

  @override
  String get ritualBack => 'رجوع';

  @override
  String get ritualContinue => 'متابعة';

  @override
  String get ritualSkip => 'تخطي الآن';

  @override
  String get ritualClose => 'حفظ وإغلاق';

  @override
  String get ritualDiscard => 'تجاهل المسودة';

  @override
  String get ritualDiscardTitle => 'تجاهل هذه المسودة؟';

  @override
  String get ritualDiscardBody =>
      'يحذف هذا ما كتبته في هذا الطقس. المهام التي نقلتها بالفعل تبقى حيث هي.';

  @override
  String get ritualDiscardConfirm => 'تجاهل المسودة';

  @override
  String get ritualDiscardKeep => 'الإبقاء على المسودة';

  @override
  String ritualStepOf(int current, int total) {
    return 'الخطوة $current من $total';
  }

  @override
  String ritualRailStep(int number, String title) {
    return 'الخطوة $number: ⁨$title⁩';
  }

  @override
  String get ritualStepDegraded =>
      'تعذّر على هذه الخطوة تحميل مهامها. ما زال بإمكانك كتابتها يدويًا.';

  @override
  String get ritualLoadErrorTitle => 'تعذّر تحميل هذا الطقس';

  @override
  String get ritualLoadErrorBody =>
      'لم يضع شيء مما كتبته. حاول مرة أخرى بعد قليل.';

  @override
  String get ritualRetry => 'حاول مرة أخرى';

  @override
  String get ritualExplainerStart => 'ابدأ';

  @override
  String get ritualDoneBody => 'تم. هذا ما كتبته.';

  @override
  String get ritualEdit => 'تعديل الإجابات';

  @override
  String get ritualNothingYet => 'لم يُكتب شيء بعد.';

  @override
  String ritualMore(int count) {
    return 'و$count أخرى';
  }

  @override
  String ritualTasksGone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مهمة لم تعد موجودة',
      many: '$count مهمة لم تعد موجودة',
      few: '$count مهام لم تعد موجودة',
      two: 'مهمتان لم تعودا موجودتين',
      one: 'مهمة واحدة لم تعد موجودة',
    );
    return '$_temp0';
  }

  @override
  String get ritualSelectAll => 'تحديد الكل';

  @override
  String get ritualMorningTitle => 'طقس الصباح';

  @override
  String get ritualMorningSubtitle => 'حدّد نيتك. اصنع زخمًا.';

  @override
  String get ritualMorningExplainer =>
      'خطة قصيرة لليوم في أربع خطوات: انظر إلى الأمس، واختر الأشياء الثلاثة الأهم، وحدّد نيتك، وابدأ. تُحفظ إجاباتك أثناء الكتابة، فيمكنك المغادرة والعودة.';

  @override
  String get ritualMorningFinish => 'ابدأ يومي';

  @override
  String get ritualMorningStep1 => 'أمس';

  @override
  String get ritualMorningStep1Hint => 'ما أُنجز وما تُرك.';

  @override
  String get ritualMorningStep2 => 'الثلاثة الأهم';

  @override
  String get ritualMorningStep2Hint => 'ما الأهم اليوم؟';

  @override
  String get ritualMorningStep3 => 'النية';

  @override
  String get ritualMorningStep3Hint => 'كيف تريد أن تظهر اليوم؟';

  @override
  String get ritualMorningStep4 => 'البدء';

  @override
  String get ritualMorningStep4Hint => 'راجعها وابدأ اليوم.';

  @override
  String get ritualYesterdayEmpty =>
      'لم تكتمل أي مهمة أمس ولم تُترك أي مهمة مفتوحة.';

  @override
  String ritualYesterdayDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'اكتملت $count مهمة',
      many: 'اكتملت $count مهمة',
      few: 'اكتملت $count مهام',
      two: 'اكتملت مهمتان',
      one: 'اكتملت مهمة واحدة',
    );
    return '$_temp0';
  }

  @override
  String ritualYesterdayOpen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تُركت $count مهمة مفتوحة',
      many: 'تُركت $count مهمة مفتوحة',
      few: 'تُركت $count مهام مفتوحة',
      two: 'تُركت مهمتان مفتوحتان',
      one: 'تُركت مهمة واحدة مفتوحة',
    );
    return '$_temp0';
  }

  @override
  String get ritualYesterdayNoteLabel => 'سطر عن الأمس';

  @override
  String get ritualYesterdayNoteHint => 'اختياري. أي شيء يستحق حمله إلى اليوم.';

  @override
  String get ritualTopEmpty => 'لم تُختر مهام بعد.';

  @override
  String get ritualTopPick => 'اختيار المهام';

  @override
  String get ritualTopNoCandidates =>
      'لا توجد مهام مفتوحة مستحقة اليوم أو قبله. اكتب ما هو الأهم بدلًا من ذلك.';

  @override
  String ritualTopRemove(String title) {
    return 'إزالة من الثلاثة الأهم: ⁨$title⁩';
  }

  @override
  String get ritualTypedTopLabel => 'ما الأهم اليوم';

  @override
  String get ritualTypedTopHint => 'اكتب حتى ثلاثة أشياء.';

  @override
  String get ritualIntentionLabel => 'نية اليوم';

  @override
  String get ritualIntentionHint => 'اليوم سأ...';

  @override
  String get ritualMorningSummaryTasks => 'الثلاثة الأهم لليوم';

  @override
  String get ritualMorningSummaryTyped => 'على القائمة أيضًا';

  @override
  String get ritualMorningSummaryIntention => 'النية';

  @override
  String get ritualMorningSummaryYesterday => 'عن الأمس';

  @override
  String get ritualEveningTitle => 'طقس المساء';

  @override
  String get ritualEveningSubtitle => 'اختم يومك بوضوح.';

  @override
  String get ritualEveningExplainer =>
      'نظرة قصيرة إلى الوراء في أربع خطوات: سمِّ ما سار جيدًا، وقرّر ما تفعله بما لم يكتمل، وتأمّل، وأنهِ. تُحفظ إجاباتك أثناء الكتابة، فيمكنك المغادرة والعودة.';

  @override
  String get ritualEveningFinish => 'إنهاء اليوم';

  @override
  String get ritualEveningStep1 => 'الإنجازات';

  @override
  String get ritualEveningStep1Hint => 'ما الذي سار جيدًا اليوم؟';

  @override
  String get ritualEveningStep2 => 'غير المكتمل';

  @override
  String get ritualEveningStep2Hint => 'كن صادقًا وقرّر ما سيحدث بعد ذلك.';

  @override
  String get ritualEveningStep3 => 'التأمل';

  @override
  String get ritualEveningStep3Hint => 'ماذا تعلمت اليوم؟';

  @override
  String get ritualEveningStep4 => 'تم';

  @override
  String get ritualEveningStep4Hint => 'راجعها وأغلق اليوم.';

  @override
  String get ritualWinsEmpty => 'لم تكتمل أي مهمة اليوم.';

  @override
  String ritualWinsDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'اكتملت $count مهمة اليوم',
      many: 'اكتملت $count مهمة اليوم',
      few: 'اكتملت $count مهام اليوم',
      two: 'اكتملت مهمتان اليوم',
      one: 'اكتملت مهمة واحدة اليوم',
    );
    return '$_temp0';
  }

  @override
  String get ritualWinsLabel => 'إنجازاتك الخاصة';

  @override
  String get ritualWinsHint =>
      'اختياري. أي شيء سار جيدًا، سواء كان مهمة أم لا.';

  @override
  String get ritualUnfinishedEmpty => 'لا شيء مفتوح لليوم.';

  @override
  String ritualMoveAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'نقل $count مهمة إلى الغد',
      many: 'نقل $count مهمة إلى الغد',
      few: 'نقل $count مهام إلى الغد',
      two: 'نقل مهمتين إلى الغد',
      one: 'نقل مهمة واحدة إلى الغد',
      zero: 'نقل إلى الغد',
    );
    return '$_temp0';
  }

  @override
  String get ritualMoveDisabled => 'اختر مهمة واحدة على الأقل أولًا.';

  @override
  String ritualMovedToast(int count, DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'نُقلت $count مهمة إلى $dateString.',
      many: 'نُقلت $count مهمة إلى $dateString.',
      few: 'نُقلت $count مهام إلى $dateString.',
      two: 'نُقلت مهمتان إلى $dateString.',
      one: 'نُقلت مهمة واحدة إلى $dateString.',
    );
    return '$_temp0';
  }

  @override
  String ritualMovedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'نُقلت $count مهمة إلى الغد',
      many: 'نُقلت $count مهمة إلى الغد',
      few: 'نُقلت $count مهام إلى الغد',
      two: 'نُقلت مهمتان إلى الغد',
      one: 'نُقلت مهمة واحدة إلى الغد',
    );
    return '$_temp0';
  }

  @override
  String get ritualLeftOverLabel => 'أي شيء آخر متبقٍّ';

  @override
  String get ritualLeftOverHint => 'اختياري. ملاحظة للغد.';

  @override
  String get ritualReflectionLabel => 'تأمل في اليوم';

  @override
  String get ritualReflectionHint => 'اكتب قدر ما تشاء.';

  @override
  String get ritualEveningSummaryMoved => 'نُقل إلى الغد';

  @override
  String get ritualEveningSummaryWins => 'الإنجازات';

  @override
  String get ritualEveningSummaryLeftOver => 'المتبقي';

  @override
  String get ritualEveningSummaryReflection => 'التأمل';

  @override
  String get ritualWeeklyTitle => 'الطقس الأسبوعي';

  @override
  String get ritualWeeklySubtitle => 'ابتعد قليلًا لترى الصورة. أعد الاصطفاف.';

  @override
  String get ritualWeeklyExplainer =>
      'المراجعة الأسبوعية في خمس خطوات: انظر كيف سار الأسبوع، وعالج ما تأخّر، وتأمّل، واختر أولويات الأسبوع القادم، وأنهِ. هي المراجعة نفسها في شاشة المراجعة الأسبوعية، فيمكنك متابعتها هناك.';

  @override
  String get ritualWeeklyFinish => 'إنهاء المراجعة';

  @override
  String get ritualWeeklyStep1 => 'الملخص';

  @override
  String get ritualWeeklyStep1Hint => 'كيف سار الأسبوع.';

  @override
  String get ritualWeeklyStep2 => 'المتأخرات';

  @override
  String get ritualWeeklyStep2Hint => 'ما تأخّر، وما يُرحَّل.';

  @override
  String get ritualWeeklyStep3 => 'التأمل';

  @override
  String get ritualWeeklyStep3Hint => 'ما فعلته وما تعلمته.';

  @override
  String get ritualWeeklyStep4 => 'الأولويات';

  @override
  String get ritualWeeklyStep4Hint => 'الأهم في الأسبوع القادم، وأهدافك.';

  @override
  String get ritualWeeklyStep5 => 'تم';

  @override
  String get ritualWeeklyStep5Hint => 'راجعها وأكمل المراجعة.';

  @override
  String get ritualWeeklyDoneBody => 'اكتملت مراجعة هذا الأسبوع.';

  @override
  String get ritualWeeklyCarried => 'المُرحَّل';

  @override
  String ritualWeeklyCarriedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'رُحّلت $count مهمة إلى الأسبوع القادم',
      many: 'رُحّلت $count مهمة إلى الأسبوع القادم',
      few: 'رُحّلت $count مهام إلى الأسبوع القادم',
      two: 'رُحّلت مهمتان إلى الأسبوع القادم',
      one: 'رُحّلت مهمة واحدة إلى الأسبوع القادم',
    );
    return '$_temp0';
  }

  @override
  String get ritualTodayTitle => 'الطقوس';

  @override
  String get ritualTodayMorning => 'بدء طقس الصباح';

  @override
  String get ritualTodayMorningResume => 'متابعة طقس الصباح';

  @override
  String get ritualTodayMorningDone => 'تم طقس الصباح';

  @override
  String get ritualTodayEvening => 'بدء طقس المساء';

  @override
  String get ritualTodayEveningResume => 'متابعة طقس المساء';

  @override
  String get ritualTodayEveningDone => 'تم طقس المساء';

  @override
  String get ritualTodayWeekly => 'المراجعة الأسبوعية';

  @override
  String get ritualTodayWeeklyResume => 'متابعة المراجعة الأسبوعية';

  @override
  String get ritualTodayWeeklyDone => 'تمت المراجعة الأسبوعية';

  @override
  String get fgsChannelName => 'جلسة التركيز';

  @override
  String get fgsChannelDescription =>
      'يعرض مؤقت التركيز الجاري بينما يعمل TaskFlow في الخلفية.';

  @override
  String get fgsBodyFree => 'جلسة حرة';

  @override
  String fgsTitlePaused(String phase) {
    return '⁨$phase⁩، متوقفة مؤقتًا';
  }

  @override
  String fgsBodyPaused(String time) {
    return 'بقي ⁨$time⁩';
  }

  @override
  String get fgsEnd => 'إنهاء الجلسة';

  @override
  String get notesTitle => 'الملاحظات';

  @override
  String get notesNew => 'ملاحظة جديدة';

  @override
  String get notesReadingLink => 'قائمة القراءة';

  @override
  String notesCountTotal(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ملاحظة',
      many: '$count ملاحظة',
      few: '$count ملاحظات',
      two: 'ملاحظتان',
      one: 'ملاحظة واحدة',
    );
    return '$_temp0';
  }

  @override
  String get notesRetry => 'حاول مرة أخرى';

  @override
  String get notesUntitled => 'ملاحظة بلا عنوان';

  @override
  String get notesNoExcerpt => 'لا نص بعد';

  @override
  String get notesSearchHint => 'ابحث في الملاحظات';

  @override
  String get notesSearchLabel => 'ابحث في الملاحظات بالعنوان والنص';

  @override
  String get notesSearchClear => 'مسح البحث';

  @override
  String get notesTagFilterLabel => 'التصفية حسب الوسم';

  @override
  String get notesTagAll => 'كل الوسوم';

  @override
  String get notesSortLabel => 'ترتيب الملاحظات';

  @override
  String get notesSortUpdated => 'آخر تعديل';

  @override
  String get notesSortCreated => 'تاريخ الإنشاء';

  @override
  String get notesSortTitle => 'العنوان';

  @override
  String get notesLayoutGrid => 'عرض كبطاقات';

  @override
  String get notesLayoutList => 'عرض كقائمة';

  @override
  String get notesPlaceAll => 'كل الملاحظات';

  @override
  String get notesPlacePinned => 'المثبّتة';

  @override
  String get notesPlaceUnfiled => 'بلا مجلد';

  @override
  String get notesFoldersTitle => 'المجلدات';

  @override
  String get notesFoldersResize => 'تغيير حجم لوحة المجلدات';

  @override
  String get notesFoldersEmpty =>
      'لا توجد مجلدات بعد. تبقى الملاحظات في المستوى الأعلى حتى تنشئ مجلدًا.';

  @override
  String get notesFoldersLoadError => 'تعذّر تحميل المجلدات.';

  @override
  String get notesFolderNew => 'مجلد جديد';

  @override
  String get notesFolderNewSub => 'مجلد فرعي جديد';

  @override
  String get notesFolderRename => 'إعادة التسمية أو تغيير اللون';

  @override
  String get notesFolderMove => 'نقل المجلد';

  @override
  String get notesFolderMoveUp => 'نقل لأعلى';

  @override
  String get notesFolderMoveDown => 'نقل لأسفل';

  @override
  String get notesFolderDelete => 'حذف المجلد';

  @override
  String get notesFolderTopLevel => 'المستوى الأعلى';

  @override
  String get notesFolderCollapseAll => 'طيّ كل المجلدات';

  @override
  String get notesFolderExpandAll => 'توسيع كل المجلدات';

  @override
  String notesFolderExpand(String name) {
    return 'توسيع ⁨$name⁩';
  }

  @override
  String notesFolderCollapse(String name) {
    return 'طيّ ⁨$name⁩';
  }

  @override
  String notesFolderMenuLabel(String name) {
    return 'إجراءات المجلد ⁨$name⁩';
  }

  @override
  String notesFolderCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ملاحظة',
      many: '$count ملاحظة',
      few: '$count ملاحظات',
      two: 'ملاحظتان',
      one: 'ملاحظة واحدة',
    );
    return '$_temp0';
  }

  @override
  String get notesFolderCycle =>
      'لا يمكن وضع مجلد داخل نفسه أو داخل أحد مجلداته الفرعية.';

  @override
  String get notesFolderFormTitleNew => 'مجلد جديد';

  @override
  String get notesFolderFormTitleEdit => 'تعديل المجلد';

  @override
  String notesFolderFormInside(String name) {
    return 'داخل ⁨$name⁩';
  }

  @override
  String get notesFolderNameField => 'اسم المجلد';

  @override
  String get notesFolderNameRequired => 'أعطِ المجلد اسمًا.';

  @override
  String notesFolderNameTooLong(int max) {
    return 'اجعل الاسم $max حرفًا أو أقل.';
  }

  @override
  String get notesFolderColourField => 'اللون';

  @override
  String get notesFolderCreate => 'إنشاء المجلد';

  @override
  String get notesFormCancel => 'إلغاء';

  @override
  String get notesFormSave => 'حفظ';

  @override
  String notesFolderDeleteTitle(String name) {
    return 'حذف المجلد ⁨$name⁩؟';
  }

  @override
  String get notesFolderDeleteBody =>
      'يُحذف المجلد فقط. تنتقل ملاحظاته إلى المستوى الأعلى وترتفع مجلداته الفرعية مستوى واحدًا. لا تُحذف أي ملاحظة.';

  @override
  String get notesFolderDeleteNotesMoved => 'ملاحظات نُقلت إلى المستوى الأعلى';

  @override
  String get notesFolderDeleteFoldersMoved =>
      'مجلدات فرعية ارتفعت مستوى واحدًا';

  @override
  String get notesFolderDeleteConfirm => 'حذف المجلد';

  @override
  String get notesFolderDeleteKeep => 'الإبقاء على المجلد';

  @override
  String notesFolderDeletedToast(String name) {
    return 'تم حذف المجلد ⁨$name⁩. ملاحظاته في المستوى الأعلى.';
  }

  @override
  String get notesPickerSearch => 'ابحث في المجلدات';

  @override
  String get notesPickerSearchLabel => 'ابحث في المجلدات بالاسم';

  @override
  String get notesPickerNoResults => 'لا يوجد مجلد بهذا الاسم.';

  @override
  String get notesPickerEmpty => 'لا توجد مجلدات بعد.';

  @override
  String get notesPickerDone => 'تم';

  @override
  String notesRowEdited(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'عُدّلت $dateString';
  }

  @override
  String notesRowWords(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count كلمة',
      many: '$count كلمة',
      few: '$count كلمات',
      two: 'كلمتان',
      one: 'كلمة واحدة',
    );
    return '$_temp0';
  }

  @override
  String notesRowLinkedTasks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مهمة مرتبطة',
      many: '$count مهمة مرتبطة',
      few: '$count مهام مرتبطة',
      two: 'مهمتان مرتبطتان',
      one: 'مهمة مرتبطة واحدة',
    );
    return '$_temp0';
  }

  @override
  String notesRowMoreTags(int count) {
    return '+$count';
  }

  @override
  String get notesPinnedMark => 'مثبّتة';

  @override
  String notesMenuLabel(String name) {
    return 'إجراءات ⁨$name⁩';
  }

  @override
  String get notesActionOpen => 'فتح';

  @override
  String get notesActionPin => 'تثبيت';

  @override
  String get notesActionUnpin => 'إلغاء التثبيت';

  @override
  String get notesActionDuplicate => 'تكرار';

  @override
  String get notesActionMove => 'نقل إلى مجلد';

  @override
  String get notesActionDelete => 'حذف';

  @override
  String notesDuplicateTitle(String title) {
    return '⁨$title⁩ (نسخة)';
  }

  @override
  String notesMovedToast(String folder) {
    return 'نُقلت إلى ⁨$folder⁩.';
  }

  @override
  String notesDeleteTitle(String title) {
    return 'حذف ⁨$title⁩؟';
  }

  @override
  String get notesDeleteBody =>
      'تغادر الملاحظة ملاحظاتك مع نسخها المحفوظة ووسومها وروابط مهامها. يمكنك التراجع عن ذلك فور الحذف.';

  @override
  String get notesDeleteVersions => 'النسخ المحفوظة';

  @override
  String get notesDeleteConfirm => 'حذف الملاحظة';

  @override
  String get notesDeleteKeep => 'الإبقاء على الملاحظة';

  @override
  String get notesDeletedToast => 'تم حذف الملاحظة.';

  @override
  String get notesEmptyTitle => 'لا ملاحظات بعد';

  @override
  String get notesEmptyBody =>
      'تحتفظ الملاحظات بالكتابة الأطول: ملاحظات الاجتماعات والخطط والأشياء الجديرة بالتذكر. وتحتفظ كل ملاحظة بسجلها المحفوظ الخاص.';

  @override
  String get notesEmptyAction => 'اكتب ملاحظتك الأولى';

  @override
  String get notesEmptyPlaceTitle => 'لا شيء هنا بعد';

  @override
  String get notesEmptyPlaceBody =>
      'لديك ملاحظات، لكن ليست أي منها في هذا المكان. انقل ملاحظة إلى هنا من قائمتها، أو ابدأ ملاحظة جديدة.';

  @override
  String get notesEmptyPlaceAction => 'ملاحظة جديدة هنا';

  @override
  String get notesEmptyPinnedTitle => 'لا ملاحظات مثبّتة';

  @override
  String get notesEmptyPinnedBody =>
      'ثبّت ملاحظة من قائمتها لإبقائها في أعلى القائمة.';

  @override
  String get notesNoResultsTitle => 'لا ملاحظات مطابقة';

  @override
  String notesNoResultsQuery(String query) {
    return 'لا شيء يطابق ⁨$query⁩ هنا.';
  }

  @override
  String get notesNoResultsTag => 'لا توجد ملاحظة هنا بهذا الوسم.';

  @override
  String notesNoResultsTotal(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ملاحظة مخفية بسبب عوامل التصفية',
      many: '$count ملاحظة مخفية بسبب عوامل التصفية',
      few: '$count ملاحظات مخفية بسبب عوامل التصفية',
      two: 'ملاحظتان مخفيتان بسبب عوامل التصفية',
      one: 'ملاحظة واحدة مخفية بسبب عوامل التصفية',
    );
    return '$_temp0';
  }

  @override
  String get notesClearFilters => 'مسح البحث والوسم';

  @override
  String get notesLoadErrorTitle => 'تعذّر تحميل الملاحظات';

  @override
  String get notesLoadError => 'لم تُحمَّل ملاحظاتك. لم يضع شيء.';

  @override
  String get notesPaneEmpty => 'اختر ملاحظة لقراءتها هنا.';

  @override
  String get notesPaneGone => 'هذه الملاحظة لم تعد موجودة.';

  @override
  String get neditTitleLabel => 'عنوان الملاحظة';

  @override
  String get neditTitleHint => 'العنوان';

  @override
  String get neditBodyLabel => 'نص الملاحظة';

  @override
  String get neditBodyHint => 'ابدأ الكتابة';

  @override
  String get neditLoadErrorTitle => 'تعذّر فتح هذه الملاحظة';

  @override
  String get neditLoadError => 'لم تُحمَّل هذه الملاحظة. لم يتغير شيء.';

  @override
  String get neditChipSaving => 'جارٍ الحفظ';

  @override
  String get neditChipDirty => 'تغييرات غير محفوظة';

  @override
  String get neditChipSaved => 'تم الحفظ';

  @override
  String neditChipSavedAt(DateTime time) {
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return 'تم الحفظ $timeString';
  }

  @override
  String get neditChipFailed => 'لم يُحفظ. حاول مرة أخرى';

  @override
  String get neditSaveFailed =>
      'تعذّر حفظ آخر تغييراتك. نصك ما زال هنا ولم يضع شيء.';

  @override
  String get neditSaveRejected =>
      'لم يعد ممكنًا حفظ هذه الملاحظة. نصك ما زال هنا؛ انسخه قبل أن تغادر.';

  @override
  String get neditRetry => 'حاول مرة أخرى';

  @override
  String get neditDeletedElsewhere =>
      'حُذفت هذه الملاحظة على جهاز آخر. نصك ما زال هنا.';

  @override
  String get neditConflict =>
      'غيّر جهاز آخر هذه الملاحظة في الوقت نفسه. حُفظ نصه جانبًا ويمكن استعادته.';

  @override
  String get neditConflictOpen => 'عرض النسخ المحفوظة';

  @override
  String get neditLeaveTitle => 'هذه الملاحظة غير محفوظة';

  @override
  String get neditLeaveMessage =>
      'تعذّر حفظ آخر التغييرات. إذا غادرت الآن فستُفقد، أو حاول الحفظ مرة أخرى.';

  @override
  String get neditLeaveDiscard => 'المغادرة دون حفظ';

  @override
  String get neditToolbar => 'التنسيق';

  @override
  String get neditBold => 'غامق';

  @override
  String get neditItalic => 'مائل';

  @override
  String get neditHeading1 => 'عنوان كبير';

  @override
  String get neditHeading2 => 'عنوان صغير';

  @override
  String get neditBullets => 'قائمة نقطية';

  @override
  String get neditNumbers => 'قائمة مرقّمة';

  @override
  String get neditChecklist => 'قائمة تحقق';

  @override
  String get neditQuote => 'اقتباس';

  @override
  String get neditCode => 'كتلة برمجية';

  @override
  String get neditDivider => 'فاصل';

  @override
  String get neditLink => 'رابط';

  @override
  String get neditInsertNote => 'ربط ملاحظة';

  @override
  String get neditInsertTask => 'ربط مهمة';

  @override
  String get neditUndo => 'تراجع عن الكتابة';

  @override
  String get neditRedo => 'إعادة الكتابة';

  @override
  String get neditLinkTitle => 'إضافة رابط';

  @override
  String get neditLinkField => 'عنوان الويب';

  @override
  String get neditLinkApply => 'تطبيق الرابط';

  @override
  String get neditLinkRemove => 'إزالة الرابط';

  @override
  String get neditPickerTitleNote => 'ربط ملاحظة';

  @override
  String get neditPickerTitleTask => 'ربط مهمة';

  @override
  String get neditPickerSearch => 'ابحث بالعنوان';

  @override
  String get neditPickerNone => 'لم يُعثر على شيء.';

  @override
  String get neditPickerTypeTask => 'اكتب للعثور على مهمة.';

  @override
  String get neditPickerError => 'تعذّر تحميل القائمة. حاول مرة أخرى بعد قليل.';

  @override
  String neditCardNote(String title) {
    return 'ملاحظة: ⁨$title⁩';
  }

  @override
  String neditCardTask(String title) {
    return 'مهمة: ⁨$title⁩';
  }

  @override
  String get neditCardMissingNote => 'ملاحظة لم تعد موجودة';

  @override
  String get neditCardMissingTask => 'مهمة لم تعد موجودة';

  @override
  String get neditAddTag => 'إضافة وسم';

  @override
  String neditRemoveTag(String name) {
    return 'إزالة الوسم ⁨$name⁩';
  }

  @override
  String get neditMenu => 'إجراءات الملاحظة';

  @override
  String get neditSaveVersion => 'حفظ نسخة الآن';

  @override
  String get neditVersionSaved => 'تم حفظ النسخة.';

  @override
  String get neditHistory => 'سجل النسخ';

  @override
  String get neditRelatedTitle => 'ذات صلة';

  @override
  String get neditRelatedResize => 'تغيير حجم لوحة العناصر ذات الصلة';

  @override
  String get neditRelatedErrorTitle => 'تعذّر تحميل العناصر ذات الصلة';

  @override
  String get neditRelatedError => 'لم يُحمَّل ما ترتبط به هذه الملاحظة.';

  @override
  String get neditRelatedEmpty =>
      'لا شيء مرتبط بهذه الملاحظة بعد. اربط ملاحظة أو مهمة من شريط الأدوات.';

  @override
  String get neditBacklinks => 'مذكورة في';

  @override
  String get neditOutgoing => 'ترتبط بـ';

  @override
  String get neditLinkedTasks => 'المهام المرتبطة';

  @override
  String get neditBack => 'الرجوع إلى الملاحظات';

  @override
  String get nverTitle => 'سجل النسخ';

  @override
  String get nverResize => 'تغيير حجم لوحة سجل النسخ';

  @override
  String get nverErrorTitle => 'تعذّر تحميل النسخ';

  @override
  String get nverError => 'لم تُحمَّل النسخ المحفوظة. لم يتغير شيء.';

  @override
  String get nverEmptyTitle => 'لا نسخ محفوظة بعد';

  @override
  String get nverEmptyBody =>
      'تُحفظ نسخة أثناء الكتابة، وعند طلبك لها، وقبل الاستعادة.';

  @override
  String nverWhen(DateTime date, DateTime time) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return '$dateString، $timeString';
  }

  @override
  String get nverReasonAutosave => 'حُفظت أثناء الكتابة';

  @override
  String get nverReasonManual => 'حفظتها أنت';

  @override
  String get nverReasonPreRestore => 'حُفظت قبل استعادة';

  @override
  String get nverReasonConflict => 'من جهاز آخر';

  @override
  String get nverReasonPending => 'من جهاز آخر، لم تُحفظ بعد';

  @override
  String get nverRestoreTitle => 'استعادة هذه النسخة؟';

  @override
  String get nverRestoreBody =>
      'تعود الملاحظة إلى هذا النص. وما تقوله الآن يُحفظ كنسخة أولًا، لتتمكن من العودة إليه.';

  @override
  String get nverRestoreConfirm => 'استعادة النسخة';

  @override
  String get nverRestoreKeep => 'إلغاء';

  @override
  String get nverRestoredToast => 'تمت استعادة النسخة. النص السابق في السجل.';

  @override
  String get nverKeepAsVersion => 'الاحتفاظ كنسخة';

  @override
  String get nverRestore => 'استعادة';

  @override
  String get nverDelete => 'حذف النسخة';

  @override
  String get nverDeletedToast => 'تم حذف النسخة.';

  @override
  String get nverBack => 'الرجوع إلى القائمة';

  @override
  String get nverCompareWith => 'المقارنة مع';

  @override
  String get nverVsCurrent => 'الملاحظة الحالية';

  @override
  String get nverChanges => 'التغييرات';

  @override
  String get nverNoBase => 'لا يوجد ما تُقارن به.';

  @override
  String get nverSame => 'لا فرق.';

  @override
  String get nverText => 'نص هذه النسخة';

  @override
  String get nverAdded => 'أُضيف';

  @override
  String get nverRemoved => 'أُزيل';

  @override
  String get readingTitle => 'قائمة القراءة';

  @override
  String get readingNew => 'إضافة عنصر';

  @override
  String get readingQueueUnavailable => 'تعذّرت قراءة الإجماليات.';

  @override
  String readingQueueOpen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count عنصر للقراءة',
      many: '$count عنصرًا للقراءة',
      few: '$count عناصر للقراءة',
      two: 'عنصران للقراءة',
      one: 'عنصر واحد للقراءة',
      zero: 'لا شيء متبقٍّ للقراءة',
    );
    return '$_temp0';
  }

  @override
  String readingQueueTime(String time) {
    return 'نحو ⁨$time⁩';
  }

  @override
  String readingQueueUnestimated(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count بلا تقدير',
      many: '$count بلا تقدير',
      few: '$count بلا تقدير',
      two: 'اثنان بلا تقدير',
      one: 'واحد بلا تقدير',
    );
    return '$_temp0';
  }

  @override
  String readingMinutes(int count) {
    return '$count د';
  }

  @override
  String readingHours(int count) {
    return '$count س';
  }

  @override
  String readingHoursMinutes(int hours, int minutes) {
    return '$hours س $minutes د';
  }

  @override
  String get readingStatusToRead => 'للقراءة';

  @override
  String get readingStatusReading => 'قيد القراءة';

  @override
  String get readingStatusRead => 'مقروء';

  @override
  String get readingStatusAbandoned => 'متروك';

  @override
  String get readingFilterAll => 'كل العناصر';

  @override
  String readingFilterStatus(String status, int count) {
    return '⁨$status⁩ $count';
  }

  @override
  String get readingFilterPriority => 'التصفية حسب الأولوية';

  @override
  String get readingPriorityAny => 'أي أولوية';

  @override
  String get readingFilterTag => 'التصفية حسب الوسم';

  @override
  String get readingSortLabel => 'ترتيب العناصر';

  @override
  String get readingSortAdded => 'تاريخ الإضافة';

  @override
  String get readingSortTitle => 'العنوان';

  @override
  String get readingSortPriority => 'الأولوية';

  @override
  String get readingSortEstimate => 'وقت القراءة';

  @override
  String readingRated(int stars) {
    return 'التقييم $stars من 5';
  }

  @override
  String readingOpenLink(String title) {
    return 'فتح رابط ⁨$title⁩';
  }

  @override
  String readingMenuLabel(String title) {
    return 'إجراءات ⁨$title⁩';
  }

  @override
  String get readingSwipeRead => 'تحديد كمقروء';

  @override
  String get readingSwipeDrop => 'ترك';

  @override
  String get readingActionEdit => 'تعديل';

  @override
  String get readingActionRead => 'تحديد كمقروء';

  @override
  String readingActionMoveTo(String status) {
    return 'نقل إلى ⁨$status⁩';
  }

  @override
  String get readingActionConvert => 'تحويل إلى مهمة';

  @override
  String get readingActionOpenTask => 'فتح المهمة';

  @override
  String get readingActionDelete => 'حذف';

  @override
  String readingMovedToast(String status) {
    return 'نُقل إلى ⁨$status⁩.';
  }

  @override
  String readingConvertedToast(String title) {
    return 'أُنشئت مهمة من ⁨$title⁩.';
  }

  @override
  String get readingConvertedAlready => 'لهذا العنصر مهمة بالفعل.';

  @override
  String get readingOpenTask => 'فتح المهمة';

  @override
  String get readingDeletedToast => 'تم حذف العنصر.';

  @override
  String get readingLinkFailed => 'تعذّر فتح الرابط.';

  @override
  String readingRateTitle(String title) {
    return 'أنهيت ⁨$title⁩';
  }

  @override
  String get readingRateBody => 'أضف تقييمًا إن شئت. يمكنك تخطيه.';

  @override
  String get readingRateLabel => 'التقييم';

  @override
  String get readingRateNone => 'بلا تقييم';

  @override
  String readingRateStars(int stars) {
    return '$stars';
  }

  @override
  String get readingRateSave => 'تحديد كمقروء';

  @override
  String get readingFormTitleNew => 'إضافة عنصر';

  @override
  String get readingFormTitleEdit => 'تعديل العنصر';

  @override
  String get readingFormTitle => 'العنوان';

  @override
  String get readingFormTitleRequired => 'أعطِ العنصر عنوانًا.';

  @override
  String readingFormTitleTooLong(int max) {
    return 'اجعل العنوان $max حرفًا أو أقل.';
  }

  @override
  String get readingFormUrl => 'الرابط';

  @override
  String get readingFormOptional => 'اختياري';

  @override
  String get readingFormEstimate => 'دقائق القراءة';

  @override
  String get readingFormEstimateInvalid =>
      'أدخل عددًا صحيحًا من الدقائق، أو اتركه فارغًا.';

  @override
  String get readingFormPriority => 'الأولوية';

  @override
  String get readingFormPriorityNone => 'بلا أولوية';

  @override
  String get readingFormNotes => 'الملاحظات';

  @override
  String get readingFormAdd => 'إضافة عنصر';

  @override
  String get readingUrlMissingScheme =>
      'ليس أمام هذا الرابط https://. يُحفظ كما كُتب.';

  @override
  String get readingUrlUnsupported =>
      'لا يمكن فتح هذا النوع من الروابط من هنا. يُحفظ كما كُتب.';

  @override
  String get readingUrlInvalid => 'لا يبدو هذا عنوان ويب. يُحفظ كما كُتب.';

  @override
  String get readingUrlFix => 'إضافة https://';

  @override
  String get readingEmptyTitle => 'لا شيء للقراءة بعد';

  @override
  String get readingEmptyBody =>
      'احتفظ بالمقالات والروابط والكتب هنا، ثم اختر ما تقرأه تاليًا.';

  @override
  String get readingEmptyAction => 'أضف عنصرك الأول';

  @override
  String get readingNoResultsTitle => 'لا عناصر مطابقة';

  @override
  String get readingNoResultsBody =>
      'لا عنصر يناسب عوامل التصفية التي اخترتها.';

  @override
  String readingNoResultsTotal(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count عنصر مخفي بسبب عوامل التصفية',
      many: '$count عنصرًا مخفيًا بسبب عوامل التصفية',
      few: '$count عناصر مخفية بسبب عوامل التصفية',
      two: 'عنصران مخفيان بسبب عوامل التصفية',
      one: 'عنصر واحد مخفي بسبب عوامل التصفية',
    );
    return '$_temp0';
  }

  @override
  String get readingClearFilters => 'مسح عوامل التصفية';

  @override
  String get readingLoadErrorTitle => 'تعذّر تحميل قائمة القراءة';

  @override
  String get readingLoadError => 'لم تُحمَّل قائمة قراءتك. لم يضع شيء.';

  @override
  String get templatesTitle => 'القوالب';

  @override
  String get templatesNewTask => 'قالب مهمة جديد';

  @override
  String get templatesNewProject => 'قالب مشروع جديد';

  @override
  String get templatesKindLabel => 'نوع القالب';

  @override
  String get templatesKindTask => 'قوالب المهام';

  @override
  String get templatesKindProject => 'قوالب المشاريع';

  @override
  String get templatesBuiltIn => 'مدمجة';

  @override
  String get templatesCustom => 'قوالبك';

  @override
  String get templatesBuiltInErrorTitle => 'تعذّر إعداد القوالب المدمجة';

  @override
  String get templatesBuiltInError => 'قوالبك الخاصة لم تتأثر.';

  @override
  String get templatesLoadErrorTitle => 'تعذّر تحميل القوالب';

  @override
  String get templatesLoadError => 'لم تُحمَّل قوالبك. لم يضع شيء.';

  @override
  String get templatesCustomEmptyTask =>
      'لم تنشئ قالب مهمة بعد. انسخ قالبًا مدمجًا، أو ابدأ قالبًا جديدًا.';

  @override
  String get templatesCustomEmptyProject =>
      'لم تنشئ قالب مشروع بعد. انسخ قالبًا مدمجًا، أو ابدأ قالبًا جديدًا.';

  @override
  String templatesCountTask(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مهمة',
      many: '$count مهمة',
      few: '$count مهام',
      two: 'مهمتان',
      one: 'مهمة واحدة',
    );
    return '$_temp0';
  }

  @override
  String templatesCountProject(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count معلم ومهمة',
      many: '$count معلمًا ومهمة',
      few: '$count معالم ومهام',
      two: 'معلمان أو مهمتان',
      one: 'معلم أو مهمة واحدة',
    );
    return '$_temp0';
  }

  @override
  String templatesMenuLabel(String name) {
    return 'إجراءات ⁨$name⁩';
  }

  @override
  String get templatesUse => 'استخدام القالب';

  @override
  String get templatesDuplicate => 'إنشاء نسخة';

  @override
  String get templatesEdit => 'تعديل';

  @override
  String get templatesDelete => 'حذف';

  @override
  String get templatesShowItems => 'إظهار ما ينشئه';

  @override
  String get templatesHideItems => 'إخفاء القائمة';

  @override
  String get templatesItemsError => 'تعذّرت قراءة العناصر.';

  @override
  String get templatesMilestoneMark => 'معلم';

  @override
  String templatesDayOffset(int day) {
    String _temp0 = intl.Intl.pluralLogic(
      day,
      locale: localeName,
      other: 'بعد $day يوم',
      many: 'بعد $day يومًا',
      few: 'بعد $day أيام',
      two: 'بعد يومين',
      one: 'بعد يوم',
      zero: 'في تاريخ البدء',
    );
    return '$_temp0';
  }

  @override
  String get templatesOptional => 'اختياري';

  @override
  String templatesCopyName(String name) {
    return '⁨$name⁩ (نسخة)';
  }

  @override
  String templatesDeleteTitle(String name) {
    return 'حذف ⁨$name⁩؟';
  }

  @override
  String get templatesDeleteBody =>
      'يُزال القالب. تبقى المهام والمشاريع التي أُنشئت منه كما هي. يمكنك التراجع عن ذلك فور الحذف.';

  @override
  String get templatesDeleteConfirm => 'حذف القالب';

  @override
  String get templatesDeleteKeep => 'الإبقاء على القالب';

  @override
  String get templatesDeletedToast => 'تم حذف القالب.';

  @override
  String templatesAppliedTasks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'أُنشئت $count مهمة.',
      many: 'أُنشئت $count مهمة.',
      few: 'أُنشئت $count مهام.',
      two: 'أُنشئت مهمتان.',
      one: 'أُنشئت مهمة واحدة.',
    );
    return '$_temp0';
  }

  @override
  String templatesAppliedProject(int milestones, int tasks) {
    String _temp0 = intl.Intl.pluralLogic(
      milestones,
      locale: localeName,
      other: '$milestones معلم',
      many: '$milestones معلمًا',
      few: '$milestones معالم',
      two: 'معلمين',
      one: 'معلم واحد',
    );
    String _temp1 = intl.Intl.pluralLogic(
      tasks,
      locale: localeName,
      other: '$tasks مهمة',
      many: '$tasks مهمة',
      few: '$tasks مهام',
      two: 'مهمتين',
      one: 'مهمة واحدة',
    );
    return 'أُنشئ المشروع مع $_temp0 و$_temp1.';
  }

  @override
  String get templatesOpenProject => 'فتح المشروع';

  @override
  String templatesApplyTitle(String name) {
    return 'استخدام ⁨$name⁩';
  }

  @override
  String get templatesApplyBusy => 'جارٍ الإنشاء';

  @override
  String get templatesApplyFailed =>
      'لم يُطبَّق القالب، لذا لم يُضف شيء. حاول مرة أخرى.';

  @override
  String get templatesApplyProjectName => 'اسم المشروع';

  @override
  String get templatesApplyNameRequired => 'أعطِ المشروع اسمًا.';

  @override
  String get templatesApplyStart => 'تاريخ البدء';

  @override
  String get templatesApplyProject => 'إضافة المهام إلى مشروع';

  @override
  String get templatesApplyNoProject => 'بلا مشروع';

  @override
  String get templatesApplyArea => 'المجال';

  @override
  String get templatesApplyNoArea => 'بلا مجال';

  @override
  String templatesApplyPreviewTasks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ستُنشأ $count مهمة.',
      many: 'ستُنشأ $count مهمة.',
      few: 'ستُنشأ $count مهام.',
      two: 'ستُنشأ مهمتان.',
      one: 'ستُنشأ مهمة واحدة.',
    );
    return '$_temp0';
  }

  @override
  String templatesApplyPreviewProject(int milestones, int tasks) {
    String _temp0 = intl.Intl.pluralLogic(
      milestones,
      locale: localeName,
      other: '$milestones معلم',
      many: '$milestones معلمًا',
      few: '$milestones معالم',
      two: 'معلمان',
      one: 'معلم واحد',
    );
    String _temp1 = intl.Intl.pluralLogic(
      tasks,
      locale: localeName,
      other: '$tasks مهمة',
      many: '$tasks مهمة',
      few: '$tasks مهام',
      two: 'مهمتان',
      one: 'مهمة واحدة',
    );
    return 'سيُنشأ مشروع فيه $_temp0 و$_temp1.';
  }

  @override
  String templatesApplyRange(String from, String to) {
    return 'تمتد التواريخ من ⁨$from⁩ إلى ⁨$to⁩.';
  }

  @override
  String get templatesApplyConfirm => 'إنشاء';

  @override
  String get templatesEditorTitleNewTask => 'قالب مهمة جديد';

  @override
  String get templatesEditorTitleNewProject => 'قالب مشروع جديد';

  @override
  String get templatesEditorTitleEdit => 'تعديل القالب';

  @override
  String get templatesEditorName => 'الاسم';

  @override
  String get templatesEditorNameRequired => 'أعطِ القالب اسمًا.';

  @override
  String templatesEditorNameTooLong(int max) {
    return 'اجعل الاسم $max حرفًا أو أقل.';
  }

  @override
  String get templatesEditorEmoji => 'رمز تعبيري';

  @override
  String get templatesEditorDescription => 'الوصف';

  @override
  String get templatesEditorItems => 'ما ينشئه';

  @override
  String get templatesEditorNeedItem => 'أضف مهمة واحدة على الأقل.';

  @override
  String get templatesEditorItemTitleRequired => 'أعطِ هذا العنصر عنوانًا.';

  @override
  String get templatesEditorDayInvalid =>
      'يجب أن يكون اليوم عددًا صحيحًا، 0 أو أكثر.';

  @override
  String get templatesEditorEstimateInvalid =>
      'يجب أن يكون التقدير عددًا صحيحًا من الدقائق.';

  @override
  String templatesEditorItemTitle(int n) {
    return 'عنوان المهمة $n';
  }

  @override
  String templatesEditorMilestoneTitle(int n) {
    return 'اسم المعلم $n';
  }

  @override
  String get templatesEditorItemHint => 'عنوان المهمة';

  @override
  String get templatesEditorMilestoneHint => 'اسم المعلم';

  @override
  String templatesEditorDay(int n) {
    return 'أيام بعد تاريخ البدء، العنصر $n';
  }

  @override
  String get templatesEditorDayHint => 'اليوم';

  @override
  String templatesEditorPriority(int n) {
    return 'أولوية المهمة $n';
  }

  @override
  String get templatesEditorPriorityNone => 'بلا أولوية';

  @override
  String templatesEditorEstimate(int n) {
    return 'دقائق المهمة $n';
  }

  @override
  String get templatesEditorEstimateHint => 'الدقائق';

  @override
  String templatesEditorMoveUp(int n) {
    return 'نقل العنصر $n لأعلى';
  }

  @override
  String templatesEditorMoveDown(int n) {
    return 'نقل العنصر $n لأسفل';
  }

  @override
  String templatesEditorRemove(int n) {
    return 'إزالة العنصر $n';
  }

  @override
  String get templatesEditorAddTask => 'إضافة مهمة';

  @override
  String get templatesEditorAddMilestone => 'إضافة معلم';

  @override
  String get finSectionOverview => 'المالية';

  @override
  String get finSectionTransactions => 'المعاملات';

  @override
  String get finSectionAccounts => 'الحسابات';

  @override
  String get finSectionTransfers => 'التحويلات';

  @override
  String get finSectionsLabel => 'أقسام المالية';

  @override
  String get finBackToOverview => 'الرجوع إلى المالية';

  @override
  String get finLoadErrorTitle => 'تعذّر تحميل حساباتك';

  @override
  String get finLoadError => 'لم يتغير شيء. حاول مرة أخرى.';

  @override
  String get finRetry => 'حاول مرة أخرى';

  @override
  String get finBalanceUnavailable => 'الرصيد غير متاح';

  @override
  String get finOverviewEmptyTitle => 'أضف حسابك الأول';

  @override
  String get finOverviewEmptyBody =>
      'كل معاملة تنتمي إلى حساب، مثل النقد أو حساب بنكي. أضف حسابًا لتبدأ تسجيل الأموال.';

  @override
  String get finOverviewEmptyAction => 'إضافة حساب';

  @override
  String get finNetWorthTitle => 'صافي الثروة';

  @override
  String finNetWorthIn(String currency) {
    return 'بـ⁨$currency⁩';
  }

  @override
  String get finAmountEmpty => 'أدخل مبلغًا.';

  @override
  String get finAmountNotANumber =>
      'استخدم أرقامًا وفاصلة عشرية واحدة على الأكثر.';

  @override
  String finAmountTooManyDecimals(String currency, int places) {
    String _temp0 = intl.Intl.pluralLogic(
      places,
      locale: localeName,
      other: '$places خانة عشرية',
      many: '$places خانة عشرية',
      few: '$places خانات عشرية',
      two: 'خانتان عشريتان',
      one: 'خانة عشرية واحدة',
      zero: 'بلا خانات عشرية',
    );
    return '⁨$currency⁩ فيها $_temp0 على الأكثر.';
  }

  @override
  String get finAmountBadGrouping => 'الفواصل في هذا المبلغ في أماكن خاطئة.';

  @override
  String get finAmountTooLarge => 'هذا المبلغ كبير جدًا.';

  @override
  String get finAmountWrongCurrency => 'هذا المبلغ مكتوب بعملة مختلفة.';

  @override
  String get finAmountZero => 'يجب أن يكون المبلغ أكبر من صفر.';

  @override
  String get finAmountNegative => 'لا يمكن أن يكون المبلغ سالبًا.';

  @override
  String get finRuleNotFound => 'هذا السجل لم يعد موجودًا. تم تحديث القائمة.';

  @override
  String get finRuleVoided => 'أُبطل هذا السجل. استعده أولًا إن أردت تغييره.';

  @override
  String get finRuleSuperseded =>
      'صُحّح هذا السجل بعد ذلك. افتح نسخته الحالية بدلًا منه.';

  @override
  String get finRuleReversalOfReversal =>
      'لا يمكن استرداد مبلغ مُسترَد. سجّل معاملة جديدة بدلًا من ذلك.';

  @override
  String get finRuleAlreadyReversed =>
      'لهذا السجل استرداد بالفعل. لا يمكن استرداده إلا مرة واحدة.';

  @override
  String get finRuleHasLiveReversal =>
      'لهذا السجل استرداد. أبطل الاسترداد أولًا.';

  @override
  String get finRuleReversalOrphan =>
      'لا يمكن استعادة هذا الاسترداد ما دام السجل الذي يستردّه مُبطلًا أو مصحَّحًا.';

  @override
  String get finRuleUnknownAccount => 'هذا الحساب لم يعد موجودًا.';

  @override
  String get finRuleUnknownGoal => 'هدف الادخار هذا لم يعد موجودًا.';

  @override
  String get finRuleUnknownDebt => 'هذا الدين لم يعد موجودًا.';

  @override
  String get finRuleUnknownCategory => 'هذه الفئة لم تعد موجودة.';

  @override
  String get finRuleInvalid =>
      'هذا الإدخال غير صالح. تحقق من المبلغ والتاريخ والحسابات.';

  @override
  String get finRuleCurrencyMismatch =>
      'المبلغ والحساب يستخدمان عملتين مختلفتين.';

  @override
  String get finRuleNoChange =>
      'لم يتغير شيء يؤثر في المال، لذا لم يُجرَ تصحيح.';

  @override
  String get finRuleOverpayment => 'هذه الدفعة أكبر مما تبقّى للسداد.';

  @override
  String get finRuleAccountInUse =>
      'لهذا الحساب سجلات، لذا لا يمكن تغيير رصيده الافتتاحي وعملته. طابقه لتسجيل تسوية.';

  @override
  String get finRuleNotCurrent =>
      'صُحّح هذا السجل أو أُبطل. عدّل نسخته الحالية.';

  @override
  String get finRuleDeleteRestricted =>
      'ما زالت سجلات تستخدم هذا، لذا لا يمكن حذفه. أرشفه بدلًا من ذلك.';

  @override
  String get facctAdd => 'إضافة حساب';

  @override
  String get facctFormTitleNew => 'حساب جديد';

  @override
  String get facctFormTitleEdit => 'تعديل الحساب';

  @override
  String get facctFormResize => 'تغيير حجم نموذج الحساب';

  @override
  String get facctFormSave => 'حفظ';

  @override
  String get facctFormCreate => 'إضافة حساب';

  @override
  String get facctCancel => 'إلغاء';

  @override
  String get facctFieldName => 'الاسم';

  @override
  String get facctFieldKind => 'النوع';

  @override
  String get facctFieldCurrency => 'العملة';

  @override
  String get facctFieldOpening => 'الرصيد الافتتاحي';

  @override
  String get facctFieldColour => 'اللون';

  @override
  String get facctFieldOptional => 'اختياري';

  @override
  String get facctNameRequired => 'أعطِ الحساب اسمًا.';

  @override
  String get facctOpeningHelp =>
      'ما يحتويه الحساب قبل أول سجل لك. لا يمكن تغييره بعد أن تصبح للحساب سجلات.';

  @override
  String get facctOpeningLocked =>
      'مقفل: لهذا الحساب سجلات. لتغيير ما يحتويه، طابقه.';

  @override
  String get facctCurrencyLocked =>
      'لا يمكن تغيير العملة بعد أن تصبح للحساب سجلات.';

  @override
  String get facctKindCash => 'نقد';

  @override
  String get facctKindBank => 'حساب بنكي';

  @override
  String get facctKindCard => 'بطاقة';

  @override
  String get facctKindWallet => 'محفظة رقمية';

  @override
  String get facctLoadErrorTitle => 'تعذّر تحميل الحسابات';

  @override
  String get facctLoadError => 'لم يتغير شيء. حاول مرة أخرى.';

  @override
  String get facctRetry => 'حاول مرة أخرى';

  @override
  String get facctEmptyTitle => 'لا حسابات بعد';

  @override
  String get facctEmptyBody =>
      'كل ما تسجله ينتمي إلى حساب، مثل النقد أو حساب بنكي. أضف حسابًا لتبدأ.';

  @override
  String get facctEmptyAction => 'إضافة حساب';

  @override
  String facctTotalIn(String currency) {
    return 'الإجمالي بـ⁨$currency⁩';
  }

  @override
  String facctActions(String name) {
    return 'إجراءات ⁨$name⁩';
  }

  @override
  String facctKindAndCurrency(String kind, String currency) {
    return '⁨$kind⁩ · ⁨$currency⁩';
  }

  @override
  String facctOpeningLine(String amount) {
    return 'الافتتاحي ⁨$amount⁩';
  }

  @override
  String get facctNoRecords => 'لا سجلات بعد';

  @override
  String facctActivityLine(int count, DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count سجل',
      many: '$count سجلًا',
      few: '$count سجلات',
      two: 'سجلان',
      one: 'سجل واحد',
    );
    return '$_temp0، آخرها في $dateString';
  }

  @override
  String get facctViewTransactions => 'عرض المعاملات';

  @override
  String get facctArchivedTitle => 'المؤرشفة';

  @override
  String get facctMenuEdit => 'تعديل';

  @override
  String get facctMenuReconcile => 'مطابقة';

  @override
  String get facctMenuMoveUp => 'نقل لأعلى';

  @override
  String get facctMenuMoveDown => 'نقل لأسفل';

  @override
  String get facctMenuArchive => 'أرشفة';

  @override
  String get facctMenuUnarchive => 'إلغاء الأرشفة';

  @override
  String get facctMenuDelete => 'حذف';

  @override
  String facctToastArchived(String name) {
    return 'تمت أرشفة ⁨$name⁩.';
  }

  @override
  String facctToastDeleted(String name) {
    return 'تم حذف ⁨$name⁩.';
  }

  @override
  String facctToastAdjusted(String amount) {
    return 'تم تسجيل تسوية بمبلغ ⁨$amount⁩.';
  }

  @override
  String facctDeleteTitle(String name) {
    return 'حذف ⁨$name⁩؟';
  }

  @override
  String get facctDeleteBody =>
      'ليس له سجلات، لذا لا يضيع شيء. يمكنك التراجع عن ذلك فور الحذف.';

  @override
  String get facctDeleteConfirm => 'حذف الحساب';

  @override
  String facctBlockedTitle(String name) {
    return 'لـ⁨$name⁩ سجلات';
  }

  @override
  String facctBlockedBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count سجل يستخدم هذا الحساب',
      many: '$count سجلًا يستخدم هذا الحساب',
      few: '$count سجلات تستخدم هذا الحساب',
      two: 'سجلان يستخدمان هذا الحساب',
      one: 'سجل واحد يستخدم هذا الحساب',
    );
    return '$_temp0. لا يمكن حذف حساب له سجلات، لأن تاريخه يجب أن يبقى مقروءًا. أرشفه بدلًا من ذلك: يغادر قوائم الاختيار ويحتفظ بتاريخه.';
  }

  @override
  String get facctBlockedArchive => 'الأرشفة بدلًا من ذلك';

  @override
  String facctReconcileTitle(String name) {
    return 'مطابقة ⁨$name⁩';
  }

  @override
  String get facctReconcileIntro =>
      'أدخل الرصيد الذي يعرضه بنكك أو محفظتك. يقارنه TaskFlow بمجموع سجلاتك.';

  @override
  String get facctReconcileComputed => 'محسوب من السجلات';

  @override
  String get facctReconcileField => 'الرصيد الذي يعرضه البنك أو المحفظة';

  @override
  String get facctReconcileMatches => 'مطابق. لا شيء للتسجيل.';

  @override
  String facctReconcileLower(String amount) {
    return 'سجلاتك أقل بمقدار ⁨$amount⁩ مما ذكرت.';
  }

  @override
  String facctReconcileHigher(String amount) {
    return 'سجلاتك أكثر بمقدار ⁨$amount⁩ مما ذكرت.';
  }

  @override
  String get facctReconcileUnavailable =>
      'الرصيد المحسوب غير متاح، فلا يوجد ما يُقارن به.';

  @override
  String get facctReconcileReason => 'سبب التسوية';

  @override
  String get facctReconcileReasonDefault => 'طُوبق مع الرصيد المذكور';

  @override
  String get facctReconcileReasonRequired => 'اذكر سببًا للتسوية.';

  @override
  String get facctReconcileRecord => 'تسجيل التسوية';

  @override
  String get facctReconcileClose => 'إغلاق';

  @override
  String get fformTitleNew => 'معاملة جديدة';

  @override
  String get fformTitleEdit => 'تعديل المعاملة';

  @override
  String get fformResize => 'تغيير حجم نموذج المعاملة';

  @override
  String get fformKindLabel => 'النوع';

  @override
  String get fformKindExpense => 'مصروف';

  @override
  String get fformKindIncome => 'دخل';

  @override
  String get fformKindTransfer => 'تحويل';

  @override
  String get fformTransferInEdit =>
      'لا يمكن تحويل معاملة إلى تحويل. سجّل تحويلًا بدلًا من ذلك.';

  @override
  String fformFieldAmount(String currency) {
    return 'المبلغ (⁨$currency⁩)';
  }

  @override
  String get fformClearAmount => 'مسح المبلغ';

  @override
  String get fformFieldAccount => 'الحساب';

  @override
  String get fformAccountHint => 'اختر حسابًا';

  @override
  String get fformAccountEmpty => 'لا حسابات بعد. أضف واحدًا من «الحسابات».';

  @override
  String get fformAccountNeeded => 'اختر حسابًا.';

  @override
  String fformAccountOption(String name, String balance) {
    return '⁨$name⁩، ⁨$balance⁩';
  }

  @override
  String fformAccountOptionUnavailable(String name) {
    return '⁨$name⁩، الرصيد غير متاح';
  }

  @override
  String get fformFieldCategory => 'الفئة';

  @override
  String get fformCategoryHint => 'اختر فئة';

  @override
  String get fformCategoryEmpty => 'لا فئات لهذا النوع بعد.';

  @override
  String get fformCategoryNeeded => 'اختر فئة.';

  @override
  String get fformFrequent => 'الأكثر استخدامًا';

  @override
  String get fformFieldDate => 'التاريخ';

  @override
  String get fformFieldDescription => 'الوصف';

  @override
  String get fformFieldOptional => 'اختياري';

  @override
  String get fformReceipts => 'الإيصالات';

  @override
  String get fformReceiptAttach => 'إرفاق إيصال';

  @override
  String fformReceiptStaged(String name) {
    return 'سيُرفق ⁨$name⁩ عند الحفظ.';
  }

  @override
  String fformReceiptRemove(String name) {
    return 'إزالة ⁨$name⁩';
  }

  @override
  String fformReceiptCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'أُرفق $count إيصال',
      many: 'أُرفق $count إيصالًا',
      few: 'أُرفقت $count إيصالات',
      two: 'أُرفق إيصالان',
      one: 'أُرفق إيصال واحد',
    );
    return '$_temp0';
  }

  @override
  String get fformReceiptTooLarge => 'هذا الملف أكبر من 10 ميغابايت.';

  @override
  String get fformReceiptWrongType =>
      'أرفق صورة (JPG أو PNG أو WebP أو HEIC) أو ملف PDF.';

  @override
  String get fformReceiptFailed => 'تم حفظ المعاملة، لكن تعذّر إرفاق الإيصال.';

  @override
  String get fformRecent => 'استخدام إدخال حديث';

  @override
  String fformRecentItem(String label, String amount) {
    return '⁨$label⁩، ⁨$amount⁩';
  }

  @override
  String get fformRecentNoDescription => 'بلا وصف';

  @override
  String get fformSave => 'حفظ';

  @override
  String get fformSaveAnother => 'حفظ وإضافة أخرى';

  @override
  String get fformCancel => 'إلغاء';

  @override
  String get fformSavedAnother => 'تم الحفظ. جاهز للتالي.';

  @override
  String get fformCorrectionBanner =>
      'الحفظ ينشئ تصحيحًا. تبقى النسخة الأصلية في السجل.';

  @override
  String get fformPreviewNow => 'الرصيد الآن';

  @override
  String get fformPreviewAfter => 'الرصيد بعد الحفظ';

  @override
  String get fformPreviewBelowZero =>
      'هذا يترك الحساب تحت الصفر. ما زال بإمكانك الحفظ.';

  @override
  String get fformKeypadLabel => 'لوحة أرقام المبلغ';

  @override
  String get fformKeypadDecimal => 'الفاصلة العشرية';

  @override
  String get fformKeypadDecimalOff => 'الفاصلة العشرية، لا تستخدمها هذه العملة';

  @override
  String get fformKeypadBackspace => 'حذف للخلف، اضغط مطولًا للمسح';

  @override
  String get ftxAdd => 'إضافة معاملة';

  @override
  String get ftxAudit => 'عرض التدقيق';

  @override
  String get ftxAuditEmptyBody =>
      'تظهر هنا المعاملات المصحَّحة والمحذوفة، مع السبب والوقت.';

  @override
  String get ftxAuditEmptyTitle => 'لم تُصحَّح أو تُحذف أي معاملة';

  @override
  String get ftxAuditErrorTitle => 'تعذّر تحميل عرض التدقيق';

  @override
  String get ftxAuditHistory => 'إظهار السجل';

  @override
  String get ftxAuditIntro =>
      'هذه المعاملات لا تُحتسب في أرصدتك. تُحفظ لترى ما تغيّر ومتى.';

  @override
  String get ftxAuditResize => 'تغيير حجم عرض التدقيق';

  @override
  String get ftxAuditRestore => 'استعادة';

  @override
  String get ftxAuditTitle => 'عرض التدقيق';

  @override
  String get ftxBulkClear => 'مسح التحديد';

  @override
  String get ftxBulkDelete => 'حذف';

  @override
  String get ftxBulkMixedTypes => 'حدّد الدخل فقط أو المصروف فقط لتغيير الفئة.';

  @override
  String get ftxBulkRecategorise => 'تغيير الفئة';

  @override
  String ftxBulkStopped(int done, int total, String reason) {
    return 'حُذف $done من $total. توقف: ⁨$reason⁩';
  }

  @override
  String get ftxCancel => 'إلغاء';

  @override
  String get ftxColAccount => 'الحساب';

  @override
  String get ftxColActions => 'الإجراءات';

  @override
  String get ftxColAmount => 'المبلغ';

  @override
  String get ftxColCategory => 'الفئة';

  @override
  String get ftxColDate => 'التاريخ';

  @override
  String get ftxColDescription => 'الوصف';

  @override
  String get ftxColRunning => 'الصافي التراكمي';

  @override
  String ftxCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count معاملة',
      many: '$count معاملة',
      few: '$count معاملات',
      two: 'معاملتان',
      one: 'معاملة واحدة',
    );
    return '$_temp0';
  }

  @override
  String get ftxDeleteHasRefund =>
      'لهذه المعاملة استرداد. احذف الاسترداد أولًا.';

  @override
  String get ftxEmptyBody =>
      'سجّل الأموال التي تنفقها أو تتلقاها. يُحفظ كل إدخال في السجل، فيمكن دائمًا تصحيح أي خطأ.';

  @override
  String get ftxEmptyNoAccountAction => 'إضافة حساب';

  @override
  String get ftxEmptyNoAccountBody =>
      'كل معاملة تنتمي إلى حساب. أضف حسابًا أولًا.';

  @override
  String get ftxEmptyNoAccountTitle => 'أضف حسابًا أولًا';

  @override
  String get ftxEmptyTitle => 'لا معاملات بعد';

  @override
  String get ftxFieldAccount => 'الحساب';

  @override
  String get ftxFieldAmount => 'المبلغ';

  @override
  String get ftxFieldCategory => 'الفئة';

  @override
  String get ftxFieldDate => 'التاريخ';

  @override
  String get ftxFieldDescription => 'الوصف';

  @override
  String get ftxFieldType => 'النوع';

  @override
  String get ftxFilterAccount => 'الحساب';

  @override
  String get ftxFilterAllAccounts => 'كل الحسابات';

  @override
  String get ftxFilterAllCategories => 'كل الفئات';

  @override
  String get ftxFilterAnyDate => 'أي تاريخ';

  @override
  String get ftxFilterCategory => 'الفئة';

  @override
  String get ftxFilterClear => 'مسح عوامل التصفية';

  @override
  String get ftxFilterCurrency => 'العملة';

  @override
  String get ftxFilterFrom => 'من';

  @override
  String get ftxFilterTo => 'إلى';

  @override
  String get ftxFilterType => 'النوع';

  @override
  String get ftxFilterTypeAll => 'الكل';

  @override
  String get ftxFilters => 'عوامل التصفية';

  @override
  String get ftxFiltersOn => 'عوامل التصفية (مفعّلة)';

  @override
  String get ftxGroupBy => 'التجميع حسب';

  @override
  String get ftxGroupCategory => 'الفئة';

  @override
  String get ftxGroupDay => 'اليوم';

  @override
  String get ftxGroupMonth => 'الشهر';

  @override
  String get ftxGroupNone => 'بلا تجميع';

  @override
  String get ftxGroupWeek => 'الأسبوع';

  @override
  String ftxHeaderAsc(String column) {
    return '⁨$column⁩، مرتب تصاعديًا';
  }

  @override
  String ftxHeaderDesc(String column) {
    return '⁨$column⁩، مرتب تنازليًا';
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
    return 'الصافي ⁨$net⁩';
  }

  @override
  String get ftxHeadingUncategorised => 'بلا فئة';

  @override
  String ftxHeadingWeek(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'أسبوع $dateString';
  }

  @override
  String ftxHistoryChange(String field, String before, String after) {
    return '⁨$field⁩: من ⁨$before⁩ إلى ⁨$after⁩';
  }

  @override
  String get ftxHistoryChanged => 'ما تغيّر';

  @override
  String ftxHistoryCorrection(int n) {
    return 'التصحيح $n';
  }

  @override
  String get ftxHistoryCurrent => 'النسخة الحالية';

  @override
  String get ftxHistoryErrorTitle => 'تعذّر تحميل السجل';

  @override
  String get ftxHistoryGone => 'هذه المعاملة لم تعد موجودة.';

  @override
  String ftxHistoryLine(String type, String account, String date) {
    return '⁨$type⁩ على ⁨$account⁩، ⁨$date⁩';
  }

  @override
  String get ftxHistoryNotCounted => 'غير محتسبة: خسرت تعديلًا متزامنًا';

  @override
  String get ftxHistoryOriginal => 'الأصلية';

  @override
  String ftxHistoryRefundOf(String summary) {
    return 'استرداد ⁨$summary⁩';
  }

  @override
  String ftxHistoryRefundedBy(String summary) {
    return 'مُستردَّة بـ⁨$summary⁩';
  }

  @override
  String get ftxHistoryReplaced => 'استُبدلت بتصحيح';

  @override
  String get ftxHistoryResize => 'تغيير حجم السجل';

  @override
  String get ftxHistoryTitle => 'السجل';

  @override
  String get ftxHistoryVoided => 'محذوفة (مُبطلة)';

  @override
  String get ftxLoadError => 'لم يتغير شيء. حاول مرة أخرى.';

  @override
  String get ftxLoadErrorTitle => 'تعذّر تحميل المعاملات';

  @override
  String get ftxMenuDelete => 'حذف';

  @override
  String get ftxMenuDuplicate => 'تكرار';

  @override
  String get ftxMenuEdit => 'تعديل';

  @override
  String get ftxMenuHistory => 'السجل';

  @override
  String get ftxMenuReverse => 'عكس (استرداد)';

  @override
  String get ftxNarrow => 'تضييق العمود';

  @override
  String get ftxNoCategory => 'بلا فئة';

  @override
  String get ftxNoDescription => 'بلا وصف';

  @override
  String get ftxNoMatchBody => 'لا توجد معاملة تطابق عوامل التصفية.';

  @override
  String get ftxNoMatchTitle => 'لا شيء مطابق';

  @override
  String ftxNoMatchTotal(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count معاملة مخفية بسبب عوامل التصفية',
      many: '$count معاملة مخفية بسبب عوامل التصفية',
      few: '$count معاملات مخفية بسبب عوامل التصفية',
      two: 'معاملتان مخفيتان بسبب عوامل التصفية',
      one: 'معاملة واحدة مخفية بسبب عوامل التصفية',
    );
    return '$_temp0';
  }

  @override
  String get ftxOptional => 'اختياري';

  @override
  String get ftxRecategoriseBody => 'تتغير الفئة فقط. لا يُنشأ إدخال في السجل.';

  @override
  String get ftxRecategoriseConfirm => 'تغيير الفئة';

  @override
  String get ftxRecategoriseEmpty => 'لا فئات';

  @override
  String get ftxRecategoriseHint => 'اختر فئة';

  @override
  String ftxRecategoriseTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count معاملة',
      many: '$count معاملة',
      few: '$count معاملات',
      two: 'معاملتين',
      one: 'معاملة واحدة',
    );
    return 'تغيير فئة $_temp0';
  }

  @override
  String get ftxRetry => 'حاول مرة أخرى';

  @override
  String get ftxReverseAlready => 'سبق استرداد هذه المعاملة.';

  @override
  String ftxReverseBody(String summary) {
    return '⁨$summary⁩\n\nيسجّل هذا استردادًا: إدخالًا معاكسًا في التاريخ أدناه. يبقى الإدخالان في السجل مرتبطين ويلغي أحدهما الآخر. استخدمه عندما تعود الأموال فعلًا. ولتصحيح خطأ، استخدم «تعديل» بدلًا من ذلك.';
  }

  @override
  String get ftxReverseConfirm => 'تسجيل الاسترداد';

  @override
  String get ftxReverseDate => 'تاريخ الاسترداد';

  @override
  String get ftxReverseNote => 'ملاحظة';

  @override
  String get ftxReverseOfReversal => 'لا يمكن استرداد مبلغ مُسترَد.';

  @override
  String get ftxReverseTitle => 'عكس هذه المعاملة؟';

  @override
  String ftxRowActions(String name) {
    return 'إجراءات ⁨$name⁩';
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
  String get ftxSearchClear => 'مسح البحث';

  @override
  String get ftxSearchHint => 'ابحث في الأوصاف';

  @override
  String get ftxSearchLabel => 'ابحث في المعاملات';

  @override
  String get ftxSelectAll => 'تحديد كل المعاملات';

  @override
  String ftxSelectRow(String name) {
    return 'تحديد ⁨$name⁩';
  }

  @override
  String ftxSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تم تحديد $count',
      many: 'تم تحديد $count',
      few: 'تم تحديد $count',
      two: 'تم تحديد اثنتين',
      one: 'تم تحديد واحدة',
    );
    return '$_temp0';
  }

  @override
  String get ftxTableLabel => 'المعاملات';

  @override
  String get ftxTagEdited => 'معدّلة';

  @override
  String get ftxTagEditedHint => 'يفتح سجل هذه المعاملة';

  @override
  String get ftxTagReceipt => 'لها إيصال';

  @override
  String get ftxTagRefund => 'استرداد';

  @override
  String get ftxTagRefundHint => 'يفتح الاسترداد والمعاملة التي يستردّها';

  @override
  String get ftxTagRefunded => 'مُستردَّة';

  @override
  String get ftxTagRefundedHint => 'يفتح المعاملة واستردادها';

  @override
  String get ftxToastCorrected =>
      'تم الحفظ كتصحيح. تبقى النسخة الأصلية في السجل.';

  @override
  String get ftxToastEdited => 'تم حفظ التغييرات.';

  @override
  String ftxToastRecategorised(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count معاملة',
      many: '$count معاملة',
      few: '$count معاملات',
      two: 'معاملتين',
      one: 'معاملة واحدة',
    );
    return 'تم تغيير الفئة في $_temp0.';
  }

  @override
  String get ftxToastRestored => 'تمت استعادة المعاملة.';

  @override
  String get ftxToastReversed => 'تم تسجيل الاسترداد.';

  @override
  String get ftxToastSaved => 'تم حفظ المعاملة.';

  @override
  String get ftxToastVoided => 'تم حذف المعاملة. وهي محفوظة في السجل.';

  @override
  String ftxToastVoidedMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'حُذفت $count معاملة',
      many: 'حُذفت $count معاملة',
      few: 'حُذفت $count معاملات',
      two: 'حُذفت معاملتان',
      one: 'حُذفت معاملة واحدة',
    );
    return '$_temp0. وهي محفوظة في السجل.';
  }

  @override
  String get ftxTotalExpense => 'المصروف';

  @override
  String get ftxTotalIncome => 'الدخل';

  @override
  String get ftxTotalNet => 'الصافي';

  @override
  String get ftxTypeExpense => 'مصروف';

  @override
  String get ftxTypeIncome => 'دخل';

  @override
  String get ftxUndoVoidReason => 'تم التراجع فور الإدخال';

  @override
  String ftxVoidBody(String summary) {
    return '⁨$summary⁩\n\nالحذف يُبطلها: تتوقف عن الاحتساب في رصيدك وإجمالياتك، وتبقى في السجل حيث يمكنك استعادتها.';
  }

  @override
  String ftxVoidBodyMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count معاملة',
      many: '$count معاملة',
      few: '$count معاملات',
      two: 'معاملتين',
      one: 'معاملة واحدة',
    );
    return 'الحذف يُبطل $_temp0: تتوقف عن الاحتساب في رصيدك وإجمالياتك، وتبقى في السجل حيث يمكنك استعادتها.';
  }

  @override
  String get ftxVoidConfirm => 'حذف';

  @override
  String get ftxVoidReason => 'السبب';

  @override
  String ftxVoidReasonLine(String reason) {
    return 'السبب: ⁨$reason⁩';
  }

  @override
  String get ftxVoidTitle => 'حذف هذه المعاملة؟';

  @override
  String ftxVoidTitleMany(int count) {
    return 'حذف $count معاملة؟';
  }

  @override
  String ftxVoidedOn(DateTime date, DateTime time) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return 'أُبطلت في $dateString الساعة $timeString';
  }

  @override
  String get ftxWiden => 'توسيع العمود';

  @override
  String get fxferAccountEmpty => 'لا حسابات بعد. أضف واحدًا من «الحسابات».';

  @override
  String get fxferAccountHint => 'اختر حسابًا';

  @override
  String fxferAccountOption(String name, String balance) {
    return '⁨$name⁩، ⁨$balance⁩';
  }

  @override
  String fxferAccountOptionUnavailable(String name) {
    return '⁨$name⁩، الرصيد غير متاح';
  }

  @override
  String get fxferAdd => 'إضافة تحويل';

  @override
  String get fxferAudit => 'عرض التدقيق';

  @override
  String get fxferAuditEmptyBody =>
      'تظهر هنا التحويلات المصحَّحة والمحذوفة، مع السبب والوقت.';

  @override
  String get fxferAuditEmptyTitle => 'لم يُصحَّح أو يُحذف أي تحويل';

  @override
  String get fxferAuditErrorTitle => 'تعذّر تحميل عرض التدقيق';

  @override
  String get fxferAuditIntro =>
      'هذه التحويلات لا تنقل أي رصيد. تُحفظ لترى ما تغيّر ومتى.';

  @override
  String fxferAuditLine(String from, String to, String date) {
    return 'من ⁨$from⁩ إلى ⁨$to⁩، ⁨$date⁩';
  }

  @override
  String get fxferAuditNotCounted => 'غير محتسب: خسر تعديلًا متزامنًا';

  @override
  String get fxferAuditReplaced => 'استُبدل بتصحيح';

  @override
  String get fxferAuditResize => 'تغيير حجم عرض التدقيق';

  @override
  String get fxferAuditRestore => 'استعادة';

  @override
  String get fxferAuditTitle => 'عرض التدقيق';

  @override
  String get fxferAuditVoided => 'محذوف (مُبطل)';

  @override
  String get fxferBelowZero =>
      'هذا يترك الحساب المصدر تحت الصفر. ما زال بإمكانك الحفظ.';

  @override
  String get fxferCancel => 'إلغاء';

  @override
  String get fxferColActions => 'الإجراءات';

  @override
  String get fxferColAmount => 'المبلغ';

  @override
  String get fxferColDate => 'التاريخ';

  @override
  String get fxferColDescription => 'الوصف';

  @override
  String get fxferColFee => 'الرسوم';

  @override
  String get fxferColFrom => 'من';

  @override
  String get fxferColTo => 'إلى';

  @override
  String get fxferDeleteHasReversal => 'لهذا التحويل عكس. احذف العكس أولًا.';

  @override
  String get fxferEmptyBody =>
      'انقل الأموال بين حساباتك، مع رسوم اختيارية. يُحفظ كل تحويل في السجل.';

  @override
  String get fxferEmptyNeedAction => 'إضافة حساب';

  @override
  String get fxferEmptyNeedBody => 'ينقل التحويل الأموال بين حسابين.';

  @override
  String get fxferEmptyNeedTitle => 'أضف حسابًا ثانيًا أولًا';

  @override
  String get fxferEmptyTitle => 'لا تحويلات بعد';

  @override
  String get fxferFeeAccountHelp =>
      'تُخصم الرسوم من هذا الحساب. وهي ليست جزءًا من المبلغ الواصل.';

  @override
  String fxferFeeLine(String fee, String account) {
    return 'الرسوم ⁨$fee⁩، يدفعها ⁨$account⁩';
  }

  @override
  String fxferFieldAmount(String currency) {
    return 'المبلغ (⁨$currency⁩)';
  }

  @override
  String get fxferFieldDate => 'التاريخ';

  @override
  String get fxferFieldDescription => 'الوصف';

  @override
  String fxferFieldFee(String currency) {
    return 'الرسوم (⁨$currency⁩)';
  }

  @override
  String get fxferFieldFeeAccount => 'الحساب الذي يدفع الرسوم';

  @override
  String get fxferFieldFrom => 'من حساب';

  @override
  String get fxferFieldTo => 'إلى حساب';

  @override
  String get fxferFilterAccount => 'الحساب';

  @override
  String get fxferFilterAll => 'كل الحسابات';

  @override
  String get fxferFilterAnyDate => 'أي تاريخ';

  @override
  String get fxferFilterClear => 'مسح عوامل التصفية';

  @override
  String get fxferFilterFrom => 'من';

  @override
  String get fxferFilterTo => 'إلى';

  @override
  String get fxferFormResize => 'تغيير حجم نموذج التحويل';

  @override
  String get fxferFormTitleEdit => 'تعديل التحويل';

  @override
  String get fxferFormTitleNew => 'تحويل جديد';

  @override
  String get fxferFromNeeded => 'اختر الحساب الذي تخرج منه الأموال.';

  @override
  String get fxferLoadError => 'لم يتغير شيء. حاول مرة أخرى.';

  @override
  String get fxferLoadErrorTitle => 'تعذّر تحميل التحويلات';

  @override
  String get fxferMenuDelete => 'حذف';

  @override
  String get fxferMenuEdit => 'تعديل';

  @override
  String get fxferMenuReverse => 'عكس (مرتجع)';

  @override
  String get fxferNarrow => 'تضييق العمود';

  @override
  String get fxferNeedTwo => 'يحتاج التحويل إلى حسابين. أضف حسابًا آخر أولًا.';

  @override
  String get fxferNoMatchBody => 'لا يوجد تحويل يطابق عوامل التصفية.';

  @override
  String get fxferNoMatchTitle => 'لا شيء مطابق';

  @override
  String fxferNoMatchTotal(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count تحويل مخفي بسبب عوامل التصفية',
      many: '$count تحويلًا مخفيًا بسبب عوامل التصفية',
      few: '$count تحويلات مخفية بسبب عوامل التصفية',
      two: 'تحويلان مخفيان بسبب عوامل التصفية',
      one: 'تحويل واحد مخفي بسبب عوامل التصفية',
    );
    return '$_temp0';
  }

  @override
  String get fxferOptional => 'اختياري';

  @override
  String get fxferRetry => 'حاول مرة أخرى';

  @override
  String get fxferReverseAlready => 'سبق عكس هذا التحويل.';

  @override
  String fxferReverseBody(String summary) {
    return '⁨$summary⁩\n\nيسجّل هذا أن التحويل ارتدّ: يعود المبلغ إلى الحساب المصدر في التاريخ أدناه. يبقى الإدخالان في السجل مرتبطين. وتبقى الرسوم لدى البنك. ولتصحيح خطأ، استخدم «تعديل» بدلًا من ذلك.';
  }

  @override
  String get fxferReverseConfirm => 'تسجيل العكس';

  @override
  String get fxferReverseOfReversal => 'لا يمكن عكس عملية عكس.';

  @override
  String get fxferReverseTitle => 'عكس هذا التحويل؟';

  @override
  String fxferRoute(String from, String to) {
    return 'من ⁨$from⁩ إلى ⁨$to⁩';
  }

  @override
  String fxferRowActions(String name) {
    return 'إجراءات ⁨$name⁩';
  }

  @override
  String get fxferSameAccount => 'اختر حسابين مختلفين.';

  @override
  String get fxferSave => 'حفظ';

  @override
  String get fxferSelectAll => 'تحديد كل التحويلات';

  @override
  String fxferSelectRow(String name) {
    return 'تحديد ⁨$name⁩';
  }

  @override
  String get fxferSourceAfter => 'رصيد المصدر بعد الحفظ';

  @override
  String get fxferSourceNow => 'رصيد المصدر الآن';

  @override
  String fxferSummary(String from, String to, String amount) {
    return 'من ⁨$from⁩ إلى ⁨$to⁩، ⁨$amount⁩';
  }

  @override
  String get fxferTableLabel => 'التحويلات';

  @override
  String get fxferTagBounced => 'عكس';

  @override
  String get fxferTagEdited => 'معدّل';

  @override
  String get fxferTagEditedHint => 'يفتح عرض التدقيق';

  @override
  String get fxferTagReversed => 'معكوس';

  @override
  String get fxferToEmpty => 'لا يوجد حساب آخر بهذه العملة.';

  @override
  String get fxferToNeeded => 'اختر الحساب الذي تذهب إليه الأموال.';

  @override
  String fxferToastBelowZero(String account, String balance) {
    return '⁨$account⁩ تحت الصفر الآن: ⁨$balance⁩.';
  }

  @override
  String get fxferToastCorrected =>
      'تم الحفظ كتصحيح. تبقى النسخة الأصلية في السجل.';

  @override
  String get fxferToastEdited => 'تم حفظ الوصف.';

  @override
  String get fxferToastRestored => 'تمت استعادة التحويل.';

  @override
  String get fxferToastReversed => 'تم تسجيل العكس.';

  @override
  String get fxferToastSaved => 'تم حفظ التحويل.';

  @override
  String get fxferToastVoided => 'تم حذف التحويل. وهو محفوظ في السجل.';

  @override
  String fxferVoidBody(String summary) {
    return '⁨$summary⁩\n\nالحذف يُبطله: يتوقف عن نقل الأموال بين الحسابين، ويبقى في السجل حيث يمكنك استعادته.';
  }

  @override
  String fxferVoidReasonLine(String reason) {
    return 'السبب: ⁨$reason⁩';
  }

  @override
  String get fxferVoidTitle => 'حذف هذا التحويل؟';

  @override
  String fxferVoidedOn(DateTime date, DateTime time) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return 'أُبطل في $dateString الساعة $timeString';
  }

  @override
  String get fxferWiden => 'توسيع العمود';

  @override
  String fcomMonthName(DateTime month) {
    final intl.DateFormat monthDateFormat = intl.DateFormat.yMMMM(localeName);
    final String monthString = monthDateFormat.format(month);

    return '$monthString';
  }

  @override
  String get fcomMonthNext => 'الشهر التالي';

  @override
  String get fcomMonthPrevious => 'الشهر السابق';

  @override
  String get fbudAdd => 'تحديد حد';

  @override
  String get fbudAddNoCategory => 'لكل فئة مصروف حد بالفعل هذا الشهر.';

  @override
  String fbudBarSpoken(int percent) {
    return 'استُخدم $percent بالمئة من الحد';
  }

  @override
  String get fbudCancel => 'إلغاء';

  @override
  String get fbudCategoryEmpty => 'لا توجد فئات مصروف للاختيار.';

  @override
  String get fbudCategoryHint => 'اختر فئة';

  @override
  String get fbudCategoryNeeded => 'اختر فئة.';

  @override
  String get fbudCopy => 'نسخ حدود الشهر الماضي';

  @override
  String fbudCopyBody(int count, String from, String to) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ستُكتب $count حد من ⁨$from⁩ في ⁨$to⁩.',
      many: 'ستُكتب $count حدًا من ⁨$from⁩ في ⁨$to⁩.',
      few: 'ستُكتب $count حدود من ⁨$from⁩ في ⁨$to⁩.',
      two: 'سيُكتب حدّان من ⁨$from⁩ في ⁨$to⁩.',
      one: 'سيُكتب حد واحد من ⁨$from⁩ في ⁨$to⁩.',
    );
    return '$_temp0 أي فئة لها حدها الخاص في ⁨$to⁩ تُترك كما هي.';
  }

  @override
  String get fbudCopyClose => 'إغلاق';

  @override
  String get fbudCopyConfirm => 'نسخ الحدود';

  @override
  String fbudCopyLine(String name, String limit) {
    return '⁨$name⁩: ⁨$limit⁩';
  }

  @override
  String fbudCopyMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'و$count أخرى',
      many: 'و$count أخرى',
      few: 'و$count أخرى',
      two: 'واثنان آخران',
      one: 'وواحد آخر',
    );
    return '$_temp0';
  }

  @override
  String fbudCopyNothing(String from, String to) {
    return 'ليس لـ⁨$from⁩ حدود خاصة للنسخ، أو أن لـ⁨$to⁩ حدًا خاصًا بكل منها بالفعل. ما زال أي حد وُضع سابقًا ساريًا على ⁨$to⁩.';
  }

  @override
  String fbudCopyTitle(String to) {
    return 'نسخ الحدود إلى ⁨$to⁩؟';
  }

  @override
  String get fbudCurrencyLabel => 'العملة';

  @override
  String fbudEditorApplies(String month) {
    return 'يسري هذا الحد على ⁨$month⁩ وعلى كل شهر لاحق حتى تضع حدًا آخر.';
  }

  @override
  String fbudEditorInheritedNote(DateTime from, String month) {
    final intl.DateFormat fromDateFormat = intl.DateFormat.yMMMM(localeName);
    final String fromString = fromDateFormat.format(from);

    return 'يستخدم ⁨$month⁩ الحد الموضوع لـ$fromString. الحفظ يكتب حدًا لـ⁨$month⁩ فقط؛ ويبقى $fromString كما كان.';
  }

  @override
  String get fbudEditorResize => 'توسيع اللوحة';

  @override
  String get fbudEditorTitleEdit => 'تعديل الحد';

  @override
  String get fbudEditorTitleNew => 'تحديد حد';

  @override
  String get fbudEmptyBody =>
      'اختر فئة وأقصى ما تريد إنفاقه فيها كل شهر. في الأسفل حدود مبنية على ما أنفقته في الأشهر الثلاثة الأخيرة.';

  @override
  String get fbudEmptyBodyNoHistory =>
      'اختر فئة وأقصى ما تريد إنفاقه فيها كل شهر. وحين يكون لديك شهر من الإنفاق تُقترح الحدود هنا.';

  @override
  String get fbudEmptyTitle => 'لا ميزانيات بعد';

  @override
  String get fbudFieldCategory => 'الفئة';

  @override
  String fbudFieldLimit(String currency) {
    return 'الحد الشهري (⁨$currency⁩)';
  }

  @override
  String get fbudFieldThreshold => 'نبّهني عند (نسبة مئوية)';

  @override
  String fbudGoalAmounts(String saved, String target) {
    return '⁨$saved⁩ من ⁨$target⁩';
  }

  @override
  String fbudGoalBarSpoken(String name, int percent) {
    return '⁨$name⁩: تم ادخار $percent بالمئة';
  }

  @override
  String fbudGoalLine(String name, int percent) {
    return '⁨$name⁩، $percent بالمئة';
  }

  @override
  String get fbudHistoryClose => 'إغلاق';

  @override
  String get fbudHistoryError => 'تعذّرت قراءة السجل.';

  @override
  String fbudHistoryTitle(String name) {
    return '⁨$name⁩: الأشهر الأخيرة';
  }

  @override
  String fbudInheritedFrom(DateTime month) {
    final intl.DateFormat monthDateFormat = intl.DateFormat.yMMMM(localeName);
    final String monthString = monthDateFormat.format(month);

    return 'حد منقول من $monthString';
  }

  @override
  String get fbudLoadError =>
      'تعذّرت قراءة الميزانيات. لا يُعرض شيء بدلًا من رقم خاطئ.';

  @override
  String get fbudLoadErrorTitle => 'تعذّر تحميل الميزانيات';

  @override
  String get fbudMenuEdit => 'تعديل الحد';

  @override
  String fbudMenuGoToOrigin(String origin) {
    return 'الذهاب إلى ⁨$origin⁩';
  }

  @override
  String get fbudMenuHistory => 'السجل';

  @override
  String get fbudMenuRemove => 'إزالة الحد';

  @override
  String fbudNoneThisMonth(String month) {
    return 'لا يسري أي حد على ⁨$month⁩ بعد. ضع حدًا، أو انسخ حدود الشهر الماضي.';
  }

  @override
  String fbudOverallLine(String state, int percent) {
    return '⁨$state⁩: استُخدم $percent بالمئة من الحد الإجمالي';
  }

  @override
  String fbudPercentAndAlert(int percent, int alert) {
    return 'استُخدم $percent بالمئة. يُنبَّه عند $alert بالمئة.';
  }

  @override
  String fbudRemoveInherited(String origin) {
    return 'يأتي هذا الحد من ⁨$origin⁩. أزله هناك.';
  }

  @override
  String fbudRowActions(String name) {
    return 'إجراءات ⁨$name⁩';
  }

  @override
  String fbudRowSpoken(String name, String state, String amounts) {
    return '⁨$name⁩. ⁨$state⁩. ⁨$amounts⁩';
  }

  @override
  String get fbudSave => 'حفظ';

  @override
  String get fbudSavingsError => 'تعذّرت قراءة أهداف الادخار.';

  @override
  String get fbudSavingsNone => 'لا توجد أهداف ادخار مفتوحة بهذه العملة.';

  @override
  String get fbudSavingsTitle => 'أهداف الادخار';

  @override
  String fbudSetLimitFor(String name) {
    return 'تحديد حد لـ⁨$name⁩';
  }

  @override
  String fbudSpentLeft(String spent, String limit, String left) {
    return 'أُنفق ⁨$spent⁩ من ⁨$limit⁩. بقي ⁨$left⁩.';
  }

  @override
  String fbudSpentOnly(String spent) {
    return 'أُنفق ⁨$spent⁩. بلا حد.';
  }

  @override
  String fbudSpentOver(String spent, String limit, String over) {
    return 'أُنفق ⁨$spent⁩ من ⁨$limit⁩. تجاوز بمقدار ⁨$over⁩.';
  }

  @override
  String get fbudStateAt => 'عند الحد';

  @override
  String get fbudStateNear => 'قرب الحد';

  @override
  String get fbudStateNoLimit => 'لم يُحدَّد حد';

  @override
  String get fbudStateNoSpend => 'لا إنفاق بعد';

  @override
  String get fbudStateOver => 'تجاوز الميزانية';

  @override
  String get fbudStateUnder => 'على المسار';

  @override
  String fbudSuggestLine(String name, String limit) {
    return '⁨$name⁩: ⁨$limit⁩ في الشهر';
  }

  @override
  String get fbudSuggestTitle => 'مقترح من أشهرك الثلاثة الأخيرة';

  @override
  String fbudSuggestUse(String name) {
    return 'استخدام لـ⁨$name⁩';
  }

  @override
  String fbudSummarySpoken(
      String month, String spent, String budgeted, String state) {
    return '⁨$month⁩: أُنفق ⁨$spent⁩ من ⁨$budgeted⁩. ⁨$state⁩.';
  }

  @override
  String fbudSummaryTitle(String month) {
    return 'ميزانية ⁨$month⁩';
  }

  @override
  String get fbudThresholdHelp =>
      'تعرض الميزانية تحذيرًا عندما تُنفق هذه النسبة من الحد. من 1 إلى 100.';

  @override
  String get fbudThresholdInvalid => 'أدخل عددًا صحيحًا من 1 إلى 100.';

  @override
  String get fbudTitle => 'الميزانيات';

  @override
  String fbudToastCopied(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'نُسخ $count حد.',
      many: 'نُسخ $count حدًا.',
      few: 'نُسخت $count حدود.',
      two: 'نُسخ حدّان.',
      one: 'نُسخ حد واحد.',
    );
    return '$_temp0';
  }

  @override
  String get fbudToastRemoved => 'تمت إزالة الحد.';

  @override
  String get fbudToastSaved => 'تم حفظ الحد.';

  @override
  String get fbudTotalBudgeted => 'المخصص';

  @override
  String get fbudTotalOver => 'التجاوز';

  @override
  String get fbudTotalRemaining => 'المتبقي';

  @override
  String get fbudTotalSpent => 'المنفق';

  @override
  String get fbudUnbudgetedHint => 'الإنفاق في فئات ليس لها حد هذا الشهر.';

  @override
  String get fbudUnbudgetedTitle => 'إنفاق بلا حد';

  @override
  String fbudUnbudgetedTotal(String amount) {
    return 'إنفاق بلا حد: ⁨$amount⁩';
  }

  @override
  String get fbudUncategorised => 'بلا فئة';

  @override
  String get fbudUnknownCategory => 'فئة غير معروفة';

  @override
  String get fbudSavingsAll => 'كل أهداف الادخار';

  @override
  String get fsavAccountEmpty =>
      'لا يوجد حساب بهذه العملة بعد. أضف واحدًا من «الحسابات».';

  @override
  String get fsavAccountHelp =>
      'اختر من أين تأتي الأموال أو إلى أين تعود. وبدون حساب يتغير الهدف فقط.';

  @override
  String fsavAccountOption(String name, String balance) {
    return '⁨$name⁩، ⁨$balance⁩';
  }

  @override
  String fsavAccountOptionUnavailable(String name) {
    return '⁨$name⁩، الرصيد غير متاح';
  }

  @override
  String get fsavAchievedBadge => 'محدد كمحقَّق';

  @override
  String get fsavAdd => 'هدف جديد';

  @override
  String get fsavArchivedBadge => 'مؤرشف';

  @override
  String fsavArchivedNote(String name) {
    return '⁨$name⁩ مؤرشف. ما زال السجل محفوظًا عليه.';
  }

  @override
  String get fsavAuditEmpty => 'لم يُصحَّح أو يُبطل شيء.';

  @override
  String get fsavAuditHide => 'إخفاء السجلات المصحَّحة والمُبطلة';

  @override
  String fsavAuditReason(String reason) {
    return 'السبب: ⁨$reason⁩';
  }

  @override
  String get fsavAuditReplaced => 'استُبدل بتصحيح';

  @override
  String fsavAuditShow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'إظهار $count سجل مصحَّح أو مُبطل',
      many: 'إظهار $count سجلًا مصحَّحًا أو مُبطلًا',
      few: 'إظهار $count سجلات مصحَّحة أو مُبطلة',
      two: 'إظهار سجلين مصحَّحين أو مُبطلين',
      one: 'إظهار سجل مصحَّح أو مُبطل واحد',
      zero: 'إظهار السجلات المصحَّحة والمُبطلة',
    );
    return '$_temp0';
  }

  @override
  String get fsavAuditVoided => 'محذوف (مُبطل)';

  @override
  String fsavBelowZero(String account, String balance) {
    return 'سيصبح ⁨$account⁩ تحت الصفر: ⁨$balance⁩. ما زال بإمكانك الحفظ.';
  }

  @override
  String get fsavCancel => 'إلغاء';

  @override
  String fsavCardActions(String name) {
    return 'إجراءات ⁨$name⁩';
  }

  @override
  String fsavCardSpoken(String name, int percent, String saved, String target) {
    return '⁨$name⁩: $percent بالمئة، تم ادخار ⁨$saved⁩ من ⁨$target⁩';
  }

  @override
  String fsavContribTitleAdd(String name) {
    return 'الإضافة إلى ⁨$name⁩';
  }

  @override
  String get fsavContribTitleEdit => 'تعديل السجل';

  @override
  String fsavContribTitleWithdraw(String name) {
    return 'السحب من ⁨$name⁩';
  }

  @override
  String get fsavContribute => 'مساهمة';

  @override
  String get fsavCorrectionNote =>
      'تغيير المبلغ أو الحساب أو التاريخ يحفظ تصحيحًا. وتبقى النسخة الأصلية في السجل.';

  @override
  String get fsavDateHint => 'بلا تاريخ';

  @override
  String fsavDaysLeft(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'بقي $days يوم',
      many: 'بقي $days يومًا',
      few: 'بقيت $days أيام',
      two: 'بقي يومان',
      one: 'بقي يوم واحد',
    );
    return '$_temp0';
  }

  @override
  String get fsavDeleteBody =>
      'الهدف الذي ليس له سجلات يُزال. أما الهدف الذي له سجلات فلا يمكن حذفه؛ أرشفه بدلًا من ذلك.';

  @override
  String get fsavDeleteConfirm => 'حذف الهدف';

  @override
  String fsavDeleteTitle(String name) {
    return 'حذف ⁨$name⁩؟';
  }

  @override
  String get fsavDueToday => 'مستحق اليوم';

  @override
  String get fsavEmptyBody =>
      'الهدف مبلغ تدّخر من أجله. الأموال التي تضعها تخرج من حساب تختاره، فيبقى الاثنان متوافقين.';

  @override
  String get fsavEmptyTitle => 'لا أهداف ادخار بعد';

  @override
  String get fsavFieldAccount => 'الحساب';

  @override
  String fsavFieldAmount(String currency) {
    return 'المبلغ (⁨$currency⁩)';
  }

  @override
  String get fsavFieldDate => 'التاريخ';

  @override
  String get fsavFieldEmoji => 'رمز تعبيري';

  @override
  String get fsavFieldName => 'اسم الهدف';

  @override
  String get fsavFieldNote => 'ملاحظة';

  @override
  String fsavFieldTarget(String currency) {
    return 'المبلغ المستهدف (⁨$currency⁩)';
  }

  @override
  String get fsavFilterAchieved => 'محقَّقة';

  @override
  String get fsavFilterAll => 'الكل';

  @override
  String get fsavFilterArchived => 'مؤرشفة';

  @override
  String get fsavFilterEmpty => 'لا أهداف في هذا العرض.';

  @override
  String get fsavFilterLabel => 'إظهار الأهداف';

  @override
  String get fsavFilterOpen => 'مفتوحة';

  @override
  String get fsavFormResize => 'توسيع اللوحة';

  @override
  String get fsavFormTitleEdit => 'تعديل الهدف';

  @override
  String get fsavFormTitleNew => 'هدف جديد';

  @override
  String fsavFromAccount(String name) {
    return 'الحساب: ⁨$name⁩';
  }

  @override
  String get fsavHistoryEmpty => 'لا سجلات بعد.';

  @override
  String get fsavHistoryError => 'تعذّرت قراءة السجل.';

  @override
  String fsavHistorySummary(String saved, String target) {
    return 'تم ادخار ⁨$saved⁩ من ⁨$target⁩';
  }

  @override
  String fsavHistoryTitle(String name) {
    return 'سجل ⁨$name⁩';
  }

  @override
  String get fsavKindContribution => 'مساهمة';

  @override
  String get fsavKindWithdrawal => 'سحب';

  @override
  String get fsavLoadError =>
      'تعذّرت قراءة الأهداف. لا يُعرض شيء بدلًا من رقم خاطئ.';

  @override
  String get fsavLoadErrorTitle => 'تعذّر تحميل أهداف الادخار';

  @override
  String get fsavMarkAchieved => 'تحديد كمحقَّق';

  @override
  String get fsavMarkEdited => 'معدّل';

  @override
  String get fsavMarkReversal => 'عكس';

  @override
  String get fsavMarkReversed => 'معكوس';

  @override
  String get fsavMenuArchive => 'أرشفة';

  @override
  String get fsavMenuDelete => 'حذف الهدف';

  @override
  String get fsavMenuDeleteRecord => 'حذف';

  @override
  String get fsavMenuEdit => 'تعديل';

  @override
  String get fsavMenuHistory => 'السجل';

  @override
  String get fsavMenuMarkAchieved => 'تحديد كمحقَّق';

  @override
  String get fsavMenuReopen => 'إعادة فتح';

  @override
  String get fsavMenuReverse => 'عكس (مرتجع)';

  @override
  String get fsavMenuUnarchive => 'إلغاء الأرشفة';

  @override
  String get fsavNameNeeded => 'أعطِ الهدف اسمًا.';

  @override
  String get fsavNoAccount => 'بلا حساب';

  @override
  String get fsavNoAccountRecord => 'لم يتغير أي حساب';

  @override
  String get fsavOptional => 'اختياري';

  @override
  String fsavOverWithdraw(String goal) {
    return 'هذا يسحب أكثر مما يحتويه ⁨$goal⁩. يُسجَّل، ويستعيد الحساب المبلغ كاملًا، ويظهر الهدف تحت الصفر.';
  }

  @override
  String fsavOverWithdrawnNote(String saved) {
    return 'سُحب أكثر مما ادُّخر: ⁨$saved⁩.';
  }

  @override
  String fsavOverdue(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'متأخر بـ$days يوم',
      many: 'متأخر بـ$days يومًا',
      few: 'متأخر بـ$days أيام',
      two: 'متأخر بيومين',
      one: 'متأخر بيوم واحد',
    );
    return '$_temp0';
  }

  @override
  String fsavPercentShort(int percent) {
    return '$percent%';
  }

  @override
  String fsavPreviewAccount(String account, String change, String after) {
    return '⁨$account⁩: ⁨$change⁩، الرصيد بعد ذلك ⁨$after⁩';
  }

  @override
  String get fsavPreviewEmpty => 'أدخل مبلغًا لترى ما سيتغير.';

  @override
  String fsavPreviewGoal(String goal, String change, String after) {
    return '⁨$goal⁩: ⁨$change⁩، المدّخر بعد ذلك ⁨$after⁩';
  }

  @override
  String get fsavPreviewNoAccount => 'لم يُذكر حساب، لذا لا يتغير أي حساب.';

  @override
  String get fsavPreviewTitle => 'ما الذي يتغير';

  @override
  String get fsavPreviewUnavailable =>
      'تعذّرت قراءة رصيد الحساب، لذا لا يُعرض أثر ذلك عليه.';

  @override
  String get fsavReachedNote => 'تم بلوغ الهدف.';

  @override
  String fsavRecordActions(String record) {
    return 'إجراءات ⁨$record⁩';
  }

  @override
  String get fsavRecordHasReversal => 'لهذا السجل عكس. أبطل العكس أولًا.';

  @override
  String fsavRecordLine(String date, String kind, String amount) {
    return '⁨$date⁩، ⁨$kind⁩، ⁨$amount⁩';
  }

  @override
  String fsavRemaining(String amount) {
    return 'باقٍ ⁨$amount⁩';
  }

  @override
  String fsavRequiredMonthly(String amount) {
    return 'ادّخر ⁨$amount⁩ شهريًا لبلوغه في الوقت المحدد.';
  }

  @override
  String get fsavRestore => 'استعادة';

  @override
  String get fsavReverseAlready => 'سبق عكس هذا السجل.';

  @override
  String fsavReverseBodyContribution(String amount, String goal) {
    return 'أُعيد ⁨$amount⁩ الذي دخل في ⁨$goal⁩ (ارتدّ التحويل). يُضاف سجل معاكس مرتبط؛ ويبقى الاثنان في السجل ويستعيد الحساب الأموال.';
  }

  @override
  String fsavReverseBodyWithdrawal(String amount, String goal) {
    return '⁨$amount⁩ الذي خرج من ⁨$goal⁩ لم يصل (ارتدّ التحويل). يُضاف سجل معاكس مرتبط؛ ويبقى الاثنان في السجل.';
  }

  @override
  String get fsavReverseConfirm => 'عكس';

  @override
  String get fsavReverseOfReversal =>
      'لا يمكن عكس عملية عكس. سجّل مساهمة جديدة بدلًا من ذلك.';

  @override
  String get fsavReverseTitle => 'عكس هذا السجل؟';

  @override
  String fsavRingSpoken(int percent) {
    return 'تم ادخار $percent بالمئة من المستهدف';
  }

  @override
  String get fsavSave => 'حفظ';

  @override
  String fsavSavedOf(String saved, String target) {
    return '⁨$saved⁩ من ⁨$target⁩';
  }

  @override
  String fsavTargetDate(String date) {
    return 'التاريخ المستهدف ⁨$date⁩';
  }

  @override
  String get fsavTitle => 'أهداف الادخار';

  @override
  String get fsavToastAchieved => 'تم تحديده كمحقَّق.';

  @override
  String get fsavToastArchived => 'تمت أرشفة الهدف.';

  @override
  String fsavToastBelowZero(String account, String balance) {
    return '⁨$account⁩ تحت الصفر الآن: ⁨$balance⁩.';
  }

  @override
  String fsavToastBoth(
      String account, String accountChange, String goal, String goalChange) {
    return 'تم الحفظ. ⁨$account⁩ ⁨$accountChange⁩، و⁨$goal⁩ ⁨$goalChange⁩.';
  }

  @override
  String get fsavToastCorrected =>
      'تم الحفظ كتصحيح. تبقى النسخة الأصلية في السجل.';

  @override
  String get fsavToastDeleted => 'تم حذف الهدف.';

  @override
  String get fsavToastGoalCreated => 'تم إنشاء الهدف.';

  @override
  String fsavToastGoalOnly(String goal, String goalChange) {
    return 'تم الحفظ. ⁨$goal⁩ ⁨$goalChange⁩. لم يتغير أي حساب.';
  }

  @override
  String get fsavToastGoalSaved => 'تم حفظ الهدف.';

  @override
  String get fsavToastNoteSaved => 'تم حفظ الملاحظة.';

  @override
  String get fsavToastReopened => 'أُعيد فتح الهدف.';

  @override
  String get fsavToastRestored => 'تمت استعادة السجل.';

  @override
  String get fsavToastReversed => 'تم تسجيل العكس.';

  @override
  String get fsavToastUnarchived => 'أُلغيت أرشفة الهدف.';

  @override
  String get fsavToastVoided => 'تم حذف السجل. وهو محفوظ في السجل التاريخي.';

  @override
  String get fsavUndoVoidReason => 'تم التراجع';

  @override
  String fsavVoidBody(String amount, String goal) {
    return '⁨$amount⁩ لـ⁨$goal⁩.\n\nالحذف يُبطل السجل: يتوقف عن الاحتساب في الهدف والحساب، ويبقى في السجل حيث يمكنك استعادته.';
  }

  @override
  String get fsavVoidConfirm => 'حذف';

  @override
  String get fsavVoidReason => 'السبب';

  @override
  String get fsavVoidTitle => 'حذف هذا السجل؟';

  @override
  String get fsavWithdraw => 'سحب';

  @override
  String get fsavWithdrawNothing => 'لا يوجد مدّخر بعد للسحب منه.';

  @override
  String get fdebtAccountEmpty =>
      'لا يوجد حساب بهذه العملة بعد. أضف واحدًا من «الحسابات».';

  @override
  String get fdebtAccountHelpIn =>
      'اختر الحساب الذي تدخل إليه الأموال. وبدون حساب يتغير الدين فقط.';

  @override
  String get fdebtAccountHelpOut =>
      'اختر الحساب الذي تخرج منه الأموال. وبدون حساب يتغير الدين فقط.';

  @override
  String fdebtAccountOption(String name, String balance) {
    return '⁨$name⁩، ⁨$balance⁩';
  }

  @override
  String fdebtAccountOptionUnavailable(String name) {
    return '⁨$name⁩، الرصيد غير متاح';
  }

  @override
  String get fdebtAdd => 'دين جديد';

  @override
  String get fdebtAuditEmpty => 'لم يُصحَّح أو يُبطل شيء.';

  @override
  String get fdebtAuditHide => 'إخفاء الدفعات المصحَّحة والمُبطلة';

  @override
  String fdebtAuditLine(String date, String amount) {
    return '⁨$date⁩، ⁨$amount⁩';
  }

  @override
  String fdebtAuditReason(String reason) {
    return 'السبب: ⁨$reason⁩';
  }

  @override
  String get fdebtAuditReplaced => 'استُبدلت بتصحيح';

  @override
  String fdebtAuditShow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'إظهار $count دفعة مصحَّحة أو مُبطلة',
      many: 'إظهار $count دفعة مصحَّحة أو مُبطلة',
      few: 'إظهار $count دفعات مصحَّحة أو مُبطلة',
      two: 'إظهار دفعتين مصحَّحتين أو مُبطلتين',
      one: 'إظهار دفعة مصحَّحة أو مُبطلة واحدة',
      zero: 'إظهار الدفعات المصحَّحة والمُبطلة',
    );
    return '$_temp0';
  }

  @override
  String get fdebtAuditVoided => 'محذوفة (مُبطلة)';

  @override
  String get fdebtBackToDebts => 'كل الديون';

  @override
  String fdebtBarSpoken(int percent) {
    return 'تم سداد $percent بالمئة';
  }

  @override
  String fdebtBelowZero(String account, String balance) {
    return 'سيصبح ⁨$account⁩ تحت الصفر: ⁨$balance⁩. ما زال بإمكانك الحفظ.';
  }

  @override
  String get fdebtBorrowedChoice => 'اقترضت';

  @override
  String get fdebtCancel => 'إلغاء';

  @override
  String fdebtCardActions(String name) {
    return 'إجراءات ⁨$name⁩';
  }

  @override
  String fdebtCardSpoken(String name, String original, String left) {
    return '⁨$name⁩: ⁨$original⁩، بقي ⁨$left⁩';
  }

  @override
  String get fdebtColAccount => 'الحساب';

  @override
  String get fdebtColAmount => 'المبلغ';

  @override
  String get fdebtColDate => 'التاريخ';

  @override
  String get fdebtColLeft => 'المتبقي بعد ذلك';

  @override
  String get fdebtColNote => 'ملاحظة';

  @override
  String get fdebtCorrectionNote =>
      'تغيير المبلغ أو الحساب أو التاريخ يحفظ تصحيحًا. وتبقى النسخة الأصلية في السجل.';

  @override
  String get fdebtCurrencyLabel => 'العملة';

  @override
  String get fdebtCurrencyLocked => 'لا يمكن تغيير العملة بعد إنشاء الدين.';

  @override
  String fdebtDateLine(String date) {
    return 'منذ ⁨$date⁩';
  }

  @override
  String get fdebtDeleteBlocked =>
      'لا يمكن حذف دين له دفعات. حدّده كمسدَّد بدلًا من ذلك.';

  @override
  String get fdebtDeleteBody =>
      'الدين الذي ليس له دفعات يُزال. أما الذي له دفعات فلا يمكن حذفه؛ حدّده كمسدَّد بدلًا من ذلك.';

  @override
  String get fdebtDeleteConfirm => 'حذف الدين';

  @override
  String fdebtDeleteTitle(String person) {
    return 'حذف الدين مع ⁨$person⁩؟';
  }

  @override
  String get fdebtDirectionBorrowed => 'أموال اقترضتها';

  @override
  String get fdebtDirectionLent => 'أموال أقرضتها';

  @override
  String get fdebtDirectionLocked => 'لا يمكن تغيير الاتجاه بعد إنشاء الدين.';

  @override
  String get fdebtEmptyBorrowed => 'لا شيء مقترض. أضف دينًا عندما تقترض مالًا.';

  @override
  String get fdebtEmptyHint =>
      'لا ديون بعد. أضف دينًا عندما تُقرض أو تقترض مالًا؛ ثم تُنقص الدفعات ما تبقّى.';

  @override
  String get fdebtEmptyLent => 'لا شيء مُقرَض. أضف دينًا عندما تُقرض مالًا.';

  @override
  String get fdebtFieldAccountIn => 'مدفوع إلى حساب';

  @override
  String get fdebtFieldAccountOut => 'مدفوع من حساب';

  @override
  String fdebtFieldAmount(String currency) {
    return 'المبلغ (⁨$currency⁩)';
  }

  @override
  String get fdebtFieldDate => 'التاريخ';

  @override
  String get fdebtFieldDescription => 'سببه';

  @override
  String get fdebtFieldDirection => 'الاتجاه';

  @override
  String get fdebtFieldNote => 'ملاحظة';

  @override
  String get fdebtFieldPersonBorrowed => 'مقترض من';

  @override
  String get fdebtFieldPersonLent => 'مُقرَض إلى';

  @override
  String fdebtFieldRepayAmount(String currency) {
    return 'الدفعة (⁨$currency⁩)';
  }

  @override
  String get fdebtFigureLeft => 'المتبقي';

  @override
  String get fdebtFigureOriginal => 'الأصلي';

  @override
  String get fdebtFigurePaid => 'المدفوع';

  @override
  String get fdebtFilterAll => 'الكل';

  @override
  String get fdebtFilterLabel => 'إظهار الديون';

  @override
  String get fdebtFilterOpen => 'مفتوحة';

  @override
  String get fdebtFilterSettled => 'مسدَّدة';

  @override
  String get fdebtFormResize => 'توسيع اللوحة';

  @override
  String get fdebtFormTitleEdit => 'تعديل الدين';

  @override
  String get fdebtFormTitleNew => 'دين جديد';

  @override
  String get fdebtGoneBody => 'ربما حُذف على جهاز آخر.';

  @override
  String get fdebtGoneTitle => 'هذا الدين لم يعد موجودًا';

  @override
  String get fdebtGroupBorrowed => 'أموال اقترضتها';

  @override
  String get fdebtGroupLent => 'أموال أقرضتها';

  @override
  String get fdebtLeft => 'متبقٍّ';

  @override
  String fdebtLeftAfter(String amount) {
    return 'بقي ⁨$amount⁩ بعد هذه';
  }

  @override
  String get fdebtLentChoice => 'أقرضت';

  @override
  String get fdebtLoadError =>
      'تعذّرت قراءة الديون. لا يُعرض شيء بدلًا من رقم خاطئ.';

  @override
  String get fdebtLoadErrorTitle => 'تعذّر تحميل الديون';

  @override
  String get fdebtMarkEdited => 'معدّلة';

  @override
  String get fdebtMarkReversal => 'عكس';

  @override
  String get fdebtMarkReversed => 'معكوسة';

  @override
  String get fdebtMenuDelete => 'حذف الدين';

  @override
  String get fdebtMenuDeletePayment => 'حذف';

  @override
  String get fdebtMenuEdit => 'تعديل';

  @override
  String get fdebtMenuEditPayment => 'تعديل';

  @override
  String get fdebtMenuReminder => 'نسخ ملاحظة التذكير';

  @override
  String get fdebtMenuReopen => 'إعادة فتح';

  @override
  String get fdebtMenuReverse => 'عكس (مرتجع)';

  @override
  String get fdebtMenuSettle => 'تحديد كمسدَّد';

  @override
  String get fdebtNoAccount => 'بلا حساب';

  @override
  String get fdebtNoAccountRecord => 'لم يتغير أي حساب';

  @override
  String get fdebtNoMoney =>
      'إضافة دين لا تنقل أي مبلغ بين الحسابات. الدفعة وحدها تفعل ذلك.';

  @override
  String get fdebtNoPerson => 'بلا اسم';

  @override
  String get fdebtNoneShownBorrowed => 'لا ديون مقترضة تطابق هذا العرض.';

  @override
  String get fdebtNoneShownLent => 'لا ديون مُقرَضة تطابق هذا العرض.';

  @override
  String fdebtOfOriginal(String amount) {
    return 'من ⁨$amount⁩';
  }

  @override
  String get fdebtOpen => 'مفتوح';

  @override
  String get fdebtOptional => 'اختياري';

  @override
  String get fdebtOriginalBelowPaid =>
      'لا يمكن أن يكون المبلغ أقل مما سُدِّد بالفعل.';

  @override
  String fdebtOverpaidNote(String amount) {
    return 'دُفع زيادة بمقدار ⁨$amount⁩.';
  }

  @override
  String get fdebtOverpayAllow => 'سجّلها على أي حال كدفع زائد';

  @override
  String fdebtOverpayBlocked(String extra, String left) {
    return 'هذا أكثر بمقدار ⁨$extra⁩ من الـ⁨$left⁩ المتبقية. خفّض المبلغ، أو سجّله كدفع زائد.';
  }

  @override
  String fdebtPaidLine(int percent, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count دفعة',
      many: '$count دفعة',
      few: '$count دفعات',
      two: 'دفعتان',
      one: 'دفعة واحدة',
      zero: 'بلا دفعات',
    );
    return 'سُدِّد $percent بالمئة، $_temp0';
  }

  @override
  String fdebtPaymentSpoken(String date, String amount, String left) {
    return '⁨$date⁩: ⁨$amount⁩، بقي ⁨$left⁩ بعدها';
  }

  @override
  String fdebtPreviewAccount(String account, String change, String after) {
    return '⁨$account⁩: ⁨$change⁩، الرصيد بعد ذلك ⁨$after⁩';
  }

  @override
  String get fdebtPreviewEmpty => 'أدخل مبلغًا لترى ما سيتغير.';

  @override
  String get fdebtPreviewNoAccount => 'لم يُذكر حساب، لذا لا يتغير أي حساب.';

  @override
  String fdebtPreviewRemaining(String person, String before, String after) {
    return '⁨$person⁩: المتبقي الآن ⁨$before⁩، والمتبقي بعد هذه الدفعة ⁨$after⁩';
  }

  @override
  String get fdebtPreviewTitle => 'ما الذي يتغير';

  @override
  String get fdebtPreviewUnavailable =>
      'تعذّرت قراءة الأرصدة، لذا لا يُعرض أثر هذه الدفعة.';

  @override
  String fdebtRecordActions(String record) {
    return 'إجراءات ⁨$record⁩';
  }

  @override
  String get fdebtRecordHasReversal => 'لهذه الدفعة عكس. أبطل العكس أولًا.';

  @override
  String get fdebtRecordPayment => 'تسجيل دفعة';

  @override
  String get fdebtReminderHint =>
      'التذكير ملاحظة تُحفظ على هذا الجهاز. لا يُرسل شيء إلى أي شخص.';

  @override
  String fdebtReminderText(String person, String amount, String date) {
    return 'تذكير لـ⁨$person⁩: ما زال ⁨$amount⁩ مستحقًا منذ ⁨$date⁩.';
  }

  @override
  String get fdebtRepayTitleEdit => 'تعديل الدفعة';

  @override
  String get fdebtRepayTitleNew => 'تسجيل دفعة';

  @override
  String get fdebtRepaymentsEmpty => 'لا دفعات بعد.';

  @override
  String get fdebtRepaymentsError => 'تعذّرت قراءة الدفعات.';

  @override
  String get fdebtRepaymentsTitle => 'الدفعات';

  @override
  String get fdebtRestore => 'استعادة';

  @override
  String get fdebtReverseAlready => 'سبق عكس هذه الدفعة.';

  @override
  String fdebtReverseBody(String amount) {
    return 'دُفع ⁨$amount⁩ ولم يصل (ارتدّت الدفعة). يُضاف سجل معاكس مرتبط؛ ويبقى الاثنان في السجل ويعود الدين ليكبر.';
  }

  @override
  String get fdebtReverseConfirm => 'عكس';

  @override
  String get fdebtReverseOfReversal =>
      'لا يمكن عكس عملية عكس. سجّل دفعة جديدة بدلًا من ذلك.';

  @override
  String get fdebtReverseTitle => 'عكس هذه الدفعة؟';

  @override
  String get fdebtSave => 'حفظ';

  @override
  String fdebtSettleBody(String left) {
    return 'ما زال ⁨$left⁩ مستحقًا. تحديده كمسدَّد يوقف احتسابه كمستحق. وتبقى الدفعات في السجل.';
  }

  @override
  String get fdebtSettleConfirm => 'تحديد كمسدَّد';

  @override
  String get fdebtSettleTitle => 'تحديد هذا الدين كمسدَّد؟';

  @override
  String get fdebtSettled => 'مسدَّد';

  @override
  String fdebtSettledForgiven(String left) {
    return 'حُدد كمسدَّد وبقي ⁨$left⁩';
  }

  @override
  String get fdebtSortLabel => 'الترتيب حسب';

  @override
  String get fdebtSortLargest => 'الأكثر متبقيًا';

  @override
  String get fdebtSortNewest => 'الأحدث';

  @override
  String get fdebtSortOldest => 'الأقدم';

  @override
  String get fdebtTitle => 'الديون';

  @override
  String fdebtToastBelowZero(String account, String balance) {
    return '⁨$account⁩ تحت الصفر الآن: ⁨$balance⁩.';
  }

  @override
  String get fdebtToastCorrected =>
      'تم الحفظ كتصحيح. تبقى النسخة الأصلية في السجل.';

  @override
  String get fdebtToastCreated => 'تمت إضافة الدين.';

  @override
  String get fdebtToastDeleted => 'تم حذف الدين.';

  @override
  String get fdebtToastNoteSaved => 'تم حفظ الملاحظة.';

  @override
  String fdebtToastPaid(String amount, String account, String change) {
    return 'تم حفظ دفعة بمبلغ ⁨$amount⁩. ⁨$account⁩ ⁨$change⁩.';
  }

  @override
  String fdebtToastPaidNoAccount(String amount) {
    return 'تم حفظ دفعة بمبلغ ⁨$amount⁩. لم يتغير أي حساب.';
  }

  @override
  String get fdebtToastReminderCopied => 'تم نسخ ملاحظة التذكير.';

  @override
  String get fdebtToastReopened => 'أُعيد فتح الدين.';

  @override
  String get fdebtToastRestored => 'تمت استعادة الدفعة.';

  @override
  String get fdebtToastReversed => 'تم تسجيل العكس.';

  @override
  String get fdebtToastSaved => 'تم حفظ الدين.';

  @override
  String get fdebtToastSettled => 'تم تحديده كمسدَّد.';

  @override
  String get fdebtToastVoided => 'تم حذف الدفعة. وهي محفوظة في السجل.';

  @override
  String get fdebtTotalNet => 'الوضع الصافي';

  @override
  String get fdebtTotalOwedToYou => 'مستحق لك';

  @override
  String get fdebtTotalYouOwe => 'مستحق عليك';

  @override
  String fdebtTotalsSpoken(String owed, String owe, String net) {
    return 'مستحق لك ⁨$owed⁩. مستحق عليك ⁨$owe⁩. الصافي ⁨$net⁩.';
  }

  @override
  String get fdebtUndoVoidReason => 'تم التراجع';

  @override
  String fdebtVoidBody(String amount) {
    return '⁨$amount⁩.\n\nالحذف يُبطل الدفعة: تتوقف عن الاحتساب، ويُعاد حساب المتبقي من الدفعات الأخرى، وتبقى في السجل حيث يمكنك استعادتها.';
  }

  @override
  String get fdebtVoidConfirm => 'حذف';

  @override
  String get fdebtVoidReason => 'السبب';

  @override
  String get fdebtVoidTitle => 'حذف هذه الدفعة؟';

  @override
  String get frcptAdd => 'إضافة إيصال';

  @override
  String get frcptAddPickTitle => 'اختر صورة أو ملف PDF';

  @override
  String get frcptAllCategories => 'كل الفئات';

  @override
  String get frcptCancel => 'إلغاء';

  @override
  String get frcptChooseError => 'تعذّرت قراءة المعاملات.';

  @override
  String get frcptChooseNoMatch => 'لا توجد معاملة تطابق هذا البحث.';

  @override
  String get frcptChooseNone => 'لا توجد معاملات لإرفاق إيصال بها بعد.';

  @override
  String frcptChooseOption(String title, String date, String amount) {
    return '⁨$title⁩، ⁨$date⁩، ⁨$amount⁩';
  }

  @override
  String get frcptChooseSearch => 'ابحث في المعاملات';

  @override
  String get frcptChooseTitle => 'إرفاقه بأي معاملة؟';

  @override
  String get frcptDamaged => 'الملف تالف';

  @override
  String get frcptDamagedHelp => 'الملف المخزَّن ليس الملف الذي أُضيف.';

  @override
  String get frcptEmptyBody =>
      'تُحفظ هنا، على هذا الجهاز، الصور وملفات PDF التي ترفقها بمعاملة. أضف واحدًا، أو أرفق واحدًا أثناء تسجيل معاملة.';

  @override
  String get frcptEmptyTitle => 'لا إيصالات مخزَّنة';

  @override
  String get frcptExport => 'تصدير كل الإيصالات';

  @override
  String frcptExportFileName(DateTime date) {
    final intl.DateFormat dateDateFormat =
        intl.DateFormat('yyyy-MM-dd', localeName);
    final String dateString = dateDateFormat.format(date);

    return 'receipts-$dateString.zip';
  }

  @override
  String get frcptExportNone => 'لا توجد ملفات إيصالات للتصدير.';

  @override
  String get frcptExportTooBig =>
      'الإيصالات أكبر من أن تُصدَّر في ملف واحد. أزل بعضها، أو صدّر مجموعة أصغر.';

  @override
  String get frcptExporting => 'جارٍ التصدير...';

  @override
  String get frcptExportingReason => 'هناك تصدير قيد التجهيز بالفعل.';

  @override
  String frcptFileLine(String size) {
    return 'الملف: ⁨$size⁩';
  }

  @override
  String get frcptFilterCategory => 'الفئة';

  @override
  String get frcptFilterClear => 'مسح عوامل التصفية';

  @override
  String get frcptFilterFrom => 'من تاريخ';

  @override
  String get frcptFilterTo => 'إلى تاريخ';

  @override
  String get frcptLoadError => 'تعذّرت قراءة الإيصالات.';

  @override
  String get frcptLoadErrorTitle => 'تعذّر تحميل الإيصالات';

  @override
  String get frcptMenuOpen => 'عرض بالحجم الكامل';

  @override
  String get frcptMissing => 'الملف مفقود';

  @override
  String get frcptMissingHelp => 'الإيصال مسجَّل لكن ملفه ليس على هذا الجهاز.';

  @override
  String get frcptNoMatchBody => 'لا يوجد إيصال يطابق البحث وعوامل التصفية.';

  @override
  String get frcptNoMatchTitle => 'لا إيصالات مطابقة';

  @override
  String get frcptNoPreview => 'لا معاينة';

  @override
  String frcptOpen(String receipt) {
    return 'فتح بالحجم الكامل: ⁨$receipt⁩';
  }

  @override
  String get frcptPanelResize => 'توسيع اللوحة';

  @override
  String get frcptPdf => 'PDF';

  @override
  String get frcptRemove => 'إزالة';

  @override
  String frcptRemoveBody(String transaction) {
    return 'يُزال الإيصال من ⁨$transaction⁩. لا تتغير المعاملة.';
  }

  @override
  String get frcptRemoveConfirm => 'إزالة الإيصال';

  @override
  String get frcptRemoveTitle => 'إزالة هذا الإيصال؟';

  @override
  String get frcptRepair => 'إصلاح';

  @override
  String get frcptRepairFailed => 'أُضيف الملف، لكنه ما زال لا يطابق.';

  @override
  String get frcptRepairPickTitle => 'اختر ملف الإيصال الأصلي';

  @override
  String get frcptRepairWrongFile =>
      'هذا ليس الملف نفسه. اختر الصورة أو ملف PDF الأصلي.';

  @override
  String get frcptSaveCopy => 'حفظ نسخة';

  @override
  String get frcptSearch => 'ابحث في الإيصالات';

  @override
  String get frcptSearchClear => 'مسح البحث';

  @override
  String frcptSizeBytes(String value) {
    return '⁨$value⁩ بايت';
  }

  @override
  String frcptSizeGb(String value) {
    return '⁨$value⁩ غ.ب';
  }

  @override
  String frcptSizeKb(String value) {
    return '⁨$value⁩ ك.ب';
  }

  @override
  String frcptSizeMb(String value) {
    return '⁨$value⁩ م.ب';
  }

  @override
  String frcptStorage(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ملف إيصال تشغل ⁨$size⁩',
      many: '$count ملف إيصال تشغل ⁨$size⁩',
      few: '$count ملفات إيصالات تشغل ⁨$size⁩',
      two: 'ملفا إيصال يشغلان ⁨$size⁩',
      one: 'ملف إيصال واحد يشغل ⁨$size⁩',
      zero: 'لا ملفات إيصالات',
    );
    return '$_temp0';
  }

  @override
  String get frcptStorageError => 'تعذّرت قراءة المساحة المستخدمة.';

  @override
  String frcptTileActions(String title) {
    return 'إجراءات ⁨$title⁩';
  }

  @override
  String get frcptTileError => 'تعذّرت قراءته';

  @override
  String frcptTileSpoken(String title, String date, String amount) {
    return '⁨$title⁩، ⁨$date⁩، ⁨$amount⁩';
  }

  @override
  String get frcptTitle => 'الإيصالات';

  @override
  String get frcptToastAdded => 'تمت إضافة الإيصال.';

  @override
  String get frcptToastCopied => 'تم حفظ النسخة.';

  @override
  String frcptToastExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'صُدِّر $count إيصال.',
      many: 'صُدِّر $count إيصالًا.',
      few: 'صُدِّرت $count إيصالات.',
      two: 'صُدِّر إيصالان.',
      one: 'صُدِّر إيصال واحد.',
    );
    return '$_temp0';
  }

  @override
  String frcptToastExportedSkipped(int count, int skipped) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count إيصال',
      many: '$count إيصالًا',
      few: '$count إيصالات',
      two: 'إيصالان',
      one: 'إيصال واحد',
    );
    String _temp1 = intl.Intl.pluralLogic(
      skipped,
      locale: localeName,
      other: 'تعذّر تضمين $skipped لأن ملفاتها مفقودة أو تالفة.',
      many: 'تعذّر تضمين $skipped لأن ملفاتها مفقودة أو تالفة.',
      few: 'تعذّر تضمين $skipped لأن ملفاتها مفقودة أو تالفة.',
      two: 'تعذّر تضمين اثنين لأن ملفيهما مفقودان أو تالفان.',
      one: 'تعذّر تضمين واحد لأن ملفه مفقود أو تالف.',
    );
    return 'صُدِّر $_temp0. $_temp1';
  }

  @override
  String get frcptToastRemoved => 'تمت إزالة الإيصال.';

  @override
  String get frcptToastRepaired => 'عاد الملف.';

  @override
  String get frcptTooLarge =>
      'هذا الملف أكبر من 10 ميغابايت. اختر صورة أو ملف PDF أصغر.';

  @override
  String get frcptTransactionChanged =>
      'صُحّحت هذه المعاملة أو حُذفت. اختر نسختها الحالية.';

  @override
  String frcptViewerCounter(int index, int total, String date) {
    return '$index من $total، ⁨$date⁩';
  }

  @override
  String frcptViewerImage(String title) {
    return 'إيصال ⁨$title⁩';
  }

  @override
  String get frcptViewerNext => 'الإيصال التالي';

  @override
  String get frcptViewerNoPreview =>
      'لا يمكن عرض هذا الملف هنا. احفظ نسخة لفتحها في تطبيق آخر.';

  @override
  String get frcptViewerPrevious => 'الإيصال السابق';

  @override
  String frcptViewerTitle(String title) {
    return 'الإيصال: ⁨$title⁩';
  }

  @override
  String get frcptWrongType =>
      'اختر صورة (JPEG أو PNG أو WebP أو HEIC) أو ملف PDF.';

  @override
  String get fdashAddTransaction => 'إضافة معاملة';

  @override
  String get fdashAllAccounts => 'كل الحسابات';

  @override
  String fdashBarsSpoken(String income, String expense) {
    return 'الدخل ⁨$income⁩، الإنفاق ⁨$expense⁩';
  }

  @override
  String get fdashBudgetsClear => 'لا ميزانية تحتاج إلى انتباه.';

  @override
  String fdashBudgetsMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'و$count أخرى',
      many: 'و$count أخرى',
      few: 'و$count أخرى',
      two: 'واثنتان أخريان',
      one: 'وواحدة أخرى',
    );
    return '$_temp0';
  }

  @override
  String get fdashBudgetsNone =>
      'لا ميزانيات لهذا الشهر. ضع حدودًا لترى كيف تسير.';

  @override
  String fdashBudgetsOverall(String state, String spent, String budgeted) {
    return '⁨$state⁩: أُنفق ⁨$spent⁩ من ⁨$budgeted⁩';
  }

  @override
  String get fdashBudgetsTitle => 'الميزانيات';

  @override
  String get fdashBudgetsUnavailable => 'حالة الميزانية غير متاحة.';

  @override
  String fdashChangeLess(int percent) {
    return 'الإنفاق أقل بنسبة $percent% من الشهر الماضي.';
  }

  @override
  String fdashChangeMore(int percent) {
    return 'الإنفاق أعلى بنسبة $percent% من الشهر الماضي.';
  }

  @override
  String get fdashChangeNone => 'لا إنفاق في الشهر الماضي للمقارنة.';

  @override
  String get fdashChangeSame => 'الإنفاق مثل الشهر الماضي.';

  @override
  String get fdashCurrencyLabel => 'العملة';

  @override
  String get fdashDebtsNone => 'لا ديون مفتوحة بهذه العملة.';

  @override
  String fdashDebtsOpen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count دين مفتوح',
      many: '$count دينًا مفتوحًا',
      few: '$count ديون مفتوحة',
      two: 'دينان مفتوحان',
      one: 'دين مفتوح واحد',
    );
    return '$_temp0';
  }

  @override
  String get fdashDebtsTitle => 'الديون';

  @override
  String get fdashDebtsUnavailable => 'الديون غير متاحة.';

  @override
  String fdashDismissAlert(String name) {
    return 'إخفاء التنبيه الخاص بـ⁨$name⁩';
  }

  @override
  String fdashDonutSpoken(String list) {
    return 'الإنفاق حسب الفئة: ⁨$list⁩.';
  }

  @override
  String get fdashExpense => 'المنفق';

  @override
  String fdashGoalAmounts(String saved, String target) {
    return '⁨$saved⁩ من ⁨$target⁩';
  }

  @override
  String fdashGoalBarSpoken(String name, int percent) {
    return '⁨$name⁩: تم ادخار $percent بالمئة';
  }

  @override
  String fdashGoalLine(String name, int percent) {
    return '⁨$name⁩، $percent بالمئة';
  }

  @override
  String get fdashGoalsNone => 'لا أهداف ادخار مفتوحة.';

  @override
  String get fdashGoalsTitle => 'أهداف الادخار';

  @override
  String get fdashGoalsUnavailable => 'أهداف الادخار غير متاحة.';

  @override
  String get fdashIncome => 'الدخل';

  @override
  String fdashMonthEmpty(String month) {
    return 'لا سجلات في ⁨$month⁩.';
  }

  @override
  String fdashMonthTitle(String month) {
    return 'ملخص ⁨$month⁩';
  }

  @override
  String get fdashMonthUnavailable => 'إجماليات هذا الشهر غير متاحة.';

  @override
  String fdashMoreGoals(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'و$count هدف آخر',
      many: 'و$count هدفًا آخر',
      few: 'و$count أهداف أخرى',
      two: 'وهدفان آخران',
      one: 'وهدف واحد آخر',
    );
    return '$_temp0';
  }

  @override
  String get fdashNet => 'الصافي';

  @override
  String get fdashOther => 'أخرى';

  @override
  String get fdashOwedToYou => 'مستحق لك';

  @override
  String fdashPercent(int percent) {
    return '$percent%';
  }

  @override
  String fdashRate(int percent) {
    return 'ادّخرت $percent% من دخلك.';
  }

  @override
  String get fdashRateNone => 'لا دخل هذا الشهر، لذا لا يوجد معدل ادخار.';

  @override
  String get fdashRecentNone => 'لا معاملات بعد.';

  @override
  String get fdashRecentTitle => 'المعاملات الأخيرة';

  @override
  String get fdashRecentUnavailable => 'المعاملات الأخيرة غير متاحة.';

  @override
  String fdashSliceSpoken(String name, int percent) {
    return '⁨$name⁩ $percent بالمئة';
  }

  @override
  String get fdashSpendingNone => 'لا إنفاق هذا الشهر.';

  @override
  String get fdashSpendingTitle => 'الإنفاق حسب الفئة';

  @override
  String get fdashSpendingUnavailable => 'الإنفاق حسب الفئة غير متاح.';

  @override
  String get fdashUncategorised => 'بلا فئة';

  @override
  String get fdashUnknownCategory => 'فئة غير معروفة';

  @override
  String get fdashViewBudgets => 'عرض الميزانيات';

  @override
  String get fdashViewDebts => 'عرض الديون';

  @override
  String get fdashViewGoals => 'عرض الأهداف';

  @override
  String get fdashViewTransactions => 'كل المعاملات';

  @override
  String get fdashYouOwe => 'مستحق عليك';

  @override
  String get shubSearchLabel => 'ابحث في الإعدادات';

  @override
  String get shubSearchHint => 'ابحث في الإعدادات';

  @override
  String get shubSearchClear => 'مسح البحث';

  @override
  String shubNoMatchTitle(String query) {
    return 'لا يوجد إعداد يطابق \"⁨$query⁩\"';
  }

  @override
  String get shubNoMatchBody =>
      'جرّب كلمة أقصر، مثل السمة أو النسخ الاحتياطي أو التذكير.';

  @override
  String get shubNoMatchClear => 'إظهار كل الإعدادات';

  @override
  String get shubAppearanceRowTitle => 'السمة واللون المميز وحجم النص';

  @override
  String get shubKeywordsAppearance =>
      'المظهر السمة داكن فاتح الوضع اللون لون مميز حجم النص الخط الكثافة العرض appearance theme dark light mode colour color accent text size font density display';

  @override
  String get shubKeywordsNotifications =>
      'الإشعارات التنبيهات التذكيرات ساعات الهدوء الإذن notifications alerts reminders quiet hours permission';

  @override
  String get shubKeywordsEnergy =>
      'الطاقة مناطق التركيز وقت اليوم المخطط energy zones focus time of day planner';

  @override
  String get shubKeywordsSync =>
      'المزامنة الأجهزة اقتران الهاتف الحاسوب sync devices pair phone computer';

  @override
  String get shubKeywordsData =>
      'البيانات النسخ الاحتياطي الاستعادة الاستيراد التصدير ملف data backup restore import export file';

  @override
  String get shubMoreTitle => 'إعدادات أخرى';

  @override
  String shubMoreBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count إعداد آخر، مثل التصدير وسلامة قاعدة البيانات',
      many: '$count إعداداً آخر، مثل التصدير وسلامة قاعدة البيانات',
      few: '$count إعدادات أخرى، مثل التصدير وسلامة قاعدة البيانات',
      two: 'إعدادان آخران، مثل التصدير وسلامة قاعدة البيانات',
      one: 'إعداد واحد آخر، مثل التصدير وسلامة قاعدة البيانات',
      zero: 'لا إعدادات أخرى',
    );
    return '$_temp0';
  }

  @override
  String get shubMoreBodyOpen => 'معروضة أدناه. انقر مرة أخرى لإخفائها.';

  @override
  String get appearTitle => 'المظهر';

  @override
  String get appearBack => 'الرجوع إلى الإعدادات';

  @override
  String get appearIntro =>
      'هذه الخيارات تنطبق على هذا الجهاز فقط. يظهر التغيير فورًا.';

  @override
  String get appearLoading => 'جارٍ تحميل إعدادات مظهرك';

  @override
  String get appearLoadFailedTitle => 'تعذّرت قراءة مظهرك المحفوظ';

  @override
  String get appearLoadFailedBody =>
      'يستخدم TaskFlow الإعدادات الافتراضية حاليًا. بياناتك الأخرى لا تتأثر.';

  @override
  String get appearRetry => 'حاول مرة أخرى';

  @override
  String get appearThemeTitle => 'السمة';

  @override
  String get appearThemeBody => 'فاتحة، أو داكنة، أو اتباع هذا الجهاز.';

  @override
  String get appearThemeLabel => 'السمة';

  @override
  String get appearThemeLight => 'فاتحة';

  @override
  String get appearThemeDark => 'داكنة';

  @override
  String get appearThemeSystem => 'النظام';

  @override
  String get appearDensityTitle => 'الكثافة';

  @override
  String get appearDensityBody =>
      'تباعد الصفوف وعناصر التحكم على الحاسوب. تحتفظ الهواتف بأهداف لمس بالحجم الكامل. وتحتفظ قائمة المهام التي ضبطتها بنفسك بكثافتها.';

  @override
  String get appearDensityLabel => 'الكثافة';

  @override
  String get appearDensityComfortable => 'مريحة';

  @override
  String get appearDensityCompact => 'مضغوطة';

  @override
  String get appearTextTitle => 'حجم النص';

  @override
  String get appearTextBody =>
      'معامل مضاعفة لحجم النص الذي يستخدمه جهازك بالفعل.';

  @override
  String get appearTextLabel => 'حجم النص';

  @override
  String appearTextPercent(int percent) {
    return '$percent%';
  }

  @override
  String get appearAccentTitle => 'اللون المميز';

  @override
  String get appearAccentBody =>
      'يُستخدم للأزرار والتمييز والتقدم. نعدّله عند الحاجة ليبقى النص مقروءًا.';

  @override
  String get appearAccentTeal => 'أخضر مزرق';

  @override
  String get appearAccentCopper => 'نحاسي';

  @override
  String get appearAccentNavy => 'كحلي';

  @override
  String get appearAccentBlue => 'أزرق';

  @override
  String get appearAccentGreen => 'أخضر';

  @override
  String get appearAccentPurple => 'بنفسجي';

  @override
  String get appearAccentSlate => 'أردوازي';

  @override
  String appearAccentSelected(String name) {
    return '⁨$name⁩، محدد';
  }

  @override
  String get appearAccentCustomLabel => 'لون مخصص (hex)';

  @override
  String get appearAccentCustomHint => '#B8735A';

  @override
  String get appearAccentInvalid =>
      'استخدم ستة أرقام سداسية عشرية، مثل #B8735A.';

  @override
  String appearAccentAdjusted(String hex) {
    return 'عُدّل إلى ⁨$hex⁩ ليبقى النص عليه مقروءًا.';
  }

  @override
  String get appearPreviewTitle => 'معاينة';

  @override
  String get appearPreviewSemantic =>
      'معاينة للسمة وحجم النص واللون المميز الحاليين';

  @override
  String get appearPreviewHeading => 'مهامي';

  @override
  String get appearPreviewTask => 'خطّط للأسبوع';

  @override
  String get appearPreviewPrimary => 'أساسي';

  @override
  String get appearPreviewSecondary => 'ثانوي';

  @override
  String get appearReset => 'إعادة الضبط إلى الافتراضي';

  @override
  String get appearResetDone => 'عاد المظهر إلى الإعدادات الافتراضية.';

  @override
  String appearSummary(String theme, String density, int percent) {
    return 'السمة: ⁨$theme⁩. الكثافة: ⁨$density⁩. النص: $percent%.';
  }

  @override
  String get appearPaletteTitle => 'سمة الألوان';

  @override
  String get appearPaletteBody =>
      'ألوان التطبيق كله وخطوطه. يُطبَّق الوضع الفاتح أو الداكن واللون المميز فوقها.';

  @override
  String get appearPaletteLabel => 'سمة الألوان';

  @override
  String get appearPaletteGroupRecommended => 'موصى بها';

  @override
  String get appearPaletteGroupCalm => 'هادئة';

  @override
  String get appearPaletteGroupWarm => 'دافئة';

  @override
  String get appearPaletteGroupMinimal => 'بسيطة';

  @override
  String get appearPaletteGroupBold => 'جريء';

  @override
  String get appearPaletteGroupPrevious => 'مظاهر سابقة';

  @override
  String get appearPaletteGroveLine =>
      'أخضر دائم على ورق دافئ، مع إشارة برتقالية واحدة.';

  @override
  String get appearPaletteTidewaterLine =>
      'أزرق مخضرّ هادئ على النعناعي، المظهر المبني حتى الآن.';

  @override
  String get appearPaletteClassicLine => 'مظهر الكحلي والنحاسي الأول.';

  @override
  String get appearPaletteAlpineLedgerLine =>
      'أردوازي بارد وأزرق جليدي، مع علامة زعفرانية لليوم.';

  @override
  String get appearPaletteVelvetGraphiteLine =>
      'رمادي فحمي وبنفسجي رمادي، ناعم وراقٍ، مع لمسة مرجانية.';

  @override
  String get appearPaletteEmberMossLine =>
      'أخضر طحلبي على حجر دافئ، مع جمرة نحاسية واحدة.';

  @override
  String get appearPaletteKilnLine =>
      'طين الطوب المحروق على الرمل، مع الأخضر المريمي لما أُنجز.';

  @override
  String get appearPaletteEtchLine => 'رمادي فحمي دافئ وحبر، مع لون جمري واحد.';

  @override
  String get appearPaletteHeroLine =>
      'كحلي لوحة القيادة وأزرق ملكي، مع إشارة سماوية واحدة.';

  @override
  String appearPaletteRowLabel(String name, String character) {
    return '⁨$name⁩. ⁨$character⁩';
  }

  @override
  String get appearPaletteInUse => 'قيد الاستخدام';

  @override
  String get appearPaletteSampleTitle => 'اليوم';

  @override
  String get appearAccentThemeDefault => 'افتراضي السمة';

  @override
  String get kbdTitle => 'اختصارات لوحة المفاتيح';

  @override
  String get kbdRowTitle => 'اختصارات لوحة المفاتيح';

  @override
  String get kbdRowBody => 'كل تركيبات المفاتيح، قابلة للبحث.';

  @override
  String get kbdKeywords =>
      'اختصارات لوحة المفاتيح مفاتيح keyboard shortcuts keys hotkeys keybindings';

  @override
  String get kbdSearchHint => 'ابحث في الاختصارات';

  @override
  String get kbdSearchLabel => 'ابحث في الاختصارات';

  @override
  String get kbdSearchClear => 'مسح البحث';

  @override
  String get kbdClose => 'إغلاق';

  @override
  String get kbdHardwareNote =>
      'تحتاج الاختصارات إلى لوحة مفاتيح موصولة بهذا الجهاز.';

  @override
  String kbdNoMatchTitle(String query) {
    return 'لا يوجد اختصار يطابق \"⁨$query⁩\"';
  }

  @override
  String get kbdNoMatchBody => 'جرّب اسم مفتاح أو إجراء، مثل تراجع أو بحث.';

  @override
  String get kbdGroupGlobal => 'في كل مكان';

  @override
  String get kbdGroupList => 'القوائم والتفاصيل';

  @override
  String get kbdGroupEditor => 'النماذج والمحررات';

  @override
  String get kbdGroupTimer => 'المؤقت';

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
  String get kbdDescPalette => 'فتح البحث والأوامر';

  @override
  String get kbdDescCapture => 'إضافة مهمة بسرعة';

  @override
  String get kbdDescUndo => 'التراجع عن آخر إجراء';

  @override
  String get kbdDescShortcutsHelp => 'إظهار هذه القائمة';

  @override
  String get kbdDescEscape =>
      'إغلاق اللوحة أو الحوار أو المحرر المفتوح، أو مسح التحديد';

  @override
  String get kbdDescListNext => 'الانتقال إلى الصف التالي';

  @override
  String get kbdDescListPrevious => 'الانتقال إلى الصف السابق';

  @override
  String get kbdDescListExtend => 'توسيع التحديد أثناء الانتقال';

  @override
  String get kbdDescListFirst => 'القفز إلى الصف الأول';

  @override
  String get kbdDescListLast => 'القفز إلى الصف الأخير';

  @override
  String get kbdDescListToggle => 'تحديد الصف أو إلغاء تحديده';

  @override
  String get kbdDescListSelectAll => 'تحديد كل الصفوف';

  @override
  String get kbdDescListReorder => 'نقل الصف لأعلى أو لأسفل';

  @override
  String get kbdDescListDelete => 'حذف الصف أو التحديد';

  @override
  String get kbdDescDetailEdit => 'تعديل المهمة المفتوحة';

  @override
  String get kbdDescDetailComplete => 'إكمال المهمة المفتوحة أو إعادة فتحها';

  @override
  String get kbdDescDetailResize =>
      'تغيير حجم لوحة المهمة، بعد أن تصبح حافتها في التركيز';

  @override
  String get kbdDescReceiptStep => 'إظهار الإيصال السابق أو التالي';

  @override
  String get kbdDescGanttBar =>
      'على شريط في الخط الزمني: Alt مع السهم الأيسر أو الأيمن يحرّك يومه الأول، وShift مع السهم الأيسر أو الأيمن يحرّك يومه الأخير (السهم الأيسر أو الأيمن وحده يحرّك الشريط كله)';

  @override
  String get kbdDescWhiteboardUndo => 'السبّورة: تراجع';

  @override
  String get kbdDescWhiteboardRedo => 'السبّورة: إعادة';

  @override
  String get kbdDescWhiteboardDuplicate => 'السبّورة: تكرار التحديد';

  @override
  String get kbdDescFormSave => 'حفظ النموذج';

  @override
  String get kbdDescNoteLink => 'إضافة رابط في الملاحظة';

  @override
  String get kbdDescNoteSave => 'حفظ نسخة من الملاحظة';

  @override
  String get kbdDescKeypadDigits => 'كتابة الأرقام على لوحة أرقام المبلغ';

  @override
  String get kbdDescKeypadDecimal => 'كتابة الفاصلة العشرية';

  @override
  String get kbdDescKeypadBackspace => 'إزالة آخر رقم';

  @override
  String get kbdDescKeypadClear => 'مسح المبلغ';

  @override
  String get kbdDescPaletteMove => 'البحث: التنقل بين النتائج';

  @override
  String get kbdDescPaletteFilter => 'البحث: تبديل نوع النتائج';

  @override
  String get kbdDescPaletteOpen => 'البحث: فتح النتيجة المحددة';

  @override
  String get kbdDescPaletteComplete => 'البحث: إكمال المهمة المحددة';

  @override
  String get kbdDescInboxToday => 'صندوق الوارد: مستحقة اليوم';

  @override
  String get kbdDescInboxTomorrow => 'صندوق الوارد: مستحقة غدًا';

  @override
  String get kbdDescInboxDate => 'صندوق الوارد: اختيار تاريخ الاستحقاق';

  @override
  String get kbdDescInboxProject => 'صندوق الوارد: اختيار مشروع';

  @override
  String get kbdDescInboxPriority =>
      'صندوق الوارد: تحديد الأولوية، من 1 (الأعلى) إلى 5';

  @override
  String get kbdDescInboxSomeday => 'صندوق الوارد: النقل إلى «يومًا ما»';

  @override
  String get kbdDescInboxComplete => 'صندوق الوارد: إكمال';

  @override
  String get kbdDescInboxOpen => 'صندوق الوارد: فتح المهمة';

  @override
  String get kbdDescInboxSort => 'صندوق الوارد: فتح لوحة الفرز للصف';

  @override
  String get kbdDescRitualStep => 'الطقس اليومي: الخطوة السابقة أو التالية';

  @override
  String get helpTitle => 'المساعدة';

  @override
  String get helpRowTitle => 'مواضيع المساعدة';

  @override
  String get helpRowBody => 'كيف يعمل كل جزء من TaskFlow.';

  @override
  String get helpKeywords =>
      'مساعدة دليل كيف مواضيع شرح أسئلة شائعة help guide how to topics manual faq';

  @override
  String get helpBack => 'الرجوع إلى الإعدادات';

  @override
  String get helpBackToTopics => 'كل المواضيع';

  @override
  String get helpSearchHint => 'ابحث في المساعدة';

  @override
  String get helpSearchLabel => 'ابحث في المساعدة';

  @override
  String get helpSearchClear => 'مسح البحث';

  @override
  String helpNoMatchTitle(String query) {
    return 'لا يوجد موضوع مساعدة يطابق \"⁨$query⁩\"';
  }

  @override
  String get helpNoMatchBody =>
      'جرّب كلمة واحدة، مثل نسخ احتياطي أو تذكير أو عادة.';

  @override
  String get helpNoMatchClear => 'إظهار كل المواضيع';

  @override
  String get helpListLabel => 'مواضيع المساعدة';

  @override
  String helpOpenScreen(String screen) {
    return 'فتح ⁨$screen⁩';
  }

  @override
  String helpVersionLine(String version, String build) {
    return 'الإصدار ⁨$version⁩، البناء ⁨$build⁩';
  }

  @override
  String get helpVersionUnavailable => 'معلومات الإصدار غير متاحة.';

  @override
  String get helpShortcutsTitle => 'اختصارات لوحة المفاتيح';

  @override
  String get helpShortcutsBody =>
      'كل تركيبة مفاتيح يفهمها التطبيق، مجمّعة حسب مكان عملها.';

  @override
  String get helpShortcutsOpen => 'إظهار الاختصارات';

  @override
  String get helpGroupStart => 'البدء';

  @override
  String get helpGroupTasks => 'المهام والتخطيط';

  @override
  String get helpGroupLife => 'العادات والأهداف والعافية';

  @override
  String get helpGroupNotes => 'الملاحظات';

  @override
  String get helpGroupMoney => 'المال';

  @override
  String get helpGroupData => 'بياناتك وإعداداتك';

  @override
  String get helpTopicLocalTitle => 'أين توجد بياناتك';

  @override
  String get helpTopicLocalBody =>
      'كل ما تدخله يُخزَّن في قاعدة بيانات على هذا الجهاز. يعمل TaskFlow دون اتصال بالإنترنت، ولا يُرسل شيء إلى أي مكان ما لم تشغّل المزامنة بنفسك. انسخ بياناتك احتياطيًا من الإعدادات حتى لا يعني فقدان الجهاز فقدان عملك.';

  @override
  String get helpTopicTodayTitle => 'اليوم';

  @override
  String get helpTopicTodayBody =>
      'تجمع صفحة اليوم ما يحين موعده الآن وما تأخّر وما خططت له لليوم. أكمل المهمة من مربع التأشير، وافتحها لترى تفاصيلها، ودع القائمة تتقلص مع مرور اليوم.';

  @override
  String get helpTopicCaptureTitle => 'الإضافة السريعة';

  @override
  String get helpTopicCaptureBody =>
      'اضغط Ctrl+N، أو استخدم زر «جديد»، لإضافة مهمة في ثوانٍ. اكتب العنوان، وإن شئت كلمات مثل تاريخ أو أولوية؛ وتعرض الشارات تحت الحقل ما فُهم. المهام الجديدة التي بلا مشروع تصل إلى صندوق الوارد.';

  @override
  String get helpTopicSearchTitle => 'البحث والأوامر';

  @override
  String get helpTopicSearchBody =>
      'اضغط Ctrl+K للبحث في المهام والملاحظات والمشاريع ولتشغيل أوامر مثل تبديل السمة أو فتح شاشة. وعلى الهاتف، استخدم زر البحث في الشريط السفلي.';

  @override
  String get helpTopicTasksTitle => 'المهام: قائمة ولوحة وجدول';

  @override
  String get helpTopicTasksBody =>
      'يمكن عرض المهام كقائمة، أو لوحة بأعمدة حسب الحالة، أو جدول يمكنك تعديله في مكانه. تُحفظ عوامل التصفية والفرز والتجميع للمرة القادمة. حدّد عدة صفوف لتغييرها معًا، واستخدم «تراجع» إن غيّرت رأيك.';

  @override
  String get helpTopicProjectsTitle => 'المشاريع والمجالات والوسوم';

  @override
  String get helpTopicProjectsBody =>
      'تجمع المشاريع المهام التي تنتمي إلى نتيجة واحدة؛ وتجمع المجالات المشاريع حسب جانب من حياتك؛ وتقطع الوسوم الاثنين معًا. افتح مشروعًا لترى مهامه وتقدمه، وأدِر الوسوم من صفحة الوسوم.';

  @override
  String get helpTopicRepeatTitle => 'المهام المتكررة والتذكيرات';

  @override
  String get helpTopicRepeatBody =>
      'أعطِ مهمة قاعدة تكرار فتظهر كل مرة عند موعدها؛ وإيقاف القاعدة يُبقي المهمة التي لديك. تُطلق التذكيرات في الوقت الذي تحدده، مع ساعات الهدوء وإزاحة افتراضية في إعدادات الإشعارات.';

  @override
  String get helpTopicCalendarTitle => 'التقويم والخطة اليومية';

  @override
  String get helpTopicCalendarBody =>
      'يعرض التقويم مهامك بالأسبوع أو الشهر. وتوزّع الخطة اليومية اليوم في كتل زمنية، وتخبر مناطق الطاقة المخطِّط بالأوقات التي تنجز فيها أفضل عمل مركّز.';

  @override
  String get helpTopicFocusTitle => 'مؤقت التركيز';

  @override
  String get helpTopicFocusBody =>
      'ابدأ جلسة تركيز على مهمة، وأنهِ المرحلة، وخذ الاستراحة. تُحفظ الجلسات في سجل التركيز، ويبقى مؤقت صغير ظاهرًا أثناء تنقلك في التطبيق.';

  @override
  String get helpTopicHabitsTitle => 'العادات والروتين';

  @override
  String get helpTopicHabitsBody =>
      'تتبّع العادات بالسلاسل والتحديات، واتبع روتينًا يوميًا بالترتيب. علّم العادة في كل يوم تُنجز فيه؛ ويُسجَّل اليوم المتخطّى كتخطٍّ لا كفشل.';

  @override
  String get helpTopicWellnessTitle => 'العافية';

  @override
  String get helpTopicWellnessBody =>
      'سجّل مزاجك ونومك وامتنانك وماءك وخطواتك، واقرأ التقرير الأسبوعي الذي يضعها جنبًا إلى جنب. تبقى الإدخالات على جهازك مثل كل شيء آخر.';

  @override
  String get helpTopicGoalsTitle => 'الأهداف والمعالم';

  @override
  String get helpTopicGoalsBody =>
      'تحتوي الأهداف على نتائج رئيسية يمكنك قياسها؛ وتعلّم المعالم التواريخ المهمة في الطريق. وتساعدك المراجعة الأسبوعية على النظر إلى الأسبوع واختيار ما يأتي بعده.';

  @override
  String get helpTopicNotesTitle => 'الملاحظات وقائمة القراءة';

  @override
  String get helpTopicNotesBody =>
      'يمكن للملاحظات أن ترتبط بالمهام وببعضها، وتحتفظ بنسخ سابقة يمكنك استعادتها. وتحتفظ قائمة القراءة بالمقالات والكتب التي تريد الوصول إليها.';

  @override
  String get helpTopicFinanceTitle => 'المالية';

  @override
  String get helpTopicFinanceBody =>
      'سجّل الحسابات والمعاملات والتحويلات، وضع ميزانيات، وادّخر لأهداف، وتتبّع الديون. المبلغ المسجَّل لا يُعدَّل بصمت أبدًا: تصحّحه أو تعكسه أو تُبطله، ويُظهر السجل ما حدث.';

  @override
  String get helpTopicBackupTitle => 'النسخ الاحتياطي ونقل بياناتك';

  @override
  String get helpTopicBackupBody =>
      'انسخ احتياطيًا الآن، وشغّل النسخ الاحتياطي التلقائي، وصدّر نسخة إلى مكان تختاره، واستعد من نسخة احتياطية بعد التحقق مما تحتويه. تُنشئ الاستعادة نسخة أمان من بياناتك الحالية أولًا.';

  @override
  String get helpTopicSyncTitle => 'مزامنة الأجهزة';

  @override
  String get helpTopicSyncBody =>
      'اقرن هذا الجهاز بجهاز آخر لإبقاء البيانات نفسها على كليهما. الاقتران وحالة كل جهاز في صفحة المزامنة.';

  @override
  String get helpTopicAppearanceTitle => 'المظهر';

  @override
  String get helpTopicAppearanceBody =>
      'اختر فاتحًا أو داكنًا أو إعداد الجهاز، وتباعدًا مريحًا أو مضغوطًا، وحجم النص، ولونًا مميزًا. تنطبق هذه الخيارات على هذا الجهاز فقط.';

  @override
  String get dbhTitle => 'سلامة قاعدة البيانات';

  @override
  String get dbhBack => 'الرجوع إلى الإعدادات';

  @override
  String get dbhRowTitle => 'سلامة قاعدة البيانات';

  @override
  String get dbhRowBody => 'الحجم والمحتويات وفحص التلف';

  @override
  String get dbhKeywords =>
      'قاعدة البيانات سلامة فحص تلف ضغط الحجم التخزين الصفوف تشخيص database health integrity check damage vacuum compact size storage rows diagnostics';

  @override
  String get dbhIntro =>
      'نظرة على الملف الذي يحمل بياناتك. لا شيء في هذه الصفحة يغيّر مهامك أو ملاحظاتك أو مبالغك.';

  @override
  String get dbhHelpTitle => 'سلامة قاعدة البيانات';

  @override
  String get dbhHelpBody =>
      'تعرض سلامة قاعدة البيانات حجم المخزَّن، وتفحص الملف بحثًا عن تلف، وتضغطه عندما يكون ذلك آمنًا. انسخ بياناتك احتياطيًا أولًا إذا أبلغ الفحص عن مشكلة.';

  @override
  String get dbhRetry => 'حاول مرة أخرى';

  @override
  String get dbhOverviewTitle => 'قاعدة البيانات هذه';

  @override
  String dbhSchemaLine(int version) {
    return 'إصدار قاعدة البيانات $version';
  }

  @override
  String dbhSizeLine(String size) {
    return 'حجم الملف: ⁨$size⁩';
  }

  @override
  String get dbhSizeUnknown => 'حجم الملف: غير معروف';

  @override
  String get dbhOverviewFailedTitle => 'تعذّرت قراءة تفاصيل قاعدة البيانات';

  @override
  String get dbhOverviewFailedBody =>
      'حاول مرة أخرى. إذا تكرر الأمر، فانسخ بياناتك احتياطيًا من «البيانات والنسخ الاحتياطي».';

  @override
  String get dbhContentsTitle => 'ما هو مخزَّن';

  @override
  String get dbhContentsLoading => 'جارٍ عدّ المخزَّن';

  @override
  String get dbhContentsEmpty => 'لا شيء مخزَّن بعد.';

  @override
  String dbhContentsRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count عنصر',
      many: '$count عنصرًا',
      few: '$count عناصر',
      two: 'عنصران',
      one: 'عنصر واحد',
    );
    return '$_temp0';
  }

  @override
  String dbhContentsDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count عنصر محذوف محفوظة للمزامنة',
      many: '$count عنصرًا محذوفًا محفوظة للمزامنة',
      few: '$count عناصر محذوفة محفوظة للمزامنة',
      two: 'عنصران محذوفان محفوظان للمزامنة',
      one: 'عنصر محذوف واحد محفوظ للمزامنة',
    );
    return '$_temp0';
  }

  @override
  String get dbhContentsFailedTitle => 'تعذّر عدّ المخزَّن';

  @override
  String get dbhContentsFailedBody =>
      'حاول مرة أخرى. بقية هذه الصفحة ما زالت تعمل.';

  @override
  String get dbhGroupTasks => 'المهام';

  @override
  String get dbhGroupOrganise => 'المشاريع والمجالات والأهداف';

  @override
  String get dbhGroupTime => 'التركيز والتخطيط';

  @override
  String get dbhGroupHabits => 'العادات والروتين';

  @override
  String get dbhGroupWellness => 'العافية';

  @override
  String get dbhGroupNotes => 'الملاحظات والقراءة';

  @override
  String get dbhGroupMoney => 'المال والإيصالات';

  @override
  String get dbhGroupSystem => 'الإعدادات وسجلات المزامنة';

  @override
  String get dbhGroupOther => 'أخرى';

  @override
  String get dbhBackupTitle => 'النسخ الاحتياطي';

  @override
  String get dbhBackupNow => 'انسخ احتياطيًا الآن';

  @override
  String get dbhBackupBusy => 'جارٍ النسخ الاحتياطي';

  @override
  String get dbhBackupDone => 'تم إنشاء النسخة الاحتياطية.';

  @override
  String get dbhBackupFailed =>
      'تعذّر إنشاء النسخة الاحتياطية. تأكد من وجود مساحة فارغة، ثم حاول مرة أخرى.';

  @override
  String get dbhBackupStatusFailedTitle => 'تعذّر البحث عن آخر نسخة احتياطية';

  @override
  String get dbhCheckTitle => 'فحص التلف';

  @override
  String get dbhCheckBody =>
      'يفحص الملف كله بحثًا عن تلف، وعن عناصر تشير إلى شيء لم يعد موجودًا. قد يستغرق وقتًا في قاعدة بيانات كبيرة.';

  @override
  String get dbhCheckRun => 'تشغيل الفحص';

  @override
  String get dbhCheckRunAgain => 'تشغيل الفحص مرة أخرى';

  @override
  String dbhCheckRunning(int done, int total) {
    return 'جارٍ الفحص، الخطوة $done من $total';
  }

  @override
  String get dbhCheckBusyLabel => 'جارٍ فحص قاعدة البيانات';

  @override
  String get dbhCheckHealthy => 'لم تُكتشف أي مشكلات.';

  @override
  String dbhCheckStructure(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'في الملف $count مشكلة.',
      many: 'في الملف $count مشكلة.',
      few: 'في الملف $count مشكلات.',
      two: 'في الملف مشكلتان.',
      one: 'في الملف مشكلة واحدة.',
    );
    return '$_temp0 انسخ بياناتك احتياطيًا الآن، ثم أعد تشغيل TaskFlow. وإذا بقيت المشكلة، فاستعد من نسخة احتياطية.';
  }

  @override
  String dbhCheckLinks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count عنصر يشير إلى شيء لم يعد موجودًا.',
      many: '$count عنصرًا يشير إلى شيء لم يعد موجودًا.',
      few: '$count عناصر تشير إلى شيء لم يعد موجودًا.',
      two: 'عنصران يشيران إلى شيء لم يعد موجودًا.',
      one: 'عنصر واحد يشير إلى شيء لم يعد موجودًا.',
    );
    return '$_temp0';
  }

  @override
  String dbhCheckLinksIn(String groups) {
    return 'المتأثر: ⁨$groups⁩';
  }

  @override
  String get dbhCheckLinksAdvice =>
      'يواصل TaskFlow العمل، لكن قد لا تظهر هذه العناصر. انسخ بياناتك احتياطيًا الآن.';

  @override
  String get dbhCheckFailedTitle => 'تعذّر إنهاء الفحص';

  @override
  String get dbhCheckFailedBody =>
      'حاول مرة أخرى. إذا استمر الفشل فقد يكون الملف تالفًا، فانسخ بياناتك احتياطيًا.';

  @override
  String get dbhCompactTitle => 'ضغط الملف';

  @override
  String get dbhCompactBody =>
      'يُرجع المساحة التي تركتها العناصر المحذوفة. لا تتغير بياناتك. لا يُعرض إلا بعد فحص لم يجد مشكلات.';

  @override
  String get dbhCompactRun => 'اضغط الآن';

  @override
  String get dbhCompactNeedsCheck => 'شغّل الفحص أولًا.';

  @override
  String get dbhCompactProblems => 'لا يُعرض ما دام الفحص يبلّغ عن مشكلات.';

  @override
  String get dbhCompactBusy =>
      'هناك نسخ احتياطي أو استيراد أو استعادة قيد التشغيل.';

  @override
  String get dbhCompactConfirmTitle => 'ضغط قاعدة البيانات؟';

  @override
  String get dbhCompactConfirmBody =>
      'يعيد هذا كتابة ملف قاعدة البيانات ويحتاج إلى مساحة فارغة بقدر الملف نفسه تقريبًا. أبقِ TaskFlow مفتوحًا حتى ينتهي.';

  @override
  String get dbhCompactConfirm => 'ضغط';

  @override
  String get dbhCompactCancel => 'إلغاء';

  @override
  String get dbhCompactRunning => 'جارٍ ضغط قاعدة البيانات';

  @override
  String get dbhCompactDone => 'تم ضغط قاعدة البيانات.';

  @override
  String get dbhCompactFailed => 'تعذّر ضغط قاعدة البيانات. لم يتغير شيء.';

  @override
  String get aboutTitle => 'حول TaskFlow';

  @override
  String get aboutBack => 'الرجوع إلى الإعدادات';

  @override
  String get aboutRowTitle => 'حول TaskFlow';

  @override
  String get aboutRowBody => 'الإصدار والتراخيص والتشخيص';

  @override
  String get aboutKeywords =>
      'حول الإصدار البناء التراخيص الشكر التشخيص التحديثات المنصة about version build licences licenses credits diagnostics updates platform';

  @override
  String get aboutVersion => 'الإصدار';

  @override
  String get aboutBuild => 'البناء';

  @override
  String get aboutPlatform => 'المنصة';

  @override
  String get aboutSchema => 'إصدار قاعدة البيانات';

  @override
  String get aboutUnavailable => 'غير متاح';

  @override
  String get aboutOsWindows => 'Windows';

  @override
  String get aboutOsLinux => 'Linux';

  @override
  String get aboutOsMac => 'macOS';

  @override
  String get aboutOsAndroid => 'Android';

  @override
  String get aboutOsOther => 'أخرى';

  @override
  String get aboutLoadFailedTitle => 'تعذّرت قراءة تفاصيل الإصدار';

  @override
  String get aboutLoadFailedBody =>
      'حاول مرة أخرى. بقية هذه الصفحة ما زالت تعمل.';

  @override
  String get aboutRetry => 'حاول مرة أخرى';

  @override
  String get aboutUpdatesTitle => 'التحديثات';

  @override
  String get aboutUpdatesDesktop =>
      'يُثبَّت TaskFlow لنظام Windows من حزمة التثبيت. يسأل الفحص صفحة الإصدارات عن وجود إصدار أحدث. لا يُنزَّل أي شيء إلا إذا اخترت ذلك.';

  @override
  String get aboutUpdatesAndroid =>
      'يُثبَّت TaskFlow لنظام Android من ملف APK. يسأل الفحص صفحة الإصدارات عن وجود إصدار أحدث. لا يُنزَّل أي شيء إلا إذا اخترت ذلك.';

  @override
  String get aboutUpdatesCheck => 'التحقق من وجود تحديثات';

  @override
  String get aboutLicencesTitle => 'التراخيص';

  @override
  String get aboutLicencesBody =>
      'البرمجيات مفتوحة المصدر والخطوط التي بُني بها TaskFlow.';

  @override
  String get aboutLicencesOpen => 'عرض التراخيص';

  @override
  String get aboutCredits =>
      'الخطوط: Inter, Tinos, Newsreader, Figtree, Fraunces, Instrument Sans, Sora, Big Shoulders Display, Noto Naskh Arabic، بموجب رخصة SIL Open Font License 1.1.';

  @override
  String get aboutDiagTitle => 'التشخيص';

  @override
  String get aboutDiagBody =>
      'ينسخ تفاصيل الإصدار والمنصة وقاعدة البيانات لتتمكن من مشاركتها عند طلب المساعدة. لا يحتوي على أي من مهامك أو ملاحظاتك أو مبالغك.';

  @override
  String get aboutDiagCopy => 'نسخ التشخيص';

  @override
  String get aboutDiagCopied => 'تم نسخ التشخيص.';

  @override
  String get aboutDiagFailed => 'تعذّر نسخ التشخيص.';

  @override
  String aboutDiagText(String version, String build, String platform,
      String schema, String size) {
    return 'TaskFlow ⁨$version⁩ (البناء ⁨$build⁩)\nالمنصة: ⁨$platform⁩\nإصدار قاعدة البيانات: ⁨$schema⁩\nحجم قاعدة البيانات: ⁨$size⁩';
  }

  @override
  String get sysstMigratingTitle => 'جارٍ تجهيز بياناتك';

  @override
  String get sysstMigratingBody =>
      'يحدّث TaskFlow بياناتك. قد يستغرق هذا دقيقة. أبقِ التطبيق مفتوحًا.';

  @override
  String get sysstMigratingLabel => 'جارٍ فتح قاعدة البيانات';

  @override
  String get sysstCorruptTitle => 'لا يستطيع TaskFlow قراءة قاعدة بياناته';

  @override
  String get sysstCorruptBody =>
      'يبدو ملف قاعدة البيانات تالفًا. لم يُحذف شيء. يمكنك استعادة بياناتك من نسخة احتياطية، أو البدء بقاعدة بيانات فارغة مع إبقاء الملف التالف جانبًا.';

  @override
  String sysstBackupsFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'عُثر على $count نسخة احتياطية في مجلد النسخ الاحتياطي.',
      many: 'عُثر على $count نسخة احتياطية في مجلد النسخ الاحتياطي.',
      few: 'عُثر على $count نسخ احتياطية في مجلد النسخ الاحتياطي.',
      two: 'عُثر على نسختين احتياطيتين في مجلد النسخ الاحتياطي.',
      one: 'عُثر على نسخة احتياطية واحدة في مجلد النسخ الاحتياطي.',
      zero: 'لم يُعثر على نسخ احتياطية في مجلد النسخ الاحتياطي.',
    );
    return '$_temp0';
  }

  @override
  String get sysstBackupsUnknown => 'تعذّرت قراءة مجلد النسخ الاحتياطي.';

  @override
  String get sysstRestoreAction => 'الاستعادة من نسخة احتياطية';

  @override
  String get sysstRestoreHint =>
      'يضع الملف التالف جانبًا، ثم يفتح «البيانات والنسخ الاحتياطي» لتختار نسخة احتياطية.';

  @override
  String get sysstFreshAction => 'البدء بقاعدة بيانات فارغة';

  @override
  String get sysstFreshConfirmTitle => 'البدء بقاعدة بيانات فارغة؟';

  @override
  String get sysstFreshConfirmBody =>
      'يُحفظ الملف التالف بجانب قاعدة البيانات الجديدة، ولا يُحذف. أي شيء ليس في نسخة احتياطية يبقى في ذلك الملف وحده.';

  @override
  String get sysstFreshConfirm => 'البدء فارغًا';

  @override
  String get sysstCancel => 'إلغاء';

  @override
  String get sysstRetry => 'حاول مرة أخرى';

  @override
  String get sysstRecovering => 'جارٍ وضع الملف التالف جانبًا';

  @override
  String get sysstRecoverFailed =>
      'تعذّر نقل الملف التالف. أغلق أي نسخة أخرى من TaskFlow وحاول مرة أخرى.';

  @override
  String get sysstFullTitle => 'نفدت مساحة التخزين على هذا الجهاز';

  @override
  String get sysstFullBody =>
      'لا يستطيع TaskFlow فتح البيانات أو حفظها حتى تتوفر مساحة. حرّر بعض المساحة ثم حاول مرة أخرى.';

  @override
  String get sysstFullBannerTitle => 'تعذّر حفظ التغييرات';

  @override
  String get sysstFullBannerBody =>
      'نفدت مساحة التخزين على هذا الجهاز، لذا لا يستطيع TaskFlow حفظ أي شيء الآن. حرّر بعض المساحة ثم تحقق مرة أخرى.';

  @override
  String get sysstFullCheck => 'تحقق مرة أخرى';

  @override
  String get sysstFullStill =>
      'ما زالت لا توجد مساحة للحفظ. حرّر بعض المساحة وتحقق مرة أخرى.';

  @override
  String get sysstFullOk => 'عاد الحفظ يعمل.';

  @override
  String get sysstFullHealth => 'سلامة قاعدة البيانات';

  @override
  String get exportTitle => 'تصدير بياناتك';

  @override
  String get exportIntro =>
      'احفظ نسخة من بياناتك كملف. لا يغادر شيء هذا الجهاز ما لم تختر أنت مكان الحفظ.';

  @override
  String exportLast(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'آخر تصدير: $dateString';
  }

  @override
  String get exportRowTitle => 'تصدير بياناتك';

  @override
  String get exportRowBody =>
      'احفظ نسخة بصيغة JSON أو ملف تقويم أو جداول بيانات';

  @override
  String get exportOverviewLoading => 'جارٍ فحص ما يمكنك تصديره';

  @override
  String get exportOverviewErrorTitle => 'تعذّر فحص بياناتك';

  @override
  String get exportOverviewErrorBody => 'لم يتغير شيء. حاول مرة أخرى.';

  @override
  String get exportRetry => 'حاول مرة أخرى';

  @override
  String get exportEmptyTitle => 'لا شيء للتصدير بعد';

  @override
  String get exportEmptyBody =>
      'أضف بعض المهام أو الملاحظات أو السجلات، ثم عُد.';

  @override
  String get exportSectionEverything => 'كل شيء';

  @override
  String get exportSectionCalendar => 'التقويم';

  @override
  String get exportSectionSpreadsheets => 'جداول البيانات';

  @override
  String get exportJsonTitle => 'كل بياناتك';

  @override
  String get exportJsonBody =>
      'كل مهمة ومشروع وعادة وملاحظة وسجل مالي في ملف واحد، كنسخة يمكنك الاحتفاظ بها. العناصر المحذوفة لا تُضمَّن.';

  @override
  String get exportJsonIncludeDeleted => 'تضمين العناصر المحذوفة';

  @override
  String get exportButtonJson => 'تصدير كل البيانات';

  @override
  String get exportIcsTitle => 'الجدول الزمني';

  @override
  String get exportIcsBody =>
      'المهام المجدولة والكتل الزمنية وتواريخ الاستحقاق كأحداث تقويم، لأي تطبيق تقويم. تُكتب الأوقات كساعات محلية، فتبقى في الساعة نفسها أينما فتحتها.';

  @override
  String exportIcsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count حدث',
      many: '$count حدثًا',
      few: '$count أحداث',
      two: 'حدثان',
      one: 'حدث واحد',
    );
    return '$_temp0';
  }

  @override
  String get exportIcsDueWord => 'الاستحقاق';

  @override
  String get exportButtonIcs => 'تصدير الجدول الزمني';

  @override
  String get exportCsvIntro =>
      'ملف واحد لكل نوع من السجلات، لفتحه في جدول بيانات. النص الذي يبدأ بـ = أو + أو - أو @ يُحفظ مع فاصلة عليا في بدايته ليعرضه جدول البيانات كنص ولا ينفّذه أبدًا.';

  @override
  String get exportCsvBom =>
      'إضافة علامة ترتيب البايت (تساعد Excel على عرض علامات التشكيل واللغات الأخرى)';

  @override
  String get exportCsvTasks => 'المهام';

  @override
  String get exportCsvProjects => 'المشاريع';

  @override
  String get exportCsvHabits => 'العادات';

  @override
  String get exportCsvNotes => 'الملاحظات';

  @override
  String get exportCsvTransactions => 'السجلات المالية';

  @override
  String exportCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count عنصر',
      many: '$count عنصرًا',
      few: '$count عناصر',
      two: 'عنصران',
      one: 'عنصر واحد',
    );
    return '$_temp0';
  }

  @override
  String exportButtonCsv(String name) {
    return 'تصدير ⁨$name⁩';
  }

  @override
  String get exportBusyReason => 'هناك تصدير أو نسخ احتياطي آخر قيد التشغيل';

  @override
  String get exportNothingReason => 'لا شيء للتصدير';

  @override
  String exportRunningTitle(String name) {
    return 'جارٍ التصدير: ⁨$name⁩';
  }

  @override
  String get exportStarting => 'جارٍ البدء';

  @override
  String exportProgressCaption(int done, int total) {
    return 'الخطوة $done من $total';
  }

  @override
  String get exportSavingCaption => 'اختر مكان حفظ الملف';

  @override
  String get exportCancel => 'إلغاء التصدير';

  @override
  String exportSaved(String fileName, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count عنصر',
      many: '$count عنصرًا',
      few: '$count عناصر',
      two: 'عنصرين',
      one: 'عنصر واحد',
    );
    return 'تم حفظ ⁨$fileName⁩ مع $_temp0.';
  }

  @override
  String get exportCancelledNotice => 'أُلغي التصدير. لم يُكتب أي ملف.';

  @override
  String get exportNothingNotice =>
      'لم يكن هناك ما يُصدَّر، لذا لم يُكتب أي ملف.';

  @override
  String get exportFailedNotice =>
      'لم يكتمل التصدير ولم يُكتب أي ملف. حاول مرة أخرى.';

  @override
  String onboardStepOf(int step, int total) {
    return 'الخطوة $step من $total';
  }

  @override
  String onboardChoicesMade(int made, int total) {
    return 'تم اتخاذ $made من $total خيارات';
  }

  @override
  String get onboardLookTitle => 'اختر مظهرًا';

  @override
  String get onboardLookBody =>
      'يتغير TaskFlow فور اختيارك. كل السمات موجودة في الإعدادات، تحت «المظهر».';

  @override
  String get onboardSkip => 'تخطي الإعداد';

  @override
  String get onboardSkipTitle => 'تخطي الإعداد؟';

  @override
  String get onboardSkipBody =>
      'يبقى كل شيء ظاهرًا ولا يُضاف شيء. يمكنك تغيير هذا في أي وقت من الإعدادات، تحت «الوحدات والإعداد».';

  @override
  String get onboardSkipConfirm => 'تخطي الإعداد';

  @override
  String get onboardBack => 'رجوع';

  @override
  String get onboardNext => 'التالي';

  @override
  String get onboardFinish => 'إنهاء';

  @override
  String get onboardWorking => 'جارٍ الإعداد';

  @override
  String get onboardRestore => 'الاستعادة من نسخة احتياطية بدلًا من ذلك';

  @override
  String get onboardWelcomeTitle => 'مرحبًا بك في TaskFlow';

  @override
  String get onboardWelcomeBody =>
      'المهام والوقت والعادات والملاحظات والمال في تطبيق واحد، محفوظة على أجهزتك. ثلاثة خيارات سريعة تضبطه؛ ويمكنك تغييرها كلها لاحقًا.';

  @override
  String get onboardFocusTitle => 'فيمَ ستستخدمه؟';

  @override
  String get onboardFocusWork => 'العمل';

  @override
  String get onboardFocusWorkHint =>
      'المشاريع والتقويم وجلسات التركيز والتحليلات';

  @override
  String get onboardFocusPersonal => 'شخصي';

  @override
  String get onboardFocusPersonalHint => 'العادات والملاحظات والمال والتقويم';

  @override
  String get onboardFocusStudy => 'الدراسة';

  @override
  String get onboardFocusStudyHint =>
      'التقويم والعادات وجلسات التركيز والملاحظات';

  @override
  String get onboardModulesTitle => 'اختر ما يُعرض';

  @override
  String get onboardModulesBody =>
      'اعرض في القائمة أجزاء TaskFlow التي تريدها فقط. إخفاء جزء لا يحذف شيئًا أبدًا.';

  @override
  String get onboardModulesAlways => 'اليوم والمهام والإعدادات تظهر دائمًا.';

  @override
  String get onboardModuleInbox => 'الإضافة السريعة والمهام التي تنتظر الفرز';

  @override
  String get onboardModuleCalendar =>
      'عروض الأسبوع والشهر والخطة اليومية ومناطق الطاقة';

  @override
  String get onboardModuleProjects => 'المشاريع والمجالات والوسوم والمعالم';

  @override
  String get onboardModuleHabits => 'العادات والروتين اليومي والأهداف والعافية';

  @override
  String get onboardModuleFocus => 'المؤقت وجلسات التركيز والسجل';

  @override
  String get onboardModuleNotes =>
      'الملاحظات والمجلدات والقوالب وقائمة القراءة';

  @override
  String get onboardModuleFinance =>
      'الحسابات والمعاملات والميزانيات والادخار والديون';

  @override
  String get onboardModuleAnalytics => 'رسوم بيانية لمهامك ووقتك وعاداتك';

  @override
  String get onboardModuleAutomations => 'قواعد تعمل عندما يحدث شيء ما';

  @override
  String get onboardReadyTitle => 'أنت جاهز';

  @override
  String onboardReadySummary(int shown, int total) {
    return 'تُعرض $shown من $total وحدات.';
  }

  @override
  String get onboardReadyChangeLater =>
      'غيّر هذا في أي وقت من الإعدادات، تحت «الوحدات والإعداد».';

  @override
  String get onboardSampleTitle => 'بيانات تجريبية';

  @override
  String get onboardSampleBody =>
      'أضف مشروعًا تجريبيًا صغيرًا فيه بعض المهام لتتجول وتستكشف. يمكنك إزالته بزر واحد.';

  @override
  String get onboardSampleToggle => 'إضافة بيانات تجريبية';

  @override
  String get onboardSampleProject => 'تجريبي: البدء';

  @override
  String get onboardSampleTask1 =>
      'ضع علامة على هذه المهمة لترى كيف يعمل الإكمال';

  @override
  String get onboardSampleTask2 => 'أضف مهمة خاصة بك بزر «جديد»';

  @override
  String get onboardSampleTask3 => 'افتح مهمة لترى تفاصيلها';

  @override
  String get onboardSampleTask4 => 'هذه المهمة ذات أولوية عالية';

  @override
  String get onboardSampleTask5 =>
      'أزل البيانات التجريبية عندما تنتهي من الاستكشاف';

  @override
  String get onboardFailed => 'لم يكتمل الإعداد ولم يتغير شيء. حاول مرة أخرى.';

  @override
  String get onboardDemoBanner => 'أنت تشاهد بيانات تجريبية.';

  @override
  String get onboardDemoRemove => 'إزالة البيانات التجريبية';

  @override
  String get onboardDemoDismiss => 'إخفاء';

  @override
  String get modulesSectionTitle => 'الوحدات';

  @override
  String get modulesRowTitle => 'الوحدات والإعداد';

  @override
  String get modulesRowBody =>
      'أظهر أجزاء التطبيق أو أخفِها، وأزل البيانات التجريبية، وأعد تشغيل الإعداد';

  @override
  String get modulesTitle => 'الوحدات والإعداد';

  @override
  String get modulesIntro => 'اختر أجزاء TaskFlow التي تظهر في القائمة.';

  @override
  String get modulesDataSafe =>
      'إخفاء وحدة لا يحذف بياناتها أبدًا. أظهرها مرة أخرى وسيكون كل شيء موجودًا.';

  @override
  String get modulesLoading => 'جارٍ تحميل اختيارك';

  @override
  String get modulesErrorTitle => 'تعذّر تحميل اختيارك';

  @override
  String get modulesErrorBody => 'يبقى كل شيء ظاهرًا. حاول مرة أخرى.';

  @override
  String get modulesRetry => 'حاول مرة أخرى';

  @override
  String get modulesSaveFailed => 'تعذّر حفظ هذا التغيير. لم يتغير شيء.';

  @override
  String get modulesSampleTitle => 'بيانات تجريبية';

  @override
  String modulesSampleBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'توجد $count مهمة تجريبية في قوائمك.',
      many: 'توجد $count مهمة تجريبية في قوائمك.',
      few: 'توجد $count مهام تجريبية في قوائمك.',
      two: 'توجد مهمتان تجريبيتان في قوائمك.',
      one: 'توجد مهمة تجريبية واحدة في قوائمك.',
    );
    return '$_temp0';
  }

  @override
  String get modulesSampleRemoveButton => 'إزالة البيانات التجريبية';

  @override
  String get modulesSampleRemoveTitle => 'إزالة البيانات التجريبية؟';

  @override
  String get modulesSampleRemoveBody =>
      'تُزال المهام التجريبية فقط، والمشروع التجريبي إذا كان فارغًا. أي شيء أضفته يبقى.';

  @override
  String get modulesSampleRemoveConfirm => 'إزالة';

  @override
  String modulesSampleRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'أُزيلت $count مهمة تجريبية.',
      many: 'أُزيلت $count مهمة تجريبية.',
      few: 'أُزيلت $count مهام تجريبية.',
      two: 'أُزيلت مهمتان تجريبيتان.',
      one: 'أُزيلت مهمة تجريبية واحدة.',
      zero: 'لم تبقَ مهام تجريبية للإزالة.',
    );
    return '$_temp0';
  }

  @override
  String get modulesSampleRemoveFailed => 'تعذّرت إزالة البيانات التجريبية.';

  @override
  String get modulesSetupTitle => 'الإعداد';

  @override
  String get modulesSetupBody =>
      'اجتز خيارات التشغيل الأول مرة أخرى. لا يُحذف شيء.';

  @override
  String get modulesSetupButton => 'إعادة تشغيل الإعداد';

  @override
  String get rpgTitle => 'التقدم';

  @override
  String get rpgTabsLabel => 'أقسام التقدم';

  @override
  String get rpgTabCharacter => 'الشخصية';

  @override
  String get rpgTabCards => 'البطاقات';

  @override
  String get rpgTabProgram => 'إعادة الضبط 66 يومًا';

  @override
  String get rpgTabAchievements => 'الإنجازات';

  @override
  String get rpgTabSeasons => 'المواسم';

  @override
  String get rpgTabRecords => 'السجلات';

  @override
  String get rpgOpenFromHabits => 'التقدم';

  @override
  String get rpgLoadErrorTitle => 'تعذّر تحميل تقدمك';

  @override
  String get rpgLoadError => 'لم يضع شيء. حاول مرة أخرى.';

  @override
  String get rpgRetry => 'حاول مرة أخرى';

  @override
  String get rpgLoading => 'جارٍ تحميل تقدمك';

  @override
  String rpgLevel(int level) {
    return 'المستوى $level';
  }

  @override
  String rpgXpInLevel(int current, int needed) {
    return '$current من $needed نقطة خبرة للمستوى التالي';
  }

  @override
  String rpgTotalXp(int xp) {
    return '$xp نقطة خبرة إجمالًا';
  }

  @override
  String rpgLevelBarLabel(int level) {
    return 'التقدم في المستوى $level';
  }

  @override
  String get rpgBeginningTitle => 'قصتك تبدأ هنا';

  @override
  String get rpgBeginningBody =>
      'أنت في المستوى 1 ولا نقاط خبرة لديك بعد. أنهِ مهمة، أو علّم عادة، أو أكمل جلسة تركيز وستظهر هنا.';

  @override
  String get rpgStatsHeading => 'الصفات';

  @override
  String get rpgStatStrength => 'القوة';

  @override
  String get rpgStatIntelligence => 'الذكاء';

  @override
  String get rpgStatDiscipline => 'الانضباط';

  @override
  String get rpgStatWisdom => 'الحكمة';

  @override
  String get rpgStatFocus => 'التركيز';

  @override
  String get rpgStatBlurbStrength => 'الصحة واللياقة والعادات البدنية.';

  @override
  String get rpgStatBlurbIntelligence => 'التعلم والقراءة والنمو.';

  @override
  String get rpgStatBlurbDiscipline =>
      'المهام المنجزة والعادات المحافَظ عليها والعمل المُسلَّم.';

  @override
  String get rpgStatBlurbWisdom => 'التخطيط والمال والتأمل.';

  @override
  String get rpgStatBlurbFocus => 'العمل العميق وجلسات التركيز.';

  @override
  String rpgStatLevelXp(int level, int xp) {
    return 'المستوى $level · $xp نقطة خبرة';
  }

  @override
  String rpgStatToNext(int current, int needed) {
    return '$current من $needed نقطة خبرة للمستوى التالي';
  }

  @override
  String get rpgStatDetailHow => 'ما الذي يكسبها';

  @override
  String get rpgStatRulesFocus =>
      'تضيف كل جلسة تركيز منتهية نقاط خبرة تركيز: نقطة لكل خمس دقائق، وبحد أدنى نقطتان.';

  @override
  String get rpgStatRulesDiscipline =>
      'يضيف كل تأشير عادة 3، وكل تسجيل في برنامج الـ66 يومًا 5. وتضيف المهمة المكتملة 4 عندما لا تكون فئتها من الفئات الأخرى.';

  @override
  String get rpgStatRulesOther =>
      'تضيف المهمة المكتملة في الفئة المطابقة 4 نقاط خبرة إلى هذه الصفة.';

  @override
  String get rpgStatClose => 'إغلاق';

  @override
  String get rpgHardHeading => 'الوضع الصعب';

  @override
  String get rpgHardOffSummary =>
      'متوقف. شغّله لتخسر حياة في كل يوم دون مهمة أو عادة أو جلسة تركيز مكتملة.';

  @override
  String get rpgHardOnSummary =>
      'مفعّل. اليوم الذي بلا مهمة أو عادة أو جلسة تركيز مكتملة يكلّف حياة.';

  @override
  String rpgHardLives(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'بقيت $count حياة',
      many: 'بقيت $count حياة',
      few: 'بقيت $count حيوات',
      two: 'بقيت حياتان',
      one: 'بقيت حياة واحدة',
    );
    return '$_temp0';
  }

  @override
  String rpgHardStreak(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count يوم نظيف متتالٍ',
      many: '$count يومًا نظيفًا متتاليًا',
      few: '$count أيام نظيفة متتالية',
      two: 'يومان نظيفان متتاليان',
      one: 'يوم واحد نظيف متتالٍ',
    );
    return '$_temp0';
  }

  @override
  String get rpgHardSwitch => 'الوضع الصعب';

  @override
  String get rpgHardOnTitle => 'تشغيل الوضع الصعب؟';

  @override
  String rpgHardOnBody(int xp) {
    return 'ابتداءً من الغد، كل يوم دون مهمة أو عادة أو جلسة تركيز مكتملة يكلّف حياة. وعندما تذهب آخر حياة من حياتك الثلاث تخسر $xp نقطة خبرة وتعود الحيوات إلى 3.';
  }

  @override
  String get rpgHardOnConfirm => 'تشغيل';

  @override
  String get rpgHardOffTitle => 'إيقاف الوضع الصعب؟';

  @override
  String get rpgHardOffBody =>
      'تتوقف الحيوات وسلسلة الأيام النظيفة عن الاحتساب. تبقى الأيام التي حُكم عليها بالفعل كما حُكم عليها.';

  @override
  String get rpgHardOffConfirm => 'إيقاف';

  @override
  String get rpgHardCancel => 'إلغاء';

  @override
  String get rpgHardFailed => 'تعذّر تغيير الوضع الصعب. لم يتغير شيء.';

  @override
  String get rpgRecentHeading => 'نقاط الخبرة الأخيرة';

  @override
  String get rpgRecentEmpty =>
      'تُدرج هنا نقاط الخبرة التي تكسبها، الأحدث أولًا.';

  @override
  String get rpgHistoryOpen => 'سجل نقاط الخبرة';

  @override
  String get rpgHistoryEmpty => 'لا نقاط خبرة بعد.';

  @override
  String rpgAwardRow(String what, int xp, String date) {
    return '⁨$what⁩، $xp نقطة خبرة، ⁨$date⁩';
  }

  @override
  String rpgXpGain(int xp) {
    return '+$xp نقطة خبرة';
  }

  @override
  String rpgXpLoss(int xp) {
    return '-$xp نقطة خبرة';
  }

  @override
  String get rpgKindTaskComplete => 'مهمة مكتملة';

  @override
  String get rpgKindHabitComplete => 'عادة مؤشَّرة';

  @override
  String get rpgKindRoutineStep => 'خطوة روتين';

  @override
  String get rpgKindStreakDay => 'يوم سلسلة';

  @override
  String get rpgKindStreak7 => 'سلسلة 7 أيام';

  @override
  String get rpgKindStreak30 => 'سلسلة 30 يومًا';

  @override
  String get rpgKindStreak100 => 'سلسلة 100 يوم';

  @override
  String get rpgKindSprintComplete => 'سبرنت مكتمل';

  @override
  String get rpgKindGoalKrProgress => 'تقدم نتيجة رئيسية';

  @override
  String get rpgKindFocusSession => 'جلسة تركيز';

  @override
  String get rpgKindFocus1h => 'ساعة من التركيز';

  @override
  String get rpgKindDailyLogin => 'تسجيل الدخول اليومي';

  @override
  String get rpgKindWeeklyChallenge => 'التحدي الأسبوعي';

  @override
  String get rpgKindCombo5 => 'سلسلة متتابعة من 5';

  @override
  String get rpgKindCombo10 => 'سلسلة متتابعة من 10';

  @override
  String get rpgKindBadgeEarned => 'شارة مكتسبة';

  @override
  String get rpgKindCardEarned => 'بطاقة مكتسبة';

  @override
  String get rpgKindProgramCheckIn => 'تسجيل في إعادة الضبط 66 يومًا';

  @override
  String get rpgKindHardModePenalty => 'عقوبة الوضع الصعب';

  @override
  String get rpgKindOther => 'مكافأة';

  @override
  String rpgSummaryCards(int owned, int total) {
    return '$owned من $total بطاقات';
  }

  @override
  String rpgSummaryBadges(int owned, int total) {
    return '$owned من $total شارات';
  }

  @override
  String rpgSummaryShields(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count درع سلسلة',
      many: '$count درع سلسلة',
      few: '$count دروع سلسلة',
      two: 'درعا سلسلة',
      one: 'درع سلسلة واحد',
    );
    return '$_temp0';
  }

  @override
  String rpgSummaryCombo(int count) {
    return 'السلسلة المتتابعة اليوم: $count';
  }

  @override
  String rpgSeasonHeading(int number) {
    return 'الموسم $number';
  }

  @override
  String rpgSeasonLine(int xp, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'بقي $days يوم',
      many: 'بقي $days يومًا',
      few: 'بقيت $days أيام',
      two: 'بقي يومان',
      one: 'بقي يوم واحد',
    );
    return '$xp نقطة خبرة، $_temp0';
  }

  @override
  String get rpgSeasonNone => 'يبدأ موسمك الأول مع أول نقطة خبرة.';

  @override
  String get rpgSeeCards => 'البطاقات';

  @override
  String get rpgSeeBadges => 'الإنجازات';

  @override
  String get rpgSeeProgram => 'إعادة الضبط 66 يومًا';

  @override
  String get rpgSeeSeasons => 'المواسم';

  @override
  String get rpgCelebrationsHeading => 'الاحتفالات';

  @override
  String get rpgCelebrationsSwitch => 'إظهار الاحتفالات';

  @override
  String get rpgCelebrationsHelp =>
      'رسالة قصيرة عند الارتقاء بمستوى أو كسب شارة أو بطاقة. على هذا الجهاز فقط. تُكسب نقاط الخبرة في الحالتين.';

  @override
  String get rpgCelebrationsFailed => 'تعذّر حفظ هذا الإعداد.';

  @override
  String get rcardHeading => 'المجموعة';

  @override
  String rcardProgressLine(int owned, int total) {
    return '$owned من $total بطاقات';
  }

  @override
  String get rcardRarityCommon => 'شائعة';

  @override
  String get rcardRarityRare => 'نادرة';

  @override
  String get rcardRarityEpic => 'ملحمية';

  @override
  String get rcardRarityLegendary => 'أسطورية';

  @override
  String rcardRarityProgress(String rarity, int owned, int total) {
    return '⁨$rarity⁩: $owned من $total';
  }

  @override
  String get rcardFilterAll => 'الكل';

  @override
  String get rcardStateOwned => 'مملوكة';

  @override
  String get rcardStateLocked => 'مقفلة';

  @override
  String rcardEarnedOn(String date) {
    return 'اكتُسبت ⁨$date⁩';
  }

  @override
  String rcardTileLabel(String name, String rarity, String state) {
    return '⁨$name⁩، ⁨$rarity⁩، ⁨$state⁩';
  }

  @override
  String get rcardHintHeading => 'كيف تحصل عليها';

  @override
  String get rcardNoMatchTitle => 'لا بطاقات مطابقة';

  @override
  String get rcardNoMatchBody => 'جرّب ندرة أخرى أو اعرض كل البطاقات.';

  @override
  String get rcardClearFilters => 'إظهار كل البطاقات';

  @override
  String get rcardClose => 'إغلاق';

  @override
  String get rprogEmptyTitle => 'ابنِ عادة في 66 يومًا';

  @override
  String get rprogEmptyBody =>
      'اختر شيئًا واحدًا وسجّل حضورك كل يوم لمدة 66 يومًا. اليوم الفائت لا ينهي البرنامج: أنت من يقرر متى تبدأ من جديد.';

  @override
  String get rprogStart => 'ابدأ اليوم';

  @override
  String get rprogStartFailed => 'تعذّر بدء البرنامج.';

  @override
  String rprogDayOf(int day) {
    return 'اليوم $day من 66';
  }

  @override
  String rprogStatChecked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'سُجّل حضور $count يوم',
      many: 'سُجّل حضور $count يومًا',
      few: 'سُجّل حضور $count أيام',
      two: 'سُجّل حضور يومين',
      one: 'سُجّل حضور يوم واحد',
    );
    return '$_temp0';
  }

  @override
  String rprogStatMissed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'فات $count يوم',
      many: 'فات $count يومًا',
      few: 'فاتت $count أيام',
      two: 'فات يومان',
      one: 'فات يوم واحد',
    );
    return '$_temp0';
  }

  @override
  String rprogStatStreak(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'سلسلة $count يوم',
      many: 'سلسلة $count يومًا',
      few: 'سلسلة $count أيام',
      two: 'سلسلة يومين',
      one: 'سلسلة يوم واحد',
    );
    return '$_temp0';
  }

  @override
  String get rprogCheckIn => 'سجّل حضورك لليوم';

  @override
  String get rprogCheckedToday => 'سُجّل الحضور اليوم';

  @override
  String rprogCheckInTitle(int day) {
    return 'تسجيل الحضور لليوم $day';
  }

  @override
  String get rprogNoteLabel => 'ملاحظة (اختيارية)';

  @override
  String get rprogNoteHint => 'كيف سار اليوم؟';

  @override
  String get rprogCheckInSave => 'تسجيل الحضور';

  @override
  String get rprogCancel => 'إلغاء';

  @override
  String get rprogCheckInFailed => 'تعذّر حفظ تسجيل الحضور.';

  @override
  String rprogEnded(int count) {
    return 'انتهت الأيام الـ66: سُجّل حضور $count منها من 66. ابدأ برنامجًا جديدًا متى شئت.';
  }

  @override
  String get rprogCompleted => 'سُجّل حضور كل الأيام الـ66. أحسنت.';

  @override
  String get rprogGridLabel => 'الأيام الـ66';

  @override
  String rprogCellChecked(int day) {
    return 'اليوم $day، سُجّل الحضور';
  }

  @override
  String rprogCellMissed(int day) {
    return 'اليوم $day، فائت';
  }

  @override
  String rprogCellToday(int day) {
    return 'اليوم $day، اليوم، لم يُسجَّل الحضور بعد';
  }

  @override
  String rprogCellFuture(int day) {
    return 'اليوم $day، لم يحن بعد';
  }

  @override
  String rprogNoteTitle(int day) {
    return 'ملاحظة اليوم $day';
  }

  @override
  String get rprogNoteEmpty => 'لا ملاحظة لهذا اليوم.';

  @override
  String get rprogNoteSave => 'حفظ الملاحظة';

  @override
  String get rprogNoteSaveFailed => 'تعذّر حفظ الملاحظة.';

  @override
  String rprogResetNudge(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'فات $count يوم متتالٍ.',
      many: 'فات $count يومًا متتاليًا.',
      few: 'فاتت $count أيام متتالية.',
      two: 'فات يومان متتاليان.',
      one: 'فات يوم واحد متتالٍ.',
    );
    return '$_temp0 تفويت الأيام لا ينهي البرنامج. وإن أردت جولة نظيفة يمكنك البدء من جديد. لا شيء يُعاد ضبطه من تلقاء نفسه.';
  }

  @override
  String get rprogReset => 'إعادة ضبط البرنامج';

  @override
  String get rprogResetTitle => 'إعادة ضبط برنامج الـ66 يومًا؟';

  @override
  String rprogResetMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'أيامه الـ$count المسجَّلة',
      many: 'أيامه الـ$count المسجَّلة',
      few: 'أيامه الـ$count المسجَّلة',
      two: 'يوميه المسجَّلين',
      one: 'يومه الواحد المسجَّل',
    );
    return 'يؤرشف هذا البرنامج و$_temp0. لا يمكن التراجع عن ذلك. وتبقى نقاط الخبرة التي كسبتها.';
  }

  @override
  String get rprogResetPhrase => 'إعادة';

  @override
  String get rprogResetField => 'اكتب \"إعادة\" للتأكيد';

  @override
  String get rprogResetDisabled => 'اكتب الكلمة للمتابعة';

  @override
  String get rprogResetConfirm => 'إعادة الضبط';

  @override
  String get rprogResetFailed => 'تعذّرت إعادة ضبط البرنامج.';

  @override
  String get rprogHistoryHeading => 'برامج سابقة';

  @override
  String rprogHistoryLine(String title, String date, int checked) {
    return '⁨$title⁩، بدأ في ⁨$date⁩: $checked من 66 يومًا';
  }

  @override
  String get rprogHistoryReset => 'أُعيد ضبطه';

  @override
  String get rprogHistoryDone => 'مكتمل';

  @override
  String get rprogHistoryEnded => 'منتهٍ';

  @override
  String rbadgeSummary(int owned, int total, int percent) {
    return 'اكتُسب $owned من $total، مكتمل بنسبة $percent%';
  }

  @override
  String rbadgeTierCount(String tier, int owned, int total) {
    return '⁨$tier⁩: $owned من $total';
  }

  @override
  String get rbadgeTierBronze => 'برونزية';

  @override
  String get rbadgeTierSilver => 'فضية';

  @override
  String get rbadgeTierGold => 'ذهبية';

  @override
  String get rbadgeTierDiamond => 'ماسية';

  @override
  String get rbadgeFilterAll => 'الكل';

  @override
  String get rbadgeStateEarned => 'مكتسبة';

  @override
  String get rbadgeStateNotYet => 'ليس بعد';

  @override
  String rbadgeTileLabel(String name, String tier, String state) {
    return '⁨$name⁩، ⁨$tier⁩، ⁨$state⁩';
  }

  @override
  String rbadgeProgress(int current, int target) {
    return '$current من $target';
  }

  @override
  String rbadgeEarnedOn(String date) {
    return 'اكتُسبت ⁨$date⁩';
  }

  @override
  String get rbadgeCondition => 'ما يلزم لكسبها';

  @override
  String rbadgeNeeds(String description, int target) {
    return '⁨$description⁩ المطلوب $target.';
  }

  @override
  String get rbadgeNoMatchTitle => 'لا شارات مطابقة';

  @override
  String get rbadgeNoMatchBody => 'جرّب فئة أخرى أو اعرض كل الشارات.';

  @override
  String get rbadgeClear => 'إظهار كل الشارات';

  @override
  String get rbadgeClose => 'إغلاق';

  @override
  String get rcelDismiss => 'إخفاء';

  @override
  String get rcelView => 'عرض';

  @override
  String get rcelRegion => 'احتفال';

  @override
  String rcelLevelUp(int level) {
    return 'المستوى $level';
  }

  @override
  String rcelLevelUpBody(int level) {
    return 'بلغت المستوى $level.';
  }

  @override
  String rcelBadge(String name) {
    return 'شارة مكتسبة: ⁨$name⁩';
  }

  @override
  String get rcelBadgeUnknown => 'شارة مكتسبة';

  @override
  String rcelCard(String name) {
    return 'بطاقة مفتوحة: ⁨$name⁩';
  }

  @override
  String get rcelCardUnknown => 'بطاقة مفتوحة';

  @override
  String get rcelProgram => 'اكتملت إعادة الضبط 66 يومًا';

  @override
  String get rcelProgramBody => 'سُجّل حضور كل الأيام الـ66.';

  @override
  String get rcelChallenge => 'اكتمل التحدي الأسبوعي';

  @override
  String rcelStreak(int count) {
    return 'سلسلة $count من الأيام';
  }

  @override
  String rcelCombo(int count) {
    return 'سلسلة متتابعة من $count';
  }

  @override
  String rcelXp(int amount) {
    return '+$amount نقطة خبرة';
  }

  @override
  String rcelSeasonEnded(int number, String rank) {
    return 'انتهى الموسم $number: ⁨$rank⁩';
  }

  @override
  String get rseasonNoneTitle => 'لا موسم بعد';

  @override
  String get rseasonNoneBody =>
      'يبدأ موسمك الأول البالغ 30 يومًا في اليوم الذي تكسب فيه أول نقطة خبرة.';

  @override
  String rseasonRange(String start, String end) {
    return 'من ⁨$start⁩ إلى ⁨$end⁩';
  }

  @override
  String rseasonDaysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'بقي $count يوم',
      many: 'بقي $count يومًا',
      few: 'بقيت $count أيام',
      two: 'بقي يومان',
      one: 'بقي يوم واحد',
    );
    return '$_temp0';
  }

  @override
  String rseasonXp(int xp) {
    return '$xp نقطة خبرة';
  }

  @override
  String rseasonTasks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'اكتملت $count مهمة',
      many: 'اكتملت $count مهمة',
      few: 'اكتملت $count مهام',
      two: 'اكتملت مهمتان',
      one: 'اكتملت مهمة واحدة',
    );
    return '$_temp0';
  }

  @override
  String get rseasonFirst =>
      'هذا موسمك الأول، فلا شيء لتتفوق عليه بعد. كل نقطة خبرة تكسبها الآن تضع المعيار للموسم التالي.';

  @override
  String rseasonRival(int xp) {
    return 'أفضل موسم سابق لك: $xp نقطة خبرة';
  }

  @override
  String rseasonGap(int xp) {
    return '$xp نقطة خبرة للتفوق عليه';
  }

  @override
  String get rseasonAhead => 'أنت متقدم على أفضل موسم سابق لك.';

  @override
  String rseasonProjected(int xp, String rank) {
    return 'على المسار لبلوغ $xp نقطة خبرة، ⁨$rank⁩';
  }

  @override
  String get rseasonHistoryHeading => 'المواسم السابقة';

  @override
  String rseasonRowLabel(int number, int xp, String rank) {
    return 'الموسم $number، $xp نقطة خبرة، ⁨$rank⁩';
  }

  @override
  String get rseasonClose => 'إغلاق';

  @override
  String rseasonRankEarned(String rank) {
    return 'الرتبة المكتسبة: ⁨$rank⁩';
  }

  @override
  String get rseasonRankHelpOpen => 'كيف تعمل الرتب';

  @override
  String get rseasonRankHelpTitle => 'رتب المواسم';

  @override
  String get rseasonRankHelpBody =>
      'تقارن رتبة الموسم نقاط خبرته بأفضل موسم سابق لك.';

  @override
  String rseasonRankBelow(String rank, int percent) {
    return '⁨$rank⁩: أقل من $percent% منه';
  }

  @override
  String rseasonRankFrom(String rank, int percent) {
    return '⁨$rank⁩: $percent% أو أكثر';
  }

  @override
  String get rseasonRankFirstRule =>
      'الموسم الأول ليس له ما يُقارن به: أي نقاط خبرة تُحتسب 120% وعدمها 0%.';

  @override
  String get rseasonRankBronze => 'برونزية';

  @override
  String get rseasonRankSilver => 'فضية';

  @override
  String get rseasonRankGold => 'ذهبية';

  @override
  String get rseasonRankPlatinum => 'بلاتينية';

  @override
  String get rseasonRankDiamond => 'ماسية';

  @override
  String get rseasonRankLegend => 'أسطورية';

  @override
  String get rrecHeading => 'الأرقام القياسية الشخصية';

  @override
  String rrecNeeds(int min, int have) {
    return 'تظهر الأرقام القياسية بعد $min أيام فيها مهام مكتملة أو جلسات تركيز أو عادات. لديك $have.';
  }

  @override
  String rrecDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count يوم',
      many: '$count يومًا',
      few: '$count أيام',
      two: 'يومان',
      one: 'يوم واحد',
    );
    return '$_temp0';
  }

  @override
  String rrecTasksCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مهمة',
      many: '$count مهمة',
      few: '$count مهام',
      two: 'مهمتان',
      one: 'مهمة واحدة',
    );
    return '$_temp0';
  }

  @override
  String get rrecMostTasks => 'أكثر مهام في يوم';

  @override
  String rrecOnDate(String what, String date) {
    return '⁨$what⁩ في ⁨$date⁩';
  }

  @override
  String get rrecLongestRun => 'أطول سلسلة أيام نشطة';

  @override
  String get rrecFocusDay => 'أكثر تركيز في يوم';

  @override
  String get rrecFocusWeek => 'أكثر تركيز في أسبوع';

  @override
  String rrecMinutesOn(int minutes, String date) {
    return '$minutes دقيقة في ⁨$date⁩';
  }

  @override
  String rrecMinutesWeek(int minutes, String date) {
    return '$minutes دقيقة، أسبوع ⁨$date⁩';
  }

  @override
  String get rrecWeekday => 'أكثر أيام الأسبوع إنتاجية';

  @override
  String get rrecHour => 'أكثر ساعة إنتاجية';

  @override
  String rrecWithCount(String label, String tasks) {
    return '⁨$label⁩ (⁨$tasks⁩)';
  }

  @override
  String get rrecBestMonth => 'أفضل شهر';

  @override
  String get rrecWrappedHeading => 'عامك في مراجعة';

  @override
  String get rrecYearPicker => 'السنة';

  @override
  String rrecWrappedNeeds(int min, int year, int have) {
    return 'تحتاج مراجعة عامك إلى $min أيام نشطة على الأقل في $year. لديك $have.';
  }

  @override
  String get rrecWrappedNoHistory =>
      'لم يُسجَّل شيء بعد. وحين تُكمل مهام أو تركّز أو تؤشّر عادات ستظهر هنا مراجعة عامك.';

  @override
  String rrecStoryActive(String span, int year) {
    return '⁨$span⁩ في $year';
  }

  @override
  String get rrecStoryActiveLead => 'أيام نشطة';

  @override
  String rrecStoryTasks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'اكتملت $count مهمة',
      many: 'اكتملت $count مهمة',
      few: 'اكتملت $count مهام',
      two: 'اكتملت مهمتان',
      one: 'اكتملت مهمة واحدة',
    );
    return '$_temp0';
  }

  @override
  String rrecStoryBestDay(String date, String tasks) {
    return 'أفضل يوم: ⁨$date⁩، ⁨$tasks⁩';
  }

  @override
  String rrecStoryFocus(int minutes) {
    return '$minutes دقيقة من التركيز';
  }

  @override
  String rrecStoryHabits(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count تأشير عادة',
      many: '$count تأشير عادة',
      few: '$count تأشيرات عادات',
      two: 'تأشيرا عادة',
      one: 'تأشير عادة واحد',
    );
    return '$_temp0';
  }

  @override
  String rrecStoryXp(int xp) {
    return 'اكتُسبت $xp نقطة خبرة';
  }

  @override
  String rrecStoryLevels(int from, int to) {
    return 'من المستوى $from إلى المستوى $to';
  }

  @override
  String rrecStoryBadges(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'اكتُسبت $count شارة',
      many: 'اكتُسبت $count شارة',
      few: 'اكتُسبت $count شارات',
      two: 'اكتُسبت شارتان',
      one: 'اكتُسبت شارة واحدة',
    );
    return '$_temp0';
  }

  @override
  String rrecStoryCards(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'فُتحت $count بطاقة',
      many: 'فُتحت $count بطاقة',
      few: 'فُتحت $count بطاقات',
      two: 'فُتحت بطاقتان',
      one: 'فُتحت بطاقة واحدة',
    );
    return '$_temp0';
  }

  @override
  String rrecStoryRun(String span) {
    return 'أطول سلسلة: ⁨$span⁩';
  }

  @override
  String rrecStoryMonth(String month) {
    return 'أكثر الأشهر انشغالًا: ⁨$month⁩';
  }

  @override
  String rrecStoryWeekday(String day) {
    return 'أكثر أيام الأسبوع انشغالًا: ⁨$day⁩';
  }

  @override
  String rrecPageLabel(int page, int total) {
    return 'الصفحة $page من $total';
  }

  @override
  String get rrecNext => 'التالي';

  @override
  String get rrecPrevious => 'السابق';

  @override
  String get rrecShare => 'حفظ كصورة';

  @override
  String get rrecShareTitle => 'احفظ مراجعة عامك';

  @override
  String rrecShareName(int year) {
    return 'taskflow-$year.png';
  }

  @override
  String get rrecShareDone => 'تم حفظ الصورة.';

  @override
  String get rrecShareFailed => 'تعذّر حفظ الصورة.';

  @override
  String get cfieldSectionTitle => 'المهام';

  @override
  String get cfieldRowTitle => 'الحقول المخصصة';

  @override
  String get cfieldRowBody =>
      'حقول إضافية يمكن أن تحملها المهام: نصوص وأرقام وتقييمات وساعات وأماكن وأزرار';

  @override
  String get cfieldKeywords =>
      'الحقول المخصصة خصائص أعمدة سمات ساعة العالم موقع زر تقييم custom fields properties columns attributes world clock location button rating';

  @override
  String get cfieldTitle => 'الحقول المخصصة';

  @override
  String get cfieldBack => 'الرجوع إلى الإعدادات';

  @override
  String get cfieldIntro =>
      'تظهر الحقول في تفاصيل كل مهمة. حذف حقل يزيل قيمه من كل المهام.';

  @override
  String get cfieldEmptyTitle => 'لا حقول مخصصة بعد';

  @override
  String get cfieldEmptyBody =>
      'يضيف الحقل المخصص تفصيلك الخاص إلى المهام، مثل اسم عميل أو تقييم أو الوقت في مدينة أخرى أو زر يفعل شيئًا. أنشئ واحدًا ويظهر في كل مهمة.';

  @override
  String get cfieldNew => 'حقل جديد';

  @override
  String get cfieldNewTitle => 'حقل جديد';

  @override
  String get cfieldEditTitle => 'تعديل الحقل';

  @override
  String get cfieldNameLabel => 'الاسم';

  @override
  String get cfieldTypeLabel => 'النوع';

  @override
  String get cfieldTypeFixed => 'لا يمكن تغيير النوع بعد إنشاء الحقل.';

  @override
  String get cfieldTypeText => 'نص';

  @override
  String get cfieldTypeNumber => 'رقم';

  @override
  String get cfieldTypeUrl => 'رابط';

  @override
  String get cfieldTypeCheckbox => 'مربع اختيار';

  @override
  String get cfieldTypeSelect => 'خيار';

  @override
  String get cfieldTypeRating => 'تقييم';

  @override
  String get cfieldTypeDate => 'تاريخ';

  @override
  String get cfieldTypeWorldClock => 'ساعة العالم';

  @override
  String get cfieldTypeLocation => 'موقع';

  @override
  String get cfieldTypeButton => 'زر';

  @override
  String get cfieldTypeUnknown => 'نوع غير معروف';

  @override
  String cfieldUsage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'مستخدم في $count مهمة',
      many: 'مستخدم في $count مهمة',
      few: 'مستخدم في $count مهام',
      two: 'مستخدم في مهمتين',
      one: 'مستخدم في مهمة واحدة',
      zero: 'غير مستخدم',
    );
    return '$_temp0';
  }

  @override
  String cfieldEditField(String name) {
    return 'تعديل ⁨$name⁩';
  }

  @override
  String cfieldMoveUp(String name) {
    return 'نقل ⁨$name⁩ لأعلى';
  }

  @override
  String cfieldMoveDown(String name) {
    return 'نقل ⁨$name⁩ لأسفل';
  }

  @override
  String cfieldDeleteField(String name) {
    return 'حذف ⁨$name⁩';
  }

  @override
  String cfieldDeleteTitle(String name) {
    return 'حذف \"⁨$name⁩\"؟';
  }

  @override
  String get cfieldDeleteMessage =>
      'يختفي الحقل من كل مهمة. يمكنك التراجع عن ذلك فور الحذف.';

  @override
  String get cfieldDeleteValues => 'القيم المفقودة';

  @override
  String get cfieldDeleteConfirm => 'حذف الحقل';

  @override
  String get cfieldCancel => 'إلغاء';

  @override
  String get cfieldSave => 'حفظ';

  @override
  String get cfieldSaving => 'جارٍ حفظ الحقل';

  @override
  String get cfieldSaveFailed => 'تعذّر حفظ الحقل. لم يتغير شيء.';

  @override
  String cfieldDeleted(String name) {
    return 'تم حذف \"⁨$name⁩\"';
  }

  @override
  String get cfieldErrorNameRequired => 'أعطِ الحقل اسمًا.';

  @override
  String cfieldErrorNameTooLong(int max) {
    return 'استخدم $max حرفًا أو أقل.';
  }

  @override
  String cfieldErrorNameTaken(String name) {
    return 'يوجد بالفعل حقل باسم \"⁨$name⁩\".';
  }

  @override
  String get cfieldOptionsLabel => 'الخيارات';

  @override
  String get cfieldOptionHint => 'أضف خيارًا';

  @override
  String get cfieldOptionAdd => 'إضافة خيار';

  @override
  String cfieldRemoveOption(String option) {
    return 'إزالة ⁨$option⁩';
  }

  @override
  String get cfieldErrorOptionTaken => 'هذا الخيار موجود بالفعل في القائمة.';

  @override
  String get cfieldErrorOptionsRequired => 'أضف خيارًا واحدًا على الأقل.';

  @override
  String get cfieldButtonLabel => 'نص الزر';

  @override
  String get cfieldButtonAction => 'عند الضغط';

  @override
  String get cfieldErrorButtonLabel => 'أعطِ الزر نصًا.';

  @override
  String get cfieldActionComplete => 'إكمال المهمة';

  @override
  String get cfieldActionNotify => 'إظهار رسالة تذكير';

  @override
  String get cfieldActionLog => 'عدّ الضغطة';

  @override
  String get cfieldActionDuplicate => 'تكرار المهمة';

  @override
  String get cfieldShowOnCards => 'إظهار على بطاقات المعرض';

  @override
  String get cfieldPanelTitle => 'الحقول المخصصة';

  @override
  String get cfieldPanelEmpty => 'ليس لهذه المهمة حقول مخصصة بعد.';

  @override
  String get cfieldPanelManage => 'إدارة الحقول المخصصة';

  @override
  String get cfieldValueFailed =>
      'تعذّر حفظ هذه القيمة، وتمت إعادتها كما كانت.';

  @override
  String cfieldValueUnreadable(String type) {
    return 'القيمة المحفوظة لا تناسب حقل ⁨$type⁩، لذا تُعرض فارغة.';
  }

  @override
  String get cfieldOptionsNone => 'لا خيارات';

  @override
  String get cfieldSelectHint => 'اختر واحدًا';

  @override
  String get cfieldErrorNumber => 'أدخل رقمًا.';

  @override
  String get cfieldErrorUrl => 'أدخل عنوان ويب مثل example.com.';

  @override
  String get cfieldErrorDate => 'أدخل تاريخًا حقيقيًا.';

  @override
  String get cfieldErrorOption => 'اختر أحد الخيارات.';

  @override
  String get cfieldErrorRange => 'استخدم تقييمًا من 1 إلى 5.';

  @override
  String get cfieldErrorShape => 'هذه القيمة غير صالحة لهذا الحقل.';

  @override
  String cfieldRatingStar(int stars, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      stars,
      locale: localeName,
      other: '$stars نجمة',
      many: '$stars نجمة',
      few: '$stars نجوم',
      two: 'نجمتان',
      one: 'نجمة واحدة',
    );
    return '$_temp0 لـ⁨$name⁩';
  }

  @override
  String get cfieldLocationHint => 'عنوان أو اسم مكان';

  @override
  String get cfieldLatitude => 'خط العرض';

  @override
  String get cfieldLongitude => 'خط الطول';

  @override
  String get cfieldErrorLocation =>
      'أدخل عنوانًا، وكلا الإحداثيين أو لا شيء منهما.';

  @override
  String get cfieldOpenInMaps => 'فتح في الخرائط';

  @override
  String get cfieldOpenInMapsNone => 'أدخل موقعًا أولًا.';

  @override
  String get cfieldMapFailed => 'لا يوجد تطبيق يستطيع فتح هذا المكان.';

  @override
  String cfieldButtonClicks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ضُغط $count مرة',
      many: 'ضُغط $count مرة',
      few: 'ضُغط $count مرات',
      two: 'ضُغط مرتين',
      one: 'ضُغط مرة واحدة',
      zero: 'لم يُضغط بعد',
    );
    return '$_temp0';
  }

  @override
  String cfieldButtonBroken(String name) {
    return 'الزر \"⁨$name⁩\" غير مُعدّ. عدّل الحقل لإصلاحه.';
  }

  @override
  String get cfieldButtonDoneComplete => 'اكتملت المهمة.';

  @override
  String get cfieldButtonDoneDuplicate => 'تم تكرار المهمة.';

  @override
  String cfieldButtonDoneNotify(String label) {
    return 'تم الضغط على ⁨$label⁩. لا تنسَ هذا.';
  }

  @override
  String get cfieldButtonDoneLog => 'تم عدّ الضغطة.';

  @override
  String get cfieldClockPick => 'اختر مدينة';

  @override
  String get cfieldClockClear => 'إزالة الساعة';

  @override
  String cfieldClockUnknown(String zone) {
    return 'المنطقة الزمنية ⁨$zone⁩ غير معروفة على هذا الجهاز.';
  }

  @override
  String cfieldClockNow(String city, String time, String day, String delta) {
    return '⁨$city⁩: ⁨$time⁩، ⁨$day⁩. ⁨$delta⁩';
  }

  @override
  String get cfieldClockSame => 'الوقت نفسه هنا';

  @override
  String cfieldClockAhead(String amount) {
    return 'متقدمة بـ⁨$amount⁩ عن هنا';
  }

  @override
  String cfieldClockBehind(String amount) {
    return 'متأخرة بـ⁨$amount⁩ عن هنا';
  }

  @override
  String cfieldClockHours(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours ساعة',
      many: '$hours ساعة',
      few: '$hours ساعات',
      two: 'ساعتين',
      one: 'ساعة',
    );
    return '$_temp0';
  }

  @override
  String cfieldClockMinutes(int minutes) {
    return '$minutes د';
  }

  @override
  String cfieldClockHoursMinutes(int hours, int minutes) {
    return '$hours س $minutes د';
  }

  @override
  String get peopleRowTitle => 'الأشخاص';

  @override
  String get peopleRowBody => 'الأشخاص الذين يمكن إسناد المهام إليهم';

  @override
  String get peopleKeywords =>
      'الأشخاص المكلفون إسناد المالك الفريق الأعضاء الصورة الرمزية people assignees assign owner team members avatar';

  @override
  String get peopleTitle => 'الأشخاص';

  @override
  String get peopleBack => 'الرجوع إلى الإعدادات';

  @override
  String get peopleIntro =>
      'يمكن إسناد المهام إلى شخص من هذه القائمة. حذف شخص يُبقي مهامه ويتركها دون إسناد.';

  @override
  String get peopleEmptyTitle => 'لا أشخاص بعد';

  @override
  String get peopleEmptyBody =>
      'أضف الأشخاص الذين تكلّفهم بالعمل، ثم أسند مهمة إلى أحدهم من تفاصيلها. ويمكنك تصفية قائمة المهام حسب الشخص.';

  @override
  String get peopleAdd => 'إضافة شخص';

  @override
  String get peopleAddTitle => 'إضافة شخص';

  @override
  String get peopleEditTitle => 'تعديل الشخص';

  @override
  String get peopleNameLabel => 'الاسم';

  @override
  String get peopleAvatarLabel => 'الصورة الرمزية';

  @override
  String get peopleAvatarHelp =>
      'رمز تعبيري واحد أو بضعة أحرف. اتركه فارغًا لاستخدام الحرف الأول من الاسم.';

  @override
  String get peopleOptional => 'اختياري';

  @override
  String get peopleSave => 'حفظ';

  @override
  String get peopleCancel => 'إلغاء';

  @override
  String get peopleSaving => 'جارٍ الحفظ';

  @override
  String get peopleSaveFailed => 'تعذّر حفظ ذلك. لم يتغير شيء.';

  @override
  String peopleTaskCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مهمة',
      many: '$count مهمة',
      few: '$count مهام',
      two: 'مهمتان',
      one: 'مهمة واحدة',
      zero: 'لا مهام',
    );
    return '$_temp0';
  }

  @override
  String peopleEdit(String name) {
    return 'تعديل ⁨$name⁩';
  }

  @override
  String peopleDelete(String name) {
    return 'حذف ⁨$name⁩';
  }

  @override
  String peopleDeleteTitle(String name) {
    return 'حذف ⁨$name⁩؟';
  }

  @override
  String get peopleDeleteMessage =>
      'تبقى مهامه وتصبح دون إسناد. يمكنك التراجع عن ذلك فور الحذف.';

  @override
  String get peopleDeleteUnassigned => 'مهام تُركت دون إسناد';

  @override
  String get peopleDeleteConfirm => 'حذف الشخص';

  @override
  String peopleDeleted(String name) {
    return 'تم حذف ⁨$name⁩';
  }

  @override
  String get peopleErrorNameRequired => 'أعطِ الشخص اسمًا.';

  @override
  String peopleErrorNameTooLong(int max) {
    return 'استخدم $max حرفًا أو أقل.';
  }

  @override
  String peopleErrorNameTaken(String name) {
    return '⁨$name⁩ موجود بالفعل في القائمة.';
  }

  @override
  String get peoplePanelTitle => 'الأشخاص والجهد';

  @override
  String get peopleAssigneeLabel => 'مُسندة إلى';

  @override
  String get peopleUnassignedOption => 'لا أحد';

  @override
  String get peopleNone => 'لا شيء للاختيار';

  @override
  String get peopleNewHint => 'أضف شخصًا وأسند إليه';

  @override
  String get peopleNewAdd => 'إضافة';

  @override
  String get peopleManage => 'إدارة الأشخاص';

  @override
  String get peopleAssigned => 'تم إسناد المهمة.';

  @override
  String get peopleUnassigned => 'أُلغي إسناد المهمة.';

  @override
  String get peopleAssignFailed => 'تعذّر حفظ ذلك، وتمت إعادته كما كان.';

  @override
  String get peoplePointsLabel => 'نقاط القصة';

  @override
  String get peoplePointsNone => 'بلا تقدير';

  @override
  String peoplePointsSet(int points) {
    return 'تم تحديد نقاط القصة بـ$points.';
  }

  @override
  String get peoplePointsCleared => 'تم مسح نقاط القصة.';

  @override
  String get peoplePointsFailed =>
      'تعذّر حفظ نقاط القصة، وتمت إعادتها كما كانت.';

  @override
  String peopleVotesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count صوت',
      many: '$count صوتًا',
      few: '$count أصوات',
      two: 'صوتان',
      one: 'صوت واحد',
      zero: 'لا أصوات',
    );
    return '$_temp0';
  }

  @override
  String get peopleVoteAdd => 'التصويت لهذه المهمة';

  @override
  String get peopleVoteRemove => 'سحب صوتي';

  @override
  String get peopleVoteAdded => 'تمت إضافة الصوت.';

  @override
  String get peopleVoteRemoved => 'تم سحب الصوت.';

  @override
  String get peopleVoteFailed => 'تعذّر حفظ الصوت، وتمت إعادته كما كان.';

  @override
  String get peopleSortByVotes => 'الأكثر أصواتًا أولًا';

  @override
  String get galleryViewName => 'معرض';

  @override
  String get galleryFieldYes => 'نعم';

  @override
  String galleryFieldRating(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count نجمة',
      many: '$count نجمة',
      few: '$count نجوم',
      two: 'نجمتان',
      one: 'نجمة واحدة',
    );
    return '$_temp0';
  }

  @override
  String galleryFieldLine(String name, String value) {
    return '⁨$name⁩: ⁨$value⁩';
  }

  @override
  String get tfilesViewName => 'الملفات';

  @override
  String get tfilesKindImage => 'الصور';

  @override
  String get tfilesKindDocument => 'المستندات';

  @override
  String get tfilesKindAudio => 'الصوت';

  @override
  String get tfilesKindVideo => 'الفيديو';

  @override
  String get tfilesKindOther => 'أخرى';

  @override
  String get tfilesEmptyTitle => 'ملفات المهام غير متاحة بعد';

  @override
  String get tfilesEmptyBody =>
      'سيعرض هذا العرض الملفات المرفقة بمهامك. إرفاق ملف بمهمة لم يُبنَ بعد، فلا شيء لعرضه. مهامك وبياناتها لا تتأثر.';

  @override
  String get tfilesNoResultsTitle => 'لا ملفات من هذا النوع';

  @override
  String tfilesNoResults(String kind) {
    return 'لا يوجد ⁨$kind⁩ مرفق بأي مهمة.';
  }

  @override
  String get tfilesClearFilter => 'إظهار كل الملفات';

  @override
  String tfilesFilterAll(int count) {
    return 'الكل ($count)';
  }

  @override
  String tfilesFilterKind(String kind, int count) {
    return '⁨$kind⁩ ($count)';
  }

  @override
  String get tfilesPickOne => 'اختر ملفًا لترى تفاصيله.';

  @override
  String tfilesRowLabel(String name, String task, String size) {
    return '⁨$name⁩، في ⁨$task⁩، ⁨$size⁩';
  }

  @override
  String get tfilesPendingBadge => 'ليس هنا بعد';

  @override
  String get tfilesPendingBody =>
      'لم يصل هذا الملف إلى هذا الجهاز بعد. يظهر هنا بمجرد مزامنته.';

  @override
  String get tfilesOpenTask => 'فتح المهمة';

  @override
  String get eisenLink => 'مصفوفة أيزنهاور';

  @override
  String get eisenPaletteCommand => 'الذهاب إلى مصفوفة أيزنهاور';

  @override
  String get eisenTitle => 'مصفوفة أيزنهاور';

  @override
  String get eisenIntro =>
      'المهام المفتوحة مرتبة حسب الإلحاح والأهمية. تحدد الأولوية الأهمية ويحدد تاريخ الاستحقاق الإلحاح، لذا فنقل مهمة يغيّر أحدهما أو كليهما.';

  @override
  String get eisenDoNow => 'افعل الآن';

  @override
  String get eisenDoNowHint => 'عاجلة ومهمة';

  @override
  String get eisenSchedule => 'جدول';

  @override
  String get eisenScheduleHint => 'مهمة وغير عاجلة';

  @override
  String get eisenDelegate => 'فوّض';

  @override
  String get eisenDelegateHint => 'عاجلة وغير مهمة';

  @override
  String get eisenEliminate => 'احذف';

  @override
  String get eisenEliminateHint => 'لا عاجلة ولا مهمة';

  @override
  String get eisenProjectLabel => 'المشروع';

  @override
  String get eisenAllProjects => 'كل المشاريع';

  @override
  String get eisenNoProjects => 'لا شيء للاختيار';

  @override
  String get eisenRules => 'قواعد الأرباع';

  @override
  String get eisenEmptyTitle => 'لا مهام مفتوحة للفرز';

  @override
  String get eisenEmptyBody =>
      'تفرز المصفوفة المهام التي ما زال عليك إنجازها. أضف مهمة لها أولوية وتاريخ استحقاق وستقع في أحد الأرباع.';

  @override
  String get eisenEmptyAction => 'الذهاب إلى المهام';

  @override
  String get eisenQuadrantEmpty => 'لا شيء هنا.';

  @override
  String eisenCountLabel(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مهمة',
      many: '$count مهمة',
      few: '$count مهام',
      two: 'مهمتان',
      one: 'مهمة واحدة',
      zero: 'لا مهام',
    );
    return '⁨$name⁩، $_temp0';
  }

  @override
  String eisenTaskMenu(String title) {
    return 'إجراءات ⁨$title⁩';
  }

  @override
  String get eisenTaskMenuLabel => 'إجراءات المهمة';

  @override
  String get eisenMoveTo => 'نقل إلى';

  @override
  String eisenMovedTo(String title, String quadrant) {
    return 'نُقلت \"⁨$title⁩\" إلى ⁨$quadrant⁩.';
  }

  @override
  String get eisenMoveFailed => 'تعذّر حفظ هذا النقل. أُعيدت المهمة كما كانت.';

  @override
  String get eisenMoveStale =>
      'تغيّرت هذه المهمة في مكان آخر، لذا لم تُنقل. انظر إليها مرة أخرى.';

  @override
  String get eisenRulesTitle => 'قواعد الأرباع';

  @override
  String get eisenRulesBody =>
      'اختر ما يُعدّ مهمًا وما يُعدّ عاجلًا. تُفرز المهام من جديد فورًا.';

  @override
  String get eisenImportantLabel => 'مهمة ابتداءً من';

  @override
  String eisenImportantOption(String priority) {
    return '⁨$priority⁩ وما فوق';
  }

  @override
  String get eisenUrgentLabel => 'عاجلة عندما يحين موعدها خلال';

  @override
  String eisenUrgentOption(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days يوم',
      many: '$days يومًا',
      few: '$days أيام',
      two: 'يومين',
      one: 'يوم واحد',
      zero: 'اليوم أو متأخرة',
    );
    return '$_temp0';
  }

  @override
  String get eisenSave => 'حفظ';

  @override
  String get eisenCancel => 'إلغاء';

  @override
  String get eisenSaving => 'جارٍ الحفظ';

  @override
  String get eisenRulesFailed => 'تعذّر حفظ القواعد. لم يتغير شيء.';

  @override
  String get sprintLink => 'السبرنتات';

  @override
  String get sprintPaletteCommand => 'الذهاب إلى السبرنتات';

  @override
  String get sprintTitle => 'السبرنتات';

  @override
  String get sprintNew => 'سبرنت جديد';

  @override
  String get sprintNewTitle => 'سبرنت جديد';

  @override
  String get sprintEditTitle => 'تعديل السبرنت';

  @override
  String get sprintEmptyTitle => 'لا سبرنتات بعد';

  @override
  String get sprintEmptyBody =>
      'السبرنت فترة زمنية قصيرة محددة، عادةً أسبوع أو أسبوعان، مع مجموعة مختارة من المهام لإنهائها خلالها. خطّط لواحد، وابدأه، وتابع مخطط الإنجاز التنازلي لترى هل أنت على الوتيرة المطلوبة. وعند انتهائه، قرّر ما يحدث لأي شيء لم يكتمل.';

  @override
  String get sprintPickOne => 'اختر سبرنتًا لترى مهامه وأرقامه.';

  @override
  String get sprintBackToList => 'كل السبرنتات';

  @override
  String get sprintPhasesLabel => 'مرحلة السبرنت';

  @override
  String get sprintPhasePlanned => 'التخطيط';

  @override
  String get sprintPhaseActive => 'نشط';

  @override
  String get sprintPhaseCompleted => 'مكتمل';

  @override
  String sprintTabLabel(String phase, int count) {
    return '⁨$phase⁩ ($count)';
  }

  @override
  String get sprintTabEmptyPlanned =>
      'لا سبرنت قيد التخطيط. أنشئ واحدًا لتبدأ اختيار المهام.';

  @override
  String get sprintTabEmptyActive => 'لا سبرنت جارٍ. ابدأ سبرنتًا مخططًا.';

  @override
  String get sprintTabEmptyCompleted => 'لم ينتهِ أي سبرنت بعد.';

  @override
  String sprintDates(String start, String end) {
    return 'من ⁨$start⁩ إلى ⁨$end⁩';
  }

  @override
  String sprintTileNumbers(int done, int tasks, int donePoints, int points) {
    return 'اكتملت $done من $tasks مهام، و$donePoints من $points نقاط';
  }

  @override
  String sprintStats(int done, int tasks, int donePoints, int points) {
    return 'اكتملت $done من $tasks مهام، واكتملت $donePoints من $points نقاط قصة.';
  }

  @override
  String sprintDaysLeft(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'بقي $days يوم',
      many: 'بقي $days يومًا',
      few: 'بقيت $days أيام',
      two: 'بقي يومان',
      one: 'بقي يوم واحد',
    );
    return '$_temp0';
  }

  @override
  String sprintOverdue(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'انتهى قبل $days يوم',
      many: 'انتهى قبل $days يومًا',
      few: 'انتهى قبل $days أيام',
      two: 'انتهى قبل يومين',
      one: 'انتهى قبل يوم',
    );
    return '$_temp0';
  }

  @override
  String get sprintStart => 'بدء السبرنت';

  @override
  String get sprintComplete => 'إكمال السبرنت';

  @override
  String get sprintEdit => 'تعديل';

  @override
  String get sprintDelete => 'حذف';

  @override
  String get sprintCancel => 'إلغاء';

  @override
  String get sprintSave => 'حفظ';

  @override
  String get sprintSaving => 'جارٍ حفظ السبرنت';

  @override
  String get sprintSaveFailed => 'تعذّر حفظ السبرنت. لم يتغير شيء.';

  @override
  String get sprintWriteFailed => 'تعذّر حفظ هذا التغيير، وتمت إعادته كما كان.';

  @override
  String sprintStartBlocked(String name) {
    return 'يمكن أن يكون سبرنت واحد فقط نشطًا. أكمل \"⁨$name⁩\" أولًا.';
  }

  @override
  String get sprintStartNotPlanned => 'لا يمكن بدء إلا سبرنت قيد التخطيط.';

  @override
  String sprintStarted(String name) {
    return 'بدأ \"⁨$name⁩\".';
  }

  @override
  String get sprintNameLabel => 'الاسم';

  @override
  String get sprintGoalLabel => 'الهدف';

  @override
  String get sprintOptional => 'اختياري';

  @override
  String get sprintStartLabel => 'يبدأ';

  @override
  String get sprintEndLabel => 'ينتهي';

  @override
  String get sprintErrorNameRequired => 'أعطِ السبرنت اسمًا.';

  @override
  String sprintErrorNameTooLong(int max) {
    return 'استخدم $max حرفًا أو أقل.';
  }

  @override
  String get sprintErrorDatesRequired => 'اختر تاريخ بدء وتاريخ انتهاء.';

  @override
  String get sprintErrorEndBeforeStart =>
      'لا يمكن أن ينتهي السبرنت قبل أن يبدأ.';

  @override
  String sprintCompleteTitle(String name) {
    return 'إكمال \"⁨$name⁩\"؟';
  }

  @override
  String get sprintCompleteAllDone => 'كل مهمة في هذا السبرنت منتهية.';

  @override
  String sprintCompleteUnfinished(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مهمة لم تنتهِ. ماذا يجب أن يحدث لها؟',
      many: '$count مهمة لم تنتهِ. ماذا يجب أن يحدث لها؟',
      few: '$count مهام لم تنتهِ. ماذا يجب أن يحدث لها؟',
      two: 'مهمتان لم تنتهيا. ماذا يجب أن يحدث لهما؟',
      one: 'مهمة واحدة لم تنتهِ. ماذا يجب أن يحدث لها؟',
    );
    return '$_temp0';
  }

  @override
  String get sprintCarryLabel => 'المهام غير المنتهية';

  @override
  String get sprintCarryNext => 'نقلها إلى سبرنت مخطط';

  @override
  String get sprintCarryNoNext => 'لا يوجد سبرنت مخطط لنقلها إليه.';

  @override
  String get sprintCarryTarget => 'النقل إلى';

  @override
  String get sprintNoneToPick => 'لا سبرنت مخطط';

  @override
  String get sprintCarryBacklog =>
      'إخراجها من السبرنت (العودة إلى قائمة الانتظار)';

  @override
  String get sprintCarryLeave => 'تركها في هذا السبرنت دون انتهاء';

  @override
  String get sprintCompleteConfirm => 'إكمال السبرنت';

  @override
  String get sprintCompleteFailed => 'تعذّر إكمال السبرنت. لم يتغير شيء.';

  @override
  String sprintCompleted(String name) {
    return 'اكتمل \"⁨$name⁩\".';
  }

  @override
  String sprintDeleteTitle(String name) {
    return 'حذف \"⁨$name⁩\"؟';
  }

  @override
  String get sprintDeleteMessage =>
      'تبقى المهام؛ يذهب السبرنت وقائمته فقط. يمكنك التراجع عن ذلك فور الحذف.';

  @override
  String get sprintDeleteMemberships => 'مهام أُخرجت من السبرنت';

  @override
  String get sprintDeleteConfirm => 'حذف السبرنت';

  @override
  String sprintDeleted(String name) {
    return 'تم حذف \"⁨$name⁩\".';
  }

  @override
  String get sprintBurndownTitle => 'مخطط الإنجاز التنازلي';

  @override
  String get sprintVelocityTitle => 'السرعة';

  @override
  String get sprintTasksTitle => 'المهام';

  @override
  String get sprintAddTasks => 'إضافة مهام';

  @override
  String get sprintTasksEmpty => 'لا مهام بعد. أضف بعضها من مهامك المفتوحة.';

  @override
  String sprintTasksAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'أُضيفت $count مهمة.',
      many: 'أُضيفت $count مهمة.',
      few: 'أُضيفت $count مهام.',
      two: 'أُضيفت مهمتان.',
      one: 'أُضيفت مهمة واحدة.',
    );
    return '$_temp0';
  }

  @override
  String sprintTaskRemoved(String title) {
    return 'أُزيلت \"⁨$title⁩\" من السبرنت.';
  }

  @override
  String sprintRemoveTask(String title) {
    return 'إزالة ⁨$title⁩ من السبرنت';
  }

  @override
  String sprintPointsFor(String title) {
    return 'نقاط القصة لـ⁨$title⁩';
  }

  @override
  String sprintPointsOption(int points) {
    String _temp0 = intl.Intl.pluralLogic(
      points,
      locale: localeName,
      other: '$points نقطة',
      many: '$points نقطة',
      few: '$points نقاط',
      two: 'نقطتان',
      one: 'نقطة واحدة',
    );
    return '$_temp0';
  }

  @override
  String get sprintVelocityEmpty =>
      'أكمل سبرنتًا لترى مقدار ما تنجزه في السبرنت الواحد.';

  @override
  String sprintVelocityRow(String name, int done, int committed) {
    return '⁨$name⁩: $done من $committed نقطة';
  }

  @override
  String sprintVelocityAverage(String points) {
    return 'متوسط آخر ثلاثة سبرنتات: ⁨$points⁩ نقطة.';
  }

  @override
  String get sprintPickTitle => 'إضافة مهام';

  @override
  String get sprintPickBody => 'المهام المفتوحة غير الموجودة في سبرنت آخر.';

  @override
  String get sprintPickSearch => 'ابحث في المهام';

  @override
  String get sprintPickClear => 'مسح البحث';

  @override
  String get sprintPickEmpty => 'كل مهمة مفتوحة موجودة في سبرنت بالفعل.';

  @override
  String get sprintPickNoMatch => 'لا توجد مهمة مطابقة.';

  @override
  String sprintPickRow(String title, int points) {
    return '⁨$title⁩ ($points نقطة)';
  }

  @override
  String sprintPickAdd(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'إضافة $count مهمة',
      many: 'إضافة $count مهمة',
      few: 'إضافة $count مهام',
      two: 'إضافة مهمتين',
      one: 'إضافة مهمة واحدة',
      zero: 'إضافة',
    );
    return '$_temp0';
  }

  @override
  String get sprintUnitPoints => 'نقاط';

  @override
  String get sprintUnitTasks => 'مهام';

  @override
  String get sprintLegendActual => 'المتبقي';

  @override
  String get sprintLegendIdeal => 'الوتيرة المثالية';

  @override
  String get sprintChartNone => 'لا توجد أيام لرسمها.';

  @override
  String sprintChartNotStarted(int total, String unit) {
    return 'لم يبدأ السبرنت. $total ⁨$unit⁩ للإنجاز.';
  }

  @override
  String sprintChartSummary(int remaining, int total, String unit, int ideal) {
    return 'بقي $remaining من $total ⁨$unit⁩؛ وكانت الوتيرة المنتظمة ستترك $ideal.';
  }

  @override
  String get ganttViewName => 'الخط الزمني';

  @override
  String get ganttTitle => 'خارطة الطريق';

  @override
  String get ganttProjectsLink => 'المشاريع';

  @override
  String get ganttScaleLabel => 'المقياس';

  @override
  String ganttScaleButton(String scale) {
    return 'المقياس: ⁨$scale⁩';
  }

  @override
  String get ganttScaleDay => 'يوم';

  @override
  String get ganttScaleWeek => 'أسبوع';

  @override
  String get ganttScaleMonth => 'شهر';

  @override
  String get ganttScaleQuarter => 'ربع سنة';

  @override
  String ganttQuarter(int quarter) {
    return 'ر $quarter';
  }

  @override
  String get ganttGroupBy => 'التجميع حسب';

  @override
  String ganttGroupButton(String group) {
    return 'التجميع: ⁨$group⁩';
  }

  @override
  String get ganttGroupNone => 'بلا تجميع';

  @override
  String get ganttGroupProject => 'المشروع';

  @override
  String get ganttGroupArea => 'المجال';

  @override
  String get ganttNoProject => 'بلا مشروع';

  @override
  String get ganttNoArea => 'بلا مجال';

  @override
  String get ganttCriticalPath => 'إظهار المسار الحرج';

  @override
  String get ganttLegend =>
      'يدل لون الشريط على الحالة. ويدل الجزء الممتلئ على التقدم. والخط العمودي هو اليوم.';

  @override
  String get ganttArrowsFailed =>
      'تعذّر تحميل أسهم التبعيات. ما زالت الأشرطة معروضة.';

  @override
  String ganttCycleNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مهمة جزء من تبعيات دائرية.',
      many: '$count مهمة جزء من تبعيات دائرية.',
      few: '$count مهام جزء من تبعيات دائرية.',
      two: 'مهمتان جزء من تبعيات دائرية.',
      one: 'مهمة واحدة جزء من تبعية دائرية.',
    );
    return '$_temp0';
  }

  @override
  String get ganttEmptyTitle => 'لا مهام مؤرخة للرسم';

  @override
  String get ganttEmptyMessage =>
      'أعطِ مهمة تاريخ بدء أو استحقاق وستظهر هنا كشريط.';

  @override
  String ganttSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count شريط',
      many: '$count شريطًا',
      few: '$count أشرطة',
      two: 'شريطان',
      one: 'شريط واحد',
    );
    return '$_temp0';
  }

  @override
  String ganttBarLabel(String title, String start, String end) {
    return '⁨$title⁩، من ⁨$start⁩ إلى ⁨$end⁩';
  }

  @override
  String get ganttBarCritical => 'على المسار الحرج';

  @override
  String ganttGroupLabel(int count, String label) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مهمة',
      many: '$count مهمة',
      few: '$count مهام',
      two: 'مهمتان',
      one: 'مهمة واحدة',
    );
    return '⁨$label⁩، $_temp0';
  }

  @override
  String get ganttActionEarlier => 'التقديم يومًا واحدًا';

  @override
  String get ganttActionLater => 'التأخير يومًا واحدًا';

  @override
  String get ganttActionLonger => 'إنهاء بعد يوم';

  @override
  String get ganttActionShorter => 'إنهاء قبل يوم';

  @override
  String get ganttReschedule => 'إعادة الجدولة';

  @override
  String ganttRescheduleTitle(String title) {
    return 'إعادة جدولة ⁨$title⁩';
  }

  @override
  String get ganttFieldStart => 'البدء';

  @override
  String get ganttFieldDue => 'الاستحقاق';

  @override
  String get ganttFieldDate => 'التاريخ';

  @override
  String get ganttRangeError => 'لا يمكن أن يسبق تاريخ الاستحقاق تاريخ البدء.';

  @override
  String get ganttSave => 'حفظ التواريخ';

  @override
  String get ganttOpenTask => 'فتح المهمة';

  @override
  String get ganttOpenDependencies => 'مخطط التبعيات';

  @override
  String ganttMoved(String title) {
    return 'أُعيدت جدولة ⁨$title⁩';
  }

  @override
  String ganttMovedConflict(String title, String blocker) {
    return 'أُعيدت جدولة ⁨$title⁩. وهي تتداخل الآن مع ⁨$blocker⁩ الذي تعتمد عليه.';
  }

  @override
  String ganttChangedElsewhere(String title) {
    return 'تغيّرت ⁨$title⁩ في مكان آخر. لم يُنقل شيء.';
  }

  @override
  String get cvsZoomIn => 'تكبير';

  @override
  String get cvsZoomOut => 'تصغير';

  @override
  String get cvsFit => 'ملاءمة كل شيء في الشاشة';

  @override
  String get cvsPrevious => 'العنصر السابق';

  @override
  String get cvsNext => 'العنصر التالي';

  @override
  String cvsZoomPercent(int percent) {
    return '$percent%';
  }

  @override
  String get cvsMinimap => 'خريطة عامة. المس لتحريك العرض.';

  @override
  String get cvsMoveLeft => 'نقل لليسار';

  @override
  String get cvsMoveRight => 'نقل لليمين';

  @override
  String get cvsMoveUp => 'نقل لأعلى';

  @override
  String get cvsMoveDown => 'نقل لأسفل';

  @override
  String get cvsGrow => 'تكبير الحجم';

  @override
  String get cvsShrink => 'تصغير الحجم';

  @override
  String get cvsOpen => 'فتح';

  @override
  String get cvsDelete => 'حذف';

  @override
  String get cvsLoading => 'جارٍ التحميل';

  @override
  String get cvsRetry => 'حاول مرة أخرى';

  @override
  String get mmapViewName => 'خريطة ذهنية';

  @override
  String get mmapCanvasLabel => 'خريطة ذهنية لمهامك';

  @override
  String get mmapRoot => 'كل المهام';

  @override
  String get mmapNoProject => 'بلا مشروع';

  @override
  String get mmapEmptyTitle => 'لا شيء لرسمه';

  @override
  String get mmapEmptyMessage => 'تظهر هنا المهام التي تضيفها كفروع.';

  @override
  String get mmapErrorTitle => 'لم تُحمَّل الخريطة الذهنية';

  @override
  String mmapSummary(int nodes, int links) {
    String _temp0 = intl.Intl.pluralLogic(
      nodes,
      locale: localeName,
      other: '$nodes عقدة',
      many: '$nodes عقدة',
      few: '$nodes عقد',
      two: 'عقدتان',
      one: 'عقدة واحدة',
    );
    String _temp1 = intl.Intl.pluralLogic(
      links,
      locale: localeName,
      other: '$links رابط',
      many: '$links رابطًا',
      few: '$links روابط',
      two: 'رابطان',
      one: 'رابط واحد',
    );
    return '$_temp0، $_temp1';
  }

  @override
  String mmapNodeRoot(String title) {
    return '⁨$title⁩، كل المهام';
  }

  @override
  String mmapNodeProject(String title) {
    return 'المشروع ⁨$title⁩';
  }

  @override
  String mmapNodeTask(String title) {
    return 'المهمة ⁨$title⁩';
  }

  @override
  String mmapNodeItem(String title) {
    return 'عنصر القائمة ⁨$title⁩';
  }

  @override
  String mmapNodeItemDone(String title) {
    return 'عنصر القائمة ⁨$title⁩، منجز';
  }

  @override
  String mmapNodeExpanded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'يُعرض $count فرع',
      many: 'يُعرض $count فرعًا',
      few: 'تُعرض $count فروع',
      two: 'يُعرض فرعان',
      one: 'يُعرض فرع واحد',
    );
    return '$_temp0';
  }

  @override
  String mmapNodeCollapsed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count فرع مخفي',
      many: '$count فرعًا مخفيًا',
      few: '$count فروع مخفية',
      two: 'فرعان مخفيان',
      one: 'فرع واحد مخفي',
    );
    return '$_temp0';
  }

  @override
  String get mmapExpand => 'توسيع';

  @override
  String get mmapCollapse => 'طيّ';

  @override
  String get mmapAddChild => 'إضافة فرع';

  @override
  String get mmapAddChildTitle => 'أضف مهمة هنا';

  @override
  String get mmapAddChildHint => 'اسم المهمة';

  @override
  String get mmapCancel => 'إلغاء';

  @override
  String get mmapClear => 'مسح البحث';

  @override
  String get mmapMoveTo => 'نقل إلى…';

  @override
  String mmapMoveTitle(String title) {
    return 'نقل ⁨$title⁩ تحت';
  }

  @override
  String get mmapMoveSearch => 'ابحث في المهام';

  @override
  String get mmapMoveNone => 'بلا أصل (المستوى الأعلى)';

  @override
  String get mmapMoveNoMatch => 'لا توجد مهمة مطابقة.';

  @override
  String get mmapPickNodeFirst => 'حدّد عقدة أولًا.';

  @override
  String get mmapPickTaskFirst => 'حدّد مهمة أولًا.';

  @override
  String mmapMoved(String title) {
    return 'نُقلت ⁨$title⁩';
  }

  @override
  String mmapCycleRefused(String title) {
    return 'لا يمكن وضع ⁨$title⁩ هناك: ستصبح تحت نفسها.';
  }

  @override
  String get mmapRelationsFailed =>
      'تعذّر تحميل روابط الأصل. تُعرض المهام بدونها.';

  @override
  String get mmapSaveImage => 'حفظ كصورة';

  @override
  String get mmapSaveImageTitle => 'احفظ الخريطة الذهنية كصورة';

  @override
  String get mmapImageName => 'mind-map.png';

  @override
  String get mmapImageSaved => 'تم حفظ الصورة.';

  @override
  String get mmapImageFailed => 'تعذّر حفظ الصورة.';

  @override
  String get depgTitle => 'التبعيات';

  @override
  String get depgProjectsLink => 'المشاريع';

  @override
  String depgProjectButton(String name) {
    return 'المشروع: ⁨$name⁩';
  }

  @override
  String get depgProjectMenu => 'اختر مشروعًا';

  @override
  String get depgNoProject => 'بلا مشروع';

  @override
  String get depgNoTasksTitle => 'لا مهام هنا';

  @override
  String get depgNoTasksMessage =>
      'أضف مهام إلى هذا المشروع، ثم حدّد أيها ينتظر غيره.';

  @override
  String get depgEmptyTitle => 'لم تُحدَّد تبعيات';

  @override
  String get depgEmptyMessage =>
      'تعني التبعية أن مهمة لا يمكن أن تبدأ قبل أن تنتهي أخرى. أضف واحدة لترى الترتيب والمسار الحرج.';

  @override
  String get depgAdd => 'إضافة تبعية';

  @override
  String get depgLinksFailed => 'تعذّر تحميل روابط التبعيات.';

  @override
  String get depgCycleTitle => 'تبعية دائرية';

  @override
  String depgCycleMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count حلقة من المهام تنتظر بعضها، فلا ترتيب ممكن:',
      many: '$count حلقة من المهام تنتظر بعضها، فلا ترتيب ممكن:',
      few: '$count حلقات من المهام تنتظر بعضها، فلا ترتيب ممكن:',
      two: 'حلقتان من المهام تنتظران بعضهما، فلا ترتيب ممكن:',
      one: 'حلقة واحدة من المهام تنتظر بعضها، فلا ترتيب ممكن:',
    );
    return '$_temp0';
  }

  @override
  String get depgCritical => 'إظهار المسار الحرج';

  @override
  String depgCriticalSummary(int count, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مهمة',
      many: '$count مهمة',
      few: '$count مهام',
      two: 'مهمتان',
      one: 'مهمة واحدة',
    );
    String _temp1 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days يوم',
      many: '$days يومًا',
      few: '$days أيام',
      two: 'يومان',
      one: 'يوم واحد',
    );
    return 'أطول سلسلة: $_temp0، $_temp1.';
  }

  @override
  String get depgCanvasLabel => 'مخطط التبعيات';

  @override
  String get depgErrorTitle => 'لم يُحمَّل المخطط';

  @override
  String depgSummary(int nodes, int links) {
    String _temp0 = intl.Intl.pluralLogic(
      nodes,
      locale: localeName,
      other: '$nodes مهمة',
      many: '$nodes مهمة',
      few: '$nodes مهام',
      two: 'مهمتان',
      one: 'مهمة واحدة',
    );
    String _temp1 = intl.Intl.pluralLogic(
      links,
      locale: localeName,
      other: '$links تبعية',
      many: '$links تبعية',
      few: '$links تبعيات',
      two: 'تبعيتان',
      one: 'تبعية واحدة',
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
      other: 'تنتظر $count مهمة',
      many: 'تنتظر $count مهمة',
      few: 'تنتظر $count مهام',
      two: 'تنتظر مهمتين',
      one: 'تنتظر مهمة واحدة',
    );
    return '$_temp0';
  }

  @override
  String depgNodeBlocks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تحجب $count مهمة',
      many: 'تحجب $count مهمة',
      few: 'تحجب $count مهام',
      two: 'تحجب مهمتين',
      one: 'تحجب مهمة واحدة',
    );
    return '$_temp0';
  }

  @override
  String get depgNodeCyclic => 'جزء من تبعية دائرية';

  @override
  String get depgNodeCritical => 'على المسار الحرج';

  @override
  String get depgStatusCompleted => 'مكتملة';

  @override
  String get depgStatusInProgress => 'قيد التنفيذ';

  @override
  String get depgStatusPending => 'قيد الانتظار';

  @override
  String get depgStatusNotStarted => 'لم تبدأ';

  @override
  String get depgStatusOnHold => 'معلّقة';

  @override
  String get depgStatusCancelled => 'ملغاة';

  @override
  String get depgBlockedByHeading => 'تنتظر';

  @override
  String get depgBlocksHeading => 'تحجب';

  @override
  String get depgNone => 'لا شيء';

  @override
  String depgRemoveLabel(String title) {
    return 'إزالة التبعية على ⁨$title⁩';
  }

  @override
  String get depgOpenTask => 'فتح المهمة';

  @override
  String get depgPickBlocked => 'أي مهمة يجب أن تنتظر؟';

  @override
  String depgPickBlocker(String title) {
    return 'ماذا تنتظر ⁨$title⁩؟';
  }

  @override
  String get depgSearch => 'ابحث في المهام';

  @override
  String get depgClearSearch => 'مسح البحث';

  @override
  String get depgNoMatch => 'لا توجد مهمة مطابقة.';

  @override
  String depgAdded(String blocked, String blocker) {
    return '⁨$blocked⁩ تنتظر الآن ⁨$blocker⁩.';
  }

  @override
  String depgRemoved(String blocked, String blocker) {
    return '⁨$blocked⁩ لم تعد تنتظر ⁨$blocker⁩.';
  }

  @override
  String depgCycleRefused(String blocked, String blocker) {
    return 'لا يمكن أن تنتظر ⁨$blocked⁩ المهمة ⁨$blocker⁩: فـ⁨$blocker⁩ تنتظرها بالفعل، مباشرة أو عبر مهام أخرى.';
  }

  @override
  String get depgSameTask => 'لا يمكن لمهمة أن تنتظر نفسها.';

  @override
  String get depgRefused => 'تعذّرت إضافة هذه التبعية.';

  @override
  String get wbTitle => 'السبّورة';

  @override
  String get wbUntitled => 'لوحة بلا عنوان';

  @override
  String get wbBoardsLink => 'كل اللوحات';

  @override
  String get wbNewBoard => 'لوحة جديدة';

  @override
  String get wbNewBoardTitle => 'سبّورة جديدة';

  @override
  String get wbBoardNameHint => 'اسم اللوحة';

  @override
  String get wbCreate => 'إنشاء';

  @override
  String get wbCancel => 'إلغاء';

  @override
  String get wbSave => 'حفظ';

  @override
  String wbEdited(String date) {
    return 'عُدّلت ⁨$date⁩';
  }

  @override
  String get wbFirstTitle => 'لا سبّورات بعد';

  @override
  String get wbFirstMessage =>
      'تحمل السبّورة ملاحظات وأشكالًا ورسومات وبطاقات تشير إلى مهامك. أنشئ واحدة لتفكّر في أمر ما.';

  @override
  String get wbGoneTitle => 'هذه اللوحة اختفت';

  @override
  String get wbGoneMessage =>
      'حُذفت، ربما على جهاز آخر. ارجع إلى قائمة اللوحات.';

  @override
  String get wbCanvasLabel => 'السبّورة';

  @override
  String get wbEmptyTitle => 'لوحة فارغة';

  @override
  String get wbEmptyMessage =>
      'أضف ملاحظة أو شكلًا أو بطاقة مهمة من الأزرار أعلاه.';

  @override
  String get wbErrorTitle => 'لم تُحمَّل اللوحة';

  @override
  String wbSummary(int elements, int links) {
    String _temp0 = intl.Intl.pluralLogic(
      elements,
      locale: localeName,
      other: '$elements عنصر',
      many: '$elements عنصرًا',
      few: '$elements عناصر',
      two: 'عنصران',
      one: 'عنصر واحد',
    );
    String _temp1 = intl.Intl.pluralLogic(
      links,
      locale: localeName,
      other: '$links رابط',
      many: '$links رابطًا',
      few: '$links روابط',
      two: 'رابطان',
      one: 'رابط واحد',
    );
    return '$_temp0، $_temp1';
  }

  @override
  String get wbKindSticky => 'ملاحظة';

  @override
  String get wbKindText => 'نص';

  @override
  String get wbKindRectangle => 'مستطيل';

  @override
  String get wbKindRounded => 'مربع بزوايا مستديرة';

  @override
  String get wbKindEllipse => 'شكل بيضاوي';

  @override
  String get wbKindDiamond => 'معيّن';

  @override
  String get wbKindFrame => 'إطار';

  @override
  String get wbKindStroke => 'رسم';

  @override
  String get wbKindConnector => 'رابط';

  @override
  String get wbKindCard => 'بطاقة مهمة';

  @override
  String get wbAddNote => 'إضافة ملاحظة';

  @override
  String get wbAddText => 'إضافة نص';

  @override
  String get wbAddShape => 'إضافة شكل';

  @override
  String get wbLinkTask => 'ربط مهمة';

  @override
  String get wbConnect => 'وصل بـ…';

  @override
  String get wbPenOn => 'رسم';

  @override
  String get wbPenOff => 'إيقاف الرسم';

  @override
  String get wbColour => 'اللون';

  @override
  String get wbToneNeutral => 'رمادي';

  @override
  String get wbToneGreen => 'أخضر';

  @override
  String get wbToneYellow => 'أصفر';

  @override
  String get wbToneBlue => 'أزرق';

  @override
  String get wbToneRed => 'أحمر';

  @override
  String get wbFront => 'إحضار للأمام';

  @override
  String get wbBack => 'إرسال للخلف';

  @override
  String get wbDuplicate => 'تكرار';

  @override
  String get wbDelete => 'حذف';

  @override
  String get wbUndo => 'تراجع';

  @override
  String get wbRedo => 'إعادة';

  @override
  String get wbPickFirst => 'حدّد شيئًا على اللوحة أولًا.';

  @override
  String get wbSaveImage => 'حفظ كصورة';

  @override
  String get wbSaveImageTitle => 'احفظ السبّورة كصورة';

  @override
  String get wbImageName => 'whiteboard.png';

  @override
  String get wbImageSaved => 'تم حفظ الصورة.';

  @override
  String get wbImageFailed => 'تعذّر حفظ الصورة.';

  @override
  String get wbSaving => 'جارٍ الحفظ…';

  @override
  String get wbSaved => 'تم الحفظ للتو';

  @override
  String get wbNotSaved => 'لم يُحفظ. تغييرك محفوظ هنا.';

  @override
  String get wbRetry => 'إعادة المحاولة';

  @override
  String get wbSaveFailedToast => 'تعذّر حفظ هذا التغيير.';

  @override
  String get wbChangedElsewhere =>
      'تغيّر ذلك في مكان آخر أولًا. لم يُطبَّق تغييرك.';

  @override
  String get wbHistoryRefused => 'تم تخطي تلك الخطوة: تغيّر العنصر بعد ذلك.';

  @override
  String wbEditTitle(String kind) {
    return 'تعديل ⁨$kind⁩';
  }

  @override
  String get wbTextHint => 'كلمات';

  @override
  String wbConnectTitle(String from) {
    return 'وصل ⁨$from⁩ بـ';
  }

  @override
  String get wbConnectNone => 'لا يوجد شيء آخر على اللوحة للوصل به.';

  @override
  String get wbLinkTitle => 'ربط مهمة';

  @override
  String get wbSearchTasks => 'ابحث في المهام';

  @override
  String get wbClearSearch => 'مسح البحث';

  @override
  String get wbNoTask => 'لا توجد مهمة مطابقة.';

  @override
  String get wbTaskGone => 'لم تُعثر على المهمة';

  @override
  String get wbMoveUndo => 'نقل';

  @override
  String get wbResizeUndo => 'تغيير الحجم';

  @override
  String get wbEditUndo => 'تعديل النص';

  @override
  String get wbDuplicateUndo => 'تكرار';

  @override
  String get wbElementsList => 'قائمة العناصر';

  @override
  String get wbElementsListTitle => 'عناصر هذه اللوحة';

  @override
  String get wbElementsListEmpty => 'لا توجد عناصر على هذه اللوحة بعد.';

  @override
  String wbElementPlace(String name, String x, String y, String w, String h) {
    return '⁨$name⁩، عند ⁨$x⁩، ⁨$y⁩، الحجم ⁨$w⁩ × ⁨$h⁩';
  }

  @override
  String wbConnectorLine(String from, String to) {
    return 'رابط من ⁨$from⁩ إلى ⁨$to⁩';
  }

  @override
  String get kgrTitle => 'مخطط المعرفة';

  @override
  String get kgrNotesLink => 'الملاحظات';

  @override
  String get kgrEmptyTitle => 'لا ملاحظات للربط بعد';

  @override
  String get kgrEmptyMessage =>
      'اكتب بضع ملاحظات واربطها ببعضها أو بالوسوم أو بالمهام. يرسم المخطط نفسه من هذه الروابط.';

  @override
  String get kgrCanvasLabel => 'مخطط المعرفة';

  @override
  String get kgrNothingTitle => 'لا شيء للعرض';

  @override
  String get kgrNothingMessage =>
      'أعد تشغيل الملاحظات أو المهام، أو اعرض كل شيء.';

  @override
  String get kgrErrorTitle => 'لم يُحمَّل المخطط';

  @override
  String kgrSummary(int nodes, int links, int orphans) {
    String _temp0 = intl.Intl.pluralLogic(
      nodes,
      locale: localeName,
      other: '$nodes عقدة',
      many: '$nodes عقدة',
      few: '$nodes عقد',
      two: 'عقدتان',
      one: 'عقدة واحدة',
    );
    String _temp1 = intl.Intl.pluralLogic(
      links,
      locale: localeName,
      other: '$links رابط',
      many: '$links رابطًا',
      few: '$links روابط',
      two: 'رابطان',
      one: 'رابط واحد',
    );
    String _temp2 = intl.Intl.pluralLogic(
      orphans,
      locale: localeName,
      other: '$orphans بلا روابط',
      many: '$orphans بلا روابط',
      few: '$orphans بلا روابط',
      two: 'اثنتان بلا روابط',
      one: 'واحدة بلا روابط',
    );
    return '$_temp0، $_temp1، $_temp2';
  }

  @override
  String kgrNodeNote(int count, String title) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count رابط',
      many: '$count رابطًا',
      few: '$count روابط',
      two: 'رابطان',
      one: 'رابط واحد',
    );
    return 'الملاحظة ⁨$title⁩، $_temp0';
  }

  @override
  String kgrNodeTask(int count, String title) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count رابط',
      many: '$count رابطًا',
      few: '$count روابط',
      two: 'رابطان',
      one: 'رابط واحد',
    );
    return 'المهمة ⁨$title⁩، $_temp0';
  }

  @override
  String get kgrSearchHint => 'ابحث عن ملاحظة أو مهمة';

  @override
  String get kgrSearchClear => 'مسح البحث';

  @override
  String get kgrFind => 'بحث';

  @override
  String get kgrClusterBy => 'التجميع حسب';

  @override
  String kgrClusterButton(String cluster) {
    return 'التجميع: ⁨$cluster⁩';
  }

  @override
  String get kgrClusterNone => 'بلا تجميع';

  @override
  String get kgrClusterTag => 'الوسم';

  @override
  String get kgrClusterFolder => 'المجلد';

  @override
  String get kgrShowNotes => 'إظهار الملاحظات';

  @override
  String get kgrShowTasks => 'إظهار المهام';

  @override
  String get kgrOpen => 'فتح';

  @override
  String get kgrNeighbours => 'إظهار المجاورات';

  @override
  String get kgrShowAll => 'إظهار كل شيء';

  @override
  String get kgrPickFirst => 'حدّد ملاحظة أو مهمة أولًا.';

  @override
  String kgrLocalNote(int shown, int total) {
    return 'يُعرض $shown من $total عقدة حول العقدة المختارة.';
  }

  @override
  String get kgrLegend =>
      'تُظهر الخطوط الروابط في النص ومع المهام، والملاحظات التي تشترك في وسم أو مهمة. سحب العقدة يحرّكها فقط حاليًا؛ ويُرسم المخطط من بياناتك.';

  @override
  String get anlTitle => 'التحليلات';

  @override
  String get anlSubtitle => 'رؤى من مهامك وعاداتك ووقت تركيزك وأهدافك.';

  @override
  String get anlPeriodControl => 'الفترة الزمنية';

  @override
  String get anlPeriod7d => '7 أيام';

  @override
  String get anlPeriod30d => '30 يومًا';

  @override
  String get anlPeriod90d => '90 يومًا';

  @override
  String get anlPeriod1y => 'سنة';

  @override
  String get anlPeriodCustom => 'مخصصة';

  @override
  String anlRange(DateTime start, DateTime end) {
    final intl.DateFormat startDateFormat = intl.DateFormat.yMMMd(localeName);
    final String startString = startDateFormat.format(start);
    final intl.DateFormat endDateFormat = intl.DateFormat.yMMMd(localeName);
    final String endString = endDateFormat.format(end);

    return 'من $startString إلى $endString';
  }

  @override
  String anlRangeShort(DateTime start, DateTime end) {
    final intl.DateFormat startDateFormat = intl.DateFormat.MMMd(localeName);
    final String startString = startDateFormat.format(start);
    final intl.DateFormat endDateFormat = intl.DateFormat.MMMd(localeName);
    final String endString = endDateFormat.format(end);

    return 'من $startString إلى $endString';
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

    return 'أسبوع $dateString';
  }

  @override
  String anlMonth(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMM(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String anlMinutes(int minutes) {
    return '$minutes د';
  }

  @override
  String anlHoursMinutes(int hours, int minutes) {
    return '$hours س $minutes د';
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
  String get anlCustomTitle => 'فترة مخصصة';

  @override
  String get anlCustomStart => 'من';

  @override
  String get anlCustomEnd => 'إلى';

  @override
  String get anlCustomApply => 'تطبيق';

  @override
  String get anlCustomCancel => 'إلغاء';

  @override
  String get anlCustomInvalid => 'تاريخ النهاية قبل تاريخ البداية.';

  @override
  String get anlChooseCharts => 'اختيار الرسوم';

  @override
  String get anlChooseTitle => 'الرسوم المعروضة';

  @override
  String get anlChooseBody =>
      'أوقف الرسوم التي لا تحتاج إليها. يُحفظ الاختيار على هذا الجهاز.';

  @override
  String get anlChooseShowAll => 'إظهار الكل';

  @override
  String get anlChooseDone => 'تم';

  @override
  String get anlAllHiddenTitle => 'كل الرسوم مخفية';

  @override
  String get anlAllHiddenBody => 'أظهر الرسوم مرة أخرى لترى تحليلاتك.';

  @override
  String anlChartErrorTitle(String chart) {
    return 'تعذّر تحميل ⁨$chart⁩';
  }

  @override
  String get anlChartErrorBody => 'الرسوم الأخرى لا تتأثر. حاول مرة أخرى.';

  @override
  String get anlNotEnoughTitle => 'لا بيانات كافية بعد';

  @override
  String anlNotEnoughNeeds(String needs) {
    return 'يحتاج هذا إلى ⁨$needs⁩.';
  }

  @override
  String get anlShowNumbers => 'إظهار الأرقام';

  @override
  String get anlHideNumbers => 'إخفاء الأرقام';

  @override
  String get anlScoreTitle => 'درجة الإنتاجية';

  @override
  String anlScoreValue(int score) {
    return '$score من 100';
  }

  @override
  String anlScorePartCompletion(int percent) {
    return 'الإكمال $percent%';
  }

  @override
  String anlScorePartOnTime(int percent) {
    return 'في الوقت $percent%';
  }

  @override
  String anlScorePartFocus(int percent) {
    return 'أيام التركيز $percent%';
  }

  @override
  String anlScoreUp(int points, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'الأيام الـ$days السابقة',
      many: 'الأيام الـ$days السابقة',
      few: 'الأيام الـ$days السابقة',
      two: 'اليومين السابقين',
      one: 'اليوم السابق',
    );
    return 'أعلى بمقدار $points نقاط عن $_temp0';
  }

  @override
  String anlScoreDown(int points, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'الأيام الـ$days السابقة',
      many: 'الأيام الـ$days السابقة',
      few: 'الأيام الـ$days السابقة',
      two: 'اليومين السابقين',
      one: 'اليوم السابق',
    );
    return 'أقل بمقدار $points نقاط عن $_temp0';
  }

  @override
  String anlScoreSame(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'الأيام الـ$days السابقة',
      many: 'الأيام الـ$days السابقة',
      few: 'الأيام الـ$days السابقة',
      two: 'اليومين السابقين',
      one: 'اليوم السابق',
    );
    return 'مثل $_temp0';
  }

  @override
  String anlScoreNoBase(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'الأيام الـ$days السابقة',
      many: 'الأيام الـ$days السابقة',
      few: 'الأيام الـ$days السابقة',
      two: 'اليومين السابقين',
      one: 'اليوم السابق',
    );
    return 'لا درجة لـ$_temp0 للمقارنة';
  }

  @override
  String get anlNeedsScore =>
      'مهام أُنشئت أو اكتملت، أو جلسات تركيز، في هذه الفترة';

  @override
  String anlDeltaUp(int percent, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'الأيام الـ$days السابقة',
      many: 'الأيام الـ$days السابقة',
      few: 'الأيام الـ$days السابقة',
      two: 'اليومين السابقين',
      one: 'اليوم السابق',
    );
    return 'أعلى بنسبة $percent% عن $_temp0';
  }

  @override
  String anlDeltaDown(int percent, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'الأيام الـ$days السابقة',
      many: 'الأيام الـ$days السابقة',
      few: 'الأيام الـ$days السابقة',
      two: 'اليومين السابقين',
      one: 'اليوم السابق',
    );
    return 'أقل بنسبة $percent% عن $_temp0';
  }

  @override
  String anlDeltaSame(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'الأيام الـ$days السابقة',
      many: 'الأيام الـ$days السابقة',
      few: 'الأيام الـ$days السابقة',
      two: 'اليومين السابقين',
      one: 'اليوم السابق',
    );
    return 'مثل $_temp0';
  }

  @override
  String anlDeltaNoBase(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'الأيام الـ$days السابقة',
      many: 'الأيام الـ$days السابقة',
      few: 'الأيام الـ$days السابقة',
      two: 'اليومين السابقين',
      one: 'اليوم السابق',
    );
    return 'لا بيانات في $_temp0';
  }

  @override
  String get anlFigCompleted => 'المهام المكتملة';

  @override
  String get anlFigRate => 'معدل الإكمال';

  @override
  String get anlFigRateNeeds => 'يحتاج إلى مهمة أُنشئت في هذه الفترة';

  @override
  String get anlFigFocus => 'وقت التركيز';

  @override
  String get anlFigHabits => 'انتظام العادات';

  @override
  String get anlFigHabitsNeeds => 'جدول يوم عادة لترى هذا';

  @override
  String get anlFigStreak => 'السلسلة النشطة';

  @override
  String get anlFigNone => 'لا شيء بعد';

  @override
  String anlFigDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days يوم',
      many: '$days يومًا',
      few: '$days أيام',
      two: 'يومان',
      one: 'يوم واحد',
    );
    return '$_temp0';
  }

  @override
  String anlFigLongest(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days يوم',
      many: '$days يومًا',
      few: '$days أيام',
      two: 'يومان',
      one: 'يوم واحد',
    );
    return 'الأطول $_temp0';
  }

  @override
  String get anlTrendTitle => 'المهام المنشأة والمكتملة';

  @override
  String get anlVelocityTitle => 'السرعة الأسبوعية';

  @override
  String get anlVelocitySubtitle =>
      'المهام المكتملة في الأسبوع، آخر 12 أسبوعًا';

  @override
  String get anlStatusTitle => 'المهام حسب الحالة';

  @override
  String get anlPriorityTitle => 'المهام حسب الأولوية';

  @override
  String get anlTimePriorityTitle => 'الوقت لكل أولوية';

  @override
  String get anlTimePrioritySubtitle => 'متوسط الوقت المستغرق لكل مهمة';

  @override
  String get anlEstimatesTitle => 'التقديرات مقابل الوقت المستغرق';

  @override
  String get anlHeatTitle => 'متى تنهي المهام';

  @override
  String get anlHeatSubtitle => 'الإنجازات حسب يوم الأسبوع وساعة اليوم';

  @override
  String get anlBurndownTitle => 'المهام المفتوحة';

  @override
  String get anlBurndownSubtitle => 'المهام المفتوحة في نهاية كل يوم';

  @override
  String get anlTimeProjectTitle => 'الوقت لكل مشروع';

  @override
  String get anlTimeAreaTitle => 'الوقت لكل مجال';

  @override
  String get anlFocusTitle => 'وقت التركيز';

  @override
  String get anlHabitsTitle => 'إنجاز العادات';

  @override
  String get anlMoodTitle => 'المزاج والإنتاجية';

  @override
  String get anlMoodSubtitle => 'نقطة واحدة لكل يوم له سجل مزاج';

  @override
  String get anlGoalsTitle => 'تقدم الأهداف';

  @override
  String anlMonthlyTitle(String month) {
    return 'التقرير الشهري: ⁨$month⁩';
  }

  @override
  String get anlMonthlyChooserName => 'التقرير الشهري';

  @override
  String get anlNeedsTrend =>
      'مهام أُنشئت أو اكتملت في جزأين منفصلين على الأقل من هذه الفترة';

  @override
  String get anlNeedsVelocity =>
      'مهمة مكتملة واحدة على الأقل في آخر 12 أسبوعًا';

  @override
  String get anlNeedsStatus =>
      'مهمة واحدة على الأقل أُنشئت أو استحقت أو اكتملت في هذه الفترة';

  @override
  String get anlNeedsPriority =>
      'مهمة واحدة على الأقل لها أولوية في هذه الفترة';

  @override
  String get anlNeedsTimePriority => 'وقت مُتتبَّع على مهام لها أولوية';

  @override
  String get anlNeedsEstimates => 'مهام لها تقدير ووقت مُتتبَّع معًا';

  @override
  String get anlNeedsHeat => '5 مهام مكتملة على الأقل مع وقت مسجَّل من اليوم';

  @override
  String get anlNeedsBurndown => 'مهمة مفتوحة واحدة على الأقل في هذه الفترة';

  @override
  String get anlNeedsTimeProject => 'وقت مُتتبَّع في هذه الفترة مسند إلى مشروع';

  @override
  String get anlNeedsTimeArea => 'وقت مُتتبَّع في هذه الفترة مسند إلى مجال';

  @override
  String get anlNeedsFocus => 'جلسة تركيز منتهية واحدة على الأقل في هذه الفترة';

  @override
  String get anlNeedsHabits => 'يوم عادة مجدول واحد على الأقل في هذه الفترة';

  @override
  String get anlNeedsMood =>
      '3 أيام على الأقل لها سجل مزاج مع وقت تركيز أو مهمة مكتملة';

  @override
  String get anlNeedsGoals => 'هدف له نتيجة رئيسية، في ربع بدأ بالفعل';

  @override
  String anlNeedsMonthly(String month) {
    return 'بعض النشاط في ⁨$month⁩';
  }

  @override
  String get anlLegendCreated => 'منشأة';

  @override
  String get anlLegendCompleted => 'مكتملة';

  @override
  String get anlLegendRemaining => 'المهام المفتوحة';

  @override
  String get anlLegendIdeal => 'الوتيرة المثالية';

  @override
  String get anlLegendOver => 'استغرق أطول من المقدَّر';

  @override
  String get anlLegendOnTrack => 'قريب من المقدَّر';

  @override
  String get anlLegendUnder => 'أسرع من المقدَّر';

  @override
  String get anlNoProject => 'بلا مشروع';

  @override
  String get anlNoArea => 'بلا مجال';

  @override
  String get anlHabitGone => 'عادة محذوفة';

  @override
  String anlTrendSummary(int created, int completed, int rate) {
    return 'أُنشئت $created مهمة واكتملت $completed مهمة. ومن المهام التي أُنشئت في هذه الفترة، اكتمل $rate%.';
  }

  @override
  String anlTrendRow(int created, int completed) {
    return 'أُنشئ $created، واكتمل $completed';
  }

  @override
  String anlVelocitySummary(String average, int current) {
    return 'متوسط ⁨$average⁩ مهمة في الأسبوع؛ و$current حتى الآن هذا الأسبوع.';
  }

  @override
  String anlStatusSummary(int total, String breakdown) {
    return '$total مهمة: ⁨$breakdown⁩.';
  }

  @override
  String anlTimePriorityRow(String average, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مهمة',
      many: '$count مهمة',
      few: '$count مهام',
      two: 'مهمتان',
      one: 'مهمة واحدة',
    );
    return '⁨$average⁩ في المتوسط، $_temp0';
  }

  @override
  String anlEstimatesSummary(
      int total, String estimated, String spent, int accuracy) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total مهمة',
      many: '$total مهمة',
      few: '$total مهام',
      two: 'مهمتان',
      one: 'مهمة واحدة',
    );
    return '$_temp0 لها تقدير: المخطط ⁨$estimated⁩، والمستغرق ⁨$spent⁩، والدقة $accuracy%.';
  }

  @override
  String get anlEstimatesVariance => 'الوقت المستغرق مقابل التقدير';

  @override
  String get anlEstimatesNoVariance => 'تمامًا كما قُدِّر';

  @override
  String anlEstimatesOver(String time) {
    return 'زيادة ⁨$time⁩';
  }

  @override
  String anlEstimatesUnder(String time) {
    return 'نقص ⁨$time⁩';
  }

  @override
  String anlHeatSummary(int total, String day, String hour) {
    return 'اكتملت $total مهمة. أكثرها يوم ⁨$day⁩، نحو الساعة ⁨$hour⁩.';
  }

  @override
  String anlBurndownSummary(int first, int last) {
    return 'انتقلت المهام المفتوحة من $first إلى $last خلال الفترة.';
  }

  @override
  String anlBurndownRow(int remaining, int ideal) {
    return '$remaining مفتوحة، المثالي $ideal';
  }

  @override
  String anlFocusSummary(String total, int sessions, int days, String average) {
    String _temp0 = intl.Intl.pluralLogic(
      sessions,
      locale: localeName,
      other: '$sessions جلسة',
      many: '$sessions جلسة',
      few: '$sessions جلسات',
      two: 'جلستين',
      one: 'جلسة واحدة',
    );
    String _temp1 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days يوم',
      many: '$days يومًا',
      few: '$days أيام',
      two: 'يومين',
      one: 'يوم واحد',
    );
    return '⁨$total⁩ من التركيز في $_temp0 على مدى $_temp1، بمعدل ⁨$average⁩ للجلسة.';
  }

  @override
  String get anlFocusTotal => 'إجمالي وقت التركيز';

  @override
  String get anlFocusSessions => 'الجلسات';

  @override
  String get anlFocusActiveDays => 'أيام فيها تركيز';

  @override
  String get anlFocusAverageDay => 'المتوسط في يوم فيه تركيز';

  @override
  String get anlFocusBestDay => 'أفضل يوم';

  @override
  String get anlFocusBestWeekday => 'أفضل يوم في الأسبوع';

  @override
  String anlHabitRow(int percent, int done, int eligible) {
    return '$percent% ($done من $eligible)';
  }

  @override
  String anlHabitsSummary(int percent, int done, int eligible) {
    return 'أُنجز $percent% من أيام العادات المجدولة: $done من $eligible. الأيام المتخطّاة مستبعدة.';
  }

  @override
  String get anlMoodStrongPositive => 'المزاج والإنتاجية يرتفعان معًا بقوة';

  @override
  String get anlMoodModeratePositive =>
      'يميل المزاج والإنتاجية إلى الارتفاع معًا';

  @override
  String get anlMoodWeak => 'المزاج والإنتاجية لا يظهران صلة تُذكر';

  @override
  String get anlMoodModerateNegative =>
      'تميل الإنتاجية إلى الارتفاع في الأيام ذات المزاج الأدنى';

  @override
  String get anlMoodStrongNegative =>
      'الإنتاجية أعلى بقوة في الأيام ذات المزاج الأدنى';

  @override
  String anlMoodSummary(String strength, String r, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days يوم',
      many: '$days يومًا',
      few: '$days أيام',
      two: 'يومين',
      one: 'يوم واحد',
    );
    return '⁨$strength⁩ (الارتباط ⁨$r⁩) على مدى $_temp0.';
  }

  @override
  String anlMoodRow(int mood, int productivity, String focus, int tasks) {
    String _temp0 = intl.Intl.pluralLogic(
      tasks,
      locale: localeName,
      other: '$tasks مهمة',
      many: '$tasks مهمة',
      few: '$tasks مهام',
      two: 'مهمتان',
      one: 'مهمة واحدة',
    );
    return 'المزاج $mood، الدرجة $productivity (تركيز ⁨$focus⁩، $_temp0)';
  }

  @override
  String get anlGoalOnTrack => 'على المسار';

  @override
  String get anlGoalBehind => 'متأخر';

  @override
  String anlGoalRow(int percent, String state) {
    return '$percent%، ⁨$state⁩';
  }

  @override
  String anlGoalDetail(int progress, int time, int projected, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'بقي $days يوم',
      many: 'بقي $days يومًا',
      few: 'بقيت $days أيام',
      two: 'بقي يومان',
      one: 'بقي يوم واحد',
    );
    return 'أُنجز $progress%، واستُخدم $time% من الوقت، والمتوقع $projected%، $_temp0';
  }

  @override
  String get anlMonthlyCreated => 'المهام المنشأة';

  @override
  String get anlMonthlyCompleted => 'المهام المكتملة';

  @override
  String get anlMonthlyFocus => 'التركيز';

  @override
  String anlMonthlyFocusValue(String time, int sessions) {
    String _temp0 = intl.Intl.pluralLogic(
      sessions,
      locale: localeName,
      other: '$sessions جلسة',
      many: '$sessions جلسة',
      few: '$sessions جلسات',
      two: 'جلستين',
      one: 'جلسة واحدة',
    );
    return '⁨$time⁩ في $_temp0';
  }

  @override
  String get anlMonthlyMood => 'متوسط المزاج';

  @override
  String anlMonthlyMoodValue(String average, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days يوم',
      many: '$days يومًا',
      few: '$days أيام',
      two: 'يومين',
      one: 'يوم واحد',
    );
    return '⁨$average⁩ على مدى $_temp0';
  }

  @override
  String get anlMonthlyHabits => 'العادات المنجزة';

  @override
  String anlMonthlyCategory(String category) {
    return 'الفئة: ⁨$category⁩';
  }

  @override
  String anlMonthlySummary(int completed, int created) {
    return 'اكتملت $completed مهمة وأُنشئت $created.';
  }

  @override
  String anlSpokenFigure(String label, String value) {
    return '⁨$label⁩: ⁨$value⁩';
  }

  @override
  String anlSpokenFigureNote(String label, String value, String note) {
    return '⁨$label⁩: ⁨$value⁩. ⁨$note⁩';
  }

  @override
  String anlSpokenScore(
      String title, String score, String parts, String compare) {
    return '⁨$title⁩: ⁨$score⁩. ⁨$parts⁩. ⁨$compare⁩';
  }

  @override
  String get anlActivityLink => 'سجل النشاط';

  @override
  String get anlPaletteCommand => 'التحليلات';

  @override
  String get actlogTitle => 'سجل النشاط';

  @override
  String get actlogSubtitle =>
      'ما أنشأته وأكملته وغيّرته وحذفته واستعدته على هذا الجهاز.';

  @override
  String get actlogCreated => 'أُنشئ';

  @override
  String get actlogCompleted => 'اكتمل';

  @override
  String get actlogUpdated => 'حُدّث';

  @override
  String get actlogDeleted => 'حُذف';

  @override
  String get actlogRestored => 'استُعيد';

  @override
  String get actlogTypeTask => 'مهمة';

  @override
  String get actlogTypeHabit => 'عادة';

  @override
  String get actlogTypeProject => 'مشروع';

  @override
  String get actlogTypeSprint => 'سبرنت';

  @override
  String get actlogTypeOther => 'عنصر';

  @override
  String get actlogRangeLabel => 'إلى أي وقت سابق';

  @override
  String get actlogRange7 => '7 أيام';

  @override
  String get actlogRange30 => '30 يومًا';

  @override
  String get actlogRange90 => '90 يومًا';

  @override
  String get actlogRangeAll => 'الكل';

  @override
  String get actlogSearchHint => 'ابحث بالاسم';

  @override
  String get actlogSearchClear => 'مسح البحث';

  @override
  String actlogChipCount(String label, int count) {
    return '⁨$label⁩ ($count)';
  }

  @override
  String actlogTotal(int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total إدخال',
      many: '$total إدخالًا',
      few: '$total إدخالات',
      two: 'إدخالان',
      one: 'إدخال واحد',
      zero: 'لا إدخالات',
    );
    return '$_temp0';
  }

  @override
  String get actlogEmptyTitle => 'لا نشاط مسجَّل';

  @override
  String get actlogEmptyBody =>
      'عندما تنشئ مهمة أو تكملها أو تغيّرها أو تحذفها يظهر سطر هنا.';

  @override
  String get actlogEmptyAction => 'الذهاب إلى المهام';

  @override
  String get actlogNoMatchTitle => 'لا إدخالات مطابقة';

  @override
  String get actlogNoMatchBody => 'غيّر عوامل التصفية أو البحث لترى المزيد.';

  @override
  String get actlogClearFilters => 'مسح عوامل التصفية';

  @override
  String actlogTruncated(int limit) {
    return 'يُعرض أحدث $limit إدخالًا. اختر نطاقًا أقصر لترى الباقي.';
  }

  @override
  String get actlogToday => 'اليوم';

  @override
  String get actlogYesterday => 'أمس';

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
      other: '$count إدخال',
      many: '$count إدخالًا',
      few: '$count إدخالات',
      two: 'إدخالان',
      one: 'إدخال واحد',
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
  String get actlogGone => 'لم يعد موجودًا';

  @override
  String actlogSpoken(String action, String type, String name, String time) {
    return '⁨$action⁩ ⁨$type⁩ ⁨$name⁩، ⁨$time⁩';
  }

  @override
  String actlogSpokenGone(
      String action, String type, String name, String time) {
    return '⁨$action⁩ ⁨$type⁩ ⁨$name⁩، ⁨$time⁩. لم يعد موجودًا.';
  }

  @override
  String get actlogClearOld => 'مسح الإدخالات القديمة';

  @override
  String get actlogClearTitle => 'مسح الإدخالات القديمة';

  @override
  String get actlogClearBody =>
      'يزيل إدخالات من السجل. المهام والعادات والمشاريع المذكورة فيها لا تُمسّ. لا يمكن التراجع عن ذلك.';

  @override
  String get actlogClearAge => 'أقدم من';

  @override
  String actlogClearDays(int days) {
    return '$days يومًا';
  }

  @override
  String actlogClearCount(int count, DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'سيُزال $count إدخال من قبل $dateString.',
      many: 'سيُزال $count إدخالًا من قبل $dateString.',
      few: 'ستُزال $count إدخالات من قبل $dateString.',
      two: 'سيُزال إدخالان من قبل $dateString.',
      one: 'سيُزال إدخال واحد من قبل $dateString.',
      zero: 'لا شيء أقدم من $dateString.',
    );
    return '$_temp0';
  }

  @override
  String get actlogClearNothing => 'لا توجد إدخالات بهذا القدم.';

  @override
  String get actlogClearCancel => 'إلغاء';

  @override
  String get actlogClearConfirm => 'مسح الإدخالات';

  @override
  String actlogCleared(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تم مسح $count إدخال.',
      many: 'تم مسح $count إدخالًا.',
      few: 'تم مسح $count إدخالات.',
      two: 'تم مسح إدخالين.',
      one: 'تم مسح إدخال واحد.',
    );
    return '$_temp0';
  }

  @override
  String get actlogPaletteCommand => 'سجل النشاط';

  @override
  String get autoTitle => 'الأتمتة';

  @override
  String get autoSubtitle =>
      'قواعد تعمل على مهامك نيابةً عنك، وتذكيرات تُطلق حسب جدول.';

  @override
  String get autoPaletteCommand => 'الأتمتة';

  @override
  String get autoTabsLabel => 'أقسام الأتمتة';

  @override
  String get autoTabRules => 'القواعد';

  @override
  String get autoTabScheduled => 'المجدولة';

  @override
  String get autoTabLogs => 'سجل التشغيل';

  @override
  String get autoCancel => 'إلغاء';

  @override
  String get autoSave => 'حفظ';

  @override
  String get autoSaving => 'جارٍ الحفظ';

  @override
  String get autoNoOptions => 'لا خيارات';

  @override
  String get autoUnnamed => 'قاعدة بلا اسم';

  @override
  String get autoSampleTask => 'مهمة تجريبية';

  @override
  String get autoNotifyDefaultBody => 'عملت قاعدة أتمتة.';

  @override
  String get autoTrigStatus => 'تتغير حالة مهمة';

  @override
  String get autoTrigDue => 'يحين تاريخ استحقاق';

  @override
  String get autoTrigDaysBefore => 'قبل تاريخ الاستحقاق بأيام';

  @override
  String get autoTrigTime => 'وقت من اليوم';

  @override
  String get autoTrigCompleted => 'تكتمل مهمة';

  @override
  String get autoTrigCreated => 'تُنشأ مهمة';

  @override
  String get autoActKindPriority => 'تغيير الأولوية';

  @override
  String get autoActKindStatus => 'تغيير الحالة';

  @override
  String get autoActKindTag => 'إضافة وسم';

  @override
  String get autoActKindNotify => 'إرسال إشعار';

  @override
  String get autoActKindCreate => 'إنشاء مهمة';

  @override
  String get autoActKindSection => 'النقل إلى قسم';

  @override
  String get autoActKindArchive => 'أرشفة المهمة';

  @override
  String get autoFieldPriority => 'الأولوية';

  @override
  String get autoFieldStatus => 'الحالة';

  @override
  String get autoFieldCategory => 'الفئة';

  @override
  String get autoFieldTags => 'الوسوم';

  @override
  String get autoFieldDue => 'تاريخ الاستحقاق';

  @override
  String get autoFieldProject => 'المشروع';

  @override
  String get autoFieldSection => 'القسم';

  @override
  String get autoFieldAssignee => 'المُسنَد إليه';

  @override
  String get autoOpIs => 'يساوي';

  @override
  String get autoOpIsNot => 'لا يساوي';

  @override
  String get autoOpContains => 'يحتوي على';

  @override
  String get autoOpBefore => 'قبل';

  @override
  String get autoOpAfter => 'بعد';

  @override
  String get autoOpEmpty => 'فارغ';

  @override
  String get autoOpNotEmpty => 'محدد';

  @override
  String get autoAnyStatus => 'أي حالة';

  @override
  String get autoDaysEvery => 'كل يوم';

  @override
  String get autoDaysWeekdays => 'كل يوم عمل';

  @override
  String get autoDaysWeekend => 'كل عطلة نهاية أسبوع';

  @override
  String autoDaysList(String days) {
    return 'كل ⁨$days⁩';
  }

  @override
  String get autoSumStatusAny => 'عندما تتغير حالة مهمة';

  @override
  String autoSumStatusFrom(String from) {
    return 'عندما تتغير حالة مهمة من ⁨$from⁩';
  }

  @override
  String autoSumStatusTo(String to) {
    return 'عندما تتغير حالة مهمة إلى ⁨$to⁩';
  }

  @override
  String autoSumStatusFromTo(String from, String to) {
    return 'عندما تتغير حالة مهمة من ⁨$from⁩ إلى ⁨$to⁩';
  }

  @override
  String get autoSumDue => 'عندما يحين تاريخ استحقاق مهمة';

  @override
  String autoSumDaysBefore(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'بعد $days يوم',
      many: 'بعد $days يومًا',
      few: 'بعد $days أيام',
      two: 'بعد يومين',
      one: 'بعد يوم',
    );
    return 'عندما يحين موعد مهمة $_temp0';
  }

  @override
  String autoSumTime(String days, String time) {
    return '⁨$days⁩ في ⁨$time⁩';
  }

  @override
  String get autoSumCompleted => 'عندما تكتمل مهمة';

  @override
  String get autoSumCreated => 'عندما تُنشأ مهمة';

  @override
  String autoCondIs(String field, String value) {
    return '⁨$field⁩ يساوي ⁨$value⁩';
  }

  @override
  String autoCondIsNot(String field, String value) {
    return '⁨$field⁩ لا يساوي ⁨$value⁩';
  }

  @override
  String autoCondContains(String field, String value) {
    return '⁨$field⁩ يحتوي على ⁨$value⁩';
  }

  @override
  String autoCondBefore(String field, String value) {
    return '⁨$field⁩ قبل ⁨$value⁩';
  }

  @override
  String autoCondAfter(String field, String value) {
    return '⁨$field⁩ بعد ⁨$value⁩';
  }

  @override
  String autoCondEmpty(String field) {
    return '⁨$field⁩ فارغ';
  }

  @override
  String autoCondSet(String field) {
    return '⁨$field⁩ محدد';
  }

  @override
  String autoCondTagsInclude(String value) {
    return 'الوسوم تتضمن ⁨$value⁩';
  }

  @override
  String get autoCondNoTags => 'لا توجد وسوم';

  @override
  String get autoCondHasTags => 'توجد وسوم';

  @override
  String get autoValToday => 'اليوم';

  @override
  String autoValInDays(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'بعد $n يوم',
      many: 'بعد $n يومًا',
      few: 'بعد $n أيام',
      two: 'بعد يومين',
      one: 'بعد يوم',
    );
    return '$_temp0';
  }

  @override
  String autoValDaysAgo(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'قبل $n يوم',
      many: 'قبل $n يومًا',
      few: 'قبل $n أيام',
      two: 'قبل يومين',
      one: 'قبل يوم',
    );
    return '$_temp0';
  }

  @override
  String autoActPriority(String value) {
    return 'تحديد الأولوية بـ⁨$value⁩';
  }

  @override
  String autoActStatus(String value) {
    return 'تحديد الحالة بـ⁨$value⁩';
  }

  @override
  String autoActTag(String tag) {
    return 'إضافة الوسم \"⁨$tag⁩\"';
  }

  @override
  String get autoActNotify => 'إرسال إشعار';

  @override
  String autoActNotifyMessage(String message) {
    return 'إرسال إشعار نصه \"⁨$message⁩\"';
  }

  @override
  String autoActCreate(String title) {
    return 'إنشاء المهمة \"⁨$title⁩\"';
  }

  @override
  String autoActCreateDue(String title, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'بعد $days يوم',
      many: 'بعد $days يومًا',
      few: 'بعد $days أيام',
      two: 'بعد يومين',
      one: 'بعد يوم',
    );
    return 'إنشاء المهمة \"⁨$title⁩\" مستحقة $_temp0';
  }

  @override
  String get autoActSection => 'نقلها إلى قسم';

  @override
  String get autoActArchive => 'أرشفتها';

  @override
  String get autoNoActionYet => '(لا إجراء بعد)';

  @override
  String autoSumRule(String trigger, String actions) {
    return '⁨$trigger⁩، ثم ⁨$actions⁩.';
  }

  @override
  String autoSumRuleIf(String trigger, String conditions, String actions) {
    return '⁨$trigger⁩، إذا ⁨$conditions⁩، ثم ⁨$actions⁩.';
  }

  @override
  String get autoAndJoin => ' و';

  @override
  String autoJoinLast(String head, String last) {
    return '⁨$head⁩ و⁨$last⁩';
  }

  @override
  String get autoIssueNameEmpty => 'أعطِ القاعدة اسمًا.';

  @override
  String autoIssueNameLong(int max) {
    return 'اجعل الاسم $max حرفًا أو أقل.';
  }

  @override
  String get autoIssueNoActions => 'أضف إجراءً واحدًا على الأقل.';

  @override
  String autoIssueTooManyActions(int max) {
    return 'يمكن أن يكون للقاعدة $max إجراءات على الأكثر.';
  }

  @override
  String autoIssueTooManyConditions(int max) {
    return 'يمكن أن يكون للقاعدة $max شروط على الأكثر.';
  }

  @override
  String get autoIssueDays => 'اختر عددًا من الأيام بين 1 و365.';

  @override
  String get autoIssueTime => 'اختر وقتًا من اليوم.';

  @override
  String get autoIssueWeekday => 'أيام الأسبوع من الاثنين إلى الأحد.';

  @override
  String get autoIssueSameStatus =>
      '«من» و«إلى» هما الحالة نفسها، لذا لن يتغير شيء أبدًا.';

  @override
  String get autoIssueTimeNeedsTask =>
      'ليس لوقت من اليوم مهمة، فلا يمكنه تغيير واحدة. استخدم «إنشاء مهمة» أو «إرسال إشعار».';

  @override
  String get autoIssueTimeConditions =>
      'ليس لوقت من اليوم مهمة ليفحصها، فلا يمكن أن تكون له شروط.';

  @override
  String get autoIssueOpNotAllowed => 'يستخدم شرط مقارنة لا تنطبق على حقله.';

  @override
  String get autoIssueValueMissing => 'أدخل قيمة للشرط.';

  @override
  String get autoIssueValueInvalid => 'لشرط قيمة غير صالحة لحقله.';

  @override
  String get autoIssueActionParam => 'ينقص إجراءً ما يحتاج إليه: وسم أو عنوان.';

  @override
  String get autoIssueDuplicate => 'يظهر الإجراء نفسه مرتين.';

  @override
  String get autoIssueConflict =>
      'إجراءان يحدّدان الحقل نفسه بقيمتين مختلفتين. تفوز الأخيرة.';

  @override
  String get autoLoopSelfShort => 'يمكن لهذه القاعدة أن تُطلق نفسها.';

  @override
  String get autoLoopCycleShort =>
      'يمكن لهذه القاعدة أن تُطلق قواعد أخرى تُطلقها مرة أخرى.';

  @override
  String get autoLoopTitle => 'قد تدور هذه القاعدة في حلقة';

  @override
  String autoLoopSelf(String name) {
    return 'يمكن لـ\"⁨$name⁩\" أن تُطلق نفسها: إجراؤها يسبّب الحدث الذي يبدأها. تعمل مرة واحدة وتُوقف في المرة الثانية، لكنها غالبًا لا تفعل ما تقصده.';
  }

  @override
  String autoLoopCycle(String names) {
    return 'يمكن لهذه القواعد أن تُطلق بعضها في دائرة: ⁨$names⁩. تعمل كل واحدة مرة واحدة وتُوقف السلسلة، لكن النتيجة تعتمد على أيها يعمل أولًا.';
  }

  @override
  String get autoLoopAck =>
      'أفهم أن هذه القاعدة يمكنها أن تُطلق نفسها وأريد حفظها على أي حال';

  @override
  String get autoNeedAck => 'ضع علامة على أنك تفهم تحذير الحلقة للحفظ.';

  @override
  String get autoSkipDisabled => 'القاعدة متوقفة.';

  @override
  String get autoSkipConditions => 'المهمة لا تستوفي الشروط.';

  @override
  String get autoSkipDepth =>
      'أُوقفت: كانت القواعد قد أطلقت بعضها ثلاث مرات متتالية.';

  @override
  String get autoSkipChain =>
      'أُوقفت: سبق أن عملت هذه القاعدة في هذه السلسلة، وهذا ما تبدو عليه الحلقة.';

  @override
  String get autoSkipEvent => 'سبق أن عملت هذه القاعدة لهذا الحدث.';

  @override
  String get autoSkipRuleRate => 'عملت هذه القاعدة كثيرًا جدًا في وقت قصير.';

  @override
  String get autoSkipRate => 'عملت القواعد كثيرًا جدًا في وقت قصير.';

  @override
  String get autoSkipNoTask => 'ليس للحدث مهمة تعمل القاعدة عليها.';

  @override
  String get autoHealthUnknown => 'لا تشغيلات بعد';

  @override
  String get autoHealthHealthy => 'سليمة';

  @override
  String get autoHealthDegraded => 'فشلت بعض التشغيلات الأخيرة';

  @override
  String get autoHealthFailing => 'تفشل';

  @override
  String autoHealthLine(String health) {
    return 'السلامة: ⁨$health⁩';
  }

  @override
  String get autoStatusSuccess => 'نجاح';

  @override
  String get autoStatusFailed => 'فشل';

  @override
  String get autoNewRule => 'قاعدة جديدة';

  @override
  String get autoEmptyTitle => 'لا قواعد بعد';

  @override
  String get autoEmptyBody =>
      'تراقب القاعدة شيئًا في مهامك وتفعل شيئًا حياله، فلا تضطر أنت إلى ذلك. مثلًا، وسم كل مهمة مكتملة، أو رفع أولوية مهمة في اليوم السابق لموعدها.';

  @override
  String get autoEmptyExamples => 'ابدأ من مثال';

  @override
  String autoRulesCounts(int active, int failures) {
    String _temp0 = intl.Intl.pluralLogic(
      active,
      locale: localeName,
      other: '$active قاعدة مفعّلة',
      many: '$active قاعدة مفعّلة',
      few: '$active قواعد مفعّلة',
      two: 'قاعدتان مفعّلتان',
      one: 'قاعدة واحدة مفعّلة',
    );
    String _temp1 = intl.Intl.pluralLogic(
      failures,
      locale: localeName,
      other: '$failures إخفاق في آخر 7 أيام',
      many: '$failures إخفاقًا في آخر 7 أيام',
      few: '$failures إخفاقات في آخر 7 أيام',
      two: 'إخفاقان في آخر 7 أيام',
      one: 'إخفاق واحد في آخر 7 أيام',
      zero: 'لا إخفاقات في آخر 7 أيام',
    );
    return '$_temp0، $_temp1';
  }

  @override
  String autoFailingTitle(String name) {
    return '\"⁨$name⁩\" تفشل باستمرار';
  }

  @override
  String get autoFailingBody =>
      'فشلت آخر ثلاث مرات شغّلت فيها كلها. انظر إلى سجل التشغيل لتعرف السبب، ثم أصلح القاعدة أو أوقفها.';

  @override
  String get autoViewLogs => 'عرض السجل';

  @override
  String get autoColRule => 'القاعدة';

  @override
  String get autoColRuns => 'التشغيلات';

  @override
  String get autoColLastRun => 'آخر تشغيل';

  @override
  String get autoColHealth => 'السلامة';

  @override
  String get autoNeverRan => 'لم تُشغَّل';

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
    return 'التشغيلات: $count. آخر تشغيل: ⁨$last⁩';
  }

  @override
  String autoTestRule(String name) {
    return 'اختبار ⁨$name⁩';
  }

  @override
  String autoEditRule(String name) {
    return 'تعديل ⁨$name⁩';
  }

  @override
  String autoDuplicateRule(String name) {
    return 'تكرار ⁨$name⁩';
  }

  @override
  String autoMoveUp(String name) {
    return 'نقل ⁨$name⁩ لأعلى';
  }

  @override
  String autoMoveDown(String name) {
    return 'نقل ⁨$name⁩ لأسفل';
  }

  @override
  String autoLogsOf(String name) {
    return 'سجل تشغيل ⁨$name⁩';
  }

  @override
  String autoDeleteRule(String name) {
    return 'حذف ⁨$name⁩';
  }

  @override
  String autoDeleteTitle(String name) {
    return 'حذف \"⁨$name⁩\"؟';
  }

  @override
  String get autoDeleteBody =>
      'تتوقف القاعدة عن العمل. ويبقى سجل تشغيلها. يمكنك التراجع عن ذلك لوقت قصير.';

  @override
  String get autoDeleteConfirm => 'حذف';

  @override
  String autoDeleted(String name) {
    return 'تم حذف \"⁨$name⁩\".';
  }

  @override
  String autoDuplicated(String name) {
    return 'نُسخت \"⁨$name⁩\". النسخة متوقفة حتى تشغّلها.';
  }

  @override
  String get autoBuilderTitleNew => 'قاعدة جديدة';

  @override
  String get autoBuilderTitleEdit => 'تعديل القاعدة';

  @override
  String get autoBuilderSubtitle =>
      'اختر ما يبدأ القاعدة، وما يجب أن يتحقق، وما يحدث.';

  @override
  String get autoBuilderGoneTitle => 'هذه القاعدة لم تعد موجودة';

  @override
  String get autoBuilderGoneBody => 'حُذفت، ربما على جهاز آخر.';

  @override
  String get autoBuilderBack => 'الرجوع إلى الأتمتة';

  @override
  String get autoName => 'اسم القاعدة';

  @override
  String get autoNameHint => 'مثال: وسم المهام المنتهية';

  @override
  String get autoEnabled => 'مفعّلة';

  @override
  String get autoSecTrigger => 'المحفّز';

  @override
  String get autoSecTriggerHint => 'اختر الحدث الذي يبدأ هذه القاعدة.';

  @override
  String get autoSecConditions => 'الشروط';

  @override
  String get autoSecConditionsHint => 'لا تعمل إلا عندما تتحقق هذه. اختياري.';

  @override
  String get autoSecActions => 'الإجراءات';

  @override
  String get autoSecActionsHint => 'اختر ما يحدث.';

  @override
  String get autoSecReview => 'المراجعة';

  @override
  String autoStepLabel(int step, int total, String name) {
    return 'الخطوة $step من $total: ⁨$name⁩';
  }

  @override
  String get autoStepBack => 'رجوع';

  @override
  String get autoStepNext => 'التالي';

  @override
  String get autoTriggerEvent => 'الحدث';

  @override
  String get autoTrigFrom => 'من حالة';

  @override
  String get autoTrigTo => 'إلى حالة';

  @override
  String get autoTrigDays => 'أيام قبل تاريخ الاستحقاق';

  @override
  String get autoTrigAt => 'الوقت';

  @override
  String get autoTrigOnDays => 'في هذه الأيام';

  @override
  String get autoTrigDaysHint => 'عدم اختيار يوم يعني كل يوم.';

  @override
  String get autoTrigDueNote =>
      'تعمل في اليوم الذي يحين فيه تاريخ استحقاق المهمة، للمهام التي ما زالت مفتوحة.';

  @override
  String get autoTrigCompletedNote =>
      'تعمل عندما تُحدَّد مهمة كمكتملة، أينما أُنشئت.';

  @override
  String get autoTrigCreatedNote => 'تعمل عندما تُنشأ مهمة على هذا الجهاز.';

  @override
  String get autoCondNone => 'لا شروط: تعمل القاعدة على كل مهمة يجدها المحفّز.';

  @override
  String get autoCondTimeNote =>
      'ليس لوقت من اليوم مهمة ليفحصها، فلا يمكن أن تكون له شروط.';

  @override
  String get autoCondAdd => 'إضافة شرط';

  @override
  String get autoCondAnd => 'و';

  @override
  String get autoCondField => 'الحقل';

  @override
  String get autoCondOperator => 'المقارنة';

  @override
  String get autoCondValue => 'القيمة';

  @override
  String get autoCondRemove => 'إزالة هذا الشرط';

  @override
  String get autoChooseProject => 'اختر مشروعًا';

  @override
  String get autoNoProjects => 'لا مشاريع بعد';

  @override
  String get autoValAheadOption => 'بعد عدد من الأيام';

  @override
  String get autoValBehindOption => 'قبل عدد من الأيام';

  @override
  String get autoValDateOption => 'في تاريخ';

  @override
  String get autoValDays => 'عدد الأيام';

  @override
  String get autoActAdd => 'إضافة إجراء';

  @override
  String get autoActKind => 'الإجراء';

  @override
  String get autoActRemove => 'إزالة هذا الإجراء';

  @override
  String get autoActNoSections =>
      'النقل إلى قسم غير متاح: ليس في هذا الإصدار أقسام.';

  @override
  String get autoActNeedsTask => 'ليس لوقت من اليوم مهمة ليغيّرها.';

  @override
  String get autoParamPriority => 'الأولوية';

  @override
  String get autoParamStatus => 'الحالة';

  @override
  String get autoParamTag => 'الوسم';

  @override
  String get autoParamMessage => 'الرسالة';

  @override
  String get autoParamMessageHint => 'ما يقوله الإشعار';

  @override
  String get autoParamTitle => 'عنوان المهمة الجديدة';

  @override
  String get autoParamDueIn => 'تستحق بعد أيام';

  @override
  String get autoParamDueInHint => 'اتركه فارغًا لبلا تاريخ استحقاق.';

  @override
  String get autoSummaryTitle => 'ملخص القاعدة';

  @override
  String get autoTestCardTitle => 'الاختبار والتحقق';

  @override
  String get autoTestCardBody =>
      'اعرف عدد المهام التي ستعمل القاعدة عليها، وما ستفعله في حدث تجريبي. لا يتغير شيء.';

  @override
  String autoPreviewCount(int matching, int considered) {
    String _temp0 = intl.Intl.pluralLogic(
      considered,
      locale: localeName,
      other: '$considered مهمة تناسب',
      many: '$considered مهمة تناسب',
      few: '$considered مهام تناسب',
      two: 'مهمتان تناسبان',
      one: 'مهمة واحدة تناسب',
    );
    return '$_temp0 المحفّز الآن؛ وستعمل القاعدة على $matching.';
  }

  @override
  String get autoPreviewTime => 'ليس لوقت من اليوم مهمة، فلا شيء للعدّ.';

  @override
  String get autoTestButton => 'اختبار القاعدة';

  @override
  String get autoTestNeedsValid => 'أصلح مشكلات القاعدة أولًا.';

  @override
  String autoSaved(String name) {
    return 'تم حفظ \"⁨$name⁩\".';
  }

  @override
  String get autoSaveFailed => 'تعذّر حفظ القاعدة.';

  @override
  String get autoRecentRuns => 'التشغيلات الأخيرة';

  @override
  String get autoRecentNone => 'لم تعمل هذه القاعدة بعد.';

  @override
  String get autoTestTitle => 'نتيجة الاختبار';

  @override
  String get autoTestClose => 'إغلاق';

  @override
  String autoTestEvent(String trigger, String title) {
    return 'حدث تجريبي: ⁨$trigger⁩، للمهمة \"⁨$title⁩\".';
  }

  @override
  String autoTestEventTime(String trigger, String day) {
    return 'حدث تجريبي: ⁨$trigger⁩⁨$day⁩.';
  }

  @override
  String autoTestOnDay(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMEd(localeName);
    final String dateString = dateDateFormat.format(date);

    return ' في $dateString';
  }

  @override
  String get autoTestSynthetic =>
      'ليست لديك مهام، لذا استُخدمت مهمة تجريبية مصطنعة.';

  @override
  String autoTestWouldRun(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'سينفّذ هذا الحدث $count إجراء.',
      many: 'سينفّذ هذا الحدث $count إجراءً.',
      few: 'سينفّذ هذا الحدث $count إجراءات.',
      two: 'سينفّذ هذا الحدث إجراءين.',
      one: 'سينفّذ هذا الحدث إجراءً واحدًا.',
    );
    return '$_temp0';
  }

  @override
  String get autoTestWouldNotRun => 'لن تعمل هذه القاعدة لهذا الحدث.';

  @override
  String get autoTestThisRule => 'هذه القاعدة';

  @override
  String get autoTestChanged => 'ستغيّر المهمة';

  @override
  String get autoTestNoChange => 'لا شيء لتغييره';

  @override
  String autoTestNotify(String text) {
    return 'سترسل إشعارًا: ⁨$text⁩';
  }

  @override
  String get autoTestNotifyDefault => 'سترسل إشعارًا';

  @override
  String autoTestCreated(String title) {
    return 'ستنشئ \"⁨$title⁩\"';
  }

  @override
  String get autoTestAlreadyCreated => 'أُنشئت بالفعل';

  @override
  String get autoTestLoopGuard =>
      'أُوقفت بعض القواعد لمنع حلقة: كانت قد عملت في هذه السلسلة.';

  @override
  String get autoTestTruncated =>
      'توقف الاختبار مبكرًا لأن سلسلة القواعد كانت طويلة جدًا.';

  @override
  String get autoTestNothingWritten => 'لم يتغير شيء ولم يُرسل شيء.';

  @override
  String get autoLogDryRun => 'تشغيل تجريبي';

  @override
  String get autoLogNothing => 'لا شيء لتغييره.';

  @override
  String get autoLogAlready => 'أُنشئت بالفعل.';

  @override
  String get autoLogArchived => 'تمت أرشفة المهمة.';

  @override
  String get autoLogNotifyOff =>
      'الإشعارات متوقفة لتطبيق TaskFlow، لذا لم يظهر الإشعار.';

  @override
  String get autoLogNoSections => 'النقل إلى قسم غير متاح في هذا الإصدار.';

  @override
  String autoLogNotified(String text) {
    return 'أُرسل إشعار: ⁨$text⁩';
  }

  @override
  String autoLogTagged(String tag) {
    return 'أُضيف الوسم \"⁨$tag⁩\".';
  }

  @override
  String autoLogCreated(String title) {
    return 'أُنشئت المهمة \"⁨$title⁩\".';
  }

  @override
  String autoLogPriority(String value) {
    return 'تم تحديد الأولوية بـ⁨$value⁩.';
  }

  @override
  String autoLogStatus(String value) {
    return 'تم تحديد الحالة بـ⁨$value⁩.';
  }

  @override
  String get autoLogFailed => 'تعذّر تنفيذ الإجراء.';

  @override
  String get autoPrimaryTitle => 'أين تعمل المحفّزات المجدولة وقواعد الوقت';

  @override
  String get autoPrimaryToggle => 'تشغيلها على هذا الجهاز';

  @override
  String get autoPrimaryOn =>
      'هذا هو جهاز الأتمتة: يشغّل القواعد ذات الوقت وتواريخ الاستحقاق والمحفّزات المجدولة ما دام TaskFlow مفتوحًا. يجب أن يكون جهازًا واحدًا فقط من أجهزتك.';

  @override
  String get autoPrimaryOff =>
      'يشغّل جهاز آخر القواعد ذات الوقت والمحفّزات المجدولة. لن تُطلق هنا.';

  @override
  String get autoOpenOnlyNote =>
      'تُطلق فقط ما دام TaskFlow مفتوحًا على ذلك الجهاز.';

  @override
  String get autoNotifyOffTitle => 'الإشعارات متوقفة';

  @override
  String get autoNotifyOffBody =>
      'لا تستطيع المحفّزات وإجراءات الإشعار عرض شيء حتى تُسمح الإشعارات لتطبيق TaskFlow.';

  @override
  String get autoNotifyOffAction => 'إعدادات الإشعارات';

  @override
  String get autoSchedNew => 'محفّز مجدول جديد';

  @override
  String get autoSchedEmptyTitle => 'لا محفّزات مجدولة';

  @override
  String get autoSchedEmptyBody =>
      'يعرض المحفّز المجدول رسالة في وقت تختاره، كل يوم أو في الأيام التي تحددها. مثلًا، تذكير بالمراجعة في الساعة 17:00 في أيام العمل.';

  @override
  String autoSchedWhen(String frequency, String time) {
    return '⁨$frequency⁩ في ⁨$time⁩';
  }

  @override
  String get autoSchedNeverFired => 'لم يُطلق على هذا الجهاز';

  @override
  String autoSchedLastFired(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'آخر إطلاق على هذا الجهاز: $dateString';
  }

  @override
  String get autoSchedNotHere =>
      'لا يُطلق على هذا الجهاز: جهاز آخر يشغّل المحفّزات المجدولة.';

  @override
  String get autoSchedNoPermission =>
      'لا يمكنه عرض رسالته: الإشعارات متوقفة لتطبيق TaskFlow.';

  @override
  String autoSchedTest(String name) {
    return 'اختبار ⁨$name⁩ الآن';
  }

  @override
  String autoSchedEdit(String name) {
    return 'تعديل ⁨$name⁩';
  }

  @override
  String autoSchedDelete(String name) {
    return 'حذف ⁨$name⁩';
  }

  @override
  String autoSchedDeleteTitle(String name) {
    return 'حذف \"⁨$name⁩\"؟';
  }

  @override
  String get autoSchedDeleteBody =>
      'يتوقف عن الإطلاق. يمكنك التراجع عن ذلك لوقت قصير.';

  @override
  String autoSchedDeleted(String name) {
    return 'تم حذف \"⁨$name⁩\".';
  }

  @override
  String get autoSchedTested => 'أُرسل إشعار تجريبي.';

  @override
  String get autoSchedTestFailed => 'تعذّر إرسال الإشعار.';

  @override
  String get autoSchedFormNew => 'محفّز مجدول جديد';

  @override
  String get autoSchedFormEdit => 'تعديل المحفّز المجدول';

  @override
  String get autoSchedTime => 'الوقت';

  @override
  String get autoSchedFrequency => 'يتكرر';

  @override
  String get autoSchedChosen => 'في أيام مختارة';

  @override
  String get autoSchedMessage => 'الرسالة';

  @override
  String get autoSchedMessageHint => 'ما يقوله الإشعار';

  @override
  String get autoSchedNameRequired => 'أعطِ المحفّز اسمًا.';

  @override
  String get autoSchedDaysRequired => 'اختر يومًا واحدًا على الأقل.';

  @override
  String get autoLogsRule => 'القاعدة';

  @override
  String get autoLogsAllRules => 'كل القواعد';

  @override
  String get autoLogsStatus => 'النتيجة';

  @override
  String get autoLogsAll => 'الكل';

  @override
  String get autoLogsClear => 'مسح الإدخالات القديمة';

  @override
  String get autoLogsExport => 'تصدير السجل';

  @override
  String get autoLogsExportName => 'automation-log.csv';

  @override
  String get autoLogsExportNothing => 'لا شيء للتصدير.';

  @override
  String autoLogsExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'صُدِّر $count إدخال.',
      many: 'صُدِّر $count إدخالًا.',
      few: 'صُدِّرت $count إدخالات.',
      two: 'صُدِّر إدخالان.',
      one: 'صُدِّر إدخال واحد.',
    );
    return '$_temp0';
  }

  @override
  String get autoLogsExportFailed => 'تعذّر تصدير السجل.';

  @override
  String get autoLogsEmptyTitle => 'لم تعمل أي أتمتة بعد';

  @override
  String get autoLogsEmptyBody => 'عندما تعمل قاعدة، يُدرج هنا ما فعلته.';

  @override
  String get autoLogsNoMatchTitle => 'لا إدخالات مطابقة';

  @override
  String get autoLogsNoMatchBody => 'غيّر القاعدة أو النتيجة لترى المزيد.';

  @override
  String get autoLogsClearFilters => 'مسح عوامل التصفية';

  @override
  String autoLogsTruncated(int shown, int total) {
    return 'يُعرض أحدث $shown من $total إدخالًا. اختر قاعدة لترى أقل.';
  }

  @override
  String autoLogTask(String title) {
    return 'المهمة: ⁨$title⁩';
  }

  @override
  String get autoLogTaskGone => 'لم تعد المهمة موجودة';

  @override
  String autoLogTime(DateTime date, DateTime time) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return '$dateString $timeString';
  }

  @override
  String get autoLogsClearTitle => 'مسح الإدخالات القديمة';

  @override
  String get autoLogsClearBody =>
      'يزيل الإدخالات الأقدم من سجل التشغيل. يُحتفظ دائمًا بآخر أسبوع، لأن القواعد تقرأ التشغيلات الأخيرة لتتجنب العمل مرتين. لا يمكن التراجع عن ذلك.';

  @override
  String get autoLogsClearAge => 'أقدم من';

  @override
  String autoLogsClearDays(int days) {
    return '$days يومًا';
  }

  @override
  String autoLogsClearCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'سيُزال $count إدخال.',
      many: 'سيُزال $count إدخالًا.',
      few: 'ستُزال $count إدخالات.',
      two: 'سيُزال إدخالان.',
      one: 'سيُزال إدخال واحد.',
      zero: 'لا إدخالات بهذا القدم.',
    );
    return '$_temp0';
  }

  @override
  String get autoLogsClearNothing => 'لا توجد إدخالات بهذا القدم.';

  @override
  String get autoLogsClearConfirm => 'مسح الإدخالات';

  @override
  String autoLogsCleared(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تم مسح $count إدخال.',
      many: 'تم مسح $count إدخالًا.',
      few: 'تم مسح $count إدخالات.',
      two: 'تم مسح إدخالين.',
      one: 'تم مسح إدخال واحد.',
    );
    return '$_temp0';
  }

  @override
  String get autoCsvTime => 'الوقت';

  @override
  String get autoCsvRule => 'القاعدة';

  @override
  String get autoCsvStatus => 'النتيجة';

  @override
  String get autoCsvMessage => 'ما حدث';

  @override
  String get autoCsvTask => 'معرّف المهمة';

  @override
  String get autoTplTagDoneTitle => 'وسم المهام المنتهية';

  @override
  String get autoTplTagDoneBody => 'عندما تكتمل مهمة، أضف إليها وسمًا.';

  @override
  String get autoTplTagDoneTag => 'منجزة';

  @override
  String get autoTplDueTitle => 'رفع الأولوية في اليوم السابق';

  @override
  String get autoTplDueBody =>
      'قبل يوم من موعد استحقاق مهمة، اجعلها ذات أولوية عالية جدًا.';

  @override
  String get autoTplReviewTitle => 'تذكير بالمراجعة';

  @override
  String get autoTplReviewBody =>
      'في أيام العمل الساعة 17:00، ذكّرني بمراجعة اليوم.';

  @override
  String get autoTplReviewMessage => 'راجع يومك';

  @override
  String get autoTplFollowTitle => 'المتابعة بعد الإكمال';

  @override
  String get autoTplFollowBody =>
      'عندما تكتمل مهمة، أنشئ مهمة متابعة تستحق بعد أسبوع.';

  @override
  String get autoTplFollowTask => 'متابعة';

  @override
  String get dashwCustomise => 'تخصيص';

  @override
  String get dashwDone => 'تم';

  @override
  String get dashwEditHint =>
      'رتّب الأدوات في صفحة اليوم. تبقى الأدوات المخفية هنا لتظهرها مرة أخرى.';

  @override
  String get dashwNothingTitle => 'كل الأدوات مخفية';

  @override
  String get dashwNothingBody =>
      'اختر «تخصيص» لإظهارها مرة أخرى أو لإضافة أداة.';

  @override
  String get dashwAdd => 'إضافة أداة';

  @override
  String get dashwAddTitle => 'إضافة أداة';

  @override
  String dashwAddNamed(String name) {
    return 'إضافة ⁨$name⁩';
  }

  @override
  String get dashwPanelClose => 'إغلاق';

  @override
  String get dashwPanelResize => 'تغيير حجم اللوحة';

  @override
  String get dashwKindQuickAdd => 'إضافة سريعة';

  @override
  String get dashwKindRoutine => 'الروتين';

  @override
  String get dashwKindTasks => 'المهام المستحقة';

  @override
  String get dashwKindRituals => 'الطقوس اليومية';

  @override
  String get dashwKindNumber => 'رقم';

  @override
  String get dashwKindProgress => 'التقدم';

  @override
  String get dashwKindCountdown => 'العدّ التنازلي';

  @override
  String get dashwKindNote => 'ملاحظة';

  @override
  String get dashwKindUrl => 'رابط';

  @override
  String get dashwKindFocus => 'تركيز اليوم';

  @override
  String get dashwDescQuickAdd => 'حقل واحد يضيف مهمة مستحقة اليوم.';

  @override
  String get dashwDescRoutine => 'عناصر روتين اليوم مع علاماتها.';

  @override
  String get dashwDescTasks =>
      'المهام المتأخرة والمهام المستحقة اليوم والمهام المتكررة.';

  @override
  String get dashwDescRituals => 'روابط إلى طقوس الصباح والمساء والأسبوع.';

  @override
  String get dashwDescNumber =>
      'رقم واحد: المفتوحة أو المتأخرة أو المستحقة اليوم أو المنجزة اليوم.';

  @override
  String get dashwDescProgress => 'مقدار ما أُنجز من عمل اليوم، كشريط أو حلقة.';

  @override
  String get dashwDescCountdown => 'الأيام المتبقية حتى تاريخ تختاره.';

  @override
  String get dashwDescNote => 'ملاحظة قصيرة تبقى في صفحة اليوم.';

  @override
  String get dashwDescUrl => 'بطاقة رابط تفتح عنوان ويب خارج التطبيق.';

  @override
  String get dashwDescFocus => 'دقائق التركيز حتى الآن اليوم، مقابل هدفك.';

  @override
  String dashwMoveUp(String name) {
    return 'نقل ⁨$name⁩ لأعلى';
  }

  @override
  String dashwMoveDown(String name) {
    return 'نقل ⁨$name⁩ لأسفل';
  }

  @override
  String dashwConfigure(String name) {
    return 'إعدادات ⁨$name⁩';
  }

  @override
  String dashwSizeOf(String name) {
    return 'حجم ⁨$name⁩';
  }

  @override
  String get dashwSizeSmall => 'صغير';

  @override
  String get dashwSizeMedium => 'متوسط';

  @override
  String get dashwSizeLarge => 'كبير';

  @override
  String get dashwHide => 'إخفاء';

  @override
  String get dashwShow => 'إظهار';

  @override
  String get dashwRemove => 'إزالة';

  @override
  String dashwHiddenRow(String name) {
    return '⁨$name⁩ (مخفية)';
  }

  @override
  String get dashwHidden => 'تم إخفاء الأداة.';

  @override
  String get dashwShown => 'تم إظهار الأداة.';

  @override
  String get dashwMoved => 'تم نقل الأداة.';

  @override
  String get dashwResized => 'تم تغيير الحجم.';

  @override
  String get dashwSaved => 'تم حفظ إعدادات الأداة.';

  @override
  String get dashwAdded => 'تمت إضافة الأداة.';

  @override
  String get dashwRemoved => 'تمت إزالة الأداة.';

  @override
  String get dashwWriteFailed => 'تعذّر حفظ هذا التغيير، وتمت إعادته كما كان.';

  @override
  String dashwRemoveTitle(String name) {
    return 'إزالة ⁨$name⁩؟';
  }

  @override
  String get dashwRemoveMessage =>
      'تغادر الأداة صفحة اليوم على كل أجهزتك. يمكنك التراجع عن ذلك لبضع ثوانٍ.';

  @override
  String get dashwRemoveConfirm => 'إزالة الأداة';

  @override
  String get dashwCancel => 'إلغاء';

  @override
  String get dashwSave => 'حفظ';

  @override
  String get dashwAddConfirm => 'إضافة';

  @override
  String dashwConfigTitle(String name) {
    return 'الإعدادات: ⁨$name⁩';
  }

  @override
  String dashwConfigAddTitle(String name) {
    return 'إضافة ⁨$name⁩';
  }

  @override
  String get dashwFieldTitle => 'العنوان';

  @override
  String get dashwOptional => 'اختياري';

  @override
  String get dashwFieldSource => 'العدّ';

  @override
  String get dashwSourceOpen => 'المهام المفتوحة (المتأخرة والمستحقة اليوم)';

  @override
  String get dashwSourceOverdue => 'المهام المتأخرة';

  @override
  String get dashwSourceDue => 'المستحقة اليوم';

  @override
  String get dashwSourceDone => 'المنجزة اليوم';

  @override
  String get dashwFieldStyle => 'النمط';

  @override
  String get dashwStyleBar => 'شريط';

  @override
  String get dashwStyleRing => 'حلقة';

  @override
  String get dashwFieldDate => 'التاريخ';

  @override
  String get dashwDateHint => 'اختر تاريخًا';

  @override
  String get dashwFieldText => 'النص';

  @override
  String get dashwFieldUrl => 'عنوان الويب';

  @override
  String get dashwErrTitle => 'أعطِ العدّ التنازلي عنوانًا.';

  @override
  String dashwErrTitleLong(int max) {
    return 'اجعل العنوان $max حرفًا أو أقل.';
  }

  @override
  String get dashwErrDate => 'اختر التاريخ الذي تعدّ حتى بلوغه.';

  @override
  String get dashwErrText => 'اكتب شيئًا للملاحظة.';

  @override
  String dashwErrTextLong(int max) {
    return 'اجعل الملاحظة $max حرفًا أو أقل.';
  }

  @override
  String get dashwErrUrl => 'أدخل عنوان ويب يبدأ بـ http أو https.';

  @override
  String get dashwNumberOpen => 'المهام المفتوحة';

  @override
  String get dashwNumberOverdue => 'متأخرة';

  @override
  String get dashwNumberDue => 'مستحقة اليوم';

  @override
  String get dashwNumberDone => 'منجزة اليوم';

  @override
  String dashwNumberSemantics(int count, String caption) {
    return '$count ⁨$caption⁩';
  }

  @override
  String get dashwProgressTitle => 'تقدم اليوم';

  @override
  String dashwProgressSummary(int done, int total) {
    return 'أُنجز $done من $total';
  }

  @override
  String dashwProgressSemantics(int percent, String summary) {
    return '$percent بالمئة. ⁨$summary⁩';
  }

  @override
  String get dashwProgressNone => 'لا شيء مستحق اليوم.';

  @override
  String get dashwCountdownToday => 'اليوم';

  @override
  String dashwCountdownDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'يوم متبقٍّ',
      many: 'يومًا متبقيًا',
      few: 'أيام متبقية',
      two: 'يومان متبقيان',
      one: 'يوم متبقٍّ',
    );
    return '$_temp0';
  }

  @override
  String dashwCountdownPast(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'يوم مضى',
      many: 'يومًا مضى',
      few: 'أيام مضت',
      two: 'يومان مضيا',
      one: 'يوم مضى',
    );
    return '$_temp0';
  }

  @override
  String get dashwCountdownUnset => 'اختر تاريخًا في إعدادات الأداة.';

  @override
  String get dashwNoteEmpty => 'اكتب ملاحظة في إعدادات الأداة.';

  @override
  String get dashwUrlOpen => 'فتح الرابط';

  @override
  String get dashwUrlInvalid => 'لا يمكن فتح هذا العنوان. راجع إعدادات الأداة.';

  @override
  String get dashwUrlFailed => 'تعذّر فتح الرابط.';

  @override
  String dashwFocusMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'دقيقة تركيز',
      many: 'دقيقة تركيز',
      few: 'دقائق تركيز',
      two: 'دقيقتا تركيز',
      one: 'دقيقة تركيز',
    );
    return '$_temp0';
  }

  @override
  String dashwFocusOfGoal(int goal) {
    return 'دقائق من هدف $goal دقيقة';
  }

  @override
  String get dashwKindSummary => 'اليوم في لمحة';

  @override
  String get dashwKindSchedule => 'الجدول';

  @override
  String get dashwKindFocusTimer => 'مؤقت التركيز';

  @override
  String get dashwKindCalendar => 'الشهر';

  @override
  String get dashwKindHabits => 'العادات';

  @override
  String get dashwKindProjects => 'المشاريع';

  @override
  String get dashwKindMoney => 'المال هذا الشهر';

  @override
  String get dashwKindLevel => 'المستوى ونقاط الخبرة';

  @override
  String get dashwDescSummary =>
      'رقم اليوم الواحد وحلقة تقدّمه وبعض الأعداد الهادئة.';

  @override
  String get dashwDescSchedule =>
      'مهام اليوم المحددة بوقت والفترات المخططة وجلسات التركيز، مع خط الآن.';

  @override
  String get dashwDescFocusTimer =>
      'ابدأ جلسة تركيز أو أوقفها مؤقتًا من صفحة اليوم.';

  @override
  String get dashwDescCalendar =>
      'هذا الشهر، مع علامة على كل يوم فيه شيء مستحق.';

  @override
  String get dashwDescHabits => 'عادات اليوم، كل منها مع أيامه السبعة الأخيرة.';

  @override
  String get dashwDescProjects => 'المشاريع النشطة ومقدار ما أُنجز من كل منها.';

  @override
  String get dashwDescMoney =>
      'الدخل والإنفاق والصافي والميزانية المستخدمة هذا الشهر.';

  @override
  String get dashwDescLevel =>
      'مستواك ونقاط خبرتك، صغيرة وهادئة. لا تظهر إلا إذا أضفتها.';

  @override
  String get tdashLayoutLabel => 'تخطيط اليوم';

  @override
  String tdashLayoutButton(String name) {
    return 'التخطيط: ⁨$name⁩';
  }

  @override
  String get tdashLayoutSimple => 'بسيط';

  @override
  String get tdashLayoutBalanced => 'متوازن';

  @override
  String get tdashLayoutFull => 'لوحة كاملة';

  @override
  String get tdashLayoutCustom => 'مخصص';

  @override
  String get tdashLayoutSimpleBody =>
      'المهام فقط: رقم اليوم والإضافة السريعة وقائمتك.';

  @override
  String get tdashLayoutBalancedBody =>
      'المهام مع بعض اللوحات الجانبية: الجدول والتركيز والعادات.';

  @override
  String get tdashLayoutFullBody =>
      'كل اللوحات: المشاريع والشهر والمال والمزيد.';

  @override
  String get tdashLayoutCustomBody => 'ترتيبك الخاص من التخصيص.';

  @override
  String get tdashLayoutSettingsBody =>
      'مقدار ما تعرضه صفحة اليوم. تجربة تخطيط جاهز تحتفظ بتخطيطك المخصص.';

  @override
  String tdashLayoutPresetNote(String name) {
    return 'يُعرض تخطيط ⁨$name⁩. تخطيطك المخصص محفوظ.';
  }

  @override
  String get tdashLayoutBackToCustom => 'العودة إلى المخصص';

  @override
  String get tdashLayoutFailed => 'تعذّر حفظ التخطيط. لم يتغيّر شيء.';

  @override
  String tdashEditPresetNote(String name) {
    return 'صفحة اليوم تعرض تخطيط ⁨$name⁩. الترتيب هنا يغيّر تخطيطك المخصص، وتنتقل صفحة اليوم إليه.';
  }

  @override
  String tdashLeadLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'مهمة متبقية اليوم',
      many: 'مهمة متبقية اليوم',
      few: 'مهام متبقية اليوم',
      two: 'مهمتان متبقيتان اليوم',
      one: 'مهمة متبقية اليوم',
    );
    return '$_temp0';
  }

  @override
  String get tdashLeadAllDone => 'أُنجز كل ما هو مستحق اليوم';

  @override
  String get tdashLeadClear => 'لا شيء مستحق اليوم';

  @override
  String tdashLeadNext(DateTime time, String title) {
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return 'التالي: $timeString، ⁨$title⁩';
  }

  @override
  String tdashLeadSemantics(int count, String caption) {
    return '$count ⁨$caption⁩';
  }

  @override
  String tdashRingLabel(int done, int total) {
    return 'أُنجز $done من $total اليوم';
  }

  @override
  String get tdashChipsLabel => 'أعداد اليوم';

  @override
  String tdashChipOverdue(int count) {
    return '$count متأخرة';
  }

  @override
  String tdashChipDone(int count) {
    return '$count منجزة';
  }

  @override
  String tdashChipFocus(int minutes) {
    return '$minutes دقيقة تركيز';
  }

  @override
  String tdashChipPlanned(int count) {
    return '$count مخططة';
  }

  @override
  String get tdashLeadUnavailable => 'أرقام اليوم غير متاحة الآن.';

  @override
  String get tdashPanelOpen => 'فتح';

  @override
  String tdashOpenNamed(String name) {
    return 'فتح ⁨$name⁩';
  }

  @override
  String get tdashScheduleTitle => 'جدول اليوم';

  @override
  String get tdashScheduleEmpty => 'لا شيء مخطط في وقت محدد اليوم.';

  @override
  String get tdashSchedulePlan => 'خطّط لليوم';

  @override
  String tdashScheduleDueAt(DateTime time) {
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return 'مستحقة عند $timeString';
  }

  @override
  String tdashScheduleNow(DateTime time) {
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return 'الآن، $timeString';
  }

  @override
  String get tdashScheduleDoneWord => 'منجز';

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
  String get tdashFocusTitle => 'التركيز';

  @override
  String get tdashHabitsEmpty => 'لا عادات مستحقة اليوم.';

  @override
  String get tdashHabitsNone => 'أضف عادة لتراها هنا كل يوم.';

  @override
  String tdashHabitsMore(int count) {
    return '+$count أخرى';
  }

  @override
  String get tdashProjectsEmpty => 'لا يوجد مشروع نشط فيه مهام مفتوحة.';

  @override
  String tdashProjectLine(int done, int total) {
    return '$done من $total';
  }

  @override
  String tdashProjectSemantics(String name, int done, int total, int percent) {
    return '⁨$name⁩: أُنجز $done من $total مهام، $percent بالمئة';
  }

  @override
  String get tdashMoneyIncome => 'الدخل';

  @override
  String get tdashMoneySpent => 'المُنفق';

  @override
  String get tdashMoneyNet => 'الصافي';

  @override
  String tdashMoneyBudget(String spent, String budgeted, int percent) {
    return '⁨$spent⁩ من ميزانية ⁨$budgeted⁩، استُخدم $percent%';
  }

  @override
  String get tdashMoneyNoBudget => 'لا ميزانية محددة هذا الشهر.';

  @override
  String get tdashMoneyEmpty => 'لم يُسجَّل شيء هذا الشهر بعد.';

  @override
  String tdashLevelSemantics(String level, String xp) {
    return '⁨$level⁩. ⁨$xp⁩';
  }

  @override
  String get tdashScheduleFocusStart => 'تركيز';

  @override
  String tdashScheduleFocusStartLabel(String title) {
    return 'بدء التركيز على ⁨$title⁩';
  }

  @override
  String tdashScheduleFocusUntil(DateTime time) {
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return 'تركيز حتى $timeString';
  }

  @override
  String get tdashScheduleFocusPaused => 'التركيز متوقف مؤقتاً';

  @override
  String tdashCalendarGridLabel(String day) {
    return 'أيام هذا الشهر. اليوم المختار: ⁨$day⁩';
  }

  @override
  String get tdashCalendarOpenDay =>
      'يفتح اليوم المختار في التقويم. تختار مفاتيح الأسهم يوماً آخر.';

  @override
  String get studentTitle => 'وضع الطالب';

  @override
  String get studentLink => 'وضع الطالب';

  @override
  String get studentPaletteCommand => 'فتح وضع الطالب';

  @override
  String get studentCancel => 'إلغاء';

  @override
  String get studentSave => 'حفظ';

  @override
  String get studentSaving => 'جارٍ الحفظ';

  @override
  String get studentSaveFailed => 'تعذّر حفظ ذلك. لم يتغير شيء.';

  @override
  String get studentOptional => 'اختياري';

  @override
  String get studentNone => 'لا شيء';

  @override
  String get studentSetupTitle => 'وضع الطالب غير مُعدّ بعد';

  @override
  String get studentSetupMessage =>
      'أضف موادك الدراسية لتحتفظ بالواجبات والاختبارات ووقت المذاكرة في مكان واحد، ولترى معدلك التراكمي ودرجتك المتوقعة.';

  @override
  String get studentSetupAction => 'أضف مادتك الأولى';

  @override
  String get studentStudyLog => 'تسجيل وقت المذاكرة';

  @override
  String get studentAddSubject => 'إضافة مادة';

  @override
  String get studentAddAssignment => 'إضافة واجب';

  @override
  String get studentAddExam => 'إضافة اختبار';

  @override
  String get studentGpaTitle => 'المعدل التراكمي';

  @override
  String get studentGpaCurrent => 'المعدل التراكمي الحالي';

  @override
  String get studentGpaNone =>
      'لا درجات بعد. حدّد الدرجة النهائية لمادة لترى معدلك التراكمي.';

  @override
  String studentGpaSemantics(String gpa, String max) {
    return 'المعدل التراكمي الحالي ⁨$gpa⁩ من ⁨$max⁩';
  }

  @override
  String get studentGpaProjected => 'المعدل التراكمي المتوقع';

  @override
  String get studentCreditsCompleted => 'الساعات المعتمدة المكتملة';

  @override
  String get studentNextExam => 'الاختبار التالي';

  @override
  String get studentExamToday => 'اليوم';

  @override
  String studentExamInDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'بعد $days يوم',
      many: 'بعد $days يومًا',
      few: 'بعد $days أيام',
      two: 'بعد يومين',
      one: 'بعد يوم',
    );
    return '$_temp0';
  }

  @override
  String studentExamDaysAgo(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'قبل $days يوم',
      many: 'قبل $days يومًا',
      few: 'قبل $days أيام',
      two: 'قبل يومين',
      one: 'قبل يوم',
    );
    return '$_temp0';
  }

  @override
  String get studentTrendTitle => 'المعدل التراكمي حسب الفصل';

  @override
  String get studentTrendEmpty =>
      'أعطِ المواد فصلًا ودرجة نهائية لترى كيف يتحرك معدلك التراكمي.';

  @override
  String studentTrendValue(String semester, String cumulative) {
    return '⁨$semester⁩ (الإجمالي ⁨$cumulative⁩)';
  }

  @override
  String get studentSubjectsTitle => 'المواد';

  @override
  String get studentShowArchived => 'إظهار المؤرشفة';

  @override
  String get studentSubjectsEmpty => 'لا مواد للعرض.';

  @override
  String studentCreditsLine(String credits) {
    return '⁨$credits⁩ ساعات معتمدة';
  }

  @override
  String get studentArchivedNote => 'مؤرشفة';

  @override
  String studentGradeSemantics(String letter, String percent) {
    return 'الدرجة ⁨$letter⁩، ⁨$percent⁩';
  }

  @override
  String studentUpcomingCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count واجب قادم',
      many: '$count واجبًا قادمًا',
      few: '$count واجبات قادمة',
      two: 'واجبان قادمان',
      one: 'واجب قادم واحد',
    );
    return '$_temp0';
  }

  @override
  String get studentNoOverdue => 'لا عناصر متأخرة';

  @override
  String studentOverdueCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count متأخر',
      many: '$count متأخرًا',
      few: '$count متأخرة',
      two: 'اثنان متأخران',
      one: 'واحد متأخر',
    );
    return '$_temp0';
  }

  @override
  String studentStudiedTotal(String time) {
    return 'ذاكرت ⁨$time⁩';
  }

  @override
  String get studentEdit => 'تعديل';

  @override
  String get studentArchive => 'أرشفة';

  @override
  String get studentUnarchive => 'إظهار مرة أخرى';

  @override
  String get studentDelete => 'حذف';

  @override
  String get studentAssignmentsTitle => 'الواجبات';

  @override
  String get studentFilterAll => 'الكل';

  @override
  String get studentFilterOverdue => 'متأخرة';

  @override
  String get studentFilterUpcoming => 'قادمة';

  @override
  String studentFilterLabel(String name, int count) {
    return '⁨$name⁩ $count';
  }

  @override
  String get studentAllSubjects => 'كل المواد';

  @override
  String get studentFieldSubject => 'المادة';

  @override
  String get studentAssignmentsEmpty =>
      'لا واجبات بعد. أضف الأول لترى ما هو مستحق.';

  @override
  String get studentAssignmentsNone => 'لا واجبات تطابق عامل التصفية هذا.';

  @override
  String get studentUnknownSubject => 'مادة غير معروفة';

  @override
  String studentDueOn(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'مستحق $dateString';
  }

  @override
  String studentScoreOf(String percent) {
    return 'الدرجة ⁨$percent⁩';
  }

  @override
  String studentWeightOf(String percent) {
    return 'الوزن ⁨$percent⁩';
  }

  @override
  String get studentCreateTask => 'إنشاء مهمة';

  @override
  String get studentOpenTask => 'فتح المهمة';

  @override
  String get studentStandingDone => 'تم';

  @override
  String studentDaysOverdue(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'متأخر $days يوم',
      many: 'متأخر $days يومًا',
      few: 'متأخر $days أيام',
      two: 'متأخر يومين',
      one: 'متأخر يومًا واحدًا',
    );
    return '$_temp0';
  }

  @override
  String get studentDueToday => 'مستحق اليوم';

  @override
  String studentDaysLeft(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'بقي $days يوم',
      many: 'بقي $days يومًا',
      few: 'بقيت $days أيام',
      two: 'بقي يومان',
      one: 'بقي يوم واحد',
    );
    return '$_temp0';
  }

  @override
  String get studentNoDueDate => 'بلا تاريخ استحقاق';

  @override
  String get studentExamsTitle => 'الاختبارات';

  @override
  String get studentExamsEmpty =>
      'لا اختبارات بعد. أضف واحدًا لتعدّ تنازليًا إلى موعده.';

  @override
  String studentExamLine(String subject, String title) {
    return '⁨$subject⁩: ⁨$title⁩';
  }

  @override
  String get studentStudyTitle => 'وقت المذاكرة';

  @override
  String get studentStudyEmpty =>
      'لم يُسجَّل وقت مذاكرة بعد. سجّل جلسة لتبدأ الخريطة الحرارية.';

  @override
  String studentHeatmapSemantics(int weeks, String time) {
    return 'الخريطة الحرارية للمذاكرة في آخر $weeks أسبوعًا، الإجمالي ⁨$time⁩';
  }

  @override
  String studentMinutesShort(int minutes) {
    return '$minutes د';
  }

  @override
  String studentHoursShort(int hours) {
    return '$hours س';
  }

  @override
  String studentHoursMinutesShort(int hours, int minutes) {
    return '$hours س $minutes د';
  }

  @override
  String get studentTypeHomework => 'واجب منزلي';

  @override
  String get studentTypeQuiz => 'اختبار قصير';

  @override
  String get studentTypeExam => 'اختبار';

  @override
  String get studentTypeProject => 'مشروع';

  @override
  String get studentTypeLab => 'مختبر';

  @override
  String get studentSubjectNewTitle => 'مادة جديدة';

  @override
  String get studentSubjectEditTitle => 'تعديل المادة';

  @override
  String get studentAssignmentNewTitle => 'واجب جديد';

  @override
  String get studentAssignmentEditTitle => 'تعديل الواجب';

  @override
  String get studentExamNewTitle => 'اختبار جديد';

  @override
  String get studentExamEditTitle => 'تعديل الاختبار';

  @override
  String get studentFieldName => 'الاسم';

  @override
  String get studentFieldTeacher => 'المعلم';

  @override
  String get studentFieldCredits => 'الساعات المعتمدة';

  @override
  String get studentFieldSemester => 'الفصل الدراسي';

  @override
  String get studentFieldGrade => 'الدرجة النهائية';

  @override
  String get studentFieldTarget => 'الدرجة المستهدفة';

  @override
  String get studentNoGrade => 'غير مقيَّمة';

  @override
  String get studentFieldTitle => 'العنوان';

  @override
  String get studentFieldType => 'النوع';

  @override
  String get studentFieldDue => 'تاريخ الاستحقاق';

  @override
  String get studentFieldWeight => 'الوزن، نسبة مئوية من المقرر';

  @override
  String get studentFieldScore => 'الدرجة، نسبة مئوية';

  @override
  String get studentFieldExamDate => 'تاريخ الاختبار';

  @override
  String get studentFieldMinutes => 'دقائق المذاكرة';

  @override
  String get studentFieldStudyDate => 'التاريخ';

  @override
  String get studentDateHint => 'اختر تاريخًا';

  @override
  String get studentNoSubjects => 'أضف مادة أولًا.';

  @override
  String get studentChooseSubject => 'اختر مادة';

  @override
  String get studentErrNameRequired => 'أعطِ المادة اسمًا.';

  @override
  String studentErrNameLong(int max) {
    return 'اجعله $max حرفًا أو أقل.';
  }

  @override
  String get studentErrCredits =>
      'أدخل الساعات المعتمدة كرقم بخانة عشرية واحدة على الأكثر، مثل 3 أو 3.5.';

  @override
  String get studentErrSubject => 'اختر مادة.';

  @override
  String get studentErrTitleRequired => 'أعطِ الواجب عنوانًا.';

  @override
  String get studentErrWeight => 'أدخل وزنًا من 0 إلى 100.';

  @override
  String get studentErrGrade => 'أدخل الدرجة كرقم، مثل 87 أو 87.5.';

  @override
  String get studentErrExamDate => 'اختر تاريخ الاختبار.';

  @override
  String get studentErrMinutes => 'أدخل دقائق صحيحة من 1 إلى 1440.';

  @override
  String get studentErrStudyDate => 'اختر تاريخ مذاكرتك.';

  @override
  String get studentWriteFailed =>
      'تعذّر حفظ هذا التغيير، وتمت إعادته كما كان.';

  @override
  String studentAssignmentDeleted(String title) {
    return 'تم حذف \"⁨$title⁩\".';
  }

  @override
  String studentExamDeleted(String name) {
    return 'تم حذف الاختبار \"⁨$name⁩\".';
  }

  @override
  String studentSubjectArchived(String name) {
    return 'تمت أرشفة \"⁨$name⁩\".';
  }

  @override
  String studentSubjectUnarchived(String name) {
    return 'عادت \"⁨$name⁩\".';
  }

  @override
  String studentSubjectDeleteTitle(String name) {
    return 'حذف ⁨$name⁩؟';
  }

  @override
  String get studentSubjectDeleteMessage =>
      'تُحذف المادة التي ليس لها واجبات أو اختبارات أو وقت مذاكرة. وإن كان لها شيء من ذلك، فسيُعرض عليك أرشفتها بدلًا من ذلك.';

  @override
  String get studentSubjectDeleteConfirm => 'حذف المادة';

  @override
  String studentSubjectBlockedTitle(String name) {
    return 'في ⁨$name⁩ عمل';
  }

  @override
  String get studentSubjectBlockedMessage =>
      'تنتمي إلى هذه المادة واجبات أو اختبارات أو وقت مذاكرة، لذا لا يمكن حذفها. أرشفها لإخفائها مع إبقاء سجلها.';

  @override
  String studentSubjectDeleted(String name) {
    return 'تم حذف \"⁨$name⁩\".';
  }

  @override
  String studentStudyLogged(int minutes, String subject) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'سُجّلت $minutes دقيقة لـ⁨$subject⁩.',
      many: 'سُجّلت $minutes دقيقة لـ⁨$subject⁩.',
      few: 'سُجّلت $minutes دقائق لـ⁨$subject⁩.',
      two: 'سُجّلت دقيقتان لـ⁨$subject⁩.',
      one: 'سُجّلت دقيقة واحدة لـ⁨$subject⁩.',
    );
    return '$_temp0';
  }

  @override
  String get fsoundTitle => 'صوت التركيز';

  @override
  String get fsoundSubtitle => 'صوت محيطي لتركيز أعمق.';

  @override
  String get fsoundLink => 'الصوت';

  @override
  String get fsoundPaletteCommand => 'فتح صوت التركيز';

  @override
  String get fsoundUnavailableTitle => 'الصوت غير متاح في هذا الإصدار';

  @override
  String get fsoundUnavailableBody =>
      'ما زال بإمكانك اختيار أصواتك هنا وتُحفظ. ويعمل مؤقت التركيز كالمعتاد.';

  @override
  String get fsoundProblemTitle => 'تعذّر تشغيل الصوت';

  @override
  String get fsoundProblemBody =>
      'مؤقت التركيز لا يتأثر. حاول مرة أخرى، أو اختر صوتًا آخر.';

  @override
  String get fsoundDismiss => 'إخفاء';

  @override
  String get fsoundNowPlaying => 'الصوت';

  @override
  String get fsoundNothing => 'لم يُختر شيء';

  @override
  String fsoundMix(String first, String second) {
    return '⁨$first⁩ و⁨$second⁩';
  }

  @override
  String get fsoundPlay => 'تشغيل';

  @override
  String get fsoundStop => 'إيقاف';

  @override
  String get fsoundPlayNothing => 'اختر صوتًا أولًا.';

  @override
  String get fsoundPlayUnavailable => 'الصوت غير متاح في هذا الإصدار.';

  @override
  String fsoundTimerLeft(String time) {
    return 'بقي ⁨$time⁩ على مؤقت النوم';
  }

  @override
  String get fsoundTimerEnded => 'أوقف مؤقت النوم الصوت.';

  @override
  String get fsoundVolumeAmbient => 'مستوى الصوت المحيطي';

  @override
  String get fsoundVolumeBinaural => 'مستوى الصوت ثنائي الأذن';

  @override
  String fsoundVolumeValue(int percent) {
    return '$percent بالمئة';
  }

  @override
  String get fsoundAmbientTitle => 'الأصوات المحيطية';

  @override
  String get fsoundAmbientHint =>
      'اختر صوتًا للتركيز. اخترْه مرة أخرى لإيقافه.';

  @override
  String get fsoundRain => 'مطر';

  @override
  String get fsoundCafe => 'مقهى';

  @override
  String get fsoundForest => 'غابة';

  @override
  String get fsoundBrown => 'ضوضاء بنية';

  @override
  String get fsoundWhite => 'ضوضاء بيضاء';

  @override
  String get fsoundOcean => 'محيط';

  @override
  String get fsoundBinauralTitle => 'تركيز ثنائي الأذن (اختياري)';

  @override
  String get fsoundBinauralIntro =>
      'نغمتان مختلفتان قليلًا، واحدة في كل أذن. اختياري، وليس علاجًا طبيًا.';

  @override
  String get fsoundHeadphones =>
      'استخدم سماعات رأس ستيريو. لا تعمل النغمات ثنائية الأذن عبر مكبرات الصوت.';

  @override
  String get fsoundBinauralOff => 'متوقف';

  @override
  String get fsoundPresetDeepFocus => 'تركيز عميق';

  @override
  String get fsoundPresetFlowState => 'حالة التدفق';

  @override
  String get fsoundPresetCalmFocus => 'تركيز هادئ';

  @override
  String get fsoundPresetDeepRelax => 'استرخاء عميق';

  @override
  String get fsoundPresetDeepSleep => 'نوم عميق';

  @override
  String get fsoundNoteDeepFocus => 'موجات بيتا، 14 هرتز. تفكير نشط.';

  @override
  String get fsoundNoteFlowState => 'موجات غاما، 40 هرتز. أداء في الذروة.';

  @override
  String get fsoundNoteCalmFocus => 'موجات ألفا، 8 هرتز. تركيز مسترخٍ.';

  @override
  String get fsoundNoteDeepRelax => 'موجات ثيتا، 5 هرتز. تأمل.';

  @override
  String get fsoundNoteDeepSleep => 'موجات دلتا، 2 هرتز. نوم.';

  @override
  String fsoundPresetLabel(String name, String note) {
    return '⁨$name⁩. ⁨$note⁩';
  }

  @override
  String get fsoundTimerTitle => 'مؤقت النوم والإعداد الافتراضي';

  @override
  String get fsoundTimerLabel => 'إيقاف الصوت بعد';

  @override
  String get fsoundTimerOff => 'متوقف';

  @override
  String fsoundTimerMinutes(int minutes) {
    return '$minutes من الدقائق';
  }

  @override
  String get fsoundSaveDefault => 'حفظ كإعدادي الافتراضي';

  @override
  String get fsoundUseDefault => 'استخدام إعدادي الافتراضي';

  @override
  String get fsoundNoDefault => 'احفظ إعدادًا افتراضيًا أولًا.';

  @override
  String get cateditRowTitle => 'الفئات';

  @override
  String get cateditRowBody => 'أعد تسمية الفئات في مهامك أو ادمجها';

  @override
  String get cateditKeywords =>
      'الفئات فئة تسميات إعادة تسمية دمج الأولويات الحالات categories category labels rename merge priorities statuses';

  @override
  String get cateditTitle => 'الفئات';

  @override
  String get cateditBack => 'الرجوع إلى الإعدادات';

  @override
  String get cateditListTitle => 'الفئات المستخدمة';

  @override
  String get cateditListBody =>
      'الفئة هي التسمية على المهمة. أعد تسمية فئة أو ادمجها هنا وستتغير كل مهمة لها.';

  @override
  String get cateditEmpty =>
      'لا مهمة لها فئة بعد. أضف #work إلى مهمة في الإضافة السريعة وستظهر هنا.';

  @override
  String cateditUsage(int total, int open) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total مهمة',
      many: '$total مهمة',
      few: '$total مهام',
      two: 'مهمتان',
      one: 'مهمة واحدة',
    );
    return '$_temp0، $open مفتوحة';
  }

  @override
  String get cateditRename => 'إعادة تسمية';

  @override
  String get cateditRemove => 'إزالة';

  @override
  String get cateditCancel => 'إلغاء';

  @override
  String get cateditSave => 'حفظ';

  @override
  String get cateditNameLabel => 'الاسم';

  @override
  String cateditRenameTitle(String name) {
    return 'إعادة تسمية ⁨$name⁩';
  }

  @override
  String cateditRenameCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تتغير $count مهمة.',
      many: 'تتغير $count مهمة.',
      few: 'تتغير $count مهام.',
      two: 'تتغير مهمتان.',
      one: 'تتغير مهمة واحدة.',
    );
    return '$_temp0';
  }

  @override
  String cateditMergeNote(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مهمة',
      many: '$count مهمة',
      few: '$count مهام',
      two: 'مهمتين',
      one: 'مهمة واحدة',
    );
    return '⁨$name⁩ موجودة بالفعل مع $_temp0. ستنضم هذه المهام إليها.';
  }

  @override
  String get cateditErrorRequired => 'أعطِ الفئة اسمًا.';

  @override
  String cateditErrorTooLong(int max) {
    return 'اجعله $max حرفًا أو أقل.';
  }

  @override
  String cateditRemoveTitle(String name) {
    return 'إزالة ⁨$name⁩؟';
  }

  @override
  String cateditRemoveMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'لـ$count مهمة هذه الفئة.',
      many: 'لـ$count مهمة هذه الفئة.',
      few: 'لـ$count مهام هذه الفئة.',
      two: 'لمهمتين هذه الفئة.',
      one: 'لمهمة واحدة هذه الفئة.',
    );
    return '$_temp0 تبقى المهام؛ تتغير الفئة فقط.';
  }

  @override
  String get cateditMoveTo => 'نقل هذه المهام إلى';

  @override
  String get cateditNoCategory => 'بلا فئة';

  @override
  String get cateditNoCategoryNote =>
      'المهام التي بلا فئة وبلا مشروع تعود إلى صندوق الوارد.';

  @override
  String get cateditRemoveConfirm => 'إزالة الفئة';

  @override
  String get cateditMergeConfirm => 'نقل المهام';

  @override
  String cateditRenamed(String from, String to, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'أُعيدت تسمية ⁨$from⁩ إلى ⁨$to⁩ في $count مهمة.',
      many: 'أُعيدت تسمية ⁨$from⁩ إلى ⁨$to⁩ في $count مهمة.',
      few: 'أُعيدت تسمية ⁨$from⁩ إلى ⁨$to⁩ في $count مهام.',
      two: 'أُعيدت تسمية ⁨$from⁩ إلى ⁨$to⁩ في مهمتين.',
      one: 'أُعيدت تسمية ⁨$from⁩ إلى ⁨$to⁩ في مهمة واحدة.',
    );
    return '$_temp0';
  }

  @override
  String cateditRemoved(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'أُزيلت ⁨$name⁩ من $count مهمة.',
      many: 'أُزيلت ⁨$name⁩ من $count مهمة.',
      few: 'أُزيلت ⁨$name⁩ من $count مهام.',
      two: 'أُزيلت ⁨$name⁩ من مهمتين.',
      one: 'أُزيلت ⁨$name⁩ من مهمة واحدة.',
    );
    return '$_temp0';
  }

  @override
  String cateditMerged(String from, String to, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'نُقلت $count مهمة من ⁨$from⁩ إلى ⁨$to⁩.',
      many: 'نُقلت $count مهمة من ⁨$from⁩ إلى ⁨$to⁩.',
      few: 'نُقلت $count مهام من ⁨$from⁩ إلى ⁨$to⁩.',
      two: 'نُقلت مهمتان من ⁨$from⁩ إلى ⁨$to⁩.',
      one: 'نُقلت مهمة واحدة من ⁨$from⁩ إلى ⁨$to⁩.',
    );
    return '$_temp0';
  }

  @override
  String get cateditWriteFailed => 'تعذّر حفظ هذا التغيير. لم يتغير شيء.';

  @override
  String get cateditFixedTitle => 'الأولويات والحالات';

  @override
  String get cateditFixedBody => 'هذه مدمجة وهي نفسها لكل مهمة.';

  @override
  String get cateditPriorities => 'الأولويات';

  @override
  String get cateditStatuses => 'الحالات';

  @override
  String get cateditFixedNote =>
      'الحالات المخصصة وإعادة تسمية الأولويات ليست جزءًا من هذا الإصدار.';

  @override
  String get blockerTitle => 'حاجب المشتتات';

  @override
  String get blockerSubtitle =>
      'أبعد التطبيقات والمواقع المختارة عن طريقك أثناء جلسة التركيز.';

  @override
  String get blockerLink => 'حاجب المشتتات';

  @override
  String get blockerCapTitle => 'ما يستطيع هذا الإصدار حجبه';

  @override
  String get blockerCapNone =>
      'لا شيء. لا يستطيع هذا الإصدار حجب التطبيقات أو المواقع.';

  @override
  String get blockerCapNoneBody =>
      'تُحفَظ قائمتك، ويظل قفل التركيز أدناه يعمل. على Android يمكن تشغيل حظر التطبيقات؛ أما على هذا الجهاز فلا يمكن حظر شيء.';

  @override
  String get blockerCapAppsOnly =>
      'التطبيقات التي تختارها، أثناء جلسة تركيز. لا يمكن حظر المواقع.';

  @override
  String get blockerCapSitesOnly =>
      'المواقع على هذا الجهاز. لا يمكن حجب التطبيقات.';

  @override
  String get blockerCapBoth => 'التطبيقات والمواقع على هذا الجهاز.';

  @override
  String get blockerPermTitle => 'أذونات مطلوبة';

  @override
  String get blockerPermBody =>
      'لا يمكن بدء الحجب حتى تُسمح هذه في إعدادات النظام.';

  @override
  String get blockerPermUsageAccess => 'الوصول إلى الاستخدام';

  @override
  String get blockerPermUsageAccessWhy =>
      'يتيح لـTaskFlow رؤية أي تطبيق مفتوح.';

  @override
  String get blockerPermAccessibility => 'إمكانية الوصول';

  @override
  String get blockerPermAccessibilityWhy =>
      'يتيح لـTaskFlow ملاحظة تطبيق لحظة فتحه.';

  @override
  String get blockerPermDrawOverApps => 'العرض فوق التطبيقات الأخرى';

  @override
  String get blockerPermDrawOverAppsWhy =>
      'يسمح لـ TaskFlow بتغطية التطبيق المحظور بإشعار وزر للعودة.';

  @override
  String blockerPermOpen(String name) {
    return 'فتح إعدادات ⁨$name⁩';
  }

  @override
  String blockerPermOpenFailed(String name) {
    return 'تعذّر فتح صفحة الإعدادات. افتح إعدادات النظام وابحث عن ⁨$name⁩.';
  }

  @override
  String get blockerPermRecheck => 'تحقق مرة أخرى';

  @override
  String get blockerStatusTitle => 'الحالة';

  @override
  String get blockerSwitchLabel => 'الحجب أثناء جلسات التركيز';

  @override
  String get blockerSwitchUnavailable => 'الحجب غير متاح في هذا الإصدار.';

  @override
  String get blockerStatusUnavailable =>
      'لا يحجب. لا يستطيع هذا الإصدار الحجب.';

  @override
  String get blockerStatusOff => 'متوقف.';

  @override
  String get blockerStatusWaiting =>
      'مفعّل. يبدأ الحجب مع جلسة التركيز التالية.';

  @override
  String get blockerStatusNoItems =>
      'مفعّل، لكن القائمة لا تحتوي على شيء للحجب بعد.';

  @override
  String get blockerStatusNeedsPermission => 'مفعّل، لكنه ينتظر إذنًا.';

  @override
  String get blockerStatusBlocking => 'يحجب الآن.';

  @override
  String blockerStatusPaused(String time) {
    return 'متوقف مؤقتًا حتى ⁨$time⁩.';
  }

  @override
  String get blockerStatusOnce => 'سيُسمح بمرور العنصر المحجوب التالي.';

  @override
  String get blockerSessionRunning => 'جلسة تركيز جارية.';

  @override
  String get blockerSessionNone => 'لا جلسة تركيز جارية.';

  @override
  String get blockerStrictLabel => 'الوضع الصارم';

  @override
  String get blockerStrictHelp =>
      'أثناء الجلسة لا يمكن تغيير القائمة ولا إيقاف الحجب مؤقتًا. هذا يقفل هذه الشاشة فقط. ولا يمنعك من إغلاق التطبيق أو تغيير إعدادات النظام.';

  @override
  String get blockerStrictUnavailable =>
      'يحتاج الوضع الصارم إلى الحجب، وهو ما لا يستطيعه هذا الإصدار.';

  @override
  String get blockerStrictLocked =>
      'الوضع الصارم مفعّل. القائمة مقفلة حتى تنتهي الجلسة.';

  @override
  String get blockerStrictOffLocked => 'لا يمكن إيقاف الوضع الصارم أثناء جلسة.';

  @override
  String get blockerLockTitle => 'قفل التركيز';

  @override
  String get blockerLockBody =>
      'مغادرة جلسة تركيز جارية بالرجوع أو بإغلاق النافذة تسأل أولًا. يعمل هذا في كل إصدار.';

  @override
  String get blockerLockToggle => 'السؤال قبل مغادرة جلسة تركيز';

  @override
  String get blockerLockDialogTitle => 'مغادرة جلسة التركيز؟';

  @override
  String get blockerLockDialogBody =>
      'ما زالت الجلسة جارية. المغادرة الآن تقطع تركيزك.';

  @override
  String get blockerLockStay => 'البقاء';

  @override
  String get blockerLockLeave => 'المغادرة على أي حال';

  @override
  String get blockerListTitle => 'قائمة الحجب';

  @override
  String get blockerListIntro =>
      'التطبيقات والمواقع التي تُبعَد أثناء جلسة التركيز. العنصر المسموح به يُترك يمر حتى لو طابقه عنصر حجب.';

  @override
  String get blockerKindApp => 'تطبيق';

  @override
  String get blockerKindSite => 'موقع ويب';

  @override
  String get blockerModeBlock => 'حجب';

  @override
  String get blockerModeAllow => 'سماح';

  @override
  String get blockerAddLabel => 'تطبيق أو موقع ويب';

  @override
  String get blockerAddHintApp => 'اسم برنامج أو حزمة، مثل chrome';

  @override
  String get blockerAddHintSite => 'موقع، مثل youtube.com';

  @override
  String get blockerAddButton => 'إضافة';

  @override
  String get blockerAddEmpty => 'اكتب تطبيقًا أو موقعًا أولًا.';

  @override
  String get blockerAddInvalid => 'هذا ليس اسم تطبيق أو موقع صالحًا.';

  @override
  String get blockerAddDuplicate => 'هذا العنصر موجود بالفعل في القائمة.';

  @override
  String get blockerListEmpty =>
      'لا شيء في القائمة بعد. أضف تطبيقًا أو موقعًا في الأعلى.';

  @override
  String get blockerListAppsHeading => 'التطبيقات';

  @override
  String get blockerListSitesHeading => 'المواقع';

  @override
  String blockerItemAllowed(String pattern) {
    return '⁨$pattern⁩ (مسموح)';
  }

  @override
  String blockerItemRemove(String pattern) {
    return 'إزالة ⁨$pattern⁩';
  }

  @override
  String get blockerOverrideTitle => 'السماح بمرور شيء';

  @override
  String get blockerOverrideBody =>
      'أوقف الحجب مؤقتًا لوقت قصير، أو دع عنصرًا محجوبًا واحدًا يمر. يُسجَّل كل استخدام.';

  @override
  String get blockerOverride5 => 'إيقاف مؤقت 5 دقائق';

  @override
  String get blockerOverride15 => 'إيقاف مؤقت 15 دقيقة';

  @override
  String get blockerOverrideOnce => 'السماح مرة واحدة';

  @override
  String get blockerOverrideNeedsBlocking => 'متاح فقط أثناء حجب جلسة تركيز.';

  @override
  String get blockerOverrideStrict => 'غير متاح في الوضع الصارم.';

  @override
  String get blockerLogTitle => 'سجل التجاوزات';

  @override
  String get blockerLogEmpty => 'لا تجاوزات بعد.';

  @override
  String blockerLogLine(String when, String choice) {
    return '⁨$when⁩: ⁨$choice⁩';
  }

  @override
  String get blockerChoice5 => 'أُوقف مؤقتًا 5 دقائق';

  @override
  String get blockerChoice15 => 'أُوقف مؤقتًا 15 دقيقة';

  @override
  String get blockerChoiceOnce => 'فُتح مرة واحدة';

  @override
  String get blockerSaveFailed => 'تعذّر حفظ هذا التغيير. لم يتغير شيء.';

  @override
  String get blockerStartFailed => 'تعذّر بدء الحجب. جلسة التركيز لا تتأثر.';

  @override
  String get blockerDismiss => 'إخفاء';

  @override
  String get voiceMic => 'تحدّث';

  @override
  String get voiceTitle => 'الإدخال الصوتي';

  @override
  String get voiceIdleBody =>
      'قل مهمتك بصوت عالٍ. سترى النص ويمكنك تعديله قبل استخدامه.';

  @override
  String get voiceStart => 'ابدأ';

  @override
  String get voiceAskingTitle => 'بانتظار إذن الميكروفون';

  @override
  String get voiceAskingBody =>
      'أجب عن السؤال الذي يعرضه نظامك. لا يُسجَّل شيء حتى تسمح بذلك.';

  @override
  String get voiceListening => 'جارٍ الاستماع';

  @override
  String get voiceLevelLabel => 'مستوى الإدخال';

  @override
  String voiceElapsed(String time) {
    return '⁨$time⁩ حتى الآن';
  }

  @override
  String get voiceHeardSoFar => 'ما سُمع حتى الآن';

  @override
  String get voiceStop => 'إيقاف';

  @override
  String get voiceCancel => 'إلغاء';

  @override
  String get voiceTranscribing => 'جارٍ كتابته';

  @override
  String get voiceProgressLabel => 'التقدم';

  @override
  String get voiceReviewTitle => 'راجع النص';

  @override
  String get voiceReviewLabel => 'ما قلته';

  @override
  String get voiceReviewHint =>
      'غيّر أي شيء خاطئ. لا يُحفظ شيء حتى تضيف المهمة.';

  @override
  String voiceParsed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'عُثر على $count تفصيل. تظهر كشارات بعد أن تستخدم النص.',
      many: 'عُثر على $count تفصيلًا. تظهر كشارات بعد أن تستخدم النص.',
      few: 'عُثر على $count تفاصيل. تظهر كشارات بعد أن تستخدم النص.',
      two: 'عُثر على تفصيلين. يظهران كشارتين بعد أن تستخدم النص.',
      one: 'عُثر على تفصيل واحد. يظهر كشارة بعد أن تستخدم النص.',
    );
    return '$_temp0';
  }

  @override
  String get voiceUse => 'استخدام هذا النص';

  @override
  String get voiceUseBlank => 'اكتب شيئًا أو قله أولًا.';

  @override
  String get voiceDiscard => 'تجاهل';

  @override
  String get voiceAgain => 'تحدّث مرة أخرى';

  @override
  String get voiceNoSpeechTitle => 'لم يُسمع شيء';

  @override
  String get voiceNoSpeechBody =>
      'لم يُلتقط أي كلام. تحقق من الميكروفون وحاول مرة أخرى.';

  @override
  String get voiceTryAgain => 'حاول مرة أخرى';

  @override
  String get voiceTypeInstead => 'اكتب بدلًا من ذلك';

  @override
  String get voiceDeniedTitle => 'الميكروفون متوقف';

  @override
  String get voiceDeniedBody => 'لا يستطيع TaskFlow سماعك دون إذن الميكروفون.';

  @override
  String get voiceDeniedBlockedBody =>
      'رُفض الوصول إلى الميكروفون نهائيًا. شغّله من إعدادات النظام ثم حاول مرة أخرى.';

  @override
  String get voiceOpenSettings => 'فتح إعدادات النظام';

  @override
  String get voiceAskAgain => 'اسأل مرة أخرى';

  @override
  String get voiceOpenSettingsFailed =>
      'تعذّر فتح صفحة الإعدادات. افتح إعدادات النظام واسمح بالميكروفون لتطبيق TaskFlow.';

  @override
  String get voiceUnavailableTitle => 'الإدخال الصوتي غير متاح';

  @override
  String get voiceUnavailableNotInBuild =>
      'ليس في هذا الإصدار من TaskFlow تعرّف على الكلام. الكتابة تعمل كالمعتاد.';

  @override
  String get voiceUnavailableNoRecognizer =>
      'ليس على هذا الجهاز ما يتعرّف به على الكلام. الكتابة تعمل كالمعتاد.';

  @override
  String get voiceUnavailableNoMic =>
      'ليس لهذا الجهاز ميكروفون. الكتابة تعمل كالمعتاد.';

  @override
  String get voiceUnavailableFailed =>
      'توقف التعرّف على الكلام عن العمل. الكتابة تعمل كالمعتاد.';

  @override
  String get printSection => 'الطباعة والمشاركة';

  @override
  String get printIntro =>
      'مستندات للطباعة أو الإرسال. تُنشأ على هذا الجهاز مما يحتويه التطبيق الآن.';

  @override
  String get printFontNote =>
      'تعرض ملفات PDF النصوص اللاتينية والعربية والأردية. أما الصينية واليابانية والكورية وغيرها من الأنظمة الكتابية فتظهر كعلامة ؟ في ملف PDF. ويحتفظ نص الاجتماع اليومي بكل الأحرف.';

  @override
  String get printTasksTitle => 'قائمة المهام (PDF)';

  @override
  String get printTasksBody =>
      'كل مهمة مفتوحة، مجمّعة حسب المشروع، مع تواريخ الاستحقاق.';

  @override
  String get printWeekTitle => 'مخطط الطباعة الأسبوعي (PDF)';

  @override
  String get printWeekBody =>
      'هذا الأسبوع، يبدأ بالاثنين: المهام حسب اليوم والوقت، وشريط لعاداتك. يُطبع بالعرض.';

  @override
  String get printDashboardTitle => 'لوحة المعلومات (PDF)';

  @override
  String get printDashboardBody => 'أرقام اليوم ومهامه في صفحة واحدة.';

  @override
  String get printStandupTitle => 'الاجتماع اليومي (نص)';

  @override
  String get printStandupBody =>
      'ما أُنجز أمس، وما يُنجز اليوم، والعوائق، كنص يمكنك لصقه في محادثة.';

  @override
  String get printButtonPdf => 'حفظ PDF';

  @override
  String get printButtonText => 'حفظ ملف نصي';

  @override
  String get printButtonCopy => 'نسخ النص';

  @override
  String get printCopied => 'تم نسخ نص الاجتماع اليومي إلى الحافظة.';

  @override
  String printScriptWarning(String scripts) {
    return 'حُفظ بقيد: تعذّر رسم ⁨$scripts⁩ وتظهر كعلامة ؟ في ملف PDF.';
  }

  @override
  String get printScriptArabic => 'النصوص العربية والأردية';

  @override
  String get printScriptCjk => 'النصوص الصينية واليابانية والكورية';

  @override
  String get printScriptOther => 'النصوص بأنظمة كتابية أخرى';

  @override
  String get printLblTasks => 'المهام';

  @override
  String get printLblWeek => 'المخطط الأسبوعي';

  @override
  String get printLblDashboard => 'لوحة المعلومات';

  @override
  String get printLblStandup => 'الاجتماع اليومي';

  @override
  String get printLblGenerated => 'أُنشئ في';

  @override
  String get printLblWeekOf => 'أسبوع';

  @override
  String get printLblInbox => 'صندوق الوارد';

  @override
  String get printLblTask => 'المهمة';

  @override
  String get printLblDue => 'الاستحقاق';

  @override
  String get printLblPriority => 'الأولوية';

  @override
  String get printLblStatus => 'الحالة';

  @override
  String get printLblTime => 'الوقت';

  @override
  String get printLblHabits => 'العادات';

  @override
  String get printLblNothing => 'لا شيء';

  @override
  String get printLblOpenTasks => 'المهام المفتوحة';

  @override
  String get printLblDueToday => 'مستحقة اليوم';

  @override
  String get printLblOverdue => 'متأخرة';

  @override
  String get printLblCompletedToday => 'مكتملة اليوم';

  @override
  String get printLblFocusMinutes => 'دقائق التركيز';

  @override
  String get printLblHabitsDone => 'العادات المنجزة';

  @override
  String get printLblToday => 'اليوم';

  @override
  String get printLblDoneYesterday => 'أُنجز أمس';

  @override
  String get printLblDoingToday => 'يُنجز اليوم';

  @override
  String get printLblBlockers => 'العوائق';

  @override
  String get printLblNone => 'لا شيء';

  @override
  String get printLblDoneMark => 'x';

  @override
  String get langHubTitle => 'اللغة وتنسيق الأرقام';

  @override
  String langHubBody(String language, String numbers) {
    return 'اللغة: ⁨$language⁩. الأرقام: ⁨$numbers⁩.';
  }

  @override
  String get langKeywords =>
      'اللغة لغة الترجمة الإنجليزية الأردية الصينية العربية الإسبانية تنسيق الأرقام الأرقام أرقام هندية عشري فاصل language locale number format digits';

  @override
  String get langTitle => 'لغة التطبيق';

  @override
  String get langBody =>
      'اختر اللغة التي يظهر بها TaskFlow. يظهر التغيير فورًا.';

  @override
  String get langLabel => 'لغة التطبيق';

  @override
  String get langSheetTitle => 'اختر لغة';

  @override
  String get langEmpty => 'لا توجد لغات متاحة.';

  @override
  String get langSystem => 'اتباع النظام';

  @override
  String langSystemNamed(String language) {
    return 'اتباع النظام (⁨$language⁩)';
  }

  @override
  String get langNumTitle => 'تنسيق الأرقام';

  @override
  String get langNumBody =>
      'كيف تُكتب الأرقام في «اليوم» ووضع الطالب والمبالغ المالية.';

  @override
  String get langNumLabel => 'تنسيق الأرقام';

  @override
  String get langNumWestern => 'الأرقام الغربية (1,234.56)';

  @override
  String get langNumNative => 'الأرقام الهندية (١٬٢٣٤٫٥٦)';

  @override
  String get langNumShortWestern => 'الأرقام الغربية';

  @override
  String get langNumShortNative => 'الأرقام الهندية';

  @override
  String get langNumNote =>
      'تُطبَّق الأرقام الهندية في العربية والأردية. تحتفظ اللغات الأخرى بالأرقام الغربية.';

  @override
  String get logbookTitle => 'سجل المهام المنجزة';

  @override
  String get logbookIntro =>
      'المهام التي أنجزتها، الأحدث أولاً، مجمّعة حسب اليوم الذي أنهيتها فيه.';

  @override
  String get logbookBack => 'العودة إلى المهام';

  @override
  String get logbookToday => 'اليوم';

  @override
  String get logbookYesterday => 'أمس';

  @override
  String logbookDayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مهمة',
      many: '$count مهمة',
      few: '$count مهام',
      two: 'مهمتان',
      one: 'مهمة واحدة',
    );
    return '$_temp0';
  }

  @override
  String logbookDoneAt(String time) {
    return 'أُنجزت في ⁨$time⁩';
  }

  @override
  String logbookDoneAtIn(String time, String project) {
    return 'أُنجزت في ⁨$time⁩ ضمن ⁨$project⁩';
  }

  @override
  String logbookRowLabel(String title, String detail) {
    return 'فتح ⁨$title⁩. ⁨$detail⁩';
  }

  @override
  String get logbookEmptyTitle => 'لم تُنجز أي مهمة بعد';

  @override
  String get logbookEmptyBody =>
      'ستظهر هنا المهام التي تنهيها، الأحدث أولاً، لتراجع ما أنجزته.';

  @override
  String get logbookEmptyAction => 'الانتقال إلى المهام';

  @override
  String get logbookLoadMore => 'عرض المهام الأقدم';

  @override
  String get logbookPaletteCommand => 'الانتقال إلى سجل المهام المنجزة';

  @override
  String get dnoteTitle => 'ملاحظة اليوم';

  @override
  String get dnoteLink => 'ملاحظة اليوم';

  @override
  String get dnoteCreatedToast => 'تم إنشاء ملاحظة اليوم.';

  @override
  String get dnoteErrorTitle => 'تعذّر فتح ملاحظة اليوم';

  @override
  String get dnoteError => 'لم يتغير شيء. حاول مرة أخرى.';

  @override
  String get dnoteRetry => 'إعادة المحاولة';

  @override
  String get dnotePaletteCommand => 'فتح ملاحظة اليوم';

  @override
  String get sviewTitle => 'العروض المحفوظة';

  @override
  String get sviewEmptyTitle => 'لا توجد عروض محفوظة بعد';

  @override
  String get sviewEmptyBody =>
      'احفظ العرض الحالي والمرشّحات والترتيب والتجميع باسم، واستعدها بلمسة واحدة. تبقى العروض على هذا الجهاز.';

  @override
  String get sviewSaveCurrent => 'حفظ العرض الحالي';

  @override
  String get sviewSaveTitle => 'حفظ هذا العرض';

  @override
  String get sviewSaveBody =>
      'يحتفظ بنمط العرض والمرشّحات والترتيب والتجميع الحالية.';

  @override
  String get sviewNameField => 'اسم العرض';

  @override
  String get sviewSaveConfirm => 'حفظ';

  @override
  String get sviewRenameTitle => 'إعادة تسمية العرض';

  @override
  String get sviewRenameConfirm => 'إعادة التسمية';

  @override
  String get sviewCancel => 'إلغاء';

  @override
  String get sviewNameRequired => 'أدخل اسماً للعرض.';

  @override
  String sviewNameTooLong(int max) {
    return 'استخدم $max حرفاً أو أقل.';
  }

  @override
  String get sviewNameTaken => 'يوجد عرض بهذا الاسم بالفعل.';

  @override
  String sviewFull(int max) {
    return 'يمكنك الاحتفاظ بما يصل إلى $max عرضاً محفوظاً. احذف عرضاً لحفظ آخر.';
  }

  @override
  String sviewSavedToast(String name) {
    return 'تم حفظ العرض «⁨$name⁩».';
  }

  @override
  String sviewDeletedToast(String name) {
    return 'تم حذف العرض «⁨$name⁩».';
  }

  @override
  String sviewApplyLabel(String name, String summary) {
    return 'تطبيق العرض ⁨$name⁩. ⁨$summary⁩';
  }

  @override
  String sviewMoreLabel(String name) {
    return 'إجراءات العرض ⁨$name⁩';
  }

  @override
  String get sviewRename => 'إعادة التسمية';

  @override
  String get sviewDelete => 'حذف';

  @override
  String get sviewProjectGone => 'المشروع: محذوف';

  @override
  String get sviewTagGone => 'الوسم: محذوف';

  @override
  String sviewSummaryText(String text) {
    return 'النص: ⁨$text⁩';
  }

  @override
  String sviewAppliedMissingProject(String name) {
    return 'تم تطبيق «⁨$name⁩». المشروع الذي يستخدمه لم يعد موجوداً، لذا تُرك ذلك المرشّح.';
  }

  @override
  String sviewAppliedMissingTag(String name) {
    return 'تم تطبيق «⁨$name⁩». الوسم الذي يستخدمه لم يعد موجوداً، لذا تُرك ذلك المرشّح.';
  }

  @override
  String sviewAppliedMissingBoth(String name) {
    return 'تم تطبيق «⁨$name⁩». المشروع والوسم اللذان يستخدمهما لم يعودا موجودين، لذا تُركت تلك المرشّحات.';
  }

  @override
  String get sviewLoadErrorTitle => 'تعذّر تحميل العروض المحفوظة';

  @override
  String get sviewLoadError => 'مهامك لم تتأثر. حاول مرة أخرى.';

  @override
  String get sviewRetry => 'إعادة المحاولة';

  @override
  String get sviewPaletteCommand => 'فتح العروض المحفوظة';

  @override
  String get schedTitle => 'الجدول';

  @override
  String get schedBack => 'العودة إلى المهام';

  @override
  String schedIntro(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'الأيام الـ $days التالية',
      many: 'الأيام الـ $days التالية',
      few: 'الأيام الـ $days التالية',
      two: 'اليومين التاليين',
      one: 'اليوم التالي',
    );
    return 'ما ستضعه مهامك المتكررة خلال $_temp0.';
  }

  @override
  String get schedEmptyNoRulesTitle => 'لا توجد مهام متكررة بعد';

  @override
  String get schedEmptyNoRules =>
      'اجعل مهمة تتكرر وستظهر مواعيدها القادمة هنا يوماً بيوم.';

  @override
  String get schedEmptyWindowTitle => 'لا شيء مجدول';

  @override
  String schedEmptyWindow(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'الأيام الـ $days التالية',
      many: 'الأيام الـ $days التالية',
      few: 'الأيام الـ $days التالية',
      two: 'اليومين التاليين',
      one: 'اليوم التالي',
    );
    return 'لا توجد مهمة متكررة خلال $_temp0. المهام الموقوفة والمنتهية غير مدرجة.';
  }

  @override
  String get schedToday => 'اليوم';

  @override
  String get schedTomorrow => 'غداً';

  @override
  String schedDayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مهمة',
      many: '$count مهمة',
      few: '$count مهام',
      two: 'مهمتان',
      one: 'مهمة واحدة',
    );
    return '$_temp0';
  }

  @override
  String get schedPaletteCommand => 'الانتقال إلى الجدول';

  @override
  String get heatTitle => 'الخريطة الحرارية للسنة';

  @override
  String get heatSubtitle =>
      'المهام المنجزة والعادات المسجلة أو دقائق التركيز، مربع لكل يوم.';

  @override
  String get heatOpen => 'عرض السنة';

  @override
  String get heatBack => 'العودة إلى التقويم';

  @override
  String get heatPaletteCommand => 'فتح الخريطة الحرارية للسنة';

  @override
  String get heatYearLabel => 'السنة';

  @override
  String get heatPreviousYear => 'السنة السابقة';

  @override
  String get heatNextYear => 'السنة التالية';

  @override
  String get heatThisYear => 'هذه السنة';

  @override
  String get heatMetricLabel => 'ما يُحتسب';

  @override
  String get heatMetricAll => 'المهام والعادات';

  @override
  String get heatMetricTasks => 'المهام';

  @override
  String get heatMetricHabits => 'العادات';

  @override
  String get heatTotal => 'المنجز';

  @override
  String get heatCurrentStreak => 'السلسلة الحالية';

  @override
  String get heatLongestStreak => 'أطول سلسلة';

  @override
  String get heatBestDay => 'أفضل يوم';

  @override
  String get heatActiveDays => 'أيام فيها إنجاز';

  @override
  String get heatNone => 'لا يوجد بعد';

  @override
  String heatDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count يوم',
      many: '$count يومًا',
      few: '$count أيام',
      two: 'يومان',
      one: 'يوم واحد',
    );
    return '$_temp0';
  }

  @override
  String heatCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count إنجاز',
      many: '$count إنجازًا',
      few: '$count إنجازات',
      two: 'إنجازان',
      one: 'إنجاز واحد',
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
      other: '$count إنجاز',
      many: '$count إنجازًا',
      few: '$count إنجازات',
      two: 'إنجازان',
      one: 'إنجاز واحد',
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
      other: '$count إنجاز',
      many: '$count إنجازًا',
      few: '$count إنجازات',
      two: 'إنجازان',
      one: 'إنجاز واحد',
      zero: 'لا إنجازات',
    );
    return '$dateString: $_temp0';
  }

  @override
  String heatDayBreakdown(int tasks, int habits) {
    String _temp0 = intl.Intl.pluralLogic(
      tasks,
      locale: localeName,
      other: '$tasks مهمة',
      many: '$tasks مهمة',
      few: '$tasks مهام',
      two: 'مهمتان',
      one: 'مهمة واحدة',
    );
    String _temp1 = intl.Intl.pluralLogic(
      habits,
      locale: localeName,
      other: '$habits يوم عادات',
      many: '$habits يوم عادات',
      few: '$habits أيام عادات',
      two: 'يوما عادة',
      one: 'يوم عادة واحد',
    );
    return '$_temp0، $_temp1';
  }

  @override
  String get heatSelectHint =>
      'اختر يومًا لترى ما أُنجز فيه. باستخدام لوحة المفاتيح استعمل مفاتيح الأسهم.';

  @override
  String heatGridLabel(String year, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count إنجاز',
      many: '$count إنجازًا',
      few: '$count إنجازات',
      two: 'إنجازان',
      one: 'إنجاز واحد',
    );
    return 'الخريطة الحرارية لسنة ⁨$year⁩: $_temp0';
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
  String get heatLegendLess => 'أقل';

  @override
  String get heatLegendMore => 'أكثر';

  @override
  String get heatShowTable => 'عرض كجدول';

  @override
  String get heatShowGrid => 'عرض كشبكة';

  @override
  String get heatTableCaption => 'الإنجازات حسب الشهر';

  @override
  String get heatTableMonth => 'الشهر';

  @override
  String get heatTableTasks => 'المهام';

  @override
  String get heatTableHabits => 'العادات';

  @override
  String get heatTableTotal => 'المجموع';

  @override
  String heatEmptyTitle(String year) {
    return 'لا إنجازات في ⁨$year⁩';
  }

  @override
  String get heatEmptyBody => 'أنجز مهمة أو سجّل عادة ويمتلئ يومها هنا.';

  @override
  String get heatErrorTitle => 'تعذر تحميل الخريطة الحرارية';

  @override
  String get heatErrorBody => 'مهامك وعاداتك بأمان. حاول مرة أخرى.';

  @override
  String get heatPeriodLabel => 'الفترة';

  @override
  String get heatPeriodLast12 => 'آخر 12 شهرًا';

  @override
  String get heatPeriodYear => 'اختر سنة';

  @override
  String heatRangeLabel(DateTime from, DateTime to) {
    final intl.DateFormat fromDateFormat = intl.DateFormat.yMMM(localeName);
    final String fromString = fromDateFormat.format(from);
    final intl.DateFormat toDateFormat = intl.DateFormat.yMMM(localeName);
    final String toString = toDateFormat.format(to);

    return 'من $fromString إلى $toString';
  }

  @override
  String get heatMetricFocus => 'دقائق التركيز';

  @override
  String get heatFocusTotal => 'وقت التركيز';

  @override
  String heatMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count دقيقة',
      many: '$count دقيقة',
      few: '$count دقائق',
      two: 'دقيقتان',
      one: 'دقيقة واحدة',
      zero: '$count دقيقة',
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
      other: '$count دقيقة',
      many: '$count دقيقة',
      few: '$count دقائق',
      two: 'دقيقتان',
      one: 'دقيقة واحدة',
      zero: '$count دقيقة',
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
      other: '$count دقيقة تركيز',
      many: '$count دقيقة تركيز',
      few: '$count دقائق تركيز',
      two: 'دقيقتا تركيز',
      one: 'دقيقة تركيز واحدة',
      zero: 'لا وقت تركيز',
    );
    return '$dateString: $_temp0';
  }

  @override
  String get heatFocusActiveDays => 'أيام فيها وقت تركيز';

  @override
  String heatFocusGridLabel(String period, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count دقيقة',
      many: '$count دقيقة',
      few: '$count دقائق',
      two: 'دقيقتان',
      one: 'دقيقة واحدة',
      zero: '$count دقيقة',
    );
    return 'خريطة التركيز الحرارية ⁨$period⁩: $_temp0';
  }

  @override
  String get heatTableCaptionFocus => 'دقائق التركيز حسب الشهر';

  @override
  String get heatEmptyRange => 'لا إنجازات في آخر 12 شهرًا';

  @override
  String heatFocusEmptyTitle(String year) {
    return 'لا وقت تركيز في ⁨$year⁩';
  }

  @override
  String get heatFocusEmptyRange => 'لا وقت تركيز في آخر 12 شهرًا';

  @override
  String get heatFocusEmptyBody => 'أنهِ جلسة تركيز ويمتلئ يومها هنا.';

  @override
  String get stmtTitle => 'كشوف الحساب';

  @override
  String get stmtPaletteCommand => 'فتح كشوف الحساب الشهرية';

  @override
  String get stmtOpenForAccount => 'كشف الحساب';

  @override
  String get stmtAccountLabel => 'الحساب';

  @override
  String get stmtThisMonth => 'هذا الشهر';

  @override
  String get stmtOpening => 'الرصيد الافتتاحي';

  @override
  String get stmtClosing => 'الرصيد الختامي';

  @override
  String get stmtMoneyIn => 'الداخل';

  @override
  String get stmtMoneyOut => 'الخارج';

  @override
  String get stmtLinesTitle => 'حركات هذا الشهر';

  @override
  String get stmtColDate => 'التاريخ';

  @override
  String get stmtColDescription => 'الوصف';

  @override
  String get stmtColCategory => 'الفئة';

  @override
  String get stmtColChange => 'التغيير';

  @override
  String get stmtColBalance => 'الرصيد';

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
    return '⁨$date⁩، ⁨$description⁩، التغيير ⁨$change⁩، الرصيد ⁨$balance⁩';
  }

  @override
  String stmtBalanceRowLabel(String date, String description, String balance) {
    return '⁨$date⁩، ⁨$description⁩، الرصيد ⁨$balance⁩';
  }

  @override
  String get stmtUncategorised => 'بدون فئة';

  @override
  String get stmtKindTransfer => 'تحويل';

  @override
  String get stmtKindContribution => 'مساهمة ادخار';

  @override
  String get stmtKindRepayment => 'سداد دين';

  @override
  String get stmtEdited => 'معدّل';

  @override
  String get stmtReversal => 'عكس';

  @override
  String get stmtByCategory => 'الإنفاق حسب الفئة';

  @override
  String stmtLeftOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count صف ملغى أو مستبدل ليست في هذا الكشف.',
      many: '$count صفًا ملغى أو مستبدلًا ليست في هذا الكشف.',
      few: '$count صفوف ملغاة أو مستبدلة ليست في هذا الكشف.',
      two: 'صفان ملغيان أو مستبدلان ليسا في هذا الكشف.',
      one: 'صف واحد ملغى أو مستبدل ليس في هذا الكشف.',
    );
    return '$_temp0';
  }

  @override
  String get stmtAuditLink => 'فتح عرض التدقيق';

  @override
  String get stmtEmptyTitle => 'لا توجد معاملات هذا الشهر';

  @override
  String get stmtEmptyBody =>
      'لم يكن للحساب أي نشاط. الرصيد الافتتاحي والختامي متساويان.';

  @override
  String get stmtNoAccountsTitle => 'لا توجد حسابات بعد';

  @override
  String get stmtNoAccountsBody => 'أضف حسابًا لتظهر أشهره هنا ككشوف.';

  @override
  String get stmtNoAccountsAction => 'إضافة حساب';

  @override
  String get stmtErrorTitle => 'كشف الحساب غير متاح';

  @override
  String get stmtErrorBody =>
      'تعذرت قراءة دفتر الحسابات، لذلك لا يُعرض أي رصيد. سجلاتك لم تتغير.';

  @override
  String get stmtExportPdf => 'تصدير PDF';

  @override
  String get stmtExportCsv => 'تصدير CSV';

  @override
  String get stmtExportSection => 'كشف الحساب الشهري';

  @override
  String get stmtExportPdfTitle => 'كشف الحساب الشهري (PDF)';

  @override
  String get stmtExportCsvTitle => 'كشف الحساب الشهري (CSV)';

  @override
  String stmtExportBody(String account, String month) {
    return '⁨$account⁩، ⁨$month⁩. اختر الحساب والشهر في شاشة كشوف الحساب.';
  }

  @override
  String get stmtExportNoAccount => 'أضف حسابًا لطباعة كشف.';

  @override
  String get stmtExportChange => 'اختيار الحساب والشهر';

  @override
  String get stmtPrintTitle => 'كشف الحساب';

  @override
  String get stmtPrintPeriod => 'الفترة';

  @override
  String get stmtBasisLabel => 'الأساس';

  @override
  String get stmtBasisCurrent => 'بعد التصحيح';

  @override
  String get stmtBasisRecorded => 'كما سُجّل';

  @override
  String get stmtBasisCurrentNote =>
      'الأرصدة بعد التصحيح: كل تصحيح وإلغاء أُجري بعد ذلك مطبّق، فالرصيد الختامي هو رصيد الحساب في نهاية الشهر كما يبدو اليوم.';

  @override
  String stmtBasisRecordedNote(String month) {
    return 'الأرصدة كما سُجّلت في نهاية ⁨$month⁩: الصفوف المُدخلة لاحقًا مستبعدة، والصفوف التي صُحّحت أو أُلغيت بعد ذلك تظهر كما كانت مع علامة.';
  }

  @override
  String get stmtCorrectedLater => 'صُحّح لاحقًا';

  @override
  String get stmtVoidedLater => 'أُلغي لاحقًا';

  @override
  String stmtEnteredLater(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count صف لهذا الشهر أُدخلت بعد انتهائه وليست في هذا الكشف.',
      many: '$count صفًا لهذا الشهر أُدخلت بعد انتهائه وليست في هذا الكشف.',
      few: '$count صفوف لهذا الشهر أُدخلت بعد انتهائه وليست في هذا الكشف.',
      two: 'صفان لهذا الشهر أُدخلا بعد انتهائه وليسا في هذا الكشف.',
      one: 'صف واحد لهذا الشهر أُدخل بعد انتهائه وليس في هذا الكشف.',
      zero: 'لا صفوف أُدخلت بعد انتهاء الشهر.',
    );
    return '$_temp0';
  }

  @override
  String stmtCompareTitle(String month) {
    return 'مقارنة بـ ⁨$month⁩';
  }

  @override
  String stmtCompareRow(String amount, String previous, String change) {
    return '⁨$amount⁩، مقابل ⁨$previous⁩ (⁨$change⁩)';
  }

  @override
  String get stmtCompareCategories => 'الإنفاق حسب الفئة في الشهرين';

  @override
  String get stmtPrintBasisCurrent =>
      'الأساس: بعد التصحيح. كل تصحيح وإلغاء لاحق مطبّق.';

  @override
  String get stmtPrintBasisRecorded =>
      'الأساس: كما سُجّل في نهاية الشهر. الصفوف المُدخلة لاحقًا مستبعدة؛ التصحيحات والإلغاءات اللاحقة غير مطبّقة وعليها علامة.';

  @override
  String get stmtPrintComparison => 'مقارنة بالشهر السابق';

  @override
  String get stmtPrintDifference => 'الفرق';

  @override
  String get fanlTitle => 'الاتجاهات';

  @override
  String get fanlSubtitle =>
      'كيف تحركت أموالك عبر الزمن. أرقام كل مخطط على بُعد نقرة واحدة.';

  @override
  String get fanlPaletteCommand => 'فتح اتجاهات المالية';

  @override
  String get fanlPeriodLabel => 'الفترة';

  @override
  String fanlPeriodMonths(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count شهر',
      many: '$count شهرًا',
      few: '$count أشهر',
      two: 'شهران',
      one: 'شهر واحد',
    );
    return '$_temp0';
  }

  @override
  String get fanlPeriodAll => 'كل الفترات';

  @override
  String get fanlNoAccountsTitle => 'لا توجد حسابات بعد';

  @override
  String get fanlNoAccountsBody =>
      'أضف حسابًا وبعض المعاملات لترى كيف تتحرك أموالك.';

  @override
  String get fanlNoAccountsAction => 'إضافة حساب';

  @override
  String fanlMonthShort(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMM(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String get fanlUncategorised => 'بدون فئة';

  @override
  String get fanlNetWorthTitle => 'صافي الثروة عبر الزمن';

  @override
  String get fanlNetWorthSubtitle => 'كل ما تملكه في نهاية كل شهر';

  @override
  String get fanlNeedsNetWorth => 'حساب واحد على الأقل وشهران للمقارنة';

  @override
  String fanlNetWorthSummary(String first, String firstMonth, String last,
      String lastMonth, String change) {
    return 'تغيّر صافي الثروة من ⁨$first⁩ في ⁨$firstMonth⁩ إلى ⁨$last⁩ في ⁨$lastMonth⁩، بفارق ⁨$change⁩.';
  }

  @override
  String get fanlCashFlowTitle => 'الدخل والمصروفات حسب الشهر';

  @override
  String get fanlCashFlowSubtitle => 'ما دخل وما خرج في كل شهر';

  @override
  String get fanlNeedsCashFlow => 'دخل أو مصروف واحد على الأقل في هذه الفترة';

  @override
  String get fanlLegendIncome => 'الدخل';

  @override
  String get fanlLegendExpense => 'المصروفات';

  @override
  String fanlCashFlowSummary(String income, String expense, String net) {
    return 'الدخل ⁨$income⁩، المصروفات ⁨$expense⁩، الصافي ⁨$net⁩ خلال هذه الفترة.';
  }

  @override
  String fanlCashFlowRow(String income, String expense, String net) {
    return 'الدخل ⁨$income⁩، المصروفات ⁨$expense⁩، الصافي ⁨$net⁩';
  }

  @override
  String get fanlCategoriesTitle => 'أعلى فئات الإنفاق';

  @override
  String get fanlCategoriesSubtitle => 'مرتبة حسب صافي الإنفاق في هذه الفترة';

  @override
  String get fanlNeedsCategories => 'مصروف واحد على الأقل في هذه الفترة';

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
    return '⁨$category⁩ هي الأعلى بمبلغ ⁨$amount⁩، أي ⁨$share⁩ من إجمالي الإنفاق.';
  }

  @override
  String get fanlTrendTitle => 'إنفاق الفئات حسب الشهر';

  @override
  String get fanlTrendSubtitle => 'أكبر ثلاث فئات، شهرًا بشهر';

  @override
  String get fanlNeedsTrend => 'إنفاق في شهرين على الأقل';

  @override
  String fanlTrendSummary(String category, String first, String last) {
    return 'الإنفاق الشهري لأكبر ثلاث فئات، تتصدرها ⁨$category⁩، من ⁨$first⁩ إلى ⁨$last⁩.';
  }

  @override
  String get fanlSavingsTitle => 'معدل الادخار';

  @override
  String get fanlSavingsSubtitle => 'نسبة الدخل التي بقيت بعد الإنفاق';

  @override
  String get fanlNeedsSavings => 'بعض الدخل في هذه الفترة';

  @override
  String fanlSavingsSummary(String rate, String income, String expense) {
    return 'احتفظت بـ ⁨$rate⁩ من دخلك في هذه الفترة: دخل ⁨$income⁩، ومصروفات ⁨$expense⁩.';
  }

  @override
  String fanlSavingsRow(String rate, String income, String expense) {
    return '⁨$rate⁩ (دخل ⁨$income⁩، مصروفات ⁨$expense⁩)';
  }

  @override
  String get fanlSavingsNoIncome => 'لا دخل، فلا معدل';

  @override
  String get fanlProjectionTitle => 'هذا الشهر حتى الآن';

  @override
  String get fanlProjectionSubtitle => 'إلى أين يتجه الإنفاق بالوتيرة الحالية';

  @override
  String get fanlNeedsProjection =>
      'إنفاق في هذا الشهر ومرور يومين منه على الأقل';

  @override
  String fanlProjectionEstimate(String amount, String month) {
    return 'نحو ⁨$amount⁩ بنهاية ⁨$month⁩';
  }

  @override
  String fanlProjectionBasis(String spent, String elapsed, String total) {
    return 'استنادًا إلى إنفاق ⁨$spent⁩ في ⁨$elapsed⁩ من ⁨$total⁩ يومًا، بالوتيرة نفسها كل يوم. مقرّب، لأن إنفاق أيام قليلة ليس إلا دليلًا.';
  }

  @override
  String fanlProjectionTooEarly(String spent) {
    return 'أنفقت ⁨$spent⁩ حتى الآن. عُد بعد اليوم الثاني لترى التوقع.';
  }

  @override
  String get fanlProjectionRowSpent => 'المنفق حتى الآن';

  @override
  String get fanlProjectionRowDays => 'الأيام المنقضية';

  @override
  String fanlProjectionRowDaysValue(String elapsed, String total) {
    return '⁨$elapsed⁩ من ⁨$total⁩';
  }

  @override
  String get fanlProjectionRowEstimate => 'نهاية الشهر بهذه الوتيرة (مقرّب)';

  @override
  String get fanlPayeesTitle => 'أكثر الجهات المدفوع لها';

  @override
  String get fanlPayeesSubtitle => 'أين ذهب المال، حسب وصف كل مصروف';

  @override
  String get fanlNeedsPayees => 'مصروف واحد على الأقل بوصف في هذه الفترة';

  @override
  String fanlPayeeValue(String amount, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count دفعة',
      many: '$count دفعة',
      few: '$count دفعات',
      two: 'دفعتان',
      one: 'دفعة واحدة',
      zero: 'لا دفعات',
    );
    return '⁨$amount⁩، $_temp0';
  }

  @override
  String fanlPayeesSummary(String payee, String amount) {
    return '⁨$payee⁩ هو الأعلى بمبلغ ⁨$amount⁩.';
  }

  @override
  String get fanlPatternTitle => 'الإنفاق حسب يوم الأسبوع';

  @override
  String get fanlPatternSubtitle =>
      'متوسط الإنفاق في كل يوم من الأسبوع حتى اليوم';

  @override
  String fanlPatternSummary(DateTime weekday, String amount) {
    final intl.DateFormat weekdayDateFormat = intl.DateFormat.EEEE(localeName);
    final String weekdayString = weekdayDateFormat.format(weekday);

    return 'يوم $weekdayString له أعلى متوسط إنفاق، ⁨$amount⁩ في اليوم.';
  }

  @override
  String fanlPatternRow(String average, String total, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days يوم',
      many: '$days يومًا',
      few: '$days أيام',
      two: 'يومين',
      one: 'يوم واحد',
      zero: '$days يوم',
    );
    return '⁨$average⁩ في اليوم، و⁨$total⁩ على مدى $_temp0';
  }

  @override
  String get fanlCompareTitle => 'شهر مقابل شهر';

  @override
  String get fanlCompareSubtitle =>
      'الإنفاق في شهر مقابل الشهر السابق، حسب الفئة';

  @override
  String get fanlCompareMonthLabel => 'الشهر المقارن';

  @override
  String get fanlNeedsCompare => 'إنفاق في هذا الشهر أو الشهر السابق';

  @override
  String fanlCompareSummary(String after, String spendAfter, String before,
      String spendBefore, String change) {
    return 'بلغ الإنفاق في ⁨$after⁩ ⁨$spendAfter⁩، مقابل ⁨$spendBefore⁩ في ⁨$before⁩: ⁨$change⁩.';
  }

  @override
  String fanlCompareMore(String amount, String percent) {
    return '⁨$amount⁩ أكثر (⁨$percent⁩)';
  }

  @override
  String fanlCompareLess(String amount, String percent) {
    return '⁨$amount⁩ أقل (⁨$percent⁩)';
  }

  @override
  String fanlCompareMoreNoBase(String amount) {
    return '⁨$amount⁩ أكثر، ولا شيء في الشهر السابق';
  }

  @override
  String get fanlCompareSame => 'بلا تغيير';

  @override
  String fanlCompareRow(String before, String after) {
    return '⁨$before⁩ ثم ⁨$after⁩';
  }

  @override
  String fanlCompareNotOver(String month) {
    return 'لم ينتهِ ⁨$month⁩ بعد، فأيامه أقل من الشهر السابق.';
  }

  @override
  String fanlDrillButton(String category) {
    return 'عرض معاملات ⁨$category⁩';
  }

  @override
  String get fanlExportCsv => 'تصدير CSV';

  @override
  String get fanlExportTitle => 'حفظ الاتجاهات بصيغة CSV';

  @override
  String get wkstTitle => 'أول يوم في الأسبوع';

  @override
  String get wkstBody =>
      'تبدأ أسابيع التقويم وأشهره والخريطة الحرارية للسنة ومخططات أيام الأسبوع من هذا اليوم.';

  @override
  String wkstLanguage(DateTime day) {
    final intl.DateFormat dayDateFormat = intl.DateFormat.EEEE(localeName);
    final String dayString = dayDateFormat.format(day);

    return 'حسب اللغة ($dayString)';
  }

  @override
  String wkstDay(DateTime day) {
    final intl.DateFormat dayDateFormat = intl.DateFormat.EEEE(localeName);
    final String dayString = dayDateFormat.format(day);

    return '$dayString';
  }

  @override
  String get tourWelcomeTitle => 'مرحبًا بك في TaskFlow';

  @override
  String get tourWelcomeBody =>
      'نظرة قصيرة على مكان كل شيء. تستغرق نحو دقيقة، ويمكنك التوقف عند أي خطوة.';

  @override
  String get tourNavTitle => 'لكل شيء مكانه';

  @override
  String get tourNavBodyDesktop =>
      'يضم الشريط الجانبي اليوم والمهام وكل وحدة اخترتها. الوحدات التي أخفيتها في الإعدادات لا تظهر.';

  @override
  String get tourNavBodyAndroid =>
      'يضم الشريط السفلي اليوم والمهام والتقويم والتركيز. يفتح «المزيد» كل ما عدا ذلك.';

  @override
  String get tourCaptureTitle => 'أضف أي شيء بسرعة';

  @override
  String get tourCaptureBodyDesktop =>
      'يفتح «جديد» الالتقاط السريع. اكتب مهمة بتاريخ أو وسم، مثل «اتصل بسام غدًا #البيت». يعمل Ctrl+N من أي مكان.';

  @override
  String get tourCaptureBodyAndroid =>
      'يفتح زر الإضافة الالتقاط السريع. اكتب مهمة بتاريخ أو وسم، مثل «اتصل بسام غدًا #البيت».';

  @override
  String get tourSearchTitle => 'ابحث وانتقل';

  @override
  String get tourSearchBodyDesktop =>
      'يعثر البحث على المهام والملاحظات والشاشات، وينفّذ الأوامر. يفتحه Ctrl+K من أي مكان.';

  @override
  String get tourSearchBodyAndroid =>
      'يعثر البحث على المهام والملاحظات والشاشات، وينفّذ الأوامر.';

  @override
  String get tourFocusTitle => 'ركّز على شيء واحد';

  @override
  String get tourFocusBody =>
      'يشغّل التركيز مؤقتًا للمهمة التي أمامك ويحفظ سجلًا لجلساتك.';

  @override
  String get tourReplayTitle => 'انتهت الجولة';

  @override
  String get tourReplayBody =>
      'يمكنك إعادتها في أي وقت من الإعدادات، المساعدة.';

  @override
  String get tourOfferLabel => 'عرض الجولة الإرشادية';

  @override
  String get tourOfferTitle => 'جديد هنا؟';

  @override
  String get tourOfferBody =>
      'خذ جولة مدتها دقيقة لترى مكان كل شيء. يمكنك التوقف عند أي خطوة.';

  @override
  String get tourOfferStart => 'ابدأ الجولة';

  @override
  String get tourOfferLater => 'ليس الآن';

  @override
  String get tourBubbleLabel => 'جولة إرشادية';

  @override
  String tourStepCount(int current, int total) {
    return 'الخطوة $current من $total';
  }

  @override
  String get tourNotOnScreen => 'هذا الجزء ليس على الشاشة الآن، لذا لا يُبرَز.';

  @override
  String get tourNext => 'التالي';

  @override
  String get tourBack => 'السابق';

  @override
  String get tourDone => 'تم';

  @override
  String get tourSkip => 'تخطي الجولة';

  @override
  String get tourHelpStart => 'ابدأ الجولة الإرشادية';

  @override
  String get tourPaletteCommand => 'ابدأ الجولة الإرشادية';

  @override
  String get updChecking => 'جارٍ البحث عن إصدار أحدث…';

  @override
  String updUpToDate(String version, String build) {
    return 'لديك أحدث إصدار، ⁨$version⁩ (البناء ⁨$build⁩).';
  }

  @override
  String get updOffline =>
      'تعذّر الوصول إلى صفحة الإصدارات. تحقّق من اتصالك وحاول مرة أخرى.';

  @override
  String get updBadData =>
      'ردّت صفحة الإصدارات، لكن ليس ببيانات إصدار يستطيع TaskFlow قراءتها. لم يتغيّر شيء.';

  @override
  String updServerError(int status) {
    return 'ردّت صفحة الإصدارات بخطأ ($status). حاول لاحقًا.';
  }

  @override
  String get updNoVersion =>
      'تعذّرت قراءة الإصدار المثبّت، لذا لم تمكن المقارنة.';

  @override
  String updAvailable(String version) {
    return 'يتوفّر TaskFlow ⁨$version⁩';
  }

  @override
  String updPublished(String date) {
    return 'صدر في ⁨$date⁩';
  }

  @override
  String get updNotesTitle => 'ما الجديد';

  @override
  String get updNoNotes => 'لا توجد ملاحظات لهذا الإصدار.';

  @override
  String get updNoAsset =>
      'لا يحتوي هذا الإصدار على ملف لهذا الجهاز. راجع صفحة الإصدار.';

  @override
  String updSize(String size) {
    return 'حجم التنزيل: ⁨$size⁩';
  }

  @override
  String updChecksum(String hash) {
    return 'SHA-256: ⁨$hash⁩';
  }

  @override
  String get updHowAndroid =>
      'يفتح «احصل على التحديث» الملف في متصفحك. بعد تنزيله افتحه وسيسأل Android قبل التثبيت. قارن SHA-256 أعلاه إن أردت التأكد من أنه الملف الصحيح.';

  @override
  String get updHowDesktop =>
      'يفتح «احصل على التحديث» المثبّت في متصفحك. شغّله بعد تنزيله، وتبقى بياناتك في مكانها. قارن SHA-256 أعلاه إن أردت التأكد من أنه الملف الصحيح.';

  @override
  String get updGet => 'احصل على التحديث';

  @override
  String get updOpenPage => 'افتح صفحة الإصدار';

  @override
  String get updOpenFailed => 'تعذّر فتح المتصفح. لم يُنزَّل أي شيء.';

  @override
  String updLastChecked(String when) {
    return 'آخر فحص: ⁨$when⁩';
  }

  @override
  String get updAutoLabel => 'ابحث عن التحديثات مرة في الأسبوع';

  @override
  String get updPrivacy =>
      'لا يُنزّل الفحص سوى ملف إصدار صغير من صفحة الإصدارات. لا يُرسَل أي شيء عنك أو عن هذا الجهاز أو عن بياناتك. الفحص الأسبوعي متوقّف ما لم تشغّله.';

  @override
  String updToast(String version) {
    return 'يتوفّر TaskFlow ⁨$version⁩.';
  }

  @override
  String get updToastAction => 'عرض';

  @override
  String get updPaletteCommand => 'ابحث عن تحديثات';

  @override
  String get vmodelTitle => 'الإدخال الصوتي';

  @override
  String get vmodelBack => 'العودة إلى الإعدادات';

  @override
  String get vmodelRowTitle => 'الإدخال الصوتي';

  @override
  String get vmodelRowBody =>
      'انطق المهام في الالتقاط السريع، ويُتعرَّف عليها على هذا الجهاز';

  @override
  String get vmodelKeywords => 'صوت كلام ميكروفون إملاء نموذج تنزيل دون اتصال';

  @override
  String get vmodelUnsupportedTitle => 'غير متاح على هذا الجهاز';

  @override
  String get vmodelUnsupportedBody =>
      'في هذا الإصدار، يعمل الإدخال الصوتي على Android فقط. الكتابة تعمل كالمعتاد.';

  @override
  String get vmodelSwitchTitle => 'الإدخال الصوتي';

  @override
  String get vmodelSwitchBody =>
      'متوقف حتى تشغّله. عند تشغيله، يستمع زر «تحدّث» في الالتقاط السريع، وتراجع النص قبل استخدامه.';

  @override
  String get vmodelSwitchLabel => 'استخدام الإدخال الصوتي';

  @override
  String get vmodelSaveFailed => 'تعذّر حفظ هذا التغيير. لم يتغيّر شيء.';

  @override
  String get vmodelNeedsModel =>
      'الإدخال الصوتي مُشغَّل، لكنه يحتاج أولًا إلى نموذج الكلام أدناه.';

  @override
  String get vmodelModelTitle => 'نموذج الكلام';

  @override
  String vmodelModelBody(String size) {
    return 'يُتعرَّف على الكلام على هذا الجهاز بنموذج حجمه ⁨$size⁩. ليس جزءًا من التطبيق: يُنزَّل مرة واحدة عندما تطلب، من Hugging Face (أو من مرآته إن تعذّر الوصول)، ويُفحص قبل استخدامه.';
  }

  @override
  String get vmodelStatusChecking => 'جارٍ التحقق من النموذج…';

  @override
  String get vmodelStatusMissing => 'لم يُنزَّل.';

  @override
  String vmodelStatusDownloading(String received, String total) {
    return 'جارٍ التنزيل: ⁨$received⁩ من ⁨$total⁩';
  }

  @override
  String vmodelStatusInstalled(String size) {
    return 'نُزِّل وفُحص (⁨$size⁩). يعمل الإدخال الصوتي دون اتصال.';
  }

  @override
  String get vmodelFailedOffline =>
      'تعذّر على التنزيل الوصول إلى خادم النموذج. لم يُحفَظ شيء. تحقّق من اتصالك وحاول مرة أخرى.';

  @override
  String get vmodelFailedChecksum =>
      'لم يطابق ملف منزَّل ما كان متوقعًا، لذا حُذف. حاول مرة أخرى.';

  @override
  String get vmodelFailedStorage =>
      'تعذّر تخزين النموذج على هذا الجهاز. وفّر بعض المساحة وحاول مرة أخرى.';

  @override
  String get vmodelFailedCancelled => 'أُلغي التنزيل. لم يُحفَظ شيء.';

  @override
  String get vmodelProgressLabel => 'تقدّم التنزيل';

  @override
  String vmodelDownload(String size) {
    return 'تنزيل النموذج (⁨$size⁩)';
  }

  @override
  String get vmodelCancel => 'إلغاء التنزيل';

  @override
  String get vmodelDelete => 'حذف النموذج';

  @override
  String get vmodelConsentTitle => 'تنزيل نموذج الكلام؟';

  @override
  String get vmodelConsentConfirm => 'تنزيل';

  @override
  String get vmodelConsentCancel => 'ليس الآن';

  @override
  String get vmodelDeleteTitle => 'حذف نموذج الكلام؟';

  @override
  String get vmodelDeleteBody =>
      'يتوقف الإدخال الصوتي حتى تُنزّل النموذج مجددًا. لا تتأثر مهامك.';

  @override
  String get vmodelDeleteConfirm => 'حذف';

  @override
  String get vmodelPrivacyTitle => 'ماذا يحدث لصوتك';

  @override
  String get vmodelPrivacyBody =>
      'يتحوّل الصوت إلى نص على هذا الجهاز ثم يُتجاهل. لا يُحفَظ ولا يُرسَل إلى أي مكان، ولا يُسجَّل شيء في الخلفية أبدًا. لا يُحتفظ إلا بالكلمات التي تقبلها، نصًّا لمهمة.';

  @override
  String get vmodelPanelOff =>
      'الإدخال الصوتي متوقف. شغّله من الإعدادات، الإدخال الصوتي. الكتابة تعمل كالمعتاد.';

  @override
  String get vmodelPanelNoModel =>
      'يحتاج الإدخال الصوتي إلى نموذج الكلام، ولم يُنزَّل بعد. الكتابة تعمل كالمعتاد.';

  @override
  String get vmodelPanelOpenSettings => 'فتح إعدادات الصوت';

  @override
  String get vmodelPaletteCommand => 'إعدادات الإدخال الصوتي';

  @override
  String get vmodelLanguageTitle => 'اللغة التي تتحدث بها';

  @override
  String get vmodelLanguageBody =>
      'لكل لغة نموذج كلام خاص بها، يُنزَّل بشكل منفصل عندما تطلب ذلك.';

  @override
  String vmodelLanguageAuto(String language) {
    return 'مثل التطبيق: ⁨$language⁩';
  }

  @override
  String vmodelLanguageAutoFallback(String language) {
    return 'مثل التطبيق: لا يوجد نموذج كلام لـ ⁨$language⁩، لذا تُستخدم الإنجليزية';
  }

  @override
  String vmodelLanguageNone(String language) {
    return 'لا يوجد نموذج كلام لـ ⁨$language⁩: لم ينشر sherpa-onnx، المحرك غير المتصل الذي يستخدمه TaskFlow، نموذجاً متدفقاً لها بعد. اختر لغة أخرى للتحدث، أو اكتب.';
  }

  @override
  String get vmodelLanguageLocked =>
      'أكمل التنزيل أو ألغه قبل اختيار لغة أخرى.';

  @override
  String vmodelUnderstandsOne(String language) {
    return 'يفهم هذا النموذج ⁨$language⁩.';
  }

  @override
  String get vmodelUnderstandsMulti =>
      'يفهم هذا النموذج العربية والصينية والإنجليزية والإندونيسية واليابانية والروسية والتايلاندية والفيتنامية. حجمه كبير لأنه يضمها كلها.';

  @override
  String vmodelConsentFor(
      String language, String size, String host, String mirror) {
    return 'سينزّل TaskFlow نموذج الكلام لـ ⁨$language⁩، بحجم ⁨$size⁩، من ⁨$host⁩ (أو من ⁨$mirror⁩ إذا تعذّر الوصول إليه). استخدم Wi-Fi إذا كانت بياناتك محدودة. بعد ذلك يُتعرَّف على الكلام على هذا الجهاز: لا يغادره الصوت أبداً ولا يُحفظ. لا يُطلب الميكروفون إلا عند الضغط على تحدّث.';
  }

  @override
  String get appblockLimitsTitle => 'ما يستطيعه حظر التطبيقات وما لا يستطيعه';

  @override
  String get appblockLimitsDoes =>
      'أثناء جلسة التركيز، يتحقق TaskFlow تقريبًا كل ثانية من التطبيق المفتوح. إن كان في قائمتك، يغطيه إشعار بزر للعودة إلى TaskFlow.';

  @override
  String get appblockLimitsDelay =>
      'قد يظهر التطبيق المحظور لحظة قبل ظهور الإشعار.';

  @override
  String get appblockLimitsProcess =>
      'يعمل ما دام TaskFlow قيد التشغيل، وهو ما يحافظ عليه مؤقت التركيز. إن أغلق Android تطبيق TaskFlow يتوقف الحظر.';

  @override
  String get appblockLimitsSites => 'لا تُحظَر المواقع في أي متصفح.';

  @override
  String get appblockLimitsEscape =>
      'إنه تنبيه لا قفل: يمكنك دائمًا إنهاء الجلسة، أو استخدام استثناء، أو سحب الأذونات من إعدادات النظام.';

  @override
  String get appblockChoose => 'اختيار التطبيقات';

  @override
  String get appblockPickerTitle => 'اختر التطبيقات المراد حظرها';

  @override
  String get appblockPickerBody =>
      'تُحظر التطبيقات التي تشغّلها أثناء جلسات التركيز، وخلال جدول الحظر إن ضبطته، ما دام الحظر مشغّلاً.';

  @override
  String get appblockPickerSearch => 'البحث في التطبيقات';

  @override
  String get appblockPickerClear => 'مسح البحث';

  @override
  String get appblockPickerLoading => 'جارٍ تحميل التطبيقات';

  @override
  String get appblockPickerFailed =>
      'تعذّر سرد التطبيقات على هذا الجهاز. لا يزال بإمكانك كتابة اسم حزمة في القائمة.';

  @override
  String get appblockPickerNoMatch => 'لا يوجد تطبيق يطابق هذا البحث.';

  @override
  String appblockPickerRow(String label, String package) {
    return '⁨$label⁩ (⁨$package⁩)';
  }

  @override
  String get appblockPickerDone => 'تم';

  @override
  String get appblockScreenTitle => 'محظور الآن';

  @override
  String get appblockScreenBody =>
      'هذا التطبيق في قائمة الحظر لديك الآن. عد إلى TaskFlow، أو افتحه من هناك باستثناء مؤقت.';

  @override
  String get appblockScreenBack => 'العودة إلى TaskFlow';

  @override
  String get appblockScheduleTitle => 'الحظر حسب جدول';

  @override
  String get appblockScheduleBody =>
      'احظر أيضاً التطبيقات الموجودة في قائمتك في هذه الأيام والساعات، دون جلسة تركيز. يجب تشغيل الحظر في الأعلى.';

  @override
  String get appblockScheduleToggle => 'استخدام الجدول';

  @override
  String get appblockScheduleDays => 'الأيام';

  @override
  String get appblockScheduleFrom => 'من';

  @override
  String get appblockScheduleUntil => 'حتى';

  @override
  String get appblockScheduleOvernight =>
      'وقت النهاية قبل وقت البداية، لذا تمتد كل فترة بعد منتصف الليل إلى اليوم التالي.';

  @override
  String get appblockScheduleNoDays => 'اختر يوماً واحداً على الأقل.';

  @override
  String get appblockScheduleSame =>
      'وقت البداية والنهاية متماثلان، لذا لا يحظر الجدول شيئاً.';

  @override
  String appblockScheduleNow(DateTime time) {
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return 'الجدول يعمل الآن حتى $timeString.';
  }

  @override
  String appblockScheduleNext(String when) {
    return 'الحظر المجدول التالي: ⁨$when⁩.';
  }

  @override
  String get appblockScheduleLimit =>
      'يعمل الحظر المجدول فقط أثناء تشغيل TaskFlow. خارج جلسة التركيز لا شيء يبقيه يعمل، لذا قد يغلقه Android، وعندها لا يُحظر شيء حتى تفتح TaskFlow مرة أخرى.';

  @override
  String get appblockScheduleLocked => 'يقفل الوضع الصارم الجدول أثناء الحظر.';
}
