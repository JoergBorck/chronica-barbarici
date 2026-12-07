/// Schalter für die offenen [?] der Spielregel und Parameter des Plan-Generators.
library;

class Schalter {
  const Schalter({
    this.basisZielfarbe = false,
    this.ueberspringen = true,
    this.basisVerlassen = false,
    this.anzahlFiguren = 4,
    this.rostraWuerfelSichtbar = false,
    this.rostraAnzahlSichtbar = false,
    this.nachschub = true,
    this.figurNummern = false,
    this.figurenMarkieren = true,
    this.wuerfelMarkieren = true,
    this.zielfelderMarkieren = true,
    this.notregelRostra = true,
    this.leerFolgezuege = false,
    this.leerNachbarfeld = true,
  });

  /// false: Basen mit jeder Farbe erreichbar. true: nur mit der Farbe der Basis.
  final bool basisZielfarbe;

  /// Figuren dürfen übersprungen werden.
  final bool ueberspringen;

  /// Figuren dürfen eine Basis wieder verlassen (Solo).
  final bool basisVerlassen;

  /// 4 oder 8.
  final int anzahlFiguren;

  /// Würfel unter der Rostra sichtbar (Anzeige).
  final bool rostraWuerfelSichtbar;

  /// Anzahl der Würfel unter der Rostra sichtbar (Anzeige).
  final bool rostraAnzahlSichtbar;

  /// Kommt eine Figur in eine Basis, werden bis zu 2 neue Figuren auf freie Startfelder gesetzt.
  final bool nachschub;

  /// Nummern auf den Figuren anzeigen.
  final bool figurNummern;

  /// Figuren, für die es einen passenden Würfel gibt, blau umranden.
  final bool figurenMarkieren;

  /// Verfügbare Würfel (Farbregel) blau umranden.
  final bool wuerfelMarkieren;

  /// Erlaubte Zielfelder der gewählten Figur blau markieren.
  final bool zielfelderMarkieren;

  /// E-131: Kein Würfel nehmbar → erst die Rostra auf eine beliebige Statio versetzen.
  final bool notregelRostra;

  /// Variante A: Nach einem Zug mit leerem Würfel folgen 2 Züge mit derselben Figur,
  /// jeder mit eigenem Würfel; ohne passenden Würfel verfällt der Folgezug. Ketten erlaubt.
  final bool leerFolgezuege;

  /// Variante B: Mit leerem Würfel auf ein beliebiges Nachbarfeld (8 Richtungen),
  /// auch Mauer und Fluss; Feldfarbe egal.
  final bool leerNachbarfeld;

  Schalter copyWith({
    bool? basisZielfarbe,
    bool? ueberspringen,
    bool? basisVerlassen,
    int? anzahlFiguren,
    bool? rostraWuerfelSichtbar,
    bool? rostraAnzahlSichtbar,
    bool? nachschub,
    bool? figurNummern,
    bool? figurenMarkieren,
    bool? wuerfelMarkieren,
    bool? zielfelderMarkieren,
    bool? notregelRostra,
    bool? leerFolgezuege,
    bool? leerNachbarfeld,
  }) =>
      Schalter(
        basisZielfarbe: basisZielfarbe ?? this.basisZielfarbe,
        ueberspringen: ueberspringen ?? this.ueberspringen,
        basisVerlassen: basisVerlassen ?? this.basisVerlassen,
        anzahlFiguren: anzahlFiguren ?? this.anzahlFiguren,
        rostraWuerfelSichtbar: rostraWuerfelSichtbar ?? this.rostraWuerfelSichtbar,
        rostraAnzahlSichtbar: rostraAnzahlSichtbar ?? this.rostraAnzahlSichtbar,
        nachschub: nachschub ?? this.nachschub,
        figurNummern: figurNummern ?? this.figurNummern,
        figurenMarkieren: figurenMarkieren ?? this.figurenMarkieren,
        wuerfelMarkieren: wuerfelMarkieren ?? this.wuerfelMarkieren,
        zielfelderMarkieren: zielfelderMarkieren ?? this.zielfelderMarkieren,
        notregelRostra: notregelRostra ?? this.notregelRostra,
        leerFolgezuege: leerFolgezuege ?? this.leerFolgezuege,
        leerNachbarfeld: leerNachbarfeld ?? this.leerNachbarfeld,
      );

  String beschreibung() => [
        'Basen: ${basisZielfarbe ? 'nur Zielfarbe' : 'jede Farbe'}',
        'Überspringen: ${ueberspringen ? 'ja' : 'nein'}',
        'Basis verlassen: ${basisVerlassen ? 'ja' : 'nein'}',
        'Figuren: $anzahlFiguren',
        'Nachschub: ${nachschub ? 'ja' : 'nein'}',
        'Kein Würfel: ${notregelRostra ? 'Rostra versetzen (E-131)' : 'nur Notregel'}',
        'Leer: ${[if (leerNachbarfeld) 'Nachbarfeld (B)', if (leerFolgezuege) '2 Folgezüge (A)'].join(' + ').ifEmpty('Symbol auslösen')}',
        'Rostra zeigt Würfel/Anzahl: ${rostraWuerfelSichtbar ? 'ja' : 'nein'}/${rostraAnzahlSichtbar ? 'ja' : 'nein'}',
      ].join(' · ');
}

/// Anzahlen für die **ganze Karte** (144 Felder, davon 12 Basis- und 4 oder 8 Startfelder).
extension _LeerText on String {
  String ifEmpty(String ersatz) => isEmpty ? ersatz : this;
}

class GeneratorParameter {
  const GeneratorParameter({
    this.seed = 1,
    this.mauer = 8,
    this.fluss = 12,
    this.violett = 12,
    this.mehrfarbig = 24,
    this.symRostra = 4,
    this.symComitium = 8,
    this.symPuteal = 4,
  });

  final int seed;
  final int mauer;
  final int fluss;
  final int violett;
  final int mehrfarbig;
  final int symRostra;
  final int symComitium;
  final int symPuteal;

  GeneratorParameter copyWith({
    int? seed,
    int? mauer,
    int? fluss,
    int? violett,
    int? mehrfarbig,
    int? symRostra,
    int? symComitium,
    int? symPuteal,
  }) =>
      GeneratorParameter(
        seed: seed ?? this.seed,
        mauer: mauer ?? this.mauer,
        fluss: fluss ?? this.fluss,
        violett: violett ?? this.violett,
        mehrfarbig: mehrfarbig ?? this.mehrfarbig,
        symRostra: symRostra ?? this.symRostra,
        symComitium: symComitium ?? this.symComitium,
        symPuteal: symPuteal ?? this.symPuteal,
      );

  String beschreibung() =>
      'Seed $seed · Mauer $mauer, Fluss $fluss, Violett $violett, '
      'mehrfarbig $mehrfarbig, Symbole R/C/P $symRostra/$symComitium/$symPuteal';
}
