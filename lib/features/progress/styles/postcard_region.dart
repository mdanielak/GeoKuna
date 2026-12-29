import 'dart:math' as math;

import 'package:diacritic/diacritic.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/style/geo_look.dart';
import '../../../app/style/postcard_parts.dart';
import '../../../app/style/style_parts.dart';
import '../../../l10n/l10n.dart';
import '../../atlas/catalog.dart';
import '../../atlas/continent.dart';
import '../area_symbol.dart';
import '../progress_map.dart';
import '../region_progress.dart';
import 'atlas_region.dart' show CategoryTabs;

/// An area as a stamp album: a stamp for each area qualified, faded when its
/// review is due, and a labelled gap for the rest.
class PostcardRegion extends StatelessWidget {
  const PostcardRegion(this.progress, {super.key});
  final RegionProgress progress;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final white = Theme.of(context).textTheme.bodyMedium
        ?.copyWith(color: PostcardColors.cream);
    final countries =
        [
          for (final country in progress.countries)
            if (progress.states.containsKey(country.id)) country,
        ]..sort(
          (a, b) =>
              removeDiacritics(a.name).compareTo(removeDiacritics(b.name)),
        );
    bool qualified(Country c) => progress.states[c.id] == AreaState.qualified;
    bool due(Country c) => progress.due.contains(c.id);
    final gaps = countries.where((c) => !qualified(c)).toList()
      // Those already being learned first.
      ..sort(
        (a, b) => (progress.states[a.id]!.index).compareTo(
          progress.states[b.id]!.index,
        ),
      );
    return Material(
      type: MaterialType.transparency,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  container: true,
                  label: progress.spoken(l10n),
                  excludeSemantics: true,
                  child: Text(
                    l10n.albumCount(
                      progress.count(AreaState.qualified),
                      progress.states.length,
                    ),
                    style: GeoLook.of(context)
                        .title(20, color: PostcardColors.cream),
                  ),
                ),
                const SizedBox(height: 2),
                Text(l10n.albumHint, style: white),
                CategoryTabs(progress, color: PostcardColors.cream),
              ],
            ),
          ),
          for (final (title, areas) in [
            (
              l10n.albumRefresh,
              countries.where((c) => qualified(c) && due(c)).toList(),
            ),
            (
              l10n.mapStateQualified,
              countries.where((c) => qualified(c) && !due(c)).toList(),
            ),
            (l10n.albumEmpty, gaps),
          ])
            if (areas.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          title,
                          style: GeoLook.of(context)
                              .title(18, color: PostcardColors.cream),
                        ),
                      ),
                    ),
                    Text('${areas.length}', style: white),
                  ],
                ),
              ),
              _AlbumRows(progress: progress, areas: areas),
            ],
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              children: [
                Text(progress.status, style: white),
                if (progress.waiting.isNotEmpty)
                  TextButton(
                    style: TextButton.styleFrom(
                      foregroundColor: PostcardColors.cream,
                    ),
                    onPressed: progress.openReviews,
                    child: Text(
                      '${l10n.toReviewTitle} (${progress.waiting.length})',
                    ),
                  ),
                if (progress.hard > 0)
                  TextButton(
                    style: TextButton.styleFrom(
                      foregroundColor: PostcardColors.cream,
                    ),
                    onPressed: progress.openHard,
                    child: Text(l10n.statusHardCount(progress.hard)),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Rows of stamps in the clear strips of an album page.
class _AlbumRows extends StatelessWidget {
  const _AlbumRows({required this.progress, required this.areas});
  final RegionProgress progress;
  final List<Country> areas;

  static const _cell = 78.0, _gap = 9.0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final scale = MediaQuery.textScalerOf(context).scale(10) / 10;
      final width = _cell * scale.clamp(1, 1.7);
      final inner = constraints.maxWidth - 32;
      final columns = ((inner + _gap) / (width + _gap)).floor().clamp(1, 12);
      final cell = (inner - _gap * (columns - 1)) / columns;
      final size = Size(cell.clamp(0, width * 1.25), width);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < areas.length; i += columns)
            Stack(
              children: [
                // The clear strip that holds the lower half of the stamps.
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: size.height * .42,
                  child: const DecoratedBox(
                    decoration: BoxDecoration(
                      color: Color(0x17FFFFFF),
                      border: Border(top: BorderSide(color: Color(0x59FFFFFF))),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 5, 16, 10),
                  child: Row(
                    spacing: _gap,
                    children: [
                      for (final (offset, country)
                          in areas.skip(i).take(columns).indexed)
                        SizedBox.fromSize(
                          size: size,
                          child: _Slot(
                            progress: progress,
                            country: country,
                            index: i + offset,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
        ],
      );
    },
  );
}

class _Slot extends StatelessWidget {
  const _Slot({
    required this.progress,
    required this.country,
    required this.index,
  });
  final RegionProgress progress;
  final Country country;
  final int index;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = progress.states[country.id]!;
    final due = progress.due.contains(country.id);
    final qualified = state == AreaState.qualified;
    void open() => progress.openCountry(country);
    return Semantics(
      button: true,
      onTap: open,
      label: [
        country.name,
        switch (state) {
          AreaState.qualified => l10n.mapStateQualified,
          AreaState.learning => l10n.mapStateLearning,
          AreaState.fresh => l10n.mapStateNew,
        },
        if (due) l10n.mapStateReview,
      ].join(', '),
      excludeSemantics: true,
      child: qualified ? _stamp(context, due, open) : _gap(context, due, open),
    );
  }

  /// In two lines at most; the longest word sets the size of the letters.
  Widget _name(BuildContext context, Color color) => LayoutBuilder(
    builder: (context, constraints) {
      final style = GeoLook.of(context)
          .title(12.5, color: color, weight: FontWeight.w600);
      final scaler = MediaQuery.textScalerOf(context);
      final longest = country.name
          .split(RegExp('[ -]'))
          .map((word) => paintedText(word, style, scaler: scaler).width)
          .fold<double>(1, math.max);
      final fit = math.min(1.0, (constraints.maxWidth - 1) / longest);
      return Text(
        country.name,
        textAlign: TextAlign.center,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: style.copyWith(fontSize: 12.5 * fit),
      );
    },
  );

  Widget _stamp(BuildContext context, bool due, VoidCallback open) {
    return Transform.rotate(
      angle: const [-.026, .014, -.009, .028, 0.0][index % 5],
      child: Material(
        color: PostcardColors.paper,
        shape: const StampBorder(),
        clipBehavior: Clip.antiAlias,
        elevation: 2,
        child: InkWell(
          onTap: open,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(6, 9, 6, 7),
                child: Column(
                  children: [
                    Expanded(
                      child: Opacity(
                        opacity: due ? .4 : 1,
                        child: FittedBox(
                          child: AreaSymbol(
                            progress.map?.flags[country.id],
                            framed: progress.region != Continent.poland,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    _name(context, PostcardColors.ink),
                  ],
                ),
              ),
              if (!due)
                Positioned(
                  right: -8,
                  top: -8,
                  child: Transform.rotate(
                    angle: index * .4,
                    child: const Postmark(size: 42, color: Color(0x991F3B50)),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _gap(BuildContext context, bool due, VoidCallback open) {
    final learning = progress.states[country.id] == AreaState.learning;
    return Material(
      color: learning ? const Color(0x24FFFFFF) : Colors.transparent,
      shape: RoundedRectangleBorder(
        side: BorderSide(
          color: PostcardColors.cream.withValues(alpha: learning ? .8 : .42),
        ),
      ),
      child: InkWell(
        onTap: open,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 5),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (due)
                Container(
                  width: 9,
                  height: 9,
                  margin: const EdgeInsets.only(bottom: 5),
                  decoration: const BoxDecoration(
                    color: Color(0xFFF2B441),
                    shape: BoxShape.circle,
                  ),
                ),
              Flexible(child: _name(context, PostcardColors.cream)),
            ],
          ),
        ),
      ),
    );
  }
}
