import 'package:flutter/material.dart';

/// Kurzregel für Mitspieler (Stand der Grundeinstellungen).
const String kurzregel = '''
ZIEL
Bring Figuren in deine Basis (3 Felder in einer Ecke). Wer zuerst eine eigene Basis voll hat, gewinnt. Solo: Das Spiel endet, wenn alle Basen voll sind.

EIN ZUG
1. Figur anklicken – blau umrandete Figuren können ziehen.
2. Zielfeld anklicken – erlaubte Felder sind blau markiert (abschaltbar unter Neues Spiel → Schalter).
3. Würfel im Forum anklicken. Gibt es nur eine Wahl, nimmt die App sie selbst.
Der Würfel wird danach in die Rostra geworfen: neu gewürfelt landet er auf der Statio unter der Rostra – dort ist er gesperrt.

WELCHE WÜRFEL DARF ICH NEHMEN?
Weiß von der Statio vor dir, Rot von links, Gelb von gegenüber, Grün von rechts. Die Farbe im Hintergrund jeder Statio zeigt, was du dort nehmen darfst. Von der Statio unter der Rostra darf niemand nehmen.
Zu zweit spielt jeder zwei Stationes und darf von beiden aus nehmen.

ZUGWEITE
I, II, III: genau 1, 2, 3 Felder gerade. V, X: genau 1 bzw. 2 Felder diagonal.
Leer: 1 Feld in jede Richtung – auch auf Mauer und Fluss, die Feldfarbe zählt nicht. Oder stehen bleiben und das Symbol des Feldes auslösen.
Figuren darf man überspringen, das Zielfeld muss frei sein.

FELDER
Rahmenfarbe = Würfelfarbe, mit der man das Feld betreten darf. Violett: jede Farbe, auch kürzer ziehen. Blau (Fluss): nicht darauf, aber darüber. Schwarz (Mauer): weder darauf noch darüber. (Mit Leer geht beides.)
Fremde Basen darf man nicht betreten; Figuren in einer Basis bewegt nur ihr Besitzer. Kommt eine Figur in eine Basis, kommen bis zu 2 neue Figuren auf die Startfelder in der Mitte.

SYMBOLE
R  Rostra: Setze die Rostra auf eine beliebige Statio (anklicken). Deren Würfel sind dann gesperrt, die der alten Statio frei.
C  Comitium: Den Würfel für diesen Zug darfst du aus dem Comitium (Mitte) nehmen – ohne Farbregel. Oder erst einen Würfel aus dem Beutel durch das Puteal ins Comitium werfen.
P  Puteal: Ein Würfel aus dem Beutel kommt ins Comitium.

KEIN WÜRFEL NEHMBAR?
Dann versetzt du zuerst die Rostra auf eine beliebige Statio. Geht es dann immer noch nicht: Notregel (Würfel aus dem Beutel). Statt zu ziehen darfst du auch einen Würfel in die Rostra werfen.

RÜCKMELDUNG
„Protokoll“ füllt einen Testbericht mit Zahlen aus der Partie. Ergänze deine Eindrücke und schick ihn zurück – das hilft am meisten.
''';

void zeigeHilfe(BuildContext context) => showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Forum Aleae – Kurzregel'),
        content: const SizedBox(
          width: 640,
          child: SingleChildScrollView(child: SelectableText(kurzregel)),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Schließen')),
        ],
      ),
    );
