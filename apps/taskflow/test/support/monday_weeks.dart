/// Tests that describe Monday-to-Sunday weeks pin the first day of the week
/// (the real default follows the language: Sunday in English, P16-J12).
library;

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:taskflow/src/features/calendar/calendar_providers.dart'
    show weekStartProvider;
import 'package:tf_domain/tf_domain.dart';

/// Pins the weeks to start on Monday.
final Override mondayWeeks = weekStartProvider.overrideWithValue(
  WeekStart.monday,
);
