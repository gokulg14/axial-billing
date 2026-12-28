const List<String> _ones = <String>[
  '',
  'One',
  'Two',
  'Three',
  'Four',
  'Five',
  'Six',
  'Seven',
  'Eight',
  'Nine',
  'Ten',
  'Eleven',
  'Twelve',
  'Thirteen',
  'Fourteen',
  'Fifteen',
  'Sixteen',
  'Seventeen',
  'Eighteen',
  'Nineteen',
];

const List<String> _tens = <String>[
  '',
  '',
  'Twenty',
  'Thirty',
  'Forty',
  'Fifty',
  'Sixty',
  'Seventy',
  'Eighty',
  'Ninety',
];

/// Maximum supported paise amount for [amountInWords] (1,000 crore rupees).
const int kMaxAmountInWordsPaise = 1000000000000;

/// Converts integer [paise] (`0`..`1000000000000`) into Indian numbering words.
String amountInWords(int paise) {
  if (paise < 0 || paise > kMaxAmountInWordsPaise) {
    throw ArgumentError.value(
      paise,
      'paise',
      'Must be between 0 and $kMaxAmountInWordsPaise inclusive.',
    );
  }
  if (paise == 0) {
    return 'Rupees Zero Only';
  }
  final int rupees = paise ~/ 100;
  final int remPaise = paise % 100;
  if (rupees == 0) {
    return 'Paise ${_under100(remPaise)} Only';
  }
  final String rupeesText = _convertIndian(rupees);
  if (remPaise == 0) {
    return 'Rupees $rupeesText Only';
  }
  return 'Rupees $rupeesText and Paise ${_under100(remPaise)} Only';
}

String _convertIndian(int n) {
  final List<String> parts = <String>[];
  final int crore = n ~/ 10000000;
  final int lakh = (n % 10000000) ~/ 100000;
  final int thousand = (n % 100000) ~/ 1000;
  final int hundred = (n % 1000) ~/ 100;
  final int rest = n % 100;

  if (crore > 0) {
    parts.add('${_convertBelowCrore(crore)} Crore');
  }
  if (lakh > 0) {
    parts.add('${_under100(lakh)} Lakh');
  }
  if (thousand > 0) {
    parts.add('${_under100(thousand)} Thousand');
  }
  if (hundred > 0) {
    parts.add('${_ones[hundred]} Hundred');
  }
  if (rest > 0) {
    parts.add(_under100(rest));
  }
  return parts.join(' ');
}

String _convertBelowCrore(int n) {
  if (n < 100) {
    return _under100(n);
  }
  return _convertIndian(n);
}

String _under100(int n) {
  if (n < 20) {
    return _ones[n];
  }
  final String ten = _tens[n ~/ 10];
  final int one = n % 10;
  return one == 0 ? ten : '$ten ${_ones[one]}';
}
