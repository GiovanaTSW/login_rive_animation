import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../core/strings.dart';
import '../models/product.dart';
import '../services/api_service.dart';
import '../services/storage_service.dart';
import '../theme/ct_theme.dart';
import '../widgets/ui.dart';

/// Crear (POST) o editar (PUT + PATCH de existencias) un producto.
/// La imagen se elige de la galería y se sube a Supabase Storage al guardar; también se puede pegar una URL.
/// Al guardar regresa la clave del mensaje de éxito.
class ProductFormScreen extends StatefulWidget {
  const ProductFormScreen({super.key, this.product});

  final Product? product;

  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  late final Product? p = widget.product;
  late final _image = TextEditingController(text: p?.imageUrl);
  late final _name = TextEditingController(text: p?.name);
  late final _price = TextEditingController(text: p?.price.toStringAsFixed(2));
  late final _stock = TextEditingController(text: p?.stock.toString());
  late final _description = TextEditingController(text: p?.description);
  late final _variant = TextEditingController(text: p?.variant);
  late String? _type = p?.type;
  late String? _material;
  late final TextEditingController _customMaterial;
  Map<String, String> _errors = {};
  bool _saving = false;
  String _stage = 'saving';
  Uint8List? _pickedBytes;
  String? _pickedExt;

  @override
  void initState() {
    super.initState();
    final m = p?.material ?? '';
    _material = m.isEmpty
        ? null
        : (m == 'Acrílico' || m == 'MDF')
            ? m
            : 'Otros';
    _customMaterial = TextEditingController(text: _material == 'Otros' && m != 'Otros' ? m : '');
  }

  @override
  void dispose() {
    for (final c in [_image, _name, _price, _stock, _description, _variant, _customMaterial]) {
      c.dispose();
    }
    super.dispose();
  }

  Map<String, String> _validate() {
    final errors = <String, String>{};
    final url = _image.text.trim();
    final price = double.tryParse(_price.text.trim().replaceAll(',', '.'));
    final stock = int.tryParse(_stock.text.trim());
    final description = _description.text.trim();
    final variant = _variant.text.trim();

    final validUrl = (url.startsWith('https://') || url.startsWith('http://')) && url.length <= 500;
    if (_pickedBytes == null && !validUrl) errors['image'] = 'eImg';
    if (_name.text.trim().isEmpty) errors['name'] = 'eName';
    if (price == null || !price.isFinite || price <= 0 || price > 99999999) errors['price'] = 'ePrice';
    if (_type == null) errors['type'] = 'eCat';
    if (_type == 'OTHER' && (variant.length < 3 || variant.length > 60)) errors['variant'] = 'eVar';
    if (_material == null) errors['material'] = 'eMat';
    if (stock == null || stock < 0) errors['stock'] = 'eStock';
    if (description.length < 10 || description.length > 2000) errors['description'] = 'eDesc';
    return errors;
  }

  Future<void> _pickImage() async {
    try {
      final file = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1600, maxHeight: 1600);
      if (file == null) return;
      final ext = StorageService.extensionFor(file.name, file.mimeType);
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      if (ext == null || bytes.length > StorageService.maxBytes) {
        setState(() => _errors['image'] = 'eImgType');
        return;
      }
      setState(() {
        _pickedBytes = bytes;
        _pickedExt = ext;
        _errors.remove('image');
      });
    } catch (_) {
      if (mounted) showMessage(context, tr('uploadFail'), error: true);
    }
  }

  Future<void> _save() async {
    final errors = _validate();
    setState(() => _errors = errors);
    if (errors.isNotEmpty) return;

    final custom = _customMaterial.text.trim();
    final data = <String, dynamic>{
      'name': _name.text.trim(),
      'description': _description.text.trim(),
      'type': _type,
      'price': double.parse(_price.text.trim().replaceAll(',', '.')),
      'material': _material == 'Otros' && custom.isNotEmpty ? custom : _material,
      'variant': _type == 'OTHER' ? _variant.text.trim() : null,
      'customizable': p?.customizable ?? true,
      'active': true,
    };
    final stock = int.parse(_stock.text.trim());

    setState(() {
      _saving = true;
      _stage = _pickedBytes != null ? 'uploading' : 'saving';
    });
    try {
      if (_pickedBytes != null) {
        // Primero la imagen: si falla, no se guarda nada.
        final url = await StorageService.uploadProductImage(_pickedBytes!, _pickedExt!);
        // Si el guardado falla después, un reintento reutiliza esta URL en vez de subirla otra vez.
        _image.text = url;
        _pickedBytes = null;
        if (mounted) setState(() => _stage = 'saving');
      }
      data['imageUrl'] = _image.text.trim();
      if (p == null) {
        await ApiService.createProduct({...data, 'stock': stock});
      } else {
        await ApiService.updateProduct(p!, data, stock);
      }
      if (mounted) Navigator.pop(context, p == null ? 'createdP' : 'savedP');
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showMessage(context, tr(e.messageKey), error: true);
    }
  }

  Widget _field(String key, String label, TextEditingController controller,
          {int maxLines = 1, int? maxLength, TextInputType? keyboard, String? hint, ValueChanged<String>? onChanged}) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FieldLabel(label),
          TextField(
            controller: controller,
            maxLines: maxLines,
            maxLength: maxLength,
            keyboardType: keyboard,
            onChanged: onChanged,
            decoration: InputDecoration(
              hintText: hint,
              errorText: _errors[key] == null ? null : tr(_errors[key]!),
            ),
          ),
        ],
      );

  Widget _errorText(String key) => _errors[key] == null
      ? const SizedBox.shrink()
      : Text(tr(_errors[key]!), style: TextStyle(color: context.ct.danger, fontSize: 12));

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Column(
          children: [
            CurveHeader(title: tr(p == null ? 'newP' : 'editP'), showBack: true),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(18, 0, 18, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: ClipRRect(
                        borderRadius: tagRadius(),
                        child: SizedBox.square(
                          dimension: 150,
                          child: _pickedBytes != null
                              ? Image.memory(_pickedBytes!, fit: BoxFit.cover)
                              : ProductImage(url: _image.text.trim()),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _saving ? null : _pickImage,
                            icon: const Icon(Icons.photo_library_outlined),
                            label: Text(tr('pickImage')),
                          ),
                        ),
                        if (_pickedBytes != null)
                          IconButton(
                            tooltip: tr('removeImage'),
                            onPressed: _saving ? null : () => setState(() => _pickedBytes = null),
                            icon: const Icon(Icons.close),
                          ),
                      ],
                    ),
                    if (_errors['image'] != null)
                      Padding(padding: const EdgeInsets.only(top: 6), child: _errorText('image')),
                    _field('imageUrl', tr('orUrl'), _image,
                        hint: tr('fImageHint'), keyboard: TextInputType.url, onChanged: (_) => setState(() {})),
                    _field('name', tr('fName'), _name, maxLength: 150),
                    _field('price', tr('fPrice'), _price,
                        keyboard: const TextInputType.numberWithOptions(decimal: true)),
                    FieldLabel(tr('fCat')),
                    ChoicePills(
                      options: {for (final t in productTypes.entries) t.key: tr(t.value)},
                      selected: _type,
                      onSelected: (v) => setState(() => _type = v),
                    ),
                    _errorText('type'),
                    if (_type == 'OTHER') _field('variant', tr('fVariant'), _variant, maxLength: 60),
                    FieldLabel(tr('material')),
                    ChoicePills(
                      options: {'Acrílico': tr('mAcr'), 'MDF': 'MDF', 'Otros': tr('mOther')},
                      selected: _material,
                      onSelected: (v) => setState(() => _material = v),
                    ),
                    _errorText('material'),
                    if (_material == 'Otros') _field('custom', tr('matCustom'), _customMaterial, maxLength: 40),
                    _field('stock', tr('fStock'), _stock, keyboard: TextInputType.number),
                    _field('description', tr('fDesc'), _description, maxLines: 4, maxLength: 2000),
                    const SizedBox(height: 14),
                    FilledButton(
                      onPressed: _saving ? null : _save,
                      child: _saving
                          ? Row(
                              mainAxisSize: MainAxisSize.min,
                              spacing: 10,
                              children: [
                                const SizedBox.square(
                                  dimension: 20,
                                  child: CircularProgressIndicator(strokeWidth: 3, color: Colors.white),
                                ),
                                Text(tr(_stage)),
                              ],
                            )
                          : Text(tr(p == null ? 'createBtn' : 'save')),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton(onPressed: () => Navigator.pop(context), child: Text(tr('cancel'))),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
}
