import 'states.dart';

final RegExp _gstinPattern = RegExp(
  r'^[0-9]{2}[A-Z]{5}[0-9]{4}[A-Z][1-9A-Z]Z[0-9A-Z]$',
);

/// Normalizes a GSTIN input by trimming whitespace and upper-casing letters.
String normalizeGstin(String gstin) => gstin.trim().toUpperCase();

/// Validates that [gstin] is a canonical 15-character uppercase GSTIN whose
/// 2-digit prefix matches [stateCode] in [kIndianStates].
bool isValidGstin(String gstin, String stateCode) {
  if (!kIndianStates.containsKey(stateCode)) {
    return false;
  }
  if (gstin.length != 15 || !_gstinPattern.hasMatch(gstin)) {
    return false;
  }
  return gstin.substring(0, 2) == stateCode;
}
