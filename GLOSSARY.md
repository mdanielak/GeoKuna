# GeoKuna

Offline'owa aplikacja do nauki geografii: pyta o mapę, stolice i flagi, a powtórki planuje FSRS.

## Co jest nauczane

**Obszar**:
Mapa do nauki: jeden z sześciu kontynentów albo Polska (województwa) lub USA (stany).
_Avoid_: kontynent (gdy obejmuje Polskę i USA), region, kategoria

**Kategoria**:
Rodzaj pytania: mapa, stolica, flaga → nazwa albo flaga → mapa.
_Avoid_: temat, topic, typ

**Zestaw**:
Kategoria w obszarze (np. Stolice Europy); w nim liczą się medale.
_Avoid_: dział, kategoria (dla połączenia z obszarem)

**Umiejętność**:
Jedna rzecz do zapamiętania: kategoria × kraj × poziom (np. stolica Polski na poziomie łatwym); każdą osobno planują powtórki.
_Avoid_: karta (żargon FSRS), skill

**Hasło**:
Kategoria × kraj bez poziomu (np. stolica Polski); obejmuje trzy umiejętności, po jednej na poziom.
_Avoid_: item, pozycja

**Poziom**:
Bardzo łatwy, łatwy albo normalny; wyższy poziom zaliczony obejmuje niższe tej samej kategorii.
_Avoid_: trudność, difficulty

**Automatyczny**:
Tryb obszaru, w którym poziom dobierany jest osobno dla każdego hasła (błędy schodzą niżej, trafienia wracają wyżej); sam nie jest poziomem.
_Avoid_: poziom automatyczny jako czwarty poziom

**Trudna umiejętność**:
Umiejętność po błędzie, dopóki nie padną trzy ocenione trafienia z rzędu; w UI „Do utrwalenia: 2 z 3”.
_Avoid_: trudny kraj, trudne pytanie

**Format**:
Sposób zadania pytania na danym poziomie: A–D, pierwsza litera, pełne pisanie albo kadr mapy.
_Avoid_: poziom (gdy chodzi o sposób pytania), typ

## Postęp

**Zaliczona umiejętność**:
Umiejętność z dwiema poprawnymi ocenionymi odpowiedziami w różne dni kalendarzowe (dzień zmienia się o północy), bez błędu pomiędzy; błąd wymaga ponownego zaliczenia.
_Avoid_: opanowana, nauczona

**Zaliczony kraj**:
Kraj zestawu, którego umiejętność na wybranym poziomie albo wyższym jest zaliczona.
_Avoid_: znany kraj

**Medal**:
Brąz, srebro lub złoto za 50, 80 lub 100% zaliczonych krajów zestawu na danym poziomie; raz zdobyty nie przepada.
_Avoid_: odznaka, nagroda (to nagrody za passę)

## Nauka

**Wyprawa**:
Seria pytań z ekranu Dziś: zwykła, pierwsza (wstępna) albo nowa (kolejna tego samego dnia, z pytaniami kontrolnymi).
_Avoid_: runda, quiz (w kontekście Dziś), seria (w tekstach UI)

**Przećwiczenie błędów**:
Quiz z umiejętności obszaru, w których dziś padł oceniony błąd; liczy się jak trening, a umiejętność znika z listy po przećwiczeniu.
_Avoid_: kolejna wyprawa, powtórka błędu (to ćwiczenie w wyprawie)

**Quiz**:
Trening wybrany ręcznie (Mapa, Stolice, Flagi), poza planem Dziś.
_Avoid_: wyprawa (dla treningu)

**Pytanie**:
Pojedyncza pozycja wyprawy albo quizu: jedna umiejętność zadana w jednym formacie; ta sama umiejętność jutro to nowe pytanie.
_Avoid_: karta, zadanie

**Powtórka**:
Umiejętność, której przyszedł zaplanowany termin ponownego pytania.
_Avoid_: powtórka (w znaczeniu powtórki błędu)

**Powtórka błędu**:
Ćwiczenie: to samo pytanie po błędzie wraca po 3–5 innych w tej samej wyprawie.
_Avoid_: powtórka, retry

**Pytanie kontrolne**:
Pytanie w kolejnej wyprawie o umiejętność już opanowaną, sprawdzające, czy wiedza się trzyma.
_Avoid_: sprawdzian, control

**Mylona para**:
Dwa kraje, z których jeden został dwa razy wskazany zamiast drugiego.
_Avoid_: para (bez dookreślenia)

**Para do porównania**:
Ćwiczenie: zaraz po pytaniu o jeden kraj mylonej pary pada to samo pytanie o drugi.
_Avoid_: kontrast, contrast

**Ćwiczenie**:
Pytanie w wyprawie bez oceny: powtórka błędu, para do porównania albo A–D po „Nie wiem, pomóż”; nie liczy się do wyniku ani do powtórek.
_Avoid_: pytanie nieoceniane, practice

## Odpowiedzi

**Oceniona odpowiedź**:
Odpowiedź, która ma skutki dla nauki (ocena FSRS, krok poziomu automatycznego, powtórka błędu): jedyna odpowiedź w pytaniu tekstowym albo pierwsza próba na mapie.
_Avoid_: próba (to każde wskazanie na mapie), attempt

**Pomoc na mapie**:
Pokazanie rozwiązania na mapie przed oceną; odpowiedź z pomocą nie zmienia poziomu automatycznego i nie dodaje powtórki błędu.
_Avoid_: podpowiedź, assisted

**„Nie wiem, pomóż”**:
Rezygnacja z pytania pisanego; liczy się jak błąd (Again, krok poziomu w dół, powtórka błędu), po niej nieoceniane A–D.
_Avoid_: poddanie się, pomoc (myli się z pomocą na mapie)
