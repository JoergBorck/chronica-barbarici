import 'package:flutter/material.dart';

import '../logic/model.dart';
import '../logic/plan.dart';
import '../logic/spiel.dart';
import 'farben.dart';

/// Der 12 × 12-Plan mit Figuren, Zielmarkern und Markierungen.
class PlanAnsicht extends StatelessWidget {
  const PlanAnsicht({
    super.key,
    required this.spiel,
    required this.zelle,
    required this.figur,
    required this.ziel,
    required this.zielfelder,
    required this.onFeld,
    this.beweglich = const {},
    this.menschBasen = const {},
  });

  /// Basen menschlicher Spieler: kräftiger Rand, damit man sieht, wo man hin muss.
  final Set<int> menschBasen;

  final Spiel spiel;
  final double zelle;
  final int? figur;
  final Pos? ziel;
  final Set<Pos> zielfelder;
  final void Function(Pos) onFeld;

  /// Figuren, für die es einen passenden Würfel gibt (Markierung).
  final Set<int> beweglich;

  @override
  Widget build(BuildContext context) {
    const rand = 18.0;
    Widget beschriftung(String t) => SizedBox(
          width: zelle,
          height: rand,
          child: Center(child: Text(t, style: const TextStyle(fontSize: 11, color: Colors.black54))),
        );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(mainAxisSize: MainAxisSize.min, children: [
          const SizedBox(width: rand),
          for (var c = 0; c < Plan.n; c++) beschriftung(String.fromCharCode(65 + c)),
        ]),
        for (var r = 0; r < Plan.n; r++)
          Row(mainAxisSize: MainAxisSize.min, children: [
            SizedBox(
              width: rand,
              child: Text('${r + 1}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 11, color: Colors.black54)),
            ),
            for (var c = 0; c < Plan.n; c++) _feld(Pos(r, c)),
          ]),
      ],
    );
  }

  Widget _feld(Pos p) {
    final f = spiel.plan.at(p);
    final fig = spiel.figurAuf(p);

    // Rahmen: Farben als harte Streifen, darin das Feld.
    final List<Color> rahmen = switch (f.art) {
      FeldArt.mauer => [mauer],
      FeldArt.fluss => [fluss],
      FeldArt.violett => [violett],
      FeldArt.normal when f.basis != null && f.farben.isNotEmpty => [farbeVon(f.farben.first)],
      FeldArt.normal when f.basis != null => [
          spiel.schalter.basisZielfarbe ? farbeVon(Spiel.basisFarbe(f.basis!)) : Colors.black54
        ],
      FeldArt.normal => [for (final fa in Farbe.values) if (f.farben.contains(fa)) farbeVon(fa)],
    };
    final innen = switch (f.art) {
      FeldArt.mauer => mauer,
      FeldArt.fluss => fluss,
      // Ab 5 Basen reichen die vier Würfelfarben nicht: einheitlich sandfarben, Kennung im Feld.
      _ when f.basis != null && f.farben.isNotEmpty =>
        Color.alphaBlend(farbeVon(f.farben.first).withValues(alpha: 0.35), const Color(0xFFE6CFA3)),
      _ when f.basis != null && spiel.stationes > 4 => const Color(0xFFE6CFA3),
      _ when f.basis != null => farbeVon(Spiel.basisFarbe(f.basis!)).withValues(alpha: 0.35),
      _ when f.start => Colors.grey.shade400,
      _ => Colors.grey.shade300,
    };

    final istZiel = zielfelder.contains(p);
    final gewaehlt = ziel == p;
    final figurGewaehlt = fig != null && fig == figur;

    // Mehrere Farben: Seiten reihum (oben, rechts, unten, links).
    final mensch = f.basis != null && menschBasen.contains(f.basis);
    final rand = f.betretbar ? (mensch ? 7.0 : 4.5) : 0.0;
    BorderSide seite(int i) => BorderSide(color: rahmen[i % rahmen.length], width: rand);
    final rahmenRand = f.betretbar
        ? Border(top: seite(0), right: seite(1), bottom: seite(2), left: seite(3))
        : null;

    final inhalt = Stack(
      children: [
        if (f.symbol != null)
          Positioned(
            left: 2,
            top: 1,
            child: Text(
              f.symbol!.kurz,
              style: TextStyle(
                fontSize: zelle * 0.3,
                fontWeight: FontWeight.w900,
                color: Colors.black87,
                fontFamily: 'serif',
              ),
            ),
          ),
        if (f.basis != null)
          Positioned(
            left: 3,
            top: 1,
            child: Text(
              spiel.basisKennung(f.basis!),
              style: TextStyle(
                fontSize: zelle * 0.3,
                fontWeight: FontWeight.w900,
                color: Colors.brown.shade800,
              ),
            ),
          ),
        if (f.basis != null && p == spiel.plan.basisFelderVon(f.basis!).first) _zielmarker(f.basis!),
        if ((istZiel || gewaehlt) && fig == null)
          Align(
            alignment: const Alignment(0.45, 0.45),
            child: Container(
              width: zelle * 0.32,
              height: zelle * 0.32,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: gewaehlt ? auswahl : markierung,
                border: Border.all(color: Colors.white, width: 2),
              ),
            ),
          ),
        if (fig != null)
          Align(
            alignment: const Alignment(0.6, 0.6),
            child: Container(
              width: zelle * 0.5,
              height: zelle * 0.5,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF5D4037),
                border: Border.all(
                  color: figurGewaehlt
                      ? auswahl
                      : (beweglich.contains(fig) ? markierung : Colors.white),
                  width: figurGewaehlt || beweglich.contains(fig) ? 3.5 : 2,
                ),
              ),
              alignment: Alignment.center,
              child: spiel.schalter.figurNummern
                  ? Text('${fig + 1}',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12))
                  : null,
            ),
          ),
      ],
    );

    return GestureDetector(
      onTap: () => onFeld(p),
      child: Container(
        width: zelle,
        height: zelle,
        margin: const EdgeInsets.all(0.5),
        decoration: BoxDecoration(
          border: Border.all(
            color: gewaehlt ? auswahl : (istZiel ? markierung : (mensch ? auswahl : Colors.black12)),
            width: gewaehlt || istZiel || mensch ? 3 : 0.5,
          ),
        ),
        child: Container(
          decoration: BoxDecoration(
            color: istZiel ? Color.alphaBlend(markierung.withValues(alpha: 0.45), innen) : innen,
            border: rahmenRand,
          ),
          child: inhalt,
        ),
      ),
    );
  }

  Widget _zielmarker(int b) => Positioned(
        right: 1,
        bottom: 1,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final schwarz in spiel.zielmarker[b])
              Container(
                width: 9,
                height: 9,
                margin: const EdgeInsets.only(left: 1),
                decoration: BoxDecoration(
                  color: schwarz ? Colors.black : farbeVon(Spiel.basisFarbe(b)),
                  border: Border.all(color: Colors.black, width: 1),
                ),
              ),
          ],
        ),
      );
}
