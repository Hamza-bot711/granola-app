// شاشة البداية المتحركة — شعار حَبّة يتدرّج ظهوراً وتكبيراً مرّة واحدة
// فوق خلفية كريمي قبل الانتقال إلى الواجهة الرئيسية (بدون حركة لا نهائية).
import 'dart:async';

import 'package:flutter/material.dart';

import '../theme.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.onDone});

  final VoidCallback onDone;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  Timer? _timer;
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _visible = true);
    });
    _timer = Timer(const Duration(milliseconds: 1500), () {
      if (mounted) widget.onDone();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: HabbaColors.cream,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: AnimatedOpacity(
              opacity: _visible ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 1550),
              curve: const Interval(0.0, 0.5, curve: Curves.easeOutCubic),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedScale(
                    scale: _visible ? 1.0 : 0.85,
                    duration: const Duration(milliseconds: 1550),
                    curve: const Interval(0.0, 0.5, curve: Curves.easeOutCubic),
                    child: Image.asset(
                      'assets/logo-habba-only.png',
                      width: 220,
                      height: 90,
                      fit: BoxFit.contain,
                      errorBuilder: (c, e, s) => const SizedBox.shrink(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'حَبّة',
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 34,
                      fontWeight: FontWeight.w900,
                      color: HabbaColors.green,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'سناك صحي خالٍ من المضافات',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: HabbaColors.muted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
