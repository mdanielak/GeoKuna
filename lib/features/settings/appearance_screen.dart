import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/style/app_style.dart';
import '../../l10n/l10n.dart';
import 'app_preferences.dart';

/// Look of the app and of its maps, each chosen from four small pictures.
class AppearanceScreen extends ConsumerStatefulWidget {
  const AppearanceScreen({super.key});

  @override
  ConsumerState<AppearanceScreen> createState() => _AppearanceScreenState();
}

class _AppearanceScreenState extends ConsumerState<AppearanceScreen> {
  bool _busy = false;
  String? _error;

  Future<void> _save(
    Future<void> Function(AppPreferencesController) save,
    String error,
  ) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await save(ref.read(appPreferencesProvider.notifier));
    } catch (e, st) {
      debugPrint('AppearanceScreen error: $e\n$st');
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final title = Theme.of(context).textTheme.titleLarge;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.appearanceTitle)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: ref
                .watch(appPreferencesProvider)
                .when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (_, _) => Center(child: Text(l10n.settingsLoadError)),
                  data: (value) => ListView(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
                    children: [
                      Text(l10n.appStyleTitle, style: title),
                      const SizedBox(height: 4),
                      Text(l10n.appStyleHint),
                      const SizedBox(height: 12),
                      _PictureChoice<AppStyle>(
                        options: AppStyle.values,
                        value: value.style,
                        picture: (style) =>
                            'assets/v2/style_${style.name}.webp',
                        aspectRatio: .82,
                        label: (style) => style.label(l10n),
                        description: (style) => style.description(l10n),
                        onChanged: (style) => _save(
                          (p) => p.setStyle(style),
                          l10n.appStyleSaveError,
                        ),
                      ),
                      const SizedBox(height: 28),
                      Text(l10n.mapLookTitle, style: title),
                      const SizedBox(height: 4),
                      Text(l10n.mapLookHint),
                      const SizedBox(height: 12),
                      _PictureChoice<MapAppearance>(
                        options: MapAppearance.values,
                        value: value.appearance,
                        picture: (map) => 'assets/v2/map_${map.name}.webp',
                        aspectRatio: 1.15,
                        label: (map) => map.label(l10n),
                        description: (map) => map.description(l10n),
                        onChanged: (map) => _save(
                          (p) => p.setAppearance(map),
                          l10n.mapStyleSaveError,
                        ),
                      ),
                      if (_error != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Semantics(
                            liveRegion: true,
                            child: Text(
                              _error!,
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.error,
                              ),
                            ),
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

/// Options as pictures, two in a row (one with large text, four on a wide
/// screen).
class _PictureChoice<T> extends StatelessWidget {
  const _PictureChoice({
    required this.options,
    required this.value,
    required this.picture,
    required this.aspectRatio,
    required this.label,
    required this.description,
    required this.onChanged,
  });
  final List<T> options;
  final T value;
  final String Function(T) picture, label, description;
  final double aspectRatio;
  final ValueChanged<T> onChanged;

  static const _gap = 10.0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final large = MediaQuery.textScalerOf(context).scale(10) > 14;
      final columns = large
          ? 1
          : constraints.maxWidth >= 560
          ? 4
          : 2;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: _gap,
        children: [
          for (var i = 0; i < options.length; i += columns)
            // Cards in a row are equally tall.
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: _gap,
                children: [
                  for (final option in options.skip(i).take(columns))
                    Expanded(child: _card(context, option)),
                ],
              ),
            ),
        ],
      );
    },
  );

  Widget _card(BuildContext context, T option) {
    final theme = Theme.of(context);
    final selected = option == value;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      button: true,
      child: Card.filled(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        color: selected ? theme.colorScheme.secondaryContainer : null,
        child: InkWell(
          onTap: () {
            if (!selected) onChanged(option);
          },
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(
                  child: AspectRatio(
                    aspectRatio: aspectRatio,
                    child: Image.asset(picture(option), fit: BoxFit.cover),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        label(option),
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      selected
                          ? Icons.radio_button_checked
                          : Icons.radio_button_off,
                      size: 20,
                      color: selected
                          ? theme.colorScheme.primary
                          : theme.colorScheme.onSurfaceVariant,
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(description(option), style: theme.textTheme.bodySmall),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
