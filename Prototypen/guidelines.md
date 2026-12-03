# Coding Guidelines

> Diese Datei soll Teil des Kontexts sein, den dein Agent beim Bearbeiten liest (eingebunden über `Prototypen/CLAUDE.md`).
>
> Geltungsbereich: Flutter-Prototypen zum Testen von Brettspielregeln und Spielmechanismen. Pfade wie `lib/logic/` beziehen sich auf `Prototypen/<Prototyp>/app/`.

## Bestehender Code

- Die Regeln gelten für neuen Code. Bestehender Code ist ausgenommen. Eine Änderung an bestehendem Code führt nicht zu einem Umbau: Es wird nur das geändert, was der Auftrag verlangt.

## Namensgebung und Sprache

- Bezeichner (Klassen, Methoden, Felder, Variablen, Dateinamen) sind deutsch und verwenden die Begriffe der Spielregel. Umlaute und ß werden umschrieben: ä→ae, ö→oe, ü→ue, ß→ss (z. B. `Wuerfel`, `gruen`, `zuegeMitLeererStatio`).
- Kommentare, Texte in der Oberfläche und Commit-Nachrichten sind deutsch, mit echten Umlauten.
- Code, der eine Spielregel, eine Spezifikation oder eine Entscheidung umsetzt, nennt im `///`-Kommentar die Quelle, damit man sieht, wo er herkommt. Wichtig ist, dass es überhaupt eine Quelle gibt; die Form ist frei, z. B. `(Spielregel P1, Abschnitt „Ein Zug“)`, `(R-Wuerfelturm-02)`, `(E-047)`, `(A5)` oder `(BL-076)`.

## Bevorzugte Muster

- Die Spiellogik liegt in `lib/logic/` und ist reines Dart. Jede neue öffentliche Funktion in `lib/logic/` bekommt mindestens einen Test unter `test/`.
- Widgets setzen keine Spielregeln um. Sie zeigen den Zustand an und fragen die Logik, was erlaubt ist. Ansichten sind `StatelessWidget`s, die Zustand und Callbacks als Parameter bekommen. Nur die Seite hält Zustand per `setState`.
- Offene Punkte der Spielregel ([?]) und Regelvarianten werden als Schalter in den Einstellungen umgesetzt. Der Standardwert ist die aktuell gültige Regel.
- Gleicher Seed, gleiche Partie: Plan, Spiel, Bots und Simulation laufen mit demselben Seed genau gleich ab. Dafür gibt es einen Test.

## Verbotene Konstrukte

- In `lib/logic/` gibt es keine Imports von `package:flutter/...`, kein `print()` und kein `Random()` ohne Seed. Zufall kommt nur aus einem `Random` mit Seed; der Seed kommt von außen.
- Keine zusätzlichen Pakete (auch kein State-Management wie Provider, Riverpod oder Bloc), ohne vorher zu fragen. `main.dart` enthält nur den App-Start. Jede neue Seite und jeder neue Dialog bekommt eine eigene Datei in `lib/ui/`.
- Kein Umbau, keine Umbenennung und keine „Verbesserung“ ohne Auftrag.

## Prüfen

- `dart format` nur auf neue Dateien. Bestehende Dateien nicht als Ganzes formatieren – der Formatierer stellt sonst alten Code um.
- `flutter test` ist grün.
- `flutter analyze` meldet für neuen und geänderten Code nichts. Im Pfad mit „ö“ stürzt es ab; deshalb über ein Laufwerk ohne Umlaute prüfen:
  `subst X: "<Pfad zu app>"`, dann in `X:\` `flutter analyze`, danach `subst X: /D`.
- `flutter build web` läuft durch.

## Doku nachziehen

- Ändert sich eine Regel oder ihre Umsetzung, werden die Spielregel des Prototyps und sein README (Annahmen, Befunde, Varianten) im selben Commit angepasst.
