import 'package:material_ui/material_ui.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'screens/home_shell.dart';
import 'screens/sign_in_screen.dart';
import 'services/navigation.dart';
import 'theme/theme.dart';
import 'widgets/empty_state.dart';

class Application extends StatelessWidget {
  const Application({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "Boing",
      debugShowCheckedModeBanner: false,
      navigatorKey: navigatorKey,
      scaffoldMessengerKey: messengerKey,
      theme: boingTheme,
      home: StreamBuilder(
        stream: FirebaseAuth.instance.idTokenChanges(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(body: Loading());
          }
          if (snapshot.data != null) {
            return const HomeShell();
          }
          return const SignInScreen();
        },
      ),
    );
  }
}
