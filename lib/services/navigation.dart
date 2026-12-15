import 'package:material_ui/material_ui.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
final GlobalKey<ScaffoldMessengerState> messengerKey =
  GlobalKey<ScaffoldMessengerState>();

void showMessage(String text) =>
  messengerKey.currentState?.showSnackBar(SnackBar(content: Text(text)));
