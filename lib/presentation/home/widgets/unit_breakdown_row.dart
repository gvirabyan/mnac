import 'package:flutter/material.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/utils/duration_breakdown.dart';
import '../../shared/widgets/animated_counter.dart';
import 'glow_pulse.dart';

/// A single value+label unit cell in a breakdown page.
class UnitValue {
  const UnitValue(this.value, this.label, {this.pad = false});

  final int value;
  final String label;

  /// When true the number is zero-padded to two digits (used for H/Min/Sec).
  final bool pad;
}

/// Displays time units as animated numbers above their Armenian labels,
/// laid out in one or more rows.
class UnitBreakdownRow extends StatelessWidget {
  const UnitBreakdownRow({
    super.key,
    required this.rows,
    this.animate = true,
  });

  /// Builds the classic hierarchical layout: Y / M / W / D over H / Min / Sec.
  static List<List<UnitValue>> hierarchicalRows(DurationBreakdown b) => [
        [
          UnitValue(b.years, AppStrings.years),
          UnitValue(b.months, AppStrings.months),
          UnitValue(b.weeks, AppStrings.weeks),
          UnitValue(b.days, AppStrings.days),
        ],
        [
          UnitValue(b.hours, AppStrings.hours, pad: true),
          UnitValue(b.minutes, AppStrings.minutes, pad: true),
          UnitValue(b.seconds, AppStrings.seconds, pad: true),
        ],
      ];

  final List<List<UnitValue>> rows;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        for (var i = 0; i < rows.length; i++) ...[
          if (i > 0)
            // A short hairline between the calendar row and the clock row.
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSizes.xs),
              child: Container(
                width: AppSizes.xxl,
                height: 1,
                color: scheme.onSurface.withValues(alpha: 0.12),
              ),
            ),
          _row(rows[i], last: i == rows.length - 1 && rows.length > 1),
        ],
      ],
    );
  }

  /// One row of cells, gathered in the middle at the width of its content
  /// instead of spread across the card, so the numbers read as one group.
  /// A row of zero-padded units (hours, minutes, seconds) reads as a clock:
  /// a little smaller than the calendar row, with colons between the cells
  /// and the seconds, the part that moves, in the accent. A row too wide
  /// for the card (a large font) shrinks as a whole.
  Widget _row(List<UnitValue> units, {required bool last}) {
    final clock = units.isNotEmpty && units.every((u) => u.pad);
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var j = 0; j < units.length; j++) ...[
            if (j > 0)
              clock ? const _Colon() : const SizedBox(width: AppSizes.xs),
            _Cell(
              value: units[j].value,
              label: units[j].label,
              animate: animate,
              pad: units[j].pad,
              clock: clock,
              live: clock && last && j == units.length - 1,
            ),
          ],
        ],
      ),
    );
  }
}

/// The colon between two clock cells, set at the numbers' height.
class _Colon extends StatelessWidget {
  const _Colon();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Text(
        ':',
        style: _Cell.clockStyle(theme)?.copyWith(
          color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
        ),
      ),
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell({
    required this.value,
    required this.label,
    required this.animate,
    this.pad = false,
    this.clock = false,
    this.live = false,
  });

  final int value;
  final String label;
  final bool animate;
  final bool pad;

  /// Part of the clock row: the smaller number style.
  final bool clock;

  /// The seconds: shown in the accent.
  final bool live;

  static const _tabular = [FontFeature.tabularFigures()];

  /// Every cell of a row is at least this wide, so the numbers stand at an
  /// even pitch whether they have one digit or two; a longer label widens
  /// its own cell only.
  static const double _calendarWidth = 56;
  static const double _clockWidth = 48;

  /// The calendar row's numbers: the display serif at the headline size.
  static TextStyle? calendarStyle(ThemeData theme) =>
      theme.textTheme.headlineSmall?.copyWith(
        fontWeight: FontWeight.w400,
        // Tight line height: the label sits right under the number.
        height: 1.1,
        fontFeatures: _tabular,
      );

  /// The clock row's numbers: the same serif, smaller and lighter.
  static TextStyle? clockStyle(ThemeData theme) =>
      theme.textTheme.headlineSmall?.copyWith(
        fontSize: (theme.textTheme.headlineSmall?.fontSize ?? 24) * 0.8,
        fontWeight: FontWeight.w300,
        height: 1.1,
        fontFeatures: _tabular,
      );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final base = clock ? clockStyle(theme) : calendarStyle(theme);
    // Each number and label carries its own soft gold glow, breathing with
    // the other glows on Home, instead of one light around the whole card.
    return ConstrainedBox(
      constraints: BoxConstraints(
        minWidth: clock ? _clockWidth : _calendarWidth,
      ),
      child: GlowShadow(
        builder: (context, glow) => Column(
          children: [
            AnimatedCounter(
              value: value,
              animate: animate,
              minDigits: pad ? 2 : 1,
              style: GlowShadow.withGlow(
                base?.copyWith(color: live ? scheme.primary : null),
                glow,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              style: GlowShadow.withGlow(
                theme.textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                  letterSpacing: 0.4,
                ),
                glow,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
