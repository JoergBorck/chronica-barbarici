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

  /// Solo oder Mehrspieler. Je Sitzplatz: null = leer, -1 = Mensch, >= 0 = Bot-Profil.
  bool solo = true;
  List<int?> sitze = [-1, 0, 1, 2];

  /// 2 Spieler mit je 2 Stationes (E-132): A = Plätze 1+2, B = Plätze 3+4.
  bool zweiSpieler = false;

  /// E-131: Spieler wählt die Statio, auf die die Rostra versetzt wird.
  bool rostraNot = false;
  final List<BotProfil> profile = BotProfil.vorgaben();
  int botPauseMs = 700;
  final Random botRng = Random();
  bool botLaeuft = false;

  bool get botAmZug => !solo && (sitze[spiel.amZug] ?? -1) >= 0;
  String sitzName(int s) {
    final x = sitze[s];
    if (zweiSpieler && !solo) {
      final wer = s < 2 ? 'A' : 'B';
      if (x == null) return wer;
      return x < 0 ? '$wer Mensch' : '$wer Bot ${x < profile.length ? profile[x].name : ''}';
    }
    if (x == null) return 'leer';
    if (x < 0) return 'Mensch';
    return x < profile.length ? 'Bot ${profile[x].name}' : 'Bot';
  }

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
      plan: PlanGenerator.erzeuge(gen, schalter.anzahlFiguren),
      schalter: schalter,
      spielSeed: spielSeed,
      plaetze: solo || zweiSpieler ? null : [for (final x in sitze) x != null],
      besitzer: !solo && zweiSpieler ? const [0, 0, 2, 2] : null,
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
      final x = sitze[spiel.amZug]!;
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
          : 'Spieler ${spiel.sieger! + 1} (${sitzName(spiel.sieger!)}) gewinnt nach ${spiel.statistik.zugzahl} Zügen.';
    }
    final wer = spiel.solo ? '' : 'Spieler ${spiel.amZug + 1} (${sitzName(spiel.amZug)}): ';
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
      return 'Zielfeld wählen (markiert). Eigenes Feld = leere Seite, löst das Symbol aus.';
    }
    final sym = spiel.plan.at(ziel!).symbol;
    return 'Würfel wählen für $ziel'
        '${sym == null ? '' : ' (Symbol ${sym.name_})'}.';
  }

  // ---------------------------------------------------------------- Aufbau der Seite

  @override
  Widget build(BuildContext context) {
    final zielfelder = figur == null || abwurf ? <Pos>{} : spiel.zielfelder(figur!);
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
        title: Text(solo
            ? 'Forum Aleae – Solo'
            : 'Forum Aleae – ${[for (var i = 0; i < 4; i++) if (sitze[i] != null && (!zweiSpieler || i.isEven)) sitzName(i)].join(' · ')}'),
        actions: [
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
      body: SingleChildScrollView(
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
                  ),
                  const SizedBox(height: 8),
                  _legende(),
                ],
              ),
              const SizedBox(width: 20),
              SizedBox(
                width: 500,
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
                      botPlaetze: solo
                          ? const {}
                          : {for (var i = 0; i < 4; i++) if ((sitze[i] ?? -1) >= 0) i},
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
      spieler: [for (var i = 0; i < 4; i++) if (sitze[i] != null && (!zweiSpieler || i.isEven)) sitzName(i)]
          .join(' · '),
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
      for (var i = 0; i < 4; i++) {
        final x = sitze[i];
        if (x != null && x >= profile.length) sitze[i] = 0;
      }
    });
  }

  Future<void> _einstellungen() async {
    final erg = await showDialog<(GeneratorParameter, Schalter, int, bool, List<int?>, bool)>(
      context: context,
      builder: (c) => _EinstellungenDialog(
        gen: gen,
        schalter: schalter,
        spielSeed: spielSeed,
        solo: solo,
        sitze: sitze,
        zweiSpieler: zweiSpieler,
        profilNamen: [for (final p in profile) p.name],
      ),
    );
    if (erg == null) return;
    setState(() {
      gen = erg.$1;
      schalter = erg.$2;
      spielSeed = erg.$3;
      solo = erg.$4;
      sitze = erg.$5;
      zweiSpieler = erg.$6;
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
    required this.solo,
    required this.sitze,
    required this.zweiSpieler,
    required this.profilNamen,
  });
  final GeneratorParameter gen;
  final Schalter schalter;
  final int spielSeed;
  final bool solo;
  final List<int?> sitze;
  final bool zweiSpieler;
  final List<String> profilNamen;

  @override
  State<_EinstellungenDialog> createState() => _EinstellungenDialogState();
}

class _EinstellungenDialogState extends State<_EinstellungenDialog> {
  late GeneratorParameter g = widget.gen;
  late Schalter s = widget.schalter;
  late int spielSeed = widget.spielSeed;
  late bool solo = widget.solo;
  late final List<int?> sitze = [...widget.sitze];
  late bool zweiSpieler = widget.zweiSpieler;

  int get besetzt => zweiSpieler ? 4 : sitze.whereType<int>().length;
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
                  ChoiceChip(
                    label: const Text('Solo'),
                    selected: solo,
                    onSelected: (_) => setState(() => solo = true),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('Mehrspieler (wer zuerst seine Basis voll hat, gewinnt)'),
                    selected: !solo,
                    onSelected: (_) => setState(() => solo = false),
                  ),
                ]),
                if (!solo)
                  CheckboxListTile(
                    title: const Text('2 Spieler mit je 2 Stationes (A: Plätze 1+2, B: 3+4, E-132)'),
                    value: zweiSpieler,
                    onChanged: (v) => setState(() {
                      zweiSpieler = v!;
                      if (zweiSpieler) {
                        sitze[0] ??= -1;
                        sitze[2] ??= 0;
                      }
                    }),
                  ),
                if (!solo)
                  Wrap(spacing: 16, children: [
                    for (var k = 0; k < 4; k++)
                      if (!zweiSpieler || k.isEven)
                      Row(mainAxisSize: MainAxisSize.min, children: [
                        Text(zweiSpieler ? 'Spieler ${k == 0 ? 'A' : 'B'}: ' : 'Platz ${k + 1}: '),
                        DropdownButton<int?>(
                          value: sitze[k],
                          items: [
                            if (!zweiSpieler) const DropdownMenuItem(value: null, child: Text('leer')),
                            const DropdownMenuItem(value: -1, child: Text('Mensch')),
                            for (var i = 0; i < widget.profilNamen.length; i++)
                              DropdownMenuItem(value: i, child: Text('Bot ${widget.profilNamen[i]}')),
                          ],
                          onChanged: (v) => setState(() => sitze[k] = v),
                        ),
                      ]),
                  ]),
                if (!solo && besetzt < 2)
                  const Text('Mindestens zwei Plätze besetzen.', style: TextStyle(color: Colors.red)),
                if (!solo && besetzt < 4)
                  const Text(
                      'Achtung: Mit leeren Plätzen sortiert die Farbregel die Würfel – das Spiel kann festlaufen.',
                      style: TextStyle(fontSize: 12, color: Colors.black54)),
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
            onPressed: !solo && besetzt < 2
                ? null
                : () {
                    if (zweiSpieler) {
                      sitze[1] = sitze[0];
                      sitze[3] = sitze[2];
                    }
                    Navigator.pop(context, (g, s, spielSeed, solo, sitze, zweiSpieler));
                  },
            child: const Text('Starten'),
          ),
        ],
      );
}
