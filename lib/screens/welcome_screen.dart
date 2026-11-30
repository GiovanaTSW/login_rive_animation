import 'package:flutter/material.dart';

import '../core/strings.dart';
import '../theme/ct_theme.dart';
import '../widgets/brand.dart';
import '../widgets/ui.dart';
import 'login_screen.dart';
import 'sign_up_screen.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  void _open(BuildContext context, Widget screen) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => screen));

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, box) => SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: box.maxHeight - 24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      alignment: WrapAlignment.center,
                      children: [LanguageSwitch(), ThemeSwitch()],
                    ),
                    Column(
                      children: [
                        const SizedBox(height: 20),
                        const FlowerLogo(size: 170),
                        const SizedBox(height: 8),
                        const Wordmark(width: 240),
                        const SizedBox(height: 18),
                        Text(tr('tagline'),
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 8),
                        Text(tr('sub'), style: TextStyle(color: context.ct.muted)),
                        const SizedBox(height: 20),
                      ],
                    ),
                    Column(
                      children: [
                        FilledButton(
                          onPressed: () => _open(context, const LoginScreen()),
                          child: Text(tr('signIn')),
                        ),
                        const SizedBox(height: 10),
                        OutlinedButton(
                          onPressed: () => _open(context, const SignUpScreen()),
                          child: Text(tr('create')),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}
