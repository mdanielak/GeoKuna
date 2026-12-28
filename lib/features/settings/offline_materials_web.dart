import 'dart:convert';
import 'dart:js_interop';

import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';

@JS('geoKunaMaterials')
external JSPromise<JSString> _materials(
  JSBoolean download,
  JSFunction progress,
);

List<Widget> offlineMaterials() => const [SizedBox(height: 16), _OfflineCard()];

class _OfflineCard extends StatefulWidget {
  const _OfflineCard();
  @override
  State<_OfflineCard> createState() => _OfflineCardState();
}

class _OfflineCardState extends State<_OfflineCard> {
  bool busy = false;
  double? progress;
  String? status;

  Future<void> run(bool download) async {
    setState(() {
      busy = true;
      progress = null;
      status = null;
    });
    try {
      final result = await _materials(
        download.toJS,
        ((double value) {
          if (mounted) setState(() => progress = value);
        }).toJS,
      ).toDart;
      if (mounted) setState(() => status = _summary(result.toDart));
    } catch (_) {
      if (mounted) {
        setState(() => status = context.l10n.offlineError);
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  /// Numbers from `web/sw.js`. An older worker, active until the next start,
  /// still sends a ready Polish sentence.
  String _summary(String result) {
    if (!result.startsWith('{')) return result;
    final json = jsonDecode(result) as Map<String, dynamic>;
    double mb(String key) => (json[key] as num) / 1e6;
    final missing = (json['missing'] as num).toInt();
    return missing == 0
        ? context.l10n.offlineComplete(mb('size'))
        : context.l10n.offlineMissing(
            missing,
            (json['total'] as num).toInt(),
            mb('missingSize'),
            mb('size'),
          );
  }

  @override
  Widget build(BuildContext context) => Card.filled(
    margin: EdgeInsets.zero,
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            context.l10n.offlineTitle,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 6),
          Text(context.l10n.offlineHelp),
          if (busy)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: LinearProgressIndicator(
                value: progress,
                semanticsLabel: context.l10n.offlineProgress,
              ),
            ),
          if (status != null)
            Semantics(
              liveRegion: true,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(status!),
              ),
            ),
          OutlinedButton(
            onPressed: busy ? null : () => run(false),
            child: Text(context.l10n.offlineCheck),
          ),
          FilledButton(
            onPressed: busy ? null : () => run(true),
            child: Text(context.l10n.offlineDownload),
          ),
        ],
      ),
    ),
  );
}
