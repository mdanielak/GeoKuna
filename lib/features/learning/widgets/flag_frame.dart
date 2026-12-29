import 'package:material_ui/material_ui.dart';

import '../../../app/style/geo_look.dart';
import '../../../app/theme.dart';
import '../../../l10n/l10n.dart';

/// Flag or coat of arms on a light grey field, so that white parts stay
/// visible. A tap shows it on nearly the whole screen.
class FlagFrame extends StatelessWidget {
  const FlagFrame({
    super.key,
    required this.assetPath,
    required this.semanticLabel,
    this.width,
    this.height = 156,
    this.maxWidth = double.infinity,
    this.padding = 8,
    this.borderRadius = 12,
    this.showZoom = false,
  });

  final String assetPath;
  final String semanticLabel;

  /// Fixed width; otherwise the frame follows the flag up to [maxWidth].
  final double? width;
  final double height, maxWidth;
  final double padding;
  final double borderRadius;

  /// A magnifying glass in the corner; small frames have no room for it.
  final bool showZoom;

  /// Height in a question: takes what four answers leave free, so on a small
  /// phone it does not push them off the screen.
  static double questionHeight(double viewport) =>
      (viewport - 400).clamp(156.0, 232.0);

  @override
  Widget build(BuildContext context) {
    final colors = GeoColors.of(context);
    void open() => showFlagPreview(context, assetPath, semanticLabel);
    final radius = BorderRadius.circular(
      GeoLook.of(context).corner(borderRadius),
    );
    final frame = ConstrainedBox(
      constraints: width == null
          ? BoxConstraints(maxHeight: height, maxWidth: maxWidth)
          : BoxConstraints.tightFor(width: width, height: height),
      child: Material(
        color: colors.flagFrame,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: colors.flagFrameBorder),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: open,
          child: Padding(
            padding: EdgeInsets.all(padding),
            child: Image.asset(
              assetPath,
              fit: BoxFit.contain,
              filterQuality: FilterQuality.medium,
            ),
          ),
        ),
      ),
    );
    return Semantics(
      image: true,
      button: true,
      label: semanticLabel,
      onTap: open,
      onTapHint: context.l10n.enlarge,
      excludeSemantics: true,
      child: !showZoom
          ? frame
          : Stack(
              clipBehavior: Clip.none,
              children: [
                frame,
                Positioned(
                  right: -12,
                  bottom: -12,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.surface,
                        shape: BoxShape.circle,
                        border: Border.all(color: colors.flagFrameBorder),
                      ),
                      child: const Padding(
                        padding: EdgeInsets.all(5),
                        child: Icon(Icons.zoom_in, size: 20),
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

/// The flag alone on a dark background. Says nothing more than the question
/// does: [semanticLabel] is the one of the frame.
Future<void> showFlagPreview(
  BuildContext context,
  String assetPath,
  String semanticLabel,
) => showGeneralDialog<void>(
  context: context,
  barrierDismissible: true,
  barrierLabel: context.l10n.closePreview,
  barrierColor: const Color(0xF2101614),
  transitionDuration: MediaQuery.disableAnimationsOf(context)
      ? Duration.zero
      : const Duration(milliseconds: 180),
  transitionBuilder: (_, animation, _, child) => FadeTransition(
    opacity: animation,
    child: ScaleTransition(
      scale: Tween(
        begin: .92,
        end: 1.0,
      ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOut)),
      child: child,
    ),
  ),
  pageBuilder: (_, _, _) =>
      _FlagPreview(assetPath: assetPath, semanticLabel: semanticLabel),
);

class _FlagPreview extends StatefulWidget {
  const _FlagPreview({required this.assetPath, required this.semanticLabel});
  final String assetPath, semanticLabel;

  @override
  State<_FlagPreview> createState() => _FlagPreviewState();
}

class _FlagPreviewState extends State<_FlagPreview> {
  /// Sideways: a wide flag fills an upright phone (the app does not turn).
  bool _turned = false;

  /// Coats of arms are already upright, so turning would only shrink them.
  bool _tall = false;
  late final ImageStream _image;
  late final _listener = ImageStreamListener((info, synchronous) {
    final tall = info.image.height >= info.image.width;
    info.dispose();
    if (tall && mounted) setState(() => _tall = true);
  }, onError: (_, _) {});

  @override
  void initState() {
    super.initState();
    _image = AssetImage(widget.assetPath).resolve(ImageConfiguration.empty)
      ..addListener(_listener);
  }

  @override
  void dispose() {
    _image.removeListener(_listener);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    void close() => Navigator.of(context).pop();
    final button = IconButton.styleFrom(
      foregroundColor: Colors.white,
      backgroundColor: Colors.white.withValues(alpha: .16),
      fixedSize: const Size.square(48),
    );
    final upright =
        MediaQuery.sizeOf(context).height > MediaQuery.sizeOf(context).width;
    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              spacing: 10,
              children: [
                if (upright && !_tall)
                  IconButton(
                    style: button,
                    tooltip: l10n.rotatePreview,
                    onPressed: () => setState(() => _turned = !_turned),
                    icon: const Icon(Icons.screen_rotation_outlined),
                  ),
                IconButton(
                  style: button,
                  tooltip: l10n.closePreview,
                  onPressed: close,
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              excludeFromSemantics: true,
              onTap: close,
              child: InteractiveViewer(
                maxScale: 5,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
                  child: Center(
                    child: RotatedBox(
                      quarterTurns: _turned ? 1 : 0,
                      child: Image.asset(
                        widget.assetPath,
                        semanticLabel: widget.semanticLabel,
                        width: 2000,
                        height: 2000,
                        fit: BoxFit.contain,
                        filterQuality: FilterQuality.high,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
