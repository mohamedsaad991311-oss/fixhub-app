// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'TAKKA';

  @override
  String get welcome => 'Welcome';

  @override
  String get login => 'Login';

  @override
  String get logout => 'Logout';

  @override
  String get email => 'Email';

  @override
  String get password => 'Password';

  @override
  String get language => 'Language';

  @override
  String get arabic => 'Arabic';

  @override
  String get english => 'English';

  @override
  String get settings => 'Settings';

  @override
  String get theme => 'Theme';

  @override
  String get save => 'Save';

  @override
  String get cancel => 'Cancel';

  @override
  String get delete => 'Delete';

  @override
  String get edit => 'Edit';

  @override
  String get add => 'Add';

  @override
  String get search => 'Search';

  @override
  String get home => 'Home';

  @override
  String get receipts => 'Receipts';

  @override
  String get inventory => 'Inventory';

  @override
  String get suppliers => 'Suppliers';

  @override
  String get staff => 'Staff';

  @override
  String get expenses => 'Expenses';

  @override
  String get reports => 'Reports';

  @override
  String get scanner => 'Scanner';

  @override
  String get cloud => 'Cloud';

  @override
  String get delivery => 'Delivery';

  @override
  String get inventoryItems => 'Items';

  @override
  String get inventoryQuantity => 'Quantity';

  @override
  String get inventoryValue => 'Value';

  @override
  String get inventoryNewItem => 'New Item';

  @override
  String get inventoryEmpty => 'No items in inventory';

  @override
  String get inventoryEmptySubtitle => 'Start by adding your first item';

  @override
  String get inventoryNoResults => 'No results for current filter';

  @override
  String get inventoryNoResultsSubtitle => 'Try changing or clearing filters';

  @override
  String get inventoryClearFilters => 'Clear Filters';

  @override
  String get inventoryDeleteTitle => 'Delete item?';

  @override
  String get inventoryDeleteConfirm =>
      'Are you sure you want to delete this item?';

  @override
  String get inventoryDeleted => 'Deleted';

  @override
  String get inventoryDeleteFailed => 'Delete failed';

  @override
  String get retry => 'Retry';

  @override
  String get viewDetails => 'View Details';

  @override
  String get refresh => 'Refresh';

  @override
  String get loading => 'Loading...';

  @override
  String get error => 'An error occurred';

  @override
  String get success => 'Success';

  @override
  String get confirm => 'Confirm';

  @override
  String get close => 'Close';

  @override
  String get yes => 'Yes';

  @override
  String get no => 'No';

  @override
  String get newReceipt => 'New Receipt';

  @override
  String get newExpense => 'New Expense';

  @override
  String get newSupplier => 'New Supplier';

  @override
  String get newStaff => 'New Staff';

  @override
  String get dashboard => 'Dashboard';

  @override
  String get welcomeBack => 'Welcome back';

  @override
  String get todayRevenue => 'Today\'s Revenue';

  @override
  String get activeRepairs => 'Active Repairs';

  @override
  String get pendingDeliveries => 'Pending Deliveries';

  @override
  String get lowStockAlert => 'Low Stock Alert';

  @override
  String get total => 'Total';

  @override
  String get status => 'Status';

  @override
  String get customer => 'Customer';

  @override
  String get device => 'Device';

  @override
  String get date => 'Date';

  @override
  String get amount => 'Amount';

  @override
  String get actions => 'Actions';

  @override
  String get notes => 'Notes';

  @override
  String get phone => 'Phone';

  @override
  String get address => 'Address';

  @override
  String get details => 'Details';

  @override
  String get print => 'Print';

  @override
  String get share => 'Share';

  @override
  String get confirmLogout => 'Are you sure you want to logout?';

  @override
  String get loginSubtitle => 'Sign in to continue';

  @override
  String get rememberMe => 'Remember me';

  @override
  String get forgotPassword => 'Forgot password?';

  @override
  String get or => 'Or';

  @override
  String get biometric => 'Biometric';

  @override
  String get pinCode => 'PIN Code';

  @override
  String get noAccount => 'Don\'t have an account?';

  @override
  String get signupNow => 'Sign up now';

  @override
  String get enterPassword => 'Enter password';

  @override
  String get sessionExpired =>
      'Session expired. Please login with email or phone.';

  @override
  String get biometricFailed => 'Biometric authentication failed';

  @override
  String get deviceBlockedTitle => 'Account linked to another device';

  @override
  String get deviceBlockedMessage =>
      'This account is active on another device. For your security, login is allowed from one device only.';

  @override
  String get currentDevice => 'Currently registered device';

  @override
  String get unknownDevice => 'Unknown';

  @override
  String get platform => 'Platform';

  @override
  String get lastSeen => 'Last seen';

  @override
  String get contactAdminHint =>
      'Contact the shop manager to deactivate the old device.';

  @override
  String get contactAdmin => 'Contact Manager';

  @override
  String get tryAgain => 'Try logging in again';

  @override
  String get now => 'Now';

  @override
  String minutesAgo(Object count) {
    return '$count minutes ago';
  }

  @override
  String hoursAgo(Object count) {
    return '$count hours ago';
  }

  @override
  String daysAgo(Object count) {
    return '$count days ago';
  }

  @override
  String get today => 'Today';

  @override
  String get yesterday => 'Yesterday';

  @override
  String get last7Days => 'Last 7 days';

  @override
  String get thisMonth => 'This month';

  @override
  String get thisYear => 'This year';

  @override
  String get custom => 'Custom';

  @override
  String get selectPeriod => 'Select period';

  @override
  String get fromDate => 'From date';

  @override
  String get toDate => 'To date';

  @override
  String get reportsLoadFailed => 'Failed to load reports';

  @override
  String get reportsNoData => 'No data for the selected period';

  @override
  String get reportsTotalRevenue => 'Total Revenue';

  @override
  String get reportsTotalExpenses => 'Total Expenses';

  @override
  String get reportsNetProfit => 'Net Profit';

  @override
  String get reportsTotalReceipts => 'Total Receipts';

  @override
  String get reportsDeliveredReceipts => 'Delivered';

  @override
  String get reportsActiveReceipts => 'Active';

  @override
  String get reportsRejectedReceipts => 'Rejected';

  @override
  String get reportsTotalDeposits => 'Total Deposits';

  @override
  String get reportsPendingAmount => 'Pending Collection';

  @override
  String get reportsProfitMargin => 'Profit Margin';

  @override
  String get reportsAvgPerReceipt => 'Avg per Receipt';

  @override
  String get reportsDeliveryRate => 'Delivery Rate';

  @override
  String get reportsExpensesByCategory => 'Expenses by Category';

  @override
  String get reportsRevenueChart => 'Revenue';

  @override
  String get reportsExpensesChart => 'Expenses';

  @override
  String get reportsTopReceipts => 'Top Receipts';

  @override
  String get reportsStockValue => 'Stock Value';

  @override
  String get reportsLowStock => 'Low Stock';

  @override
  String get reportsOutOfStock => 'Out of Stock';

  @override
  String get reportsTotalSuppliers => 'Suppliers';

  @override
  String get reportsTotalDebt => 'Total Debt';

  @override
  String get reportsTotalOwed => 'Total Owed';

  @override
  String get reportsDuringPeriod => 'During period';

  @override
  String get reportsProfit => 'Profit';

  @override
  String get reportsLoss => 'Loss';

  @override
  String get reportsOfRevenue => 'Of revenue';

  @override
  String reportsReceiptDeliveredCount(Object count) {
    return '$count receipts delivered';
  }

  @override
  String get reportsReceiptsDistribution => 'Receipts Distribution';

  @override
  String get reportsNoReceiptsInPeriod => 'No receipts in this period';

  @override
  String get receiptStatusReceived => 'Received';

  @override
  String get receiptStatusInProgress => 'In Progress';

  @override
  String get receiptStatusWaitingParts => 'Waiting for Parts';

  @override
  String get receiptStatusReady => 'Ready';

  @override
  String get receiptStatusDelivered => 'Delivered';

  @override
  String get receiptStatusRejected => 'Rejected';

  @override
  String get reportsReceiptsByStatus => 'Receipts by Status';

  @override
  String get receiptStatusReceivedShort => 'Received';

  @override
  String get receiptStatusInProgressShort => 'Repair';

  @override
  String get receiptStatusWaitingPartsShort => 'Waiting';

  @override
  String get receiptStatusReadyShort => 'Ready';

  @override
  String get receiptStatusDeliveredShort => 'Delivered';

  @override
  String get receiptStatusRejectedShort => 'Rejected';

  @override
  String get reportsExpensesDistribution => 'Expenses Distribution';

  @override
  String get reportsNoExpensesInPeriod => 'No expenses in this period';

  @override
  String reportsOthers(Object count) {
    return 'Others ($count)';
  }

  @override
  String get expenseCategoryRent => 'Rent';

  @override
  String get expenseCategorySalaries => 'Salaries';

  @override
  String get expenseCategoryUtilities => 'Utilities';

  @override
  String get expenseCategoryInternet => 'Internet';

  @override
  String get expenseCategoryPhone => 'Phone';

  @override
  String get expenseCategorySupplies => 'Supplies';

  @override
  String get expenseCategoryTools => 'Tools';

  @override
  String get expenseCategoryMaintenance => 'Maintenance';

  @override
  String get expenseCategoryMarketing => 'Marketing';

  @override
  String get expenseCategoryTransportation => 'Transportation';

  @override
  String get expenseCategoryTaxes => 'Taxes';

  @override
  String get expenseCategoryInsurance => 'Insurance';

  @override
  String get expenseCategoryTraining => 'Training';

  @override
  String get expenseCategorySubscriptions => 'Subscriptions';

  @override
  String get expenseCategoryCharity => 'Charity';

  @override
  String get expenseCategoryOther => 'Other';

  @override
  String get reportsItemsCount => 'items';

  @override
  String get navHome => 'Home';

  @override
  String get navSales => 'Sales';

  @override
  String get navReceipts => 'Receipts';

  @override
  String get navRepairInventory => 'Repair Inventory';

  @override
  String get navSalesInventory => 'Sales Inventory';

  @override
  String get navExpenses => 'Expenses';

  @override
  String get navDelivery => 'Delivery';

  @override
  String get navReports => 'Reports';

  @override
  String get navSettings => 'Settings';

  @override
  String get navSuppliers => 'Suppliers';

  @override
  String get navSuppliersSubtitle => 'Purchase invoices, payments & returns';

  @override
  String get navWallets => 'Wallets & POS Machines';

  @override
  String get navWalletsSubtitle => 'Vodafone Cash, InstaPay, Fawry & fees';

  @override
  String get navRecycleBin => 'Recycle Bin';

  @override
  String get navAdminPanel => 'Admin Panel';

  @override
  String get navAdminSubtitle => 'Manage workshops, subscriptions & modes';

  @override
  String get appSubtitle => 'Shop & Repair Management';

  @override
  String get tooltipMenu => 'Menu';

  @override
  String get tooltipTheme => 'Theme Settings';

  @override
  String get tooltipLanguage => 'Change Language';

  @override
  String get badgeNew => 'New';

  @override
  String get subExpired => 'Subscription Expired';

  @override
  String get subLastDay => 'Last Day';

  @override
  String subDaysLeft(int days) {
    return '$days days left';
  }

  @override
  String updateAvailableTooltip(String version) {
    return 'New update available ($version)';
  }

  @override
  String get homeWelcomeFallback => 'Welcome';

  @override
  String get homeQuickActions => 'Quick Actions';

  @override
  String get homeModeMaintenance => 'Maintenance';

  @override
  String get homeModeSales => 'Sales';

  @override
  String get homeModeInventory => 'Inventory';

  @override
  String get homeAccountDisabledMsg =>
      'Workshop account is currently disabled. Contact support.';

  @override
  String get homeSubExpiredMsg =>
      'Your subscription has expired. Please contact support to renew.';

  @override
  String homeModeNotEnabledMsg(String mode) {
    return '$mode mode is not enabled in your current plan.';
  }

  @override
  String get homeBannerDisabledTitle => 'Account Temporarily Disabled';

  @override
  String get homeBannerExpiredTitle => 'Subscription Expired';

  @override
  String get homeBannerAlertTitle => 'Subscription Alert';

  @override
  String get homeBannerDisabledSubtitle =>
      'Your account has been suspended by admin. Please contact us to reactivate.';

  @override
  String get homeBannerRenewSubtitle =>
      'Please renew your subscription to continue using all features.';

  @override
  String get greetingMorning => 'Good Morning 👋';

  @override
  String get greetingAfternoon => 'Good Afternoon 👋';

  @override
  String get greetingEvening => 'Good Evening 👋';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsSectionShopAccount => 'Shop & Account';

  @override
  String get settingsShopInfoTitle => 'Workshop / Shop Info';

  @override
  String get settingsShopInfoSubtitle => 'Name, phone, address & logo';

  @override
  String get settingsSubscriptionTitle => 'Subscription & Activation';

  @override
  String get settingsSubscriptionSubtitle => 'Subscription status & days left';

  @override
  String get settingsTeamTitle => 'Team & Staff Invitations';

  @override
  String get settingsTeamSubtitle => 'Manage workshop join invitations';

  @override
  String get settingsWhatsappTitle => 'WhatsApp Settings';

  @override
  String get settingsWhatsappSubtitle => 'Number & customer message templates';

  @override
  String get settingsSectionAppData => 'App & Data';

  @override
  String get settingsThemeTitle => 'Appearance & Theme';

  @override
  String get settingsThemeSubtitle => 'Colors & light / dark mode';

  @override
  String get settingsLanguageTitle => 'Language';

  @override
  String get settingsLanguageSubtitle => 'العربية / English';

  @override
  String get settingsSecurityTitle => 'Security & Lock';

  @override
  String get settingsSecuritySubtitle => 'PIN code & biometrics';

  @override
  String get settingsBackupTitle => 'Backup & Sync';

  @override
  String get settingsBackupSubtitle => 'Save & restore your data in the cloud';

  @override
  String get settingsUpdateTitle => 'App Update';

  @override
  String get settingsUpdateSubtitle => 'Check for a new version & install it';

  @override
  String get settingsSectionAdmin => 'Admin';

  @override
  String get settingsAdminDashboardTitle => 'Admin Control Panel';

  @override
  String get settingsAdminDashboardSubtitle =>
      'Manage workshops, subscriptions & modes';

  @override
  String get settingsLogoutTitle => 'Sign Out';

  @override
  String get settingsShopNameUnset => 'Workshop name not set';

  @override
  String get settingsTapToUpdateShop => 'Tap to update workshop details';

  @override
  String get settingsLogoutConfirmContent =>
      'Are you sure you want to sign out?\nYou will need to sign in again to access your data.';

  @override
  String get commonCancel => 'Cancel';

  @override
  String settingsLogoutFailed(String error) {
    return 'Sign out failed: $error';
  }

  @override
  String get statsTodayReceipts => 'Today\'s Receipts';

  @override
  String get statsTodaySales => 'Today\'s Sales';

  @override
  String get quickActionPos => 'POS';

  @override
  String get quickActionAddItem => 'Add Item';

  @override
  String get quickActionAddExpense => 'Add Expense';

  @override
  String get quickActionSupplierInvoice => 'Supplier Invoice';

  @override
  String get recentReceiptsTitle => 'Recent Receipts';

  @override
  String get recentReceiptsViewAll => 'View All';

  @override
  String get recentReceiptsEmpty => 'No receipts yet';

  @override
  String get lowStockGoodTitle => 'Stock looks good';

  @override
  String get lowStockGoodSubtitle => 'No low stock items right now';

  @override
  String get lowStockNoDetails => 'No details to display';

  @override
  String lowStockRunningLowCount(int count) {
    return '$count running low';
  }

  @override
  String lowStockOutOfStockCount(int count) {
    return '$count out of stock';
  }

  @override
  String get lowStockOutBadge => 'Out';

  @override
  String get revenueChartTitle => 'Last 7 Days Revenue';

  @override
  String get revenueChartAverage => 'Average';

  @override
  String get revenueChartEmpty => 'No revenue recorded';

  @override
  String get dayMon => 'Mon';

  @override
  String get dayTue => 'Tue';

  @override
  String get dayWed => 'Wed';

  @override
  String get dayThu => 'Thu';

  @override
  String get dayFri => 'Fri';

  @override
  String get daySat => 'Sat';

  @override
  String get daySun => 'Sun';

  @override
  String get languageInfoBanner =>
      'Changes apply immediately — no restart required';

  @override
  String get languagePreviewTitle => 'Preview';

  @override
  String get languagePreviewWelcome => 'Welcome to TAKKA';

  @override
  String get languagePreviewSubtitle => 'Repair shop management system';
}
