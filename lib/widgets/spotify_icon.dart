import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Ícono de Spotify: círculo verde (#1DB954) con las tres ondas.
class SpotifyIcon extends StatelessWidget {
  const SpotifyIcon({super.key, this.size = 22});

  final double size;

  static const _svg = '<svg viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg">'
      '<circle cx="12" cy="12" r="12" fill="#1DB954"/>'
      '<g fill="none" stroke="#FFFFFF" stroke-linecap="round">'
      '<path d="M5.6 9.1C9.8 7.9 15 8.3 18.7 10.4" stroke-width="2.1"/>'
      '<path d="M6.4 12.5C9.9 11.5 14.2 12 17.3 13.8" stroke-width="1.8"/>'
      '<path d="M7.2 15.7C10 14.9 13.4 15.3 15.9 16.8" stroke-width="1.5"/>'
      '</g></svg>';

  @override
  Widget build(BuildContext context) =>
      ExcludeSemantics(child: SvgPicture.string(_svg, width: size, height: size));
}
