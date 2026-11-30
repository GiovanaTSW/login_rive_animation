import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/strings.dart';
import '../theme/ct_theme.dart';
import 'tapi.dart';

/// ES / EN. Solo en Bienvenida, Registro y Ajustes.
class LanguageSwitch extends StatelessWidget {
  const LanguageSwitch({super.key});

  @override
  Widget build(BuildContext context) => SegmentedButton<String>(
        showSelectedIcon: false,
        style: const ButtonStyle(
          visualDensity: VisualDensity.compact,
          padding: WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 8)),
          textStyle: WidgetStatePropertyAll(TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        ),
        segments: const [
          ButtonSegment(value: 'es', label: Text('Español', softWrap: false)),
          ButtonSegment(value: 'en', label: Text('English', softWrap: false)),
        ],
        selected: {appState.lang},
        onSelectionChanged: (s) => appState.setLang(s.first),
      );
}

/// Sol / luna. Solo en Bienvenida y Ajustes.
class ThemeSwitch extends StatelessWidget {
  const ThemeSwitch({super.key});

  @override
  Widget build(BuildContext context) => SegmentedButton<bool>(
        showSelectedIcon: false,
        style: const ButtonStyle(visualDensity: VisualDensity.compact),
        segments: [
          ButtonSegment(value: false, icon: const Icon(Icons.light_mode_outlined), tooltip: tr('light')),
          ButtonSegment(value: true, icon: const Icon(Icons.dark_mode_outlined), tooltip: tr('dark')),
        ],
        selected: {Theme.of(context).brightness == Brightness.dark},
        onSelectionChanged: (s) => appState.setDark(s.first),
      );
}

/// Botón de regreso: solo ícono.
class CTBackButton extends StatelessWidget {
  const CTBackButton({super.key});

  @override
  Widget build(BuildContext context) => IconButton.filled(
        tooltip: tr('back'),
        style: IconButton.styleFrom(
          backgroundColor: CT.primary,
          foregroundColor: Theme.of(context).scaffoldBackgroundColor,
          shape: RoundedRectangleBorder(borderRadius: tagRadius(14)),
        ),
        onPressed: () => Navigator.maybePop(context),
        icon: const Icon(Icons.arrow_back),
      );
}

class _CurveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size s) => Path()
    ..lineTo(0, s.height - 22)
    ..cubicTo(s.width * .25, s.height + 8, s.width * .7, s.height - 40, s.width, s.height - 16)
    ..lineTo(s.width, 0)
    ..close();

  @override
  bool shouldReclip(CustomClipper<Path> old) => false;
}

/// Encabezado azul con borde en curva.
class CurvedHeader extends StatelessWidget {
  const CurvedHeader({super.key, this.title, this.showBack = false, this.child});

  final String? title;
  final bool showBack;
  final Widget? child;

  @override
  Widget build(BuildContext context) => ClipPath(
        clipper: _CurveClipper(),
        child: Container(
          width: double.infinity,
          color: context.ct.header,
          padding: EdgeInsets.fromLTRB(18, MediaQuery.paddingOf(context).top + 12, 18, 36),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (showBack) const Padding(padding: EdgeInsets.only(bottom: 8), child: CTBackButton()),
              if (title != null)
                Text(title!, style: const TextStyle(color: CT.cloud, fontSize: 20, fontWeight: FontWeight.w800)),
              ?child,
            ],
          ),
        ),
      );
}

/// Imagen del producto desde Supabase Storage, con respaldo de marca.
class ProductImage extends StatelessWidget {
  const ProductImage({super.key, required this.url, this.iconSize = 44});

  final String url;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final fallback = ColoredBox(
      color: context.ct.soft,
      child: Center(child: Icon(Icons.nfc, size: iconSize, color: context.ct.accent)),
    );
    if (url.isEmpty) return fallback;
    return Image.network(
      url,
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      errorBuilder: (_, _, _) => fallback,
      loadingBuilder: (_, child, progress) => progress == null ? child : fallback,
    );
  }
}

/// Estado vacío o de error con Tapi.
class TapiMessage extends StatelessWidget {
  const TapiMessage({
    super.key,
    required this.title,
    this.subtitle,
    this.mood = TapiMood.idle,
    this.prop = 'search',
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? subtitle;
  final TapiMood mood;
  final String prop;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Tapi(mood: mood, prop: prop),
              const SizedBox(height: 14),
              Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              if (subtitle != null) ...[
                const SizedBox(height: 6),
                Text(subtitle!, textAlign: TextAlign.center, style: TextStyle(color: context.ct.muted)),
              ],
              if (actionLabel != null) ...[
                const SizedBox(height: 18),
                FilledButton(onPressed: onAction, child: Text(actionLabel!)),
              ],
            ],
          ),
        ),
      );
}

/// Pastillas de selección única.
class ChoicePills extends StatelessWidget {
  const ChoicePills({super.key, required this.options, required this.selected, required this.onSelected});

  /// valor -> etiqueta
  final Map<String, String> options;
  final String? selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) => Wrap(
        spacing: 8,
        runSpacing: 4,
        children: [
          for (final o in options.entries)
            ChoiceChip(
              label: Text(o.value),
              selected: selected == o.key,
              labelStyle: TextStyle(
                fontWeight: FontWeight.w600,
                color: selected == o.key ? Theme.of(context).scaffoldBackgroundColor : context.ct.muted,
              ),
              onSelected: (_) => onSelected(o.key),
            ),
        ],
      );
}

class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 14, bottom: 6),
        child: Text(text, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
      );
}

void showMessage(BuildContext context, String text, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(text, style: error ? TextStyle(color: Theme.of(context).colorScheme.onError) : null),
      duration: Duration(milliseconds: error ? 3500 : 1600),
      backgroundColor: error ? context.ct.danger : null,
    ));
}

Future<bool> confirm(BuildContext context,
    {required String title, required String body, required String yes, bool danger = false}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (dialog) => AlertDialog(
      title: Text(title),
      content: Text(body),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialog, false), child: Text(tr('cancel'))),
        TextButton(
          style: danger ? TextButton.styleFrom(foregroundColor: context.ct.danger) : null,
          onPressed: () => Navigator.pop(dialog, true),
          child: Text(yes),
        ),
      ],
    ),
  );
  return result ?? false;
}
