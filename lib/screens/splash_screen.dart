// شاشة الافتتاحية (Splash) — شعار حَبّة الشفاف بحركة موشن:
// تكبير من 0.8 إلى 1.0 + تلاشي، لمدة 1.5 ثانية، ثم الانتقال إلى الرئيسية.
// بلا حركات متكررة (لا تعيق pumpAndSettle في الاختبارات الذهبية:
// المؤقت ينتهي خلال 3 ثوانٍ من الضخ).
import 'dart:async';

import 'package:flutter/material.dart';

import '../theme.dart';

class SplashScreen extends StatefulWidget {
  final VoidCallback onDone;
  const SplashScreen({super.key, required this.onDone});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  double _scale = 0.8;
  double _opacity = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() {
        _scale = 1.0;
        _opacity = 1.0;
      });
    });
    Timer(const Duration(milliseconds: 1500), () {
      if (mounted) widget.onDone();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: HabbaColors.cream,
      body: Center(
        child: AnimatedScale(
          scale: _scale,
          duration: const Duration(milliseconds: 1200),
          curve: Curves.easeOutBack,
          child: AnimatedOpacity(
            opacity: _opacity,
            duration: const Duration(milliseconds: 1000),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset(
                  'assets/logo-habba-only.png',
                  width: 220,
                  height: 220,
                  fit: BoxFit.contain,
                  cacheWidth: 660,
                ),
                const SizedBox(height: 12),
                const Text(
                  'سناك صحي خالٍ من المضافات',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: HabbaColors.muted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
