# -*- coding: utf-8 -*-
# Treść instrukcji PL18 Ultra OS v6.0.0 (HTML). Obrazki: {{img:nazwa|podpis}}, figury SVG: {{svg:nazwa}}
VERSION = "6.0.0"

SECTIONS = [
("intro", "Wprowadzenie i nowości wersji 6.0", "v6.0", r"""
<p><b>PL18 Ultra OS</b> to pakiet na kartę SD dla aparatury <b>RadioMaster TX16S</b> z firmware <b>EdgeTX 2.10–2.12</b>. Zaczynał jako wierne odwzorowanie interfejsu FlySky PL18 Paladin Ultra. Dziś jest pełnym, dotykowym „systemem” zbudowanym na EdgeTX, z obsługą samolotów, szybowców, helikopterów, multikopterów, aut, łodzi (NS/NSS) i robotów.</p>
<p>Wszystko, co ustawiasz w PL18, trafia <b>wprost do modelu EdgeTX</b>: miksery, krzywe, przełączniki logiczne, funkcje specjalne, wyjścia. Dlatego model działa także wtedy, gdy skrypty są wyłączone, a każde ustawienie widać i można poprawić w zwykłym menu EdgeTX.</p>
{{img:home|Ekran główny PL18Main (TX16S MK3, 800×480) — model, timery, czujniki, skróty}}
<h3>Co nowego w 6.0</h3>
<div class="grid2">
<div class="card"><h4>Nowa kategoria PRO</h4><p>MultiSwitch 8–16 ze scenami i sygnałami COLREG/Morse, Napęd PRO (limit makietowy, <b>tempomat</b>, balans 2×ESC, ster strumieniowy, zero-turn), winda żaglowa z 4 kursami, stoper zawodniczy NS/NSS, prędkość makietowa, pakiet z ETA, checklista i metryczka, asystent mikserów, audytor, mapa przypisań.</p></div>
<div class="card"><h4>Narzędzia systemowe</h4><p>Audytor modelu z naprawą jednym dotknięciem, kontrola SAFETY przy starcie, blokada PIN, kopia zapasowa ustawień w jednym pliku, edytor funkcji specjalnych, zmienne globalne GV1–9 z pokrętłami DIGI, sekwencer, MultiPos, ustawienia serw (środek PPM, krzywa wyjścia, µs).</p></div>
<div class="card"><h4>Trzy języki</h4><p>Cały interfejs po <b>polsku</b>, <b>niemiecku</b> lub <b>angielsku</b> — przełączanie od razu, bez restartu (System &gt; Język). Opcja „Zwykłe litery” dla czcionek bez ogonków.</p></div>
<div class="card"><h4>Poprawki</h4><p>Pliki ustawień większe niż 4 kB nie tracą danych, symetryczne zaokrąglanie wartości ujemnych (koniec „-101 %”), dłuższe napisy same zmniejszają czcionkę, by zmieścić się w przyciskach.</p></div>
</div>
<div class="callout info"><b>Nieoficjalny projekt.</b> PL18 Ultra OS nie jest związany z FlySky, RadioMaster ani zespołem EdgeTX. Nazwy produktów służą wyłącznie do opisu zgodności.</div>
"""),

("install", "Instalacja i pierwszy start", "", r"""
<h3>Wymagania</h3>
<table><tr><th>Element</th><th>Wymaganie</th></tr>
<tr><td>Aparatura</td><td>RadioMaster TX16S MK2 (ekran 480×272) lub TX16S MK3 (800×480)</td></tr>
<tr><td>Firmware</td><td>EdgeTX 2.10, 2.11 lub 2.12 (kolorowy ekran, Lua włączone)</td></tr>
<tr><td>Karta SD</td><td>Aktualny pakiet karty SD EdgeTX; ok. 12 MB wolnego miejsca</td></tr></table>
<h3>Instalacja krok po kroku</h3>
<ol class="steps">
<li><b>Zrób kopię karty SD</b>, zwłaszcza folderów <code>MODELS</code> i <code>IMAGES</code>.</li>
<li>Wybierz paczkę dla swojej aparatury: <code>PL18_Ultra_OS_TX16S_MK2_480x272_v6.0.0.zip</code> albo <code>…_MK3_800x480_v6.0.0.zip</code>. Grafika jest przygotowana osobno dla każdej rozdzielczości.</li>
<li>Rozpakuj i skopiuj <b>zawartość</b> folderu <code>SD</code> do katalogu głównego karty (zgódź się na scalenie folderów). Nadpisywane są tylko <code>IMAGES/splash.png</code> i <code>IMAGES/shutdown.png</code>.</li>
<li>Włóż kartę i uruchom aparaturę. SYS &gt; Motywy &gt; <b>PL18 Ultra</b> &gt; Aktywuj.</li>
<li>Nowy model: MDL &gt; (+) Nowy model &gt; szablon <b>PL18 Ultra</b> &gt; „PL18 Plane”. Model startuje od ekranu głównego, przesunięcie palcem w lewo/prawo zmienia 4 strony.</li>
<li>Dotknij kafla <b>Kreator</b> i przejdź kreator modelu (rozdział 4).</li>
</ol>
<h3>Zawartość karty SD</h3>
<table><tr><th>Folder</th><th>Opis</th></tr>
<tr><td><code>WIDGETS/PL18Main</code></td><td>ekran główny: model, timery, czujniki, kafle Bind / Menu / Telemetria / Kreator; w tle rejestrator lotu, MultiSwitch i funkcje PRO</td></tr>
<tr><td><code>WIDGETS/PL18Left</code></td><td>sylwetka TX16S z pozycjami przełączników, gałek, drążków i trymerów na żywo</td></tr>
<tr><td><code>WIDGETS/PL18Gauge</code></td><td>4 wskaźniki ze skalą, igłą i min/max</td></tr>
<tr><td><code>WIDGETS/PL18Timer</code></td><td>2 duże timery 7-segmentowe</td></tr>
<tr><td><code>SCRIPTS/PL18</code></td><td>biblioteka, wszystkie ekrany menu, grafika, dźwięki, słowniki językowe (<code>lang/</code>), ustawienia (<code>cfg/</code>)</td></tr>
<tr><td><code>SCRIPTS/TOOLS</code></td><td>„PL18 Menu” — to samo menu z SYS &gt; Narzędzia</td></tr>
<tr><td><code>THEMES</code>, <code>IMAGES</code>, <code>TEMPLATES</code></td><td>motyw, ekran startowy i wyłączania, szablon modelu z gotowymi ekranami</td></tr>
<tr><td><code>SOUNDS/pl</code>, <code>SOUNDS/en</code></td><td>komunikaty <code>p18*.wav</code> odtwarzane przez funkcje specjalne „Play track”</td></tr></table>
<h3>Istniejący model — ręczne dodanie ekranów</h3>
<p>Długie TELE &gt; Ekrany &gt; dodaj 4 ekrany w kolejności <b>PL18Left, PL18Main, PL18Gauge, PL18Timer</b>. Dla każdego: układ „Pełny ekran” (1×1), wyłącz pasek górny, tryb lotu, suwaki i trymery, w jedynej strefie wybierz widget.</p>
<div class="callout warn"><b>Ważne:</b> funkcje działające w tle (rejestrator lotu, MultiSwitch, przyciski HW, pakiet, stoper, motogodziny, kontrola SAFETY) pracują, gdy widget <b>PL18Main</b> jest na którymś ekranie modelu.</div>
"""),

("ui", "Interfejs: ekran główny, menu i sterowanie", "", r"""
<h3>Cztery strony główne</h3>
<p>Przesunięcie palcem w lewo/prawo przełącza: <b>Lewa</b> (sylwetka aparatury) — <b>Główna</b> — <b>Prawa 1</b> (wskaźniki) — <b>Prawa 2</b> (timery). Na stronie głównej dotknij kafla <b>Menu</b>, aby otworzyć menu PL18.</p>
<h3>Menu: 6 kategorii</h3>
{{svg:strip}}
<div class="shots">{{img:menu_custom|Własne (gwiazdka) — 10 ulubionych}}{{img:menu_flight|Lot — telemetria i ekrany lotu}}{{img:menu_pro|PRO — funkcje zaawansowane (nowość)}}{{img:menu_model|Model — funkcje zależne od typu}}{{img:menu_basic|Podstawowe}}{{img:menu_system|System}}</div>
<h3>Sterowanie</h3>
<table><tr><th>Element</th><th>Działanie</th></tr>
<tr><td>Dotyk</td><td>Kafel otwiera stronę; pola wartości otwierają edycję; przytrzymanie pigułek − / + zmienia szybko; listy przewija się palcem z bezwładnością.</td></tr>
<tr><td><code>&lt;</code> (prawy górny róg) / RTN</td><td>Powrót o poziom wyżej.</td></tr>
<tr><td>Kółko (prawy dolny róg)</td><td>Powrót do ekranu głównego.</td></tr>
<tr><td>Pokrętło + ENTER</td><td>Wybór pozycji i otwarcie; w polach liczbowych zmiana wartości.</td></tr>
<tr><td>PAGE</td><td>Następna kategoria menu / zakładka.</td></tr>
<tr><td>Przełącznik po prawej w nagłówku</td><td>Włącza lub wyłącza funkcję (np. tempomat). Wyłączonej funkcji nie zmienia się, dopóki nie zostanie włączona.</td></tr></table>
<div class="callout tip">Animacje (przejścia stron, kaskada kafli, „fala” dotyku) wyłączysz w System &gt; Wyświetlacz &gt; Animacje — przydaje się na MK2 przy dużym obciążeniu skryptami.</div>
"""),

("wizard", "Kreator modelu i typy modeli", "", r"""
{{img:wizard|Kreator modelu — 12 szablonów}}
<p>Podstawowe &gt; <b>Kreator modelu</b> prowadzi polskim głosem przez 7 kroków: szablon &gt; nazwa &gt; budowa modelu &gt; <b>kontrola kierunków na żywo</b> (ruszasz drążkiem, widzisz wyjście kanału, odwracasz jednym dotknięciem) &gt; charakterystyka sterów (Początkujący / Sport / 3D / Precyzyjny, małe wychylenia na SB) &gt; timer i alarm akumulatora RX &gt; podsumowanie.</p>
<table><tr><th>Szablon</th><th>Typ</th><th>Kanały</th></tr>
<tr><td>Trener, Akrobat 3D</td><td>Samolot</td><td>AILE ELEV THRO RUDD (+ AIL2)</td></tr>
<tr><td>Latające skrzydło, Samolot z motylkiem</td><td>Samolot</td><td>miksery delta / V-tail</td></tr>
<tr><td>Szybowiec termiczny, DLG/F3K</td><td>Szybowiec</td><td>2 lotki + 2 klapy, butterfly</td></tr>
<tr><td>Helikopter</td><td>Heli</td><td>tarcza 120°, krzywe gazu i skoku, blokada gazu</td></tr>
<tr><td>Łódź NS/NSS, Łódź 2 silniki</td><td>Łódź</td><td>ster + gaz / mikser ciągu 2 silników</td></tr>
<tr><td>Auto / crawler, Multikopter, Robot gąsienicowy</td><td>Auto / Multi / Robot</td><td>ABS, ATTI, mikser gąsienic</td></tr></table>
<p>Typ, skrzydło, usterzenie, tarczę i napęd zmienisz później w Podstawowe &gt; <b>Ustawienia modelu</b>. Zmiana typu kasuje dane modelu (pojawi się pytanie).</p>
"""),

("model", "Menu Model — funkcje według typu", "", r"""
<p>Zawartość kategorii <b>Model</b> zależy od typu modelu. Każda funkcja to osobny ekran w stylu PL18 z przełącznikiem włączenia w nagłówku.</p>
<table><tr><th>Typ</th><th>Funkcje</th></tr>
<tr><td>Samolot</td><td>Podgląd serw, Warunki, Charakterystyki (AFR), D/R, Przesunięcie kanału, Miksery Pro, Prędkość serw, Krzywa gazu, Odcięcie gazu, Idle up, Iglica, Lotki, Klapy, Hamulce, Spoiler, Wysokość, Kierunek, Motylek, Przełączniki logiczne, Pozycja (attitude), Sterowanie telemetrią, Krzywe</td></tr>
<tr><td>Szybowiec</td><td>jak samolot + Butterfly (motyl), bez iglicy i idle up</td></tr>
<tr><td>Helikopter</td><td>Krzywa skoku, Blokada gazu, Tarcza, Gaz miksowany, Pierścień tarczy, Zawis, Żyroskop, Governor</td></tr>
<tr><td>Multikopter</td><td>Blokada gazu, Pozycja (ATTI)</td></tr>
<tr><td>Auto</td><td>ABS, Mikser gąsienic, Blokada silnika</td></tr>
<tr><td>Łódź</td><td>Dwa silniki, Sprzężenie steru, Blokada gazu, Iglica, Idle up, Blokada silnika</td></tr>
<tr><td>Robot</td><td>Mikser gąsienic, Blokada silnika</td></tr></table>
<div class="shots">{{img:mixes|Miksery Pro — Mix1..Mix10 „Curve mix”}}{{img:dr|D/R: kolejność i warunki (nowe w 6.0)}}{{img:curves|Krzywe CV1..CV32}}{{img:condition|Warunki (tryby lotu)}}</div>
<h3>D/R: kolejność i warunki</h3>
<p>Na dole ekranu D/R jest przycisk <b>Kolejność / warunki</b>. Dla każdej linii D/R ustawisz „W górę” (zamiana kolejności — EdgeTX używa pierwszej aktywnej linii funkcji) oraz „Aktywne w”: wszystkie warunki albo tylko wybrany warunek C1..C5.</p>
"""),

("basic", "Menu Podstawowe", "", r"""
<table><tr><th>Funkcja</th><th>Opis</th></tr>
<tr><td>Kreator modelu / Ustawienia modelu / Modele</td><td>budowa, typ, nazwa, obrazek, wybór / kopia / nowy model</td></tr>
<tr><td>Podgląd serw</td><td>18 kanałów na żywo, % lub µs (przycisk w prawym górnym rogu), <b>test kanałów</b> (wszystkie serwa przechodzą przez zakres — zdejmij śmigła!)</td></tr>
<tr><td>Rewers, Droga kanału, Subtrim, Funkcje kanałów</td><td>kierunki, krańce (End point), subtrimy, przypisanie funkcji do kanałów i sterowania na rysunku TX16S</td></tr>
<tr><td>Trymery cyfrowe, Ustawienia RF, Czujniki, GPS</td><td>krok trymów, moduł, telemetria, pozycja GPS</td></tr>
<tr><td>Komunikaty wysokości, Zapis danych, Timery, Alarm paliwa, Alarm modelu, Trener</td><td>alarmy i nagrywanie logów</td></tr>
<tr><td><b>Ustawienia serw</b> (nowe)</td><td>środek PPM (np. serwa 1520 µs), symetryczne krańce, krzywa wyjścia, rewers, jednostka monitora</td></tr>
<tr><td><b>Failsafe</b> (nowe)</td><td>stan failsafe modułów i przewodnik ustawienia w EdgeTX</td></tr>
<tr><td><b>Zmienne globalne / DIGI</b> (nowe)</td><td>GV1–GV9 w bieżącym warunku; pokrętło ustawia GV na żywo (funkcja specjalna „Ustaw GV”)</td></tr>
<tr><td><b>Funkcje specjalne</b> (nowe)</td><td>edytor SF: odtwórz dźwięk/plik, odczytaj wartość, nadpisanie kanału, wario, ustaw GV, zapis logów…</td></tr>
<tr><td><b>Sekwencer</b> (nowe)</td><td>dwa kanały A→B z opóźnieniem i spowolnieniem (np. drzwi + podwozie)</td></tr>
<tr><td><b>MultiPos</b> (nowe)</td><td>wyjście na pozycję przełącznika: 6POS przez krzywą albo dwa przełączniki 3-poz. (9 pozycji)</td></tr>
<tr><td><b>Mapa przypisań</b></td><td>który przełącznik / gałka do czego jest użyty — szybkie wykrycie konfliktów</td></tr></table>
<div class="shots">{{img:servos|Podgląd serw}}{{img:servoset|Ustawienia serw (µs, PPM)}}{{img:gv|GV1–9 / DIGI}}{{img:seq|Sekwencer}}{{img:mpos|MultiPos}}{{img:failsafe|Failsafe — przewodnik}}</div>
"""),

("flight", "Lot i telemetria", "", r"""
<div class="shots">{{img:telemetry|Telemetria — kafle z wykresami 2 min}}{{img:radar|Radar GPS}}{{img:vario|Wario}}{{img:report|Raport lotu}}</div>
<ul>
<li><b>Telemetria</b> — kafle wszystkich czujników z wykresem z ostatnich 2 minut; dotknięcie kafla = pełny wykres z kursorem.</li>
<li><b>Radar GPS</b> — punkt startu, pozycja i kurs modelu, ślad; „Szukaj” = duża strzałka w stronę modelu i odległość czytana głosem co 5 s.</li>
<li><b>Wario</b> — wskaźnik ±5 m/s, wysokość, max, wykres; dźwiękowe wario przełącznikiem.</li>
<li><b>Log lotu</b> — przeglądarka logów z /LOGS, wykres całego lotu, min/śr./max, odtwarzanie x1..x8.</li>
<li><b>Raport lotu</b> — po wylądowaniu otwiera się sam i jest czytany głosem (czas, max wysokość, prędkość, odległość, min RxBt, min RQly, prąd, pojemność). Historia 10 lotów i wyników stopera.</li>
<li><b>Alerty głosowe</b> — dowolny polski komunikat na dowolny przełącznik (działa przez „Play track”, także bez skryptów).</li>
</ul>
"""),

("msw", "MultiSwitch 8–16: panel, sceny, sygnały", "PRO", r"""
<p>PRO &gt; <b>MultiSwitch</b> to wirtualny moduł przełączający do 16 funkcji (światła, syrena, pompa, radar, dym…). Każda funkcja ma nazwę, kanał wyjścia, tryb <b>zatrzask</b> lub <b>chwilowy</b>, opcjonalny przełącznik sprzętowy, grupę i spowolnienie.</p>
<div class="shots">{{img:msw|Panel — 8 kafli na stronę, WSZYSTKO WYŁ.}}{{img:msw_scenes|Sceny S1–S6 z kaskadą}}{{img:msw_signals|Sygnały COLREG / Morse}}</div>
<h3>Panel</h3>
<p>Dotknięcie kafla przełącza funkcję; dla funkcji chwilowej kanał jest aktywny tylko przy przytrzymaniu. Banki przełączasz przyciskami <b>F1-8</b> i <b>F9-16</b>; klawisz PAGE zmienia zakładki. <b>WSZYSTKO WYŁ.</b> gasi wszystko jednym dotknięciem.</p>
<h3>Grupy</h3>
<p>Funkcje z tym samym numerem grupy wykluczają się (jak radio-buttony): włączenie jednej wyłącza pozostałe — np. światła pozycyjne / do kotwiczenia.</p>
<h3>Sceny S1–S6</h3>
<p>„Zapisz tutaj” zapamiętuje bieżący stan wszystkich funkcji. Dotknięcie sceny przywraca go. <b>Kaskada</b> (0–2 s) włącza funkcje po kolei z odstępem — efektowne przy pokazach. Scenę można przypisać do przełącznika (Edytuj scenę).</p>
<h3>Sygnały</h3>
<table><tr><th>Przycisk</th><th>Wzór</th><th>Znaczenie (COLREG)</th></tr>
<tr><td>1 krótki</td><td>•</td><td>Zmieniam kurs w prawo</td></tr>
<tr><td>2 krótkie</td><td>• •</td><td>Zmieniam kurs w lewo</td></tr>
<tr><td>3 krótkie</td><td>• • •</td><td>Maszyny wstecz</td></tr>
<tr><td>1 długi</td><td>—</td><td>Ostrzeżenie / mgła / zakole</td></tr>
<tr><td>SOS</td><td>• • • — — — • • •</td><td>Wzywanie pomocy (Morse)</td></tr></table>
<p>Długi sygnał trwa 4 kropki, przerwa 1 kropkę. Długość kropki, kluczowaną funkcję (np. syrenę) i ton w radiu ustawisz w Ustawieniach sygnałów.</p>
<h3>Wyjścia</h3>
{{svg:msw}}
<ul><li><b>Bezpośrednie</b> — każda funkcja steruje własnym kanałem (−100 % / +100 %): linia miksera <code>MSW</code> typu Zastąp, zawsze ostatnia na kanale.</li>
<li><b>Kodowane</b> — jeden kanał (domyślnie CH16) z poziomem odpowiadającym funkcji: linia <code>MSWC</code>, dla dekoderów wielokanałowych.</li>
<li><b>Oba</b> naraz.</li></ul>
<div class="callout info">„Usuń wszystkie wyjścia” w Ustawieniach kasuje wszystkie linie <code>MSW</code>/<code>MSWC</code> z modelu.</div>
"""),

("drive", "Napęd PRO: limit makietowy, tempomat, 2×ESC, ster strumieniowy, zero-turn", "PRO", r"""
{{img:drive|Napęd PRO — 5 modułów, każdy włączany osobno}}
<h3>Limit naprzód (prędkość makietowa)</h3>
<p>Ogranicza tylko jazdę <b>naprzód</b>; wstecz zawsze 100 % (bezpieczne hamowanie). Dwa tryby:</p>
<ul><li><b>Stała wartość</b> 30–100 % — zmienia kraniec wyjścia kanału gazu (stary kraniec jest zapamiętany i wraca po wyłączeniu).</li>
<li><b>Pokrętło</b> S1/S2/LS/RS — gaz przebudowany na: naprzód × pokrętło (od „Minimum pokrętła” do 100 %) + pełny wsteczny (linie <code>DR_P</code>, <code>DR_K</code>, <code>DR_N</code>).</li></ul>

<h3 id="tempomat">Tempomat ★</h3>
<div class="grid2"><div>{{img:drive_cruise|Tempomat — ustawienia}}</div><div>{{svg:cruise}}</div></div>
<p>Tempomat trzyma stały gaz bez trzymania drążka — idealny na długie proste, w rejsach makiet i przy filmowaniu z pokładu.</p>
<ol class="steps">
<li>PRO &gt; Napęd PRO &gt; <b>Tempomat</b>, włącz przełącznikiem w nagłówku.</li>
<li>Ustaw <b>Gaz tempomatu</b> (10–100 %) albo płyń z wybraną prędkością i naciśnij <b>Pobierz</b> — wartość zostanie odczytana z drążka.</li>
<li><b>Przełącznik załączenia</b>: domyślnie chwilowy <b>SH↓</b>. Krótkie pociągnięcie = tempomat włączony (zatrzaskuje się).</li>
<li><b>Rozłączenie</b>: cofnij drążek gazu poniżej <b>−15 %</b> (lub użyj odcięcia gazu) — tempomat puszcza natychmiast.</li></ol>
<p>Przejście do prędkości tempomatu jest łagodne (narastanie 1 s, opadanie 0,5 s). Przy włączonych komunikatach automatycznych radio mówi „Tempomat włączony” w chwili załączenia.</p>
<table><tr><th>Zasób EdgeTX</th><th>Rola</th></tr>
<tr><td>Przełącznik logiczny <i>a&lt;x</i>: gaz &lt; −15 %</td><td>warunek rozłączenia</td></tr>
<tr><td>Przełącznik logiczny <b>STICKY</b> (ustaw = SH↓, zeruj = powyższy)</td><td>pamięć stanu „tempomat aktywny”</td></tr>
<tr><td>Linia miksera <code>DR_CRU</code>, Zastąp, źródło MAX, waga = gaz tempomatu</td><td>podaje stały gaz, gdy STICKY jest aktywny</td></tr></table>
<div class="callout warn"><b>Bezpieczeństwo:</b> tempomat działa w modelu EdgeTX także bez skryptów. Przed wodowaniem sprawdź na stole, że cofnięcie drążka rozłącza go za każdym razem. Na ekranie „Stan” zobaczysz <b>WŁĄCZONY</b>, gdy tempomat trzyma gaz.</div>

<h3>Balans 2×ESC</h3>
{{img:drive_esc|Balans 2×ESC — krzywe CV10 / CV11}}
<p>Wyrównuje dwa silniki o różnej charakterystyce. <b>Balans naprzód</b> ±25 %, <b>wstecz</b> ±35 % (minus zwalnia lewy, plus prawy) oraz <b>martwa strefa</b> każdej strony 0–15 %. Wynik zapisany jako krzywe wyjścia <code>CV10</code> (ESCL) i <code>CV11</code> (ESCR) przypisane do kanałów silników.</p>
<h3>Ster strumieniowy</h3>
<p>Kanał steru dziobowego aktywny tylko przy małej prędkości: |gaz| &lt; X % (domyślnie 20 %) <b>i</b> włączony przełącznik główny. Linia <code>BT</code> + przełącznik logiczny |a|&lt;x i AND.</p>
<h3>Zero-turn (2 silniki)</h3>
<p>Mikser dla łodzi z dwoma silnikami lub pojazdów gąsienicowych: drążek skrętu dodaje moc jednemu i odejmuje drugiemu, także w miejscu. Wagi gazu i skrętu, oś (ster / lotki), rewers prawego silnika. Linie <code>ZTg</code> / <code>ZTs</code>.</p>
"""),

("sail", "Winda żaglowa i asystent mikserów", "PRO", r"""
<div class="shots">{{img:sail|Winda żaglowa — 4 kursy, trym foka}}{{img:assist|Asystent mikserów — 13 kreatorów}}</div>
<h3>Winda żaglowa (NSS / jachty RC)</h3>
<p>Cztery kursy z gotowym położeniem windy: <b>Bajdewind −85 %</b>, <b>Półwiatr −25 %</b>, <b>Baksztag 35 %</b>, <b>Fordewind 90 %</b> (każdy edytowalny). Tryby: <i>Drążek</i> (zwykła winda), <i>4 kursy</i> (dotknięcie kafla), <i>Hybryda</i> (kurs + korekta drążkiem 5–60 %).</p>
<ul><li><b>Trym foka</b> −30…+30 % pigułkami − / + (linia <code>SW_JT</code> na kanale foka).</li>
<li><b>Szkwał</b>: przełącznik natychmiast luzuje żagle o „Luzowanie w szkwale”, powrót łagodnie po zwolnieniu (linia <code>SW_SQ</code>).</li></ul>
<h3>Asystent mikserów</h3>
<table><tr><th>#</th><th>Kreator</th><th>Co robi</th></tr>
<tr><td>1–7</td><td>Butterfly, Combi, V-tail, Delta, Snap-flap, Dwa silniki, Różnicowanie lotek</td><td>otwiera właściwą stronę funkcji</td></tr>
<tr><td>8</td><td>Klon kanału</td><td><i>Slave</i> (podąża za masterem, linia <code>CLN</code>) lub kopia mikserów; rewers, kopia krańców / subtrimu / krzywej</td></tr>
<tr><td>9, 11</td><td>Zero-turn, Ster strumieniowy</td><td>Napęd PRO</td></tr>
<tr><td>10</td><td>Winda żaglowa</td><td>strona windy</td></tr>
<tr><td>12</td><td>Dźwig / wieża 2D</td><td>obrót + pochylenie z zakresem, spowolnieniem i przełącznikiem trybu (<code>CR_P</code>, <code>CR_T</code>)</td></tr>
<tr><td>13</td><td>Presety gaz / skok (heli)</td><td>Normal, Idle 1, Idle 2, Blokada — krzywe gazu i skoku do dostrojenia</td></tr></table>
"""),

("ops", "Pakiet, prędkość makietowa, stoper zawodniczy, checklista", "PRO", r"""
<div class="shots">{{img:pack|Pakiet: chemia, ETA, filtr przysiadu}}{{img:scalespd|Prędkość makietowa (Froude)}}{{img:race|Stoper zawodniczy NS / NSS}}{{img:check|Checklista i metryczka}}</div>
<h3>Pakiet</h3>
<p>Chemia <b>LiPo / LiFe / Pb / NiMH</b> z napięciami nominalnym, ostrzegawczym, krytycznym i pełnym; liczba ogniw automatycznie lub ręcznie. Procent liczony z pojemności (czujnik Capa) albo z napięcia; średni prąd (wygładzany) i <b>pozostały czas (ETA)</b>. <b>Filtr przysiadu</b>: alarm dopiero, gdy napięcie jest niskie przez N sekund — bez fałszywych alarmów przy pełnym gazie. Głos: „bateria słaba”, „pojemność”. „Zeruj (nowy pakiet)” po wymianie akumulatora.</p>
<h3>Prędkość makietowa</h3>
<p>Prędkość GPS przeliczona na skalę modelu 1:10…1:350, metodą <b>Froude</b> (√skali — fizycznie poprawna dla jednostek pływających) lub liniową. Jednostki kt / km/h, Vmax rzeczywista i makietowa, cel makietowy z alarmem głosowym po przekroczeniu.</p>
<h3>Stoper zawodniczy (zasady zegara pomostowego)</h3>
<p>Stoper działa według zasad zegara pomostowego z systemu zawodów NS/NSS: <b>Wywołanie 1 min → Przygotowanie → Bieg → Dok</b>. Dok to 3-sekundowe odliczanie z sygnałem co sekundę; po nim bieg jest zaliczony i zakończony, a czas biegu trafia do historii.</p>
<table><tr><th>Klasa</th><th>Przygotowanie</th><th>Bieg</th></tr>
<tr><td>F2-A / F2-B / F2-C, F4-A / F4-B / F4-C</td><td>2:00</td><td>7:00</td></tr>
<tr><td>F6 / F7</td><td>10:00</td><td>15:00</td></tr><tr><td>F-DS</td><td>15:00</td><td>15:00</td></tr>
<tr><td>F-S</td><td>5:00</td><td>10:00</td></tr><tr><td>NSS (żaglowe)</td><td>4:00</td><td>15:00</td></tr><tr><td>Własna</td><td colspan="2">dowolnie</td></tr></table>
<p>W ustawieniach każdą fazę (wywołanie, przygotowanie, bieg) włączasz lub wyłączasz <b>polem wyboru</b>. Do tego: automatyczne przygotowanie po wywołaniu, automatyczne przejście do biegu, samodzielny start biegu (albo czekanie na Start) i podwójny sygnał co minutę biegu. Ostatnie 5 s każdej fazy: sygnał co sekundę.</p>
<p><b>Zdarzenia na przełącznikach:</b> start / pauza, dok (3 s), następna faza i reset — każde można przypisać do dowolnego przełącznika lub przycisku aparatury. Na ekranie są też przyciski Start/Pauza, Dok (aktywny tylko w biegu), Dalej, Zeruj.</p>
<h3>Checklista, metryczka, motogodziny</h3>
<p>4 szablony (np. Statek NS) po 6 pozycji do odhaczenia przed startem. Metryczka modelu z notatkami, <b>motogodzinami</b> (liczone przy gazie poza środkiem — łódź, lub powyżej biegu jałowego — samolot), interwałem serwisu i „Serwis wykonany”.</p>
"""),

("system", "System: język, dźwięk, audytor, SAFETY, PIN, kopia zapasowa", "", r"""
<div class="shots">{{img:lang|Język: EN / PL / DE}}{{img:audit|Audytor modelu}}{{img:safety|Kontrola SAFETY}}{{img:pin|Blokada PIN}}{{img:backup|Kopia zapasowa}}{{img:voice|Alerty głosowe}}</div>
<h3>Język</h3>
<p>System &gt; <b>Język</b>: English / Polski / Deutsch — zmiana od razu. Jeżeli zamiast polskich lub niemieckich liter widać kwadraty (czcionka firmware bez tych znaków), włącz <b>Zwykłe litery (bez ogonków)</b>. Komunikaty głosowe pozostają polskie (głos Piper).</p>
<h3>Audytor modelu</h3>
<p>Osiem kontroli z oceną OK / WARN / ERR: odcięcie gazu, failsafe, liczba linii miksera (limit 64), pozostałości testu kanałów, konflikty funkcji na jednym kanale, przełączniki funkcji, kontrola SAFETY, alarm baterii. <b>Dotknięcie linii</b> otwiera stronę, na której naprawisz problem.</p>
<h3>Kontrola SAFETY przy starcie</h3>
<p>Po włączeniu aparatury ekran główny wymaga: gaz w pozycji Nisko lub Środek (łodzie) oraz do 4 przełączników w wybranych pozycjach. <b>OK – UZBRÓJ</b> dopiero gdy wszystko się zgadza; „Pomiń” z potwierdzeniem.</p>
<h3>Blokada PIN</h3>
<p>Ustaw 4-cyfrowy PIN i włącz „Pytaj o PIN przy menu”. Chroni menu PL18 (np. przed dziećmi lub przypadkową zmianą na zawodach). Menu EdgeTX nie są blokowane.</p>
<h3>Kopia zapasowa</h3>
<p>Eksport wszystkich plików ustawień PL18 (per model i radio) do jednego pliku <code>/SCRIPTS/PL18/backup.txt</code>; import przywraca je w całości. Same modele archiwizuje EdgeTX (folder MODELS).</p>
<h3>Głos: damski lub męski</h3>
<p>System &gt; Dźwięk &gt; <b>Głos</b>: <b>Damski (Gosia)</b> albo <b>Męski (Darkman)</b>. Zmiana działa od razu dla komunikatów PL18 i alertów głosowych bieżącego modelu; pozostałe modele przełączają się same przy wczytaniu. Na karcie SD są oba zestawy: <code>p18*.wav</code> (damski) i <code>m18*.wav</code> (męski).</p>
<h3>Pozostałe</h3>
<p>Ogólne, Dźwięk (dźwięki interfejsu, wibracja), Alerty głosowe, Wyświetlacz (podświetlenie na gałce, animacje), Menu własne (wybór 10 ulubionych), Przełączniki, Drążki, Narzędzia (test zasięgu), O programie.</p>
"""),

("resources", "Zasoby EdgeTX używane przez PL18", "", r"""
<p>PL18 zapisuje ustawienia w modelu pod stałymi nazwami. Dzięki temu można je rozpoznać w menu EdgeTX i usunąć ręcznie. Audytor wykrywa konflikty.</p>
<table><tr><th>Nazwa / zasób</th><th>Funkcja</th></tr>
<tr><td><code>MSW</code>, <code>MSWC</code></td><td>MultiSwitch — wyjście bezpośrednie / kodowane</td></tr>
<tr><td><code>DR_P</code>, <code>DR_K</code>, <code>DR_N</code></td><td>Limit naprzód (tryb pokrętła)</td></tr>
<tr><td><code>DR_CRU</code> + 2 przełączniki logiczne</td><td>Tempomat</td></tr>
<tr><td>Krzywe <code>CV10</code>, <code>CV11</code></td><td>Balans 2×ESC</td></tr>
<tr><td><code>BT</code>, <code>ZTg</code>, <code>ZTs</code></td><td>Ster strumieniowy, zero-turn</td></tr>
<tr><td><code>SW_ST</code>, <code>SW_CR</code>, <code>SW_JT</code>, <code>SW_SQ</code></td><td>Winda żaglowa</td></tr>
<tr><td><code>CLN</code>, <code>CR_P</code>, <code>CR_T</code></td><td>Klon kanału, dźwig 2D</td></tr>
<tr><td><code>SQA</code>, <code>SQB</code></td><td>Sekwencer</td></tr>
<tr><td><code>CHT</code> + GV9</td><td>Test kanałów (tylko w czasie testu, potem sprzątane)</td></tr>
<tr><td><code>Mix1</code>…<code>Mix10</code></td><td>Miksery Pro</td></tr>
<tr><td><code>/SCRIPTS/PL18/cfg/&lt;model&gt;.txt</code>, <code>_radio.txt</code></td><td>ustawienia PL18 modelu i radia (np. <code>lang=pl</code>)</td></tr></table>
<div class="callout info">Funkcje sterujące kanałem z Lua (MultiSwitch) używają linii typu <b>Zastąp</b> ze źródłem MAX, zawsze ostatniej na kanale — wygrywa ze zwykłymi mikserami.</div>
"""),

("shortcuts", "Ściągawka skrótów", "", r"""
<input id="sc-filter" class="filter" placeholder="Filtruj skróty… (np. tempomat, test, PIN)">
<table id="sc-table"><thead><tr><th>Gdzie</th><th>Akcja</th><th>Jak</th></tr></thead><tbody>
<tr><td>Ekran główny</td><td>Zmiana strony</td><td>przesunięcie palcem w lewo / prawo</td></tr>
<tr><td>Ekran główny</td><td>Menu PL18</td><td>kafel Menu</td></tr>
<tr><td>Ekran główny</td><td>Kreator / Telemetria</td><td>kafle Kreator, Telemetria</td></tr>
<tr><td>Menu</td><td>Kategoria</td><td>ikona w pasku po lewej / PAGE</td></tr>
<tr><td>Wszędzie</td><td>Wstecz</td><td>&lt; w prawym górnym rogu / RTN</td></tr>
<tr><td>Wszędzie</td><td>Ekran główny</td><td>kółko w prawym dolnym rogu</td></tr>
<tr><td>Pola liczbowe</td><td>Szybka zmiana</td><td>przytrzymaj − / +</td></tr>
<tr><td>Funkcja</td><td>Włącz / wyłącz</td><td>przełącznik po prawej w nagłówku</td></tr>
<tr><td>Podgląd serw</td><td>Test kanałów</td><td>przycisk Test / ENTER, potwierdź</td></tr>
<tr><td>Podgląd serw</td><td>% ↔ µs</td><td>przycisk w prawym górnym rogu</td></tr>
<tr><td>Tempomat</td><td>Załącz</td><td>SH↓ (domyślnie)</td></tr>
<tr><td>Tempomat</td><td>Rozłącz</td><td>gaz poniżej −15 % / odcięcie gazu</td></tr>
<tr><td>Tempomat</td><td>Ustaw prędkość z drążka</td><td>Pobierz</td></tr>
<tr><td>MultiSwitch</td><td>Wszystko wył.</td><td>czerwony przycisk WSZYSTKO WYŁ.</td></tr>
<tr><td>MultiSwitch</td><td>Zapisz scenę</td><td>Sceny &gt; wybierz &gt; Zapisz tutaj</td></tr>
<tr><td>MultiSwitch</td><td>Przerwij sygnał</td><td>STOP</td></tr>
<tr><td>Winda żaglowa</td><td>Kurs</td><td>dotknij kafla kursu</td></tr>
<tr><td>Winda żaglowa</td><td>Trym foka</td><td>pigułki − / +</td></tr>
<tr><td>Stoper</td><td>Start / pauza</td><td>Start lub przełącznik start/pauza</td></tr>
<tr><td>Stoper</td><td>Dok (3 s, koniec biegu)</td><td>przycisk Dok lub przełącznik doku</td></tr>
<tr><td>Stoper</td><td>Następna faza / reset</td><td>Dalej / Zeruj lub przypisane przełączniki</td></tr>
<tr><td>Pakiet</td><td>Nowy akumulator</td><td>Zeruj (nowy pakiet)</td></tr>
<tr><td>Audytor</td><td>Napraw</td><td>dotknij linii z WARN / ERR</td></tr>
<tr><td>SAFETY</td><td>Uzbrój</td><td>OK – UZBRÓJ (gdy wszystko zielone)</td></tr>
<tr><td>PIN</td><td>Zablokuj od razu</td><td>System &gt; Blokada PIN &gt; Blokada</td></tr>
<tr><td>Radar GPS</td><td>Ustaw start / szukaj modelu</td><td>Ustaw start, Szukaj</td></tr>
<tr><td>System</td><td>Zmień język</td><td>System &gt; Język</td></tr>
</tbody></table>
"""),

("faq", "FAQ i rozwiązywanie problemów", "", r"""
<details><summary>Zamiast polskich liter widzę kwadraty.</summary><p>Czcionka Twojego firmware nie ma tych znaków. System &gt; Język &gt; włącz „Zwykłe litery (bez ogonków)” albo wgraj EdgeTX zbudowany z językiem PL/DE.</p></details>
<details><summary>Tempomat się nie załącza.</summary><p>Sprawdź, czy jest włączony w nagłówku, czy przełącznik załączenia to ten, którego używasz (domyślnie SH↓), i czy drążek gazu jest powyżej −15 % (poniżej tempomat jest stale rozłączany). Audytor pokaże, czy brakuje wolnych przełączników logicznych.</p></details>
<details><summary>MultiSwitch nie reaguje na przełącznik sprzętowy.</summary><p>Przyciski HW działają w tle widgetu PL18Main — musi być na którymś ekranie modelu. Kafel na panelu działa zawsze.</p></details>
<details><summary>Czy failsafe ustawia się z PL18?</summary><p>EdgeTX nie pozwala zapisać tabeli failsafe z Lua. PL18 pokazuje stan i prowadzi krok po kroku: MDL &gt; Ustawienia &gt; Moduł &gt; Failsafe.</p></details>
<details><summary>„Linie miksera 52 z 64” — co to znaczy?</summary><p>EdgeTX ma limit 64 linii miksera na model. Audytor ostrzega od 52, błąd od 60. Usuń nieużywane funkcje PRO (wyłączenie funkcji usuwa jej linie).</p></details>
<details><summary>Po przerwanym teście kanałów serwa zachowują się dziwnie.</summary><p>Widget główny i menu same usuwają pozostałe linie <code>CHT</code>. Audytor pokazuje „Pozostałości testów” — dotknij, aby wyczyścić.</p></details>
<details><summary>Zapomniałem PIN-u.</summary><p>Usuń linie <code>pin=</code> i <code>pin_on=</code> z pliku <code>/SCRIPTS/PL18/cfg/_radio.txt</code> na karcie SD (np. przez USB).</p></details>
<details><summary>Brak głosu.</summary><p>Komunikaty <code>p18*.wav</code> są w SOUNDS/pl i SOUNDS/en — działają przy języku głosu PL lub EN. Liczby czyta pakiet dźwięków EdgeTX; dla polskich liczb zainstaluj polski pakiet. Sprawdź System &gt; Dźwięk.</p></details>
<details><summary>Czy PL18 działa w symulatorze EdgeTX Companion?</summary><p>Tak — skopiuj zawartość SD do katalogu karty symulatora. Wszystkie funkcje testuj najpierw na stole, bez śmigieł i z odłączonym silnikiem.</p></details>
"""),

("license", "Autor, licencje, testy", "", r"""
<p><b>PL18 Ultra OS v6.0.0</b>. Kod Lua, grafika i instrukcja zostały przygotowane dla RadioMaster TX16S/EdgeTX.</p>
<ul><li>Głos polski: synteza <b>Piper</b>, głosy <i>pl_PL-gosia-medium</i> (damski) i <i>pl_PL-darkman-medium</i> (męski) — licencja <b>CC0</b>.</li>
<li>Czcionka interfejsu: czcionki EdgeTX (Roboto) z firmware.</li>
<li>Projekt nieoficjalny; nie jest związany z FlySky, RadioMaster ani EdgeTX.</li></ul>
<h3>Jak testowano</h3>
<p>Każde wydanie przechodzi automatyczne testy w symulatorze Lua z modelem EdgeTX w pamięci: 232 scenariusze edytorów (v4), 94 scenariusze v5, 122 scenariusze v6 (MultiSwitch, napęd, tempomat, ESC, klon, dźwig, kopia zapasowa, PIN, języki), 12 szablonów kreatora oraz robot „nowej osoby” klikający każdy ekran w 3 językach i 2 rozdzielczościach.</p>
<div class="callout warn"><b>Pakiet nie był jeszcze testowany na fizycznej aparaturze w wersji 6.0.</b> Każdą funkcję sterującą napędem (tempomat, limit, zero-turn, 2×ESC) sprawdź najpierw na stole, bez śmigła / z modelem na podstawce.</div>
"""),
]
