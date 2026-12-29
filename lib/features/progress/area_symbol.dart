import 'package:material_ui/material_ui.dart';

import '../../app/style/geo_look.dart';

/// Flag or coat of arms; the space stays while the pack is loading.
class AreaSymbol extends StatelessWidget {
  const AreaSymbol(this.asset, {super.key, required this.framed});
  final String? asset;

  /// A flag needs an edge on a light card; a coat of arms has its own.
  final bool framed;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 40,
    height: 28,
    child: asset == null
        ? null
        : FittedBox(
            child: DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: BoxDecoration(
                border: framed
                    ? Border.all(
                        color: GeoLook.of(context).fieldBorder,
                        width: .8,
                      )
                    : null,
              ),
              child: Image.asset(asset!, height: 28, cacheHeight: 84),
            ),
          ),
  );
}
