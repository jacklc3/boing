import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart';

const String friendLinkHost = "boing-fb.web.app";

final ValueNotifier<String?> pendingFriendCode = ValueNotifier(null);

Uri friendLink(String code) =>
  Uri(scheme: "https", host: friendLinkHost, pathSegments: ["add", code]);

String? codeFromLink(Uri uri) {
  final segments = uri.pathSegments;
  if (uri.scheme != "https" || uri.host != friendLinkHost ||
      segments.length != 2 || segments.first != "add" ||
      segments.last.isEmpty) {
    return null;
  }
  return segments.last;
}

String? codeFromScan(String text) {
  final uri = Uri.tryParse(text.trim());
  return uri == null ? null : codeFromLink(uri);
}

StreamSubscription<Uri> listenForFriendLinks() =>
  AppLinks().uriLinkStream.listen((uri) {
    final code = codeFromLink(uri);
    if (code != null) {
      pendingFriendCode.value = code;
    }
  });
