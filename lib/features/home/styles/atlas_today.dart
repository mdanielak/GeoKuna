import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/style/atlas_parts.dart';
import '../../../app/style/geo_look.dart';
import '../../../app/style/style_parts.dart';
import '../../../l10n/l10n.dart';
import '../../atlas/continent.dart';
import '../today.dart';

/// Today as a sheet of a school atlas: the kuna in a map frame with a title
/// box, a scale bar of progress and the trainings as a map legend.
class AtlasToday extends StatelessWidget {
  const AtlasToday(this.data, {super.key});
  final TodayData data;

  @override
  Widget build(BuildContext context) {
    final look = GeoLook.of(context);
    final l10n = context.l10n;
    return Scaffold(
      appBar: todayAppBar(context),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: stylePageWidth(context)),
            child: AtlasIndex(
              continent: data.continent,
              onSelected: data.select,
              child: FillingPage(
                padding: const EdgeInsets.fromLTRB(16, 4, 14, 6),
                children: [
                  const StorageWarning(),
                  StreakRescueCard(continent: data.continent),
                  Expanded(child: _picture(context)),
                  const SizedBox(height: 12),
                  TodayActions(
                    data: data,
                    button: (_, action) => LargeWords(
                      child: _StartBar(
                        action: action,
                        onPressed: () => data.open(context, action.path),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  MapProgressLink(data, builder: ScaleBar.new),
                  const SizedBox(height: 12),
                  Semantics(
                    header: true,
                    child: Text(l10n.practiseSeparately, style: look.title(19)),
                  ),
                  const SizedBox(height: 5),
                  Divider(height: 1, color: look.ink),
                  for (final (index, item) in data.trainings.indexed) ...[
                    if (index > 0) const Divider(height: 1),
                    DottedRow(
                      symbol: MapSymbol(
                        item.topic,
                        shield: data.continent == Continent.poland,
                      ),
                      name: item.name,
                      semanticLabel: l10n.trainingLabel(item.name),
                      value: Text(
                        item.progress == null
                            ? ''
                            : l10n.tokensOf(
                                item.progress!.qualifiedCount,
                                item.progress!.totalCount,
                              ),
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                      onTap: () => data.open(context, item.path),
                    ),
                  ],
                  const Divider(height: 1),
                  LevelLine(data),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _picture(BuildContext context) => HorizontalSwipe(
    continent: data.continent,
    onSwipe: data.select,
    child: Stack(
      children: [
        const SizedBox(height: 240, width: double.infinity),
        Positioned.fill(
          child: NeatFrame(
            child: Stack(
              fit: StackFit.expand,
              children: [
                RegionPicture(
                  continent: data.continent,
                  localDay: data.localDay,
                  width: MediaQuery.sizeOf(context).width.clamp(180, 680),
                ),
                Positioned(
                  top: 0,
                  right: 0,
                  child: LargeWords(child: _StreakBox(data: data)),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: FractionallySizedBox(
                    alignment: Alignment.bottomLeft,
                    widthFactor: .76,
                    child: LargeWords(child: _TitleBox(data: data)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

/// The map's title in its corner: the area and the plan of the day.
class _TitleBox extends StatelessWidget {
  const _TitleBox({required this.data});
  final TodayData data;

  @override
  Widget build(BuildContext context) {
    final look = GeoLook.of(context);
    final overview = data.daily.asData?.value;
    final plan = overview == null ? null : TodayPlan.of(context, overview);
    return Container(
      padding: const EdgeInsets.fromLTRB(11, 7, 12, 8),
      decoration: BoxDecoration(
        color: look.paper,
        border: Border(
          top: BorderSide(color: look.ink, width: 1.2),
          right: BorderSide(color: look.ink, width: 1.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                data.continent.label(context.l10n),
                style: look.title(32),
              ),
            ),
          ),
          if (plan != null) ...[
            const SizedBox(height: 3),
            if (!plan.ready)
              Text(
                plan.headline,
                style: look.title(16, weight: FontWeight.w600),
              ),
            Text(
              plan.note,
              style: look.italic(16, color: const Color(0xFF2C6A86)),
            ),
          ],
        ],
      ),
    );
  }
}

/// Where a map sheet carries its number: the streak.
class _StreakBox extends StatelessWidget {
  const _StreakBox({required this.data});
  final TodayData data;

  @override
  Widget build(BuildContext context) {
    final look = GeoLook.of(context);
    final l10n = context.l10n;
    void open() => context.push('/learning/${data.continent.name}');
    return Semantics(
      button: true,
      onTap: open,
      label: streakLabel(l10n, data.streak),
      excludeSemantics: true,
      child: Material(
        color: look.paper,
        shape: Border(
          left: BorderSide(color: look.ink, width: 1.2),
          bottom: BorderSide(color: look.ink, width: 1.2),
        ),
        child: InkWell(
          onTap: open,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 11),
            child: Text(
              l10n.streakLine(l10n.daysCount(data.streak?.current ?? 0)),
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(fontWeight: FontWeight.w500),
            ),
          ),
        ),
      ),
    );
  }
}

class _StartBar extends StatelessWidget {
  const _StartBar({required this.action, required this.onPressed});
  final TodayAction action;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final look = GeoLook.of(context);
    final calm = action.calmIcon != null;
    final style = Theme.of(context).textTheme.titleMedium
        ?.copyWith(fontSize: 20, fontWeight: FontWeight.w700);
    final child = Row(
      children: [
        Expanded(
          child: Text(
            action.label,
            style: style?.copyWith(color: calm ? look.ink : Colors.white),
          ),
        ),
        const SizedBox(width: 8),
        Icon(action.calmIcon ?? Icons.arrow_forward),
      ],
    );
    const size = Size.fromHeight(54);
    const padding = EdgeInsets.symmetric(horizontal: 20, vertical: 8);
    return calm
        ? OutlinedButton(
            style: OutlinedButton.styleFrom(
              minimumSize: size,
              padding: padding,
              backgroundColor: look.surface,
              side: BorderSide(color: look.ink, width: 1.4),
            ),
            onPressed: onPressed,
            child: child,
          )
        : FilledButton(
            style: FilledButton.styleFrom(minimumSize: size, padding: padding),
            onPressed: onPressed,
            child: child,
          );
  }
}
