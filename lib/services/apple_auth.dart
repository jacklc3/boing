import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

bool get offersApple => defaultTargetPlatform == TargetPlatform.iOS;

AppleAuthProvider get appleProvider =>
  AppleAuthProvider()..addScope("email")..addScope("name");

bool usesApple(User user) =>
  user.providerData.any((info) => info.providerId == "apple.com");
