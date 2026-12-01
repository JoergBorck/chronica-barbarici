/// Spielplan 12 × 12, Zuggeometrie und Plan-Generator.
library;

import 'dart:collection';
import 'dart:math';

import 'einstellungen.dart';
import 'model.dart';

/// Ergebnis der Geometrieprüfung für einen Zug von A nach B.
class Linie {
  const Linie(this.weite, this.diagonal, this.zwischen);
  final int weite;
  final bool diagonal;
  final List<Pos> zwischen;
}

class Plan {
  Plan(this.felder, {this.basen = 4});

  /// Anzahl der Basen = Anzahl der Stationes (4, 5 oder 6).
  final int basen;

  static const int n = 12;

  /// Basis des Sitzplatzes 0 (unten links); die anderen durch Drehung im Uhrzeigersinn.
  static const List<Pos> basis0 = [Pos(11, 0), Pos(10, 0), Pos(11, 1)];

  /// Startfelder im Viertel von Sitzplatz 0: das erste für 4 Figuren, beide für 8.
  static const List<Pos> start0 = [Pos(6, 5), Pos(6, 4)];

  final List<List<Feld>> felder;

  Feld at(Pos p) => felder[p.r][p.c];
  static bool inside(Pos p) => p.r >= 0 && p.r < n && p.c >= 0 && p.c < n;

  /// Dreht eine Position k-mal um 90° im Uhrzeigersinn.
  static Pos dreh(Pos p, int k) {
    var q = p;
    for (var i = 0; i < k % 4; i++) {
      q = Pos(q.c, n - 1 - q.r);
    }
    return q;
  }

  static List<Pos> basisFelder(int b) => [for (final p in basis0) dreh(p, b)];

  static const List<Pos> _obenMitte = [Pos(0, 5), Pos(0, 6), Pos(1, 5)];
  static const List<Pos> _untenMitte = [Pos(11, 6), Pos(11, 5), Pos(10, 6)];

  /// Basen im Uhrzeigersinn ab unten links. 4: Ecken; 5: dazu Mitte oben; 6: dazu Mitte unten.
  static List<Pos> basisFelderFuer(int n, int b) {
    final ecken = [for (var k = 0; k < 4; k++) basisFelder(k)];
    final reihe = switch (n) {
      5 => [ecken[0], ecken[1], _obenMitte, ecken[2], ecken[3]],
      6 => [ecken[0], ecken[1], _obenMitte, ecken[2], ecken[3], _untenMitte],
      _ => ecken,
    };
    return reihe[b];
  }

  List<Pos> basisFelderVon(int b) => basisFelderFuer(basen, b);

  static List<Pos> startFelder(int anzahlFiguren) => [
        for (final s in start0.take(anzahlFiguren ~/ 4))
          for (var k = 0; k < 4; k++) dreh(s, k),
      ];

  Iterable<Pos> get allePositionen sync* {
    for (var r = 0; r < n; r++) {
      for (var c = 0; c < n; c++) {
        yield Pos(r, c);
      }
    }
  }

  /// Liegt [ziel] auf einer geraden oder diagonalen Linie von [von]? Dann Weite und Zwischenfelder.
  static Linie? linie(Pos von, Pos ziel) {
    final dr = ziel.r - von.r, dc = ziel.c - von.c;
    if (dr == 0 && dc == 0) return null;
    final bool diagonal;
    final int weite;
    if (dr == 0 || dc == 0) {
      diagonal = false;
      weite = max(dr.abs(), dc.abs());
    } else if (dr.abs() == dc.abs()) {
      diagonal = true;
      weite = dr.abs();
    } else {
      return null;
    }
    final schritt = Pos(dr.sign, dc.sign);
    return Linie(weite, diagonal, [for (var k = 1; k < weite; k++) von + schritt * k]);
  }

  /// Alle geometrischen Ziele (ohne Farben und Figuren), nur Mauern blockieren.
  Iterable<Pos> geometrischeZiele(Pos von) sync* {
    const richtungenGerade = [Pos(-1, 0), Pos(1, 0), Pos(0, -1), Pos(0, 1)];
    const richtungenDiag = [Pos(-1, -1), Pos(-1, 1), Pos(1, -1), Pos(1, 1)];
    for (final (richtungen, maxW) in [(richtungenGerade, 3), (richtungenDiag, 2)]) {
      for (final d in richtungen) {
        for (var k = 1; k <= maxW; k++) {
          final p = von + d * k;
          if (!inside(p) || at(p).art == FeldArt.mauer) break;
          if (at(p).betretbar) yield p;
        }
      }
    }
  }

  /// Sind alle Basis- und Symbolfelder von den Startfeldern aus erreichbar?
  bool allesErreichbar(int anzahlFiguren) {
    final gesehen = <Pos>{...startFelder(anzahlFiguren)};
    final queue = Queue<Pos>.of(gesehen);
    while (queue.isNotEmpty) {
      final p = queue.removeFirst();
      for (final q in geometrischeZiele(p)) {
        if (gesehen.add(q)) queue.add(q);
      }
    }
    for (final p in allePositionen) {
      final f = at(p);
      if ((f.basis != null || f.symbol != null) && !gesehen.contains(p)) return false;
    }
    return true;
  }
}

/// Erzeugt einen zufälligen Plan über die ganze Karte. Gleicher Seed → gleicher Plan.
class PlanGenerator {
  static Plan erzeuge(GeneratorParameter g, int anzahlFiguren, {int basen = 4}) {
    final rng = Random(g.seed);
    for (var versuch = 0; versuch < 200; versuch++) {
      final plan = _versuch(g, anzahlFiguren, rng, basen);
      if (plan.allesErreichbar(anzahlFiguren)) return plan;
    }
    throw StateError('Kein Plan mit erreichbaren Basen gefunden – Parameter prüfen.');
  }

  /// Länge eines Flussstücks.
  static const int flussLaenge = 4;

  static Plan _versuch(GeneratorParameter g, int anzahlFiguren, Random rng, int basen) {
    final felder = List.generate(Plan.n, (_) => List<Feld?>.filled(Plan.n, null));
    for (var b = 0; b < basen; b++) {
      for (final p in Plan.basisFelderFuer(basen, b)) {
        felder[p.r][p.c] = Feld(basis: b);
      }
    }
    for (final p in Plan.startFelder(anzahlFiguren)) {
      felder[p.r][p.c] = Feld(start: true, farben: Farbe.values.toSet());
    }
    final frei = <Pos>[
      for (var r = 0; r < Plan.n; r++)
        for (var c = 0; c < Plan.n; c++)
          if (felder[r][c] == null) Pos(r, c),
    ]..shuffle(rng);

    void setze(Pos p, Feld f) => felder[p.r][p.c] = f;

    // Fluss in zusammenhängenden Stücken.
    var flussRest = g.fluss;
    while (flussRest > 0 && frei.isNotEmpty) {
      var kopf = frei.removeLast();
      setze(kopf, Feld(art: FeldArt.fluss));
      flussRest--;
      for (var i = 1; i < flussLaenge && flussRest > 0; i++) {
        final nachbarn = [Pos(-1, 0), Pos(1, 0), Pos(0, -1), Pos(0, 1)]
            .map((d) => kopf + d)
            .where(frei.contains)
            .toList();
        if (nachbarn.isEmpty) break;
        kopf = nachbarn[rng.nextInt(nachbarn.length)];
        frei.remove(kopf);
        setze(kopf, Feld(art: FeldArt.fluss));
        flussRest--;
      }
    }

    Pos nimm() => frei.removeLast();
    for (var i = 0; i < g.mauer && frei.isNotEmpty; i++) {
      setze(nimm(), Feld(art: FeldArt.mauer));
    }
    final betretbar = <Pos>[];
    for (var i = 0; i < g.violett && frei.isNotEmpty; i++) {
      final p = nimm();
      setze(p, Feld(art: FeldArt.violett));
      betretbar.add(p);
    }
    for (var i = 0; i < g.mehrfarbig && frei.isNotEmpty; i++) {
      final p = nimm();
      final farben = [...Farbe.values]..shuffle(rng);
      setze(p, Feld(farben: farben.take(2).toSet()));
      betretbar.add(p);
    }
    // Einfarbige Felder gleichmäßig auf die vier Farben verteilen.
    final farbfolge = <Farbe>[];
    while (frei.isNotEmpty) {
      if (farbfolge.isEmpty) farbfolge.addAll([...Farbe.values]..shuffle(rng));
      final p = nimm();
      setze(p, Feld(farben: {farbfolge.removeLast()}));
      betretbar.add(p);
    }

    betretbar.shuffle(rng);
    for (final (sym, anzahl) in [
      (Symbol.rostra, g.symRostra),
      (Symbol.comitium, g.symComitium),
      (Symbol.puteal, g.symPuteal),
    ]) {
      for (var i = 0; i < anzahl && betretbar.isNotEmpty; i++) {
        final p = betretbar.removeLast();
        felder[p.r][p.c]!.symbol = sym;
      }
    }

    return Plan([for (final zeile in felder) [for (final f in zeile) f!]], basen: basen);
  }
}
