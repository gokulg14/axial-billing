// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Malayalam (`ml`).
class AppLocalizationsMl extends AppLocalizations {
  AppLocalizationsMl([String locale = 'ml']) : super(locale);

  @override
  String get appName => 'AXIAL';

  @override
  String get appTitle => 'AXIAL Billing';

  @override
  String get login => 'Login';

  @override
  String get username => 'Username';

  @override
  String get password => 'Password';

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
  String get yes => 'Yes';

  @override
  String get no => 'No';

  @override
  String get dashboard => 'Dashboard';

  @override
  String get sales => 'Sales';

  @override
  String get newSale => 'New Sale';

  @override
  String get purchases => 'Purchases';

  @override
  String get newPurchase => 'New Purchase';

  @override
  String get items => 'Items';

  @override
  String get parties => 'Parties';

  @override
  String get reports => 'Reports';

  @override
  String get settings => 'Settings';

  @override
  String get users => 'Users';

  @override
  String get backup => 'Backup';

  @override
  String get ownerTools => 'Owner Tools';

  @override
  String get today => 'Today';

  @override
  String get thisMonth => 'This Month';

  @override
  String get total => 'Total';

  @override
  String get date => 'Date';

  @override
  String get name => 'Name';

  @override
  String get phone => 'Phone';

  @override
  String get address => 'Address';

  @override
  String get error => 'Error';

  @override
  String get confirm => 'Confirm';

  @override
  String get language => 'Language';

  @override
  String get english => 'English';

  @override
  String get malayalam => 'Malayalam';

  @override
  String get errInvalidLogin => 'Invalid username or password.';

  @override
  String get errUserDisabled => 'This account is disabled.';

  @override
  String get errNotAllowed => 'You are not allowed to do this.';

  @override
  String errRequired(String field) {
    return '$field is required.';
  }

  @override
  String get errPasswordShort => 'Password must be at least 6 characters.';

  @override
  String get errPasswordMismatch => 'The passwords do not match.';

  @override
  String get errInvalidGstin => 'GSTIN is not valid for the selected state.';

  @override
  String get errInvalidHsn => 'HSN must have 4, 6 or 8 digits.';

  @override
  String errDuplicateBarcode(String item) {
    return 'This barcode is already used by $item.';
  }

  @override
  String errNotEnoughStock(String item) {
    return 'Not enough stock for $item.';
  }

  @override
  String get errNoLines => 'Add at least one item.';

  @override
  String get errQtyZero => 'Quantity must be more than zero.';

  @override
  String get errDiscountTooHigh =>
      'Discount cannot be more than the line amount.';

  @override
  String get errCompanySetup => 'Complete the company setup first.';

  @override
  String get errFutureDate => 'The date cannot be in the future.';

  @override
  String get errBackdate => 'You cannot use a date this old.';

  @override
  String get errClockWrong => 'The computer date looks wrong. Please check it.';

  @override
  String get errInvoiceCancelled => 'This document is already cancelled.';

  @override
  String errCancelStockSold(String item) {
    return 'Cannot cancel: stock of $item has already been sold.';
  }

  @override
  String errBackupFailed(String reason) {
    return 'Backup failed: $reason';
  }

  @override
  String get errRestoreInvalid => 'This file is not a valid AXIAL backup.';

  @override
  String get errRestoreNewer =>
      'This backup is from a newer version of the app.';

  @override
  String errPrintFailed(String reason) {
    return 'Printing failed: $reason';
  }

  @override
  String errPrinterMissing(String name) {
    return 'Printer $name was not found. Choose another printer.';
  }

  @override
  String get errBarcodeNotFound => 'Barcode not found.';

  @override
  String get errAlreadyRunning => 'AXIAL is already running on this computer.';

  @override
  String get errUnexpected =>
      'Something went wrong. Nothing was saved. Please try again.';

  @override
  String get infoSaved => 'Saved.';

  @override
  String infoBackupDone(String file) {
    return 'Backup saved: $file';
  }

  @override
  String errTooManyLogins(String seconds) {
    return 'Too many failed login attempts. Try again in $seconds seconds.';
  }

  @override
  String get errInvalidUsername =>
      'Username must be 3 to 30 characters (letters, digits, dot, dash, underscore).';

  @override
  String get errDuplicateUsername => 'This username is already taken.';

  @override
  String get errPasswordLong => 'Password must be at most 64 characters.';

  @override
  String get errInvalidOldPassword => 'Current password is incorrect.';

  @override
  String get errCannotDisableSelf => 'You cannot disable your own account.';

  @override
  String get errLastAdmin => 'The last active admin cannot be disabled.';

  @override
  String get errNameTooLong => 'Name must be at most 100 characters.';
}
