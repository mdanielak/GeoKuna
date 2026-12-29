# Architektura i model danych

Modularny monolit Flutter, feature-first. Material 3, Riverpod (stan
i zależności), GoRouter (nawigacja), Drift/SQLite (postęp), flutter_map
z lokalną geometrią GeoJSON — bez kafelków i bez backendu.

## Moduły

| Katalog | Odpowiedzialność |
|---|---|
| `app/` | motyw, tokeny i wspólny nagłówek regionalny (`theme.dart`: `GeoTheme`, `GeoColors`, `regionAppBar`), routing (`app.dart`), providery (`providers.dart`) |
| `app/style/` | style aplikacji: `AppStyle` (wybór), `GeoLook` (tokeny stylu, `GeoLook.of(context)`), `styleFontsProvider` (litery czytane dopiero po wyborze), rysowane części: `atlas_parts`, `trail_parts`, `postcard_parts`, `style_parts` |
| `l10n/` | teksty aplikacji: `app_pl.arb` (szablon) i `app_en.arb`, `context.l10n` (`l10n.dart`), `AppLanguage`; wybór daje `languageProvider`, który przeładowuje też nazwy i ciekawostki; `app_localizations*.dart` generuje `flutter pub get` i nie ma ich w repo |
| `core/database/` | schemat Drift, migracje; `database.g.dart` jest w repo |
| `features/atlas/` | katalogi (`Catalog` i lekkie `CatalogMeta` bez GeoJSON) oraz parser GeoJSON (`catalog.dart`), `Continent`, `ContinentChips`, `CountryMap`, granice regionów (`region_bounds.dart`), style map, `QuizMapFrame` (kadr łatwych poziomów) |
| `features/learning/` | sesje i zapis (`session_repository.dart`), model sesji z cache'owanym `questionData` (`learning_session.dart`), typy domenowe (`learning_types.dart`), umiejętność i jej klucze (`skill.dart`), poziom automatyczny per hasło (`auto_level.dart`), skutki ocenionej odpowiedzi — origin, krok poziomu, powtórka (`answer_consequences.dart`), plan Dziś z parami (`daily_planner.dart`), logika ekranu quizu (`quiz_controller.dart`), adapter FSRS (`memory.dart`), stolice, flagi, ocena tekstu, medale (`achievements.dart`), passa i nagrody za passę (`streaks.dart`), reset, reakcje kuny, ciekawostki, ekran quizu i wydzielone widoki (`widgets/`) |
| `features/home/` | Dziś, atlas (z przełącznikiem obszarów i wizytówką kraju) i ekran „Jak działa GeoKuna?” (`how_it_works_screen.dart`) |
| `features/progress/` | Moja nauka (kontynent → kraje dla aktywnego poziomu z dziedziczeniem) i szczegóły umiejętności (`/progress?continent=...&country=...`) |
| `features/settings/` | preferencje (`app_preferences.dart`), arkusz wyboru poziomu (`difficulty_sheet.dart`), kopia postępu (`progress_backup.dart`), ekran ustawień z resetem |

Kształty (styl klasyczny; inne: `GeoLook.corner`): przyciski akcji mają promień 16, karty 20, dialogi 24 (motyw); pigułki tylko
dla chipów obszarów i przycisku na ilustracji Dziś.

Style: `GeoTheme.of(style)` buduje motyw z `GeoLook`. Co Dziś mówi i proponuje, liczy
`features/home/today.dart` (`TodayPlan`, `TodayData`), a dane obszaru `features/progress/region_progress.dart`;
widoki w `styles/` tylko je rysują, więc regułę zmienia się raz. Nowy styl = wpis w `AppStyle`, `GeoLook`,
`styleFonts`, dwa widoki i miniatura `assets/v2/style_<nazwa>.webp`. Test: `test/app_style_test.dart`.

Kolory: role Material z jednego ziarna (`GeoLook.seed`) na papierowym tle;
role spoza Material (odpowiedź dobra/zła/literówka, ciekawostka, ramka flagi,
dymek kuny, passa, medale) tylko w `GeoColors`. `GeoLook.overlay`
ustawia ciemne ikony paska statusu i dolnego paska nawigacji Androida na jasnym
tle (styl z `GeoLook.night`: jasne na ciemnym), a `regionAppBar` nakłada na zdjęcie wzmocniony gradient z lewej oraz górny scrim pod
pasek statusu. Palety map są osobno w `map_style.dart`. Typografia: Roboto z SDK (offline);
pogrubione są nagłówki z tematem pytania lub ekranu, pytania pomocnicze
(„Stolica?”) zostają zwykłe.

Kopia postępu: jeden plik JSON (`format: geokuna-progress`, `version`, `schema`)
ze wszystkimi tabelami; import sprawdza cały plik i zastępuje dane w jednej
transakcji. Zapis i odczyt pliku: `file_picker` (Android SAF, pobranie w Web).

Przepływ: UI → Riverpod → repozytorium → Drift. Reguły nauki są czystymi
funkcjami/klasami poza widgetami. `Continent` wybiera paczki, providery
i zakres repozytorium; ID krajów i kart są kanoniczne (bez prefiksu kontynentu).
`Continent.poland` i `Continent.usa` to obszary województw/stanów (ID ISO 3166-2);
`Continent` niesie też słownictwo pytań (herb/flaga, miasto wojewódzkie/stolica); formy wybiera
`select` po nazwie obszaru w plikach ARB, więc całe zdania są w tłumaczeniu, a nie sklejane w kodzie.

## Kluczowe decyzje

- Zapis próby, karty FSRS, dziennika i dnia aktywności to jedna transakcja.
  Klucz `(session_id, question_index)` + zablokowany przycisk chronią przed duplikatem.
  Stan po ocenie zostaje do „Następne pytanie”.
- Kolejność pytań losowana raz i utrwalana. Stolice i flagi zapisują migawkę
  faktów, aliasów i opcji; mapa zapisuje ID (geometria z bieżącej paczki —
  otwarte ryzyko przy przyszłej zmianie katalogu).
- Mapa regionalna: jeden świat Mercatora (`replicatesWorldLongitude=false`)
  omija pętlę powielania w flutter_map 8.3.2. Świat i geometria przez 180°
  wymagają ponownej oceny.
- Kadr quizu ustawiany po `initialCameraFit` (post-frame po `onMapReady`);
  zmiana stylu nie resetuje kamery; rozwiązanie po 3. błędzie dopasowuje kamerę raz.
- Etykiety błędnych krajów to `IgnorePointer` z jedną etykietą semantyczną.
- Dziś, Atlas i Moja nauka to gałęzie `StatefulShellRoute` z dolnym paskiem (Wstecz
  wraca do Dziś); quizy, ustawienia i szczegóły otwierają się nad paskiem.
- Błąd ładowania Dziś dotyczy tylko karty wyprawy; nawigacja pozostaje dostępna.
- Odświeżanie danych w `GeoKunaApp` reaguje na wznowienie aplikacji (`AppLifecycleState.resumed`) oraz zakończenie serii zamiast cyklicznych timerów w tle.
- Repozytorium nie zastępuje uszkodzonej bazy pustą.
- Preferencje: osobna tabela klucz/wartość; `AsyncNotifier` serializuje zapisy.
- Relief to lokalne kafelki XYZ (`TileLayer` + `AssetTileProvider`, z2–6; Polska do z8, USA do z7; `reliefTileTemplate`) pod interaktywnymi poligonami; poza oknem kontynentu maska morza.
- Nocne kolory map: `MapPalette(night:)`; kafelki rzeźby przyciemnia warstwa mnożąca `nightTiles`. Linie wybrzeża cieńsze przy oddaleniu, przeliczane co pół poziomu (`ZoomSteps`).
- Papierowy atlas: `coastRings` (linie wody), `MapGraticule`, `PaperAtlasFrame`, `CompassRose` (lewy górny róg) — wszystko w `map_style.dart`, bez gestów.

## Schemat SQLite (wersja 12)

| Tabela | Klucz | Zawartość |
|---|---|---|
| `sessions` | `id` (UUID) | `country_ids` (JSON, kolejność), `current_index`, `created_at`, `completed_at`, `continent`, `topic` (`map`/`capitals`/`flags`/`daily`), `difficulty` (format lub `mixed`), `question_data` (migawka JSON), `content_version` |
| `attempts` | `(session_id, question_index)` | `country_id`, `answer`, `correct`, `typo_accepted`, `topic`, `difficulty`, `answered_at` |
| `map_guesses` | `(session_id, question_index, guess_index)` | do 3 wyborów: `selected_country_id`, `correct`, `assisted`, `guessed_at` |
| `memory_cards` | `id` = `topic:country:difficulty` | `state` (JSON FSRS lub null), `due` (UTC), `introduced_at`, `review_count` |
| `memory_reviews` | `(session_id, question_index)` | `skill_id`, `rating`, `reviewed_at`, `was_new`, `applied`, `origin` (`daily`/`manual`/`retry`/`autoDemoted`/`control`/`placement`/historyczne `scaffold`, `assisted`, `recognition`), `review_log`, `auto_event` (`demoted`/`promoted`/`hit`/`miss`) i `auto_level` — krok poziomu Automatycznego tej odpowiedzi |
| `auto_levels` | `item_id` (`kategoria:country`) | `country_id`, `level`, `miss_streak`, `hit_streak`, `due_now`, `updated_at` |
| `memory_meta` | `key` | m.in. znacznik jednorazowego importu historii |
| `app_preference_entries` | `key` | `map_appearance`, `difficulty_<kontynent>`; nieznane wartości → relief/auto |
| `activity_days` | `(continent, local_date)` | `recorded_at` (UTC), `offset_minutes` |
| `awarded_medals` | `(continent, topic, level, medal)` | `earned_at`, `catalog_version`; medal 1/2/3 = 50/80/100% |
| `streak_saves` | `(continent, local_date)` | `kept` (żeton użyty / odmowa), `decided_at`; saldo żetonów liczone z dni nauki |

Indeksy (v8): `memory_reviews(skill_id, reviewed_at)`, `memory_reviews(reviewed_at)`,
`memory_cards(country_id)`, `attempts(country_id)`, `map_guesses(selected_country_id)`,
`sessions(topic, completed_at)`.

Uwagi:

- Otwarcie Dziś tylko czyta: medale liczy bez zapisu (`refresh(persist: false)`),
  a karty wstawia jedynie, gdy paczka dodała nowe. Medale zapisuje Moja nauka.

- Jedna aktywna sesja mapy, po jednej na każdy poziom stolic i flag, jedna `daily`
  na kontynent. `byId` odrzuca sesję innego kontynentu.
- `finish(id)` jest idempotentne; nie ocenia niewysłanego tekstu; rozpoczęte
  błędne pytanie mapy zamyka jako błąd bez ponownej oceny FSRS.
- Liczbowe ID kart FSRS: stolice/mapa i flagi mają rozłączne przestrzenie,
  `mapEasy`/`mapVeryEasy` osobny zakres (`memory.dart`). 5-znakowe kody ISO 3166-2
  (`PL-*`, `US-*`) dostają własny rozłączny zakres (`>= 10^13`, mieszczący się
  w bezpiecznym zakresie `2^53` dla Web JS), bez zmiany istniejących ID państw.

## Migracje

Żadna migracja nie usuwa prób, sesji, kart ani preferencji.

| Wersja | Zmiana |
|---|---|
| 1→2 | pola topic/difficulty/question_data; `selected_country_id` → `answer` |
| 2→3 | `memory_cards`, `memory_reviews`, `memory_meta`; jednorazowy idempotentny import historii |
| 3→4 | `map_guesses` (trzy próby mapy) |
| 4→5 | `sessions.continent` (domyślnie `europe`) |
| 5→6 | `app_preference_entries` |
| 6→7 | `activity_days`, `awarded_medals`; poziomy mapy `mapEasy`/`mapVeryEasy`, stary `map` = normalny |
| 7→8 | indeksy historii (bez zmian danych) |
| 8→9 | `streak_saves` (żetony Nieprzykunowanie); kopia z v8 wczytuje się bez tej tabeli |
| 9→10 | `auto_levels` (poziom Automatyczny per hasło); kopia z v9 wczytuje się bez tej tabeli |
| 10→11 | `memory_reviews.auto_event`, `auto_level` (komunikat poziomu w feedbacku bez porównywania czasu); starsze kopie mają tam null |
| 11→12 | przebudowa `auto_levels` bez `last_transition` (nieczytana od v11); kopie z v10–v11 wczytują się, nadmiarowe pole jest pomijane |

`test/database_migration_test.dart` otwiera prawdziwe pliki schematu 1, 2 i 10 (z wierszem `auto_levels`)
i sprawdza przejście do bieżącej wersji.

Web: Drift wybiera OPFS lub IndexedDB (GitHub Pages bez nagłówków COOP/COEP,
więc na iOS IndexedDB, zapis po każdej transakcji). Bez nich przechodzi na bazę
w pamięci — `AppDatabase.storage` (`ProgressStorage`) zgłasza to, a Dziś
pokazuje ostrzeżenie; `web/index.html` prosi o `navigator.storage.persist()`.
Bez SharedWorker (Chrome na Androidzie) Drift używa `unsafeIndexedDb`: dwie karty
mogą nadpisać sobie zapis, więc Ustawienia proszą o jedną kartę (`browserOneTab`).
`sqlite3.wasm`, `drift_worker.dart.js` i `flutter.js` nie mają hasha w nazwie —
`web/sw.js` pobiera je najpierw z sieci, inaczej telefon zostałby ze starym
silnikiem bazy po aktualizacji Drift. Inne pliki bez hasha (CanvasKit) usuwa, gdy zmieni się ich hash w manifeście.

„Nauka offline” (`web/offline.js`, karta w `offline_materials_web.dart`) pobiera na stronie, nie w service
workerze, bo przeglądarka przerywa jego długie zadania. Kafelki i flagi (4533 pliki) idą w paczkach z
`tools/build_offline_packs.py`: tysiące osobnych żądań GitHub Pages odrzuca (429). Pomija nieużywane w danej
przeglądarce wersje CanvasKit; ponawia, wznawia i liczy tylko pliki obecne w CacheStorage.

## Paczki

`assets/content/` (katalogi, stolice, ciekawostki; podkatalog na kontynent spoza Europy, np. `oceania/`),
`assets/maps/*.geojson`, `assets/maps/styles/relief/`, `assets/flags/*-0.1.0/`.
Manifesty SHA-256 paczek są niezależne od wersji schematu. Komponenty bazy
Web (`web/sqlite3.wasm`, `web/drift_worker.dart.js`) pochodzą z
[wydania Drift 2.35.4](https://github.com/simolus3/drift/releases/tag/drift-2.35.4)
i aktualizuje się je razem z Drift. `web/index.html` zawiera ponadto skrypt
bezciasteczkowej analityki GoatCounter (`brodacz.goatcounter.com`, wyłącznie
dla Web/PWA; `web/sw.js` ignoruje żądania do innych domen, a Android nie ma
uprawnienia `INTERNET`).
