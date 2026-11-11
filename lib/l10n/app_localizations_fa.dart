// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Persian (`fa`).
class AppLocalizationsFa extends AppLocalizations {
  AppLocalizationsFa([String locale = 'fa']) : super(locale);

  @override
  String get navHome => 'خانه';

  @override
  String get navFolders => 'پوشه‌ها';

  @override
  String get navDevices => 'دستگاه‌ها';

  @override
  String get navSettings => 'تنظیمات';

  @override
  String get commonCancel => 'لغو';

  @override
  String get commonClose => 'بستن';

  @override
  String get commonNoDetailReported => 'هیچ جزئیاتی گزارش نشد.';

  @override
  String commonOperationFailed(String operation) {
    return '$operation شکست خورد';
  }

  @override
  String get statusConnectingToEngine => 'در حال اتصال به موتور…';

  @override
  String get statusStarting => 'در حال راه‌اندازی…';

  @override
  String get statusEngineDisabled => 'موتور غیرفعال است';

  @override
  String get statusEngineNeedsAttention => 'موتور نیاز به توجه دارد';

  @override
  String get statusReadingEngineState => 'در حال خواندن وضعیت موتور…';

  @override
  String get statusIndexingFolders => 'نمایه‌سازی پوشه‌ها';

  @override
  String get statusSyncing => 'در حال همگام‌سازی';

  @override
  String get statusWaitingForChanges => 'در انتظار تغییرات';

  @override
  String get statusWaitingToConnect => 'در انتظار اتصال';

  @override
  String get statusNoFoldersYet => 'هنوز پوشه‌ای نیست';

  @override
  String get statusUpToDate => 'به‌روز';

  @override
  String get devicePauseAllTitle => 'توقف موقت همهٔ دستگاه‌ها؟';

  @override
  String get deviceResumeAllTitle => 'از سرگیری همهٔ دستگاه‌ها؟';

  @override
  String get devicePauseAllMessage =>
      'همهٔ انتقال‌ها با هر دستگاه شناخته‌شده تا زمان از سرگیری متوقف می‌شود. دادهٔ پوشه‌ها روی دیسک دست‌نخورده می‌ماند.';

  @override
  String get deviceResumeAllMessage =>
      'همگام‌سازی با همهٔ دستگاه‌های متوقف‌شده از سر گرفته می‌شود.';

  @override
  String get devicePauseAllConfirm => 'توقف موقت همه';

  @override
  String get deviceResumeAllConfirm => 'از سرگیری همه';

  @override
  String get devicePausingOperation => 'توقف موقت دستگاه‌ها';

  @override
  String get deviceResumingOperation => 'از سرگیری دستگاه‌ها';

  @override
  String get deviceAllPaused => 'همهٔ دستگاه‌ها به‌طور موقت متوقف شدند.';

  @override
  String get deviceAllResumed => 'همهٔ دستگاه‌ها از سر گرفته شدند.';

  @override
  String get deviceManageDisabledHint =>
      'پیش از مدیریت دستگاه‌ها، موتور را راه‌اندازی کنید (برگهٔ وضعیت) و منتظر برقراری اتصال REST بمانید.';

  @override
  String deviceRemoveTitle(String name) {
    return 'حذف دستگاه «$name»؟';
  }

  @override
  String get deviceRemoveMessage =>
      'این دستگاه فقط از Syncthing روی همین دستگاه حذف می‌شود: پوشه‌هایی که با آن به اشتراک گذاشته شده‌اند دیگر با آن همگام نمی‌شوند. فایل‌ها روی هیچ‌کدام از دو دستگاه حذف نمی‌شوند و دستگاه مقابل، همگام‌سازی با همتاهای دیگرش را ادامه می‌دهد.';

  @override
  String get deviceRemoveAction => 'حذف دستگاه';

  @override
  String get deviceRemovingOperation => 'حذف دستگاه';

  @override
  String get deviceIgnorePairingTitle => 'نادیده‌گرفتن درخواست جفت‌سازی؟';

  @override
  String deviceIgnorePairingMessage(String name) {
    return 'درخواست «$name» را نادیده می‌گیرد. دستگاه می‌تواند بعداً دوباره تلاش کند؛ نادیده‌گرفتن به آن اطلاع نمی‌دهد.';
  }

  @override
  String get deviceIgnoreAction => 'نادیده گرفتن';

  @override
  String get deviceIgnoringOperation => 'نادیده‌گرفتن درخواست';

  @override
  String get deviceUpdatingOperation => 'به‌روزرسانی دستگاه';

  @override
  String get deviceScreenTitle => 'دستگاه‌ها';

  @override
  String get deviceActionsTooltip => 'عملیات دستگاه';

  @override
  String get devicePauseAllMenu => 'توقف موقت همهٔ دستگاه‌ها';

  @override
  String get deviceResumeAllMenu => 'از سرگیری همهٔ دستگاه‌ها';

  @override
  String get deviceAddAction => 'افزودن دستگاه';

  @override
  String get deviceLoadErrorTitle => 'خواندن دستگاه‌ها ممکن نشد';

  @override
  String get deviceThisDeviceSection => 'این دستگاه';

  @override
  String get deviceIncomingRequestsSection => 'درخواست‌های جفت‌سازی ورودی';

  @override
  String get deviceKnownDevicesSection => 'دستگاه‌های شناخته‌شده';

  @override
  String get deviceEmptyState =>
      'هنوز دستگاه دیگری وجود ندارد. برای جفت‌سازی، دستگاهی را با شناسه‌اش اضافه کنید، یا پس از به اشتراک گذاشتن این شناسهٔ دستگاه، منتظر یک درخواست ورودی بمانید.';

  @override
  String get deviceLocalCardTitle => 'Syncthing Flow روی این گوشی';

  @override
  String get deviceIdCopied => 'شناسهٔ دستگاه کپی شد.';

  @override
  String get deviceCopyAction => 'کپی';

  @override
  String get deviceHideQr => 'پنهان کردن QR';

  @override
  String get deviceShowQr => 'نمایش QR';

  @override
  String deviceShareText(String deviceId) {
    return 'شناسهٔ دستگاه Syncthing من: $deviceId';
  }

  @override
  String get deviceSharingOperation => 'اشتراک‌گذاری شناسهٔ دستگاه';

  @override
  String get deviceShareAction => 'اشتراک‌گذاری';

  @override
  String get deviceQrHint =>
      'بگذارید دستگاه مقابل این را اسکن کند (یا شناسه‌تان را به اشتراک بگذارید).';

  @override
  String deviceQrFailed(String error) {
    return 'QR شکست خورد: $error';
  }

  @override
  String deviceFromAddress(String address) {
    return 'از $address';
  }

  @override
  String get devicePairAcceptAction => 'پذیرفتن';

  @override
  String get deviceStatusPaused => 'متوقف';

  @override
  String get deviceStatusConnected => 'متصل';

  @override
  String get deviceStatusDisconnected => 'قطع شده';

  @override
  String deviceViaAddress(String address) {
    return 'از طریق $address';
  }

  @override
  String get deviceIntroducerTag => 'معرف';

  @override
  String get deviceResumeTooltip => 'از سرگیری دستگاه';

  @override
  String get devicePauseTooltip => 'توقف موقت دستگاه';

  @override
  String get deviceFormEditTitle => 'ویرایش دستگاه';

  @override
  String deviceFormAcceptingPairing(String name) {
    return 'در حال پذیرش درخواست جفت‌سازی از «$name».';
  }

  @override
  String get deviceFormFieldId => 'شناسهٔ دستگاه';

  @override
  String get deviceFormFieldIdHelper => '56 نویسه، مثلاً ABCDEFG-7…';

  @override
  String get deviceIdRequired => 'شناسهٔ دستگاه الزامی است.';

  @override
  String get deviceScanQrTooltip => 'اسکن یک کد QR';

  @override
  String get deviceFormFieldName => 'نام';

  @override
  String get deviceFormFieldNameHint => 'مثلاً لپ‌تاپ';

  @override
  String get deviceFormFieldAddresses => 'نشانی‌ها';

  @override
  String get deviceFormFieldAddressesHelper =>
      'با ویرگول جدا می‌شوند. مقدار «dynamic» به‌طور خودکار کشف می‌شود.';

  @override
  String get deviceFormFieldCompression => 'فشرده‌سازی';

  @override
  String get deviceCompressionMetadataOnly => 'فقط فراداده';

  @override
  String get deviceCompressionAll => 'همهٔ داده‌ها';

  @override
  String get deviceCompressionOff => 'خاموش';

  @override
  String get deviceIntroducerTitle => 'معرف';

  @override
  String get deviceIntroducerSubtitle =>
      'این دستگاه می‌تواند ما را به دستگاه‌های دیگری که می‌شناسد معرفی کند.';

  @override
  String get deviceAutoAcceptTitle => 'پذیرش همیشگی پوشه‌ها';

  @override
  String get deviceAutoAcceptSubtitle =>
      'پوشه‌هایی که این دستگاه به اشتراک می‌گذارد به‌طور خودکار و بدون پرسش پذیرفته می‌شوند (گزینهٔ autoAcceptFolders موتور).';

  @override
  String get deviceAllowedNetworksLabel => 'شبکه‌های مجاز';

  @override
  String get deviceAllowedNetworksHelper =>
      'فهرست CIDR جداشده با ویرگول، مثلاً 192.168.0.0/16. خالی = اتصال از هر شبکه‌ای (گزینهٔ allowedNetworks موتور).';

  @override
  String get deviceUntrustedTitle => 'دستگاه نامورد اعتماد';

  @override
  String get deviceUntrustedSubtitle =>
      'این دستگاه را نامورد اعتماد علامت بزن — معرفی‌ها و پیشنهاد پوشه‌های آن نیازمند تأیید صریح است (گزینهٔ untrusted موتور).';

  @override
  String get deviceFormSaveChanges => 'ذخیرهٔ تغییرات';

  @override
  String get deviceSavingOperation => 'ذخیرهٔ دستگاه';

  @override
  String get deviceAddingOperation => 'افزودن دستگاه';

  @override
  String get detailResumingFolderOperation => 'از سرگیری پوشه';

  @override
  String get detailPausingFolderOperation => 'توقف موقت پوشه';

  @override
  String detailRemoveFolderTitle(String name) {
    return 'حذف پوشهٔ «$name»؟';
  }

  @override
  String detailRemoveFolderMessage(String path) {
    return 'این پوشه فقط از Syncthing روی همین دستگاه حذف می‌شود: این دستگاه اشتراک‌گذاری و همگام‌سازی آن را متوقف می‌کند و دستگاه‌های دیگر نسخه‌های خود را نگه می‌دارند. فایل‌های موجود در «$path» حذف نمی‌شوند.';
  }

  @override
  String get detailRemoveFolderAction => 'حذف پوشه';

  @override
  String get detailRemovingFolderOperation => 'حذف پوشه';

  @override
  String get detailFolderRemovedTitle => 'پوشه حذف شد';

  @override
  String get detailFolderRemovedMessage =>
      'این پوشه دیگر بخشی از پیکربندی نیست.';

  @override
  String get detailResumeFolderTooltip => 'از سرگیری پوشه';

  @override
  String get detailPauseFolderTooltip => 'توقف موقت پوشه';

  @override
  String get detailEditFolderTooltip => 'ویرایش پوشه';

  @override
  String get detailEngineInactiveTitle => 'موتور فعال نیست';

  @override
  String get detailEngineInactiveMessage =>
      'برای مرور این پوشه، بررسی تعارض‌ها و اجرای عملیات همگام‌سازی، موتور را از برگهٔ وضعیت راه‌اندازی کنید.';

  @override
  String get detailFilesReportedLabel =>
      'فایل‌های گزارش‌شدهٔ موتور برای این پوشه:';

  @override
  String get detailTypeSendOnly => 'فقط ارسال';

  @override
  String get detailTypeReceiveOnly => 'فقط دریافت';

  @override
  String get detailTypeSendReceive => 'ارسال و دریافت';

  @override
  String get detailPausedTag => 'متوقف';

  @override
  String get detailNotSharedTag => 'به اشتراک گذاشته نشده';

  @override
  String detailSharedWithCount(int count) {
    return 'به اشتراک گذاشته‌شده با $count دستگاه';
  }

  @override
  String detailSyncStateLabel(String state) {
    return 'وضعیت همگام‌سازی: $state';
  }

  @override
  String get detailStateNotRead => 'هنوز خوانده نشده';

  @override
  String get detailPausedChip => 'متوقف';

  @override
  String detailFilesCount(String inSync, String total) {
    return '$inSync / $total فایل';
  }

  @override
  String get detailWaitingForRead => 'در انتظار خواندن بعدی داشبورد…';

  @override
  String detailSyncProgressSemantics(int percent) {
    return 'پیشرفت همگام‌سازی پوشه $percent درصد';
  }

  @override
  String detailProgressInSync(String done, String total) {
    return '$done از $total با مجموعهٔ سراسری همگام است';
  }

  @override
  String detailProgressRemaining(String bytes) {
    return '؛ $bytes باقی‌مانده';
  }

  @override
  String detailPullErrors(int count) {
    return '$count فایل در اعمال تغییرات شکست خورد — بخش «خطاهای پوشه» را ببینید.';
  }

  @override
  String detailReceiveOnlyNote(int count, String bytes) {
    return 'این پوشهٔ فقط دریافت $count فایل تغییر‌یافتهٔ محلی دارد ($bytes). بازگردانی آن‌ها را کنار می‌گذارد.';
  }

  @override
  String get detailSendOnlyNote =>
      'فقط ارسال: این دستگاه هرگز تغییرات از راه دور را اعمال نمی‌کند. برای انتشار تغییرات محلی به همتاها از «بازنویسی» استفاده کنید.';

  @override
  String get detailRescanAction => 'اسکن دوباره';

  @override
  String get detailIgnorePatternsButton => 'الگوهای نادیده‌گرفتن';

  @override
  String get detailFolderErrorsTitle => 'خطاهای پوشه';

  @override
  String get detailOverrideAction => 'بازنویسی';

  @override
  String get detailOverrideDialogTitle => 'بازنویسی این پوشه؟';

  @override
  String get detailOverrideDialogMessage =>
      'این پوشه فقط ارسال است. «بازنویسی» وضعیت محلی فعلی همین دستگاه را به‌عنوان وضعیت سراسری منتشر می‌کند: همتاها این فایل‌ها و نسخه‌ها را می‌پذیرند و تغییرات از راه دوری که هرگز بازنویسی نشده بودند جایگزین می‌شوند. موتور پس از تأیید شما، بازنویسی را انجام می‌دهد.';

  @override
  String get detailRevertAction => 'بازگردانی';

  @override
  String get detailRevertDialogTitle => 'بازگردانی این پوشه؟';

  @override
  String detailRevertDialogMessage(int count) {
    return 'این پوشهٔ فقط دریافت $count فایل تغییر‌یافتهٔ محلی دارد. بازگردانی، تغییرات محلی را کنار می‌گذارد و وضعیت سراسری را برمی‌گرداند — محتوای محلی ویرایش‌شده‌ای که هیچ‌جا همگام نشده بود از دست می‌رود. موتور پس از تأیید شما، بازگردانی را انجام می‌دهد.';
  }

  @override
  String get detailRescanAccepted =>
      'اسکن دوباره توسط موتور پذیرفته شد — نمایه همگام با پیشرفت اسکن به‌روز می‌شود.';

  @override
  String get detailOverrideRequested =>
      'بازنویسی درخواست شد — موتور در حال انتشار وضعیت محلی است؛ شمارنده‌های داشبورد با پایان آن به‌روز می‌شوند.';

  @override
  String get detailRevertCompleted =>
      'بازگردانی کامل شد — پوشه دیگر هیچ تغییر محلی‌ای گزارش نمی‌کند.';

  @override
  String get detailNoFileErrors =>
      'موتور هیچ خطای فایلی برای این پوشه گزارش نمی‌کند. (خطاها وقتی فایل مربوطه با موفقیت همگام شود نیز پاک می‌شوند.)';

  @override
  String get detailReadFailed => 'خواندن شکست خورد.';

  @override
  String get detailBreadcrumbRoot => 'ریشه';

  @override
  String detailConflictsBanner(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count نسخهٔ تعارض در این پوشه',
      one: '$count نسخهٔ تعارض در این پوشه',
    );
    return '$_temp0';
  }

  @override
  String get detailConflictsSubtitle =>
      'نسخه‌های تعارض زمانی پدید می‌آیند که یک فایل واحد روی دو دستگاه تغییر کند. هر دو نسخه نگه داشته می‌شوند — به‌صورت دستی ادغامشان کنید، سپس نسخه‌های اضافی را حذف کنید.';

  @override
  String get detailOnlyConflictsChip => 'فقط تعارض‌ها';

  @override
  String get detailOpeningRoot => 'در حال باز کردن ریشهٔ پوشه…';

  @override
  String get detailListingErrorFallback => 'فهرست قابل خواندن نبود.';

  @override
  String get detailRetryAction => 'تلاش دوباره';

  @override
  String get detailNoConflictsInListing =>
      'در فهرست فعلی هیچ نسخهٔ تعارضی نیست.';

  @override
  String get detailEngineNoEntries =>
      'موتور هنوز هیچ مدخلی برای این پوشه گزارش نمی‌کند. نمایهٔ سراسری ممکن است چند ثانیه‌ای طول بکشد تا تغییرات اخیر را در بر بگیرد — یا اینکه این پوشه واقعاً خالی است.';

  @override
  String get detailRefreshAction => 'تازه‌سازی';

  @override
  String get detailEntryFolderSemantics => 'پوشه';

  @override
  String get detailEntryFileSemantics => 'فایل';

  @override
  String get detailSymlinkTag => 'پیوند نمادین (همگام نشده)';

  @override
  String get detailSymlinkOperation => 'مدخل پیوند نمادین';

  @override
  String get detailSymlinkMessage =>
      'پیوندهای نمادین توسط Syncthing همگام‌سازی نمی‌شوند — فقط خود پیوند است که (به‌صورت اختیاری) ثبت می‌شود. هیچ محتوای فایلی برای بررسی وجود ندارد.';

  @override
  String detailModifiedAt(String time) {
    return 'آخرین تغییر $time';
  }

  @override
  String get detailConflictCopyNote =>
      'این یک نسخهٔ تعارض است: همان فایل روی دو دستگاه، پیش از آنکه فرصت همگام‌سازی پیدا کنند، تغییر کرده بود. نسخه‌ای را که نیاز دارید نگه دارید و دیگری را حذف کنید — هر دو فایل‌های عادی در پوشه‌اند.';

  @override
  String get detailGlobalVersionLabel => 'نسخهٔ سراسری';

  @override
  String get detailLocalVersionLabel => 'نسخهٔ محلی';

  @override
  String get detailSyncStateRowLabel => 'وضعیت همگام‌سازی';

  @override
  String get detailSyncStateInSync => 'نسخهٔ محلی با نسخهٔ سراسری مطابقت دارد';

  @override
  String get detailSyncStateDiffers => 'نسخهٔ محلی با نسخهٔ سراسری متفاوت است';

  @override
  String get detailSyncStateNotGlobal =>
      'جزو مجموعهٔ سراسری نیست (یا حذف شده است)';

  @override
  String get detailAvailableFromLabel => 'در دسترس از';

  @override
  String get detailNoAvailability =>
      'هیچ دستگاه دیگری فعلاً نمی‌تواند این فایل را ارائه دهد';

  @override
  String get detailVersionDeleted => 'حذف‌شده';

  @override
  String get detailVersionIgnored => 'نادیده‌گرفته‌شده';

  @override
  String get detailVersionInvalid => 'نامعتبر';

  @override
  String detailVersionInfo(String size, String time) {
    return '$size، آخرین تغییر $time';
  }

  @override
  String detailVersionModifiedBy(String by) {
    return '، توسط $by';
  }

  @override
  String get detailUnknownTime => 'زمان نامعلوم';

  @override
  String get fvisReadError => 'خطای خواندن';

  @override
  String get fvisPaused => 'متوقف';

  @override
  String get fvisNoData => 'بدون داده';

  @override
  String get fvisInvalid => 'نامعتبر';

  @override
  String get fvisError => 'خطا';

  @override
  String get fvisUpToDate => 'به‌روز';

  @override
  String get fvisSyncing => 'در حال همگام‌سازی';

  @override
  String get fvisScanning => 'در حال اسکن';

  @override
  String get folderStartEngineHint =>
      'پیش از مدیریت پوشه‌ها، موتور را راه‌اندازی کنید (برگهٔ وضعیت) و منتظر برقراری اتصال REST بمانید.';

  @override
  String get folderOpGrantStorageAccess => 'اعطای دسترسی به حافظه';

  @override
  String get folderAllFilesAccessHint =>
      'در صفحهٔ سیستم، «دسترسی به همهٔ فایل‌ها» را برای Syncthing Flow فعال کنید، سپس برگردید و دوباره پوشه را انتخاب کنید.';

  @override
  String get folderStorageDialogTitle => 'دسترسی به حافظه لازم است';

  @override
  String get folderStorageDialogMessage =>
      'موتور همگام‌سازی برای پوشه‌ای که انتخاب می‌کنید به دسترسی خواندن/نوشتن نیاز دارد. Android برای Syncthing Flow «دسترسی به همهٔ فایل‌ها» را الزامی می‌داند. اکنون اعطایش می‌کنید؟';

  @override
  String get folderOpenSettings => 'باز کردن تنظیمات';

  @override
  String folderRemoveConfirmTitle(String label) {
    return 'حذف پوشهٔ «$label»؟';
  }

  @override
  String folderRemoveConfirmMessage(String path) {
    return 'این پوشه فقط از Syncthing روی همین دستگاه حذف می‌شود: این دستگاه اشتراک‌گذاری و همگام‌سازی آن را متوقف می‌کند و دستگاه‌های دیگر نسخه‌های خود را نگه می‌دارند. فایل‌های موجود در «$path» حذف نمی‌شوند.';
  }

  @override
  String get folderConfirmRemove => 'حذف پوشه';

  @override
  String get folderOpRemove => 'حذف پوشه';

  @override
  String get folderOpUpdate => 'به‌روزرسانی پوشه';

  @override
  String get folderIgnoreOfferTitle => 'نادیده‌گرفتن پیشنهاد پوشه؟';

  @override
  String folderIgnoreOfferMessage(String label) {
    return 'پوشهٔ «$label» به‌اشتراک‌گذاشته‌شده توسط این دستگاه نادیده گرفته می‌شود. به دستگاه پیشنهاددهنده اطلاع داده می‌شود و دیگر آن را پیشنهاد نمی‌دهد؛ با این حال بعداً همچنان می‌توانید یک پیشنهاد جدید را بپذیرید.';
  }

  @override
  String get folderIgnore => 'نادیده گرفتن';

  @override
  String get folderOpIgnoreOffer => 'نادیده‌گرفتن پیشنهاد';

  @override
  String get folderTitle => 'پوشه‌ها';

  @override
  String get folderAddButton => 'افزودن پوشه';

  @override
  String get folderLoadErrorTitle => 'خواندن پوشه‌ها ممکن نشد';

  @override
  String get folderEmptyHintManage =>
      'برای شروع همگام‌سازی یک پوشه اضافه کنید. محل آن را با انتخابگر سیستم مشخص خواهید کرد.';

  @override
  String get folderEmptyHintStartEngine =>
      'موتور هنوز پوشه‌ها را مدیریت نمی‌کند — ابتدا آن را راه‌اندازی کنید.';

  @override
  String get folderOffersHeader => 'پیشنهادهای ورودی پوشه';

  @override
  String get folderSyncingHeader => 'پوشه‌های در حال همگام‌سازی';

  @override
  String get folderNoneConfigured => 'هنوز هیچ پوشه‌ای پیکربندی نشده است.';

  @override
  String get folderEmptyTitle => 'هنوز پوشه‌ای نیست';

  @override
  String folderOfferCardTitle(String id, String title) {
    return '«$title» (شناسه: $id)';
  }

  @override
  String folderOfferedBy(String device) {
    return 'پیشنهادشده توسط $device…';
  }

  @override
  String get folderAccept => 'پذیرفتن';

  @override
  String get folderTypeSendOnly => 'فقط ارسال';

  @override
  String get folderTypeReceiveOnly => 'فقط دریافت';

  @override
  String get folderTypeSendReceive => 'ارسال و دریافت';

  @override
  String folderPullErrorsBadge(int count) {
    return '$count خطا';
  }

  @override
  String folderBytesOf(String done, String total) {
    return '$done از $total';
  }

  @override
  String folderFilesCount(int count, String done, String total) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'فایل',
      one: 'فایل',
    );
    return '$done / $total $_temp0';
  }

  @override
  String get folderPausedLabel => 'متوقف';

  @override
  String get folderNotShared => 'به اشتراک گذاشته نشده';

  @override
  String folderSharedWith(String devices) {
    return 'به اشتراک گذاشته‌شده با $devices';
  }

  @override
  String get folderTooltipEdit => 'ویرایش پوشه';

  @override
  String get folderTooltipResume => 'از سرگیری پوشه';

  @override
  String get folderTooltipPause => 'توقف موقت پوشه';

  @override
  String get folderTooltipRemove => 'حذف پوشه';

  @override
  String get folderFormEditTitle => 'ویرایش پوشه';

  @override
  String get folderFormAddTitle => 'افزودن پوشه';

  @override
  String folderAcceptOfferNote(String device, String name) {
    return 'در حال پذیرش پیشنهاد پوشهٔ «$name» از $device… — شناسهٔ پوشه را پیشنهاد تعیین می‌کند.';
  }

  @override
  String get folderFieldLabel => 'برچسب';

  @override
  String get folderFieldLabelHint => 'مثلاً عکس‌ها';

  @override
  String get folderFieldId => 'شناسهٔ پوشه';

  @override
  String get folderFieldIdHelperFixed => 'برای پوشه‌های موجود ثابت است';

  @override
  String get folderFieldIdHelperUnique => 'یکتا؛ حروف کوچک/رقم/خط تیره';

  @override
  String get folderIdRegenerate => 'تولید شناسهٔ تصادفی جدید برای پوشه';

  @override
  String get folderFieldLocationFixed => 'محل (ثابت)';

  @override
  String get folderFieldLocationFixedHelper =>
      'مسیر یک پوشهٔ موجود اینجا قابل تغییر نیست.';

  @override
  String get folderFieldLocation => 'محل روی این دستگاه';

  @override
  String get folderFieldLocationHelper =>
      'محل را با دکمه انتخاب کنید یا یک مسیر مطلق وارد کنید.';

  @override
  String folderAppStorageHelper(String dir) {
    return 'حافظهٔ برنامه (بدون نیاز به مجوز): $dir';
  }

  @override
  String get folderPickButton => 'انتخاب محل…';

  @override
  String get folderUseAppStorageButton => 'استفاده از حافظهٔ برنامه';

  @override
  String get folderSegmentSendReceive => 'ارسال و دریافت';

  @override
  String get folderSegmentSendOnly => 'فقط ارسال';

  @override
  String get folderSegmentReceiveOnly => 'فقط دریافت';

  @override
  String get folderWatchTitle => 'پایش تغییرات';

  @override
  String get folderWatchSubtitle =>
      'همگام‌سازی تقریباً بی‌درنگ از طریق پایش سیستم فایل';

  @override
  String get folderShareHeader => 'اشتراک‌گذاری با دستگاه‌ها';

  @override
  String get folderNoDevicesHint =>
      'هنوز هیچ دستگاه دیگری پیکربندی نشده است. برای همگام‌سازی این پوشه با آن، در برگهٔ دستگاه‌ها یکی اضافه کنید.';

  @override
  String get folderFormSave => 'ذخیرهٔ تغییرات';

  @override
  String get folderFormCreate => 'ساختن پوشه';

  @override
  String get folderErrorIdRequired => 'شناسهٔ پوشه الزامی است.';

  @override
  String get folderErrorPickLocation => 'برای پوشه یک محل انتخاب کنید.';

  @override
  String folderErrorIdInUse(String id) {
    return 'شناسهٔ پوشهٔ «$id» هم‌اکنون در حال استفاده است.';
  }

  @override
  String get folderOpSaveFolder => 'ذخیرهٔ پوشه';

  @override
  String get folderOpCreateFolder => 'ساختن پوشه';

  @override
  String get ignoreTitle => 'الگوهای نادیده‌گرفتن';

  @override
  String get ignoreSaveTooltip => 'ذخیرهٔ الگوها';

  @override
  String get ignoreIntro =>
      'هر الگو در یک خط؛ در .stignore پوشه ذخیره می‌شوند. الگوها بین دستگاه‌ها مشترک‌اند. مثال‌ها:';

  @override
  String ignoreAppendTooltip(String pattern) {
    return 'افزودن $pattern به الگوها';
  }

  @override
  String get ignoreReadFailed => 'خواندن شکست خورد.';

  @override
  String get ignoreRetry => 'تلاش دوباره';

  @override
  String get ignoreEmptyHint =>
      'هنوز .stignore وجود ندارد — برای ساختن آن الگو وارد کنید';

  @override
  String get ignorePatternsLabel => 'الگوها (هر خط یکی)';

  @override
  String get ignoreSave => 'ذخیره';

  @override
  String ignoreExpandedToggle(int count) {
    return 'گسترش‌یافته توسط موتور ($count الگو)';
  }

  @override
  String ignoreEngineError(String error) {
    return 'خطای الگو در موتور: $error';
  }

  @override
  String get ignoreExpandedExplainer =>
      'آنچه موتور الگوهای شما را به آن گسترش می‌دهد (فقط‌خواندنی، از سمت موتور):';

  @override
  String get ignoreOperationSave => 'ذخیرهٔ الگوهای نادیده‌گرفتن';

  @override
  String ignoreSavedWithEngineError(String error) {
    return 'ذخیره شد — موتور مشکلی در الگوها گزارش می‌کند: $error';
  }

  @override
  String get ignoreSaved =>
      'الگوهای نادیده‌گرفتن ذخیره شد. الگوهای جدید در اسکن بعدی اعمال می‌شوند (برای اعمال فوری از «اسکن دوباره» استفاده کنید).';

  @override
  String get qrScreenTitle => 'اسکن کد QR دستگاه';

  @override
  String get qrToggleTorchTooltip => 'روشن/خاموش کردن چراغ‌قوه';

  @override
  String get qrScanHint =>
      'دوربین را به سمت کد QR دستگاه مقابل بگیرید (برگهٔ وضعیت ← کارت دستگاه، یا Web GUI).';

  @override
  String get qrPermissionDenied =>
      'دسترسی به دوربین رد شد. اسکنر برای خواندن کدهای QR به دوربین نیاز دارد — هیچ چیزی ضبط یا بارگذاری نمی‌شود. می‌توانید دسترسی را در پایین اعطا کنید، یا به‌جای آن شناسهٔ دستگاه را دستی وارد کنید.';

  @override
  String qrScannerFailed(String error, String detail) {
    return 'راه‌اندازی اسکنر ممکن نشد: $error ($detail).';
  }

  @override
  String get qrNoFurtherDetail => 'جزئیات بیشتری در دسترس نیست';

  @override
  String get qrTryAgain => 'تلاش دوباره';

  @override
  String get qrClose => 'بستن';

  @override
  String get settingsTitle => 'تنظیمات';

  @override
  String get settingsSyncthingSectionTitle => 'تنظیمات Syncthing';

  @override
  String get settingsSyncthingSectionBody =>
      'نام دستگاه، کشف، رله‌ها، عبور از NAT و محدودیت‌های انتقال — به‌صورت بومی پیکربندی و مستقیم در موتور ذخیره می‌شود. یک ویرایشگر خام JSON تمام گزینه‌های Syncthing را پوشش می‌دهد.';

  @override
  String get settingsOpenSyncthingSettings => 'باز کردن تنظیمات Syncthing';

  @override
  String get settingsHelpSectionTitle => 'راهنما و فنی';

  @override
  String get settingsTroubleshootButton => 'عیب‌یابی';

  @override
  String get settingsDiagnosticsButton => 'تشخیص';

  @override
  String get settingsBuildIdentityTitle => 'هویت ساخت';

  @override
  String get settingsUiBuildLabel => 'ساخت رابط کاربری';

  @override
  String get settingsApkBuildLabel => 'ساخت APK';

  @override
  String settingsApkBuildValue(String version, int build) {
    return 'v$version (ساخت $build)';
  }

  @override
  String get settingsApkBuildMismatch => '— عدم تطابق: APK قدیمی است';

  @override
  String get settingsEngineSectionTitle => 'موتور';

  @override
  String get settingsVersionLabel => 'نسخه';

  @override
  String get settingsReading => 'در حال خواندن…';

  @override
  String get settingsStartEngineToRead =>
      'برای خواندن، موتور را راه‌اندازی کنید';

  @override
  String settingsEngineVersionValue(String version, String codename) {
    return '$version «$codename»';
  }

  @override
  String get settingsPinnedLabel => 'تثبیت‌شده';

  @override
  String get settingsAbiLabel => 'ABI';

  @override
  String get settingsBinaryLabel => 'باینری';

  @override
  String get settingsDataDirLabel => 'پوشهٔ داده';

  @override
  String get settingsThisDeviceTitle => 'این دستگاه';

  @override
  String get settingsDeviceIdLabel => 'شناسهٔ دستگاه';

  @override
  String get settingsSyncOverviewTitle => 'نمای کلی همگام‌سازی';

  @override
  String get settingsStartEngineToReadConfig =>
      'برای خواندن پیکربندی زنده، موتور را راه‌اندازی کنید.';

  @override
  String get settingsFoldersLabel => 'پوشه‌ها';

  @override
  String get settingsRemoteDevicesLabel => 'دستگاه‌های دوردست';

  @override
  String get settingsSyncReadErrors =>
      'برخی خواندن‌های زنده شکست خوردند — برای جزئیات داشبورد را ببینید.';

  @override
  String get settingsBackgroundTitle => 'پس‌زمینه';

  @override
  String get settingsBackgroundExplainer =>
      'مادامی که موتور در حال اجراست، یک سرویس پیش‌زمینهٔ دائمی آن را زنده نگه می‌دارد و اعلانش را دقیق نگه می‌دارد. اگر موتور پاسخ‌گو نباشد خودش را دوباره راه‌اندازی می‌کند (با تعداد تلاش محدود)، و اگر پیش از راه‌اندازی دوبارهٔ دستگاه یا به‌روزرسانی برنامه در حال اجرا بوده، پس از آن از سر گرفته می‌شود. اگر سیستم با این حال آن را متوقف کرد، معاف‌کردن برنامه از بهینه‌سازی باتری (ردیف بعدی) به Android می‌گوید که همگام‌سازی را به حال خود بگذارد.';

  @override
  String get settingsWebGuiTitle => 'Web GUI';

  @override
  String settingsWebGuiStateError(String error) {
    return 'Web GUI در دسترس نیست: $error';
  }

  @override
  String get settingsWebGuiExplainer =>
      'موتور رابط وب خودش را روی این دستگاه عرضه می‌کند. این گزینه آن را در مرورگر بیرونیِ شما باز می‌کند — خود برنامه بومی می‌ماند و کلید API شما هرگز در پیوند قرار نمی‌گیرد. مرورگر هشدار گواهی خودامضای موتور را نشان می‌دهد (طبیعی است).';

  @override
  String get settingsAddressLabel => 'نشانی';

  @override
  String get settingsOpenInBrowser => 'باز کردن در مرورگر';

  @override
  String get settingsStartEngineFirst => 'ابتدا موتور را راه‌اندازی کنید';

  @override
  String get settingsBackupRestoreTitle => 'پشتیبان‌گیری و بازگردانی';

  @override
  String get settingsBackupExplainer =>
      'هر پشتیبان هم پیکربندی موتور و هم هویت این دستگاه را در بر دارد (config.xml، گواهی‌ها، کلید خصوصی). بازگردانی آن کل پیکربندی را جایگزین می‌کند — همیشه ابتدا تأیید می‌گیرد و پیش از بازنویسی هر چیزی، نسخهٔ امنیتی از فایل‌های فعلی نگه داشته می‌شود.';

  @override
  String get settingsWorking => 'در حال کار…';

  @override
  String get settingsExportButton => 'برون‌بری پیکربندی';

  @override
  String get settingsImportButton => 'درون‌ریزی یک پشتیبان';

  @override
  String get settingsNothingToExport =>
      'هنوز چیزی برای برون‌بری نیست: پیکربندی موتور در نخستین راه‌اندازی ساخته می‌شود.';

  @override
  String get settingsNotificationsTitle => 'اعلان‌ها';

  @override
  String settingsPermissionStateError(String error) {
    return 'وضعیت مجوز در دسترس نیست: $error';
  }

  @override
  String settingsPermissionGrantedPre33(int sdkInt) {
    return 'اعطا شده (Android $sdkInt — بدون نیاز به مجوز زمان اجرا)';
  }

  @override
  String get settingsPermissionGranted => 'اعطا شده';

  @override
  String get settingsPermissionDenied =>
      'رد شده — اعلان‌های پس‌زمینه پنهان می‌مانند؛ موتور همچنان اجرا می‌شود';

  @override
  String settingsPermissionAskFailed(String error) {
    return 'درخواست ممکن نشد: $error';
  }

  @override
  String get settingsPermissionNotAsked => 'هنوز پرسیده نشده';

  @override
  String get settingsAsking => 'در حال پرسیدن…';

  @override
  String get settingsAskForPermission => 'درخواست مجوز';

  @override
  String get settingsStorageTitle => 'حافظه';

  @override
  String settingsStorageStateError(String error) {
    return 'وضعیت حافظه در دسترس نیست: $error';
  }

  @override
  String get settingsStorageGranted =>
      'اعطا شده — موتور می‌تواند پوشه‌های مشترک را هر جای حافظه همگام‌سازی کند';

  @override
  String get settingsStorageNotGranted =>
      'اعطا نشده — پوشه‌ها را در حافظهٔ برنامه انتخاب کنید یا دسترسی را اعطا کنید';

  @override
  String get settingsAppStorageLabel => 'حافظهٔ برنامه';

  @override
  String get settingsGrantStorage => 'اعطای دسترسی به حافظه';

  @override
  String get settingsRetry => 'تلاش دوباره';

  @override
  String get settingsAboutTitle => 'درباره';

  @override
  String get settingsAboutTagline => 'یک کلاینت Syncthing مستقل برای Android';

  @override
  String settingsAboutEngineVersion(String version) {
    return 'موتور: Syncthing $version';
  }

  @override
  String get settingsChangelogButton => 'تاریخچهٔ تغییرات';

  @override
  String get settingsGitHubButton => 'GitHub';

  @override
  String get settingsMackeosButton => 'mackeos.com';

  @override
  String settingsLicenseAppVersion(String version, String build) {
    return '$version (ساخت $build)';
  }

  @override
  String get settingsLicensesButton => 'پروانه‌ها';

  @override
  String settingsAboutLegal(String engine) {
    return '© 2026 mackeos — Syncthing Flow یک کلاینت مستقل برای موتور Syncthing است. به پروژهٔ Syncthing وابسته نیست و توسط آن تأیید نشده است. موتور تعبیه‌شده، Syncthing نسخهٔ v$engine بدون هیچ تغییری است و تحت پروانهٔ MPL-2.0 منتشر شده است.';
  }

  @override
  String get settingsOperationBattery => 'بهینه‌سازی باتری';

  @override
  String settingsBatteryStateError(String error) {
    return 'وضعیت بهینه‌سازی باتری در دسترس نیست: $error';
  }

  @override
  String get settingsBatteryExempted =>
      'معاف شده — Android همگام‌سازی را به‌طور سخت‌گیرانه متوقف نمی‌کند';

  @override
  String get settingsBatteryOptimized =>
      'بهینه‌شده — Android در فشار باتری ممکن است موتور را متوقف کند';

  @override
  String get settingsOpenBatterySettings => 'باز کردن تنظیمات باتری';

  @override
  String get settingsRequestExemption => 'درخواست معافیت';

  @override
  String get settingsWebGuiConfirmTitle => 'باز کردن Web GUI در مرورگر شما؟';

  @override
  String settingsWebGuiConfirmMessage(String url) {
    return '«$url» را در مرورگر دستگاه شما باز می‌کند (رابط وب خودِ موتور — بخشی از این برنامه نیست).\n\nمرورگر دربارهٔ گواهی نامطمئن هشدار می‌دهد: موتور از یک گواهی HTTPS خودامضا استفاده می‌کند که این برنامه آن را پین‌کرده است. برای یک نشانی محلی این طبیعی است؛ برای ادامه آن را در مرورگر بپذیرید. کلید API هرگز در پیوند قرار نمی‌گیرد.';
  }

  @override
  String get settingsWebGuiConfirmOpen => 'باز کردن مرورگر';

  @override
  String get settingsOperationOpenWebGui => 'باز کردن Web GUI';

  @override
  String get settingsWebGuiNotOpened => 'مرورگر باز نشد.';

  @override
  String get settingsExportConfirmTitle => 'برون‌بری پیکربندی موتور؟';

  @override
  String get settingsExportConfirmMessage =>
      'پیکربندی و هویت موتور (config.xml، گواهی‌ها، کلید خصوصی) را در فایلی به انتخاب شما می‌نویسد.\n\nاین فایل حاوی کلید API و کلید خصوصی هویت موتور است — آن را خصوصی نگه دارید. آن را مثل شناسهٔ دستگاه به اشتراک نگذارید.';

  @override
  String get settingsExportConfirmAction => 'انتخاب محل';

  @override
  String settingsBackupWritten(int count, String size) {
    return 'پشتیبان نوشته شد: $count مدخل، $size کیلوبایت.';
  }

  @override
  String get settingsOperationExportConfig => 'برون‌بری پیکربندی';

  @override
  String get settingsOperationImportConfig => 'درون‌ریزی پیکربندی';

  @override
  String get settingsImportNotABackup =>
      'فایل انتخاب‌شده یک پشتیبان پیکربندی Syncthing Flow نیست (config.xml در آن نیست).';

  @override
  String get settingsImportConfirmTitle => 'جایگزینی پیکربندی موتور؟';

  @override
  String settingsImportConfirmMessage(
    int deviceCount,
    int folderCount,
    String runningWarning,
  ) {
    return 'این پشتیبان $deviceCount دستگاه و $folderCount پوشه در بر دارد.\n\nدرون‌ریزی، کل پیکربندی موتور و هویت این دستگاه را جایگزین می‌کند: شناسهٔ دستگاه تغییر می‌کند، همتاهای موجود باید این دستگاه را دوباره تأیید کنند و مسیرهای پوشه‌ها باید روی این دستگاه موجود باشند. پیکربندی فعلی شما ابتدا به‌عنوان نسخهٔ پشتیبان امن نگه داشته می‌شود. این کار در حین اجرای موتور قابل اعمال نیست$runningWarning';
  }

  @override
  String get settingsImportEngineRunningWarning =>
      '؛ موتور در حال حاضر در حال اجراست — ابتدا از شما خواسته می‌شود آن را متوقف کنید.';

  @override
  String get settingsImportConfirmAction => 'درون‌ریزی و جایگزینی';

  @override
  String get settingsStopToImportTitle => 'توقف موتور برای درون‌ریزی؟';

  @override
  String get settingsStopToImportMessage =>
      'پیکربندی فقط وقتی موتور متوقف است قابل جایگزینی است. اکنون موتور را متوقف کنیم و درون‌ریزی کنیم؟ (پس از درون‌ریزی، موتور متوقف می‌ماند تا شما دوباره آن را راه‌اندازی کنید.)';

  @override
  String get settingsStopToImportAction => 'توقف موتور و درون‌ریزی';

  @override
  String get settingsImportTimeoutError =>
      'موتور به‌موقع به حالت توقف نرسید؛ چیزی درون‌ریزی نشد. وقتی موتور متوقف نشان داده شد دوباره تلاش کنید.';

  @override
  String get settingsImportedTitle => 'پیکربندی درون‌ریزی شد';

  @override
  String get settingsImportedBody =>
      'پیکربندی موتور جایگزین شد. فایل‌های قبلی در پوشهٔ pre-import-backup داخل پوشهٔ دادهٔ برنامه نگه داشته می‌شوند.\n\nموتور متوقف است — آن را از برگهٔ وضعیت راه‌اندازی کنید. اگر با دستگاه‌های دیگر همگام می‌شد، آن‌ها باید شناسهٔ جدید این دستگاه را دوباره تأیید کنند (روی برگهٔ وضعیت نمایش داده می‌شود).';

  @override
  String get settingsUnderstood => 'متوجه شدم';

  @override
  String get settingsOperationOpenLink => 'باز کردن پیوند';

  @override
  String settingsOpenLinkError(String uri) {
    return 'هیچ برنامه‌ای نتوانست $uri را باز کند.';
  }

  @override
  String settingsCopyTooltip(String label) {
    return 'کپی $label';
  }

  @override
  String settingsCopied(String label) {
    return '$label کپی شد';
  }

  @override
  String get settingsAppearanceTitle => 'ظاهر';

  @override
  String get settingsThemeLabel => 'پوسته';

  @override
  String get settingsThemeFollowSystem => 'هماهنگ با سیستم';

  @override
  String get settingsThemeLight => 'روشن';

  @override
  String get settingsThemeDark => 'تیره';

  @override
  String get settingsColorsDark => 'رنگ‌ها (پوستهٔ تیره)';

  @override
  String get settingsColorsLight => 'رنگ‌ها (پوستهٔ روشن)';

  @override
  String get settingsColorsHelperDark =>
      'هنگام فعال بودن پوستهٔ تیره استفاده می‌شود';

  @override
  String get settingsColorsHelperLight =>
      'هنگام فعال بودن پوستهٔ روشن استفاده می‌شود';

  @override
  String get settingsLauncherLabel => 'آیکون برنامه';

  @override
  String get settingsLauncherHelper =>
      'طرح Node Ring روی صفحهٔ اصلی شما؛ برخی لانچرها پس از تأخیری کوتاه تازه‌سازی می‌شوند';

  @override
  String get settingsAppearanceNote =>
      'رنگ‌ها بلافاصله اعمال می‌شوند؛ تغییر آیکون برنامه ممکن است در برخی دستگاه‌ها لحظه‌ای طول بکشد.';

  @override
  String get homeStartEngineToReadDeviceId =>
      'برای خواندن شناسهٔ این دستگاه، موتور را راه‌اندازی کنید.';

  @override
  String get homeStartEngineToRescan =>
      'موتور را راه‌اندازی کنید و منتظر اسکن دوبارهٔ فهرست پوشه‌ها بمانید.';

  @override
  String homeRescanRequested(int count) {
    return 'برای $count پوشه درخواست اسکن دوباره شد.';
  }

  @override
  String get homeTooltipMyDeviceId => 'شناسهٔ دستگاه من (QR)';

  @override
  String get homeRecentActivity => 'فعالیت اخیر';

  @override
  String get homeTooltipConnectionDetails => 'جزئیات اتصال';

  @override
  String get homeTooltipRescanAll => 'اسکن دوبارهٔ همهٔ پوشه‌ها';

  @override
  String get homeStartupFailed => 'راه‌اندازی شکست خورد';

  @override
  String homeEngineStatusSemantics(String status) {
    return 'وضعیت موتور: $status';
  }

  @override
  String get homeSemanticsOpenConnections => 'باز کردن جزئیات اتصال';

  @override
  String get homeDownloadLabel => 'دریافت';

  @override
  String get homeUploadLabel => 'بارگذاری';

  @override
  String homeRateSemantics(String label, String rate, String total) {
    return 'نرخ $label $rate، مجموع $total';
  }

  @override
  String get homeUnknown => 'نامعلوم';

  @override
  String get homeTotalMissing => 'مجموع —';

  @override
  String homeTotalBytes(String total) {
    return 'مجموع $total';
  }

  @override
  String get homeUptimeLabel => 'مدت فعالیت';

  @override
  String get homeSinceEngineStart => 'از زمان راه‌اندازی موتور';

  @override
  String get homeUptimeUnknownTooltip =>
      'مدت فعالیت نامعلوم است — موتور را راه‌اندازی کنید.';

  @override
  String homeUptimeStartedTooltip(String startTime, String uptime) {
    return 'موتور در $startTime راه‌اندازی شد · مدت فعالیت: $uptime';
  }

  @override
  String homeUptimeSemantics(String value) {
    return 'مدت فعالیت موتور $value';
  }

  @override
  String get homeSemanticsStartEngine => 'راه‌اندازی موتور';

  @override
  String get homeStart => 'راه‌اندازی';

  @override
  String get homeSemanticsStopEngine => 'توقف موتور';

  @override
  String get homeStop => 'توقف';

  @override
  String get homeSemanticsRestartEngine => 'راه‌اندازی دوبارهٔ موتور';

  @override
  String get homeRestart => 'راه‌اندازی دوباره';

  @override
  String get homeStartEngineForActivity =>
      'برای دیدن فعالیت زنده، موتور را راه‌اندازی کنید.';

  @override
  String get homeWaitingForEvents => 'در انتظار رویدادهای موتور…';

  @override
  String get homeDeviceIdTitle => 'شناسهٔ دستگاه';

  @override
  String get homeQrHint =>
      'بگذارید دستگاه مقابل این را اسکن کند (یا شناسه‌تان را به اشتراک بگذارید).';

  @override
  String get homeDeviceIdCopied => 'شناسهٔ دستگاه کپی شد.';

  @override
  String get homeCopy => 'کپی';

  @override
  String homeShareMyDeviceId(String id) {
    return 'شناسهٔ دستگاه Syncthing من: $id';
  }

  @override
  String get homeOpSharingDeviceId => 'اشتراک‌گذاری شناسهٔ دستگاه';

  @override
  String get homeShare => 'اشتراک‌گذاری';

  @override
  String homeRunningVersion(String version) {
    return 'در حال اجرا: $version';
  }

  @override
  String homeErrorOccurredOn(String version) {
    return 'خطا در نسخهٔ $version رخ داد';
  }

  @override
  String get homeHideDetails => 'پنهان کردن جزئیات';

  @override
  String get homeViewDetails => 'مشاهدهٔ جزئیات';

  @override
  String get homeRetry => 'تلاش دوباره';

  @override
  String get homeOnboardingWelcome => 'به Syncthing Flow خوش آمدید';

  @override
  String get homeOnboardingIntro =>
      'این برنامه موتور واقعی همگام‌سازی Syncthing را روی دستگاه شما اجرا می‌کند. در نخستین راه‌اندازی، یک هویت یکتای موتور (شناسهٔ دستگاه) و یک پیکربندی خصوصی در حافظهٔ این برنامه می‌سازد. هیچ چیزی جایی بارگذاری نمی‌شود: همگام‌سازی فقط با دستگاه‌هایی انجام می‌شود که بعداً صریحاً با آن‌ها جفت می‌شوید.';

  @override
  String get homeOnboardingNotifications =>
      'در Android 13 و بالاتر، برنامه می‌پرسد که اعلان‌ها مجاز باشند یا نه. موتور به هر حال اجرا می‌شود — اعلان، همگام‌سازی را در پس‌زمینه قابل مشاهده و محافظت‌شده نگه می‌دارد.';

  @override
  String get homeOnboardingIdentityNote =>
      'هویت تنها زمانی ساخته می‌شود که دکمهٔ زیر را فشار دهید — تا آن زمان چیزی ساخته نمی‌شود.';

  @override
  String get homeOnboardingCreating => 'در حال ساختن پیکربندی…';

  @override
  String get homeOnboardingCreate => 'ساختن پیکربندی موتور';

  @override
  String get homeStateWaitingRest => 'در انتظار پاسخ REST API موتور…';

  @override
  String homeStateStoppedExitCode(int exitCode) {
    return 'موتور متوقف شد (کد خروج $exitCode). پیکربندی حفظ شده است.';
  }

  @override
  String get homeStateStopped => 'موتور متوقف شد. پیکربندی حفظ شده است.';

  @override
  String get homeStateUnknownError => 'خطای ناشناختهٔ موتور.';

  @override
  String get homeStateInitializing => 'در حال مقداردهی اولیه…';

  @override
  String get syncsetTitle => 'تنظیمات Syncthing';

  @override
  String get syncsetThisDeviceTitle => 'این دستگاه';

  @override
  String get syncsetDeviceNameLabel => 'نام دستگاه';

  @override
  String get syncsetDeviceNameHelper =>
      'به دستگاه‌هایی که با آن‌ها همگام می‌شوید نشان داده می‌شود. جداگانه ذخیره و به همهٔ همتاها اعلام می‌شود.';

  @override
  String get syncsetSaving => 'در حال ذخیره…';

  @override
  String get syncsetSaveName => 'ذخیرهٔ نام';

  @override
  String get syncsetDiscoveryTitle => 'کشف و اتصال‌ها';

  @override
  String get syncsetGlobalDiscoveryLabel => 'کشف سراسری';

  @override
  String get syncsetGlobalDiscoveryHint =>
      'این دستگاه را به شبکهٔ کشف سراسری Syncthing معرفی می‌کند تا همتاها بتوانند پشت NAT پیدایش کنند.';

  @override
  String get syncsetLocalDiscoveryLabel => 'کشف محلی';

  @override
  String get syncsetLocalDiscoveryHint =>
      'برای یافتن دستگاه‌های نزدیک بدون هیچ زیرساختی، در شبکهٔ محلی پخش می‌شود.';

  @override
  String get syncsetRelaysLabel => 'رله‌ها';

  @override
  String get syncsetRelaysHint =>
      'وقتی اتصال مستقیم ممکن نیست، اجازهٔ اتصال از طریق سرورهای رله را می‌دهد.';

  @override
  String get syncsetNatLabel => 'عبور از NAT (UPnP)';

  @override
  String get syncsetNatHint =>
      'از روتر می‌خواهد یک درگاه را به‌طور خودکار باز کند (UPnP / NAT-PMP).';

  @override
  String get syncsetLimitLanLabel => 'محدود کردن پهنای باند در LAN';

  @override
  String get syncsetLimitLanHint =>
      'محدودیت‌های انتقال زیر را روی دستگاه‌های شبکهٔ محلی هم اعمال می‌کند (به‌طور پیش‌فرض معاف‌اند).';

  @override
  String get syncsetListenLabel => 'نشانی‌های گوش‌دادن';

  @override
  String get syncsetBandwidthTitle => 'پهنای باند';

  @override
  String get syncsetMaxSendLabel => 'حداکثر ارسال (KiB/s)';

  @override
  String get syncsetMaxRecvLabel => 'حداکثر دریافت (KiB/s)';

  @override
  String get syncsetUnlimitedHelper => '0 = بدون محدودیت';

  @override
  String get syncsetFolderOffersTitle => 'پیشنهادهای پوشه';

  @override
  String get syncsetShareBackLabel => 'اشتراک‌گذاری برگشتی با مالک پوشه';

  @override
  String get syncsetShareBackHint =>
      'وقتی پیشنهاد یک پوشه را می‌پذیرید، دستگاه پیشنهاددهنده از قبل در فهرست اشتراک‌گذاری تیک می‌خورد — پوشه به‌طور خودکار به او هم به اشتراک گذاشته می‌شود، مثل کلاینت رسمی Syncthing.';

  @override
  String get syncsetApplying => 'در حال اعمال…';

  @override
  String get syncsetApplyConnectionSettings => 'اعمال تنظیمات اتصال';

  @override
  String get syncsetOperationSaveDeviceName => 'ذخیرهٔ نام دستگاه';

  @override
  String get syncsetNameEmptyError => 'نام دستگاه نمی‌تواند خالی باشد.';

  @override
  String get syncsetNameSaved =>
      'نام دستگاه ذخیره شد — برای همهٔ همتاها قابل مشاهده است.';

  @override
  String get syncsetOperationApplySettings => 'اعمال تنظیمات';

  @override
  String get syncsetSavedRestartRequired =>
      'ذخیره شد. موتور برای اعمال همهٔ تغییرات به راه‌اندازی دوباره نیاز دارد.';

  @override
  String get syncsetSavedApplied => 'تنظیمات ذخیره و اعمال شد.';

  @override
  String syncsetInvalidJson(String message) {
    return 'JSON نامعتبر: $message';
  }

  @override
  String get syncsetRawMustBeObject => 'سند گزینه‌ها باید یک شیء JSON باشد.';

  @override
  String get syncsetOperationSaveRaw => 'ذخیرهٔ گزینه‌های خام';

  @override
  String get syncsetRawSavedRestartRequired =>
      'گزینه‌های خام ذخیره شد. موتور برای اعمال همهٔ تغییرات به راه‌اندازی دوباره نیاز دارد.';

  @override
  String get syncsetRawSavedApplied => 'گزینه‌های خام ذخیره و اعمال شد.';

  @override
  String get syncsetRestartConfirmTitle => 'راه‌اندازی دوبارهٔ موتور؟';

  @override
  String get syncsetRestartConfirmMessage =>
      'موتور برای اعمال پیکربندی در انتظار، دوباره راه‌اندازی می‌شود. انتقال‌های فعال موقتاً متوقف و پس از آن از سر گرفته می‌شوند؛ چیزی از دست نمی‌رود.';

  @override
  String get syncsetRestart => 'راه‌اندازی دوباره';

  @override
  String get syncsetOperationRestartEngine => 'راه‌اندازی دوبارهٔ موتور';

  @override
  String get syncsetRestartRequiredBanner =>
      'برای اعمال کامل تغییرات پیکربندی، راه‌اندازی دوباره لازم است.';

  @override
  String get syncsetRetry => 'تلاش دوباره';

  @override
  String get syncsetRawTitle => 'گزینه‌های خام (JSON)';

  @override
  String get syncsetEdited => 'ویرایش‌شده';

  @override
  String get syncsetRawExplainer =>
      'شیء کامل گزینه‌های موتور. همهٔ این‌ها در مرجع پیکربندی Syncthing مستند شده‌اند. با معناشناسی REPLACE ذخیره می‌شود — کلیدهای حذف‌شده واقعاً حذف می‌شوند. موتور شِما را اعتبارسنجی می‌کند و مقادیر نامعتبر را عیناً رد می‌کند.';

  @override
  String get syncsetSaveRaw => 'ذخیرهٔ گزینه‌های خام';

  @override
  String get troubleTitle => 'عیب‌یابی';

  @override
  String get troubleTagline => 'مشکل‌های رایج، به زبان ساده.';

  @override
  String get troubleDeviceMissingSymptom => 'دستگاه دیگرم ظاهر نمی‌شود';

  @override
  String get troubleDeviceMissingSolution =>
      'هر دو دستگاه باید روی یک شبکه باشند و Syncthing با موتور روشن در حال اجرا باشد. اگر دستگاه مقابل گوشی با دادهٔ همراه است، کشف نمی‌شود — آن را به همان Wi-Fi وصل کنید یا با شناسهٔ دستگاه به‌صورت دستی اضافه‌اش کنید.';

  @override
  String get troubleWaitingToConnectSymptom =>
      'پوشه‌ها در وضعیت «در انتظار اتصال» می‌مانند';

  @override
  String get troubleWaitingToConnectSolution =>
      'پوشه به اشتراک گذاشته شده، اما همتایی که داده را در اختیار دارد متصل نیست. بررسی کنید همتا آنلاین باشد و اشتراک پوشه را از سمت خودش پذیرفته باشد.';

  @override
  String get troubleBackgroundSyncSymptom =>
      'همگام‌سازی وقتی برنامه در پس‌زمینه است متوقف می‌شود';

  @override
  String get troubleBackgroundSyncSolution =>
      'احتمالاً Android برنامه را به خواب برده است. «تنظیمات ← پس‌زمینه» از Android می‌خواهد موتور را از بهینه‌سازی باتری معاف کند — این همان مؤثرترین راه‌حل روی بیشتر گوشی‌هاست.';

  @override
  String get troublePermissionSymptom =>
      'خطاهای پوشه به مجوز یا مسیرهای ناموجود اشاره می‌کنند';

  @override
  String get troublePermissionSolution =>
      'محل پوشه باید وجود داشته باشد و قابل خواندن باشد. اگر دسترسی به حافظه لغو شده باشد، دکمهٔ اعطا در «تنظیمات ← حافظه» است؛ پوشه‌های داخل حافظهٔ برنامه هرگز دسترسی را از دست نمی‌دهند.';

  @override
  String get troubleConflictSymptom => 'یک فایل تعارض ظاهر شد';

  @override
  String get troubleConflictSolution =>
      'تعارض‌ها بی‌خطرند: فایل همزمان روی دو دستگاه تغییر کرده بود، بنابراین Syncthing هر دو نسخه را نگه داشت. نسخهٔ تعارض با «تعارض» در نامش مشخص می‌شود — آن‌ها را مقایسه کنید و نسخه‌ای را که نمی‌خواهید حذف کنید.';

  @override
  String get troubleCertSymptom => 'مرورگر دربارهٔ گواهی Web GUI هشدار می‌دهد';

  @override
  String get troubleCertSolution =>
      'طبیعی است: رابط وب به‌جای گواهی خریداری‌شده از گواهی خودامضای موتور که در همان دستگاه ساخته شده استفاده می‌کند. روی این دستگاه بی‌خطر است؛ اتصال هرگز از گوشی شما خارج نمی‌شود.';

  @override
  String get settingsLayoutDirectionLabel => 'جهتِ چیدمان';

  @override
  String get settingsLayoutDirectionHelper =>
      'کل برنامه را به چپ‌به‌راست یا راست‌به‌چپ اجباری می‌کند؛ حالت سیستم از زبان برنامه پیروی می‌کند.';

  @override
  String get settingsLayoutDirectionSystem => 'سیستم';

  @override
  String get settingsLayoutDirectionLtr => 'چپ به راست';

  @override
  String get settingsLayoutDirectionRtl => 'راست به چپ';

  @override
  String get settingsLanguageSectionTitle => 'زبان';

  @override
  String get settingsLanguageLabel => 'زبان برنامه';

  @override
  String get settingsLanguageHelper =>
      'گزینهٔ «سیستم» از زبان دستگاه پیروی می‌کند.';

  @override
  String get settingsLanguageSystem => 'زبان سیستم';

  @override
  String get settingsLanguageEnglish => 'English';

  @override
  String get settingsLanguagePersian => 'فارسی';

  @override
  String get settingsLanguageMapsRow => 'نقشه‌های زبانی سفارشی';

  @override
  String get settingsLanguageMapsHelper =>
      'برنامه را به هر زبانی اجرا کنید: نقشهٔ نمونه را برون‌بری کنید، مقادیر را ویرایش کنید و فایل را دوباره درون‌ریزی کنید. کلیدهای غایب به انگلیسی برمی‌گردند.';

  @override
  String get lmapTitle => 'نقشه‌های زبانی';

  @override
  String lmapIntro(String version) {
    return 'ترجمه‌های سفارشی روی زبان‌های داخلی سوار می‌شوند. نقشهٔ نمونه را برون‌بری کنید (همهٔ رشته‌های برنامه به انگلیسی)، هر مقداری را آفلاین ویرایش کنید، سپس فایل را دوباره درون‌ریزی کنید. کلیدهای غایب به انگلیسی برمی‌گردند؛ برنامه هرگز به سرور نیاز ندارد. نقشه‌ها برای نسخهٔ $version برنامه نوشته شده‌اند اما پس از به‌روزرسانی‌های جزئی هم کار می‌کنند.';
  }

  @override
  String get lmapExportTemplateAction => 'برون‌بری نقشهٔ نمونه';

  @override
  String get lmapImportAction => 'درون‌ریزی نقشه';

  @override
  String get lmapEmpty =>
      'هنوز هیچ نقشهٔ سفارشی نصب نشده است. نقشهٔ نمونه را برون‌بری کنید، آنچه نیاز دارید را ترجمه کنید، سپس آن را درون‌ریزی کنید.';

  @override
  String lmapCoveragePercent(String percent) {
    return '$percent٪ ترجمه‌شده';
  }

  @override
  String lmapEntryCount(int count) {
    return '$count رشته';
  }

  @override
  String lmapWarningsCount(int count) {
    return '$count یادداشت';
  }

  @override
  String get lmapRemoveTooltip => 'حذف این نقشه';

  @override
  String get lmapRemoveConfirmTitle => 'حذف نقشهٔ زبانی؟';

  @override
  String lmapRemoveConfirmMessage(String name, String code) {
    return 'برنامه بلافاصله استفاده از $name ($code) را متوقف می‌کند. فایل روی حافظهٔ شما دست‌نخورده می‌ماند.';
  }

  @override
  String get lmapRemoveConfirmAction => 'حذف نقشه';

  @override
  String get lmapImportSuccessTitle => 'نقشه نصب شد';

  @override
  String lmapImportSuccessBody(
    String name,
    String code,
    String percent,
    int notes,
  ) {
    return '$name ($code) فعال است: $percent از رشته‌های برنامه ترجمه شده، $notes یادداشت از اعتبارسنجی.';
  }

  @override
  String get lmapExportSuccess =>
      'نقشهٔ نمونه ذخیره شد. meta.targetLanguage و مقادیر را ویرایش کنید، سپس فایل را دوباره درون‌ریزی کنید.';

  @override
  String get lmapOperationImport => 'درون‌ریزی نقشهٔ زبانی';

  @override
  String get lmapOperationExport => 'برون‌بری نقشهٔ نمونه';

  @override
  String get settingsWifiOnlyLabel => 'همگام‌سازی فقط روی Wi-Fi';

  @override
  String get settingsWifiOnlyHint =>
      'وقتی دستگاه Wi-Fi ندارد (اترنت هم حساب می‌شود) همه پوشه‌ها خودکار متوقف می‌شوند و با برگشتن Wi-Fi از سر گرفته می‌شوند. پیش‌فرض خاموش.';

  @override
  String get settingsChargingOnlyLabel => 'همگام‌سازی فقط هنگام شارژ';

  @override
  String get settingsChargingOnlyHint =>
      'وقتی دستگاه به برق وصل نیست همه پوشه‌ها خودکار متوقف می‌شوند و با اتصال شارژر از سر گرفته می‌شوند. پیش‌فرض خاموش.';

  @override
  String get settingsResumeAfterBootLabel => 'از سرگیری پس از ری‌استارت دستگاه';

  @override
  String get settingsResumeAfterBootHint =>
      'با ری‌استارت گوشی یا به‌روزرسانی برنامه، اگر موتور پیش از آن در حال اجرا بود دوباره راه‌اندازی می‌شود. پیش‌فرض روشن.';

  @override
  String get settingsEventsLabel => 'اعلان‌های رویداد همگام‌سازی';

  @override
  String get settingsEventsHint =>
      'وقتی پوشه‌ای همگام‌سازی را تمام می‌کند، وقتی موتور مجبور به راه‌اندازی مجدد می‌شود و وقتی دستگاه جدیدی درخواست اتصال می‌دهد اعلان می‌دهد.';

  @override
  String get settingsSuspendedWifi =>
      'با شرط فقط-Wi-Fi متوقف شد — در انتظار Wi-Fi';

  @override
  String get settingsSuspendedCharging =>
      'با شرط شارژ متوقف شد — در انتظار برق';

  @override
  String get settingsSuspendedBoth =>
      'با شرایط اجرا متوقف شد — در انتظار Wi-Fi یا برق';

  @override
  String get settingsSuspendedManual =>
      'از اعلان متوقف شد (Stop All) — با Resume All دوباره شروع می‌شود';

  @override
  String get settingsSuspendedGeneric =>
      'پوشه‌ها با یک قانون پس‌زمینه متوقف شده‌اند';

  @override
  String get settingsOemCardTitle => 'محدودیت‌های پس‌زمینه سازنده';

  @override
  String get settingsOemCardBody =>
      'برخی سازندگان (شیائومی، هوآوی، اوپو، ویوو، سامسونگ…) برنامه‌های پس‌زمینه را بدون توجه به بهینه‌سازی باتری متوقف می‌کنند. اگر همگام‌سازی با بسته بودن برنامه متوقف می‌شود، در تنظیمات خود سازنده اجازه autostart را بدهید و محدودیت باتری Syncthing Flow را بردارید.';

  @override
  String get settingsOemOpenButton => 'باز کردن تنظیمات سازنده';

  @override
  String get settingsOemNotOpened =>
      'صفحه تنظیمات سازنده روی این دستگاه باز نشد.';

  @override
  String get settingsUpdatesTitle => 'به‌روزرسانی‌ها';

  @override
  String get settingsUpdatesCheckNow => 'بررسی الان';

  @override
  String get settingsUpdatesChecking => 'در حال بررسی…';

  @override
  String get settingsUpdatesAutoLabel => 'بررسی هفتگی به‌روزرسانی‌ها';

  @override
  String get settingsUpdatesAutoHint =>
      'حداکثر هفته‌ای یک بار به فید انتشار متصل می‌شود. به‌طور پیش‌فرض خاموش است — برنامه جز با فعال‌سازی شما هیچ تماسی برقرار نمی‌کند.';

  @override
  String get settingsUpdatesNeverChecked => 'هنوز بررسی نشده است';

  @override
  String settingsUpdatesLastChecked(String when) {
    return 'آخرین بررسی: $when';
  }

  @override
  String settingsUpdatesUpToDate(String version) {
    return 'شما روی جدیدترین نسخه ($version) هستید';
  }

  @override
  String settingsUpdatesAvailable(String version) {
    return 'نسخه $version در دسترس است';
  }

  @override
  String get settingsUpdatesCheckFailedShort => 'بررسی انجام نشد';

  @override
  String get settingsUpdatesOperation => 'بررسی به‌روزرسانی';

  @override
  String get settingsUpdatesCurrentTitle => 'به‌روز هستید';

  @override
  String get settingsUpdatesAvailableTitle => 'به‌روزرسانی در دسترس است';

  @override
  String settingsUpdatesReleased(String when) {
    return 'منتشرشده در $when';
  }

  @override
  String get settingsUpdatesExpectedSha => 'SHA-256 مورد انتظار';

  @override
  String get settingsUpdatesDownload => 'دانلود APK';

  @override
  String get settingsUpdatesButton => 'بررسی به‌روزرسانی';

  @override
  String settingsUpdatesFoundShort(String version) {
    return 'نسخهٔ $version موجود است';
  }

  @override
  String get settingsOpenWebGuiButton => 'باز کردن رابط وب';

  @override
  String get shareInboundTitle => 'موارد به‌اشتراک‌گذاشته‌شده';

  @override
  String get shareInboundExplainer =>
      'این موارد از برنامهٔ دیگری به اشتراک گذاشته شده‌اند. یک پوشهٔ همگام‌سازی انتخاب کنید تا در آن کپی شوند.';

  @override
  String get shareInboundSharedText => 'متن به‌اشتراک‌گذاشته‌شده';

  @override
  String get shareInboundChooseFolder => 'پوشهٔ مقصد';

  @override
  String get shareInboundImport => 'کپی در پوشه';

  @override
  String get shareInboundImporting => 'در حال کپی…';

  @override
  String get shareInboundDiscard => 'کنار گذاشتن';

  @override
  String get shareInboundEmpty => 'چیزی به اشتراک گذاشته نشده بود.';

  @override
  String get shareInboundNoFolders =>
      'هنوز پوشهٔ همگام‌سازی وجود ندارد — اول یکی اضافه کنید.';

  @override
  String shareInboundImportSummary(int count) {
    return '$count مورد کپی شد';
  }

  @override
  String get shareInboundEngineOffTitle => 'موتور همگام‌سازی روشن نیست';

  @override
  String get shareInboundEngineOffBody =>
      'فایل‌ها اکنون در پوشه کپی می‌شوند؛ همگام‌سازی پس از روشن شدن موتور آغاز می‌شود.';

  @override
  String get shareInboundCachedListNote =>
      'فهرست پوشه‌ها از آخرین اجرا نمایش داده می‌شود.';

  @override
  String get shareInboundStartEngine => 'روشن کردن موتور';

  @override
  String get shareInboundEngineOffNoList =>
      'پوشه‌های همگام‌سازی شما پس از روشن شدن موتور اینجا نمایش داده می‌شوند.';

  @override
  String get folderVersioningTitle => 'نسخه‌بندی فایل';

  @override
  String get folderVersioningHelper =>
      'هنگامی که فایل‌ها با همگام‌سازی بازنویسی یا حذف شوند، نسخهٔ ایمن نگه می‌دارد. روی تغییرات رسیده از دستگاه‌های دیگر اعمال می‌شود.';

  @override
  String get folderVersioningKind => 'نسخه‌بندی';

  @override
  String get folderVersioningNone => 'خاموش';

  @override
  String get folderVersioningSimple => 'ساده (نگه‌داشتن N نسخه)';

  @override
  String get folderVersioningTrashcan => 'سطل زباله (فایل‌های حذف‌شده)';

  @override
  String get folderVersioningStaggered => 'پلکانی';

  @override
  String get folderVersioningExternal => 'فرمان بیرونی';

  @override
  String get folderVersioningParamKeep => 'تعداد نسخه‌های نگه‌داشته‌شده';

  @override
  String get folderVersioningParamCleanout =>
      'روزهای نگه‌داشتن فایل‌های حذف‌شده';

  @override
  String get folderVersioningParamMaxAge => 'روزهای نگه‌داشتن نسخه‌های قدیمی';

  @override
  String get folderVersioningParamMaxAgeSeconds => 'حداکثر سن (ثانیه)';

  @override
  String get folderVersioningParamCommand => 'فرمان';

  @override
  String get folderVersioningParamDefaultNote =>
      'برای استفاده از پیش‌فرض موتور، خالی بگذارید.';

  @override
  String get folderVersioningParamInvalid => 'یک عدد صحیح وارد کنید.';

  @override
  String detailConflictsDeleteAll(int count) {
    return 'حذف هر $count نسخهٔ تعارض';
  }

  @override
  String get detailConflictsDeleteAllTitle => 'حذف همهٔ نسخه‌های تعارض؟';

  @override
  String detailConflictsDeleteAllBody(int count) {
    return '$count نسخهٔ تعارض در این فهرست از دیسک حذف می‌شود. فایل‌های اصلی دست‌نخورده می‌مانند.';
  }

  @override
  String get detailConflictsDeleteAllConfirm => 'حذف همهٔ نسخه‌ها';

  @override
  String get detailConflictsDeleteAllOp => 'حذف همهٔ نسخه‌های تعارض';

  @override
  String get detailConflictsResolveOp => 'حل تعارض نسخه';

  @override
  String get detailConflictsResolveTooltip => 'کنش‌های نسخهٔ تعارض';

  @override
  String get detailConflictsRestoreTitle => 'بازگردانی این نسخه؟';

  @override
  String detailConflictsRestoreBody(String name) {
    return 'محتوای این نسخهٔ تعارض جایگزین «$name» می‌شود. سپس نسخهٔ تعارض حذف می‌شود.';
  }

  @override
  String get detailConflictsRestoreConfirm => 'بازگردانی نسخه';

  @override
  String get detailConflictsRestoreItem => 'بازگردانی روی فایل اصلی';

  @override
  String get detailConflictsDeleteTitle => 'حذف این نسخهٔ تعارض؟';

  @override
  String detailConflictsDeleteBody(String name) {
    return '«$name» از دیسک حذف می‌شود. فایل اصلی دست‌نخورده می‌ماند.';
  }

  @override
  String get detailConflictsDeleteConfirm => 'حذف نسخه';

  @override
  String get detailConflictsDeleteItem => 'حذف نسخه';

  @override
  String get diagTitle => 'Diagnostics';

  @override
  String get diagThisDeviceTitle => 'This device';

  @override
  String get diagDeviceIdHint =>
      'Device identity appears after the engine has started once.';

  @override
  String get diagCopyDeviceIdTooltip => 'Copy device ID';

  @override
  String get diagDeviceIdCopied => 'Device ID copied';

  @override
  String diagRunningLine(String app, String engine) {
    return 'Running $app · engine v$engine';
  }

  @override
  String get diagRestNotChecked => 'REST not checked yet';

  @override
  String get diagRestAuthenticated => 'REST authenticated (X-API-Key accepted)';

  @override
  String get diagRestRejected => 'REST rejected the API key';

  @override
  String get diagRestUnreachable => 'REST unreachable';

  @override
  String get diagRestRetryTooltip => 'Retry REST read';

  @override
  String get diagEndpointLabel => 'Endpoint';

  @override
  String diagEndpointValue(String address) {
    return 'https://$address · TLS-pinned to engine cert';
  }

  @override
  String get diagEngineLabel => 'Engine';

  @override
  String get diagAppBuildLabel => 'App build';

  @override
  String diagAppBuildValue(String version, int code) {
    return 'v$version (build $code)';
  }

  @override
  String get diagAppBuildMismatch =>
      '  — MISMATCH: APK is older than the UI expects';

  @override
  String get diagLogTitle => 'Engine log';

  @override
  String diagLogLineCount(int count) {
    return '$count lines';
  }

  @override
  String get diagLogEmpty =>
      'No engine output yet. Start the engine to see its live log.';

  @override
  String get diagLogCopyButton => 'Copy';

  @override
  String get diagLogSaveButton => 'Save';

  @override
  String get diagLogCopied => 'Engine log copied';

  @override
  String get diagLogSaved => 'Engine log saved';

  @override
  String diagLogCopyFailed(String error) {
    return 'Could not copy the engine log: $error';
  }

  @override
  String diagLogSaveFailed(String error) {
    return 'Could not save the engine log: $error';
  }

  @override
  String get settingsSecurityTitle => 'امنیت';

  @override
  String get settingsSecurityExplainer =>
      'با نام کاربری و گذرواژه از رابط وب موتور محافظت کنید. هر کس در شبکه Wi-Fi شما می‌تواند رابط وب را در مرورگر باز کند؛ این اطلاعات جلوی او را می‌گیرد. رابط وب درون‌برنامه‌ای فقط یک‌بار آن‌ها را می‌پرسد و سپس وارد شده می‌ماند.';

  @override
  String settingsSecurityStatusOn(String user) {
    return 'محافظت رابط وب روشن است — کاربر $user';
  }

  @override
  String get settingsSecurityStatusOff => 'محافظت رابط وب خاموش است';

  @override
  String get settingsSecurityEngineOff =>
      'برای مدیریت دسترسی رابط وب، موتور را راه‌اندازی کنید';

  @override
  String get settingsSecurityUsername => 'نام کاربری';

  @override
  String get settingsSecurityPassword => 'گذرواژه';

  @override
  String get settingsSecurityPasswordKeep =>
      'گذرواژهٔ جدید (برای حفظ گذرواژهٔ فعلی، خالی بگذارید)';

  @override
  String get settingsSecurityConfirm => 'تأیید گذرواژه';

  @override
  String get settingsSecuritySave => 'ذخیرهٔ اطلاعات ورود';

  @override
  String get settingsSecurityRemove => 'حذف';

  @override
  String get settingsSecurityRemoveTitle => 'محافظت رابط وب حذف شود؟';

  @override
  String get settingsSecurityRemoveMessage =>
      'پس از این کار، هر کس که در شبکه به این دستگاه دسترسی داشته باشد می‌تواند بدون ورود، رابط وب را باز کند.';

  @override
  String get settingsSecurityRemoveConfirm => 'حذف';

  @override
  String get settingsSecuritySaved => 'اطلاعات ورود رابط وب ذخیره شد';

  @override
  String get settingsSecurityRemoved => 'محافظت رابط وب حذف شد';

  @override
  String get settingsSecurityOpSave => 'ذخیرهٔ اطلاعات ورود رابط وب';

  @override
  String get settingsSecurityOpRemove => 'حذف محافظت رابط وب';

  @override
  String get settingsSecurityIssueUser => 'نام کاربری را وارد کنید';

  @override
  String get settingsSecurityIssuePassword => 'گذرواژه را وارد کنید';

  @override
  String get settingsSecurityIssueConfirm => 'گذرواژه‌ها یکسان نیستند';

  @override
  String settingsSecurityStateError(String error) {
    return 'خواندن وضعیت دسترسی رابط وب ناموفق بود: $error';
  }

  @override
  String get folderAdvancedTitle => 'پیشرفته';

  @override
  String get folderAdvancedPullOrder => 'ترتیب دریافت';

  @override
  String get folderAdvancedPullOrderHelper =>
      'ترتیبی که فایل‌های به‌روزنشده از دستگاه‌های دیگر کپی می‌شوند';

  @override
  String get folderOrderRandom => 'تصادفی (پیش‌فرض)';

  @override
  String get folderOrderAlphabetic => 'الفبایی';

  @override
  String get folderOrderNewestFirst => 'جدیدترین اول';

  @override
  String get folderOrderOldestFirst => 'قدیمی‌ترین اول';

  @override
  String get folderOrderSmallestFirst => 'کوچک‌ترین اول';

  @override
  String get folderOrderLargestFirst => 'بزرگ‌ترین اول';

  @override
  String get folderAdvancedIgnorePerms => 'نادیده‌گرفتن مجوزها';

  @override
  String get folderAdvancedIgnorePermsHelper =>
      'اعمال نکردن بیت‌های مجوز از دستگاه‌های دیگر (برای حافظه اندروید توصیه می‌شود)';

  @override
  String get folderAdvancedMaxConflicts => 'حداکثر نسخه‌های تعارض';

  @override
  String get folderAdvancedMaxConflictsHelper =>
      'تعداد نسخه‌های نگه‌داشته‌شده برای هر فایل متعارض. 0 غیرفعال می‌کند، -1 نامحدود، پیش‌فرض 10';

  @override
  String get folderAdvancedMaxConflictsInvalid =>
      'عددی صحیح برابر -1 یا بیشتر وارد کنید';

  @override
  String folderAdvancedSummaryConflicts(int count) {
    return 'حداکثر تعارض ($count)';
  }

  @override
  String get deviceConnRelayTag => 'رله';

  @override
  String get deviceConnDirectTag => 'مستقیم';

  @override
  String get settingsAboutPoweredBy =>
      'قدرت‌گرفته از Syncthing · ساخته‌شده با Flutter';

  @override
  String get licensesCoreTitle => 'هسته';

  @override
  String get licensesLibrariesTitle => 'کتابخانه‌ها';

  @override
  String get licensesLibrariesButton => 'مشاهده همهٔ پروانه‌های کتابخانه‌ها';

  @override
  String get licensesViewLicense => 'مشاهده پروانه';

  @override
  String get licensesEngineRole =>
      'موتور همگام‌سازی، تعبیه‌شده به‌صورت فرایند فرزند — بدون تغییر، با پین قطعی و جمع صحت. مستند منشأ: native/PROVENANCE.md.';

  @override
  String get licensesFlutterRole =>
      'چارچوب رابط کاربری که این برنامه با آن ساخته شده است.';

  @override
  String get licensesGoRole => 'زمان اجرای زبان درون باینری موتور.';

  @override
  String get licensesLibrariesEmpty =>
      'هیچ پروانه‌ای برای بسته‌ها ثبت نشده است.';

  @override
  String get ignorePresetGroupVcs => 'کنترل نسخه';

  @override
  String get ignorePresetGroupTemp => 'فایل‌های موقت و قفل';

  @override
  String get ignorePresetGroupCaches => 'حافظه‌های نهان';

  @override
  String ignorePresetAdded(int count) {
    return '$count مورد اضافه شد.';
  }

  @override
  String get ignorePresetAlready => 'هم‌اکنون در فهرست است.';

  @override
  String get ignoreUndo => 'بازگردانی';

  @override
  String folderBulkPausedAll(int count) {
    return 'همه $count پوشه متوقف شدند.';
  }

  @override
  String folderBulkResumedAll(int count) {
    return 'همه $count پوشه از سر گرفته شدند.';
  }

  @override
  String folderBulkPausePartial(int done, int total, String error) {
    return '$done پوشه از $total پوشه متوقف شد — $error';
  }

  @override
  String folderBulkResumePartial(int done, int total, String error) {
    return '$done پوشه از $total پوشه از سر گرفته شد — $error';
  }

  @override
  String get folderAdvancedWatchDelay => 'تأخیر پایش (ثانیه)';

  @override
  String get folderAdvancedWatchDelayHelper =>
      'ثانیه‌های میان تشخیص تغییر و اسکن دوباره. پیش‌فرض 10.';

  @override
  String get folderAdvancedWatchDelayInvalid =>
      'عددی بزرگ‌تر یا مساوی 0 وارد کنید';

  @override
  String get folderAdvancedMinDiskFree => 'حداقل فضای خالی';

  @override
  String get folderAdvancedMinDiskFreeHelper =>
      'وقتی فضای خالی کمتر از این شود همگام‌سازی متوقف می‌شود. پیش‌فرض 1٪.';

  @override
  String get folderAdvancedMinDiskFreeInvalid =>
      'عددی بزرگ‌تر یا مساوی 0 وارد کنید';

  @override
  String get folderAdvancedMinDiskFreeUnit => 'واحد';

  @override
  String folderAdvancedSummaryPullOrder(String order) {
    return 'ترتیب دریافت: $order';
  }

  @override
  String get folderAdvancedSummaryOrderRandom => 'تصادفی';

  @override
  String get folderAdvancedSummaryIgnorePermsOn => 'نادیده‌گرفتن مجوزها (روشن)';

  @override
  String get folderAdvancedSummaryIgnorePermsOff =>
      'نادیده‌گرفتن مجوزها (خاموش)';

  @override
  String folderAdvancedSummaryWatchDelay(String seconds) {
    return 'تأخیر پایش ($seconds ثانیه)';
  }

  @override
  String folderAdvancedSummaryMinDiskFree(String value, String unit) {
    return 'حداقل فضای خالی ($value $unit)';
  }

  @override
  String get deviceMaxRecvLabel => 'حداکثر دریافت (KiB/s)';

  @override
  String get deviceMaxSendLabel => 'حداکثر ارسال (KiB/s)';

  @override
  String get deviceBandwidthUnlimitedHelper => '0 = بدون محدودیت';

  @override
  String get deviceBandwidthInvalid =>
      'یک عدد صحیح بزرگ‌تر یا مساوی 0 وارد کنید';

  @override
  String get appLockToggleTitle => 'قفل با قفل صفحهٔ دستگاه';

  @override
  String get appLockToggleHelper =>
      'برنامه پشت قفل صفحهٔ دستگاه (بیومتریک یا پین) قفل می‌شود. موتور هنگام قفل بودن برنامه همچنان همگام‌سازی می‌کند.';

  @override
  String get appLockNoScreenLock =>
      'هیچ قفل صفحه‌ای روی دستگاه یافت نشد — برای استفاده از این قابلیت، ابتدا در تنظیمات اندروید قفل صفحه بگذارید.';

  @override
  String get appLockUnlockButton => 'باز کردن قفل';

  @override
  String get appLockAuthReason => 'باز کردن قفل Syncthing Flow';

  @override
  String get appLockLockedLabel => 'قفل است';

  @override
  String get settingsAboutPrivacy =>
      'بدون آنالیتیکس و تله‌متری. برنامه فقط هنگام بررسی به‌روزرسانی به api.github.com وصل می‌شود؛ ترافیک همگام‌سازی از پیکربندی Syncthing شما پیروی می‌کند.';
}
