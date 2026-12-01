import 'package:flutter/material.dart';

import '../logic/model.dart';

Color farbeVon(Farbe f) => switch (f) {
      Farbe.weiss => Colors.white,
      Farbe.rot => const Color(0xFFD32F2F),
      Farbe.gelb => const Color(0xFFFBC02D),
      Farbe.gruen => const Color(0xFF388E3C),
    };

Color schriftAuf(Farbe f) =>
    (f == Farbe.weiss || f == Farbe.gelb) ? Colors.black : Colors.white;

const violett = Color(0xFF8E24AA);
const fluss = Color(0xFF64B5F6);
const mauer = Color(0xFF212121);
const markierung = Color(0xFF1565C0);
const auswahl = Color(0xFFFF6F00);

/// Ein Würfel als Quadrat mit römischer Ziffer.
class WuerfelBild extends StatelessWidget {
  const WuerfelBild(this.w,
      {super.key, this.waehlbar = false, this.verfuegbar = false, this.gedimmt = false, this.onTap});

  final Wuerfel w;
  final bool waehlbar;

  /// Nach der Farbregel nehmbar (schwächere Markierung als [waehlbar]).
  final bool verfuegbar;
  final bool gedimmt;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final bild = Container(
      width: 38,
      height: 38,
      margin: const EdgeInsets.all(3),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: farbeVon(w.farbe),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: waehlbar || verfuegbar ? markierung : Colors.black45,
          width: waehlbar ? 4 : (verfuegbar ? 2.5 : 1),
        ),
        boxShadow: waehlbar ? [const BoxShadow(color: markierung, blurRadius: 6)] : null,
      ),
      child: Text(
        w.seite == Seite.leer ? '' : w.seite.zeichen,
        style: TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 15,
          fontFamily: 'serif',
          color: schriftAuf(w.farbe),
        ),
      ),
    );
    return Opacity(
      opacity: gedimmt ? 0.35 : 1,
      child: Tooltip(
        message: '${w.farbe.name_} ${w.seite.zeichen}',
        child: InkWell(onTap: waehlbar ? onTap : null, child: bild),
      ),
    );
  }
}
