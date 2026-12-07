import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'logic/bot.dart';
import 'logic/einstellungen.dart';
import 'logic/model.dart';
import 'logic/plan.dart';
import 'logic/protokoll.dart';
import 'logic/spiel.dart';
import 'logic/statistik.dart';
import 'ui/bot_dialog.dart';
import 'ui/forum_ansicht.dart';
import 'ui/hilfe.dart';
import 'ui/plan_ansicht.dart';
import 'ui/skaliert.dart';

void main() => runApp(const App());

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Forum Aleae',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(colorSchemeSeed: Colors.brown, useMaterial3: true),
        home: const SpielSeite(),
      );
}

class SpielSeite extends StatefulWidget {
  const SpielSeite({super.key});

  @override
  State<SpielSeite> createState() => _SpielSeiteState();
}

class _SpielSeiteState extends State<SpielSeite> {
  GeneratorParameter gen = const GeneratorParameter();
  Schalter schalter = const Schalter();
  int spielSeed = 1;
  late Spiel spiel;

  /// 1 = Solo, 2–6 Spieler (Anordnung des Forums je Spielerzahl).
  int spielerzahl = 1;

  /// Je Spieler (A, B, …): −1 = Mensch, ≥ 0 = Bot-Profil.
  List<int> spielerTyp = [-1, 0, 1, 2, 0, 1];

  /// E-131: Spieler wählt die Statio, auf die die Rostra versetzt wird.
  bool rostraNot = false;
  final List<BotProfil> profile = BotProfil.vorgaben();
  int botPauseMs = 700;

  /// Größe der Anzeige (Regler in der Leiste), 50–150 %.
  double skala = 1.0;
  void _skalieren(double d) =>
      setState(() => skala = ((skala + d) * 10).round().clamp(5, 15) / 10);
  final Random botRng = Random();
  bool botLaeuft = false;

  bool get solo => spielerzahl == 1;
  Anordnung get anordnung => solo ? Anordnung.vier : Anordnung.fuerSpieler(spielerzahl);

  /// Spieler (0 = A, 1 = B, …) an Sitzplatz [sitz] im laufenden Spiel.
  int spielerNr(int sitz) {
    final a = spiel.plan.anordnung;
    return a.spieler.indexOf(a.besitzer[sitz]);
  }

  /// −1 = Mensch, ≥ 0 = Bot-Profil.
  int typAm(int sitz) => spiel.solo ? -1 : spielerTyp[spielerNr(sitz)];

  bool get botAmZug => typAm(spiel.amZug) >= 0;

  String sitzName(int s) {
    if (spiel.solo) return 'Solo';
    final wer = String.fromCharCode(65 + spielerNr(s));
    final x = typAm(s);
    return x < 0 ? '$wer Mensch' : '$wer Bot ${x < profile.length ? profile[x].name : ''}';
  }

  String get spielerText =>
      [for (final p in spiel.plan.anordnung.spieler) sitzName(p)].join(' · ');

  int? figur;
  Pos? ziel;
  bool abwurf = false;
  String? fehler;

  /// Zug mit Symbol Rostra, der noch auf die Wahl der Statio wartet.
  Zug? rostraOffen;

  @override
  void initState() {
    super.initState();
    _neu();
  }

  void _neu() {
    spiel = Spiel(
      plan: PlanGenerator.erzeuge(gen, schalter.anzahlFiguren, anordnung: anordnung),
      schalter: schalter,
      spielSeed: spielSeed,
      besitzer: solo ? null : anordnung.besitzer,
    );
    _auswahlLoeschen();
    WidgetsBinding.instance.addPostFrameCallback((_) => _botsWeiter());
  }

  /// Lässt Bots ziehen, solange ein Bot am Zug ist.
  Future<void> _botsWeiter() async {
    if (botLaeuft) return;
    botLaeuft = true;
    final sp = spiel;
    while (mounted && identical(sp, spiel) && !spiel.beendet && botAmZug) {
      await Future<void>.delayed(Duration(milliseconds: botPauseMs));
      if (!mounted || !identical(sp, spiel) || !botAmZug) break;
      final x = typAm(spiel.amZug);
      setState(() => Bot.spiele(spiel, profile[x.clamp(0, profile.length - 1)], botRng));
    }
    botLaeuft = false;
    if (mounted && identical(sp, spiel) && spiel.beendet) _zeigeProtokoll();
  }

  void _auswahlLoeschen() {
    figur = null;
    ziel = null;
    abwurf = false;
    fehler = null;
    rostraOffen = null;
    rostraNot = false;
  }

  // ---------------------------------------------------------------- Bedienung

  void _onFeld(Pos p) {
    if (rostraOffen != null || botAmZug) return;
    setState(() {
      fehler = null;
      abwurf = false;
      final f = spiel.figurAuf(p);
      if (figur != null && spiel.optionen(figur!, p).isNotEmpty) {
        ziel = p;
      } else if (f != null) {
        figur = f;
        ziel = null;
      } else if (figur != null) {
        ziel = null;
        fehler = 'Kein passender Würfel für dieses Feld.';
      }
    });
    _automatisch();
  }

  /// Gibt es nur eine Wahl (oder nur gleiche Würfel aus derselben Quelle), wird sie ausgeführt.
  void _automatisch() {
    if (rostraOffen != null) return;
    final List<Option> opts;
    if (abwurf) {
      opts = spiel.abwurfOptionen();
    } else if (figur != null && ziel != null && !spiel.putealMoeglich(ziel!)) {
      opts = spiel.optionen(figur!, ziel!);
    } else {
      return;
    }
    final arten = {for (final o in opts) (o.quelle, o.wuerfel.farbe, o.wuerfel.seite)};
    if (arten.length == 1) _onWuerfel(opts.first.quelle, opts.first.wuerfel.id);
  }

  void _onWuerfel(Quelle q, int id) {
    if (rostraOffen != null || botAmZug) return;
    if (abwurf) {
      setState(() {
        spiel.abwerfen(q, id);
        _auswahlLoeschen();
      });
      _botsWeiter();
      return;
    }
    if (figur == null || ziel == null) return;
    final zug = Zug(figur!, ziel!, q, id);
    if (spiel.loestRostraAus(ziel!)) {
      setState(() => rostraOffen = zug);
      return;
    }
    _ausfuehren(zug);
  }

  void _onStatio(int s) {
    if (rostraNot) {
      if (s == spiel.rostra) return;
      setState(() {
        spiel.rostraVersetzen(s);
        _auswahlLoeschen();
      });
      return;
    }
    final z = rostraOffen;
    if (z == null) return;
    _ausfuehren(Zug(z.figur, z.ziel, z.quelle, z.wuerfelId, rostraZiel: s));
  }

  void _ausfuehren(Zug zug) {
    setState(() {
      spiel.ziehen(zug);
      _auswahlLoeschen();
      if (spiel.folgezuege > 0) figur = spiel.folgeFigur;
    });
    if (spiel.beendet && mounted) {
      _zeigeProtokoll();
    } else {
      _botsWeiter();
    }
  }

  Set<(Quelle, int)> _waehlbar() {
    final z = rostraOffen;
    if (z != null) return {(z.quelle, z.wuerfelId)};
    if (abwurf) {
      return {for (final o in spiel.abwurfOptionen()) (o.quelle, o.wuerfel.id)};
    }
    if (figur != null && ziel != null) {
      return {for (final o in spiel.optionen(figur!, ziel!)) (o.quelle, o.wuerfel.id)};
    }
    return {};
  }

  String _hinweis() {
    if (spiel.beendet) {
      return spiel.solo
          ? 'Alle Ziele erreicht nach ${spiel.statistik.zugzahl} Zügen.'
          : '${sitzName(spiel.sieger!)} gewinnt nach ${spiel.statistik.zugzahl} Zügen.';
    }
    final wer = spiel.solo ? '' : '${sitzName(spiel.amZug)}: ';
    if (botAmZug) return '${wer}denkt …';
    return wer + _hinweisMensch();
  }

  String _hinweisMensch() {
    if (spiel.folgezuege > 0 && rostraOffen == null) {
      final rest = 'Folgezug (noch ${spiel.folgezuege}) mit der markierten Figur';
      if (ziel == null) return '$rest: Zielfeld wählen.';
      return '$rest: Würfel wählen für $ziel.';
    }
    if (rostraNot) {
      return 'Kein Würfel nehmbar: Statio anklicken, auf die die Rostra kommt (E-131).';
    }
    if (rostraOffen != null) {
      return 'Symbol Rostra: Statio anklicken, auf die die Rostra kommt (✥ = jetzige Rostra, dort anklicken = bleibt).';
    }
    if (spiel.rostraVersetzenMoeglich) return 'Kein Würfel nach der Farbregel erreichbar → Rostra versetzen.';
    if (spiel.notregelNoetig) return 'Kein Würfel nach der Farbregel erreichbar → Notregel.';
    if (abwurf) return 'Würfel wählen, der in die Rostra geworfen wird (statt Zug).';
    if (spiel.notregelAktiv) return 'Notregel: Figur und Ziel wählen oder den Würfel abwerfen.';
    if (figur == null) return 'Figur wählen.';
    if (ziel == null) {
      return 'Zielfeld wählen${schalter.zielfelderMarkieren ? ' (markiert)' : ''}. Eigenes Feld = leere Seite, löst das Symbol aus.';
    }
    final sym = spiel.plan.at(ziel!).symbol;
    return 'Würfel wählen für $ziel'
        '${sym == null ? '' : ' (Symbol ${sym.name_})'}.';
  }

  // ---------------------------------------------------------------- Aufbau der Seite

  @override
  Widget build(BuildContext context) {
    final zielfelder = figur == null || abwurf || !schalter.zielfelderMarkieren
        ? <Pos>{}
        : spiel.zielfelder(figur!);
    final waehlbar = _waehlbar();
    final mensch = !botAmZug && !spiel.beendet;
    final beweglich = schalter.figurenMarkieren && mensch && figur == null
        ? {
            for (var f = 0; f < spiel.figuren.length; f++)
              if (spiel.zieleMitOptionen(f).isNotEmpty) f,
          }
        : <int>{};
    final verfuegbar = schalter.wuerfelMarkieren && mensch
        ? {
            for (final o in spiel.notregelAktiv ? spiel.abwurfOptionen() : spiel.erreichbarNachFarbregel())
              o.wuerfel.id,
          }
        : <int>{};
    return Scaffold(
      appBar: AppBar(
        title: Text(spiel.solo ? 'Forum Aleae – Solo' : 'Forum Aleae – $spielerText'),
        actions: [
          IconButton(
            tooltip: 'Kleiner',
            onPressed: skala > 0.5 ? () => _skalieren(-0.1) : null,
            icon: const Icon(Icons.zoom_out),
          ),
          Tooltip(
            message: 'Größe – Klick: 100 %',
            child: InkWell(
              onTap: () => setState(() => skala = 1.0),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 8),
                child: Text('${(skala * 100).round()} %'),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Größer',
            onPressed: skala < 1.5 ? () => _skalieren(0.1) : null,
            icon: const Icon(Icons.zoom_in),
          ),
          const SizedBox(width: 8),
          TextButton.icon(
            onPressed: () => zeigeHilfe(context),
            icon: const Icon(Icons.help_outline),
            label: const Text('Regel'),
          ),
          TextButton.icon(
            onPressed: _zeigeProtokoll,
            icon: const Icon(Icons.description_outlined),
            label: const Text('Protokoll'),
          ),
          TextButton.icon(
            onPressed: _bots,
            icon: const Icon(Icons.smart_toy_outlined),
            label: const Text('Bots'),
          ),
          TextButton.icon(
            onPressed: _einstellungen,
            icon: const Icon(Icons.settings),
            label: const Text('Neues Spiel'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Skaliert(
        skala: skala,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(12),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    PlanAnsicht(
                      spiel: spiel,
                      zelle: 44,
                      figur: figur,
                      ziel: ziel,
                      zielfelder: zielfelder,
                      onFeld: _onFeld,
                      beweglich: beweglich,
                      menschBasen: spiel.solo ? const {} : {
                        for (var b = 0; b < spiel.stationes; b++)
                          if (typAm(b) < 0) b,
                      },
                    ),
                    const SizedBox(height: 8),
                    _legende(),
                  ],
                ),
                const SizedBox(width: 20),
                SizedBox(
                  // Sechseck (3 Spieler) und Fünfeck sind vier Stationes breit.
                  width: switch (spiel.plan.anordnung) {
                    Anordnung.dreiSechs || Anordnung.fuenf => 660,
                    _ => 500,
                  },
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _steuerung(),
                      const SizedBox(height: 8),
                      ForumAnsicht(
                        spiel: spiel,
                        waehlbar: waehlbar,
                        auswahlAktiv: waehlbar.isNotEmpty,
                        onWuerfel: _onWuerfel,
                        rostraWahl: rostraOffen != null || rostraNot,
                        onStatio: _onStatio,
                        verfuegbar: verfuegbar,
                        botPlaetze: {
                          for (var i = 0; i < spiel.stationes; i++)
                            if (typAm(i) >= 0) i,
                        },
                      ),
                      const SizedBox(height: 12),
                      _zaehler(),
                      const SizedBox(height: 12),
                      _log(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _steuerung() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(_hinweis(), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
          if (fehler != null) Text(fehler!, style: const TextStyle(color: Colors.red)),
          const SizedBox(height: 6),
          Wrap(spacing: 8, runSpacing: 6, children: [
            if (spiel.rostraVersetzenMoeglich && !botAmZug && !rostraNot)
              FilledButton(
                onPressed: () => setState(() {
                  _auswahlLoeschen();
                  rostraNot = true;
                }),
                child: const Text('Rostra versetzen'),
              ),
            if (spiel.notregelNoetig && !spiel.rostraVersetzenMoeglich && !botAmZug)
              FilledButton(
                onPressed: () {
                  setState(() {
                    spiel.notregel();
                    _auswahlLoeschen();
                  });
                  _botsWeiter();
                },
                child: const Text('Notregel'),
              ),
            if (ziel != null && spiel.putealMoeglich(ziel!))
              FilledButton.tonal(
                onPressed: () {
                  setState(() => spiel.putealVorZug(ziel!));
                  _automatisch();
                },
                child: const Text('Erst Würfel aus dem Beutel durchs Puteal'),
              ),
            if (spiel.folgezuege > 0 && !botAmZug)
              OutlinedButton(
                onPressed: () {
                  setState(() {
                    spiel.folgeAuslassen();
                    _auswahlLoeschen();
                    if (spiel.folgezuege > 0) figur = spiel.folgeFigur;
                  });
                  _botsWeiter();
                },
                child: const Text('Folgezug auslassen'),
              ),
            if (!spiel.beendet && !spiel.notregelNoetig && !botAmZug && spiel.folgezuege == 0)
              OutlinedButton(
                onPressed: () {
                  setState(() {
                    final an = !abwurf;
                    _auswahlLoeschen();
                    abwurf = an;
                  });
                  _automatisch();
                },
                child: Text(abwurf ? 'Abwurf abbrechen' : 'Würfel in die Rostra (statt Zug)'),
              ),
            if ((figur != null && spiel.folgezuege == 0) || rostraOffen != null || rostraNot)
              TextButton(
                onPressed: () => setState(_auswahlLoeschen),
                child: const Text('Auswahl aufheben'),
              ),
          ]),
        ],
      );

  Widget _legende() => const SizedBox(
        width: 560,
        child: Text(
          'Rahmen = Würfelfarbe für dieses Feld · violett: jede Farbe, auch kürzer · blau: Fluss '
          '(darüber hinweg) · schwarz: Mauer · Symbole: R Rostra, C Comitium, P Puteal · '
          'Basen in den Ecken (1 unten links, im Uhrzeigersinn), Kästchen = Zielmarker · '
          'I–III gerade, V/X diagonal 1/2.',
          style: TextStyle(fontSize: 12, color: Colors.black54),
        ),
      );

  Widget _zaehler() {
    final st = spiel.statistik;
    final c = st.comitium;
    String seiten(Map<Seite, int> m) =>
        Seite.values.map((s) => '${s.zeichen.isEmpty ? '–' : s.zeichen} ${m[s]}').join(' · ');
    TableRow zeile(String a, String b) => TableRow(children: [
          Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Text(a, style: const TextStyle(fontWeight: FontWeight.w600))),
          Padding(padding: const EdgeInsets.symmetric(vertical: 2), child: Text(b)),
        ]);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Table(
          columnWidths: const {0: IntrinsicColumnWidth()},
          defaultVerticalAlignment: TableCellVerticalAlignment.top,
          children: [
            zeile('T3 Comitium  ',
                'jetzt ${c.last} · Ø ${Statistik.mittel(c).toStringAsFixed(1)} · leer ${c.where((x) => x == 0).length}× · aus Comitium ${st.ausComitium} (Puteal vorher ${st.putealVorZug}) · Beutel ${spiel.beutel.length}'),
            zeile('T4 Stationes  ',
                'Züge mit leerer Statio ${st.zuegeMitLeererStatio} · Notregel ${st.notregel} · verfallen ${st.stillstand}'),
            zeile('T7 gezogen  ', seiten(st.seiteZug)),
            zeile('T7 abgeworfen  ', seiten(st.seiteAbwurf)),
            zeile('Sonst  ',
                'Rostra versetzt ${st.rostraVersetzt} · Nachschub ${st.nachschub} · Zielwechsel ${st.zielwechselMitWirkung}/${st.zielwechselMitWirkung + st.zielwechselOhneWirkung} · Ø erreichbar ${Statistik.mittel(st.erreichbar).toStringAsFixed(1)}'),
          ],
        ),
      ),
    );
  }

  Widget _log() => Container(
        height: 200,
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(border: Border.all(color: Colors.black12)),
        child: ListView(
          children: [
            for (final z in spiel.log.reversed)
              Text(z, style: const TextStyle(fontSize: 12, fontFamily: 'monospace')),
          ],
        ),
      );

  // ---------------------------------------------------------------- Dialoge

  void _zeigeProtokoll() {
    final text = protokoll(
      spiel,
      gen,
      spieler: spielerText,
      siegerName: spiel.sieger == null ? null : sitzName(spiel.sieger!),
    );
    showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(spiel.beendet ? 'Ziel erreicht – Protokoll' : 'Protokoll (Zwischenstand)'),
        content: SizedBox(
          width: 800,
          child: SingleChildScrollView(
            child: SelectableText(text, style: const TextStyle(fontFamily: 'monospace', fontSize: 12)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Clipboard.setData(ClipboardData(text: text)),
            child: const Text('Kopieren'),
          ),
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Schließen')),
        ],
      ),
    );
  }

  Future<void> _bots() async {
    final pause = await showDialog<int>(
      context: context,
      builder: (c) => BotDialog(profile: profile, gen: gen, schalter: schalter, pauseMs: botPauseMs),
    );
    setState(() {
      if (pause != null) botPauseMs = pause;
      for (var i = 0; i < spielerTyp.length; i++) {
        if (spielerTyp[i] >= profile.length) spielerTyp[i] = 0;
      }
    });
  }

  Future<void> _einstellungen() async {
    final erg = await showDialog<(GeneratorParameter, Schalter, int, int, List<int>)>(
      context: context,
      builder: (c) => _EinstellungenDialog(
        gen: gen,
        schalter: schalter,
        spielSeed: spielSeed,
        spielerzahl: spielerzahl,
        spielerTyp: spielerTyp,
        profilNamen: [for (final p in profile) p.name],
      ),
    );
    if (erg == null) return;
    setState(() {
      gen = erg.$1;
      schalter = erg.$2;
      spielSeed = erg.$3;
      spielerzahl = erg.$4;
      spielerTyp = erg.$5;
      try {
        _neu();
      } on StateError catch (e) {
        fehler = e.message;
      }
    });
  }
}

class _EinstellungenDialog extends StatefulWidget {
  const _EinstellungenDialog({
    required this.gen,
    required this.schalter,
    required this.spielSeed,
    required this.spielerzahl,
    required this.spielerTyp,
    required this.profilNamen,
  });
  final GeneratorParameter gen;
  final Schalter schalter;
  final int spielSeed;
  final int spielerzahl;
  final List<int> spielerTyp;
  final List<String> profilNamen;

  @override
  State<_EinstellungenDialog> createState() => _EinstellungenDialogState();
}

class _EinstellungenDialogState extends State<_EinstellungenDialog> {
  late GeneratorParameter g = widget.gen;
  late Schalter s = widget.schalter;
  late int spielSeed = widget.spielSeed;
  late int spielerzahl = widget.spielerzahl;
  late final List<int> spielerTyp = [...widget.spielerTyp];

  static const _spielerText = {
    1: 'Solo',
    2: '2 Spieler (je 2 Stationes)',
    3: '3 Spieler (je 2 von 6 Stationes)',
    4: '4 Spieler',
    5: '5 Spieler',
    6: '6 Spieler',
  };
  final rng = Random();

  Widget _zahl(String label, int wert, void Function(int) setze, {int max = 60}) => Row(
        children: [
          SizedBox(width: 200, child: Text(label)),
          IconButton(
              onPressed: wert > 0 ? () => setState(() => setze(wert - 1)) : null,
              icon: const Icon(Icons.remove)),
          SizedBox(width: 50, child: Text('$wert', textAlign: TextAlign.center)),
          IconButton(
              onPressed: wert < max ? () => setState(() => setze(wert + 1)) : null,
              icon: const Icon(Icons.add)),
        ],
      );

  late final planSeedCtrl = TextEditingController(text: '${g.seed}');
  late final spielSeedCtrl = TextEditingController(text: '$spielSeed');

  @override
  void dispose() {
    planSeedCtrl.dispose();
    spielSeedCtrl.dispose();
    super.dispose();
  }

  Widget _seed(String label, TextEditingController ctrl, void Function(int) setze) => Row(children: [
        SizedBox(width: 200, child: Text(label)),
        SizedBox(
          width: 120,
          child: TextField(
            controller: ctrl,
            keyboardType: TextInputType.number,
            onChanged: (t) {
              final v = int.tryParse(t);
              if (v != null) setze(v);
            },
          ),
        ),
        IconButton(
          tooltip: 'Zufällig',
          onPressed: () => setState(() {
            final v = rng.nextInt(100000);
            ctrl.text = '$v';
            setze(v);
          }),
          icon: const Icon(Icons.casino_outlined),
        ),
      ]);

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Neues Spiel'),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Plan', style: Theme.of(context).textTheme.titleMedium),
                _seed('Plan-Seed', planSeedCtrl, (v) => g = g.copyWith(seed: v)),
                const Text('Anzahlen für die ganze Karte (144 Felder):',
                    style: TextStyle(fontSize: 12, color: Colors.black54)),
                _zahl('Mauer', g.mauer, (v) => g = g.copyWith(mauer: v)),
                _zahl('Fluss', g.fluss, (v) => g = g.copyWith(fluss: v)),
                _zahl('Violett', g.violett, (v) => g = g.copyWith(violett: v)),
                _zahl('Mehrfarbig (2 Farben)', g.mehrfarbig, (v) => g = g.copyWith(mehrfarbig: v)),
                _zahl('Symbol Rostra', g.symRostra, (v) => g = g.copyWith(symRostra: v)),
                _zahl('Symbol Comitium', g.symComitium, (v) => g = g.copyWith(symComitium: v)),
                _zahl('Symbol Puteal', g.symPuteal, (v) => g = g.copyWith(symPuteal: v)),
                const Divider(),
                Text('Spiel', style: Theme.of(context).textTheme.titleMedium),
                _seed('Spiel-Seed (Würfel)', spielSeedCtrl, (v) => spielSeed = v),
                Text('Spieler', style: Theme.of(context).textTheme.titleMedium),
                Row(children: [
                  const Text('Spielerzahl: '),
                  DropdownButton<int>(
                    value: spielerzahl,
                    items: [
                      for (final e in _spielerText.entries)
                        DropdownMenuItem(value: e.key, child: Text(e.value)),
                    ],
                    onChanged: (v) => setState(() => spielerzahl = v!),
                  ),
                ]),
                if (spielerzahl > 1) ...[
                  const Text('Wer zuerst eine seiner Basen voll hat, gewinnt.',
                      style: TextStyle(fontSize: 12, color: Colors.black54)),
                  Wrap(spacing: 16, children: [
                    for (var k = 0; k < spielerzahl; k++)
                      Row(mainAxisSize: MainAxisSize.min, children: [
                        Text('Spieler ${String.fromCharCode(65 + k)}: '),
                        DropdownButton<int>(
                          value: spielerTyp[k],
                          items: [
                            const DropdownMenuItem(value: -1, child: Text('Mensch')),
                            for (var i = 0; i < widget.profilNamen.length; i++)
                              DropdownMenuItem(value: i, child: Text('Bot ${widget.profilNamen[i]}')),
                          ],
                          onChanged: (v) => setState(() => spielerTyp[k] = v!),
                        ),
                      ]),
                  ]),
                ],
                const Divider(),
                Text('Schalter', style: Theme.of(context).textTheme.titleMedium),
                SwitchListTile(
                  title: const Text('Figuren mit möglichem Zug blau umranden'),
                  value: s.figurenMarkieren,
                  onChanged: (v) => setState(() => s = s.copyWith(figurenMarkieren: v)),
                ),
                SwitchListTile(
                  title: const Text('Verfügbare Würfel blau umranden'),
                  value: s.wuerfelMarkieren,
                  onChanged: (v) => setState(() => s = s.copyWith(wuerfelMarkieren: v)),
                ),
                SwitchListTile(
                  title: const Text('Erlaubte Zielfelder blau markieren'),
                  value: s.zielfelderMarkieren,
                  onChanged: (v) => setState(() => s = s.copyWith(zielfelderMarkieren: v)),
                ),
                SwitchListTile(
                  title: const Text('Leer (B): auf ein beliebiges Nachbarfeld, auch Mauer und Fluss'),
                  subtitle: const Text('Feldfarbe egal; aus: Leer bleibt stehen und löst das Symbol aus'),
                  value: s.leerNachbarfeld,
                  onChanged: (v) => setState(() => s = s.copyWith(leerNachbarfeld: v)),
                ),
                SwitchListTile(
                  title: const Text('Leer (A): danach 2 Folgezüge mit derselben Figur'),
                  subtitle: const Text('jeder mit eigenem Würfel; ohne passenden Würfel verfällt er; Ketten erlaubt'),
                  value: s.leerFolgezuege,
                  onChanged: (v) => setState(() => s = s.copyWith(leerFolgezuege: v)),
                ),
                SwitchListTile(
                  title: const Text('Kein Würfel nehmbar: erst Rostra versetzen (E-131)'),
                  subtitle: const Text('aus: gleich Notregel (Würfel aus dem Beutel durchs Puteal)'),
                  value: s.notregelRostra,
                  onChanged: (v) => setState(() => s = s.copyWith(notregelRostra: v)),
                ),
                SwitchListTile(
                  title: const Text('Basen nur mit ihrer Zielfarbe'),
                  subtitle: const Text('aus: mit jeder Farbe'),
                  value: s.basisZielfarbe,
                  onChanged: (v) => setState(() => s = s.copyWith(basisZielfarbe: v)),
                ),
                SwitchListTile(
                  title: const Text('Figuren überspringen'),
                  value: s.ueberspringen,
                  onChanged: (v) => setState(() => s = s.copyWith(ueberspringen: v)),
                ),
                SwitchListTile(
                  title: const Text('Figuren dürfen Basis verlassen'),
                  value: s.basisVerlassen,
                  onChanged: (v) => setState(() => s = s.copyWith(basisVerlassen: v)),
                ),
                SwitchListTile(
                  title: const Text('Nachschub'),
                  subtitle: const Text('Figur erreicht Basis → bis zu 2 neue Figuren auf freie Startfelder'),
                  value: s.nachschub,
                  onChanged: (v) => setState(() => s = s.copyWith(nachschub: v)),
                ),
                SwitchListTile(
                  title: const Text('Rostra zeigt ihre Würfel'),
                  value: s.rostraWuerfelSichtbar,
                  onChanged: (v) => setState(() => s = s.copyWith(rostraWuerfelSichtbar: v)),
                ),
                SwitchListTile(
                  title: const Text('Rostra zeigt die Anzahl ihrer Würfel'),
                  value: s.rostraAnzahlSichtbar,
                  onChanged: (v) => setState(() => s = s.copyWith(rostraAnzahlSichtbar: v)),
                ),
                SwitchListTile(
                  title: const Text('Nummern auf den Figuren'),
                  value: s.figurNummern,
                  onChanged: (v) => setState(() => s = s.copyWith(figurNummern: v)),
                ),
                SwitchListTile(
                  title: const Text('8 Figuren'),
                  subtitle: const Text('Zielmarker (Solo ohne Nachschub): 2 statt 1 je Basis'),
                  value: s.anzahlFiguren == 8,
                  onChanged: (v) => setState(() => s = s.copyWith(anzahlFiguren: v ? 8 : 4)),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Abbrechen')),
          FilledButton(
            onPressed: () => Navigator.pop(context, (g, s, spielSeed, spielerzahl, spielerTyp)),
            child: const Text('Starten'),
          ),
        ],
      );
}
