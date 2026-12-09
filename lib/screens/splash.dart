import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../theme.dart';
import '../widgets.dart';
import 'shell.dart';
import 'welcome.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  int _activeDot = 0;

  late final AnimationController _dotController;

  @override
  void initState() {
    super.initState();

    _dotController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          setState(() {
            _activeDot = (_activeDot + 1) % 3;
          });
          _dotController.forward(from: 0);
        }
      });

    _dotController.forward();

    Future<void>.delayed(const Duration(milliseconds: 2200), () {
      if (!mounted) return;

      Navigator.of(context).pushReplacement(
        PageRouteBuilder<void>(
          transitionDuration: const Duration(milliseconds: 400),
          pageBuilder: (_, __, ___) => FirebaseAuth.instance.currentUser == null
              ? const WelcomeScreen()
              : const Shell(),
          transitionsBuilder: (_, animation, __, child) =>
              FadeTransition(opacity: animation, child: child),
        ),
      );
    });
  }

  @override
  void dispose() {
    _dotController.dispose();
    super.dispose();
  }

  Widget _buildDot(int index) {
    final active = _activeDot == index;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeInOut,
      width: active ? 9 : 6,
      height: active ? 9 : 6,
      decoration: BoxDecoration(
        color: active ? C.primary : C.primary.withValues(alpha: 0.3),
        shape: BoxShape.circle,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: C.splash,
        body: SafeArea(
          child: Column(
            children: [
              const Spacer(flex: 5),
              const ReFindLogo(size: 120),
              const SizedBox(height: 28),
              Text('ReFind', style: serif(40)),
              const SizedBox(height: 14),
              Text(
                'Lost Today, Found Tomorrow.',
                style: sans(15, color: C.muted),
              ),
              const Spacer(flex: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildDot(0),
                  const SizedBox(width: 7),
                  _buildDot(1),
                  const SizedBox(width: 7),
                  _buildDot(2),
                ],
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      );
}
