# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

# GeoKuna — kontekst dla Claude Code

Offline'owa aplikacja Flutter (Web/PWA + Android) do nauki geografii z powtórkami FSRS.
Przepływ: UI → Riverpod → repozytorium → Drift; reguły nauki to czyste funkcje poza
widgetami; `Continent` wybiera paczki danych, providery i zakres repozytorium.
Szczegóły: `docs/ARCHITECTURE.md`, `docs/LEARNING.md`, `docs/CONTENT.md`, `docs/DEVELOPMENT.md`.

Zasady produktu i weryfikacji: `AGENTS.md` (wczytywany automatycznie). Jego role
Sol/Luna/Terra/Astra, modele GPT i skille `dart-flutter:*` dotyczą Codexa — Claude pracuje
sam; subagenci tylko na prośbę użytkownika. Odpowiadaj po polsku.
Testy i dokumentację utrzymuj zwięzłe: rozbudowuj istniejące `docs/*.md`, historia w `docs/archive/`.

## Komendy
- SDK (Flutter 3.50): Linux — `export PATH="$HOME/.local/share/geokuna/flutter/bin:$PATH"`; Windows — `I:\ai\flutter\bin` jest już w PATH
- `flutter test test/auto_level_test.dart --plain-name "fragment nazwy"` — pojedynczy plik/test; pełny zestaw raz przy integracji
- `flutter test 2>&1 | grep -E "^\s+\S+_test\.dart: |All tests passed" | sort -u` — wszystkie porażki (`tail -1` pokazuje tylko ostatnią)
- `dart format --output=none --set-exit-if-changed lib test && flutter analyze` — przed integracją
- Wydanie na GitHub Pages: skill `.agents/skills/geokuna-release/SKILL.md` (`--web-content-hash` obowiązkowe)
- `for s in map capitals names_en flags africa asia relief trivia context; do python3 tools/data_pipeline/build_$s.py --check; done`
- `for r in north_america south_america oceania; do python3 tools/data_pipeline/build_region.py $r --check; done; for r in poland usa; do python3 tools/data_pipeline/build_subdivisions.py $r --check; python3 tools/data_pipeline/build_subdivision_symbols.py $r --check; done; python3 tools/data_pipeline/build_relief_hd.py --check`
- Na Windows skrypty `tools/data_pipeline` uruchamiaj z `PYTHONUTF8=1` (inaczej czytają JSON jako cp1250)
- APK na Windows: `flutter build apk --release --android-project-arg=kotlin.incremental=false` (projekt na `I:`, pub cache na `C:` psuje przyrostowy Kotlin)
- `dart run build_runner build` — po zmianie tabel; `database.g.dart` jest w repo
- `/shots` — zrzuty kluczowych ekranów do przeglądu wyglądu (skill w `.claude/skills/shots/`)

## Kluczowe pliki
- `lib/features/learning/memory.dart` — adapter FSRS (oceny, Easy/Hard, limit 60 dni), `recoveringSkills`
- `lib/features/learning/session_repository.dart` — sesje i odpowiedzi, powtórki w serii, ręczny dobór
- `lib/features/learning/answer_consequences.dart` — jedna reguła skutków ocenionej odpowiedzi (origin, krok Automatycznego, powtórka); repozytorium tylko zapisuje (`_recordGraded`)
- `lib/features/learning/skill.dart` — umiejętność (`Skill`: kategoria × kraj × poziom): jedyne miejsce kluczy `topic:kraj:format`, hasła (`entryId`), wyższych poziomów i 12 umiejętności kraju
- `lib/features/learning/auto_level.dart` — automatyczny poziom trudności per hasło (`Automatyczny`: 3 błędy w dół / 2 trafienia w górę)
- `lib/features/learning/daily_planner.dart` — `plan` Dziś (regular/extra/placement/errors), poziom automatyczny, mylone pary, stałe serii
- `lib/features/learning/quiz_controller.dart` — otwarcie/odpowiedź/koniec serii; drogie widoki (plan, medale) odświeża dopiero na końcu serii
- `lib/features/learning/achievements.dart` — zaliczenia i medale; `streaks.dart` — passa
- `lib/l10n/app_pl.arb` i `app_en.arb` — teksty aplikacji (każdy klucz w obu) (nie wpisuj ich w kodzie); `context.l10n`, liczebniki przez `plural`, formy obszarów przez `select`
- `lib/app/style/geo_look.dart` — tokeny stylu aplikacji (`GeoLook.of(context)`); widoki stylów: `features/home/styles/`, `features/progress/styles/`, wspólne reguły Dziś: `features/home/today.dart`
- `lib/app/theme.dart` — tokeny: role Material + `GeoColors` (nie wpisuj `Color(0x…)` w UI; mapy: `map_style.dart`)
- `web/offline.js` + `tools/build_offline_packs.py` — „Nauka offline” (paczki po budowie web, wznawianie); `web/sw.js` — pamięć podręczna PWA
- `lib/features/atlas/country_map.dart` + `quiz_map_frame.dart` — mapa quizu, kadr łatwych poziomów
- `lib/features/progress/progress_map.dart` — nieruchoma mapa postępu (Moja nauka); bez zoomu, żeby nie blokowała przewijania
- `test/adaptive_learning_test.dart` — symulacja ucznia; pierwszy test do uruchomienia po zmianie reguł

## Pułapki
- Testy widgetów: Drift i assety wymagają `tester.runAsync`; po `ensureVisible` wywołaj `pumpAndSettle`
- `pumpAndSettle` wisi przy `CircularProgressIndicator` — użyj pętli `pump(Duration)`
- Provider widoczny na Dziś nie może wczytywać assetów sam (`Catalog.load`) — użyj
  `catalogProvider`; inaczej transakcja Drift blokuje bazę i testy przepływów wiszą
  (`dart_test.yaml` przerywa test po 60 s)
- Dziś ma dwa Scrollable (rząd kontynentów) — `scrollUntilVisible(..., scrollable: find.byType(Scrollable).first)`
- W `session_repository.dart` i `daily_planner.dart` `min` z Drift przesłania `dart:math` — używaj porównania
- Kadr quizu stosuj po `initialCameraFit` (post-frame po `onMapReady`)
- Zmiana reguł harmonogramu przesuwa terminy w testach — szukaj `Duration(days:` w `test/`
- Wielokąt flutter_map szerszy niż 180° długości jest „rozwijany” jak przez antypołudnik — dziel na pasy (`_outsideWindow`)
- Zrzuty z kafelkami rzeźby: najpierw `precacheImage` kafelków w `runAsync` i większy `imageCache`, inaczej mapa pusta
- Drift nie generuje `database.g.dart`, gdy w `database.dart` jest enum — trzymaj go w osobnym pliku (`progress_storage.dart`)
- W `FillingPage` (Dziś w stylach) nie używaj `LayoutBuilder` — strona liczy wysokość z góry (`IntrinsicHeight`)
- Hook po edycji formatuje pliki `.dart` (`.claude/hooks/dart-format.sh`): SDK z `~/.local/share/geokuna`
  albo `dart` z PATH; bez `jq` czyta ścieżkę `sed`-em (Windows). Edycje skryptami Pythona go omijają

## Skille zewnętrzne (`.claude/skills/`)
14 oficjalnych z `flutter/skills` @e5a88d2 (BSD, `LICENSE-flutter-skills`) i `flutter-ui` z
`Naimehossein77/claude-flutter-ui-skills` @da647c4 (MIT). Kopie, nie submoduły; aktualizacja =
ponowne skopiowanie. `ui-taste` (Uizze, Apache-2.0) to kopia z `.agents/skills/` (źródło w
`skills-lock.json`); pisany pod web/iOS, płatny MCP Uizze niepotrzebny. Zasady projektu mają pierwszeństwo: offline (bez `http`), zwięzłe testy
(skille testowe proponują więcej), kolory jako tokeny dopiero w etapie motywu.

## Zrzuty ekranu bez Chrome
Skill `/shots`: test złoty w scratchpadzie z `--update-goldens`; fonty Roboto i MaterialIcons
z `$SDK/bin/cache/artifacts/material_fonts/`. Zrzutów nie dodawaj do repozytorium.

## Agent skills

### Issue tracker

Zgłoszenia w GitHub Issues (mdanielak/GeoKuna, CLI `gh`). See `docs/agents/issue-tracker.md`.

### Triage labels

Domyślne etykiety: needs-triage, needs-info, ready-for-agent, ready-for-human, wontfix. See `docs/agents/triage-labels.md`.

### Domain docs

Jeden kontekst: `GLOSSARY.md` + `docs/adr/` w katalogu głównym. See `docs/agents/domain.md`.
