import 'dart:async';

import 'package:boing/data/nearby.dart';
import 'package:boing/data/profiles.dart';
import 'package:boing/screens/friend_screen.dart';
import 'package:boing/screens/friends_screen.dart';
import 'package:boing/screens/nearby_screen.dart';
import 'package:boing/screens/sign_in_screen.dart';
import 'package:boing/theme/theme.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget app(Widget child) {
  return MaterialApp(theme: boingTheme,
    home: Scaffold(body: SingleChildScrollView(child: child)));
}

void main() {
  const priya = Profile('p', name: 'Priya', status: 'Free for coffee',
    from: 'Mumbai');

  testWidgets('nearby header shows the place', (tester) async {
    await tester.pumpWidget(app(const NearbyHeader(place: 'Oxford')));
    expect(find.text('Oxford'), findsOneWidget);
  });

  testWidgets('paused card resumes sharing', (tester) async {
    var resumed = false;
    await tester.pumpWidget(app(PausedCard(onResume: () => resumed = true)));
    expect(find.text('Sharing is paused'), findsOneWidget);
    await tester.tap(find.text('Resume sharing'));
    expect(resumed, isTrue);
  });

  testWidgets('nobody around offers to add friends only without any',
      (tester) async {
    await tester.pumpWidget(app(const NobodyAroundCard(hasFriends: false)));
    expect(find.text('No friends yet'), findsOneWidget);
    expect(find.text('Add friends'), findsOneWidget);

    await tester.pumpWidget(app(const NobodyAroundCard(hasFriends: true)));
    expect(find.text('No friends around'), findsOneWidget);
    expect(find.text('Add friends'), findsNothing);
  });

  testWidgets('nearby card shows status and how long they have been nearby',
      (tester) async {
    await tester.pumpWidget(app(NearbyCard(profile: priya,
      since: DateTime.now().subtract(const Duration(hours: 2)))));
    expect(find.text('Priya'), findsOneWidget);
    expect(find.text('Free for coffee'), findsOneWidget);
    expect(find.text('Nearby for 2 hours'), findsOneWidget);
  });

  testWidgets('friend details show the nearby chip only when nearby',
      (tester) async {
    final nearby = StreamController<List<NearbyFriend>>();
    await tester.pumpWidget(app(FriendDetails(profile: priya,
      nearby: nearby.stream)));
    expect(find.text('Free for coffee'), findsOneWidget);
    expect(find.text('Mumbai'), findsOneWidget);
    expect(find.text('Based'), findsNothing);
    expect(find.textContaining('Nearby'), findsNothing);

    nearby.add([NearbyFriend('p', DateTime.now()
      .subtract(const Duration(minutes: 25)))]);
    await tester.pump();
    expect(find.text('Nearby for 25 minutes'), findsOneWidget);
    await nearby.close();
  });

  testWidgets('friend details leave out what is not set', (tester) async {
    await tester.pumpWidget(app(FriendDetails(profile: const Profile('b',
      name: 'Bob'), nearby: const Stream.empty())));
    expect(find.text('STATUS'), findsNothing);
    expect(find.text('From'), findsNothing);
    expect(find.text('Based'), findsNothing);
  });

  testWidgets('request card accepts and declines', (tester) async {
    final calls = <String>[];
    await tester.pumpWidget(app(RequestCard(profile: priya, busy: false,
      onAccept: () => calls.add('accept'),
      onDecline: () => calls.add('decline'))));
    await tester.tap(find.text('Accept'));
    await tester.tap(find.byTooltip('Decline'));
    expect(calls, ['accept', 'decline']);
  });

  testWidgets('friend row marks nearby friends', (tester) async {
    await tester.pumpWidget(app(const FriendRow(profile: priya,
      nearby: true)));
    expect(find.text('Nearby'), findsOneWidget);
  });

  testWidgets('sign in offers Apple only on iOS', (tester) async {
    await tester.pumpWidget(MaterialApp(theme: boingTheme,
      home: const SignInScreen()));
    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.text('Continue with Apple'), findsNothing);

    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    await tester.pumpWidget(MaterialApp(theme: boingTheme,
      home: const SignInScreen(key: ValueKey('ios'))));
    expect(find.text('Continue with Apple'), findsOneWidget);
    debugDefaultTargetPlatformOverride = null;
  });
}
