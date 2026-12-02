/// Protokoll einer Partie im Format von `Protokoll-Vorlage.md`.
library;

import 'einstellungen.dart';
import 'model.dart';
import 'spiel.dart';
import 'statistik.dart';

/// [spieler]: Beschreibung der Spieler (z. B. „A Mensch · B Bot Defensiv“), [siegerName] für den Sieger.
String protokoll(Spiel spiel, GeneratorParameter g,
    {DateTime? datum, String? spieler, String? siegerName}) {
  final st = spiel.statistik;
  final c = st.comitium;
  String f1(double d) => d.toStringAsFixed(1);
  final mitte = c[c.length ~/ 2];
  final tag = (datum ?? DateTime.now()).toIso8601String().substring(0, 10);

  String seiten(Map<Seite, int> m) =>
      Seite.values.map((s) => '${s.zeichen} ${m[s]}').join(', ');

  return '''
# Forum Aleae (P1) – Protokoll

- Datum: $tag
- Spieler: ${spiel.solo ? 'Solo (App)' : (spieler ?? 'Mehrspieler (App)')}
- Regelstand: Spielregel P1 (Entwurf) · Schalter: ${spiel.schalter.beschreibung()}
- Plan: ${g.beschreibung()}
- Züge gesamt: ${st.zugzahl}${spiel.beendet ? (spiel.solo ? ' (Ziel erreicht)' : ' (Sieger: ${siegerName ?? 'Platz ${spiel.sieger! + 1}'})') : ' (nicht beendet)'} · davon gezogen ${st.zuege}, abgeworfen ${st.abwuerfe}, verfallen ${st.stillstand}

## Beobachtungen zu den Testfragen

| # | Frage | Beobachtung |
|---|---|---|
| T1 | Echte Entscheidungen beim Würfelnehmen? | erreichbare Würfel je Zug (Farbregel): Ø ${f1(Statistik.mittel(st.erreichbar))}, min ${_min(st.erreichbar)}, max ${_max(st.erreichbar)} |
| T2 | Spannung durch die Rostra? | Rostra versetzt: ${st.rostraVersetzt} |
| T3 | Comitium-Füllstand (Anfang / Mitte / Ende) | ${c.first} / $mitte / ${c.last} · Ø ${f1(Statistik.mittel(c))}, min ${_min(c)}, max ${_max(c)} · leer in ${c.where((x) => x == 0).length} Zügen · Züge aus dem Comitium: ${st.ausComitium}, davon mit Puteal vorher: ${st.putealVorZug} · Symbol Puteal: ${st.symbolPuteal} · Beutel am Ende: ${st.beutel.last} |
| T4 | Leere Stationes, Notregel (wie oft?) | Züge mit leerer Statio: ${st.zuegeMitLeererStatio} · je Statio 1–${st.statioLeer.length}: ${st.statioLeer.join(' / ')} · Notregel: ${st.notregel}${spiel.schalter.notregelRostra ? ' (dazu Rostra gerückt: ${st.notregelRostra})' : ''} · verfallen: ${st.stillstand} |
| T5 | Wartezeit | ${spiel.solo ? '– (Solo)' : ''} |
| T6 | Gezieltes Wegnehmen – Spaß oder Ärger? | ${spiel.solo ? '– (Solo)' : ''} |
| T7 | V, X und leere Seite | gezogen: ${seiten(st.seiteZug)} · abgeworfen: ${seiten(st.seiteAbwurf)} |
| T8 | Spannung ohne Res? | |

Zielwechsel: ${st.zielwechselMitWirkung} mit Wirkung, ${st.zielwechselOhneWirkung} ohne. Nachschub: ${st.nachschub} Figuren.${spiel.schalter.leerFolgezuege ? '\nLeer, Folgezüge (A): gewährt ${st.folgeGewaehrt}, gezogen ${st.folgeGezogen}, verfallen ${st.folgeVerfallen}, ausgelassen ${st.folgeAusgelassen}.' : ''}${spiel.schalter.leerNachbarfeld ? '\nLeer, Nachbarfeld (B): ${st.leerNachbar} Züge, davon auf Mauer/Fluss ${st.leerMauerFluss}.' : ''}

## Was hat gestört?

## Was hat Spaß gemacht?

## Regelfragen, die am Tisch aufkamen

## Vorschläge für die nächste Version
''';
}

int _min(List<int> l) => l.isEmpty ? 0 : l.reduce((a, b) => a < b ? a : b);
int _max(List<int> l) => l.isEmpty ? 0 : l.reduce((a, b) => a > b ? a : b);
