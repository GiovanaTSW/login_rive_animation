import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../core/app_state.dart';
import '../core/strings.dart';
import '../theme/ct_theme.dart';
import 'tapi.dart';

export 'curve_header.dart';

/// Opción de un [PillSwitch].
class PillOption<T> {
  const PillOption(this.value, this.child, this.label);

  final T value;
  final Widget Function(Color color) child;

  /// Texto para lectores de pantalla.
  final String label;
}

/// Interruptor en forma de píldora (`.seg` del diseño): borde fino, fondo de
/// superficie y la opción elegida rellena con el color primario.
class PillSwitch<T> extends StatelessWidget {
  const PillSwitch({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
    this.padding = const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
  });

  final List<PillOption<T>> options;
  final T selected;
  final ValueChanged<T> onChanged;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final ct = context.ct;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: ct.surface,
        border: Border.all(color: ct.border),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 2,
        children: [
          for (final o in options)
            Semantics(
              button: true,
              selected: o.value == selected,
              label: o.label,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onChanged(o.value),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: padding,
                  decoration: BoxDecoration(
                    color: o.value == selected ? CT.primary : Colors.transparent,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: o.child(o.value == selected ? Colors.white : ct.muted),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// ES / EN. Solo en Bienvenida, Registro y Ajustes.
class LanguageSwitch extends StatelessWidget {
  const LanguageSwitch({super.key});

  Widget _text(String text, Color color) => Text(
        text,
        softWrap: false,
        style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600),
      );

  @override
  Widget build(BuildContext context) => PillSwitch<String>(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
        options: [
          PillOption('es', (c) => _text('Español', c), 'Español'),
          PillOption('en', (c) => _text('English', c), 'English'),
        ],
        selected: appState.lang,
        onChanged: appState.setLang,
      );
}

/// Sol / luna. Solo en Bienvenida y Ajustes.
class ThemeSwitch extends StatelessWidget {
  const ThemeSwitch({super.key});

  @override
  Widget build(BuildContext context) => PillSwitch<bool>(
        options: [
          PillOption(false, (c) => Icon(Icons.light_mode_outlined, size: 18, color: c), tr('light')),
          PillOption(true, (c) => Icon(Icons.dark_mode_outlined, size: 18, color: c), tr('dark')),
        ],
        selected: Theme.of(context).brightness == Brightness.dark,
        onChanged: appState.setDark,
      );
}

/// Botón de regreso: 44x44, solo ícono, esquina inferior derecha cortada.
class CTBackButton extends StatelessWidget {
  const CTBackButton({super.key});

  static const _chevron =
      '<svg viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg"><path d="M15 5l-7 7 7 7" fill="none" '
      'stroke="#000" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"/></svg>';

  @override
  Widget build(BuildContext context) => Tooltip(
        message: tr('back'),
        child: Semantics(
          button: true,
          label: tr('back'),
          child: Material(
            color: CT.primary,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(14),
                topRight: Radius.circular(14),
                bottomRight: Radius.circular(4),
                bottomLeft: Radius.circular(14),
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => Navigator.maybePop(context),
              child: SizedBox.square(
                dimension: 44,
                child: Center(
                  child: SvgPicture.string(
                    _chevron,
                    width: 24,
                    height: 24,
                    colorFilter: ColorFilter.mode(Theme.of(context).scaffoldBackgroundColor, BlendMode.srcIn),
                  ),
                ),
              ),
            ),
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
