import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import '../data/profiles.dart';
import '../services/navigation.dart';
import '../widgets/buttons.dart';
import '../widgets/fields.dart';
import '../widgets/sheets.dart';

Map<String, String> profileUpdate({required String name,
    required String status, required String from, required String based}) {
  return {
    "name": name.trim(),
    "status": status.trim(),
    "from": from.trim(),
    "based": based.trim(),
  };
}

class EditProfileSheet extends StatefulWidget {
  final Profile profile;

  const EditProfileSheet({super.key, required this.profile});

  @override
  State<EditProfileSheet> createState() => EditProfileSheetState();
}

class EditProfileSheetState extends State<EditProfileSheet> {
  late final name = TextEditingController(text: widget.profile.name);
  late final status = TextEditingController(text: widget.profile.status);
  late final from = TextEditingController(text: widget.profile.from);
  late final based = TextEditingController(text: widget.profile.based);
  String? nameError;
  bool saving = false;

  @override
  void dispose() {
    for (final field in [name, status, from, based]) {
      field.dispose();
    }
    super.dispose();
  }

  Future<void> save() async {
    final update = profileUpdate(name: name.text, status: status.text,
      from: from.text, based: based.text);
    if (update["name"]!.isEmpty) {
      setState(() { nameError = "Enter your name"; });
      return;
    }
    final navigator = Navigator.of(context);
    setState(() {
      saving = true;
      nameError = null;
    });
    try {
      await profiles.doc(widget.profile.uid).set(update,
        SetOptions(merge: true));
      navigator.pop();
    } catch (e) {
      showMessage("Couldn't save your profile. Try again");
      if (mounted) {
        setState(() { saving = false; });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SheetBody(
      title: "Edit profile",
      children: [
        LabeledField(
          label: "Name",
          controller: name,
          maxLength: maxNameLength,
          error: nameError,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
        ),
        LabeledField(
          label: "Status",
          controller: status,
          hint: "What are you up to?",
          helper: "Friends see this on your profile",
          maxLength: maxStatusLength,
          showCounter: true,
          maxLines: 3,
          textCapitalization: TextCapitalization.sentences,
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: LabeledField(
              label: "From",
              controller: from,
              helper: "Where you grew up",
              maxLength: maxPlaceLength,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
            )),
            const SizedBox(width: 12),
            Expanded(child: LabeledField(
              label: "Based",
              controller: based,
              helper: "Where you live",
              maxLength: maxPlaceLength,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => save(),
            )),
          ],
        ),
        const SizedBox(height: 4),
        FilledButton(
          onPressed: saving ? null : save,
          child: BusyLabel("Save", busy: saving),
        ),
        OutlinedButton(
          onPressed: () => Navigator.pop(context),
          child: const Text("Cancel"),
        ),
      ],
    );
  }
}
