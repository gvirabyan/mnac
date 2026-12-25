import 'package:flutter/material.dart';

/// The app's date picker: [showDatePicker] over a dark veil.
///
/// The default veil barely shows on the dark theme, so the screen or sheet
/// behind the picker stays bright, and its own Save button, right under the
/// picker, reads as the picker's: tapping it lands outside the picker, which
/// closes it without the date. A dark veil puts everything behind clearly
/// out of play.
Future<DateTime?> showAppDatePicker({
  required BuildContext context,
  required DateTime initialDate,
  required DateTime firstDate,
  required DateTime lastDate,
}) => showDatePicker(
  context: context,
  initialDate: initialDate,
  firstDate: firstDate,
  lastDate: lastDate,
  barrierColor: Colors.black.withValues(alpha: 0.8),
);
