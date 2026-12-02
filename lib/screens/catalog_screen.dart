import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../core/app_state.dart';
import '../core/strings.dart';
import '../models/product.dart';
import '../services/api_service.dart';
import '../theme/ct_theme.dart';
import '../widgets/brand.dart';
import '../widgets/product_grid.dart';
import '../widgets/tapi.dart';
import '../widgets/ui.dart';
import 'assistant_screen.dart';
import 'product_detail_screen.dart';

class CatalogScreen extends StatefulWidget {
  const CatalogScreen({super.key});

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  final _search = TextEditingController();
  final _speech = SpeechToText();

  List<Product>? _products;
  String? _errorKey;
  String _type = 'all';
  bool _onlyStock = false;
  bool _cheapFirst = false;
  bool _listening = false;

  @override
  void initState() {
    super.initState();
    catalogVersion.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    catalogVersion.removeListener(_load);
    _speech.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _errorKey = null);
    try {
      final products = await ApiService.fetchProducts();
      if (mounted) setState(() => _products = products);
    } on ApiException catch (e) {
      if (mounted) setState(() => _errorKey = e.messageKey);
    } catch (_) {
      if (mounted) setState(() => _errorKey = 'h500');
    }
  }

  Future<void> _voiceSearch() async {
    if (_listening) {
      await _speech.stop();
      return;
    }
    var available = false;
    try {
      available = await _speech.initialize(
        onStatus: (status) {
          if (mounted && status != 'listening') setState(() => _listening = false);
        },
        onError: (_) {
          if (mounted) setState(() => _listening = false);
        },
      );
    } catch (_) {
      available = false;
    }
    if (!mounted) return;
    if (!available) {
      showMessage(context, tr('voiceNo'), error: true);
      return;
    }
    setState(() => _listening = true);
    await _speech.listen(
      listenOptions: SpeechListenOptions(localeId: appState.lang == 'en' ? 'en_US' : 'es_MX'),
      onResult: (result) {
        if (mounted) setState(() => _search.text = result.recognizedWords);
      },
    );
  }

  /// Ignora mayúsculas y acentos al buscar.
  String _plain(String s) {
    var out = s.toLowerCase();
    const from = 'áéíóúüñ';
    const to = 'aeiouun';
    for (var i = 0; i < from.length; i++) {
      out = out.replaceAll(from[i], to[i]);
    }
    return out.replaceAll(RegExp(r'[^a-z0-9 ]'), '').trim();
  }

  List<Product> get _visible {
    final q = _plain(_search.text);
    final list = (_products ?? const <Product>[])
        .where((p) =>
            (_type == 'all' || p.type == _type) &&
            (!_onlyStock || !p.soldOut) &&
            _plain('${p.name} ${p.description}').contains(q))
        .toList();
    if (_cheapFirst) list.sort((a, b) => a.price.compareTo(b.price));
    return list;
  }

  /// Botón flotante del asistente de compras: un círculo claro con Tapi y sombra, justo arriba del buscador.
  Widget _assistantButton() => Tooltip(
        message: tr('aiTitle'),
        child: Semantics(
          button: true,
          label: tr('aiTitle'),
          child: Material(
            color: CT.cloud,
            shape: const CircleBorder(side: BorderSide(color: CT.primary, width: 2.5)),
            elevation: 8,
            shadowColor: Colors.black,
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AssistantScreen())),
              child: const SizedBox.square(
                dimension: 56,
                child: Padding(padding: EdgeInsets.all(5), child: TapiAvatar(size: 46)),
              ),
            ),
          ),
        ),
      );

  Widget _header() => CurveHeader(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const FlowerLogo(size: 40, color: CT.periwinkle),
                const SizedBox(width: 10),
                const Wordmark(width: 80, color: CT.periwinkle),
                const Spacer(),
                _assistantButton(),
              ],
            ),
            Text(tr('sub'), style: const TextStyle(color: CT.periwinkle, fontSize: 12, fontWeight: FontWeight.w600)),
            const SizedBox(height: 10),
            TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: tr('search'),
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  tooltip: tr('voice'),
                  onPressed: _voiceSearch,
                  icon: Icon(_listening ? Icons.mic : Icons.mic_none,
                      color: _listening ? context.ct.danger : null),
                ),
              ),
            ),
          ],
        ),
      );

  Widget _filters() {
    final types = {'all': 'all', ...productTypes};
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 46,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              for (final t in types.entries)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoicePills(
                    options: {t.key: tr(t.value)},
                    selected: _type,
                    onSelected: (v) => setState(() => _type = v),
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Wrap(
            spacing: 8,
            children: [
              FilterChip(
                label: Text(tr('onlyStock')),
                avatar: Icon(_onlyStock ? Icons.check : Icons.inventory_2_outlined, size: 16),
                selected: _onlyStock,
                selectedColor: context.ct.soft,
                onSelected: (v) => setState(() => _onlyStock = v),
              ),
              FilterChip(
                label: Text(tr('cheap')),
                avatar: Icon(_cheapFirst ? Icons.check : Icons.south, size: 16),
                selected: _cheapFirst,
                selectedColor: context.ct.soft,
                onSelected: (v) => setState(() => _cheapFirst = v),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final Widget body;
    if (_errorKey != null) {
      body = TapiMessage(
        title: tr(_errorKey!),
        subtitle: _errorKey == 'serverDown' ? tr('serverDownSub') : null,
        mood: TapiMood.fail,
        actionLabel: tr('retry'),
        onAction: () {
          setState(() => _products = null);
          _load();
        },
      );
    } else if (_products == null) {
      body = const Center(child: Tapi(prop: 'search'));
    } else {
      final visible = _visible;
      body = Column(
        children: [
          _filters(),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _load,
              child: visible.isEmpty
                  ? TapiMessage(title: tr('noResults'))
                  : LayoutBuilder(
                      builder: (context, box) => GridView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                        gridDelegate: productGridDelegate(box.maxWidth),
                        itemCount: visible.length,
                        itemBuilder: (context, i) => ProductCard(
                          product: visible[i],
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => ProductDetailScreen(product: visible[i])),
                          ),
                        ),
                      ),
                    ),
            ),
          ),
        ],
      );
    }
    return Column(children: [_header(), Expanded(child: body)]);
  }
}
