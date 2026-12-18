import 'package:material_ui/material_ui.dart';

import '../theme/colors.dart';
import '../theme/theme.dart';

final ButtonStyle dangerFilled = FilledButton.styleFrom(
  backgroundColor: BoingColors.danger,
  foregroundColor: Colors.white,
);

final ButtonStyle appleFilled = FilledButton.styleFrom(
  backgroundColor: Colors.black,
  foregroundColor: Colors.white,
);

final ButtonStyle circleIcon = IconButton.styleFrom(
  fixedSize: const Size.square(44),
  iconSize: 20,
  foregroundColor: BoingColors.ink,
  backgroundColor: BoingColors.surface,
  side: const BorderSide(color: BoingColors.border),
);

final ButtonStyle link = TextButton.styleFrom(
  padding: EdgeInsets.zero,
  minimumSize: const Size(0, 32),
  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
);

final ButtonStyle compact = FilledButton.styleFrom(
  minimumSize: const Size(44, 44),
  padding: const EdgeInsets.symmetric(horizontal: 16),
  textStyle: body(15, FontWeight.w600),
);

class BusyLabel extends StatelessWidget {
  final String label;
  final bool busy;

  const BusyLabel(this.label, {super.key, required this.busy});

  @override
  Widget build(BuildContext context) {
    if (!busy) {
      return Text(label);
    }
    return SizedBox.square(
      dimension: 22,
      child: CircularProgressIndicator(
        strokeWidth: 2.5,
        color: DefaultTextStyle.of(context).style.color,
      ),
    );
  }
}

class CircleBackButton extends StatelessWidget {
  const CircleBackButton({super.key});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      style: circleIcon,
      tooltip: MaterialLocalizations.of(context).backButtonTooltip,
      onPressed: () => Navigator.maybePop(context),
      icon: const Icon(Icons.arrow_back_rounded),
    );
  }
}

class MoreItem {
  final IconData icon;
  final String label;
  final VoidCallback onSelected;
  final bool danger;

  const MoreItem({required this.icon, required this.label,
    required this.onSelected, this.danger = false});

  Color get color => danger ? BoingColors.danger : BoingColors.ink;
}

class MoreButton extends StatelessWidget {
  final List<MoreItem> items;

  const MoreButton({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<void>(
      tooltip: "More",
      style: circleIcon,
      offset: const Offset(0, 8),
      icon: const Icon(Icons.more_horiz_rounded),
      itemBuilder: (context) => [
        for (final item in items)
          PopupMenuItem(
            onTap: item.onSelected,
            child: Row(children: [
              Icon(item.icon, size: 20, color: item.color),
              const SizedBox(width: 12),
              Text(item.label, style: TextStyle(color: item.color)),
            ]),
          ),
      ],
    );
  }
}
