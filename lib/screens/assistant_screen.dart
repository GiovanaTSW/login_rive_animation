import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/strings.dart';
import '../models/product.dart';
import '../services/api_service.dart';
import '../services/assistant_service.dart';
import '../theme/ct_theme.dart';
import '../widgets/tapi.dart';
import '../widgets/ui.dart';

/// Chat del asistente de compras. Carga el catálogo vigente al abrirse y se lo da al modelo
/// en cada pregunta. [service] y [loadCatalog] se pueden cambiar para pruebas.
class AssistantScreen extends StatefulWidget {
  const AssistantScreen({super.key, this.service, this.loadCatalog});

  final AssistantService? service;
  final Future<List<Product>> Function()? loadCatalog;

  @override
  State<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends State<AssistantScreen> {
  late final AssistantService _service = widget.service ?? AssistantService();
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _messages = <ChatMessage>[];

  List<Product>? _catalog;
  String? _catalogError;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _loadCatalog();
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _loadCatalog() async {
    setState(() => _catalogError = null);
    try {
      final products = await (widget.loadCatalog ?? ApiService.fetchProducts)();
      if (mounted) setState(() => _catalog = products);
    } on ApiException catch (e) {
      if (mounted) setState(() => _catalogError = e.messageKey);
    } catch (_) {
      if (mounted) setState(() => _catalogError = 'h500');
    }
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _send([String? preset]) async {
    final text = (preset ?? _input.text).trim();
    if (text.isEmpty || _loading || _catalog == null) return;
    _input.clear();
    setState(() {
      _messages.add(ChatMessage.user(text));
      _loading = true;
    });
    _scrollToEnd();
    await _answer();
  }

  /// Pide la respuesta con el historial actual. También sirve para reintentar tras un error.
  Future<void> _answer() async {
    setState(() => _loading = true);
    try {
      final reply = await _service.ask(history: _messages, catalog: _catalog!, lang: appState.lang);
      if (mounted) setState(() => _messages.add(ChatMessage.assistant(reply)));
    } on ApiException catch (e) {
      if (mounted) setState(() => _messages.add(ChatMessage.error(e.messageKey)));
    } catch (_) {
      if (mounted) setState(() => _messages.add(const ChatMessage.error('aiFail')));
    } finally {
      if (mounted) {
        setState(() => _loading = false);
        _scrollToEnd();
      }
    }
  }

  void _retry() {
    if (_loading || _messages.isEmpty || !_messages.last.isError) return;
    setState(_messages.removeLast);
    _answer();
  }

  // ---------- piezas ----------

  Widget _header() => CurveHeader(
        showBack: true,
        child: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr('aiTitle'),
                      style: const TextStyle(
                        color: CT.cloud,
                        fontSize: 21,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.42,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      tr('aiSub'),
                      style: const TextStyle(color: CT.periwinkle, fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
              const Tapi(prop: 'search', size: 64),
            ],
          ),
        ),
      );

  Widget _suggestions({bool strip = false}) {
    final chips = [for (final k in ['aiS1', 'aiS2', 'aiS3', 'aiS4']) k];
    final enabled = !_loading && _catalog != null;
    // Un botón propio (no ActionChip) para que el texto largo pase a dos líneas en vez de recortarse.
    Widget chip(String key) => Material(
          color: context.ct.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: BorderSide(color: context.ct.border),
          ),
          child: InkWell(
            customBorder: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
            onTap: enabled ? () => _send(tr(key)) : null,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Text(
                tr(key),
                maxLines: 2,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: enabled ? Theme.of(context).colorScheme.onSurface : context.ct.muted,
                ),
              ),
            ),
          ),
        );
    if (strip) {
      return SizedBox(
        height: 44,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          children: [
            for (final k in chips) Padding(padding: const EdgeInsets.only(right: 8), child: chip(k)),
          ],
        ),
      );
    }
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 8,
      runSpacing: 4,
      children: [for (final k in chips) chip(k)],
    );
  }

  Widget _welcome() => ListView(
        controller: _scroll,
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
        children: [
          const Center(child: Tapi(prop: 'search', size: 140)),
          const SizedBox(height: 8),
          Text(tr('aiHello'),
              textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          Text(tr('aiHelloSub'), textAlign: TextAlign.center, style: TextStyle(color: context.ct.muted)),
          const SizedBox(height: 18),
          _suggestions(),
        ],
      );

  /// **negritas** y viñetas "- " del modelo, sin mostrar los símbolos.
  List<InlineSpan> _spans(String text, TextStyle base) {
    final spans = <InlineSpan>[];
    final lines = text.split('\n');
    for (var i = 0; i < lines.length; i++) {
      var line = lines[i];
      final bullet = RegExp(r'^\s*[-*•]\s+').firstMatch(line);
      if (bullet != null) line = '• ${line.substring(bullet.end)}';
      final pieces = line.split('**');
      for (var j = 0; j < pieces.length; j++) {
        if (pieces[j].isEmpty) continue;
        spans.add(TextSpan(
          text: pieces[j],
          style: j.isOdd ? base.copyWith(fontWeight: FontWeight.w800) : base,
        ));
      }
      if (i < lines.length - 1) spans.add(TextSpan(text: '\n', style: base));
    }
    return spans;
  }

  Widget _bubble(ChatMessage m, {required bool last}) {
    final ct = context.ct;
    final width = MediaQuery.sizeOf(context).width;
    final box = ConstrainedBox(
      constraints: BoxConstraints(maxWidth: width * .78),
      child: m.fromUser
          ? Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(color: CT.primary, borderRadius: tagRadius(18)),
              child: SelectableText(m.text, style: const TextStyle(color: Colors.white, height: 1.35)),
            )
          : Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: m.isError ? ct.danger.withValues(alpha: .12) : ct.surface,
                border: Border.all(color: m.isError ? ct.danger : ct.border),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(18),
                  topRight: Radius.circular(18),
                  bottomLeft: Radius.circular(5),
                  bottomRight: Radius.circular(18),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  m.isError
                      ? Text(tr(m.text), style: TextStyle(color: ct.danger, fontWeight: FontWeight.w600))
                      : SelectableText.rich(
                          TextSpan(children: _spans(m.text, TextStyle(color: Theme.of(context).colorScheme.onSurface, height: 1.4))),
                        ),
                  if (m.isError && last && m.text != 'aiMissingKey')
                    TextButton.icon(
                      onPressed: _loading ? null : _retry,
                      icon: const Icon(Icons.refresh, size: 18),
                      label: Text(tr('retry')),
                    ),
                ],
              ),
            ),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: m.fromUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!m.fromUser) ...[const TapiAvatar(size: 34), const SizedBox(width: 6)],
          Flexible(child: box),
        ],
      ),
    );
  }

  Widget _typing() => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          children: [
            const TapiAvatar(size: 34),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: context.ct.surface,
                border: Border.all(color: context.ct.border),
                borderRadius: tagRadius(18),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 10,
                children: [
                  const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2.5)),
                  Text(tr('aiThinking'), style: TextStyle(color: context.ct.muted, fontSize: 13)),
                ],
              ),
            ),
          ],
        ),
      );

  Widget _conversation() => ListView(
        controller: _scroll,
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
        children: [
          for (var i = 0; i < _messages.length; i++) _bubble(_messages[i], last: i == _messages.length - 1),
          if (_loading) _typing(),
        ],
      );

  Widget _composer() {
    final enabled = !_loading && _catalog != null;
    return Container(
      color: context.ct.surface,
      padding: EdgeInsets.fromLTRB(12, 8, 12, 10 + MediaQuery.paddingOf(context).bottom),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: TextField(
              controller: _input,
              enabled: enabled,
              minLines: 1,
              maxLines: 4,
              maxLength: 300,
              buildCounter: (_, {required currentLength, required isFocused, maxLength}) => null,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _send(),
              onChanged: (_) => setState(() {}),
              style: const TextStyle(fontSize: 14),
              decoration: InputDecoration(
                hintText: tr('aiHint'),
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filled(
            tooltip: tr('aiSend'),
            style: IconButton.styleFrom(
              minimumSize: const Size(48, 48),
              backgroundColor: CT.primary,
              foregroundColor: Colors.white,
              disabledBackgroundColor: context.ct.soft,
              disabledForegroundColor: context.ct.muted,
              shape: RoundedRectangleBorder(borderRadius: tagRadius(14)),
            ),
            onPressed: enabled && _input.text.trim().isNotEmpty ? _send : null,
            icon: const Icon(Icons.send_rounded),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Widget body;
    if (!_service.configured) {
      body = TapiMessage(title: tr('aiSetupTitle'), subtitle: tr('aiSetupSub'), mood: TapiMood.fail);
    } else if (_catalogError != null) {
      body = TapiMessage(
        title: tr(_catalogError!),
        subtitle: _catalogError == 'serverDown' ? tr('serverDownSub') : null,
        mood: TapiMood.fail,
        actionLabel: tr('retry'),
        onAction: () {
          setState(() => _catalog = null);
          _loadCatalog();
        },
      );
    } else if (_catalog == null) {
      body = const Center(child: Tapi(prop: 'search'));
    } else {
      body = Column(
        children: [
          Expanded(child: _messages.isEmpty && !_loading ? _welcome() : _conversation()),
          if (_messages.isNotEmpty) _suggestions(strip: true),
          _composer(),
        ],
      );
    }
    return Scaffold(body: Column(children: [_header(), Expanded(child: body)]));
  }
}
