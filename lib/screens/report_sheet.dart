import 'package:material_ui/material_ui.dart';

import '../data/profiles.dart';
import '../data/reports.dart';
import '../services/navigation.dart';
import '../widgets/buttons.dart';
import '../widgets/fields.dart';
import '../widgets/sheets.dart';

class ReportSheet extends StatefulWidget {
  final Profile? about;
  final Future<void> Function(String message) onSend;

  const ReportSheet({super.key, this.about, required this.onSend});

  @override
  State<ReportSheet> createState() => ReportSheetState();
}

class ReportSheetState extends State<ReportSheet> {
  final message = TextEditingController();
  String? error;
  bool sending = false;

  String get name {
    final name = widget.about?.name ?? "";
    return name.isEmpty ? "this friend" : name;
  }

  @override
  void dispose() {
    message.dispose();
    super.dispose();
  }

  Future<void> send() async {
    final text = message.text.trim();
    if (text.isEmpty) {
      setState(() { error = "Tell us what happened"; });
      return;
    }
    final navigator = Navigator.of(context);
    setState(() {
      sending = true;
      error = null;
    });
    try {
      await widget.onSend(text);
      navigator.pop();
      showMessage("Report sent. Thanks for letting us know.");
    } catch (e) {
      showMessage("Couldn't send your report. Try again.");
      if (mounted) {
        setState(() { sending = false; });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final general = widget.about == null;
    final topic = general
      ? "anything that worries you on Boing"
      : "a concern with $name";
    return SheetBody(
      title: general ? "Report a concern" : "Report $name",
      message: "Tell us about $topic. Reports only go to the Boing team. "
        "If someone is in immediate danger, contact your local emergency "
        "services first.",
      children: [
        LabeledField(
          label: "What happened",
          controller: message,
          error: error,
          maxLength: maxReportLength,
          showCounter: true,
          maxLines: 6,
          textCapitalization: TextCapitalization.sentences,
        ),
        const SizedBox(height: 4),
        FilledButton(
          onPressed: sending ? null : send,
          child: BusyLabel("Send report", busy: sending),
        ),
        OutlinedButton(
          onPressed: () => Navigator.pop(context),
          child: const Text("Cancel"),
        ),
      ],
    );
  }
}

void showReportSheet(BuildContext context, {Profile? about}) {
  showSheet<void>(context, (sheetContext) => ReportSheet(
    about: about,
    onSend: (message) => sendReport(about: about?.uid, message: message),
  ));
}
