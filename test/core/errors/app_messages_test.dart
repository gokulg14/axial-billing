import 'package:axial_billing/core/errors/app_exception.dart';
import 'package:axial_billing/core/errors/app_messages.dart';
import 'package:axial_billing/core/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('localizedMessage resolves every Product Rules key and falls back to message', () async {
    final AppLocalizations l10n = await AppLocalizations.delegate.load(
      const Locale('en'),
    );

    final Map<String, Map<String, String>> cases =
        <String, Map<String, String>>{
          'errInvalidLogin': <String, String>{},
          'errUserDisabled': <String, String>{},
          'errNotAllowed': <String, String>{},
          'errRequired': <String, String>{'field': 'Name'},
          'errPasswordShort': <String, String>{},
          'errPasswordMismatch': <String, String>{},
          'errInvalidGstin': <String, String>{},
          'errInvalidHsn': <String, String>{},
          'errDuplicateBarcode': <String, String>{'item': 'Rice'},
          'errNotEnoughStock': <String, String>{'item': 'Sugar'},
          'errNoLines': <String, String>{},
          'errQtyZero': <String, String>{},
          'errDiscountTooHigh': <String, String>{},
          'errCompanySetup': <String, String>{},
          'errFutureDate': <String, String>{},
          'errBackdate': <String, String>{},
          'errClockWrong': <String, String>{},
          'errInvoiceCancelled': <String, String>{},
          'errCancelStockSold': <String, String>{'item': 'Soap'},
          'errBackupFailed': <String, String>{'reason': 'Disk full'},
          'errRestoreInvalid': <String, String>{},
          'errRestoreNewer': <String, String>{},
          'errPrintFailed': <String, String>{'reason': 'Offline'},
          'errPrinterMissing': <String, String>{'name': 'HP'},
          'errBarcodeNotFound': <String, String>{},
          'errAlreadyRunning': <String, String>{},
          'errUnexpected': <String, String>{},
          'infoSaved': <String, String>{},
          'infoBackupDone': <String, String>{'file': 'axial.db'},
          'errTooManyLogins': <String, String>{'seconds': '30'},
          'errInvalidUsername': <String, String>{},
          'errDuplicateUsername': <String, String>{},
          'errPasswordLong': <String, String>{},
          'errInvalidOldPassword': <String, String>{},
          'errCannotDisableSelf': <String, String>{},
          'errLastAdmin': <String, String>{},
          'errNameTooLong': <String, String>{},
          'errInvalidState': <String, String>{},
          'errLogoTooLarge': <String, String>{},
          'errLogoType': <String, String>{},
          'errDuplicateTaxRate': <String, String>{},
          'errLastTaxRate': <String, String>{},
          'errInvalidPrefix': <String, String>{},
          'errUnknownSetting': <String, String>{},
          'errInvalidSettingValue': <String, String>{},
          'errInvalidPhone': <String, String>{},
          'errInvalidEmail': <String, String>{},
          'errTextTooLong': <String, String>{'field': 'Address'},
          'errDuplicateItemCode': <String, String>{},
          'errPriceTooHigh': <String, String>{},
          'errQtyTooHigh': <String, String>{},
          'errNoteRequired': <String, String>{},
          'errWalkInProtected': <String, String>{},
          'errInvalidUnit': <String, String>{},
          'errItemNotFound': <String, String>{},
          'errPartyNotFound': <String, String>{},
          'errBarcodeTooLong': <String, String>{},
          'errPriceNegative': <String, String>{},
          'errInvalidItemCode': <String, String>{},
          'errAmountTooHigh': <String, String>{},
          'errTooManyLines': <String, String>{},
          'errPartyNotCustomer': <String, String>{},
          'errInvalidPaymentMode': <String, String>{},
          'errNotesTooLong': <String, String>{},
          'errReasonRequired': <String, String>{},
          'errDateOtherYear': <String, String>{},
          'errInvoiceNotFound': <String, String>{},
          'errPartyNotSupplier': <String, String>{},
          'errSupplierInvoiceRequired': <String, String>{},
          'errEditStockSold': <String, String>{'item': 'Rice'},
          'errInvalidDateRange': <String, String>{},
          'errExportFailed': <String, String>{},
          'errTooManyRowsForPdf': <String, String>{},
          'errInvalidLabelSetting': <String, String>{},
          'errLabelLayoutTooBig': <String, String>{},
          'errTooManyLabels': <String, String>{},
          'errNoBarcodeItems': <String, String>{},
          'errPrinterOffline': <String, String>{'name': 'Canon'},
          'errBackupFolder': <String, String>{},
          'errRestoreConfirm': <String, String>{},
          'errDemoNotEmpty': <String, String>{},
        };

    for (final MapEntry<String, Map<String, String>> entry in cases.entries) {
      final String result = localizedMessage(
        l10n,
        AppException('fallback', key: entry.key, params: entry.value),
      );
      expect(result, isNot('fallback'), reason: 'Key ${entry.key} not mapped');
      expect(result, isNotEmpty);
    }

    expect(
      localizedMessage(l10n, const AppException('Custom fallback')),
      'Custom fallback',
    );
  });
}
