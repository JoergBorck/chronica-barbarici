/// Viele Bot-Partien hintereinander – Zahlen zu T3, T4, T7 und zur Frage offensiv/defensiv.
library;

import 'dart:math';

import 'bot.dart';
import 'einstellungen.dart';
import 'model.dart';
import 'plan.dart';
import 'spiel.dart';
import 'statistik.dart';

/// Sitzordnung für die Simulation: Zahl der Stationes und Spieler je Platz (−1 = leer).
/// Gleiche Nummer = derselbe Spieler (mehrere Stationes, E-132).
class Aufstellung {
  const Aufstellung(this.name, this.besitzer, [this.anordnung = Anordnung.vier]);
  final String name;
  final List<int> besitzer;
  final Anordnung anordnung;

  int get stationes => besitzer.length;

  /// Spieler (als Nummer ihres ersten Platzes) in Sitzreihenfolge.
  List<int> get spieler => [
        for (var i = 0; i < besitzer.length; i++)
          if (besitzer[i] == i) i,
      ];

  String platzText(int spieler) => [
        for (var i = 0; i < besitzer.length; i++)
          if (besitzer[i] == spieler) '${i + 1}',
      ].join('+');

  static const List<Aufstellung> alle = [
    Aufstellung('2 Spieler, je 2 Stationes', [0, 0, 2, 2], Anordnung.zwei),
    Aufstellung('3 Spieler, je 2 von 6 Stationes', [0, 0, 2, 2, 4, 4], Anordnung.dreiSechs),
    Aufstellung('4 Spieler', [0, 1, 2, 3], Anordnung.vier),
    Aufstellung('5 Spieler', [0, 1, 2, 3, 4], Anordnung.fuenf),
    Aufstellung('6 Spieler', [0, 1, 2, 3, 4, 5], Anordnung.sechs),
    Aufstellung('Vergleich: 3 Spieler, 4 Stationes, 1 Platz leer', [0, 1, 2, -1], Anordnung.vier),
  ];
}

class SimErgebnis {
  SimErgebnis(int stationes) : siege = List.filled(stationes, 0);

  int partien = 0;

  /// Siege je Spieler (Index = erster Platz des Spielers).
  final List<int> siege;
  int unentschieden = 0;
  final List<int> zuege = [];
  final List<double> comitiumMittel = [];
  final List<int> comitiumEnde = [];
  final List<int> beutelEnde = [];
  int notregel = 0;
  int stillstand = 0;
  int zuegeMitLeererStatio = 0;
  int rostraVersetzt = 0;
  int ausComitium = 0;
  int nachschub = 0;
  int notregelRostra = 0;
  int abwuerfe = 0;
  int folgeGewaehrt = 0;
  int folgeGezogen = 0;
  int folgeVerfallen = 0;
  int leerNachbar = 0;
  int leerMauerFluss = 0;
  final Map<Seite, int> seiteZug = {for (final s in Seite.values) s: 0};
  final Map<Seite, int> seiteAbwurf = {for (final s in Seite.values) s: 0};

  void _addiere(Spiel s) {
    final st = s.statistik;
    partien++;
    if (s.sieger != null) {
      siege[s.besitzer[s.sieger!]]++;
    } else {
      unentschieden++;
    }
    zuege.add(st.zugzahl);
    comitiumMittel.add(Statistik.mittel(st.comitium));
    comitiumEnde.add(st.comitium.last);
    beutelEnde.add(st.beutel.last);
    notregel += st.notregel;
    stillstand += st.stillstand;
    zuegeMitLeererStatio += st.zuegeMitLeererStatio;
    rostraVersetzt += st.rostraVersetzt;
    ausComitium += st.ausComitium;
    nachschub += st.nachschub;
    notregelRostra += st.notregelRostra;
    folgeGewaehrt += st.folgeGewaehrt;
    folgeGezogen += st.folgeGezogen;
    folgeVerfallen += st.folgeVerfallen;
    leerNachbar += st.leerNachbar;
    leerMauerFluss += st.leerMauerFluss;
    abwuerfe += st.abwuerfe;
    for (final x in Seite.values) {
      seiteZug[x] = seiteZug[x]! + st.seiteZug[x]!;
      seiteAbwurf[x] = seiteAbwurf[x]! + st.seiteAbwurf[x]!;
    }
  }

  String bericht(Aufstellung a, List<BotProfil?> plaetze, GeneratorParameter gen, Schalter schalter,
      {required bool planWechseln, required int maxZuege, int wuerfelJeFarbe = 10}) {
    String f1(num d) => d.toStringAsFixed(1);
    double m(List<num> l) => l.isEmpty ? 0 : l.fold<double>(0, (a, b) => a + b) / l.length;
    final n = max(partien, 1);
    final gesamtZuege = zuege.fold<int>(0, (a, b) => a + b);
    String seiten(Map<Seite, int> mp) {
      final summe = max(mp.values.fold<int>(0, (a, b) => a + b), 1);
      return Seite.values
          .map((x) => '${x.zeichen} ${(100 * mp[x]! / summe).toStringAsFixed(0)} %')
          .join(', ');
    }

    final zeilen = <String>[
      '# P1 Würfelkreis – Bot-Simulation',
      '',
      '- Aufstellung: ${a.name} · Würfel: ${4 * wuerfelJeFarbe} ($wuerfelJeFarbe je Farbe)',
      '- Partien: $partien (max. $maxZuege Züge je Partie; Startspieler reihum)',
      '- Plan: ${planWechseln ? 'je Partie neu ab ' : 'fest, '}${gen.beschreibung()}',
      '- Schalter: ${schalter.beschreibung()}',
      '',
      '| Platz | Spieler | Siege | Anteil |',
      '|---|---|---|---|',
      for (final i in a.spieler)
        '| ${a.platzText(i)} | ${plaetze[i]!.name} | ${siege[i]} | ${(100 * siege[i] / n).toStringAsFixed(0)} % |',
      '| – | ohne Sieger (Zuglimit) | $unentschieden | ${(100 * unentschieden / n).toStringAsFixed(0)} % |',
      '',
      '| Messgröße | Wert |',
      '|---|---|',
      '| Züge je Partie | Ø ${f1(m(zuege))}, min ${zuege.isEmpty ? 0 : zuege.reduce(min)}, max ${zuege.isEmpty ? 0 : zuege.reduce(max)} |',
      '| T3 Comitium | Ø Füllstand ${f1(m(comitiumMittel))}, Ø am Ende ${f1(m(comitiumEnde))}, Züge aus dem Comitium ${f1(ausComitium / n)} je Partie |',
      '| Beutel am Ende | Ø ${f1(m(beutelEnde))} |',
      '| T4 Stationes | Züge mit leerer Statio ${f1(100 * zuegeMitLeererStatio / max(gesamtZuege, 1))} % · Rostra per Notregel ${f1(notregelRostra / n)} · Notregel (Beutel) ${f1(notregel / n)} je Partie · verfallen ${f1(stillstand / n)} je Partie |',
      '| T7 gezogen | ${seiten(seiteZug)} |',
      '| T7 abgeworfen | ${seiten(seiteAbwurf)} |',
      '| Abwürfe | ${f1(abwuerfe / n)} je Partie |',
      if (schalter.leerFolgezuege)
        '| Leer: Folgezüge (A) | gewährt ${f1(folgeGewaehrt / n)}, gezogen ${f1(folgeGezogen / n)}, verfallen ${f1(folgeVerfallen / n)} je Partie |',
      if (schalter.leerNachbarfeld)
        '| Leer: Nachbarfeld (B) | ${f1(leerNachbar / n)} je Partie, davon auf Mauer/Fluss ${f1(leerMauerFluss / n)} |',
      '| Rostra versetzt | ${f1(rostraVersetzt / n)} je Partie |',
      '| Nachschub | ${f1(nachschub / n)} Figuren je Partie |',
      '',
      'Profile:',
      for (final p in {for (final p in plaetze) if (p != null) p}) '- ${p.beschreibung()}',
    ];
    return zeilen.join('\n');
  }
}

/// Spielt [partien] Bot-Partien. [plaetze]: Profil je Sitzplatz (Länge = Stationes der
/// [aufstellung]); Plätze desselben Spielers bekommen das Profil seines ersten Platzes.
Future<SimErgebnis> simuliere({
  required List<BotProfil?> plaetze,
  required GeneratorParameter gen,
  required Schalter schalter,
  required int partien,
  Aufstellung? aufstellung,
  bool planWechseln = true,
  int maxZuege = 400,
  int wuerfelJeFarbe = 10,
  void Function(int fertig)? fortschritt,
}) async {
  final a = aufstellung ??
      Aufstellung('frei', [for (var i = 0; i < plaetze.length; i++) plaetze[i] != null ? i : -1]);
  final n = a.stationes;
  assert(n == a.anordnung.stationes);
  final profil = [for (var i = 0; i < n; i++) a.besitzer[i] < 0 ? null : plaetze[a.besitzer[i]]];
  final erg = SimErgebnis(n);
  final aktiv = a.spieler;
  final rng = Random(gen.seed);
  Plan? festerPlan;
  for (var i = 0; i < partien; i++) {
    final Plan plan;
    try {
      plan = planWechseln
          ? PlanGenerator.erzeuge(gen.copyWith(seed: gen.seed + i), schalter.anzahlFiguren,
              anordnung: a.anordnung)
          : (festerPlan ??=
              PlanGenerator.erzeuge(gen, schalter.anzahlFiguren, anordnung: a.anordnung));
    } on StateError {
      continue;
    }
    final s = Spiel(
      plan: plan,
      schalter: schalter,
      spielSeed: gen.seed * 7919 + i,
      besitzer: a.besitzer,
      startSitz: aktiv[i % aktiv.length],
      wuerfelJeFarbe: wuerfelJeFarbe,
    );
    while (!s.beendet && s.statistik.zugzahl < maxZuege) {
      final vorher = s.statistik.zugzahl;
      Bot.spiele(s, profil[s.amZug]!, rng);
      if (s.statistik.zugzahl == vorher && !s.beendet) break; // Sicherung gegen Endlosschleife
    }
    erg._addiere(s);
    if (i % 5 == 4) {
      fortschritt?.call(i + 1);
      await Future<void>.delayed(Duration.zero);
    }
  }
  fortschritt?.call(partien);
  return erg;
}
