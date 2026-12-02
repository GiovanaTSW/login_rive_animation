import 'package:flutter_test/flutter_test.dart';
import 'package:login_rive_animation/widgets/tapi.dart';

void main() {
  test('al escribir el correo Tapi mira el texto: 1.5 por carácter, máximo 100', () {
    final tapi = TapiController();
    tapi.onEmailFocus(true);
    expect(tapi.mood, TapiMood.checking);

    tapi.onEmailChanged('a' * 10);
    expect(tapi.look, 15);
    tapi.onEmailChanged('a' * 200);
    expect(tapi.look, 100);
    expect(tapi.mood, TapiMood.checking);
  });

  test('al perder el foco del correo se reinicia antes de otros estados', () {
    final tapi = TapiController()
      ..onEmailFocus(true)
      ..onEmailChanged('alex@tec');
    tapi.onEmailFocus(false);
    expect(tapi.mood, TapiMood.idle);
    expect(tapi.look, 0);

    tapi.onPasswordFocus(true);
    expect(tapi.mood, TapiMood.hide);
  });

  test('con las manos arriba no queda mirando; volver al correo las baja', () {
    final tapi = TapiController()
      ..onEmailFocus(true)
      ..onEmailChanged('abc')
      ..onPasswordFocus(true);
    expect(tapi.mood, TapiMood.hide);
    expect(tapi.look, 0);

    tapi.onEmailFocus(true);
    expect(tapi.mood, TapiMood.checking);
  });

  test('éxito y fallo apagan checking y manos, y se limpian al interactuar', () {
    final tapi = TapiController()
      ..onEmailFocus(true)
      ..onEmailChanged('abc');
    tapi.success();
    expect(tapi.mood, TapiMood.ok);
    expect(tapi.look, 0);

    tapi.onEmailChanged('x');
    expect(tapi.mood, TapiMood.checking);

    tapi.fail();
    expect(tapi.mood, TapiMood.fail);
    tapi.reset();
    expect(tapi.mood, TapiMood.idle);
  });
}
