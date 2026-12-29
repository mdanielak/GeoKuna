import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'geo_look.dart';

/// Bottom navigation of the drawn styles: words and a line, no icons.
class StyleNavBar extends StatelessWidget {
  const StyleNavBar({
    super.key,
    required this.labels,
    required this.selected,
    required this.onSelected,
  });
  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final look = GeoLook.of(context);
    return Material(
      color: look.navBar,
      shape: Border(top: look.line),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            for (final (index, label) in labels.indexed)
              Expanded(
                child: Semantics(
                  selected: index == selected,
                  button: true,
                  child: InkWell(
                    onTap: () => onSelected(index),
                    child: Container(
                      height: 56,
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      decoration: BoxDecoration(
                        border: Border(
                          top: BorderSide(
                            color: index == selected
                                ? look.accent
                                : Colors.transparent,
                            width: 5,
                          ),
                          bottom: const BorderSide(
                            color: Colors.transparent,
                            width: 5,
                          ),
                        ),
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          label,
                          textScaler: drawingScaler(context)
                              .clamp(maxScaleFactor: 1.2),
                          style: look.title(
                            look.headingFamily == 'Barlow Condensed' ? 20 : 17,
                            color: look.onNavBar.withValues(
                              alpha: index == selected ? 1 : .8,
                            ),
                            weight: index == selected
                                ? FontWeight.w700
                                : FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A page that fills the screen and scrolls when it does not fit: one child
/// may be [Expanded] and takes the room that is left. Children must know
/// their height for a width, so no [LayoutBuilder] among them.
class FillingPage extends StatelessWidget {
  const FillingPage({
    super.key,
    required this.children,
    this.padding = EdgeInsets.zero,
  });
  final List<Widget> children;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => SingleChildScrollView(
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: constraints.maxHeight),
        child: IntrinsicHeight(
          child: Padding(
            padding: padding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ),
      ),
    ),
  );
}

/// Underlined words to choose one of a few views, like tabs of a book.
class UnderlineTabs extends StatelessWidget {
  const UnderlineTabs({
    super.key,
    required this.labels,
    required this.selected,
    required this.onSelected,
    required this.color,
  });
  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelected;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final look = GeoLook.of(context);
    final base = Theme.of(context).textTheme.titleMedium!;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: color.withValues(alpha: .6))),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (final (index, label) in labels.indexed)
              Semantics(
                button: true,
                selected: index == selected,
                child: InkWell(
                  onTap: () => onSelected(index),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 48),
                    margin: const EdgeInsets.only(right: 18),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      border: Border(
                        top: const BorderSide(
                          color: Colors.transparent,
                          width: 4,
                        ),
                        bottom: BorderSide(
                          color: index == selected
                              ? look.accent
                              : Colors.transparent,
                          width: 4,
                        ),
                      ),
                    ),
                    child: Text(
                      label,
                      style: base.copyWith(
                        color: color,
                        fontWeight: index == selected
                            ? FontWeight.w700
                            : FontWeight.w400,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Large drawn words (titles, boards, the start button) already are easy to
/// read; they grow less with the phone's text size, so that words stay whole.
class LargeWords extends StatelessWidget {
  const LargeWords({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      MediaQuery.withClampedTextScaling(maxScaleFactor: 1.35, child: child);
}

/// Widest page of a drawn style; a phone on its side gets a narrower one, or
/// the picture would show only a strip of the kuna.
double stylePageWidth(BuildContext context) {
  final size = MediaQuery.sizeOf(context);
  return size.width > size.height && size.height < 520 ? 500 : 720;
}

/// Text on a drawing.
TextPainter paintedText(
  String text,
  TextStyle style, {
  TextScaler scaler = TextScaler.noScaling,
  double maxWidth = double.infinity,
}) => TextPainter(
  text: TextSpan(text: text, style: style),
  textDirection: TextDirection.ltr,
  textScaler: scaler,
  maxLines: 1,
  ellipsis: '…',
)..layout(maxWidth: math.max(0, maxWidth));

/// Text size on drawings: grows with the phone's setting, up to a limit that
/// still fits the figure.
TextScaler drawingScaler(BuildContext context) =>
    MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.4);

/// How far the learner is on a way of [total] steps, with named milestones.
class Milestones {
  const Milestones({
    required this.value,
    required this.learning,
    required this.total,
    required this.steps,
    required this.caption,
  });

  /// Areas qualified and, after them, those being learned.
  final int value, learning, total;

  /// Position and name of each medal.
  final List<(int, String)> steps;
  final String caption;

  @override
  bool operator ==(Object other) =>
      other is Milestones &&
      other.value == value &&
      other.learning == learning &&
      other.total == total &&
      other.caption == caption;

  @override
  int get hashCode => Object.hash(value, learning, total, caption);
}
