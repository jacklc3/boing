import 'package:material_ui/material_ui.dart';

import '../theme/colors.dart';
import '../theme/theme.dart';
import 'chips.dart';

class SegmentedTab {
  final String label;
  final int badge;

  const SegmentedTab(this.label, {this.badge = 0});
}

class SegmentedTabs extends StatelessWidget {
  final List<SegmentedTab> tabs;
  final int selected;
  final ValueChanged<int> onChanged;

  const SegmentedTabs({super.key, required this.tabs, required this.selected,
    required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: BoingColors.tint,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(children: [
        for (var i = 0; i < tabs.length; i++)
          Expanded(child: segment(i)),
      ]),
    );
  }

  Widget segment(int index) {
    final active = index == selected;
    final tab = tabs[index];
    return Semantics(
      selected: active,
      button: true,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        height: 40,
        decoration: BoxDecoration(
          color: active ? BoingColors.surface : Colors.transparent,
          borderRadius: BorderRadius.circular(18),
          boxShadow: active ? const [BoxShadow(
            color: Color(0x141C1530), blurRadius: 3, offset: Offset(0, 1),
          )] : null,
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => onChanged(index),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(tab.label, style: body(15, FontWeight.w600,
                color: active ? BoingColors.ink : BoingColors.muted)),
              if (tab.badge > 0) ...[
                const SizedBox(width: 8),
                CountBadge(tab.badge),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
