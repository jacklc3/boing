import 'package:material_ui/material_ui.dart';

import '../theme/colors.dart';

class LabeledField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final String? hint;
  final String? helper;
  final String? error;
  final int? maxLength;
  final bool showCounter;
  final int maxLines;
  final bool obscureText;
  final Widget? suffix;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;
  final Iterable<String>? autofillHints;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  const LabeledField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.helper,
    this.error,
    this.maxLength,
    this.showCounter = false,
    this.maxLines = 1,
    this.obscureText = false,
    this.suffix,
    this.keyboardType,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.autofillHints,
    this.onChanged,
    this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelMedium),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          maxLength: maxLength,
          maxLines: maxLines,
          minLines: maxLines > 1 ? maxLines : null,
          obscureText: obscureText,
          style: Theme.of(context).textTheme.bodyLarge,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          textCapitalization: textCapitalization,
          autofillHints: autofillHints,
          onChanged: onChanged,
          onSubmitted: onSubmitted,
          buildCounter: showCounter ? null : noCounter,
          decoration: InputDecoration(
            hintText: hint,
            helperText: helper,
            errorText: error,
            suffixIcon: suffix,
          ),
        ),
      ],
    );
  }

  static Widget? noCounter(BuildContext context, {required int currentLength,
      required int? maxLength, required bool isFocused}) {
    return null;
  }
}

class PasswordField extends StatefulWidget {
  final String label;
  final TextEditingController controller;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final ValueChanged<String>? onSubmitted;

  const PasswordField({
    super.key,
    required this.label,
    required this.controller,
    this.textInputAction,
    this.autofillHints = const [AutofillHints.password],
    this.onSubmitted,
  });

  @override
  State<PasswordField> createState() => PasswordFieldState();
}

class PasswordFieldState extends State<PasswordField> {
  bool hidden = true;

  @override
  Widget build(BuildContext context) {
    return LabeledField(
      label: widget.label,
      controller: widget.controller,
      obscureText: hidden,
      keyboardType: TextInputType.visiblePassword,
      textInputAction: widget.textInputAction,
      autofillHints: widget.autofillHints,
      onSubmitted: widget.onSubmitted,
      suffix: IconButton(
        tooltip: hidden ? "Show password" : "Hide password",
        icon: Icon(hidden ? Icons.visibility_outlined
          : Icons.visibility_off_outlined, color: BoingColors.muted),
        onPressed: () => setState(() => hidden = !hidden),
      ),
    );
  }
}
