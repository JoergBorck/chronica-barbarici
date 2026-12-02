import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Zeigt [child] um [skala] vergrößert oder verkleinert. Anders als Transform.scale
/// bekommt das Kind dabei mehr (bzw. weniger) Platz, so dass Scrollen und Klicken passen.
class Skaliert extends SingleChildRenderObjectWidget {
  const Skaliert({super.key, required this.skala, super.child});

  final double skala;

  @override
  RenderObject createRenderObject(BuildContext context) => RenderSkaliert(skala);

  @override
  void updateRenderObject(BuildContext context, RenderSkaliert renderObject) {
    renderObject.skala = skala;
  }
}

class RenderSkaliert extends RenderProxyBox {
  RenderSkaliert(this._skala);

  double _skala;
  set skala(double v) {
    if (v == _skala) return;
    _skala = v;
    markNeedsLayout();
  }

  @override
  void performLayout() {
    final c = constraints;
    child!.layout(
      BoxConstraints(
        minWidth: c.minWidth / _skala,
        maxWidth: c.maxWidth / _skala,
        minHeight: c.minHeight / _skala,
        maxHeight: c.maxHeight / _skala,
      ),
      parentUsesSize: true,
    );
    size = c.constrain(child!.size * _skala);
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    context.pushTransform(
      needsCompositing,
      offset,
      Matrix4.diagonal3Values(_skala, _skala, 1),
      (context, offset) => context.paintChild(child!, offset),
    );
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      result.addWithPaintTransform(
        transform: Matrix4.diagonal3Values(_skala, _skala, 1),
        position: position,
        hitTest: (result, position) => child!.hitTest(result, position: position),
      );

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    transform.multiply(Matrix4.diagonal3Values(_skala, _skala, 1));
  }
}
