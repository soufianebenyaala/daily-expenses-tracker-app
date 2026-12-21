import 'package:daily_expenses_tracker/app/theme/app_colors.dart';
import 'package:daily_expenses_tracker/app/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

/// The "Ledger receipt" logo: a receipt with a saffron coin and an income and
/// an expense row, on an ink tile. Drawn in a 200×200 design box.
class AppLogo extends StatelessWidget {
  const AppLogo({this.size = 34, super.key});

  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: const CustomPaint(painter: _LogoPainter()),
  );
}

class _LogoPainter extends CustomPainter {
  const _LogoPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 200, size.height / 200);
    Paint fill(Color c) => Paint()..color = c;
    Paint stroke(Color c, double w) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(0, 0, 200, 200),
        const Radius.circular(48),
      ),
      fill(AppColors.ink),
    );
    final receipt = Path()
      ..moveTo(58, 34)
      ..lineTo(142, 34)
      ..lineTo(142, 166)
      ..lineTo(128, 154)
      ..lineTo(114, 166)
      ..lineTo(100, 154)
      ..lineTo(86, 166)
      ..lineTo(72, 154)
      ..lineTo(58, 166)
      ..close();
    canvas
      ..drawPath(receipt, fill(Colors.white))
      ..drawPath(receipt, stroke(Colors.white, 6))
      ..drawCircle(const Offset(100, 76), 28, fill(AppColors.saffron))
      ..drawCircle(
        const Offset(100, 76),
        17,
        stroke(AppColors.saffronDeep, 5),
      );
    final up = Path()
      ..moveTo(67, 126)
      ..lineTo(74, 119)
      ..lineTo(81, 126);
    final down = Path()
      ..moveTo(67, 137)
      ..lineTo(74, 144)
      ..lineTo(81, 137);
    canvas
      ..drawPath(up, stroke(AppColors.incomeLight, 6))
      ..drawLine(
        const Offset(92, 122),
        const Offset(130, 122),
        stroke(AppColors.mist, 7),
      )
      ..drawPath(down, stroke(AppColors.expenseLight, 6))
      ..drawLine(
        const Offset(92, 140),
        const Offset(120, 140),
        stroke(AppColors.mist, 7),
      );
  }

  @override
  bool shouldRepaint(_LogoPainter oldDelegate) => false;
}

/// Logo with the "Daily Expenses" wordmark.
class AppWordmark extends StatelessWidget {
  const AppWordmark({
    required this.first,
    required this.second,
    this.logoSize = 34,
    this.fontSize = 19,
    super.key,
  });

  /// Splits a localized app title into the bold and the coloured part.
  factory AppWordmark.fromTitle(
    String title, {
    double logoSize = 34,
    double fontSize = 19,
    Key? key,
  }) {
    final i = title.indexOf(' ');
    return AppWordmark(
      first: i < 0 ? title : title.substring(0, i),
      second: i < 0 ? '' : title.substring(i + 1),
      logoSize: logoSize,
      fontSize: fontSize,
      key: key,
    );
  }

  /// The two words of the app name, e.g. "Daily" and "Expenses".
  final String first;
  final String second;
  final double logoSize;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    return Semantics(
      label: '$first $second'.trim(),
      header: true,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppLogo(size: logoSize),
          const SizedBox(width: 10),
          Flexible(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: first,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  if (second.isNotEmpty)
                    TextSpan(
                      text: ' $second',
                      style: TextStyle(
                        fontWeight: FontWeight.w500,
                        color: dark ? AppColors.saffron : AppColors.ink,
                      ),
                    ),
                ],
              ),
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: AppFonts.display,
                fontSize: fontSize,
                letterSpacing: -0.2,
                color: theme.colorScheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Zig-zag torn-receipt edge drawn under a receipt-style card.
class ReceiptEdge extends StatelessWidget {
  const ReceiptEdge({required this.color, this.height = 12, super.key});

  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(painter: _ReceiptEdgePainter(color)),
    ),
  );
}

class _ReceiptEdgePainter extends CustomPainter {
  const _ReceiptEdgePainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const teeth = 34;
    final step = size.width / teeth;
    final mid = size.height / 2;
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, mid);
    for (var i = 0; i < teeth; i++) {
      final x = size.width - step * i;
      path
        ..lineTo(x - step / 2, size.height)
        ..lineTo(x - step, mid);
    }
    path.close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_ReceiptEdgePainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Dashed horizontal line between receipt rows.
class DashedDivider extends StatelessWidget {
  const DashedDivider({this.indent = 0, super.key});

  final double indent;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsetsDirectional.only(start: indent),
    child: SizedBox(
      height: 1,
      width: double.infinity,
      child: CustomPaint(
        painter: _DashPainter(AppSemanticColors.of(context).receiptLine),
      ),
    ),
  );
}

class _DashPainter extends CustomPainter {
  const _DashPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    for (double x = 0; x < size.width; x += 7) {
      canvas.drawLine(Offset(x, 0.5), Offset(x + 4, 0.5), paint);
    }
  }

  @override
  bool shouldRepaint(_DashPainter oldDelegate) => oldDelegate.color != color;
}
