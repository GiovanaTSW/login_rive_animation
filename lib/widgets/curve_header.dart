import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/ct_theme.dart';
import 'ui.dart';

/// Encabezado oscuro de las pantallas (`.curve` del diseño aprobado):
/// patrón de puntos tipo QR arriba a la derecha y borde inferior en curva
/// que se funde con el fondo de la pantalla.
class CurveHeader extends StatelessWidget {
  const CurveHeader({super.key, this.title, this.showBack = false, this.child});

  final String? title;
  final bool showBack;

  /// Contenido extra debajo del título (por ejemplo, una barra de búsqueda).
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final canvas = Theme.of(context).scaffoldBackgroundColor;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      // El encabezado es oscuro en los dos temas: íconos claros en la barra de estado.
      value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(child: ColoredBox(color: context.ct.header)),
          Positioned(
            right: 0,
            top: 0,
            bottom: 0,
            width: 150,
            child: const IgnorePointer(child: CustomPaint(painter: _QrDotsPainter())),
          ),
          SizedBox(
            width: double.infinity,
            child: Padding(
              padding: EdgeInsets.fromLTRB(18, MediaQuery.paddingOf(context).top + 16, 18, 44),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (showBack) const Padding(padding: EdgeInsets.only(bottom: 8), child: CTBackButton()),
                  if (title != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        title!,
                        style: const TextStyle(
                          color: CT.cloud,
                          fontSize: 21,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.42,
                          height: 1.2,
                        ),
                      ),
                    ),
                  ?child,
                ],
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: -1,
            height: 30,
            child: IgnorePointer(child: CustomPaint(painter: _EdgePainter(canvas))),
          ),
        ],
      ),
    );
  }
}

/// Borde inferior: `M0 30V7C90 36 250-11 360 12v18z` en un viewBox de 360x30.
class _EdgePainter extends CustomPainter {
  const _EdgePainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 360;
    final sy = size.height / 30;
    final path = Path()
      ..moveTo(0, 30 * sy)
      ..lineTo(0, 7 * sy)
      ..cubicTo(90 * sx, 36 * sy, 250 * sx, -11 * sy, 360 * sx, 12 * sy)
      ..lineTo(360 * sx, 30 * sy)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_EdgePainter old) => old.color != color;
}

/// Matriz de puntos tipo QR (misma semilla y reglas que el prototipo), al 15 %.
class _QrDotsPainter extends CustomPainter {
  const _QrDotsPainter();

  static const _n = 42;

  @override
  void paint(Canvas canvas, Size size) {
    final cw = size.width / _n;
    final ch = size.height / _n;
    final paint = Paint()..color = CT.periwinkle.withValues(alpha: .15);

    var s = 7;
    for (var y = 0; y < _n; y++) {
      for (var x = 0; x < _n; x++) {
        s = (s * 73 + 29) % 251;
        final inFinder = (x < 8 && y < 8) || (x > _n - 9 && y < 8) || (x < 8 && y > _n - 9);
        if (!inFinder && s > 128) {
          canvas.drawRect(Rect.fromLTWH(x * cw, y * ch, cw * .9, ch * .9), paint);
        }
      }
    }

    // Tres esquinas de ubicación: anillo de 7x7 con centro de 3x3.
    void finder(int x, int y) {
      final ring = Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(Rect.fromLTWH(x * cw, y * ch, 7 * cw, 7 * ch))
        ..addRect(Rect.fromLTWH((x + 1) * cw, (y + 1) * ch, 5 * cw, 5 * ch));
      canvas.drawPath(ring, paint);
      canvas.drawRect(Rect.fromLTWH((x + 2) * cw, (y + 2) * ch, 3 * cw, 3 * ch), paint);
    }

    finder(0, 0);
    finder(_n - 7, 0);
    finder(0, _n - 7);
  }

  @override
  bool shouldRepaint(_QrDotsPainter old) => false;
}
