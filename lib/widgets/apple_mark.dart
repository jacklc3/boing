import 'package:material_ui/material_ui.dart';

class AppleMark extends StatelessWidget {
  const AppleMark({super.key});

  @override
  Widget build(BuildContext context) {
    return Text("\uF8FF", style: TextStyle(
      fontFamily: "CupertinoSystemText",
      fontSize: 21,
      height: 1,
      color: IconTheme.of(context).color,
    ));
  }
}
