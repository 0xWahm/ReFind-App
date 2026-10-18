import 'package:flutter/material.dart';

import '../theme.dart';
import '../widgets.dart';
import 'sign_in.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.search, color: C.primary, size: 26),
                    const SizedBox(width: 8),
                    Text('ReFind', style: serif(24)),
                  ],
                ),
                const SizedBox(height: 18),
                Expanded(
                  child: Stack(
                    children: [
                      const Positioned.fill(
                        child: PhotoBox(
                          asset: 'headphones_black.jpg',
                          radius: 24,
                        ),
                      ),
                      Positioned(
                        left: 14,
                        bottom: 14,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.favorite_border,
                                  size: 15, color: C.primary),
                              const SizedBox(width: 6),
                              Text(
                                'A SECOND CHANCE TO FIND.',
                                style: sans(10.5,
                                    weight: FontWeight.w600,
                                    color: C.primary,
                                    spacing: 0.6),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),
                Text('Lost Today,\nFound Tomorrow.',
                    style: serif(36, height: 1.2)),
                const SizedBox(height: 12),
                Text('Lost Apart , ReFound Together',
                    style: sans(15, color: C.muted)),
                const SizedBox(height: 28),
                PrimaryButton(
                  label: 'Get started',
                  icon: Icons.arrow_forward,
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const SignInScreen(),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}
