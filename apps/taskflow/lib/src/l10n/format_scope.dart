/// The number format a screen draws figures with (P7-V7, P9-L4).
///
/// The app root provides the format of the active language and the "Number
/// format" choice; a widget that shows a figure reads it with
/// [TfFormatScope.of]. Outside the scope (a widget test that pumps one screen)
/// the format follows the nearest `Localizations` locale with Western digits,
/// so a screen never needs the scope to render.
library;

import 'package:flutter/widgets.dart';
import 'package:tf_domain/tf_domain.dart';

class TfFormatScope extends InheritedWidget {
  const TfFormatScope({super.key, required this.format, required super.child});

  final TfLocaleFormat format;

  static TfLocaleFormat of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<TfFormatScope>();
    if (scope != null) return scope.format;
    final locale = Localizations.maybeLocaleOf(context);
    return TfLocaleFormat(locale?.toLanguageTag() ?? 'en');
  }

  @override
  bool updateShouldNotify(TfFormatScope old) =>
      old.format.nativeDigits != format.nativeDigits ||
      old.format.locale.lang != format.locale.lang ||
      old.format.locale.region != format.locale.region;
}
