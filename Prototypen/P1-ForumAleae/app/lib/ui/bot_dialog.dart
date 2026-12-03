import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../logic/bot.dart';
import '../logic/einstellungen.dart';
import '../logic/simulation.dart';

/// Einstellungen der Bot-Profile und Simulation vieler Bot-Partien.
/// Die Profile werden direkt in [profile] geändert.
class BotDialog extends StatefulWidget {
  const BotDialog({
    super.key,
    required this.profile,
    required this.gen,
    required this.schalter,
    required this.pauseMs,
  });

  final List<BotProfil> profile;
  final GeneratorParameter gen;
  final Schalter schalter;
  final int pauseMs;

  @override
  State<BotDialog> createState() => _BotDialogState();
}

class _BotDialogState extends State<BotDialog> {
  late int pauseMs = widget.pauseMs;
  /// Profil je Spieler (Index = erster Platz des Spielers), bis zu 6 Plätze.
  final List<int> simPlaetze = [0, 1, 0, 1, 0, 1];
  Aufstellung aufstellung = Aufstellung.alle.first;
  int wuerfelJeFarbe = 10;
  int partien = 100;
  int maxZuege = 400;
  bool planWechseln = true;
  int? fortschritt;
  String? bericht;
  int _version = 0; // erzwingt neue Eingabefelder nach „Vorgaben“

  Widget _zahl(String label, double wert, void Function(double) setze, {double breite = 70}) =>
      SizedBox(
        width: breite + 8,
        child: Padding(
          padding: const EdgeInsets.only(right: 8),
          child: TextFormField(
            key: ValueKey('$label-$_version'),
            initialValue: wert == wert.roundToDouble() ? '${wert.toInt()}' : '$wert',
            decoration: InputDecoration(labelText: label, isDense: true),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (t) {
              final v = double.tryParse(t.replaceAll(',', '.'));
              if (v != null) setze(v);
            },
          ),
        ),
      );

  Widget _profilZeile(int i) {
    final p = widget.profile[i];
    return Padding(
      key: ValueKey('profil-$i-$_version'),
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          SizedBox(
            width: 120,
            child: TextFormField(
              initialValue: p.name,
              decoration: const InputDecoration(labelText: 'Name', isDense: true),
              onChanged: (t) => setState(() => p.name = t),
            ),
          ),
          const SizedBox(width: 8),
          _zahl('Basis', p.basis, (v) => p.basis = v),
          _zahl('Nähe', p.naehe, (v) => p.naehe = v),
          _zahl('Gegner fern', p.gegnerFern, (v) => p.gegnerFern = v, breite: 85),
          _zahl('Würfel eigen', p.wuerfelEigen, (v) => p.wuerfelEigen = v, breite: 85),
          _zahl('Würfel Gegner', p.wuerfelGegner, (v) => p.wuerfelGegner = v, breite: 95),
          _zahl('Zurück eigen', p.zurueckEigen, (v) => p.zurueckEigen = v, breite: 85),
          _zahl('Zurück Gegner', p.zurueckGegner, (v) => p.zurueckGegner = v, breite: 95),
          _zahl('Zufall', p.zufall, (v) => p.zufall = v),
          IconButton(
            tooltip: 'Profil löschen',
            onPressed: widget.profile.length <= 1
                ? null
                : () => setState(() {
                      widget.profile.removeAt(i);
                      for (var k = 0; k < 4; k++) {
                        if (simPlaetze[k] >= widget.profile.length) simPlaetze[k] = 0;
                      }
                      _version++;
                    }),
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
    );
  }

  Future<void> _simulieren() async {
    final a = aufstellung;
    final plaetze = [
      for (var i = 0; i < a.stationes; i++)
        a.besitzer[i] == i ? widget.profile[simPlaetze[i]] : null,
    ];
    setState(() {
      fortschritt = 0;
      bericht = null;
    });
    final erg = await simuliere(
      plaetze: plaetze,
      gen: widget.gen,
      schalter: widget.schalter,
      partien: partien,
      planWechseln: planWechseln,
      maxZuege: maxZuege,
      aufstellung: a,
      wuerfelJeFarbe: wuerfelJeFarbe,
      fortschritt: (n) {
        if (mounted) setState(() => fortschritt = n);
      },
    );
    if (!mounted) return;
    setState(() {
      fortschritt = null;
      bericht = erg.bericht(a, plaetze, widget.gen, widget.schalter,
          planWechseln: planWechseln, maxZuege: maxZuege, wuerfelJeFarbe: wuerfelJeFarbe);
    });
  }

  @override
  Widget build(BuildContext context) {
    final titel = Theme.of(context).textTheme.titleMedium;
    return AlertDialog(
      title: const Text('Bots'),
      content: SizedBox(
        width: 1000,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Profile', style: titel),
              const Text(
                'Bewertung je Handlung (ohne Vorausschau): Basis = Figur kommt in die eigene Basis · '
                'Nähe = je Zug näher an der eigenen Basis · Gegner fern = je Zug weiter weg von der '
                'nächsten fremden Basis (defensiv) · Würfel eigen/Gegner = danach nach Farbregel '
                'erreichbare Würfel für mich bzw. den nächsten Spieler · Zurück eigen/Gegner = der genommene '
                'Würfel landet unter der Rostra; darf ich bzw. der nächste Spieler ihn dort später nehmen? · '
                'Zufall = Streuung.',
                style: TextStyle(fontSize: 12, color: Colors.black54),
              ),
              for (var i = 0; i < widget.profile.length; i++) _profilZeile(i),
              Row(children: [
                TextButton.icon(
                  onPressed: () => setState(() {
                    widget.profile.add(BotProfil.vorgaben()[2]..name = 'Profil ${widget.profile.length + 1}');
                  }),
                  icon: const Icon(Icons.add),
                  label: const Text('Profil hinzufügen'),
                ),
                TextButton.icon(
                  onPressed: () => setState(() {
                    widget.profile
                      ..clear()
                      ..addAll(BotProfil.vorgaben());
                    for (var k = 0; k < 4; k++) {
                      if (simPlaetze[k] >= widget.profile.length) simPlaetze[k] = 0;
                    }
                    _version++;
                  }),
                  icon: const Icon(Icons.restore),
                  label: const Text('Vorgaben wiederherstellen'),
                ),
              ]),
              Row(children: [
                const Text('Pause zwischen Bot-Zügen im Spiel (ms): '),
                SizedBox(
                  width: 80,
                  child: TextFormField(
                    initialValue: '$pauseMs',
                    keyboardType: TextInputType.number,
                    onChanged: (t) => pauseMs = int.tryParse(t) ?? pauseMs,
                  ),
                ),
              ]),
              const Divider(height: 28),
              Text('Simulation', style: titel),
              const Text(
                'Spielt Bot-Partien mit dem Plan und den Schaltern aus „Neues Spiel“. '
                'Startspieler wechselt reihum.',
                style: TextStyle(fontSize: 12, color: Colors.black54),
              ),
              const SizedBox(height: 6),
              Row(children: [
                const Text('Aufstellung: '),
                DropdownButton<Aufstellung>(
                  value: aufstellung,
                  items: [
                    for (final a in Aufstellung.alle) DropdownMenuItem(value: a, child: Text(a.name)),
                  ],
                  onChanged: (v) => setState(() => aufstellung = v!),
                ),
                const SizedBox(width: 16),
                SizedBox(
                  width: 120,
                  child: TextFormField(
                    initialValue: '$wuerfelJeFarbe',
                    decoration: const InputDecoration(labelText: 'Würfel je Farbe'),
                    keyboardType: TextInputType.number,
                    onChanged: (t) => wuerfelJeFarbe = int.tryParse(t) ?? wuerfelJeFarbe,
                  ),
                ),
              ]),
              const Text(
                'Bei 5 und 6 Stationes (Annahme, BL-076): Gelb von der Statio n ÷ 2 Plätze weiter; '
                'Basen in den Ecken, dazu Mitte oben (5) und Mitte unten (6).',
                style: TextStyle(fontSize: 12, color: Colors.black54),
              ),
              Wrap(spacing: 16, runSpacing: 8, children: [
                for (final k in aufstellung.spieler)
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    Text('Platz ${aufstellung.platzText(k)}: '),
                    DropdownButton<int>(
                      value: simPlaetze[k],
                      items: [
                        for (var i = 0; i < widget.profile.length; i++)
                          DropdownMenuItem(value: i, child: Text(widget.profile[i].name)),
                      ],
                      onChanged: (v) => setState(() => simPlaetze[k] = v!),
                    ),
                  ]),
              ]),
              Row(children: [
                SizedBox(
                  width: 110,
                  child: TextFormField(
                    initialValue: '$partien',
                    decoration: const InputDecoration(labelText: 'Partien'),
                    keyboardType: TextInputType.number,
                    onChanged: (t) => partien = int.tryParse(t) ?? partien,
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 140,
                  child: TextFormField(
                    initialValue: '$maxZuege',
                    decoration: const InputDecoration(labelText: 'Max. Züge je Partie'),
                    keyboardType: TextInputType.number,
                    onChanged: (t) => maxZuege = int.tryParse(t) ?? maxZuege,
                  ),
                ),
                const SizedBox(width: 12),
                Checkbox(value: planWechseln, onChanged: (v) => setState(() => planWechseln = v!)),
                const Text('neuer Plan je Partie'),
                const Spacer(),
                FilledButton.icon(
                  onPressed: fortschritt != null ? null : _simulieren,
                  icon: const Icon(Icons.play_arrow),
                  label: Text(fortschritt == null ? 'Simulieren' : '$fortschritt / $partien …'),
                ),
              ]),
              if (bericht != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(8),
                  color: Colors.black.withValues(alpha: 0.04),
                  child: SelectableText(bericht!,
                      style: const TextStyle(fontFamily: 'monospace', fontSize: 12)),
                ),
                TextButton.icon(
                  onPressed: () => Clipboard.setData(ClipboardData(text: bericht!)),
                  icon: const Icon(Icons.copy),
                  label: const Text('Bericht kopieren'),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.pop(context, pauseMs),
          child: const Text('Schließen'),
        ),
      ],
    );
  }
}
