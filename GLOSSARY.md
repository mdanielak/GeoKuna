# GeoKuna

Offline'owa aplikacja do nauki geografii: pyta o mapę, stolice i flagi, a powtórki planuje FSRS.

## Nauka

**Wyprawa**:
Seria pytań z ekranu Dziś: zwykła, pierwsza (wstępna) albo kolejna tego samego dnia.
_Avoid_: runda, quiz (w kontekście Dziś), seria (w tekstach UI)

**Quiz**:
Trening wybrany ręcznie (Mapa, Stolice, Flagi), poza planem Dziś.
_Avoid_: wyprawa (dla treningu)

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
