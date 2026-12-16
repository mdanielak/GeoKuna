# GeoKuna 0.9.0 — audyt interfejsu i ilustracji

## Stan po wdrożeniu lokalnym 16.12.2026

Poniższe oceny i propozycja pilota opisują stan sprzed zmian. Użytkownik
zaakceptował 64 sceny sezonowe, 8 dodatkowych całorocznych i 9 póz kuny.
Z wcześniejszymi 16 scenami daje to 88 różnych ilustracji startowych.
Nowe obrazy WebP zajmują łącznie 21,50 MB. Każdy nowy portret ma 960×1200 px
i zajmuje mniej niż 400 KB. Grafiki edukacyjne flag pozostały bez zmian.

- Dziś pokazuje ten sam obraz przez lokalny dzień, również po obrocie ekranu.
  Cykl obejmuje kolejno scenę całoroczną 1, sezonową 1, całoroczną 2,
  sezonową 2 i całoroczną 3. Zmiana sezonu zachowuje kolejność pozycji.
  Dla Oceanii i Ameryki Południowej przesunięcie wynosi pół roku.
  Data odświeża się po północy i po wznowieniu aplikacji.
- Skróty treningów są przed poziomem. Po ostatniej odpowiedzi użytkownik
  wraca do jej omówienia. Komunikat importu zostaje w Ustawieniach.
  Ekran flag rozróżnia rozpoznawanie i wskazywanie na mapie.
- Moja nauka rozróżnia nierozpoczęte obszary, powtórki i opanowany materiał.
  Etykiety medali i passy zawijają się przy powiększeniu tekstu.
- Atlas ma większy cel dotyku dla ciekawostek. Mapa obsługuje fokus,
  powiększanie i zatwierdzenie z klawiatury. W quizie opisy położenia
  nie ujawniają nazwy celu.

Przeszło 127 testów Fluttera, analiza statyczna, formatowanie i osiem kontroli
danych. Test rotacji obejmuje 731 dni w każdym obszarze, w tym rok przestępny,
przejścia sezonów i Nowy Rok. Wszystkie 88 plików ma różne sumy SHA-256.
W Chrome 159 sprawdzono Dziś przy 320×640, 390×844 i 844×390 oraz przejście
do Ustawień. Przy standardowym tekście na małym ekranie widać trzy treningi,
a w poziomie miniaturę tej samej zimowej sceny, główną akcję i postęp mapy.
Tekst 200% sprawdzono w testach widgetów.
Na fizycznym Androidzie do sprawdzenia pozostają TalkBack, gesty i wybór
mikropaństw. Wpływu zmian na retencję nie mierzono.

## Ocena ekspercka

| Obszar | Ocena | Uzasadnienie |
|---|---:|---|
| UI/UX | 8/10 | Prosty podział na Dziś, Atlas i Moją naukę. Słabsze punkty to mała wysokość ekranu, powrót po ostatniej odpowiedzi i dostępność mapy. |
| Wygląd | 8,5/10 | Kremowe tło i leśna zieleń dają spójny wygląd. Ilustracje dobrze wyznaczają hierarchię na starcie, w postępach dominują powtarzające się liczby. |
| Jakość ilustracji | 9/10 | Czytelna postać, bogate krajobrazy, wyraźne sylwetki. Najsłabiej wypada wykorzystanie pionowych obrazów w szerokich kadrach. |
| Różnorodność startu | 6/10 | Dwa warianty na obszar. W Europie i Polsce oba mają zbliżoną pozę, paletę i kompozycję. |

To oceny jakościowe z przeglądu interfejsu. Poprzednie 7,8/10 obejmowało również technikalia i mechanikę nauki.

## Co poprawić najpierw

| Priorytet | Obserwacja | Proponowana zmiana i warunek odbioru |
|---|---|---|
| Wysoki | W poziomie 844×390 przycisk przecina pyszczek kuny. Widać urwany fragment głowy, brakuje miejsca na postęp i treningi. | Użyć krótkiego nagłówka krajobrazowego istniejącego dla obszaru. Umieścić akcję obok lub pod nim. Bez przewijania mają być widoczne nazwa obszaru, plan i cała główna akcja. |
| Wysoki | Przy 320×640 na pierwszej wizycie wszystkie trzy treningi są poniżej widocznej części strony. Dolna nawigacja wygląda jak jej koniec. | Przenieść skróty treningów przed ustawienie poziomu i zmniejszyć wysokość ilustracji przy małej dostępnej wysokości. Przy standardowym tekście zapewnić widoczny dostęp do treningów, przy 200% zachować przewijanie i pełne etykiety. |
| Wysoki | Po przerwaniu na ostatnim feedbacku Dziś pokazuje „Zostało 0 pytań” oraz „Wznów wyprawę”. Stan odtworzony po restarcie Chrome. | Pokazać „Wszystkie odpowiedzi zapisane” i „Wróć do ostatniej odpowiedzi”. Zachować feedback, potem przejście do wyniku bez ponownego oceniania. |
| Wysoki | W Atlasie działa wyszukiwarka i lista. W quizie poligony mapy nie mają własnych nazwanych akcji. Trudno ocenić obsługę czytnikiem bez telefonu. | Zaprojektować obsługę obiektów mapy z fokusem, możliwością powiększenia i zatwierdzenia. Zweryfikować TalkBack, mikropaństwa i trzy próby. Zachować regułę odpowiedzi bez listy w quizie. |
| Średni | W Atlasie przycisk „Kolejna ciekawostka” ma minimum 48×40 i kompaktową gęstość. Przy pierwszym kadrze Europy jasne znaczniki mikropaństw tworzą ciasną grupę nad południem kontynentu. | Zweryfikować rzeczywiste pole dotyku i zapewnić co najmniej 48×48 dp. Sprawdzić skupisko po powiększeniu oraz wybór małego kraju palcem. |
| Średni | W „Mojej nauce” na świeżym profilu każdy wiersz powtarza zera i skróty 0/36 oraz 0/10. Sama ikona płomienia nie tłumaczy, że chodzi o nagrody. | Dla nierozpoczętego obszaru pokazać „Jeszcze nie zaczęto”. W rozpoczętym nadać pierwszeństwo powtórkom, opisać „Medale” i „Nagrody za passę”. |
| Średni | Po imporcie kopii komunikat potwierdzający na chwilę zasłonił „Sprawdź odpowiedź” po szybkim wznowieniu quizu. | Wygasić potwierdzenie przy opuszczeniu Ustawień. Sprawdzić natychmiastowe przejście do quizu i pierwsze dotknięcie przycisku. |
| Niski | Na ekranie wyboru flag tekst „lokalne grafiki” zajmuje miejsce obok liczby pytań. Obydwa tryby mają podobnie długie nazwy akcji. | Pokazać zakres i długość rundy. Nazwać działania „Rozpoznawaj flagi” i „Wskaż na mapie”. |

Zachować stałą nawigację, duży przycisk na banerze w pionie, spokojny ekran pytania, osobne oznaczenia wyniku tekstem i ikoną oraz porównanie mylonych flag po odpowiedzi. Ilustracja na starcie ma zapraszać do nauki, podczas pytania ważniejsza jest treść zadania.

## Ilustracje i rotacja

Paczka `assets/v2` zawiera 45 obrazów WebP o łącznym rozmiarze 6,03 MB. W tym 16 banerów 1080×1350 zajmuje 4,77 MB. Pozostałe to 8 panoram quizowych, 8 kafli, 8 ilustracji kuny, 3 medale, logo i żeton. Widoczne sceny na mapkach i globusach w ilustracjach są stylizowane. Materiał do odpowiedzi powinien nadal pochodzić ze zweryfikowanych paczek edukacyjnych.

Na Dziś wybór wariantu zależy od parzystości liczby pełnych dób od początku 2026 roku. Uczeń wracający co drugi dzień może oglądać stale ten sam obraz. Zmiana czasu może przesunąć moment przełączenia. W Mojej nauce miniatury są stałe, co pomaga rozpoznać obszar. W podsumowaniu emocja kuny zależy od przebiegu rundy, a tekst jest wybierany z kilku wariantów.

Najlepszy wzorzec stanowi Oceania. Port i nurkowanie zmieniają perspektywę, czynność i kolorystykę. W Ameryce Południowej kontrastują las i górski szlak z lamą. W Europie i Polsce oba warianty mają podobne niebo, góry oraz kunę po prawej z mapą lub globusem. W małej miniaturze zacierają się różnice. Tu warto zacząć pilotaż.

| Wariant | Liczba nowych obrazów | Przyrost przy obecnej średniej wielkości |
|---|---:|---:|
| Pilot po dwie nowe sceny dla Europy i Polski | 4 | ok. 1,2 MB |
| Cztery sceny na każdy obszar, z wykorzystaniem obecnych dwóch | 16 | ok. 4,8 MB |
| Siedem scen na każdy obszar, z wykorzystaniem obecnych dwóch | 40 | ok. 11,9 MB |

### Zalecany pilot

Zostawić jeden ekran Dziś z niezmiennym układem. Wypróbować cztery sceny na obszar i wybierać ilustrację raz na lokalny dzień. Wykorzystać datę kalendarzową, przeliczać wybór po wznowieniu aplikacji i zachować go przy powrotach z quizu. Przy czterech scenach można nadać sezonowej większą częstość, np. pojawia się dwa razy w cyklu pięciu dni, z innymi scenami pomiędzy. W kolejnych cyklach przesuwać kolejność, żeby uczeń wchodzący regularnie o podobnej porze widział różne obrazy. Dla całego świata dobierać motywy do konkretnego miejsca. Australijskie lato przypada na polską zimę.

| Obszar | Nowa scena | Różnica względem obecnych |
|---|---|---|
| Europa | Zimowa noc na północy, kuna obserwuje zorzę z pomostu nad fiordem | Granat i turkus, światło latarni, postać widziana z boku |
| Europa | Jesienny przejazd pociągiem przez dolinę, kuna fotografuje widok z okna | Ciepłe wnętrze, ruch sugerowany krajobrazem, bliski plan |
| Polska | Wiosenne rozlewiska Biebrzy, kuna obserwuje ptaki przez lornetkę | Mgła, trzciny i niski horyzont |
| Polska | Zimowy Bałtyk, kuna w szaliku tropi ślady na wydmie, w tle latarnia | Chłodny błękit, piasek i pomarańczowe światło |

Przy odbiorze każdej sceny sprawdzić wycinki 320×640, 390×844 i 844×390 wraz z prawdziwym przyciskiem, passą i dłuższym tekstem. Twarz i przedmiot w łapkach muszą być czytelne. Utrzymać umowny limit 400 KB na portret. Celem pilota jest sprawdzenie rozpoznawalności regionu, różnorodności i łatwości rozpoczęcia rundy. Wpływ na retencję wymagałby osobnej obserwacji.

## Zakres i źródła

Chrome DevTools MCP, lokalna paczka Web 0.9.0, nowy profil. Start 390×844, 320×640 i 844×390, Atlas, Moja nauka i wybór trybu flag przy 390×844. Przegląd wszystkich 45 obrazów v2 oraz wcześniejszych zrzutów quizu. Paczka Web poprzedza ostatnie korekty tekstów pomocy i quizu. Kontrola kodu uzupełnia ocenę wizualną. TalkBack i dotyk na fizycznym Androidzie czekają na sprawdzenie.

Źródła w repozytorium: [Dziś i kadrowanie](../lib/features/home/home_screen.dart), [Atlas](../lib/features/home/atlas_screen.dart), [mapa](../lib/features/atlas/country_map.dart), [Moja nauka](../lib/features/progress/learning_overview_screen.dart), [emocje kuny](../lib/features/learning/mascot_feedback.dart), [motyw](../lib/app/theme.dart), [poprzedni audyt](AUDYT-0.9.0.md).
