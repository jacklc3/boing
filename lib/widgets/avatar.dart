import 'package:material_ui/material_ui.dart';

import '../theme/colors.dart';
import '../theme/theme.dart';

String initials(String name) {
  final words = name.trim().split(RegExp(r"\s+"))
    .where((word) => word.isNotEmpty)
    .toList();
  if (words.isEmpty) {
    return "?";
  }
  final letters = [words.first, if (words.length > 1) words.last]
    .map((word) => String.fromCharCode(word.runes.first));
  return letters.join().toUpperCase();
}

class Avatar extends StatelessWidget {
  final String name;
  final double size;
  final bool ringed;

  const Avatar({super.key, required this.name, this.size = 52,
    this.ringed = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: BoingColors.tintStrong,
        shape: BoxShape.circle,
        boxShadow: ringed ? const [
          BoxShadow(color: BoingColors.accentSoft, spreadRadius: 8),
          BoxShadow(color: BoingColors.ground, spreadRadius: 6),
        ] : null,
      ),
      child: Text(
        initials(name),
        style: heading(size * 0.4, FontWeight.w800)
          .copyWith(color: BoingColors.primaryDeep, height: 1),
        textScaler: TextScaler.noScaling,
      ),
    );
  }
}
