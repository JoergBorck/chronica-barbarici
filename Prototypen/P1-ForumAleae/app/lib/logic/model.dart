/// Grundtypen des Prototyps P1 Würfelkreis.
///
/// Reines Dart – keine Abhängigkeit von Flutter.
library;

/// Würfelfarben des Grundspiels (E-018).
enum Farbe {
  weiss('Weiß', 'W'),
  rot('Rot', 'R'),
  gelb('Gelb', 'Ge'),
  gruen('Grün', 'Gr');

  const Farbe(this.name_, this.kurz);
  final String name_;
  final String kurz;
}

/// Seiten des Grundwürfels (E-016). Gegenseiten: leer/X, I/V, II/III (E-021).
enum Seite {
  leer('leer', 0),
  i('I', 1),
  ii('II', 2),
  iii('III', 3),
  v('V', 5),
  x('X', 10);

  const Seite(this.zeichen, this.wert);
  final String zeichen;
  final int wert;

  /// Zugweite in Feldern: I–III gerade, V/X diagonal 1 bzw. 2, leer 0.
  int get weite => switch (this) {
        Seite.leer => 0,
        Seite.i => 1,
        Seite.ii => 2,
        Seite.iii => 3,
        Seite.v => 1,
        Seite.x => 2,
      };

  bool get diagonal => this == Seite.v || this == Seite.x;
}

class Wuerfel {
  Wuerfel(this.id, this.farbe, this.seite);
  final int id;
  final Farbe farbe;
  Seite seite;

  @override
  String toString() => '${farbe.kurz}:${seite.zeichen}';
}

/// Feldposition auf dem Plan. Zeile 0 ist oben.
class Pos {
  const Pos(this.r, this.c);
  final int r;
  final int c;

  Pos operator +(Pos o) => Pos(r + o.r, c + o.c);
  Pos operator *(int k) => Pos(r * k, c * k);

  @override
  bool operator ==(Object other) => other is Pos && other.r == r && other.c == c;
  @override
  int get hashCode => r * 1000 + c;
  @override
  String toString() => '${String.fromCharCode(65 + c)}${r + 1}';
}

/// Feldsymbole des einfachsten Plans.
enum Symbol {
  rostra('Rostra', 'R'),
  comitium('Comitium', 'C'),
  puteal('Puteal', 'P');

  const Symbol(this.name_, this.kurz);
  final String name_;
  final String kurz;
}

enum FeldArt { normal, violett, fluss, mauer }

class Feld {
  Feld({
    this.art = FeldArt.normal,
    Set<Farbe>? farben,
    this.symbol,
    this.basis,
    this.start = false,
  }) : farben = farben ?? {};

  FeldArt art;

  /// Rahmenfarben (nur bei [FeldArt.normal]).
  Set<Farbe> farben;
  Symbol? symbol;

  /// Index der Basis (0–3, gleich dem Sitzplatz) oder null.
  int? basis;
  bool start;

  bool get betretbar => art == FeldArt.normal || art == FeldArt.violett;
}

/// Ort eines Würfels im Forum.
sealed class Quelle {
  const Quelle();
}

class AusStatio extends Quelle {
  const AusStatio(this.statio);
  final int statio;
  @override
  bool operator ==(Object other) => other is AusStatio && other.statio == statio;
  @override
  int get hashCode => statio;
  @override
  String toString() => 'Statio ${statio + 1}';
}

class AusComitium extends Quelle {
  const AusComitium();
  @override
  bool operator ==(Object other) => other is AusComitium;
  @override
  int get hashCode => -1;
  @override
  String toString() => 'Comitium';
}
