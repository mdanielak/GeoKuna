import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/style/geo_look.dart';
import '../../../app/style/postcard_parts.dart';
import '../../../app/style/style_parts.dart';
import '../../../l10n/l10n.dart';
import '../today.dart';

/// Today as mail from the kuna: a picture postcard, its written side with the
/// plan and a postmark, and the trainings as postage stamps.
class PostcardToday extends StatelessWidget {
  const PostcardToday(this.data, {super.key});
  final TodayData data;

  /// How far the written side covers the picture.
  static const _overlap = 40.0;

  @override
  Widget build(BuildContext context) {
    final look = GeoLook.of(context);
    final l10n = context.l10n;
    final white = Theme.of(context).textTheme.bodyMedium
        ?.copyWith(color: PostcardColors.cream);
    final total = data.map?.totalCount;
    return Scaffold(
      backgroundColor: look.bar,
      appBar: todayAppBar(context),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: stylePageWidth(context)),
            child: FillingPage(
              padding: const EdgeInsets.fromLTRB(14, 6, 14, 4),
              children: [
                const StorageWarning(),
                StreakRescueCard(continent: data.continent),
                Expanded(child: _picture(context)),
                _WrittenSide(data: data),
                const SizedBox(height: 14),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        l10n.practiseSeparately,
                        style: look.title(19, color: PostcardColors.cream),
                      ),
                    ),
                    if (total != null)
                      Text(l10n.qualifiedOutOf(total), style: white),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  spacing: 10,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (final (index, item) in data.trainings.indexed)
                      Flexible(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 170),
                          child: _TrainingStamp(
                            item: item,
                            color: const [
                              Color(0xFFA9C29B),
                              Color(0xFFDDB48A),
                              Color(0xFFAEC4D4),
                            ][index],
                            onTap: () => data.open(context, item.path),
                          ),
                        ),
                      ),
                  ],
                ),
                Material(
                  type: MaterialType.transparency,
                  child: LevelLine(data, color: PostcardColors.cream),
                ),
              ],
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
      clipBehavior: Clip.none,
      children: [
        const SizedBox(height: 230, width: double.infinity),
        Positioned(
          left: 8,
          right: 24,
          top: 4,
          bottom: -_overlap,
          child: Transform.rotate(
            angle: -.028,
            child: Material(
              color: PostcardColors.paper,
              elevation: 4,
              child: Padding(
                padding: const EdgeInsets.all(10),
                // Smooths the slanted edge; the picture itself would be ragged.
                child: ClipRect(
                  clipBehavior: Clip.antiAlias,
                  child: Transform.scale(
                    scale: 1.015,
                    child: RegionPicture(
                      continent: data.continent,
                      localDay: data.localDay,
                      width: MediaQuery.sizeOf(context).width.clamp(180, 680),
                      // A long note leaves a low picture: keep both ears.
                      alignment: const Alignment(0, -.45),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        Positioned(
          left: 24,
          right: 24,
          top: 22,
          child: Align(alignment: Alignment.topLeft, child: RegionPlate(data)),
        ),
      ],
    ),
  );
}

/// The kuna's note, the stamp with the streak on its postmark, the button.
class _WrittenSide extends StatelessWidget {
  const _WrittenSide({required this.data});
  final TodayData data;

  @override
  Widget build(BuildContext context) {
    final look = GeoLook.of(context);
    final l10n = context.l10n;
    final overview = data.daily.asData?.value;
    final plan = overview == null ? null : TodayPlan.of(context, overview);
    final large = MediaQuery.textScalerOf(context).scale(10) > 13;
    return Transform.rotate(
      angle: .009,
      child: Material(
        color: PostcardColors.letter,
        elevation: 4,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 14, 13),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 104),
                      child: Text(
                        [
                          l10n.postcardGreeting(data.continent.name),
                          if (plan != null)
                            plan.ready
                                ? l10n.postcardPlan(plan.note)
                                : '${_sentence(plan.headline)}\n'
                                      '${_sentence(plan.note)}',
                        ].join('\n'),
                        style: const TextStyle(
                          fontFamily: 'Kalam',
                          fontFamilyFallback: GeoLook.fontFallback,
                          fontSize: 18,
                          height: 1.3,
                          color: PostcardColors.pen,
                        ),
                      ),
                    ),
                  ),
                  if (!large) _Postage(data: data),
                ],
              ),
              const SizedBox(height: 8),
              TodayActions(
                data: data,
                color: PostcardColors.pen,
                button: (_, action) =>
                    LargeWords(child: _button(context, look, action)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// The plan's phrases as sentences of a letter.
  static String _sentence(String text) => text.isEmpty
      ? text
      : text[0].toUpperCase() +
            text.substring(1) +
            (RegExp(r'[.!?…]$').hasMatch(text) ? '' : '.');

  Widget _button(BuildContext context, GeoLook look, TodayAction action) {
    final calm = action.calmIcon != null;
    return FilledButton(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(54),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        backgroundColor: calm ? const Color(0xFF2F5573) : look.accent,
        foregroundColor: PostcardColors.cream,
      ),
      onPressed: () => data.open(context, action.path),
      child: Row(
        children: [
          Expanded(
            child: Text(
              action.label,
              style: look.title(21, color: PostcardColors.cream),
            ),
          ),
          const SizedBox(width: 8),
          Icon(action.calmIcon ?? Icons.arrow_forward),
        ],
      ),
    );
  }
}

class _Postage extends StatelessWidget {
  const _Postage({required this.data});
  final TodayData data;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    void open() => context.push('/learning/${data.continent.name}');
    return Semantics(
      button: true,
      onTap: open,
      label: streakLabel(l10n, data.streak),
      excludeSemantics: true,
      child: GestureDetector(
        onTap: open,
        child: SizedBox(
          width: 146,
          height: 112,
          child: Stack(
            children: [
              Positioned(
                right: 0,
                top: 0,
                child: Material(
                  color: PostcardColors.paper,
                  shape: const StampBorder(),
                  elevation: 2,
                  child: Container(
                    width: 78,
                    height: 92,
                    padding: const EdgeInsets.all(7),
                    child: ColoredBox(
                      color: const Color(0xFFE9B44C),
                      child: Image.asset(
                        'assets/v2/kuna_happy.webp',
                        cacheWidth: 240,
                        fit: BoxFit.cover,
                        alignment: Alignment.topCenter,
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                bottom: 0,
                child: Transform.rotate(
                  angle: -.24,
                  child: Postmark(
                    size: 84,
                    top: l10n.regionShort(data.continent.name).toUpperCase(),
                    middle: postmarkDate(data.localDay),
                    bottom: l10n.postcardStreak(data.streak?.current ?? 0),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TrainingStamp extends StatelessWidget {
  const _TrainingStamp({
    required this.item,
    required this.color,
    required this.onTap,
  });
  final TrainingItem item;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final look = GeoLook.of(context);
    return Semantics(
      button: true,
      onTap: onTap,
      label: context.l10n.trainingLabel(item.name),
      excludeSemantics: true,
      child: Material(
        color: PostcardColors.paper,
        shape: const StampBorder(),
        clipBehavior: Clip.antiAlias,
        elevation: 2,
        child: InkWell(
          onTap: onTap,
          child: Container(
            height: 122,
            padding: const EdgeInsets.all(7),
            child: Ink(
              color: color,
              padding: const EdgeInsets.fromLTRB(5, 3, 5, 5),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '${item.progress?.qualifiedCount ?? ''}',
                    textScaler: TextScaler.noScaling,
                    style: look.title(17, color: PostcardColors.ink),
                  ),
                  Expanded(child: Image.asset(item.art, fit: BoxFit.contain)),
                  const SizedBox(height: 4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      item.name,
                      style: look.title(17, color: PostcardColors.ink),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
