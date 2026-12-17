import '../../data/database.dart';
import '../errors/app_exception.dart';
import 'gstin.dart';
import 'states.dart';

/// Normalized, validated company fields ready for persistence.
class ValidatedCompany {
  const ValidatedCompany({
    required this.name,
    required this.address,
    required this.phone,
    required this.email,
    required this.gstin,
    required this.stateCode,
    required this.stateName,
    required this.invoiceFooter,
    required this.logoPath,
  });

  final String name;
  final String address;
  final String phone;
  final String email;
  final String gstin;
  final String stateCode;
  final String stateName;
  final String invoiceFooter;
  final String? logoPath;
}

/// Validates and normalizes company profile input. Throws [AppException] on failure.
ValidatedCompany validateCompanyInput(CompanyRow input) {
  final String name = input.name.trim();
  if (name.isEmpty) {
    throw const AppException(
      'Company name is required.',
      key: 'errRequired',
      params: <String, String>{'field': 'Name'},
    );
  }
  if (name.length > 100) {
    throw const AppException(
      'Company name must be at most 100 characters.',
      key: 'errNameTooLong',
    );
  }

  final String address = input.address.trim();
  if (address.isEmpty) {
    throw const AppException(
      'Address is required.',
      key: 'errRequired',
      params: <String, String>{'field': 'Address'},
    );
  }
  if (address.length > 500) {
    throw const AppException(
      'Address must be at most 500 characters.',
      key: 'errTextTooLong',
      params: <String, String>{'field': 'Address'},
    );
  }

  final String stateCode = input.stateCode.trim();
  final String? stateName = kIndianStates[stateCode];
  if (stateName == null) {
    throw const AppException('Select a valid state.', key: 'errInvalidState');
  }

  final String phone = input.phone.trim();
  if (phone.isNotEmpty) {
    final String digitsOnly = phone.replaceAll(RegExp(r'[\s+-]'), '');
    if (digitsOnly.length < 10 ||
        digitsOnly.length > 15 ||
        !RegExp(r'^[0-9]+$').hasMatch(digitsOnly)) {
      throw const AppException(
        'Phone must have 10 to 15 digits.',
        key: 'errInvalidPhone',
      );
    }
  }

  final String email = input.email.trim();
  if (email.isNotEmpty && !_isValidEmail(email)) {
    throw const AppException(
      'Enter a valid email address.',
      key: 'errInvalidEmail',
    );
  }

  final String gstin = normalizeGstin(input.gstin);
  if (gstin.isNotEmpty && !isValidGstin(gstin, stateCode)) {
    throw const AppException(
      'GSTIN is not valid for the selected state.',
      key: 'errInvalidGstin',
    );
  }

  final String footer = input.invoiceFooter.trim();
  if (footer.length > 500) {
    throw const AppException(
      'Invoice footer must be at most 500 characters.',
      key: 'errTextTooLong',
      params: <String, String>{'field': 'Invoice footer'},
    );
  }

  return ValidatedCompany(
    name: name,
    address: address,
    phone: phone,
    email: email,
    gstin: gstin,
    stateCode: stateCode,
    stateName: stateName,
    invoiceFooter: footer,
    logoPath: cleanOptionalPath(input.logoPath),
  );
}

/// Normalizes an optional filesystem path, turning empty text into `null`.
String? cleanOptionalPath(String? path) {
  if (path == null) {
    return null;
  }
  final String trimmed = path.trim();
  return trimmed.isEmpty ? null : trimmed;
}

bool _isValidEmail(String email) {
  final List<String> parts = email.split('@');
  if (parts.length != 2 || parts[0].isEmpty) {
    return false;
  }
  final String domain = parts[1];
  final int dotIdx = domain.indexOf('.');
  return dotIdx > 0 && dotIdx < domain.length - 1;
}
