import 'dart:convert';
import 'dart:js_interop';

import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';

// web/offline.js
@JS('geoKunaMaterials')
external JSPromise<JSString> _materials(
  JSBoolean download,
  JSFunction progress,
);
@JS('geoKunaMaterialsBusy')
external JSBoolean _downloading();
@JS('geoKunaMaterialsStop')
external void _stop();

List<Widget> offlineMaterials() => const [SizedBox(height: 16), _OfflineCard()];

class _OfflineCard extends StatefulWidget {
  const _OfflineCard();
  @override
  State<_OfflineCard> createState() => _OfflineCardState();
}

class _OfflineCardState extends State<_OfflineCard> {
  bool _busy = false, _failed = false;

  /// Bytes saved in this download and all it has to save.
  (double, double)? _progress;

  /// Bytes still missing, bytes of the whole pack and why a download ended.
  ({double missing, double size, String? reason})? _state;

  @override
  void initState() {
    super.initState();
    // Says at once whether anything is missing; follows a running download.
    _run(false);
  }

  Future<void> _run(bool download) async {
    setState(() {
      _busy = download || _downloading().toDart;
      _failed = false;
      _progress = null;
    });
    try {
      final result = await _materials(
        download.toJS,
        ((double done, double total) {
          if (mounted) setState(() => _progress = (done, total));
        }).toJS,
      ).toDart;
      final json = jsonDecode(result.toDart) as Map<String, dynamic>;
      if (!mounted) return;
      setState(
        () => _state = (
          missing: (json['missing'] as num).toDouble(),
          size: (json['size'] as num).toDouble(),
          reason: json['reason'] as String?,
        ),
      );
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final state = _state;
    final complete = state != null && state.missing == 0;
    double mb(double bytes) => bytes / 1e6;
    final problem = _failed
        ? l10n.offlineError
        : switch (state?.reason) {
            'stopped' => l10n.offlineStopped,
            'network' => l10n.offlineNetwork,
            'space' => l10n.offlineSpace,
            _ => null,
          };
    return Card.filled(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.offlineTitle, style: theme.textTheme.titleLarge),
            const SizedBox(height: 6),
            Text(l10n.offlineHelp),
            const SizedBox(height: 14),
            if (_busy) ...[
              LinearProgressIndicator(
                value: switch (_progress) {
                  (final done, final total) when total > 0 => done / total,
                  _ => null,
                },
                semanticsLabel: l10n.offlineProgress,
              ),
              const SizedBox(height: 8),
              if (_progress case (final done, final total))
                Text(l10n.offlineDownloading(mb(done), mb(total))),
              const SizedBox(height: 10),
              OutlinedButton(
                // An external function cannot be passed directly.
                onPressed: () => _stop(),
                child: Text(l10n.offlineStop),
              ),
            ] else ...[
              Semantics(
                liveRegion: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (problem != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text(
                          problem,
                          style: state?.reason == 'stopped' && !_failed
                              ? null
                              : TextStyle(color: theme.colorScheme.error),
                        ),
                      ),
                    if (state != null && !_failed)
                      Row(
                        children: [
                          Icon(
                            complete
                                ? Icons.check_circle
                                : Icons.download_outlined,
                            color: theme.colorScheme.primary,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              complete
                                  ? l10n.offlineComplete(mb(state.size))
                                  : l10n.offlineMissing(
                                      mb(state.missing),
                                      mb(state.size),
                                    ),
                              style: theme.textTheme.titleSmall,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              if (complete || _failed)
                OutlinedButton(
                  onPressed: () => _run(false),
                  child: Text(l10n.offlineCheck),
                )
              else
                FilledButton(
                  onPressed: state == null ? null : () => _run(true),
                  child: Text(l10n.offlineDownload),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
