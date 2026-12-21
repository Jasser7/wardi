import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../core/worship.dart';

class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, top: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontFamily: 'PlexArabic',
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: dark ? Palette.darkMuted : Palette.muted,
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.color,
  });

  final Widget child;
  final EdgeInsets padding;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? (dark ? Palette.darkSurface : Palette.surface),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: dark ? Palette.darkLine : Palette.line),
      ),
      child: child,
    );
  }
}

class StatTile extends StatelessWidget {
  const StatTile({
    super.key,
    required this.value,
    required this.label,
    required this.color,
    this.icon,
  });

  final String value;
  final String label;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Panel(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  value,
                  style: TextStyle(
                    fontFamily: 'PlexArabic',
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
                if (icon != null) ...[
                  const SizedBox(width: 4),
                  Icon(icon, size: 14, color: color),
                ],
              ],
            ),
            const SizedBox(height: 2),
            Text(label, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

/// A small rounded label, used for streaks and status.
class Pill extends StatelessWidget {
  const Pill({
    super.key,
    required this.text,
    required this.color,
    this.background,
    this.icon,
  });

  final String text;
  final Color color;
  final Color? background;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: background ?? color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            text,
            style: TextStyle(
              fontFamily: 'PlexArabic',
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

/// A two-state tappable label used to record a prayer.
class StateChip extends StatelessWidget {
  const StateChip({
    super.key,
    required this.label,
    required this.selected,
    required this.color,
    required this.soft,
    required this.onTap,
    this.locked = false,
  });

  final String label;
  final bool selected;
  final Color color;
  final Color soft;
  final VoidCallback? onTap;

  /// The prayer's time has not come yet. The chip wears a small padlock and
  /// still takes the tap, so tapping it can say why it is out of reach instead
  /// of silently doing nothing.
  final bool locked;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Opacity(
      // A dead chip fades; a locked one stays legible and carries the padlock.
      opacity: locked ? 1 : (onTap == null && !selected ? 0.3 : 1),
      child: Semantics(
        button: true,
        selected: selected,
        label: locked ? '$label — لسه ما جاش وقتها' : label,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
            decoration: BoxDecoration(
              color: selected
                  ? color
                  : locked
                  ? (dark ? Palette.darkBg : Palette.background)
                  : (dark ? Palette.darkSurface : Palette.surface),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: selected
                    ? color
                    : (dark ? Palette.darkLine : Palette.line),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (selected) ...[
                  Icon(Icons.check, size: 12, color: Colors.white),
                  const SizedBox(width: 3),
                ],
                if (locked) ...[
                  Icon(
                    Icons.lock_outline,
                    size: 11,
                    color: dark ? Palette.darkMuted : Palette.muted,
                  ),
                  const SizedBox(width: 3),
                ],
                Text(
                  label,
                  style: TextStyle(
                    fontFamily: 'PlexArabic',
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: selected
                        ? Colors.white
                        : (dark ? Palette.darkMuted : Palette.muted),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A circular progress ring with a widget in the middle.
class ProgressRing extends StatelessWidget {
  const ProgressRing({
    super.key,
    required this.value,
    required this.size,
    required this.color,
    required this.track,
    required this.child,
    this.stroke = 9,
  });

  final double value;
  final double size;
  final Color color;
  final Color track;
  final Widget child;
  final double stroke;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size.square(size),
            painter: _RingPainter(
              value: value.clamp(0, 1).toDouble(),
              color: color,
              track: track,
              stroke: stroke,
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.value,
    required this.color,
    required this.track,
    required this.stroke,
  });

  final double value;
  final Color color;
  final Color track;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(
      stroke / 2,
      stroke / 2,
      size.width - stroke,
      size.height - stroke,
    );
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = track;
    canvas.drawArc(rect, 0, math.pi * 2, false, base);
    if (value <= 0) return;
    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = color;
    // Start at the top and sweep clockwise.
    canvas.drawArc(rect, -math.pi / 2, math.pi * 2 * value, false, arc);
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.value != value ||
      old.color != color ||
      old.track != track ||
      old.stroke != stroke;
}

/// A row of thin bars, one per value, for a short history.
class BarStrip extends StatelessWidget {
  const BarStrip({
    super.key,
    required this.values,
    this.inactive = const {},
    required this.labels,
    required this.color,
    this.height = 64,
    this.target,
  });

  final List<int> values;
  final Set<int> inactive;
  final List<String> labels;
  final Color color;
  final double height;
  final int? target;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final peak = math.max(
      target ?? 0,
      values.isEmpty ? 1 : values.reduce(math.max),
    );
    final safePeak = peak < 1 ? 1 : peak;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (var index = 0; index < values.length; index++)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    height: height,
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: FractionallySizedBox(
                        heightFactor: (values[index] / safePeak)
                            .clamp(0.02, 1)
                            .toDouble(),
                        child: Container(
                          decoration: BoxDecoration(
                            color: inactive.contains(index)
                                ? Colors.transparent
                                : values[index] == 0
                                ? (dark ? Palette.darkLine : Palette.line)
                                : color,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    labels[index],
                    maxLines: 1,
                    style: TextStyle(
                      fontFamily: 'PlexArabic',
                      fontSize: 9.5,
                      color: dark ? Palette.darkMuted : Palette.muted,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// A month of days as a grid of squares, shaded by how complete each day was.
class HeatGrid extends StatelessWidget {
  const HeatGrid({super.key, required this.days, this.columns = 10});

  final List<DayScore> days;
  final int columns;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final empty = dark ? Palette.darkLine : Palette.line;
    return Wrap(
      spacing: 5,
      runSpacing: 5,
      children: [
        for (final day in days)
          Tooltip(
            message: day.beforeFirstUse
                ? '${day.day} — قبل أول استخدام'
                : '${day.day} — ${day.prayers}/5 صلوات',
            child: Container(
              width:
                  (MediaQuery.sizeOf(context).width -
                      32 -
                      28 -
                      (columns - 1) * 5) /
                  columns,
              height:
                  (MediaQuery.sizeOf(context).width -
                      32 -
                      28 -
                      (columns - 1) * 5) /
                  columns,
              decoration: BoxDecoration(
                color: day.beforeFirstUse
                    ? Colors.transparent
                    : day.prayers == 0
                    ? empty
                    : Palette.brand.withValues(
                        alpha: 0.16 + 0.84 * (day.prayers / 5),
                      ),
                borderRadius: BorderRadius.circular(5),
                border: day.beforeFirstUse
                    ? Border.all(color: empty)
                    : day.complete
                    ? Border.all(color: Palette.brand, width: 1.4)
                    : null,
              ),
            ),
          ),
      ],
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final muted = dark ? Palette.darkMuted : Palette.muted;
    return Center(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(32, 24, 32, 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 62,
              height: 62,
              decoration: BoxDecoration(
                color: dark ? Palette.darkSurface : Palette.surface,
                shape: BoxShape.circle,
                border: Border.all(
                  color: dark ? Palette.darkLine : Palette.line,
                ),
              ),
              child: Icon(icon, size: 26, color: muted),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 5),
            Text(
              body,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: muted),
            ),
          ],
        ),
      ),
    );
  }
}
