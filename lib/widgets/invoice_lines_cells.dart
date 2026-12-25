import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../services/tax_models.dart';
import 'money_field.dart';
import 'percent_field.dart';

/// Renders a single-line ellipsis-truncated text cell for [InvoiceLineRowWidget].
class GridTextCell extends StatelessWidget {
  const GridTextCell(this.text, {required this.style, super.key});

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    return Text(text, style: style, overflow: TextOverflow.ellipsis);
  }
}

/// Renders the discount input cell for [DiscountMode.percent] or [DiscountMode.amount].
Widget buildGridDiscountField({
  required DiscountMode discountMode,
  required Key pctKey,
  required Key amtKey,
  required FocusNode focusNode,
  required int initialValue,
  required ValueChanged<int?> onChanged,
  required VoidCallback onSubmitted,
}) {
  if (discountMode == DiscountMode.percent) {
    return PercentField(
      key: pctKey,
      label: '',
      focusNode: focusNode,
      initialPercentX100: initialValue,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
    );
  }
  return MoneyField(
    key: amtKey,
    label: '',
    focusNode: focusNode,
    initialPaise: initialValue,
    onChanged: onChanged,
    onSubmitted: onSubmitted,
  );
}

/// Warning strip shown underneath a grid row when stock is insufficient.
class GridRowWarningBanner extends StatelessWidget {
  const GridRowWarningBanner({
    required this.message,
    required this.textStyle,
    super.key,
  });

  final String message;
  final TextStyle textStyle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 32, top: 4),
      child: Row(
        children: <Widget>[
          const Icon(
            Icons.warning_amber_rounded,
            size: 16,
            color: AppColors.warning,
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              message,
              style: textStyle.copyWith(color: AppColors.warning),
            ),
          ),
        ],
      ),
    );
  }
}
