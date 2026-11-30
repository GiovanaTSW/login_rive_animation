import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../theme/ct_theme.dart';
import 'brand_paths.dart';

String _hex(Color c) => '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

/// La flor de lazos (isotipo). El trazo engorda cuando se dibuja pequeño.
class FlowerLogo extends StatelessWidget {
  const FlowerLogo({super.key, this.size = 40, this.color});

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = _hex(color ?? context.ct.sketch);
    final width = size >= 100 ? 32 : size >= 56 ? 42 : 56;
    return SvgPicture.string(
      '<svg viewBox="10 -153 1336 1336" xmlns="http://www.w3.org/2000/svg">'
      '<g fill="none" stroke="$c" stroke-width="$width" stroke-linecap="round" stroke-linejoin="round">'
      '<path d="$flowerPath"/><path d="$flowerHeartPath"/><path d="$flowerWavesPath"/></g>'
      '<ellipse cx="662" cy="512" rx="30" ry="21" transform="rotate(35 662 512)" fill="$c"/></svg>',
      width: size,
      height: size,
    );
  }
}

/// Letras a mano "CLICK / & TAP".
class Wordmark extends StatelessWidget {
  const Wordmark({super.key, this.width = 240, this.color});

  final double width;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = _hex(color ?? context.ct.sketch);
    final paths = wordmarkPaths.map((d) => '<path d="$d"/>').join();
    return Semantics(
      label: 'Click & Tap',
      child: SvgPicture.string(
        '<svg viewBox="20 25 1100 592" xmlns="http://www.w3.org/2000/svg">'
        '<g fill="none" stroke="$c" stroke-width="${width > 150 ? 30 : 40}" '
        'stroke-linecap="round" stroke-linejoin="round">$paths</g></svg>',
        width: width,
        height: width * 592 / 1100,
      ),
    );
  }
}
