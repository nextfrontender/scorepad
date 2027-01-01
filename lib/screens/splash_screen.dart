import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../club_theme.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    required this.status,
    this.error,
    this.onRetry,
  });

  final String status;
  final String? error;
  final VoidCallback? onRetry;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _wobbleController;

  @override
  void initState() {
    super.initState();
    _wobbleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 720),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _wobbleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ClubColors.ink,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/fearless_falcons_splash.jpg',
            key: const ValueKey('startup-splash-artwork'),
            fit: BoxFit.cover,
            alignment: Alignment.center,
            errorBuilder: (_, __, ___) => Container(color: ClubColors.ink),
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: [0.1, 0.7, 1],
                colors: [
                  Color(0xCC00321F),
                  Color(0xEE002417),
                  Color(0xFF001A10),
                ],
              ),
            ),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    AnimatedBuilder(
                      animation: _wobbleController,
                      child: Container(
                        key: const ValueKey('startup-animated-logo'),
                        width: 96,
                        height: 96,
                        decoration: BoxDecoration(
                          color: ClubColors.ink,
                          borderRadius: BorderRadius.circular(28),
                          border: Border.all(
                            color: ClubColors.gold,
                            width: 3,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.4),
                              blurRadius: 28,
                              offset: const Offset(0, 12),
                            ),
                          ],
                        ),
                        child: const Stack(
                          alignment: Alignment.center,
                          children: [
                            Icon(
                              Icons.shield_rounded,
                              color: ClubColors.gold,
                              size: 68,
                            ),
                            Text(
                              'F',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 36,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                      ),
                      builder: (context, child) {
                        final phase = _wobbleController.value * math.pi;
                        return Transform.rotate(
                          angle: math.sin(phase) * 0.08,
                          child: Transform.scale(
                            scale: 1 + math.sin(phase).abs() * 0.03,
                            child: child,
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'FEARLESS FALCONS',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 2.0,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'SCOREPAD',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: ClubColors.gold,
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 4.0,
                      ),
                    ),
                    const SizedBox(height: 32),
                    if (widget.error == null) ...[
                      const SizedBox(
                        width: 32,
                        height: 32,
                        child: CircularProgressIndicator(
                          strokeWidth: 3.5,
                          valueColor:
                              AlwaysStoppedAnimation<Color>(ClubColors.gold),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        widget.status,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ] else ...[
                      const Text(
                        'Could not start the app',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        widget.error!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: widget.onRetry,
                        child: const Text('Try again'),
                      ),
                    ],
                    const SizedBox(height: 48),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.4),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: ClubColors.gold.withValues(alpha: 0.3),
                        ),
                      ),
                      child: const Text(
                        'DEVELOPED BY AR-RONY',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: ClubColors.gold,
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
