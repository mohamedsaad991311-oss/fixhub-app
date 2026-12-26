import 'package:flutter/widgets.dart';

String tr(BuildContext context, String ar, String en) {
  return Localizations.localeOf(context).languageCode == 'ar' ? ar : en;
}
