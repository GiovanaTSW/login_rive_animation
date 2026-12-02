import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'brand_paths.dart';

/// Estados de la mascota. `checking` = mira el campo de correo mientras se escribe.
enum TapiMood { idle, checking, hide, ok, fail }

/// Estado compartido de Tapi para Inicio de sesión y Registro (equivale a los inputs
/// `isChecking`, `numLook`, `isHandsUp`, `trigSuccess` y `trigFail` de la máquina de estados del oso Rive).
///
/// Orden de prioridad: resultado (ok / fail) > manos arriba > mirando el correo > reposo.
class TapiController extends ChangeNotifier {
  bool _checking = false;
  bool _handsUp = false;
  double _look = 0;
  TapiMood? _result;

  TapiMood get mood =>
      _result ?? (_handsUp ? TapiMood.hide : (_checking ? TapiMood.checking : TapiMood.idle));

  /// 0 a 100: hacia dónde mira según lo escrito.
  double get look => _look;

  void _set({bool? checking, bool? handsUp, double? look, TapiMood? result, bool clearResult = false}) {
    _checking = checking ?? _checking;
    _handsUp = handsUp ?? _handsUp;
    _look = look ?? _look;
    _result = clearResult ? null : (result ?? _result);
    notifyListeners();
  }

  /// El correo gana o pierde el foco. Al perderlo, Tapi deja de mirar y vuelve al centro.
  void onEmailFocus(bool focused) => focused
      ? _set(checking: true, handsUp: false, clearResult: true)
      : _set(checking: false, look: 0);

  /// Cada letra del correo: Tapi sigue el texto con la mirada (1.5 por carácter, máximo 100).
  void onEmailChanged(String value) =>
      _set(checking: true, handsUp: false, look: (value.length * 1.5).clamp(0, 100).toDouble(), clearResult: true);

  /// Contraseña con foco: Tapi se tapa los ojos. Primero se apaga `checking`, luego se levantan las manos.
  void onPasswordFocus(bool focused) => focused
      ? _set(checking: false, look: 0, handsUp: true, clearResult: true)
      : _set(handsUp: false);

  /// Resultados: antes de celebrar o negar se apagan `checking` y `handsUp`.
  void success() => _set(checking: false, handsUp: false, look: 0, result: TapiMood.ok);

  void fail() => _set(checking: false, handsUp: false, look: 0, result: TapiMood.fail);

  /// Quita el resultado anterior (por ejemplo, al volver a intentar).
  void reset() => _set(checking: false, handsUp: false, look: 0, clearResult: true);
}

/// Tapi: flota siempre, salta al acertar y niega al fallar.
/// Se controla con [mood] fijo o, para formularios, con un [TapiController].
class Tapi extends StatefulWidget {
  const Tapi({super.key, this.mood = TapiMood.idle, this.prop = 'key', this.size = 150, this.controller});

  final TapiMood mood;

  /// plaque, key, sticker, phone, mail o search.
  final String prop;
  final double size;
  final TapiController? controller;

  @override
  State<Tapi> createState() => _TapiState();
}

class _TapiState extends State<Tapi> with TickerProviderStateMixin {
  late final _float =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))..repeat(reverse: true);
  late final _react = AnimationController(vsync: this, duration: const Duration(milliseconds: 650));
  late TapiMood _last = _mood;

  TapiMood get _mood => widget.controller?.mood ?? widget.mood;

  @override
  void initState() {
    super.initState();
    widget.controller?.addListener(_reactToMood);
  }

  @override
  void didUpdateWidget(Tapi old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      old.controller?.removeListener(_reactToMood);
      widget.controller?.addListener(_reactToMood);
    }
    _reactToMood();
  }

  /// Salta o niega solo en el momento en que cambia a ok o fail.
  void _reactToMood() {
    final mood = _mood;
    if (mood != _last && (mood == TapiMood.ok || mood == TapiMood.fail)) _react.forward(from: 0);
    _last = mood;
  }

  @override
  void dispose() {
    widget.controller?.removeListener(_reactToMood);
    _float.dispose();
    _react.dispose();
    super.dispose();
  }

  Widget _view(TapiMood mood, double look) {
    // Pupilas: de izquierda (0) a derecha (100), siempre un poco hacia abajo, hacia el campo.
    final dx = mood == TapiMood.checking ? ((look / 100 * 2 - 1) * 5).round() : 0;
    final dy = mood == TapiMood.checking ? 5 : 0;
    final picture = SvgPicture.string(_svg(mood, widget.prop, dx: dx, dy: dy), width: widget.size, height: widget.size);
    return Semantics(
      label: 'Tapi',
      child: AnimatedBuilder(
        animation: Listenable.merge([_float, _react]),
        builder: (context, child) {
          final t = _react.value;
          var x = 0.0;
          var y = -5 * Curves.easeInOut.transform(_float.value);
          if (mood == TapiMood.ok) y -= 18 * math.sin(math.pi * t);
          if (mood == TapiMood.fail) x = 10 * math.sin(math.pi * 4 * t) * (1 - t);
          return Transform.translate(offset: Offset(x, y), child: child);
        },
        child: picture,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    if (controller == null) return _view(widget.mood, 0);
    return ListenableBuilder(listenable: controller, builder: (_, _) => _view(controller.mood, controller.look));
  }
}

/// Tapi pequeño y sin animación, para avatares de burbujas de chat.
class TapiAvatar extends StatelessWidget {
  const TapiAvatar({super.key, this.size = 34});

  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: SvgPicture.string(_svg(TapiMood.idle, ''), width: size, height: size),
      );
}

String _svg(TapiMood mood, String prop, {int dx = 0, int dy = 0}) {
  final ok = mood == TapiMood.ok;
  final fail = mood == TapiMood.fail;
  final hide = mood == TapiMood.hide;
  final sprout = [45, 135, 225, 315]
      .map((a) => '<ellipse cx="100" cy="11" rx="6" ry="8.5" fill="#B4C0EC" transform="rotate($a 100 20)"/>')
      .join();

  final arms = ok
      ? 'M45 108C28 100 20 86 22 72M155 108C172 100 180 86 178 72'
      : 'M44 120C26 126 22 140 27 151M156 120C170 126 176 134 174 142';

  final eyes = ok
      ? '<path d="M68 101q11-16 22 0M110 101q11-16 22 0" fill="none" stroke="#fff" stroke-width="6" stroke-linecap="round"/>'
      : '<ellipse cx="79" cy="98" rx="15" ry="18" fill="#fff"/><ellipse cx="121" cy="98" rx="15" ry="18" fill="#fff"/>'
          '<g transform="translate($dx $dy)">'
          '<circle cx="81" cy="101" r="9.5" fill="#161E38"/><circle cx="119" cy="101" r="9.5" fill="#161E38"/>'
          '<circle cx="85" cy="97" r="3.5" fill="#fff"/><circle cx="123" cy="97" r="3.5" fill="#fff"/></g>';

  final mouth = ok
      ? '<path d="M85 119q15 24 30 0z" fill="#161E38"/>'
      : fail
          ? '<path d="M89 131q11-11 22 0"/><path d="M66 78l20-8M134 78l-20-8"/>'
          : '<path d="M90 122q10 10 20 0"/>';

  final held = (!hide && !fail && tapiProps[prop] != null)
      ? '<g transform="translate(139 98) scale(1.4)">${tapiProps[prop]}'
          '<circle cx="10" cy="36" r="8.5" fill="#4767DB" stroke="#3A3A7B" stroke-width="2"/></g>'
      : '';

  final paws = hide
      ? '<path d="M42 138C42 118 52 106 68 103M158 138C158 118 148 106 132 103" fill="none" stroke="#6F8CF0" stroke-width="18" stroke-linecap="round"/>'
          '<g fill="#8FA6F7" stroke="#3A3A7B" stroke-width="3" stroke-linejoin="round">'
          '<path d="M58 103c0-12 6-21 13-19 1-8 12-9 14-1 6-5 14 0 12 8 3 18-6 29-19 29s-20-6-20-17z"/>'
          '<path d="M142 103c0-12-6-21-13-19-1-8-12-9-14-1-6-5-14 0-12 8-3 18 6 29 19 29s20-6 20-17z"/></g>'
          '<path d="M71 85v11M85 84l-1 12M129 85v11M115 84l1 12" fill="none" stroke="#3A3A7B" stroke-width="2.5" stroke-linecap="round"/>'
      : '';

  return '<svg viewBox="0 0 200 200" xmlns="http://www.w3.org/2000/svg">'
      '<defs><radialGradient id="body" cx=".34" cy=".26" r=".85">'
      '<stop offset="0" stop-color="#9DB2FF"/><stop offset=".5" stop-color="#4767DB"/>'
      '<stop offset="1" stop-color="#3A3A7B"/></radialGradient></defs>'
      '<ellipse cx="100" cy="192" rx="52" ry="6" fill="#A3B1E4" opacity=".35"/>'
      '<path d="M100 46C99 34 100 28 100 22" fill="none" stroke="#3A3A7B" stroke-width="5" stroke-linecap="round"/>'
      '$sprout<circle cx="100" cy="20" r="5" fill="#fff"/>'
      '<g fill="#3A3A7B"><ellipse cx="76" cy="177" rx="18" ry="10"/><ellipse cx="124" cy="177" rx="18" ry="10"/></g>'
      '${hide ? '' : '<path d="$arms" fill="none" stroke="#4767DB" stroke-width="17" stroke-linecap="round"/>'}'
      '<path d="$tapiBodyPath" fill="url(#body)"/>'
      '<ellipse cx="100" cy="148" rx="36" ry="23" fill="#fff" opacity=".16"/>'
      '<path d="M89 150a9 9 0 0 1 9 9M89 140a19 19 0 0 1 19 19" fill="none" stroke="#fff" stroke-width="4" stroke-linecap="round" opacity=".75"/>'
      '<path d="M58 78C64 62 76 53 90 50" fill="none" stroke="#fff" stroke-width="6" stroke-linecap="round" opacity=".45"/>'
      '<g fill="#C9B8F5" opacity=".75"><ellipse cx="60" cy="121" rx="10" ry="6"/><ellipse cx="140" cy="121" rx="10" ry="6"/></g>'
      '$eyes<g fill="none" stroke="#161E38" stroke-width="5" stroke-linecap="round">$mouth</g>'
      '$held$paws</svg>';
}
