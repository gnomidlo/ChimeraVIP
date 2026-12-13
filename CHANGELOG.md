## 0.217 — Aksamit 02A

- Kompas po lewej i stała kolumna 110 px przywracają klikalne przejścia z `Room.Info.exits`, także przy ukrytym kompasie. Profil pamięta wybór widoczności róży wiatrów.
- Złota brama wyróżnia `wejscie` i `wejście` nawet przy długiej liście wyjść. Pełną listę można rozwinąć bez zmiany kolejności skrótów.
- Trzy mniejsze paski pokazują punkty na środku i procenty po prawej. Siły korzystają z `stamina` i `maxstamina` własnej postaci. Bez danych punktowych pozostaje procent.
- Woda, sytość, ciężar i panika tworzą zwartą grupę. Na wąskim ekranie belka układa elementy w dodatkowych wierszach.
- Przed wysłaniem komendy belka sprawdza aktualną lokację, instancję i dostępność przejścia.

## 0.216

- Dolna belka VIP ma szersze paski życia, many i sił. Kliknięcie zasobu pokazuje szczegóły. Rozmiary S, M i XL zachowują poprzednią wysokość.
- Menu ••• zawiera opcje, tryb ataku i nietypowe wyjścia. Kompas jest domyślnie ukryty, a jego widoczność zapamiętuje profil. Kierunki bez wyjścia są nieaktywne.
- Woda, sytość, ciężar i panika mieszczą się w jednym wierszu. Ciężar od 90% i panika od 50% są wyróżnione.
- Po zamknięciu menu wracają akcje lokacji. Dotychczasowe skróty do akcji i przejść pozostają dostępne.

## 0.215

- Magia: skan solo potwierdza odczyt przez `efekty`, a nastepnie `cechy`, takze bez promptu i bez magicznych przedmiotow.
- Niepelny odczyt pozostawia poprzednie dane i oznacza je jako nieaktualne.
- Odswiezenie trwalosci ponownie uzbraja odpowiednie alarmy.

## 0.214

- Pierwsza instalacja pobiera pliki z jednego commita, sprawdza ich integralnosc i moze wznowic prace po nieudanej podmianie.
- Zapis ustawien sprawdza wynik zapisu i zachowuje ostatni poprawny plik. Wadliwe dane sa zachowywane do odzyskania.

## 0.207

- Kowalstwo: zwiezly komunikat o braku metalowych czesci nadajacych sie do obrobki.

- Ocena broni i pancerza: rozpoznane linie zastepowane w miejscu przez hreplaceLine, bez gagowania, buforow, timerow i dodatkowej karty. KP zachowuje trzy grupy obrazen; rozpoznaje kolejnosc KP przed ocena. Nieznane linie pozostaja widoczne.
- Kowalstwo: ten sam mechanizm zamiany linii bez sztucznych znakow nowej linii; statystyki serii zachowane.
- Maksymalny stan bez znanego rodzaju sprzetu pokazuje maks. zamiast zgadywac skale 5/7.

## 0.206

- Kowalstwo: zakonczenie serii, licznik przedmiotow, suma faktycznego odzysku i komunikatow wprawienia dla kompletnie obserwowanej serii. Oplata pozostaje planowana, nie potwierdzona.
- Kowalstwo: pastelowa informacja o niedostepnej rozbiorce i obrobce przedmiotu magicznego.
- Ocena broni: rozpoznane powtorzenia zastepowane karta, materialy zachowane; niepelne i niebedace bronia oceny odzyskuja tekst serwera.

## 0.205

- Kowalstwo: zastepowane komunikaty zaczynaja sie w nowym wierszu, zamiast doklejac sie do poprzedniego opisu lub kolejnej informacji.
- Mozliwosc nauki na przedmiocie: zwiezly lawendowy komunikat, bez sugerowania faktycznego przyrostu wprawienia.

## 0.204

- Kowalstwo: bezposrednie pastelowe komunikaty oceny, wzmocnienia, potwierdzenia rozbiorki, odzysku, wprawienia i postepu serii. Bez duplikowania karty i bez zmiany polecen gry.
- Nieznane komunikaty pozostaja widoczne; oplaty pozostaja przewidywane. Podsumowanie serii odlozone do poznania komunikatow konca i przerwania.

## 0.203

- Bestiariusz: laczenie nazw, rozszerzona paleta, odmien odporny na komunikaty walki.

## 0.202

- Cechy: usunieto znaczniki skali opisowej [x/y] z obu widokow; wartosci cech i postepy bez zmian.

## 0.201

- Bestiariusz: /boss, pelne odmiany NPC, trudnosc, notatki i nawigacja po hashach mapy.

## 0.198 — Magia: naprawa pustego okna po 0.197

- Usunięto pełnowymiarowe, kryjące warstwy QLabel mogące zasłaniać zawartość ScrollBox w Mudlecie. Zamiast nich używamy natywnego tła UserWindow i niewielkiej warstwy wypełniającej wyłącznie przestrzeń **poniżej** przedmiotów.
- Jawny porządek warstw: tło wiersza, widoczna nazwa, widoczny czas. Nie zmieniamy logiki zbierania ani sortowania magii.
- Poprawiono szerokość wierszy zgodnie ze składnią Geysera (wartość ujemna kotwiczona do prawej krawędzi).
- Rozszerzono testy o dokładnie dziesięć wykrytych przedmiotów (1+5+4), pełny i skrócony tryb, widoczność nazw/czasów, zmiany wysokości i tło, które nie zakrywa elementów.
- Bez zmian w Kondycjach.

## 0.197 — Magia: pilnosc, kolumna czasu i tlo okna

- Widok kompaktowy pokazuje **cztery przedmioty z najkrótszym szacowanym czasem w całej drużynie**. Nie rezerwuje pierwszego miejsca dla własnej postaci; kolejność wynika z pozostałego czasu, nie z właściciela.
- Kolumna czasu jest węższa (90 px); nadal mieści „lada chwila” i krótkie określenie przekroczonego terminu („po czasie?”). Odzyskaną przestrzeń dostaje nazwa przedmiotu, przycinana od końca przy zwężaniu UserWindow.
- Niewypełnioną część ScrollBox i natywnego UserWindow pokrywa spójne ciemne tło zamiast czystej czerni. Stopka z liczbą przedmiotów i godziną ostatniego skanu pozostaje widoczna i klikalna.
- Nienaruszone Kondycje, parser magii, odliczanie, skanowanie pachołków i ustawienia rozmiaru okna.

## 0.196 — Pazold: brak oplaty i dlug bez psucia tabeli

- Zwarty widok `pazold` obsługuje pachołków, dla których po `stawka` nie pojawia się `oplacone` ani `czyli ok.` (w tabeli `brak oplaty` bez zgadywania salda).
- Komunikat `DLUG: ...` działa również jako **jedyna linia danych pod imieniem** (bez `stawka` i `oplacone`). Pokazujemy nieznaną stawkę jako `-`, a dług jako rzeczywistą kwotę, nie jako brak opłaty.
- Naprawa niepełnych linii: nagłówek `Zold twoich pacholkow:` nie dokleja się do poprzedniego `DLUG`; zachowujemy pierwotny tekst i separację wierszy.
- Zabezpieczenie przed nowymi nieznanymi wariantami: jeśli odpowiedź jest naprawdę nierozpoznana, przywracamy oryginalne przechwycone linie z nowym separatorem.
- Testy regresyjne: pachołek bez opłacenia, dług, dosłownie sklejony nagłówek i stary format z pełną opłatą.

## 0.195 — Potwierdzony rozpad magicznego przedmiotu

- Moduł Magia rozpoznaje komunikat `Zakorkowana szklana buteleczka rozpada sie w pyl!` (i analogiczne nazwy) i natychmiast usuwa rozpadnięty przedmiot z monitoringu, zapisując zmianę i odświeżając okno.
- Dopasowanie nazwy ignoruje wielkość liter. Jeżeli dwie postaci mają przedmiot o tej samej nazwie, nie zgadujemy właściciela: zamiast tego informujemy o niejednoznaczności i proponujemy `/magia sprawdz`.
- Gdy jedna postać ma dwie identyczne sztuki, usuwamy tylko jedną — o najkrótszym szacowanym czasie, wyraźnie sygnalizując przybliżone dopasowanie.
- Rozpad w trakcie przechwytywania `efekty` unieważnia nieaktualną migawkę, aby skan nie dodał zniszczonego przedmiotu ponownie.
- Bez ingerencji w okienko Kondycji; nie ukrywamy oryginalnych komunikatów gry.

## 0.194 — "lada chwila" i czytelny czas w oknie Magia

- W `/magia sprawdz` odczytywane są także magiczne przedmioty z komunikatem `Rozsypie sie w pyl lada chwila.`; nie kasujemy pełnych odczytów z powodu braku liczby godzin. Ten stan jest krytyczny, ale nie oznacza arbitralnego terminu rozpadu.
- Skan całej drużyny nie traci identycznych pierścieni; dodano test odpowiadający logowi z 4+4+6 przedmiotami.
- Okno Magia ma teraz dwie oddzielne kolumny Geysera: początek nazwy i stale widoczny, przytwierdzony do prawej czas. Zwężanie okna skraca końcówkę nazwy, natomiast kolumna czasu zachowuje pełną wartość (`lada chwila`, `~24h` itd.).
- `sysUserWindowResizeEvent` uruchamia opóźnione przeliczenie nazwy; nie zmienia pozycji ani rozmiaru natywnego UserWindow. Okno Kondycje bez zmian.

## 0.193 — Magia: wlasny ekwipunek, estetyczne UserWindow i niezmienne Kondycje

- Całkowicie cofnięto znacznik magii z okna Kondycje. Ten ważny panel pozostaje w oryginalnym układzie 0.191.
- Nowy, spokojny wizualnie interfejs Magia na podstawie okna Zlecenia w Arka: smukłe paski akcentu, przygaszone powierzchnie i dwupoziomowe wiersze Qt.
- Widok kompaktowy rezerwuje miejsce na własną postać i pokazuje najpilniejszy przedmiot każdego właściciela, zanim wypełni pozostałe sloty.
- Widok pełny grupuje po właścicielach i przewija kompletną listę; oba wykorzystują natywne, przesuwalne i skalowalne UserWindow.
- Odpowiedzi `efekty` postaci są rozpoznawane także przy dodatkowych wcięciach i poza skanem; komunikat końcowy skanu pokazuje liczbę odczytanych przedmiotów każdego członka drużyny.
- Aktualizacja nie wymusza ponownego położenia okna Mudleta.

## 0.192 — Magia i trwałość magicznego wyposażenia

- `OCENA | MAGIA` pokazuje szacowany czas rozpadu (`trwalosc: ~25h`) bez powtarzania informacji o zaklęciu.
- `/magia sprawdz` kolejno odczytuje `efekty` oraz `parozkaz ID efekty` dla obecnych pachołków identyfikowanych przez GMCP.
- Natywne, przenoszalne okno Mudleta z widokiem kompaktowym i pełnym, przewijaniem oraz alarmami przy 3h, 1h i 30 min.
- Jeden monitor czasu i zapis danych pomiędzy sesjami; brak kasowania danych przy niepełnej odpowiedzi.
- Dyskretny wskaźnik `✦` najkrótszej trwałości przy członkach drużyny w Kondycjach Chimera 5.
- Czasy są **szacowane**; dopóki nie potwierdzimy mechaniki offline, licznik wykorzystuje czas zegarowy.

## 0.191 — XP drużyny, rzeczywista walka GMCP i ciche postępy pachołków

- `/xp` automatycznie pobiera `parozkaz <id> postepy` dla aktualnie obecnych pachołków (potwierdzonych jako NPC przez GMCP), po kolei i bez pokazywania odpowiedzi serwera. Bez pachołków nie wysyła żadnych zapytań.
- Nagrody `<pachołek> otrzymal(a) N expa` zbierane są oddzielnie według ID; dobicie nie jest doliczane jako dodatkowe XP. Postęp do awansu maleje od ostatniego snapshotu, a po przekroczeniu progu wskazuje potrzebę odświeżenia.
- Zamiast szacować aktywność na podstawie odstępów między zabójstwami, mierzymy czas walki postaci, drużyny i poszczególnych pachołków z `gmcp.Chimera.Combat.State.relations`. Nie wykorzystujemy starego `Combat.Kill`.
- `/xp pacholkowie` pokazuje przydziały XP, tempo i prognozę awansu; `/xp dobicia` pokazuje wyłącznie wykonawców dobić. `/xp odswiez [ID]` ponawia zapytania.
- Brak odpowiedzi przerywa kolejkę bez przypisywania spóźnionej odpowiedzi innej postaci. Rozłączenie zatrzymuje licznik walki.
- Testy: czas walki GMCP, dwa pachołki, osobne nagrody, snapshoty, odmiany imion, timeout i tryb solo.

## 0.190 — Pachołkowie: nowe komunikaty `parozkaz postepy`

- Rozpoznawanie `Zathrika osiagnela juz najwyzsza range wyszkolenia.` i analogicznej formy męskiej.
- Rozpoznawanie `Do nastepnej rangi Chasstanie brakuje 691373 doswiadczenia.`.
- Zwięzły, zbiorczy raport postępów: maksymalna ranga lub liczba XP pozostała do awansu.
- Bez zgadywania mianownika imion odmienionych przez serwer; zachowany dotychczasowy widok szczegółowy oraz lista `palista`.
- Testy regresji obu komunikatów, ignorowania obcych wierszy i zgodności starych kart.

## 0.189 — Umiejętności: nowa kolumna Razem

- Obsługa nowego nagłówka `Umiejetnosc Praktyka Teoria Premia Razem Cwiczenia` i starego formatu bez `Razem`.
- Wiersze z premią i wartością łączną nie znikają już z przechwytywanej listy.
- `Razem` jest osobną kolumną; puste wartości pozostają puste (`--`), bez wyliczania wyniku z domysłów.
- Zgodność ze starym formatem oraz testy regresji: premie, brakujące kolumny, ćwiczenia i pozostałe umiejętności.

## 0.188 — Kamienie Milowe: postęp tylko w procentach

- `kamienie`: rozpoznawanie nowego komunikatu z paskami doświadczenia bez ich wyświetlania lub przeliczania; zachowany procent z gry.
- `postac`: pozycje Kamieni Milowych pokazują wyłącznie procent, bez wartości pasków i surowego tekstu z serwera.
- Również starszy format `XP/XP exp` pozostaje obsługiwany, ale w widoku pokazujemy sam procent.
- Regresje na logach z trzema Kamieniami, starym formatem oraz szczegółami Kamienia.

## 0.187 — Palista: profesje wielowyrazowe i specjalizacje

- Rozpoznawanie profesji skladajacych sie z kilku slow (np. `lowczyni nagrod`).
- Specjalizacja oddzielona od statusu, aby `przy tobie` prawidlowo liczylo aktywnych pacholkow i ich posluch.
- Zwarty opis specjalizacji przy statusie oraz szersza kolumna dla dlugich nazw profesji.
- Zgodnosc ze starym formatem, ostrzezeniami i numeracja pacholkow; test regresji na 11 wpisach z logu.

## 0.186 — Żołd w stylistyce palista

- Monety zapisane i kolorowane jak w opisie broni: `mt`, `z`, `s`, `m`.
- Krótki nagłówek STAWKA; długość doby przeniesiona do stopki.
- Wcięcia, kolumny, lawendowy tytuł i separatory zgodne ze stylem palista.
- Wyrównanie kolumn liczone bez znaczników kolorów.

## 0.185 — Zwarty widok żołdu

- `pazold`: jeden wiersz na pachołka, numery z gry, krótkie kwoty i pozostały czas.
- Pastelowe kolumny oraz wyróżnienie zapasu poniżej godziny i 10 minut.
- Izolacja od panelu `/pa` i poleceń płatności; odtworzenie tekstu niepełnych raportów.
- Test dziesięciu pachołków z logu, kwot, czasu, timeoutu i przeładowania.

## 0.184 — Przyjaciele i oficjalna numeracja Kondycji

- Kondycje używają oficjalnych pól `letter` i `number`, bez renumerowania według grup widoku.
- Zmiana oznaczeń odrysowuje okno natychmiast; aliasy VIP sprawdzają zgodność celu z `team.resolve`.
- `/ziom IMIE`: zbieranie sześciu odmian z odpowiedzi `odmien`, zapis w profilu.
- `/ziom- IMIE`: usuwanie; `/ziom`: lista i pomoc.
- `/ziomkolor`: klikalna paleta VIP i własny #RRGGBB, zachowany po restarcie.
- Pełne imiona, deduplikacja odmian, pomijanie niejednoznaczności, timeout i cleanup.
- Testy parsera, trwałości, kolorowania i cyklu życia; manifest z SHA i rozmiarami.

## 0.183 — Lżejszy HUD i wspólne znaczniki Chimery 5

- Wyłączono ładowanie starego renderera i jego GMCP listenerów w Chimerze 5,
  łącznie ze sprzątaniem handlerów pozostawionych przez 0.182.
- HUD porównuje stan danych gry, akcji lokacji i przełączników przed
  kosztownymi operacjami Geysera; zachowuje okresowy odczyt oficjalnych stanów,
  ale nie rysuje ponownie niezmienionych elementów.
- /vz, /vza i /vrza pobierają znaczniki ze wspólnego resolvera wtyczki
  chimeravip_ui, bez odwoływania się do starych snapshotów GMCP.
- Przy zmianie drużyny wywołanie aliasu odczytuje świeże team.view()
  i przed wysłaniem komendy wyrównuje widoczne oznaczenia Kondycji.
- Zachowano UI S/M/XL, tryb oficjalny, zapis układu okien i dane gracza.

## 0.182 — Kondycje po ponownym otwarciu Mudleta

- Nie przypinaj ponownie Kondycji po odczytaniu zapisanego ukladu.
- Test zimnego startu: okno plywajace i przypiete, rozmiary, mapper,
  reczna czcionka oraz preset XL.

## 0.181 — rozmiary HUD S, M i XL

- `/cvip s`, `/cvip m`, `/cvip xl`: trwały wybór prezentacji bez restartu.
- S zachowuje dotychczasowy footer i czcionkę Kondycji 7 pt.
- M: wartości nad paskami zajmującymi dolną połowę pól, polskie wielkie
  litery i Kondycje 11 pt. XL: pełne pola z wartościami na tle, Kondycje 16 pt.
- Większe warianty mają osobny szeroki rząd zasobów, aby liczby nie ściskały
  się między kompasem a przyciskami. Footer M: 148 px; XL: 164 px.
- Wąskie Kondycje przenoszą HP do osobnej linii, zachowując klikalne akcje.
- Czcionka ustawiana ręcznie może mieć 6–24 pt. Wybranie presetu resetuje ją
  do 7/11/16 pt. Nie zmieniamy dockingu ani widoczności wyłączonych Kondycji.
- Testy geometrii 640–1440 px, przełączeń, polskich liter, komend i restartu.

## 0.180 — stabilny układ okien po restarcie

- Zapis układu przed restartem i odtworzenie po utworzeniu okien.
- Sprzątanie VIP nie włącza oficjalnych Kondycji. Okno pachołków jest
  wyłączone w VIP, a świadomy powrót do oficjalnego HUD przywraca jego
  wcześniejsze ustawienie.
- Kondycje mają minimum 260×160 px; większe rozmiary i docking zostają.
- Podział HUD na moduły bez zmiany palety, stopki, komend i API.
- Transakcyjna instalacja wszystkich modułów, także przy aktualizacji
  ze starego instalatora 0.179.
- Testy powtórnego restartu, dockingu, rozmiarów, mappera, widoczności
  i rollbacku. Audyt oraz scenariusz testów Mudleta w
  `docs/ui-lifecycle-0.180.md`.

## 0.179 — /cvip aktualizuj: jeden krok

- /cvip aktualizuj pobiera nowy kod, wykonuje kopie danych (0.178),
  wdraza obie wtyczki VIP i restartuje oficjalna Chimere 5.0.1.
- Instalator wtyczek jest transakcyjny: weryfikuje oba pliki przed
  podmiana, przygotowuje kopie i odtwarza poprzednia wersje, jezeli
  instalacja drugiego pliku zakonczy sie niepowodzeniem.
- Blad synchronizacji wtyczek wycofuje rowniez aktualizacje kodu,
  VERSION i installed_manifest.lua.
- Aktualizator w wersji 0.179 naprawia tez niezainstalowane/nieaktualne
  wtyczki przy tym samym numerze wersji, bez nowej aktualizacji kodu.
- Pierwszy upgrade z 0.178 ma specjalna sciezke: po pobraniu kodu
  0.179 automatycznie konczy synchronizacje i pelny restart
  oficjalnego runtime. Bez koniecznosci dopisywania /przeladuj.
- Nie restartujemy dzialajacego HUD, jesli nic sie nie zmienilo.
- Testy: instalacja obu wtyczek, idempotencja, obce pliki,
  awaria drugiego pliku, naprawa przy tej samej wersji i restart.
- Brak zmian HUD, Kondycji, danych gry czy bazy /cvakcja.

## 0.178 — Fundament pod architekture rozszerzen Chimery 5

- Etap 1 migracji do modelu "Chimera = dane i silnik; VIP = prezentacja".
- Audyt kodu oficjalnej Chimery 5.0.1: potwierdzono stabilne API
  gmcp.room(), team.view(), locations.room_actions(), zdarzenia
  chimera.killed i chimera.progress. Test sesji Mudleta pozostaje wymagany.
- Upstream raportowany z chimera.app.version, o ile jest dostepne;
  brak wersji nie jest traktowany jako niezgodnosc API.
- /cvip kopia wykonuje migawkę plikow uzytkownika z ChimeraVIP-data
  do ChimeraVIP-data/backups/cvip-YYYYMMDD-HHMMSS.
- Przyszle aktualizacje zainstalowanego 0.178 zatrzymaja sie,
  gdy przed modyfikacja kodu nie uda sie zapisac kopii danych.
- Kopie katalogow kodu / rollback updatera sa nadal oddzielne od
  kopii prywatnych danych uzytkownika.
- Dopisano testy wersji i bezpieczenstwa danych, w tym blad zapisu;
  testujemy brak ingerencji w stare dane i unikamy nadpisania migawek.
- Nie usuwamy jeszcze modulow starszego klienta ani nie zmieniamy
  wygladu HUD, zeby PR byl bezpiecznym, odwracalnym fundamentem.
- Następny etap: 0.179 — aktualizacja wtyczek i ich przeladowanie
  jedna komenda /cvip aktualizuj.

## 0.177 — Dwa niezalezne bindy: sytuacyjny i mapowy

- Przywrocono zwiezle relacje napastnikow `- [1]` / `- [@, A]`,
  z czytelnym odstepem po przecinku. Relacje `attacking` na tym samym
  celu nie sa powielane — jak w dawnym tactical_states_view.
- Przywrocono `getColumnCount(chimeravip_kondycje)` i przycinanie
  dlugich nazw OD POCZATKU (`… nerwowy goblin`), bez gubienia
  relacji na koncu. W razie braku API: 72 kolumny.
- Dopasowanie nazw liczy znaki Unicode zamiast bajtow, a zmiana
  szerokosci okna wymusza odswiezenie nawet bez nowych GMCP.


- Kondycje: relacje napastnikow uproszczone z dwoch zestawow
  strzalek do pojedynczego ` - [..]`, bez dublowania.
- Ogluszenie sygnalizuje delikatne grafitowe podswietlenie samej
  nazwy postaci (#303645), bez [OGL] i bez zmiany odcieni HP,
  znacznikow oraz kolorow frakcji. Reset formatu po nazwie
  zapobiega przeciekaniu tla na sasiednie elementy.


- Kondycje VIP: znacznik pacholka [P] zostal zastapiony mala
  szachowa ikonka ♟ w tym samym miejscu co gwiazdka lidera,
  przed znacznikiem [A]/[B]; zajmuje tyle samo miejsca co wciecie.
- Usunieto wyswietlanie 'Z:xx%' przy czlonkach druzyny;
  bez zmian w GMCP i rzeczywistych danych zmeczenia.
- Zmiany henchman/leader aktualizuja okno takze bez zmian HP/nazwy.


- Przeniesiony do glownej paczki src/features/context_action.lua. Zachowano
  API triggerow: chimera_vip.context_action:set(), :set_send(),
  :set_alias(), :run(), :clear(), :status(), TTL (domyslnie 30 s).
- Przyciski wybierane w Mudlet Keys przez gracza, brak auto-rejestracji:
  \\ => chimera_vip.context_action:run() (ikonka blyskawicy,
  brzoskwiniowe [⚡ Kontekst]), Alt+\\ => chimera_vip.map_action:run()
  (lawendowe [⌖ Mapa]).
- Akcja sytuacyjna moze wygasac po czasie, a nowy pokoj uniewaznia
  akcje utworzona w poprzednim. Wolanie :run() zawsze weryfikuje ID.
- /cvakcja domyslna Nazwa wskazuje wybrana akcje mapowa dla pokoju.
  /cvakcja domyslna pokazuje wybrana; /cvakcja domyslna brak usuwa
  przypisanie. Jedna wlasna akcja jest domyslna automatycznie;
  przy wielu nie zgadujemy.
- Domyslne akcje zapisane w istniejacej bazie room_actions.lua
  i wykonywane przez ten sam silnik, co klikany panel Geyser.
- Brak ingerencji w oficjalne skroty Ctrl+Shift+n;
  w Quiet HUD numerki juz sa — oficjalny panel moze
  wyswietlac rzeczywiscie przypisana kombinacje.
- Regression: wywolania starych triggerow, czas TTL, invalidacja
  pokojow, mapowe wybory i trwalosc, cleanup mostu.

## 0.176 — Własne akcje lokacji i numerowane przyciski

- Panel Geyser: klikalne wiersze akcji ze znacznikami 1-12 w lawendowych
  obramowanych kapsułach (wariant A), bez sztywnych skrotow Ctrl+Shift.
- Obok oficjalnych room_actions pojawiaja sie wlasne wpisy powiazane z
  aktualnym GMCP Room.Info.id; zachowana zgodnosc Alt+1-3
  przez chimera_vip.ui.room_action(n).
- /cvakcja (bez argumentow): pomoc i lista akcji danego pokoju z
  klikalnymi linkami [usun]; /cvakcja lista i /cvakcja pomoc.
- /cvakcja dodaj Nazwa - komenda => polecenie do MUDa.
- /cvakcja alias Nazwa - alias => expandAlias, bez wymuszania /.
- /cvakcja sekwencja Nazwa - komenda1, komenda2, ... => osobne polecenia,
  kolejne kroki co 0.15 sekundy.
- /cvakcja usun Nazwa; ponowne dodanie tej samej nazwy aktualizuje akcje.
- Baza użytkownika: ChimeraVIP-data/room_actions.lua (Mudlet table.save).
  Brak GMCP id blokuje dodawanie, nie zgadujemy tozsamosci lokacji.
- Aktualne listy sprawdzane ponownie podczas kliku i binda; stare
  linki usuwania nie dzialaja po opuszczeniu lokacji.
- Testy: numerki, klikalnosc, trzy typy akcji, oddzielne komendy,
  trwałość danych, zmiany lokacji, klikalne usuwanie, cleanup.

## 0.175 — Publiczne bindy dla wyjsc i akcji kontekstowych

- Funkcja chimera_vip.ui.special_exit(n) dla pierwszych trzech wyjsc
  niestandardowych; zgodna z kliknieciem w odpowiednia pozycje rozy.
- Funkcja chimera_vip.ui.room_action(n) (1-12) wywoluje oficjalne API
  locations.run_action(n); umozliwia własne bindy Alt+1, Alt+2, Alt+3.
- Obie funkcje waliduja numer i zawsze sprawdzaja aktualne dane GMCP
  / aktualne akcje. Nie wysylaja nieaktualnej komendy po zmianie pokoju.
- Brak akcji i błedny numer: bezpieczne false, bez wysylania rozkazu.
- Publiczne wywolania sprzatane na cleanup wtyczki.
- Wpisanie skryptu w Keys Mudleta pozostaje decyzja uzytkownika;
  oficjalna Chimera i jej Ctrl+Shift+1-3 sa nietkniete.
- Regression: klik vs bind, room swap przed renderem, nieprawidlowe
  indeksy oraz stan po cleanup.

## 0.174 — Kontrast rozy wiatrow

- Dostepne kierunki i wyjscia gora/dol: mocna mietowa zielen
  #86E7BC oraz pogrubienie.
- Niedostepne kierunki i strzalki: przygaszony kolor #4A5363,
  bez pogrubienia, blisko tla panelu.
- Kolory i pogrubienie wpisane takze w HTML etykiet Geysera
  (nie tylko w CSS QLabel), by uniknac nadpisywania kolorow przez
  renderowanie rich text w Mudlecie.
- Dodatkowe testy potwierdzaja formatowanie HTML kierunkow i strzalek.
- Reszta Quiet HUD 0.173 bez zmian.

## 0.173 — Quiet HUD: docelowy uklad i feedback ikon

- Tekstowa roza wiatrow z podswietlaniem kierunkow GMCP, strzalki gora/dol
  bezposrednio po jej prawej stronie, mniejsza kolumna wyjsc nietypowych.
- Glowny rzad: zycie (progowy zielony/bursztynowy/czerwony), mana (zawsze
  stalowy niebieski), sily (bursztyn, 100 minus zmeczenie). Wartosci
  liczbowe x/y jedynie przy faktycznych danych serwera.
- Cztery ROWNE, pionowo ulozone wiersze: pragnienie, glod, obciazenie,
  panika; pelne nazwy po polsku, mikro-paski i procenty.
- EXP na calej dolnej krawedzi footera, poza panelami; nadmiar >100%
  pokazywany odrebnym bursztynowym torem tylko jesli jest w GMCP.
- Przyciski opcji jako ikonki 3x3, stany ON/OFF z modelu upstreamu,
  kolorowanie VIP odczytywane z lokalnych ustawien, podpowiedzi mouseover.
- Bez zmian rozmiaru footera (76 px), Kondycji ani pływajacych akcji lokacji.
- Rozszerzone testy kolizji Geysera przy 760/900/1024/1200/1440 px.

## 0.172 — Hotfix geometrii Quiet HUD

- Wyjscia GORA/DOL i niestandardowe maja wlasne miejsca obok kompasu,
  bez kolizji z osmioma kierunkami.
- Pasek EXP pozostaje calkowicie w sekcji statystyk, ponizej glownych
  paskow i czterech osobnych wskaznikow potrzeb.
- Dla EXP >100%% drugi pasek ma oddzielny tor i etykiete +postep.
- Panele wyjsc, statystyk i opcji wypełniają 76px wysokosci footera.
- Testy sprawdzaja granice widgetow, brak nachodzenia napisow, exp i kompas
  przy szerokosciach 760/1024/1200/1440.
- Bez zmiany ukladu przyciskow, kolorystyki ani danych GMCP.

## 0.171 — Quiet HUD: wariant 1, stan i poziomy EXP

- Footer 76 px: grafitowo-lawendowe panele wyjsc, statystyk i kontrolek.
- HP, MP, ZM: zielony >=70%, bursztynowy 40-69%, czerwony ponizej 40%.
- EXP: wydzielony na calej szerokosci u dolu paska, czytelna etykieta,
  nakladki w zloto-bursztynowych odcieniach, jezeli GMCP przekaze >100%.
- Kompas: 8 kierunkow, GORA i DOL oraz wyjscia nietypowe.
- Oficjalny status bar i lampa dostarczaja informacji ON/OFF i TRYB.
- Naglowki Kondycji bez ozdobnego rombu.

## 0.170 — Quiet HUD 2.0 (Classic Quiet+ i Kondycje Hybrid)

- Compass jako plaska sciagawka GMCP bez obramowanych przyciskow; wyjscia
  nietypowe obok, bez zmiany skrotow lokacji.
- HP, MP, ZM: stonowane dolne linie i zapis x/y procent (x/y tylko przy
  faktycznych liczbach w oficjalnym modelu GMCP).
- PR/GL/OBC/PAN: cztery osobne, ciemne etykiety jak przed reworkiem.
- Pojawiajaca sie tylko na lokacjach z akcjami lista kontekstowa,
  polprzezroczysta, nad prawym blokiem ATK/WSP itd; klikalne etykiety
  wywoluja te same akcje co oficjalne bindowania.
- Kondycje Hybrid: osmiopunktowy pasek, font 7 pt, neutralny kolor
  pozostalych postaci zamiast czerwieni.
- Testy przejsc, klikania, odswiezania, neutralnych kolorow, stalej
  wysokosci 76 px oraz bezpiecznego powrotu do oryginalu.

## 0.169 — Konfigurowalna czcionka Kondycji

- Rozmiar czcionki Kondycji regulowany w ustawieniach wtyczki (6–12 pt, domyslnie 8).
- Zmiana rozmiaru dziala bez restartu, rowniez dla istniejacego dokowanego okna.
- Testy zmiany 8 → 7 → 8 pt.

## 0.168 — Quiet HUD, czytelne Kondycje i odczyty GMCP

- Pasek ChimeraVIP zmniejszony ze 120 px do pierwotnych 76 px (Quiet Footer).
- Maly kompas, trzy rzedy drobnych wskaznikow, kompaktowe przyciski, skrocone akcje lokacji.
- Kolorowe wypelnienie HP, many, zmeczenia, pragnienia, glodu, obciazenia, paniki i XP.
- Odczyt wartosci z gmcp.vitals(), zdarzen Char.Vitals oraz surowego GMCP Mudleta po reloadzie.
- Kondycje: kolor tekstu przez setFgColor (bez doslownych znacznikow <#HEX>), czcionka 8 pt.
- Testy regresji renderowania, kolorow i awaryjnego odczytu GMCP.

## 0.167 — Hotfix pastelowego HUD-u Chimera 5

- Naprawiono uruchamianie HUD: getMainWindowSize() zwraca szerokosc i wysokosc, a tonumber() musi otrzymac tylko szerokosc.
- Poprawiono test UI i pelne CI dla Lua 5.1.
- Podniesiono numer wersji, aby aktualizator pobieral poprawke z 0.166.
- Po aktualizacji uruchom /cvip v5 instaluj i /przeladuj.

## 0.166 — Pastelowy HUD i Kondycje na Chimera 5

- Wtyczka `chimeravip_ui`: alternatywny footer, kompas, statystyki, kontrolki i akcje lokacji.
- Dokowalne Kondycje z pelnym modelem team.view(), litery bez luk i akcje po ID.
- Bezpieczne przejscie VIP / oficjalny: `/cvhud vip`, `/cvhud oficjalny`.
- Instalatorem `/cvip v5 instaluj` aktualizujemy most i wtyczke UI.
- Stary motyw, Quiet Footer, renderer Kondycji i kontrolki 4.x nie sa uruchamiane w Chimera 5.
- Wlasne aliasy /vz /vza korzystaja ze znacznikow aktualnego VIP UI.

## 0.165 — Chimera 5.0 compatibility, PR 1

- Most do oficjalnego API gmcp/team (beta.13), jawna instalacja przez /cvip v5 instaluj.
- Odrzucenie integracji z legacy gags, Defense Tracker i wlasnej bazy postaci; dane pozostaja.
- Na Chimera 5 bez kolizji z oficjalnym /z i /za: aliasy /vz, /vza i /vrza.
- Auto-wsparcie ChimeraVIP nie dubluje oficjalnego.
- Oficjalny HUD pozostaje widoczny do czasu gotowosci alternatywnego HUD i Kondycji (PR 2).

## 0.164

- Kamienie Milowe: glowny widok obsluguje cechy ponizej pierwszego progu wyboru.
- Zamiast surowego tekstu `pierwszy wybor przy 50` widok pokazuje zwarty wiersz z wartoscia cechy, `0/0` i progiem.
- Dodano test regresji dla postaci, ktora nie odblokowala jeszcze Kamieni.

## 0.163

- Kamienie Milowe: glowny widok poprawnie przechwytuje linie `Do wyboru:` i ich zawiniete kontynuacje przy wolnym slocie.
- Kamienie Milowe: gole `kamien porzuc` i `kamien wybierz` omijaja karte szczegolow i zostawiaja odpowiedz serwera widoczna.
- Dodano regresje na oba przypadki z realnego logu.

## 0.162

- Widok `kamienie`: aktywne Kamienie sa teraz wyrównane w kolumnach procent -> XP -> nazwa -> poziom.
- Nazwy Kamieni zaczynaja sie w tej samej kolumnie niezaleznie od dlugosci nazwy.
- Dodano test wyrównania kolumn.

## 0.161

- Kamienie Milowe: komendy akcyjne `kamien wybierz`, `kamien potwierdz` i `kamien porzuc` omijaja renderer raportow.
- Widok cechy rozpoznaje serwerowe `Aby wybrac:` i dodaje bezpieczny przycisk [WYBIERZ].
- Capture raportow nie gaguje juz nierozpoznanych, obcych linii z MUD-a.
- Dodano regresje dla workflow wyboru Kamienia z logu uzytkownika.

## 0.160

- Widok `kamienie` jest bardziej zwarty: usunieto puste linie miedzy kolejnymi cechami.
- Aktywne Kamienie nadal pozostaja w osobnych, wcietych liniach pod odpowiednia cecha.

## 0.159

- Dodano wstepny modul Kamieni Milowych z trzema widokami: przeglad, cecha i karta Kamienia.
- Nazwy cech i Kamieni sa klikalne i otwieraja odpowiednio `kamienie <cecha>` oraz `kamien <nazwa>`.
- Postep Kamieni pokazuje skrocone XP z pelna wartoscia w tooltipie.
- Karta Kamienia pokazuje status, poziom, postep, dzialanie i akcje porzucenia.
- Dodano testy parserow na aktualnych komunikatach serwera.

## 0.158

- Dodano obsluge postepu do kolejnego Przelomu liczonego ze sredniej cech wywalczonych w walce.
- Jednoliniowy wskaznik Przelomu pokazuje dla tego etapu dodatkowy znacznik [WALKA].
- Rozpoznawane sa formy "wywalczylas" i "wywalczyles".
- Dodano testy obu wariantow postepu Przelomu.

## 0.157

- Dodano obsluge komunikatu wzrostu bieglosci magii, np. "Czujesz, ze twoja bieglosc Wiatru wzrasta do 8.".
- Nazwa Wiatru jest podkreslana i kolorowana tak samo jak przy innych komunikatach wzrostu umiejetnosci.
- Dodano test parsera nowego komunikatu.

## 0.156

- Naprawiono podwojne przetwarzanie cech po dodaniu triggerow Przelomu w 0.155.
- Compact view zastepuje teraz konkretny nazwany trigger cech zamiast ostatniego triggera modulu.
- Niepelny snapshot cech nie moze juz zostac zapisany jako prawdziwa zmiana.
- Dane uszkodzone przez 0.155 sa automatycznie rozpoznawane, odtwarzane i czyszczone z falszywych wpisow historii.
- Komunikat gotowosci do boskosci jest przechwytywany takze wtedy, gdy serwer nie podaje juz liczbowego postepu.

## 0.155

- Cechy przechwytuja serwerowy postep do Przelomu i pokazuja go w jednej zwartej linii.
- Po potwierdzeniu gotowosci przez komunikat gry pojawia sie [GOTOWY] oraz klikalne [SIEGNIJ PO BOSKOSC].
- Rozpoznawane sa obie formy komunikatu: "moglabys" i "moglbys"; komenda nigdy nie wykonuje sie automatycznie.

## 0.132

- Zolty [X] za nazwa oznacza osobe nieuczestniczaca w walce walczacej druzyny (takze JA).
- Atakowanie lub bycie atakowanym usuwa znacznik; walka obcych go nie uruchamia.
- Dodano testy logiki znacznika i wyswietlania w oknie Kondycje.

## 0.131

- Litery aktualnej druzyny sa nadawane od A bez luk, w kolejnosci okna; JA pozostaje @.

- Podlaczono tactical_aliases do inicjalizacji i manifestu aktualizatora.
- /za, /z i /rza rozwiazuja znaczniki okna Kondycje na aktualne ID GMCP.
- Wylaczono kolidujace oficjalne aliasy /z i /za, takze po ladowaniu skryptow.
- Wlasna postac pozostaje w DRUZYNA przy pustej liscie czlonkow.
- Dodano testy regresji solo, znacznikow, nieaktualnych celow i ponownego ladowania.

## 0.113

Podsumowanie oceny sprzętu uwzględnia linię o zaklętej magii pojawiającą się po parametrach broni lub pancerza. Szczegóły: `releases/0.113.md`.

## 0.112

Ocena sprzętu rozpoznaje rodzajowe końcówki opisów stanu oraz właściwe skale 1-5 i 1-7. Szczegóły: `releases/0.112.md`.

## 0.111

Stabilizacja reloadu, korelacji defensywy i auto-wsparcia. Updater z przypiętym commitem, walidacją plików i rollbackiem metadanych. Adapter GMCP oraz diagnostyka zależności. Szczegóły: `releases/0.111.md`.

# Changelog

## 0.74 — 2026-08-27

Dodano trwały system ustawień oraz pierwszy przełączalny moduł ChimeraVIP.

### Dodano
- `src/core/settings.lua` — centralne ustawienia użytkownika zapisywane w `getMudletHomeDir()/ChimeraVIP-data/settings.lua`,
- trwałą konfigurację rodziny czcionki tekstowej części okna kondycji,
- trwałą konfigurację rozmiaru czcionki kondycji w zakresie 8–11,
- `src/ui/settings_apply.lua`, który nakłada ustawienia czcionki na KOND/SIŁY/MANA, potrzeby, OBC/UPI i EXP bez modyfikowania oficjalnego UI,
- rejestr stanów modułów przygotowany pod kolejne opcjonalne funkcje,
- `src/ui/module_controls.lua` z przyciskiem `KOL ●/○` w wolnym ósmym polu panelu footera,
- komendy `/cvip ustawienia`, `/cvip ustawienia moduly` i `/cvip moduly`,
- komendy `/cvip ustawienia czcionka <nazwa>`, `/cvip ustawienia czcionka domyslna` oraz `/cvip ustawienia rozmiar <8-11>`,
- komendę `/cvip ustawienia modul kolory on|off|toggle`.

### Zmieniono
- `Combat Colors` jest teraz modułem przełączalnym i domyślnie pozostaje włączony,
- `KOL ON` tworzy tymczasowe triggery prefiksów oraz wyłącza oficjalny folder `chimera/skrypty/ui/gags`,
- `KOL OFF` usuwa triggery prefiksów, wyłącza trigger uczenia kolorów i ponownie włącza oficjalny `gags`,
- stan `KOL` jest zapamiętywany pomiędzy restartami Mudleta,
- `src/integrations/chimera.lua` nie wyłącza już `gags` bezwarunkowo; synchronizuje go ze stanem modułu `combat_colors`,
- `/cvip` i `/cvip pomoc ustawienia` opisują nowe opcje konfiguracji i modułów.

### Dane użytkownika
- ustawienia ogólne: `ChimeraVIP-data/settings.lua`,
- ustawienia ANSI Combat Colors nadal pozostają w `ChimeraVIP-data/combat_colors.lua`,
- aktualizacje repozytorium nie nadpisują żadnego z tych plików.

## 0.73 — 2026-08-26

Przebudowano mini-przyciski Quiet Footera tak, aby ich etykiety i zachowanie odzwierciedlały rzeczywisty stan oficjalnych funkcji Chimery.

### Zmieniono
- `UKR` pokazuje stan ukrycia: brak znacznika dla postaci nieukrytej, `●` dla poprawnego ukrycia albo wartość liczbową, jeśli upstream ją udostępnia,
- `PRZ` pokazuje aktualny tryb przemykania: `OFF`, `JA` albo `DRU`; na węższym footerze przechodzi w kompaktowe `PRZ 1/2/3`,
- `ATK` pokazuje numer aktualnego `ateam.attack_mode`, a pełna oficjalna nazwa trybu pozostaje w tooltipie,
- `ZBI` pokazuje numer aktualnego `scripts.inv.collect.current_mode`, a pełna oficjalna nazwa trybu pozostaje w tooltipie,
- `LAM` używa `●` dla zapalonej i `○` dla zgaszonej lampy,
- `WAL` dynamicznie zmienia się na `WALKA ●` podczas walki oraz pokazuje stan/czas po walce, jeśli upstream go udostępnia,
- `ZAS` pokazuje `✓` gdy akcja zasłony jest gotowa, wartość odnowienia gdy nie jest gotowa oraz `—` gdy jest niedostępna,
- niedostępna `ZAS` nie wykonuje akcji po kliknięciu i nie dostaje aktywnego efektu hover,
- tooltipy opisują teraz typ kontrolki, aktualny stan oraz dokładny efekt kliknięcia,
- szerokość przycisków jest responsywna; przy małej ilości miejsca etykiety automatycznie przechodzą w krótszą postać,
- odświeżenie stanu po kliknięciu odbywa się dwukrotnie (krótkie i opóźnione), aby poprawnie łapać moduły upstreamu aktualizujące stan asynchronicznie.

### Architektura
- logika akcji nadal pozostaje po stronie oficjalnych skryptów Chimery; ChimeraVIP jedynie prezentuje stan i deleguje kliknięcia do istniejących funkcji upstreamu,
- nie wprowadzono własnych nazw trybów `ATK` i `ZBI`; numer jest pokazywany na przycisku, a oficjalny tekst Chimery w tooltipie, co ogranicza ryzyko rozjazdu po aktualizacji upstreamu.

## 0.72 — 2026-08-26

Dodano pełnoprawny moduł kolorowania walki, który przejmuje prezentację obrażeń po wyłączeniu oficjalnego folderu `chimera/skrypty/ui/gags`.

### Dodano
- `src/features/combat_colors.lua`,
- pastelowe prefiksy siły obrażeń `0/3`–`3/3`,
- obsługę nowych kategorii walki osób postronnych: `innych_zadane_*` oraz `innych_otrzymane_*`,
- automatyczne uczenie wszystkich 16 kategorii z wyniku komendy `kolory`,
- obsługę wartości `-1` jako `bez koloru` — bez tworzenia triggera ANSI,
- eventy `chimeraVipCombatColorsReady` i `chimeraVipCombatColorsUpdated`,
- sekcję `WALKA I KOLORY` w głównej pomocy `/cvip`, dostępną także przez `/cvip pomoc walka`.

### Zmieniono
- minimalna długość linii dla prefiksu wzrosła z 40 do 50 znaków,
- linia musi dodatkowo zawierać przynajmniej jedną literę, dzięki czemu separatory i techniczne linie UI nie są prefixowane,
- ustawienia kolorów są przechowywane w `getMudletHomeDir()/ChimeraVIP-data/combat_colors.lua`,
- starszy `chimera_damage_colors.lua` jest automatycznie migrowany do nowej lokalizacji,
- stare tymczasowe triggery standalone oraz znane triggery z legacy `CHIMERA_damage_prefixes.xml` są wyłączane przy starcie modułu, aby uniknąć podwójnych prefixów,
- synchronizacja po komendzie `kolory` jest batchowana i przebudowuje triggery dopiero po odczytaniu listy, zamiast po każdej pojedynczej linii.

### Domyślne kolory Chimery
- `zadane_brak = -1`, `zadane_niskie = 176`, `zadane_srednie = 169`, `zadane_wysokie = 160`,
- `otrzymane_brak = -1`, `otrzymane_niskie = 225`, `otrzymane_srednie = 203`, `otrzymane_wysokie = 196`,
- `innych_zadane_brak = -1`, `innych_zadane_niskie = 108`, `innych_zadane_srednie = 71`, `innych_zadane_wysokie = 34`,
- `innych_otrzymane_brak = -1`, `innych_otrzymane_niskie = 180`, `innych_otrzymane_srednie = 173`, `innych_otrzymane_wysokie = 166`.

## 0.71 — 2026-08-26

Nowy system instalacji i pomocy oraz dodatkowa integracja z oficjalnym pakietem Chimery.

### Dodano
- `packages/ChimeraVIP.xml` — instalator Mudleta uruchamiany jedną komendą `installPackage(...)`,
- trwały skrypt `ChimeraVIP/loader` instalowany jako pakiet; przy pierwszym uruchomieniu pobiera repozytoryjny `loader.lua`,
- `src/core/help.lua` — centralną, kategoryzowaną pomoc wszystkich modułów,
- `/cvip` jako pełne centrum pomocy,
- `/cvip pomoc [sekcja]`, np. `xp`, `progres` lub `ui`,
- `/cvip status` do szybkiego sprawdzania wersji nakładki i upstreamu,
- `src/integrations/chimera.lua` — warstwę integracji z oficjalnym pakietem,
- automatyczne wyłączanie folderu skryptów `chimera/skrypty/ui/gags` po starcie ChimeraVIP.

### Zmieniono
- `loader.lua` został dodany do manifestu i od wersji 0.71 jest aktualizowany razem z resztą runtime,
- `src/init.lua` ładuje centralną pomoc i integrację z oficjalną Chimerą przed modułami funkcjonalnymi,
- README opisuje instalację jedną komendą oraz nowe centrum pomocy,
- `/cvip` nie pokazuje już wyłącznie krótkiego statusu; bez argumentów wyświetla pełną, opisaną pomoc dla nowego użytkownika.

### Instalacja

```lua
lua installPackage("https://raw.githubusercontent.com/gnomidlo/ChimeraVIP/main/packages/ChimeraVIP.xml")
```

## 0.70 — 2026-08-26

Dodano trwałą historię progresji przypisaną do konkretnej postaci po GMCP `Char.Name`.

### Dodano
- `src/features/progression.lua`,
- rozpoznawanie aktualnej postaci przez `gmcp.Char.Name.fullname`, z fallbackiem do `gmcp.Char.Name.name`,
- osobne dane progresji dla każdej postaci używanej w tym samym profilu Mudleta,
- trwały zapis w `getMudletHomeDir()/ChimeraVIP-data/progression.lua`,
- licznik całego XP śledzonego dla postaci,
- licznik XP zdobytego od ostatniej rzeczywistej zmiany cech,
- historię maksymalnie 100 snapshotów bazowych/zmian,
- zapis różnic cech pomiędzy kolejnymi zmianami,
- powiązanie `chimeraVipXpGained` z `chimeraVipStatsUpdated`,
- event `chimeraVipProgressionUpdated` dla przyszłego UI,
- komendy `/progres`, `/progres historia [N]`, `/progres postacie`, `/progres help`,
- aliasy `/cechy info` i `/cechy historia [N]`.

### Zachowanie
- pierwszy pełny odczyt cech tworzy punkt bazowy,
- zwykłe ponowne sprawdzenie cech bez zmiany nie zeruje licznika XP,
- dopiero faktyczna zmiana którejkolwiek cechy zapisuje wpis historii i zeruje licznik `XP od zmiany`,
- gdy kilka cech zmieni się jednocześnie, XP jest raportowane dla całego przedziału między snapshotami; moduł nie próbuje sztucznie przypisywać części XP do jednej cechy,
- XP otrzymane zanim GMCP poda nazwę postaci jest chwilowo buforowane i przypisywane po pojawieniu się `gmcp.Char.Name`.

## 0.69 — 2026-08-26

Dodano moduł formatowania i podsumowania cech postaci.

### Dodano
- `src/features/stats.lua`,
- formatowanie nagłówka postępów i wszystkich linii cech,
- automatyczne podsumowanie: Fiz, Ment, Odw i Łącznie,
- zapamiętywanie ostatniego pełnego odczytu cech w `chimera_vip.stats.last`,
- event `chimeraVipStatsUpdated` po zebraniu pełnego zestawu cech, przygotowany pod przyszłe integracje UI i historię.

### Zmieniono
- parser cech został przeniesiony do namespace ChimeraVIP i obsługuje hot reload bez dublowania triggerów,
- kolorystyka została dopasowana do pastelowego motywu ChimeraVIP,
- moduł jest ładowany przez `src/init.lua` i aktualizowany przez standardowy updater ChimeraVIP.

## 0.68 — 2026-08-26

Dodano tracker doświadczenia i wydajności expienia jako pełnoprawny moduł ChimeraVIP.

### Dodano
- `src/features/xp_tracker.lua`,
- łapanie własnych i drużynowych komunikatów zabicia z wartością XP,
- podsumowanie sesji, aktywnego czasu i wydajności XP/h,
- 10-minutowe tempo bieżące oraz trend względem poprzedniego okna,
- statystyki mobów, średnie XP/kill i ręczne reguły klasyfikacji,
- rozdzielenie XP zdobytego przez własne i drużynowe zabicia,
- wskazanie najbardziej dochodowego moba w podsumowaniu,
- `/xp mob <nazwa>` ze szczegółami wybranego typu przeciwnika,
- `/xp last [N]` z wyborem liczby ostatnich zabójstw,
- event `chimeraVipXpGained` dla przyszłych modułów UI i integracji.

### Zmieniono
- ręczne reguły mobów są przechowywane poza katalogiem aktualizowanym przez repozytorium w `getMudletHomeDir()/ChimeraVIP-data/xp_mobs.lua`,
- przy pierwszym uruchomieniu tracker automatycznie odczyta starszy plik `chimera_xp_mobs.lua` i przeniesie reguły do nowej lokalizacji,
- moduł jest ładowany przez `src/init.lua` i aktualizowany przez standardowy updater ChimeraVIP.

### Komendy XP
- `/xp` — podsumowanie sesji,
- `/xp mobs` — statystyki mobów,
- `/xp mob <nazwa>` — szczegóły moba,
- `/xp last [N]` — ostatnie N zabójstw,
- `/xp rules` — lista reguł,
- `/xp add nazwa#forma` — dodanie reguły,
- `/xp del nazwa` — usunięcie reguł,
- `/xp reset` — reset sesji.

## 0.67 — 2026-08-26

Pierwsza wersja repozytoryjna ChimeraVIP. Traktujemy ją jako punkt startowy dalszego wersjonowania.

### Dodano
- centralny namespace `chimera_vip` / `chimera_overlay`,
- bootstrap i kontrolowaną kolejność uruchamiania modułów,
- pastelowy motyw kompatybilny z oficjalnym UI Chimery,
- responsywny Quiet Footer,
- panel Vitals i EXP,
- kompas GMCP i wyjścia specjalne,
- auto-wsparcie z przełącznikiem,
- mini-przyciski do funkcji oficjalnego footera,
- mechanizm aktualizacji z GitHuba,
- loader lokalnych modułów,
- manifest wersji i listę plików aktualizatora,
- archiwalny pakiet prefixów obrażeń.

### Zmieniono
- kod został rozdzielony na moduły zamiast jednego dużego configu,
- wspólne funkcje pomocnicze przeniesiono do `src/core/util.lua`,
- moduły UI komunikują się przez eventy `chimeraVipReady`, `chimeraThemeReady` i `chimeraFooterReady`,
- updater pobiera pliki do stagingu i dopiero po kompletnym pobraniu podmienia lokalną instalację.

### Uwagi
- wersja rozwijana względem oficjalnych skryptów Chimera 2.6,
- `CHIMERA_damage_prefixes.xml` pozostaje na razie osobnym pakietem Mudleta i nie jest automatycznie instalowany przez loader,
- pierwsze uruchomienie wymaga jednorazowego dodania `loader.lua` jako trwałego skryptu w Mudlecie.
