import 'dart:async';

import 'package:flutter/material.dart';
import 'package:rive/rive.dart';

/// Controles del oso animado (antes vivían en la pantalla de login).
class RiveBearController {
  // 1.1. Máquina de estados / Cerebro de la animación
  SMIBool? _isChecking;
  SMIBool? _isHandsUp;
  SMITrigger? _trigSuccess;
  SMITrigger? _trigFail;
  SMINumber? _numLook;

  //3.2. Timer para detener el recorrido de la mirada
  Timer? _typingDebounce;

  void _attach(Artboard artboard) {
    final controller = StateMachineController.fromArtboard(artboard, 'Login Machine');
    //1.3. Verificar que inició bien
    if (controller == null) return;
    artboard.addController(controller);
    //1.4. Vincular las variables
    _isChecking = controller.findSMI('isChecking');
    _isHandsUp = controller.findSMI('isHandsUp');
    _trigSuccess = controller.findSMI('trigSuccess');
    _trigFail = controller.findSMI('trigFail');
    _numLook = controller.findSMI('numLook');
  }

  /// Sigue con la mirada lo que se escribe.
  void look(String value) {
    _isChecking?.change(true);
    // 80 es la medida de calibración; clamp limita de 0 a 100.
    _numLook?.value = (value.length / 80.0 * 100).clamp(0.0, 100.0);
    //3.5. Debounce: si vuelve a teclear, reinicia el temporizador
    _typingDebounce?.cancel();
    _typingDebounce = Timer(const Duration(seconds: 3), () => _isChecking?.change(false));
  }

  /// Tapa los ojos al escribir la contraseña.
  void handsUp(bool up) => _isHandsUp?.change(up);

  void success() => _trigSuccess?.fire();
  void fail() => _trigFail?.fire();

  void dispose() => _typingDebounce?.cancel();
}

class RiveBear extends StatelessWidget {
  const RiveBear({super.key, required this.controller});

  final RiveBearController controller;

  @override
  Widget build(BuildContext context) => RiveAnimation.asset(
        'assets/login-bear-animation.riv',
        fit: BoxFit.contain,
        alignment: Alignment.bottomCenter,
        stateMachines: const ['Login Machine'],
        onInit: controller._attach,
      );
}
