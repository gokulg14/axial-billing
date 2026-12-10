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
    case 'errRestoreInvalid':
      return l10n.errRestoreInvalid;
    case 'errRestoreNewer':
      return l10n.errRestoreNewer;
    case 'errPrintFailed':
      return l10n.errPrintFailed(e.params['reason'] ?? '');
    case 'errPrinterMissing':
      return l10n.errPrinterMissing(e.params['name'] ?? '');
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
    default:
      return e.message;
  }
}
