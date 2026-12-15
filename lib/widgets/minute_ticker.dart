import 'dart:async';

import 'package:material_ui/material_ui.dart';

class MinuteTicker extends StatefulWidget {
  final Widget Function(BuildContext context, DateTime now) builder;

  const MinuteTicker({super.key, required this.builder});

  @override
  State<MinuteTicker> createState() => MinuteTickerState();
}

class MinuteTickerState extends State<MinuteTicker> {
  late final Timer timer;

  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(minutes: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
    widget.builder(context, DateTime.now());
}
