# Stan i plan

## Stan — 2026-12-29 (wersja 0.16.0, kompilacja 20)

- **Nowy żeton Nieprzykunowanie** w okienku z obracającą się monetą i jednym zdaniem, co daje
  (`token_popup.dart`); przy ograniczonych animacjach moneta stoi.

## Wersje 0.15.0 i 0.15.1 — 2026-12-29

- 0.15.1: czytelne napisy pod przyciskiem na kartce, dolny pasek Androida ciemny zamiast zielonego
  (`theme_color` w `manifest.json`: jeden kolor dla wszystkich stylów), kadr z uszami Kuny.
- **Pocztówka i znaczki to tryb ciemny**: wszystkie ekrany i cztery wyglądy mapy mają nocne kolory
  (`GeoLook.night`, `GeoColors.night`, `MapPalette(night:)`). Włącza się tylko wyborem stylu.
- **Atlas szkolny i Szlak** mają własne nagłówki: zakładka z ramką mapy i tabliczka szlaku (`style_headers.dart`).
- **Mapy**: rzeźba terenu pierwsza na liście, bliższy kadr w Atlasie, linie wybrzeża zależne od
  przybliżenia, przyciski w kolorach mapy. Paski telefonu w kolorze stylu.

## Wersja 0.14.0 — 2026-12-29

- **Flagi i herby** w pytaniach są większe, a dotknięcie otwiera podgląd na prawie całym ekranie
  (przybliżanie, obrót szerokich flag, bez nazwy obszaru): `flag_frame.dart`.
- **Checks** na GitHubie sprawdzają też wszystkie paczki danych i gotową stronę; „Release web” publikuje
  dokładnie tę paczkę, która je przeszła.

## Wersja 0.13.0 — 2026-12-29

- **Wygląd**: osobny ekran w Ustawieniach z podglądami stylu aplikacji i mapy. Nowy, czwarty styl mapy:
  konturowa. Rysowane mapy nie mają już linii wzdłuż uciętej krawędzi danych.
- **Nauka offline** pobiera w 7 paczkach zamiast 4500 plików, z ponawianiem, wznawianiem i przerwaniem;
  całość 72 MB zamiast 94. Wcześniej GitHub odrzucał część żądań i pobranie kończyło się z brakami.
- **Styl aplikacji**: Klasyczny (domyślny), Atlas szkolny, Szlak turystyczny
  oraz Pocztówka i znaczki. Własne Dziś i szczegóły obszaru w Mojej nauce; reszta ekranów
  bierze ze stylu kolory, litery i rogi. Nauka, postęp i ilustracje kuny są wspólne.

## Wersja 0.12.0 — 2026-12-28

- **Mapa postępu** w szczegółach obszaru (Moja nauka): zaliczone, w nauce, nowe i kropka przy powtórce,
  osobno dla mapy, stolic, flag i flag na mapie. Pod nią powtórki; medale i passa zwinięte.
- Dziś: jedna kuna, kafelki `icon_*` na kremowych kartach; nagłówki krojem Nunito (OFL, `assets/fonts/`).

## Wersje 0.11.0 i 0.11.1 — 2026-12-28

- **Język angielski**: wybór w Ustawieniach, nazwy i ciekawostki w wybranym języku,
  wpisane odpowiedzi liczą się po polsku i po angielsku. Dotychczasowi użytkownicy zostają przy polskim.
- 293 krótsze ciekawostki (do 150 znaków); Majuro, Tarawa i Funafuti są zaliczane.
- Wydanie na GitHub Pages z GitHub Actions („Release web”).
- 0.11.1: nagłówek bez szarej smugi, miękka krawędź mapy (`map_edge_fade.dart`),
  pasek obszarów otwiera się na wybranym, pola i paski postępu z kontrastem 3:1.

## Wersja 0.10.1 — 2026-12-25

- Po błędnym wskazaniu na mapie panel wymienia wybory i poprawną odpowiedź
  (także po trafieniu za 2. lub 3. razem), a mapa kadruje i podpisuje te obszary.
- Większa karta „Czy wiesz, że…”; przycisk dalej zawsze widoczny.
- Przejrzane ciekawostki; komplet angielskich wersji czeka w `docs/` na wybór języka.

## Wersja 0.10.0 — 2026-12-16

- Dziś ma po 11 ilustracji na obszar. W cyklu pięciu dni pojawiają się
  trzy sceny całoroczne i dwie sezonowe, bez powtórzeń dzień po dniu.
- Dziewięć nowych póz kuny, skróty treningów przed wyborem poziomu
  i powrót do omówienia ostatniej odpowiedzi po przerwaniu sesji.
- Czytelniejsze postępy, obsługa mapy klawiaturą i poprawki układu
  na małych ekranach. Szczegóły w [audycie UI](AUDYT-UI-0.9.0.md).

Wdrożone (szczegóły: [LEARNING.md](LEARNING.md), [CONTENT.md](CONTENT.md)):

- Europa 47, Afryka 54, Azja 50, Ameryka Północna 22, Południowa 13, Oceania 14;
  województwa (16) i stany USA (50) — mapa, miasta wojewódzkie / stolice stanów,
  herby / flagi, z ciekawostkami; wybór kontynentu na Dziś, wspólne karty krajów transkontynentalnych.
- Mapa, stolice, flaga → nazwa, flaga → mapa; trzy stałe poziomy i 12 kart FSRS
  na kraj; A–D z własnym FSRS rozpoznawania.
- **Poziom „Automatyczny”** (domyślny dla każdego obszaru): start od poziomu
  normalnego; 3 błędy z rzędu na jednym haśle schodzą poziom niżej i od razu
  wystawiają łatwiejszą kartę bez zużywania budżetu nowości, a 2 trafienia z rzędu
  wracają wyżej; badge „Łatwiej” w pytaniu (bez nazwy kraju na flagach) i komunikaty
  w feedbacku; zastąpił dawny krok `origin=scaffold`.
- Dziś: zaległe najpierw (świeżo ułatwione, potem trudne), globalny limit nowości zależny od tempa (domyślnie 5),
  poziom per kontynent; mylone pary do porównania jedno po drugim.
- Quiz mapy: trzy próby, etykieta błędnego kraju, przybliżenie rozwiązania po 3. błędzie lub późniejszym trafieniu,
  lekki kadr podpowiedzi na łatwych poziomach, ukrycie nazw stanów we wstawkach
  Alaski i Hawajów podczas quizu.
- Medale 50/80/100% z dziedziczeniem poziomów, passa per kontynent na Dziś
  (pigułka widoczna od `0 dni`, płomień blady przed dzisiejszą nauką), ciekawostki po trafieniu
  i po 3. błędzie, pięć emocji kuny z trzema tekstami.
- Dolny pasek **Dziś / Atlas / Moja nauka**:
  - przewodnik **„Jak działa GeoKuna?”** (`HowItWorksScreen`, otwierany z Dziś,
    Mojej nauki i Ustawień; zalecenie „Zaliczony — …” przed „W nauce” i „Na bieżąco”);
  - uproszczone *Moja nauka* i *Postępy* (zwijane nagrody za passę, filtr trudnych umiejętności);
  - pełnoszerokościowy pasek postępu mapy pod banerem *Dziś* (nie zasłania ilustracji),
    naprawiony fade przełącznika obszarów, krótszy tytuł nagłówka quizu/podsumowania
    z mocniejszym gradientem, ciemne ikony systemowego paska Androida oraz wyrównane
    podsumowanie serii (kategorie mapy, żółta ikona błędnych powtórek);
  - atlas z wyszukiwarką i klawiaturą, trzy style map, reset z potwierdzeniem.
- SQLite v12 (`auto_levels`, krok poziomu przy recenzji, indeksy historii, żetony passy)
  z migracjami od v1 oraz kopią postępu zgodną z v9–v12; PWA ostrzega, gdy
  przeglądarka nie zapisuje postępu.
- „Nie wiem, pomóż” w pytaniach pisanych (stolica, flaga → nazwa): błąd bez wpisywania,
  potem nieoceniane A–D; karta z passą po każdej serii; przesunięcie banera Dziś
  działa też wolnym ruchem (prędkość lub 60 pkt); PWA na GitHub Pages z
  bezciasteczkowym skryptem GoatCounter wyłącznie dla wersji webowej.
- „Przećwicz dzisiejsze błędy” (quiz z błędów dnia) i „Nowa wyprawa!”; jedna reguła
  skutków ocenionej odpowiedzi; PWA na świeżym silniku bazy z ostrzeżeniem o jednej karcie.
- Tempo „Dzienna nauka” (Mało 10/3, Średnio 12/5 domyślnie, Dużo 15/7); zaliczenie
  w różne dni kalendarzowe (od północy, bez 24 h); płomień passy blady przed dzisiejszą nauką.
- Nagrody za passę (3–90 dni) i żetony Nieprzykunowanie per kontynent; plan Dziś wydzielony do `daily_planner.dart`.
- Nauka adaptacyjna (2026-11-14): Easy przy znanym od razu, limit 60 dni,
  powtórka błędu po 3–5 pytaniach, trudny kraj 3/3, kolejna runda z kontrolą
  pewniaków, wstępny quiz (dawniej „Kuna sprawdzi, co już wiesz”), ciekawostka (karta z kuną z lupą) także po błędzie.
- Ciekawostki o flagach (3 na flagę), Europa bez Kazachstanu i Kaukazu, ląd
  kontekstowy na mapach, relief z kafelków 1:10m z rzekami i jeziorami.

- **Wygląd v2** (branch `wyglad_v2`, grafiki z paczek GeoKuna v2.3–v2.5):
  paleta kremowo-zielona, logo, banner regionu z kuną (przesunięcie w lewo/prawo
  zmienia kontynent; na obrazku passa, postęp mapy i główny przycisk), kafelki
  Mapa/Stolice/Flagi przypięte u dołu, krajobraz w nagłówku quizu, „Wstępny
  quiz” (łatwy) przy pierwszej wizycie obszaru, rozwijane błędy w podsumowaniu,
  angielskie nazwy stolic; kafelki bez napisu dla każdego obszaru (mapa
  Polski/USA, flagi Europy/USA/świata, herby), medale i żeton w „Moja nauka”,
  kuna z lupą na karcie ciekawostki.

Ostatnie przyrosty sprawdzono zrzutami testowymi (`/shots`, 390×844 i 320×640/160%),
nie w Chrome ani na telefonie.

Ograniczenia: brak testu na fizycznym Androidzie (gesty, Wstecz, TalkBack,
cykl życia, wydajność reliefu, SQLite natywne), FSRS
nie dowodzi retencji w miesiącach.

## Najbliższe kroki

1. **Kontrola Chrome** przyrostu poziomów/medali/pass: Dziś z passą, mapa
   bardzo łatwa/łatwa/normalna, etykieta błędu, przybliżenie po 3. błędzie,
   ciekawostka, podsumowanie z kuną, Moja nauka z medalami; 390×844 i 320×640/200%.
2. **Sprawdzenie kopii postępu na urządzeniu**: zapis przez systemowy wybór pliku
   (Android SAF) i pobranie w Chrome; przeniesienie Web → telefon.
3. **Państwo → flaga**: cztery obrazy, osobna karta, jednoznaczne dystraktory.
4. **Fizyczny Android** po uzgodnieniu toolchainu: tryb samolotowy, Wstecz,
   klawiatura, TalkBack, trwałość bazy, płynność; potem podpisywanie APK/AAB
   (klucze poza repo).
5. **Ciekawostki według nowych zasad** (po 3 o kraju, stolicy i fladze):
   gotowe 2026-11-16: kraje (0.4.0), stolice (0.2.0) i flagi (0.3.0), po 591
   faktów z przypiętych wersji Wikipedii (wszystkie 6 kontynentów). Kontynenty, Polska i stany USA
   przejrzane 2026-12-23 ([lista PL/EN](CIEKAWOSTKI-PL-EN.md)). Dalej: sprawdzenie
   na urządzeniu, jak czyta się karta ciekawostki — zasady w
   [CONTENT.md](CONTENT.md#jaka-ma-być-ciekawostka-zasady-redakcyjne).
6. **Wybór języka PL/EN**: wydany w 0.11.0; zostały lektura native speakera i próba na telefonie; plan:
   [2026-12-28-jezyk-angielski.md](superpowers/plans/2026-12-28-jezyk-angielski.md).
7. **Obserwacja powtórek w praktyce** przez kilka dni, zanim zmienimy budżet nowości
   lub parametry FSRS.

## Plan: województwa i stany USA — etap 1, mapa (wersja 0.6.0) — wykonany; etap 2 (stolice, herby/flagi) wykonany w 0.7.0

**Cel.** Dwie nowe mapy do nauki: 16 województw Polski i 50 stanów USA, pytanie
„gdzie leży?” na mapie, po odpowiedzi jedna z 3 ciekawostek. Etap 2 (osobno):
miasta wojewódzkie i stolice stanów, flagi i herby.

**Nie robimy teraz:** stolic, flag, herbów, powiatów, miast, Dystryktu Kolumbii
jako celu, poziomu „Automatyczny”, zmian kafelków rzeźby.
**Porażka mimo działania:** pomieszany postęp istniejących kart; wstawki
Alaski i Hawajów czytane jako prawdziwe położenie; pusty ekran stolic/flag.

**Podejście (wybrane: A).** Polska i USA to dwa nowe obszary w `Continent`
(kod nadal mówi „kontynent”), z tym samym przepływem co państwa: Dziś, FSRS,
poziomy mapy, medale, passa, atlas, ciekawostki.
Odrzucone: B — osobny typ obiektu (GK-010, migracja bazy i większości zapytań,
kilka razy więcej pracy przed pierwszą mapą; wrócimy przy rzekach i górach);
C — osobny tryb bez powtórek (bez sedna aplikacji).

**Dane**
- Identyfikatory: ISO 3166-2 — `PL-02`…`PL-32` (kody TERYT), `US-AL`…`US-WY`.
  Trafiają do kolumn `countryId` bez migracji.
- Geometria: Natural Earth 1:10m admin-1 (states/provinces), wersja i SHA-256
  przypięte jak przy państwach; nowe okna `poland` i `usa`; walidator: liczba
  obiektów, punkty kontrolne, sumy kontrolne. Ląd kontekstowy: sąsiednie państwa
  (Polska: DEU, CZE, SVK, UKR, BLR, LTU, RUS-Kaliningrad; USA: CAN, MEX).
- Nazwy: województwa — urzędowe nazwy z TERYT (GUS); stany — polskie nazwy
  z urzędowego wykazu KSNG nazw geograficznych świata (np. Kalifornia, Nowy Jork,
  Karolina Północna); każdy wpis z odnośnikiem i stroną źródła.
- Pytanie: „Gdzie leży województwo mazowieckie?”, „Gdzie leży Kalifornia?” —
  pole `question_name` w katalogu (nazwa w atlasie: „mazowieckie”).
- Znaczniki małych obszarów: Rhode Island, Delaware (jak mikropaństwa).
- **Wstawki USA:** Alaska i Hawaje przesunięte i przeskalowane w danych
  (`build_region.py`) do lewego dolnego rogu okna USA, każda w ramce z podpisem
  „Alaska — inna skala”; w stylu Rzeźba wstawki mają jasne wypełnienie, bo kafelki
  pod nimi pokazują ocean. Trafienie liczy się po przesuniętej geometrii.

**Aplikacja**
- `Continent`: `poland('Polska', 'Polski', 'Polsce')`,
  `usa('Stany Zjednoczone', 'Stanów Zjednoczonych', 'Stanach Zjednoczonych')`;
  okna i kadry pionowe w `country_map.dart`; rzeźba z istniejącego zestawu `world`.
- Rzeczownik obszaru w napisach („państw” → „województw”/„stanów”): pole w
  katalogu, nie `if` w widokach.
- Stolice i flagi: brak pliku = pusty katalog; ekrany i wybór trybu na Dziś
  pokazują tylko mapę dla tych obszarów.
- **ID kart FSRS:** dzisiejszy wzór pakuje 3 znaki; kody 5-znakowe dostają
  osobny zakres (od 10¹³, w granicy 2⁵³ dla Web), bez zmiany istniejących ID —
  test na kolizje i stabilność starych ID.
- Ciekawostki: 3 na obszar (198), w `country_trivia.json` (wersja 0.5.0),
  źródło — artykuł Wikipedii o województwie/stanie w przypiętej wersji, zasady
  z [CONTENT.md](CONTENT.md#jaka-ma-być-ciekawostka-zasady-redakcyjne);
  losowanie 1 z 3 już działa. Walidator obejmuje nowe foldery.
- Kopia postępu, reset, medale i passa działają bez zmian (klucz obszaru).

**Weryfikacja:** `build_region.py poland|usa --check`, `build_trivia.py --check`,
testy: katalog (16/50, unikalne ID), ID kart bez kolizji, przepływ quizu mapy dla
Polski i USA (w tym wstawka), ekran Dziś bez stolic/flag dla tych obszarów;
zrzuty `/shots` trzech stylów; telefon: dotyk małych województw i wstawek.

**Decyzje budującego (moje):** ISO 3166-2 zamiast własnych kodów; DC jako ląd
kontekstowy; nazwa w atlasie bez słowa „województwo”; wstawki w lewym dolnym rogu;
jedna paczka ciekawostek zamiast osobnej.

## Poziom „Automatyczny” (wdrożony jako domyślny)

Cel: trudność dopasowuje się do jednego hasła, nie do całego kontynentu — kto
myli Gwatemalę, dostaje ją łatwiej, a reszta zostaje na normalnym. Zastąpił
pierwszy szczebel drabinki (łatwiejszy krok po 2 błędach); jeden mechanizm, nie dwa.

- **Gdzie:** czwarta opcja poziomu kontynentu (`Automatyczny`), domyślna, gdy
  użytkownik nic nie wybrał. Zapisane wybory (bardzo łatwy/łatwy/normalny)
  zostają i działają bez zmian.
- **Hasło** = kraj × kategoria (mapa, stolica, flaga → nazwa, flaga → mapa).
  Start: normalny.
- **W dół:** 3 błędne odpowiedzi z rzędu na tym haśle → poziom niżej
  (normalny → łatwy → bardzo łatwy). Liczy się pierwsza odpowiedź każdego pytania,
  także powtórki błędu w serii; kolejne kliknięcia na mapie w tym samym pytaniu nie.
- **W górę:** 2 trafienia z rzędu → poziom wyżej (najwyżej normalny).
  Zmiana poziomu zeruje oba liczniki.
- **Ocena:** odpowiedź ocenia kartę poziomu, na którym padło pytanie; FSRS
  i medale bez zmian (trafienie na bardzo łatwym nie daje medalu za normalny).
- **Planowanie:** w trybie automatycznym z każdego hasła pytamy tylko o kartę
  jego bieżącego poziomu. Karta łatwiejsza po zejściu jest od razu do powtórki
  i nie zużywa budżetu nowości; karty innych poziomów zachowują terminy.
- **Stan:** tabela `auto_levels` (hasło, poziom, licznik), zapis w tej samej
  transakcji co odpowiedź; schemat v10, kopia postępu ją obejmuje.
- **Widoczność:** chip w pytaniu „Łatwiej: Gwatemala” i w feedbacku
  „Jeszcze 1 trafienie — wrócisz do normalnego”; po zejściu „Następnym razem łatwiej”.
- **Usuwamy** łatwiejszy krok drabinki (`origin=scaffold`) we wszystkich trybach;
  mylone pary (szczebel 2), 3 próby na mapie i przybliżenie po 3. błędzie zostają.
- **Testy:** maszyna stanów poziomu, planer (zejście, powrót, budżet),
  symulacja ucznia w `adaptive_learning_test`.

Odrzucone: poziom wyliczany z historii odpowiedzi (wolny przy każdym planie,
powtórki w serii nie są ocenami FSRS); osobny „automat” obok drabinki (dwa mechanizmy).

## Plan: drabinka trudnych kart (dalsze szczeble)

Cel: kraj mylony uparcie nie wraca codziennie w tej samej formie, tylko zmienia
się sposób nauki. Dawny szczebel 1 został zastąpiony poziomem **Automatycznym**:

| Szczebel | Kiedy | Co widzi użytkownik |
|---|---|---|
| 1 (zastąpiony) | zastąpiony poziomem „Automatyczny” | zamiast kroku `origin=scaffold`, samo hasło po 3 błędach z rzędu schodzi poziom niżej (`normalny → łatwy → bardzo łatwy`) |
| 2 ✓ | mylona para (ten sam błędny kraj 2×) | pytanie o parę kolejno: „Słowacja” i „Słowenia”, z różnicą na mapie lub we flagach; w A–D drugi kraj pary zawsze wśród odpowiedzi |
| 3 ✗ | 4+ błędy (odrzucone) | karta przypomnienia przed pytaniem: kraj, sąsiedzi, ciekawostka — użytkownik nie chce tego szczebla |
| 4 | opanowanie po drabince / powrocie | krótsze odstępy przez pierwsze 2 powtórki (np. limit 7 dni), zanim FSRS wróci do pełnych odstępów |

Rozstrzygnięte: szczebel 2 obejmuje mapę i flagi (stolice nie, bo wpisana stolica
nie wskazuje kraju); ćwiczenia w serii liczą się do passy jak każda odpowiedź.
Otwarte: jak liczyć „opanowanie” przy zmianie poziomu.

## Do poprawy później (wygląd v2)

Wdrożone na gałęzi `wyglad-v2-szlif` (2026-11-17):
- Ekran *Dziś* rozciąga pionowy banner `1080×1350` od góry do dołu ekranu bez pustej luki, z delikatnym cieniem pod przyciskiem i opcją *„Zacznij zwykłą wyprawę”* przy pierwszej wizycie.
- Usunięto niejednoznaczną podpowiedź *„Przesuń, aby zobaczyć więcej kontynentów”* i skrócono podtytuł *„Na dziś wszystko!”*.
- *Moja nauka*, *Postępy*, *Ustawienia*, ekrany startowe stolic/flag (z arkuszem wyboru poziomu na miejscu, spójnymi opisami poziomów mapy/pisania, etykietami bez brakującego w Roboto glifu `→` i naprawą wznowienia `flaga na mapie` na łatwych poziomach) przeniesiono na styl v2.
- *Atlas*: przełącznik obszarów na górze, wizytówka wybranego obszaru (flaga/herb, stolica, ciekawostka), układ dwukolumnowy na szerokich ekranach i jedna przewijalna lista bez zagnieżdżonego skrola na telefonie; poprawiony opis Europy (`47` zamiast `51` państw).
- Ekran quizu: wspólny pasek postępu we wszystkich typach pytań, semantyczny pasek feedbacku z ikoną na mapie (także przy próbach 1–2), przypięty u dołu przycisk główny w pytaniach pisanych/A–D (dostępny jedną ręką nad klawiaturą), wyraźne obramowanie wybranej opcji A–D oraz naprawa powrotu *„Wybierz inny poziom”* bez czyszczenia stosu nawigacji.

Otwarte:
1. Pozy przygodowe kuny (lornetka, aparat…) są w paczce, ale aplikacja ich
   nie używa (nagrody, puste stany?).

## Dalsze przyrosty

| ID | Zakres | Uwagi |
|---|---|---|
| GK-003b | waluty i języki urzędowe | źródła pierwotne, wiele wartości, daty obowiązywania |
| GK-010 | typowane encje (rzeki, góry, miasta) | rozdzielić `entity_id` od `country_id`; województwa i stany działają jako obszary `Continent` (0.6.0) |
| GK-013 | miasta wojewódzkie, parki, rzeki, góry Polski | jawna rola siedziby władz; rzeki jako linie z tolerancją dotyku |
| GK-014 | mały katalog rzek i gór świata | zdefiniować „największe” przed budową paczki |
| GK-017 | mapa: projekcje regionalne, warstwa kontekstu dla pominiętych obszarów (np. Sahara Zachodnia) | najpierw prototyp z hit-testem |

Źródła do przyszłych paczek Polski: [PRG/Geoportal](https://www.geoportal.gov.pl/pl/dane/panstwowy-rejestr-granic-prg/),
[GUS/TERYT](https://stat.gov.pl/statystyka-regionalna/jednostki-terytorialne/podzial-administracyjny-polski/),
[GDOŚ](https://www.gov.pl/web/gdos/dostep-do-danych-geoprzestrzennych);
geometria rzek świata: [Natural Earth physical 1:50m](https://www.naturalearthdata.com/downloads/50m-physical-vectors/).

## Otwarte ryzyka techniczne

- Migawka mapy przechowuje tylko ID — zmiana geometrii/katalogu przy aktywnej
  sesji nie ma kontraktu wersji.
- Dostępność mapy dla czytnika ekranu: poligony nie mają nazwanych akcji,
  znaczniki mikropaństw mają wspólny opis. Wymaga projektu i testu TalkBack.
- Strategia powielania świata w flutter_map do ponownej oceny przed mapą świata.

Nie planujemy kont, synchronizacji, backendu, powiadomień ani śledzenia
użytkowników (Android nie ma uprawnienia `INTERNET`; wyłącznie wersja Web/PWA
korzysta z bezciasteczkowego licznika GoatCounter w `web/index.html`).
Każdy większy przyrost zaczyna się od krótkiego brainstormingu; plany
zapisujemy w `superpowers/plans/`.
