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

class PushNotifications {
  PushNotifications._();

  static final PushNotifications instance = PushNotifications._();

  final FirebaseMessaging messaging = FirebaseMessaging.instance;
  final List<StreamSubscription<dynamic>> subscriptions = [];
  String? fid;

  Future<void> start(BuildContext context) async {
    if (subscriptions.isNotEmpty) {
      return;
    }
    subscriptions.addAll([
      messaging.onRegistered.listen(registerDevice),
      FirebaseMessaging.onMessage.listen(showInApp),
      FirebaseMessaging.onMessageOpenedApp.listen(openFriend),
    ]);
    final initial = await messaging.getInitialMessage();
    if (initial != null) {
      openFriend(initial);
    }
    if (context.mounted && await askPermission(context)) {
      await messaging.register();
    }
  }

  Future<void> signOut() async {
    final current = fid;
    if (current != null) {
      try {
        await functions.httpsCallable("unregisterDevice")
          .call({"fid": current});
      } catch (e) {
        log(e.toString());
      }
    }
    await stop();
  }

  Future<void> stop() async {
    await Future.wait(subscriptions.map((sub) => sub.cancel()));
    subscriptions.clear();
    fid = null;
    try {
      await messaging.unregister();
    } catch (e) {
      log(e.toString());
    }
  }

  Future<void> registerDevice(String newFid) async {
    fid = newFid;
    try {
      await functions.httpsCallable("registerDevice").call({"fid": newFid});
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
