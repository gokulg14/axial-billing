import '../l10n/app_localizations.dart';
import 'app_exception.dart';

/// Resolves the localized display message for [e], falling back to [e.message].
String localizedMessage(AppLocalizations l10n, AppException e) {
  switch (e.key) {
    case 'errInvalidLogin':
      return l10n.errInvalidLogin;
    case 'errUserDisabled':
      return l10n.errUserDisabled;
    case 'errNotAllowed':
      return l10n.errNotAllowed;
    case 'errRequired':
      return l10n.errRequired(e.params['field'] ?? '');
    case 'errPasswordShort':
      return l10n.errPasswordShort;
    case 'errPasswordMismatch':
      return l10n.errPasswordMismatch;
    case 'errInvalidGstin':
      return l10n.errInvalidGstin;
    case 'errInvalidHsn':
      return l10n.errInvalidHsn;
    case 'errDuplicateBarcode':
      return l10n.errDuplicateBarcode(e.params['item'] ?? '');
    case 'errNotEnoughStock':
      return l10n.errNotEnoughStock(e.params['item'] ?? '');
    case 'errNoLines':
      return l10n.errNoLines;
    case 'errQtyZero':
      return l10n.errQtyZero;
    case 'errDiscountTooHigh':
      return l10n.errDiscountTooHigh;
    case 'errCompanySetup':
      return l10n.errCompanySetup;
    case 'errFutureDate':
      return l10n.errFutureDate;
    case 'errBackdate':
      return l10n.errBackdate;
    case 'errClockWrong':
      return l10n.errClockWrong;
    case 'errInvoiceCancelled':
      return l10n.errInvoiceCancelled;
    case 'errCancelStockSold':
      return l10n.errCancelStockSold(e.params['item'] ?? '');
    case 'errBackupFailed':
      return l10n.errBackupFailed(e.params['reason'] ?? '');
    case 'errBackupFolder':
      return l10n.errBackupFolder;
    case 'errRestoreInvalid':
      return l10n.errRestoreInvalid;
    case 'errRestoreNewer':
      return l10n.errRestoreNewer;
    case 'errRestoreConfirm':
      return l10n.errRestoreConfirm;
    case 'errPrintFailed':
      return l10n.errPrintFailed(e.params['reason'] ?? '');
    case 'errPrinterMissing':
      return l10n.errPrinterMissing(e.params['name'] ?? '');
    case 'errPrinterOffline':
      return l10n.errPrinterOffline(e.params['name'] ?? '');
    case 'errBarcodeNotFound':
      return l10n.errBarcodeNotFound;
    case 'errAlreadyRunning':
      return l10n.errAlreadyRunning;
    case 'errUnexpected':
      return l10n.errUnexpected;
    case 'infoSaved':
      return l10n.infoSaved;
    case 'infoBackupDone':
      return l10n.infoBackupDone(e.params['file'] ?? '');
    case 'errTooManyLogins':
      return l10n.errTooManyLogins(e.params['seconds'] ?? '30');
    case 'errInvalidUsername':
      return l10n.errInvalidUsername;
    case 'errDuplicateUsername':
      return l10n.errDuplicateUsername;
    case 'errPasswordLong':
      return l10n.errPasswordLong;
    case 'errInvalidOldPassword':
      return l10n.errInvalidOldPassword;
    case 'errCannotDisableSelf':
      return l10n.errCannotDisableSelf;
    case 'errLastAdmin':
      return l10n.errLastAdmin;
    case 'errNameTooLong':
      return l10n.errNameTooLong;
    case 'errInvalidState':
      return l10n.errInvalidState;
    case 'errLogoTooLarge':
      return l10n.errLogoTooLarge;
    case 'errLogoType':
      return l10n.errLogoType;
    case 'errDuplicateTaxRate':
      return l10n.errDuplicateTaxRate;
    case 'errLastTaxRate':
      return l10n.errLastTaxRate;
    case 'errInvalidPrefix':
      return l10n.errInvalidPrefix;
    case 'errUnknownSetting':
      return l10n.errUnknownSetting;
    case 'errInvalidSettingValue':
      return l10n.errInvalidSettingValue;
    case 'errInvalidPhone':
      return l10n.errInvalidPhone;
    case 'errInvalidEmail':
      return l10n.errInvalidEmail;
    case 'errTextTooLong':
      return l10n.errTextTooLong(e.params['field'] ?? '');
    case 'errDuplicateItemCode':
      return l10n.errDuplicateItemCode;
    case 'errPriceTooHigh':
      return l10n.errPriceTooHigh;
    case 'errQtyTooHigh':
      return l10n.errQtyTooHigh;
    case 'errNoteRequired':
      return l10n.errNoteRequired;
    case 'errWalkInProtected':
      return l10n.errWalkInProtected;
    case 'errInvalidUnit':
      return l10n.errInvalidUnit;
    case 'errItemNotFound':
      return l10n.errItemNotFound;
    case 'errPartyNotFound':
      return l10n.errPartyNotFound;
    case 'errBarcodeTooLong':
      return l10n.errBarcodeTooLong;
    case 'errPriceNegative':
      return l10n.errPriceNegative;
    case 'errInvalidItemCode':
      return l10n.errInvalidItemCode;
    case 'errAmountTooHigh':
      return l10n.errAmountTooHigh;
    case 'errTooManyLines':
      return l10n.errTooManyLines;
    case 'errPartyNotCustomer':
      return l10n.errPartyNotCustomer;
    case 'errInvalidPaymentMode':
      return l10n.errInvalidPaymentMode;
    case 'errNotesTooLong':
      return l10n.errNotesTooLong;
    case 'errReasonRequired':
      return l10n.errReasonRequired;
    case 'errDateOtherYear':
      return l10n.errDateOtherYear;
    case 'errInvoiceNotFound':
      return l10n.errInvoiceNotFound;
    case 'errPartyNotSupplier':
      return l10n.errPartyNotSupplier;
    case 'errSupplierInvoiceRequired':
      return l10n.errSupplierInvoiceRequired;
    case 'errEditStockSold':
      return l10n.errEditStockSold(e.params['item'] ?? '');
    case 'errInvalidDateRange':
      return l10n.errInvalidDateRange;
    case 'errExportFailed':
      return l10n.errExportFailed;
    case 'errTooManyRowsForPdf':
      return l10n.errTooManyRowsForPdf;
    case 'errInvalidLabelSetting':
      return l10n.errInvalidLabelSetting;
    case 'errLabelLayoutTooBig':
      return l10n.errLabelLayoutTooBig;
    case 'errTooManyLabels':
      return l10n.errTooManyLabels;
    case 'errNoBarcodeItems':
      return l10n.errNoBarcodeItems;
    case 'errDemoNotEmpty':
      return l10n.errDemoNotEmpty;
    default:
      return e.message;
  }
}
