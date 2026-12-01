/// Zähler für die Testfragen T3 (Comitium), T4 (leere Stationes, Notregel) und T7 (V, X, leer).
library;

import 'model.dart';

class Statistik {
  Statistik([int stationes = 4]) : statioLeer = List.filled(stationes, 0);

  /// T3: Füllstand des Comitiums – Startwert und nach jedem Zug.
  final List<int> comitium = [];

  /// Beutel-Füllstand – Startwert und nach jedem Zug.
  final List<int> beutel = [];

  /// T4: Züge, die mit mindestens einer leeren (nicht gesperrten) Statio beginnen.
  int zuegeMitLeererStatio = 0;

  /// T4: wie oft jede Statio zu Zugbeginn leer war (ohne Rostra-Statio).
  final List<int> statioLeer;

  /// T4: Notregel ausgeführt.
  int notregel = 0;

  /// Notregel ohne Würfel (Beutel und Comitium leer) – Zug verfällt.
  int stillstand = 0;

  /// Hilfe zu T1: Zahl der nach Farbregel erreichbaren Würfel zu Zugbeginn.
  final List<int> erreichbar = [];

  /// T7: Seiten der Würfel, mit denen gezogen wurde bzw. die abgeworfen wurden.
  final Map<Seite, int> seiteZug = {for (final s in Seite.values) s: 0};
  final Map<Seite, int> seiteAbwurf = {for (final s in Seite.values) s: 0};

  int zuege = 0;
  int abwuerfe = 0;
  int ausComitium = 0;
  int putealVorZug = 0;
  int symbolPuteal = 0;
  int rostraVersetzt = 0;
  int zielwechselMitWirkung = 0;
  int zielwechselOhneWirkung = 0;
  int nachschub = 0;

  /// Variante: Rostra per Notregel weitergerückt.
  int notregelRostra = 0;

  /// Variante A: Folgezüge nach leerem Würfel – gewährt, gezogen, verfallen, ausgelassen.
  int folgeGewaehrt = 0;
  int folgeGezogen = 0;
  int folgeVerfallen = 0;
  int folgeAusgelassen = 0;

  /// Variante B: Züge mit leerem Würfel auf ein Nachbarfeld (davon auf Mauer/Fluss).
  int leerNachbar = 0;
  int leerMauerFluss = 0;

  int get zugzahl => zuege + abwuerfe + stillstand;

  static double mittel(List<int> l) => l.isEmpty ? 0 : l.reduce((a, b) => a + b) / l.length;
}
