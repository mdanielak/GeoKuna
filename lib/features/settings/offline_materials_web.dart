import 'dart:js_interop';

import 'package:material_ui/material_ui.dart';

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
      if (mounted) setState(() => status = result.toDart);
    } catch (_) {
      if (mounted) {
        setState(
          () => status = 'Nie udało się sprawdzić materiałów. Sprawdź połączenie, miejsce w przeglądarce i odśwież stronę.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Card.filled(
    margin: EdgeInsets.zero,
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Nauka offline', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 6),
          const Text(
            'Zapisz mapy, flagi i materiały wszystkich obszarów w tej przeglądarce. Pozostań na ekranie do końca pobierania. Po aktualizacji sprawdź kompletność.',
          ),
          if (busy)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: LinearProgressIndicator(
                value: progress,
                semanticsLabel: 'Materiały offline',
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
            child: const Text('Sprawdź rozmiar i kompletność'),
          ),
          FilledButton(
            onPressed: busy ? null : () => run(true),
            child: const Text('Pobierz brakujące materiały'),
          ),
        ],
      ),
    ),
  );
}
