import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:p1_wuerfelkreis/logic/bot.dart';
import 'package:p1_wuerfelkreis/logic/einstellungen.dart';
import 'package:p1_wuerfelkreis/logic/simulation.dart';
import 'package:p1_wuerfelkreis/logic/model.dart';
import 'package:p1_wuerfelkreis/logic/plan.dart';
import 'package:p1_wuerfelkreis/logic/protokoll.dart';
import 'package:p1_wuerfelkreis/logic/spiel.dart';

Plan leererPlan() {
  final felder = List.generate(
      Plan.n, (_) => List.generate(Plan.n, (_) => Feld(farben: Farbe.values.toSet())));
  for (var b = 0; b < 4; b++) {
    for (final p in Plan.basisFelder(b)) {
      felder[p.r][p.c] = Feld(basis: b);
    }
  }
  return Plan(felder);
}

void main() {
  group('Plan', () {
    test('Drehung: Basis 0 unten links, dann im Uhrzeigersinn', () {
      expect(Plan.basisFelder(1), contains(const Pos(0, 0)));
      expect(Plan.basisFelder(2), contains(const Pos(0, 11)));
      expect(Plan.basisFelder(3), contains(const Pos(11, 11)));
      expect(Plan.startFelder(4).toSet(),
          {const Pos(5, 5), const Pos(5, 6), const Pos(6, 5), const Pos(6, 6)});
      expect(Plan.startFelder(8).length, 8);
    });

    test('Generator: gleicher Seed, gleicher Plan; erreichbar; ganze Karte zufällig', () {
      const g = GeneratorParameter(seed: 42);
      final a = PlanGenerator.erzeuge(g, 4), b = PlanGenerator.erzeuge(g, 4);
      for (final p in a.allePositionen) {
        expect(a.at(p).art, b.at(p).art);
        expect(a.at(p).farben, b.at(p).farben);
      }
      expect(a.allesErreichbar(4), isTrue);
      final anzahl = a.allePositionen.where((p) => a.at(p).symbol == Symbol.comitium).length;
      expect(anzahl, 8);
      expect(a.allePositionen.where((p) => a.at(p).art == FeldArt.fluss).length, 12);
      // Nicht drehsymmetrisch: irgendein Feld unterscheidet sich von seinem gedrehten Gegenstück.
      expect(
          a.allePositionen.any((p) =>
              a.at(p).art != a.at(Plan.dreh(p, 1)).art ||
              a.at(p).farben.length != a.at(Plan.dreh(p, 1)).farben.length ||
              !a.at(p).farben.containsAll(a.at(Plan.dreh(p, 1)).farben)),
          isTrue);
    });

    test('Linie', () {
      expect(Plan.linie(const Pos(5, 5), const Pos(5, 8))!.weite, 3);
      expect(Plan.linie(const Pos(5, 5), const Pos(7, 7))!.diagonal, isTrue);
      expect(Plan.linie(const Pos(5, 5), const Pos(6, 7)), isNull);
    });
  });

  group('Farbregel', () {
    test('Weiß vor dir, Rot links, Gelb gegenüber, Grün rechts', () {
      expect(Spiel.statioFuer(Farbe.weiss, 0), 0);
      expect(Spiel.statioFuer(Farbe.rot, 0), 1);
      expect(Spiel.statioFuer(Farbe.gelb, 0), 2);
      expect(Spiel.statioFuer(Farbe.gruen, 0), 3);
      expect(Spiel.statioFuer(Farbe.gruen, 1), 0);
    });

    test('3, 5, 6 Spieler (Autor 02.12.)', () {
      Set<Farbe> von(int sitz, int statio, int n) =>
          {for (final f in Farbe.values) if (Spiel.darfNehmen(f, sitz, statio, n)) f};
      // 5: Gelb von beiden oberen Stationes.
      expect(von(0, 2, 5), {Farbe.gelb});
      expect(von(0, 3, 5), {Farbe.gelb});
      expect(von(0, 1, 5), {Farbe.rot});
      expect(von(0, 4, 5), {Farbe.gruen});
      // 6: Weiß, Rot links, Gelb gegenüber, Grün rechts; die schrägen farblos.
      expect(von(0, 3, 6), {Farbe.gelb});
      expect(von(0, 2, 6), isEmpty);
      expect(von(0, 4, 6), isEmpty);
    });

    test('3 Spieler: A unten sieht Rot–Weiß, Weiß–Grün, Rot links, Grün rechts, Gelb oben', () {
      final plan = PlanGenerator.erzeuge(const GeneratorParameter(), 4, anordnung: Anordnung.dreiSechs);
      final s = Spiel(plan: plan, besitzer: Anordnung.dreiSechs.besitzer);
      expect(s.farbenVon(1).toSet(), {Farbe.rot, Farbe.weiss}); // unten links
      expect(s.farbenVon(0).toSet(), {Farbe.weiss, Farbe.gruen}); // unten rechts
      expect(s.farbenVon(2).toSet(), {Farbe.rot}); // links
      expect(s.farbenVon(5).toSet(), {Farbe.gruen}); // rechts
      expect(s.farbenVon(3).toSet(), {Farbe.gelb}); // oben links
      expect(s.farbenVon(4).toSet(), {Farbe.gelb}); // oben rechts
      expect(s.naechster(0), 2);
      expect(plan.basen, 6);
    });
  });

  group('Spiel', () {
    test('Aufbau', () {
      final s = Spiel(plan: leererPlan());
      expect(s.statio[0], isEmpty);
      expect(s.statio[1].length, 3);
      expect(s.comitium.length, 6);
      expect(s.beutel.length, 40 - 9 - 6);
      expect(s.figuren.length, 4);
    });

    test('Bewegung: gerade, diagonal, Mauer, Fluss, Violett kürzer', () {
      final plan = leererPlan();
      plan.felder[6][3] = Feld(art: FeldArt.mauer);
      plan.felder[4][5] = Feld(art: FeldArt.fluss);
      plan.felder[3][5] = Feld(art: FeldArt.violett);
      final s = Spiel(plan: plan);
      final f = s.figuren.indexOf(const Pos(6, 5));
      expect(s.bewegungPasst(f, const Pos(9, 5), Seite.iii), isTrue);
      expect(s.bewegungPasst(f, const Pos(8, 5), Seite.iii), isFalse);
      expect(s.bewegungPasst(f, const Pos(6, 2), Seite.iii), isFalse, reason: 'Mauer');
      expect(s.bewegungPasst(f, const Pos(8, 7), Seite.x), isTrue);
      expect(s.bewegungPasst(f, const Pos(7, 6), Seite.v), isTrue);
      expect(s.bewegungPasst(f, const Pos(6, 5), Seite.leer), isTrue);
      // Figur auf (5,5) wird übersprungen, Fluss (4,5) überquert, Violett (3,5) mit III.
      expect(s.bewegungPasst(f, const Pos(3, 5), Seite.iii), isTrue);
      expect(s.bewegungPasst(f, const Pos(4, 5), Seite.ii), isFalse, reason: 'Fluss');
    });

    test('Optionen nur nach Farbregel und Feldfarbe', () {
      final plan = leererPlan();
      plan.felder[9][5] = Feld(farben: {Farbe.rot});
      final s = Spiel(plan: plan);
      s.statio[1]
        ..clear()
        ..add(Wuerfel(100, Farbe.rot, Seite.iii))
        ..add(Wuerfel(101, Farbe.weiss, Seite.iii));
      final f = s.figuren.indexOf(const Pos(6, 5));
      final o = s.optionen(f, const Pos(9, 5));
      expect(o.map((e) => e.wuerfel.id), contains(100));
      expect(o.map((e) => e.wuerfel.id), isNot(contains(101)));
    });

    test('Rostra-Symbol versetzt Rostra, Würfel landet auf neuer Statio', () {
      final plan = leererPlan();
      plan.felder[9][5].symbol = Symbol.rostra;
      final s = Spiel(plan: plan);
      s.statio[1]
        ..clear()
        ..add(Wuerfel(100, Farbe.rot, Seite.iii));
      final f = s.figuren.indexOf(const Pos(6, 5));
      s.ziehen(Zug(f, const Pos(9, 5), const AusStatio(1), 100, rostraZiel: 2));
      expect(s.rostra, 2);
      expect(s.statio[2].any((w) => w.id == 100), isTrue);
      expect(s.amZug, 1);
      expect(s.statistik.seiteZug[Seite.iii], 1);
    });

    test('Fremde Basis: nicht betreten, Figuren darin nur für den Besitzer', () {
      final s = Spiel(plan: leererPlan(), schalter: const Schalter(basisVerlassen: true));
      // Solo-Marker auf 0: Basis 1 (Index 1, oben links) ist fremd.
      s.figuren[0] = const Pos(0, 3);
      expect(s.bewegungPasst(0, const Pos(0, 1), Seite.ii), isFalse);
      s.figuren[0] = const Pos(9, 0);
      expect(s.bewegungPasst(0, const Pos(10, 0), Seite.i), isTrue, reason: 'eigene Basis');
      s.figuren[0] = const Pos(1, 0); // in Basis 2 (Index 1)
      expect(s.bewegungPasst(0, const Pos(2, 0), Seite.i), isFalse);
      s.amZug = 1;
      expect(s.bewegungPasst(0, const Pos(2, 0), Seite.i), isTrue);
    });

    test('Nachschub: Figur erreicht Basis → bis zu 2 neue Figuren', () {
      final s = Spiel(plan: leererPlan());
      final f = s.figuren.indexOf(const Pos(6, 5));
      s.figuren[f] = const Pos(8, 0);
      s.statio[3]
        ..clear()
        ..add(Wuerfel(100, Farbe.gruen, Seite.ii));
      s.ziehen(Zug(f, const Pos(10, 0), const AusStatio(3), 100));
      expect(s.figuren.length, 5, reason: 'nur ein Startfeld frei');
      expect(s.figuren.last, const Pos(6, 5));
      expect(s.statistik.nachschub, 1);
    });

    test('Zufallspartie läuft durch und liefert ein Protokoll', () {
      final plan = PlanGenerator.erzeuge(const GeneratorParameter(seed: 7), 4);
      final s = Spiel(plan: plan, spielSeed: 3);
      for (var i = 0; i < 300 && !s.beendet; i++) {
        if (s.rostraVersetzenMoeglich) s.rostraVersetzen((s.rostra + 1) % 4);
        if (s.notregelNoetig) s.notregel();
        if (s.beendet) break;
        var gezogen = false;
        for (var f = 0; f < s.figuren.length && !gezogen; f++) {
          for (final z in s.zielfelder(f)) {
            final o = s.optionen(f, z).first;
            s.ziehen(Zug(f, z, o.quelle, o.wuerfel.id,
                rostraZiel: s.loestRostraAus(z) ? 0 : null));
            gezogen = true;
            break;
          }
        }
        if (!gezogen) {
          final a = s.abwurfOptionen();
          if (a.isEmpty) break;
          s.abwerfen(a.first.quelle, a.first.wuerfel.id);
        }
      }
      expect(s.statistik.zugzahl, greaterThan(0));
      // Würfel gehen nicht verloren.
      final summe = s.beutel.length +
          s.comitium.length +
          s.statio.fold<int>(0, (a, l) => a + l.length);
      expect(summe, 40);
      expect(protokoll(s, const GeneratorParameter(seed: 7)), contains('| T3 |'));
    });
  });

  group('Bots', () {
    test('Bot-Simulation mit 4 Profilen endet und liefert Bericht', () async {
      final profile = BotProfil.vorgaben();
      final plaetze = [profile[0], profile[1], profile[2], profile[0]];
      final erg = await simuliere(
        plaetze: plaetze,
        gen: const GeneratorParameter(seed: 3),
        schalter: const Schalter(),
        partien: 20,
      );
      expect(erg.partien, 20);
      final bericht = erg.bericht(Aufstellung.alle[2], plaetze, const GeneratorParameter(seed: 3), const Schalter(),
          planWechseln: true, maxZuege: 400);
      // ignore: avoid_print
      print(bericht);
      expect(erg.siege.reduce((a, b) => a + b) + erg.unentschieden, 20);
    });

    test('2 Spieler mit je 2 Stationes: eigene Basen 1+2 bzw. 3+4', () {
      final s = Spiel(plan: leererPlan(), besitzer: const [0, 0, 2, 2]);
      expect(s.eigeneBasis(0), isTrue);
      expect(s.eigeneBasis(1), isTrue);
      expect(s.eigeneBasis(2), isFalse);
      expect(s.gegner(0, 2), isTrue);
      expect(s.gegner(0, 1), isFalse);
      // Zugriff von beiden Plätzen gleichzeitig (Rostra steht auf Statio 1 = Index 0).
      expect(s.farbenVon(1).toSet(), {Farbe.weiss, Farbe.rot});
      expect(s.farbenVon(2).toSet(), {Farbe.rot, Farbe.gelb});
      expect(s.farbenVon(3).toSet(), {Farbe.gelb, Farbe.gruen});
      expect(s.farbenVon(0).toSet(), {Farbe.gruen, Farbe.weiss});
      // Zugfolge A, B, A, B.
      expect(s.naechster(0), 2);
      expect(s.naechster(2), 0);
    });

    test('E-131: kein Würfel nehmbar → Rostra beliebig versetzen', () {
      final s = Spiel(plan: leererPlan(), plaetze: const [true, true, true, true]);
      for (final l in s.statio) {
        l.clear();
      }
      expect(s.rostraVersetzenMoeglich, isTrue);
      expect(() => s.notregel(), throwsStateError);
      s.rostraVersetzen(2);
      expect(s.rostra, 2);
      expect(s.rostraVersetzenMoeglich, isFalse);
      s.notregel();
      expect(s.statistik.notregel, 1);
    });

    test('Zurück eigen/Gegner: Comitium-Würfel, den man unter der Rostra wieder nehmen darf', () {
      Spiel aufbau(List<Wuerfel> comitium) {
        final plan = leererPlan();
        plan.felder[7][5] = Feld(farben: Farbe.values.toSet(), symbol: Symbol.comitium);
        final s = Spiel(plan: plan, plaetze: const [true, true, true, true]);
        for (final l in s.statio) {
          l.clear();
        }
        s.comitium
          ..clear()
          ..addAll(comitium);
        return s;
      }

      int gewaehlt(Spiel s, BotProfil p) => (Bot.waehle(s, p, Random(1)) as HZug).zug.wuerfelId;
      BotProfil profil({double eigen = 0, double gegner = 0}) => BotProfil(
          name: 'T',
          naehe: 0,
          wuerfelEigen: 0,
          zurueckEigen: eigen,
          zurueckGegner: gegner,
          zufall: 0);

      // Rostra auf Statio 0 (vor Spieler 0): dort darf er später Weiß nehmen.
      var s = aufbau([Wuerfel(1, Farbe.rot, Seite.i), Wuerfel(2, Farbe.weiss, Seite.i)]);
      expect(s.rostra, 0);
      expect(s.darfVonStatio(0, Farbe.weiss, 0), isTrue);
      expect(gewaehlt(s, profil()), 1);
      expect(gewaehlt(s, profil(eigen: 5)), 2);

      // Der nächste Spieler (1) darf von Statio 0 Grün nehmen (rechts von ihm).
      s = aufbau([Wuerfel(1, Farbe.gruen, Seite.i), Wuerfel(2, Farbe.rot, Seite.i)]);
      expect(s.naechster(0), 1);
      expect(gewaehlt(s, profil()), 1);
      expect(gewaehlt(s, profil(gegner: 5)), 2);
    });

    test('Leer B: Nachbarfeld, auch Mauer und Fluss, Farbe egal', () {
      final plan = leererPlan();
      plan.felder[7][5] = Feld(art: FeldArt.mauer);
      plan.felder[7][4] = Feld(art: FeldArt.fluss);
      final s = Spiel(plan: plan, schalter: const Schalter(leerNachbarfeld: true));
      final f = s.figuren.indexOf(const Pos(6, 5));
      s.statio[1]
        ..clear()
        ..add(Wuerfel(100, Farbe.rot, Seite.leer));
      final ziele = s.zielfelder(f);
      expect(ziele, containsAll([const Pos(7, 5), const Pos(7, 4), const Pos(6, 5)]));
      expect(ziele, isNot(contains(const Pos(8, 5))));
      s.ziehen(Zug(f, const Pos(7, 5), const AusStatio(1), 100));
      expect(s.figuren[f], const Pos(7, 5));
      expect(s.statistik.leerMauerFluss, 1);
    });

    test('Leer A: 2 Folgezüge mit derselben Figur, ohne Würfel verfallen sie', () {
      final s = Spiel(plan: leererPlan(), schalter: const Schalter(leerFolgezuege: true));
      for (final l in s.statio) {
        l.clear();
      }
      s.comitium.clear();
      final f = s.figuren.indexOf(const Pos(6, 5));
      s.statio[1]
        ..add(Wuerfel(100, Farbe.rot, Seite.leer))
        ..add(Wuerfel(101, Farbe.rot, Seite.i));
      s.ziehen(Zug(f, const Pos(6, 5), const AusStatio(1), 100));
      expect(s.amZug, 0, reason: 'noch derselbe Zug');
      expect(s.folgezuege, 2);
      expect(s.zielfelder(f == 0 ? 1 : 0), isEmpty, reason: 'nur dieselbe Figur');
      s.ziehen(Zug(f, const Pos(7, 5), const AusStatio(1), 101));
      // Zweiter Folgezug: kein Würfel mehr erreichbar → verfällt, Zug endet.
      expect(s.folgezuege, 0);
      expect(s.statistik.folgeVerfallen, 1);
      expect(s.amZug, 1);
    });

    test('Solo mit Nachschub: Ziel = alle Basen voll, keine Zielmarker', () {
      final s = Spiel(plan: leererPlan());
      expect(s.mitZielmarkern, isFalse);
      expect(s.zielmarker.every((m) => m.isEmpty), isTrue);
    });
  });

  test('Farbbasen bei 5/6 Spielern: 4 Plätze, je Feld eine Farbe', () {
    final s = Spiel(
        plan: PlanGenerator.erzeuge(const GeneratorParameter(), 4, anordnung: Anordnung.sechs),
        besitzer: Anordnung.sechs.besitzer);
    expect(s.plan.basisFelderVon(0), [for (var c = 4; c < 8; c++) Pos(11, c)]);
    expect(s.plan.basisFelderVon(3), [for (var c = 4; c < 8; c++) Pos(0, c)]);
    expect(s.basisGroesseVon(0), 4);
    expect(s.basisGroesseVon(1), 3);
    expect(s.farbePasst(const Pos(11, 4), Farbe.rot), isTrue);
    expect(s.farbePasst(const Pos(11, 4), Farbe.gruen), isFalse);
    expect(s.farbePasst(const Pos(0, 4), Farbe.gruen), isTrue);
  });
}
