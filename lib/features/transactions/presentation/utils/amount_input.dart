/// Keys on the amount keypad.
sealed class AmountKey {
  const AmountKey();
}

class DigitKey extends AmountKey {
  const DigitKey(this.digit) : assert(digit >= 0 && digit <= 9, 'digit');
  final int digit;
}

class DecimalKey extends AmountKey {
  const DecimalKey();
}

class BackspaceKey extends AmountKey {
  const BackspaceKey();
}

/// Applies a keypad press to the amount text. The text always uses `.` as
/// the decimal separator (the UI shows the locale's), never has more
/// decimals than the currency allows, and has no leading zeros.
String applyAmountKey(String text, AmountKey key, {required int decimals}) {
  switch (key) {
    case BackspaceKey():
      return text.isEmpty ? text : text.substring(0, text.length - 1);
    case DecimalKey():
      if (decimals == 0 || text.contains('.')) return text;
      return text.isEmpty ? '0.' : '$text.';
    case DigitKey(:final digit):
      final dot = text.indexOf('.');
      if (dot >= 0 && text.length - dot - 1 >= decimals) return text;
      // Cap the whole part at 12 digits.
      if (dot < 0 && text.replaceAll('.', '').length >= 12) return text;
      if (text == '0') return '$digit';
      return '$text$digit';
  }
}
