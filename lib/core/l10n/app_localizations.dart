import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ml.dart';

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
    Locale('en'),
    Locale('ml'),
  ];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'AXIAL'**
  String get appName;

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'AXIAL Billing'**
  String get appTitle;

  /// No description provided for @login.
  ///
  /// In en, this message translates to:
  /// **'Login'**
  String get login;

  /// No description provided for @username.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get username;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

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

  /// No description provided for @dashboard.
  ///
  /// In en, this message translates to:
  /// **'Dashboard'**
  String get dashboard;

  /// No description provided for @sales.
  ///
  /// In en, this message translates to:
  /// **'Sales'**
  String get sales;

  /// No description provided for @newSale.
  ///
  /// In en, this message translates to:
  /// **'New Sale'**
  String get newSale;

  /// No description provided for @purchases.
  ///
  /// In en, this message translates to:
  /// **'Purchases'**
  String get purchases;

  /// No description provided for @newPurchase.
  ///
  /// In en, this message translates to:
  /// **'New Purchase'**
  String get newPurchase;

  /// No description provided for @items.
  ///
  /// In en, this message translates to:
  /// **'Items'**
  String get items;

  /// No description provided for @parties.
  ///
  /// In en, this message translates to:
  /// **'Parties'**
  String get parties;

  /// No description provided for @reports.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get reports;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @users.
  ///
  /// In en, this message translates to:
  /// **'Users'**
  String get users;

  /// No description provided for @backup.
  ///
  /// In en, this message translates to:
  /// **'Backup'**
  String get backup;

  /// No description provided for @ownerTools.
  ///
  /// In en, this message translates to:
  /// **'Owner Tools'**
  String get ownerTools;

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @thisMonth.
  ///
  /// In en, this message translates to:
  /// **'This Month'**
  String get thisMonth;

  /// No description provided for @total.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get total;

  /// No description provided for @date.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get date;

  /// No description provided for @name.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get name;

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

  /// No description provided for @error.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get error;

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @english.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get english;

  /// No description provided for @malayalam.
  ///
  /// In en, this message translates to:
  /// **'Malayalam'**
  String get malayalam;

  /// No description provided for @errInvalidLogin.
  ///
  /// In en, this message translates to:
  /// **'Invalid username or password.'**
  String get errInvalidLogin;

  /// No description provided for @errUserDisabled.
  ///
  /// In en, this message translates to:
  /// **'This account is disabled.'**
  String get errUserDisabled;

  /// No description provided for @errNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'You are not allowed to do this.'**
  String get errNotAllowed;

  /// No description provided for @errRequired.
  ///
  /// In en, this message translates to:
  /// **'{field} is required.'**
  String errRequired(String field);

  /// No description provided for @errPasswordShort.
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 6 characters.'**
  String get errPasswordShort;

  /// No description provided for @errPasswordMismatch.
  ///
  /// In en, this message translates to:
  /// **'The passwords do not match.'**
  String get errPasswordMismatch;

  /// No description provided for @errInvalidGstin.
  ///
  /// In en, this message translates to:
  /// **'GSTIN is not valid for the selected state.'**
  String get errInvalidGstin;

  /// No description provided for @errInvalidHsn.
  ///
  /// In en, this message translates to:
  /// **'HSN must have 4, 6 or 8 digits.'**
  String get errInvalidHsn;

  /// No description provided for @errDuplicateBarcode.
  ///
  /// In en, this message translates to:
  /// **'This barcode is already used by {item}.'**
  String errDuplicateBarcode(String item);

  /// No description provided for @errNotEnoughStock.
  ///
  /// In en, this message translates to:
  /// **'Not enough stock for {item}.'**
  String errNotEnoughStock(String item);

  /// No description provided for @errNoLines.
  ///
  /// In en, this message translates to:
  /// **'Add at least one item.'**
  String get errNoLines;

  /// No description provided for @errQtyZero.
  ///
  /// In en, this message translates to:
  /// **'Quantity must be more than zero.'**
  String get errQtyZero;

  /// No description provided for @errDiscountTooHigh.
  ///
  /// In en, this message translates to:
  /// **'Discount cannot be more than the line amount.'**
  String get errDiscountTooHigh;

  /// No description provided for @errCompanySetup.
  ///
  /// In en, this message translates to:
  /// **'Complete the company setup first.'**
  String get errCompanySetup;

  /// No description provided for @errFutureDate.
  ///
  /// In en, this message translates to:
  /// **'The date cannot be in the future.'**
  String get errFutureDate;

  /// No description provided for @errBackdate.
  ///
  /// In en, this message translates to:
  /// **'You cannot use a date this old.'**
  String get errBackdate;

  /// No description provided for @errClockWrong.
  ///
  /// In en, this message translates to:
  /// **'The computer date looks wrong. Please check it.'**
  String get errClockWrong;

  /// No description provided for @errInvoiceCancelled.
  ///
  /// In en, this message translates to:
  /// **'This document is already cancelled.'**
  String get errInvoiceCancelled;

  /// No description provided for @errCancelStockSold.
  ///
  /// In en, this message translates to:
  /// **'Cannot cancel: stock of {item} has already been sold.'**
  String errCancelStockSold(String item);

  /// No description provided for @errBackupFailed.
  ///
  /// In en, this message translates to:
  /// **'Backup failed: {reason}'**
  String errBackupFailed(String reason);

  /// No description provided for @errRestoreInvalid.
  ///
  /// In en, this message translates to:
  /// **'This file is not a valid AXIAL backup.'**
  String get errRestoreInvalid;

  /// No description provided for @errRestoreNewer.
  ///
  /// In en, this message translates to:
  /// **'This backup is from a newer version of the app.'**
  String get errRestoreNewer;

  /// No description provided for @errPrintFailed.
  ///
  /// In en, this message translates to:
  /// **'Printing failed: {reason}'**
  String errPrintFailed(String reason);

  /// No description provided for @errPrinterMissing.
  ///
  /// In en, this message translates to:
  /// **'Printer {name} was not found. Choose another printer.'**
  String errPrinterMissing(String name);

  /// No description provided for @errBarcodeNotFound.
  ///
  /// In en, this message translates to:
  /// **'Barcode not found.'**
  String get errBarcodeNotFound;

  /// No description provided for @errAlreadyRunning.
  ///
  /// In en, this message translates to:
  /// **'AXIAL is already running on this computer.'**
  String get errAlreadyRunning;

  /// No description provided for @errUnexpected.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Nothing was saved. Please try again.'**
  String get errUnexpected;

  /// No description provided for @infoSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved.'**
  String get infoSaved;

  /// No description provided for @infoBackupDone.
  ///
  /// In en, this message translates to:
  /// **'Backup saved: {file}'**
  String infoBackupDone(String file);

  /// No description provided for @errTooManyLogins.
  ///
  /// In en, this message translates to:
  /// **'Too many failed login attempts. Try again in {seconds} seconds.'**
  String errTooManyLogins(String seconds);

  /// No description provided for @errInvalidUsername.
  ///
  /// In en, this message translates to:
  /// **'Username must be 3 to 30 characters (letters, digits, dot, dash, underscore).'**
  String get errInvalidUsername;

  /// No description provided for @errDuplicateUsername.
  ///
  /// In en, this message translates to:
  /// **'This username is already taken.'**
  String get errDuplicateUsername;

  /// No description provided for @errPasswordLong.
  ///
  /// In en, this message translates to:
  /// **'Password must be at most 64 characters.'**
  String get errPasswordLong;

  /// No description provided for @errInvalidOldPassword.
  ///
  /// In en, this message translates to:
  /// **'Current password is incorrect.'**
  String get errInvalidOldPassword;

  /// No description provided for @errCannotDisableSelf.
  ///
  /// In en, this message translates to:
  /// **'You cannot disable your own account.'**
  String get errCannotDisableSelf;

  /// No description provided for @errLastAdmin.
  ///
  /// In en, this message translates to:
  /// **'The last active admin cannot be disabled.'**
  String get errLastAdmin;

  /// No description provided for @errNameTooLong.
  ///
  /// In en, this message translates to:
  /// **'Name must be at most 100 characters.'**
  String get errNameTooLong;

  /// No description provided for @loginSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in to continue'**
  String get loginSubtitle;

  /// No description provided for @showPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get showPassword;

  /// No description provided for @hidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get hidePassword;

  /// No description provided for @firstRunTitle.
  ///
  /// In en, this message translates to:
  /// **'First-Time Setup'**
  String get firstRunTitle;

  /// No description provided for @firstRunSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Create the administrator account to begin.'**
  String get firstRunSubtitle;

  /// No description provided for @fullName.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get fullName;

  /// No description provided for @confirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm password'**
  String get confirmPassword;

  /// No description provided for @createAdmin.
  ///
  /// In en, this message translates to:
  /// **'Create Admin Account'**
  String get createAdmin;

  /// No description provided for @changePasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Change Password'**
  String get changePasswordTitle;

  /// No description provided for @changePasswordRequired.
  ///
  /// In en, this message translates to:
  /// **'You must change your password before continuing.'**
  String get changePasswordRequired;

  /// No description provided for @oldPassword.
  ///
  /// In en, this message translates to:
  /// **'Current password'**
  String get oldPassword;

  /// No description provided for @newPassword.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get newPassword;

  /// No description provided for @updatePassword.
  ///
  /// In en, this message translates to:
  /// **'Update Password'**
  String get updatePassword;

  /// No description provided for @logout.
  ///
  /// In en, this message translates to:
  /// **'Logout'**
  String get logout;

  /// No description provided for @notAllowedTitle.
  ///
  /// In en, this message translates to:
  /// **'Not Allowed'**
  String get notAllowedTitle;

  /// No description provided for @notAllowedMessage.
  ///
  /// In en, this message translates to:
  /// **'You do not have permission to view this page.'**
  String get notAllowedMessage;

  /// No description provided for @backToDashboard.
  ///
  /// In en, this message translates to:
  /// **'Back to Dashboard'**
  String get backToDashboard;

  /// No description provided for @addUser.
  ///
  /// In en, this message translates to:
  /// **'Add User'**
  String get addUser;

  /// No description provided for @resetPassword.
  ///
  /// In en, this message translates to:
  /// **'Reset Password'**
  String get resetPassword;

  /// No description provided for @disableUser.
  ///
  /// In en, this message translates to:
  /// **'Disable'**
  String get disableUser;

  /// No description provided for @enableUser.
  ///
  /// In en, this message translates to:
  /// **'Enable'**
  String get enableUser;

  /// No description provided for @role.
  ///
  /// In en, this message translates to:
  /// **'Role'**
  String get role;

  /// No description provided for @roleOwner.
  ///
  /// In en, this message translates to:
  /// **'Owner'**
  String get roleOwner;

  /// No description provided for @roleAdmin.
  ///
  /// In en, this message translates to:
  /// **'Admin'**
  String get roleAdmin;

  /// No description provided for @roleUser.
  ///
  /// In en, this message translates to:
  /// **'User'**
  String get roleUser;

  /// No description provided for @status.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get status;

  /// No description provided for @active.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get active;

  /// No description provided for @inactive.
  ///
  /// In en, this message translates to:
  /// **'Inactive'**
  String get inactive;

  /// No description provided for @lastLogin.
  ///
  /// In en, this message translates to:
  /// **'Last Login'**
  String get lastLogin;

  /// No description provided for @never.
  ///
  /// In en, this message translates to:
  /// **'Never'**
  String get never;

  /// No description provided for @actions.
  ///
  /// In en, this message translates to:
  /// **'Actions'**
  String get actions;

  /// No description provided for @noUsersFound.
  ///
  /// In en, this message translates to:
  /// **'No users found.'**
  String get noUsersFound;

  /// No description provided for @userCreated.
  ///
  /// In en, this message translates to:
  /// **'User created.'**
  String get userCreated;

  /// No description provided for @passwordResetDone.
  ///
  /// In en, this message translates to:
  /// **'Password reset. User must change it at next login.'**
  String get passwordResetDone;

  /// No description provided for @userEnabled.
  ///
  /// In en, this message translates to:
  /// **'User enabled.'**
  String get userEnabled;

  /// No description provided for @userDisabled.
  ///
  /// In en, this message translates to:
  /// **'User disabled.'**
  String get userDisabled;

  /// No description provided for @errInvalidState.
  ///
  /// In en, this message translates to:
  /// **'Please select a valid state.'**
  String get errInvalidState;

  /// No description provided for @errLogoTooLarge.
  ///
  /// In en, this message translates to:
  /// **'Logo file must be 1 MB or smaller.'**
  String get errLogoTooLarge;

  /// No description provided for @errLogoType.
  ///
  /// In en, this message translates to:
  /// **'Logo must be a PNG or JPG image.'**
  String get errLogoType;

  /// No description provided for @errDuplicateTaxRate.
  ///
  /// In en, this message translates to:
  /// **'An active tax rate with this percentage already exists.'**
  String get errDuplicateTaxRate;

  /// No description provided for @errLastTaxRate.
  ///
  /// In en, this message translates to:
  /// **'The last active tax rate cannot be disabled.'**
  String get errLastTaxRate;

  /// No description provided for @errInvalidPrefix.
  ///
  /// In en, this message translates to:
  /// **'Prefix must be 1 to 10 characters (A-Z, 0-9, or -).'**
  String get errInvalidPrefix;

  /// No description provided for @errUnknownSetting.
  ///
  /// In en, this message translates to:
  /// **'Unknown setting key.'**
  String get errUnknownSetting;

  /// No description provided for @errInvalidSettingValue.
  ///
  /// In en, this message translates to:
  /// **'Invalid value for this setting.'**
  String get errInvalidSettingValue;

  /// No description provided for @errInvalidPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone must have 10 to 15 digits.'**
  String get errInvalidPhone;

  /// No description provided for @errInvalidEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address.'**
  String get errInvalidEmail;

  /// No description provided for @errTextTooLong.
  ///
  /// In en, this message translates to:
  /// **'{field} must be at most 500 characters.'**
  String errTextTooLong(String field);

  /// No description provided for @settingsTabCompany.
  ///
  /// In en, this message translates to:
  /// **'Company'**
  String get settingsTabCompany;

  /// No description provided for @settingsTabTaxRates.
  ///
  /// In en, this message translates to:
  /// **'Tax Rates'**
  String get settingsTabTaxRates;

  /// No description provided for @settingsTabRules.
  ///
  /// In en, this message translates to:
  /// **'Rules'**
  String get settingsTabRules;

  /// No description provided for @settingsTabNumbering.
  ///
  /// In en, this message translates to:
  /// **'Numbering'**
  String get settingsTabNumbering;

  /// No description provided for @settingsTabPrinters.
  ///
  /// In en, this message translates to:
  /// **'Printers'**
  String get settingsTabPrinters;

  /// No description provided for @settingsTabLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsTabLanguage;

  /// No description provided for @companyName.
  ///
  /// In en, this message translates to:
  /// **'Company name'**
  String get companyName;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @stateLabel.
  ///
  /// In en, this message translates to:
  /// **'State'**
  String get stateLabel;

  /// No description provided for @gstin.
  ///
  /// In en, this message translates to:
  /// **'GSTIN (optional)'**
  String get gstin;

  /// No description provided for @gstinValid.
  ///
  /// In en, this message translates to:
  /// **'Valid GSTIN'**
  String get gstinValid;

  /// No description provided for @gstinInvalidHint.
  ///
  /// In en, this message translates to:
  /// **'Must be 15 characters starting with the selected state code.'**
  String get gstinInvalidHint;

  /// No description provided for @invoiceFooter.
  ///
  /// In en, this message translates to:
  /// **'Invoice footer'**
  String get invoiceFooter;

  /// No description provided for @companyLogo.
  ///
  /// In en, this message translates to:
  /// **'Company logo'**
  String get companyLogo;

  /// No description provided for @chooseLogo.
  ///
  /// In en, this message translates to:
  /// **'Choose Logo'**
  String get chooseLogo;

  /// No description provided for @clearLogo.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clearLogo;

  /// No description provided for @noLogoSelected.
  ///
  /// In en, this message translates to:
  /// **'No logo selected'**
  String get noLogoSelected;

  /// No description provided for @addTaxRate.
  ///
  /// In en, this message translates to:
  /// **'Add Tax Rate'**
  String get addTaxRate;

  /// No description provided for @editTaxRate.
  ///
  /// In en, this message translates to:
  /// **'Edit Tax Rate'**
  String get editTaxRate;

  /// No description provided for @taxRateName.
  ///
  /// In en, this message translates to:
  /// **'Tax name (leave blank for GST %)'**
  String get taxRateName;

  /// No description provided for @taxPercent.
  ///
  /// In en, this message translates to:
  /// **'Percentage (%)'**
  String get taxPercent;

  /// No description provided for @percent.
  ///
  /// In en, this message translates to:
  /// **'Percent'**
  String get percent;

  /// No description provided for @taxRateAdded.
  ///
  /// In en, this message translates to:
  /// **'Tax rate added.'**
  String get taxRateAdded;

  /// No description provided for @taxRateUpdated.
  ///
  /// In en, this message translates to:
  /// **'Tax rate updated.'**
  String get taxRateUpdated;

  /// No description provided for @taxRateEnabled.
  ///
  /// In en, this message translates to:
  /// **'Tax rate enabled.'**
  String get taxRateEnabled;

  /// No description provided for @taxRateDisabled.
  ///
  /// In en, this message translates to:
  /// **'Tax rate disabled.'**
  String get taxRateDisabled;

  /// No description provided for @pricesIncludeTax.
  ///
  /// In en, this message translates to:
  /// **'Prices include tax'**
  String get pricesIncludeTax;

  /// No description provided for @pricesIncludeTaxHelp.
  ///
  /// In en, this message translates to:
  /// **'Entered selling prices already include GST.'**
  String get pricesIncludeTaxHelp;

  /// No description provided for @allowNegativeStock.
  ///
  /// In en, this message translates to:
  /// **'Allow negative stock'**
  String get allowNegativeStock;

  /// No description provided for @allowNegativeStockHelp.
  ///
  /// In en, this message translates to:
  /// **'Allow saving a sale even when stock falls below zero.'**
  String get allowNegativeStockHelp;

  /// No description provided for @discountMode.
  ///
  /// In en, this message translates to:
  /// **'Line discount mode'**
  String get discountMode;

  /// No description provided for @discountModeHelp.
  ///
  /// In en, this message translates to:
  /// **'Choose how discounts are typed on each invoice line.'**
  String get discountModeHelp;

  /// No description provided for @discountPercent.
  ///
  /// In en, this message translates to:
  /// **'Percent (%)'**
  String get discountPercent;

  /// No description provided for @discountAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount (Rs)'**
  String get discountAmount;

  /// No description provided for @roundOff.
  ///
  /// In en, this message translates to:
  /// **'Round off invoice total'**
  String get roundOff;

  /// No description provided for @roundOffHelp.
  ///
  /// In en, this message translates to:
  /// **'Round final invoice grand total to the nearest rupee.'**
  String get roundOffHelp;

  /// No description provided for @purchaseByUser.
  ///
  /// In en, this message translates to:
  /// **'Allow Staff (User) to enter purchases'**
  String get purchaseByUser;

  /// No description provided for @purchaseByUserHelp.
  ///
  /// In en, this message translates to:
  /// **'Let User role accounts open New Purchase.'**
  String get purchaseByUserHelp;

  /// No description provided for @receiptWidthMm.
  ///
  /// In en, this message translates to:
  /// **'Thermal receipt width'**
  String get receiptWidthMm;

  /// No description provided for @receiptWidthHelp.
  ///
  /// In en, this message translates to:
  /// **'Paper roll width used for thermal receipts.'**
  String get receiptWidthHelp;

  /// No description provided for @receiptWidth58.
  ///
  /// In en, this message translates to:
  /// **'58 mm'**
  String get receiptWidth58;

  /// No description provided for @receiptWidth80.
  ///
  /// In en, this message translates to:
  /// **'80 mm'**
  String get receiptWidth80;

  /// No description provided for @idleLockMinutes.
  ///
  /// In en, this message translates to:
  /// **'Idle lock minutes (0 = off)'**
  String get idleLockMinutes;

  /// No description provided for @idleLockHelp.
  ///
  /// In en, this message translates to:
  /// **'Minutes of inactivity before locking (reserved for Phase 2).'**
  String get idleLockHelp;

  /// No description provided for @salesPrefix.
  ///
  /// In en, this message translates to:
  /// **'Sales prefix'**
  String get salesPrefix;

  /// No description provided for @purchasePrefix.
  ///
  /// In en, this message translates to:
  /// **'Purchase prefix'**
  String get purchasePrefix;

  /// No description provided for @salesNumberPreview.
  ///
  /// In en, this message translates to:
  /// **'Next sales number'**
  String get salesNumberPreview;

  /// No description provided for @purchaseNumberPreview.
  ///
  /// In en, this message translates to:
  /// **'Next purchase number'**
  String get purchaseNumberPreview;

  /// No description provided for @numberingApplyNote.
  ///
  /// In en, this message translates to:
  /// **'Prefix changes apply to the next newly created document.'**
  String get numberingApplyNote;

  /// No description provided for @invoicePrinter.
  ///
  /// In en, this message translates to:
  /// **'Default invoice printer (A4)'**
  String get invoicePrinter;

  /// No description provided for @receiptPrinter.
  ///
  /// In en, this message translates to:
  /// **'Default receipt printer (thermal)'**
  String get receiptPrinter;

  /// No description provided for @labelPrinter.
  ///
  /// In en, this message translates to:
  /// **'Default barcode label printer'**
  String get labelPrinter;

  /// No description provided for @printersNote.
  ///
  /// In en, this message translates to:
  /// **'Choose default Windows printers, thermal width, Save & Print format, and A4 label dimensions.'**
  String get printersNote;

  /// No description provided for @languageDescription.
  ///
  /// In en, this message translates to:
  /// **'Choose the display language for AXIAL screens.'**
  String get languageDescription;

  /// No description provided for @setupTitle.
  ///
  /// In en, this message translates to:
  /// **'Initial Store Setup'**
  String get setupTitle;

  /// No description provided for @setupStepCompany.
  ///
  /// In en, this message translates to:
  /// **'Company Details'**
  String get setupStepCompany;

  /// No description provided for @setupStepTaxAndRules.
  ///
  /// In en, this message translates to:
  /// **'Tax Rates & Rules'**
  String get setupStepTaxAndRules;

  /// No description provided for @setupStepNumberingAndLang.
  ///
  /// In en, this message translates to:
  /// **'Numbering & Language'**
  String get setupStepNumberingAndLang;

  /// No description provided for @setupStepCounter.
  ///
  /// In en, this message translates to:
  /// **'Step {current} of {total}'**
  String setupStepCounter(String current, String total);

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @finish.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get finish;

  /// No description provided for @finishLater.
  ///
  /// In en, this message translates to:
  /// **'Finish Later'**
  String get finishLater;

  /// No description provided for @brandingTitle.
  ///
  /// In en, this message translates to:
  /// **'Branding (Owner Only)'**
  String get brandingTitle;

  /// No description provided for @brandingAppName.
  ///
  /// In en, this message translates to:
  /// **'Application name'**
  String get brandingAppName;

  /// No description provided for @brandingAppLogo.
  ///
  /// In en, this message translates to:
  /// **'Application logo'**
  String get brandingAppLogo;

  /// No description provided for @brandingNote.
  ///
  /// In en, this message translates to:
  /// **'Displayed on the login screen and top bar across this installation.'**
  String get brandingNote;

  /// No description provided for @errDuplicateItemCode.
  ///
  /// In en, this message translates to:
  /// **'This item code is already used.'**
  String get errDuplicateItemCode;

  /// No description provided for @errPriceTooHigh.
  ///
  /// In en, this message translates to:
  /// **'Price cannot exceed 1,00,00,000.00.'**
  String get errPriceTooHigh;

  /// No description provided for @errQtyTooHigh.
  ///
  /// In en, this message translates to:
  /// **'Quantity cannot exceed 9,999,999.999.'**
  String get errQtyTooHigh;

  /// No description provided for @errNoteRequired.
  ///
  /// In en, this message translates to:
  /// **'A note is required.'**
  String get errNoteRequired;

  /// No description provided for @errWalkInProtected.
  ///
  /// In en, this message translates to:
  /// **'Walk-in Customer cannot be disabled or renamed.'**
  String get errWalkInProtected;

  /// No description provided for @errInvalidUnit.
  ///
  /// In en, this message translates to:
  /// **'Select a valid unit.'**
  String get errInvalidUnit;

  /// No description provided for @errItemNotFound.
  ///
  /// In en, this message translates to:
  /// **'Item not found.'**
  String get errItemNotFound;

  /// No description provided for @errPartyNotFound.
  ///
  /// In en, this message translates to:
  /// **'Party not found.'**
  String get errPartyNotFound;

  /// No description provided for @errBarcodeTooLong.
  ///
  /// In en, this message translates to:
  /// **'Barcode must be 1 to 40 characters.'**
  String get errBarcodeTooLong;

  /// No description provided for @errPriceNegative.
  ///
  /// In en, this message translates to:
  /// **'Price cannot be negative.'**
  String get errPriceNegative;

  /// No description provided for @errInvalidItemCode.
  ///
  /// In en, this message translates to:
  /// **'Item code must be at most 30 characters.'**
  String get errInvalidItemCode;

  /// No description provided for @errAmountTooHigh.
  ///
  /// In en, this message translates to:
  /// **'Amount exceeds the maximum allowed limit.'**
  String get errAmountTooHigh;

  /// No description provided for @errTooManyLines.
  ///
  /// In en, this message translates to:
  /// **'At most 200 items can be added to a document.'**
  String get errTooManyLines;

  /// No description provided for @errPartyNotCustomer.
  ///
  /// In en, this message translates to:
  /// **'Selected party is not a customer.'**
  String get errPartyNotCustomer;

  /// No description provided for @errInvalidPaymentMode.
  ///
  /// In en, this message translates to:
  /// **'Select a valid payment mode.'**
  String get errInvalidPaymentMode;

  /// No description provided for @errNotesTooLong.
  ///
  /// In en, this message translates to:
  /// **'Notes must be at most 500 characters.'**
  String get errNotesTooLong;

  /// No description provided for @errReasonRequired.
  ///
  /// In en, this message translates to:
  /// **'A reason (1 to 200 characters) is required.'**
  String get errReasonRequired;

  /// No description provided for @errDateOtherYear.
  ///
  /// In en, this message translates to:
  /// **'Edited document date must be in the same financial year.'**
  String get errDateOtherYear;

  /// No description provided for @errInvoiceNotFound.
  ///
  /// In en, this message translates to:
  /// **'Invoice not found.'**
  String get errInvoiceNotFound;

  /// No description provided for @addItem.
  ///
  /// In en, this message translates to:
  /// **'Add Item'**
  String get addItem;

  /// No description provided for @editItem.
  ///
  /// In en, this message translates to:
  /// **'Edit Item'**
  String get editItem;

  /// No description provided for @saveAndAddAnother.
  ///
  /// In en, this message translates to:
  /// **'Save & Add Another'**
  String get saveAndAddAnother;

  /// No description provided for @searchItemsHint.
  ///
  /// In en, this message translates to:
  /// **'Search items by name, code, or barcode...'**
  String get searchItemsHint;

  /// No description provided for @lowStockOnly.
  ///
  /// In en, this message translates to:
  /// **'Low stock'**
  String get lowStockOnly;

  /// No description provided for @showInactive.
  ///
  /// In en, this message translates to:
  /// **'Show inactive'**
  String get showInactive;

  /// No description provided for @lowStockBadge.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get lowStockBadge;

  /// No description provided for @noItemsFound.
  ///
  /// In en, this message translates to:
  /// **'No items found.'**
  String get noItemsFound;

  /// No description provided for @itemCode.
  ///
  /// In en, this message translates to:
  /// **'Item code (optional)'**
  String get itemCode;

  /// No description provided for @barcode.
  ///
  /// In en, this message translates to:
  /// **'Barcode (leave blank for AX...)'**
  String get barcode;

  /// No description provided for @generate.
  ///
  /// In en, this message translates to:
  /// **'Generate'**
  String get generate;

  /// No description provided for @hsnCode.
  ///
  /// In en, this message translates to:
  /// **'HSN code'**
  String get hsnCode;

  /// No description provided for @unitLabel.
  ///
  /// In en, this message translates to:
  /// **'Unit'**
  String get unitLabel;

  /// No description provided for @purchasePrice.
  ///
  /// In en, this message translates to:
  /// **'Purchase price'**
  String get purchasePrice;

  /// No description provided for @sellingPrice.
  ///
  /// In en, this message translates to:
  /// **'Selling price'**
  String get sellingPrice;

  /// No description provided for @mrpLabel.
  ///
  /// In en, this message translates to:
  /// **'MRP'**
  String get mrpLabel;

  /// No description provided for @taxRateLabel.
  ///
  /// In en, this message translates to:
  /// **'Tax rate'**
  String get taxRateLabel;

  /// No description provided for @openingStock.
  ///
  /// In en, this message translates to:
  /// **'Opening stock'**
  String get openingStock;

  /// No description provided for @reorderLevel.
  ///
  /// In en, this message translates to:
  /// **'Reorder level'**
  String get reorderLevel;

  /// No description provided for @stockLabel.
  ///
  /// In en, this message translates to:
  /// **'Stock'**
  String get stockLabel;

  /// No description provided for @adjustStock.
  ///
  /// In en, this message translates to:
  /// **'Adjust Stock'**
  String get adjustStock;

  /// No description provided for @stockHistory.
  ///
  /// In en, this message translates to:
  /// **'Stock History'**
  String get stockHistory;

  /// No description provided for @currentStock.
  ///
  /// In en, this message translates to:
  /// **'Current stock'**
  String get currentStock;

  /// No description provided for @newStock.
  ///
  /// In en, this message translates to:
  /// **'New stock'**
  String get newStock;

  /// No description provided for @noteLabel.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get noteLabel;

  /// No description provided for @stockIn.
  ///
  /// In en, this message translates to:
  /// **'In'**
  String get stockIn;

  /// No description provided for @stockOut.
  ///
  /// In en, this message translates to:
  /// **'Out'**
  String get stockOut;

  /// No description provided for @balanceLabel.
  ///
  /// In en, this message translates to:
  /// **'Balance'**
  String get balanceLabel;

  /// No description provided for @moveTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get moveTypeLabel;

  /// No description provided for @noMovementsFound.
  ///
  /// In en, this message translates to:
  /// **'No stock movements found.'**
  String get noMovementsFound;

  /// No description provided for @customersTab.
  ///
  /// In en, this message translates to:
  /// **'Customers'**
  String get customersTab;

  /// No description provided for @suppliersTab.
  ///
  /// In en, this message translates to:
  /// **'Suppliers'**
  String get suppliersTab;

  /// No description provided for @addParty.
  ///
  /// In en, this message translates to:
  /// **'Add Party'**
  String get addParty;

  /// No description provided for @editParty.
  ///
  /// In en, this message translates to:
  /// **'Edit Party'**
  String get editParty;

  /// No description provided for @partyType.
  ///
  /// In en, this message translates to:
  /// **'Party type'**
  String get partyType;

  /// No description provided for @partyCustomer.
  ///
  /// In en, this message translates to:
  /// **'Customer'**
  String get partyCustomer;

  /// No description provided for @partySupplier.
  ///
  /// In en, this message translates to:
  /// **'Supplier'**
  String get partySupplier;

  /// No description provided for @partyBoth.
  ///
  /// In en, this message translates to:
  /// **'Both'**
  String get partyBoth;

  /// No description provided for @searchPartiesHint.
  ///
  /// In en, this message translates to:
  /// **'Search by name or phone...'**
  String get searchPartiesHint;

  /// No description provided for @noPartiesFound.
  ///
  /// In en, this message translates to:
  /// **'No parties found.'**
  String get noPartiesFound;

  /// No description provided for @duplicatePhoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Duplicate Phone Number'**
  String get duplicatePhoneTitle;

  /// No description provided for @duplicatePhoneBody.
  ///
  /// In en, this message translates to:
  /// **'An active party with this phone number already exists ({names}). Save anyway?'**
  String duplicatePhoneBody(String names);

  /// No description provided for @saveAnyway.
  ///
  /// In en, this message translates to:
  /// **'Save Anyway'**
  String get saveAnyway;

  /// No description provided for @salesOpenSetup.
  ///
  /// In en, this message translates to:
  /// **'Open Setup'**
  String get salesOpenSetup;

  /// No description provided for @salesInvoiceNumber.
  ///
  /// In en, this message translates to:
  /// **'Invoice No.'**
  String get salesInvoiceNumber;

  /// No description provided for @salesCustomer.
  ///
  /// In en, this message translates to:
  /// **'Customer'**
  String get salesCustomer;

  /// No description provided for @salesSearchCustomerHint.
  ///
  /// In en, this message translates to:
  /// **'Search customer by name or phone...'**
  String get salesSearchCustomerHint;

  /// No description provided for @salesAddCustomerTooltip.
  ///
  /// In en, this message translates to:
  /// **'Add customer'**
  String get salesAddCustomerTooltip;

  /// No description provided for @salesSearchItemHint.
  ///
  /// In en, this message translates to:
  /// **'Search item by name, code, or scan barcode...'**
  String get salesSearchItemHint;

  /// No description provided for @salesGridNo.
  ///
  /// In en, this message translates to:
  /// **'No.'**
  String get salesGridNo;

  /// No description provided for @salesGridItem.
  ///
  /// In en, this message translates to:
  /// **'Item'**
  String get salesGridItem;

  /// No description provided for @salesGridHsn.
  ///
  /// In en, this message translates to:
  /// **'HSN'**
  String get salesGridHsn;

  /// No description provided for @salesGridQty.
  ///
  /// In en, this message translates to:
  /// **'Qty'**
  String get salesGridQty;

  /// No description provided for @salesGridUnit.
  ///
  /// In en, this message translates to:
  /// **'Unit'**
  String get salesGridUnit;

  /// No description provided for @salesGridRate.
  ///
  /// In en, this message translates to:
  /// **'Rate'**
  String get salesGridRate;

  /// No description provided for @salesGridDiscount.
  ///
  /// In en, this message translates to:
  /// **'Discount'**
  String get salesGridDiscount;

  /// No description provided for @salesGridTax.
  ///
  /// In en, this message translates to:
  /// **'Tax %'**
  String get salesGridTax;

  /// No description provided for @salesGridAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get salesGridAmount;

  /// No description provided for @salesRemoveLineTooltip.
  ///
  /// In en, this message translates to:
  /// **'Remove line'**
  String get salesRemoveLineTooltip;

  /// No description provided for @salesNoLinesHint.
  ///
  /// In en, this message translates to:
  /// **'Search or scan an item to add lines.'**
  String get salesNoLinesHint;

  /// No description provided for @salesSubtotal.
  ///
  /// In en, this message translates to:
  /// **'Subtotal'**
  String get salesSubtotal;

  /// No description provided for @salesDiscountTotal.
  ///
  /// In en, this message translates to:
  /// **'Discount'**
  String get salesDiscountTotal;

  /// No description provided for @salesTaxableTotal.
  ///
  /// In en, this message translates to:
  /// **'Taxable Value'**
  String get salesTaxableTotal;

  /// No description provided for @salesCgst.
  ///
  /// In en, this message translates to:
  /// **'CGST'**
  String get salesCgst;

  /// No description provided for @salesSgst.
  ///
  /// In en, this message translates to:
  /// **'SGST'**
  String get salesSgst;

  /// No description provided for @salesIgst.
  ///
  /// In en, this message translates to:
  /// **'IGST'**
  String get salesIgst;

  /// No description provided for @salesRoundOff.
  ///
  /// In en, this message translates to:
  /// **'Round Off'**
  String get salesRoundOff;

  /// No description provided for @salesGrandTotal.
  ///
  /// In en, this message translates to:
  /// **'Grand Total'**
  String get salesGrandTotal;

  /// No description provided for @salesPaymentMode.
  ///
  /// In en, this message translates to:
  /// **'Payment Mode'**
  String get salesPaymentMode;

  /// No description provided for @salesPayCash.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get salesPayCash;

  /// No description provided for @salesPayUpi.
  ///
  /// In en, this message translates to:
  /// **'UPI'**
  String get salesPayUpi;

  /// No description provided for @salesPayCard.
  ///
  /// In en, this message translates to:
  /// **'Card'**
  String get salesPayCard;

  /// No description provided for @salesPayCredit.
  ///
  /// In en, this message translates to:
  /// **'Credit'**
  String get salesPayCredit;

  /// No description provided for @salesNotesLabel.
  ///
  /// In en, this message translates to:
  /// **'Notes (optional)'**
  String get salesNotesLabel;

  /// No description provided for @salesSaveBtn.
  ///
  /// In en, this message translates to:
  /// **'Save (F5)'**
  String get salesSaveBtn;

  /// No description provided for @salesSaveAndPrintBtn.
  ///
  /// In en, this message translates to:
  /// **'Save & Print (F8)'**
  String get salesSaveAndPrintBtn;

  /// No description provided for @salesPrintLaterTooltip.
  ///
  /// In en, this message translates to:
  /// **'Save invoice and print immediately (F8)'**
  String get salesPrintLaterTooltip;

  /// No description provided for @salesClearBtn.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get salesClearBtn;

  /// No description provided for @salesClearTitle.
  ///
  /// In en, this message translates to:
  /// **'Clear Invoice?'**
  String get salesClearTitle;

  /// No description provided for @salesClearConfirm.
  ///
  /// In en, this message translates to:
  /// **'Discard the current invoice lines and start over?'**
  String get salesClearConfirm;

  /// No description provided for @salesClockWarningTitle.
  ///
  /// In en, this message translates to:
  /// **'Clock Warning'**
  String get salesClockWarningTitle;

  /// No description provided for @salesClockWarningConfirm.
  ///
  /// In en, this message translates to:
  /// **'The computer date is earlier than the latest saved invoice. Save anyway?'**
  String get salesClockWarningConfirm;

  /// No description provided for @salesSavedWithNo.
  ///
  /// In en, this message translates to:
  /// **'Saved {number}.'**
  String salesSavedWithNo(String number);

  /// No description provided for @salesEditingTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Invoice {number}'**
  String salesEditingTitle(String number);

  /// No description provided for @salesStatusAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get salesStatusAll;

  /// No description provided for @salesStatusCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get salesStatusCancelled;

  /// No description provided for @salesFromDate.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get salesFromDate;

  /// No description provided for @salesToDate.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get salesToDate;

  /// No description provided for @salesListSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search invoice number or customer...'**
  String get salesListSearchHint;

  /// No description provided for @salesViewAction.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get salesViewAction;

  /// No description provided for @salesPrintAction.
  ///
  /// In en, this message translates to:
  /// **'Print'**
  String get salesPrintAction;

  /// No description provided for @salesCancelInvoiceTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancel Invoice'**
  String get salesCancelInvoiceTitle;

  /// No description provided for @salesCancelReasonLabel.
  ///
  /// In en, this message translates to:
  /// **'Cancellation reason'**
  String get salesCancelReasonLabel;

  /// No description provided for @salesCancelInvoiceConfirm.
  ///
  /// In en, this message translates to:
  /// **'Cancel Invoice'**
  String get salesCancelInvoiceConfirm;

  /// No description provided for @salesCancelledDone.
  ///
  /// In en, this message translates to:
  /// **'Invoice cancelled.'**
  String get salesCancelledDone;

  /// No description provided for @salesDetailTitle.
  ///
  /// In en, this message translates to:
  /// **'Invoice Details'**
  String get salesDetailTitle;

  /// No description provided for @salesNoInvoicesFound.
  ///
  /// In en, this message translates to:
  /// **'No invoices found.'**
  String get salesNoInvoicesFound;

  /// No description provided for @salesListFooterCount.
  ///
  /// In en, this message translates to:
  /// **'{count} invoices'**
  String salesListFooterCount(String count);

  /// No description provided for @salesListActiveTotal.
  ///
  /// In en, this message translates to:
  /// **'Active total: {amount}'**
  String salesListActiveTotal(String amount);

  /// No description provided for @salesListLatest200.
  ///
  /// In en, this message translates to:
  /// **'Showing the latest 200'**
  String get salesListLatest200;

  /// No description provided for @salesStockLineHint.
  ///
  /// In en, this message translates to:
  /// **'Stock: {qty}'**
  String salesStockLineHint(String qty);

  /// No description provided for @salesStateBadge.
  ///
  /// In en, this message translates to:
  /// **'State: {state}'**
  String salesStateBadge(String state);

  /// No description provided for @errPartyNotSupplier.
  ///
  /// In en, this message translates to:
  /// **'Selected party is not a supplier.'**
  String get errPartyNotSupplier;

  /// No description provided for @errSupplierInvoiceRequired.
  ///
  /// In en, this message translates to:
  /// **'Supplier invoice number (1 to 30 characters) is required.'**
  String get errSupplierInvoiceRequired;

  /// No description provided for @errEditStockSold.
  ///
  /// In en, this message translates to:
  /// **'Cannot save: stock of {item} would go below zero.'**
  String errEditStockSold(String item);

  /// No description provided for @purchasesTitle.
  ///
  /// In en, this message translates to:
  /// **'Purchases'**
  String get purchasesTitle;

  /// No description provided for @purchasesNewTitle.
  ///
  /// In en, this message translates to:
  /// **'New Purchase'**
  String get purchasesNewTitle;

  /// No description provided for @purchasesNewBtn.
  ///
  /// In en, this message translates to:
  /// **'New Purchase'**
  String get purchasesNewBtn;

  /// No description provided for @purchasesEditingTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Purchase {number}'**
  String purchasesEditingTitle(String number);

  /// No description provided for @purchasesEntryNoLabel.
  ///
  /// In en, this message translates to:
  /// **'Entry No'**
  String get purchasesEntryNoLabel;

  /// No description provided for @purchasesSupplierLabel.
  ///
  /// In en, this message translates to:
  /// **'Supplier'**
  String get purchasesSupplierLabel;

  /// No description provided for @purchasesSupplierHint.
  ///
  /// In en, this message translates to:
  /// **'Search supplier by name or phone...'**
  String get purchasesSupplierHint;

  /// No description provided for @purchasesAddSupplier.
  ///
  /// In en, this message translates to:
  /// **'Add Supplier'**
  String get purchasesAddSupplier;

  /// No description provided for @purchasesSupplierInvNoLabel.
  ///
  /// In en, this message translates to:
  /// **'Supplier Invoice No'**
  String get purchasesSupplierInvNoLabel;

  /// No description provided for @purchasesSupplierInvNoHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. INV-2026-042'**
  String get purchasesSupplierInvNoHint;

  /// No description provided for @purchasesItemSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Scan barcode or search item by name / code...'**
  String get purchasesItemSearchHint;

  /// No description provided for @purchasesCostRateColumn.
  ///
  /// In en, this message translates to:
  /// **'Cost rate'**
  String get purchasesCostRateColumn;

  /// No description provided for @purchasesCostLineHint.
  ///
  /// In en, this message translates to:
  /// **'Cost: {amount}'**
  String purchasesCostLineHint(String amount);

  /// No description provided for @purchasesUpdateItemPrices.
  ///
  /// In en, this message translates to:
  /// **'Update item purchase prices'**
  String get purchasesUpdateItemPrices;

  /// No description provided for @purchasesUpdateItemPricesEditNote.
  ///
  /// In en, this message translates to:
  /// **'Item purchase prices are unchanged when editing.'**
  String get purchasesUpdateItemPricesEditNote;

  /// No description provided for @purchasesDuplicateSupplierInvTitle.
  ///
  /// In en, this message translates to:
  /// **'Duplicate Supplier Invoice'**
  String get purchasesDuplicateSupplierInvTitle;

  /// No description provided for @purchasesDuplicateSupplierInvConfirm.
  ///
  /// In en, this message translates to:
  /// **'Supplier invoice {number} was already entered for {supplier}. Save anyway?'**
  String purchasesDuplicateSupplierInvConfirm(String number, String supplier);

  /// No description provided for @purchasesClearTitle.
  ///
  /// In en, this message translates to:
  /// **'Clear Purchase?'**
  String get purchasesClearTitle;

  /// No description provided for @purchasesClearConfirm.
  ///
  /// In en, this message translates to:
  /// **'Discard the current purchase lines and start over?'**
  String get purchasesClearConfirm;

  /// No description provided for @purchasesClockWarningConfirm.
  ///
  /// In en, this message translates to:
  /// **'The computer date is earlier than the latest saved purchase. Save anyway?'**
  String get purchasesClockWarningConfirm;

  /// No description provided for @purchasesListSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search entry no, supplier, or supplier invoice no...'**
  String get purchasesListSearchHint;

  /// No description provided for @purchasesCancelTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancel Purchase'**
  String get purchasesCancelTitle;

  /// No description provided for @purchasesCancelConfirm.
  ///
  /// In en, this message translates to:
  /// **'Cancel Purchase'**
  String get purchasesCancelConfirm;

  /// No description provided for @purchasesCancelledDone.
  ///
  /// In en, this message translates to:
  /// **'Purchase cancelled.'**
  String get purchasesCancelledDone;

  /// No description provided for @purchasesDetailTitle.
  ///
  /// In en, this message translates to:
  /// **'Purchase Details'**
  String get purchasesDetailTitle;

  /// No description provided for @purchasesNoPurchasesFound.
  ///
  /// In en, this message translates to:
  /// **'No purchases found.'**
  String get purchasesNoPurchasesFound;

  /// No description provided for @purchasesListFooterCount.
  ///
  /// In en, this message translates to:
  /// **'{count} purchases'**
  String purchasesListFooterCount(String count);

  /// No description provided for @purchasesSupplierNotFound.
  ///
  /// In en, this message translates to:
  /// **'No matching supplier found'**
  String get purchasesSupplierNotFound;

  /// No description provided for @errInvalidDateRange.
  ///
  /// In en, this message translates to:
  /// **'Choose a valid start and end date where start is not after end.'**
  String get errInvalidDateRange;

  /// No description provided for @errExportFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save the file. Check folder permissions and try again.'**
  String get errExportFailed;

  /// No description provided for @reportsTitle.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get reportsTitle;

  /// No description provided for @reportsSalesRegister.
  ///
  /// In en, this message translates to:
  /// **'Sales Register'**
  String get reportsSalesRegister;

  /// No description provided for @reportsPurchaseRegister.
  ///
  /// In en, this message translates to:
  /// **'Purchase Register'**
  String get reportsPurchaseRegister;

  /// No description provided for @reportsGstSummary.
  ///
  /// In en, this message translates to:
  /// **'GST Summary'**
  String get reportsGstSummary;

  /// No description provided for @reportsHsnSummary.
  ///
  /// In en, this message translates to:
  /// **'HSN Summary'**
  String get reportsHsnSummary;

  /// No description provided for @reportsSalesRegisterDesc.
  ///
  /// In en, this message translates to:
  /// **'Active sales invoices with customer GSTIN and tax breakup.'**
  String get reportsSalesRegisterDesc;

  /// No description provided for @reportsPurchaseRegisterDesc.
  ///
  /// In en, this message translates to:
  /// **'Active purchase entries with supplier bill numbers and input GST.'**
  String get reportsPurchaseRegisterDesc;

  /// No description provided for @reportsGstSummaryDesc.
  ///
  /// In en, this message translates to:
  /// **'Output tax vs input tax comparison across CGST, SGST, and IGST.'**
  String get reportsGstSummaryDesc;

  /// No description provided for @reportsHsnSummaryDesc.
  ///
  /// In en, this message translates to:
  /// **'Sales quantities, taxable totals, and GST grouped by HSN and rate.'**
  String get reportsHsnSummaryDesc;

  /// No description provided for @reportsColDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get reportsColDate;

  /// No description provided for @reportsColInvoiceNo.
  ///
  /// In en, this message translates to:
  /// **'Invoice no'**
  String get reportsColInvoiceNo;

  /// No description provided for @reportsColEntryNo.
  ///
  /// In en, this message translates to:
  /// **'Entry no'**
  String get reportsColEntryNo;

  /// No description provided for @reportsColCustomer.
  ///
  /// In en, this message translates to:
  /// **'Customer'**
  String get reportsColCustomer;

  /// No description provided for @reportsColSupplier.
  ///
  /// In en, this message translates to:
  /// **'Supplier'**
  String get reportsColSupplier;

  /// No description provided for @reportsColSupplierInvNo.
  ///
  /// In en, this message translates to:
  /// **'Supplier invoice no'**
  String get reportsColSupplierInvNo;

  /// No description provided for @reportsColGstin.
  ///
  /// In en, this message translates to:
  /// **'GSTIN'**
  String get reportsColGstin;

  /// No description provided for @reportsColTaxable.
  ///
  /// In en, this message translates to:
  /// **'Taxable'**
  String get reportsColTaxable;

  /// No description provided for @reportsColCgst.
  ///
  /// In en, this message translates to:
  /// **'CGST'**
  String get reportsColCgst;

  /// No description provided for @reportsColSgst.
  ///
  /// In en, this message translates to:
  /// **'SGST'**
  String get reportsColSgst;

  /// No description provided for @reportsColIgst.
  ///
  /// In en, this message translates to:
  /// **'IGST'**
  String get reportsColIgst;

  /// No description provided for @reportsColTotal.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get reportsColTotal;

  /// No description provided for @reportsColHead.
  ///
  /// In en, this message translates to:
  /// **'Head'**
  String get reportsColHead;

  /// No description provided for @reportsColOutputTax.
  ///
  /// In en, this message translates to:
  /// **'Output tax'**
  String get reportsColOutputTax;

  /// No description provided for @reportsColInputTax.
  ///
  /// In en, this message translates to:
  /// **'Input tax'**
  String get reportsColInputTax;

  /// No description provided for @reportsColNet.
  ///
  /// In en, this message translates to:
  /// **'Net'**
  String get reportsColNet;

  /// No description provided for @reportsColHsn.
  ///
  /// In en, this message translates to:
  /// **'HSN'**
  String get reportsColHsn;

  /// No description provided for @reportsColItems.
  ///
  /// In en, this message translates to:
  /// **'Items'**
  String get reportsColItems;

  /// No description provided for @reportsColUnit.
  ///
  /// In en, this message translates to:
  /// **'Unit'**
  String get reportsColUnit;

  /// No description provided for @reportsColTotalQty.
  ///
  /// In en, this message translates to:
  /// **'Total qty'**
  String get reportsColTotalQty;

  /// No description provided for @reportsColTaxRate.
  ///
  /// In en, this message translates to:
  /// **'Tax rate'**
  String get reportsColTaxRate;

  /// No description provided for @reportsColTotalTax.
  ///
  /// In en, this message translates to:
  /// **'Total tax'**
  String get reportsColTotalTax;

  /// No description provided for @reportsRangeToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get reportsRangeToday;

  /// No description provided for @reportsRangeThisMonth.
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get reportsRangeThisMonth;

  /// No description provided for @reportsRangeLastMonth.
  ///
  /// In en, this message translates to:
  /// **'Last month'**
  String get reportsRangeLastMonth;

  /// No description provided for @reportsRangeThisFy.
  ///
  /// In en, this message translates to:
  /// **'This financial year'**
  String get reportsRangeThisFy;

  /// No description provided for @reportsRangeCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get reportsRangeCustom;

  /// No description provided for @reportsShowBtn.
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get reportsShowBtn;

  /// No description provided for @reportsExportPdf.
  ///
  /// In en, this message translates to:
  /// **'Export PDF'**
  String get reportsExportPdf;

  /// No description provided for @reportsExportCsv.
  ///
  /// In en, this message translates to:
  /// **'Export CSV'**
  String get reportsExportCsv;

  /// No description provided for @reportsExportSuccess.
  ///
  /// In en, this message translates to:
  /// **'Exported {file}.'**
  String reportsExportSuccess(String file);

  /// No description provided for @reportsEmptyState.
  ///
  /// In en, this message translates to:
  /// **'No records found for this date range.'**
  String get reportsEmptyState;

  /// No description provided for @reportsOpenBtn.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get reportsOpenBtn;

  /// No description provided for @dashboardTitle.
  ///
  /// In en, this message translates to:
  /// **'Dashboard'**
  String get dashboardTitle;

  /// No description provided for @dashboardTodaySales.
  ///
  /// In en, this message translates to:
  /// **'Today sales'**
  String get dashboardTodaySales;

  /// No description provided for @dashboardMonthSales.
  ///
  /// In en, this message translates to:
  /// **'Month sales'**
  String get dashboardMonthSales;

  /// No description provided for @dashboardMonthPurchases.
  ///
  /// In en, this message translates to:
  /// **'Month purchases'**
  String get dashboardMonthPurchases;

  /// No description provided for @dashboardGrossProfit.
  ///
  /// In en, this message translates to:
  /// **'Gross profit (month)'**
  String get dashboardGrossProfit;

  /// No description provided for @dashboardMargin.
  ///
  /// In en, this message translates to:
  /// **'Margin %'**
  String get dashboardMargin;

  /// No description provided for @dashboardLowStockCount.
  ///
  /// In en, this message translates to:
  /// **'Low stock items'**
  String get dashboardLowStockCount;

  /// No description provided for @dashboardInvoicesCount.
  ///
  /// In en, this message translates to:
  /// **'{count} invoices'**
  String dashboardInvoicesCount(String count);

  /// No description provided for @dashboardLast7Days.
  ///
  /// In en, this message translates to:
  /// **'Last 7 days sales'**
  String get dashboardLast7Days;

  /// No description provided for @dashboardTopItems.
  ///
  /// In en, this message translates to:
  /// **'Top 5 items (this month)'**
  String get dashboardTopItems;

  /// No description provided for @dashboardLowStockList.
  ///
  /// In en, this message translates to:
  /// **'Low stock'**
  String get dashboardLowStockList;

  /// No description provided for @dashboardOpenItems.
  ///
  /// In en, this message translates to:
  /// **'Open Items'**
  String get dashboardOpenItems;

  /// No description provided for @dashboardRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get dashboardRefresh;

  /// No description provided for @dashboardNoSalesYet.
  ///
  /// In en, this message translates to:
  /// **'No sales recorded this month.'**
  String get dashboardNoSalesYet;

  /// No description provided for @dashboardAllStockOk.
  ///
  /// In en, this message translates to:
  /// **'All active items are above reorder level.'**
  String get dashboardAllStockOk;

  /// No description provided for @errTooManyRowsForPdf.
  ///
  /// In en, this message translates to:
  /// **'Too many rows for a PDF. Use CSV or choose a shorter date range.'**
  String get errTooManyRowsForPdf;

  /// No description provided for @errInvalidLabelSetting.
  ///
  /// In en, this message translates to:
  /// **'Label layout values are outside the allowed range.'**
  String get errInvalidLabelSetting;

  /// No description provided for @errLabelLayoutTooBig.
  ///
  /// In en, this message translates to:
  /// **'Label grid does not fit on an A4 page.'**
  String get errLabelLayoutTooBig;

  /// No description provided for @errTooManyLabels.
  ///
  /// In en, this message translates to:
  /// **'Too many labels requested (maximum 5,000 per sheet print).'**
  String get errTooManyLabels;

  /// No description provided for @errNoBarcodeItems.
  ///
  /// In en, this message translates to:
  /// **'None of the selected items have a barcode.'**
  String get errNoBarcodeItems;

  /// No description provided for @printAskEveryTime.
  ///
  /// In en, this message translates to:
  /// **'Ask every time (print dialog)'**
  String get printAskEveryTime;

  /// No description provided for @printPrinterNotFoundOption.
  ///
  /// In en, this message translates to:
  /// **'{name} (not found)'**
  String printPrinterNotFoundOption(String name);

  /// No description provided for @printRefreshPrinters.
  ///
  /// In en, this message translates to:
  /// **'Refresh printers'**
  String get printRefreshPrinters;

  /// No description provided for @printTestPrint.
  ///
  /// In en, this message translates to:
  /// **'Test print'**
  String get printTestPrint;

  /// No description provided for @printTestSuccess.
  ///
  /// In en, this message translates to:
  /// **'Test print sent.'**
  String get printTestSuccess;

  /// No description provided for @printReceiptWidth.
  ///
  /// In en, this message translates to:
  /// **'Receipt width'**
  String get printReceiptWidth;

  /// No description provided for @printReceipt58.
  ///
  /// In en, this message translates to:
  /// **'58 mm'**
  String get printReceipt58;

  /// No description provided for @printReceipt80.
  ///
  /// In en, this message translates to:
  /// **'80 mm'**
  String get printReceipt80;

  /// No description provided for @printAfterSaveType.
  ///
  /// In en, this message translates to:
  /// **'Save & Print default format'**
  String get printAfterSaveType;

  /// No description provided for @printFormatA4.
  ///
  /// In en, this message translates to:
  /// **'A4 invoice'**
  String get printFormatA4;

  /// No description provided for @printFormatReceipt.
  ///
  /// In en, this message translates to:
  /// **'Receipt'**
  String get printFormatReceipt;

  /// No description provided for @printLabelGridTitle.
  ///
  /// In en, this message translates to:
  /// **'Barcode label sheet (A4)'**
  String get printLabelGridTitle;

  /// No description provided for @printLabelColumns.
  ///
  /// In en, this message translates to:
  /// **'Columns'**
  String get printLabelColumns;

  /// No description provided for @printLabelRows.
  ///
  /// In en, this message translates to:
  /// **'Rows'**
  String get printLabelRows;

  /// No description provided for @printLabelWidthMm.
  ///
  /// In en, this message translates to:
  /// **'Label width (mm)'**
  String get printLabelWidthMm;

  /// No description provided for @printLabelHeightMm.
  ///
  /// In en, this message translates to:
  /// **'Label height (mm)'**
  String get printLabelHeightMm;

  /// No description provided for @printLabelMarginTopMm.
  ///
  /// In en, this message translates to:
  /// **'Top margin (mm)'**
  String get printLabelMarginTopMm;

  /// No description provided for @printLabelMarginLeftMm.
  ///
  /// In en, this message translates to:
  /// **'Left margin (mm)'**
  String get printLabelMarginLeftMm;

  /// No description provided for @printLabelGapXMm.
  ///
  /// In en, this message translates to:
  /// **'Horizontal gap (mm)'**
  String get printLabelGapXMm;

  /// No description provided for @printLabelGapYMm.
  ///
  /// In en, this message translates to:
  /// **'Vertical gap (mm)'**
  String get printLabelGapYMm;

  /// No description provided for @printResetLabelDefaults.
  ///
  /// In en, this message translates to:
  /// **'Reset to defaults'**
  String get printResetLabelDefaults;

  /// No description provided for @printInvoiceLanguage.
  ///
  /// In en, this message translates to:
  /// **'Invoice & receipt language'**
  String get printInvoiceLanguage;

  /// No description provided for @printInvoiceLanguageDesc.
  ///
  /// In en, this message translates to:
  /// **'Language printed on A4 tax invoices and thermal receipts.'**
  String get printInvoiceLanguageDesc;

  /// No description provided for @printPreviewBtn.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get printPreviewBtn;

  /// No description provided for @printPrintBtn.
  ///
  /// In en, this message translates to:
  /// **'Print'**
  String get printPrintBtn;

  /// No description provided for @printSaveAsPdfBtn.
  ///
  /// In en, this message translates to:
  /// **'Save as PDF'**
  String get printSaveAsPdfBtn;

  /// No description provided for @printUseDialogInstead.
  ///
  /// In en, this message translates to:
  /// **'Use print dialog'**
  String get printUseDialogInstead;

  /// No description provided for @printUseDialogPrompt.
  ///
  /// In en, this message translates to:
  /// **'Printer {name} was not found. Use the Windows print dialog instead?'**
  String printUseDialogPrompt(String name);

  /// No description provided for @printSavedButPrintFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Printing failed'**
  String get printSavedButPrintFailedTitle;

  /// No description provided for @printSavedButPrintFailedBody.
  ///
  /// In en, this message translates to:
  /// **'Invoice {invoiceNo} was saved. Printing failed: {reason}'**
  String printSavedButPrintFailedBody(String invoiceNo, String reason);

  /// No description provided for @printRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get printRetry;

  /// No description provided for @printSent.
  ///
  /// In en, this message translates to:
  /// **'Sent to printer.'**
  String get printSent;

  /// No description provided for @printPdfSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved {file}.'**
  String printPdfSaved(String file);

  /// No description provided for @labelsPrintBtn.
  ///
  /// In en, this message translates to:
  /// **'Print labels'**
  String get labelsPrintBtn;

  /// No description provided for @labelsDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Print barcode labels'**
  String get labelsDialogTitle;

  /// No description provided for @labelsCopiesColumn.
  ///
  /// In en, this message translates to:
  /// **'Copies'**
  String get labelsCopiesColumn;

  /// No description provided for @labelsCopiesEqStock.
  ///
  /// In en, this message translates to:
  /// **'Copies = stock'**
  String get labelsCopiesEqStock;

  /// No description provided for @labelsCopiesAllStock.
  ///
  /// In en, this message translates to:
  /// **'Set all copies = stock'**
  String get labelsCopiesAllStock;

  /// No description provided for @labelsPriceSource.
  ///
  /// In en, this message translates to:
  /// **'Price source'**
  String get labelsPriceSource;

  /// No description provided for @labelsSellingPrice.
  ///
  /// In en, this message translates to:
  /// **'Selling price'**
  String get labelsSellingPrice;

  /// No description provided for @labelsMrpPrice.
  ///
  /// In en, this message translates to:
  /// **'MRP'**
  String get labelsMrpPrice;

  /// No description provided for @labelsStartPosition.
  ///
  /// In en, this message translates to:
  /// **'Start position'**
  String get labelsStartPosition;

  /// No description provided for @labelsNoBarcodeWarning.
  ///
  /// In en, this message translates to:
  /// **'Skipped (no barcode): {items}'**
  String labelsNoBarcodeWarning(String items);

  /// No description provided for @itemsSelectAll.
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get itemsSelectAll;

  /// No description provided for @itemsAddWithBarcode.
  ///
  /// In en, this message translates to:
  /// **'Add item with this barcode'**
  String get itemsAddWithBarcode;

  /// No description provided for @errPrinterOffline.
  ///
  /// In en, this message translates to:
  /// **'Printer {name} is offline or not ready.'**
  String errPrinterOffline(String name);

  /// No description provided for @printPrinterOfflineOption.
  ///
  /// In en, this message translates to:
  /// **'{name} (offline)'**
  String printPrinterOfflineOption(String name);

  /// No description provided for @errBackupFolder.
  ///
  /// In en, this message translates to:
  /// **'Could not create or access the backup folder.'**
  String get errBackupFolder;

  /// No description provided for @errRestoreConfirm.
  ///
  /// In en, this message translates to:
  /// **'Type RESTORE in capitals to confirm.'**
  String get errRestoreConfirm;

  /// No description provided for @restoreCompletedToast.
  ///
  /// In en, this message translates to:
  /// **'Database restored from backup.'**
  String get restoreCompletedToast;

  /// No description provided for @restoreFailedToast.
  ///
  /// In en, this message translates to:
  /// **'Restore failed. Your previous data was kept.'**
  String get restoreFailedToast;

  /// No description provided for @backupTitle.
  ///
  /// In en, this message translates to:
  /// **'Backup & Restore'**
  String get backupTitle;

  /// No description provided for @backupNoBackupYet.
  ///
  /// In en, this message translates to:
  /// **'No backup yet'**
  String get backupNoBackupYet;

  /// No description provided for @backupLastBackupLabel.
  ///
  /// In en, this message translates to:
  /// **'Last successful backup'**
  String get backupLastBackupLabel;

  /// No description provided for @backupFolderLabel.
  ///
  /// In en, this message translates to:
  /// **'Backup folder'**
  String get backupFolderLabel;

  /// No description provided for @backupChooseFolder.
  ///
  /// In en, this message translates to:
  /// **'Choose folder'**
  String get backupChooseFolder;

  /// No description provided for @backupNowButton.
  ///
  /// In en, this message translates to:
  /// **'Back up now'**
  String get backupNowButton;

  /// No description provided for @backupUsbDrivesLabel.
  ///
  /// In en, this message translates to:
  /// **'Detected USB / drives'**
  String get backupUsbDrivesLabel;

  /// No description provided for @backupRestoreButton.
  ///
  /// In en, this message translates to:
  /// **'Restore from file'**
  String get backupRestoreButton;

  /// No description provided for @backupUnencryptedNote.
  ///
  /// In en, this message translates to:
  /// **'Backups are not encrypted. You can copy backup files to a USB drive or another PC — keep them in a safe place.'**
  String get backupUnencryptedNote;

  /// No description provided for @backupRecentTitle.
  ///
  /// In en, this message translates to:
  /// **'Recent backups'**
  String get backupRecentTitle;

  /// No description provided for @backupNoHistoryYet.
  ///
  /// In en, this message translates to:
  /// **'No backups recorded yet.'**
  String get backupNoHistoryYet;

  /// No description provided for @backupColTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get backupColTime;

  /// No description provided for @backupColType.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get backupColType;

  /// No description provided for @backupColStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get backupColStatus;

  /// No description provided for @backupColPath.
  ///
  /// In en, this message translates to:
  /// **'File path'**
  String get backupColPath;

  /// No description provided for @backupStatusOk.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get backupStatusOk;

  /// No description provided for @backupStatusFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get backupStatusFailed;

  /// No description provided for @backupTypeManual.
  ///
  /// In en, this message translates to:
  /// **'Manual'**
  String get backupTypeManual;

  /// No description provided for @backupTypePreRestore.
  ///
  /// In en, this message translates to:
  /// **'Pre-restore'**
  String get backupTypePreRestore;

  /// No description provided for @backupRestoreConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Restore Backup?'**
  String get backupRestoreConfirmTitle;

  /// No description provided for @backupRestoreWarning.
  ///
  /// In en, this message translates to:
  /// **'All current data entered after this backup will be replaced when the app restarts.'**
  String get backupRestoreWarning;

  /// No description provided for @backupRestoreFileName.
  ///
  /// In en, this message translates to:
  /// **'File'**
  String get backupRestoreFileName;

  /// No description provided for @backupRestoreFileSize.
  ///
  /// In en, this message translates to:
  /// **'Size'**
  String get backupRestoreFileSize;

  /// No description provided for @backupRestoreInvoiceCount.
  ///
  /// In en, this message translates to:
  /// **'Sales invoices'**
  String get backupRestoreInvoiceCount;

  /// No description provided for @backupRestoreFileDate.
  ///
  /// In en, this message translates to:
  /// **'File date'**
  String get backupRestoreFileDate;

  /// No description provided for @backupRestoreTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Type RESTORE to confirm'**
  String get backupRestoreTypeLabel;

  /// No description provided for @backupRestoreAction.
  ///
  /// In en, this message translates to:
  /// **'Restore & Restart'**
  String get backupRestoreAction;

  /// No description provided for @backupReminderNone.
  ///
  /// In en, this message translates to:
  /// **'No backup has been taken yet. Back up your shop data regularly.'**
  String get backupReminderNone;

  /// No description provided for @backupReminderOld.
  ///
  /// In en, this message translates to:
  /// **'Last backup was {days} days ago. Back up your shop data regularly.'**
  String backupReminderOld(String days);

  /// No description provided for @backupReminderAction.
  ///
  /// In en, this message translates to:
  /// **'Back up now'**
  String get backupReminderAction;

  /// No description provided for @auditLogNav.
  ///
  /// In en, this message translates to:
  /// **'Audit Log'**
  String get auditLogNav;

  /// No description provided for @auditTitle.
  ///
  /// In en, this message translates to:
  /// **'Audit Log'**
  String get auditTitle;

  /// No description provided for @auditFilterUser.
  ///
  /// In en, this message translates to:
  /// **'User'**
  String get auditFilterUser;

  /// No description provided for @auditAllUsers.
  ///
  /// In en, this message translates to:
  /// **'All users'**
  String get auditAllUsers;

  /// No description provided for @auditClearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get auditClearFilters;

  /// No description provided for @auditLimitNote.
  ///
  /// In en, this message translates to:
  /// **'Showing up to 500 newest entries.'**
  String get auditLimitNote;

  /// No description provided for @auditNoEntries.
  ///
  /// In en, this message translates to:
  /// **'No audit entries found for the selected filter.'**
  String get auditNoEntries;

  /// No description provided for @auditColTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get auditColTime;

  /// No description provided for @auditColUser.
  ///
  /// In en, this message translates to:
  /// **'User'**
  String get auditColUser;

  /// No description provided for @auditColAction.
  ///
  /// In en, this message translates to:
  /// **'Action'**
  String get auditColAction;

  /// No description provided for @auditColEntity.
  ///
  /// In en, this message translates to:
  /// **'Entity'**
  String get auditColEntity;

  /// No description provided for @auditColEntityId.
  ///
  /// In en, this message translates to:
  /// **'ID'**
  String get auditColEntityId;

  /// No description provided for @auditSystemUser.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get auditSystemUser;

  /// No description provided for @auditDetailTitle.
  ///
  /// In en, this message translates to:
  /// **'Audit Entry Details'**
  String get auditDetailTitle;

  /// No description provided for @auditOldData.
  ///
  /// In en, this message translates to:
  /// **'Before (old JSON)'**
  String get auditOldData;

  /// No description provided for @auditNewData.
  ///
  /// In en, this message translates to:
  /// **'After (new JSON)'**
  String get auditNewData;

  /// No description provided for @auditNoJsonData.
  ///
  /// In en, this message translates to:
  /// **'(none)'**
  String get auditNoJsonData;

  /// No description provided for @aboutNav.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get aboutNav;

  /// No description provided for @aboutTitle.
  ///
  /// In en, this message translates to:
  /// **'About AXIAL'**
  String get aboutTitle;

  /// No description provided for @aboutVersionLabel.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get aboutVersionLabel;

  /// No description provided for @aboutSchemaVersionLabel.
  ///
  /// In en, this message translates to:
  /// **'Database schema version'**
  String get aboutSchemaVersionLabel;

  /// No description provided for @aboutDataFolderLabel.
  ///
  /// In en, this message translates to:
  /// **'Data folder'**
  String get aboutDataFolderLabel;

  /// No description provided for @aboutSupportTitle.
  ///
  /// In en, this message translates to:
  /// **'Axial support contact'**
  String get aboutSupportTitle;

  /// No description provided for @aboutSupportName.
  ///
  /// In en, this message translates to:
  /// **'Support contact name'**
  String get aboutSupportName;

  /// No description provided for @aboutSupportPhone.
  ///
  /// In en, this message translates to:
  /// **'Support phone'**
  String get aboutSupportPhone;

  /// No description provided for @aboutSupportEmpty.
  ///
  /// In en, this message translates to:
  /// **'Not configured'**
  String get aboutSupportEmpty;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @errDemoNotEmpty.
  ///
  /// In en, this message translates to:
  /// **'Cannot load demo data because invoices already exist.'**
  String get errDemoNotEmpty;

  /// No description provided for @ownerMaintenanceTitle.
  ///
  /// In en, this message translates to:
  /// **'Maintenance'**
  String get ownerMaintenanceTitle;

  /// No description provided for @ownerRebuildStockBtn.
  ///
  /// In en, this message translates to:
  /// **'Rebuild stock totals'**
  String get ownerRebuildStockBtn;

  /// No description provided for @ownerRebuildStockConfirm.
  ///
  /// In en, this message translates to:
  /// **'Recalculate every item\'s stock total from its movement ledger?'**
  String get ownerRebuildStockConfirm;

  /// No description provided for @ownerRebuildStockDone.
  ///
  /// In en, this message translates to:
  /// **'Stock totals rebuilt ({count} items corrected).'**
  String ownerRebuildStockDone(String count);

  /// No description provided for @ownerOpenLogsBtn.
  ///
  /// In en, this message translates to:
  /// **'Open logs folder'**
  String get ownerOpenLogsBtn;

  /// No description provided for @ownerDiagnosticsTitle.
  ///
  /// In en, this message translates to:
  /// **'Diagnostics'**
  String get ownerDiagnosticsTitle;

  /// No description provided for @ownerDiagnosticsDesc.
  ///
  /// In en, this message translates to:
  /// **'Export log files, app version, schema version, Windows version, and table counts into a folder for support. The database file is never copied.'**
  String get ownerDiagnosticsDesc;

  /// No description provided for @ownerExportDiagnosticsBtn.
  ///
  /// In en, this message translates to:
  /// **'Export diagnostics'**
  String get ownerExportDiagnosticsBtn;

  /// No description provided for @ownerDiagnosticsExported.
  ///
  /// In en, this message translates to:
  /// **'Diagnostics saved to {folder}.'**
  String ownerDiagnosticsExported(String folder);

  /// No description provided for @ownerDemoTitle.
  ///
  /// In en, this message translates to:
  /// **'Demo Data'**
  String get ownerDemoTitle;

  /// No description provided for @ownerDemoDesc.
  ///
  /// In en, this message translates to:
  /// **'Populate sample Kerala GST items (with Malayalam names), customers, suppliers, purchases, and 30 sales invoices for demonstrations.'**
  String get ownerDemoDesc;

  /// No description provided for @ownerLoadDemoBtn.
  ///
  /// In en, this message translates to:
  /// **'Load demo data'**
  String get ownerLoadDemoBtn;

  /// No description provided for @ownerDemoLoaded.
  ///
  /// In en, this message translates to:
  /// **'Demo data loaded.'**
  String get ownerDemoLoaded;

  /// No description provided for @ownerRemoveDemoBtn.
  ///
  /// In en, this message translates to:
  /// **'Remove demo data'**
  String get ownerRemoveDemoBtn;

  /// No description provided for @ownerRemoveDemoConfirm.
  ///
  /// In en, this message translates to:
  /// **'Everything entered after loading demo data will be lost when the database restores to the pre-demo snapshot. Type RESTORE to confirm.'**
  String get ownerRemoveDemoConfirm;

  /// No description provided for @ownerVersionTitle.
  ///
  /// In en, this message translates to:
  /// **'System & Build Info'**
  String get ownerVersionTitle;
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
      <String>['en', 'ml'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ml':
      return AppLocalizationsMl();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
