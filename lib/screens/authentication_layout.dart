import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/colors.dart';
import '../widgets/buttons.dart';

class AuthenticationLayout extends StatelessWidget {
  final String? title;
  final String? subtitle;
  final Widget? header;
  final List<Widget> children;
  final Widget? footer;
  final bool showBack;

  const AuthenticationLayout({
    super.key,
    this.title,
    this.subtitle,
    this.header,
    required this.children,
    this.footer,
    this.showBack = true,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(builder: (context, constraints) =>
          SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(28, 16, 28, 24),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: constraints.maxHeight - 40),
              child: IntrinsicHeight(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (showBack) const Align(
                      alignment: Alignment.centerLeft,
                      child: CircleBackButton(),
                    ),
                    if (header != null) header!,
                    if (title != null) ...[
                      const SizedBox(height: 24),
                      Text(title!, style: textTheme.headlineLarge),
                    ],
                    if (subtitle != null) ...[
                      const SizedBox(height: 8),
                      Text(subtitle!, style: textTheme.bodyMedium?.copyWith(
                        color: BoingColors.muted)),
                    ],
                    const SizedBox(height: 28),
                    for (var i = 0; i < children.length; i++) ...[
                      if (i > 0) const SizedBox(height: 14),
                      children[i],
                    ],
                    const Spacer(),
                    if (footer != null) ...[
                      const SizedBox(height: 24),
                      footer!,
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

String authError(FirebaseAuthException e, String fallback) {
  switch (e.code) {
    case "invalid-email":
      return "That email address doesn't look right";
    case "invalid-credential":
    case "wrong-password":
    case "user-not-found":
      return "Wrong email or password";
    case "email-already-in-use":
      return "There's already an account with that email";
    case "weak-password":
      return "Use at least 6 characters for your password";
    case "requires-recent-login":
      return "Please log out and log back in, then try again";
    case "too-many-requests":
      return "Too many attempts. Try again in a few minutes.";
    case "network-request-failed":
      return "Check your internet connection";
    default:
      return fallback;
  }
}

class ErrorText extends StatelessWidget {
  final String? message;

  const ErrorText(this.message, {super.key});

  @override
  Widget build(BuildContext context) {
    return Text(message ?? "", textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.bodySmall?.copyWith(
        color: BoingColors.danger));
  }
}

class OrDivider extends StatelessWidget {
  const OrDivider({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      const Expanded(child: Divider(color: BoingColors.line)),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Text("or", style: Theme.of(context).textTheme.bodySmall
          ?.copyWith(fontSize: 13)),
      ),
      const Expanded(child: Divider(color: BoingColors.line)),
    ]);
  }
}
