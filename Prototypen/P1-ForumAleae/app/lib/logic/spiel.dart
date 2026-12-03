/// Spielablauf Solo (Spielregel P1, Abschnitt „Solo“).
library;

import 'dart:math';

import 'einstellungen.dart';
import 'model.dart';
import 'plan.dart';
import 'statistik.dart';

/// Ein Zug: Figur auf ein Zielfeld mit einem Würfel aus einer Quelle.
/// Bei der leeren Seite ist das Zielfeld das Feld, auf dem die Figur steht.
class Zug {
  const Zug(this.figur, this.ziel, this.quelle, this.wuerfelId, {this.rostraZiel});
  final int figur;
  final Pos ziel;
  final Quelle quelle;
  final int wuerfelId;

  /// Neue Statio der Rostra, falls das Symbol Rostra ausgelöst wird.
  final int? rostraZiel;
}

/// Ein für einen Zug wählbarer Würfel.
class Option {
  const Option(this.quelle, this.wuerfel);
  final Quelle quelle;
  final Wuerfel wuerfel;
}

class Spiel {
  /// [plaetze]: null = Solo (ein Spieler spielt reihum von allen 4 Sitzplätzen).
  /// Sonst je Sitzplatz true = besetzt, false = leer (Statio wird benutzt, Basis gehört niemandem).
  /// [besitzer]: Spieler je Sitzplatz (−1 = leer); ersetzt [plaetze]. Gleiche Nummer = derselbe
  /// Spieler (2 Spieler mit je 2 Stationes, E-132).
  Spiel({
    required this.plan,
    this.schalter = const Schalter(),
    int spielSeed = 1,
    List<bool>? plaetze,
    List<int>? besitzer,
    int startSitz = 0,
    this.wuerfelJeFarbe = 10,
  })  : rng = Random(spielSeed),
        amZug = startSitz,
        stationes = plan.basen,
        besitzer = besitzer ??
            [for (var i = 0; i < plan.basen; i++) (plaetze == null || plaetze[i]) ? i : -1],
        plaetze = besitzer != null
            ? [for (final b in besitzer) b >= 0]
            : (plaetze ?? List.filled(plan.basen, true)),
        solo = plaetze == null && besitzer == null {
    _aufbau();
  }

  /// Anzahl der Stationes (= Sitzplätze = Basen): 4, 5 oder 6.
  final int stationes;
  final int wuerfelJeFarbe;
  static const int wuerfelJeStatio = 3;
  static const int wuerfelImComitium = 6;

  final Plan plan;
  final Schalter schalter;
  final Random rng;
  final List<bool> plaetze;
  final List<int> besitzer;
  final bool solo;

  /// Gehört Basis [b] dem Spieler am Zug? (Solo: nur die Basis am Solo-Marker.)
  bool eigeneBasis(int b) =>
      solo ? b == amZug : besitzer[b] >= 0 && besitzer[b] == besitzer[amZug];

  /// Ist Sitzplatz [s] ein Gegner des Spielers an Platz [ich]?
  bool gegner(int ich, int s) => !solo && besitzer[s] >= 0 && besitzer[s] != besitzer[ich];

  /// Gewinner (Sitzplatz) im Mehrspieler-Spiel.
  int? sieger;

  final List<Wuerfel> beutel = [];
  late final List<List<Wuerfel>> statio = List.generate(stationes, (_) => []);
  final List<Wuerfel> comitium = [];
  int rostra = 0;
  /// Sitzplatz am Zug (im Solo: der Solo-Marker).
  int amZug;
  final List<Pos> figuren = [];

  /// Zielmarker je Basis; true = schwarz.
  late final List<List<bool>> zielmarker = List.generate(stationes, (_) => []);

  late final Statistik statistik = Statistik(stationes);
  final List<String> log = [];

  bool beendet = false;

  /// Laufende Zugnummer (1, 2, …).
  int zugNr = 1;

  /// E-047: in diesem Zug schon ein Würfel aus dem Beutel durchs Puteal gezogen.
  bool putealGezogen = false;

  /// Notregel in diesem Zug ausgeführt; der gezogene Würfel (oder null, wenn der Beutel leer war).
  bool notregelAktiv = false;
  int? notWuerfelId;

  /// Variante: In diesem Zug ist die Rostra schon per Notregel weitergerückt.
  bool rostraGerueckt = false;

  /// Variante A: noch ausstehende Folgezüge und die Figur, mit der sie gemacht werden.
  int folgezuege = 0;
  int? folgeFigur;

  // ---------------------------------------------------------------- Aufbau

  /// Zielmarker gibt es nur im Solo ohne Nachschub; sonst gilt „Basis voll“.
  bool get mitZielmarkern => solo && !schalter.nachschub;

  static final int basisGroesse = Plan.basis0.length;

  int figurenInBasis(int b) => figuren.where((p) => basisVon(p) == b).length;
  /// Figuren, mit denen Basis [b] voll ist: alle Felder – 3, bei Farbbasen 4
  /// (Autor, 01.12., nach Simulation B9: mit 3 von 4 war die Farbbasis zu stark).
  int basisGroesseVon(int b) => plan.basisFelderVon(b).length;
  bool basisVoll(int b) => figurenInBasis(b) >= basisGroesseVon(b);

  void _aufbau() {
    if (!plaetze[amZug]) amZug = naechster(amZug);
    rostra = amZug;
    var id = 0;
    for (final f in Farbe.values) {
      for (var i = 0; i < wuerfelJeFarbe; i++) {
        beutel.add(Wuerfel(id++, f, Seite.leer));
      }
    }
    beutel.shuffle(rng);
    for (var s = 0; s < stationes; s++) {
      if (s == rostra) continue;
      for (var i = 0; i < wuerfelJeStatio; i++) {
        statio[s].add(_werfen(beutel.removeLast()));
      }
    }
    for (var i = 0; i < wuerfelImComitium; i++) {
      comitium.add(_werfen(beutel.removeLast()));
    }
    figuren.addAll(Plan.startFelder(schalter.anzahlFiguren));
    if (mitZielmarkern) {
      for (var b = 0; b < stationes; b++) {
        zielmarker[b].add(false);
        if (schalter.anzahlFiguren == 8) zielmarker[b].add(true);
      }
    }
    statistik.comitium.add(comitium.length);
    statistik.beutel.add(beutel.length);
    _zugBeginn();
  }

  Wuerfel _werfen(Wuerfel w) {
    w.seite = Seite.values[rng.nextInt(Seite.values.length)];
    return w;
  }

  // ---------------------------------------------------------------- Regeln

  /// Farbregel: Weiß vor dir, Grün von rechts, Rot von links, Gelb gegenüber.
  /// Sitzplätze im Uhrzeigersinn; links von Platz s sitzt s+1.
  /// Bei [n] = 5 oder 6 (Annahme, BL-076): „gegenüber“ = n ÷ 2 Plätze weiter.
  static int statioFuer(Farbe f, int sitz, [int n = 4]) => switch (f) {
        Farbe.weiss => sitz,
        Farbe.rot => (sitz + 1) % n,
        Farbe.gelb => (sitz + n ~/ 2) % n,
        Farbe.gruen => (sitz + n - 1) % n,
      };

  /// Darf der Spieler an Platz [sitz] einen Würfel der Farbe [f] von Statio [statio] nehmen?
  /// Abstand d = Statio − Platz (im Uhrzeigersinn): Weiß d = 0, Rot d = 1 (links), Grün d = n − 1
  /// (rechts), Gelb gegenüber: bei 4 d = 2, bei 6 d = 3, bei 5 beide oberen (d = 2 und 3).
  /// Bei 6 Spielern sind d = 2 und 4 farblos (Autor 02.12., noch offen).
  static bool darfNehmen(Farbe f, int sitz, int statio, int n) {
    final d = (statio - sitz + n) % n;
    return switch (f) {
      Farbe.weiss => d == 0,
      Farbe.rot => d == 1,
      Farbe.gruen => d == n - 1,
      Farbe.gelb => n == 5 ? (d == 2 || d == 3) : d == n ~/ 2,
    };
  }

  bool _darf(Farbe f, int sitz, int statio) => darfNehmen(f, sitz, statio, stationes);

  /// Darf der Spieler an [sitz] – mit allen seinen Plätzen (E-132) – einen Würfel der Farbe [f]
  /// von Statio [statio] nehmen, sobald die Rostra nicht mehr darauf steht? (Bewertung für Bots)
  bool darfVonStatio(int sitz, Farbe f, int statio) =>
      eigenePlaetze(sitz).any((p) => _darf(f, p, statio));

  /// Farbe einer Basis (für Zielmarker und den Schalter „nur Zielfarbe“).
  static Farbe basisFarbe(int b) => Farbe.values[b % 4];

  /// Kennung der Basis auf dem Plan: Solo die Nummer, sonst der Buchstabe ihres Spielers.
  String basisKennung(int b) {
    if (solo) return '${b + 1}';
    final a = plan.anordnung;
    return String.fromCharCode(65 + a.spieler.indexOf(a.besitzer[b]));
  }

  /// Würfel, die der Spieler am Solo-Marker nach der Farbregel nehmen darf.
  /// Bei 2 Spielern (E-132) gilt die Farbregel von beiden Plätzen des Spielers gleichzeitig.
  List<Option> erreichbarNachFarbregel() {
    final eigene = eigenePlaetze(amZug);
    return [
      for (var s = 0; s < stationes; s++)
        if (s != rostra)
          for (final w in statio[s])
            if (eigene.any((p) => _darf(w.farbe, p, s))) Option(AusStatio(s), w),
    ];
  }

  /// Sitzplätze, die demselben Spieler gehören wie [sitz] (Solo und 4 Spieler: nur [sitz]).
  List<int> eigenePlaetze(int sitz) => solo
      ? [sitz]
      : [
          for (var p = 0; p < stationes; p++)
            if (besitzer[p] == besitzer[sitz]) p,
        ];

  /// Farben, die der Spieler am Zug von Statio [s] nehmen darf.
  List<Farbe> farbenVon(int s) => [
        for (final f in Farbe.values)
          if (eigenePlaetze(amZug).any((p) => _darf(f, p, s))) f,
      ];

  bool get notregelNoetig =>
      !beendet && folgezuege == 0 && !notregelAktiv && erreichbarNachFarbregel().isEmpty;

  int? figurAuf(Pos p) {
    final i = figuren.indexOf(p);
    return i < 0 ? null : i;
  }

  int? basisVon(Pos p) => plan.at(p).basis;

  /// Variante B: leerer Würfel auf ein Nachbarfeld – Feldfarbe egal.
  bool _leerNachbar(int figur, Pos ziel, Seite seite) =>
      seite == Seite.leer && schalter.leerNachbarfeld && ziel != figuren[figur];

  bool farbePasst(Pos ziel, Farbe f) {
    final feld = plan.at(ziel);
    // Farbbasis: jedes Feld nur mit seiner Farbe.
    if (feld.basis != null && feld.farben.isNotEmpty) return feld.farben.contains(f);
    if (feld.basis != null) return !schalter.basisZielfarbe || f == basisFarbe(feld.basis!);
    if (feld.art == FeldArt.violett) return true;
    return feld.farben.contains(f);
  }

  bool bewegungPasst(int figur, Pos ziel, Seite seite) {
    final von = figuren[figur];
    // Figuren in einer Basis darf nur der Spieler dieser Basis bewegen.
    final vonBasis = basisVon(von);
    if (vonBasis != null && !eigeneBasis(vonBasis)) return false;
    if (seite == Seite.leer) {
      if (ziel == von) return true;
      if (!schalter.leerNachbarfeld) return false;
      // Variante B: ein Feld in beliebige Richtung, auch auf Mauer und Fluss.
      if (max((ziel.r - von.r).abs(), (ziel.c - von.c).abs()) != 1) return false;
      if (!schalter.basisVerlassen && vonBasis != null) return false;
      final b = basisVon(ziel);
      if (b != null && !eigeneBasis(b)) return false;
      return figurAuf(ziel) == null;
    }
    if (ziel == von) return false;
    if (!schalter.basisVerlassen && vonBasis != null) return false;
    final linie = Plan.linie(von, ziel);
    if (linie == null || linie.diagonal != seite.diagonal) return false;
    final zielFeld = plan.at(ziel);
    // Keine Figur auf eine fremde Basis.
    if (zielFeld.basis != null && !eigeneBasis(zielFeld.basis!)) return false;
    final weiteOk = linie.weite == seite.weite ||
        (zielFeld.art == FeldArt.violett && linie.weite < seite.weite);
    if (!weiteOk) return false;
    if (!zielFeld.betretbar || figurAuf(ziel) != null) return false;
    for (final p in linie.zwischen) {
      if (plan.at(p).art == FeldArt.mauer) return false;
      if (!schalter.ueberspringen && figurAuf(p) != null) return false;
    }
    return true;
  }

  /// Darf für einen Zug auf [ziel] aus dem Comitium genommen werden?
  bool comitiumErlaubt(Pos ziel) => plan.at(ziel).symbol == Symbol.comitium;

  /// Würfel, die nach der Farbregel für [sitz] erreichbar wären – mit gedachter Rostra und
  /// ohne den Würfel [ohneId] (Bewertung für Bots).
  int erreichbarAnzahl(int sitz, {int? ohneId, int? rostraBei}) {
    final r = rostraBei ?? rostra;
    final eigene = eigenePlaetze(sitz);
    var n = 0;
    for (var s = 0; s < stationes; s++) {
      if (s == r) continue;
      for (final w in statio[s]) {
        if (w.id != ohneId && eigene.any((p) => _darf(w.farbe, p, s))) n++;
      }
    }
    return n;
  }

  /// Nächster besetzter Sitzplatz nach [sitz], der einem anderen Spieler gehört
  /// (bei 2 Spielern also im Wechsel A, B, A, B). Im Solo: einfach der nächste Platz.
  int naechster(int sitz) {
    var s = (sitz + 1) % stationes;
    for (var i = 0; i < stationes; i++) {
      if (plaetze[s] && (solo || besitzer[s] != besitzer[sitz])) return s;
      s = (s + 1) % stationes;
    }
    return sitz;
  }

  /// Alle Ziele mit ihren Würfeln für [figur] – schnell, ohne alle 144 Felder zu prüfen.
  Map<Pos, List<Option>> zieleMitOptionen(int figur) {
    final erg = <Pos, List<Option>>{};
    if (beendet) return erg;
    if (folgezuege > 0 && figur != folgeFigur) return erg;
    final List<Option> kandidaten;
    if (notregelAktiv) {
      kandidaten = [
        for (final w in comitium)
          if (notWuerfelId == null || w.id == notWuerfelId) Option(const AusComitium(), w),
      ];
    } else {
      kandidaten = [
        if (!putealGezogen) ...erreichbarNachFarbregel(),
        for (final w in comitium) Option(const AusComitium(), w),
      ];
    }
    const gerade = [Pos(-1, 0), Pos(1, 0), Pos(0, -1), Pos(0, 1)];
    const diag = [Pos(-1, -1), Pos(-1, 1), Pos(1, -1), Pos(1, 1)];
    final von = figuren[figur];
    for (final o in kandidaten) {
      final seite = o.wuerfel.seite;
      final ziele = <Pos>[
        if (seite == Seite.leer) von,
        if (seite == Seite.leer && schalter.leerNachbarfeld) ...[
          for (final d in gerade) von + d,
          for (final d in diag) von + d,
        ],
        if (seite != Seite.leer)
          for (final d in seite.diagonal ? diag : gerade)
            for (var k = 1; k <= seite.weite; k++) von + d * k,
      ];
      for (final z in ziele) {
        if (!Plan.inside(z)) continue;
        if (o.quelle is AusComitium && !notregelAktiv && !comitiumErlaubt(z)) continue;
        if ((_leerNachbar(figur, z, seite) || farbePasst(z, o.wuerfel.farbe)) &&
            bewegungPasst(figur, z, seite)) {
          (erg[z] ??= []).add(o);
        }
      }
    }
    return erg;
  }

  /// Alle Würfel, mit denen [figur] auf [ziel] ziehen darf.
  List<Option> optionen(int figur, Pos ziel) {
    if (beendet) return [];
    if (folgezuege > 0 && figur != folgeFigur) return [];
    final List<Option> kandidaten;
    if (notregelAktiv) {
      kandidaten = [
        for (final w in comitium)
          if (notWuerfelId == null || w.id == notWuerfelId) Option(const AusComitium(), w),
      ];
    } else {
      kandidaten = [
        if (!putealGezogen) ...erreichbarNachFarbregel(),
        if (comitiumErlaubt(ziel))
          for (final w in comitium) Option(const AusComitium(), w),
      ];
    }
    return [
      for (final o in kandidaten)
        if ((_leerNachbar(figur, ziel, o.wuerfel.seite) || farbePasst(ziel, o.wuerfel.farbe)) &&
            bewegungPasst(figur, ziel, o.wuerfel.seite))
          o,
    ];
  }

  /// Felder, auf die [figur] in diesem Zug ziehen kann (inkl. eigenem Feld bei leerer Seite).
  Set<Pos> zielfelder(int figur) => zieleMitOptionen(figur).keys.toSet();

  /// Würfel, die statt eines Zugs in die Rostra geworfen werden dürfen (E-044).
  List<Option> abwurfOptionen() {
    if (beendet || folgezuege > 0) return [];
    if (notregelAktiv) {
      return [
        for (final w in comitium)
          if (notWuerfelId == null || w.id == notWuerfelId) Option(const AusComitium(), w),
      ];
    }
    return erreichbarNachFarbregel();
  }

  /// Wird bei diesem Zug das Symbol Rostra ausgelöst (dann muss [Zug.rostraZiel] gesetzt sein)?
  bool loestRostraAus(Pos ziel) => plan.at(ziel).symbol == Symbol.rostra;

  /// E-047: Darf jetzt ein Würfel aus dem Beutel durch das Puteal ins Comitium?
  bool putealMoeglich(Pos ziel) =>
      !beendet && !notregelAktiv && !putealGezogen && beutel.isNotEmpty && comitiumErlaubt(ziel);

  // ---------------------------------------------------------------- Handlungen

  /// E-047: Würfel aus dem Beutel durch das Puteal ins Comitium; danach nur noch aus dem Comitium.
  Wuerfel putealVorZug(Pos ziel) {
    if (!putealMoeglich(ziel)) throw StateError('Puteal jetzt nicht erlaubt');
    putealGezogen = true;
    statistik.putealVorZug++;
    final w = _insComitium()!;
    _log('Puteal: $w ins Comitium (für $ziel)');
    return w;
  }

  /// E-131: Kein Würfel nehmbar → zuerst darf die Rostra auf eine beliebige Statio.
  bool get rostraVersetzenMoeglich =>
      schalter.notregelRostra && !rostraGerueckt && notregelNoetig;

  void rostraVersetzen(int ziel) {
    if (!rostraVersetzenMoeglich) throw StateError('Rostra versetzen nicht erlaubt');
    if (ziel == rostra) throw StateError('Rostra steht schon dort');
    rostraGerueckt = true;
    statistik.notregelRostra++;
    _log('Kein Würfel nehmbar: Rostra von Statio ${rostra + 1} auf ${ziel + 1}');
    rostra = ziel;
  }

  /// Notregel: kein Würfel nach Farbregel erreichbar.
  void notregel() {
    if (!notregelNoetig) throw StateError('Notregel nicht nötig');
    if (rostraVersetzenMoeglich) throw StateError('Erst die Rostra versetzen (E-131)');
    statistik.notregel++;
    notregelAktiv = true;
    final w = _insComitium();
    notWuerfelId = w?.id;
    if (w != null) {
      _log('Notregel: $w aus dem Beutel durchs Puteal');
    } else if (comitium.isNotEmpty) {
      _log('Notregel: Beutel leer – beliebiger Würfel aus dem Comitium');
    } else {
      statistik.stillstand++;
      _log('Notregel: Beutel und Comitium leer – Zug verfällt');
      _zugEnde();
    }
  }

  void ziehen(Zug z) {
    final opt = optionen(z.figur, z.ziel)
        .where((o) => o.quelle == z.quelle && o.wuerfel.id == z.wuerfelId);
    if (opt.isEmpty) throw StateError('Zug nicht erlaubt');
    if (loestRostraAus(z.ziel) && z.rostraZiel == null) {
      throw StateError('Ziel der Rostra fehlt');
    }
    if (folgezuege > 0) {
      folgezuege--;
      statistik.folgeGezogen++;
    }
    final w = _entnehmen(z.quelle, z.wuerfelId);
    final von = figuren[z.figur];
    final warInBasis = basisVon(von) != null;
    figuren[z.figur] = z.ziel;
    statistik.zuege++;
    if (w.seite == Seite.leer && z.ziel != von) {
      statistik.leerNachbar++;
      final art = plan.at(z.ziel).art;
      if (art == FeldArt.mauer || art == FeldArt.fluss) statistik.leerMauerFluss++;
    }
    statistik.seiteZug[w.seite] = statistik.seiteZug[w.seite]! + 1;
    if (z.quelle is AusComitium) statistik.ausComitium++;
    _log('Figur ${z.figur + 1}: $von → ${z.ziel} mit $w aus ${z.quelle}');

    switch (plan.at(z.ziel).symbol) {
      case Symbol.rostra:
        _log('Symbol Rostra: Statio ${rostra + 1} → ${z.rostraZiel! + 1}');
        if (z.rostraZiel != rostra) statistik.rostraVersetzt++;
        rostra = z.rostraZiel!;
      case Symbol.puteal:
        statistik.symbolPuteal++;
        final p = _insComitium();
        _log(p == null ? 'Symbol Puteal: Beutel leer' : 'Symbol Puteal: $p ins Comitium');
      case Symbol.comitium:
      case null:
        break;
    }

    if (!warInBasis && basisVon(z.ziel) != null) {
      if (mitZielmarkern) _zielwechsel();
      if (schalter.nachschub) _nachschub();
    }
    _inDieRostra(w);
    if (_zielErreicht()) {
      beendet = true;
      _log(solo ? 'Ziel erreicht nach $zugNr Zügen' : 'Spieler ${amZug + 1} gewinnt nach $zugNr Zügen');
    }
    if (!beendet && w.seite == Seite.leer && schalter.leerFolgezuege) {
      folgezuege += 2;
      folgeFigur = z.figur;
      statistik.folgeGewaehrt += 2;
      _log('Leer: 2 Folgezüge mit Figur ${z.figur + 1}');
    }
    _weiterOderEnde();
  }

  /// Variante A: Folgezug freiwillig auslassen.
  void folgeAuslassen() {
    if (folgezuege == 0) throw StateError('Kein Folgezug offen');
    folgezuege--;
    statistik.folgeAusgelassen++;
    _log('Folgezug ausgelassen');
    _weiterOderEnde();
  }

  /// Nach einem Zug: Folgezüge vorbereiten (ohne passenden Würfel verfallen sie) oder Zug beenden.
  void _weiterOderEnde() {
    if (beendet) folgezuege = 0;
    putealGezogen = false;
    notregelAktiv = false;
    notWuerfelId = null;
    while (folgezuege > 0 && zieleMitOptionen(folgeFigur!).isEmpty) {
      folgezuege--;
      statistik.folgeVerfallen++;
      _log('Folgezug verfällt: kein passender Würfel');
    }
    if (folgezuege > 0) return;
    folgeFigur = null;
    _zugEnde();
  }

  /// E-044: Würfel nach Farbregel nehmen und in die Rostra werfen.
  void abwerfen(Quelle q, int wuerfelId) {
    if (!abwurfOptionen().any((o) => o.quelle == q && o.wuerfel.id == wuerfelId)) {
      throw StateError('Abwurf nicht erlaubt');
    }
    final w = _entnehmen(q, wuerfelId);
    statistik.abwuerfe++;
    statistik.seiteAbwurf[w.seite] = statistik.seiteAbwurf[w.seite]! + 1;
    _log('Abwurf: $w aus $q in die Rostra');
    _inDieRostra(w);
    _zugEnde();
  }

  // ---------------------------------------------------------------- intern

  Wuerfel _entnehmen(Quelle q, int id) {
    final liste = switch (q) {
      AusStatio(:final statio) => this.statio[statio],
      AusComitium() => comitium,
    };
    final i = liste.indexWhere((w) => w.id == id);
    return liste.removeAt(i);
  }

  Wuerfel? _insComitium() {
    if (beutel.isEmpty) return null;
    final w = _werfen(beutel.removeAt(rng.nextInt(beutel.length)));
    comitium.add(w);
    return w;
  }

  void _inDieRostra(Wuerfel w) {
    _werfen(w);
    statio[rostra].add(w);
    _log('  Rostra: $w landet auf Statio ${rostra + 1}');
  }

  /// Solo-Zielwechsel: zwei Würfe mit einem Würfel aus dem Beutel.
  /// I, II, III, V = Basis 1–4; leer und X = keine Änderung.
  void _zielwechsel() {
    if (beutel.isEmpty) {
      statistik.zielwechselOhneWirkung++;
      _log('Zielwechsel: Beutel leer');
      return;
    }
    final w = beutel[rng.nextInt(beutel.length)];
    int? basis(Seite s) => switch (s) {
          Seite.i => 0,
          Seite.ii => 1,
          Seite.iii => 2,
          Seite.v => 3,
          _ => null,
        };
    final s1 = _werfen(w).seite;
    final s2 = _werfen(w).seite;
    final von = basis(s1), nach = basis(s2);
    final text = 'Zielwechsel: ${s1.zeichen} / ${s2.zeichen}';
    if (von == null || nach == null || von == nach || zielmarker[von].isEmpty ||
        zielmarker[nach].length >= Plan.basis0.length) {
      statistik.zielwechselOhneWirkung++;
      _log('$text – keine Änderung');
      return;
    }
    final i = zielmarker[von].contains(true) ? zielmarker[von].indexOf(true) : 0;
    final m = zielmarker[von].removeAt(i);
    zielmarker[nach].add(m);
    statistik.zielwechselMitWirkung++;
    _log('$text – ${m ? 'schwarzer' : 'farbiger'} Zielmarker von Basis ${von + 1} nach ${nach + 1}');
  }

  /// Bis zu 2 neue Figuren auf freie Startfelder.
  void _nachschub() {
    final frei = Plan.startFelder(schalter.anzahlFiguren)
        .where((p) => figurAuf(p) == null)
        .take(2)
        .toList();
    for (final p in frei) {
      figuren.add(p);
      statistik.nachschub++;
    }
    _log(frei.isEmpty
        ? 'Nachschub: kein Startfeld frei'
        : 'Nachschub: ${frei.length} neue Figur(en) auf ${frei.join(', ')}');
  }

  /// Solo mit Nachschub: alle Basen voll. Solo ohne Nachschub: Zielmarker erfüllt.
  /// Mehrspieler: Wer zuerst seine Basis voll hat, gewinnt.
  bool _zielErreicht() {
    if (!solo) {
      for (var b = 0; b < stationes; b++) {
        if (eigeneBasis(b) && basisVoll(b)) sieger = amZug;
      }
      return sieger != null;
    }
    if (!mitZielmarkern) {
      return [for (var b = 0; b < stationes; b++) basisVoll(b)].every((v) => v);
    }
    for (var b = 0; b < stationes; b++) {
      final n = figuren.where((p) => basisVon(p) == b).length;
      if (n != zielmarker[b].length) return false;
    }
    return true;
  }

  void _zugBeginn() {
    if (beendet) return;
    var leer = false;
    for (var s = 0; s < stationes; s++) {
      if (s != rostra && statio[s].isEmpty) {
        statistik.statioLeer[s]++;
        leer = true;
      }
    }
    if (leer) statistik.zuegeMitLeererStatio++;
    statistik.erreichbar.add(erreichbarNachFarbregel().length);
  }

  void _zugEnde() {
    statistik.comitium.add(comitium.length);
    statistik.beutel.add(beutel.length);
    if (!beendet) zugNr++;
    amZug = naechster(amZug);
    putealGezogen = false;
    rostraGerueckt = false;
    notregelAktiv = false;
    notWuerfelId = null;
    _zugBeginn();
  }

  void _log(String s) => log.add('$zugNr. $s');
}
