# Audyt GeoKuny 0.9.0 i przekazanie prac

Punktem wyjścia jest `dfb8bfe` z 16 grudnia 2026. Użytkownik zatwierdził
konfigurację zespołu i cały zakres audytu etapami. Zależy mu na wysokiej jakości
przy rozsądnym koszcie. Zachowujemy styl, architekturę, stabilne identyfikatory
i historię. Bez publikacji, podnoszenia wersji i automatycznych commitów.

## Jak wrócić w Codex CLI

W PowerShell przejdź do katalogu projektu. Wybierz jedno z poniższych poleceń.

| Polecenie | Zastosowanie |
|---|---|
| `codex resume` | Wybierz konkretną wcześniejszą rozmowę CLI z listy. |
| `codex resume --last` | Wznów ostatnią rozmowę, jeśli była tą właściwą. |
| `codex` | Nowy wątek z konfiguracją zaufanego projektu. Sprawdź model przez `/status`. |

Przykładowe polecenie w nowym wątku

> Kontynuuj audyt 0.9.0 według AGENTS.md i docs/AUDYT-0.9.0.md. Sprawdź stan
> plików i otwarte punkty. Deleguj Lunie UI i Chrome, Terrze testy i dane.
> Sam integruj i weryfikuj. Nie powtarzaj ukończonych prac. Nie publikuj.

Sol 6.2 high prowadzi. Luna 6 high i Terra 6.1 medium dostają rozłączne zadania
tylko wtedy, gdy jest to użyteczne. Astra 6.3 medium doradza przy trudnej decyzji.
Model główny określa `.codex/config.toml`, role określają `.codex/agents/*.toml`.
Nowa rozmowa nie przejmuje aktywnych wykonawców. Przed zmianą sesji zakończ
bieżącą pracę, aby dwa wątki nie zmieniały tych samych plików.

## Ustalenia przed zmianami

Ocena ekspercka wyniosła 7,8/10. Użyteczność 8, technikalia 8, UI/UX 7,
wygląd 8,5, mechanika nauki 7,5. Mocnymi stronami są rozdzielone karty FSRS,
lokalny zapis, rozpoznawalna kuna, krem i zieleń, brak blokad powtórek.
Na początku przechodziło 118 testów. Dodatkowe próby wykazały poniższe luki.

| Obszar | Dowód i kryterium naprawy |
|---|---|
| Ocenianie | Iran/Irak, Litwa/Łotwa, Irlandia/Islandia, Gambia/Zambia, Kingston/Kingstown zaliczały się wzajemnie. Nazwa innej odpowiedzi z paczki musi być błędem w obie strony. Zwykła literówka nadal przechodzi. |
| Adaptacja | Starsza powtórka po trzecim błędzie kasowała dueNow. Łatwiejsza karta ma pozostać dostępna przy zerowym limicie nowości. |
| Pomoc | W Chrome przy stolicy Bośni i Hercegowiny błędny Watykan był zielony, Sarajewo neutralne. Rozróżnij wynik ikoną i kolorem. Pokaż rozwiązanie przed przejściem dalej. |
| Dostępność | Trzy kafle treningu, medale i passa bez akcji tap. Dodatkowa wyprawa miała 40 dp. Wymagane 48 dp, akcje semantyczne, test małego ekranu. |
| Start i quiz | Wyjaśnić diagnozę, wspólne tempo, wyjątki i rezerwacje. Stabilny licznik podstawowych pytań, osobne ćwiczenia, czytelne odpowiedzi w poziomie. |
| Pamięć | Wstępny wybór A–D i inne podpowiedzi dostawały Easy. Stosować Good. Oddzielić mylone pary mapy, flagi i flagi na mapie. Porównanie dopiero po rozwiązaniu. |
| Wydajność | Pełna historia i wielokrotna deserializacja FSRS podczas sortowania. Zmierzyć 10, 50 i 100 tys. ocen w SQLite w pamięci. |
| Narzędzia | Przechodziły 2/8 kontroli Windows. Naprawić kodowanie, końce linii i separatory, zapewnić CI. |
| Offline | PWA pomijała część map i flag przy instalacji. Dodać sprawdzanie rozmiaru, kompletności i pobieranie braków na żądanie. |
| Statystyki | W szczegółach Mojej nauki pokazać odroczone przypominanie po 7 i 30 dniach, samodzielność, pomoc i powracające błędy z liczebnościami. |

## Stan integracji

- Konfiguracja zapisana. Sol wdrożył logikę oceniania, planowanie, statystyki
  i pobieranie offline. Zmiany lokalne, bez commita. Historia i wersja zachowane.
- Terra sprawdziła 8/8 walidatorów Windows, dodała CI i benchmark.
  Uruchomienie pomiarów przez `flutter test --no-pub tools/benchmarks/daily_planner_test.dart`.
- Luna wdrożyła start, pomoc, semantykę, układ A–D, porównanie flag i testy.
  Chrome MCP 390×844 oraz 844×390 potwierdził start, wznowienie, licznik 1/12,
  odsłonięcie odpowiedzi i przejście dalej. Celów dotykowych i akcji dostępności
  dotyczą testy Flutter, także 320×640 przy tekście 200%.
- Po integracji przeszło 121/121 testów, analiza bez uwag, formatowanie 101 plików,
  git diff --check i kompilacja PWA z --web-content-hash. Ostatnie korekty tekstów
  objęły testy, do następnego wdrożenia przebuduj paczkę.
- Mediany planowania w ms dla 10/50/100 tys. ocen na Windows spadły
  z 67/303/574 do 23/37/63. Dobór mylonych par ograniczony do kart rundy
  zajął 5/11/25 ms. Dane syntetyczne, bez gwarancji wydajności telefonu.
- PWA w Chrome pobrała 4558 brakujących plików. Po wyłączeniu serwera
  lokalnego zwykłe przeładowanie otworzyło Flutter i potwierdziło komplet
  4672 plików (72 MB). Próba z emulacją Offline przez MCP zakończyła się
  stroną błędu Chrome. Do sprawdzenia pozostał start po zamknięciu
  przeglądarki bez sieci oraz wizualny kontrast dwóch flag.
  Zobacz też [plan](superpowers/plans/2026-12-16-audyt.md).
- Osobno pozostają rzeczywista retencja po kilku tygodniach, uruchomienie CI
  na GitHubie oraz fizyczny Android z TalkBack, gestami, klawiaturą,
  przerwaniem sesji, kopią i przywróceniem SQLite. Nie instaluj emulatora.

## Dalsza weryfikacja

- **Zimny start PWA.** Chrome 159, widok 390×844, izolowany profil i lokalna
  paczka z adresem bazowym `/GeoKuna/`. Po pobraniu 4672 plików (72,0 MB)
  zamknięto cały proces Chrome, zatrzymano serwer i uruchomiono nowy proces
  z tym samym profilem. Połączenia zewnętrzne były odcięte dla profilu.
  `sw.js` obsłużył 24 żądania podczas startu, a kontrola kompletności
  zwróciła zero braków. W kolejnych uruchomieniach offline otwierał się
  ekran Dziś i działało wznowienie zapisanej sesji.
- **Porównanie flag w Chrome.** W tym samym profilu offline wczytano testową
  kopię JSON z dwiema migawkami quizu. W widoku 390×844 przed zatwierdzeniem
  odpowiedzi były widoczne opcje A–D. Po zatwierdzeniu odpowiedzi „Monako”
  w ćwiczeniu z parą mylonych flag pojawiły się obie podpisane flagi, feedback
  ze znakiem poprawności i dostępny przycisk „Zobacz wynik”. Flagi pokazują
  odwrotny układ bieli i czerwieni. Lokalne zrzuty przed i po odpowiedzi są
  w ignorowanym katalogu `build/audit-cold-start-21552/`.
- **Paczki i CI.** Na Windows przeszło osiem walidatorów z AGENTS.md i dziewięć
  dodatkowych z [DEVELOPMENT.md](DEVELOPMENT.md). Lokalny plik workflow przechodzi
  parsowanie YAML i obejmuje wymagane walidatory, formatowanie, analizę, testy
  oraz build PWA. Wykonanie GitHub Actions dla tego stanu pozostaje otwarte.
  Plik workflow jest w lokalnym drzewie roboczym, a jego wyzwalacze to push i PR.
- **Fizyczny Android.** `adb devices -l` zwróciło pustą listę. Kontrola TalkBack,
  gestów, klawiatury, cyklu życia oraz kopii i przywrócenia postępu przez systemowy
  wybór pliku wymaga podłączonego telefonu.
- **Rzeczywista retencja.** Statystyki w „Mojej nauce” podają skuteczność i liczebności
  zaobserwowanych prób po przerwach od 7 i 30 pełnych dób. Nowy test sprawdza
  niezależne przerwy dla pisania nazwy flagi i wskazywania jej na mapie. Sprawdza też,
  że starsze wpisy pomocy i rozpoznawania przerywają odstęp bez doliczania wyniku.
  Obserwacja ucznia przez kilka tygodni pozostaje otwarta.
- **Flutter i SQLite.** Weryfikacja na Windows po dodaniu testu: 122/122 testów,
  analiza bez uwag, 101 poprawnie sformatowanych plików. Zestaw obejmuje migracje
  SQLite oraz odtworzenie i odrzucenie uszkodzonej kopii w testowej bazie natywnej.
