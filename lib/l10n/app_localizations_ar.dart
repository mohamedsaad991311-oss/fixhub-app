// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'تكة';

  @override
  String get welcome => 'أهلاً بك';

  @override
  String get login => 'تسجيل الدخول';

  @override
  String get logout => 'تسجيل الخروج';

  @override
  String get email => 'البريد الإلكتروني';

  @override
  String get password => 'كلمة المرور';

  @override
  String get language => 'اللغة';

  @override
  String get arabic => 'العربية';

  @override
  String get english => 'الإنجليزية';

  @override
  String get settings => 'الإعدادات';

  @override
  String get theme => 'المظهر';

  @override
  String get save => 'حفظ';

  @override
  String get cancel => 'إلغاء';

  @override
  String get delete => 'حذف';

  @override
  String get edit => 'تعديل';

  @override
  String get add => 'إضافة';

  @override
  String get search => 'بحث';

  @override
  String get home => 'الرئيسية';

  @override
  String get receipts => 'الإيصالات';

  @override
  String get inventory => 'المخزون';

  @override
  String get suppliers => 'الموردين';

  @override
  String get staff => 'الفريق';

  @override
  String get expenses => 'الخزينة';

  @override
  String get reports => 'التقارير';

  @override
  String get scanner => 'الماسح';

  @override
  String get cloud => 'السحابة';

  @override
  String get delivery => 'التسليم';

  @override
  String get inventoryItems => 'أصناف';

  @override
  String get inventoryQuantity => 'الكمية';

  @override
  String get inventoryValue => 'القيمة';

  @override
  String get inventoryNewItem => 'صنف جديد';

  @override
  String get inventoryEmpty => 'مفيش أصناف في المخزون';

  @override
  String get inventoryEmptySubtitle => 'ابدأ بإضافة أول صنف';

  @override
  String get inventoryNoResults => 'مفيش نتائج للفلتر الحالي';

  @override
  String get inventoryNoResultsSubtitle => 'جرب تغير الفلتر أو امسحه';

  @override
  String get inventoryClearFilters => 'مسح الفلاتر';

  @override
  String get inventoryDeleteTitle => 'حذف الصنف؟';

  @override
  String get inventoryDeleteConfirm => 'هل أنت متأكد من حذف هذا الصنف؟';

  @override
  String get inventoryDeleted => 'تم الحذف';

  @override
  String get inventoryDeleteFailed => 'فشل الحذف';

  @override
  String get retry => 'حاول تاني';

  @override
  String get viewDetails => 'عرض التفاصيل';

  @override
  String get refresh => 'تحديث';

  @override
  String get loading => 'جاري التحميل...';

  @override
  String get error => 'حدث خطأ';

  @override
  String get success => 'تم بنجاح';

  @override
  String get confirm => 'تأكيد';

  @override
  String get close => 'إغلاق';

  @override
  String get yes => 'نعم';

  @override
  String get no => 'لا';

  @override
  String get newReceipt => 'إيصال جديد';

  @override
  String get newExpense => 'مصروف جديد';

  @override
  String get newSupplier => 'مورد جديد';

  @override
  String get newStaff => 'موظف جديد';

  @override
  String get dashboard => 'الرئيسية';

  @override
  String get welcomeBack => 'أهلاً بعودتك';

  @override
  String get todayRevenue => 'إيرادات اليوم';

  @override
  String get activeRepairs => 'إصلاحات نشطة';

  @override
  String get pendingDeliveries => 'تسليمات معلقة';

  @override
  String get lowStockAlert => 'تنبيهات المخزون';

  @override
  String get total => 'الإجمالي';

  @override
  String get status => 'الحالة';

  @override
  String get customer => 'العميل';

  @override
  String get device => 'الجهاز';

  @override
  String get date => 'التاريخ';

  @override
  String get amount => 'المبلغ';

  @override
  String get actions => 'الإجراءات';

  @override
  String get notes => 'ملاحظات';

  @override
  String get phone => 'الهاتف';

  @override
  String get address => 'العنوان';

  @override
  String get details => 'التفاصيل';

  @override
  String get print => 'طباعة';

  @override
  String get share => 'مشاركة';

  @override
  String get confirmLogout => 'هل أنت متأكد من تسجيل الخروج؟';

  @override
  String get loginSubtitle => 'سجّل دخولك للمتابعة';

  @override
  String get rememberMe => 'تذكرني';

  @override
  String get forgotPassword => 'نسيت كلمة المرور؟';

  @override
  String get or => 'أو';

  @override
  String get biometric => 'البصمة';

  @override
  String get pinCode => 'رمز PIN';

  @override
  String get noAccount => 'ليس لديك حساب؟';

  @override
  String get signupNow => 'سجّل الآن';

  @override
  String get enterPassword => 'أدخل كلمة المرور';

  @override
  String get sessionExpired =>
      'انتهت الجلسة. الرجاء تسجيل الدخول بالإيميل أو التليفون.';

  @override
  String get biometricFailed => 'فشل التحقق بالبصمة';

  @override
  String get deviceBlockedTitle => 'الحساب مرتبط بجهاز آخر';

  @override
  String get deviceBlockedMessage =>
      'هذا الحساب نشط على جهاز آخر. لحماية حسابك، يُسمح بالدخول من جهاز واحد فقط.';

  @override
  String get currentDevice => 'الجهاز المسجّل حالياً';

  @override
  String get unknownDevice => 'غير معروف';

  @override
  String get platform => 'المنصة';

  @override
  String get lastSeen => 'آخر ظهور';

  @override
  String get contactAdminHint =>
      'تواصل مع مدير الورشة لإلغاء تفعيل الجهاز القديم.';

  @override
  String get contactAdmin => 'تواصل مع المدير';

  @override
  String get tryAgain => 'محاولة الدخول مرة أخرى';

  @override
  String get now => 'الآن';

  @override
  String minutesAgo(Object count) {
    return 'منذ $count دقيقة';
  }

  @override
  String hoursAgo(Object count) {
    return 'منذ $count ساعة';
  }

  @override
  String daysAgo(Object count) {
    return 'منذ $count يوم';
  }

  @override
  String get today => 'اليوم';

  @override
  String get yesterday => 'أمس';

  @override
  String get last7Days => 'آخر 7 أيام';

  @override
  String get thisMonth => 'هذا الشهر';

  @override
  String get thisYear => 'هذه السنة';

  @override
  String get custom => 'مخصص';

  @override
  String get selectPeriod => 'اختر الفترة';

  @override
  String get fromDate => 'من تاريخ';

  @override
  String get toDate => 'إلى تاريخ';

  @override
  String get reportsLoadFailed => 'فشل تحميل التقارير';

  @override
  String get reportsNoData => 'لا توجد بيانات للفترة المحددة';

  @override
  String get reportsTotalRevenue => 'إجمالي الإيرادات';

  @override
  String get reportsTotalExpenses => 'إجمالي المصروفات';

  @override
  String get reportsNetProfit => 'صافي الربح';

  @override
  String get reportsTotalReceipts => 'عدد الإيصالات';

  @override
  String get reportsDeliveredReceipts => 'تم التسليم';

  @override
  String get reportsActiveReceipts => 'قيد العمل';

  @override
  String get reportsRejectedReceipts => 'مرفوضة';

  @override
  String get reportsTotalDeposits => 'إجمالي العربون';

  @override
  String get reportsPendingAmount => 'متبقي للتحصيل';

  @override
  String get reportsProfitMargin => 'هامش الربح';

  @override
  String get reportsAvgPerReceipt => 'متوسط الإيصال';

  @override
  String get reportsDeliveryRate => 'نسبة التسليم';

  @override
  String get reportsExpensesByCategory => 'المصروفات حسب الفئة';

  @override
  String get reportsRevenueChart => 'الإيرادات';

  @override
  String get reportsExpensesChart => 'المصروفات';

  @override
  String get reportsTopReceipts => 'أعلى الإيصالات';

  @override
  String get reportsStockValue => 'قيمة المخزون';

  @override
  String get reportsLowStock => 'مخزون منخفض';

  @override
  String get reportsOutOfStock => 'غير متوفر';

  @override
  String get reportsTotalSuppliers => 'الموردين';

  @override
  String get reportsTotalDebt => 'مستحقات الموردين';

  @override
  String get reportsTotalOwed => 'دفعات مقدمة';

  @override
  String get reportsDuringPeriod => 'خلال الفترة';

  @override
  String get reportsProfit => 'ربح';

  @override
  String get reportsLoss => 'خسارة';

  @override
  String get reportsOfRevenue => 'من الإيرادات';

  @override
  String reportsReceiptDeliveredCount(Object count) {
    return '$count إيصال مسلَّم';
  }

  @override
  String get reportsReceiptsDistribution => 'توزيع الإيصالات';

  @override
  String get reportsNoReceiptsInPeriod => 'لا توجد إيصالات في هذه الفترة';

  @override
  String get receiptStatusReceived => 'تم الاستلام';

  @override
  String get receiptStatusInProgress => 'قيد الإصلاح';

  @override
  String get receiptStatusWaitingParts => 'بانتظار قطع';

  @override
  String get receiptStatusReady => 'جاهز للتسليم';

  @override
  String get receiptStatusDelivered => 'تم التسليم';

  @override
  String get receiptStatusRejected => 'مرفوض';

  @override
  String get reportsReceiptsByStatus => 'الإيصالات حسب الحالة';

  @override
  String get receiptStatusReceivedShort => 'استلام';

  @override
  String get receiptStatusInProgressShort => 'إصلاح';

  @override
  String get receiptStatusWaitingPartsShort => 'انتظار';

  @override
  String get receiptStatusReadyShort => 'جاهز';

  @override
  String get receiptStatusDeliveredShort => 'تسليم';

  @override
  String get receiptStatusRejectedShort => 'مرفوض';

  @override
  String get reportsExpensesDistribution => 'توزيع المصروفات';

  @override
  String get reportsNoExpensesInPeriod => 'لا توجد مصروفات في هذه الفترة';

  @override
  String reportsOthers(Object count) {
    return 'أخرى ($count)';
  }

  @override
  String get expenseCategoryRent => 'إيجار';

  @override
  String get expenseCategorySalaries => 'رواتب';

  @override
  String get expenseCategoryUtilities => 'مرافق';

  @override
  String get expenseCategoryInternet => 'إنترنت';

  @override
  String get expenseCategoryPhone => 'هاتف';

  @override
  String get expenseCategorySupplies => 'مستلزمات';

  @override
  String get expenseCategoryTools => 'أدوات';

  @override
  String get expenseCategoryMaintenance => 'صيانة';

  @override
  String get expenseCategoryMarketing => 'تسويق';

  @override
  String get expenseCategoryTransportation => 'مواصلات';

  @override
  String get expenseCategoryTaxes => 'ضرائب';

  @override
  String get expenseCategoryInsurance => 'تأمين';

  @override
  String get expenseCategoryTraining => 'تدريب';

  @override
  String get expenseCategorySubscriptions => 'اشتراكات';

  @override
  String get expenseCategoryCharity => 'صدقات';

  @override
  String get expenseCategoryOther => 'أخرى';

  @override
  String get reportsItemsCount => 'عناصر';

  @override
  String get navHome => 'الرئيسية';

  @override
  String get navSales => 'المبيعات';

  @override
  String get navReceipts => 'الإيصالات';

  @override
  String get navRepairInventory => 'مخزن الصيانة';

  @override
  String get navSalesInventory => 'مخزن المبيعات';

  @override
  String get navExpenses => 'المصاريف';

  @override
  String get navDelivery => 'التسليم';

  @override
  String get navReports => 'التقارير';

  @override
  String get navSettings => 'الإعدادات';

  @override
  String get navSuppliers => 'الموردين';

  @override
  String get navSuppliersSubtitle => 'فواتير الشراء، الدفعات، والمرتجعات';

  @override
  String get navWallets => 'المحافظ الإلكترونية والمكن';

  @override
  String get navWalletsSubtitle => 'فودافون كاش، إنستا باي، فوري والعمولة';

  @override
  String get navRecycleBin => 'سلة المهملات';

  @override
  String get navAdminPanel => 'لوحة الأدمن';

  @override
  String get navAdminSubtitle => 'إدارة الورش، الاشتراكات، والأوضاع';

  @override
  String get appSubtitle => 'إدارة المحل والصيانة';

  @override
  String get tooltipMenu => 'القائمة';

  @override
  String get tooltipTheme => 'إعدادات المظهر';

  @override
  String get tooltipLanguage => 'تغيير اللغة';

  @override
  String get badgeNew => 'جديد';

  @override
  String get subExpired => 'انتهى الاشتراك';

  @override
  String get subLastDay => 'آخر يوم';

  @override
  String subDaysLeft(int days) {
    return 'متبقي $days يوم';
  }

  @override
  String updateAvailableTooltip(String version) {
    return 'تحديث جديد متاح ($version)';
  }

  @override
  String get homeWelcomeFallback => 'مرحباً';

  @override
  String get homeQuickActions => 'إجراءات سريعة';

  @override
  String get homeModeMaintenance => 'الصيانة';

  @override
  String get homeModeSales => 'المبيعات';

  @override
  String get homeModeInventory => 'المخزن';

  @override
  String get homeAccountDisabledMsg =>
      'حساب الورشة معطل حالياً. تواصل مع الإدارة.';

  @override
  String get homeSubExpiredMsg =>
      'انتهت مدة اشتراكك. يرجى التواصل مع الإدارة للتجديد.';

  @override
  String homeModeNotEnabledMsg(String mode) {
    return 'وضع $mode غير مفعّل في باقتك الحالية.';
  }

  @override
  String get homeBannerDisabledTitle => 'الحساب معطل مؤقتاً';

  @override
  String get homeBannerExpiredTitle => 'انتهت مدة الاشتراك';

  @override
  String get homeBannerAlertTitle => 'تنبيه الاشتراك';

  @override
  String get homeBannerDisabledSubtitle =>
      'تم إيقاف الحساب من الإدارة. يرجى التواصل لإعادة التفعيل.';

  @override
  String get homeBannerRenewSubtitle =>
      'يرجى تجديد الاشتراك للاستمرار في استخدام جميع المزايا.';

  @override
  String get greetingMorning => 'صباح الخير 👋';

  @override
  String get greetingAfternoon => 'نهارك سعيد 👋';

  @override
  String get greetingEvening => 'مساء الخير 👋';

  @override
  String get settingsTitle => 'الإعدادات';

  @override
  String get settingsSectionShopAccount => 'المحل والحساب';

  @override
  String get settingsShopInfoTitle => 'معلومات الورشة / المحل';

  @override
  String get settingsShopInfoSubtitle => 'الاسم، الرقم، العنوان، والشعار';

  @override
  String get settingsSubscriptionTitle => 'الاشتراك والتفعيل';

  @override
  String get settingsSubscriptionSubtitle => 'حالة الاشتراك والأيام المتبقية';

  @override
  String get settingsTeamTitle => 'فريق العمل ودعوات الموظفين';

  @override
  String get settingsTeamSubtitle => 'إدارة دعوات الانضمام للورشة';

  @override
  String get settingsWhatsappTitle => 'إعدادات الواتساب';

  @override
  String get settingsWhatsappSubtitle => 'الرقم وقوالب رسائل العملاء';

  @override
  String get settingsSectionAppData => 'التطبيق والبيانات';

  @override
  String get settingsThemeTitle => 'المظهر والثيم';

  @override
  String get settingsThemeSubtitle => 'الألوان والوضع الفاتح / الداكن';

  @override
  String get settingsLanguageTitle => 'اللغة';

  @override
  String get settingsLanguageSubtitle => 'العربية / English';

  @override
  String get settingsSecurityTitle => 'الأمان والقفل';

  @override
  String get settingsSecuritySubtitle => 'رمز PIN والبصمة';

  @override
  String get settingsBackupTitle => 'النسخ الاحتياطي والمزامنة';

  @override
  String get settingsBackupSubtitle => 'حفظ واستعادة بياناتك سحابياً';

  @override
  String get settingsUpdateTitle => 'تحديث البرنامج';

  @override
  String get settingsUpdateSubtitle => 'التحقق من وجود إصدار جديد وتثبيته';

  @override
  String get settingsSectionAdmin => 'الأدمن';

  @override
  String get settingsAdminDashboardTitle => 'لوحة تحكم الأدمن';

  @override
  String get settingsAdminDashboardSubtitle =>
      'إدارة الورش، الاشتراكات، والأوضاع';

  @override
  String get settingsLogoutTitle => 'تسجيل الخروج';

  @override
  String get settingsShopNameUnset => 'اسم الورشة غير محدد';

  @override
  String get settingsTapToUpdateShop => 'اضغط لتحديث بيانات الورشة';

  @override
  String get settingsLogoutConfirmContent =>
      'هل أنت متأكد من تسجيل الخروج؟\nستحتاج لتسجيل الدخول مرة أخرى للوصول لبياناتك.';

  @override
  String get commonCancel => 'إلغاء';

  @override
  String settingsLogoutFailed(String error) {
    return 'فشل تسجيل الخروج: $error';
  }

  @override
  String get statsTodayReceipts => 'إيصالات اليوم';

  @override
  String get statsTodaySales => 'مبيعات اليوم';

  @override
  String get quickActionPos => 'نقطة البيع';

  @override
  String get quickActionAddItem => 'إضافة صنف';

  @override
  String get quickActionAddExpense => 'إضافة مصروف';

  @override
  String get quickActionSupplierInvoice => 'فاتورة مورد';

  @override
  String get recentReceiptsTitle => 'آخر الإيصالات';

  @override
  String get recentReceiptsViewAll => 'عرض الكل';

  @override
  String get recentReceiptsEmpty => 'لا توجد إيصالات بعد';

  @override
  String get lowStockGoodTitle => 'المخزون بخير';

  @override
  String get lowStockGoodSubtitle => 'لا توجد أصناف منخفضة حالياً';

  @override
  String get lowStockNoDetails => 'لا توجد تفاصيل للعرض';

  @override
  String lowStockRunningLowCount(int count) {
    return '$count قارب على النفاد';
  }

  @override
  String lowStockOutOfStockCount(int count) {
    return '$count نفد';
  }

  @override
  String get lowStockOutBadge => 'نفد';

  @override
  String get revenueChartTitle => 'إيرادات آخر 7 أيام';

  @override
  String get revenueChartAverage => 'المتوسط';

  @override
  String get revenueChartEmpty => 'لا توجد إيرادات مسجّلة';

  @override
  String get dayMon => 'الاثنين';

  @override
  String get dayTue => 'الثلاثاء';

  @override
  String get dayWed => 'الأربعاء';

  @override
  String get dayThu => 'الخميس';

  @override
  String get dayFri => 'الجمعة';

  @override
  String get daySat => 'السبت';

  @override
  String get daySun => 'الأحد';

  @override
  String get languageInfoBanner =>
      'التغيير يتم فوراً — بدون الحاجة لإعادة تشغيل التطبيق';

  @override
  String get languagePreviewTitle => 'معاينة';

  @override
  String get languagePreviewWelcome => 'مرحباً بك في TAKKA';

  @override
  String get languagePreviewSubtitle => 'نظام إدارة ورش صيانة الموبايل';
}
