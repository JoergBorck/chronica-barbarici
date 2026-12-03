# Prototyp P1: Forum Aleae (Würfelkreis)

Status: 💡 Entwurf · Backlog: BL-075 · Quelle: Mindmap Entwicklung > 1 > Würfelkreis; E-016 bis E-020, E-042 bis E-048

## Zweck

Der **Würfelkreislauf** (Forum mit Stationes, Rostra, Comitium, Puteal, Beutel; Zugriff nach Sitzplatz und Farbe) wird **isoliert** getestet. Statt Res gibt es einen einfachen Spielplan: Die Spieler ziehen neutrale Figuren in ihre Basis. Die Symbole auf den Feldern stehen stellvertretend für spätere Res.

Kalibrierung: prüft Stärke S5 (Würfel als Wissen) günstig und vor allen anderen Systemen (Risiko P1).

## Testfragen

| # | Frage | Beobachten |
|---|---|---|
| T1 | Erzeugt der Zugriff nach Sitzplatz und Farbe **echte Entscheidungen** – oder nimmt man einfach den besten Würfel? | Wie lange überlegt man? Gibt es Züge, bei denen man bewusst einen schwächeren Würfel nimmt? |
| T2 | Schafft die **Rostra** Spannung (sperren, freigeben, neu würfeln)? | Wie oft wird sie verschoben? Gezielt gegen andere? |
| T3 | **Reguliert sich das Comitium** selbst (E-047)? | Füllstand über das Spiel; bleibt es leer, läuft es über? |
| T4 | Laufen **Stationes leer**? Passen 3 Würfel je Statio und 6 im Comitium? | Wie oft greift die Notregel? |
| T5 | Wie lang ist die **Wartezeit** bei 4 Spielern? | Zeit je Zug, Zeit je Runde |
| T6 | Nimmt man anderen **gezielt** Würfel weg – macht das Spaß oder ärgert es? | Kommentare am Tisch |
| T7 | Fühlen sich **V und X** und die **leere Seite** anders an als I–III? | Wann werden sie genommen? |
| T8 | Reicht der Würfelkreislauf allein für **Spannung**, oder braucht er die Res? | Gesamteindruck |

## Material

| Teil | Menge | Herkunft |
|---|---|---|
| Grundwürfel (leer, I, II, III, V, X) in Weiß, Rot, Gelb, Grün | je 10 (40) | 3D-Druck (`Produkt/3D/DiceBarbaricum`) |
| Rostra (Würfelturm) | 1 | 3D-Druck (`Produkt/3D/DiceTower`) |
| Puteal (kleiner Würfelturm) | 1 | 3D-Druck – deutlich anders als die Rostra (E-048) |
| Comitium (Schale) | 1 | 3D-Druck |
| Beutel | 1 | z. B. aus *Roll for the Galaxy* |
| Forum-Plan mit 4 Stationes, Mitte für das Comitium, am Rand je Spieler ein Diagramm der Farbregel | 1 | Ausdruck A4, zweiseitig |
| Spielplan 12 × 12 | 1 | Ausdruck A4/A3 |
| Figuren, neutral | 4 | 3D-Druck oder Spielsteine |
| Solo-Marker | 1 | Spielstein |
| Zielmarker (Solo) | 8 (4 farbig, 4 schwarz) | kleine Steine |

## Dateien

- [Spielregel.md](Spielregel.md) – Regeln des Prototyps
- [Protokoll-Vorlage.md](Protokoll-Vorlage.md) – für jede Testpartie kopieren
- [Protokolle/](Protokolle/) – ausgefüllte Protokolle (2026-12-01: 2 Spieler; Mensch gegen Bot Defensiv)

## Vorgehen (Autor, 29.11.)

| # | Schritt | Ort | Stand |
|---|---|---|---|
| 1 | Kleine App nur für Solo, minimale Grafik (Farben und Symbole); Spiellogik getrennt von der Oberfläche; zählt die Testfragen T3, T4, T7 mit | `Prototypen/P1-ForumAleae/app/` | Entwurf fertig (30.11.), Testpartien durch den Autor offen |
| 2 | Würfelturm am Comitium (**Puteal**, E-048) fertigstellen – bisher gibt es die 4 Seitenflächen | `Produkt/3D/DiceTower/` | offen |
| 3 | OpenSCAD-Code der Würfel korrigieren: Gegenseiten leer/X, I/V, II/III (E-021) | `Produkt/3D/DiceBarbaricum/` | erledigt (Autor, 7467c05) |
| 4 | OpenSCAD-Code für a) Comitium, b) Rostra, c) Figuren | `Produkt/3D/` | offen |
| 5 | Alles drucken | – | offen |
| 6 | Spielplan, Forum-Plan und Regeln erstellen und ausdrucken | `Prototypen/P1-ForumAleae/` | offen |

## Übergabe App (30.11.)

Einstieg für die nächste Sitzung (Schritt 1).

**Lesen:** [Spielregel.md](Spielregel.md); Entscheidungen E-016 bis E-021 und E-042 bis E-048 in `Design/Entscheidungen.md`; WoW Kap. 11 und `Prozesse/Kalibrierung.md`.

**Technik**
- Flutter 3.47.8 ist installiert. Für eine Windows-App fehlen `flutter config --enable-windows-desktop` und Visual Studio mit C++; bis dahin in Chrome starten.
- Ort: `Prototypen/P1-ForumAleae/app/`.
- Spiellogik als reines Dart (ohne Flutter-Abhängigkeit, testbar), Oberfläche getrennt davon.
- Minimale Grafik: Farben und Symbole, keine Bilder.
- Zähler für T3 (Comitium-Füllstand), T4 (Notregel, leere Stationes) und T7 (Nutzung von V, X, leer).
- Später: Plan-Generator für 12 × 12, evtl. mit SVG-Export für den Ausdruck.

**Offene [?] der Spielregel werden Schalter** – Grundeinstellung (Vorschlag):

| Schalter | Grundeinstellung |
|---|---|
| Basen erreichbar | mit jeder Farbe (Alternative: Zielfarbe je Basis) |
| Figuren überspringen | erlaubt |
| Figuren verlassen Basis (Solo) | erlaubt |
| Anzahl Figuren | 4 (Alternative: 8) |
| Solo-Zielwechsel | I, II, III, V = die 4 Basen; leer und X = keine Änderung |

**Am Rand offen**
- Grundfläche von Forum und Rostra bei 5–6 Spielern (noch kein BL).
- Schiffsschnabel: passt die Säule mit 38 mm lichter Weite?

## App (Stand 30.11.)

**Start:** in `app/` `flutter run -d chrome` · Tests: `flutter test`. (`flutter analyze` stürzt am „ö“ im Pfad ab – Fehler des Analyse-Servers; `flutter build web` prüft ebenso.)

**Bedienung:** Figur anklicken → markiertes Zielfeld anklicken (eigenes Feld = leere Seite) → passenden Würfel im Forum anklicken. Daneben: „Würfel in die Rostra (statt Zug)“ (E-044), „Notregel“, „Erst Würfel aus dem Beutel durchs Puteal“ (E-047, nur bei Ziel mit Comitium). „Protokoll“ füllt die Protokoll-Vorlage mit den Zählern (T1-Hilfe, T2, T3, T4, T7) zum Kopieren. „Neues Spiel“: Plan-Seed, Spiel-Seed, Generator-Anzahlen, Schalter (u. a. Nachschub, Rostra zeigt Würfel/Anzahl, Figurnummern). Ist nur ein Würfel möglich (oder nur gleiche aus derselben Quelle), wählt die App ihn selbst. Symbol Rostra: ✥ erscheint auf der Rostra, dann die neue Statio anklicken.

**Plan-Generator:** ganze Karte zufällig; Anzahlen für die ganze Karte einstellbar (Mauer, Fluss in Stücken bis 4 Felder, Violett, zweifarbig, Symbole R/C/P). Ein Plan wird verworfen, wenn nicht alle Basen und Symbole erreichbar sind. Gleicher Seed → gleicher Plan.

**Annahmen der App** – bitte bestätigen oder ändern:

| # | Annahme | Warum nötig |
|---|---|---|
| A1 | Leere Seite: Die Würfelfarbe muss zum Feld passen, auf dem die Figur steht. | Regel sagt nur „Farbe des Zielfelds“. |
| A2 | Nach dem Puteal-Wurf (E-047) muss der Würfel aus dem Comitium kommen; sonst bleibt nur der Abwurf. | Sonst wäre der Puteal-Wurf ein Gratis-Würfel fürs Comitium. |
| A3 | Notregel: Der gezogene Würfel ist der Würfel dieses Zugs (ziehen oder abwerfen). Beutel leer → beliebiger Würfel aus dem Comitium; beides leer → Zug verfällt. | Regel sagt nicht, was danach geschieht. |
| A4 | Startfelder sind mit jeder Farbe betretbar. | Farbe nicht festgelegt. |
| A5 | **Widerspruch Zielmarker:** Die Regel nennt 2 Zielmarker je Basis (8), aber 4 Figuren – das Ziel wäre unerreichbar. App: 4 Figuren → 1 farbiger Zielmarker je Basis; 8 Figuren → 2 je Basis. Die 8 Startfelder liegen als Windrad um die Mitte. | Spielende sonst unmöglich. |
| A6 | Zielwechsel: I, II, III, V = Basis 1–4 (wie im README vorgeschlagen); der Würfel geht danach zurück in den Beutel; „volle Zielbasis“ = 3 Zielmarker. | Mindmap rechnete mit doppelter I. |
| A7 | Basisfarben: Basis 1 (unten links) Weiß, dann im Uhrzeigersinn Rot, Gelb, Grün. Nur für Zielmarker und den Schalter „nur Zielfarbe“. | – |
| A8 | Das Symbol Rostra darf die Rostra auch stehen lassen. | – |

**Am Rand beobachtet (Kalibrierung):** Würfel verlassen den Beutel nur (Puteal, Notregel) und kommen nie zurück – der Beutel (25 nach dem Aufbau) leert sich im Lauf der Partie. Das wirkt direkt auf T3 und die Notregel. Außerdem filtern **zwei** Farbregeln gleichzeitig (Rahmenfarbe des Feldes und Farbregel im Forum); nach Farbregel sind zu Zugbeginn nur etwa 3 Würfel erreichbar. Ob dabei echte Entscheidungen bleiben (T1) oder nur die Suche nach dem einen passenden Würfel, zeigt die Zahl „Ø erreichbar“ im Protokoll.

## Bots und Simulation (Stand 01.12.)

„Neues Spiel“ → Mehrspieler: je Platz leer, Mensch oder Bot-Profil. „Bots“: Profile (Gewichte Basis, Nähe, Gegner fern, Würfel eigen/Gegner, Zurück eigen/Gegner, Zufall; Vorgaben Offensiv, Defensiv, Ausgewogen), Pause zwischen Bot-Zügen und **Simulation** vieler Bot-Partien mit Bericht (Siege je Platz, Zuglänge, T3, T4, T7).

**Befunde der ersten Simulationen** (je 20–40 Partien, Grundeinstellungen, max. 400 Züge):

| # | Befund | Zahlen |
|---|---|---|
| B1 | **Die Rostra schluckt alle Würfel.** Jeder benutzte Würfel landet gesperrt unter der Rostra; nur Rostra-Felder geben sie frei. Je weniger Würfel frei sind, desto seltener erreicht man ein Rostra-Feld (Rückkopplung, auch am Tisch beobachtet). Nach ca. 60 Zügen liegen alle 40 Würfel unter der Rostra – das Spiel steht. | 4 Bots: 0 von 40 Partien mit Sieger, ≈ 340 von 400 Zügen verfallen. Mit 12 bzw. 24 Rostra-Symbolen kaum besser (≈ 300 bzw. 240 verfallen). |
| B2 | **Rostra versetzen, wenn kein Würfel nehmbar** löst B1. → **E-131** (Autor: beliebige Statio). | Test „eine Statio weiter“: ≈ 1 Zug verfällt je Partie. Mit freier Wahl (60 Partien je Aufstellung): 0–1 Zug verfällt. |
| B3 | → **E-132** (2 Spieler je zwei benachbarte Stationes, Zugriff von beiden gleichzeitig, Zugfolge A, B). **Leere Plätze sortieren die Würfel.** Bei 2 (oder 3) Spielern nimmt pro Statio niemand die Farben der leeren Plätze; am Ende liegen auf jeder Statio nur noch Farben, die keiner nehmen darf. Im Solo (Marker wandert über alle Plätze) und bei 4 Spielern tritt das nicht auf. Spricht für E-043 „2 Spieler mit je zwei Stationes“. | 2 Bots, mit Variante B2: 0 von 40 Partien mit Sieger. |
| B4 | **Defensiv schlägt Offensiv deutlich**, auch mit getauschten Plätzen. *Autor: In P1 kennt der Gegner meine Ziele; in Chronica sind sie verdeckt. Menschen spielen eher offensiv. Mensch schlug Bot Defensiv in 51 Zügen.* | Off/Def/Off/Def 2 : 36, Def/Off/Def/Off 36 : 6, 2 Spieler Off : Def 12 : 48. |
| B5 | **4 Spieler: oft kein Sieger.** Mit E-131 und 4 Bots „Ausgewogen“ endet nur ein Drittel der Partien innerhalb von 400 Zügen; man blockiert sich gegenseitig (vgl. B4). **2 Spieler** (E-132): jede Partie endet, Ø ≈ 100–130 Züge (50–65 je Spieler); Defensiv schlägt Offensiv 51 : 9 bzw. 57 : 3. Zu Zugbeginn ist in 64–86 % der Züge eine Statio leer (T4). | 4×Ausgewogen: 38/60 ohne Sieger, Ø 350 Züge. 2 Spieler: 0/60 ohne Sieger. |

| B6 | **Leere Seite (Protokoll 01.12.):** Ohne Variante wird Leer am häufigsten abgeworfen. Mit **A** (2 Folgezüge) oder **B** (Nachbarfeld, auch Mauer/Fluss) wird Leer nie mehr abgeworfen. **A** verkürzt die Partien deutlich und lässt bei 4 Spielern viel öfter einen Sieger zu. **B** nutzen die Bots kaum zum Überqueren – sie kennen den Vorteil nicht (Abstände ohne Mauer/Fluss); am Tisch prüfen. | je 60 Partien, 8 Rostra-Symbole (wie im Protokoll), 4 × Ausgewogen bzw. 2 Sp. Ausgewogen: 4 Sp. ohne Sieger: ohne 33, A 8, B 31, A+B 9; Ø Züge 342 / 261 / 345 / 258. 2 Sp.: Ø Züge 142 / 114 / 129 / 108. |
| B7 | **3, 5, 6 Spieler** (Simulation 02.12., je 60 Partien, 4 × bzw. n × Ausgewogen, Grundeinstellungen). **Leere Plätze sind tödlich:** 3 Spieler an 4 Stationes (1 leer) oder an 6 (3 leer) laufen fest (48 bzw. 59 von 60 ohne Sieger, 200–330 Züge verfallen). **3 Spieler mit je 2 von 6 Stationes** laufen dagegen glatt (alle Partien enden, Ø ≈ 110 Züge). **5 und 6 Spieler** laufen, aber zäh: ein Drittel ohne Sieger, ein Drittel der Züge beginnt mit Rostra versetzen (E-131), ≈ 10–20 Züge verfallen je Partie; 60 statt 40 Würfel helfen bei den verfallenen Zügen, nicht beim Sieg. Die Basen in der Mitte einer Seite (Plätze 3 und 6) gewinnen überproportional – sie liegen näher an den Startfeldern (Plan, nicht Mechanik). | Farbregel für 5/6 Stationes angenommen: Gelb n ÷ 2 Plätze weiter (BL-076). |
| B8 | **Nach E-133** (Simulation 02.12., je 60 Partien, alle Bots Ausgewogen): **5 Spieler** laufen mit „Gelb von beiden oberen Stationes“ viel besser (3/60 ohne Sieger statt 20/60, kein verfallener Zug statt 12). **6 Spieler** bleiben zäh (24/60 ohne Sieger, 22 Züge verfallen je Partie, in 40 % der Züge muss erst die Rostra versetzt werden) – die beiden farblosen Stationes fehlen beim Zugriff. 3 Spieler (je 2 von 6) laufen am glattesten. Basen in der Mitte einer Seite gewinnen weiter häufiger (Plan). | 2 / 3 / 4 / 5 / 6 Spieler: ohne Sieger 0 / 0 / 36 / 3 / 24 von 60; Ø Züge je Spieler 66 / 39 / 87 / 42 / 51. |
| B9 | **Nachbarschaft der Ziele wirkt stärker als die Ziele selbst** (Simulation 01.12., je 100 Partien, alle Plätze mit gleichem Profil). Figuren gehören niemandem: Wer seine Basis nah an den Wegen der anderen hat, bekommt deren Figuren fast geschenkt. 5 Spieler, A mit Farbbasis unten (E12–H12, 4 Felder, je eine Farbe): Liegen B und E in der Mitte der Seiten, gewinnt A kaum (Ausgewogen 3/60). Liegen B und E in den unteren Ecken neben A, gewinnt A mit „3 von 4 reichen“ 80/100 (Offensiv) bzw. 38/100 (Ausgewogen). Mit „alle 4 Felder nötig“ 50 bzw. 17 – etwa gleichauf mit B und E. C und D oben, fern der anderen Ziele, gewinnen fast nie (≤ 5). 6 Spieler mit zwei Farbbasen (unten, oben) und 4 Feldern: Offensiv recht ausgeglichen (A–F: 29/11/7/25/15/12), Ausgewogen und Defensiv ≈ 80 % ohne Sieger. **Folge für CB:** Von den Erfolgen der anderen zu profitieren ist möglich und gewünscht – aber die Lage der Ziele zueinander entscheidet stark (BL-078). | Entschieden (Autor): Farbbasis braucht alle 4 Felder. 5 Spieler: B–E in den Ecken; 6 Spieler: B, C, E, F in den Ecken, A und D Farbbasen. |
| B10 | **Würfel bevorzugen, die man unter der Rostra wieder nehmen darf, lohnt sich** (Simulation 03.12., Bot-Gewichte „Zurück eigen/Gegner“, Idee Autor). Der genommene Würfel landet unter der Rostra und behält seine Farbe; der Bot bewertet, ob er bzw. der nächste Spieler ihn dort später nehmen darf. Variante gegen sonst gleiches Profil, reihum auf jedem Platz, je 100 Partien pro Platz. Stark bei **2 Spielern** (Offensiv gewinnt 4 von 5), deutlich bei **6 Spielern** mit Offensiv, mäßig bei 3 und 5, kaum bei 4 (vermutlich nur über Rostra-Symbol, E-131 und Notregel). Zu viel Gewicht (10/5) schadet bei Ausgewogen mit 3–5 Spielern: Die Strategie soll bei gleich guten Zügen entscheiden, nicht den Fortschritt verdrängen. **Folge für CB:** Dort sind Nehmen und Abwerfen in die Rostra getrennt (Würfel bleiben auf dem Geflecht) – der Effekt ist direkter steuerbar; P1 zeigt eher eine Untergrenze. Ein echter Entscheidungspunkt im Würfelkreislauf. | Anteil der Variante an Partien mit Sieger (fair in Klammern), Zurück 3/2 · 10/5: **Ausgewogen** 2 Sp. 67,5 · 65,0 % (50) · 3 Sp. 44,0 · 32,8 % (33,3) · 4 Sp. 27,1 · 21,2 % (25) · 5 Sp. 24,8 · 19,2 % (20) · 6 Sp. 16,1 · 20,6 % (16,7) – bei 4–6 Spielern 50–80 % ohne Sieger, daher unsicher. **Offensiv** 2 Sp. 78,0 · 79,0 % · 3 Sp. 39,0 · 40,3 % · 4 Sp. 28,3 · 28,8 % · 5 Sp. 25,3 · 22,8 % · 6 Sp. 22,6 · 26,8 % – fast alle Partien mit Sieger. |

Die Partien sind lang (Ø ≈ 300 Züge = 75 Runden bei 4 Spielern) – auch das ist ein Befund (Spiellänge, P8).

## Übergabe (02.12.)

Stand: Forum Aleae ist veröffentlicht (Layouts für 1–6 Spieler nach E-133, Farbbasen bei 5/6 Spielern, Größen-Regler). Am PC gut bedienbar, auf dem Handy zu klein – ein eigenes Handy-Layout (Plan und Forum untereinander) wäre nötig, ist aber nicht beauftragt. Letzte Testpartie: 5 Spieler, lief gut ([Protokoll](Protokolle/2026-12-02_5-Spieler.md); Statio 3, eine der Gelb-Stationes, war auffällig oft leer – beobachten).

**Nächster Schritt (Vorschlag):** Würfelkreislauf und Forum für Chronica Barbarici als Systemdatei in `Design/Systeme/` niederschreiben. Einfließen sollen:
- E-131 (kein Würfel → Rostra versetzen), E-132 (2 Spieler, je 2 Stationes), E-133 (Forum und Farbregel für 3, 5, 6 Spieler).
- Leere Seite: Varianten A/B aus P1 und die Ideen des Autors (BL-077).
- Befunde B1–B9, besonders B9 (Nachbarschaft der Ziele, Mitläufer-Effekt) → BL-078.
- B10: Würfel, die man unter der Rostra wieder nehmen darf (Strategie im Würfelkreislauf; in CB durch getrenntes Abwerfen wichtiger).
- Offen: BL-076 (farblose Stationes bei 6 Spielern).

## Offen

- Spielplan 12 × 12: Generator ist in der App; in Testpartien einen guten Seed und gute Anzahlen finden, dann Export für den Ausdruck (SVG).
- Später: Plan 21 × 21 mit 8 Figuren; danach Variante „Plan aus Kärtchen und Plättchen“ (Mindmap) als eigener Test.
