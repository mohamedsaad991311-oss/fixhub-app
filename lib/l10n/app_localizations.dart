import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en')
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'TAKKA'**
  String get appTitle;

  /// No description provided for @welcome.
  ///
  /// In en, this message translates to:
  /// **'Welcome'**
  String get welcome;

  /// No description provided for @login.
  ///
  /// In en, this message translates to:
  /// **'Login'**
  String get login;

  /// No description provided for @logout.
  ///
  /// In en, this message translates to:
  /// **'Logout'**
  String get logout;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @arabic.
  ///
  /// In en, this message translates to:
  /// **'Arabic'**
  String get arabic;

  /// No description provided for @english.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get english;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @theme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get theme;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @add.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get add;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// No description provided for @receipts.
  ///
  /// In en, this message translates to:
  /// **'Receipts'**
  String get receipts;

  /// No description provided for @inventory.
  ///
  /// In en, this message translates to:
  /// **'Inventory'**
  String get inventory;

  /// No description provided for @suppliers.
  ///
  /// In en, this message translates to:
  /// **'Suppliers'**
  String get suppliers;

  /// No description provided for @staff.
  ///
  /// In en, this message translates to:
  /// **'Staff'**
  String get staff;

  /// No description provided for @expenses.
  ///
  /// In en, this message translates to:
  /// **'Expenses'**
  String get expenses;

  /// No description provided for @reports.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get reports;

  /// No description provided for @scanner.
  ///
  /// In en, this message translates to:
  /// **'Scanner'**
  String get scanner;

  /// No description provided for @cloud.
  ///
  /// In en, this message translates to:
  /// **'Cloud'**
  String get cloud;

  /// No description provided for @delivery.
  ///
  /// In en, this message translates to:
  /// **'Delivery'**
  String get delivery;

  /// No description provided for @inventoryItems.
  ///
  /// In en, this message translates to:
  /// **'Items'**
  String get inventoryItems;

  /// No description provided for @inventoryQuantity.
  ///
  /// In en, this message translates to:
  /// **'Quantity'**
  String get inventoryQuantity;

  /// No description provided for @inventoryValue.
  ///
  /// In en, this message translates to:
  /// **'Value'**
  String get inventoryValue;

  /// No description provided for @inventoryNewItem.
  ///
  /// In en, this message translates to:
  /// **'New Item'**
  String get inventoryNewItem;

  /// No description provided for @inventoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'No items in inventory'**
  String get inventoryEmpty;

  /// No description provided for @inventoryEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Start by adding your first item'**
  String get inventoryEmptySubtitle;

  /// No description provided for @inventoryNoResults.
  ///
  /// In en, this message translates to:
  /// **'No results for current filter'**
  String get inventoryNoResults;

  /// No description provided for @inventoryNoResultsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Try changing or clearing filters'**
  String get inventoryNoResultsSubtitle;

  /// No description provided for @inventoryClearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear Filters'**
  String get inventoryClearFilters;

  /// No description provided for @inventoryDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete item?'**
  String get inventoryDeleteTitle;

  /// No description provided for @inventoryDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete this item?'**
  String get inventoryDeleteConfirm;

  /// No description provided for @inventoryDeleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted'**
  String get inventoryDeleted;

  /// No description provided for @inventoryDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Delete failed'**
  String get inventoryDeleteFailed;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @viewDetails.
  ///
  /// In en, this message translates to:
  /// **'View Details'**
  String get viewDetails;

  /// No description provided for @refresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refresh;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading...'**
  String get loading;

  /// No description provided for @error.
  ///
  /// In en, this message translates to:
  /// **'An error occurred'**
  String get error;

  /// No description provided for @success.
  ///
  /// In en, this message translates to:
  /// **'Success'**
  String get success;

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @yes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get yes;

  /// No description provided for @no.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get no;

  /// No description provided for @newReceipt.
  ///
  /// In en, this message translates to:
  /// **'New Receipt'**
  String get newReceipt;

  /// No description provided for @newExpense.
  ///
  /// In en, this message translates to:
  /// **'New Expense'**
  String get newExpense;

  /// No description provided for @newSupplier.
  ///
  /// In en, this message translates to:
  /// **'New Supplier'**
  String get newSupplier;

  /// No description provided for @newStaff.
  ///
  /// In en, this message translates to:
  /// **'New Staff'**
  String get newStaff;

  /// No description provided for @dashboard.
  ///
  /// In en, this message translates to:
  /// **'Dashboard'**
  String get dashboard;

  /// No description provided for @welcomeBack.
  ///
  /// In en, this message translates to:
  /// **'Welcome back'**
  String get welcomeBack;

  /// No description provided for @todayRevenue.
  ///
  /// In en, this message translates to:
  /// **'Today\'s Revenue'**
  String get todayRevenue;

  /// No description provided for @activeRepairs.
  ///
  /// In en, this message translates to:
  /// **'Active Repairs'**
  String get activeRepairs;

  /// No description provided for @pendingDeliveries.
  ///
  /// In en, this message translates to:
  /// **'Pending Deliveries'**
  String get pendingDeliveries;

  /// No description provided for @lowStockAlert.
  ///
  /// In en, this message translates to:
  /// **'Low Stock Alert'**
  String get lowStockAlert;

  /// No description provided for @total.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get total;

  /// No description provided for @status.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get status;

  /// No description provided for @customer.
  ///
  /// In en, this message translates to:
  /// **'Customer'**
  String get customer;

  /// No description provided for @device.
  ///
  /// In en, this message translates to:
  /// **'Device'**
  String get device;

  /// No description provided for @date.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get date;

  /// No description provided for @amount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get amount;

  /// No description provided for @actions.
  ///
  /// In en, this message translates to:
  /// **'Actions'**
  String get actions;

  /// No description provided for @notes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get notes;

  /// No description provided for @phone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get phone;

  /// No description provided for @address.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get address;

  /// No description provided for @details.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get details;

  /// No description provided for @print.
  ///
  /// In en, this message translates to:
  /// **'Print'**
  String get print;

  /// No description provided for @share.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get share;

  /// No description provided for @confirmLogout.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to logout?'**
  String get confirmLogout;

  /// No description provided for @loginSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in to continue'**
  String get loginSubtitle;

  /// No description provided for @rememberMe.
  ///
  /// In en, this message translates to:
  /// **'Remember me'**
  String get rememberMe;

  /// No description provided for @forgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get forgotPassword;

  /// No description provided for @or.
  ///
  /// In en, this message translates to:
  /// **'Or'**
  String get or;

  /// No description provided for @biometric.
  ///
  /// In en, this message translates to:
  /// **'Biometric'**
  String get biometric;

  /// No description provided for @pinCode.
  ///
  /// In en, this message translates to:
  /// **'PIN Code'**
  String get pinCode;

  /// No description provided for @noAccount.
  ///
  /// In en, this message translates to:
  /// **'Don\'t have an account?'**
  String get noAccount;

  /// No description provided for @signupNow.
  ///
  /// In en, this message translates to:
  /// **'Sign up now'**
  String get signupNow;

  /// No description provided for @enterPassword.
  ///
  /// In en, this message translates to:
  /// **'Enter password'**
  String get enterPassword;

  /// No description provided for @sessionExpired.
  ///
  /// In en, this message translates to:
  /// **'Session expired. Please login with email or phone.'**
  String get sessionExpired;

  /// No description provided for @biometricFailed.
  ///
  /// In en, this message translates to:
  /// **'Biometric authentication failed'**
  String get biometricFailed;

  /// No description provided for @deviceBlockedTitle.
  ///
  /// In en, this message translates to:
  /// **'Account linked to another device'**
  String get deviceBlockedTitle;

  /// No description provided for @deviceBlockedMessage.
  ///
  /// In en, this message translates to:
  /// **'This account is active on another device. For your security, login is allowed from one device only.'**
  String get deviceBlockedMessage;

  /// No description provided for @currentDevice.
  ///
  /// In en, this message translates to:
  /// **'Currently registered device'**
  String get currentDevice;

  /// No description provided for @unknownDevice.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get unknownDevice;

  /// No description provided for @platform.
  ///
  /// In en, this message translates to:
  /// **'Platform'**
  String get platform;

  /// No description provided for @lastSeen.
  ///
  /// In en, this message translates to:
  /// **'Last seen'**
  String get lastSeen;

  /// No description provided for @contactAdminHint.
  ///
  /// In en, this message translates to:
  /// **'Contact the shop manager to deactivate the old device.'**
  String get contactAdminHint;

  /// No description provided for @contactAdmin.
  ///
  /// In en, this message translates to:
  /// **'Contact Manager'**
  String get contactAdmin;

  /// No description provided for @tryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try logging in again'**
  String get tryAgain;

  /// No description provided for @now.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get now;

  /// No description provided for @minutesAgo.
  ///
  /// In en, this message translates to:
  /// **'{count} minutes ago'**
  String minutesAgo(Object count);

  /// No description provided for @hoursAgo.
  ///
  /// In en, this message translates to:
  /// **'{count} hours ago'**
  String hoursAgo(Object count);

  /// No description provided for @daysAgo.
  ///
  /// In en, this message translates to:
  /// **'{count} days ago'**
  String daysAgo(Object count);

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @yesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get yesterday;

  /// No description provided for @last7Days.
  ///
  /// In en, this message translates to:
  /// **'Last 7 days'**
  String get last7Days;

  /// No description provided for @thisMonth.
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get thisMonth;

  /// No description provided for @thisYear.
  ///
  /// In en, this message translates to:
  /// **'This year'**
  String get thisYear;

  /// No description provided for @custom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get custom;

  /// No description provided for @selectPeriod.
  ///
  /// In en, this message translates to:
  /// **'Select period'**
  String get selectPeriod;

  /// No description provided for @fromDate.
  ///
  /// In en, this message translates to:
  /// **'From date'**
  String get fromDate;

  /// No description provided for @toDate.
  ///
  /// In en, this message translates to:
  /// **'To date'**
  String get toDate;

  /// No description provided for @reportsLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to load reports'**
  String get reportsLoadFailed;

  /// No description provided for @reportsNoData.
  ///
  /// In en, this message translates to:
  /// **'No data for the selected period'**
  String get reportsNoData;

  /// No description provided for @reportsTotalRevenue.
  ///
  /// In en, this message translates to:
  /// **'Total Revenue'**
  String get reportsTotalRevenue;

  /// No description provided for @reportsTotalExpenses.
  ///
  /// In en, this message translates to:
  /// **'Total Expenses'**
  String get reportsTotalExpenses;

  /// No description provided for @reportsNetProfit.
  ///
  /// In en, this message translates to:
  /// **'Net Profit'**
  String get reportsNetProfit;

  /// No description provided for @reportsTotalReceipts.
  ///
  /// In en, this message translates to:
  /// **'Total Receipts'**
  String get reportsTotalReceipts;

  /// No description provided for @reportsDeliveredReceipts.
  ///
  /// In en, this message translates to:
  /// **'Delivered'**
  String get reportsDeliveredReceipts;

  /// No description provided for @reportsActiveReceipts.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get reportsActiveReceipts;

  /// No description provided for @reportsRejectedReceipts.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get reportsRejectedReceipts;

  /// No description provided for @reportsTotalDeposits.
  ///
  /// In en, this message translates to:
  /// **'Total Deposits'**
  String get reportsTotalDeposits;

  /// No description provided for @reportsPendingAmount.
  ///
  /// In en, this message translates to:
  /// **'Pending Collection'**
  String get reportsPendingAmount;

  /// No description provided for @reportsProfitMargin.
  ///
  /// In en, this message translates to:
  /// **'Profit Margin'**
  String get reportsProfitMargin;

  /// No description provided for @reportsAvgPerReceipt.
  ///
  /// In en, this message translates to:
  /// **'Avg per Receipt'**
  String get reportsAvgPerReceipt;

  /// No description provided for @reportsDeliveryRate.
  ///
  /// In en, this message translates to:
  /// **'Delivery Rate'**
  String get reportsDeliveryRate;

  /// No description provided for @reportsExpensesByCategory.
  ///
  /// In en, this message translates to:
  /// **'Expenses by Category'**
  String get reportsExpensesByCategory;

  /// No description provided for @reportsRevenueChart.
  ///
  /// In en, this message translates to:
  /// **'Revenue'**
  String get reportsRevenueChart;

  /// No description provided for @reportsExpensesChart.
  ///
  /// In en, this message translates to:
  /// **'Expenses'**
  String get reportsExpensesChart;

  /// No description provided for @reportsTopReceipts.
  ///
  /// In en, this message translates to:
  /// **'Top Receipts'**
  String get reportsTopReceipts;

  /// No description provided for @reportsStockValue.
  ///
  /// In en, this message translates to:
  /// **'Stock Value'**
  String get reportsStockValue;

  /// No description provided for @reportsLowStock.
  ///
  /// In en, this message translates to:
  /// **'Low Stock'**
  String get reportsLowStock;

  /// No description provided for @reportsOutOfStock.
  ///
  /// In en, this message translates to:
  /// **'Out of Stock'**
  String get reportsOutOfStock;

  /// No description provided for @reportsTotalSuppliers.
  ///
  /// In en, this message translates to:
  /// **'Suppliers'**
  String get reportsTotalSuppliers;

  /// No description provided for @reportsTotalDebt.
  ///
  /// In en, this message translates to:
  /// **'Total Debt'**
  String get reportsTotalDebt;

  /// No description provided for @reportsTotalOwed.
  ///
  /// In en, this message translates to:
  /// **'Total Owed'**
  String get reportsTotalOwed;

  /// No description provided for @reportsDuringPeriod.
  ///
  /// In en, this message translates to:
  /// **'During period'**
  String get reportsDuringPeriod;

  /// No description provided for @reportsProfit.
  ///
  /// In en, this message translates to:
  /// **'Profit'**
  String get reportsProfit;

  /// No description provided for @reportsLoss.
  ///
  /// In en, this message translates to:
  /// **'Loss'**
  String get reportsLoss;

  /// No description provided for @reportsOfRevenue.
  ///
  /// In en, this message translates to:
  /// **'Of revenue'**
  String get reportsOfRevenue;

  /// No description provided for @reportsReceiptDeliveredCount.
  ///
  /// In en, this message translates to:
  /// **'{count} receipts delivered'**
  String reportsReceiptDeliveredCount(Object count);

  /// No description provided for @reportsReceiptsDistribution.
  ///
  /// In en, this message translates to:
  /// **'Receipts Distribution'**
  String get reportsReceiptsDistribution;

  /// No description provided for @reportsNoReceiptsInPeriod.
  ///
  /// In en, this message translates to:
  /// **'No receipts in this period'**
  String get reportsNoReceiptsInPeriod;

  /// No description provided for @receiptStatusReceived.
  ///
  /// In en, this message translates to:
  /// **'Received'**
  String get receiptStatusReceived;

  /// No description provided for @receiptStatusInProgress.
  ///
  /// In en, this message translates to:
  /// **'In Progress'**
  String get receiptStatusInProgress;

  /// No description provided for @receiptStatusWaitingParts.
  ///
  /// In en, this message translates to:
  /// **'Waiting for Parts'**
  String get receiptStatusWaitingParts;

  /// No description provided for @receiptStatusReady.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get receiptStatusReady;

  /// No description provided for @receiptStatusDelivered.
  ///
  /// In en, this message translates to:
  /// **'Delivered'**
  String get receiptStatusDelivered;

  /// No description provided for @receiptStatusRejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get receiptStatusRejected;

  /// No description provided for @reportsReceiptsByStatus.
  ///
  /// In en, this message translates to:
  /// **'Receipts by Status'**
  String get reportsReceiptsByStatus;

  /// No description provided for @receiptStatusReceivedShort.
  ///
  /// In en, this message translates to:
  /// **'Received'**
  String get receiptStatusReceivedShort;

  /// No description provided for @receiptStatusInProgressShort.
  ///
  /// In en, this message translates to:
  /// **'Repair'**
  String get receiptStatusInProgressShort;

  /// No description provided for @receiptStatusWaitingPartsShort.
  ///
  /// In en, this message translates to:
  /// **'Waiting'**
  String get receiptStatusWaitingPartsShort;

  /// No description provided for @receiptStatusReadyShort.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get receiptStatusReadyShort;

  /// No description provided for @receiptStatusDeliveredShort.
  ///
  /// In en, this message translates to:
  /// **'Delivered'**
  String get receiptStatusDeliveredShort;

  /// No description provided for @receiptStatusRejectedShort.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get receiptStatusRejectedShort;

  /// No description provided for @reportsExpensesDistribution.
  ///
  /// In en, this message translates to:
  /// **'Expenses Distribution'**
  String get reportsExpensesDistribution;

  /// No description provided for @reportsNoExpensesInPeriod.
  ///
  /// In en, this message translates to:
  /// **'No expenses in this period'**
  String get reportsNoExpensesInPeriod;

  /// No description provided for @reportsOthers.
  ///
  /// In en, this message translates to:
  /// **'Others ({count})'**
  String reportsOthers(Object count);

  /// No description provided for @expenseCategoryRent.
  ///
  /// In en, this message translates to:
  /// **'Rent'**
  String get expenseCategoryRent;

  /// No description provided for @expenseCategorySalaries.
  ///
  /// In en, this message translates to:
  /// **'Salaries'**
  String get expenseCategorySalaries;

  /// No description provided for @expenseCategoryUtilities.
  ///
  /// In en, this message translates to:
  /// **'Utilities'**
  String get expenseCategoryUtilities;

  /// No description provided for @expenseCategoryInternet.
  ///
  /// In en, this message translates to:
  /// **'Internet'**
  String get expenseCategoryInternet;

  /// No description provided for @expenseCategoryPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get expenseCategoryPhone;

  /// No description provided for @expenseCategorySupplies.
  ///
  /// In en, this message translates to:
  /// **'Supplies'**
  String get expenseCategorySupplies;

  /// No description provided for @expenseCategoryTools.
  ///
  /// In en, this message translates to:
  /// **'Tools'**
  String get expenseCategoryTools;

  /// No description provided for @expenseCategoryMaintenance.
  ///
  /// In en, this message translates to:
  /// **'Maintenance'**
  String get expenseCategoryMaintenance;

  /// No description provided for @expenseCategoryMarketing.
  ///
  /// In en, this message translates to:
  /// **'Marketing'**
  String get expenseCategoryMarketing;

  /// No description provided for @expenseCategoryTransportation.
  ///
  /// In en, this message translates to:
  /// **'Transportation'**
  String get expenseCategoryTransportation;

  /// No description provided for @expenseCategoryTaxes.
  ///
  /// In en, this message translates to:
  /// **'Taxes'**
  String get expenseCategoryTaxes;

  /// No description provided for @expenseCategoryInsurance.
  ///
  /// In en, this message translates to:
  /// **'Insurance'**
  String get expenseCategoryInsurance;

  /// No description provided for @expenseCategoryTraining.
  ///
  /// In en, this message translates to:
  /// **'Training'**
  String get expenseCategoryTraining;

  /// No description provided for @expenseCategorySubscriptions.
  ///
  /// In en, this message translates to:
  /// **'Subscriptions'**
  String get expenseCategorySubscriptions;

  /// No description provided for @expenseCategoryCharity.
  ///
  /// In en, this message translates to:
  /// **'Charity'**
  String get expenseCategoryCharity;

  /// No description provided for @expenseCategoryOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get expenseCategoryOther;

  /// No description provided for @reportsItemsCount.
  ///
  /// In en, this message translates to:
  /// **'items'**
  String get reportsItemsCount;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navSales.
  ///
  /// In en, this message translates to:
  /// **'Sales'**
  String get navSales;

  /// No description provided for @navReceipts.
  ///
  /// In en, this message translates to:
  /// **'Receipts'**
  String get navReceipts;

  /// No description provided for @navRepairInventory.
  ///
  /// In en, this message translates to:
  /// **'Repair Inventory'**
  String get navRepairInventory;

  /// No description provided for @navSalesInventory.
  ///
  /// In en, this message translates to:
  /// **'Sales Inventory'**
  String get navSalesInventory;

  /// No description provided for @navExpenses.
  ///
  /// In en, this message translates to:
  /// **'Expenses'**
  String get navExpenses;

  /// No description provided for @navDelivery.
  ///
  /// In en, this message translates to:
  /// **'Delivery'**
  String get navDelivery;

  /// No description provided for @navReports.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get navReports;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @navSuppliers.
  ///
  /// In en, this message translates to:
  /// **'Suppliers'**
  String get navSuppliers;

  /// No description provided for @navSuppliersSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Purchase invoices, payments & returns'**
  String get navSuppliersSubtitle;

  /// No description provided for @navWallets.
  ///
  /// In en, this message translates to:
  /// **'Wallets & POS Machines'**
  String get navWallets;

  /// No description provided for @navWalletsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Vodafone Cash, InstaPay, Fawry & fees'**
  String get navWalletsSubtitle;

  /// No description provided for @navRecycleBin.
  ///
  /// In en, this message translates to:
  /// **'Recycle Bin'**
  String get navRecycleBin;

  /// No description provided for @navAdminPanel.
  ///
  /// In en, this message translates to:
  /// **'Admin Panel'**
  String get navAdminPanel;

  /// No description provided for @navAdminSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Manage workshops, subscriptions & modes'**
  String get navAdminSubtitle;

  /// No description provided for @appSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Shop & Repair Management'**
  String get appSubtitle;

  /// No description provided for @tooltipMenu.
  ///
  /// In en, this message translates to:
  /// **'Menu'**
  String get tooltipMenu;

  /// No description provided for @tooltipTheme.
  ///
  /// In en, this message translates to:
  /// **'Theme Settings'**
  String get tooltipTheme;

  /// No description provided for @tooltipLanguage.
  ///
  /// In en, this message translates to:
  /// **'Change Language'**
  String get tooltipLanguage;

  /// No description provided for @badgeNew.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get badgeNew;

  /// No description provided for @subExpired.
  ///
  /// In en, this message translates to:
  /// **'Subscription Expired'**
  String get subExpired;

  /// No description provided for @subLastDay.
  ///
  /// In en, this message translates to:
  /// **'Last Day'**
  String get subLastDay;

  /// No description provided for @subDaysLeft.
  ///
  /// In en, this message translates to:
  /// **'{days} days left'**
  String subDaysLeft(int days);

  /// No description provided for @updateAvailableTooltip.
  ///
  /// In en, this message translates to:
  /// **'New update available ({version})'**
  String updateAvailableTooltip(String version);

  /// No description provided for @homeWelcomeFallback.
  ///
  /// In en, this message translates to:
  /// **'Welcome'**
  String get homeWelcomeFallback;

  /// No description provided for @homeQuickActions.
  ///
  /// In en, this message translates to:
  /// **'Quick Actions'**
  String get homeQuickActions;

  /// No description provided for @homeModeMaintenance.
  ///
  /// In en, this message translates to:
  /// **'Maintenance'**
  String get homeModeMaintenance;

  /// No description provided for @homeModeSales.
  ///
  /// In en, this message translates to:
  /// **'Sales'**
  String get homeModeSales;

  /// No description provided for @homeModeInventory.
  ///
  /// In en, this message translates to:
  /// **'Inventory'**
  String get homeModeInventory;

  /// No description provided for @homeAccountDisabledMsg.
  ///
  /// In en, this message translates to:
  /// **'Workshop account is currently disabled. Contact support.'**
  String get homeAccountDisabledMsg;

  /// No description provided for @homeSubExpiredMsg.
  ///
  /// In en, this message translates to:
  /// **'Your subscription has expired. Please contact support to renew.'**
  String get homeSubExpiredMsg;

  /// No description provided for @homeModeNotEnabledMsg.
  ///
  /// In en, this message translates to:
  /// **'{mode} mode is not enabled in your current plan.'**
  String homeModeNotEnabledMsg(String mode);

  /// No description provided for @homeBannerDisabledTitle.
  ///
  /// In en, this message translates to:
  /// **'Account Temporarily Disabled'**
  String get homeBannerDisabledTitle;

  /// No description provided for @homeBannerExpiredTitle.
  ///
  /// In en, this message translates to:
  /// **'Subscription Expired'**
  String get homeBannerExpiredTitle;

  /// No description provided for @homeBannerAlertTitle.
  ///
  /// In en, this message translates to:
  /// **'Subscription Alert'**
  String get homeBannerAlertTitle;

  /// No description provided for @homeBannerDisabledSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your account has been suspended by admin. Please contact us to reactivate.'**
  String get homeBannerDisabledSubtitle;

  /// No description provided for @homeBannerRenewSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Please renew your subscription to continue using all features.'**
  String get homeBannerRenewSubtitle;

  /// No description provided for @greetingMorning.
  ///
  /// In en, this message translates to:
  /// **'Good Morning 👋'**
  String get greetingMorning;

  /// No description provided for @greetingAfternoon.
  ///
  /// In en, this message translates to:
  /// **'Good Afternoon 👋'**
  String get greetingAfternoon;

  /// No description provided for @greetingEvening.
  ///
  /// In en, this message translates to:
  /// **'Good Evening 👋'**
  String get greetingEvening;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @settingsSectionShopAccount.
  ///
  /// In en, this message translates to:
  /// **'Shop & Account'**
  String get settingsSectionShopAccount;

  /// No description provided for @settingsShopInfoTitle.
  ///
  /// In en, this message translates to:
  /// **'Workshop / Shop Info'**
  String get settingsShopInfoTitle;

  /// No description provided for @settingsShopInfoSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Name, phone, address & logo'**
  String get settingsShopInfoSubtitle;

  /// No description provided for @settingsSubscriptionTitle.
  ///
  /// In en, this message translates to:
  /// **'Subscription & Activation'**
  String get settingsSubscriptionTitle;

  /// No description provided for @settingsSubscriptionSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Subscription status & days left'**
  String get settingsSubscriptionSubtitle;

  /// No description provided for @settingsTeamTitle.
  ///
  /// In en, this message translates to:
  /// **'Team & Staff Invitations'**
  String get settingsTeamTitle;

  /// No description provided for @settingsTeamSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Manage workshop join invitations'**
  String get settingsTeamSubtitle;

  /// No description provided for @settingsWhatsappTitle.
  ///
  /// In en, this message translates to:
  /// **'WhatsApp Settings'**
  String get settingsWhatsappTitle;

  /// No description provided for @settingsWhatsappSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Number & customer message templates'**
  String get settingsWhatsappSubtitle;

  /// No description provided for @settingsSectionAppData.
  ///
  /// In en, this message translates to:
  /// **'App & Data'**
  String get settingsSectionAppData;

  /// No description provided for @settingsThemeTitle.
  ///
  /// In en, this message translates to:
  /// **'Appearance & Theme'**
  String get settingsThemeTitle;

  /// No description provided for @settingsThemeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Colors & light / dark mode'**
  String get settingsThemeSubtitle;

  /// No description provided for @settingsLanguageTitle.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguageTitle;

  /// No description provided for @settingsLanguageSubtitle.
  ///
  /// In en, this message translates to:
  /// **'العربية / English'**
  String get settingsLanguageSubtitle;

  /// No description provided for @settingsSecurityTitle.
  ///
  /// In en, this message translates to:
  /// **'Security & Lock'**
  String get settingsSecurityTitle;

  /// No description provided for @settingsSecuritySubtitle.
  ///
  /// In en, this message translates to:
  /// **'PIN code & biometrics'**
  String get settingsSecuritySubtitle;

  /// No description provided for @settingsBackupTitle.
  ///
  /// In en, this message translates to:
  /// **'Backup & Sync'**
  String get settingsBackupTitle;

  /// No description provided for @settingsBackupSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Save & restore your data in the cloud'**
  String get settingsBackupSubtitle;

  /// No description provided for @settingsUpdateTitle.
  ///
  /// In en, this message translates to:
  /// **'App Update'**
  String get settingsUpdateTitle;

  /// No description provided for @settingsUpdateSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Check for a new version & install it'**
  String get settingsUpdateSubtitle;

  /// No description provided for @settingsSectionAdmin.
  ///
  /// In en, this message translates to:
  /// **'Admin'**
  String get settingsSectionAdmin;

  /// No description provided for @settingsAdminDashboardTitle.
  ///
  /// In en, this message translates to:
  /// **'Admin Control Panel'**
  String get settingsAdminDashboardTitle;

  /// No description provided for @settingsAdminDashboardSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Manage workshops, subscriptions & modes'**
  String get settingsAdminDashboardSubtitle;

  /// No description provided for @settingsLogoutTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign Out'**
  String get settingsLogoutTitle;

  /// No description provided for @settingsShopNameUnset.
  ///
  /// In en, this message translates to:
  /// **'Workshop name not set'**
  String get settingsShopNameUnset;

  /// No description provided for @settingsTapToUpdateShop.
  ///
  /// In en, this message translates to:
  /// **'Tap to update workshop details'**
  String get settingsTapToUpdateShop;

  /// No description provided for @settingsLogoutConfirmContent.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to sign out?\nYou will need to sign in again to access your data.'**
  String get settingsLogoutConfirmContent;

  /// No description provided for @commonCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// No description provided for @settingsLogoutFailed.
  ///
  /// In en, this message translates to:
  /// **'Sign out failed: {error}'**
  String settingsLogoutFailed(String error);

  /// No description provided for @statsTodayReceipts.
  ///
  /// In en, this message translates to:
  /// **'Today\'s Receipts'**
  String get statsTodayReceipts;

  /// No description provided for @statsTodaySales.
  ///
  /// In en, this message translates to:
  /// **'Today\'s Sales'**
  String get statsTodaySales;

  /// No description provided for @quickActionPos.
  ///
  /// In en, this message translates to:
  /// **'POS'**
  String get quickActionPos;

  /// No description provided for @quickActionAddItem.
  ///
  /// In en, this message translates to:
  /// **'Add Item'**
  String get quickActionAddItem;

  /// No description provided for @quickActionAddExpense.
  ///
  /// In en, this message translates to:
  /// **'Add Expense'**
  String get quickActionAddExpense;

  /// No description provided for @quickActionSupplierInvoice.
  ///
  /// In en, this message translates to:
  /// **'Supplier Invoice'**
  String get quickActionSupplierInvoice;

  /// No description provided for @recentReceiptsTitle.
  ///
  /// In en, this message translates to:
  /// **'Recent Receipts'**
  String get recentReceiptsTitle;

  /// No description provided for @recentReceiptsViewAll.
  ///
  /// In en, this message translates to:
  /// **'View All'**
  String get recentReceiptsViewAll;

  /// No description provided for @recentReceiptsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No receipts yet'**
  String get recentReceiptsEmpty;

  /// No description provided for @lowStockGoodTitle.
  ///
  /// In en, this message translates to:
  /// **'Stock looks good'**
  String get lowStockGoodTitle;

  /// No description provided for @lowStockGoodSubtitle.
  ///
  /// In en, this message translates to:
  /// **'No low stock items right now'**
  String get lowStockGoodSubtitle;

  /// No description provided for @lowStockNoDetails.
  ///
  /// In en, this message translates to:
  /// **'No details to display'**
  String get lowStockNoDetails;

  /// No description provided for @lowStockRunningLowCount.
  ///
  /// In en, this message translates to:
  /// **'{count} running low'**
  String lowStockRunningLowCount(int count);

  /// No description provided for @lowStockOutOfStockCount.
  ///
  /// In en, this message translates to:
  /// **'{count} out of stock'**
  String lowStockOutOfStockCount(int count);

  /// No description provided for @lowStockOutBadge.
  ///
  /// In en, this message translates to:
  /// **'Out'**
  String get lowStockOutBadge;

  /// No description provided for @revenueChartTitle.
  ///
  /// In en, this message translates to:
  /// **'Last 7 Days Revenue'**
  String get revenueChartTitle;

  /// No description provided for @revenueChartAverage.
  ///
  /// In en, this message translates to:
  /// **'Average'**
  String get revenueChartAverage;

  /// No description provided for @revenueChartEmpty.
  ///
  /// In en, this message translates to:
  /// **'No revenue recorded'**
  String get revenueChartEmpty;

  /// No description provided for @dayMon.
  ///
  /// In en, this message translates to:
  /// **'Mon'**
  String get dayMon;

  /// No description provided for @dayTue.
  ///
  /// In en, this message translates to:
  /// **'Tue'**
  String get dayTue;

  /// No description provided for @dayWed.
  ///
  /// In en, this message translates to:
  /// **'Wed'**
  String get dayWed;

  /// No description provided for @dayThu.
  ///
  /// In en, this message translates to:
  /// **'Thu'**
  String get dayThu;

  /// No description provided for @dayFri.
  ///
  /// In en, this message translates to:
  /// **'Fri'**
  String get dayFri;

  /// No description provided for @daySat.
  ///
  /// In en, this message translates to:
  /// **'Sat'**
  String get daySat;

  /// No description provided for @daySun.
  ///
  /// In en, this message translates to:
  /// **'Sun'**
  String get daySun;

  /// No description provided for @languageInfoBanner.
  ///
  /// In en, this message translates to:
  /// **'Changes apply immediately — no restart required'**
  String get languageInfoBanner;

  /// No description provided for @languagePreviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get languagePreviewTitle;

  /// No description provided for @languagePreviewWelcome.
  ///
  /// In en, this message translates to:
  /// **'Welcome to TAKKA'**
  String get languagePreviewWelcome;

  /// No description provided for @languagePreviewSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Repair shop management system'**
  String get languagePreviewSubtitle;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
