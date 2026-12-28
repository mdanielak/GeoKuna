# Wybór języka PL/EN

Problem: aplikacja ma teksty tylko po polsku i sklejała je z odmienionych słów, więc
nie dało się ich przetłumaczyć. Wybieramy standardowe `gen-l10n` (pliki ARB) zamiast własnej
mapy tekstów: ma gotowe liczebniki i formy oraz sprawdza brakujące klucze.

## Ustalenia

- Ustawienia → „Język / Language”: jak w telefonie, polski, English. Bez postępu decyduje
  język telefonu (inny niż polski → angielski); kto ma już postęp, zostaje przy polskim.
- Postęp, medale i passa są wspólne: klucze umiejętności to kody obszarów, nie nazwy.
- Przy wpisywaniu liczą się nazwy w obu językach; podpowiedzi i A–D są w wybranym.
- Rozpoczęta seria kończy się w języku, w którym powstała (`questionData` ma gotowe odpowiedzi).

## Etapy

- [x] **1. Teksty:** napisy z `lib/` w `lib/l10n/app_pl.arb`; na ekranie bez zmian.
- [x] **2. Dane:** angielskie nazwy państw, województw, stanów i stolic (Natural Earth), noty
  i pytania stolic, podpisy wstawek mapy (nazwa obszaru + `otherScale`); ciekawostki EN w `*_trivia_en.json`
  z kontrolą, że każde `id` ma obie wersje.
- [x] **3. Angielski:** `app_en.arb`, przełącznik, nazwy i ciekawostki w wybranym języku, odpowiedzi
  w obu, komunikaty offline (`web/sw.js` wysyła liczby, zdanie układa aplikacja), testy obu języków,
  zrzuty (390×844 oraz 320×640 z tekstem 200%).
- [ ] **4. Po wydaniu 0.11.0:** lektura native speakera i próba na telefonie.
