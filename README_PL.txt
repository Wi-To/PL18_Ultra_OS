PL18 ULTRA OS dla EdgeTX - RadioMaster TX16S
=============================================
Wersja 6.0.0 | EdgeTX 2.10 - 2.12 | TX16S MK2 (480x272) / TX16S MK3 (800x480)

Odwzorowanie interfejsu FlySky PL18 Paladin Ultra (wg instrukcji v3.0.25):
4 strony glowne przewijane palcem jak w PL18 - Lewa / Glowna / Prawa 1 / Prawa 2,
pasek statusu PL18, kafle, menu w stylu PL18, motyw kolorystyczny, ekran startowy.


ZAWARTOSC KARTY SD
------------------
WIDGETS/PL18Main     strona glowna (Main I/F): model, timery, czujniki, Bind, Menu, trymery
WIDGETS/PL18Left     lewa strona (Left MN I/F): sylwetka aparatury + pozycje przelacznikow,
                     galek, drazkow, trymerow i suwakow na zywo
WIDGETS/PL18Gauge    prawa 1 (Right MN I/F1): 4 wskazniki ze skala, igla, min/max
WIDGETS/PL18Timer    prawa 2 (Right MN I/F2): 2 duze timery 7-segmentowe
SCRIPTS/PL18         wspolna biblioteka, ekrany menu, grafiki (jedna rozdzielczosc)
SCRIPTS/TOOLS        "PL18 Menu" - to samo menu z poziomu SYS > Narzedzia
THEMES/PL18Ultra     motyw systemowy EdgeTX (czern-zielen, grafit, mieta)
IMAGES/splash.png    ekran startowy, IMAGES/shutdown.png - ekran wylaczania
TEMPLATES/PL18 Ultra szablon modelu "PL18 Plane" z gotowymi 4 ekranami
SCRIPTS/PL18/snd     dzwieki interfejsu i polskie komunikaty glosowe
SOUNDS/pl, SOUNDS/en komunikaty p18*.wav dla funkcji specjalnych "Play track"


INSTALACJA
----------
1. Zrob kopie zapasowa karty SD (szczegolnie folderu IMAGES, jesli masz wlasny splash).
2. Wybierz paczke dla swojej aparatury:
     TX16S MK2  -> PL18_Ultra_OS_TX16S_MK2_480x272
     TX16S MK3  -> PL18_Ultra_OS_TX16S_MK3_800x480
3. Skopiuj ZAWARTOSC folderu SD z paczki do glownego katalogu karty SD
   (zgodz sie na scalenie folderow). Nic nie jest nadpisywane poza IMAGES/splash.png
   i IMAGES/shutdown.png.
4. Wloz karte, uruchom aparature.

Motyw:     SYS > Motywy (Themes) > PL18 Ultra > "Aktywuj".
Nowy model: MDL > (+) Nowy model > szablon "PL18 Ultra" > "PL18 Plane".
           Model startuje od strony glownej, przewijanie palcem w lewo/prawo
           przelacza 4 strony dokladnie jak w PL18.

PIERWSZE KROKI (nowa osoba - 5 minut)
-------------------------------------
1. SYS > Motywy > PL18 Ultra > Aktywuj.
2. MDL > (+) Nowy model > szablon "PL18 Ultra" > "PL18 Plane".
3. Na stronie glownej dotknij kafla "Wizard" (prawy dolny rog) - kreator
   prowadzi glosem: wybierz szablon modelu, nazwe, zbuduj model, sprawdz
   kierunki wychylen (odwracanie jednym dotknieciem), wybierz charakterystyke
   sterow, timer i alarm baterii odbiornika.
4. Wlacz odbiornik i w EdgeTX: MDL > Telemetria > "Wykryj czujniki".
   Kafel "Telemetry" na stronie glownej pokaze wszystkie czujniki.
5. Menu (kafel "Menu") - pasek z lewej: gwiazdka = ulubione, wykres = lot
   i telemetria, samolot = funkcje modelu, kafelki = podstawowe, zebatka = system.
   Wstecz: "<" w prawym gornym rogu lub RTN. Kolko w prawym dolnym = ekran glowny.
6. Dla polskich liczb w komunikatach (odleglosc, czas, napiecie) zainstaluj
   polski pakiet glosowy EdgeTX i ustaw jezyk glosu na polski.
Wylaczone funkcje (np. Throttle cut) wlacza sie przelacznikiem po prawej stronie
ekranu - dopiero potem mozna zmieniac ich ustawienia.

Istniejacy model (reczna konfiguracja ekranow):
   Dlugie TELE / ikona ekranow > "Ekrany" > dodaj 4 ekrany w tej kolejnosci:
   PL18Left, PL18Main, PL18Gauge, PL18Timer.
   Dla kazdego: uklad "Pelny ekran" (1x1), WYLACZ: Pasek gorny, Tryb lotu,
   Suwaki, Trymery. Widget wybierz w jedynej strefie.


NOWE W 6.0 - KATEGORIA PRO, NARZEDZIA, 3 JEZYKI
-----------------------------------------------
Pelny opis z ilustracjami: plik INSTRUKCJA_PL18_Ultra_OS.html (otworz w przegladarce).

KATEGORIA PRO (nowa ikona kotwicy w pasku po lewej)
 - MultiSwitch 8-16: panel kafli (zatrzask / chwilowy), grupy, spowolnienie,
   przyciski sprzetowe, sceny S1-S6 z kaskada, sygnaly COLREG i SOS (Morse),
   wyjscie bezposrednie (linia MSW) lub kodowane na jednym kanale (MSWC).
 - Naped PRO: limit naprzod (stala wartosc lub pokretlo, wstecz zawsze 100%),
   TEMPOMAT (SH zalacza, gaz ponizej -15% rozlacza, "Pobierz" z drazka, glos
   "Tempomat wlaczony"), balans 2xESC (krzywe CV10/CV11, martwa strefa),
   ster strumieniowy (tylko przy malej predkosci), zero-turn dla 2 silnikow.
 - Winda zaglowa: 4 kursy (bajdewind, polwiatr, baksztag, fordewind), tryb
   drazek / kursy / hybryda, trym foka, szkwal z lagodnym powrotem.
 - Stoper zawodniczy NS / NSS / bieg / sprint / wlasny, odliczanie glosem.
 - Predkosc makietowa z GPS (Froude lub liniowo), Vmax, alarm celu.
 - Pakiet: LiPo/LiFe/Pb/NiMH, procent, sredni prad, ETA, filtr przysiadu.
 - Checklista, metryczka modelu, motogodziny i interwal serwisu.
 - Asystent mikserow (13 kreatorow: klon kanalu, dzwig 2D, presety heli...).
 - Audytor modelu (8 kontroli, naprawa dotknieciem), mapa przypisan.
NOWE W PODSTAWOWYCH I SYSTEMIE
 - Ustawienia serw (srodek PPM, symetria, krzywa wyjscia, monitor w us),
   failsafe (stan + przewodnik), GV1-9 / pokretla DIGI, edytor funkcji
   specjalnych, sekwencer A->B, MultiPos (6POS lub 2 przelaczniki),
   D/R: kolejnosc i aktywnosc w warunkach.
 - Kontrola SAFETY po wlaczeniu, blokada PIN menu PL18, kopia zapasowa
   ustawien w jednym pliku /SCRIPTS/PL18/backup.txt.
 - System > Jezyk: English / Polski / Deutsch (od razu, bez restartu);
   "Zwykle litery" gdy czcionka firmware nie ma ogonkow / umlautow.
POPRAWKI
 - pliki ustawien wieksze niz 4 kB nie traca danych,
 - wartosci ujemne zaokraglane symetrycznie (koniec "-101%"),
 - dlugie napisy same zmniejszaja czcionke w przyciskach i kaflach.
UWAGI
 - tabeli failsafe nie da sie zapisac z Lua (ograniczenie EdgeTX) - PL18
   prowadzi krok po kroku do ustawienia w MDL,
 - PIN chroni tylko menu PL18, nie menu EdgeTX,
 - funkcje dzialajace w tle wymagaja widgetu PL18Main na ekranie modelu,
 - wersja 6.0 nie byla jeszcze testowana na fizycznej aparaturze - funkcje
   napedu sprawdz najpierw na stole, bez smigla.


ZMIANY W 5.0.1 - POPRAWKI PO PRZEJSCIU "JAK NOWA OSOBA"
------------------------------------------------------
 - strona glowna: puste kafle "- -" zamienione na skroty Telemetry i Wizard
   (gdy w opcjach widgetu wybierzesz czujnik, kafel pokazuje jego wartosc),
 - wylaczone funkcje (Throttle cut / hold, Engine lock, Idle up) po dotknieciu
   ustawien mowia, ze najpierw trzeba je wlaczyc przelacznikiem po prawej,
 - Model setup: opisy pol Wing / Tail / Swash / Drive / Extras,
 - Throttle hold / Engine lock: wlasne opisy pol (Hold / Lock) zamiast "Cut",
 - skale suwakow i osie krzywych z minusem (-100 ... 0 ... 100),
 - timery w formacie MM:SS (godziny dopiero po godzinie),
 - Channel route: wartosci "100% / 100%", Subtrim bez zbednego dwukropka,
 - pozycje otwierajace podstrony maja ">" zamiast pustego pola,
 - Func. Rate: bez pustych naglowkow kolumn, podpowiedz "dotknij funkcji",
 - wartosci i pola nie wchodza juz pod prawa kolumne (General, Sensor, Tools,
   Models, Mixer, Logic switches, RF setting, GPS, Sticks),
 - GPS: poprawna jednostka predkosci, Vario: czytelna tarcza bez czujnika,
 - kreator: lodz z 1 silnikiem nie pokazuje gazu w kroku steru, lodz z 2
   silnikami sprawdza skret roznica ciagu,
 - puste stany prowadza do kreatora (AFR, krzywa gazu), Voice alerts z instrukcja,
 - README: sekcja PIERWSZE KROKI, aktualne nazwy paczek, folder SOUNDS.

NOWE W 5.0 - PL18 ULTRA OS
--------------------------
Od wersji 5 to juz nie tylko odwzorowanie PL18, ale wlasny "system" na EdgeTX.

ANIMACJE I WYGLAD
 - plynne przejscia miedzy stronami (nowa wjezdza z prawej, powrot w druga
   strone), "fala" w miejscu dotkniecia, wyskakujace okna potwierdzen,
 - kafle menu wjezdzaja kaskada, znacznik kategorii plynnie przesuwa sie,
 - listy przewijane palcem z bezwladnoscia (rzut palcem przewija dalej),
 - nowa kategoria "Flight" w pasku po lewej (6 ikon),
 - animacje mozna wylaczyc: System > Display > Animations.

TELEMETRIA I EKRANY LOTU (kategoria Flight)
 - Telemetry: kafle wszystkich wykrytych czujnikow (wysokosc, wario, predkosc,
   RxBt, bateria, prad, pojemnosc, lacze, temperatura, RPM) z wykresem z
   ostatnich 2 minut; dotknij kafla = pelny wykres z kursorem (odczyt wstecz).
 - GPS radar: punkt startu (pilot), pozycja i kurs modelu, slad lotu,
   automatyczna skala, odleglosc / azymut / wysokosc / predkosc / satelity,
   wspolrzedne ostatniej znanej pozycji. "Find" = tryb szukania modelu:
   duza strzalka w strone modelu i odleglosc czytana glosem co 5 s.
 - Vario: wskaznik jak w szybowcu (+-5 m/s), wysokosc, max, wykres wysokosci,
   dzwiekowe wario (przelacznik po prawej, funkcja specjalna Vario).
 - Flight log: przegladarka logow z karty SD (/LOGS). Wybor pliku i kolumny,
   wykres calego lotu, min / srednia / max, odczyt palcem, odtwarzanie lotu
   (Replay, predkosc x1..x8). Duze logi wczytywane stopniowo.
 - Flight report: lot liczy sie od pojawienia sie telemetrii (min. 30 s) do
   15 s po jej utracie (wylaczony odbiornik). Po wyladowaniu raport otwiera sie
   sam i jest czytany glosem: czas lotu, max wysokosc, predkosc, odleglosc,
   min napiecie RX, min jakosc lacza, prad, zuzyta pojemnosc. Historia 10 lotow.
 Rejestrator dziala w tle widgetu PL18Main (musi byc na ktoryms ekranie).

KREATOR MODELU (Basic > Model wizard)
 12 szablonow: Trener, Akrobat 3D, Latajace skrzydlo, V-tail, Szybowiec
 termiczny (2 lotki + 2 klapy), Szybowiec DLG/F3K, Helikopter, Lodz NS/NSS,
 Lodz 2 silniki, Auto/crawler, Multikopter, Robot gasienicowy.
 Kroki: szablon > nazwa > budowa modelu > KONTROLA KIERUNKOW na zywo (ruszasz
 drazkiem, widzisz wyjscie kanalu, jednym dotknieciem odwracasz) > charakterystyka
 sterow (Beginner / Sport / 3D / Precise, male wychylenia na SB) > timer
 i alarm baterii odbiornika > podsumowanie. Kazdy krok prowadzi polski glos.

GLOS I DZWIEKI
 - 77 polskich komunikatow (synteza neuronowa Piper, glos pl-mls_6892-low,
   dane MLS na licencji CC BY 4.0), 32 kHz mono,
 - dzwieki interfejsu: klik, okno, potwierdzenie, wl./wyl., blad, start,
 - powitanie po wlaczeniu aparatury, komunikaty: test kanalow, timery,
   kreator, raport lotu, szukanie modelu, zapis pozycji startowej,
 - System > Voice alerts: dowolny komunikat na dowolny przelacznik lub
   przelacznik logiczny (np. "Gaz odciety", "Klapy wypuszczone", "Tryb
   termiczny", "Zostala minuta"...). Dzialaja przez funkcje specjalne
   "Play track", wiec tez BEZ skryptow. Szybkie dodawanie dla odciecia gazu,
   blokady, alarmow.
 - Alarmy (RxBt, slaby sygnal, utrata telemetrii, paliwo) domyslnie mowia
   po polsku (opcja "Voice (PL)").
 - Wlaczenie Throttle cut / hold / Engine lock automatycznie dodaje komunikat.
 - System > Sound: dzwieki interfejsu, glos, automatyczne komunikaty - wl./wyl.
 UWAGA: komunikaty z funkcji specjalnych sa w /SOUNDS/pl i /SOUNDS/en (pliki
 p18*.wav) - dzialaja, gdy jezyk glosu aparatury to polski lub angielski.
 Liczby (odleglosc, czas, napiecie) czyta pakiet glosowy EdgeTX - dla polskich
 liczb zainstaluj polski pakiet dzwiekow EdgeTX i ustaw jezyk glosu na PL.

NOWE W 4.1 - CHANNEL TEST (PL18 rozdz. 7.1.2)
---------------------------------------------
Basic > Disp servos > przycisk "Test" (lub ENTER) > potwierdz "Yes":
kanaly 1-16 powoli przechodza przez caly zakres (pelny cykl 6 s), na ekranie
miga "CHANNEL TEST ACTIVE". "Stop", "<", dom lub RTN koncza test.
UWAGA (jak w PL18): ruszaja sie WSZYSTKIE kanaly, takze GAZ - zdejmij smigla,
nie uruchamiaj silnika spalinowego.
Jak to dziala: na koniec kazdego kanalu dopisywana jest linia miksera "CHT"
(Zamien/REPLACE, zrodlo GV9, bez trymu), skrypt steruje wartoscia GV9.
Po tescie linie sa usuwane, a GV9 we wszystkich trybach lotu wraca do
poprzednich wartosci. Jesli test zostanie przerwany (wylaczenie aparatury,
zamkniecie strony), widget glowny / menu PL18 samo sprzata linie CHT.
Limity, rewers i subtrim kanalow sa respektowane (test idzie do Twoich
krancow wychylen). GV9 jest uzywane tylko w czasie testu.

NOWE W 4.0 - EKRANY 1:1 JAK W PL18
----------------------------------
Wszystkie ekrany ustawien przerysowane wg zrzutow z instrukcji PL18:
mietowa zakladka z tytulem, prawa kolumna "<" (wstecz) i kolko (dom),
przelacznik wl/wyl funkcji w prawej kolumnie, pola wartosci w ramkach,
duze pigulki - / + (przytrzymanie = szybka zmiana), suwaki ze skala,
okna potwierdzenia Tak/Nie, lista wyboru z okraglymi znacznikami,
klawiatura QWERTY jak w PL18, wibracja/dzwiek przy dotyku (System > Sound).
 - Func assign: tabela CH | Funkcja | Sterowanie | Trym. Wybor sterowania
   i trymu na rysunku TX16S (przyciski przy kazdym przelaczniku/galce/
   drazku), "--", Normal/Reverse, LSW, More; poruszenie przelacznikiem
   na aparaturze wybiera go automatycznie - jak w PL18.
 - Func. Rate / DR: strona z wykresem, EXP1, SYMM/ASYM, RateA/B, EXPA/B,
   Offset; DR1..DRn z przelacznikiem.
 - Pro. Mixes: Mix1..Mix10 "Curve mix" - Master (funkcja/sterowanie),
   Link OFF/NOR/REV, Trym, Slave, opoznienie, krzywa, przelacznik, rate.
   Pelny edytor mikserow EdgeTX dalej dostepny ("Mixer (all)").
 - Krzywe: Point (gladka) / Polyline, Add / Delete punktu, << n >>,
   Pos / Rate, zielona kropka = biezaca pozycja drazka.
 - Servo speed: wg funkcji / wg kanalu (In/Out, Sym./Asym.) / zmiana warunku.
 - Throttle cut / hold / Engine lock: przelacznik, pozycja ORAZ prog gazu
   (odciecie tylko ponizej progu - jak w PL18).
 - Idle up: przelacznik, offset, zasieg (pelny / tylko dolna polowa).
 - Aileron/Elevator/Rudder/Flap...: osobne rate "w gore"/"w dol".
 - Model setup: nazwa, mod drazkow, typ/skrzydlo/usterzenie wybierane
   z obrazkow, obrazek modelu, Data reset, Set as race mode.
 - Condition: Rename / Set switch / New-Copy / Delete.
 - Timers: zakladki Timer 1 / Timer 2 / Engine timer / Model timer
   (laczny czas pracy modelu liczony przy wlaczonym RF), cyfry 7-segm.
 - Digital trims: grafika TR1-TR6 + galki KL/KR jak w PL18.

MENU PL18 - DZIALAJACE FUNKCJE
------------------------------
Menu: kafel "Menu" na stronie glownej (pelny ekran) = menu wlasne (gwiazdka),
albo SYS > Narzedzia > "PL18 Menu". Pasek po lewej jak w PL18:
Dom / Wlasne (gwiazdka) / Model / Basic / System. PAGE przelacza kategorie,
pokretlo wybiera, ENTER otwiera, RTN wraca. Zmiany zapisuja sie od razu
w modelu EdgeTX (widac je tez w menu EdgeTX).

START: Basic > Model type
  7 typow jak w PL18: Samolot, Szybowiec, Helikopter, Multikopter, Samochod,
  Lodz, Robot. Struktura: skrzydlo (1 Aile / 2 Aile / 2 Aile+1 Flap /
  2 Aile+2 Flap), usterzenie (Normal / Ailvator / V-Tail / Tailless),
  tarcza heli (H-1, HR3 120, H-3 90, HE3 120X, H-4 140), naped auta/robota
  (Humvees / Tracked), naped lodzi (Normal / 2 THRO / 2 THRO+1 RUDD /
  2 THRO+2 RUDD), opcje (silniki 1-4, iglica, attitude, spoilery, podwozie,
  governor). "Apply" (z potwierdzeniem) przebudowuje wejscia, miksery i
  funkcje kanalow; kanaly dostaja nazwy (AILE, AIL2, FLAP, THRO, GYRO...).
  Menu Model zmienia sie zaleznie od typu - tak jak w PL18.

MODEL - SAMOLOT / SZYBOWIEC
  Disp servos, Condition, Func. Rate, DR setup, Channel offset (offset
  kanalu w kazdym warunku), Pro. Mixes, Servo speed, Throttle curve,
  Throttle cut, Idle up, Throttle needle (krzywa iglicy), Aileron
  (dyferencjal, lotki->wysokosc, lotki->kierunek, klapy jako lotki,
  lotki jako klapy), Flap (sterowanie/wychylenie klap, hamulec->lotki,
  klapy->wysokosc, hamulec->wysokosc), Airbrake (lotki/klapy/wysokosc
  z predkoscia), Spoiler, Elevator (2 serwo, snap-flap, wysokosc->klapy,
  wysokosc->hamulec), Rudder (2 serwo / kolko, kierunek->lotki,
  kierunek->wysokosc), Butterfly (szybowiec), V Tail, Logic switches,
  Attitude (tryby zyroskopu/stabilizatora: wartosc na kazda pozycje
  przelacznika), Telemetry control (czujnik ustawia kanal), Curves.
MODEL - HELIKOPTER
  Throttle curve, Pitch curve, Throttle hold, Idle up, Throttle needle,
  Swashplate (typ, rate aileron/elevator/pitch, ring), Thro mixed
  (cykl->gaz), Swash ring, Hover adjust (galka), Gyroscope (czulosc w
  kazdym warunku), Governor (w kazdym warunku) + wspolne.
MODEL - MULTIKOPTER: Throttle hold, Attitude (tryby lotu) + wspolne.
MODEL - SAMOCHOD / ROBOT: ABS (pulsujacy hamulec), Track mixing
  (gasienice), Engine lock + wspolne.
MODEL - LODZ: Dual engine mix, Rudd linkage, Throttle hold, Needle,
  Idle up, Engine lock + wspolne.

BASIC
  Disp servos, Model type, Models (nazwa, obrazek, limity 150%), Reverse,
  Channel route, Subtrim, Func assign, Digital trims, RF setting, Sensors
  (reset/usuwanie), GPS, Prompt height (komunikat glosowy wysokosci co N s
  + ton wariometru), Data record (log na SD), Timers (3 timery: tryb,
  przelacznik, start, sygnaly, pamiec, gotowe "Engine" i "Model timer"),
  Fuel alarm, Model alarm (niskie napiecie RX, slaby sygnal, utrata
  telemetrii, 3 wlasne alarmy - dzwiek/wibracja/odczyt wartosci,
  powtarzanie), Trainer (przelacznik nauczyciela).

SYSTEM
  General, Sound (glosnosc na galce, test dzwieku/wibracji), Display
  (jasnosc na galce), Custom menu (wybor do 15 skrotow pod gwiazdka),
  Switches, Sticks, Tools, Help/About.

Alarmy, komunikaty, log i trener dzialaja przez przelaczniki logiczne
i funkcje specjalne EdgeTX (pakiet zajmuje wolne od L62 w dol i pierwsze
wolne SF) - mozna je ogladac i zmieniac tez w menu EdgeTX.
Ustawienia PL18 dla modelu sa w /SCRIPTS/PL18/cfg (nie kasowac folderu).

Czego Lua w EdgeTX nie pozwala zrobic (zostaje w menu EdgeTX):
wiazanie, protokol RF, failsafe i ustawienia odbiornika (i-BUS2, PWM),
wybor/kopiowanie/usuwanie modelu, kalibracja drazkow, test zasiegu,
tryb trenera (rodzaj lacza), jasnosc/glosnosc glowna, aktualizacje.


OBSLUGA STRON GLOWNYCH
----------------------
Widgety EdgeTX reaguja na dotyk tylko w trybie pelnoekranowym:
dlugie przytrzymanie strony > "Pelny ekran" (lub dotknij i wybierz z menu).
Wyjscie: przycisk RTN / EXIT.

Strona glowna (pelny ekran):
  Klodka (gora, srodek)  dotknij = blokada ekranu, przytrzymaj = odblokowanie
  Kafel modelu           informacje o modelu
  Timer1/Timer2          ekran timerow (start/stop/reset)
  RX voltage / Signal    lista czujnikow telemetrii
  Bind                   stan modulow RF i odbiornika
  Menu                   menu PL18 (Model / Basic / System) - patrz wyzej
  Dwa kafle "- -"        dowolne zrodla (opcje Sensor1/Sensor2 widgetu)
  ENTER                  otwiera Menu, pokretlo przewija

Prawa 2 (timery):  dotknij = start/pauza, przytrzymaj 1 s = reset.
   W szablonie timery sa sterowane "lepkimi" przelacznikami logicznymi L63/L64,
   wiec start/stop dziala jak w PL18. Timer1 liczy w gore, Timer2 odlicza 5:00.
Prawa 1 (wskazniki): przytrzymaj = reset statystyk min/max.


OPCJE WIDGETOW (Ustawienia widgetu)
-----------------------------------
PL18Main:  ThrCut   przelacznik "Throttle cut" - ikona pojawia sie w pasku
           IdleUp   przelacznik "Idle up" - ikona pojawia sie w pasku
           Sensor1  zrodlo dla lewego kafla "- -"
           Sensor2  zrodlo dla prawego kafla "- -"
           PlaneArt grafika samolotu, gdy model nie ma wlasnego obrazka
PL18Gauge: Source1..Source4 - zrodla wskaznikow. Puste = domyslne PL18:
           CH3 (THRO), TX voltage, RX voltage, galka S1.

Obrazek modelu: MDL > Ustawienia > Obrazek (pliki z /IMAGES) - pokazuje sie
w kaflu modelu jak w PL18.

Telemetria (RX voltage / Signal) wykrywana automatycznie:
  napiecie: RxBt, A1, RxBat, VFAS ...   sygnal: RQly, TQly, RSSI, 1RSS ...
  (ELRS/CRSF, FrSky, Multi-protocol, AFHDS2A).


UWAGI
-----
- Paczka nie zmienia firmware ani ustawien radia; usuniecie folderow przywraca stan.
- "Bind" pokazuje stan RF - samo wiazanie wykonuje sie w EdgeTX:
  MDL > Ustawienia > Wewnetrzny/Zewnetrzny RF > Bind.
- Wybor/kopiowanie modeli odbywa sie w liscie modeli EdgeTX (klawisz MDL).
- Logo FlySky nie jest kopiowane - w banerze wyswietla sie nazwa modelu
  w stylu PL18. Projekt nieoficjalny, niezwiazany z FlySky.
