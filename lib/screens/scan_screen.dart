import 'package:flutter/material.dart';

import '../core/strings.dart';
import '../widgets/ui.dart';

/// La lectura NFC real (nfc_manager) queda fuera del Hito 2.
class ScanScreen extends StatelessWidget {
  const ScanScreen({super.key});

  @override
  Widget build(BuildContext context) => SafeArea(
        child: TapiMessage(title: tr('scanSoon'), subtitle: tr('scanSoonSub'), prop: 'phone'),
      );
}
