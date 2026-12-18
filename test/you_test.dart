import 'package:boing/data/profiles.dart';
import 'package:boing/data/reports.dart';
import 'package:boing/screens/add_friend_screen.dart';
import 'package:boing/screens/edit_profile_sheet.dart';
import 'package:boing/screens/report_sheet.dart';
import 'package:boing/screens/authentication_layout.dart';
import 'package:boing/screens/you_screen.dart';
import 'package:boing/services/position_reporter.dart';
import 'package:boing/theme/theme.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget app(Widget child) {
  return MaterialApp(theme: boingTheme,
    home: Scaffold(body: SingleChildScrollView(child: child)));
}

void main() {
  const me = Profile('me', name: 'Jack', status: 'In Oxford till Sunday',
    from: 'Sydney');

  test('profile updates are trimmed and capped', () {
    final update = profileUpdate(
      name: '  Jack  ',
      status: ' Free ',
      from: ' Sydney ',
      based: '',
    );
    expect(update, {'name': 'Jack', 'status': 'Free', 'from': 'Sydney',
      'based': ''});
    expect(maxStatusLength, 100);
    expect(maxPlaceLength, 40);
  });

  testWidgets('edit sheet shows every field with its helper', (tester) async {
    await tester.pumpWidget(app(const EditProfileSheet(profile: me)));
    for (final text in ['Name', 'Status', 'From', 'Based', 'Save', 'Cancel',
        'Friends see this on your profile', 'Where you grew up',
        'Where you live', '21/100']) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    expect(find.text('Sydney'), findsOneWidget);
  });

  testWidgets('edit sheet needs a name', (tester) async {
    await tester.pumpWidget(app(const EditProfileSheet(
      profile: Profile('me'))));
    await tester.tap(find.text('Save'));
    await tester.pump();
    expect(find.text('Enter your name'), findsOneWidget);
  });

  testWidgets('status and places cards show placeholders', (tester) async {
    await tester.pumpWidget(app(Column(children: [
      StatusCard(status: '', onTap: () {}),
      PlacesCard(profile: me, onTap: () {}),
    ])));
    expect(find.text('What are you up to?'), findsOneWidget);
    expect(find.text('Sydney'), findsOneWidget);
    expect(find.text('Not set'), findsOneWidget);
  });

  testWidgets('quiet places list name, area and radius', (tester) async {
    await tester.pumpWidget(app(QuietPlaces(
      places: const [
        {'lat': 51.76, 'lng': -1.27, 'radius': 10, 'label': 'Home',
          'area': 'Oxford'},
      ],
      position: null,
      onSave: (_) async {},
    )));
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Oxford · 10 km'), findsOneWidget);
    expect(find.text('Waiting for your location'), findsOneWidget);
  });

  testWidgets('silencing a place uses the chosen radius', (tester) async {
    late BuildContext context;
    await tester.pumpWidget(app(Builder(builder: (c) {
      context = c;
      return const SizedBox();
    })));
    final place = Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => Scaffold(body: QuietPlaceSheet(position:
        ReportedPosition(51.75, -1.26, 'Oxford, UK', DateTime.utc(2026)))),
    ));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Home');
    await tester.tap(find.text('25 km'));
    await tester.pump();
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    expect(await place, {'lat': 51.75, 'lng': -1.26, 'radius': 25,
      'label': 'Home', 'area': 'Oxford'});
  });

  testWidgets('deleting needs the email typed', (tester) async {
    await tester.pumpWidget(app(const DeleteAccountSheet(
      email: 'jack@example.com')));
    FilledButton button() => tester.widget(find.byType(FilledButton));
    expect(button().onPressed, isNull);
    await tester.enterText(find.byType(TextField), 'jack@example.com');
    await tester.pump();
    expect(button().onPressed, isNotNull);
  });

  testWidgets('code card offers copy and share', (tester) async {
    final calls = <String>[];
    await tester.pumpWidget(app(CodeCard(code: 'abc-123', name: 'Jack',
      onCopy: () => calls.add('copy'), onShare: () => calls.add('share'))));
    await tester.tap(find.text('Copy link'));
    await tester.tap(find.text('Share'));
    expect(calls, ['copy', 'share']);
  });

  test('auth errors are friendly', () {
    expect(authError(FirebaseAuthException(code: 'invalid-credential'),
      'Sign in failed'), 'Wrong email or password');
    expect(authError(FirebaseAuthException(code: 'other', message: 'Odd'),
      'Sign in failed'), 'Sign in failed');
  });

  test('reports are trimmed and only name who they are about when set', () {
    expect(reportData(from: 'me', message: ' Help '),
      {'from': 'me', 'message': 'Help'});
    expect(reportData(from: 'me', about: 'alex', message: 'Rude'),
      {'from': 'me', 'about': 'alex', 'message': 'Rude'});
  });

  testWidgets('report sheet needs a message before sending', (tester) async {
    final sent = <String>[];
    await tester.pumpWidget(app(ReportSheet(
      onSend: (message) async => sent.add(message))));
    expect(find.text('Report a concern'), findsOneWidget);
    await tester.tap(find.text('Send report'));
    await tester.pump();
    expect(find.text('Tell us what happened'), findsOneWidget);
    expect(sent, isEmpty);
  });

  testWidgets('reporting a friend sends the message', (tester) async {
    final sent = <String>[];
    await tester.pumpWidget(app(ReportSheet(
      about: const Profile('alex', name: 'Alex'),
      onSend: (message) async => sent.add(message))));
    expect(find.text('Report Alex'), findsOneWidget);
    expect(find.textContaining('a concern with Alex'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '  Sent me spam  ');
    await tester.tap(find.text('Send report'));
    await tester.pump();
    expect(sent, ['Sent me spam']);
  });
}
