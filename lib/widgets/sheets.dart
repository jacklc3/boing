import 'package:material_ui/material_ui.dart';

import '../theme/colors.dart';
import 'buttons.dart';

Future<T?> showSheet<T>(BuildContext context, WidgetBuilder builder) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheetContext) => Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(sheetContext).bottom),
      child: builder(sheetContext),
    ),
  );
}

class SheetBody extends StatelessWidget {
  final String title;
  final String? message;
  final List<Widget> children;

  const SheetBody({super.key, required this.title, this.message,
    required this.children});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: textTheme.headlineSmall),
          if (message != null) ...[
            const SizedBox(height: 12),
            Text(message!, style: textTheme.bodyMedium?.copyWith(
              color: BoingColors.inkSoft)),
          ],
          const SizedBox(height: 20),
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            children[i],
          ],
        ],
      ),
    );
  }
}

Future<bool> confirmSheet(BuildContext context, {required String title,
    required String message, required String confirmLabel,
    bool danger = true}) async {
  final confirmed = await showSheet<bool>(context, (sheetContext) => SheetBody(
    title: title,
    message: message,
    children: [
      FilledButton(
        style: danger ? dangerFilled : null,
        onPressed: () => Navigator.pop(sheetContext, true),
        child: Text(confirmLabel),
      ),
      OutlinedButton(
        onPressed: () => Navigator.pop(sheetContext, false),
        child: const Text("Cancel"),
      ),
    ],
  ));
  return confirmed ?? false;
}
