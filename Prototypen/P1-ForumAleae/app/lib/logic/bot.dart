/// Einfache Computer-Spieler: bewerten jede erlaubte Handlung und wählen die beste.
/// Keine Vorausschau, kein Minimax.
library;

import 'dart:collection';
import 'dart:math';

import 'model.dart';
import 'plan.dart';
import 'spiel.dart';

/// Gewichte der Bewertung. Offensiv/defensiv entsteht aus der Mischung.
class BotProfil {
  BotProfil({
    required this.name,
    this.basis = 100,
    this.naehe = 10,
    this.gegnerFern = 0,
    this.wuerfelEigen = 1,
    this.wuerfelGegner = 0,
    this.zurueckEigen = 0,
    this.zurueckGegner = 0,
    this.zufall = 1,
  });

  String name;

  /// Figur kommt in die eigene Basis (Verlassen zählt negativ).
  double basis;

  /// je Zug, den die Figur der eigenen Basis näher kommt.
  double naehe;

  /// je Zug, den die Figur von der nächsten fremden (besetzten) Basis wegkommt.
  double gegnerFern;

  /// je Würfel, den ich danach nach Farbregel erreichen kann.
  double wuerfelEigen;

  /// je Würfel, den der nächste Spieler danach erreichen kann (abgezogen).
  double wuerfelGegner;

  /// Bonus, wenn ich den genommenen Würfel später wieder nehmen dürfte: Er landet unter der
  /// Rostra, behält seine Farbe und wird frei, sobald die Rostra weiterzieht (Idee Autor 03.12.).
  double zurueckEigen;

  /// Abzug, wenn der nächste Spieler den genommenen Würfel später nehmen dürfte.
  double zurueckGegner;

  /// Zufallsanteil gegen immer gleiche Entscheidungen.
  double zufall;

  BotProfil kopie() => BotProfil(
        name: name,
        basis: basis,
        naehe: naehe,
        gegnerFern: gegnerFern,
        wuerfelEigen: wuerfelEigen,
        wuerfelGegner: wuerfelGegner,
        zurueckEigen: zurueckEigen,
        zurueckGegner: zurueckGegner,
        zufall: zufall,
      );

  static List<BotProfil> vorgaben() => [
        BotProfil(name: 'Offensiv', naehe: 10, gegnerFern: 0, wuerfelEigen: 1, wuerfelGegner: 0),
        BotProfil(name: 'Defensiv', naehe: 3, gegnerFern: 8, wuerfelEigen: 0.5, wuerfelGegner: 2),
        BotProfil(name: 'Ausgewogen', naehe: 6, gegnerFern: 4, wuerfelEigen: 1, wuerfelGegner: 1),
      ];

  String beschreibung() => '$name (Basis $basis, Nähe $naehe, Gegner fern $gegnerFern, '
      'Würfel eigen $wuerfelEigen, Würfel Gegner $wuerfelGegner, '
      'Zurück eigen $zurueckEigen, Zurück Gegner $zurueckGegner, Zufall $zufall)';
}

/// Eine bewertete Handlung.
sealed class Handlung {}

class HZug extends Handlung {
  HZug(this.zug);
  final Zug zug;
}

class HAbwurf extends Handlung {
  HAbwurf(this.quelle, this.wuerfelId);
  final Quelle quelle;
  final int wuerfelId;
}

class Bot {
  static const int _maxAbstand = 8;
  static final Expando<List<Map<Pos, int>>> _abstaende = Expando();

  /// Abstand (in Zügen, ohne Farben) jedes Feldes zu jeder Basis.
  static List<Map<Pos, int>> abstaende(Plan plan) => _abstaende[plan] ??= [
        for (var b = 0; b < plan.basen; b++) _bfs(plan, plan.basisFelderVon(b)),
      ];

  static Map<Pos, int> _bfs(Plan plan, List<Pos> ziele) {
    final d = <Pos, int>{for (final p in ziele) p: 0};
    final q = Queue<Pos>.of(ziele);
    while (q.isNotEmpty) {
      final p = q.removeFirst();
      for (final n in plan.geometrischeZiele(p)) {
        if (!d.containsKey(n)) {
          d[n] = d[p]! + 1;
          q.add(n);
        }
      }
    }
    return d;
  }

  /// Führt den Zug des Spielers am Zug aus. Gibt eine kurze Beschreibung zurück.
  static void spiele(Spiel s, BotProfil p, Random rng) {
    if (s.beendet) return;
    final ich = s.amZug;
    if (s.rostraVersetzenMoeglich) {
      final naechster = _naechsterGegner(s, ich);
      var bester = -1;
      var besterWert = double.negativeInfinity;
      for (var r = 0; r < s.stationes; r++) {
        if (r == s.rostra) continue;
        final w = p.wuerfelEigen * s.erreichbarAnzahl(ich, rostraBei: r) -
            (naechster == null ? 0 : p.wuerfelGegner * s.erreichbarAnzahl(naechster, rostraBei: r)) +
            100 * (s.erreichbarAnzahl(ich, rostraBei: r) > 0 ? 1 : 0) +
            rng.nextDouble() * p.zufall;
        if (w > besterWert) {
          besterWert = w;
          bester = r;
        }
      }
      s.rostraVersetzen(bester);
    }
    while (s.notregelNoetig) {
      final zugNr = s.zugNr;
      s.notregel();
      if (s.beendet || s.amZug != ich || s.zugNr != zugNr) return;
    }
    final h = waehle(s, p, rng);
    switch (h) {
      case HZug(:final zug):
        s.ziehen(zug);
      case HAbwurf(:final quelle, :final wuerfelId):
        s.abwerfen(quelle, wuerfelId);
      case null:
        break;
    }
    // Variante A: Folgezüge mit derselben Figur.
    while (!s.beendet && s.folgezuege > 0 && s.amZug == ich) {
      final f = waehle(s, p, rng);
      if (f is HZug) {
        s.ziehen(f.zug);
      } else {
        s.folgeAuslassen();
      }
    }
  }

  /// Nächster Sitzplatz im Uhrzeigersinn, der einem Gegner gehört.
  static int? _naechsterGegner(Spiel s, int ich) {
    var x = ich;
    for (var i = 0; i < s.stationes; i++) {
      x = s.naechster(x);
      if (s.gegner(ich, x)) return x;
    }
    return null;
  }

  static Handlung? waehle(Spiel s, BotProfil p, Random rng) {
    final ich = s.amZug;
    final abst = abstaende(s.plan);
    final gegner = [
      for (var b = 0; b < s.stationes; b++)
        if (s.gegner(ich, b)) b,
    ];
    final eigene = [
      for (var b = 0; b < s.stationes; b++)
        if (s.eigeneBasis(b)) b,
    ];
    final naechster = _naechsterGegner(s, ich);

    int distB(int b, Pos pos) => min(abst[b][pos] ?? _maxAbstand, _maxAbstand);
    int dist(int _, Pos pos) => eigene.map((b) => distB(b, pos)).reduce(min);
    int bedrohung(Pos pos) =>
        gegner.isEmpty ? _maxAbstand : gegner.map((g) => distB(g, pos)).reduce(min);

    double zurueck(int? sitz, Farbe farbe, int rostraBei) =>
        sitz != null && s.darfVonStatio(sitz, farbe, rostraBei) ? 1 : 0;

    /// Der genommene Würfel landet auf der Statio unter der Rostra ([rostraBei]).
    double wuerfelWert(Wuerfel w, int rostraBei) =>
        p.wuerfelEigen * s.erreichbarAnzahl(ich, ohneId: w.id, rostraBei: rostraBei) -
        (naechster == null
            ? 0
            : p.wuerfelGegner *
                s.erreichbarAnzahl(naechster, ohneId: w.id, rostraBei: rostraBei)) +
        p.zurueckEigen * zurueck(ich, w.farbe, rostraBei) -
        p.zurueckGegner * zurueck(naechster, w.farbe, rostraBei);

    Handlung? beste;
    var besterWert = double.negativeInfinity;
    void pruefe(Handlung h, double wert) {
      final w = wert + rng.nextDouble() * p.zufall;
      if (w > besterWert) {
        besterWert = w;
        beste = h;
      }
    }

    for (var f = 0; f < s.figuren.length; f++) {
      final von = s.figuren[f];
      final vonB = s.basisVon(von);
      final vonEigen = vonB != null && s.eigeneBasis(vonB);
      for (final MapEntry(key: ziel, value: opts) in s.zieleMitOptionen(f).entries) {
        final zielB = s.basisVon(ziel);
        final zielEigen = zielB != null && s.eigeneBasis(zielB);
        var figurWert = p.naehe * (dist(ich, von) - dist(ich, ziel)) +
            p.gegnerFern * (bedrohung(ziel) - bedrohung(von));
        if (zielEigen && !vonEigen) figurWert += p.basis;
        if (vonEigen && !zielEigen) figurWert -= p.basis;

        final gesehen = <(Quelle, Farbe, Seite)>{};
        for (final o in opts) {
          if (!gesehen.add((o.quelle, o.wuerfel.farbe, o.wuerfel.seite))) continue;
          // Variante A: leerer Würfel bringt 2 Folgezüge – grob als zwei Schritte Fortschritt.
          final folgeWert =
              s.schalter.leerFolgezuege && o.wuerfel.seite == Seite.leer ? 2 * p.naehe : 0.0;
          if (s.loestRostraAus(ziel)) {
            for (var r = 0; r < s.stationes; r++) {
              pruefe(HZug(Zug(f, ziel, o.quelle, o.wuerfel.id, rostraZiel: r)),
                  figurWert + folgeWert + wuerfelWert(o.wuerfel, r));
            }
          } else {
            pruefe(HZug(Zug(f, ziel, o.quelle, o.wuerfel.id)),
                figurWert + folgeWert + wuerfelWert(o.wuerfel, s.rostra));
          }
        }
      }
    }
    for (final o in s.abwurfOptionen()) {
      pruefe(HAbwurf(o.quelle, o.wuerfel.id), wuerfelWert(o.wuerfel, s.rostra));
    }
    return beste;
  }
}
