import 'package:material_ui/material_ui.dart';

import '../theme/colors.dart';
import '../theme/theme.dart';

class Pill extends StatelessWidget {
  final String label;
  final bool dot;
  final bool small;

  const Pill(this.label, {super.key, this.dot = false, this.small = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: small ? 26 : 34,
      padding: EdgeInsets.symmetric(horizontal: small ? 10 : 14),
      decoration: const ShapeDecoration(
        color: BoingColors.tint,
        shape: StadiumBorder(),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dot) ...[
            const Dot(),
            const SizedBox(width: 8),
          ],
          Text(label, style: body(small ? 12 : 14, FontWeight.w600,
            color: BoingColors.primaryDeep)),
        ],
      ),
    );
  }
}

class Dot extends StatelessWidget {
  final bool glow;

  const Dot({super.key, this.glow = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(
        color: BoingColors.primary,
        shape: BoxShape.circle,
        boxShadow: glow
          ? const [BoxShadow(color: BoingColors.glow, spreadRadius: 4)]
          : null,
      ),
    );
  }
}

class CountBadge extends StatelessWidget {
  final int count;

  const CountBadge(this.count, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 22),
      height: 22,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      alignment: Alignment.center,
      decoration: const ShapeDecoration(
        color: BoingColors.primary,
        shape: StadiumBorder(),
      ),
      child: Text("$count",
        style: body(12, FontWeight.w600, color: Colors.white)),
    );
  }
}
