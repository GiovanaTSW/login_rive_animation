import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Preferencias que cambian toda la app: tema e idioma (se guardan en el teléfono).
class AppState extends ChangeNotifier {
  ThemeMode themeMode = ThemeMode.system;
  String lang = 'es';

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    lang = prefs.getString('lang') == 'en' ? 'en' : 'es';
    themeMode = switch (prefs.getString('theme')) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  Future<void> setLang(String value) async {
    lang = value;
    notifyListeners();
    (await SharedPreferences.getInstance()).setString('lang', value);
  }

  Future<void> setDark(bool dark) async {
    themeMode = dark ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
    (await SharedPreferences.getInstance())
        .setString('theme', dark ? 'dark' : 'light');
  }
}

final appState = AppState();
