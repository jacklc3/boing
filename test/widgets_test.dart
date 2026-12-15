import 'package:boing/theme/theme.dart';
import 'package:boing/widgets/avatar.dart';
import 'package:boing/widgets/fields.dart';
import 'package:boing/widgets/segmented_tabs.dart';
import 'package:boing/widgets/sheets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget app(Widget child) {
  return MaterialApp(theme: boingTheme, home: Scaffold(body: child));
}

void main() {
  test("initials uses the first and last words", () {
    expect(initials("Priya"), "P");
    expect(initials("  ada   lovelace "), "AL");
    expect(initials("Jean Luc Picard"), "JP");
    expect(initials("élodie"), "É");
    expect(initials(""), "?");
  });

  testWidgets("avatar shows initials", (tester) async {
    await tester.pumpWidget(app(const Avatar(name: "Sam Rivera")));
    expect(find.text("SR"), findsOneWidget);
  });

  testWidgets("segmented tabs report the tapped tab", (tester) async {
    int? tapped;
    await tester.pumpWidget(app(SegmentedTabs(
      tabs: const [SegmentedTab("Friends"), SegmentedTab("Requests",
        badge: 2)],
      selected: 0,
      onChanged: (index) => tapped = index,
    )));
    expect(find.text("2"), findsOneWidget);
    await tester.tap(find.text("Requests"));
    expect(tapped, 1);
  });

  testWidgets("field counter is shown only when asked", (tester) async {
    final controller = TextEditingController(text: "Hi");
    await tester.pumpWidget(app(Column(children: [
      LabeledField(label: "Status", controller: controller, maxLength: 100,
        showCounter: true),
      LabeledField(label: "From", controller: TextEditingController(),
        maxLength: 40),
    ])));
    expect(find.text("2/100"), findsOneWidget);
    expect(find.text("0/40"), findsNothing);
  });

  testWidgets("confirm sheet resolves to the choice made", (tester) async {
    late BuildContext context;
    await tester.pumpWidget(app(Builder(builder: (c) {
      context = c;
      return const SizedBox();
    })));

    var result = confirmSheet(context, title: "Remove Priya?",
      message: "Sure?", confirmLabel: "Remove");
    await tester.pumpAndSettle();
    await tester.tap(find.text("Remove"));
    await tester.pumpAndSettle();
    expect(await result, isTrue);

    result = confirmSheet(context, title: "Remove Priya?",
      message: "Sure?", confirmLabel: "Remove");
    await tester.pumpAndSettle();
    await tester.tap(find.text("Cancel"));
    await tester.pumpAndSettle();
    expect(await result, isFalse);
  });
}
