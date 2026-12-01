import 'package:flutter/material.dart';

import '../logic/model.dart';
import '../logic/spiel.dart';
import 'farben.dart';

/// Forum: Stationes um das Comitium. Statio 1 (unten) liegt vor dem Spieler,
/// dann im Uhrzeigersinn: 2 links, 3 oben, 4 rechts.
class ForumAnsicht extends StatelessWidget {
  const ForumAnsicht({
    super.key,
    required this.spiel,
    required this.waehlbar,
    required this.auswahlAktiv,
    required this.onWuerfel,
    required this.rostraWahl,
    required this.onStatio,
    this.verfuegbar = const {},
    this.botPlaetze = const {},
  });

  final Spiel spiel;

  /// Würfel, die gerade gewählt werden dürfen: (Quelle, Würfel-ID).
  final Set<(Quelle, int)> waehlbar;

  /// Wird gerade ein Würfel gesucht? Dann werden die anderen gedimmt.
  final bool auswahlAktiv;
  final void Function(Quelle, int) onWuerfel;

  /// Symbol Rostra: Der Spieler wählt jetzt eine Statio.
  final bool rostraWahl;
  final void Function(int) onStatio;

  /// IDs der nach Farbregel verfügbaren Würfel (Markierung).
  final Set<int> verfuegbar;

  /// Sitzplätze mit Bots (Symbol in der Statio).
  final Set<int> botPlaetze;

  @override
  Widget build(BuildContext context) {
    const breite = 150.0;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(mainAxisSize: MainAxisSize.min, children: [
          SizedBox(width: breite, child: _info('Beutel: ${spiel.beutel.length}')),
          _statio(2, breite),
          SizedBox(width: breite, child: _info('Zug ${spiel.zugNr}')),
        ]),
        Row(mainAxisSize: MainAxisSize.min, children: [
          _statio(1, breite),
          _comitium(breite),
          _statio(3, breite),
        ]),
        Row(mainAxisSize: MainAxisSize.min, children: [
          const SizedBox(width: breite),
          _statio(0, breite),
          const SizedBox(width: breite),
        ]),
      ],
    );
  }

  Widget _info(String t) =>
      Center(child: Text(t, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)));

  Widget _wuerfel(Quelle q, Wuerfel w) {
    final ok = waehlbar.contains((q, w.id));
    return WuerfelBild(
      w,
      waehlbar: ok,
      verfuegbar: !auswahlAktiv && verfuegbar.contains(w.id),
      gedimmt: auswahlAktiv && !ok,
      onTap: () => onWuerfel(q, w.id),
    );
  }

  Widget _statio(int s, double breite) {
    final gesperrt = spiel.rostra == s;
    final farben = spiel.farbenVon(s);
    final solo = spiel.eigenePlaetze(spiel.amZug).contains(s);
    final q = AusStatio(s);
    // Hintergrund aus Sicht des Spielers am Zug: die Farben, die er hier nehmen darf.
    // Bei zwei Farben ein Verlauf, der mit den Nachbarstationes einen Ring bildet: Die Farbe,
    // die diese Statio mit der nächsten im Uhrzeigersinn teilt, liegt auf der Seite zu ihr.
    final naechste = spiel.farbenVon((s + 1) % spiel.stationes);
    final geordnet = [
      ...farben.where((f) => !naechste.contains(f)),
      ...farben.where(naechste.contains),
    ];
    final toene = [
      for (final f in geordnet) Color.alphaBlend(farbeVon(f).withValues(alpha: 0.5), Colors.white),
    ];
    if (toene.isEmpty) toene.add(Colors.grey.shade200);
    if (toene.length == 1) toene.add(toene.first);
    // Richtung zur nächsten Statio im Uhrzeigersinn (unten → links → oben → rechts).
    final (von, bis) = switch (s) {
      0 => (Alignment.centerRight, Alignment.centerLeft),
      1 => (Alignment.bottomCenter, Alignment.topCenter),
      2 => (Alignment.centerLeft, Alignment.centerRight),
      _ => (Alignment.topCenter, Alignment.bottomCenter),
    };
    final zeigeWuerfel = !gesperrt || spiel.schalter.rostraWuerfelSichtbar;
    final anzahl = gesperrt && spiel.schalter.rostraAnzahlSichtbar
        ? ' (${spiel.statio[s].length} Würfel)'
        : '';
    final box = Container(
      width: breite,
      constraints: const BoxConstraints(minHeight: 150),
      margin: const EdgeInsets.all(4),
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        gradient: LinearGradient(begin: von, end: bis, colors: [
          for (final t in toene)
            gesperrt ? Color.alphaBlend(Colors.black.withValues(alpha: 0.3), t) : t,
        ]),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: rostraWahl ? markierung : (solo ? auswahl : Colors.brown),
          width: rostraWahl || solo ? 3 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Text('Statio ${s + 1}', style: const TextStyle(fontWeight: FontWeight.bold)),
            const Spacer(),
            if (!spiel.solo && !spiel.plaetze[s])
              const Text('leer', style: TextStyle(fontSize: 11, color: Colors.black54)),
            if (botPlaetze.contains(s))
              Icon(Icons.smart_toy_outlined, size: 18, color: solo ? auswahl : Colors.black54),
            if (solo && !botPlaetze.contains(s)) const Icon(Icons.person, size: 18, color: auswahl),
          ]),
          Row(children: [
            Text(
                spiel.mitZielmarkern
                    ? 'Basis ${s + 1} · Ziel: '
                    : 'Basis ${s + 1}: ${spiel.figurenInBasis(s)}/${Spiel.basisGroesse}',
                style: const TextStyle(fontSize: 11)),
            if (spiel.mitZielmarkern && spiel.zielmarker[s].isEmpty)
              const Text('–', style: TextStyle(fontSize: 11)),
            for (final schwarz in spiel.zielmarker[s])
              Container(
                width: 11,
                height: 11,
                margin: const EdgeInsets.only(right: 2),
                decoration: BoxDecoration(
                  color: schwarz ? Colors.black : farbeVon(Spiel.basisFarbe(s)),
                  border: Border.all(color: Colors.black, width: 1),
                ),
              ),
          ]),
          if (gesperrt)
            Text('ROSTRA – gesperrt$anzahl',
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.black87))
          else
            Row(children: [
              const Text('nimm: ', style: TextStyle(fontSize: 11)),
              for (final farbe in farben) ...[
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                      color: farbeVon(farbe), border: Border.all(color: Colors.black54)),
                ),
                Text(' ${farbe.name_}  ', style: const TextStyle(fontSize: 11)),
              ],
            ]),
          const SizedBox(height: 4),
          if (gesperrt && rostraWahl)
            const Center(child: Text('✥', style: TextStyle(fontSize: 44, height: 1.1)))
          else if (zeigeWuerfel)
            Wrap(children: [for (final w in spiel.statio[s]) _wuerfel(q, w)]),
        ],
      ),
    );
    if (!rostraWahl) return box;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(onTap: () => onStatio(s), child: box),
    );
  }

  Widget _comitium(double breite) => Container(
        width: breite,
        constraints: const BoxConstraints(minHeight: 150),
        margin: const EdgeInsets.all(4),
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: Colors.blueGrey.shade50,
          shape: BoxShape.rectangle,
          borderRadius: BorderRadius.circular(75),
          border: Border.all(color: Colors.blueGrey, width: 2),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const SizedBox(height: 10),
          Text('Comitium (${spiel.comitium.length})',
              style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Wrap(
            alignment: WrapAlignment.center,
            children: [for (final w in spiel.comitium) _wuerfel(const AusComitium(), w)],
          ),
        ]),
      );
}
