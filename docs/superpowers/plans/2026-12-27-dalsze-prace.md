# Dalsze prace po 0.10.1

> **Plan tymczasowy.** Leży tylko na gałęzi `plan-prac`. Po wykonaniu usuń plik i gałąź;
> trwałe ustalenia przenieś do `docs/ROADMAP.md`. To propozycje, każdy etap wymaga zgody.

Stan na 2026-12-27: na `main` i GitHub Pages jest wersja 0.10.1 (12).

## 1. Test na telefonie

- [ ] Mapa: trafienie za 1., 2. i 3. razem oraz trzy błędy. Panel, etykiety krajów i przycisk są widoczne.
- [ ] To samo z największym tekstem systemowym i w trybie samolotowym.
- [ ] Po aktualizacji zostały postępy i passa.

## 2. Skrócenie długich ciekawostek (przed etapem 3)

293 z 2353 faktów ma ponad 150 znaków: kraje 93, stolice 76, flagi i herby 124.

- [ ] Skrócić do 150 znaków bez utraty sedna; gdy się nie da, zostawić i zapisać dlaczego.
- [ ] Zmieniać razem wersję PL (`assets/content/*_trivia.json`) i EN (`docs/CIEKAWOSTKI-PL-EN*.md`), po `id`.
- [ ] Trzymać się zasad z `docs/CONTENT.md`: fakt o fladze lub herbie dotyczy flagi lub herbu,
  najlepiej genezy albo znaczenia barw.
- [ ] Pokazać listę zmian przed commitem; uruchomić `build_trivia.py --check`.

## 3. Wybór języka PL/EN

Dziś aplikacja obsługuje tylko `Locale('pl')`, a ciekawostki po angielsku są tylko w `docs/`.

- [ ] Krótki projekt: gdzie trzymać teksty, przełącznik w Ustawieniach, język domyślny.
- [ ] Przenieść ciekawostki EN z `docs/` do paczek, z kontrolą, że każde `id` ma obie wersje.
- [ ] Przetłumaczyć interfejs oraz nazwy krajów, województw i stanów.
- [ ] Wpisywanie stolic: wykorzystać istniejące `assets/content/capitals_en.json`.
- [ ] Zmiana języka nie może ruszać postępów (klucze umiejętności bez zmian).
- [ ] Angielskie teksty powinien przeczytać native speaker.

## 4. Podpowiedzi o położeniu

Po błędzie na mapie, np. „Łotwa leży między Estonią a Litwą”.

- [ ] Najpierw próba na Europie, potem decyzja o pozostałych z 263 obszarów.
- [ ] Od razu PL i EN, każda sprawdzona na mapie; osobno wyspy i kraje bez sąsiadów.

## 5. Drobiazgi

- [ ] Tag `v0.10.1` na `fc793d1`.
- [ ] Większy obrazek kuny do karty „Czy wiesz, że…” (obecny ma 192 px).
- [ ] Własny klucz podpisu Androida przed udostępnieniem APK innym; dziś wydanie podpisuje klucz
  testowy. Zmiana klucza wymaga odinstalowania aplikacji, więc najpierw kopia postępów.
- [ ] Jaśniejszy styl panelu i etykiet z makiety: do decyzji po teście na telefonie.
