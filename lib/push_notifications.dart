import 'dart:async';
import 'dart:developer';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';

import 'friend_page.dart';
import 'functions.dart';
import 'navigation.dart';

String? friendOf(RemoteMessage message) {
  final uid = message.data["uid"];
  return message.data["type"] == "together" && uid is String && uid.isNotEmpty
    ? uid
    : null;
}

const Duration registrationRefresh = Duration(days: 1);

typedef Registration = ({String token, DateTime time});

bool needsRegistration(Registration? last, String token, DateTime now) {
  return last == null
    || last.token != token
    || now.difference(last.time) >= registrationRefresh;
}

class PushNotifications {
  PushNotifications._();

  static final PushNotifications instance = PushNotifications._();

  final FirebaseMessaging messaging = FirebaseMessaging.instance;
  final List<StreamSubscription<dynamic>> subscriptions = [];
  String? token;
  Registration? registered;
  bool allowed = false;

  Future<void> start(BuildContext context) async {
    if (subscriptions.isNotEmpty) {
      return;
    }
    subscriptions.addAll([
      FirebaseMessaging.onMessage.listen(showInApp),
      FirebaseMessaging.onMessageOpenedApp.listen(openFriend),
    ]);
    try {
      final initial = await messaging.getInitialMessage();
      if (initial != null) {
        openFriend(initial);
      }
    } catch (e) {
      log(e.toString());
    }
    try {
      if (context.mounted && await askPermission(context)) {
        allowed = true;
        subscriptions.add(messaging.onTokenRefresh.listen(registerDevice,
          onError: (Object e) => log(e.toString())));
        await refresh();
      }
    } catch (e) {
      log(e.toString());
    }
  }

  Future<void> refresh() async {
    if (!allowed) {
      return;
    }
    try {
      final current = await messaging.getToken();
      if (current != null) {
        await registerDevice(current);
      }
    } catch (e) {
      log(e.toString());
    }
  }

  Future<void> signOut() async {
    final current = token;
    if (current != null) {
      try {
        await functions.httpsCallable("unregisterDevice")
          .call({"token": current});
      } catch (e) {
        log(e.toString());
      }
    }
    await stop();
  }

  Future<void> stop() async {
    await Future.wait(subscriptions.map((sub) => sub.cancel()));
    subscriptions.clear();
    token = null;
    registered = null;
    allowed = false;
    try {
      await messaging.deleteToken();
    } catch (e) {
      log(e.toString());
    }
  }

  Future<void> registerDevice(String newToken) async {
    token = newToken;
    if (!needsRegistration(registered, newToken, DateTime.now())) {
      return;
    }
    try {
      await functions.httpsCallable("registerDevice")
        .call({"token": newToken});
      registered = (token: newToken, time: DateTime.now());
    } catch (e) {
      log(e.toString());
    }
  }

  Future<bool> askPermission(BuildContext context) async {
    final settings = await messaging.getNotificationSettings();
    switch (settings.authorizationStatus) {
      case AuthorizationStatus.authorized:
      case AuthorizationStatus.provisional:
        return true;
      case AuthorizationStatus.denied:
      case AuthorizationStatus.deniedPermanently:
        return false;
      case AuthorizationStatus.notDetermined:
        if (!context.mounted || !await explainNotifications(context)) {
          return false;
        }
        final requested = await messaging.requestPermission();
        return requested.authorizationStatus == AuthorizationStatus.authorized
          || requested.authorizationStatus == AuthorizationStatus.provisional;
    }
  }

  Future<bool> explainNotifications(BuildContext context) async {
    final accepted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text("Know when friends are nearby"),
        content: const Text(
          "Boing sends you a notification when a friend arrives within "
          "25 km of you. You can pause sharing or mute places in Settings."),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text("Not now"),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text("Continue"),
          ),
        ],
      ),
    );
    return accepted ?? false;
  }

  void showInApp(RemoteMessage message) {
    final body = message.notification?.body;
    if (body == null) {
      return;
    }
    messengerKey.currentState?.showSnackBar(SnackBar(
      content: Text(body),
      duration: const Duration(seconds: 6),
      action: friendOf(message) == null ? null : SnackBarAction(
        label: "View",
        onPressed: () => openFriend(message),
      ),
    ));
  }

  void openFriend(RemoteMessage message) {
    final uid = friendOf(message);
    if (uid != null) {
      navigatorKey.currentState?.push(MaterialPageRoute(
        builder: (BuildContext context) => FriendPage(uid: uid)
      ));
    }
  }
}
